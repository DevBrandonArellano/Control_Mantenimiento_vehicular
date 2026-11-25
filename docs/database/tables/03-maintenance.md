# Dominio 3 — Mantenimiento, planes y garantías

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 3. Catálogos `maintenance_type` y `maintenance_provider`: [`11-catalogs.md`](11-catalogs.md).
> Sección 4 de la especificación (módulo prioritario). Fase 4 (MILESTONE-04). **App `maintenance`**: depende de `vehicles` y de los niveles inferiores (`alerts`, `users`, `audit`, `core`); no tiene FK hacia `tires`, `inspections`, `documents`, `incidents`, `drivers` ni `assignments`.

## Decisión: registro con varias tareas
Un registro de mantenimiento (`maintenance_record`) es una intervención en un vehículo, con su taller, costos, factura y garantía. Puede incluir varias tareas (`maintenance_record_item`), cada una de un tipo de mantenimiento. Motivo: los planes son por tipo (aceite, filtros, frenos) y una misma visita al taller suele cubrir varios; con una tarea por registro habría que partir la factura y los costos. Si el usuario prefiere un tipo por registro, basta con limitar a una tarea por registro (`UNIQUE (record_id)`), sin cambiar el modelo. **SUPUESTO (pendiente de confirmar, P11)**.

## `maintenance_plan`
Plan preventivo configurable "por vehículo o modelo" (sección 4). Aplica igual a las unidades remolcadas, que tienen plan propio (`docs/PROJECT.md`): un semirremolque es un `vehicles_vehicle` con su modelo, así que admite plan por unidad o por modelo sin cambios de esquema. Sus tareas específicas (p. ej. quinta rueda o perno rey) son filas del catálogo `maintenance_type`.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `name` | `varchar(120)` | NO | | |
| `vehicle_id` | `bigint` | SÍ | | FK `vehicles_vehicle` `RESTRICT`. Plan propio de un vehículo |
| `vehicle_model_id` | `bigint` | SÍ | | FK `vehicles_vehicle_model` `RESTRICT`. Plan de un modelo |
| `is_active` | `boolean` | NO | `true` | Un plan con historial no se borra: se desactiva |
| `notes` | `text` | SÍ | | |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `maintenance_plan_scope_chk`: `num_nonnulls(vehicle_id, vehicle_model_id) = 1`. Arco exclusivo: el plan es de un vehículo **o** de un modelo.
  - `maintenance_plan_vehicle_active_uniq`: `UNIQUE (vehicle_id) WHERE is_active AND vehicle_id IS NOT NULL`.
  - `maintenance_plan_model_active_uniq`: `UNIQUE (vehicle_model_id) WHERE is_active AND vehicle_model_id IS NOT NULL`.
  - Las dos únicas parciales son **SUPUESTO (pendiente de confirmar, P8)**: un plan activo por ámbito, con varios tipos de mantenimiento en sus tareas. Simplifica la regla de precedencia; si el usuario quiere varios planes activos por ámbito, se retiran y la unicidad pasa al nivel de tarea.
- Índices: los de las únicas parciales sirven "¿qué plan aplica a este vehículo?" (por vehículo y por su modelo).
- **Pendiente (P8)**: si un vehículo tiene plan propio y su modelo también, qué prevalece. Propuesta: para cada tipo de mantenimiento, la tarea del plan del vehículo sustituye a la del modelo. No se implementa hasta que el usuario lo confirme.

## `maintenance_plan_item`
Tarea de un plan: un tipo de mantenimiento con su intervalo.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `plan_id` | `bigint` | NO | | FK `maintenance_plan` `RESTRICT` |
| `maintenance_type_id` | `bigint` | NO | | FK `maintenance_type` `RESTRICT` |
| `interval_km` | `integer` | SÍ | | Cada cuántos km. **Sin valor por defecto** (los 10.000 o 5.000 km de la especificación son ilustrativos) |
| `interval_days` | `integer` | SÍ | | Cada cuántos días. **SUPUESTO (pendiente de confirmar, P8)**: planes por tiempo además de por kilometraje; si el usuario lo descarta, la columna queda siempre nula y se retira en una migración posterior |
| `is_active` | `boolean` | NO | `true` | |
| `notes` | `text` | SÍ | | |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `maintenance_plan_item_type_uniq`: `UNIQUE (plan_id, maintenance_type_id)`. Un tipo aparece una vez por plan.
  - `maintenance_plan_item_interval_chk`: `num_nonnulls(interval_km, interval_days) >= 1 AND (interval_km IS NULL OR interval_km > 0) AND (interval_days IS NULL OR interval_days > 0)`. Si hay ambos, vence lo primero que se cumpla (**SUPUESTO P8**).
- `maintenance_plan_item_id_type_uniq`: `UNIQUE (id, maintenance_type_id)`. Redundante como clave; destino de la FK compuesta de `maintenance_record_item`.
- Índices: la única compuesta cubre `plan_id`; `maintenance_type_id` lleva el índice de Django (consulta "planes que incluyen este tipo").
- Umbrales de "próximo, pendiente y vencido": no están aquí, sino en `alerts_alert_rule_threshold` (ver [`08-notifications.md`](08-notifications.md)); su significado es **P9**. Si el usuario quiere umbrales distintos por tarea, se añade en `maintenance` una tabla de vínculo `maintenance_plan_item_alert_threshold (plan_item_id, threshold_id UNIQUE)`, con la misma forma que la de documentos ([`10-documents.md`](10-documents.md)); nunca una FK en el umbral de `alerts` hacia `maintenance`.
- Horómetro: si P6 lo confirma, se añade `interval_engine_hours integer NULL` y la fuente de horas (ver [`../open-questions.md`](../open-questions.md)).
- Cambiar un intervalo afecta solo a los cálculos futuros: el siguiente vencimiento se calcula siempre desde la última ejecución con el intervalo vigente. El cambio se audita.

## `maintenance_record`
Intervención de mantenimiento preventivo o correctivo (sección 4). No se borra físicamente (sección 12).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `kind` | `varchar(12)` | NO | | `PREVENTIVE` o `CORRECTIVE` |
| `status` | `varchar(12)` | NO | | **SUPUESTO (pendiente de confirmar, P11)**: `SCHEDULED`, `IN_PROGRESS`, `COMPLETED`. La especificación solo registra trabajos hechos ("fecha de realización"), pero el calendario de mantenimientos (sección 14) sugiere programados. Si no hay flujo, todo registro nace `COMPLETED` |
| `scheduled_on` | `date` | SÍ | | Fecha programada (si hay flujo) |
| `performed_on` | `date` | SÍ | | Fecha de realización |
| `odometer_km` | `integer` | SÍ | | Kilometraje de la unidad intervenida al momento del mantenimiento (en una remolcada sin hubodómetro, el derivado que da el selector `with_unit_km` de `vehicles`, [`12-coupling.md`](12-coupling.md)) |
| `odometer_reading_id` | `bigint` | SÍ | | FK `vehicles_odometer_reading` `RESTRICT`. Lectura que generó este registro, si actualizó el kilometraje de la unidad (P5). Siempre nula en una unidad `DERIVED`, que no tiene lecturas |
| `provider_id` | `bigint` | SÍ | | FK `maintenance_provider` `RESTRICT`. Taller o proveedor. **SUPUESTO (P11)**: catálogo de talleres. Nulo solo en registros históricos sin dato |
| `technician_name` | `varchar(150)` | SÍ | | Técnico responsable. Texto libre (**SUPUESTO P11**: no hay catálogo de técnicos) |
| `description` | `text` | NO | | Descripción del trabajo |
| `labor_cost` | `numeric(12,2)` | NO | `0` | Costo de mano de obra |
| `parts_cost` | `numeric(12,2)` | NO | `0` | Costo de repuestos |
| `tax_amount` | `numeric(12,2)` | SÍ | | IVA. **SUPUESTO (pendiente de confirmar, P12)** |
| `total_cost` | `numeric(12,2)` | NO | generado | Columna generada almacenada: `labor_cost + parts_cost + coalesce(tax_amount, 0)`. Una sola fuente de verdad para el costo total (Django `GeneratedField`, disponible en Django 6.1 de ADR-001) |
| `invoice_number` | `varchar(40)` | SÍ | | Número de factura (el archivo va en `maintenance_attachment`) |
| `start_status_change_id` | `bigint` | SÍ | | FK `vehicles_vehicle_status_change` `RESTRICT`. Cambio de estado de la unidad que provocó el inicio del mantenimiento (p. ej. a `IN_MAINTENANCE`), si lo hubo (P4). La FK vive aquí y no en el cambio de estado, porque `maintenance` está por encima de `vehicles` |
| `end_status_change_id` | `bigint` | SÍ | | FK `vehicles_vehicle_status_change` `RESTRICT`. Cambio de estado al terminar, si lo hubo |
| `notes` | `text` | SÍ | | Observaciones |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones:
  - `maintenance_record_kind_chk`: `kind IN ('PREVENTIVE','CORRECTIVE')`.
  - `maintenance_record_status_chk`: `status IN ('SCHEDULED','IN_PROGRESS','COMPLETED')`.
  - `maintenance_record_completed_chk`: `status <> 'COMPLETED' OR (performed_on IS NOT NULL AND odometer_km IS NOT NULL)`. Un mantenimiento hecho siempre tiene fecha y kilometraje.
  - `maintenance_record_costs_chk`: `labor_cost >= 0 AND parts_cost >= 0 AND (tax_amount IS NULL OR tax_amount >= 0)`.
  - `maintenance_record_odometer_chk`: `odometer_km IS NULL OR odometer_km >= 0`.
  - `maintenance_record_reading_uniq`: `UNIQUE (odometer_reading_id)` (una lectura proviene de un único registro).
  - `maintenance_record_start_status_change_uniq` y `..._end_status_change_uniq`: `UNIQUE` sobre cada FK de cambio de estado (un cambio de estado tiene como mucho un origen en esta tabla). Que el cambio sea de la misma unidad lo comprueba el servicio que escribe ambos en la misma transacción.
  - Coherencia de anulación **[V]**.
- Índices:
  - `maintenance_record_vehicle_date_idx` `(vehicle_id, performed_on DESC) WHERE voided_at IS NULL`: historial de mantenimientos de la ficha y costos por vehículo. Sustituye al índice de la FK.
  - `maintenance_record_performed_on_idx` `(performed_on) WHERE voided_at IS NULL AND status = 'COMPLETED'`: costos de mantenimiento por mes del dashboard (agregación por rango de fechas de toda la flota).
  - `maintenance_record_scheduled_idx` `(scheduled_on) WHERE status = 'SCHEDULED' AND voided_at IS NULL`: calendario de mantenimientos. Solo si P11 confirma el flujo.
- Costo de repuestos: `parts_cost` es el valor registrado. Las líneas de `maintenance_part_line` describen qué repuestos se usaron; si llevan costo unitario, la aplicación valida que su suma coincida con `parts_cost` dentro de la transacción. Si P11 pide inventario o catálogo de repuestos, `parts_cost` pasaría a derivarse de las líneas.

## `maintenance_record_item`
Tarea realizada dentro de un registro: qué tipo de mantenimiento y, si es preventivo, qué tarea del plan cumple.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `record_id` | `bigint` | NO | | FK `maintenance_record` `RESTRICT` |
| `maintenance_type_id` | `bigint` | NO | | FK `maintenance_type` `RESTRICT` |
| `plan_item_id` | `bigint` | SÍ | | FK `maintenance_plan_item` `RESTRICT`. Tarea del plan que esta ejecución da por cumplida |
| `description` | `text` | SÍ | | |
| `created_at` | `timestamptz` | NO | `now()` | |

- Restricciones:
  - `maintenance_record_item_type_uniq`: `UNIQUE (record_id, maintenance_type_id)`.
  - **`maintenance_record_item_plan_item_type_fk`** (FK compuesta, `RunSQL`, [`../README.md`](../README.md) § 9.2): `FOREIGN KEY (plan_item_id, maintenance_type_id) REFERENCES maintenance_plan_item (id, maintenance_type_id)` `RESTRICT`. El tipo de la tarea realizada es el de la tarea del plan que cumple; con `plan_item_id` nulo no se comprueba (`MATCH SIMPLE`). Destino: `maintenance_plan_item_id_type_uniq` `UNIQUE (id, maintenance_type_id)` en `maintenance_plan_item`. Sustituye al disparador de coherencia de la v1 (fuera de la lista cerrada de `database.md` § 1).
- Índices:
  - La única compuesta cubre `record_id`.
  - `maintenance_record_item_plan_item_idx` `(plan_item_id, record_id) WHERE plan_item_id IS NOT NULL`: "última ejecución de la tarea X del plan para el vehículo V", base del cálculo del kilometraje restante (sección 4).
- No lleva **[V]** propio: se anula con su registro (la tarea pertenece al registro). Las consultas de última ejecución filtran por el `voided_at` del registro.

## `maintenance_part_line`
Repuestos utilizados (sección 4).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `record_id` | `bigint` | NO | | FK `maintenance_record` `RESTRICT` |
| `description` | `varchar(200)` | NO | | Repuesto (texto libre, **SUPUESTO P11**: sin catálogo) |
| `part_number` | `varchar(60)` | SÍ | | Referencia del fabricante |
| `quantity` | `numeric(10,2)` | NO | | |
| `unit` | `varchar(20)` | NO | | Unidad (unidad, litro, galón). Texto corto; catálogo si P11 lo pide |
| `unit_cost` | `numeric(12,2)` | SÍ | | |
| `created_at` | `timestamptz` | NO | `now()` | |

- Restricciones: `maintenance_part_line_quantity_chk`: `quantity > 0`; `maintenance_part_line_unit_cost_chk`: `unit_cost IS NULL OR unit_cost >= 0`.
- Índices: el de la FK `record_id` (detalle del registro).

## `maintenance_warranty`
Garantía de un trabajo (sección 4: garantía, inicio y vencimiento) y base de la consulta de "garantías vigentes". Tabla propia porque se consulta sola (vigentes, próximas a vencer) y porque un registro puede tener más de una (mano de obra y repuestos).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `record_id` | `bigint` | NO | | FK `maintenance_record` `RESTRICT` |
| `coverage` | `text` | NO | | Qué cubre la garantía |
| `start_date` | `date` | NO | | Fecha de inicio |
| `end_date` | `date` | NO | | Fecha de vencimiento |
| `km_limit` | `integer` | SÍ | | Kilómetros cubiertos desde el kilometraje del registro. **SUPUESTO (pendiente de confirmar, P12)**: garantía también por kilometraje |
| `notes` | `text` | SÍ | | |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones: `maintenance_warranty_dates_chk`: `end_date >= start_date`; `maintenance_warranty_km_chk`: `km_limit IS NULL OR km_limit > 0`; coherencia **[V]**.
- Índices:
  - `maintenance_warranty_end_date_idx` `(end_date) WHERE voided_at IS NULL`: garantías vigentes (`end_date >= hoy`) y próximas a vencer para el evaluador de alertas.
  - El de la FK `record_id` (garantías de un registro y, por unión, de un vehículo).
- "Próxima a vencer": antelación configurable en `alerts_alert_rule_threshold` (P12).

## Cálculo del kilometraje restante (sección 4)
No se almacena: lo calcula un selector de `maintenance` (sin vista SQL) con:
1. tareas de plan aplicables al vehículo (plan del vehículo y plan de su modelo, con la precedencia de P8);
2. última ejecución no anulada de cada tarea (`maintenance_record_item_plan_item_idx`);
3. kilometraje actual de la unidad, obtenido **solo** a través del selector único `with_unit_km()` de `vehicles` (propio en motorizadas y remolcadas con hubodómetro; derivado del cabezal en las demás, ver [`12-coupling.md`](12-coupling.md)).

Kilometraje restante = `km de la última ejecución + interval_km − current_km`. Guardarlo duplicaría un dato que cambia con cada lectura de kilometraje. Si el volumen o el dashboard lo exigen, se materializa después con evidencia de rendimiento.

**Pendiente (P8, P28)**: punto de partida cuando no hay ejecución previa (vehículo recién incorporado o carga inicial). Propuesta: registrar la última ejecución conocida como un registro histórico `COMPLETED` sin costos; no se implementa sin confirmación.

## `maintenance_attachment`
Facturas y demás archivos de un mantenimiento. Subclase concreta del modelo abstracto de adjuntos de `core` (bloque **[ADJ]**, [`../README.md`](../README.md) § 7) más una FK `NOT NULL` a su dueño. Sustituye a `documents_attachment.maintenance_record_id` de la v1 (ISSUE-009).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[ADJ]** | | | | Metadatos, `storage_key`, `sha256`, autor y anulación |
| `record_id` | `bigint` | NO | | FK `maintenance_record` `RESTRICT` |

- Restricciones: las del bloque **[ADJ]** con el prefijo de la tabla (`maintenance_attachment_storage_key_uniq`, `..._size_chk`, `..._sha256_chk`, `..._kind_chk`, coherencia **[V]**).
- Índices: el de la FK `record_id` (Django): "archivos de este mantenimiento", la única consulta.

## `maintenance_alert_link`
Vínculo entre una alerta del motor genérico (`alerts_alert`, [`08-notifications.md`](08-notifications.md)) y el registro de mantenimiento al que se refiere, para los tipos que registra esta app: `MAINTENANCE_DUE` (tarea de plan) y `WARRANTY_EXPIRING` (garantía). El motor no conoce los dominios (`docs/ARCHITECTURE.md`, regla 3), así que la FK vive aquí.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `alert_id` | `bigint` | NO | | FK `alerts_alert` `RESTRICT` (hacia abajo) |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT`. Unidad afectada (hacia abajo) |
| `plan_item_id` | `bigint` | SÍ | | FK `maintenance_plan_item` `RESTRICT`. Tarea de plan (`MAINTENANCE_DUE`) |
| `warranty_id` | `bigint` | SÍ | | FK `maintenance_warranty` `RESTRICT`. Garantía (`WARRANTY_EXPIRING`) |

- Restricciones:
  - `maintenance_alert_link_alert_uniq`: `UNIQUE (alert_id)`. Una alerta tiene un solo vínculo de dominio.
  - `maintenance_alert_link_subject_chk`: `num_nonnulls(plan_item_id, warranty_id) = 1`. Las dos FK apuntan dentro de la propia app: no es el arco entre módulos que prohíbe `database.md` § 3, y separar dos tablas de vínculo no añadiría ninguna garantía.
- Índices: `maintenance_alert_link_vehicle_idx` `(vehicle_id)`: alertas de mantenimiento de la unidad en su ficha. Las FK de tarea y garantía llevan el índice de Django.
- Tabla **de solo inserción** (tipo 2, [`../integrity.md`](../integrity.md) § 5.1): sin `UPDATE` ni `DELETE`; `fleet_app` solo tiene `INSERT` y `SELECT`.
