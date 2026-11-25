# Modelo entidad-relación

> Propuesta v1 (TASK-004, 2026-11-16), ampliada el 2026-11-24 con la flota mixta, el enganche, las licencias ANT y los documentos de empresa y de unidad (`CHANGE:flota-quito-remolques`) y corregida el 2026-11-25 (ISSUE-009: dirección de las FK entre módulos; catálogos en su app; selector de kilometraje en lugar de vista). "Vehículo" en los nombres = cualquier unidad, motorizada o remolcada ([`README.md`](README.md) § 14). Columnas completas, tipos y restricciones: [`tables/`](tables/). Los diagramas por dominio muestran solo claves y atributos que explican las relaciones. Las entidades de otro dominio aparecen sin atributos.
> Notación Mermaid: `||` exactamente uno · `|o` cero o uno · `o{` cero o muchos · `|{` uno o muchos. Línea continua: relación identificadora o FK obligatoria; línea discontinua (`..`): FK opcional (columna nula). En todos los diagramas, la tabla que tiene la FK es de la misma app o de una app superior a la tabla a la que apunta ([`README.md`](README.md) § 15).

## 1. Diagrama general (alto nivel)

```mermaid
erDiagram
    users_user ||--o{ users_user_groups : "tiene roles"
    auth_group ||--o{ users_user_groups : "agrupa"
    users_user |o..o| drivers_driver : "puede ser"

    vehicles_vehicle_model ||--o{ vehicles_vehicle : "clasifica"
    vehicles_unit_type ||--o{ vehicles_vehicle : "tipo de unidad"
    vehicles_vehicle ||--o{ vehicles_odometer_reading : "kilometraje"
    vehicles_vehicle ||--o{ vehicles_vehicle_hold : "retenciones"
    vehicles_vehicle ||--o{ vehicles_coupling : "cabezal"
    vehicles_vehicle ||--o{ vehicles_coupling : "remolcada"
    vehicles_unit_type_coupling_rule ||--o{ vehicles_coupling : "admite"

    vehicles_vehicle_model |o..o{ maintenance_plan : "plan por modelo"
    vehicles_vehicle |o..o{ maintenance_plan : "plan por vehiculo"
    maintenance_plan ||--|{ maintenance_plan_item : "tareas"
    vehicles_vehicle ||--o{ maintenance_record : "mantenimientos"
    maintenance_record ||--o{ maintenance_warranty : "garantias"

    tires_tire ||--o{ tires_tire_mount : "montajes"
    vehicles_vehicle ||--o{ tires_tire_mount : "lleva"
    vehicles_vehicle ||--o| tires_vehicle_tire_layout : "esquema"

    inspections_template_version ||--o{ inspections_inspection : "se usa en"
    vehicles_vehicle ||--o{ inspections_inspection : "inspecciones"
    inspections_inspection ||--|{ inspections_inspection_answer : "respuestas"

    drivers_driver ||--o{ drivers_driver_license : "licencias"
    drivers_driver ||--o{ drivers_license_points_record : "puntos"
    vehicles_unit_type ||--o{ assignments_license_category_rule : "categorias por peso"
    drivers_license_category ||--o{ assignments_license_category_rule : "permitida"
    vehicles_vehicle ||--o{ assignments_assignment : "usos"
    drivers_driver ||--o{ assignments_assignment : "conduce"
    inspections_inspection |o..o| assignments_assignment : "entrega o recepcion"
    vehicles_vehicle ||--o{ incidents_incident : "novedades"

    vehicles_vehicle ||--o{ documents_vehicle_document : "documentos de unidad"
    documents_document_type ||--o{ documents_vehicle_document : "tipo"
    documents_document_type ||--o{ documents_company_document : "tipo"

    alerts_alert_rule ||--o{ alerts_alert : "tipo"
    alerts_alert ||--o| vehicles_alert_link : "vinculo de dominio"
    alerts_alert ||--o| maintenance_alert_link : "vinculo de dominio"
    alerts_alert ||--o| drivers_alert_link : "vinculo de dominio"
    alerts_alert ||--o{ notifications_notification : "avisos"

    users_user |o..o{ audit_log : "actor"
```

Lectura del diagrama general:
- La **unidad** (`vehicles_vehicle`) es el centro: kilometraje, mantenimientos, llantas montadas, inspecciones, asignaciones, documentos, novedades, retenciones y vínculos de alerta cuelgan de ella, sea motorizada o remolcada. Su **tipo** decide si tiene odómetro o recibe el kilometraje de los enganches.
- El **enganche** relaciona dos unidades (cabezal y remolcada) durante un periodo; de él sale el kilometraje de las remolcadas sin hubodómetro (§ 13).
- Los **documentos** son de la empresa o de una unidad; su tipo es un catálogo con nivel, en la app `documents`.
- El **conductor** es una persona con licencias; puede tener o no cuenta de usuario (P19).
- Las **alertas** no tienen FK hacia los dominios: cada módulo guarda su vínculo (`<app>_alert_link`; el diagrama muestra tres de los seis, § 8). Los **adjuntos** son una tabla por dueño en su módulo (§ 11). La **auditoría** referencia cualquier tabla por nombre e identificador (§ 10).

## 2. Unidades (vehículos) y kilometraje

```mermaid
erDiagram
    vehicles_vehicle_brand ||--o{ vehicles_vehicle_model : "tiene"
    vehicles_vehicle_model ||--o{ vehicles_vehicle : "clasifica"
    vehicles_unit_type ||--o{ vehicles_vehicle : "tipo, FK compuesta"
    vehicles_axle_configuration ||--o{ vehicles_vehicle : "configuracion MTOP"
    vehicles_unit_type ||--o{ vehicles_unit_type_coupling_rule : "remolca"
    vehicles_unit_type ||--o{ vehicles_unit_type_coupling_rule : "es remolcado"
    vehicles_fuel_type |o..o{ vehicles_vehicle : "usa, solo motorizadas"
    vehicles_vehicle ||--o{ vehicles_odometer_reading : "historial de km"
    vehicles_vehicle ||--o{ vehicles_vehicle_status_change : "historial de estados"
    vehicles_vehicle ||--o{ vehicles_vehicle_hold : "retenciones"
    vehicles_vehicle_hold |o..o{ vehicles_vehicle_status_change : "provoca"
    users_user ||--o{ vehicles_odometer_reading : "registra"
    users_user |o..o{ vehicles_odometer_reading : "autoriza correccion"
    alerts_alert ||--o| vehicles_alert_link : "VEHICLE_OUT_OF_SERVICE"
    vehicles_vehicle ||--o{ vehicles_alert_link : "sujeto"
    vehicles_vehicle_status_change |o..o{ vehicles_alert_link : "disparada por"

    vehicles_unit_type {
        bigint id PK
        varchar code UK
        boolean is_motorized
    }
    vehicles_axle_configuration {
        bigint id PK
        varchar code UK "2D 3A 3S2 3S3 2R2"
        varchar scope "UNIT o COMBINATION"
        numeric max_gross_weight_kg "a verificar"
    }
    vehicles_unit_type_coupling_rule {
        bigint id PK
        bigint towing_unit_type_id FK "motorizado"
        bigint towed_unit_type_id FK "remolcado"
        boolean is_active
    }
    vehicles_vehicle {
        bigint id PK
        varchar internal_code UK
        varchar plate UK
        bigint unit_type_id FK
        boolean is_motorized "copia, FK compuesta"
        bigint axle_configuration_id FK
        numeric gross_vehicle_weight_kg "PBV"
        varchar chassis_number UK
        varchar engine_number UK "solo motorizadas"
        bigint vehicle_model_id FK
        bigint fuel_type_id FK "solo motorizadas"
        varchar distance_source "ODOMETER HUBODOMETER DERIVED"
        integer current_odometer_km "nula si DERIVED"
        integer derived_initial_km "solo DERIVED"
        varchar operational_status "5 estados"
    }
    vehicles_odometer_reading {
        bigint id PK
        bigint vehicle_id FK
        integer previous_km "lo fija la base"
        integer reading_km
        timestamptz recorded_at
        varchar source
        boolean is_correction
        bigint authorized_by_id FK
        timestamptz voided_at
    }
    vehicles_vehicle_status_change {
        bigint id PK
        bigint vehicle_id FK
        varchar from_status
        varchar to_status
        timestamptz changed_at
        bigint vehicle_hold_id FK "misma app"
    }
    vehicles_vehicle_hold {
        bigint id PK
        bigint vehicle_id FK
        varchar origin "vocabulario, sin FK"
        timestamptz placed_at
        timestamptz released_at "nula si abierta"
        bigint released_by_id FK
    }
    vehicles_alert_link {
        bigint id PK
        bigint alert_id FK "unica"
        bigint vehicle_id FK
        bigint status_change_id FK
    }
```

- `required_license_category_id` y `tire_layout_id` ya no están en la unidad: la categoría permitida se deduce de su tipo y su PBV (§ 7) y el esquema de llantas lo asigna `tires` (§ 4).
- Los cambios de estado y las retenciones no guardan FK hacia su origen en módulos superiores: la asignación, el mantenimiento, la inspección o la novedad que los provoca guarda la FK (§ 3, § 5, § 7).

## 3. Mantenimiento, planes y garantías

```mermaid
erDiagram
    vehicles_vehicle |o..o{ maintenance_plan : "plan propio"
    vehicles_vehicle_model |o..o{ maintenance_plan : "plan del modelo"
    maintenance_plan ||--|{ maintenance_plan_item : "contiene"
    maintenance_type ||--o{ maintenance_plan_item : "de tipo"
    vehicles_vehicle ||--o{ maintenance_record : "recibe"
    maintenance_provider |o..o{ maintenance_record : "realiza"
    maintenance_record ||--|{ maintenance_record_item : "tareas hechas"
    maintenance_type ||--o{ maintenance_record_item : "de tipo"
    maintenance_plan_item |o..o{ maintenance_record_item : "cumple, FK compuesta"
    maintenance_record ||--o{ maintenance_part_line : "repuestos"
    maintenance_record ||--o{ maintenance_warranty : "garantias"
    maintenance_record ||--o{ maintenance_attachment : "facturas"
    vehicles_odometer_reading |o..o| maintenance_record : "genera"
    vehicles_vehicle_status_change |o..o| maintenance_record : "inicio y fin"
    alerts_alert ||--o| maintenance_alert_link : "MAINTENANCE_DUE WARRANTY_EXPIRING"
    maintenance_plan_item |o..o{ maintenance_alert_link : "tarea"
    maintenance_warranty |o..o{ maintenance_alert_link : "garantia"

    maintenance_plan {
        bigint id PK
        bigint vehicle_id FK "arco exclusivo"
        bigint vehicle_model_id FK "arco exclusivo"
        boolean is_active
    }
    maintenance_plan_item {
        bigint id PK
        bigint plan_id FK
        bigint maintenance_type_id FK
        integer interval_km "sin defecto"
        integer interval_days "P8"
    }
    maintenance_record {
        bigint id PK
        bigint vehicle_id FK
        varchar kind "PREVENTIVE o CORRECTIVE"
        varchar status "P11"
        date performed_on
        integer odometer_km
        bigint provider_id FK
        bigint start_status_change_id FK "unica"
        bigint end_status_change_id FK "unica"
        numeric total_cost "generada"
        timestamptz voided_at
    }
    maintenance_record_item {
        bigint id PK
        bigint record_id FK
        bigint maintenance_type_id FK
        bigint plan_item_id FK
    }
    maintenance_warranty {
        bigint id PK
        bigint record_id FK
        date start_date
        date end_date
        integer km_limit "P12"
    }
    maintenance_attachment {
        bigint id PK
        bigint record_id FK "NOT NULL"
        uuid storage_key UK
    }
    maintenance_alert_link {
        bigint id PK
        bigint alert_id FK "unica"
        bigint vehicle_id FK
        bigint plan_item_id FK
        bigint warranty_id FK
    }
```

## 4. Llantas

```mermaid
erDiagram
    tires_tire_brand ||--o{ tires_tire : "marca"
    tires_retirement_reason |o..o{ tires_tire : "motivo de retiro"
    vehicles_unit_type |o..o{ tires_tire_position_layout : "disenado para"
    vehicles_axle_configuration |o..o{ tires_tire_position_layout : "disenado para"
    tires_tire_position_layout ||--|{ tires_tire_position : "define"
    tires_tire_position_layout ||--o{ tires_vehicle_tire_layout : "asignado a"
    vehicles_vehicle ||--o| tires_vehicle_tire_layout : "tiene esquema"
    tires_tire ||--o{ tires_tire_mount : "montajes"
    vehicles_vehicle ||--o{ tires_tire_mount : "lleva"
    tires_tire_position ||--o{ tires_tire_mount : "ocupada por"
    tires_tire ||--o{ tires_tire_event : "historial"
    tires_tire_mount |o..o| tires_tire_event : "abierto por"
    tires_tire_mount |o..o| tires_tire_event : "cerrado por"
    alerts_alert ||--o| tires_alert_link : "TIRE_WEAR"
    tires_tire ||--o{ tires_alert_link : "llanta"
    tires_tire_mount |o..o{ tires_alert_link : "montaje"

    tires_tire {
        bigint id PK
        bigint brand_id FK
        varchar serial_number "unica por marca"
        varchar size
        integer estimated_life_km "sin defecto"
        varchar lifecycle_status
        timestamptz retired_at
    }
    tires_vehicle_tire_layout {
        bigint id PK
        bigint vehicle_id FK "unica"
        bigint layout_id FK
    }
    tires_tire_position {
        bigint id PK
        bigint layout_id FK
        varchar code
        smallint axle_number
        boolean is_spare
    }
    tires_tire_mount {
        bigint id PK
        bigint tire_id FK
        bigint vehicle_id FK
        bigint position_id FK
        integer mounted_odometer_km "km de la unidad"
        integer removed_odometer_km
        tstzrange mounted_period "exclusiones"
        timestamptz voided_at
    }
    tires_tire_event {
        bigint id PK
        bigint tire_id FK
        varchar event_type
        bigint opened_mount_id FK
        bigint closed_mount_id FK
        varchar repair_shop_name "texto, P11 P14"
        timestamptz occurred_at
    }
```

`tires_tire_event` ya no tiene FK al taller de `maintenance` (mismo nivel): ver [`tables/04-tires.md`](tables/04-tires.md).

## 5. Inspecciones y plantillas

```mermaid
erDiagram
    vehicles_unit_type |o..o{ inspections_template : "plantilla del tipo"
    inspections_template ||--|{ inspections_template_version : "versiones"
    inspections_template_version ||--|{ inspections_template_section : "secciones"
    inspections_template_section ||--|{ inspections_template_item : "elementos"
    inspections_template_version ||--o{ inspections_inspection : "plantilla usada"
    vehicles_vehicle ||--o{ inspections_inspection : "inspeccionado"
    users_user ||--o{ inspections_inspection : "realiza"
    inspections_inspection ||--|{ inspections_inspection_answer : "respuestas"
    inspections_template_item ||--o{ inspections_inspection_answer : "responde a"
    inspections_inspection ||--o{ inspections_amendment : "enmiendas"
    inspections_inspection_answer |o..o{ inspections_amendment : "enmienda"
    inspections_inspection ||--o{ inspections_photo : "fotos"
    inspections_inspection_answer |o..o{ inspections_photo : "foto de elemento"
    vehicles_vehicle_hold ||--o| inspections_inspection_hold : "originada por"
    inspections_inspection ||--o{ inspections_inspection_hold : "origina"
    alerts_alert ||--o| inspections_alert_link : "INSPECTION_MISSING CRITICAL_DEFECT"
    vehicles_vehicle ||--o{ inspections_alert_link : "unidad"
    inspections_inspection |o..o{ inspections_alert_link : "inspeccion"

    inspections_template {
        bigint id PK
        varchar code UK
        varchar purpose
        bigint unit_type_id FK "nula = general"
    }
    inspections_template_version {
        bigint id PK
        bigint template_id FK
        integer version_number
        varchar status "DRAFT PUBLISHED RETIRED"
    }
    inspections_template_item {
        bigint id PK
        bigint section_id FK
        varchar code
        varchar label
        boolean is_safety_critical "P10"
    }
    inspections_inspection {
        bigint id PK
        bigint vehicle_id FK
        bigint template_version_id FK
        varchar purpose
        varchar status "DRAFT o FINALIZED"
        date period_start "semana, P16"
        integer odometer_km
        boolean has_critical_findings
        uuid client_request_id "UK con performed_by_id"
        bigint last_amendment_id FK
    }
    inspections_inspection_answer {
        bigint id PK
        bigint inspection_id FK
        bigint template_item_id FK
        varchar result "OK OBSERVATION DEFECTIVE NOT_APPLICABLE"
        boolean is_critical
    }
    inspections_amendment {
        bigint id PK
        bigint inspection_id FK
        bigint answer_id FK
        jsonb old_values
        jsonb new_values
        bigint authorized_by_id FK
    }
    inspections_photo {
        bigint id PK
        bigint inspection_id FK "NOT NULL"
        bigint answer_id FK "FK compuesta"
        uuid storage_key UK
    }
    inspections_inspection_hold {
        bigint id PK
        bigint hold_id FK "unica"
        bigint inspection_id FK
        bigint answer_id FK
    }
```

La inspección ya no apunta a la asignación ni al conductor: la asignación guarda sus inspecciones de entrega y recepción (§ 7), y el conductor sale de la asignación o del usuario que la realiza (P15).

## 6. Conductores y licencias

```mermaid
erDiagram
    users_user |o..o| drivers_driver : "cuenta, P19"
    drivers_employment_status ||--o{ drivers_driver : "estado laboral"
    drivers_driver ||--o{ drivers_driver_license : "licencias y renovaciones"
    drivers_driver_license |o..o| drivers_driver_license : "renueva a, mismo conductor"
    drivers_driver_license ||--|{ drivers_driver_license_category : "habilita"
    drivers_license_category ||--o{ drivers_driver_license_category : "categoria"
    drivers_driver ||--o{ drivers_license_points_record : "saldos de puntos"
    drivers_driver_license |o..o{ drivers_license_points_record : "de la licencia, mismo conductor"
    drivers_driver_license ||--o{ drivers_driver_license_attachment : "escaneo"
    drivers_license_points_record ||--o{ drivers_license_points_record_attachment : "captura ANT"
    alerts_alert ||--o| drivers_alert_link : "LICENSE_EXPIRING LICENSE_POINTS_LOW"
    drivers_driver ||--o{ drivers_alert_link : "conductor"
    drivers_driver_license |o..o{ drivers_alert_link : "licencia"
    drivers_license_points_record |o..o{ drivers_alert_link : "saldo"

    drivers_driver {
        bigint id PK
        bigint user_id FK "unica, nula"
        varchar identification_type
        varchar identification_number "unica por tipo"
        varchar first_names
        varchar last_names
        date hire_date
    }
    drivers_driver_license {
        bigint id PK
        bigint driver_id FK
        varchar license_number
        date issued_on
        date expires_on
        bigint renewal_of_id FK "unica, FK compuesta"
        timestamptz superseded_at "nula si actual"
    }
    drivers_driver_license_category {
        bigint id PK
        bigint license_id FK
        bigint category_id FK
    }
    drivers_license_category {
        bigint id PK
        varchar code UK "C E G, precarga"
    }
    drivers_license_points_record {
        bigint id PK
        bigint driver_id FK
        bigint license_id FK "nula, FK compuesta"
        date observed_on
        smallint points_balance
        varchar source
    }
    drivers_alert_link {
        bigint id PK
        bigint alert_id FK "unica"
        bigint driver_id FK
        bigint license_id FK
        bigint points_record_id FK
    }
```

`drivers` no apunta a `vehicles`: la correspondencia tipo de unidad y peso → categorías vive en `assignments` (§ 7). Saldo vigente de puntos = último registro no anulado del conductor.

## 7. Asignaciones, correspondencia de categorías y novedades

```mermaid
erDiagram
    vehicles_vehicle ||--o{ assignments_assignment : "asignado en"
    drivers_driver ||--o{ assignments_assignment : "conduce en"
    users_user |o..o{ assignments_assignment : "autoriza"
    vehicles_odometer_reading |o..o| assignments_assignment : "km de salida y llegada"
    vehicles_vehicle_status_change |o..o| assignments_assignment : "salida y devolucion"
    inspections_inspection |o..o| assignments_assignment : "entrega y recepcion, FK compuesta"
    vehicles_unit_type ||--o{ assignments_license_category_rule : "tipo de unidad"
    drivers_license_category ||--o{ assignments_license_category_rule : "permitida para"
    vehicles_vehicle ||--o{ incidents_incident : "novedades"
    incidents_incident_category ||--o{ incidents_incident : "categoria"
    vehicles_vehicle_hold |o..o| incidents_incident : "retencion originada"
    incidents_incident ||--o{ incidents_attachment : "fotos"

    assignments_assignment {
        bigint id PK
        bigint vehicle_id FK
        bigint driver_id FK
        varchar status "P20"
        timestamptz departed_at
        timestamptz returned_at
        tstzrange usage_period "exclusiones"
        bigint start_odometer_reading_id FK "unica"
        bigint end_odometer_reading_id FK "unica"
        bigint departure_status_change_id FK "unica"
        bigint return_status_change_id FK "unica"
        bigint delivery_inspection_id FK "unica"
        bigint return_inspection_id FK "unica"
        timestamptz voided_at
    }
    assignments_license_category_rule {
        bigint id PK
        bigint unit_type_id FK
        bigint license_category_id FK
        numeric gross_weight_over_kg "exclusivo"
        numeric gross_weight_up_to_kg "inclusivo"
        numrange weight_range "exclusion GiST"
    }
    incidents_incident {
        bigint id PK
        bigint vehicle_id FK
        bigint category_id FK
        smallint severity
        varchar status "P21"
        bigint vehicle_hold_id FK "unica"
        timestamptz occurred_at
    }
```

Categorías permitidas para una unidad = reglas activas de su tipo cuyo `weight_range` contiene su PBV. `incidents_incident` ya no apunta a la asignación, la inspección, el mantenimiento ni al conductor (ver [`tables/07-assignments.md`](tables/07-assignments.md)).

## 8. Alertas y notificaciones

```mermaid
erDiagram
    alerts_alert_rule ||--o{ alerts_alert_rule_threshold : "niveles"
    alerts_alert_rule ||--o{ alerts_alert : "tipo"
    alerts_alert_rule_threshold |o..o{ alerts_alert : "nivel alcanzado"
    alerts_alert ||--o{ notifications_notification : "avisos"
    users_user ||--o{ notifications_notification : "destinatario"
    alerts_alert_rule ||--o{ notifications_alert_rule_recipient : "destinatarios, Fase 7"
    auth_group |o..o{ notifications_alert_rule_recipient : "rol"
    users_user |o..o{ notifications_alert_rule_recipient : "usuario"
    alerts_alert ||--o| vehicles_alert_link : "vinculo"
    alerts_alert ||--o| maintenance_alert_link : "vinculo"
    alerts_alert ||--o| tires_alert_link : "vinculo"
    alerts_alert ||--o| inspections_alert_link : "vinculo"
    alerts_alert ||--o| drivers_alert_link : "vinculo"
    alerts_alert ||--o| documents_alert_link : "vinculo"
    alerts_alert_rule_threshold ||--o| documents_document_type_alert_threshold : "propio de un tipo"

    alerts_alert_rule {
        bigint id PK
        varchar code UK "solo formato"
        boolean is_enabled
        smallint default_priority
    }
    alerts_alert_rule_threshold {
        bigint id PK
        bigint rule_id FK
        varchar stage_code
        numeric offset_value "sin defecto"
        varchar offset_unit "KM DAYS MONTHS PERCENT POINTS"
        smallint priority
    }
    alerts_alert {
        bigint id PK
        bigint rule_id FK
        varchar dedup_key UK
        varchar subject_type "VEHICLE DRIVER COMPANY"
        smallint priority "1 a 5"
        varchar status "P23"
        timestamptz generated_at
        bigint responsible_user_id FK
        timestamptz resolved_at
    }
    notifications_notification {
        bigint id PK
        bigint alert_id FK
        bigint recipient_id FK
        varchar channel "IN_APP EMAIL WHATSAPP"
        varchar delivery_status
        timestamptz read_at
    }
```

En este diagrama las flechas hacia los vínculos se leen al revés que las dependencias: es cada `<app>_alert_link` (módulo superior) el que tiene la FK `alert_id` hacia `alerts_alert` (módulo inferior), con `UNIQUE (alert_id)`. `alerts_alert` no conoce ningún dominio.

## 9. Usuarios, roles y permisos

```mermaid
erDiagram
    users_user ||--o{ users_user_groups : "pertenece"
    auth_group ||--o{ users_user_groups : "miembros"
    auth_group ||--o{ auth_group_permissions : "concede"
    auth_permission ||--o{ auth_group_permissions : "concedido en"
    users_user ||--o{ users_user_user_permissions : "sin uso previsto"
    auth_permission ||--o{ users_user_user_permissions : "directo"

    users_user {
        bigint id PK
        varchar username UK
        varchar email
        boolean is_active
    }
    auth_group {
        integer id PK
        varchar name UK "rol"
    }
    auth_permission {
        integer id PK
        integer content_type_id FK
        varchar codename
    }
    users_user_groups {
        bigint id PK
        bigint user_id FK
        integer group_id FK
    }
```

## 10. Auditoría

```mermaid
erDiagram
    users_user |o..o{ audit_log : "actor, por AUTH_USER_MODEL"

    audit_log {
        bigint id PK
        timestamptz occurred_at
        bigint actor_id FK "nula si y solo si system:"
        varchar actor_username "NOT NULL, system:tarea si no hay usuario"
        varchar action
        varchar entity_table "registro afectado"
        bigint entity_id "registro afectado"
        jsonb old_values
        jsonb new_values
        inet ip_address
        uuid request_id
    }
```

`audit_log` no tiene FK hacia el registro afectado (`entity_table`, `entity_id`): debe poder apuntar a cualquier tabla y sobrevivir a cualquier cambio del esquema. Es la única referencia polimórfica del modelo, y es deliberada.

## 11. Documentos y sus adjuntos

```mermaid
erDiagram
    vehicles_vehicle ||--o{ documents_vehicle_document : "documentos de unidad"
    documents_document_type ||--o{ documents_vehicle_document : "tipo UNIT, FK compuesta"
    documents_document_type ||--o{ documents_company_document : "tipo COMPANY, FK compuesta"
    documents_document_type ||--o{ documents_document_type_unit_type : "aplica a"
    vehicles_unit_type ||--o{ documents_document_type_unit_type : "tipo de unidad"
    vehicles_vehicle ||--o{ documents_vehicle_document_requirement : "excepcion"
    documents_document_type ||--o{ documents_vehicle_document_requirement : "tipo"
    documents_vehicle_document |o..o| documents_vehicle_document : "renueva a"
    documents_company_document |o..o| documents_company_document : "renueva a"
    documents_vehicle_document ||--o{ documents_vehicle_document_attachment : "escaneo"
    documents_company_document ||--o{ documents_company_document_attachment : "escaneo"
    documents_document_type ||--o{ documents_document_type_alert_threshold : "antelacion"
    alerts_alert_rule_threshold ||--o| documents_document_type_alert_threshold : "umbral"
    alerts_alert ||--o| documents_alert_link : "DOCUMENT_PENDING"
    documents_document_type ||--o{ documents_alert_link : "tipo"
    vehicles_vehicle |o..o{ documents_alert_link : "unidad"
    documents_vehicle_document |o..o{ documents_alert_link : "documento de unidad"
    documents_company_document |o..o{ documents_alert_link : "documento de empresa"

    documents_document_type {
        bigint id PK
        varchar code UK
        varchar level "COMPANY o UNIT"
        boolean has_expiry
        boolean requires_attachment
        boolean is_mandatory
    }
    documents_company_document {
        bigint id PK
        bigint document_type_id FK
        varchar document_level "constante COMPANY"
        date valid_from
        date valid_until
        bigint renewal_of_id FK
        timestamptz superseded_at "nula si actual"
    }
    documents_vehicle_document {
        bigint id PK
        bigint vehicle_id FK
        bigint document_type_id FK
        varchar document_level "constante UNIT"
        date valid_from
        date valid_until
        bigint renewal_of_id FK
        timestamptz superseded_at "nula si actual"
    }
    documents_vehicle_document_requirement {
        bigint id PK
        bigint vehicle_id FK
        bigint document_type_id FK
        boolean is_required
        text reason
    }
    documents_alert_link {
        bigint id PK
        bigint alert_id FK "unica"
        bigint document_type_id FK
        bigint vehicle_id FK "nula = empresa"
        bigint vehicle_document_id FK
        bigint company_document_id FK
    }
```

Ningún documento participa en la validación de asignaciones: vencido o ausente, solo genera la alerta `DOCUMENT_PENDING`. Los adjuntos de los documentos son dos tablas con FK `NOT NULL` (sin arco); los de los demás dominios viven en su propio módulo (§ 3, § 5, § 6, § 7).

## 12. Catálogos y configuración

```mermaid
erDiagram
    vehicles_fuel_type |o..o{ vehicles_vehicle : "usa"
    vehicles_unit_type ||--o{ vehicles_vehicle : "tipo"
    vehicles_axle_configuration ||--o{ vehicles_vehicle : "configuracion"
    maintenance_type ||--o{ maintenance_plan_item : "planificado"
    maintenance_type ||--o{ maintenance_record_item : "ejecutado"
    maintenance_provider |o..o{ maintenance_record : "taller"
    tires_tire_brand ||--o{ tires_tire : "marca"
    tires_retirement_reason |o..o{ tires_tire_event : "motivo"
    drivers_license_category ||--o{ drivers_driver_license_category : "categoria"
    drivers_license_category ||--o{ assignments_license_category_rule : "por tipo y peso"
    drivers_employment_status ||--o{ drivers_driver : "estado"
    documents_document_type ||--o{ documents_vehicle_document : "tipo"
    documents_document_type ||--o{ documents_company_document : "tipo"
    incidents_incident_category ||--o{ incidents_incident : "categoria"

    core_setting {
        varchar key PK
        jsonb value
        text description
    }
```

Cada catálogo tiene el prefijo de su app (no hay app `catalogs`); el bloque común es un modelo abstracto de `core`. `core_setting` no tiene FK: la autoría de sus cambios la da `audit_log`. Precarga y ubicación: [`tables/11-catalogs.md`](tables/11-catalogs.md).

## 13. Enganche y kilometraje de unidades remolcadas

```mermaid
erDiagram
    vehicles_vehicle ||--o{ vehicles_coupling : "cabezal, FK compuesta"
    vehicles_vehicle ||--o{ vehicles_coupling : "remolcada, FK compuesta"
    vehicles_unit_type_coupling_rule ||--o{ vehicles_coupling : "par de tipos admitido"
    vehicles_odometer_reading |o..o| vehicles_coupling : "km al enganchar"
    vehicles_odometer_reading |o..o| vehicles_coupling : "km al desenganchar"
    vehicles_axle_configuration |o..o{ vehicles_coupling : "conjunto formado"

    vehicles_coupling {
        bigint id PK
        bigint towing_vehicle_id FK
        bigint towing_unit_type_id FK
        bigint towed_vehicle_id FK
        bigint towed_unit_type_id FK
        smallint hitch_position "P55, sin CHECK = 1"
        timestamptz coupled_at
        timestamptz uncoupled_at "nula si enganchada"
        integer towing_km_at_coupling
        integer towing_km_at_uncoupling
        tstzrange coupling_period "exclusiones"
        timestamptz voided_at
    }
```

- Una unidad remolcada tiene muchos enganches en el tiempo, pero **como mucho uno a la vez** (exclusión GiST sobre `towed_vehicle_id` y `coupling_period`).
- Un cabezal tiene **como mucho una unidad por posición a la vez**. Cuántas posiciones admite es P55: el esquema no lo limita.
- Las FK compuestas garantizan que el cabezal es de un tipo motorizado autorizado a remolcar el tipo de la remolcada.
- El kilometraje de cualquier unidad, propio o derivado de los enganches, no se almacena ni es una vista: lo calcula el selector único `with_unit_km(at=None)` de `vehicles`. Fórmula y justificación: [`tables/12-coupling.md`](tables/12-coupling.md).

---

## Relaciones y cardinalidades

| Relación | Cardinalidad | Explicación | `ON DELETE` |
|---|---|---|---|
| Marca → modelo | 1 : N | Un modelo pertenece a una marca | `RESTRICT` |
| Modelo → vehículo | 1 : N | Todo vehículo tiene modelo (y por él, marca) | `RESTRICT` |
| Tipo de unidad → unidad | 1 : N | FK compuesta `(unit_type_id, is_motorized)`; el tipo no cambia de motorizado a remolcado con unidades | `RESTRICT` (también `ON UPDATE`) |
| Configuración MTOP → unidad | 1 : N | Toda unidad tiene configuración (DB-14 ↔ P35) | `RESTRICT` |
| Tipo motorizado ↔ tipo remolcado | N : M | Por `vehicles_unit_type_coupling_rule`; solo pares motorizado → remolcado | `RESTRICT` |
| Cabezal → enganche | 1 : N | Como mucho una unidad por posición a la vez (exclusión); número de posiciones: P55 | `RESTRICT` |
| Remolcada → enganche | 1 : N | **Como mucho un enganche abierto, sin solapes en el historial** (exclusión) | `RESTRICT` |
| Regla de tipos → enganche | 1 : N | FK compuesta: el par de tipos del enganche está admitido | `RESTRICT` |
| Lectura ↔ enganche | 0..1 : 0..1 | Lectura del cabezal al enganchar y al desenganchar (FK únicas en el enganche) | `RESTRICT` |
| Vehículo → lectura de kilometraje | 1 : N | Historial completo; al menos una (la inicial), salvo unidades `DERIVED` | `RESTRICT` |
| Vehículo → cambio de estado | 1 : N | Una fila por transición | `RESTRICT` |
| Vehículo → retención | 1 : N | Varias a la vez por motivos distintos; abiertas = `released_at IS NULL` | `RESTRICT` |
| Retención ↔ inspección / novedad que la origina | 0..1 : 0..1 | La FK la guarda el origen (`inspections_inspection_hold.hold_id` y `incidents_incident.vehicle_hold_id`, únicas) | `RESTRICT` |
| Cambio de estado ↔ asignación / mantenimiento que lo provoca | 0..1 : 0..1 | La FK la guarda el origen (columnas únicas en la asignación y en el mantenimiento) | `RESTRICT` |
| Vehículo / modelo → plan | 0..1 : N, arco exclusivo interno | Un plan es de un vehículo **o** de un modelo (ambos de `vehicles`); uno activo por ámbito (**SUPUESTO P8**) | `RESTRICT` |
| Plan → tarea de plan | 1 : 1..N | Un tipo de mantenimiento una vez por plan | `RESTRICT` |
| Vehículo → registro de mantenimiento | 1 : N | | `RESTRICT` |
| Registro → tarea realizada | 1 : 1..N | Cada tarea es de un tipo; opcionalmente cumple una tarea de plan del mismo tipo (FK compuesta) | `RESTRICT` |
| Tarea de plan → tarea realizada | 0..1 : N | Historial de ejecuciones de la tarea; la última da el siguiente vencimiento | `RESTRICT` |
| Registro → repuesto | 1 : N | | `RESTRICT` |
| Registro → garantía | 1 : 0..N | Mano de obra, repuestos | `RESTRICT` |
| Lectura ↔ registro / inspección / asignación | 0..1 : 0..1 | Cada lectura proviene como mucho de un registro de origen (FK única en el origen) | `RESTRICT` |
| Esquema de posiciones → posición | 1 : 1..N | | `RESTRICT` |
| Unidad → esquema de llantas | 1 : 0..1 | Por `tires_vehicle_tire_layout`; varias unidades comparten esquema (**SUPUESTO P13**) | `RESTRICT` |
| Llanta → montaje | 1 : N | Historial; **como mucho uno abierto a la vez** (exclusión) | `RESTRICT` |
| Vehículo + posición → montaje | 1 : N | **Como mucho uno abierto por posición a la vez** (exclusión) | `RESTRICT` |
| Llanta → evento | 1 : N | Cada montaje se abre y se cierra en un evento como mucho (FK únicas) | `RESTRICT` |
| Plantilla → versión | 1 : 1..N | Como mucho una publicada | `RESTRICT` |
| Versión → sección → elemento | 1 : 1..N : 1..N | Composición; borrable solo en borrador | `CASCADE` (solo borradores) |
| Versión → inspección | 1 : N | La inspección conserva la versión exacta | `RESTRICT` |
| Inspección → respuesta | 1 : 1..N | Una respuesta por elemento de la versión | `RESTRICT` |
| Inspección → enmienda | 1 : N | Solo para finalizadas; solo inserción | `RESTRICT` |
| Inspección → foto | 1 : N | FK `NOT NULL`; la foto de un elemento es de la misma inspección (FK compuesta) | `RESTRICT` |
| Asignación → inspección | 0..1 : 0..1, dos veces | Una de entrega y una de recepción como máximo, de la misma unidad y del propósito correcto (FK compuestas en la asignación) | `RESTRICT` |
| Usuario ↔ conductor | 0..1 : 0..1 | Un conductor puede tener cuenta (**SUPUESTO P19**) | `RESTRICT` |
| Conductor → licencia | 1 : N | Renovaciones como historial; una actual (**SUPUESTO P19**) | `RESTRICT` |
| Licencia ↔ categoría | N : M | Por `drivers_driver_license_category` | `RESTRICT` |
| Licencia → licencia que la renueva | 0..1 : 0..1 | Cadena de renovaciones (`renewal_of_id` única), del mismo conductor (FK compuesta) | `RESTRICT` |
| Tipo de unidad ↔ categoría | N : M, por tramo de peso | Por `assignments_license_category_rule`; sin tramos solapados para el mismo par (exclusión) | `RESTRICT` |
| Conductor → saldo de puntos | 1 : N | Uno por día no anulado; el último es el vigente; la licencia, del mismo conductor | `RESTRICT` |
| Vehículo → asignación | 1 : N | **Sin solapamiento de uso** (exclusión) | `RESTRICT` |
| Conductor → asignación | 1 : N | **Sin solapamiento de uso** (exclusión, **SUPUESTO P20**) | `RESTRICT` |
| Vehículo → novedad | 1 : N | Provisional (P21) | `RESTRICT` |
| Vehículo → documento legal | 1 : N | Uno actual por tipo; renovaciones encadenadas | `RESTRICT` |
| Tipo de documento → documento de empresa | 1 : N | Solo tipos `COMPANY` (FK compuesta); uno actual por tipo | `RESTRICT` |
| Tipo de documento ↔ tipo de unidad | N : M | Por `documents_document_type_unit_type`; solo tipos `UNIT` | `RESTRICT` |
| Vehículo + tipo de documento → excepción | 0..1 | Exigencia por unidad (certificado MTOP) | `RESTRICT` |
| Dueño → adjunto | 1 : N | Una tabla de adjuntos por dueño, con FK `NOT NULL`, en el módulo del dueño | `RESTRICT` |
| Regla → umbral | 1 : N | | `RESTRICT` |
| Umbral ↔ tipo de documento | 0..1 : 0..1 | Un umbral es general o de un solo tipo (`documents_document_type_alert_threshold`) | `RESTRICT` |
| Regla → alerta | 1 : N | Una alerta por evento (`dedup_key` única) | `RESTRICT` |
| Alerta ↔ vínculo de dominio | 1 : 0..1 por tabla, exactamente uno en total | `UNIQUE (alert_id)` en cada `<app>_alert_link`; "exactamente uno" lo asegura el servicio | `RESTRICT` |
| Alerta → notificación | 1 : N | Una por destinatario y canal | `RESTRICT` |
| Usuario ↔ rol | N : M | Por `users_user_groups` (**SUPUESTO P24**: varios roles) | `CASCADE` (fila de unión) |
| Rol ↔ permiso | N : M | Por `auth_group_permissions` | `CASCADE` (fila de unión) |
| Usuario → registro de auditoría | 0..1 : N | Nulo si actúa el sistema | `RESTRICT` |
| Registro auditado → auditoría | 1 : N, polimórfica | Por `(entity_table, entity_id)`, sin FK | no aplica |

**Política de `ON DELETE`**: `RESTRICT` (Django `PROTECT`) en todas las FK salvo las filas de unión N:M de Django y las composiciones de plantilla en borrador. Motivo: casi todo es historial que no se borra físicamente; una FK en cascada convertiría un borrado accidental en la pérdida de un historial completo. Django crea las FK simples sin acción en la base (`NO ACTION`, diferibles) y emula `on_delete` en Python; las FK compuestas de `RunSQL` se crean `ON DELETE RESTRICT ON UPDATE RESTRICT` y no diferibles ([`README.md`](README.md) § 9.2). El comportamiento exigido es el de esta tabla, sea cual sea el mecanismo.
