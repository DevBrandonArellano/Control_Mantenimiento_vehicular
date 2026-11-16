# Dominio 2 — Vehículos y kilometraje

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 2. Reglas de integridad: [`../integrity.md`](../integrity.md) § 2 y § 3.
> Sección 3 de la especificación. Fase 3 (MILESTONE-03).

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
Ficha de cada camión (sección 3). No se borra nunca.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `internal_code` | `varchar(30)` | NO | | Código interno |
| `plate` | `varchar(10)` | NO | | Placa normalizada: mayúsculas, sin espacios ni guiones |
| `vehicle_model_id` | `bigint` | NO | | FK `vehicles_vehicle_model` `RESTRICT`. La marca se obtiene del modelo (sin columna de marca: evita incoherencias) |
| `manufacture_year` | `smallint` | NO | | Año de fabricación |
| `chassis_number` | `varchar(30)` | NO | | Número de chasis (VIN de 17 caracteres o formato antiguo) |
| `engine_number` | `varchar(30)` | NO | | Número de motor |
| `current_odometer_km` | `integer` | NO | | Último kilometraje confirmado. Lo mantiene el registro de kilometraje, nunca se edita directamente (ver [`../integrity.md`](../integrity.md) § 3). Sin valor por defecto: el alta exige una lectura inicial |
| `acquisition_date` | `date` | NO | | Fecha de adquisición |
| `load_capacity_kg` | `numeric(10,2)` | NO | | Capacidad de carga. **SUPUESTO**: unidad kg (la especificación no da unidad) |
| `fuel_type_id` | `bigint` | NO | | FK `vehicles_fuel_type` `RESTRICT` |
| `operational_status` | `varchar(20)` | NO | | Estado operativo (ver abajo). Sin valor por defecto: el estado inicial lo decide P4 |
| `tire_layout_id` | `bigint` | SÍ | | FK `tires_tire_position_layout` `RESTRICT`. Esquema de posiciones de llantas (P13). Nula hasta configurarlo; se añade en la Fase 4 |
| `required_license_category_id` | `bigint` | SÍ | | FK `drivers_license_category` `RESTRICT`. Categoría de licencia que exige el vehículo (sección 7). **SUPUESTO (pendiente de confirmar, P7)**: nula hasta que el usuario defina la correspondencia; se añade en la Fase 5 |
| `notes` | `text` | SÍ | | Observaciones |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `vehicles_vehicle_internal_code_uniq`: `UNIQUE (upper(internal_code))`.
  - `vehicles_vehicle_plate_uniq`: `UNIQUE (plate)`. **SUPUESTO (P1)**: todos los camiones tienen placa porque circulan por vías públicas (decisión del usuario del 2026-11-16). Si hubiera vehículos sin placa (en trámite), pasa a nula con único parcial.
  - `vehicles_vehicle_chassis_number_uniq`: `UNIQUE (upper(chassis_number))`.
  - `vehicles_vehicle_engine_number_uniq`: `UNIQUE (upper(engine_number))`. Un cambio de motor actualiza el valor (auditado); el historial de motores no se pide.
  - `vehicles_vehicle_plate_format_chk`: `plate ~ '^[A-Z0-9]{5,10}$'`. Solo normalización; el formato exacto de placa ecuatoriana lo valida la aplicación, porque hay placas especiales y provisionales.
  - `vehicles_vehicle_manufacture_year_chk`: `manufacture_year BETWEEN 1950 AND 2100`. El límite superior real (año actual + 1) lo valida la aplicación: un `CHECK` no debe depender de `now()`.
  - `vehicles_vehicle_odometer_chk`: `current_odometer_km >= 0`.
  - `vehicles_vehicle_load_capacity_chk`: `load_capacity_kg > 0`.
  - `vehicles_vehicle_status_chk`: `operational_status IN ('AVAILABLE','ASSIGNED','IN_MAINTENANCE','OUT_OF_SERVICE','SAFETY_SUSPENDED')` (los cinco estados de la sección 3).
- Índices:
  - `vehicles_vehicle_status_idx` `(operational_status)`: indicadores del dashboard (camiones disponibles, asignados, en mantenimiento, fuera de servicio) y filtro de la tabla de vehículos. Baja cardinalidad, pero la tabla es pequeña y la consulta muy frecuente; se revisará con el plan real.
  - Los índices de las restricciones únicas sirven la búsqueda por placa y por código interno.
- Estado operativo:
  - Es un `varchar` con `CHECK` porque gobierna lógica (qué estados permiten asignar, P3).
  - **Pendiente (P3, P4)**: quién cambia cada estado, qué transiciones existen y cuáles son automáticas. El esquema no impone transiciones; cada cambio queda en `vehicles_vehicle_status_change`.
  - `ASSIGNED` duplica un hecho que también vive en `assignments_assignment` (hay una asignación en curso). Se mantiene porque la especificación lo lista como estado; la coherencia la asegura el servicio de asignaciones en la misma transacción, con la fila del vehículo bloqueada (ver [`../integrity.md`](../integrity.md) § 2.4).
- Pendiente: la baja definitiva de un vehículo (venta, chatarra) no está entre los cinco estados. Ver P4 en [`../open-questions.md`](../open-questions.md).

## `vehicles_odometer_reading`
Historial de kilometraje (sección 3): cada registro con kilometraje anterior, nuevo, fecha, usuario y observaciones. Solo inserción: no se modifica ni se borra; un error se anula (**[V]**) o se corrige con una nueva lectura de corrección.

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
  - `vehicles_odometer_reading_source_chk`: `source IN ('INITIAL','MANUAL','ASSIGNMENT_START','ASSIGNMENT_END','INSPECTION','MAINTENANCE','CORRECTION')`. **SUPUESTO (P5)**: qué fuentes actualizan el kilometraje; la lista cubre todas las que nombra la especificación. `CORRECTION` equivale a `is_correction = true` (`CHECK (is_correction = (source = 'CORRECTION'))`).
  - Coherencia de anulación **[V]**.
- Índices:
  - `vehicles_odometer_reading_vehicle_recent_idx` `(vehicle_id, recorded_at DESC, id DESC) WHERE voided_at IS NULL`: historial de kilometraje de la ficha del vehículo y obtención de la última lectura válida. Sustituye al índice simple de la FK.
- Relación con otros registros: la asignación, la inspección y el mantenimiento que generan una lectura guardan su `odometer_reading_id` (FK única y nula). Así cada lectura sabe de dónde viene sin un arco de FK en esta tabla.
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
- **Pendiente**: si un documento legal vencido o un mantenimiento vencido generan retención es una regla de seguridad operativa que decide el usuario (`docs/PROJECT.md`, P9). Si la respuesta es sí, se añaden los orígenes `DOCUMENT` y `MAINTENANCE` con su FK (cambio compatible).
