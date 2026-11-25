# Dominio 11 — Catálogos y configuración

> Convenciones y bloque **[C]**: ver [`../README.md`](../README.md) § 5. Diagrama: [`../er-model.md`](../er-model.md) § 12. Dependencias entre apps: [`../README.md`](../README.md) § 15.
> **No hay app `catalogs`.** Cada catálogo vive en la app dueña de su significado y lleva su prefijo (`docs/ARCHITECTURE.md` de TASK-001, "Dónde viven los catálogos"; `.claude/rules/stack/database.md` § 3). El bloque común **[C]** se escribe una sola vez como **modelo abstracto de `core`**, del que hereda cada catálogo concreto. Este archivo reúne las fichas de los catálogos de bloque **[C]** para leerlos juntos; los parámetros escalares viven en `core_setting` (abajo).
> Corrección del 2026-11-25: una versión intermedia del 2026-11-24 (ISSUE-009, sin integrar) los había llevado a una app `catalogs` con prefijo `catalogs_`. Se revierte para seguir la decisión de arquitectura: un catálogo central cambiaría por los motivos de todos los dominios, y los que gobiernan lógica (`is_motorized`, nivel del tipo de documento) están protegidos por FK compuestas cuyo significado es del dominio.
> Las configuraciones con estructura propia se describen en el archivo de su dominio: tipo de documento con su nivel y su aplicabilidad ([`10-documents.md`](10-documents.md)), esquemas de posiciones de llantas ([`04-tires.md`](04-tires.md)), plantillas de inspección ([`05-inspections.md`](05-inspections.md)), reglas de enganche ([`02-vehicles.md`](02-vehicles.md)), correspondencia tipo de unidad y peso → categorías ([`07-assignments.md`](07-assignments.md)) y reglas de alerta ([`08-notifications.md`](08-notifications.md)).

## Dónde vive cada catálogo
| Catálogo | App | Tabla | Ficha |
|---|---|---|---|
| Tipo de unidad (motorizada o remolcada) | `vehicles` | `vehicles_unit_type` | aquí |
| Configuración de la Tabla del MTOP | `vehicles` | `vehicles_axle_configuration` | aquí |
| Marca y modelo de unidad | `vehicles` | `vehicles_vehicle_brand`, `vehicles_vehicle_model` | aquí |
| Tipo de combustible | `vehicles` | `vehicles_fuel_type` | aquí |
| Reglas de enganche entre tipos | `vehicles` | `vehicles_unit_type_coupling_rule` | [`02-vehicles.md`](02-vehicles.md) |
| Tipo de mantenimiento, taller | `maintenance` | `maintenance_type`, `maintenance_provider` | aquí |
| Marca de llanta, motivo de retiro | `tires` | `tires_tire_brand`, `tires_retirement_reason` | aquí |
| Esquema de posiciones de llantas | `tires` | `tires_tire_position_layout` | [`04-tires.md`](04-tires.md) |
| Categoría de licencia ANT, estado laboral | `drivers` | `drivers_license_category`, `drivers_employment_status` | aquí |
| Categoría de novedad | `incidents` | `incidents_incident_category` | aquí |
| Tipo de documento y tipos de unidad a los que aplica | `documents` | `documents_document_type`, `documents_document_type_unit_type` | [`10-documents.md`](10-documents.md) |
| Correspondencia tipo de unidad y peso → categorías | `assignments` | `assignments_license_category_rule` | [`07-assignments.md`](07-assignments.md) |
| Configuración por tipo de alerta y umbrales | `alerts` | `alerts_alert_rule`, `alerts_alert_rule_threshold` | [`08-notifications.md`](08-notifications.md) |
| Parámetros escalares | `core` | `core_setting` | aquí |

Toda FK hacia un catálogo va hacia su propia app o hacia una app inferior (`docs/ARCHITECTURE.md`, regla 1 de dependencias): por ejemplo, `documents`, `tires` e `inspections` apuntan a `vehicles_unit_type`, y `assignments` apunta a `vehicles_unit_type` y a `drivers_license_category`. Un catálogo que necesiten dos apps del mismo nivel no puede vivir en ninguna de ellas: ver el caso del taller en `tires_tire_event` ([`04-tires.md`](04-tires.md)).

## Reglas comunes de los catálogos (bloque [C], modelo abstracto de `core`)
- Columnas: `id`, `code`, `name`, `description`, `is_active`, `sort_order`, `created_at`, `updated_at`.
- `UNIQUE (upper(code))` y `UNIQUE (lower(name))` con nombres `<tabla>_code_uniq` y `<tabla>_name_uniq`. El modelo abstracto las declara con `%(app_label)s` y `%(class)s` en el nombre, y cada tabla concreta lo fija con su `Meta.db_table`.
- `CHECK (code ~ '^[A-Z0-9_]{1,40}$')`: códigos estables y legibles en informes y migraciones de datos.
- Toda FK hacia un catálogo es `ON DELETE RESTRICT`; un valor en uso se desactiva, no se borra.
- Índices: los de las restricciones únicas; las listas desplegables filtran `WHERE is_active` sobre tablas de pocas filas, sin índice adicional.
- **Valores iniciales ("precarga")**: los catálogos nacen vacíos salvo que el usuario apruebe una lista. La precarga la carga una migración de datos **de la app dueña** con filas **editables y desactivables** desde la configuración; no son valores fijos del esquema ni del código. Listas con precarga:
  - tipos de mantenimiento de la sección 4 (no fijan ningún intervalo ni umbral);
  - tipos de unidad, categorías de licencia ANT y tipos de documento, aprobados por el usuario el 2026-11-24 (`CHANGE:flota-quito-remolques`); los atributos que el usuario no fijó se marcan como propuesta **a confirmar**;
  - configuraciones del MTOP (solo los códigos; pesos y ejes **a verificar**, P62).
  Los motivos de retiro de llantas los confirma el usuario (P14). La correspondencia tipo de unidad + peso → categorías **no** se precarga hasta que el usuario la valide (P7).

## App `vehicles`

### `vehicles_unit_type`
Tipo de unidad. Decide si la unidad es motorizada o remolcada, que es lo único que el código necesita saber del tipo: el resto (nombre, orden, qué tipos remolcan a cuáles, qué documentos y categorías de licencia le aplican) es configuración.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `is_motorized` | `boolean` | NO | | `true`: tiene motor y odómetro propios y puede ser cabezal. `false`: unidad remolcada. **Sin valor por defecto** |

- Restricciones: únicas de **[C]**; `vehicles_unit_type_motorized_uniq`: `UNIQUE (id, is_motorized)`. Redundante como clave, existe para ser destino de las FK compuestas de `vehicles_vehicle` y `vehicles_unit_type_coupling_rule` ([`02-vehicles.md`](02-vehicles.md)): así el carácter motorizado de un tipo no puede cambiar mientras haya unidades o reglas de ese tipo.
- Por qué catálogo y no `CHECK`: el usuario pidió un tipo configurable; el código solo ramifica por `is_motorized`, no por el tipo concreto.
- **Precarga** (aprobada como lista por el usuario, `CHANGE:flota-quito-remolques`; editable):

| `code` | `name` | `is_motorized` |
|---|---|---|
| `RIGID_TRUCK` | Camión rígido | `true` |
| `TRACTOR_TRUCK` | Tractocamión | `true` |
| `DUMP_TRUCK` | Volqueta | `true` |
| `SEMITRAILER` | Semirremolque | `false` |
| `TRAILER` | Remolque | `false` |

- Si el usuario admite varios remolcados por cabezal (P55, DB-6), el máximo por tipo de cabezal sería una columna nueva nula `max_towed_units smallint` (cambio compatible). Hoy no existe.

### `vehicles_axle_configuration`
Configuración de la unidad según la Tabla Nacional de Pesos y Dimensiones del MTOP (p. ej. `2D`, `3A`, `3S2`, `3S3`, `2R2`). La usan `vehicles` (unidad y enganche) y `tires` (esquemas de posiciones, app superior).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | `code` = código de la Tabla. El `CHECK` de código de **[C]** admite `2D` o `3S2` |
| `scope` | `varchar(12)` | NO | | `UNIT` (unidad sola: `2D`, `3A`) o `COMBINATION` (conjunto articulado o con remolque: `3S2`, `3S3`, `2R2`) |
| `axle_count` | `smallint` | SÍ | | Número total de ejes de la configuración |
| `max_gross_weight_kg` | `numeric(10,2)` | SÍ | | Peso bruto máximo permitido por la Tabla. **A verificar** con la versión vigente (P62): nulo hasta que se confirme |
| `regulation_reference` | `varchar(120)` | SÍ | | Edición o resolución de la Tabla de la que sale el dato (**a verificar**) |

- Restricciones: únicas de **[C]**; `vehicles_axle_configuration_scope_chk`: `scope IN ('UNIT','COMBINATION')`; `vehicles_axle_configuration_values_chk`: `(axle_count IS NULL OR axle_count > 0) AND (max_gross_weight_kg IS NULL OR max_gross_weight_kg > 0)`.
- **Decisión: catálogo y no atributo de texto.**
  - Los códigos vienen de una tabla oficial cerrada que cambia por resolución: un catálogo se actualiza con datos, mientras que un `CHECK` con la lista exigiría una migración por código nuevo y un texto libre admitiría variantes (`3-S2`, `3s2`) que rompen los reportes por configuración.
  - Cada código tiene atributos propios (ejes, peso máximo, referencia normativa) que, como atributo de la unidad, habría que repetir en cada fila.
  - El peso máximo permite que la aplicación **sugiera** cuándo una unidad necesita el certificado de operación del MTOP (peso bruto mayor que el de la Tabla). No es una regla automática: el exceso también depende de dimensiones y de la carga, y la versión vigente de la Tabla está **a verificar**. La exigencia del certificado se marca por unidad ([`10-documents.md`](10-documents.md), `documents_vehicle_document_requirement`).
- **Precarga** (códigos citados por el usuario; editable): `2D`, `3A` (`UNIT`); `3S2`, `3S3`, `2R2` (`COMBINATION`). Ejes, pesos máximos y referencia, **a verificar** con el MTOP; se cargan nulos.
- **Pendiente (DB-14 ↔ P35)**: si en una unidad articulada se registra el código del conjunto (`3S2` en el tractocamión y en el semirremolque, como en el ejemplo del usuario) o un código propio de la unidad. El esquema admite ambas cosas (`scope`), y el enganche puede registrar además la combinación real que forman (`vehicles_coupling.combination_configuration_id`).

### `vehicles_vehicle_brand`
Marca de unidad. Bloque **[C]** sin columnas adicionales.
- `vehicles_vehicle_brand_code_uniq`: `UNIQUE (upper(code))`; `vehicles_vehicle_brand_name_uniq`: `UNIQUE (lower(name))`.

### `vehicles_vehicle_model`
Modelo de una marca. Es el ámbito de los planes de mantenimiento "por modelo" (sección 4), que viven en `maintenance` (app superior).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | `code` y `name` únicos dentro de la marca |
| `brand_id` | `bigint` | NO | | FK `vehicles_vehicle_brand` `RESTRICT` |

- `vehicles_vehicle_model_brand_name_uniq`: `UNIQUE (brand_id, lower(name))`. Dos marcas pueden tener un modelo con el mismo nombre. Sustituye a la única global de nombre de **[C]**.
- `vehicles_vehicle_model_brand_code_uniq`: `UNIQUE (brand_id, upper(code))`. Sustituye a la única global de código de **[C]**.
- Índice: el de `brand_id` lo cubre la restricción única compuesta (`db_index=False` en la FK).

### `vehicles_fuel_type`
Tipo de combustible (sección 3). Bloque **[C]**. Valores a confirmar (p. ej. diésel).

## App `maintenance`

### `maintenance_type`
Tipo de mantenimiento (sección 4: cambio de aceite, filtros, frenos, dirección, eléctrico, suspensión, transmisión, refrigeración, cambio de llantas, otros). Bloque **[C]**. Las tareas propias de las remolcadas (quinta rueda, perno rey) son filas más.

### `maintenance_provider`
Taller o proveedor. **SUPUESTO (pendiente de confirmar, P11)**: catálogo propio en lugar de texto libre, para poder reportar costos por proveedor. Lo usa `maintenance_record`.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `ruc` | `varchar(13)` | SÍ | | RUC del proveedor (Ecuador) |
| `is_internal` | `boolean` | NO | | Taller propio de la planta. Sin valor por defecto |
| `phone` | `varchar(20)` | SÍ | | |
| `email` | `varchar(254)` | SÍ | | |

- `maintenance_provider_ruc_uniq`: `UNIQUE (ruc) WHERE ruc IS NOT NULL`.
- `maintenance_provider_ruc_chk`: `ruc IS NULL OR ruc ~ '^[0-9]{10}[0-9]{3}$'` (13 dígitos). El dígito verificador y el establecimiento (`001`) los valida la aplicación.
- `tires` no puede apuntar a esta tabla: `maintenance` y `tires` son del mismo nivel y no se referencian entre sí (regla 2 de dependencias de ARCHITECTURE). Ver `tires_tire_event` en [`04-tires.md`](04-tires.md).

## App `tires`

### `tires_tire_brand`
Marca de llanta. Bloque **[C]**.

### `tires_retirement_reason`
Motivo de retiro de una llanta (sección 5). Bloque **[C]**. Valores a confirmar por el usuario (no se inventan motivos; P14).

## App `drivers`

### `drivers_license_category`
Categoría de licencia de la ANT. Bloque **[C]**; `code` es la letra o código oficial. Configurable: se pueden añadir categorías sin cambiar código. Qué categorías permite cada unidad lo dice `assignments_license_category_rule` ([`07-assignments.md`](07-assignments.md)), que vive en `assignments` porque cruza un dato de `vehicles` con uno de `drivers`.

**Precarga** (`docs/PROJECT.md`, `CHANGE:flota-quito-remolques`; editable):

| `code` | `name` | `description` |
|---|---|---|
| `C` | Categoría C | Vehículos livianos de hasta 3,5 t |
| `E` | Categoría E | Vehículos pesados de más de 3,5 t con o sin remolque, tráileres y volquetas |
| `G` | Categoría G | Maquinaria pesada y montacargas |

Si una categoría habilita las inferiores: **pendiente (P7)**. Si se confirma, la tabla de equivalencias (`drivers_license_category_coverage`) viviría en `drivers`, porque solo relaciona categorías entre sí.

### `drivers_employment_status`
Estado laboral del conductor (sección 7). Bloque **[C]**. Valores: **pendiente (P19)**. Si el usuario decide que ciertos estados impiden asignar, se añadirá un indicador configurable; hoy no existe porque la especificación no lo pide.

## App `incidents`

### `incidents_incident_category`
Categoría de novedad o incidencia. Bloque **[C]**. Provisional, como `incidents_incident` (P21).

## App `core`

### `core_setting`
Parámetros globales escalares que gobiernan procesos y que el usuario debe poder cambiar sin tocar código. No sustituye a las tablas de configuración con estructura (planes, umbrales, plantillas).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `key` | `varchar(100)` | NO | | PK. Clave con espacio de nombres (`inspections.week_start_day`) |
| `value` | `jsonb` | NO | | Valor; su forma la valida la aplicación con un esquema por clave |
| `description` | `text` | NO | | Qué controla |
| `updated_at` | `timestamptz` | NO | `now()` | |

- Restricciones: `core_setting_key_chk`: `key ~ '^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$'`.
- **Sin `updated_by_id`**: `core` es el módulo más bajo del grafo y no tiene FK hacia `users`. Quién cambió un parámetro y cuándo lo registra `audit_log` en la misma transacción (acción `UPDATE` sobre `core_setting`), que ya es la fuente de autoría de las operaciones críticas. Dónde vive el servicio que lo modifica (necesita permisos y auditoría) es decisión de `backend-developer` dentro de ARCHITECTURE; no cambia el esquema.
- Solo se admiten claves declaradas en el código (lista cerrada, con su esquema); una clave desconocida es un error. Cada cambio se audita.
- Claves previstas:

| Clave | Precarga | Uso |
|---|---|---|
| `drivers.license_initial_points` | `30` (`docs/PROJECT.md`) | Saldo con que la aplicación propone el registro `INITIAL` de puntos y máximo admitido al registrar un saldo |
| `drivers.license_validity_years` | `5` (`docs/PROJECT.md`) | Años con que la aplicación propone `expires_on` al registrar o renovar una licencia; la fecha real se toma de la licencia |
| `inspections.week_start_day` (o ventana móvil) | pendiente (P16) | Definición de semana de inspección |
| frecuencia de inspección | pendiente (P15, P16) | |

  El umbral de alerta de puntos no es un parámetro escalar: es un umbral de la regla `LICENSE_POINTS_LOW` (varios niveles posibles). La frecuencia de evaluación del motor de alertas (P23) es configuración del planificador de tareas (`ALERTS_EVALUATION_SCHEDULE`, ARCHITECTURE), no de esta tabla.
