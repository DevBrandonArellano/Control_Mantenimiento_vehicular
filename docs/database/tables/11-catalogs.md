# Dominio 11 — Catálogos y configuración

> Convenciones y bloque **[C]**: ver [`../README.md`](../README.md) § 5. Diagrama: [`../er-model.md`](../er-model.md) § 12.
> Cada catálogo vive en la app que lo usa (su prefijo lo indica); aquí se reúnen para verlos juntos. Marcas y modelos de vehículo están en [`02-vehicles.md`](02-vehicles.md) y el esquema de posiciones de llantas en [`04-tires.md`](04-tires.md), porque son parte central de su dominio.

## Reglas comunes de los catálogos
- Bloque **[C]**: `id`, `code`, `name`, `description`, `is_active`, `sort_order`, `created_at`, `updated_at`.
- `UNIQUE (upper(code))` y `UNIQUE (lower(name))` con nombres `<tabla>_code_uniq` y `<tabla>_name_uniq`.
- `CHECK (code ~ '^[A-Z0-9_]{1,40}$')`: códigos estables y legibles en informes y migraciones de datos.
- Toda FK hacia un catálogo es `ON DELETE RESTRICT`; un valor en uso se desactiva, no se borra.
- Índices: los de las restricciones únicas; las listas desplegables filtran `WHERE is_active` sobre tablas de pocas filas, sin índice adicional.
- **Valores iniciales**: los catálogos nacen vacíos salvo que el usuario apruebe una lista. Las listas de la especificación (tipos de mantenimiento de la sección 4) pueden cargarse como valores iniciales editables, porque no fijan ningún intervalo ni umbral; las categorías de licencia ANT, tipos de documento y motivos de retiro los confirma el usuario.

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
Categoría de licencia (ANT). Bloque **[C]**; `code` es la letra o código oficial. Valores y correspondencia con vehículos: **pendiente (P7)**.

## `drivers_employment_status`
Estado laboral del conductor (sección 7). Bloque **[C]**. Valores: **pendiente (P19)**. Si el usuario decide que ciertos estados impiden asignar, se añadirá un indicador configurable; hoy no existe porque la especificación no lo pide.

## `documents_document_type`
Tipo de documento legal (matrícula, revisión técnica vehicular, SOAT y otros que decida el usuario).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `applies_to` | `varchar(10)` | NO | | `VEHICLE` (y `DRIVER` si P19 lo pide) |
| `requires_expiry` | `boolean` | NO | | El documento caduca. Sin valor por defecto |
| `is_mandatory` | `boolean` | NO | | Debe existir un documento actual de este tipo; si falta o venció, es "documentación pendiente" (sección 9). Sin valor por defecto |

- `documents_document_type_applies_chk`: `applies_to IN ('VEHICLE','DRIVER')`.
- **Pendiente** (ver [`10-documents.md`](10-documents.md)): campos por tipo, antelación de alerta y si el vencimiento bloquea la asignación.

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
- Claves previstas, todas **pendientes de su pregunta**: definición de semana de inspección (`inspections.week_start_day` o ventana móvil, P16); frecuencia de inspección (P15/P16). La frecuencia de evaluación del motor de alertas (P23) es configuración del planificador de tareas (TASK-001), no de esta tabla.
