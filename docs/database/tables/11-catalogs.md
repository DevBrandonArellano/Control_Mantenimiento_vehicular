# Dominio 11 — Catálogos y configuración

> Convenciones y bloque **[C]**: ver [`../README.md`](../README.md) § 5. Diagrama: [`../er-model.md`](../er-model.md) § 12.
> Cada catálogo vive en la app que lo usa (su prefijo lo indica); aquí se reúnen para verlos juntos. Marcas y modelos, tipos de unidad (`vehicles_unit_type`), configuraciones del MTOP (`vehicles_axle_configuration`) y reglas de enganche están en [`02-vehicles.md`](02-vehicles.md); la correspondencia tipo de unidad + peso → categorías de licencia (`drivers_license_category_rule`), en [`06-drivers.md`](06-drivers.md); el esquema de posiciones de llantas, en [`04-tires.md`](04-tires.md), porque son parte central de su dominio.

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
  Los motivos de retiro de llantas los confirma el usuario (P14).

## `vehicles_fuel_type`
Tipo de combustible (sección 3). Bloque **[C]**. Valores a confirmar (p. ej. diésel).

## `maintenance_type`
Tipo de mantenimiento (sección 4: cambio de aceite, filtros, frenos, dirección, eléctrico, suspensión, transmisión, refrigeración, cambio de llantas, otros). Bloque **[C]**.

## `maintenance_provider`
Taller o proveedor. **SUPUESTO (pendiente de confirmar, P11)**: catálogo propio en lugar de texto libre, para poder reportar costos por proveedor.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `ruc` | `varchar(13)` | SÍ | | RUC del proveedor (Ecuador) |
| `is_internal` | `boolean` | NO | | Taller propio de la planta. Sin valor por defecto |
| `phone` | `varchar(20)` | SÍ | | |
| `email` | `varchar(254)` | SÍ | | |

- `maintenance_provider_ruc_uniq`: `UNIQUE (ruc) WHERE ruc IS NOT NULL`.
- `maintenance_provider_ruc_chk`: `ruc IS NULL OR ruc ~ '^[0-9]{10}[0-9]{3}$'` (13 dígitos). El dígito verificador y el establecimiento (`001`) los valida la aplicación.

## `tires_tire_brand`
Marca de llanta. Bloque **[C]**.

## `tires_retirement_reason`
Motivo de retiro de una llanta (sección 5). Bloque **[C]**. Valores a confirmar por el usuario (no se inventan motivos; P14).

## `drivers_license_category`
Categoría de licencia de la ANT. Bloque **[C]**; `code` es la letra o código oficial. Configurable: se pueden añadir categorías sin cambiar código. Qué categorías permite cada unidad lo dice `drivers_license_category_rule` ([`06-drivers.md`](06-drivers.md)).

**Precarga** (`docs/PROJECT.md`, `CHANGE:flota-quito-remolques`; editable):

| `code` | `name` | `description` |
|---|---|---|
| `C` | Categoría C | Vehículos livianos de hasta 3,5 t |
| `E` | Categoría E | Vehículos pesados de más de 3,5 t con o sin remolque, tráileres y volquetas |
| `G` | Categoría G | Maquinaria pesada y montacargas |

Si una categoría habilita las inferiores: **pendiente (P7)**.

## `drivers_employment_status`
Estado laboral del conductor (sección 7). Bloque **[C]**. Valores: **pendiente (P19)**. Si el usuario decide que ciertos estados impiden asignar, se añadirá un indicador configurable; hoy no existe porque la especificación no lo pide.

## `documents_document_type`
Tipo de documento legal (configurable, `docs/PROJECT.md`): nivel, tipos de unidad a los que aplica, si vence, antelación de las alertas y si requiere adjunto.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `level` | `varchar(10)` | NO | | `COMPANY` (documento de la empresa) o `UNIT` (documento de cada unidad). `DRIVER` se añadiría si P19 pide documentos del conductor |
| `has_expiry` | `boolean` | NO | | El documento vence. Sin valor por defecto |
| `requires_attachment` | `boolean` | NO | | Exige al menos un adjunto (escaneo) al registrarlo o renovarlo. Sin valor por defecto |
| `is_mandatory` | `boolean` | NO | | Exigible por defecto: a la empresa (`COMPANY`) o a toda unidad de un tipo al que aplica (`UNIT`); una unidad concreta puede tener una excepción (`documents_vehicle_document_requirement`). Si falta o venció, es "documentación pendiente" (sección 9). Sin valor por defecto |

- Restricciones: únicas de **[C]**; `documents_document_type_level_chk`: `level IN ('COMPANY','UNIT')`; `documents_document_type_level_uniq`: `UNIQUE (id, level)`, destino de las FK compuestas que garantizan que un documento de empresa usa un tipo de empresa y uno de unidad, un tipo de unidad. Un tipo en uso no puede cambiar de nivel (`ON UPDATE RESTRICT`).
- **Tipos de unidad a los que aplica**: tabla `documents_document_type_unit_type` ([`10-documents.md`](10-documents.md)).
- **Antelación de las alertas**: no es una columna, sino los umbrales de la regla `DOCUMENT_PENDING` por tipo de documento (`notifications_alert_rule_threshold.document_type_id`, [`08-notifications.md`](08-notifications.md)). Así cada tipo puede tener varios avisos (p. ej. 60 y 15 días antes, y al vencer) con su prioridad, con el mismo mecanismo que licencias y garantías. Sin valores precargados: la antelación está **pendiente** en `docs/PROJECT.md`.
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

  Hasta que se verifique si la AMT revisa los remolcados por separado, la precarga **incluye** `SEMITRAILER` y `TRAILER` en la revisión técnica, porque olvidar un documento exigible es peor que un aviso de más; el usuario puede retirar las dos filas sin cambiar código.
- **Pendiente** (ver [`10-documents.md`](10-documents.md)): campos por tipo y antelación de las alertas.

## `incidents_incident_category`
Categoría de novedad o incidencia. Bloque **[C]**. Provisional, como `incidents_incident` (P21).

## `core_setting`
Parámetros globales escalares que gobiernan procesos y que el usuario debe poder cambiar sin tocar código. No sustituye a las tablas de configuración con estructura (planes, umbrales, plantillas).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `key` | `varchar(100)` | NO | | PK. Clave con espacio de nombres (`inspections.week_start_day`) |
| `value` | `jsonb` | NO | | Valor; su forma la valida la aplicación con un esquema por clave |
| `description` | `text` | NO | | Qué controla |
| `updated_at` | `timestamptz` | NO | `now()` | |
| `updated_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT` |

- Restricciones: `core_setting_key_chk`: `key ~ '^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$'`.
- Solo se admiten claves declaradas en el código (lista cerrada, con su esquema); una clave desconocida es un error. Cada cambio se audita.
- Claves previstas:

| Clave | Precarga | Uso |
|---|---|---|
| `drivers.license_initial_points` | `30` (`docs/PROJECT.md`) | Saldo con que la aplicación propone el registro `INITIAL` de puntos y máximo admitido al registrar un saldo |
| `drivers.license_validity_years` | `5` (`docs/PROJECT.md`) | Años con que la aplicación propone `expires_on` al registrar o renovar una licencia; la fecha real se toma de la licencia |
| `inspections.week_start_day` (o ventana móvil) | pendiente (P16) | Definición de semana de inspección |
| frecuencia de inspección | pendiente (P15, P16) | |

  El umbral de alerta de puntos no es un parámetro escalar: es un umbral de la regla `LICENSE_POINTS_LOW` (varios niveles posibles). La frecuencia de evaluación del motor de alertas (P23) es configuración del planificador de tareas (TASK-001), no de esta tabla.
