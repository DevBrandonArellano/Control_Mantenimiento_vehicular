# Supuestos y preguntas que condicionan el esquema

> Propuesta v1 (TASK-004, 2026-11-16), actualizada el 2026-11-24 con las decisiones del usuario `CHANGE:docs-sppat-en-lugar-de-soat`, `CHANGE:p34-p18-docs-legales-offline` y `CHANGE:flota-quito-remolques`, y el 2026-11-25 con la numeración definitiva de TASK-002.
> **Fuente única de preguntas**: la sección 7 de `project-management/tasks/TASK-002.md`. Es el texto que responde el usuario, con sus opciones y recomendaciones. Este documento **solo** explica cómo afecta cada pregunta al esquema y qué hace el diseño mientras no hay respuesta. Las preguntas que surgieron del diseño de datos (DB-n) se conservan con su número, pero cada una remite a su Pn equivalente (tabla 7.3 de TASK-002) y aquí solo queda su impacto en el esquema.
> Criterio aplicado: ninguna respuesta se supone en silencio. Cada punto está en una de tres situaciones: **cabe** (el esquema admite las respuestas razonables sin cambios), **SUPUESTO** (el esquema toma una opción provisional, reversible con un cambio compatible) o **no modelado** (se añade solo si el usuario lo confirma). Las reglas de seguridad operativa ([SO] en TASK-002) nunca tienen supuesto en el esquema.

## Las que más condicionan el esquema
Ordenadas por impacto. Conviene responderlas antes de crear las tablas del hito correspondiente.

| Pregunta | Por qué condiciona tanto | Hito |
|---|---|---|
| **P5** Kilometraje "confirmado", fuentes, corrección | Define el disparador de kilometraje, del que dependen mantenimiento preventivo, llantas y asignaciones | 03 |
| **P55 / P57 / P63** Remolcados por cabezal; kilometraje derivado; estado al enganchar | Uso de `hitch_position`, precarga de reglas de enganche, fuente del kilometraje de las remolcadas y validaciones del enganche. El esquema admite cualquier respuesta | 03 |
| **P24 / P25** Roles fijos o configurables; autenticación | El modelo de usuario y los roles se crean en la primera migración y cambiarlos después es caro | 03 |
| **P26** Operaciones críticas auditadas | Define qué operaciones llevan auditoría obligatoria | 03 |
| **P8 / P9** Planes por km, tiempo u horas; precedencia vehículo/modelo; próximo/pendiente/vencido | Estructura de planes, unicidad de planes activos y umbrales de alerta | 04 |
| **P13 / P14** Esquema de posiciones, bodega, reencauche | Estructura de llantas y cálculo de vida útil acumulada | 04 |
| **P23** Estados de alerta, responsable, reapertura | Ciclo de la alerta y alcance de la clave de deduplicación | 04 |
| **P10 / P17** Qué es crítico; bloqueo automático o del Supervisor | Cuándo se crea una retención y, por tanto, cuándo se bloquea una asignación | 05 |
| **P19** Conductor como usuario; varias licencias | Nulabilidad de `drivers_driver.user_id` y unicidad de la licencia actual | 05 |
| **P20** Flujo de asignación, asignaciones futuras, incompatibilidad | Estados de la asignación y restricciones de exclusión adicionales | 06 |
| **P7 / P53** Correspondencia de categorías, equivalencias, conjuntos enganchados | Política de elegibilidad; posible tabla de equivalencias | 05–06 |
| **P54** Condición del remolcado y salida del cabezal | Política de elegibilidad de la asignación | 06 |

## Contexto operativo
- **P1. Vías públicas.** Resuelta por el usuario el 2026-11-16: sí circulan. Consecuencias: `vehicles_vehicle.plate` es `NOT NULL` y único; entra la documentación legal. **SUPUESTO**: toda unidad, también las remolcadas, tiene placa (si hay unidades en trámite, la placa pasa a nula con único parcial).
- **Documentación legal** (P30, P31, P34, P61). Decidido por el usuario el 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`, `CHANGE:flota-quito-remolques`): catálogo configurable de tipos de documento con nivel empresa o unidad, precargado con la lista de `docs/PROJECT.md`; SPPAT en lugar de SOAT (`CHANGE:docs-sppat-en-lugar-de-soat`); un vencido **solo alerta y no bloquea** la asignación. Modelado en [`tables/10-documents.md`](tables/10-documents.md). **Pendiente** (P30): campos de cada documento y antelación de las alertas (caben sin cambios: columnas comunes y umbrales por tipo). **A verificar** (P62): si la AMT revisa los semirremolques por separado y la vigencia del certificado del MTOP.
- **P2. Tipos de equipo, sedes, volumen.** Tipos de equipo decididos por el usuario el 2026-11-24 (`CHANGE:flota-quito-remolques`): flota mixta con catálogo `vehicles_unit_type` (camión rígido, tractocamión, semirremolque, remolque, volqueta) y una sola planta en Quito. Sedes: **SUPUESTO** una; si hay varias, `core_site` y una FK en unidad, conductor y usuario (cambio compatible, pero toca autorización por sede). Volumen: escenario provisional en [`README.md`](README.md) § 12.
- **P62. Normativa vigente.** **Cabe**: tipos de unidad, configuraciones MTOP, categorías y tipos de documento son catálogos editables; lo que no está verificado se precarga vacío o marcado "a verificar".

## Vehículos y kilometraje
- **P3. Estados que permiten asignar.** **Cabe**: el esquema no impone ninguno; `OUT_OF_SERVICE` (explícito en la sección 8) lo aplica la política de elegibilidad del servicio. El resto lo aplicará el servicio según la respuesta.
- **P4. Transiciones y estados automáticos.** **Cabe**: no hay transiciones en el esquema; `vehicles_vehicle_status_change` registra todas, y el registro que provoca un cambio (asignación, mantenimiento) guarda su FK. **SUPUESTO**: `operational_status` almacenado (no derivado).
- **P5. Kilometraje confirmado.** **SUPUESTO**: columnas `is_confirmed`, `confirmed_by_id` y lista de fuentes (`INITIAL`, `MANUAL`, `ASSIGNMENT_START`, `ASSIGNMENT_END`, `INSPECTION`, `MAINTENANCE`, `COUPLING`, `UNCOUPLING`, `CORRECTION`). Si toda lectura nace confirmada, las columnas de confirmación se rellenan al insertar; si hay confirmación posterior, se añaden las piezas del disparador y de los privilegios marcadas en [`integrity.md`](integrity.md) § 3. Pendiente también: lecturas con fecha anterior a la última (hoy "última" es por orden de registro, `id`; el selector `with_unit_km(at=T)` ordena por `recorded_at` y coincide con `at=None` mientras `recorded_at` siga el orden de registro, [`tables/12-coupling.md`](tables/12-coupling.md)), quién autoriza correcciones, cambio de odómetro (DB-12). **Ya no pendiente** (regla de stack de TASK-001): anular la última lectura recalcula el valor desde la lectura vigente anterior, y anular la única vigente se rechaza ([`integrity.md`](integrity.md) § 3).
- **P6. Horómetro.** **No modelado**. Si se confirma: tabla `vehicles_hour_meter_reading` paralela a la de kilometraje (mismas reglas), `current_engine_hours` en el vehículo e `interval_engine_hours` en la tarea de plan. Cambio compatible.
- **P7. Categoría de licencia de la unidad.** Correspondencia decidida por el usuario el 2026-11-24: configurable por tipo de unidad y peso (`assignments_license_category_rule`, [`tables/07-assignments.md`](tables/07-assignments.md)); la columna `vehicles_vehicle.required_license_category_id` de la v1 se retira. **Sigue pendiente**: la tabla vigente (no se precarga hasta que el usuario la valide), si los límites de peso son inclusivos (cabe: constructor de la columna generada), si una categoría habilita las inferiores (equivalencias, `drivers_license_category_coverage`, **no modelado**) y qué pasa con una unidad sin regla (DB-8 parte 2).
- **P35. Baja, unidades del peso y código MTOP.** Ver DB-1, DB-2 y DB-14.
- **P57. Kilometraje derivado** [SO]. **Cabe** cualquier respuesta con `distance_source` y el selector único ([`tables/12-coupling.md`](tables/12-coupling.md)). Marcados como **SUPUESTO ligado a P57**: que la lectura propia prevalezca en una remolcada con hubodómetro y que los tramos cerrados no se recalculen solos al corregir el cabezal. Admitido sin decidir: enganche de duración cero (`vehicles_coupling_order_chk` usa `>=`), coherencia del kilometraje declarado con las lecturas del cabezal, autorización de las correcciones de enganche.
- **P63. Estado y retención al enganchar** [SO]. **Cabe**: ninguna restricción ni disparador lo decide; lo aplicará el servicio de enganche según la respuesta (DB-13 parte 1).

## Mantenimiento
- **P8. Planes por km, tiempo u horas; precedencia.** **SUPUESTO**: `interval_km` e `interval_days`, ambos opcionales con al menos uno; vence lo primero que se cumpla; un plan activo por vehículo y uno por modelo; para un mismo tipo, la tarea del plan del vehículo prevalece sobre la del modelo. Pendiente: punto de partida sin ejecución previa.
- **P9. Próximo, pendiente, vencido; bloqueo.** **Cabe**: niveles configurables en `alerts_alert_rule_threshold` (unidad `KM` o `DAYS`, positivos antes, negativos después). Bloqueo por mantenimiento vencido: **no modelado** (sería una comprobación de la política de elegibilidad y, si crea retenciones, el origen `MAINTENANCE` con su vínculo en `maintenance`).
- **P11. Flujo de estados, talleres, repuestos.** **SUPUESTO**: estados `SCHEDULED`, `IN_PROGRESS`, `COMPLETED` (si no hay flujo, todo nace `COMPLETED`); taller como catálogo `maintenance_provider`; técnico y repuestos como texto libre; varias tareas por registro. Inventario de repuestos: **no modelado**. El taller de una reparación de llanta es texto en `tires_tire_event.repair_shop_name`, porque `tires` no puede apuntar a `maintenance` (ver [`tables/04-tires.md`](tables/04-tires.md)).
- **P12. Garantía por km, IVA, adjuntos.** **SUPUESTO**: `maintenance_warranty.km_limit` opcional; `tax_amount` opcional con total generado. Ver DB-3.

## Llantas
- **P13. Esquema de posiciones, repuestos, bodega.** **SUPUESTO**: esquema de posiciones asignado a cada unidad en `tires_vehicle_tire_layout`, posiciones de repuesto (`is_spare`), llanta en bodega = activa sin montaje abierto. Si el esquema debe venir sugerido por el modelo, la sugerencia vive en `tires` (`tires_vehicle_model_tire_layout`), nunca como FK de `vehicles` hacia `tires`. Ver DB-4.
- **P14. Vida acumulada, reencauche, labrado, bloqueos.** **Cabe** la llanta que cambia de unidad (montajes en varias unidades; propuesta: la vida consumida suma todos los montajes). **No modelado**: reencauche (`tires_tire_life_cycle`), profundidad de labrado (`tread_depth_mm` en el evento), bloqueo al alcanzar el límite. Si las llantas de repuesto cuentan desgaste: pendiente.

## Inspecciones
- **P10. Criticidad y bloqueo.** **SUPUESTO**: criticidad configurable por elemento (`is_safety_critical`, sin valor por defecto) aplicada a `DEFECTIVE`; la respuesta guarda `is_critical` calculado en su momento. **Cabe** el bloqueo automático o manual (`vehicles_vehicle_hold.placed_by_id` nulo o no, con su vínculo en `inspections_inspection_hold`).
- **P15. Conductor o camión.** **Cabe**: la inspección es de la unidad y registra el usuario que la realiza; el conductor sale de la asignación (entrega y recepción) o de `drivers_driver.user_id`. Si hace falta un conductor distinto de quien la realiza, se necesita la dependencia `drivers → inspections` (decisión de `software-architect`) y vuelve `driver_id`. Ver DB-5.
- **P16. Semana calendario o móvil.** **Cabe**: `period_start` lo calcula la aplicación según `core_setting`.
- **P17. "Inspección crítica pendiente".** **Cabe** cualquiera de las dos lecturas: hallazgo sin liberar = retención abierta; inspección no hecha = ausencia de fila para la semana. Qué bloquea la asignación lo decide el usuario.
- **P18. Fotos y versionado.** Versionado de plantillas: **resuelto por diseño** (versiones que no se editan tras publicarse). Conectividad: decidida por el usuario el 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`), todas las operaciones requieren conexión al servidor; `client_request_id` se mantiene solo para que un reenvío no duplique la inspección ni la foto. **SUPUESTO**: foto obligatoria configurable por elemento. Plantillas por tipo de unidad: **modelado** (`inspections_template.unit_type_id`); por modelo: **no modelado** (ampliación prevista).
- **P36. Defectos, novedades y mantenimiento.** **No modelado**: vincularlos une módulos del mismo nivel y su dirección la fija un ADR (`docs/ARCHITECTURE.md`, regla 2 de dependencias).

## Conductores
- **P19. Conductor como usuario; varias licencias; estado laboral; puntos y exámenes.** **SUPUESTO**: `user_id` opcional y único; una licencia actual por conductor con varias categorías (N:M) e historial de renovaciones encadenado; estado laboral como catálogo. Puntos: decididos por el usuario el 2026-11-24 (30 iniciales, alerta por umbral configurable), modelados como historial de saldos (DB-10). Exámenes médicos: **no modelados** (serían documentos del conductor).
- **P51 y P52. Puntos de licencia.** Ver DB-9 y DB-10.

## Asignaciones y novedades
- **P20. Incompatibilidad, asignaciones futuras, flujo, autoautorización.** **SUPUESTO**: estados `REQUESTED → AUTHORIZED → IN_PROGRESS → RETURNED` y `CANCELLED`; "incompatible" = uso solapado del mismo conductor; las solicitudes y autorizaciones sin salida no ocupan el camión. **No modelado**: exclusiones sobre periodos programados, autorización e inspección de entrega obligatorias para salir y prohibición de autoautorizar (`CHECK` que se añadirían).
- **P21. Combustible, cargas, novedades.** **SUPUESTO**: nivel de combustible en porcentaje del tanque. Cargas de combustible y consumo: **no modelados** (serían una tabla de `assignments` o de `vehicles` según si la carga se liga a la asignación; si se liga, en `assignments`, porque `vehicles` no puede apuntar hacia arriba). Novedades: entidad **provisional** `incidents_incident` con estados supuestos.
- **P53 y P54. Conjuntos enganchados.** Ver DB-7, DB-8 y DB-13.

## Alertas
- **P22. Correo real, SMTP.** **Cabe**: `notifications_notification.channel` admite `EMAIL` y `WHATSAPP` sin cambios de esquema; la cola de envío tiene su índice.
- **P23. Estados, responsable, resolución, escalamiento, destinatarios, frecuencia.** **SUPUESTO**: `OPEN`, `ACKNOWLEDGED`, `RESOLVED`, `DISMISSED`; resolución manual o automática; clave de deduplicación única global (un evento nunca se repite). Destinatarios: `notifications_alert_rule_recipient` (Fase 7). Escalamiento: **no modelado**.

## Roles, autenticación y auditoría
- **P24. Roles fijos o configurables, varios por usuario.** **Cabe**: grupos de Django (configurables, N:M). Si son fijos y únicos, se añade `UNIQUE (user_id)` en `users_user_groups`. Permisos no asignados en la especificación (llantas, plantillas, kilometraje): son permisos personalizados que se asignan a roles por datos.
- **P25. Autenticación, contraseñas, 2FA, directorio.** **Cabe** en parte: el modelo de usuario propio admite campos adicionales; tablas de sesión, tokens o 2FA las fija TASK-001. Si el inicio de sesión es por correo, `email` pasa a obligatorio y único.
- **P26. Operaciones críticas, retención, consulta.** **Cabe**: `audit_log` es genérica. Retención: purga por fecha apoyada en el índice BRIN; particionado solo si hace falta.

## Dashboard, reportes y no funcionales
- **P27. Disponibilidad de flota.** **Cabe**: `vehicles_vehicle_status_change` permite calcular el tiempo en cada estado por periodo, cualquiera que sea la fórmula elegida.
- **P28. Servidor, respaldos, carga inicial.** **Cabe**: el esquema no depende del servidor. Respaldo: base y volumen de adjuntos juntos; `sha256` permite verificar la restauración recorriendo las tablas de adjuntos. Carga inicial desde hojas de cálculo: requeriría registrar lecturas iniciales (`source = 'INITIAL'`), enganches históricos y ejecuciones históricas de mantenimiento; se diseñará con los datos reales.
- **P59. Archivos.** **Cabe**: formatos, tamaño y retención son configuración; el esquema solo exige `size_bytes > 0`.

## Preguntas DB-n del diseño de datos: equivalencia e impacto en el esquema
Ninguna DB-n se borra. Su texto, opciones y recomendación están en la P equivalente de TASK-002 (tabla 7.3); aquí solo queda qué hace el esquema.

| Id | Pregunta equivalente en TASK-002 | Impacto en el esquema | Situación del esquema |
|---|---|---|---|
| DB-1 | P35 (baja definitiva de la unidad) | Un sexto estado `DECOMMISSIONED` en `vehicles_vehicle_status_chk` o una columna de fecha de baja; ambos compatibles | No modelado |
| DB-2 | P35 (unidad de la capacidad de carga y del peso) | Nombre y unidad de `load_capacity_kg` y `gross_vehicle_weight_kg` | SUPUESTO: kg |
| DB-3 | P12 (IVA desglosado) | `tax_amount` nulo y `total_cost` generado; si el IVA no se registra, la columna queda siempre nula | SUPUESTO: desglose opcional |
| DB-4 | P13 (esquema de posiciones por modelo o por unidad) | `tires_vehicle_tire_layout` por unidad; una sugerencia por modelo sería otra tabla de `tires` | SUPUESTO: por unidad |
| DB-5 | P15 y P16 (varias inspecciones semanales en la misma semana) | Sin unicidad por unidad y semana; añadirla es un `UNIQUE` parcial | SUPUESTO: se admiten varias |
| DB-6 | P55 (remolcados por cabezal) | `hitch_position` sin `CHECK = 1`; máximo por tipo de cabezal como columna nula futura en `vehicles_unit_type` | Pendiente; el esquema admite cualquier respuesta |
| DB-7 | P53 (si se asigna el remolcado) | Con "sí", tabla `assignments_assignment_unit`; con "no", nada (se deduce del enganche) | Pendiente; el esquema actual cubre "no" sin cambios y "sí" con una tabla nueva |
| DB-8 parte 1 | P53 (y P7) (qué unidades se comprueban para la categoría) | Ninguno: es política de `assignments/domain`; las filas de remolcadas en la correspondencia solo tienen efecto con "también las enganchadas" | Pendiente [SO]; el esquema no decide |
| DB-8 parte 2 | P7 (unidad sin fila en la correspondencia) | Ninguno: ni disparador ni restricción rechazan o permiten | Pendiente [SO]; el esquema no decide |
| DB-9 | P51 (puntos bajos y asignación) | Ninguno: cualquier opción es una comprobación de la política de elegibilidad | **Pendiente (P51); el esquema no impone ninguna de las dos** (ni "solo alerta" ni bloqueo están aprobados) |
| DB-10 | P52 (fuente y límites del saldo) | `drivers_license_points_record` como historial de saldos (decisión de diseño); `license_id` opcional por si los puntos se conservan al renovar | SUPUESTO de diseño: historial de saldos |
| DB-11 | P56 (inspección semanal de las remolcadas) | `inspections_template.unit_type_id` cubre "inspección propia"; "con el cabezal" sería `coupling_id` nulo en la inspección | SUPUESTO provisional: inspección propia |
| DB-12 | P5 (motorizadas, fuera de una asignación), P45 (durante una asignación) y P57 (hubodómetro) | Con instrumento y desfase: tabla `vehicles_distance_meter` y FK nula en la lectura (cambio compatible); con corrección, nada. **Pregunta añadida**: ¿puede una remolcada pasar de `DERIVED` a `HUBODOMETER` (se le instala uno) o al revés? Hoy no se puede: el paso exige escribir `current_odometer_km` junto con `distance_source` (`vehicles_vehicle_distance_values_chk`), y `fleet_app` no tiene privilegio sobre esa columna derivada ([`tables/02-vehicles.md`](tables/02-vehicles.md)). Si el usuario lo admite, **cambia la regla de stack** (`database.md` § 1: lista cerrada de `UPDATE` por columnas, o un punto de entrada del tipo 3 que fije el valor inicial), con su aprobación | No modelado; el paso `DERIVED` ↔ `HUBODOMETER` está rechazado por privilegios hasta la respuesta |
| DB-13 parte 1 | P63 (estado y retención al enganchar) | Ninguno: validación del servicio de enganche | Pendiente [SO]; el esquema no decide |
| DB-13 parte 2 | P54 (condición del remolcado y salida del cabezal) | Ninguno: política de elegibilidad | Pendiente [SO]; el esquema no decide |
| DB-14 | P35 (código MTOP propio o del conjunto) | `vehicles_axle_configuration.scope` y `vehicles_coupling.combination_configuration_id` admiten ambas | Cabe cualquiera de las dos |
| DB-15 | P55 (qué tipos remolcan a cuáles) | Filas de `vehicles_unit_type_coupling_rule`; la precarga propuesta no se carga hasta la respuesta | Pendiente; precarga propuesta sin cargar |

## Decisiones de arquitectura
Resueltas por TASK-001 (`docs/ARCHITECTURE.md` y `.claude/rules/stack/database.md`, commit `650b1a1`, pendientes de aprobación del usuario al integrar TASK-001) y ya aplicadas en este diseño:
- FK compuestas por `RunSQL`, sin `DEFERRABLE`, con prueba de presencia ([`README.md`](README.md) § 9.2).
- Disparadores: solo los cinco tipos de la lista cerrada, por `RunSQL`, sin `django-pgtrigger` ([`README.md`](README.md) § 9.3).
- Kilometraje derivado como selector único, sin vista ([`tables/12-coupling.md`](tables/12-coupling.md)).
- Roles de base de datos separados (`fleet_owner`, `fleet_app`, `fleet_odometer_writer`), `UPDATE` por columnas en `vehicles_vehicle` y `vehicles_odometer_reading` y única función `SECURITY DEFINER` del kilometraje ([`README.md`](README.md) § 9.5, ISSUE-021); extensión `btree_gist`.
- Tablas de solo inserción con el disparador tipo 2 ([`integrity.md`](integrity.md) § 5.1).
- Inmutabilidad de las plantillas de inspección publicadas o retiradas con el disparador tipo 5 ([`integrity.md`](integrity.md) § 7).
- Apps, prefijos, ubicación de los catálogos y vínculos entre módulos ([`README.md`](README.md) § 15).

Escaladas a `software-architect` (no se modelan hasta su decisión):
- Taller de una reparación de llanta: `tires` no puede apuntar a `maintenance_provider` (mismo nivel).
- Conductor responsable de una inspección distinto de quien la realiza (P15): requeriría `drivers → inspections`.
- Vínculo entre novedades, inspecciones y mantenimiento (P36): ADR.
