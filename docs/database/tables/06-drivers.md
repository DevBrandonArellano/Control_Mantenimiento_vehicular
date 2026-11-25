# Dominio 6 — Conductores y licencias

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 6. Catálogos `catalogs_license_category` y `catalogs_employment_status`: [`11-catalogs.md`](11-catalogs.md). Reglas de integridad: [`../integrity.md`](../integrity.md) § 14.
> Sección 7 de la especificación y licencias ANT de `docs/PROJECT.md` (catálogo de categorías, correspondencia tipo de unidad y peso → categorías, vigencia y puntos; decisión del usuario del 2026-11-24, `CHANGE:flota-quito-remolques`). Fase 5 (MILESTONE-05). **Contiene datos personales: las tareas que creen estas tablas son R3** (`security-policy.md`).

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
| `employment_status_id` | `bigint` | NO | | FK `catalogs_employment_status` `RESTRICT`. Estado laboral (valores pendientes, P19) |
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
- RUC: no aplica a conductores (persona natural identificada por cédula). Sí aplica a talleres (`catalogs_maintenance_provider.ruc`).
- **Pendiente (P19)**: si cada conductor es usuario del sistema (entonces `user_id` pasa a `NOT NULL`); si se controlan exámenes médicos (serían documentos del conductor: ver [`10-documents.md`](10-documents.md)). Los puntos de licencia ya están decididos (`drivers_license_points_record`, abajo).

## `drivers_driver_license`
Licencia de conducir y su historial de renovaciones (sección 7). Cada renovación es una fila nueva; la anterior queda reemplazada, no se modifica.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `driver_id` | `bigint` | NO | | FK `drivers_driver` `RESTRICT` |
| `license_number` | `varchar(20)` | NO | | Número de licencia (en Ecuador suele coincidir con la cédula; no se impone) |
| `issued_on` | `date` | NO | | Fecha de emisión |
| `expires_on` | `date` | NO | | Fecha de vencimiento, tal como figura en la licencia. La vigencia de 5 años (`docs/PROJECT.md`) es la **precarga** del parámetro `drivers.license_validity_years` ([`11-catalogs.md`](11-catalogs.md)), con el que la aplicación **propone** la fecha; no hay `CHECK` que la imponga |
| `renewal_of_id` | `bigint` | SÍ | | FK `drivers_driver_license` `RESTRICT`. Licencia anterior que esta renueva. Encadena el historial de renovaciones |
| `superseded_at` | `timestamptz` | SÍ | | Cuándo la reemplazó una renovación. Nula = licencia vigente en el registro (puede estar vencida) |
| `notes` | `text` | SÍ | | |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones:
  - `drivers_driver_license_dates_chk`: `expires_on > issued_on`.
  - `drivers_driver_license_renewal_uniq`: `UNIQUE (renewal_of_id)`. Una licencia se renueva una sola vez (la cadena no se bifurca). `CHECK (renewal_of_id <> id)`. Que la anterior sea del mismo conductor cruza filas: servicio y, si se aprueban, disparador.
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
| `category_id` | `bigint` | NO | | FK `catalogs_license_category` `RESTRICT` |

- Restricciones: `drivers_driver_license_category_uniq`: `UNIQUE (license_id, category_id)`.
- Índices: la única cubre `license_id`; `category_id` con el índice de Django ("conductores habilitados para la categoría C").
- Por qué N:M y no una columna en la licencia: admite tanto "una categoría por licencia" como "una licencia con varias categorías" sin cambiar el esquema (P19).
- **Pendiente (P7)**: si en la normativa ANT una categoría superior habilita las inferiores (p. ej. si una E habilita lo que habilita una C). Si es así, se añadirá una tabla de equivalencias (`catalogs_license_category_coverage`: categoría que habilita → categoría habilitada). Mientras tanto, solo habilitan las categorías que la correspondencia siguiente asigna de forma explícita. No se modela sin confirmar la regla, porque afecta a la seguridad operativa (sección 17.1).

## `catalogs_license_category_rule`
Correspondencia configurable **tipo de unidad + peso bruto vehicular → categorías de licencia permitidas** (`docs/PROJECT.md`). Sustituye a la columna `vehicles_vehicle.required_license_category_id` de la v1: la categoría no se teclea en cada unidad, sino que se deduce de su tipo y su peso, y cambiar la norma es cambiar filas.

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

- Semántica: las categorías permitidas para una unidad son las de las reglas activas con su `unit_type_id` cuyo `weight_range` contiene su `gross_vehicle_weight_kg`. El conductor debe tener una licencia vigente con **al menos una** de ellas. Varias filas para la misma unidad expresan "C o E".
- Restricciones:
  - `catalogs_license_category_rule_weights_chk`: `(gross_weight_over_kg IS NULL OR gross_weight_over_kg >= 0) AND (gross_weight_up_to_kg IS NULL OR gross_weight_up_to_kg > 0) AND (gross_weight_over_kg IS NULL OR gross_weight_up_to_kg IS NULL OR gross_weight_over_kg < gross_weight_up_to_kg)`.
  - `catalogs_license_category_rule_overlap_excl`: `EXCLUDE USING gist (unit_type_id WITH =, license_category_id WITH =, weight_range WITH &&) WHERE (is_active)`. La misma categoría no se declara dos veces para tramos de peso que se cruzan (evita reglas duplicadas o contradictorias al editarlas).
- Índices: el GiST de la exclusión sirve la consulta de la asignación (`unit_type_id = T AND weight_range @> W`).
- **Precarga** (correspondencia que describe `docs/PROJECT.md`; editable y **a verificar** con la ANT):

| Tipo de unidad | Tramo de PBV | Categoría |
|---|---|---|
| `RIGID_TRUCK` | hasta 3.500 kg | C |
| `RIGID_TRUCK` | más de 3.500 kg | E |
| `DUMP_TRUCK` | cualquiera | E |
| `TRACTOR_TRUCK` | cualquiera | E |
| `SEMITRAILER`, `TRAILER` | cualquiera | E |

  Las filas de las remolcadas solo tienen efecto si la validación de la asignación considera también las unidades enganchadas (**DB-8**). La categoría G no tiene filas: la flota no incluye maquinaria pesada ni montacargas.
- **Pendiente (DB-8)**: qué unidades se comprueban al asignar (solo la motorizada o también las enganchadas) y qué ocurre con una unidad para la que no hay ninguna regla configurada. Es regla de seguridad operativa: no se aplica sin respuesta del usuario.

## `drivers_license_points_record`
Saldo de puntos de la licencia del conductor (30 iniciales, `docs/PROJECT.md`), registrado cada vez que se conoce: al dar de alta la licencia y cada vez que se consulta en la ANT. El sistema no está conectado a la ANT; el saldo lo introduce una persona.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `driver_id` | `bigint` | NO | | FK `drivers_driver` `RESTRICT` |
| `license_id` | `bigint` | SÍ | | FK `drivers_driver_license` `RESTRICT`. Licencia a la que corresponde el saldo, si se conoce (si los puntos se conservan al renovar está **a verificar**: DB-10) |
| `observed_on` | `date` | NO | | Fecha a la que corresponde el saldo (fecha de la consulta) |
| `points_balance` | `smallint` | NO | | Saldo de puntos en esa fecha |
| `source` | `varchar(20)` | NO | | `INITIAL` (alta), `ANT_CONSULTATION` (consulta a la ANT), `ADJUSTMENT` (corrección de un error de registro) |
| `notes` | `text` | SÍ | | Motivo (obligatorio en `ADJUSTMENT`); infracción conocida, si se quiere anotar |
| `recorded_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `created_at` | `timestamptz` | NO | `now()` | |
| bloque **[V]** | | | | |

- **Decisión: historial de saldos observados, no solo el saldo actual ni un libro de movimientos.** **SUPUESTO (pendiente de confirmar, DB-10)**.
  - Solo el saldo actual (una columna en el conductor) perdería la evolución, que es lo que permite ver una tendencia y justificar una alerta pasada; la auditoría la conservaría, pero no es una fuente para consultar.
  - Un libro de movimientos (infracción, puntos restados, recuperación) obligaría a conocer y registrar cada infracción, dato que el sistema no recibe y que la especificación no pide.
  - El historial de saldos refleja lo que la empresa realmente sabe (lo que dice la ANT en cada consulta). El saldo vigente es el del registro más reciente; la diferencia entre dos registros da el movimiento.
- Restricciones:
  - `drivers_license_points_record_balance_chk`: `points_balance >= 0`. El máximo (30 en la precarga) lo valida la aplicación con el parámetro `drivers.license_initial_points`: no se fija en el esquema.
  - `drivers_license_points_record_source_chk`: `source IN ('INITIAL','ANT_CONSULTATION','ADJUSTMENT')` y `source <> 'ADJUSTMENT' OR char_length(btrim(notes)) > 0`.
  - `drivers_license_points_record_day_uniq`: `UNIQUE (driver_id, observed_on) WHERE voided_at IS NULL`. Un saldo por conductor y día; un error se anula y se registra de nuevo.
  - Coherencia **[V]**.
- Índices: la única parcial sirve "saldo vigente del conductor" (`ORDER BY observed_on DESC LIMIT 1`) y su historial. Para el evaluador de alertas, `DISTINCT ON (driver_id)` sobre la misma clave (cientos de conductores).
- Alerta: tipo `LICENSE_POINTS_LOW`, con umbrales configurables en puntos (`offset_unit = 'POINTS'`) en `alerts_alert_rule_threshold` ([`08-notifications.md`](08-notifications.md)). Ningún umbral está fijado en el esquema.
- Captura de la consulta a la ANT, si se adjunta: `documents_attachment.license_points_record_id`.
- **Pendiente (DB-9)**: si unos puntos bajos (o cero) bloquean la asignación. Hoy solo generan alerta; el esquema no impone ningún bloqueo.
