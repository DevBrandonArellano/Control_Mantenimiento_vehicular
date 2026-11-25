# Modelo entidad-relación

> Propuesta v1 (TASK-004, 2026-11-16), ampliada el 2026-11-24 con la flota mixta, el enganche, las licencias ANT y los documentos de empresa y de unidad (`CHANGE:flota-quito-remolques`). "Vehículo" en los nombres = cualquier unidad, motorizada o remolcada ([`README.md`](README.md) § 14). Columnas completas, tipos y restricciones: [`tables/`](tables/). Los diagramas por dominio muestran solo claves y atributos que explican las relaciones. Las entidades de otro dominio aparecen sin atributos.
> Notación Mermaid: `||` exactamente uno · `|o` cero o uno · `o{` cero o muchos · `|{` uno o muchos. Línea continua: relación identificadora o FK obligatoria; línea discontinua (`..`): FK opcional (columna nula).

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

    inspections_template_version ||--o{ inspections_inspection : "se usa en"
    vehicles_vehicle ||--o{ inspections_inspection : "inspecciones"
    inspections_inspection ||--|{ inspections_inspection_answer : "respuestas"

    drivers_driver ||--o{ drivers_driver_license : "licencias"
    drivers_driver ||--o{ drivers_license_points_record : "puntos"
    vehicles_unit_type ||--o{ drivers_license_category_rule : "categorias por peso"
    drivers_license_category ||--o{ drivers_license_category_rule : "permitida"
    vehicles_vehicle ||--o{ assignments_assignment : "usos"
    drivers_driver ||--o{ assignments_assignment : "conduce"
    vehicles_vehicle ||--o{ incidents_incident : "novedades"

    vehicles_vehicle ||--o{ documents_vehicle_document : "documentos de unidad"
    documents_document_type ||--o{ documents_vehicle_document : "tipo"
    documents_document_type ||--o{ documents_company_document : "tipo"
    documents_attachment }o..|| users_user : "subido por"

    notifications_alert_rule ||--o{ notifications_alert : "tipo"
    vehicles_vehicle |o..o{ notifications_alert : "sobre"
    drivers_driver |o..o{ notifications_alert : "sobre"
    notifications_alert ||--o{ notifications_notification : "avisos"

    users_user |o..o{ audit_log : "actor"
```

Lectura del diagrama general:
- La **unidad** (`vehicles_vehicle`) es el centro: kilometraje, mantenimientos, llantas montadas, inspecciones, asignaciones, documentos, novedades, retenciones y alertas cuelgan de ella, sea motorizada o remolcada. Su **tipo** decide si tiene odómetro o recibe el kilometraje de los enganches.
- El **enganche** relaciona dos unidades (cabezal y remolcada) durante un periodo; de él sale el kilometraje de las remolcadas sin hubodómetro (§ 13).
- Los **documentos** son de la empresa o de una unidad; su tipo es un catálogo con nivel.
- El **conductor** es una persona con licencias; puede tener o no cuenta de usuario (P19).
- La **auditoría** y los **adjuntos** son transversales: la auditoría referencia cualquier tabla por nombre e identificador; el adjunto tiene un arco exclusivo de FK hacia sus posibles dueños (§ 11).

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
    tires_tire_position_layout |o..o{ vehicles_vehicle : "esquema de llantas"
    vehicles_vehicle ||--o{ vehicles_odometer_reading : "historial de km"
    vehicles_vehicle ||--o{ vehicles_vehicle_status_change : "historial de estados"
    vehicles_vehicle ||--o{ vehicles_vehicle_hold : "retenciones"
    users_user ||--o{ vehicles_odometer_reading : "registra"
    users_user |o..o{ vehicles_odometer_reading : "autoriza correccion"
    inspections_inspection |o..o{ vehicles_vehicle_hold : "origina"
    incidents_incident |o..o{ vehicles_vehicle_hold : "origina"
    assignments_assignment |o..o{ vehicles_vehicle_status_change : "provoca"
    maintenance_record |o..o{ vehicles_vehicle_status_change : "provoca"
    vehicles_vehicle_hold |o..o{ vehicles_vehicle_status_change : "provoca"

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
        bigint tire_layout_id FK "nula, P13"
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
    }
    vehicles_vehicle_hold {
        bigint id PK
        bigint vehicle_id FK
        varchar origin
        timestamptz placed_at
        timestamptz released_at "nula si abierta"
        bigint released_by_id FK
    }
```

`required_license_category_id` ya no está en la unidad: la categoría permitida se deduce de su tipo y su PBV (§ 6).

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
    maintenance_plan_item |o..o{ maintenance_record_item : "cumple"
    maintenance_record ||--o{ maintenance_part_line : "repuestos"
    maintenance_record ||--o{ maintenance_warranty : "garantias"
    vehicles_odometer_reading |o..o| maintenance_record : "genera"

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
        numeric labor_cost
        numeric parts_cost
        numeric tax_amount "P12"
        numeric total_cost "generada"
        timestamptz voided_at
    }
    maintenance_record_item {
        bigint id PK
        bigint record_id FK
        bigint maintenance_type_id FK
        bigint plan_item_id FK
    }
    maintenance_part_line {
        bigint id PK
        bigint record_id FK
        varchar description
        numeric quantity
        numeric unit_cost
    }
    maintenance_warranty {
        bigint id PK
        bigint record_id FK
        date start_date
        date end_date
        integer km_limit "P12"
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
    tires_tire ||--o{ tires_tire_mount : "montajes"
    vehicles_vehicle ||--o{ tires_tire_mount : "lleva"
    tires_tire_position ||--o{ tires_tire_mount : "ocupada por"
    tires_tire ||--o{ tires_tire_event : "historial"
    tires_tire_mount |o..o| tires_tire_event : "abierto por"
    tires_tire_mount |o..o| tires_tire_event : "cerrado por"
    maintenance_provider |o..o{ tires_tire_event : "repara"

    tires_tire {
        bigint id PK
        bigint brand_id FK
        varchar serial_number "unica por marca"
        varchar size
        integer estimated_life_km "sin defecto"
        varchar lifecycle_status
        timestamptz retired_at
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
        timestamptz occurred_at
    }
```

## 5. Inspecciones y plantillas

```mermaid
erDiagram
    vehicles_unit_type |o..o{ inspections_template : "plantilla del tipo"
    inspections_template ||--|{ inspections_template_version : "versiones"
    inspections_template_version ||--|{ inspections_template_section : "secciones"
    inspections_template_section ||--|{ inspections_template_item : "elementos"
    inspections_template_version ||--o{ inspections_inspection : "plantilla usada"
    vehicles_vehicle ||--o{ inspections_inspection : "inspeccionado"
    drivers_driver |o..o{ inspections_inspection : "responsable"
    users_user ||--o{ inspections_inspection : "realiza"
    assignments_assignment |o..o{ inspections_inspection : "entrega o recepcion"
    inspections_inspection ||--|{ inspections_inspection_answer : "respuestas"
    inspections_template_item ||--o{ inspections_inspection_answer : "responde a"
    inspections_inspection ||--o{ inspections_amendment : "enmiendas"
    inspections_inspection_answer |o..o{ inspections_amendment : "enmienda"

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
```

## 6. Conductores y licencias

```mermaid
erDiagram
    users_user |o..o| drivers_driver : "cuenta, P19"
    drivers_employment_status ||--o{ drivers_driver : "estado laboral"
    drivers_driver ||--o{ drivers_driver_license : "licencias y renovaciones"
    drivers_driver_license |o..o| drivers_driver_license : "renueva a"
    drivers_driver_license ||--|{ drivers_driver_license_category : "habilita"
    drivers_license_category ||--o{ drivers_driver_license_category : "categoria"
    drivers_license_category ||--o{ drivers_license_category_rule : "permitida para"
    vehicles_unit_type ||--o{ drivers_license_category_rule : "tipo de unidad"
    drivers_driver ||--o{ drivers_license_points_record : "saldos de puntos"
    drivers_driver_license |o..o{ drivers_license_points_record : "de la licencia"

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
        bigint renewal_of_id FK "unica"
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
    drivers_license_category_rule {
        bigint id PK
        bigint unit_type_id FK
        bigint license_category_id FK
        numeric gross_weight_over_kg "exclusivo"
        numeric gross_weight_up_to_kg "inclusivo"
        numrange weight_range "exclusion GiST"
    }
    drivers_license_points_record {
        bigint id PK
        bigint driver_id FK
        bigint license_id FK "nula"
        date observed_on
        smallint points_balance
        varchar source
    }
```

Categorías permitidas para una unidad = reglas activas de su tipo cuyo `weight_range` contiene su PBV. Saldo vigente de puntos = último registro no anulado del conductor.

## 7. Asignaciones y novedades

```mermaid
erDiagram
    vehicles_vehicle ||--o{ assignments_assignment : "asignado en"
    drivers_driver ||--o{ assignments_assignment : "conduce en"
    users_user |o..o{ assignments_assignment : "autoriza"
    vehicles_odometer_reading |o..o| assignments_assignment : "km de salida"
    vehicles_odometer_reading |o..o| assignments_assignment : "km de llegada"
    vehicles_vehicle ||--o{ incidents_incident : "novedades"
    incidents_incident_category ||--o{ incidents_incident : "categoria"
    assignments_assignment |o..o{ incidents_incident : "reportada en"
    inspections_inspection |o..o{ incidents_incident : "derivada de"
    maintenance_record |o..o{ incidents_incident : "atendida por"

    assignments_assignment {
        bigint id PK
        bigint vehicle_id FK
        bigint driver_id FK
        varchar status "P20"
        timestamptz departed_at
        timestamptz returned_at
        tstzrange usage_period "exclusiones"
        integer start_odometer_km
        integer end_odometer_km
        numeric start_fuel_level_percent "P21"
        bigint authorized_by_id FK
        timestamptz voided_at
    }
    incidents_incident {
        bigint id PK
        bigint vehicle_id FK
        bigint category_id FK
        smallint severity
        varchar status "P21"
        timestamptz occurred_at
    }
```

## 8. Alertas y notificaciones

```mermaid
erDiagram
    notifications_alert_rule ||--o{ notifications_alert_rule_threshold : "niveles"
    notifications_alert_rule ||--o{ notifications_alert : "tipo"
    notifications_alert_rule_threshold |o..o{ notifications_alert : "nivel alcanzado"
    notifications_alert ||--o{ notifications_notification : "avisos"
    users_user ||--o{ notifications_notification : "destinatario"
    notifications_alert_rule ||--o{ notifications_alert_rule_recipient : "destinatarios, Fase 7"
    auth_group |o..o{ notifications_alert_rule_recipient : "rol"
    users_user |o..o{ notifications_alert_rule_recipient : "usuario"
    vehicles_vehicle |o..o{ notifications_alert : "vehiculo"
    drivers_driver |o..o{ notifications_alert : "conductor"
    maintenance_plan_item |o..o{ notifications_alert : "objeto"
    maintenance_warranty |o..o{ notifications_alert : "objeto"
    tires_tire |o..o{ notifications_alert : "objeto"
    drivers_driver_license |o..o{ notifications_alert : "objeto"
    inspections_inspection |o..o{ notifications_alert : "objeto"
    documents_vehicle_document |o..o{ notifications_alert : "objeto"
    documents_company_document |o..o{ notifications_alert : "objeto"
    drivers_license_points_record |o..o{ notifications_alert : "objeto"
    documents_document_type |o..o{ notifications_alert : "tipo de documento"
    documents_document_type |o..o{ notifications_alert_rule_threshold : "antelacion por tipo"
    incidents_incident |o..o{ notifications_alert : "objeto"

    notifications_alert_rule {
        bigint id PK
        varchar code UK
        boolean is_enabled
        smallint default_priority
    }
    notifications_alert_rule_threshold {
        bigint id PK
        bigint rule_id FK
        varchar stage_code
        numeric offset_value "sin defecto"
        varchar offset_unit "KM DAYS MONTHS PERCENT POINTS"
        bigint document_type_id FK "nula"
        smallint priority
    }
    notifications_alert {
        bigint id PK
        bigint rule_id FK
        varchar dedup_key UK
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
    users_user |o..o{ audit_log : "actor"

    audit_log {
        bigint id PK
        timestamptz occurred_at
        bigint actor_id FK "nula si sistema"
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

## 11. Documentos y adjuntos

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
    documents_company_document |o..o{ documents_attachment : "escaneo"
    drivers_license_points_record |o..o{ documents_attachment : "captura ANT"
    maintenance_record |o..o{ documents_attachment : "factura"
    inspections_inspection |o..o{ documents_attachment : "foto general"
    inspections_inspection_answer |o..o{ documents_attachment : "foto de elemento"
    assignments_assignment |o..o{ documents_attachment : "foto de entrega"
    incidents_incident |o..o{ documents_attachment : "foto de novedad"
    documents_vehicle_document |o..o{ documents_attachment : "escaneo"
    drivers_driver_license |o..o{ documents_attachment : "escaneo"
    users_user ||--o{ documents_attachment : "sube"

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
    documents_document_type_unit_type {
        bigint id PK
        bigint document_type_id FK
        bigint unit_type_id FK
    }
    documents_vehicle_document_requirement {
        bigint id PK
        bigint vehicle_id FK
        bigint document_type_id FK
        boolean is_required
        text reason
    }
    documents_attachment {
        bigint id PK
        uuid storage_key UK
        varchar original_filename
        varchar content_type
        bigint size_bytes
        char sha256
        varchar kind
    }
```

En `documents_attachment` las nueve FK de dueño forman un arco exclusivo: exactamente una está informada (`CHECK num_nonnulls(...) = 1`). Ningún documento participa en la validación de asignaciones: vencido o ausente, solo genera la alerta `DOCUMENT_PENDING`.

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
    drivers_license_category ||--o{ drivers_license_category_rule : "por tipo y peso"
    drivers_employment_status ||--o{ drivers_driver : "estado"
    documents_document_type ||--o{ documents_vehicle_document : "tipo"
    documents_document_type ||--o{ documents_company_document : "tipo"
    incidents_incident_category ||--o{ incidents_incident : "categoria"
    users_user |o..o{ core_setting : "modifica"

    core_setting {
        varchar key PK
        jsonb value
        text description
    }
```

Precarga de los catálogos (tipos de unidad, configuraciones del MTOP, categorías C, E y G, tipos de documento) y de `core_setting` (30 puntos iniciales, vigencia de 5 años): [`tables/11-catalogs.md`](tables/11-catalogs.md).

## 13. Enganche y kilometraje de unidades remolcadas

```mermaid
erDiagram
    vehicles_vehicle ||--o{ vehicles_coupling : "cabezal, FK compuesta"
    vehicles_vehicle ||--o{ vehicles_coupling : "remolcada, FK compuesta"
    vehicles_unit_type_coupling_rule ||--o{ vehicles_coupling : "par de tipos admitido"
    vehicles_odometer_reading |o..o| vehicles_coupling : "km al enganchar"
    vehicles_odometer_reading |o..o| vehicles_coupling : "km al desenganchar"
    vehicles_axle_configuration |o..o{ vehicles_coupling : "conjunto formado"
    vehicles_vehicle ||--|| vehicles_unit_odometer : "km actual, vista"

    vehicles_coupling {
        bigint id PK
        bigint towing_vehicle_id FK
        bigint towing_unit_type_id FK
        bigint towed_vehicle_id FK
        bigint towed_unit_type_id FK
        smallint hitch_position "1, DB-6"
        timestamptz coupled_at
        timestamptz uncoupled_at "nula si enganchada"
        integer towing_km_at_coupling
        integer towing_km_at_uncoupling
        tstzrange coupling_period "exclusiones"
        timestamptz voided_at
    }
    vehicles_unit_odometer {
        bigint vehicle_id
        varchar distance_source
        integer current_km "propio o derivado"
    }
```

- Una unidad remolcada tiene muchos enganches en el tiempo, pero **como mucho uno a la vez** (exclusión GiST sobre `towed_vehicle_id` y `coupling_period`).
- Un cabezal tiene **como mucho una unidad por posición a la vez**; con el supuesto de DB-6 (una sola posición), una unidad a la vez.
- Las FK compuestas garantizan que el cabezal es de un tipo motorizado autorizado a remolcar el tipo de la remolcada.
- `vehicles_unit_odometer` es una vista (sin almacenamiento): kilometraje actual de toda unidad, propio o derivado de los enganches. Fórmula y justificación: [`tables/12-coupling.md`](tables/12-coupling.md).

---

## Relaciones y cardinalidades

| Relación | Cardinalidad | Explicación | `ON DELETE` |
|---|---|---|---|
| Marca → modelo | 1 : N | Un modelo pertenece a una marca | `RESTRICT` |
| Modelo → vehículo | 1 : N | Todo vehículo tiene modelo (y por él, marca) | `RESTRICT` |
| Tipo de unidad → unidad | 1 : N | FK compuesta `(unit_type_id, is_motorized)`; el tipo no cambia de motorizado a remolcado con unidades | `RESTRICT` (también `ON UPDATE`) |
| Configuración MTOP → unidad | 1 : N | Toda unidad tiene configuración (DB-14) | `RESTRICT` |
| Tipo motorizado ↔ tipo remolcado | N : M | Por `vehicles_unit_type_coupling_rule`; solo pares motorizado → remolcado | `RESTRICT` |
| Cabezal → enganche | 1 : N | Como mucho una unidad por posición a la vez (exclusión); una a la vez con DB-6 = A | `RESTRICT` |
| Remolcada → enganche | 1 : N | **Como mucho un enganche abierto, sin solapes en el historial** (exclusión) | `RESTRICT` |
| Regla de tipos → enganche | 1 : N | FK compuesta: el par de tipos del enganche está admitido | `RESTRICT` |
| Lectura ↔ enganche | 0..1 : 0..1 | Lectura del cabezal al enganchar y al desenganchar (FK únicas) | `RESTRICT` |
| Vehículo → lectura de kilometraje | 1 : N | Historial completo; al menos una (la inicial) | `RESTRICT` |
| Vehículo → cambio de estado | 1 : N | Una fila por transición | `RESTRICT` |
| Vehículo → retención | 1 : N | Varias a la vez por motivos distintos; abiertas = `released_at IS NULL` | `RESTRICT` |
| Vehículo / modelo → plan | 0..1 : N, arco exclusivo | Un plan es de un vehículo **o** de un modelo; uno activo por ámbito (**SUPUESTO P8**) | `RESTRICT` |
| Plan → tarea de plan | 1 : 1..N | Un tipo de mantenimiento una vez por plan | `RESTRICT` |
| Vehículo → registro de mantenimiento | 1 : N | | `RESTRICT` |
| Registro → tarea realizada | 1 : 1..N | Cada tarea es de un tipo; opcionalmente cumple una tarea de plan | `RESTRICT` |
| Tarea de plan → tarea realizada | 0..1 : N | Historial de ejecuciones de la tarea; la última da el siguiente vencimiento | `RESTRICT` |
| Registro → repuesto | 1 : N | | `RESTRICT` |
| Registro → garantía | 1 : 0..N | Mano de obra, repuestos | `RESTRICT` |
| Lectura ↔ registro / inspección / asignación | 0..1 : 0..1 | Cada lectura proviene como mucho de un registro de origen (FK única en el origen) | `RESTRICT` |
| Esquema de posiciones → posición | 1 : 1..N | | `RESTRICT` |
| Esquema → vehículo | 0..1 : N | Varios camiones comparten esquema (**SUPUESTO P13**) | `RESTRICT` |
| Llanta → montaje | 1 : N | Historial; **como mucho uno abierto a la vez** (exclusión) | `RESTRICT` |
| Vehículo + posición → montaje | 1 : N | **Como mucho uno abierto por posición a la vez** (exclusión) | `RESTRICT` |
| Llanta → evento | 1 : N | Cada montaje se abre y se cierra en un evento como mucho (FK únicas) | `RESTRICT` |
| Plantilla → versión | 1 : 1..N | Como mucho una publicada | `RESTRICT` |
| Versión → sección → elemento | 1 : 1..N : 1..N | Composición; borrable solo en borrador | `CASCADE` (solo borradores) |
| Versión → inspección | 1 : N | La inspección conserva la versión exacta | `RESTRICT` |
| Inspección → respuesta | 1 : 1..N | Una respuesta por elemento de la versión | `RESTRICT` |
| Inspección → enmienda | 1 : N | Solo para finalizadas; solo inserción | `RESTRICT` |
| Asignación → inspección | 0..1 : 0..2 | Una de entrega y una de recepción como máximo | `RESTRICT` |
| Usuario ↔ conductor | 0..1 : 0..1 | Un conductor puede tener cuenta (**SUPUESTO P19**) | `RESTRICT` |
| Conductor → licencia | 1 : N | Renovaciones como historial; una actual (**SUPUESTO P19**) | `RESTRICT` |
| Licencia ↔ categoría | N : M | Por `drivers_driver_license_category` | `RESTRICT` |
| Licencia → licencia que la renueva | 0..1 : 0..1 | Cadena de renovaciones (`renewal_of_id` única) | `RESTRICT` |
| Tipo de unidad ↔ categoría | N : M, por tramo de peso | Por `drivers_license_category_rule`; sin tramos solapados para el mismo par (exclusión) | `RESTRICT` |
| Conductor → saldo de puntos | 1 : N | Uno por día no anulado; el último es el vigente | `RESTRICT` |
| Vehículo → asignación | 1 : N | **Sin solapamiento de uso** (exclusión) | `RESTRICT` |
| Conductor → asignación | 1 : N | **Sin solapamiento de uso** (exclusión, **SUPUESTO P20**) | `RESTRICT` |
| Vehículo → novedad | 1 : N | Provisional (P21) | `RESTRICT` |
| Vehículo → documento legal | 1 : N | Uno actual por tipo; renovaciones encadenadas | `RESTRICT` |
| Tipo de documento → documento de empresa | 1 : N | Solo tipos `COMPANY` (FK compuesta); uno actual por tipo | `RESTRICT` |
| Tipo de documento ↔ tipo de unidad | N : M | Por `documents_document_type_unit_type`; solo tipos `UNIT` | `RESTRICT` |
| Vehículo + tipo de documento → excepción | 0..1 | Exigencia por unidad (certificado MTOP) | `RESTRICT` |
| Dueño → adjunto | 0..1 : N, arco exclusivo | Exactamente un dueño por adjunto | `RESTRICT` |
| Regla → umbral | 1 : N | | `RESTRICT` |
| Regla → alerta | 1 : N | Una alerta por evento (`dedup_key` única) | `RESTRICT` |
| Vehículo / conductor → alerta | 0..1 : N | Al menos uno de los dos, salvo alertas de documentación de la empresa (identificadas por el tipo de documento) | `RESTRICT` |
| Alerta → notificación | 1 : N | Una por destinatario y canal | `RESTRICT` |
| Usuario ↔ rol | N : M | Por `users_user_groups` (**SUPUESTO P24**: varios roles) | `CASCADE` (fila de unión) |
| Rol ↔ permiso | N : M | Por `auth_group_permissions` | `CASCADE` (fila de unión) |
| Usuario → registro de auditoría | 0..1 : N | Nulo si actúa el sistema | `RESTRICT` |
| Registro auditado → auditoría | 1 : N, polimórfica | Por `(entity_table, entity_id)`, sin FK | no aplica |

**Política de `ON DELETE`**: `RESTRICT` (Django `PROTECT`) en todas las FK salvo las filas de unión N:M de Django y las composiciones de plantilla en borrador. Motivo: casi todo es historial que no se borra físicamente; una FK en cascada convertiría un borrado accidental en la pérdida de un historial completo. Django crea las FK sin acción en la base (`NO ACTION`, diferibles) y emula `on_delete` en Python; desde Django 6.0 existen opciones de borrado a nivel de base de datos. La versión la fija `ADR-001`; el comportamiento exigido es el de esta tabla, sea cual sea el mecanismo.
