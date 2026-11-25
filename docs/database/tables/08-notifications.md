# Dominio 8 — Alertas y notificaciones

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 8. Reglas de integridad: [`../integrity.md`](../integrity.md) § 8.
> Sección 9 de la especificación. Núcleo en la Fase 4 (C2 aprobado el 2026-11-16: entidad de alerta, evaluación programada, tipos y prioridades, alertas visibles en la aplicación); destinatarios, correo y escalamiento en la Fase 7. La estrategia de notificaciones es un entregable de arquitectura (TASK-001); este dominio solo define sus datos.

## Decisión: separar regla, umbral, alerta y notificación
| Tabla | Responde a | Fase |
|---|---|---|
| `notifications_alert_rule` | ¿Qué tipos de alerta existen y están activos? | 4 |
| `notifications_alert_rule_threshold` | ¿Cuándo salta cada nivel y con qué prioridad? (6/3/1 meses, 75/90/100 %, km antes del vencimiento…) | 4 |
| `notifications_alert` | ¿Qué evento concreto se detectó, sobre qué, en qué estado está? | 4 |
| `notifications_notification` | ¿A quién se avisó, por qué canal, se entregó, se leyó? | 4 (`IN_APP`); 7 (`EMAIL`); posterior (`WHATSAPP`) |
| `notifications_alert_rule_recipient` | ¿Quién recibe cada tipo y por qué canal? | 7 (P23) |

Una alerta existe una sola vez aunque se notifique a muchas personas por varios canales: así el estado y la resolución no se duplican, y añadir un canal (correo, WhatsApp) no toca el motor de alertas.

## `notifications_alert_rule`
Tipo de alerta y su configuración general. Las filas las crea una migración de datos (un tipo nuevo requiere programar su evaluador); el usuario solo cambia la configuración.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `code` | `varchar(40)` | NO | | Tipo de alerta (ver lista) |
| `name` | `varchar(120)` | NO | | |
| `description` | `text` | SÍ | | |
| `is_enabled` | `boolean` | NO | | Sin valor por defecto: el administrador decide qué tipos activa |
| `default_priority` | `smallint` | NO | | Prioridad si el umbral no fija otra. Sin valor por defecto |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `notifications_alert_rule_code_uniq`: `UNIQUE (code)`.
  - `notifications_alert_rule_code_chk`: `code IN ('MAINTENANCE_DUE','TIRE_WEAR','WARRANTY_EXPIRING','LICENSE_EXPIRING','INSPECTION_MISSING','VEHICLE_OUT_OF_SERVICE','CRITICAL_DEFECT','DOCUMENT_PENDING','LICENSE_POINTS_LOW')`. Ocho tipos cubren los nueve controles de la sección 9: "mantenimientos próximos" y "vencidos" son niveles (umbrales) del mismo tipo `MAINTENANCE_DUE`; "licencia vencida" es el último nivel de `LICENSE_EXPIRING`. `DOCUMENT_PENDING` cubre los documentos de unidad **y de empresa** (`docs/PROJECT.md`). `LICENSE_POINTS_LOW` es el noveno tipo: alerta por umbral de puntos de licencia (`docs/PROJECT.md`, `CHANGE:flota-quito-remolques`).
  - `notifications_alert_rule_priority_chk`: `default_priority BETWEEN 1 AND 5`.
- Prioridad (sección 9), `smallint` ordinal: 1 informativa, 2 baja, 3 media, 4 alta, 5 crítica. Ordenar por prioridad es ordenar por número.

## `notifications_alert_rule_threshold`
Niveles configurables de cada tipo. Ningún valor está fijado en el esquema: los de la especificación (6, 3 y 1 meses; 75 %, 90 % y límite) los carga quien configura, y solo si el usuario los confirma como valores iniciales.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `rule_id` | `bigint` | NO | | FK `notifications_alert_rule` `RESTRICT` |
| `stage_code` | `varchar(20)` | NO | | Nombre del nivel (p. ej. `DUE_SOON`, `DUE`, `OVERDUE`, `LEVEL_1`) |
| `offset_value` | `numeric(10,2)` | NO | | Valor del umbral (ver semántica) |
| `offset_unit` | `varchar(10)` | NO | | `KM`, `DAYS`, `MONTHS`, `PERCENT`, `POINTS` |
| `document_type_id` | `bigint` | SÍ | | FK `documents_document_type` `RESTRICT`. Solo en `DOCUMENT_PENDING`: umbral propio de un tipo de documento ("antelación de las alertas" del catálogo de documentos, `docs/PROJECT.md`). Nulo = umbral general de la regla |
| `priority` | `smallint` | NO | | Prioridad de la alerta que genera este nivel |
| `is_enabled` | `boolean` | NO | `true` | |
| bloques **[T]** y **[A]** | | | | |

- Semántica de `offset_value` (fija y documentada en el código del evaluador):
  - `KM`, `DAYS`, `MONTHS`: distancia al vencimiento. Positivo = antes de vencer (6 meses antes → `6 MONTHS`); `0` = al vencer; negativo = después de vencido.
  - `PERCENT`: porcentaje de vida útil consumida (75 % → `75 PERCENT`; límite → `100 PERCENT`).
  - `POINTS`: saldo de puntos de licencia igual o inferior al valor (`LICENSE_POINTS_LOW`).
  - Un tipo de documento con umbrales propios usa solo los suyos; uno sin umbrales propios usa los generales de la regla.
- Restricciones:
  - `notifications_alert_rule_threshold_uniq`: `UNIQUE (rule_id, COALESCE(document_type_id, 0), offset_unit, offset_value)`.
  - `notifications_alert_rule_threshold_stage_uniq`: `UNIQUE (rule_id, COALESCE(document_type_id, 0), stage_code)`. (Con PostgreSQL 15 o superior, `UNIQUE NULLS NOT DISTINCT` sin `COALESCE`; la versión la fija `ADR-001`.)
  - `notifications_alert_rule_threshold_unit_chk`: `offset_unit IN ('KM','DAYS','MONTHS','PERCENT','POINTS')`.
  - `notifications_alert_rule_threshold_percent_chk`: `offset_unit <> 'PERCENT' OR offset_value BETWEEN 0 AND 1000`.
  - `notifications_alert_rule_threshold_points_chk`: `offset_unit <> 'POINTS' OR offset_value >= 0`.
  - `notifications_alert_rule_threshold_priority_chk`: `priority BETWEEN 1 AND 5`.
  - Que `document_type_id` solo se use en la regla `DOCUMENT_PENDING` cruza tablas: lo valida la aplicación.
- Índices: la única cubre `rule_id`; `document_type_id` con índice parcial `WHERE document_type_id IS NOT NULL`.
- **Pendiente (P9, P12, P16, P23)**: qué distingue "próximo", "pendiente" y "vencido" en mantenimiento (P9); antelación de garantías (P12); cuándo una inspección semanal está "pendiente" (P16). Ampliación compatible prevista si los umbrales varían por ámbito: FK nulas `maintenance_plan_item_id` o `vehicle_model_id` en el umbral.

## `notifications_alert`
Evento detectado por el motor. No se borra: se resuelve o se descarta.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `rule_id` | `bigint` | NO | | FK `notifications_alert_rule` `RESTRICT`. Tipo |
| `threshold_id` | `bigint` | SÍ | | FK `notifications_alert_rule_threshold` `RESTRICT`. Nivel que la generó |
| `dedup_key` | `varchar(200)` | NO | | Clave de deduplicación (ver abajo) |
| `priority` | `smallint` | NO | | Prioridad |
| `status` | `varchar(12)` | NO | `'OPEN'` | `OPEN`, `ACKNOWLEDGED`, `RESOLVED`, `DISMISSED`. **SUPUESTO (pendiente de confirmar, P23)** |
| `title` | `varchar(200)` | NO | | |
| `description` | `text` | NO | | Descripción |
| `context` | `jsonb` | NO | `'{}'` | Datos calculados al generarla (km restantes, % de desgaste, fecha de vencimiento), para mostrar la alerta tal como era aunque el dato cambie después |
| `generated_at` | `timestamptz` | NO | `now()` | Fecha de generación |
| `vehicle_id` | `bigint` | SÍ | | FK `vehicles_vehicle` `RESTRICT`. Vehículo relacionado |
| `driver_id` | `bigint` | SÍ | | FK `drivers_driver` `RESTRICT`. Conductor relacionado |
| `maintenance_plan_item_id` | `bigint` | SÍ | | FK `maintenance_plan_item` `RESTRICT` |
| `maintenance_warranty_id` | `bigint` | SÍ | | FK `maintenance_warranty` `RESTRICT` |
| `tire_id` | `bigint` | SÍ | | FK `tires_tire` `RESTRICT` |
| `driver_license_id` | `bigint` | SÍ | | FK `drivers_driver_license` `RESTRICT` |
| `inspection_id` | `bigint` | SÍ | | FK `inspections_inspection` `RESTRICT` |
| `vehicle_document_id` | `bigint` | SÍ | | FK `documents_vehicle_document` `RESTRICT` |
| `company_document_id` | `bigint` | SÍ | | FK `documents_company_document` `RESTRICT` |
| `license_points_record_id` | `bigint` | SÍ | | FK `drivers_license_points_record` `RESTRICT`. Saldo de puntos que disparó la alerta |
| `document_type_id` | `bigint` | SÍ | | FK `documents_document_type` `RESTRICT`. Clasificador de las alertas `DOCUMENT_PENDING`: tipo del documento vencido, por vencer **o que falta** (cuando falta no hay fila de documento a la que apuntar) |
| `incident_id` | `bigint` | SÍ | | FK `incidents_incident` `RESTRICT` |
| `responsible_user_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Responsable (cómo se asigna: P23) |
| `acknowledged_at` | `timestamptz` | SÍ | | |
| `acknowledged_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT` |
| `resolved_at` | `timestamptz` | SÍ | | Fecha de resolución |
| `resolved_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Nulo si la resolvió el sistema al desaparecer la condición (P23) |
| `resolution_notes` | `text` | SÍ | | |
| `updated_at` | `timestamptz` | NO | `now()` | |

- Restricciones:
  - **`notifications_alert_dedup_uniq`: `UNIQUE (dedup_key)`**. Evita alertas duplicadas para el mismo evento (sección 9), también con dos evaluaciones simultáneas.
  - `notifications_alert_status_chk`: valores de estado; `(status IN ('RESOLVED','DISMISSED')) = (resolved_at IS NOT NULL)`; `(acknowledged_at IS NULL) = (acknowledged_by_id IS NULL)`.
  - `notifications_alert_priority_chk`: `priority BETWEEN 1 AND 5`.
  - `notifications_alert_target_chk`: `num_nonnulls(vehicle_id, driver_id) >= 1 OR document_type_id IS NOT NULL`. Toda alerta se refiere a una unidad o a un conductor, salvo la documentación de la empresa, que se identifica por su tipo de documento.
  - `notifications_alert_subject_chk`: `num_nonnulls(maintenance_plan_item_id, maintenance_warranty_id, tire_id, driver_license_id, inspection_id, vehicle_document_id, company_document_id, license_points_record_id, incident_id) <= 1`. Como mucho un objeto concreto (las alertas de inspección semanal pendiente, de unidad fuera de servicio o de documento que falta no tienen objeto). `document_type_id` es un clasificador y no cuenta.
  - `notifications_alert_document_chk`: `(vehicle_document_id IS NULL AND company_document_id IS NULL) OR document_type_id IS NOT NULL`. Una alerta sobre un documento lleva su tipo.
  - `notifications_alert_context_chk`: `jsonb_typeof(context) = 'object'`.
- Índices:
  - `notifications_alert_open_idx` `(priority DESC, generated_at DESC) WHERE status IN ('OPEN','ACKNOWLEDGED')`: centro de notificaciones y lista de alertas abiertas ordenada por prioridad.
  - `notifications_alert_vehicle_open_idx` `(vehicle_id) WHERE status IN ('OPEN','ACKNOWLEDGED')`: alertas del vehículo en su ficha y resolución automática por el evaluador.
  - `notifications_alert_driver_open_idx` `(driver_id) WHERE status IN ('OPEN','ACKNOWLEDGED')`: ídem por conductor.
  - `notifications_alert_company_open_idx` `(document_type_id) WHERE vehicle_id IS NULL AND driver_id IS NULL AND status IN ('OPEN','ACKNOWLEDGED')`: alertas abiertas de la documentación de la empresa (panel del administrador).
  - `notifications_alert_generated_idx` `(rule_id, generated_at)`: indicadores por tipo y periodo (dashboard, Fase 7).
  - Las FK de objeto llevan el índice de Django (poco volumen, navegación "alertas de esta llanta").

### Clave de deduplicación
Identifica el **evento**, no la condición: `<tipo>:<objeto>:<id>:<nivel>[:<ciclo>]`. Ejemplos:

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

- Las alertas de documentos y de puntos **solo avisan**: ninguna crea retenciones ni participa en la validación de asignaciones (`CHANGE:p34-p18-docs-legales-offline` para documentos; DB-9 para puntos).
- El componente de ciclo (km de vencimiento, montaje, semana, cambio de estado) hace que el evento siguiente (el próximo cambio de aceite) genere una alerta nueva, y que el mismo evento nunca se repita aunque la primera alerta ya esté resuelta.
- El evaluador inserta con "insertar si no existe" (`INSERT ... ON CONFLICT (dedup_key) DO NOTHING`, en Django `bulk_create(ignore_conflicts=True)`): es idempotente y no necesita bloqueos.
- **Pendiente (P23)**: si una alerta descartada debe poder reaparecer, o si al saltar el nivel 90 % el de 75 % se cierra solo. Si se decide reabrir, la clave pasa a `UNIQUE (dedup_key) WHERE status IN ('OPEN','ACKNOWLEDGED')`.

## `notifications_notification`
Aviso de una alerta a un destinatario por un canal.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `alert_id` | `bigint` | NO | | FK `notifications_alert` `RESTRICT` |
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

## `notifications_alert_rule_recipient` — Fase 7 (P23)
Quién recibe cada tipo de alerta y por qué canal.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `rule_id` | `bigint` | NO | | FK `notifications_alert_rule` `RESTRICT` |
| `group_id` | `integer` | SÍ | | FK `auth_group` `RESTRICT`. Todos los usuarios de un rol |
| `user_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Un usuario concreto |
| `channel` | `varchar(10)` | NO | | Como en `notifications_notification` |
| `min_priority` | `smallint` | SÍ | | Solo alertas de esta prioridad o superior |
| bloques **[T]** y **[A]** | | | | |

- Restricciones: `..._target_chk`: `num_nonnulls(group_id, user_id) = 1`; `..._group_uniq`: `UNIQUE (rule_id, group_id, channel) WHERE group_id IS NOT NULL`; `..._user_uniq`: `UNIQUE (rule_id, user_id, channel) WHERE user_id IS NOT NULL`; `min_priority IS NULL OR min_priority BETWEEN 1 AND 5`.
- Escalamiento (P23): no se modela hasta conocer la regla.
