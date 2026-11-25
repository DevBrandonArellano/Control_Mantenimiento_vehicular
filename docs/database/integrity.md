# Integridad garantizada por la base de datos

> Propuesta v1 (TASK-004, 2026-11-16), ampliada el 2026-11-24 con la flota mixta, el enganche, las licencias ANT y la documentación legal (`CHANGE:flota-quito-remolques`, `CHANGE:p34-p18-docs-legales-offline`; § 12 a § 15). La sección 2 de la especificación pide validaciones "tanto a nivel de aplicación como de base de datos" y la sección 13, transacciones y prevención de inconsistencias. Este documento explica, regla por regla, qué garantiza la base de datos por sí misma, aunque falle la aplicación o alguien escriba directamente en la base.
> Fichas de tablas: [`tables/`](tables/). Decisiones transversales: [`README.md`](README.md).

## 1. Cómo leer este documento
Cada regla indica el mecanismo y su estado:

| Etiqueta | Significado |
|---|---|
| **DECLARATIVA** | `NOT NULL`, FK, `UNIQUE` (también parcial o por expresión), `CHECK`, restricción de exclusión, columna generada. Django la crea con `Meta.constraints`. **Firme** |
| **DISPARADOR** | Disparador de PostgreSQL para reglas que cruzan filas o tablas. **Propuesta**: Django no gestiona disparadores; se crearían con `migrations.RunSQL` (o con una dependencia como `django-pgtrigger`, que requiere aprobación del usuario). Lo decide `software-architect` en un ADR de TASK-001. Si se rechaza, la regla queda solo en la aplicación y se documenta así |
| **PRIVILEGIO** | Permisos del rol de base de datos que usa la aplicación. **Propuesta** para TASK-001 y Fase 2 |
| **FK COMPUESTA** | Clave foránea de varias columnas (p. ej. `(vehicle_id, unit_type_id)`). Es declarativa y nativa de PostgreSQL, pero Django no la crea: va en `migrations.RunSQL`. **Propuesta**, misma decisión de TASK-001 que los disparadores. Si se rechaza, la regla pasa a DISPARADOR o SERVICIO |
| **SERVICIO** | Validación en la capa de aplicación, dentro de la transacción y con bloqueo de fila. Siempre existe, aunque haya defensa en la base: da el mensaje de error accionable |

Los errores de la base se traducen en la aplicación a errores de negocio con código: `23505` (único), `23514` (`CHECK`), `23P01` (exclusión), `23503` (FK) y, para los disparadores, un `SQLSTATE` propio (clase `P0001` con mensaje codificado). El usuario nunca ve el texto SQL (`coding-standards.md` § 5).

## 2. Asignaciones: sin solapamientos y con validaciones de seguridad

### 2.1 Un camión no puede tener dos asignaciones activas simultáneas (sección 8, regla 1) — DECLARATIVA
- Columna generada `usage_period = tstzrange(departed_at, returned_at, '[)')`: uso real del camión. Sin devolución, el rango está abierto hacia el futuro.
- Restricción de exclusión `assignments_assignment_vehicle_overlap_excl`: `EXCLUDE USING gist (vehicle_id WITH =, usage_period WITH &&) WHERE (status IN ('IN_PROGRESS','RETURNED') AND voided_at IS NULL)`.
- Efecto: dos usos del mismo camión no pueden solaparse nunca. Un camión en uso (rango abierto) impide cualquier otra salida hasta su devolución. También impide registrar con fecha atrasada un uso que se solape con el historial, lo que hace fiable la consulta "¿quién usó el camión en la fecha T?" (sección 8).
- Por qué exclusión y no índice único parcial: un `UNIQUE (vehicle_id) WHERE status = 'IN_PROGRESS'` impide dos usos abiertos, pero no los solapamientos del historial (dos usos cerrados que se cruzan, o un uso cerrado que se registra dentro de uno abierto). La exclusión cubre ambos casos con una sola regla y además es segura ante concurrencia: si dos transacciones intentan a la vez, la segunda falla con `23P01` sin bloqueos explícitos.
- Requiere la extensión `btree_gist` (para comparar `vehicle_id` con `=` dentro de GiST). Django la instala con la operación `BtreeGistExtension` y declara la regla con `ExclusionConstraint`.
- Rangos semiabiertos `[)`: devolver a las 10:00 y volver a salir a las 10:00 no se solapan.

### 2.2 Un conductor no puede tener asignaciones solapadas (sección 8, regla 2) — DECLARATIVA, **SUPUESTO P20**
- `assignments_assignment_driver_overlap_excl`: la misma exclusión sobre `driver_id`.
- La especificación dice "asignaciones incompatibles" sin definirlas. El mínimo indiscutible es no conducir dos camiones a la vez. Otras incompatibilidades (descanso mínimo entre turnos, jornada máxima) **no se inventan** (sección 17.1); si el usuario las define, se añaden en el servicio o con otra restricción.

### 2.3 No asignar camión fuera de servicio, con inspección crítica pendiente o con conductor de licencia vencida (sección 8, reglas 3 a 5) — SERVICIO + DISPARADOR
Estas reglas cruzan tablas (vehículo, retenciones, licencias), así que ni un `CHECK` ni una exclusión pueden expresarlas.
- SERVICIO: al pasar a `IN_PROGRESS`, el servicio bloquea la fila del vehículo (`SELECT ... FOR UPDATE`) y la licencia actual del conductor, comprueba las condiciones y escribe asignación, lectura de kilometraje, cambio de estado y auditoría en una sola transacción.
- DISPARADOR propuesto `BEFORE INSERT OR UPDATE OF status` en `assignments_assignment`, cuando el nuevo estado es `IN_PROGRESS`. Rechaza la operación si:
  1. el vehículo está en `OUT_OF_SERVICE` (regla 3, **firme**);
  2. existe una retención abierta en `vehicles_vehicle_hold` para el vehículo (`released_at IS NULL AND voided_at IS NULL`). Que una retención bloquee es **firme** (sección 6, regla 6: "bloquear la asignación hasta su revisión y liberación autorizada"); qué crea las retenciones es **P10 y P17**;
  3. el conductor no tiene una licencia actual no anulada con `expires_on >= (departed_at AT TIME ZONE 'America/Guayaquil')::date` (regla 5, **firme**);
  4. la licencia no tiene ninguna de las categorías que `drivers_license_category_rule` permite para el tipo y el PBV de la unidad (sección 7, **firme** que se exige la categoría; ver § 14). Qué unidades se comprueban en un conjunto enganchado y qué pasa si no hay regla: **DB-8**; equivalencias entre categorías: **P7**.
- Qué otros estados del vehículo impiden asignar (`IN_MAINTENANCE`, `SAFETY_SUSPENDED`, `ASSIGNED`): **P3**. Hasta la respuesta, el disparador solo aplica la regla 3; el servicio aplicará lo que decida el usuario.
- Si un mantenimiento vencido bloquea la asignación: **P9**. No se implementa.
- Un documento legal vencido **no** bloquea la asignación: decisión del usuario del 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`). Ni el disparador ni el servicio consultan documentos (§ 15).
- Puntos de licencia bajos: hoy solo alertan; si bloquean, **DB-9**. Retenciones de un remolcado enganchado: **DB-13**.

### 2.4 Coherencia del estado `ASSIGNED` — SERVICIO
`vehicles_vehicle.operational_status = 'ASSIGNED'` duplica el hecho "hay una asignación en curso". Lo mantiene el servicio de asignaciones en la misma transacción que la salida y la devolución, con la fila del vehículo bloqueada. Una consulta de consistencia (asignación en curso sin estado `ASSIGNED` o al revés) se ejecuta como prueba de integración y como verificación periódica. **Alternativa a valorar con P4**: derivar `ASSIGNED` de la asignación en curso y no almacenarlo.

## 3. El kilometraje no retrocede (sección 3) — DECLARATIVA + DISPARADOR + SERVICIO
Regla: no se registra un kilometraje inferior al último valor confirmado, salvo corrección administrativa autorizada y auditada.

1. **SERVICIO**: bloquea la fila del vehículo (`SELECT ... FOR UPDATE`), compara con `current_odometer_km` y, si es una corrección, exige el permiso correspondiente, motivo y autorizador, y escribe el registro de auditoría `ODOMETER_CORRECTION`.
2. **DISPARADOR** `BEFORE INSERT` en `vehicles_odometer_reading`: bloquea la fila del vehículo y **fija** `previous_km := current_odometer_km` del vehículo, ignorando lo que envíe el cliente. Así `previous_km` es siempre el último valor confirmado real y no un dato manipulable.
3. **DECLARATIVA** `vehicles_odometer_reading_monotonic_chk`: `is_correction OR reading_km >= previous_km`. Con el punto 2, impide el retroceso sin corrección.
4. **DECLARATIVA** `vehicles_odometer_reading_correction_chk`: una corrección exige `authorized_by_id` y `correction_reason` no vacío. Una corrección "a escondidas" no puede existir en la tabla.
5. **DISPARADOR** `AFTER INSERT` (lectura confirmada): actualiza `vehicles_vehicle.current_odometer_km := reading_km`. El valor actual del vehículo solo cambia por esta vía.
6. **PRIVILEGIO**: el rol de la aplicación no tiene `UPDATE` sobre la columna `current_odometer_km` (permiso por columna de PostgreSQL); solo el disparador, que se ejecuta como `SECURITY DEFINER` del propietario, la modifica.
7. Lecturas inmutables: ni `UPDATE` (salvo los campos de confirmación y de anulación) ni `DELETE` (§ 5).

Las mismas reglas valen para el hubodómetro de una unidad remolcada (`distance_source = 'HUBODOMETER'`). Una unidad `DERIVED` no tiene lecturas: el disparador del punto 2 las rechaza porque su `current_odometer_km` es nulo, y su kilometraje sigue las reglas de § 13.

Sin disparadores (si TASK-001 los rechaza), los puntos 2, 5 y 6 quedan en el servicio y la base solo garantiza los puntos 3 y 4 sobre lo que la aplicación escriba: se documentará como riesgo aceptado.

**Pendiente (P5)**: definición de "confirmado" (si toda lectura nace confirmada, el disparador del punto 5 actúa en cada inserción; si hay confirmación posterior, actúa al confirmar y la comparación se hace con la última confirmada); tratamiento de lecturas con `recorded_at` anterior a la última; qué ocurre con `current_odometer_km` al anular la última lectura (propuesta: vuelve al valor de la última lectura confirmada no anulada, como operación autorizada y auditada).

## 4. Llantas: una posición activa por llanta y una llanta activa por posición (sección 5) — DECLARATIVA

- Columna generada `mounted_period = tstzrange(mounted_at, removed_at, '[)')` en `tires_tire_mount`.
- `tires_tire_mount_tire_overlap_excl`: `EXCLUDE USING gist (tire_id WITH =, mounted_period WITH &&) WHERE (voided_at IS NULL)` → **una llanta ocupa una sola posición a la vez**.
- `tires_tire_mount_position_overlap_excl`: `EXCLUDE USING gist (vehicle_id WITH =, position_id WITH =, mounted_period WITH &&) WHERE (voided_at IS NULL)` → **una posición de un camión tiene una sola llanta a la vez**.
- Igual que en las asignaciones, la exclusión protege también el historial (no se pueden registrar montajes pasados que se crucen) y es segura ante concurrencia.
- **Trazabilidad sin pérdida**: una rotación o cambio de posición nunca edita un montaje; cierra el vigente (`removed_at`, `removed_odometer_km`) y abre otro en el mismo instante, y queda un `tires_tire_event` que enlaza ambos (`closed_mount_id`, `opened_mount_id`, únicos). Reparaciones y retiros son eventos; el retiro además fija `lifecycle_status = 'RETIRED'` con fecha y motivo obligatorios (`tires_tire_retirement_chk`).
- `CHECK` de coherencia: fin posterior al inicio, km de retiro mayor o igual que el de instalación, fecha y km de retiro juntos.
- **DISPARADOR** (propuesta, § 9): la posición pertenece al esquema del vehículo; no se monta una llanta `RETIRED` o `IN_REPAIR`; no se retira una llanta con montaje abierto.

## 5. Sin borrado físico del historial: anulación lógica (sección 12) — DECLARATIVA + DISPARADOR + PRIVILEGIO

### 5.1 Tablas protegidas
| Exigidas por la sección 12 | Protegidas por la misma razón de trazabilidad (propuesta) |
|---|---|
| `maintenance_record`, `inspections_inspection`, `assignments_assignment`, `vehicles_odometer_reading` | `maintenance_record_item`, `maintenance_part_line`, `maintenance_warranty`, `inspections_inspection_answer`, `inspections_amendment`, `tires_tire`, `tires_tire_mount`, `tires_tire_event`, `vehicles_vehicle`, `vehicles_vehicle_status_change`, `vehicles_vehicle_hold`, `vehicles_coupling` (alimenta el kilometraje derivado, que es historial de kilometraje), `drivers_driver`, `drivers_driver_license`, `drivers_license_points_record`, `documents_vehicle_document`, `documents_company_document`, `documents_attachment`, `incidents_incident`, `notifications_alert`, `audit_log` |

### 5.2 Mecanismos
1. **Columnas de anulación** (bloque **[V]**): `voided_at`, `voided_by_id`, `void_reason`, con `CHECK` "las tres o ninguna, y motivo no vacío". Toda anulación dice quién, cuándo y por qué; la aplicación escribe además el registro de auditoría `VOID`.
2. **FK `RESTRICT`** en todo el esquema: aunque se intentara borrar un vehículo, conductor o usuario, la base lo impide mientras tenga historial.
3. **DISPARADOR** `BEFORE DELETE` en cada tabla protegida que lanza un error: el borrado es imposible incluso para un rol con permisos.
4. **DISPARADOR** `BEFORE UPDATE`: una fila ya anulada no se modifica (la anulación es definitiva; "desanular" sería un registro nuevo).
5. **PRIVILEGIO**: el rol de ejecución de la aplicación no tiene `DELETE` sobre las tablas protegidas. Las migraciones usan el rol propietario.
6. **Unicidad y exclusión parciales** (`WHERE voided_at IS NULL`): un registro anulado no bloquea su reemplazo correcto.
7. **Vistas o gestores por defecto** en Django que filtran `voided_at IS NULL`, para que ninguna consulta de negocio cuente registros anulados por descuido; el historial completo sigue disponible para auditoría.

Las filas hijas sin columnas **[V]** propias (`maintenance_record_item`, `maintenance_part_line`) se consideran anuladas cuando lo está su registro padre.

## 6. Inspecciones finalizadas no se modifican sin autorización y trazabilidad (sección 6, regla 4) — DECLARATIVA + DISPARADOR

1. **DECLARATIVA**: `inspections_inspection_finalized_chk` asegura que una inspección finalizada tiene `finalized_at` y `has_critical_findings`.
2. **DISPARADOR** `BEFORE UPDATE` en `inspections_inspection` y `BEFORE INSERT OR UPDATE OR DELETE` en `inspections_inspection_answer` (y en `documents_attachment` cuando el dueño es la inspección o una respuesta). Si la inspección está `FINALIZED`, la operación se rechaza salvo que:
   - sea una anulación completa y coherente (**[V]**), o
   - la fila cambie `last_amendment_id` a una enmienda **nueva** de `inspections_amendment` que referencie esa misma inspección (y esa misma respuesta, si es una respuesta).
3. **DECLARATIVA**: `inspections_amendment` exige motivo, valores anteriores y nuevos y `authorized_by_id`; `UNIQUE (last_amendment_id)` en inspección y en respuesta impide reutilizar una enmienda para varios cambios.
4. **PRIVILEGIO + DISPARADOR**: `inspections_amendment` es de solo inserción.
5. Resultado: modificar una inspección finalizada exige, en la misma transacción, insertar una enmienda autorizada y luego aplicar el cambio que ella describe. El historial de enmiendas, más `audit_log`, conserva qué cambió, quién lo pidió, quién lo autorizó y cuándo.
6. Transición `FINALIZED → DRAFT`: prohibida por el disparador.

**Pendiente (P10, P24)**: qué permiso autoriza una enmienda y si el solicitante puede autorizarse a sí mismo.

## 7. Plantillas configurables y versionadas (sección 6) — DECLARATIVA + DISPARADOR

- **Configurables sin código**: plantilla, versión, secciones y elementos son filas; añadir o cambiar un elemento es un dato, no una migración.
- **Una sola versión vigente**: `inspections_template_version_published_uniq`: `UNIQUE (template_id) WHERE status = 'PUBLISHED'`.
- **Versión publicada congelada** (DISPARADOR): no se insertan, modifican ni borran secciones o elementos de una versión `PUBLISHED` o `RETIRED`; la versión solo admite la transición `PUBLISHED → RETIRED`. Las FK `CASCADE` de sección y elemento solo actúan en borradores, porque el disparador impide borrar una versión publicada.
- **La inspección conserva su plantilla**: `inspections_inspection.template_version_id` es FK `RESTRICT` a la versión exacta; como la versión es inmutable, los elementos que respondió el conductor son exactamente los que se ven después. No se copian textos.
- **Respuestas de la versión correcta** (DISPARADOR, § 9): el elemento de cada respuesta pertenece a la versión de su inspección.
- **Iniciar con versión vigente** (SERVICIO): una inspección nueva usa la versión `PUBLISHED`; las ya iniciadas en borrador con una versión que luego se retira pueden finalizarse (P18).

## 8. Alertas sin duplicados (sección 9) — DECLARATIVA

- `notifications_alert_dedup_uniq`: `UNIQUE (dedup_key)`. La clave identifica el evento (tipo, objeto, nivel y ciclo; ver [`tables/08-notifications.md`](tables/08-notifications.md)).
- El evaluador programado inserta con `ON CONFLICT (dedup_key) DO NOTHING`: ejecutarlo dos veces, o dos procesos a la vez, no duplica alertas. Es la forma idempotente que exige `coding-standards.md` § 5.
- `notifications_notification_uniq`: `UNIQUE (alert_id, recipient_id, channel)`: tampoco se duplica el aviso a una persona por un canal, aunque el envío se reintente.
- **Nada fijo en el esquema**: los umbrales (km antes del vencimiento, meses antes de vencer la licencia, porcentaje de vida de llanta) son filas de `notifications_alert_rule_threshold`, sin valores por defecto. Los ejemplos de la especificación (6/3/1 meses, 75 %, 90 %) no están en el esquema.

## 9. Reglas que cruzan tablas (disparadores de coherencia, propuesta)
Son validaciones que un `CHECK` no puede expresar y que Django tampoco cubre (no admite FK compuestas). Todas existen también en el SERVICIO; el disparador es la defensa en profundidad.

| Regla | Tabla | Alternativa sin disparador |
|---|---|---|
| La posición del montaje pertenece al esquema del vehículo (`tires_tire_position.layout_id = vehicles_vehicle.tire_layout_id`) | `tires_tire_mount` | Servicio |
| No se monta una llanta retirada o en reparación; no se retira una llanta montada | `tires_tire_mount`, `tires_tire` | Servicio |
| El elemento de la respuesta pertenece a la versión de la inspección | `inspections_inspection_answer` | Servicio |
| El `purpose` de la inspección coincide con el de su plantilla | `inspections_inspection` | Servicio |
| El tipo de la tarea realizada coincide con el de la tarea del plan que cumple | `maintenance_record_item` | Servicio |
| `valid_until` obligatorio si el tipo de documento vence; el tipo aplica al tipo de la unidad; la renovación es del mismo documento; adjunto si el tipo lo exige | `documents_vehicle_document`, `documents_company_document` | Servicio |
| Lectura de enganche o desenganche del cabezal coherente con el enganche; regla de tipos activa al enganchar (§ 12) | `vehicles_coupling` | Servicio |
| Corrección del cabezal que no deje negativo un tramo abierto (§ 13) | `vehicles_odometer_reading` | Servicio con bloqueo de fila |
| Esquema de llantas compatible con el tipo y la configuración de la unidad | `vehicles_vehicle` | Servicio |
| Renovación de licencia del mismo conductor | `drivers_driver_license` | Servicio |
| Validaciones de salida de una asignación (§ 2.3) | `assignments_assignment` | Servicio con bloqueo de fila |
| Kilometraje monótono y valor actual del vehículo (§ 3) | `vehicles_odometer_reading` | Servicio con bloqueo de fila |
| Inmutabilidad de inspecciones finalizadas y plantillas publicadas (§ 6, § 7) | inspecciones | Servicio |
| Prohibición de `DELETE` y de modificar anulados (§ 5) | tablas protegidas | Privilegios del rol |

Coste: cada disparador es SQL que vive fuera de los modelos de Django, por lo que necesita pruebas de integración propias contra PostgreSQL real (no SQLite) y documentación por migración. Por eso la decisión es de arquitectura y no se da por tomada.

## 10. Auditoría (sección 12) — SERVICIO + PRIVILEGIO + DISPARADOR
- **Contenido** (DECLARATIVA): `audit_log` tiene usuario (`actor_id`, `actor_username`), fecha y hora (`occurred_at`), tipo de operación (`action`), registro afectado (`entity_table`, `entity_id`), valores anteriores y nuevos (`old_values`, `new_values`, `jsonb`) e IP (`ip_address inet`, nula cuando no está disponible).
- **Atomicidad** (SERVICIO): el registro se escribe en la misma transacción que el cambio. No hay cambio sin auditoría ni auditoría de un cambio revertido.
- **Inmutabilidad**: PRIVILEGIO (el rol de la aplicación solo tiene `INSERT` y `SELECT`) y DISPARADOR `BEFORE UPDATE OR DELETE` que lo rechaza.
- **Refuerzo propuesto** (DISPARADOR): en las tablas de operaciones críticas (P26), un disparador `AFTER INSERT OR UPDATE` comprueba que la transacción ha registrado auditoría para esa fila o la escribe con el usuario e IP que el servicio fija al empezar la transacción (`SET LOCAL app.user_id`, `SET LOCAL app.client_ip`). Así un cambio hecho por una vía que olvide el servicio no queda sin rastro. Decide TASK-001.
- **Correcciones de kilometraje** (C1, Fase 3): acción `ODOMETER_CORRECTION` con motivo y autorizador; la propia lectura de corrección también los guarda (§ 3).
- **Enganche y desenganche** (Fase 3): `COUPLE` y `UNCOUPLE`; su corrección, `COUPLING_CORRECTION` (anulación más alta, mismo `request_id`); la corrección del punto de partida derivado, `DERIVED_KM_BASE_CORRECTION` (§ 13).

## 11. Planes, intervalos y umbrales configurables (secciones 4, 5, 7 y 17) — DECLARATIVA
- Planes por vehículo **o** por modelo: `maintenance_plan_scope_chk` (`num_nonnulls(vehicle_id, vehicle_model_id) = 1`).
- Intervalos sin valores fijos: `interval_km` e `interval_days` no tienen valor por defecto, y `maintenance_plan_item_interval_chk` exige al menos uno positivo.
- Vida útil de llantas sin valor por defecto (`estimated_life_km NOT NULL`, `> 0`).
- Umbrales de alerta como filas configurables (§ 8).
- Criticidad de elementos de inspección y obligatoriedad de fotos: `NOT NULL` **sin valor por defecto**, para que quien configura decida cada elemento.
- Lo que no se puede garantizar en el esquema, y se deja explícito: que los valores introducidos sean los correctos para la flota. Los valores reales los aporta el usuario (sección 17.3); ninguna migración de datos cargará valores de ejemplo como definitivos.

## 12. Tipos de unidad y enganche (`docs/PROJECT.md`, `CHANGE:flota-quito-remolques`) — FK COMPUESTA + DECLARATIVA + SERVICIO
Fichas: [`tables/02-vehicles.md`](tables/02-vehicles.md) y [`tables/12-coupling.md`](tables/12-coupling.md).

### 12.1 La unidad es coherente con su tipo
- **FK COMPUESTA** `vehicles_vehicle (unit_type_id, is_motorized) → vehicles_unit_type (id, is_motorized)`: la copia `is_motorized` de la unidad siempre coincide con su tipo, y un tipo con unidades no puede cambiar de motorizado a remolcado.
- **DECLARATIVA** sobre esa copia: motor y combustible si y solo si es motorizada (`vehicles_vehicle_motor_chk`); fuente del kilometraje `ODOMETER` si y solo si es motorizada (`vehicles_vehicle_distance_source_chk`); kilometraje propio nulo si y solo si es `DERIVED` (`vehicles_vehicle_distance_values_chk`).

### 12.2 Solo una unidad motorizada que puede remolcar actúa como cabezal
Cadena de FK compuestas, todas declarativas:
1. `vehicles_unit_type_coupling_rule` solo admite pares tipo motorizado → tipo remolcado (columnas constantes con `CHECK` y FK compuestas a `vehicles_unit_type (id, is_motorized)`).
2. `vehicles_coupling (towing_vehicle_id, towing_unit_type_id)` y `(towed_vehicle_id, towed_unit_type_id)` apuntan a `vehicles_vehicle (id, unit_type_id)`: el enganche lleva el tipo real de cada unidad.
3. `vehicles_coupling (towing_unit_type_id, towed_unit_type_id)` apunta al par de la regla.

Resultado: no puede existir un enganche cuyo cabezal sea una unidad remolcada, ni una combinación de tipos no configurada. Que la regla esté activa en el momento de enganchar es **SERVICIO** (desactivarla no invalida el historial). Que el kilometraje registrado coincida con la lectura del cabezal, también **SERVICIO** (§ 9).

### 12.3 Un remolcado no está enganchado a dos cabezales a la vez; sin solapes — DECLARATIVA
- Columna generada `coupling_period = tstzrange(coupled_at, uncoupled_at, '[)')`.
- `vehicles_coupling_towed_overlap_excl`: `EXCLUDE USING gist (towed_vehicle_id WITH =, coupling_period WITH &&) WHERE (voided_at IS NULL)`. Cubre a la vez "no a dos cabezales a la vez" y "sin solapes en el historial", también con registros atrasados y con transacciones concurrentes (la segunda falla con `23P01`).
- `vehicles_coupling_hitch_overlap_excl`: `EXCLUDE USING gist (towing_vehicle_id WITH =, hitch_position WITH =, coupling_period WITH &&) WHERE (voided_at IS NULL)`.
- **Uno o varios remolcados por cabezal (DB-6)**: con el supuesto actual, `CHECK (hitch_position = 1)` convierte la segunda exclusión en "un remolcado por cabezal a la vez". Si el usuario admite varios, se retira ese `CHECK` (cambio compatible: todas las filas existentes siguen siendo válidas) y el máximo por tipo de cabezal se configura en `vehicles_unit_type` (columna nueva nula, comprobada por el servicio). No hay que rehacer la tabla ni migrar datos.

### 12.4 Sin borrado; corrección por anulación — DECLARATIVA + DISPARADOR + PRIVILEGIO
`vehicles_coupling` es tabla protegida (§ 5): bloque **[V]**, FK `RESTRICT`, sin `DELETE`. Un enganche erróneo se anula y se sustituye por el correcto en una transacción auditada como `COUPLING_CORRECTION`; la exclusión parcial deja sitio al correcto.

## 13. Kilometraje de las unidades remolcadas — DECLARATIVA + SERVICIO
Ficha y vista: [`tables/12-coupling.md`](tables/12-coupling.md).

- **Fuente de verdad**: lecturas propias (odómetro o hubodómetro) cuando la unidad las tiene; si no (`DERIVED`), los enganches. No se almacena ningún kilometraje derivado: la vista `vehicles_unit_odometer` lo calcula siempre desde su origen, así que no puede quedar desfasado ni contradecirlo.
- **No decrece por la operación normal**:
  - cada tramo cerrado suma `towing_km_at_uncoupling − towing_km_at_coupling >= 0` (`vehicles_coupling_order_chk`);
  - el tramo abierto crece con el cabezal, cuyo kilometraje es monótono (§ 3);
  - `derived_initial_km` no se edita fuera de una corrección.
- **Solo baja por corrección autorizada y auditada**, igual que el kilometraje de una motorizada (sección 3):
  - anulación o corrección de un enganche (`COUPLING_CORRECTION`);
  - corrección del punto de partida (`DERIVED_KM_BASE_CORRECTION`);
  - corrección a la baja del cabezal durante un tramo abierto. **SERVICIO** (y disparador `BEFORE INSERT` en `vehicles_odometer_reading`, si se aprueba): una corrección que deje al cabezal por debajo de `towing_km_at_coupling` de un enganche abierto se rechaza; primero se corrige el enganche, en la misma transacción.
- **Consumidores**: llantas, planes de mantenimiento y evaluador de alertas leen el kilometraje de toda unidad en la vista, nunca `current_odometer_km` directamente. Las instantáneas que se guardan al registrar (`tires_tire_mount.mounted_odometer_km`, `maintenance_record.odometer_km`) son del kilometraje de la unidad intervenida.
- **Pendiente (DB-12)**: instalación, avería o sustitución de un hubodómetro u odómetro.

## 14. Licencias: categorías y puntos (`docs/PROJECT.md`) — DECLARATIVA + SERVICIO
Ficha: [`tables/06-drivers.md`](tables/06-drivers.md).
- **Categorías configurables** (`drivers_license_category`, precarga C, E y G) y **correspondencia configurable** tipo de unidad + PBV → categorías (`drivers_license_category_rule`). `drivers_license_category_rule_overlap_excl` impide declarar la misma categoría dos veces para tramos de peso que se cruzan en un mismo tipo; `weight_range` es una columna generada con límites `(]` ("más de" exclusivo, "hasta" inclusivo), que coinciden con la redacción "hasta 3,5 t" / "más de 3,5 t".
- **Validación en la asignación** (§ 2.3, punto 4): la licencia vigente debe tener al menos una categoría permitida. Cruza tablas: SERVICIO y DISPARADOR propuesto.
- **Vigencia**: `expires_on` se registra desde la licencia; los 5 años son una precarga de `core_setting` para proponer la fecha, no un `CHECK`. Historial de renovaciones: cadena `renewal_of_id` única, más `superseded_at` con una sola licencia actual por conductor (`drivers_driver_license_current_uniq`).
- **Puntos**: historial de saldos (`drivers_license_points_record`), uno por conductor y día no anulado, saldo `>= 0`; el máximo (30 en la precarga) lo valida el servicio con `core_setting`. Umbrales de alerta configurables (`offset_unit = 'POINTS'`). **No bloquean** nada mientras DB-9 no lo decida.

## 15. Documentos legales (`docs/PROJECT.md`) — FK COMPUESTA + DECLARATIVA + SERVICIO
Ficha: [`tables/10-documents.md`](tables/10-documents.md).
- **Nivel correcto**: FK compuesta `(document_type_id, document_level) → documents_document_type (id, level)` con `document_level` constante en cada tabla: un documento de empresa usa un tipo `COMPANY`, uno de unidad un tipo `UNIT`, y las filas de aplicabilidad por tipo de unidad solo existen para tipos `UNIT`.
- **Un documento actual por tipo** (empresa) y **por unidad y tipo**: únicas parciales `WHERE superseded_at IS NULL AND voided_at IS NULL`. Renovaciones como historial (`renewal_of_id` único).
- **Exigibilidad** configurable: tipo (`is_mandatory`), tipos de unidad a los que aplica y excepción por unidad (certificado MTOP solo para la unidad que excede la Tabla). Se calcula en la consulta del evaluador; no se almacena.
- **Adjunto obligatorio** si el tipo lo exige: SERVICIO, en la transacción de alta o renovación.
- **Sin bloqueo**: un documento vencido o que falta genera la alerta `DOCUMENT_PENDING` y nada más (`CHANGE:p34-p18-docs-legales-offline`). Ninguna restricción, disparador ni retención depende de documentos.

## 16. Resumen
| Regla de la especificación | Garantía en la base | Depende de |
|---|---|---|
| Camión sin asignaciones simultáneas | Exclusión GiST (firme) | — |
| Conductor sin asignaciones solapadas | Exclusión GiST | P20 (alcance de "incompatible") |
| No asignar fuera de servicio / retenido / licencia vencida o sin la categoría | Disparador (propuesta) + servicio | ADR de TASK-001; P3, P7, P10, P17, DB-8 |
| Kilometraje no retrocede salvo corrección autorizada | `CHECK` (firme) + disparador (propuesta) | P5; ADR |
| Una llanta, una posición; una posición, una llanta | Dos exclusiones GiST (firme) | P13 |
| Historial de llantas sin pérdida | Montajes y eventos de solo inserción, FK únicas (firme) | P14 |
| Alertas sin duplicados | `UNIQUE (dedup_key)` (firme) | P23 (reapertura) |
| Sin borrado físico; anulación con quién, cuándo y por qué | `CHECK` [V] y FK `RESTRICT` (firme) + disparador y privilegios (propuesta) | ADR; Fase 2 |
| Inspección finalizada inmutable salvo enmienda autorizada | Disparador (propuesta) + `CHECK` y únicas (firme) | ADR; P10, P24 |
| Plantillas versionadas; la inspección conserva su versión | FK a versión y única parcial (firme) + disparador de inmutabilidad (propuesta) | ADR; P18 |
| Planes por vehículo o modelo; intervalos y umbrales configurables | Arco exclusivo y `CHECK` sin valores por defecto (firme) | P8, P9 |
| Auditoría completa | Columnas (firme) + servicio + privilegios y disparador (propuesta) | P26; ADR |
| Unidad coherente con su tipo (motorizada o remolcada) | FK compuesta (propuesta) + `CHECK` (firme) | ADR (`RunSQL`) |
| Solo una motorizada que puede remolcar es cabezal | Cadena de FK compuestas (propuesta) | ADR (`RunSQL`); DB-15 (precarga de reglas) |
| Remolcado sin dos cabezales a la vez ni solapes | Exclusión GiST (firme) | DB-6 (uno o varios por cabezal) |
| Kilometraje derivado no decreciente salvo corrección auditada | `CHECK` de tramos (firme) + vista sin datos derivados + servicio | P5, DB-12 |
| Categorías de licencia por tipo y peso, configurables | Exclusión GiST sobre tramos de peso (firme) + servicio | P7, DB-8 |
| Puntos de licencia con alerta | Historial con `CHECK` y única parcial (firme); umbrales configurables | DB-9, DB-10 |
| Documentos de empresa y de unidad con renovaciones; vencido solo alerta | FK compuesta de nivel (propuesta) + únicas parciales (firme) | Campos y antelación (`docs/PROJECT.md`) |
