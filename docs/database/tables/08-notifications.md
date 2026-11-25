# Dominio 8 — Alertas y notificaciones

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 8. Reglas de integridad: [`../integrity.md`](../integrity.md) § 8.
> Sección 9 de la especificación. Núcleo en la Fase 4 (C2 aprobado el 2026-11-16: entidad de alerta, evaluación programada, tipos y prioridades, alertas visibles en la aplicación); destinatarios, correo y escalamiento en la Fase 7. La estrategia de notificaciones es un entregable de arquitectura (TASK-001); este dominio solo define sus datos.
> **Dos apps** (corrección del 2026-11-24, ISSUE-009, alineada con `docs/ARCHITECTURE.md`): `alerts` (motor genérico: reglas, umbrales y alertas; depende de `core`, `audit` y `users`) y `notifications` (avisos y destinatarios; depende además de `alerts`). En la v1 las tablas llevaban el prefijo `notifications_` y la alerta tenía FK hacia todos los dominios; ahora **el motor no conoce los dominios** (regla 3 de ARCHITECTURE): cada módulo de dominio guarda el vínculo entre la alerta y su registro en su propia tabla `<app>_alert_link`.

## Decisión: separar regla, umbral, alerta, vínculo de dominio y notificación
| Tabla | App | Responde a | Fase |
|---|---|---|---|
| `alerts_alert_rule` | `alerts` | ¿Qué tipos de alerta existen y están activos? | 4 |
| `alerts_alert_rule_threshold` | `alerts` | ¿Cuándo salta cada nivel y con qué prioridad? (6/3/1 meses, 75/90/100 %, km antes del vencimiento…) | 4 |
| `alerts_alert` | `alerts` | ¿Qué evento concreto se detectó, en qué estado está? | 4 |
| `<app>_alert_link` | cada módulo de dominio | ¿Sobre qué registro de mi dominio es la alerta? | con su módulo |
| `notifications_notification` | `notifications` | ¿A quién se avisó, por qué canal, se entregó, se leyó? | 4 (`IN_APP`); 7 (`EMAIL`); posterior (`WHATSAPP`) |
| `notifications_alert_rule_recipient` | `notifications` | ¿Quién recibe cada tipo y por qué canal? | 7 (P23) |

Una alerta existe una sola vez aunque se notifique a muchas personas por varios canales: así el estado y la resolución no se duplican, y añadir un canal (correo, WhatsApp) no toca el motor de alertas.

### Tipos de alerta y tabla de vínculo de cada uno
Nueve códigos, cada uno registrado por el módulo que lo evalúa. Los nueve cubren los controles de la sección 9 más los dos de `docs/PROJECT.md`: "mantenimientos próximos" y "vencidos" son niveles (umbrales) del mismo tipo `MAINTENANCE_DUE`, y "licencia vencida" es el último nivel de `LICENSE_EXPIRING`.

| Código | Módulo dueño | Tabla de vínculo | Registro de dominio |
|---|---|---|---|
| `MAINTENANCE_DUE` | `maintenance` | `maintenance_alert_link` | unidad + tarea de plan |
| `WARRANTY_EXPIRING` | `maintenance` | `maintenance_alert_link` | unidad + garantía |
| `TIRE_WEAR` | `tires` | `tires_alert_link` | llanta + montaje (y su unidad) |
| `LICENSE_EXPIRING` | `drivers` | `drivers_alert_link` | conductor + licencia |
| `LICENSE_POINTS_LOW` | `drivers` | `drivers_alert_link` | conductor + registro de puntos (`docs/PROJECT.md`, `CHANGE:flota-quito-remolques`) |
| `INSPECTION_MISSING` | `inspections` | `inspections_alert_link` | unidad (y semana) |
| `CRITICAL_DEFECT` | `inspections` | `inspections_alert_link` | unidad + inspección |
| `VEHICLE_OUT_OF_SERVICE` | `vehicles` | `vehicles_alert_link` | unidad + cambio de estado |
| `DOCUMENT_PENDING` | `documents` | `documents_alert_link` | tipo de documento + documento de unidad o de empresa, o unidad cuando el documento falta |

Fichas de las tablas de vínculo: en el archivo de su dominio ([`02-vehicles.md`](02-vehicles.md), [`03-maintenance.md`](03-maintenance.md), [`04-tires.md`](04-tires.md), [`05-inspections.md`](05-inspections.md), [`06-drivers.md`](06-drivers.md), [`10-documents.md`](10-documents.md)). Todas tienen la misma forma: `alert_id` `NOT NULL` y `UNIQUE` (FK a `alerts_alert`) y las FK hacia el registro del dominio (al menos una `NOT NULL`; cuando un módulo tiene varios tipos de registro, un `CHECK` interno exige el que corresponde), de modo que cada vínculo apunta hacia abajo (dominio → `alerts`) y hacia su propio módulo.

## `alerts_alert_rule`
Tipo de alerta y su configuración general. Las filas las crea la migración de datos **del módulo dueño** de cada tipo (un tipo nuevo requiere programar su evaluador en ese módulo); el usuario solo cambia la configuración.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `code` | `varchar(40)` | NO | | Tipo de alerta (ver tabla anterior) |
| `name` | `varchar(120)` | NO | | |
| `description` | `text` | SÍ | | |
| `is_enabled` | `boolean` | NO | | Sin valor por defecto: el administrador decide qué tipos activa |
| `default_priority` | `smallint` | NO | | Prioridad si el umbral no fija otra. Sin valor por defecto |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `alerts_alert_rule_code_uniq`: `UNIQUE (code)`.
  - `alerts_alert_rule_code_chk`: `code ~ '^[A-Z][A-Z0-9_]{2,39}$'`. **Solo formato** (corrección del 2026-11-24): en la v1 el `CHECK` enumeraba los códigos de todos los dominios, lo que obligaba a migrar `alerts` para añadir un tipo de otro módulo y contradecía la regla 3 de ARCHITECTURE. La lista cerrada de códigos vive en el código de cada módulo (registro de reglas en `AppConfig.ready()`), y una regla sin evaluador registrado es un error de arranque, no un dato válido.
  - `alerts_alert_rule_priority_chk`: `default_priority BETWEEN 1 AND 5`.
- Prioridad (sección 9), `smallint` ordinal: 1 informativa, 2 baja, 3 media, 4 alta, 5 crítica. Ordenar por prioridad es ordenar por número.

## `alerts_alert_rule_threshold`
Niveles configurables de cada tipo. Ningún valor está fijado en el esquema: los de la especificación (6, 3 y 1 meses; 75 %, 90 % y límite) los carga quien configura, y solo si el usuario los confirma como valores iniciales.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `rule_id` | `bigint` | NO | | FK `alerts_alert_rule` `RESTRICT` |
| `stage_code` | `varchar(20)` | NO | | Nombre del nivel (p. ej. `DUE_SOON`, `DUE`, `OVERDUE`, `LEVEL_1`) |
| `offset_value` | `numeric(10,2)` | NO | | Valor del umbral (ver semántica) |
| `offset_unit` | `varchar(10)` | NO | | `KM`, `DAYS`, `MONTHS`, `PERCENT`, `POINTS` |
| `priority` | `smallint` | NO | | Prioridad de la alerta que genera este nivel |
| `is_enabled` | `boolean` | NO | `true` | |
| bloques **[T]** y **[A]** | | | | |

- Semántica de `offset_value` (fija y documentada en el código del evaluador):
  - `KM`, `DAYS`, `MONTHS`: distancia al vencimiento. Positivo = antes de vencer (6 meses antes → `6 MONTHS`); `0` = al vencer; negativo = después de vencido.
  - `PERCENT`: porcentaje de vida útil consumida (75 % → `75 PERCENT`; límite → `100 PERCENT`).
  - `POINTS`: saldo de puntos de licencia igual o inferior al valor (`LICENSE_POINTS_LOW`; si "alcanzar" es menor o igual o estrictamente menor lo fija P52).
- **Umbrales propios de un tipo de documento** (corrección del 2026-11-24): la columna `document_type_id` de la v1 era una FK de `alerts` hacia `documents`. Ahora el vínculo vive en `documents`: `documents_document_type_alert_threshold (document_type_id, threshold_id)` ([`10-documents.md`](10-documents.md)). Un umbral sin vínculo es general de su regla; un tipo de documento con umbrales vinculados usa solo los suyos.
- Restricciones:
  - `alerts_alert_rule_threshold_uniq`: `UNIQUE (rule_id, offset_unit, offset_value)` **solo entre los umbrales generales**: no se puede declarar en una tabla que ya no sabe qué umbral es de un tipo de documento. Por eso es una regla del servicio de configuración de `alerts` (con la fila de la regla bloqueada) para los generales, y del de `documents` para los suyos; la unicidad del nivel por tipo de documento sí es declarativa (`documents_document_type_alert_threshold_stage_uniq`).
  - `alerts_alert_rule_threshold_id_stage_uniq`: `UNIQUE (id, stage_code)`. Destino de la FK compuesta de `documents_document_type_alert_threshold`.
  - `alerts_alert_rule_threshold_unit_chk`: `offset_unit IN ('KM','DAYS','MONTHS','PERCENT','POINTS')`.
  - `alerts_alert_rule_threshold_percent_chk`: `offset_unit <> 'PERCENT' OR offset_value BETWEEN 0 AND 1000`.
  - `alerts_alert_rule_threshold_points_chk`: `offset_unit <> 'POINTS' OR offset_value >= 0`.
  - `alerts_alert_rule_threshold_priority_chk`: `priority BETWEEN 1 AND 5`.
- Índices: `alerts_alert_rule_threshold_rule_idx` `(rule_id, stage_code)`: niveles de una regla para el evaluador. Sustituye al de la FK.
- **Pendiente (P9, P12, P16, P23)**: qué distingue "próximo", "pendiente" y "vencido" en mantenimiento (P9); antelación de garantías (P12); cuándo una inspección semanal está "pendiente" (P16). Si los umbrales varían por ámbito (tarea de plan, modelo), el vínculo se añade en `maintenance` con la misma forma que el de documentos, no como columna en `alerts`.

## `alerts_alert`
Evento detectado por el motor. No se borra: se resuelve o se descarta. **No tiene FK hacia ningún dominio**: el registro al que se refiere está en el `<app>_alert_link` de su módulo.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `rule_id` | `bigint` | NO | | FK `alerts_alert_rule` `RESTRICT`. Tipo |
| `threshold_id` | `bigint` | SÍ | | FK `alerts_alert_rule_threshold` `RESTRICT`. Nivel que la generó |
| `dedup_key` | `varchar(200)` | NO | | Clave de deduplicación (ver abajo) |
| `subject_type` | `varchar(20)` | NO | | Tipo de sujeto de la alerta, como código: `VEHICLE` (unidad), `DRIVER` (conductor) o `COMPANY` (la empresa, para la documentación de nivel empresa, `docs/ARCHITECTURE.md`). Lo fija la regla del módulo dueño; sirve para agrupar y filtrar en el centro de notificaciones sin consultar las tablas de vínculo |
| `priority` | `smallint` | NO | | Prioridad |
| `status` | `varchar(12)` | NO | `'OPEN'` | `OPEN`, `ACKNOWLEDGED`, `RESOLVED`, `DISMISSED`. **SUPUESTO (pendiente de confirmar, P23)** |
| `title` | `varchar(200)` | NO | | |
| `description` | `text` | NO | | Descripción |
| `context` | `jsonb` | NO | `'{}'` | Datos calculados al generarla (km restantes, % de desgaste, fecha de vencimiento), para mostrar la alerta tal como era aunque el dato cambie después |
| `generated_at` | `timestamptz` | NO | `now()` | Fecha de generación |
| `responsible_user_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Responsable (cómo se asigna: P23) |
| `acknowledged_at` | `timestamptz` | SÍ | | |
| `acknowledged_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT` |
| `resolved_at` | `timestamptz` | SÍ | | Fecha de resolución |
| `resolved_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Nulo si la resolvió el sistema al desaparecer la condición (P23) |
| `resolution_notes` | `text` | SÍ | | |
| `updated_at` | `timestamptz` | NO | `now()` | |

Columnas retiradas (corrección del 2026-11-24, ISSUE-009): `vehicle_id`, `driver_id`, `maintenance_plan_item_id`, `maintenance_warranty_id`, `tire_id`, `driver_license_id`, `inspection_id`, `vehicle_document_id`, `company_document_id`, `license_points_record_id`, `document_type_id` e `incident_id`, con sus `CHECK` (`target`, `subject`, `document`) y sus índices por unidad y por conductor. Ningún tipo de alerta tiene hoy como sujeto una novedad; si se crea uno, su vínculo será `incidents_alert_link`.

- Restricciones:
  - **`alerts_alert_dedup_uniq`: `UNIQUE (dedup_key)`**. Evita alertas duplicadas para el mismo evento (sección 9), también con dos evaluaciones simultáneas.
  - `alerts_alert_status_chk`: valores de estado; `(status IN ('RESOLVED','DISMISSED')) = (resolved_at IS NOT NULL)`; `(acknowledged_at IS NULL) = (acknowledged_by_id IS NULL)`.
  - `alerts_alert_priority_chk`: `priority BETWEEN 1 AND 5`.
  - `alerts_alert_context_chk`: `jsonb_typeof(context) = 'object'`.
  - `alerts_alert_subject_type_chk`: `subject_type ~ '^[A-Z][A-Z0-9_]{2,19}$'`. **Solo formato**, por el mismo motivo que el código de la regla: la lista (`VEHICLE`, `DRIVER`, `COMPANY`) la declaran en el código los módulos que registran reglas, y añadir un sujeto no obliga a migrar `alerts`. Que el sujeto coincida con el vínculo (una alerta `COMPANY` tiene un `documents_alert_link` sin unidad) lo asegura el servicio que escribe ambos.
  - **Cada alerta tiene exactamente un vínculo de dominio**: cruza las tablas de seis apps, así que no es declarativo. Lo garantiza el servicio de evaluación (`alerts.services`): la regla del módulo devuelve el candidato y el servicio del módulo escribe alerta y vínculo en la misma transacción. Una consulta de consistencia (`src/database/scripts/`) busca alertas sin vínculo o con más de uno (unión de las seis tablas) y forma parte de las pruebas de integración.
- Índices:
  - `alerts_alert_open_idx` `(priority DESC, generated_at DESC) WHERE status IN ('OPEN','ACKNOWLEDGED')`: centro de notificaciones y lista de alertas abiertas ordenada por prioridad.
  - `alerts_alert_generated_idx` `(rule_id, generated_at)`: indicadores por tipo y periodo (dashboard, Fase 7).
  - "Alertas de esta unidad o de este conductor": las sirven los índices de cada tabla de vínculo (`<app>_alert_link_vehicle_idx`, `drivers_alert_link_driver_idx`), unidos con `alerts_alert` por `alert_id`. La ficha de la unidad las reúne con los selectores de cada módulo; el dashboard, en `reports`.

### Clave de deduplicación
Identifica el **evento**, no la condición: `<tipo>:<objeto>:<id>:<nivel>[:<ciclo>]`. La construye la regla del módulo dueño (el motor solo la compara). Ejemplos:

| Evento | `dedup_key` |
|---|---|
| Licencia 42, nivel de 6 meses | `LICENSE_EXPIRING:license:42:MONTHS_6` |
| Llanta 815, 90 % consumido, en su montaje 3021 | `TIRE_WEAR:tire:815:PCT_90:mount:3021` |
| Tarea de plan 17 del vehículo 9, vencimiento en el km 130.000 | `MAINTENANCE_DUE:vehicle:9:plan_item:17:OVERDUE:due_km:130000` |
| Inspección semanal pendiente del vehículo 9, semana del 2026-11-16 | `INSPECTION_MISSING:vehicle:9:week:2026-11-16` |
| Vehículo 9 pasa a fuera de servicio (cambio de estado 551) | `VEHICLE_OUT_OF_SERVICE:vehicle:9:status_change:551` |
| Matrícula 77 de la unidad 12, nivel de 30 días | `DOCUMENT_PENDING:vehicle_document:77:DAYS_30` |
| Falta la revisión técnica (tipo 5) de la unidad 12 | `DOCUMENT_PENDING:vehicle:12:document_type:5:MISSING` |
| Autorización de la ANT de la empresa (documento 3) vencida | `DOCUMENT_PENDING:company_document:3:EXPIRED` |
| Conductor 40 con saldo bajo, registro de puntos 618, nivel 1 | `LICENSE_POINTS_LOW:points_record:618:LEVEL_1` |

- Las alertas de documentos **solo avisan**: ninguna crea retenciones ni participa en la validación de asignaciones (`CHANGE:p34-p18-docs-legales-offline`). Las de puntos tampoco tienen efecto en el esquema; si los puntos bajos bloquean o no está **pendiente (DB-9 ↔ P51)** y, se decida lo que se decida, lo aplicaría la política de elegibilidad de `assignments`, no el motor de alertas.
- El componente de ciclo (km de vencimiento, montaje, semana, cambio de estado) hace que el evento siguiente (el próximo cambio de aceite) genere una alerta nueva, y que el mismo evento nunca se repita aunque la primera alerta ya esté resuelta.
- El evaluador inserta con "insertar si no existe" (`INSERT ... ON CONFLICT (dedup_key) DO NOTHING`, en Django `bulk_create(ignore_conflicts=True)` o `get_or_create` con la restricción como árbitro): es idempotente y no necesita bloqueos. El vínculo se inserta solo si la alerta se creó en esa misma transacción.
- **Pendiente (P23)**: si una alerta descartada debe poder reaparecer, o si al saltar el nivel 90 % el de 75 % se cierra solo. Si se decide reabrir, la clave pasa a `UNIQUE (dedup_key) WHERE status IN ('OPEN','ACKNOWLEDGED')` (es la opción que describe `docs/ARCHITECTURE.md`; se alinea con la respuesta a P23).

## `notifications_notification`
Aviso de una alerta a un destinatario por un canal. App `notifications`.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `alert_id` | `bigint` | NO | | FK `alerts_alert` `RESTRICT` (de `notifications` hacia `alerts`: hacia abajo) |
| `recipient_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `channel` | `varchar(10)` | NO | | `IN_APP`, `EMAIL`, `WHATSAPP` |
| `delivery_status` | `varchar(10)` | NO | `'PENDING'` | `PENDING`, `SENT`, `FAILED` |
| `attempts` | `smallint` | NO | `0` | Reintentos de envío |
| `last_error` | `text` | SÍ | | Error técnico del último intento (sin datos personales ni secretos) |
| `created_at` | `timestamptz` | NO | `now()` | |
| `sent_at` | `timestamptz` | SÍ | | |
| `read_at` | `timestamptz` | SÍ | | Leída en la aplicación |

- Restricciones:
  - `notifications_notification_uniq`: `UNIQUE (alert_id, recipient_id, channel)`. Un mismo aviso no se envía dos veces por el mismo canal.
  - `notifications_notification_channel_chk` y `..._status_chk`: valores.
  - `notifications_notification_sent_chk`: `(delivery_status = 'SENT') = (sent_at IS NOT NULL)`; `attempts >= 0`.
- Índices:
  - `notifications_notification_unread_idx` `(recipient_id, created_at DESC) WHERE channel = 'IN_APP' AND read_at IS NULL`: contador y lista de no leídas del centro de notificaciones.
  - `notifications_notification_outbox_idx` `(created_at) WHERE delivery_status = 'PENDING' AND channel <> 'IN_APP'`: cola de envío por correo (Fase 7).
- En la Fase 4 solo se crean notificaciones `IN_APP`, entregadas (`SENT`) al crearse.
- **Diferencia con ARCHITECTURE, pendiente de P23**: ARCHITECTURE propone como clave idempotente de la bandeja `<id_alerta>:<secuencia_de_cambio>:<destinatario>:<canal>` (un aviso por cada escalamiento); este esquema tiene `UNIQUE (alert_id, recipient_id, channel)` (un aviso por alerta). Si se adopta la secuencia, se añade `change_sequence smallint NOT NULL` a la única (cambio compatible si se crea antes de la Fase 7). Depende de P23 (escalamiento).

## `notifications_alert_rule_recipient` — Fase 7 (P23)
Quién recibe cada tipo de alerta y por qué canal. App `notifications`.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `rule_id` | `bigint` | NO | | FK `alerts_alert_rule` `RESTRICT` |
| `group_id` | `integer` | SÍ | | FK `auth_group` `RESTRICT`. Todos los usuarios de un rol |
| `user_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Un usuario concreto |
| `channel` | `varchar(10)` | NO | | Como en `notifications_notification` |
| `min_priority` | `smallint` | SÍ | | Solo alertas de esta prioridad o superior |
| bloques **[T]** y **[A]** | | | | |

- Restricciones: `..._target_chk`: `num_nonnulls(group_id, user_id) = 1`; `..._group_uniq`: `UNIQUE (rule_id, group_id, channel) WHERE group_id IS NOT NULL`; `..._user_uniq`: `UNIQUE (rule_id, user_id, channel) WHERE user_id IS NOT NULL`; `min_priority IS NULL OR min_priority BETWEEN 1 AND 5`.
- Escalamiento (P23): no se modela hasta conocer la regla.
