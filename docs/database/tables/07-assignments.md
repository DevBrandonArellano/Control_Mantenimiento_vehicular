# Dominio 7 — Asignaciones y novedades

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 7. Reglas de integridad: [`../integrity.md`](../integrity.md) § 2. Catálogo `incidents_incident_category`: [`11-catalogs.md`](11-catalogs.md).
> Sección 8 de la especificación (asignaciones, Fase 6) y "novedades / incidencias" de las secciones 6, 8, 10 y 11 (Fase 5).

## `assignments_assignment`
Uso de una unidad por un conductor durante un periodo, con su entrega y recepción (sección 8). No se borra físicamente. **SUPUESTO (pendiente de confirmar, DB-7)**: solo se asignan unidades motorizadas (lo valida el servicio); el remolcado va con su cabezal por el historial de enganche.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `driver_id` | `bigint` | NO | | FK `drivers_driver` `RESTRICT` |
| `status` | `varchar(12)` | NO | | Ver ciclo abajo. **SUPUESTO (pendiente de confirmar, P20)** |
| `purpose` | `text` | NO | | Motivo de utilización |
| `scheduled_start_at` | `timestamptz` | SÍ | | Salida prevista (si P20 confirma asignaciones programadas) |
| `scheduled_end_at` | `timestamptz` | SÍ | | Devolución prevista |
| `departed_at` | `timestamptz` | SÍ | | Fecha y hora de salida (entrega efectiva) |
| `returned_at` | `timestamptz` | SÍ | | Fecha y hora de devolución (recepción efectiva) |
| `start_odometer_km` | `integer` | SÍ | | Kilometraje inicial |
| `end_odometer_km` | `integer` | SÍ | | Kilometraje final |
| `start_fuel_level_percent` | `numeric(5,2)` | SÍ | | Nivel de combustible inicial. **SUPUESTO (pendiente de confirmar, P21)**: porcentaje del tanque; un indicador en octavos se convierte (1/8 = 12,5 %) |
| `end_fuel_level_percent` | `numeric(5,2)` | SÍ | | Nivel de combustible final |
| `start_odometer_reading_id` | `bigint` | SÍ | | FK `vehicles_odometer_reading` `RESTRICT`. Lectura registrada en la entrega |
| `end_odometer_reading_id` | `bigint` | SÍ | | FK `vehicles_odometer_reading` `RESTRICT`. Lectura registrada en la devolución |
| `delivery_notes` | `text` | SÍ | | Condición física en la entrega (además de la inspección de entrega) |
| `return_notes` | `text` | SÍ | | Novedades en la devolución |
| `notes` | `text` | SÍ | | Observaciones |
| `authorized_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Responsable de autorización |
| `authorized_at` | `timestamptz` | SÍ | | |
| `delivered_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Quién entregó el vehículo |
| `received_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Quién lo recibió a la devolución |
| `cancellation_reason` | `text` | SÍ | | Solo en `CANCELLED` |
| `usage_period` | `tstzrange` | SÍ | generada | Columna generada almacenada: `tstzrange(departed_at, returned_at, '[)')`. Uso real; sin devolución, el rango queda abierto hacia el futuro |
| bloques **[T]**, **[A]** y **[V]** | | | | |

Ciclo de estados propuesto (**SUPUESTO P20**): `REQUESTED → AUTHORIZED → IN_PROGRESS → RETURNED`, y `CANCELLED` desde `REQUESTED` o `AUTHORIZED`. Si no hay paso de solicitud, la asignación nace `AUTHORIZED`. El esquema no codifica las transiciones (las valida el servicio); sí la coherencia de cada estado con sus datos.

- Restricciones:
  - `assignments_assignment_status_chk`: `status IN ('REQUESTED','AUTHORIZED','IN_PROGRESS','RETURNED','CANCELLED')`.
  - `assignments_assignment_in_progress_chk`: `status NOT IN ('IN_PROGRESS','RETURNED') OR (departed_at IS NOT NULL AND start_odometer_km IS NOT NULL AND start_fuel_level_percent IS NOT NULL)`. No hay uso sin datos de entrega.
  - `assignments_assignment_returned_chk`: `(status = 'RETURNED') = (returned_at IS NOT NULL)` y `status <> 'RETURNED' OR (end_odometer_km IS NOT NULL AND end_fuel_level_percent IS NOT NULL)`.
  - `assignments_assignment_order_chk`: `returned_at IS NULL OR (departed_at IS NOT NULL AND returned_at > departed_at)` y `scheduled_end_at IS NULL OR scheduled_start_at IS NULL OR scheduled_end_at > scheduled_start_at`.
  - `assignments_assignment_odometer_chk`: `start_odometer_km >= 0` y `end_odometer_km IS NULL OR end_odometer_km >= start_odometer_km`.
  - `assignments_assignment_fuel_chk`: ambos niveles `BETWEEN 0 AND 100` cuando no son nulos.
  - `assignments_assignment_authorization_chk`: `(authorized_by_id IS NULL) = (authorized_at IS NULL)`. Si la autorización es obligatoria para salir (`status IN ('IN_PROGRESS','RETURNED') → authorized_by_id IS NOT NULL`) depende de P20; se añadirá entonces. Si quien crea puede autorizar, también P20.
  - `assignments_assignment_cancel_chk`: `(status = 'CANCELLED') = (cancellation_reason IS NOT NULL)`.
  - **`assignments_assignment_vehicle_overlap_excl`**: `EXCLUDE USING gist (vehicle_id WITH =, usage_period WITH &&) WHERE (status IN ('IN_PROGRESS','RETURNED') AND voided_at IS NULL)`. Un camión no tiene dos asignaciones activas simultáneas (regla 1) y su historial no tiene usos solapados, lo que hace fiable "quién usó el camión en la fecha T".
  - **`assignments_assignment_driver_overlap_excl`**: `EXCLUDE USING gist (driver_id WITH =, usage_period WITH &&) WHERE (status IN ('IN_PROGRESS','RETURNED') AND voided_at IS NULL)`. **SUPUESTO (pendiente de confirmar, P20)**: "asignación incompatible" incluye, como mínimo, conducir dos camiones a la vez. Otras incompatibilidades (descanso entre turnos, jornada máxima) no se inventan.
  - `assignments_assignment_start_reading_uniq` y `..._end_reading_uniq`: `UNIQUE` sobre cada FK de lectura.
  - Coherencia **[V]**.
- Validaciones que cruzan tablas al pasar a `IN_PROGRESS` (servicio con la fila del vehículo bloqueada y, si se aprueban, disparador; ver [`../integrity.md`](../integrity.md) § 2):
  - vehículo no `OUT_OF_SERVICE` (regla 3; **firme**). Qué otros estados impiden asignar: P3;
  - sin retención abierta en `vehicles_vehicle_hold` (regla 4 y sección 6.6; **firme** que una retención bloquea; qué crea retenciones: P10, P17);
  - conductor con licencia vigente: `expires_on >= fecha local de salida` (regla 5; **firme**). Si debe seguir vigente hasta la devolución prevista: P20;
  - categoría de la licencia compatible con la unidad (sección 7; **firme** que se exige): la licencia vigente tiene al menos una de las categorías que `assignments_license_category_rule` permite para el tipo y el PBV de la unidad ([`06-drivers.md`](06-drivers.md)). **Pendiente (DB-8)**: si se comprueban también las unidades enganchadas y qué pasa si una unidad no tiene ninguna regla; **pendiente (P7)**: si una categoría habilita las inferiores.
- Lo que **no** se valida al asignar: documentos legales vencidos o que faltan (solo alertan; decisión del usuario del 2026-11-24, `CHANGE:p34-p18-docs-legales-offline`) y, mientras DB-9 no diga otra cosa, el saldo de puntos de la licencia.
- **Unidades remolcadas**: la asignación es de una unidad motorizada; qué remolcado llevaba se obtiene cruzando su `usage_period` con `vehicles_coupling.coupling_period` del cabezal, sin duplicarlo en la asignación. **Pendiente (DB-7)**: si el remolcado se asigna explícitamente al conductor (y si entonces pasa a `ASSIGNED`); **pendiente (DB-13)**: si una retención del remolcado enganchado bloquea la salida del cabezal.
- Índices:
  - Los GiST de las dos exclusiones sirven "¿quién usó el camión V en la fecha T?" (`vehicle_id = V AND usage_period @> T`) y "asignaciones del conductor en un periodo".
  - `assignments_assignment_active_vehicle_idx` `(vehicle_id) WHERE status IN ('AUTHORIZED','IN_PROGRESS') AND voided_at IS NULL`: asignación en curso o pendiente de salida de un camión (pantalla del vehículo, indicador "camiones asignados").
  - `assignments_assignment_driver_idx` `(driver_id, departed_at DESC)`: "mis asignaciones" del conductor (sección 11). Sustituye al de la FK.
  - `assignments_assignment_pending_idx` `(status) WHERE status = 'REQUESTED' AND voided_at IS NULL`: bandeja de autorización del Supervisor.
- **Si P20 confirma asignaciones programadas a futuro**: se añaden dos exclusiones análogas sobre `tstzrange(scheduled_start_at, scheduled_end_at)` para el estado `AUTHORIZED`, y una regla para decidir qué ocurre cuando un uso en curso alcanza una reserva. Hoy no se imponen porque bloquearían usos legítimos sin una regla definida.
- Inspecciones de entrega y recepción: `inspections_inspection.assignment_id` con `purpose` `ASSIGNMENT_DELIVERY` o `ASSIGNMENT_RETURN` (una de cada tipo por asignación, ver [`05-inspections.md`](05-inspections.md)).

## `incidents_incident` — PROPUESTA PROVISIONAL (P21)
Novedad o incidencia reportada sobre un vehículo. La especificación la nombra (Conductor "reportar novedades", Supervisor "gestionar novedades", devolución con "novedades", gráfico de "incidencias reportadas", Fase 5 "reporte de novedades") pero no la define. Se propone una entidad mínima para que el resto del esquema pueda enlazarla; sus estados y su flujo son **SUPUESTO (pendiente de confirmar, P21)**.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `category_id` | `bigint` | NO | | FK `incidents_incident_category` `RESTRICT` |
| `severity` | `smallint` | NO | | Misma escala que la prioridad de alerta (1 informativa … 5 crítica). **SUPUESTO P21** |
| `occurred_at` | `timestamptz` | NO | | Cuándo ocurrió |
| `description` | `text` | NO | | |
| `reported_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `driver_id` | `bigint` | SÍ | | FK `drivers_driver` `RESTRICT` |
| `assignment_id` | `bigint` | SÍ | | FK `assignments_assignment` `RESTRICT`. Novedad registrada en una devolución |
| `inspection_id` | `bigint` | SÍ | | FK `inspections_inspection` `RESTRICT`. Novedad derivada de una inspección |
| `status` | `varchar(12)` | NO | | `OPEN`, `IN_REVIEW`, `RESOLVED`, `CLOSED` (**SUPUESTO P21**) |
| `assigned_to_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Supervisor que la gestiona |
| `resolved_at` | `timestamptz` | SÍ | | |
| `resolved_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT` |
| `resolution_notes` | `text` | SÍ | | |
| `maintenance_record_id` | `bigint` | SÍ | | FK `maintenance_record` `RESTRICT`. Mantenimiento correctivo que la atendió |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones: `incidents_incident_status_chk` (valores); `incidents_incident_severity_chk`: `severity BETWEEN 1 AND 5`; `incidents_incident_resolution_chk`: `(status IN ('RESOLVED','CLOSED')) = (resolved_at IS NOT NULL AND resolved_by_id IS NOT NULL)`; coherencia **[V]**.
- Índices:
  - `incidents_incident_open_idx` `(vehicle_id) WHERE status IN ('OPEN','IN_REVIEW') AND voided_at IS NULL`: novedades abiertas del vehículo y bandeja del Supervisor.
  - `incidents_incident_occurred_idx` `(occurred_at)`: gráfico de incidencias reportadas por periodo.
- Fotos: `documents_attachment.incident_id`. Una novedad grave puede originar una retención (`vehicles_vehicle_hold.origin = 'INCIDENT'`) si P10 y P21 lo confirman.
