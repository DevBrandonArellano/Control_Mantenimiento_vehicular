# Dominio 6 — Conductores y licencias

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 6. Catálogos `drivers_license_category` y `drivers_employment_status`: [`11-catalogs.md`](11-catalogs.md).
> Sección 7 de la especificación. Fase 5 (MILESTONE-05). **Contiene datos personales: las tareas que creen estas tablas son R3** (`security-policy.md`).

## `drivers_driver`
| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `user_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Cuenta del conductor si inicia sesión. **SUPUESTO (pendiente de confirmar, P19)** |
| `first_names` | `varchar(100)` | NO | | Nombres |
| `last_names` | `varchar(100)` | NO | | Apellidos |
| `identification_type` | `varchar(10)` | NO | | `CEDULA` o `PASSPORT` (conductores extranjeros) |
| `identification_number` | `varchar(20)` | NO | | Número de identificación |
| `phone` | `varchar(20)` | SÍ | | Teléfono, normalizado en formato E.164 (`+593…`) |
| `email` | `varchar(254)` | SÍ | | Correo electrónico |
| `hire_date` | `date` | NO | | Fecha de ingreso |
| `employment_status_id` | `bigint` | NO | | FK `drivers_employment_status` `RESTRICT`. Estado laboral (valores pendientes, P19) |
| `notes` | `text` | SÍ | | Observaciones. La interfaz debe advertir que no se anoten datos de salud ni otros datos sensibles |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `drivers_driver_identification_uniq`: `UNIQUE (identification_type, identification_number)`.
  - `drivers_driver_user_uniq`: `UNIQUE (user_id)` (una cuenta corresponde a un solo conductor; los nulos no colisionan).
  - `drivers_driver_identification_type_chk`: `identification_type IN ('CEDULA','PASSPORT')`.
  - `drivers_driver_cedula_format_chk`: `identification_type <> 'CEDULA' OR identification_number ~ '^[0-9]{10}$'`. El dígito verificador (módulo 10) lo valida la aplicación; si `ADR-001` admite funciones SQL, puede reforzarse con una función inmutable.
  - `drivers_driver_phone_chk`: `phone IS NULL OR phone ~ '^\+[0-9]{8,15}$'`.
- Índices:
  - `drivers_driver_name_idx` `(lower(last_names), lower(first_names))`: búsqueda y orden por apellido en la tabla de conductores.
  - Búsqueda por identificación: la sirve la restricción única.
- Los conductores no se borran (asignaciones, inspecciones e historial de licencias los referencian); un conductor que deja la empresa cambia de estado laboral.
- RUC: no aplica a conductores (persona natural identificada por cédula). Sí aplica a talleres (`maintenance_provider.ruc`).
- **Pendiente (P19)**: si cada conductor es usuario del sistema (entonces `user_id` pasa a `NOT NULL`); si se controlan puntos de licencia o exámenes médicos (serían documentos del conductor: ver [`10-documents.md`](10-documents.md)).

## `drivers_driver_license`
Licencia de conducir y su historial de renovaciones (sección 7). Cada renovación es una fila nueva; la anterior queda reemplazada, no se modifica.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `driver_id` | `bigint` | NO | | FK `drivers_driver` `RESTRICT` |
| `license_number` | `varchar(20)` | NO | | Número de licencia (en Ecuador suele coincidir con la cédula; no se impone) |
| `issued_on` | `date` | NO | | Fecha de emisión |
| `expires_on` | `date` | NO | | Fecha de vencimiento |
| `superseded_at` | `timestamptz` | SÍ | | Cuándo la reemplazó una renovación. Nula = licencia vigente en el registro (puede estar vencida) |
| `notes` | `text` | SÍ | | |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones:
  - `drivers_driver_license_dates_chk`: `expires_on > issued_on`.
  - `drivers_driver_license_current_uniq`: `UNIQUE (driver_id) WHERE superseded_at IS NULL AND voided_at IS NULL`. **SUPUESTO (pendiente de confirmar, P19)**: un conductor tiene una sola licencia vigente, que puede cubrir varias categorías (tabla siguiente). Si el usuario confirma varias licencias simultáneas, se retira esta restricción.
  - `drivers_driver_license_number_uniq`: `UNIQUE (driver_id, license_number, issued_on) WHERE voided_at IS NULL`. Evita registrar dos veces la misma emisión.
- Índices:
  - `drivers_driver_license_expiry_idx` `(expires_on) WHERE superseded_at IS NULL AND voided_at IS NULL`: evaluador de alertas de vencimiento (6, 3 y 1 meses antes y al vencer, todos configurables) e indicador "licencias próximas a vencer".
  - La única parcial sirve "licencia vigente del conductor" al validar una asignación.
  - `drivers_driver_license_history_idx` `(driver_id, issued_on DESC)`: historial de licencias renovadas. Sustituye al de la FK.
- Escaneo de la licencia: `documents_attachment.driver_license_id`.

## `drivers_driver_license_category`
Categorías que habilita una licencia (N:M entre licencia y categoría ANT).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `license_id` | `bigint` | NO | | FK `drivers_driver_license` `RESTRICT` |
| `category_id` | `bigint` | NO | | FK `drivers_license_category` `RESTRICT` |

- Restricciones: `drivers_driver_license_category_uniq`: `UNIQUE (license_id, category_id)`.
- Índices: la única cubre `license_id`; `category_id` con el índice de Django ("conductores habilitados para la categoría C").
- Por qué N:M y no una columna en la licencia: admite tanto "una categoría por licencia" como "una licencia con varias categorías" sin cambiar el esquema (P19).
- **Pendiente (P7)**: correspondencia entre categoría y vehículo. Hoy el vehículo declara una categoría requerida (`vehicles_vehicle.required_license_category_id`). Si en la normativa ANT una categoría superior habilita las inferiores, se añadirá una tabla de equivalencias (`drivers_license_category_coverage`: categoría que habilita → categoría habilitada). No se modela sin confirmar la regla, porque afecta a la seguridad operativa (sección 17.1).
