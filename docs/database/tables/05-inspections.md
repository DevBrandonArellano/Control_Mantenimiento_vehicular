# Dominio 5 — Inspecciones y plantillas

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 5. Reglas de integridad: [`../integrity.md`](../integrity.md) § 6 y § 7.
> Sección 6 de la especificación (y entrega y recepción de la sección 8). Fase 5 (MILESTONE-05).

## Decisión: plantillas versionadas e inmutables al publicarse
- La plantilla se configura sin tocar código (sección 6): plantilla → versión → secciones → elementos, todo en tablas.
- Solo se edita una versión en borrador (`DRAFT`). Al publicarla (`PUBLISHED`) queda congelada; para cambiar la plantilla se crea una versión nueva. Cada inspección apunta a la **versión** con que se hizo (`template_version_id`, FK `RESTRICT`), de modo que conserva exactamente sus elementos aunque la plantilla evolucione. No hace falta copiar los textos de los elementos en cada inspección.
- **Decisión de reutilización (propuesta)**: la misma estructura sirve para la revisión de entrega y de recepción del vehículo (sección 8: "registrar su condición física" al entregar, "nueva revisión" al devolver), con plantillas de propósito distinto. Evita un segundo modelo de checklist. A confirmar con P20.

## `inspections_template`
Plantilla lógica (p. ej. "Inspección semanal de camión").

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | |
| `purpose` | `varchar(24)` | NO | | `WEEKLY`, `ASSIGNMENT_DELIVERY`, `ASSIGNMENT_RETURN` |
| `unit_type_id` | `bigint` | SÍ | | FK `catalogs_unit_type` `RESTRICT`. Tipo de unidad al que se aplica la plantilla. Nulo = plantilla general |

- Restricciones: `inspections_template_purpose_chk`: `purpose IN ('WEEKLY','ASSIGNMENT_DELIVERY','ASSIGNMENT_RETURN')`; únicas de **[C]**.
- Las unidades remolcadas tienen inspecciones propias (`docs/PROJECT.md`): una plantilla por tipo de unidad permite que la del semirremolque no pregunte por luces de cabina, nivel de aceite o cinturones. Cuál se usa: la del tipo de la unidad si existe y está activa; si no, la general.
- `inspections_template_purpose_active_uniq`: `UNIQUE (purpose, COALESCE(unit_type_id, 0)) WHERE is_active`. **SUPUESTO**: una plantilla activa por propósito y tipo de unidad.
- **Pendiente (DB-11)**: si las remolcadas llevan inspección semanal propia, si se inspecciona el conjunto con el cabezal o si no se inspeccionan por separado. El esquema actual cubre la primera opción sin cambios y admite la segunda como ampliación compatible (`coupling_id` nulo en la inspección).
- **Pendiente (P18)**: si hay plantillas distintas por modelo de vehículo. Ampliación compatible: `vehicle_model_id bigint NULL` incorporado a la misma única parcial.

## `inspections_template_version`
| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `template_id` | `bigint` | NO | | FK `inspections_template` `RESTRICT` |
| `version_number` | `integer` | NO | | 1, 2, 3… |
| `status` | `varchar(10)` | NO | `'DRAFT'` | `DRAFT`, `PUBLISHED`, `RETIRED` |
| `published_at` | `timestamptz` | SÍ | | |
| `published_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT` |
| `change_notes` | `text` | SÍ | | Qué cambia respecto de la versión anterior |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `inspections_template_version_number_uniq`: `UNIQUE (template_id, version_number)`.
  - `inspections_template_version_published_uniq`: `UNIQUE (template_id) WHERE status = 'PUBLISHED'`. Una sola versión vigente por plantilla.
  - `inspections_template_version_status_chk`: `status IN ('DRAFT','PUBLISHED','RETIRED')`.
  - `inspections_template_version_publish_chk`: `status = 'DRAFT' OR (published_at IS NOT NULL AND published_by_id IS NOT NULL)`.
- Índices: la única parcial sirve "versión vigente de la plantilla" al iniciar una inspección.
- Inmutabilidad: una versión `PUBLISHED` o `RETIRED` no admite cambios en sus secciones ni elementos; solo la transición `PUBLISHED → RETIRED`. Ver [`../integrity.md`](../integrity.md) § 7.

## `inspections_template_section`
Agrupación de elementos (inspección exterior, de llantas, mecánica, de seguridad).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `version_id` | `bigint` | NO | | FK `inspections_template_version` `CASCADE` (solo puede borrarse mientras la versión es borrador; ver inmutabilidad) |
| `name` | `varchar(120)` | NO | | |
| `sort_order` | `smallint` | NO | `0` | |

- `inspections_template_section_name_uniq`: `UNIQUE (version_id, lower(name))`.

## `inspections_template_item`
Elemento a inspeccionar (p. ej. "Luces de freno").

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `section_id` | `bigint` | NO | | FK `inspections_template_section` `CASCADE` (mismo criterio). La versión se obtiene por la sección: sin columna `version_id` que pueda contradecirla |
| `code` | `varchar(40)` | NO | | Código estable del elemento entre versiones (permite comparar resultados de una semana a otra) |
| `label` | `varchar(200)` | NO | | Texto que ve el conductor |
| `help_text` | `text` | SÍ | | Instrucciones |
| `is_safety_critical` | `boolean` | NO | | Un resultado `DEFECTIVE` en este elemento es un hallazgo crítico de seguridad. **Sin valor por defecto**: quien configura decide elemento por elemento. **SUPUESTO (pendiente de confirmar, P10)** |
| `photo_required_on_defect` | `boolean` | NO | | Foto obligatoria si el resultado es `OBSERVATION` o `DEFECTIVE`. **Sin valor por defecto. SUPUESTO (P18)** |
| `sort_order` | `smallint` | NO | `0` | |

- Restricciones: `inspections_template_item_code_uniq`: `UNIQUE (section_id, upper(code))`. La unicidad del código en toda la versión cruza la sección; la valida la aplicación al publicar.
- Índices: la única compuesta cubre `section_id`.
- Los cuatro resultados posibles (correcto, observación, defectuoso, no aplica) son fijos por la especificación y no se configuran por elemento.

## `inspections_inspection`
Inspección realizada a un vehículo. No se borra físicamente; finalizada, no se modifica sin autorización (sección 6, regla 4).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `template_version_id` | `bigint` | NO | | FK `inspections_template_version` `RESTRICT` |
| `purpose` | `varchar(24)` | NO | | Igual que el de la plantilla (copiado para indexar y validar). Ver coherencia abajo |
| `assignment_id` | `bigint` | SÍ | | FK `assignments_assignment` `RESTRICT`. Obligatoria en las de entrega y recepción |
| `driver_id` | `bigint` | SÍ | | FK `drivers_driver` `RESTRICT`. Conductor responsable. **SUPUESTO (pendiente de confirmar, P15)**: puede faltar si inspecciona alguien que no es conductor |
| `performed_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT`. Quién realizó y registró la inspección (regla 3) |
| `status` | `varchar(10)` | NO | `'DRAFT'` | `DRAFT`, `FINALIZED` |
| `started_at` | `timestamptz` | NO | `now()` | Fecha y hora |
| `finalized_at` | `timestamptz` | SÍ | | |
| `period_start` | `date` | SÍ | | Inicio de la semana a la que corresponde (solo `WEEKLY`). Lo calcula la aplicación en `America/Guayaquil` según P16 |
| `odometer_km` | `integer` | NO | | Kilometraje de la unidad inspeccionada. En una remolcada sin hubodómetro lo rellena la aplicación con el derivado (`vehicles_unit_odometer`); no genera lectura |
| `odometer_reading_id` | `bigint` | SÍ | | FK `vehicles_odometer_reading` `RESTRICT`. Lectura generada, si la inspección actualiza el kilometraje (P5) |
| `general_comments` | `text` | SÍ | | Comentarios generales |
| `has_critical_findings` | `boolean` | SÍ | | Se fija al finalizar: alguna respuesta `is_critical`. Sirve el bloqueo y las alertas sin recorrer respuestas |
| `client_request_id` | `uuid` | SÍ | | Identificador generado por el navegador al abrir el formulario, para que reenviarlo (doble clic, reintento tras un corte de red) no duplique la inspección (idempotencia) |
| `last_amendment_id` | `bigint` | SÍ | | FK `inspections_amendment` `RESTRICT`. Última enmienda autorizada aplicada |
| bloques **[T]** y **[V]** | | | | |

- Restricciones:
  - `inspections_inspection_status_chk`: `status IN ('DRAFT','FINALIZED')`.
  - `inspections_inspection_purpose_chk`: valores de propósito; `(purpose = 'WEEKLY') = (period_start IS NOT NULL)`; `purpose = 'WEEKLY' OR assignment_id IS NOT NULL`.
  - `inspections_inspection_finalized_chk`: `(status = 'FINALIZED') = (finalized_at IS NOT NULL AND has_critical_findings IS NOT NULL)` y `finalized_at IS NULL OR finalized_at >= started_at`.
  - `inspections_inspection_odometer_chk`: `odometer_km >= 0`.
  - `inspections_inspection_client_request_uniq`: `UNIQUE (client_request_id)` (los nulos no colisionan).
  - `inspections_inspection_reading_uniq`: `UNIQUE (odometer_reading_id)`.
  - `inspections_inspection_amendment_uniq`: `UNIQUE (last_amendment_id)`.
  - `inspections_inspection_assignment_uniq`: `UNIQUE (assignment_id, purpose) WHERE assignment_id IS NOT NULL AND voided_at IS NULL`. Una inspección de entrega y una de recepción por asignación.
  - Coherencia de `purpose` con el de la plantilla de la versión: cruza tablas; aplicación y disparador (ver [`../integrity.md`](../integrity.md) § 9).
- Índices:
  - `inspections_inspection_weekly_idx` `(vehicle_id, period_start) WHERE purpose = 'WEEKLY' AND status = 'FINALIZED' AND voided_at IS NULL`: inspecciones semanales pendientes (vehículos sin fila para la semana en curso) e indicador del dashboard.
  - `inspections_inspection_vehicle_idx` `(vehicle_id, started_at DESC)`: historial de inspecciones de la ficha del vehículo. Sustituye al de la FK.
  - `inspections_inspection_critical_idx` `(vehicle_id) WHERE has_critical_findings AND voided_at IS NULL`: hallazgos críticos para el Supervisor y el evaluador de alertas.
  - `inspections_inspection_draft_idx` `(performed_by_id) WHERE status = 'DRAFT'`: borradores pendientes del conductor.
- **No hay unicidad por vehículo y semana**: la especificación pide "su inspección semanal", no prohíbe una segunda (p. ej. tras una reparación). Si el usuario quiere exactamente una, se añade `UNIQUE (vehicle_id, period_start) WHERE purpose = 'WEEKLY' AND voided_at IS NULL` (P15, P16).

## `inspections_inspection_answer`
Resultado de cada elemento.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `inspection_id` | `bigint` | NO | | FK `inspections_inspection` `RESTRICT` |
| `template_item_id` | `bigint` | NO | | FK `inspections_template_item` `RESTRICT` |
| `result` | `varchar(16)` | NO | | `OK`, `OBSERVATION`, `DEFECTIVE`, `NOT_APPLICABLE` (sección 6) |
| `comment` | `text` | SÍ | | Comentario |
| `is_critical` | `boolean` | NO | | Hallazgo crítico. Se calcula al guardar con la regla vigente (P10) y **se conserva**: si la regla cambia después, el historial muestra lo que se juzgó en su momento |
| `last_amendment_id` | `bigint` | SÍ | | FK `inspections_amendment` `RESTRICT` |
| `created_at`, `updated_at` | `timestamptz` | NO | `now()` | |

- Restricciones:
  - `inspections_inspection_answer_item_uniq`: `UNIQUE (inspection_id, template_item_id)`. Una respuesta por elemento.
  - `inspections_inspection_answer_result_chk`: los cuatro valores.
  - `inspections_inspection_answer_critical_chk`: `NOT is_critical OR result IN ('OBSERVATION','DEFECTIVE')`. Un "correcto" o "no aplica" nunca es crítico. Esto no inventa criticidad: solo descarta combinaciones imposibles.
  - `inspections_inspection_answer_amendment_uniq`: `UNIQUE (last_amendment_id)`.
  - El elemento debe pertenecer a la versión de la inspección: cruza tres tablas; aplicación y disparador (ver [`../integrity.md`](../integrity.md) § 9). Que estén todos los elementos al finalizar lo valida el servicio de finalización en la transacción.
- Índices: la única compuesta cubre `inspection_id`; `inspections_inspection_answer_problem_idx` `(template_item_id) WHERE result IN ('OBSERVATION','DEFECTIVE')`: elementos con más defectos (incidencias del dashboard).
- Fotografías: `documents_attachment.inspection_answer_id` (o `inspection_id` para fotos generales).

## `inspections_amendment`
Modificación autorizada de una inspección finalizada (sección 6, regla 4). Solo inserción.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `inspection_id` | `bigint` | NO | | FK `inspections_inspection` `RESTRICT` |
| `answer_id` | `bigint` | SÍ | | FK `inspections_inspection_answer` `RESTRICT`. Nula si se enmienda la cabecera |
| `reason` | `text` | NO | | Por qué se modifica |
| `old_values` | `jsonb` | NO | | Campos y valores anteriores |
| `new_values` | `jsonb` | NO | | Campos y valores nuevos |
| `requested_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `authorized_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `authorized_at` | `timestamptz` | NO | `now()` | |

- Restricciones: `inspections_amendment_reason_chk`: `char_length(btrim(reason)) > 0`; `inspections_amendment_values_chk`: `jsonb_typeof(old_values) = 'object' AND jsonb_typeof(new_values) = 'object'`.
- Índices: el de la FK `inspection_id` (historial de enmiendas de una inspección).
- **Pendiente (P10, P24)**: quién puede autorizar (permiso propio) y si quien solicita puede autorizar su propia enmienda. Si no puede, se añade `CHECK (authorized_by_id <> requested_by_id)`. No se impone sin confirmación.
- La enmienda se registra además en `audit_log` (mismos valores, con IP).
