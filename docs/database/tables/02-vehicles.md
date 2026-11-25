# Dominio 2 — Unidades (vehículos) y kilometraje

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 2. Reglas de integridad: [`../integrity.md`](../integrity.md) § 2, § 3, § 12 y § 13.
> Sección 3 de la especificación y flota mixta de `docs/PROJECT.md` (decisión del usuario del 2026-11-24, `CHANGE:flota-quito-remolques`). Fase 3 (MILESTONE-03).
> **Unidad = `vehicle`**: cada unidad de la flota, motorizada (camión rígido, tractocamión, volqueta) o remolcada (semirremolque, remolque), es una fila de `vehicles_vehicle` con su placa, documentos, llantas, plan de mantenimiento e inspecciones. Los identificadores conservan la palabra `vehicle` (ver [`../README.md`](../README.md) § 14). Historial de enganche y kilometraje derivado: [`12-coupling.md`](12-coupling.md).

## `vehicles_unit_type`
Tipo de unidad (catálogo configurable). Decide si la unidad es motorizada o remolcada, que es lo único que el código necesita saber del tipo: el resto (nombre, orden, qué tipos remolcan a cuáles, qué documentos y categorías de licencia le aplican) es configuración.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `is_motorized` | `boolean` | NO | | `true`: tiene motor y odómetro propios y puede ser cabezal. `false`: unidad remolcada. **Sin valor por defecto** |

- Restricciones: únicas de **[C]**; `vehicles_unit_type_motorized_uniq`: `UNIQUE (id, is_motorized)`. Redundante como clave, existe para ser destino de la FK compuesta de `vehicles_vehicle` (ver abajo): así el carácter motorizado de un tipo no puede cambiar mientras haya unidades de ese tipo.
- Por qué catálogo y no `CHECK`: el usuario pidió un tipo configurable; el código solo ramifica por `is_motorized`, no por el tipo concreto.
- **Precarga** (aprobada como lista por el usuario, `CHANGE:flota-quito-remolques`; editable):

| `code` | `name` | `is_motorized` |
|---|---|---|
| `RIGID_TRUCK` | Camión rígido | `true` |
| `TRACTOR_TRUCK` | Tractocamión | `true` |
| `DUMP_TRUCK` | Volqueta | `true` |
| `SEMITRAILER` | Semirremolque | `false` |
| `TRAILER` | Remolque | `false` |

## `vehicles_axle_configuration`
Configuración de la unidad según la Tabla Nacional de Pesos y Dimensiones del MTOP (p. ej. `2D`, `3A`, `3S2`, `3S3`, `2R2`).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | `code` = código de la Tabla. El `CHECK` de código de **[C]** admite `2D` o `3S2` |
| `scope` | `varchar(12)` | NO | | `UNIT` (unidad sola: `2D`, `3A`) o `COMBINATION` (conjunto articulado o con remolque: `3S2`, `3S3`, `2R2`) |
| `axle_count` | `smallint` | SÍ | | Número total de ejes de la configuración |
| `max_gross_weight_kg` | `numeric(10,2)` | SÍ | | Peso bruto máximo permitido por la Tabla. **A verificar** con la versión vigente: nulo hasta que se confirme |
| `regulation_reference` | `varchar(120)` | SÍ | | Edición o resolución de la Tabla de la que sale el dato (**a verificar**) |

- Restricciones: únicas de **[C]**; `vehicles_axle_configuration_scope_chk`: `scope IN ('UNIT','COMBINATION')`; `vehicles_axle_configuration_values_chk`: `(axle_count IS NULL OR axle_count > 0) AND (max_gross_weight_kg IS NULL OR max_gross_weight_kg > 0)`.
- **Decisión: catálogo y no atributo de texto.**
  - Los códigos vienen de una tabla oficial cerrada que cambia por resolución: un catálogo se actualiza con datos, mientras que un `CHECK` con la lista exigiría una migración por código nuevo y un texto libre admitiría variantes (`3-S2`, `3s2`) que rompen los reportes por configuración.
  - Cada código tiene atributos propios (ejes, peso máximo, referencia normativa) que, como atributo de la unidad, habría que repetir en cada fila.
  - El peso máximo permite que la aplicación **sugiera** cuándo una unidad necesita el certificado de operación del MTOP (peso bruto mayor que el de la Tabla). No es una regla automática: el exceso también depende de dimensiones y de la carga, y la versión vigente de la Tabla está **a verificar** (`docs/PROJECT.md`, Restricciones). La exigencia del certificado se marca por unidad ([`10-documents.md`](10-documents.md), `documents_vehicle_document_requirement`).
- **Precarga** (códigos citados por el usuario; editable): `2D`, `3A` (`UNIT`); `3S2`, `3S3`, `2R2` (`COMBINATION`). Ejes, pesos máximos y referencia, **a verificar** con el MTOP; se cargan nulos.
- **Pendiente (DB-14)**: si en una unidad articulada se registra el código del conjunto (`3S2` en el tractocamión y en el semirremolque, como en el ejemplo del usuario) o un código propio de la unidad. El esquema admite ambas cosas (`scope`), y el enganche puede registrar además la combinación real que forman (`vehicles_coupling.combination_configuration_id`).

## `vehicles_unit_type_coupling_rule`
Qué tipo de unidad motorizada puede remolcar a qué tipo de unidad remolcada (configurable). Es lo que define qué unidades "pueden remolcar" y, por tanto, actuar como cabezal.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `towing_unit_type_id` | `bigint` | NO | | Tipo del cabezal. FK compuesta (ver abajo) |
| `towing_is_motorized` | `boolean` | NO | `true` | Columna constante (`CHECK`), parte de la FK compuesta |
| `towed_unit_type_id` | `bigint` | NO | | Tipo de la unidad remolcada. FK compuesta |
| `towed_is_motorized` | `boolean` | NO | `false` | Columna constante (`CHECK`), parte de la FK compuesta |
| `is_active` | `boolean` | NO | `true` | Una regla en uso no se borra: se desactiva |
| `notes` | `text` | SÍ | | |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `vehicles_unit_type_coupling_rule_constants_chk`: `towing_is_motorized AND NOT towed_is_motorized`.
  - `vehicles_unit_type_coupling_rule_towing_fk`: `FOREIGN KEY (towing_unit_type_id, towing_is_motorized) REFERENCES vehicles_unit_type (id, is_motorized)` `RESTRICT`. **Solo un tipo motorizado puede ser cabezal.**
  - `vehicles_unit_type_coupling_rule_towed_fk`: `FOREIGN KEY (towed_unit_type_id, towed_is_motorized) REFERENCES vehicles_unit_type (id, is_motorized)` `RESTRICT`. **Solo un tipo remolcado se engancha.**
  - `vehicles_unit_type_coupling_rule_pair_uniq`: `UNIQUE (towing_unit_type_id, towed_unit_type_id)`. Destino de la FK compuesta de `vehicles_coupling`.
- Las FK compuestas no las crea Django (no admite claves foráneas de varias columnas): se crean con `migrations.RunSQL` junto a la FK simple. Es la misma decisión de arquitectura que los disparadores ([`../README.md`](../README.md) § 9); si se rechaza, la regla queda en el servicio y en un disparador.
- **Precarga propuesta (a confirmar por el usuario, DB-15)**: `TRACTOR_TRUCK → SEMITRAILER` y `RIGID_TRUCK → TRAILER` (configuración `2R2`). Si una volqueta remolca, se añade una fila.

## `vehicles_vehicle_brand`
Catálogo de marcas de vehículo. Bloque **[C]** sin columnas adicionales.
- `vehicles_vehicle_brand_code_uniq`: `UNIQUE (upper(code))`; `vehicles_vehicle_brand_name_uniq`: `UNIQUE (lower(name))`.

## `vehicles_vehicle_model`
Modelo de vehículo de una marca. Es el ámbito de los planes de mantenimiento "por modelo" (sección 4).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | `code` y `name` únicos dentro de la marca |
| `brand_id` | `bigint` | NO | | FK `vehicles_vehicle_brand` `RESTRICT` |

- `vehicles_vehicle_model_brand_name_uniq`: `UNIQUE (brand_id, lower(name))`. Dos marcas pueden tener un modelo con el mismo nombre.
- `vehicles_vehicle_model_brand_code_uniq`: `UNIQUE (brand_id, upper(code))`.
- Índice: el de `brand_id` lo cubre la restricción única compuesta (`db_index=False` en la FK).

## `vehicles_vehicle`
Ficha de cada unidad, motorizada o remolcada (sección 3 y `CHANGE:flota-quito-remolques`). No se borra nunca.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `internal_code` | `varchar(30)` | NO | | Código interno |
| `plate` | `varchar(10)` | NO | | Placa normalizada: mayúsculas, sin espacios ni guiones. Las unidades remolcadas también tienen placa propia (`docs/PROJECT.md`) |
| `unit_type_id` | `bigint` | NO | | Tipo de unidad. FK simple a `vehicles_unit_type` `RESTRICT` y, además, FK compuesta con `is_motorized` (ver restricciones) |
| `is_motorized` | `boolean` | NO | | Copia de `vehicles_unit_type.is_motorized`, garantizada por la FK compuesta. Existe para que los `CHECK` de esta fila (motor, combustible, fuente del kilometraje) puedan depender del tipo sin consultar otra tabla |
| `axle_configuration_id` | `bigint` | NO | | FK `vehicles_axle_configuration` `RESTRICT`. Configuración según la Tabla del MTOP (DB-14) |
| `gross_vehicle_weight_kg` | `numeric(10,2)` | NO | | Peso bruto vehicular (PBV), en kg. Decide, con el tipo, qué categorías de licencia permite la unidad ([`06-drivers.md`](06-drivers.md), `drivers_license_category_rule`) |
| `vehicle_model_id` | `bigint` | NO | | FK `vehicles_vehicle_model` `RESTRICT`. La marca se obtiene del modelo (sin columna de marca: evita incoherencias). También para remolcadas (fabricante y modelo del semirremolque) |
| `manufacture_year` | `smallint` | NO | | Año de fabricación |
| `chassis_number` | `varchar(30)` | NO | | Número de chasis o VIN (también lo tienen las unidades remolcadas) |
| `engine_number` | `varchar(30)` | SÍ | | Número de motor. Obligatorio si y solo si la unidad es motorizada |
| `fuel_type_id` | `bigint` | SÍ | | FK `vehicles_fuel_type` `RESTRICT`. Obligatorio si y solo si la unidad es motorizada |
| `distance_source` | `varchar(12)` | NO | | Fuente de verdad del kilometraje de la unidad: `ODOMETER` (motorizada), `HUBODOMETER` (remolcada con hubodómetro) o `DERIVED` (remolcada sin hubodómetro: se deriva del cabezal). Ver [`12-coupling.md`](12-coupling.md) |
| `current_odometer_km` | `integer` | SÍ | | Último kilometraje confirmado del odómetro o del hubodómetro. Lo mantiene el registro de kilometraje, nunca se edita directamente (ver [`../integrity.md`](../integrity.md) § 3). Nulo si y solo si `distance_source = 'DERIVED'`. Sin valor por defecto: el alta exige una lectura inicial |
| `derived_initial_km` | `integer` | SÍ | | Solo `DERIVED`: kilómetros acumulados por la unidad antes de registrarse en el sistema (punto de partida de la derivación). Cambiarlo es una corrección autorizada y auditada |
| `acquisition_date` | `date` | NO | | Fecha de adquisición |
| `load_capacity_kg` | `numeric(10,2)` | SÍ | | Capacidad de carga. **SUPUESTO (DB-2)**: kg. Nula si la unidad no transporta carga propia (un tractocamión); la obligatoriedad por tipo la valida la aplicación |
| `operational_status` | `varchar(20)` | NO | | Estado operativo (ver abajo). Sin valor por defecto: el estado inicial lo decide P4 |
| `tire_layout_id` | `bigint` | SÍ | | FK `tires_tire_position_layout` `RESTRICT`. Esquema de posiciones de llantas (P13), propio de la unidad y de su configuración. Nula hasta configurarlo; se añade en la Fase 4 |
| `notes` | `text` | SÍ | | Observaciones |
| bloques **[T]** y **[A]** | | | | |

La columna `required_license_category_id` de la v1 **se retira del diseño**: la categoría exigida ya no es un dato de cada unidad, sino que la da la correspondencia configurable tipo de unidad + peso → categorías (`drivers_license_category_rule`). No hay migración que revertir, porque la v1 no se implementó.

- Restricciones:
  - `vehicles_vehicle_internal_code_uniq`: `UNIQUE (upper(internal_code))`.
  - `vehicles_vehicle_plate_uniq`: `UNIQUE (plate)`. **SUPUESTO (P1)**: todas las unidades tienen placa porque circulan por vías públicas (decisión del usuario del 2026-11-16). Si hubiera unidades sin placa (en trámite), pasa a nula con único parcial.
  - `vehicles_vehicle_chassis_number_uniq`: `UNIQUE (upper(chassis_number))`.
  - `vehicles_vehicle_engine_number_uniq`: `UNIQUE (upper(engine_number))` (los nulos de las remolcadas no colisionan). Un cambio de motor actualiza el valor (auditado); el historial de motores no se pide.
  - **`vehicles_vehicle_unit_type_fk`**: `FOREIGN KEY (unit_type_id, is_motorized) REFERENCES vehicles_unit_type (id, is_motorized) ON UPDATE RESTRICT ON DELETE RESTRICT`. La copia `is_motorized` nunca contradice al tipo, y un tipo con unidades no puede pasar de motorizado a remolcado. Creada con `RunSQL` (ver `vehicles_unit_type_coupling_rule`).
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
- **Pendiente (DB-12)**: qué pasa si se instala, se avería o se sustituye un hubodómetro (o el odómetro de una motorizada), y si una unidad puede pasar de `DERIVED` a `HUBODOMETER`.
- Estado operativo:
  - Es un `varchar` con `CHECK` porque gobierna lógica (qué estados permiten asignar, P3).
  - **Pendiente (P3, P4)**: quién cambia cada estado, qué transiciones existen y cuáles son automáticas. El esquema no impone transiciones; cada cambio queda en `vehicles_vehicle_status_change`.
  - `ASSIGNED` duplica un hecho que también vive en `assignments_assignment` (hay una asignación en curso). Se mantiene porque la especificación lo lista como estado; la coherencia la asegura el servicio de asignaciones en la misma transacción, con la fila del vehículo bloqueada (ver [`../integrity.md`](../integrity.md) § 2.4).
- Pendiente: la baja definitiva de un vehículo (venta, chatarra) no está entre los cinco estados. Ver P4 en [`../open-questions.md`](../open-questions.md).

## `vehicles_odometer_reading`
Historial de kilometraje (sección 3): cada registro con kilometraje anterior, nuevo, fecha, usuario y observaciones. Solo inserción: no se modifica ni se borra; un error se anula (**[V]**) o se corrige con una nueva lectura de corrección.
Guarda las lecturas del instrumento de la unidad: odómetro de las motorizadas y hubodómetro de las remolcadas que lo tienen. Una unidad `DERIVED` no tiene lecturas propias (el disparador que fija `previous_km` las rechaza, porque su `current_odometer_km` es nulo); su kilometraje sale de los enganches ([`12-coupling.md`](12-coupling.md)).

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
  - `vehicles_odometer_reading_correction_chk`: `NOT is_correction OR (authorized_by_id IS NOT NULL AND char_length(btrim(correction_reason)) > 0)`. Una corrección sin autorización ni motivo no puede existir.
  - `vehicles_odometer_reading_confirmed_chk`: `is_confirmed = (confirmed_at IS NOT NULL AND confirmed_by_id IS NOT NULL)`.
  - `vehicles_odometer_reading_source_chk`: `source IN ('INITIAL','MANUAL','ASSIGNMENT_START','ASSIGNMENT_END','INSPECTION','MAINTENANCE','COUPLING','UNCOUPLING','CORRECTION')`. **SUPUESTO (P5)**: qué fuentes actualizan el kilometraje; la lista cubre todas las que nombra la especificación más el enganche y desenganche (kilometraje del cabezal, `CHANGE:flota-quito-remolques`). `CORRECTION` equivale a `is_correction = true` (`CHECK (is_correction = (source = 'CORRECTION'))`).
  - Coherencia de anulación **[V]**.
- Índices:
  - `vehicles_odometer_reading_vehicle_recent_idx` `(vehicle_id, recorded_at DESC, id DESC) WHERE voided_at IS NULL`: historial de kilometraje de la ficha del vehículo y obtención de la última lectura válida. Sustituye al índice simple de la FK.
- Relación con otros registros: la asignación, la inspección, el mantenimiento y el enganche o desenganche que generan una lectura guardan su `odometer_reading_id` (FK única y nula). Así cada lectura sabe de dónde viene sin un arco de FK en esta tabla.
- Una corrección a la baja del cabezal no puede dejar su kilometraje por debajo del registrado al enganchar un remolcado que sigue enganchado: lo impide el servicio (y el disparador, si se aprueba), porque haría negativo el tramo derivado (ver [`../integrity.md`](../integrity.md) § 13).
- **Pendiente (P5)**: qué es "último valor confirmado" (último por fecha de observación o por fecha de registro), cómo se tratan las lecturas con fecha anterior a la última (por ejemplo un mantenimiento registrado con retraso) y quién autoriza una corrección. Ver [`../open-questions.md`](../open-questions.md).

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
| `assignment_id` | `bigint` | SÍ | | FK `assignments_assignment` `RESTRICT`. Asignación que provocó el cambio, si la hay |
| `maintenance_record_id` | `bigint` | SÍ | | FK `maintenance_record` `RESTRICT` |
| `vehicle_hold_id` | `bigint` | SÍ | | FK `vehicles_vehicle_hold` `RESTRICT` |

- Restricciones:
  - `vehicles_vehicle_status_change_values_chk`: ambos estados en la lista de `vehicles_vehicle_status_chk`, y `from_status IS DISTINCT FROM to_status`.
  - `vehicles_vehicle_status_change_origin_chk`: `num_nonnulls(assignment_id, maintenance_record_id, vehicle_hold_id) <= 1`.
- Índices: `vehicles_vehicle_status_change_vehicle_idx` `(vehicle_id, changed_at DESC)`: historial de la ficha y cálculo de disponibilidad de flota por periodo (P27). Las FK de origen llevan su índice de Django (navegación inversa, poco volumen).

## `vehicles_vehicle_hold`
Retención (bloqueo) de un vehículo hasta su revisión y liberación autorizada (sección 6, regla 6; sección 11, Supervisor "autorizar liberaciones de vehículos"). Un vehículo puede tener varias retenciones abiertas por motivos distintos; liberar una no libera las demás, cosa que un único estado no podría expresar.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `origin` | `varchar(20)` | NO | | `INSPECTION`, `INCIDENT`, `MANUAL` (ver abajo) |
| `inspection_id` | `bigint` | SÍ | | FK `inspections_inspection` `RESTRICT` |
| `inspection_answer_id` | `bigint` | SÍ | | FK `inspections_inspection_answer` `RESTRICT`. Elemento concreto que originó la retención |
| `incident_id` | `bigint` | SÍ | | FK `incidents_incident` `RESTRICT` |
| `reason` | `text` | NO | | Motivo |
| `placed_at` | `timestamptz` | NO | `now()` | |
| `placed_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Nulo si la retención es automática (P10) |
| `released_at` | `timestamptz` | SÍ | | |
| `released_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Quién autorizó la liberación |
| `release_notes` | `text` | SÍ | | Resultado de la revisión |
| bloques **[T]** y **[V]** | | | | |

- Restricciones:
  - `vehicles_vehicle_hold_origin_chk`: `origin IN ('INSPECTION','INCIDENT','MANUAL')` y coherencia con las FK: `(origin = 'INSPECTION') = (inspection_id IS NOT NULL)`, `(origin = 'INCIDENT') = (incident_id IS NOT NULL)`, `inspection_answer_id IS NULL OR inspection_id IS NOT NULL`.
  - `vehicles_vehicle_hold_release_chk`: `(released_at IS NULL AND released_by_id IS NULL) OR (released_at IS NOT NULL AND released_by_id IS NOT NULL AND released_at >= placed_at AND char_length(btrim(release_notes)) > 0)`.
  - `vehicles_vehicle_hold_reason_chk`: `char_length(btrim(reason)) > 0`.
- Índices: `vehicles_vehicle_hold_open_idx` `(vehicle_id) WHERE released_at IS NULL AND voided_at IS NULL`: comprobación "¿tiene el vehículo una retención abierta?" antes de asignarlo y lista de vehículos retenidos del Supervisor.
- **Pendiente (P10, P17)**: si una retención se crea automáticamente al finalizar una inspección con hallazgo crítico o la crea el Supervisor; qué hallazgos son críticos. El esquema admite ambos casos (`placed_by_id` nulo o informado). Que una retención abierta impida la asignación **sí** es firme: es el significado de "bloquear la asignación hasta su revisión y liberación autorizada". Relación con el estado `SAFETY_SUSPENDED`: ver P3 y P4.
- **Decidido por el usuario el 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`)**: un documento vencido solo genera alerta y **no** bloquea la asignación; por eso no existe un origen `DOCUMENT`. **Pendiente (P9)**: si un mantenimiento vencido genera retención; si la respuesta es sí, se añade el origen `MAINTENANCE` con su FK (cambio compatible).
- Las unidades remolcadas también pueden tener retenciones (p. ej. un defecto crítico en la inspección del semirremolque). **Pendiente (DB-13)**: si la retención de un remolcado impide engancharlo y si bloquea la asignación del cabezal al que está enganchado.
