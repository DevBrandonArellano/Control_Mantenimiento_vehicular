# Dominio 6 — Conductores y licencias

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 6. Catálogos `drivers_license_category` y `drivers_employment_status`: [`11-catalogs.md`](11-catalogs.md). Reglas de integridad: [`../integrity.md`](../integrity.md) § 14.
> Sección 7 de la especificación y licencias ANT de `docs/PROJECT.md` (catálogo de categorías, correspondencia tipo de unidad y peso → categorías, vigencia y puntos; decisión del usuario del 2026-11-24, `CHANGE:flota-quito-remolques`). Fase 5 (MILESTONE-05). **App `drivers`**: depende de `core`, `audit`, `users` y `alerts`; no depende de `vehicles` (mismo nivel), por eso la correspondencia tipo de unidad y peso → categorías vive en `assignments` ([`07-assignments.md`](07-assignments.md)). **Contiene datos personales: las tareas que creen estas tablas son R3** (`security-policy.md`).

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
  - `drivers_driver_cedula_format_chk`: `identification_type <> 'CEDULA' OR identification_number ~ '^[0-9]{10}$'`. El dígito verificador (módulo 10) lo valida la aplicación: una función SQL no está en la lista cerrada de objetos `RunSQL` de `database.md` § 1.
  - `drivers_driver_phone_chk`: `phone IS NULL OR phone ~ '^\+[0-9]{8,15}$'`.
- Índices:
  - `drivers_driver_name_idx` `(lower(last_names), lower(first_names))`: búsqueda y orden por apellido en la tabla de conductores.
  - Búsqueda por identificación: la sirve la restricción única.
- Los conductores no se borran (asignaciones, inspecciones e historial de licencias los referencian); un conductor que deja la empresa cambia de estado laboral.
- RUC: no aplica a conductores (persona natural identificada por cédula). Sí aplica a talleres (`maintenance_provider.ruc`).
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
  - `drivers_driver_license_renewal_uniq`: `UNIQUE (renewal_of_id)`. Una licencia se renueva una sola vez (la cadena no se bifurca). `CHECK (renewal_of_id <> id)`.
  - `drivers_driver_license_id_driver_uniq`: `UNIQUE (id, driver_id)`. Redundante como clave; destino de las FK compuestas de la renovación y del registro de puntos.
  - **`drivers_driver_license_renewal_fk`** (FK compuesta, `RunSQL`, [`../README.md`](../README.md) § 9.2): `FOREIGN KEY (renewal_of_id, driver_id) REFERENCES drivers_driver_license (id, driver_id)` `RESTRICT`. **La licencia renovada es del mismo conductor** (en la v1 lo validaba solo el servicio).
  - `drivers_driver_license_current_uniq`: `UNIQUE (driver_id) WHERE superseded_at IS NULL AND voided_at IS NULL`. **SUPUESTO (pendiente de confirmar, P19)**: un conductor tiene una sola licencia vigente, que puede cubrir varias categorías (tabla siguiente). Si el usuario confirma varias licencias simultáneas, se retira esta restricción.
  - `drivers_driver_license_number_uniq`: `UNIQUE (driver_id, license_number, issued_on) WHERE voided_at IS NULL`. Evita registrar dos veces la misma emisión.
- Índices:
  - `drivers_driver_license_expiry_idx` `(expires_on) WHERE superseded_at IS NULL AND voided_at IS NULL`: evaluador de alertas de vencimiento (6, 3 y 1 meses antes y al vencer, todos configurables) e indicador "licencias próximas a vencer".
  - La única parcial sirve "licencia vigente del conductor" al validar una asignación.
  - `drivers_driver_license_history_idx` `(driver_id, issued_on DESC)`: historial de licencias renovadas. Sustituye al de la FK.
- Escaneo de la licencia: `drivers_driver_license_attachment` (abajo).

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
- **Pendiente (P7)**: si en la normativa ANT una categoría superior habilita las inferiores (p. ej. si una E habilita lo que habilita una C). Si es así, se añadirá una tabla de equivalencias (`drivers_license_category_coverage`: categoría que habilita → categoría habilitada). Mientras tanto, solo habilitan las categorías que la correspondencia `assignments_license_category_rule` asigna de forma explícita. No se modela sin confirmar la regla, porque afecta a la seguridad operativa (sección 17.1).

## `drivers_license_points_record`
Saldo de puntos de la licencia del conductor (30 iniciales, `docs/PROJECT.md`), registrado cada vez que se conoce: al dar de alta la licencia y cada vez que se consulta en la ANT. El sistema no está conectado a la ANT; el saldo lo introduce una persona.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `driver_id` | `bigint` | NO | | FK `drivers_driver` `RESTRICT` |
| `license_id` | `bigint` | SÍ | | FK simple a `drivers_driver_license` `RESTRICT` y FK compuesta con `driver_id` (abajo). Licencia a la que corresponde el saldo, si se conoce (si los puntos se conservan al renovar está **a verificar**: DB-10 ↔ P52) |
| `observed_on` | `date` | NO | | Fecha a la que corresponde el saldo (fecha de la consulta) |
| `points_balance` | `smallint` | NO | | Saldo de puntos en esa fecha |
| `source` | `varchar(20)` | NO | | `INITIAL` (alta), `ANT_CONSULTATION` (consulta a la ANT), `ADJUSTMENT` (corrección de un error de registro) |
| `notes` | `text` | SÍ | | Motivo (obligatorio en `ADJUSTMENT`); infracción conocida, si se quiere anotar |
| `recorded_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `created_at` | `timestamptz` | NO | `now()` | |
| bloque **[V]** | | | | |

- **Decisión: historial de saldos observados, no solo el saldo actual ni un libro de movimientos.** **SUPUESTO (pendiente de confirmar, DB-10 ↔ P52)**.
  - Solo el saldo actual (una columna en el conductor) perdería la evolución, que es lo que permite ver una tendencia y justificar una alerta pasada; la auditoría la conservaría, pero no es una fuente para consultar.
  - Un libro de movimientos (infracción, puntos restados, recuperación) obligaría a conocer y registrar cada infracción, dato que el sistema no recibe y que la especificación no pide.
  - El historial de saldos refleja lo que la empresa realmente sabe (lo que dice la ANT en cada consulta). El saldo vigente es el del registro más reciente; la diferencia entre dos registros da el movimiento.
- Restricciones:
  - `drivers_license_points_record_balance_chk`: `points_balance >= 0`. El máximo (30 en la precarga) lo valida la aplicación con el parámetro `drivers.license_initial_points`: no se fija en el esquema.
  - `drivers_license_points_record_source_chk`: `source IN ('INITIAL','ANT_CONSULTATION','ADJUSTMENT') AND (source <> 'ADJUSTMENT' OR (notes IS NOT NULL AND char_length(btrim(notes)) > 0))`. El `IS NOT NULL` explícito es necesario: con `notes` nulo, `char_length(btrim(notes))` da `NULL` y un `CHECK` que da `NULL` se cumple (ISSUE-008).
  - **`drivers_license_points_record_license_fk`** (FK compuesta, `RunSQL`): `FOREIGN KEY (license_id, driver_id) REFERENCES drivers_driver_license (id, driver_id)` `RESTRICT`. **El saldo se registra sobre una licencia del mismo conductor**; con `license_id` nulo no se comprueba (`MATCH SIMPLE`).
  - `drivers_license_points_record_day_uniq`: `UNIQUE (driver_id, observed_on) WHERE voided_at IS NULL`. Un saldo por conductor y día; un error se anula y se registra de nuevo.
  - Coherencia **[V]**.
- Índices: la única parcial sirve "saldo vigente del conductor" (`ORDER BY observed_on DESC LIMIT 1`) y su historial. Para el evaluador de alertas, `DISTINCT ON (driver_id)` sobre la misma clave (cientos de conductores).
- Alerta: tipo `LICENSE_POINTS_LOW`, con umbrales configurables en puntos (`offset_unit = 'POINTS'`) en `alerts_alert_rule_threshold` ([`08-notifications.md`](08-notifications.md)). Ningún umbral está fijado en el esquema.
- Captura de la consulta a la ANT, si se adjunta: `drivers_license_points_record_attachment` (abajo).
- **Pendiente (DB-9 ↔ P51)**: si unos puntos bajos (o cero) bloquean la asignación. El esquema no impone ninguna de las opciones: ni el bloqueo ni el "solo alerta" están aprobados; cualquiera de ellas sería una comprobación de la política de elegibilidad de `assignments`, sin cambio de esquema.

## `drivers_driver_license_attachment` y `drivers_license_points_record_attachment`
Escaneo de la licencia y captura de la consulta de puntos a la ANT. Cada tabla es una subclase concreta del modelo abstracto de adjuntos de `core` (bloque **[ADJ]**, [`../README.md`](../README.md) § 7) con **una FK `NOT NULL`** a su dueño. Sustituyen a `documents_attachment.driver_license_id` y `license_points_record_id` de la v1 (ISSUE-009).

| Tabla | Columna propia | Tipo | Nulo | Notas |
|---|---|---|---|---|
| `drivers_driver_license_attachment` | `license_id` | `bigint` | NO | FK `drivers_driver_license` `RESTRICT` |
| `drivers_license_points_record_attachment` | `points_record_id` | `bigint` | NO | FK `drivers_license_points_record` `RESTRICT` |

- Restricciones: las del bloque **[ADJ]** con el prefijo de cada tabla. Índices: el de la FK de dueño (Django).
- Datos personales: mismo tratamiento que el conductor (R3).

## `drivers_alert_link`
Vínculo entre una alerta del motor genérico (`alerts_alert`, [`08-notifications.md`](08-notifications.md)) y el conductor y el registro a los que se refiere, para los tipos que registra esta app: `LICENSE_EXPIRING` (licencia) y `LICENSE_POINTS_LOW` (registro de puntos).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `alert_id` | `bigint` | NO | | FK `alerts_alert` `RESTRICT` |
| `driver_id` | `bigint` | NO | | FK `drivers_driver` `RESTRICT` |
| `license_id` | `bigint` | SÍ | | FK `drivers_driver_license` `RESTRICT` (`LICENSE_EXPIRING`) |
| `points_record_id` | `bigint` | SÍ | | FK `drivers_license_points_record` `RESTRICT` (`LICENSE_POINTS_LOW`) |

- Restricciones:
  - `drivers_alert_link_alert_uniq`: `UNIQUE (alert_id)`.
  - `drivers_alert_link_subject_chk`: `num_nonnulls(license_id, points_record_id) = 1`. Las dos FK apuntan dentro de la propia app.
  - `drivers_alert_link_license_fk` (FK compuesta, `RunSQL`): `(license_id, driver_id) → drivers_driver_license (id, driver_id)` `RESTRICT`: la licencia es del conductor del vínculo. Para el registro de puntos basta la FK simple: el registro ya garantiza su conductor y el servicio copia el mismo `driver_id`.
- Índices: `drivers_alert_link_driver_idx` `(driver_id)`: alertas del conductor en su ficha.
- Tabla **de solo inserción** (tipo 2, [`../integrity.md`](../integrity.md) § 5.1): sin `UPDATE` ni `DELETE`; `fleet_app` solo tiene `INSERT` y `SELECT`.
- El vínculo no participa en la validación de asignaciones. Si P51 (DB-9) decide que los puntos bajos bloquean, lo aplicará la política de elegibilidad de `assignments`, no esta tabla.
