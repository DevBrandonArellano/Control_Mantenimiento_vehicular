# Dominio 11 — Catálogos y configuración

> Convenciones y bloque **[C]**: ver [`../README.md`](../README.md) § 5. Diagrama: [`../er-model.md`](../er-model.md) § 12. Dependencias entre apps: [`../README.md`](../README.md) § 15.
> **App `catalogs`** (módulo `catalogs` de `docs/ARCHITECTURE.md`, TASK-001: "catálogos configurables (marcas, modelos, talleres, categorías de licencia y los que se definan)"), más `core_setting` (app `core`). Corrección del 2026-11-24 (ISSUE-009): los catálogos que en la v1 vivían en cada app (`vehicles_*`, `maintenance_*`, `tires_*`, `drivers_*`, `incidents_*`) pasan aquí, porque varios los usan módulos de distinto nivel o del mismo nivel (p. ej. el taller lo usan `maintenance` y `tires`, que no pueden referenciarse entre sí; el tipo de unidad lo usan `vehicles`, `documents`, `inspections`, `tires` y la regla de categorías). `catalogs` está por debajo de todos ellos, así que toda FK hacia un catálogo va hacia abajo. **Pendiente de alinear con ARCHITECTURE (TASK-001)**: que `catalogs` incluya también tipos de unidad, configuraciones del MTOP, tipos de combustible y de mantenimiento, marcas de llanta, motivos de retiro, estados laborales y categorías de novedad.
> Siguen en su app las configuraciones con estructura propia del dominio: el tipo de documento con su nivel y su aplicabilidad ([`10-documents.md`](10-documents.md)), los esquemas de posiciones de llantas ([`04-tires.md`](04-tires.md)), las plantillas de inspección ([`05-inspections.md`](05-inspections.md)), las reglas de enganche ([`02-vehicles.md`](02-vehicles.md)) y las reglas de alerta ([`08-notifications.md`](08-notifications.md)).

## Reglas comunes de los catálogos
- Bloque **[C]**: `id`, `code`, `name`, `description`, `is_active`, `sort_order`, `created_at`, `updated_at`.
- `UNIQUE (upper(code))` y `UNIQUE (lower(name))` con nombres `<tabla>_code_uniq` y `<tabla>_name_uniq`.
- `CHECK (code ~ '^[A-Z0-9_]{1,40}$')`: códigos estables y legibles en informes y migraciones de datos.
- Toda FK hacia un catálogo es `ON DELETE RESTRICT`; un valor en uso se desactiva, no se borra.
- Índices: los de las restricciones únicas; las listas desplegables filtran `WHERE is_active` sobre tablas de pocas filas, sin índice adicional.
- **Valores iniciales ("precarga")**: los catálogos nacen vacíos salvo que el usuario apruebe una lista. La precarga la carga una migración de datos con filas **editables y desactivables** desde la configuración; no son valores fijos del esquema ni del código. Listas con precarga:
  - tipos de mantenimiento de la sección 4 (no fijan ningún intervalo ni umbral);
  - tipos de unidad, categorías de licencia ANT y tipos de documento, aprobados por el usuario el 2026-11-24 (`CHANGE:flota-quito-remolques`); los atributos que el usuario no fijó se marcan como propuesta **a confirmar**;
  - configuraciones del MTOP (solo los códigos; pesos y ejes **a verificar**).
  Los motivos de retiro de llantas los confirma el usuario (P14). La correspondencia tipo de unidad + peso → categorías **no** se precarga hasta que el usuario la valide (P7; ver `catalogs_license_category_rule`).

## `catalogs_unit_type`
Tipo de unidad. Decide si la unidad es motorizada o remolcada, que es lo único que el código necesita saber del tipo: el resto (nombre, orden, qué tipos remolcan a cuáles, qué documentos y categorías de licencia le aplican) es configuración.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `is_motorized` | `boolean` | NO | | `true`: tiene motor y odómetro propios y puede ser cabezal. `false`: unidad remolcada. **Sin valor por defecto** |

- Restricciones: únicas de **[C]**; `catalogs_unit_type_motorized_uniq`: `UNIQUE (id, is_motorized)`. Redundante como clave, existe para ser destino de las FK compuestas de `vehicles_vehicle` y `vehicles_unit_type_coupling_rule` ([`02-vehicles.md`](02-vehicles.md)): así el carácter motorizado de un tipo no puede cambiar mientras haya unidades o reglas de ese tipo.
- Por qué catálogo y no `CHECK`: el usuario pidió un tipo configurable; el código solo ramifica por `is_motorized`, no por el tipo concreto.
- **Precarga** (aprobada como lista por el usuario, `CHANGE:flota-quito-remolques`; editable):

| `code` | `name` | `is_motorized` |
|---|---|---|
| `RIGID_TRUCK` | Camión rígido | `true` |
| `TRACTOR_TRUCK` | Tractocamión | `true` |
| `DUMP_TRUCK` | Volqueta | `true` |
| `SEMITRAILER` | Semirremolque | `false` |
| `TRAILER` | Remolque | `false` |

## `catalogs_axle_configuration`
Configuración de la unidad según la Tabla Nacional de Pesos y Dimensiones del MTOP (p. ej. `2D`, `3A`, `3S2`, `3S3`, `2R2`). La usan `vehicles` (unidad y enganche) y `tires` (esquemas de posiciones).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | `code` = código de la Tabla. El `CHECK` de código de **[C]** admite `2D` o `3S2` |
| `scope` | `varchar(12)` | NO | | `UNIT` (unidad sola: `2D`, `3A`) o `COMBINATION` (conjunto articulado o con remolque: `3S2`, `3S3`, `2R2`) |
| `axle_count` | `smallint` | SÍ | | Número total de ejes de la configuración |
| `max_gross_weight_kg` | `numeric(10,2)` | SÍ | | Peso bruto máximo permitido por la Tabla. **A verificar** con la versión vigente: nulo hasta que se confirme |
| `regulation_reference` | `varchar(120)` | SÍ | | Edición o resolución de la Tabla de la que sale el dato (**a verificar**) |

- Restricciones: únicas de **[C]**; `catalogs_axle_configuration_scope_chk`: `scope IN ('UNIT','COMBINATION')`; `catalogs_axle_configuration_values_chk`: `(axle_count IS NULL OR axle_count > 0) AND (max_gross_weight_kg IS NULL OR max_gross_weight_kg > 0)`.
- **Decisión: catálogo y no atributo de texto.**
  - Los códigos vienen de una tabla oficial cerrada que cambia por resolución: un catálogo se actualiza con datos, mientras que un `CHECK` con la lista exigiría una migración por código nuevo y un texto libre admitiría variantes (`3-S2`, `3s2`) que rompen los reportes por configuración.
  - Cada código tiene atributos propios (ejes, peso máximo, referencia normativa) que, como atributo de la unidad, habría que repetir en cada fila.
  - El peso máximo permite que la aplicación **sugiera** cuándo una unidad necesita el certificado de operación del MTOP (peso bruto mayor que el de la Tabla). No es una regla automática: el exceso también depende de dimensiones y de la carga, y la versión vigente de la Tabla está **a verificar** (`docs/PROJECT.md`, Restricciones). La exigencia del certificado se marca por unidad ([`10-documents.md`](10-documents.md), `documents_vehicle_document_requirement`).
- **Precarga** (códigos citados por el usuario; editable): `2D`, `3A` (`UNIT`); `3S2`, `3S3`, `2R2` (`COMBINATION`). Ejes, pesos máximos y referencia, **a verificar** con el MTOP; se cargan nulos.
- **Pendiente (DB-14)**: si en una unidad articulada se registra el código del conjunto (`3S2` en el tractocamión y en el semirremolque, como en el ejemplo del usuario) o un código propio de la unidad. El esquema admite ambas cosas (`scope`), y el enganche puede registrar además la combinación real que forman (`vehicles_coupling.combination_configuration_id`).

## `catalogs_vehicle_brand`
Catálogo de marcas de vehículo. Bloque **[C]** sin columnas adicionales.
- `catalogs_vehicle_brand_code_uniq`: `UNIQUE (upper(code))`; `catalogs_vehicle_brand_name_uniq`: `UNIQUE (lower(name))`.

## `catalogs_vehicle_model`
Modelo de vehículo de una marca. Es el ámbito de los planes de mantenimiento "por modelo" (sección 4).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | `code` y `name` únicos dentro de la marca |
| `brand_id` | `bigint` | NO | | FK `catalogs_vehicle_brand` `RESTRICT` |

- `catalogs_vehicle_model_brand_name_uniq`: `UNIQUE (brand_id, lower(name))`. Dos marcas pueden tener un modelo con el mismo nombre.
- `catalogs_vehicle_model_brand_code_uniq`: `UNIQUE (brand_id, upper(code))`.
- Índice: el de `brand_id` lo cubre la restricción única compuesta (`db_index=False` en la FK).

## `catalogs_fuel_type`
Tipo de combustible (sección 3). Bloque **[C]**. Valores a confirmar (p. ej. diésel).

## `catalogs_maintenance_type`
Tipo de mantenimiento (sección 4: cambio de aceite, filtros, frenos, dirección, eléctrico, suspensión, transmisión, refrigeración, cambio de llantas, otros). Bloque **[C]**.

## `catalogs_maintenance_provider`
Taller o proveedor. **SUPUESTO (pendiente de confirmar, P11)**: catálogo propio en lugar de texto libre, para poder reportar costos por proveedor. Lo usan `maintenance_record` y `tires_tire_event` (reparación de llantas).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `ruc` | `varchar(13)` | SÍ | | RUC del proveedor (Ecuador) |
| `is_internal` | `boolean` | NO | | Taller propio de la planta. Sin valor por defecto |
| `phone` | `varchar(20)` | SÍ | | |
| `email` | `varchar(254)` | SÍ | | |

- `catalogs_maintenance_provider_ruc_uniq`: `UNIQUE (ruc) WHERE ruc IS NOT NULL`.
- `catalogs_maintenance_provider_ruc_chk`: `ruc IS NULL OR ruc ~ '^[0-9]{10}[0-9]{3}$'` (13 dígitos). El dígito verificador y el establecimiento (`001`) los valida la aplicación.

## `catalogs_tire_brand`
Marca de llanta. Bloque **[C]**.

## `catalogs_tire_retirement_reason`
Motivo de retiro de una llanta (sección 5). Bloque **[C]**. Valores a confirmar por el usuario (no se inventan motivos; P14).

## `catalogs_license_category`
Categoría de licencia de la ANT. Bloque **[C]**; `code` es la letra o código oficial. Configurable: se pueden añadir categorías sin cambiar código. Qué categorías permite cada unidad lo dice `catalogs_license_category_rule` (abajo).

**Precarga** (`docs/PROJECT.md`, `CHANGE:flota-quito-remolques`; editable):

| `code` | `name` | `description` |
|---|---|---|
| `C` | Categoría C | Vehículos livianos de hasta 3,5 t |
| `E` | Categoría E | Vehículos pesados de más de 3,5 t con o sin remolque, tráileres y volquetas |
| `G` | Categoría G | Maquinaria pesada y montacargas |

Si una categoría habilita las inferiores: **pendiente (P7)**.

## `catalogs_license_category_rule`
Correspondencia configurable **tipo de unidad + peso bruto vehicular → categorías de licencia permitidas** (`docs/PROJECT.md`). Sustituye a la columna `vehicles_vehicle.required_license_category_id` de la v1: la categoría no se teclea en cada unidad, sino que se deduce de su tipo y su peso, y cambiar la norma es cambiar filas.

**Decisión de ubicación (ISSUE-009, opción (e))**: vive en `catalogs`, no en `drivers` ni en `assignments`.
- En `drivers` (v1) era una FK de `drivers` hacia el tipo de unidad de `vehicles`, y `drivers` no depende de `vehicles` en el grafo de TASK-001 (son del mismo nivel).
- En `catalogs`, sus dos FK (tipo de unidad y categoría) apuntan dentro de la propia app: no cruza ningún módulo. `docs/ARCHITECTURE.md` ya pone las categorías de licencia en `catalogs`, y el tipo de unidad pasa allí porque lo usan varios módulos.
- Es **configuración**, no política: dice qué categorías corresponden a un tipo y un peso. La **política** (qué unidades del conjunto se comprueban y qué pasa si no hay regla: DB-8; equivalencias entre categorías: P7) vive en `assignments/domain`, que lee la regla a través de `catalogs.selectors`.
- `assignments` se descarta como ubicación porque la tabla se configura con las licencias (MILESTONE-05) y `assignments` no existe hasta MILESTONE-06; además, la ficha del conductor y los reportes ("conductores habilitados para esta unidad") la consultan sin pasar por una asignación.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `unit_type_id` | `bigint` | NO | | FK `catalogs_unit_type` `RESTRICT` |
| `license_category_id` | `bigint` | NO | | FK `catalogs_license_category` `RESTRICT`. Categoría que permite conducir la unidad |
| `gross_weight_over_kg` | `numeric(10,2)` | SÍ | | Límite inferior **exclusivo** del PBV ("más de 3,5 t" → `3500`). Nulo = sin límite inferior |
| `gross_weight_up_to_kg` | `numeric(10,2)` | SÍ | | Límite superior **inclusivo** del PBV ("hasta 3,5 t" → `3500`). Nulo = sin límite superior |
| `weight_range` | `numrange` | NO | generada | `numrange(gross_weight_over_kg, gross_weight_up_to_kg, '(]')`. Columna generada almacenada |
| `is_active` | `boolean` | NO | `true` | |
| `notes` | `text` | SÍ | | Referencia normativa (**a verificar** con la ANT) |
| bloques **[T]** y **[A]** | | | | |

- Semántica: las categorías permitidas para una unidad son las de las reglas activas con su `unit_type_id` cuyo `weight_range` contiene su `gross_vehicle_weight_kg`. Varias filas para la misma unidad expresan "C o E".
- Restricciones:
  - `catalogs_license_category_rule_weights_chk`: `(gross_weight_over_kg IS NULL OR gross_weight_over_kg >= 0) AND (gross_weight_up_to_kg IS NULL OR gross_weight_up_to_kg > 0) AND (gross_weight_over_kg IS NULL OR gross_weight_up_to_kg IS NULL OR gross_weight_over_kg < gross_weight_up_to_kg)`.
  - `catalogs_license_category_rule_overlap_excl`: `EXCLUDE USING gist (unit_type_id WITH =, license_category_id WITH =, weight_range WITH &&) WHERE (is_active)`. La misma categoría no se declara dos veces para tramos de peso que se cruzan. `ExclusionConstraint` nativa de Django.
- Índices: el GiST de la exclusión sirve la consulta de la asignación (`unit_type_id = T AND weight_range @> W`).
- **Propuesta de precarga, no aprobada (P7)**. TASK-002 (P7) establece que las descripciones de C, E y G orientan, pero que la tabla inicial la aporta o valida el usuario, porque es regla de seguridad operativa. Por eso la migración de datos **no** carga esta tabla hasta que el usuario la valide. La propuesta, deducida de las descripciones y **a verificar** con la ANT, es:

| Tipo de unidad | Tramo de PBV | Categoría |
|---|---|---|
| `RIGID_TRUCK` | hasta 3.500 kg | C |
| `RIGID_TRUCK` | más de 3.500 kg | E |
| `DUMP_TRUCK` | cualquiera | E |
| `TRACTOR_TRUCK` | cualquiera | E |
| `SEMITRAILER`, `TRAILER` | cualquiera | E |

  Las filas de las remolcadas solo tendrían efecto si la validación de la asignación considera también las unidades enganchadas (**DB-8**, P53). La categoría G no tiene filas: la flota no incluye maquinaria pesada ni montacargas.
- **Pendiente (DB-8)**: qué unidades se comprueban al asignar y qué ocurre con una unidad para la que no hay ninguna regla configurada. Es regla de seguridad operativa: el esquema no la decide (ver [`../integrity.md`](../integrity.md) § 2.3).

## `catalogs_employment_status`
Estado laboral del conductor (sección 7). Bloque **[C]**. Valores: **pendiente (P19)**. Si el usuario decide que ciertos estados impiden asignar, se añadirá un indicador configurable; hoy no existe porque la especificación no lo pide.

## `catalogs_incident_category`
Categoría de novedad o incidencia. Bloque **[C]**. Provisional, como `incidents_incident` (P21).

## `documents_document_type`
Tipo de documento legal (configurable, `docs/PROJECT.md`): nivel, tipos de unidad a los que aplica, si vence, antelación de las alertas y si requiere adjunto. **Se queda en la app `documents`**: su nivel, su exigibilidad y su aplicabilidad son reglas del dominio documental, y solo lo usan tablas de `documents`. Se describe aquí para verlo junto a los demás catálogos.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `level` | `varchar(10)` | NO | | `COMPANY` (documento de la empresa) o `UNIT` (documento de cada unidad). `DRIVER` se añadiría si P19 pide documentos del conductor |
| `has_expiry` | `boolean` | NO | | El documento vence. Sin valor por defecto |
| `requires_attachment` | `boolean` | NO | | Exige al menos un adjunto (escaneo) al registrarlo o renovarlo. Sin valor por defecto |
| `is_mandatory` | `boolean` | NO | | Exigible por defecto: a la empresa (`COMPANY`) o a toda unidad de un tipo al que aplica (`UNIT`); una unidad concreta puede tener una excepción (`documents_vehicle_document_requirement`). Si falta o venció, es "documentación pendiente" (sección 9). Sin valor por defecto |

- Restricciones: únicas de **[C]**; `documents_document_type_level_chk`: `level IN ('COMPANY','UNIT')`; `documents_document_type_level_uniq`: `UNIQUE (id, level)`, destino de las FK compuestas que garantizan que un documento de empresa usa un tipo de empresa y uno de unidad, un tipo de unidad. Un tipo en uso no puede cambiar de nivel (`ON UPDATE RESTRICT`).
- **Tipos de unidad a los que aplica**: tabla `documents_document_type_unit_type` ([`10-documents.md`](10-documents.md)).
- **Antelación de las alertas**: no es una columna, sino umbrales de la regla `DOCUMENT_PENDING` vinculados al tipo por `documents_document_type_alert_threshold` ([`10-documents.md`](10-documents.md)). Así cada tipo puede tener varios avisos (p. ej. 60 y 15 días antes, y al vencer) con su prioridad, con el mismo mecanismo que licencias y garantías. Sin valores precargados: la antelación está **pendiente** en `docs/PROJECT.md`.
- **No hay columna de bloqueo**: un documento vencido no bloquea la asignación (`CHANGE:p34-p18-docs-legales-offline`).
- **Precarga** (lista de `docs/PROJECT.md`, `CHANGE:flota-quito-remolques`; editable). Los valores marcados "propuesta" no los fijó el usuario y debe confirmarlos:

| `code` | `name` | `level` | `has_expiry` | `requires_attachment` | `is_mandatory` | Tipos de unidad |
|---|---|---|---|---|---|---|
| `ANT_OWN_ACCOUNT_AUTHORIZATION` | Autorización de operación de la ANT para transporte por cuenta propia | `COMPANY` | `true` (10 años, renovable) | `true` (propuesta) | `true` | — |
| `ANT_UNIT_ENABLEMENT` | Habilitación de la unidad en la autorización de la ANT | `UNIT` | `true` (propuesta: ligada a la autorización) | `true` (propuesta) | `true` | los cinco |
| `CIVIL_LIABILITY_POLICY` | Póliza de responsabilidad civil (exigida a personas jurídicas para la habilitación) | `UNIT` | `true` | `true` (propuesta) | `true` | los cinco |
| `AMT_REGISTRATION` | Matrícula anual ante la AMT (incluye el SPPAT) | `UNIT` | `true` | `true` (propuesta) | `true` | los cinco |
| `AMT_TECHNICAL_REVIEW` | Revisión técnica vehicular ante la AMT (vigencia 1 año) | `UNIT` | `true` | `true` (propuesta) | `true` | motorizadas; `SEMITRAILER` y `TRAILER` **a verificar** (si la AMT revisa los semirremolques por separado) |
| `MTOP_OPERATION_CERTIFICATE` | Certificado de operación del MTOP (unidad o carga que excede la Tabla Nacional de Pesos y Dimensiones) | `UNIT` | `true` (**a verificar**) | `true` (propuesta) | `false`: se exige por unidad con una excepción `is_required = true` | los cinco |

  Hasta que se verifique si la AMT revisa los remolcados por separado, la precarga **incluye** `SEMITRAILER` y `TRAILER` en la revisión técnica, porque olvidar un documento exigible es peor que un aviso de más; el usuario puede retirar las dos filas sin cambiar código. No es una regla de seguridad operativa: un documento solo alerta.
- **Pendiente** (ver [`10-documents.md`](10-documents.md)): campos por tipo y antelación de las alertas.

## `core_setting`
Parámetros globales escalares que gobiernan procesos y que el usuario debe poder cambiar sin tocar código. No sustituye a las tablas de configuración con estructura (planes, umbrales, plantillas). App `core`.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `key` | `varchar(100)` | NO | | PK. Clave con espacio de nombres (`inspections.week_start_day`) |
| `value` | `jsonb` | NO | | Valor; su forma la valida la aplicación con un esquema por clave |
| `description` | `text` | NO | | Qué controla |
| `updated_at` | `timestamptz` | NO | `now()` | |

- Restricciones: `core_setting_key_chk`: `key ~ '^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$'`.
- **Sin `updated_by_id`** (corrección del 2026-11-24): `core` es el módulo más bajo del grafo y no puede tener una FK hacia `users`. Quién cambió un parámetro y cuándo lo registra `audit_log` en la misma transacción (acción `UPDATE` sobre `core_setting`), que ya es la fuente de autoría de las operaciones críticas. **Pendiente de alinear con ARCHITECTURE (TASK-001)**: en qué app vive el servicio que modifica los parámetros (necesita `audit` y los permisos de `users`, que están por encima de `core`).
- Solo se admiten claves declaradas en el código (lista cerrada, con su esquema); una clave desconocida es un error. Cada cambio se audita.
- Claves previstas:

| Clave | Precarga | Uso |
|---|---|---|
| `drivers.license_initial_points` | `30` (`docs/PROJECT.md`) | Saldo con que la aplicación propone el registro `INITIAL` de puntos y máximo admitido al registrar un saldo |
| `drivers.license_validity_years` | `5` (`docs/PROJECT.md`) | Años con que la aplicación propone `expires_on` al registrar o renovar una licencia; la fecha real se toma de la licencia |
| `inspections.week_start_day` (o ventana móvil) | pendiente (P16) | Definición de semana de inspección |
| frecuencia de inspección | pendiente (P15, P16) | |

  El umbral de alerta de puntos no es un parámetro escalar: es un umbral de la regla `LICENSE_POINTS_LOW` (varios niveles posibles). La frecuencia de evaluación del motor de alertas (P23) es configuración del planificador de tareas (TASK-001), no de esta tabla.
