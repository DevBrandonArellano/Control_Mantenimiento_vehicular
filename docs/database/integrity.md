# Integridad garantizada por la base de datos

> Propuesta v1 (TASK-004, 2026-11-16), ampliada el 2026-11-24 con la flota mixta, el enganche, las licencias ANT y la documentación legal (`CHANGE:flota-quito-remolques`, `CHANGE:p34-p18-docs-legales-offline`; § 12 a § 15) y corregida el 2026-11-25 para seguir `.claude/rules/stack/database.md` § 1 de TASK-001 (lista cerrada de objetos `RunSQL`, cinco tipos de disparador, `validate_constraints()`, gestor por defecto sin filtrar). La sección 2 de la especificación pide validaciones "tanto a nivel de aplicación como de base de datos" y la sección 13, transacciones y prevención de inconsistencias. Este documento explica, regla por regla, qué garantiza la base de datos por sí misma, aunque falle la aplicación o alguien escriba directamente en la base, y qué queda en el servicio.
> Fichas de tablas: [`tables/`](tables/). Decisiones transversales: [`README.md`](README.md) (§ 9 para los mecanismos).

## 1. Cómo leer este documento
Cada regla indica el mecanismo:

| Etiqueta | Significado |
|---|---|
| **DECLARATIVA** | `NOT NULL`, FK, `UNIQUE` (también parcial o por expresión), `CHECK`, restricción de exclusión, columna generada. Django la crea con `Meta.constraints`. **Firme** |
| **FK COMPUESTA** | Clave foránea de varias columnas (p. ej. `(vehicle_id, unit_type_id)`). Declarativa y nativa de PostgreSQL; Django no la crea, así que va en `migrations.RunSQL` con las condiciones de [`README.md`](README.md) § 9.2 (FK simple y `UniqueConstraint` destino en el modelo, nombre explícito, `RESTRICT`, sin `DEFERRABLE`, `reverse_sql`, prueba de presencia). Admitida por `database.md` § 1 |
| **DISPARADOR** | Uno de los cinco tipos de la lista cerrada de `database.md` § 1 ([`README.md`](README.md) § 9.3), creado con `RunSQL` y con prueba de presencia. Ningún otro disparador forma parte del diseño |
| **PRIVILEGIO** | Permisos del rol de ejecución de la aplicación, según `.claude/rules/stack/database.md` § 1 (Roles), que este documento enlaza y no repite (`src/database/initdb/`, Fase 2). Son la primera barrera; los disparadores, la segunda |
| **SERVICIO** | Regla del servicio de la app dueña, dentro de la transacción y con bloqueo de fila (`select_for_update`). Es donde viven las reglas que cruzan tablas y las que dependen de decisiones del usuario |

**Qué hace el servicio con las restricciones declarativas** (`database.md` § 1): no las vuelve a programar. Llama a `Model.validate_constraints()` (o `full_clean()`) antes de escribir, para dar el error accionable desde la misma declaración de `Meta.constraints`, y traduce el `IntegrityError` que llegue por concurrencia a un error tipado de `core.errors` según el **nombre de la restricción** (`diag.constraint_name`). Solo las FK compuestas y los disparadores, que no están en `Meta`, necesitan una comprobación previa en el servicio si se quiere un mensaje propio. Los códigos que se traducen: `23505` (único), `23514` (`CHECK`), `23P01` (exclusión), `23503` (FK) y, para los disparadores, `P0001` con mensaje codificado. El usuario nunca ve el texto SQL (`coding-standards.md` § 5).

## 2. Asignaciones: sin solapamientos y con validaciones de seguridad

### 2.1 Un camión no puede tener dos asignaciones activas simultáneas (sección 8, regla 1) — DECLARATIVA
- Columna generada `usage_period = tstzrange(departed_at, returned_at, '[)')`: uso real del camión. Sin devolución, el rango está abierto hacia el futuro.
- Restricción de exclusión `assignments_assignment_vehicle_overlap_excl`: `EXCLUDE USING gist (vehicle_id WITH =, usage_period WITH &&) WHERE (status IN ('IN_PROGRESS','RETURNED') AND voided_at IS NULL)`.
- Efecto: dos usos del mismo camión no pueden solaparse nunca. Un camión en uso (rango abierto) impide cualquier otra salida hasta su devolución. También impide registrar con fecha atrasada un uso que se solape con el historial, lo que hace fiable la consulta "¿quién usó el camión en la fecha T?" (sección 8).
- Por qué exclusión y no índice único parcial: un `UNIQUE (vehicle_id) WHERE status = 'IN_PROGRESS'` impide dos usos abiertos, pero no los solapamientos del historial. La exclusión cubre ambos casos con una sola regla y además es segura ante concurrencia: si dos transacciones intentan a la vez, la segunda falla con `23P01` sin bloqueos explícitos.
- Requiere la extensión `btree_gist`. Django la instala con `BtreeGistExtension` y declara la regla con `ExclusionConstraint`.
- Rangos semiabiertos `[)`: devolver a las 10:00 y volver a salir a las 10:00 no se solapan.

### 2.2 Un conductor no puede tener asignaciones solapadas (sección 8, regla 2) — DECLARATIVA, **SUPUESTO P20**
- `assignments_assignment_driver_overlap_excl`: la misma exclusión sobre `driver_id`.
- La especificación dice "asignaciones incompatibles" sin definirlas. El mínimo indiscutible es no conducir dos camiones a la vez. Otras incompatibilidades (descanso mínimo entre turnos, jornada máxima) **no se inventan** (sección 17.1); si el usuario las define, se añaden en el servicio o con otra restricción.

### 2.3 Validaciones de salida (sección 8, reglas 3 a 5, y sección 7) — SERVICIO
Estas reglas cruzan tablas (unidad, retenciones, licencias, correspondencia de categorías) y varias dependen de respuestas del usuario. Son la **política de elegibilidad** de `assignments/domain` (`docs/ARCHITECTURE.md`, "Política de elegibilidad de la asignación"): funciones puras que el servicio ejecuta al pasar a `IN_PROGRESS`, con `select_for_update` sobre la unidad y el conductor, en la misma transacción que la asignación, la lectura de kilometraje, el cambio de estado y la auditoría.

**No hay disparador** (corrección del 2026-11-25): la v1 proponía un disparador `BEFORE INSERT OR UPDATE OF status` que repetía estas comprobaciones en plpgsql. Duplicaba en dos sitios una política que cambia con cada respuesta del usuario y no está en la lista cerrada de `database.md` § 1. Lo que la base sí garantiza aquí es lo declarativo de § 2.1 y § 2.2 y el bloqueo de fila. Cada comprobación tiene prueba de integración sobre PostgreSQL real, y la de concurrencia, con dos transacciones (`testing.md` § 3).

| Comprobación | Estado |
|---|---|
| Unidad no `OUT_OF_SERVICE` | **Firme** (regla 3). Qué otros estados impiden asignar: **P3** |
| Sin retención abierta en `vehicles_vehicle_hold` (`released_at IS NULL AND voided_at IS NULL`) | **Firme** que una retención bloquea (sección 6, regla 6); qué crea las retenciones: **P10, P17** |
| Licencia actual no anulada con `expires_on >= (departed_at AT TIME ZONE 'America/Guayaquil')::date` | **Firme** (regla 5); el día del vencimiento: **P60**; si debe cubrir toda la asignación: **P44** |
| La licencia tiene al menos una categoría que `assignments_license_category_rule` permite para el tipo y el PBV de la unidad | **Firme** que se exige la categoría (sección 7). Tabla vigente: **P7**. Equivalencias entre categorías: **P7** |
| Unidad **sin ninguna regla de categoría** configurada | **Pendiente (DB-8 parte 2 ↔ P7)**. Hallazgo de code-reviewer: tal como estaba redactado el disparador de la v1 ("ninguna de las categorías"), un conjunto vacío de reglas rechazaba siempre, lo que decidía de hecho la opción A sin decirlo. **Qué hace el esquema mientras no haya respuesta: nada.** No hay disparador ni restricción que rechace o permita; la comprobación de la política queda marcada como pendiente y no se habilita en silencio ninguna de las dos opciones (ARCHITECTURE). Cualquiera de las dos respuestas es un cambio en `assignments/domain`, sin migración |
| Qué unidades del conjunto enganchado se comprueban y qué se asigna | **Pendiente (DB-8 parte 1 y DB-7 ↔ P53)** |
| Efecto de la condición o la retención del remolcado sobre el cabezal | **Pendiente (DB-13 parte 2 ↔ P54)** |
| Mantenimiento vencido | **Pendiente (P9)** |
| Puntos de licencia bajos o agotados | **Pendiente (DB-9 ↔ P51)**: el esquema no impone ninguna opción |
| Documento de empresa o de unidad vencido | **No bloquea**: decisión del usuario del 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`). La política no consulta documentos (§ 15) |

### 2.4 Coherencia del estado `ASSIGNED` — SERVICIO
`vehicles_vehicle.operational_status = 'ASSIGNED'` duplica el hecho "hay una asignación en curso". Lo mantiene el servicio de asignaciones en la misma transacción que la salida y la devolución, con la fila del vehículo bloqueada, y la asignación guarda los cambios de estado que provoca (`departure_status_change_id`, `return_status_change_id`). Una consulta de consistencia (asignación en curso sin estado `ASSIGNED` o al revés) se ejecuta como prueba de integración y como verificación periódica. **Alternativa a valorar con P4**: derivar `ASSIGNED` de la asignación en curso y no almacenarlo.

## 3. El kilometraje no retrocede (sección 3) — DECLARATIVA + DISPARADOR + PRIVILEGIO + SERVICIO
Regla: no se registra un kilometraje inferior al último valor confirmado, salvo corrección administrativa autorizada y auditada.

**Qué es "el último valor"**: `vehicles_vehicle.current_odometer_km`, que debe valer el `reading_km` de la **última lectura vigente** de la unidad en **orden de registro** (`id` descendente): no anulada y, si P5 crea la confirmación posterior, confirmada. Es la definición del tipo 3 de `.claude/rules/stack/database.md` § 1 (Disparadores), que este documento aplica y no repite. Es también el orden en que el punto 2 encadena `previous_km` y en que el punto 3 compara cada lectura. La base lo mantiene **desde la primera lectura** de la unidad (puntos 2 y 5); que esa primera lectura exista desde el alta es una regla de **SERVICIO** (punto 8).

El tipo 3 son **dos funciones y tres disparadores** en `vehicles_odometer_reading`, para que el privilegio elevado cubra solo la escritura de `current_odometer_km` (ISSUE-021, resuelto en la regla de stack de TASK-001, commit `650b1a1`). PostgreSQL no admite `OLD` en el `WHEN` de un disparador de `INSERT`, por eso la segunda función la llaman dos disparadores:

| Función | Disparador | Momento | Seguridad | Qué hace |
|---|---|---|---|---|
| `vehicles_odometer_reading_previous_km_fn` | `vehicles_odometer_reading_previous_km_trg` | `BEFORE INSERT ... FOR EACH ROW` | `SECURITY INVOKER`, `SET search_path = pg_catalog, public` | Punto 2 |
| `vehicles_odometer_reading_apply_km_fn` | `vehicles_odometer_reading_apply_km_trg` | `AFTER INSERT ... FOR EACH ROW`; solo si P5 crea la confirmación posterior, con `WHEN (NEW.is_confirmed)` | **`SECURITY DEFINER`**, la única del esquema (punto 6) | Punto 5 |
| `vehicles_odometer_reading_apply_km_fn` (la misma) | `vehicles_odometer_reading_apply_km_update_trg` | `AFTER UPDATE OF voided_at ... FOR EACH ROW WHEN (OLD.voided_at IS DISTINCT FROM NEW.voided_at)`; si P5 crea la confirmación posterior, `AFTER UPDATE OF voided_at, is_confirmed` y `WHEN (OLD.voided_at IS DISTINCT FROM NEW.voided_at OR OLD.is_confirmed IS DISTINCT FROM NEW.is_confirmed)` | ídem | Punto 5 |

Las columnas de confirmación (`is_confirmed`, `confirmed_at`, `confirmed_by_id`) están en el diseño como **SUPUESTO (P5)** ([`tables/02-vehicles.md`](tables/02-vehicles.md)). Si P5 responde que toda lectura nace confirmada, se rellenan al insertar y no se añaden el `WHEN (NEW.is_confirmed)`, el `UPDATE OF is_confirmed` ni su privilegio de `UPDATE` (punto 7).

1. **SERVICIO**: bloquea la fila del vehículo (`SELECT ... FOR UPDATE`), compara con `current_odometer_km` para dar el mensaje accionable y, si es una corrección, exige el permiso correspondiente, motivo y autorizador, y escribe el registro de auditoría `ODOMETER_CORRECTION`.
2. **DISPARADOR** `vehicles_odometer_reading_previous_km_trg` (`BEFORE INSERT`, `SECURITY INVOKER`):
   - lee la fila del vehículo con `SELECT ... FOR UPDATE`. Es defensa en profundidad, porque el servicio ya la bloquea (punto 1); `fleet_app` puede bloquearla porque tiene `UPDATE` sobre otras columnas de `vehicles_vehicle` ([`README.md`](README.md) § 9.5);
   - si `distance_source = 'DERIVED'`, rechaza la lectura con el error codificado `ODOMETER_READING_ON_DERIVED_UNIT` (comprobación explícita: el rechazo no depende de una violación de `NOT NULL` en `previous_km`, hallazgo de code-reviewer);
   - después del bloqueo (la siguiente sentencia de la función toma una instantánea nueva en `READ COMMITTED`), si ya existe otra lectura de la misma unidad con `id` mayor que `NEW.id`, rechaza la lectura con el error codificado `ODOMETER_READING_OUT_OF_ORDER`, que `core.errors` clasifica como **reintentable** (el servicio repite la transacción completa). Solo ocurre si una inserción concurrente sin el bloqueo del servicio obtuvo su `id` antes y fue adelantada; así el orden de `id` es siempre el de la cadena de `previous_km`. El `id` ya está asignado en el `BEFORE INSERT` (la identidad se evalúa antes de los disparadores `BEFORE`);
   - **fija** `previous_km := current_odometer_km` del vehículo, ignorando lo que envíe el cliente. Así `previous_km` es siempre el último valor vigente real y no un dato manipulable.
3. **DECLARATIVA** `vehicles_odometer_reading_monotonic_chk`: `is_correction OR reading_km >= previous_km`. Con el punto 2, impide el retroceso sin corrección.
4. **DECLARATIVA** `vehicles_odometer_reading_correction_chk`: una corrección exige `authorized_by_id` y un `correction_reason` **no nulo** y no vacío (ISSUE-008). Una corrección "a escondidas" no puede existir en la tabla.
5. **DISPARADORES** `vehicles_odometer_reading_apply_km_trg` y `vehicles_odometer_reading_apply_km_update_trg`, que llaman a `vehicles_odometer_reading_apply_km_fn`: **recalcula** `current_odometer_km` desde la tabla con el criterio de arriba (última lectura no anulada, y confirmada si P5 crea la confirmación posterior, por `id` descendente); **nunca copia `NEW.reading_km`**. El valor actual del vehículo solo cambia por esta vía. Consecuencias:
   - insertar una lectura deja su valor, porque es la de `id` mayor (punto 2);
   - anular la última lectura deja el valor de la lectura vigente anterior; anular una que no es la última no cambia el valor;
   - confirmar una lectura (si P5 crea la confirmación posterior) recalcula; una lectura sin confirmar no cuenta.
   El disparador de `UPDATE` solo se activa cuando cambia `voided_at` (o `is_confirmed`); como una fila anulada ya no admite `UPDATE` (tipo 4, § 5), en la práctica solo se activa al anular (o al confirmar).
6. **PRIVILEGIO** y excepción `SECURITY DEFINER`: `fleet_app` no tiene `UPDATE` sobre `current_odometer_km`; en `vehicles_vehicle` tiene **`UPDATE` por columnas** (lista en [`README.md`](README.md) § 9.5). Solo `vehicles_odometer_reading_apply_km_fn` la modifica. Es la excepción cerrada de `.claude/rules/stack/database.md` § 1 (Disparadores, "Excepción `SECURITY DEFINER`"), que este diseño aplica **sin cambios y sin repetirla**: dueño, `search_path`, cuerpo, `REVOKE EXECUTE`, cambio de dueño en la migración y pruebas (§ 4) son los de la regla. Lo propio de este esquema:
   - los nombres de la función y de sus dos disparadores (tabla de arriba) y las dos tablas que lee y escribe, `vehicles_vehicle` y `vehicles_odometer_reading`;
   - los privilegios de su dueño, `fleet_odometer_writer`: los de `database.md` § 1 (Roles), que es la referencia y ya nombra las columnas de esas tablas; este diseño no los copia ([`README.md`](README.md) § 9.5);
   - qué esperan las pruebas en este esquema: [`README.md`](README.md) § 9.5 (Pruebas).
7. **PRIVILEGIO**: lecturas inmutables tras la inserción. En `vehicles_odometer_reading`, `fleet_app` **no tiene `UPDATE` de tabla**, sino **`UPDATE` por columnas** solo sobre las de anulación y, si P5 crea la confirmación posterior, las de confirmación (lista en [`README.md`](README.md) § 9.5). `vehicle_id`, `reading_km`, `previous_km` y los demás datos de la lectura no se pueden cambiar: una lectura equivocada se anula o se corrige con una lectura nueva. Así ningún `UPDATE` de `fleet_app` cambia un kilometraje sin pasar por el punto 2. Además, ni `DELETE` ni `TRUNCATE` (tipo 1, § 5), y una lectura anulada no se modifica (tipo 4). Sustituye al "pendiente de decisión de `software-architect`" de la versión anterior de este documento.
8. **SERVICIO** (alta de la unidad): el alta escribe el valor inicial de `current_odometer_km` con un `INSERT` (que `fleet_app` tiene sobre toda la tabla) y, **en la misma transacción**, registra la lectura `INITIAL` con ese valor; el recálculo del punto 5 lo confirma. La base **no** lo garantiza por sí sola: ninguna restricción impide dar de alta una unidad `ODOMETER` o `HUBODOMETER` sin lecturas, y en ese caso `current_odometer_km` tiene valor sin lectura que lo respalde. Hasta la primera lectura, el punto 2 encadenaría `previous_km` sobre ese valor sin respaldo. Por eso:
   - el servicio de alta de `vehicles` crea unidad y lectura `INITIAL` juntas, y su prueba (backend-developer, `services`) comprueba que tras el alta de una unidad no `DERIVED` existe exactamente una lectura vigente, de fuente `INITIAL`, cuyo `reading_km` es `current_odometer_km`, y que una unidad `DERIVED` no tiene lecturas;
   - una **consulta de consistencia** de `src/database/scripts/` (§ 9) busca unidades no `DERIVED` sin lectura vigente y unidades no `DERIVED` cuyo `current_odometer_km` no coincide con su última lectura vigente en orden de `id`; se ejecuta en las pruebas de integración, tras una restauración y periódicamente.

Las mismas reglas valen para el hubodómetro de una unidad remolcada (`distance_source = 'HUBODOMETER'`). Una unidad `DERIVED` no tiene lecturas (punto 2) y su kilometraje sigue las reglas de § 13.

**Anular o corregir una lectura** (decidido por la regla de stack, ya no pendiente):
- **Anular la última lectura** es un recálculo (punto 5): el valor vuelve al de la lectura vigente anterior, y la correcta se registra después como lectura normal. También vale registrar primero la correcta como corrección autorizada (puntos 1 y 4) y anular después la equivocada. En los dos casos ninguna lectura se edita, y la anulación queda con quién, cuándo y por qué (**[V]**) y en `audit_log`.
- **Reevaluación tras anular**: anular una lectura puede **bajar** `current_odometer_km` (vuelve al valor de la lectura vigente anterior). Por eso el servicio de anulación de `vehicles` publica, tras el commit (`transaction.on_commit`), `UnitOdometerChanged` para la unidad y, si es un cabezal, para cada remolcado enganchado afectado, de modo que `maintenance` y `tires` reevalúen sus alertas con el kilometraje nuevo. El evento y sus consumidores los define `docs/ARCHITECTURE.md` §Kilometraje de las unidades (RF-ENG-05); la base no publica nada.
- **Anular la única lectura vigente** de una unidad `ODOMETER` o `HUBODOMETER` se rechaza: el recálculo da `NULL` y `vehicles_vehicle_distance_values_chk` exige `current_odometer_km` en las unidades que no son `DERIVED` ([`tables/02-vehicles.md`](tables/02-vehicles.md)). El servicio lo comprueba antes, con la fila del vehículo bloqueada, y da el error accionable `ODOMETER_LAST_ACTIVE_READING`. Para corregir la única lectura, primero se registra la corrección y después se anula la equivocada.
- **Anular una lectura de un cabezal** (ISSUE-033, revisión de software-architect del 2026-11-25) — **SERVICIO**. Anular la última lectura es la otra vía, además de la corrección a la baja, por la que baja el kilometraje de un cabezal, y `ARCHITECTURE.md` RT-20 exige que el servicio impida tramos que resten kilómetros. El servicio de anulación de `vehicles` bloquea la fila del cabezal (`select_for_update`; el servicio de enganche bloquea la misma fila, así que anulación y enganche concurrentes se serializan) y, antes de escribir `voided_at`:
  1. **Lectura referenciada por un enganche**: si la lectura es `coupling_reading_id` o `uncoupling_reading_id` de un enganche no anulado ([`tables/12-coupling.md`](tables/12-coupling.md)), rechaza la anulación con `ODOMETER_READING_IN_COUPLING`. Solo se admite dentro de una `COUPLING_CORRECTION` (§ 10) que anule antes, en la misma transacción, ese enganche y registre el correcto con su propia lectura. Así ningún enganche vigente apunta a una lectura anulada.
  2. **Tramo abierto negativo**: calcula el kilometraje que dejaría la anulación (el de la lectura vigente anterior si es la última; si no, el actual) y, si es menor que `towing_km_at_coupling` de algún enganche abierto no anulado del cabezal, no aplica la anulación (`ODOMETER_VOID_NEGATIVE_COUPLING_SEGMENT`). Es la misma comprobación que la de la corrección a la baja (§ 13) y la misma elección pendiente: rechazar o exigir corregir antes el enganche es **P57** (E3). Ninguna de las dos opciones deja un tramo negativo, así que la comprobación no depende de la respuesta; solo el flujo que se ofrece al usuario.
  Ejemplo (caso de la propia regla): lecturas de 14800 y, por error, 150000; enganche abierto declarado a 150000. Si el enganche referencia la lectura de 150000, la anulación aislada se rechaza por el punto 1; si se declaró sin lectura, por el punto 2 (el tramo quedaría en −135200). En los dos casos se corrige primero el enganche.

**Pendiente (P5)**: definición de "confirmado" (si toda lectura nace confirmada o hay confirmación posterior; en el segundo caso se añaden las piezas marcadas arriba: `WHEN (NEW.is_confirmed)`, `UPDATE OF voided_at, is_confirmed`, el filtro `AND r.is_confirmed`, el `SELECT (is_confirmed)` de `fleet_odometer_writer` y el `UPDATE` de las columnas de confirmación para `fleet_app`); tratamiento de lecturas con `recorded_at` anterior a la última: hoy el orden es el de registro (`id`), y si P5 admite esas lecturas con otro criterio de orden, cambia la regla de stack (función, privilegios con la columna de orden, pruebas) y el índice de [`tables/02-vehicles.md`](tables/02-vehicles.md); quién autoriza una corrección. Cambio de odómetro o hubodómetro: **DB-12 ↔ P5, P45 y P57**.

## 4. Llantas: una posición activa por llanta y una llanta activa por posición (sección 5) — DECLARATIVA + SERVICIO
- Columna generada `mounted_period = tstzrange(mounted_at, removed_at, '[)')` en `tires_tire_mount`.
- `tires_tire_mount_tire_overlap_excl`: `EXCLUDE USING gist (tire_id WITH =, mounted_period WITH &&) WHERE (voided_at IS NULL)` → **una llanta ocupa una sola posición a la vez**.
- `tires_tire_mount_position_overlap_excl`: `EXCLUDE USING gist (vehicle_id WITH =, position_id WITH =, mounted_period WITH &&) WHERE (voided_at IS NULL)` → **una posición de un camión tiene una sola llanta a la vez**.
- Igual que en las asignaciones, la exclusión protege también el historial (no se pueden registrar montajes pasados que se crucen) y es segura ante concurrencia.
- **Trazabilidad sin pérdida**: una rotación o cambio de posición nunca edita un montaje; cierra el vigente (`removed_at`, `removed_odometer_km`) y abre otro en el mismo instante, y queda un `tires_tire_event` que enlaza ambos (`closed_mount_id`, `opened_mount_id`, únicos). Reparaciones y retiros son eventos; el retiro además fija `lifecycle_status = 'RETIRED'` con fecha y motivo obligatorios (`tires_tire_retirement_chk`).
- `CHECK` de coherencia: fin posterior al inicio, km de retiro mayor o igual que el de instalación, fecha y km de retiro juntos.
- **SERVICIO** (§ 9): la posición pertenece al esquema de la unidad (`tires_vehicle_tire_layout`); no se monta una llanta `RETIRED` o `IN_REPAIR`; no se retira una llanta con montaje abierto.

## 5. Sin borrado físico del historial: anulación lógica (sección 12) — DECLARATIVA + DISPARADOR + PRIVILEGIO

### 5.1 Tablas protegidas
Esta es la lista de **tablas protegidas** a la que se refiere `.claude/rules/stack/database.md` § 1 (Roles): el rol de ejecución no tiene `DELETE` sobre ninguna de ellas. Se dividen en dos grupos, que nunca se solapan (`database.md` § 1: el tipo 2 sustituye al tipo 1, no se suma):
- **Protegidas con anulación**: llevan el disparador tipo 1 (anti-`DELETE` y anti-`TRUNCATE`) y, si tienen bloque **[V]**, el tipo 4. `fleet_app` tiene `SELECT`, `INSERT` y `UPDATE`.
- **De solo inserción** (corrección del 2026-11-25, `database.md` § 1, "Tablas de solo inserción"): llevan el disparador tipo 2 (anti-`UPDATE`, anti-`DELETE` y anti-`TRUNCATE`) en lugar del tipo 1, `fleet_app` **solo tiene `INSERT` y `SELECT`** y **no llevan columnas [V]** (anular es un `UPDATE`).

Cualquier tabla que no figure aquí es "no protegida" y recibe `DELETE` en la migración que la crea. Ninguna tabla da `TRUNCATE` al rol de ejecución.

**Protegidas con anulación** (tipo 1):

| Exigidas por la sección 12 | Protegidas por la misma razón de trazabilidad (propuesta) |
|---|---|
| `maintenance_record`, `inspections_inspection`, `assignments_assignment`, `vehicles_odometer_reading` | `maintenance_record_item`, `maintenance_part_line`, `maintenance_warranty`, `inspections_inspection_answer`, `tires_tire`, `tires_tire_mount`, `tires_tire_event`, `vehicles_vehicle`, `vehicles_vehicle_hold`, `vehicles_coupling` (alimenta el kilometraje derivado), `drivers_driver`, `drivers_driver_license`, `drivers_license_points_record`, `documents_vehicle_document`, `documents_company_document`, `incidents_incident`, `alerts_alert`; **todas las tablas de adjuntos** (`maintenance_attachment`, `inspections_photo`, `drivers_driver_license_attachment`, `drivers_license_points_record_attachment`, `documents_vehicle_document_attachment`, `documents_company_document_attachment`, `incidents_attachment`) |

**De solo inserción** (tipo 2). Criterio: historial que, una vez escrito, nunca se edita ni se anula; un error se corrige con una fila nueva, nunca tocando la anterior:

| Tabla | Por qué es de solo inserción |
|---|---|
| `audit_log` | Exigida por la sección 12 y por `database.md` § 1 (§ 10) |
| `inspections_amendment` | Es el registro de la autorización de un cambio en una inspección finalizada (§ 6). Si se pudiera editar o anular, la enmienda dejaría de probar qué se autorizó. No tiene **[V]** ni `updated_at`. Una enmienda errónea se compensa con otra enmienda |
| `vehicles_vehicle_status_change` | Historial de estados de la ficha (sección 3), sin **[V]** ni `updated_at`. Un cambio de estado erróneo se corrige con otro cambio de estado (el historial muestra los dos), que es lo que la ficha debe enseñar |
| `vehicles_alert_link`, `maintenance_alert_link`, `tires_alert_link`, `inspections_alert_link`, `drivers_alert_link`, `documents_alert_link` | Vínculo entre una alerta y su registro de dominio, escrito con la alerta en la misma transacción (§ 8). Sin **[V]** ni `updated_at`: la alerta se resuelve o se descarta en `alerts_alert`, nunca cambiando su vínculo. Reasignar un vínculo rompería la deduplicación (`dedup_key` identifica el objeto) |
| `inspections_inspection_hold` | Vínculo entre una retención y la inspección que la originó, sin **[V]**. Liberar o anular la retención se hace en `vehicles_vehicle_hold`; el origen no cambia |

**Revisadas y que no son de solo inserción** (siguen en el tipo 1):
- `vehicles_odometer_reading`, `tires_tire_event`, `tires_tire_mount`, `vehicles_coupling`, `drivers_license_points_record` y todos los adjuntos: tienen **[V]** porque un error se anula; anular es un `UPDATE`. `vehicles_odometer_reading` además admite la confirmación posterior si P5 la define, y `tires_tire_mount` y `vehicles_coupling` se cierran con un `UPDATE` (`removed_at`, `uncoupled_at`).
- `maintenance_record_item` y `maintenance_part_line`: no tienen **[V]** propio, pero se editan con su registro mientras está abierto (P11); se consideran anuladas cuando lo está su registro.
- `alerts_alert`: cambia de estado (abierta, resuelta). `notifications_notification`, que también cambia de estado al enviarse, no es protegida.

### 5.2 Mecanismos
1. **Columnas de anulación** (bloque **[V]**): `voided_at`, `voided_by_id`, `void_reason`, con `CHECK` "las tres o ninguna, y motivo no nulo ni vacío" ([`README.md`](README.md) § 6, ISSUE-008). Toda anulación dice quién, cuándo y por qué; la aplicación escribe además el registro de auditoría `VOID`.
2. **FK `RESTRICT`** en todo el esquema: aunque se intentara borrar un vehículo, conductor o usuario, la base lo impide mientras tenga historial.
3. **DISPARADOR** tipo 1 en cada tabla protegida con anulación (el tipo 2 en las de solo inserción, § 10 y [`README.md`](README.md) § 9.3): una función `<tabla>_no_delete_fn()` (distingue `TG_OP`) y dos disparadores, `<tabla>_no_delete_trg` (`BEFORE DELETE ... FOR EACH ROW`) y `<tabla>_no_delete_truncate_trg` (`BEFORE TRUNCATE ... FOR EACH STATEMENT`, porque `TRUNCATE` no activa los de `DELETE`). El borrado es imposible incluso para un rol con permisos, también el propietario mientras no desactive los disparadores. La función es `SECURITY INVOKER` explícito con `SET search_path = pg_catalog, public` ([`README.md`](README.md) § 9.3).
4. **DISPARADOR** tipo 4, `BEFORE UPDATE`: una fila ya anulada no se modifica (la anulación es definitiva; "desanular" sería un registro nuevo).
5. **PRIVILEGIO** (`.claude/rules/stack/database.md` § 1, Roles): el rol de ejecución no tiene `DELETE` sobre las tablas protegidas, ni `UPDATE` sobre las de solo inserción, ni `TRUNCATE`, `REFERENCES` o `TRIGGER` sobre ninguna; en `vehicles_vehicle` y `vehicles_odometer_reading` solo tiene `UPDATE` por columnas (§ 3). Las migraciones usan el rol propietario. Una prueba de integración lo comprueba con `has_table_privilege` y `has_column_privilege` ([`README.md`](README.md) § 9.5).
6. **Unicidad y exclusión parciales** (`WHERE voided_at IS NULL`): un registro anulado no bloquea su reemplazo correcto.
7. **Gestor por defecto sin filtrar** (corrección del 2026-11-25, `database.md` § 1): `objects` devuelve todas las filas, también las anuladas, para que el historial, la auditoría y las FK no pierdan filas sin que se note. Los selectores filtran siempre con métodos explícitos del queryset (`.active()`, `.voided()`). La v1 proponía gestores o vistas que ocultaban las anuladas; queda descartado.

Las filas hijas sin columnas **[V]** propias (`maintenance_record_item`, `maintenance_part_line`) se consideran anuladas cuando lo está su registro padre.

## 6. Inspecciones finalizadas no se modifican sin autorización y trazabilidad (sección 6, regla 4) — DECLARATIVA + DISPARADOR + SERVICIO
1. **DECLARATIVA**: `inspections_inspection_finalized_chk` asegura que una inspección finalizada tiene `finalized_at` y `has_critical_findings`.
2. **DISPARADOR** tipo 5, `BEFORE UPDATE` en `inspections_inspection`, `inspections_inspection_answer` e `inspections_photo`. Si la inspección está `FINALIZED`, el `UPDATE` se rechaza salvo que:
   - sea una anulación completa y coherente (**[V]**), o
   - la fila cambie `last_amendment_id` a una enmienda **nueva** de `inspections_amendment` que referencie esa misma inspección (y esa misma respuesta, si es una respuesta).
   El `DELETE` ya lo impide el disparador tipo 1 (§ 5). Nombres: `inspections_inspection_finalized_lock_fn/_trg`, `inspections_inspection_answer_finalized_lock_fn/_trg` e `inspections_photo_finalized_lock_fn/_trg` ([`README.md`](README.md) § 9.3).
3. **SERVICIO**: añadir respuestas o fotos a una inspección finalizada (un `INSERT` en una tabla hija, que cruza tablas y no es del tipo 5) lo rechaza el servicio de `inspections`, salvo dentro del procedimiento de enmienda.
4. **DECLARATIVA**: `inspections_amendment` exige motivo, valores anteriores y nuevos y `authorized_by_id`; `UNIQUE (last_amendment_id)` en inspección y en respuesta impide reutilizar una enmienda para varios cambios.
5. **PRIVILEGIO + DISPARADOR** tipo 2: `inspections_amendment` es **tabla de solo inserción** (§ 5.1; `database.md` § 1): `fleet_app` solo tiene `INSERT` y `SELECT`; el disparador `inspections_amendment_append_only_trg` (`BEFORE UPDATE OR DELETE ... FOR EACH ROW`) e `inspections_amendment_append_only_truncate_trg` (`BEFORE TRUNCATE ... FOR EACH STATEMENT`), con la función `inspections_amendment_append_only_fn`, rechazan cualquier cambio, también del propietario mientras no desactive los disparadores. No lleva columnas **[V]**: una enmienda no se anula; un error se compensa con otra enmienda.
6. Resultado: modificar una inspección finalizada exige, en la misma transacción, insertar una enmienda autorizada y luego aplicar el cambio que ella describe. El historial de enmiendas, más `audit_log`, conserva qué cambió, quién lo pidió, quién lo autorizó y cuándo.
7. Transición `FINALIZED → DRAFT`: la rechaza el disparador tipo 5.

**Pendiente (P10, P24)**: qué permiso autoriza una enmienda y si el solicitante puede autorizarse a sí mismo.

## 7. Plantillas configurables y versionadas (sección 6) — DECLARATIVA + DISPARADOR + SERVICIO
- **Configurables sin código**: plantilla, versión, secciones y elementos son filas; añadir o cambiar un elemento es un dato, no una migración.
- **Una sola versión vigente**: `inspections_template_version_published_uniq`: `UNIQUE (template_id) WHERE status = 'PUBLISHED'`.
- **Versión publicada o retirada congelada** — DISPARADOR tipo 5 (corrección del 2026-11-25, `database.md` § 1, Disparadores, tipo 5): la inspección referencia la versión exacta y no copia los textos, así que la versión forma parte del historial de la inspección y se protege por el mismo motivo que una inspección finalizada. No es un sexto tipo. Cada tabla lleva una función y un disparador, `SECURITY INVOKER` y `SET search_path = pg_catalog, public`:
  - `inspections_template_version_published_lock_fn/_trg` (`BEFORE UPDATE OR DELETE ... FOR EACH ROW` en `inspections_template_version`): si `OLD.status = 'DRAFT'` admite el cambio (editar el borrador, publicarlo o borrarlo). Si `OLD.status` es `PUBLISHED` o `RETIRED`, **solo admite la transición `PUBLISHED → RETIRED`** (cambian solo `status` y las columnas de **[T]** y **[A]**); cualquier otro `UPDATE`, y todo `DELETE`, se rechaza con un error codificado (`TEMPLATE_VERSION_NOT_DRAFT`).
  - `inspections_template_section_published_lock_fn/_trg` y `inspections_template_item_published_lock_fn/_trg` (`BEFORE INSERT OR UPDATE OR DELETE ... FOR EACH ROW`): leen la versión de la fila (la del elemento, a través de su sección; en un `UPDATE` que cambie de sección o de versión, la anterior y la nueva) con `SELECT ... FOR SHARE` y rechazan `INSERT`, `UPDATE` y `DELETE` si la versión no está en `DRAFT`. El `FOR SHARE` evita la carrera con una publicación concurrente: si otra transacción está publicando la versión, el disparador espera y vuelve a leer el estado ya publicado. Si la versión ya no existe (se borró antes en la misma transacción, cosa que el disparador de la versión solo permite en borrador), el borrado se admite.
  - El borrado de un borrador completo lo hace Django hijo a padre (elementos, secciones y versión), porque emula `on_delete` en Python (`er-model.md`, política de `ON DELETE`): cada paso encuentra la versión en `DRAFT`.
  - **SERVICIO**: el servicio de configuración de plantillas bloquea la fila de la versión (`select_for_update`) al publicar o retirar y comprueba lo mismo antes de escribir para dar el mensaje accionable; el error del disparador se traduce por su código (§ 1).
  - Sustituye al "riesgo aceptado" de la versión anterior de este documento: una escritura directa en la base ya no puede alterar una versión publicada.
- **La inspección conserva su plantilla**: `inspections_inspection.template_version_id` es FK `RESTRICT` a la versión exacta; como la versión no se edita tras publicarse, los elementos que respondió el conductor son exactamente los que se ven después. No se copian textos.
- **Respuestas de la versión correcta** (SERVICIO, § 9): el elemento de cada respuesta pertenece a la versión de su inspección.
- **Iniciar con versión vigente** (SERVICIO): una inspección nueva usa la versión `PUBLISHED`; las ya iniciadas en borrador con una versión que luego se retira pueden finalizarse (P18).

## 8. Alertas sin duplicados y con un solo vínculo de dominio (sección 9) — DECLARATIVA + SERVICIO
- `alerts_alert_dedup_uniq`: `UNIQUE (dedup_key)`. La clave identifica el evento (tipo, objeto, nivel y ciclo; ver [`tables/08-notifications.md`](tables/08-notifications.md)).
- El evaluador inserta con `ON CONFLICT (dedup_key) DO NOTHING`: ejecutarlo dos veces, o dos procesos a la vez, no duplica alertas. Es la forma idempotente que exige `coding-standards.md` § 5.
- **Vínculo de dominio** (ISSUE-009): `alerts_alert` no tiene FK hacia los dominios. Cada `<app>_alert_link` tiene `UNIQUE (alert_id)` (como mucho un vínculo por tabla). Que una alerta tenga exactamente un vínculo en total cruza seis tablas de seis apps: lo garantiza el servicio, que escribe alerta y vínculo en la misma transacción (el vínculo solo si la alerta se creó en ella), y una consulta de consistencia (`src/database/scripts/`) busca alertas sin vínculo o con más de uno.
- `notifications_notification_uniq`: `UNIQUE (alert_id, recipient_id, channel)`: tampoco se duplica el aviso a una persona por un canal, aunque el envío se reintente.
- **Nada fijo en el esquema**: los umbrales (km antes del vencimiento, meses antes de vencer la licencia, porcentaje de vida de llanta) son filas de `alerts_alert_rule_threshold`, sin valores por defecto. Los ejemplos de la especificación (6/3/1 meses, 75 %, 90 %) no están en el esquema.

## 9. Reglas que cruzan tablas
Son validaciones que un `CHECK` no puede expresar. Desde el 2026-11-25 **ninguna lleva disparador** salvo la congelación de plantillas publicadas, que entra en el tipo 5 (§ 7). La v1 los proponía como defensa en profundidad; no están en la lista cerrada de `database.md` § 1 y duplicarían la regla en plpgsql. Las que se pudieron expresar como FK compuesta pasaron a ser declarativas: todas son de **coherencia de pertenencia** (`database.md` § 1, punto 1), con `UniqueConstraint (id, <padre>_id)` con nombre en el destino ([`README.md`](README.md) § 9.2).

| Regla | Tabla | Mecanismo |
|---|---|---|
| El tipo de la tarea realizada coincide con el de la tarea del plan que cumple | `maintenance_record_item` | **FK COMPUESTA** `maintenance_record_item_plan_item_type_fk` (antes, disparador propuesto) |
| La licencia renovada es del mismo conductor | `drivers_driver_license` | **FK COMPUESTA** `drivers_driver_license_renewal_fk` (antes, servicio) |
| El saldo de puntos es de una licencia del mismo conductor | `drivers_license_points_record` | **FK COMPUESTA** `drivers_license_points_record_license_fk` (hallazgo de code-reviewer) |
| La renovación de un documento es de la misma unidad y del mismo tipo | `documents_*_document` | **FK COMPUESTA** `..._renewal_fk` |
| La inspección de entrega o recepción es de la misma unidad y del propósito correcto | `assignments_assignment` | **FK COMPUESTA** `assignments_assignment_delivery_inspection_fk` y `..._return_inspection_fk` |
| La foto o la retención de un elemento es de la misma inspección | `inspections_photo`, `inspections_inspection_hold` | **FK COMPUESTA** `..._answer_fk` |
| La posición del montaje pertenece al esquema de la unidad (`tires_vehicle_tire_layout`) | `tires_tire_mount` | SERVICIO |
| No se monta una llanta retirada o en reparación; no se retira una llanta montada | `tires_tire_mount`, `tires_tire` | SERVICIO |
| Esquema de llantas compatible con el tipo y la configuración de la unidad | `tires_vehicle_tire_layout` | SERVICIO |
| El elemento de la respuesta pertenece a la versión de la inspección | `inspections_inspection_answer` | SERVICIO |
| El `purpose` de la inspección coincide con el de su plantilla | `inspections_inspection` | SERVICIO |
| `valid_until` obligatorio si el tipo de documento vence; el tipo aplica al tipo de la unidad; adjunto si el tipo lo exige | `documents_vehicle_document`, `documents_company_document` | SERVICIO |
| Lectura de enganche o desenganche del cabezal coherente con el enganche; regla de tipos activa al enganchar (§ 12) | `vehicles_coupling` | SERVICIO |
| Corrección o anulación de una lectura del cabezal que no deje negativo un tramo abierto; no se anula una lectura referenciada por un enganche vigente salvo en una `COUPLING_CORRECTION` (§ 3, "Anular una lectura de un cabezal"; § 13) | `vehicles_odometer_reading`, `vehicles_coupling` | SERVICIO con bloqueo de fila + consulta de consistencia de tramos negativos ([`tables/12-coupling.md`](tables/12-coupling.md)) |
| Una unidad no `DERIVED` nace con su lectura `INITIAL`, del mismo valor que `current_odometer_km`, en la transacción del alta (§ 3, punto 8) | `vehicles_vehicle`, `vehicles_odometer_reading` | SERVICIO + consulta de consistencia (unidad no `DERIVED` sin lectura vigente, o con `current_odometer_km` distinto de su última lectura vigente) |
| Un cambio de estado, una retención o una lectura tienen como mucho un origen; una alerta, exactamente un vínculo | tablas genéricas de `vehicles` y `alerts` | SERVICIO + consulta de consistencia ([`README.md`](README.md) § 15) |
| Validaciones de salida de una asignación (§ 2.3) | `assignments_assignment` | SERVICIO con bloqueo de fila |
| Plantillas publicadas inmutables (§ 7) | plantillas | **DISPARADOR** tipo 5 (no es una regla de servicio: se lista aquí porque cruza tablas) + SERVICIO para el mensaje |

Cada regla de SERVICIO tiene prueba de integración contra PostgreSQL real (nunca SQLite), y las que dependen de un bloqueo, prueba de concurrencia con dos transacciones.

## 10. Auditoría (sección 12) — SERVICIO + PRIVILEGIO + DISPARADOR
- **Contenido** (DECLARATIVA): `audit_log` tiene usuario (`actor_id`, `actor_username`), fecha y hora (`occurred_at`), tipo de operación (`action`), registro afectado (`entity_table`, `entity_id`), valores anteriores y nuevos (`old_values`, `new_values`, `jsonb`) e IP (`ip_address inet`, nula cuando no está disponible).
- **Atomicidad** (SERVICIO): el registro se escribe en la misma transacción que el cambio. No hay cambio sin auditoría ni auditoría de un cambio revertido.
- **Inmutabilidad**: PRIVILEGIO (el rol de ejecución solo tiene `INSERT` y `SELECT` sobre `audit_log`, `.claude/rules/stack/database.md` § 1, Roles) y DISPARADOR tipo 2: función `audit_log_append_only_fn()` (`SECURITY INVOKER` explícito, `SET search_path = pg_catalog, public`) con `audit_log_append_only_trg` (`BEFORE UPDATE OR DELETE ... FOR EACH ROW`) y `audit_log_append_only_truncate_trg` (`BEFORE TRUNCATE ... FOR EACH STATEMENT`).
- **Actor** (DECLARATIVA): `actor_username` `NOT NULL` y `audit_log_actor_chk` `(actor_id IS NULL) = (actor_username LIKE 'system:%')`: un proceso sin usuario lleva siempre `system:<tarea>` y un usuario real no puede figurar como proceso. `actor_id` es la excepción de actor (`settings.AUTH_USER_MODEL`, `PROTECT`; ARCHITECTURE regla 5). Ficha: [`tables/09-audit.md`](tables/09-audit.md).
- **Refuerzo por disparador de cobertura: descartado** (2026-11-25). La v1 proponía un disparador `AFTER INSERT OR UPDATE` en las tablas críticas que comprobara o escribiera la auditoría con `SET LOCAL app.user_id`. No está en la lista cerrada; la cobertura la aseguran el servicio y las pruebas de cada operación crítica (P26).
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
Fichas: [`tables/02-vehicles.md`](tables/02-vehicles.md), [`tables/11-catalogs.md`](tables/11-catalogs.md) y [`tables/12-coupling.md`](tables/12-coupling.md).

### 12.1 La unidad es coherente con su tipo
- **FK COMPUESTA** `vehicles_vehicle (unit_type_id, is_motorized) → vehicles_unit_type (id, is_motorized)`: la copia `is_motorized` de la unidad siempre coincide con su tipo, y un tipo con unidades no puede cambiar de motorizado a remolcado.
- **DECLARATIVA** sobre esa copia: motor y combustible si y solo si es motorizada (`vehicles_vehicle_motor_chk`); fuente del kilometraje `ODOMETER` si y solo si es motorizada (`vehicles_vehicle_distance_source_chk`); kilometraje propio nulo si y solo si es `DERIVED` (`vehicles_vehicle_distance_values_chk`).

### 12.2 Solo una unidad motorizada que puede remolcar actúa como cabezal
Cadena de FK compuestas, todas declarativas:
1. `vehicles_unit_type_coupling_rule` solo admite pares tipo motorizado → tipo remolcado (columnas constantes con `CHECK` y FK compuestas a `vehicles_unit_type (id, is_motorized)`).
2. `vehicles_coupling (towing_vehicle_id, towing_unit_type_id)` y `(towed_vehicle_id, towed_unit_type_id)` apuntan a `vehicles_vehicle (id, unit_type_id)`: el enganche lleva el tipo real de cada unidad.
3. `vehicles_coupling (towing_unit_type_id, towed_unit_type_id)` apunta al par de la regla.

Resultado: no puede existir un enganche cuyo cabezal sea una unidad remolcada, ni una combinación de tipos no configurada. Qué combinaciones se configuran es P55 (DB-15) y su legalidad, P62. Que la regla esté activa en el momento de enganchar es **SERVICIO** (desactivarla no invalida el historial). Que el kilometraje registrado coincida con la lectura del cabezal, también **SERVICIO** (§ 9). Si se puede enganchar una unidad retenida, fuera de servicio o dada de baja: **pendiente (P63, DB-13 parte 1)**.

### 12.3 Un remolcado no está enganchado a dos cabezales a la vez; sin solapes — DECLARATIVA
- Columna generada `coupling_period = tstzrange(coupled_at, uncoupled_at, '[)')`.
- `vehicles_coupling_towed_overlap_excl`: `EXCLUDE USING gist (towed_vehicle_id WITH =, coupling_period WITH &&) WHERE (voided_at IS NULL)`. Cubre a la vez "no a dos cabezales a la vez" y "sin solapes en el historial", también con registros atrasados y con transacciones concurrentes (la segunda falla con `23P01`).
- `vehicles_coupling_hitch_overlap_excl`: `EXCLUDE USING gist (towing_vehicle_id WITH =, hitch_position WITH =, coupling_period WITH &&) WHERE (voided_at IS NULL)`. Un cabezal no tiene dos unidades en la misma posición a la vez.
- **Uno o varios remolcados por cabezal (P55, DB-6)**: el esquema **no lo decide** (corrección del 2026-11-25: se retira el `CHECK (hitch_position = 1)`, que era un rechazo por defecto de una respuesta pendiente). Con un solo remolcado, el servicio solo usa la posición 1 y la exclusión anterior impide un segundo; con varios, el máximo por tipo de cabezal sería una columna nueva nula en `vehicles_unit_type`, comprobada por el servicio. Ninguna respuesta obliga a rehacer la tabla ni a migrar datos. Hasta la respuesta, el servicio no ofrece una segunda posición.

### 12.4 Sin borrado; corrección por anulación — DECLARATIVA + DISPARADOR + PRIVILEGIO
`vehicles_coupling` es tabla protegida (§ 5): bloque **[V]**, FK `RESTRICT`, sin `DELETE`. Un enganche erróneo se anula y se sustituye por el correcto en una transacción auditada como `COUPLING_CORRECTION`; la exclusión parcial deja sitio al correcto. Quién lo autoriza: P57.

## 13. Kilometraje de las unidades remolcadas — DECLARATIVA + SERVICIO
Ficha y fórmula: [`tables/12-coupling.md`](tables/12-coupling.md).

- **Una sola definición**: el selector `with_unit_km(at=None)` de `vehicles/selectors`, construido con el ORM, para el valor actual y para un instante pasado (corrección del 2026-11-25: sustituye a la vista `vehicles_unit_odometer`, `database.md` § 1). No se almacena ningún kilometraje derivado, así que no puede quedar desfasado ni contradecir a su origen.
- **Fuente de verdad**: lecturas propias (odómetro o hubodómetro) cuando la unidad las tiene; si no (`DERIVED`), los enganches. Que en una remolcada con hubodómetro mande la lectura propia es **SUPUESTO (P57)**.
- **No decrece por la operación normal**:
  - cada tramo cerrado suma `towing_km_at_uncoupling − towing_km_at_coupling >= 0` (`vehicles_coupling_order_chk`);
  - el tramo abierto crece con el cabezal, cuyo kilometraje es monótono (§ 3);
  - `derived_initial_km` no se edita fuera de una corrección.
- **Solo baja por corrección autorizada y auditada**, igual que el kilometraje de una motorizada (sección 3):
  - anulación o corrección de un enganche (`COUPLING_CORRECTION`);
  - corrección del punto de partida (`DERIVED_KM_BASE_CORRECTION`);
  - corrección a la baja o anulación de una lectura del cabezal durante un tramo abierto. **SERVICIO** con la fila del cabezal bloqueada: el tramo abierto nunca queda negativo; si se rechaza la corrección o la anulación o se exige corregir antes el enganche es **P57** (E3). La anulación tiene además la regla de la lectura referenciada por un enganche (§ 3, "Anular una lectura de un cabezal").
- **Tramos cerrados tras corregir el cabezal**: **SUPUESTO (P57)**, no se recalculan solos (usan los kilómetros guardados en el enganche); recalcularlos es una `COUPLING_CORRECTION`. El esquema admite cualquiera de las dos respuestas.
- **Consumidores**: llantas, planes de mantenimiento y reglas de alerta leen el kilometraje de toda unidad solo a través del selector, nunca `current_odometer_km` directamente. Las instantáneas que se guardan al registrar (`tires_tire_mount.mounted_odometer_km`, `maintenance_record.odometer_km`) son del kilometraje de la unidad intervenida.
- **Pendiente (DB-12 ↔ P5, P45 y P57)**: instalación, avería o sustitución de un hubodómetro u odómetro.

## 14. Licencias: categorías y puntos (`docs/PROJECT.md`) — DECLARATIVA + FK COMPUESTA + SERVICIO
Fichas: [`tables/06-drivers.md`](tables/06-drivers.md) y [`tables/07-assignments.md`](tables/07-assignments.md).
- **Categorías configurables** (`drivers_license_category`, precarga C, E y G) y **correspondencia configurable** tipo de unidad + PBV → categorías (`assignments_license_category_rule`, en `assignments` porque cruza `vehicles` y `drivers`). `assignments_license_category_rule_overlap_excl` impide declarar la misma categoría dos veces para tramos de peso que se cruzan en un mismo tipo; `weight_range` es una columna generada con límites `(]` ("más de" exclusivo, "hasta" inclusivo), que coinciden con la redacción "hasta 3,5 t" / "más de 3,5 t" (P7). La tabla no se precarga hasta que el usuario la valide (P7).
- **Validación en la asignación** (§ 2.3): la licencia vigente debe tener al menos una categoría permitida. SERVICIO (política de elegibilidad). Unidad sin regla: **pendiente (DB-8 parte 2 ↔ P7)**, el esquema no decide.
- **Vigencia**: `expires_on` se registra desde la licencia; los 5 años son una precarga de `core_setting` para proponer la fecha, no un `CHECK`. Historial de renovaciones: cadena `renewal_of_id` única y del mismo conductor (FK compuesta), más `superseded_at` con una sola licencia actual por conductor (`drivers_driver_license_current_uniq`).
- **Puntos**: historial de saldos (`drivers_license_points_record`), uno por conductor y día no anulado, saldo `>= 0`, licencia del mismo conductor (FK compuesta); el máximo (30 en la precarga) lo valida el servicio con `core_setting`. Umbrales de alerta configurables (`offset_unit = 'POINTS'`). Efecto sobre la asignación: **pendiente (DB-9 ↔ P51)**; el esquema no impone ninguna opción.

## 15. Documentos legales (`docs/PROJECT.md`) — FK COMPUESTA + DECLARATIVA + SERVICIO
Ficha: [`tables/10-documents.md`](tables/10-documents.md).
- **Nivel correcto**: FK compuesta `(document_type_id, document_level) → documents_document_type (id, level)` con `document_level` constante en cada tabla: un documento de empresa usa un tipo `COMPANY`, uno de unidad un tipo `UNIT`, y las filas de aplicabilidad por tipo de unidad y las excepciones por unidad solo existen para tipos `UNIT`.
- **Un documento actual por tipo** (empresa) y **por unidad y tipo**: únicas parciales `WHERE superseded_at IS NULL AND voided_at IS NULL`. Renovaciones como historial (`renewal_of_id` único, del mismo tipo y de la misma unidad por FK compuesta).
- **Exigibilidad** configurable: tipo (`is_mandatory`), tipos de unidad a los que aplica y excepción por unidad (certificado MTOP solo para la unidad que excede la Tabla). Se calcula en la consulta del evaluador; no se almacena.
- **Adjunto obligatorio** si el tipo lo exige: SERVICIO, en la transacción de alta o renovación.
- **Sin bloqueo**: un documento vencido o que falta genera la alerta `DOCUMENT_PENDING` (sujeto `VEHICLE` o `COMPANY`) y nada más (`CHANGE:p34-p18-docs-legales-offline`). Ninguna restricción, disparador ni retención depende de documentos.

## 16. Resumen
| Regla de la especificación | Garantía en la base | Depende de |
|---|---|---|
| Camión sin asignaciones simultáneas | Exclusión GiST (firme) | — |
| Conductor sin asignaciones solapadas | Exclusión GiST | P20 (alcance de "incompatible") |
| No asignar fuera de servicio / retenido / licencia vencida o sin la categoría | Servicio con bloqueo de fila (política de elegibilidad); sin disparador | P3, P7, P10, P17, P44, P60; DB-8 (P7, P53) |
| Kilometraje no retrocede salvo corrección autorizada | `CHECK` (firme) + disparador de kilometraje + privilegio por columna | P5 |
| Una llanta, una posición; una posición, una llanta | Dos exclusiones GiST (firme) | P13 |
| Historial de llantas sin pérdida | Montajes y eventos protegidos con anulación (tipos 1 y 4, § 5.1: sin `DELETE`; un error se anula y un montaje solo se cierra), FK únicas (firme) | P14 |
| Alertas sin duplicados, un vínculo por alerta | `UNIQUE (dedup_key)` y `UNIQUE (alert_id)` por vínculo (firme) + servicio | P23 (reapertura) |
| Sin borrado físico; anulación con quién, cuándo y por qué | `CHECK` [V] con `IS NOT NULL` y FK `RESTRICT` (firme) + disparadores tipo 1 y 4 + privilegios | Fase 2 (roles) |
| Inspección finalizada inmutable salvo enmienda autorizada | Disparador tipo 5 + `CHECK` y únicas (firme) + servicio para inserciones | P10, P24 |
| Plantillas versionadas; la inspección conserva su versión | FK a versión y única parcial (firme) + disparador tipo 5 sobre versión, secciones y elementos | P18 |
| Enmiendas, cambios de estado y vínculos sin edición | Tablas de solo inserción: privilegios `INSERT`/`SELECT` + disparador tipo 2 (§ 5.1) | — |
| Planes por vehículo o modelo; intervalos y umbrales configurables | Arco exclusivo interno y `CHECK` sin valores por defecto (firme) | P8, P9 |
| Auditoría completa | Columnas (firme) + servicio + privilegios y disparador tipo 2 | P26 |
| Unidad coherente con su tipo (motorizada o remolcada) | FK compuesta + `CHECK` (firme) | — |
| Solo una motorizada que puede remolcar es cabezal | Cadena de FK compuestas (firme) | P55 (DB-15, precarga de reglas), P62 |
| Remolcado sin dos cabezales a la vez ni solapes | Exclusión GiST (firme) | P55 (DB-6, uno o varios por cabezal; el esquema admite ambos) |
| Kilometraje derivado no decreciente salvo corrección auditada | `CHECK` de tramos (firme) + selector sin datos derivados + servicio | P5, P57 (DB-12) |
| Categorías de licencia por tipo y peso, configurables | Exclusión GiST sobre tramos de peso (firme) + servicio | P7, P53 (DB-8) |
| Puntos de licencia con alerta | Historial con `CHECK`, FK compuesta y única parcial (firme); umbrales configurables | P51 (DB-9), P52 (DB-10) |
| Documentos de empresa y de unidad con renovaciones; vencido solo alerta | FK compuestas de nivel y de renovación + únicas parciales (firme) | Campos y antelación (`docs/PROJECT.md`) |
