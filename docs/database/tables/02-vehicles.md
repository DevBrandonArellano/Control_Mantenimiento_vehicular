# Dominio 2 — Unidades (vehículos) y kilometraje

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 2. Reglas de integridad: [`../integrity.md`](../integrity.md) § 2, § 3, § 12 y § 13.
> Sección 3 de la especificación y flota mixta de `docs/PROJECT.md` (decisión del usuario del 2026-11-24, `CHANGE:flota-quito-remolques`). Fase 3 (MILESTONE-03). **App `vehicles`**: depende de `core`, `audit`, `users` y `alerts`; ninguna FK de esta app apunta a un módulo superior ni a uno del mismo nivel ([`../README.md`](../README.md) § 15).
> **Unidad = `vehicle`**: cada unidad de la flota, motorizada (camión rígido, tractocamión, volqueta) o remolcada (semirremolque, remolque), es una fila de `vehicles_vehicle` con su placa, documentos, llantas, plan de mantenimiento e inspecciones. Los identificadores conservan la palabra `vehicle` (ver [`../README.md`](../README.md) § 14). Historial de enganche y kilometraje derivado: [`12-coupling.md`](12-coupling.md).
> Catálogos de esta app (`vehicles_unit_type`, `vehicles_axle_configuration`, `vehicles_vehicle_brand`, `vehicles_vehicle_model`, `vehicles_fuel_type`): fichas en [`11-catalogs.md`](11-catalogs.md), que reúne los catálogos de bloque **[C]** de todas las apps.
> Corrección del 2026-11-24 (ISSUE-009): el esquema de llantas de la unidad pasa a `tires` (`tires_vehicle_tire_layout`); los cambios de estado y las retenciones ya no guardan FK hacia su origen: la guarda el registro superior que los provoca (`docs/ARCHITECTURE.md`, "Vínculos entre módulos").

## `vehicles_unit_type_coupling_rule`
Qué tipo de unidad motorizada puede remolcar a qué tipo de unidad remolcada (configurable). Es lo que define qué unidades "pueden remolcar" y, por tanto, actuar como cabezal. Se queda en `vehicles` porque solo la usa el enganche (`vehicles_coupling`).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `towing_unit_type_id` | `bigint` | NO | | Tipo del cabezal. FK simple a `vehicles_unit_type` y FK compuesta (ver abajo) |
| `towing_is_motorized` | `boolean` | NO | `true` | Columna constante (`CHECK`), parte de la FK compuesta |
| `towed_unit_type_id` | `bigint` | NO | | Tipo de la unidad remolcada. FK simple y FK compuesta |
| `towed_is_motorized` | `boolean` | NO | `false` | Columna constante (`CHECK`), parte de la FK compuesta |
| `is_active` | `boolean` | NO | `true` | Una regla en uso no se borra: se desactiva |
| `notes` | `text` | SÍ | | |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `vehicles_unit_type_coupling_rule_constants_chk`: `towing_is_motorized AND NOT towed_is_motorized`.
  - `vehicles_unit_type_coupling_rule_towing_fk`: `FOREIGN KEY (towing_unit_type_id, towing_is_motorized) REFERENCES vehicles_unit_type (id, is_motorized)` `RESTRICT`. **Solo un tipo motorizado puede ser cabezal.**
  - `vehicles_unit_type_coupling_rule_towed_fk`: `FOREIGN KEY (towed_unit_type_id, towed_is_motorized) REFERENCES vehicles_unit_type (id, is_motorized)` `RESTRICT`. **Solo un tipo remolcado se engancha.**
  - `vehicles_unit_type_coupling_rule_pair_uniq`: `UNIQUE (towing_unit_type_id, towed_unit_type_id)`. Destino de la FK compuesta de `vehicles_coupling`.
- Las FK compuestas se crean con `migrations.RunSQL` según las condiciones de [`../README.md`](../README.md) § 9.2 (FK simple y `UniqueConstraint` destino declarados en el modelo, nombre explícito, `reverse_sql`, `NOT DEFERRABLE`, prueba de presencia en `pg_constraint`).
- **Precarga propuesta, no aprobada (DB-15, P55)**: `TRACTOR_TRUCK → SEMITRAILER` y `RIGID_TRUCK → TRAILER` (configuración `2R2`). La migración de datos no la carga hasta que el usuario la confirme. Si una volqueta remolca, se añade una fila.

## `vehicles_vehicle`
Ficha de cada unidad, motorizada o remolcada (sección 3 y `CHANGE:flota-quito-remolques`). No se borra nunca.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `internal_code` | `varchar(30)` | NO | | Código interno |
| `plate` | `varchar(10)` | NO | | Placa normalizada: mayúsculas, sin espacios ni guiones. Las unidades remolcadas también tienen placa propia (`docs/PROJECT.md`) |
| `unit_type_id` | `bigint` | NO | | Tipo de unidad. FK simple a `vehicles_unit_type` `RESTRICT` y, además, FK compuesta con `is_motorized` (ver restricciones) |
| `is_motorized` | `boolean` | NO | | Copia de `vehicles_unit_type.is_motorized`, garantizada por la FK compuesta. Existe para que los `CHECK` de esta fila (motor, combustible, fuente del kilometraje) puedan depender del tipo sin consultar otra tabla |
| `axle_configuration_id` | `bigint` | NO | | FK `vehicles_axle_configuration` `RESTRICT`. Configuración según la Tabla del MTOP (DB-14 ↔ P35) |
| `gross_vehicle_weight_kg` | `numeric(10,2)` | NO | | Peso bruto vehicular (PBV), en kg. Decide, con el tipo, qué categorías de licencia permite la unidad (`assignments_license_category_rule`, [`07-assignments.md`](07-assignments.md)) |
| `vehicle_model_id` | `bigint` | NO | | FK `vehicles_vehicle_model` `RESTRICT`. La marca se obtiene del modelo (sin columna de marca: evita incoherencias). También para remolcadas (fabricante y modelo del semirremolque) |
| `manufacture_year` | `smallint` | NO | | Año de fabricación |
| `chassis_number` | `varchar(30)` | NO | | Número de chasis o VIN (también lo tienen las unidades remolcadas) |
| `engine_number` | `varchar(30)` | SÍ | | Número de motor. Obligatorio si y solo si la unidad es motorizada |
| `fuel_type_id` | `bigint` | SÍ | | FK `vehicles_fuel_type` `RESTRICT`. Obligatorio si y solo si la unidad es motorizada |
| `distance_source` | `varchar(12)` | NO | | Fuente de verdad del kilometraje de la unidad: `ODOMETER` (motorizada), `HUBODOMETER` (remolcada con hubodómetro) o `DERIVED` (remolcada sin hubodómetro: se deriva del cabezal). Ver [`12-coupling.md`](12-coupling.md) |
| `current_odometer_km` | `integer` | SÍ | | Columna derivada: el `reading_km` de la **última lectura vigente** del odómetro o del hubodómetro (no anulada y, si P5 crea la confirmación posterior, confirmada) en **orden de registro** (`id` descendente). La recalcula el disparador de kilometraje al insertar, anular o confirmar una lectura; `fleet_app` no tiene `UPDATE` sobre ella ([`../integrity.md`](../integrity.md) § 3; [`../README.md`](../README.md) § 9.5). Nulo si y solo si `distance_source = 'DERIVED'`. Sin valor por defecto: el alta escribe el valor inicial y registra la lectura `INITIAL` en la misma transacción |
| `derived_initial_km` | `integer` | SÍ | | Solo `DERIVED`: kilómetros acumulados por la unidad antes de registrarse en el sistema (punto de partida de la derivación). Cambiarlo es una corrección autorizada y auditada |
| `acquisition_date` | `date` | NO | | Fecha de adquisición |
| `load_capacity_kg` | `numeric(10,2)` | SÍ | | Capacidad de carga. **SUPUESTO (DB-2 ↔ P35)**: kg. Nula si la unidad no transporta carga propia (un tractocamión); la obligatoriedad por tipo la valida la aplicación |
| `operational_status` | `varchar(20)` | NO | | Estado operativo (ver abajo). Sin valor por defecto: el estado inicial lo decide P4 |
| `notes` | `text` | SÍ | | Observaciones |
| bloques **[T]** y **[A]** | | | | |

Columnas retiradas del diseño (no hay migración que revertir, porque la v1 no se implementó):
- `required_license_category_id`: la categoría exigida la da la correspondencia configurable tipo de unidad + peso → categorías (`assignments_license_category_rule`).
- `tire_layout_id` (corrección del 2026-11-24, ISSUE-009): era una FK de `vehicles` hacia `tires`, módulo superior. El esquema de llantas de cada unidad vive ahora en `tires_vehicle_tire_layout` ([`04-tires.md`](04-tires.md)).

- Restricciones:
  - `vehicles_vehicle_internal_code_uniq`: `UNIQUE (upper(internal_code))`.
  - `vehicles_vehicle_plate_uniq`: `UNIQUE (plate)`. **SUPUESTO (P1)**: todas las unidades tienen placa porque circulan por vías públicas (decisión del usuario del 2026-11-16). Si hubiera unidades sin placa (en trámite), pasa a nula con único parcial.
  - `vehicles_vehicle_chassis_number_uniq`: `UNIQUE (upper(chassis_number))`.
  - `vehicles_vehicle_engine_number_uniq`: `UNIQUE (upper(engine_number))` (los nulos de las remolcadas no colisionan). Un cambio de motor actualiza el valor (auditado); el historial de motores no se pide.
  - **`vehicles_vehicle_unit_type_fk`**: `FOREIGN KEY (unit_type_id, is_motorized) REFERENCES vehicles_unit_type (id, is_motorized) ON UPDATE RESTRICT ON DELETE RESTRICT`. La copia `is_motorized` nunca contradice al tipo, y un tipo con unidades no puede pasar de motorizado a remolcado. FK compuesta por `RunSQL` ([`../README.md`](../README.md) § 9.2).
  - `vehicles_vehicle_id_unit_type_uniq`: `UNIQUE (id, unit_type_id)`. Destino de las FK compuestas de `vehicles_coupling`: el tipo que el enganche dice que tiene cada unidad es el que tiene.
  - `vehicles_vehicle_motor_chk`: `is_motorized = (engine_number IS NOT NULL) AND is_motorized = (fuel_type_id IS NOT NULL)`.
  - `vehicles_vehicle_distance_source_chk`: `distance_source IN ('ODOMETER','HUBODOMETER','DERIVED') AND is_motorized = (distance_source = 'ODOMETER')`. Una motorizada mide con su odómetro; una remolcada, con hubodómetro o por derivación.
  - `vehicles_vehicle_distance_values_chk`: `(distance_source = 'DERIVED') = (current_odometer_km IS NULL) AND (distance_source = 'DERIVED') = (derived_initial_km IS NOT NULL)`.
  - `vehicles_vehicle_plate_format_chk`: `plate ~ '^[A-Z0-9]{5,10}$'`. Solo normalización; el formato exacto de placa ecuatoriana lo valida la aplicación, porque hay placas especiales y provisionales.
  - `vehicles_vehicle_manufacture_year_chk`: `manufacture_year BETWEEN 1950 AND 2100`. El límite superior real (año actual + 1) lo valida la aplicación: un `CHECK` no debe depender de `now()`.
  - `vehicles_vehicle_odometer_chk`: `(current_odometer_km IS NULL OR current_odometer_km >= 0) AND (derived_initial_km IS NULL OR derived_initial_km >= 0)`.
  - `vehicles_vehicle_weight_chk`: `gross_vehicle_weight_kg > 0 AND (load_capacity_kg IS NULL OR (load_capacity_kg > 0 AND load_capacity_kg <= gross_vehicle_weight_kg))`. El PBV incluye la carga, así que la capacidad no puede superarlo.
  - `vehicles_vehicle_status_chk`: `operational_status IN ('AVAILABLE','ASSIGNED','IN_MAINTENANCE','OUT_OF_SERVICE','SAFETY_SUSPENDED')` (los cinco estados de la sección 3). Aplican también a las remolcadas; si `ASSIGNED` tiene sentido para ellas depende de DB-7.
- Índices:
  - `vehicles_vehicle_status_idx` `(operational_status)`: indicadores del dashboard (unidades disponibles, asignadas, en mantenimiento, fuera de servicio) y filtro de la tabla de unidades. Baja cardinalidad, pero la tabla es pequeña y la consulta muy frecuente; se revisará con el plan real.
  - `vehicles_vehicle_unit_type_idx` `(unit_type_id)`: filtro por tipo de unidad (tabla de unidades, dashboard, selector de remolcados al enganchar). Es el índice de la FK simple.
  - Los índices de las restricciones únicas sirven la búsqueda por placa y por código interno.
- Cambiar el tipo de una unidad con enganches registrados lo impiden las FK compuestas de `vehicles_coupling`: un error de alta se corrige antes de enganchar, o anulando los enganches (auditado).
- **Pendiente (DB-12 ↔ P5, P45 y P57)**: qué pasa si se instala, se avería o se sustituye un hubodómetro (o el odómetro de una motorizada), y si una unidad puede pasar de `DERIVED` a `HUBODOMETER` o al revés. **Hoy `fleet_app` no puede hacer ese paso**, aunque tiene `UPDATE` sobre `distance_source` ([`../README.md`](../README.md) § 9.5): exige escribir a la vez `current_odometer_km` (que pasa de nulo a valor o al revés, por `vehicles_vehicle_distance_values_chk`), sobre la que no tiene privilegio; y a una unidad `DERIVED` no se le pueden registrar lecturas (`ODOMETER_READING_ON_DERIVED_UNIT`). Si el usuario admite el cambio, no basta con el servicio: cambia la regla de stack (`database.md` § 1, lista cerrada de `UPDATE` por columnas y tipo 3), con su aprobación ([`../open-questions.md`](../open-questions.md), DB-12).
- Estado operativo:
  - Es un `varchar` con `CHECK` porque gobierna lógica (qué estados permiten asignar, P3).
  - **Pendiente (P3, P4)**: quién cambia cada estado, qué transiciones existen y cuáles son automáticas. El esquema no impone transiciones; cada cambio queda en `vehicles_vehicle_status_change`.
  - `ASSIGNED` duplica un hecho que también vive en `assignments_assignment` (hay una asignación en curso). Se mantiene porque la especificación lo lista como estado; la coherencia la asegura el servicio de asignaciones en la misma transacción, con la fila del vehículo bloqueada (ver [`../integrity.md`](../integrity.md) § 2.4).
- Pendiente: la baja definitiva de un vehículo (venta, chatarra) no está entre los cinco estados. Ver DB-1 (P35) en [`../open-questions.md`](../open-questions.md).

## `vehicles_odometer_reading`
Historial de kilometraje (sección 3): cada registro con kilometraje anterior, nuevo, fecha, usuario y observaciones. Inmutable tras la inserción salvo para anularla (y confirmarla, si P5 crea la confirmación posterior): `fleet_app` solo tiene `UPDATE` sobre esas columnas ([`../README.md`](../README.md) § 9.5) y no la borra; un error se anula (**[V]**) o se corrige con una nueva lectura de corrección. No es tabla "de solo inserción" en el sentido de `database.md` § 1, porque anular es un `UPDATE` ([`../integrity.md`](../integrity.md) § 5.1).
Guarda las lecturas del instrumento de la unidad: odómetro de las motorizadas y hubodómetro de las remolcadas que lo tienen. Una unidad `DERIVED` no tiene lecturas propias: el disparador de kilometraje las rechaza **con una comprobación explícita** y un error de negocio propio (ver abajo); su kilometraje sale de los enganches ([`12-coupling.md`](12-coupling.md)).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `previous_km` | `integer` | NO | | Kilometraje anterior. Lo fija la base con el valor de `current_odometer_km` del vehículo en el momento del registro, no lo envía el cliente |
| `reading_km` | `integer` | NO | | Kilometraje nuevo |
| `recorded_at` | `timestamptz` | NO | | Momento en que se observó el valor (puede ser anterior a `created_at`) |
| `source` | `varchar(20)` | NO | | Origen del registro (ver abajo) |
| `recorded_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT`. Usuario que realizó el registro |
| `notes` | `text` | SÍ | | Observaciones |
| `is_confirmed` | `boolean` | NO | | **SUPUESTO (P5)**: si toda lectura nace confirmada o hay un paso de confirmación. Sin valor por defecto |
| `confirmed_at` | `timestamptz` | SÍ | | |
| `confirmed_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT` |
| `is_correction` | `boolean` | NO | `false` | Corrección administrativa a la baja (sección 3) |
| `correction_reason` | `text` | SÍ | | Motivo de la corrección |
| `authorized_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Quién autorizó la corrección |
| `created_at` | `timestamptz` | NO | `now()` | |
| bloque **[V]** | | | | |

- Restricciones:
  - `vehicles_odometer_reading_km_chk`: `reading_km >= 0 AND previous_km >= 0`.
  - `vehicles_odometer_reading_monotonic_chk`: `is_correction OR reading_km >= previous_km`. Junto con el disparador que fija `previous_km`, impide el retroceso (ver [`../integrity.md`](../integrity.md) § 3).
  - `vehicles_odometer_reading_correction_chk`: `NOT is_correction OR (authorized_by_id IS NOT NULL AND correction_reason IS NOT NULL AND char_length(btrim(correction_reason)) > 0)`. El `IS NOT NULL` explícito es necesario: `char_length(btrim(NULL))` es `NULL`, y un `CHECK` que da `NULL` se cumple ([`../README.md`](../README.md) § 6). Una corrección sin autorización o sin motivo no puede existir.
  - `vehicles_odometer_reading_confirmed_chk`: `is_confirmed = (confirmed_at IS NOT NULL AND confirmed_by_id IS NOT NULL)`.
  - `vehicles_odometer_reading_source_chk`: `source IN ('INITIAL','MANUAL','ASSIGNMENT_START','ASSIGNMENT_END','INSPECTION','MAINTENANCE','COUPLING','UNCOUPLING','CORRECTION')`. **SUPUESTO (P5)**: qué fuentes actualizan el kilometraje; la lista cubre todas las que nombra la especificación más el enganche y desenganche (kilometraje del cabezal, `CHANGE:flota-quito-remolques`). `CORRECTION` equivale a `is_correction = true` (`CHECK (is_correction = (source = 'CORRECTION'))`). Los códigos son vocabulario, no dependencias: la FK de origen la guarda el registro superior (ver abajo).
  - Coherencia de anulación **[V]**.
  - **Unidad `DERIVED`** (corrección del 2026-11-24): el disparador `BEFORE INSERT` de kilometraje (`vehicles_odometer_reading_previous_km_trg`, tipo 3, [`../integrity.md`](../integrity.md) § 3, punto 2) lee la fila del vehículo con `SELECT ... FOR UPDATE` y, si `distance_source = 'DERIVED'`, lanza el error codificado `ODOMETER_READING_ON_DERIVED_UNIT` (`SQLSTATE P0001`) antes de fijar `previous_km`. El servicio hace la misma comprobación antes de insertar, para dar el mensaje accionable; el rechazo ya no depende de una violación de `NOT NULL` en `previous_km`.
  - **Lectura fuera de orden**: el mismo disparador rechaza con `ODOMETER_READING_OUT_OF_ORDER` (reintentable) una lectura si ya existe otra de la unidad con `id` mayor ([`../integrity.md`](../integrity.md) § 3, punto 2).
  - **Última lectura vigente**: anularla la rechaza `vehicles_vehicle_distance_values_chk` (el recálculo daría `NULL`); el servicio da antes `ODOMETER_LAST_ACTIVE_READING` ([`../integrity.md`](../integrity.md) § 3).
- Índices:
  - `vehicles_odometer_reading_vehicle_order_idx` `(vehicle_id, id)`: sirve las dos consultas del disparador tipo 3, que se ejecutan en cada inserción y en cada anulación ([`../integrity.md`](../integrity.md) § 3): la comprobación de orden del `BEFORE INSERT` (`EXISTS ... WHERE vehicle_id = $1 AND id > $2`, sobre todas las lecturas, también las anuladas) y el recálculo de `apply_km_fn` (`WHERE vehicle_id = $1 AND voided_at IS NULL ORDER BY id DESC LIMIT 1`, que recorre el índice hacia atrás y descarta las pocas anuladas). Es **completo y no parcial** porque la comprobación de orden no filtra anuladas; un parcial `WHERE voided_at IS NULL` serviría solo al recálculo. Empieza por `vehicle_id`, así que **sustituye al índice simple de la FK** (`db_index=False`, [`../README.md`](../README.md) § 11).
  - `vehicles_odometer_reading_vehicle_recent_idx` `(vehicle_id, recorded_at DESC, id DESC) WHERE voided_at IS NULL`: **se mantiene**, pero ya no sirve "la última lectura" (que es por `id`, índice anterior). Sirve el historial de kilometraje de la ficha del vehículo, ordenado por fecha de observación, y el kilometraje en un instante pasado del selector `with_unit_km(at=T)`, que busca la última lectura con `recorded_at <= T` ([`12-coupling.md`](12-coupling.md)). Se revisará con el plan real (Fase 8) y con P5: si el historial debe mostrar también las anuladas, se quita la condición parcial.
- Relación con otros registros: la asignación, la inspección, el mantenimiento y el enganche o desenganche que generan una lectura guardan su `odometer_reading_id` (FK única y nula). Así cada lectura sabe de dónde viene sin un arco de FK en esta tabla y sin FK hacia módulos superiores.
- Una corrección a la baja o una anulación de una lectura del cabezal no puede dejar un tramo de enganche abierto con kilómetros negativos: el servicio, con la fila del cabezal bloqueada, la rechaza o exige corregir antes el enganche; cuál de las dos es **P57** (E3). Tampoco se anula una lectura referenciada por un enganche vigente fuera de una `COUPLING_CORRECTION` (ver [`../integrity.md`](../integrity.md) § 3, "Anular una lectura de un cabezal", y § 13).
- **Pendiente (P5)**: qué es "confirmado" (si toda lectura nace confirmada o hay confirmación posterior), cómo se tratan las lecturas con fecha de observación anterior a la última (por ejemplo un mantenimiento registrado con retraso; hoy "último" es por orden de registro, y otro criterio cambiaría la regla de stack y el índice `vehicle_order_idx`) y quién autoriza una corrección. Qué pasa al anular la última lectura ya no es pendiente ([`../integrity.md`](../integrity.md) § 3). Ver [`../open-questions.md`](../open-questions.md).

## `vehicles_vehicle_status_change`
Historial de estados operativos del vehículo, para la ficha con "historial completo" (sección 3). Solo inserción.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `from_status` | `varchar(20)` | SÍ | | Nulo en el alta |
| `to_status` | `varchar(20)` | NO | | |
| `changed_at` | `timestamptz` | NO | `now()` | |
| `changed_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Nulo si el cambio es automático (P4) |
| `reason` | `text` | SÍ | | Motivo |
| `vehicle_hold_id` | `bigint` | SÍ | | FK `vehicles_vehicle_hold` `RESTRICT`. Retención que provocó el cambio (misma app) |

- Restricciones:
  - `vehicles_vehicle_status_change_values_chk`: ambos estados en la lista de `vehicles_vehicle_status_chk` (`from_status` nulo admitido: alta), y `from_status IS DISTINCT FROM to_status`.
- **Origen en módulos superiores** (corrección del 2026-11-24, ISSUE-009): las columnas `assignment_id` y `maintenance_record_id` de la v1 eran FK de `vehicles` hacia `assignments` y `maintenance`. Ahora el registro superior guarda el cambio que provoca, con FK única y nula, igual que hace con su lectura de kilometraje:
  - `assignments_assignment.departure_status_change_id` y `return_status_change_id` ([`07-assignments.md`](07-assignments.md));
  - `maintenance_record.start_status_change_id` y `end_status_change_id` ([`03-maintenance.md`](03-maintenance.md)).
  - Que un cambio tenga como mucho un origen (retención, asignación o mantenimiento) cruza tablas de tres apps: lo garantiza el servicio que crea el cambio, y una consulta de consistencia (`src/database/scripts/`) lo verifica en las pruebas de integración y periódicamente. El `CHECK` de la v1 (`num_nonnulls(...) <= 1`) desaparece con las columnas.
- Índices: `vehicles_vehicle_status_change_vehicle_idx` `(vehicle_id, changed_at DESC)`: historial de la ficha y cálculo de disponibilidad de flota por periodo (P27). La FK `vehicle_hold_id` lleva su índice de Django.

## `vehicles_vehicle_hold`
Retención (bloqueo) de un vehículo hasta su revisión y liberación autorizada (sección 6, regla 6; sección 11, Supervisor "autorizar liberaciones de vehículos"). Un vehículo puede tener varias retenciones abiertas por motivos distintos; liberar una no libera las demás, cosa que un único estado no podría expresar.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `origin` | `varchar(20)` | NO | | `INSPECTION`, `INCIDENT`, `MANUAL` (ver abajo) |
| `reason` | `text` | NO | | Motivo |
| `placed_at` | `timestamptz` | NO | `now()` | |
| `placed_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Nulo si la retención es automática (P10) |
| `released_at` | `timestamptz` | SÍ | | |
| `released_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Quién autorizó la liberación |
| `release_notes` | `text` | SÍ | | Resultado de la revisión |
| bloques **[T]** y **[V]** | | | | |

- **Origen en módulos superiores** (corrección del 2026-11-24, ISSUE-009): las columnas `inspection_id`, `inspection_answer_id` e `incident_id` de la v1 eran FK hacia `inspections` e `incidents`. Ahora:
  - una retención originada por una inspección se vincula en `inspections_inspection_hold` (inspección y, si se conoce, respuesta concreta; [`05-inspections.md`](05-inspections.md));
  - una retención originada por una novedad la guarda la novedad: `incidents_incident.vehicle_hold_id` ([`07-assignments.md`](07-assignments.md)).
  - `origin` se conserva como clasificador (filtros de la lista de retenciones del Supervisor): es vocabulario, como `source` de las lecturas, y no crea dependencia. Que `origin = 'INSPECTION'` tenga su vínculo en `inspections` (y `INCIDENT` en `incidents`) cruza apps: servicio de la app que origina la retención, en la misma transacción, y consulta de consistencia.
- Restricciones:
  - `vehicles_vehicle_hold_origin_chk`: `origin IN ('INSPECTION','INCIDENT','MANUAL')`.
  - `vehicles_vehicle_hold_release_chk`: `(released_at IS NULL AND released_by_id IS NULL) OR (released_at IS NOT NULL AND released_by_id IS NOT NULL AND released_at >= placed_at AND release_notes IS NOT NULL AND char_length(btrim(release_notes)) > 0)`. El `IS NOT NULL` explícito evita que una liberación sin notas pase el `CHECK` (un `CHECK` que da `NULL` se cumple).
  - `vehicles_vehicle_hold_reason_chk`: `char_length(btrim(reason)) > 0` (`reason` es `NOT NULL`, así que aquí no hace falta el `IS NOT NULL`).
- Índices: `vehicles_vehicle_hold_open_idx` `(vehicle_id) WHERE released_at IS NULL AND voided_at IS NULL`: comprobación "¿tiene el vehículo una retención abierta?" antes de asignarlo y lista de vehículos retenidos del Supervisor.
- **Pendiente (P10, P17)**: si una retención se crea automáticamente al finalizar una inspección con hallazgo crítico o la crea el Supervisor; qué hallazgos son críticos. El esquema admite ambos casos (`placed_by_id` nulo o informado). Que una retención abierta impida la asignación **sí** es firme: es el significado de "bloquear la asignación hasta su revisión y liberación autorizada". Relación con el estado `SAFETY_SUSPENDED`: ver P3 y P4.
- **Decidido por el usuario el 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`)**: un documento vencido solo genera alerta y **no** bloquea la asignación; por eso no existe un origen `DOCUMENT`. **Pendiente (P9)**: si un mantenimiento vencido genera retención; si la respuesta es sí, se añade el origen `MAINTENANCE` y su vínculo en `maintenance` (cambio compatible).
- Las unidades remolcadas también pueden tener retenciones (p. ej. un defecto crítico en la inspección del semirremolque). **Pendiente (DB-13, P54)**: si la retención de un remolcado impide engancharlo y si bloquea la asignación del cabezal al que está enganchado.

## `vehicles_alert_link`
Vínculo entre una alerta del motor genérico (`alerts_alert`, [`08-notifications.md`](08-notifications.md)) y la unidad a la que se refiere, para los tipos de alerta que registra la app `vehicles`: `VEHICLE_OUT_OF_SERVICE`. El motor de alertas no conoce los dominios (regla 3 de `docs/ARCHITECTURE.md`), así que la FK hacia la unidad vive aquí y no en la alerta (ISSUE-009, opción (b)).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `alert_id` | `bigint` | NO | | FK `alerts_alert` `RESTRICT` |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `status_change_id` | `bigint` | SÍ | | FK `vehicles_vehicle_status_change` `RESTRICT`. Cambio de estado que disparó la alerta |

- Restricciones: `vehicles_alert_link_alert_uniq`: `UNIQUE (alert_id)` (una alerta tiene un solo vínculo de dominio).
- Índices: `vehicles_alert_link_vehicle_idx` `(vehicle_id)`: alertas de la unidad en su ficha (las abiertas se filtran uniendo con `alerts_alert_open_idx`).
- Tabla **de solo inserción** (tipo 2, [`../integrity.md`](../integrity.md) § 5.1): sin `UPDATE` ni `DELETE`; `fleet_app` solo tiene `INSERT` y `SELECT`.
- La regla de alerta de `vehicles` crea la alerta y su vínculo en la misma transacción (servicio de `alerts` llamado desde `vehicles`; ver [`../integrity.md`](../integrity.md) § 8).
