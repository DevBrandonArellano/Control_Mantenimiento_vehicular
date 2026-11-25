# Dominio 7 — Asignaciones y novedades

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 7. Reglas de integridad: [`../integrity.md`](../integrity.md) § 2. Catálogo `incidents_incident_category`: [`11-catalogs.md`](11-catalogs.md). Correspondencia de categorías: `assignments_license_category_rule` (abajo).
> Sección 8 de la especificación (asignaciones, Fase 6) y "novedades / incidencias" de las secciones 6, 8, 10 y 11 (Fase 5).
> **Apps**: `assignments` (depende de `vehicles`, `drivers` e `inspections`; de `maintenance` solo si P9 lo decide y de `incidents` solo si P21 o P54 lo deciden) e `incidents` (depende de `vehicles` y de los niveles inferiores). `assignments` está en lo alto del grafo: guarda las FK hacia las lecturas, los cambios de estado y las inspecciones que genera cada asignación, y no al revés (ISSUE-009). La app `assignments` se crea en MILESTONE-05 con `assignments_license_category_rule` (abajo) y recibe `assignments_assignment` en MILESTONE-06 (`docs/ARCHITECTURE.md`, "Dónde viven los catálogos").

## `assignments_assignment`
Uso de una unidad por un conductor durante un periodo, con su entrega y recepción (sección 8). No se borra físicamente. **SUPUESTO (pendiente de confirmar, DB-7 ↔ P53)**: solo se asignan unidades motorizadas (lo valida el servicio); el remolcado va con su cabezal por el historial de enganche.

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
| `departure_status_change_id` | `bigint` | SÍ | | FK `vehicles_vehicle_status_change` `RESTRICT`. Cambio de estado de la unidad en la salida (p. ej. a `ASSIGNED`, P4) |
| `return_status_change_id` | `bigint` | SÍ | | FK `vehicles_vehicle_status_change` `RESTRICT`. Cambio de estado en la devolución |
| `delivery_inspection_id` | `bigint` | SÍ | | Inspección de entrega (sección 8: "registrar su condición física"). FK compuesta (abajo). Sustituye a `inspections_inspection.assignment_id` de la v1 |
| `delivery_inspection_purpose` | `varchar(24)` | NO | `'ASSIGNMENT_DELIVERY'` | Columna constante (`CHECK`), parte de la FK compuesta |
| `return_inspection_id` | `bigint` | SÍ | | Inspección de recepción (sección 8: "nueva revisión"). FK compuesta |
| `return_inspection_purpose` | `varchar(24)` | NO | `'ASSIGNMENT_RETURN'` | Columna constante (`CHECK`), parte de la FK compuesta |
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
  - `assignments_assignment_cancel_chk`: `(status = 'CANCELLED') = (cancellation_reason IS NOT NULL) AND (cancellation_reason IS NULL OR char_length(btrim(cancellation_reason)) > 0)`. Un motivo de cancelación en blanco no cuenta como motivo (revisión de ISSUE-008).
  - **`assignments_assignment_vehicle_overlap_excl`**: `EXCLUDE USING gist (vehicle_id WITH =, usage_period WITH &&) WHERE (status IN ('IN_PROGRESS','RETURNED') AND voided_at IS NULL)`. Un camión no tiene dos asignaciones activas simultáneas (regla 1) y su historial no tiene usos solapados, lo que hace fiable "quién usó el camión en la fecha T".
  - **`assignments_assignment_driver_overlap_excl`**: `EXCLUDE USING gist (driver_id WITH =, usage_period WITH &&) WHERE (status IN ('IN_PROGRESS','RETURNED') AND voided_at IS NULL)`. **SUPUESTO (pendiente de confirmar, P20)**: "asignación incompatible" incluye, como mínimo, conducir dos camiones a la vez. Otras incompatibilidades (descanso entre turnos, jornada máxima) no se inventan.
  - `assignments_assignment_start_reading_uniq` y `..._end_reading_uniq`: `UNIQUE` sobre cada FK de lectura.
  - `assignments_assignment_departure_status_change_uniq` y `..._return_status_change_uniq`: `UNIQUE` sobre cada FK de cambio de estado.
  - `assignments_assignment_inspection_purpose_chk`: `delivery_inspection_purpose = 'ASSIGNMENT_DELIVERY' AND return_inspection_purpose = 'ASSIGNMENT_RETURN'`.
  - **`assignments_assignment_delivery_inspection_fk`** (FK compuesta, `RunSQL`, [`../README.md`](../README.md) § 9.2): `FOREIGN KEY (delivery_inspection_id, vehicle_id, delivery_inspection_purpose) REFERENCES inspections_inspection (id, vehicle_id, purpose)` `RESTRICT`; **`assignments_assignment_return_inspection_fk`**, igual con las columnas de recepción. La inspección de entrega es de la misma unidad y tiene el propósito de entrega (y la de recepción, el de recepción); con la FK nula no se comprueba.
  - `assignments_assignment_delivery_inspection_uniq` y `..._return_inspection_uniq`: `UNIQUE` sobre cada FK de inspección. Una inspección es de una sola asignación.
  - Si la inspección de entrega es obligatoria para salir (`status IN ('IN_PROGRESS','RETURNED') → delivery_inspection_id IS NOT NULL`) depende de P20; se añadirá entonces como `CHECK`.
  - Coherencia **[V]**.
- Validaciones que cruzan tablas al pasar a `IN_PROGRESS`: **solo en el servicio** (política de elegibilidad de `assignments/domain`, con `select_for_update` sobre la unidad y el conductor), nunca en disparadores, porque dependen de respuestas del usuario ([`../integrity.md`](../integrity.md) § 2.3; `database.md` § 1):
  - vehículo no `OUT_OF_SERVICE` (regla 3; **firme**). Qué otros estados impiden asignar: P3;
  - sin retención abierta en `vehicles_vehicle_hold` (regla 4 y sección 6.6; **firme** que una retención bloquea; qué crea retenciones: P10, P17);
  - conductor con licencia vigente: `expires_on >= fecha local de salida` (regla 5; **firme**). Si debe seguir vigente hasta la devolución prevista: P20;
  - categoría de la licencia compatible con la unidad (sección 7; **firme** que se exige): la licencia vigente tiene al menos una de las categorías que `assignments_license_category_rule` permite para el tipo y el PBV de la unidad (abajo). **Pendiente (DB-8 parte 1 ↔ P53)**: si se comprueban también las unidades enganchadas; **pendiente (DB-8 parte 2 ↔ P7)**: qué pasa si la unidad no tiene ninguna regla. Mientras no haya respuesta, el esquema no decide nada (no hay disparador ni restricción) y el servicio no aplica ninguna de las dos opciones en silencio: la comprobación queda marcada como pendiente (`docs/ARCHITECTURE.md`, "Política de elegibilidad de la asignación"); **pendiente (P7)**: si una categoría habilita las inferiores.
- Lo que **no** se valida al asignar: documentos legales vencidos o que faltan (solo alertan; decisión del usuario del 2026-11-24, `CHANGE:p34-p18-docs-legales-offline`). El efecto del saldo de puntos está **pendiente (DB-9 ↔ P51)**: el esquema no impone ninguna de las opciones.
- **Unidades remolcadas**: la asignación es de una unidad motorizada; qué remolcado llevaba se obtiene cruzando su `usage_period` con `vehicles_coupling.coupling_period` del cabezal, sin duplicarlo en la asignación. **Pendiente (DB-7 ↔ P53)**: si el remolcado se asigna explícitamente al conductor (y si entonces pasa a `ASSIGNED`); **pendiente (DB-13 parte 2 ↔ P54)**: si la retención o la condición del remolcado enganchado bloquea la salida del cabezal.
- Índices:
  - Los GiST de las dos exclusiones sirven "¿quién usó el camión V en la fecha T?" (`vehicle_id = V AND usage_period @> T`) y "asignaciones del conductor en un periodo".
  - `assignments_assignment_active_vehicle_idx` `(vehicle_id) WHERE status IN ('AUTHORIZED','IN_PROGRESS') AND voided_at IS NULL`: asignación en curso o pendiente de salida de un camión (pantalla del vehículo, indicador "camiones asignados").
  - `assignments_assignment_driver_idx` `(driver_id, departed_at DESC)`: "mis asignaciones" del conductor (sección 11). Sustituye al de la FK.
  - `assignments_assignment_pending_idx` `(status) WHERE status = 'REQUESTED' AND voided_at IS NULL`: bandeja de autorización del Supervisor.
- **Si P20 confirma asignaciones programadas a futuro**: se añaden dos exclusiones análogas sobre `tstzrange(scheduled_start_at, scheduled_end_at)` para el estado `AUTHORIZED`, y una regla para decidir qué ocurre cuando un uso en curso alcanza una reserva. Hoy no se imponen porque bloquearían usos legítimos sin una regla definida.
- Inspecciones de entrega y recepción: `delivery_inspection_id` y `return_inspection_id` (arriba), hacia `inspections_inspection` con `purpose` `ASSIGNMENT_DELIVERY` o `ASSIGNMENT_RETURN` ([`05-inspections.md`](05-inspections.md)). Las fotos de la entrega son fotos de esa inspección (`inspections_photo`); la asignación no tiene tabla de adjuntos propia.

## `incidents_incident` — PROPUESTA PROVISIONAL (P21)
Novedad o incidencia reportada sobre un vehículo. La especificación la nombra (Conductor "reportar novedades", Supervisor "gestionar novedades", devolución con "novedades", gráfico de "incidencias reportadas", Fase 5 "reporte de novedades") pero no la define. Se propone una entidad mínima para que el resto del esquema pueda enlazarla; sus estados y su flujo son **SUPUESTO (pendiente de confirmar, P21)**. La app `incidents` solo se crea si P21 define una entidad propia (`docs/ARCHITECTURE.md`).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `category_id` | `bigint` | NO | | FK `incidents_incident_category` `RESTRICT` |
| `severity` | `smallint` | NO | | Misma escala que la prioridad de alerta (1 informativa … 5 crítica). **SUPUESTO P21** |
| `occurred_at` | `timestamptz` | NO | | Cuándo ocurrió |
| `description` | `text` | NO | | |
| `reported_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `status` | `varchar(12)` | NO | | `OPEN`, `IN_REVIEW`, `RESOLVED`, `CLOSED` (**SUPUESTO P21**) |
| `assigned_to_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT`. Supervisor que la gestiona |
| `resolved_at` | `timestamptz` | SÍ | | |
| `resolved_by_id` | `bigint` | SÍ | | FK `users_user` `RESTRICT` |
| `resolution_notes` | `text` | SÍ | | |
| `vehicle_hold_id` | `bigint` | SÍ | | FK `vehicles_vehicle_hold` `RESTRICT`. Retención que originó la novedad, si P10 y P21 lo confirman (hacia abajo: la novedad guarda el vínculo, no la retención) |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones: `incidents_incident_status_chk` (valores); `incidents_incident_severity_chk`: `severity BETWEEN 1 AND 5`; `incidents_incident_resolution_chk`: `(status IN ('RESOLVED','CLOSED')) = (resolved_at IS NOT NULL AND resolved_by_id IS NOT NULL)`; `incidents_incident_hold_uniq`: `UNIQUE (vehicle_hold_id)`; coherencia **[V]**.
- **Columnas retiradas** (corrección del 2026-11-24, ISSUE-009): `assignment_id` (FK hacia `assignments`, módulo superior), `inspection_id` y `maintenance_record_id` (FK hacia módulos del mismo nivel) y `driver_id` (`drivers` no es dependencia de `incidents`). Sustitutos:
  - novedad registrada en una devolución: si P21 o P54 lo deciden, `assignments` guarda el vínculo (`assignments_assignment_incident (assignment_id, incident_id UNIQUE)`), que también da el conductor;
  - novedad derivada de una inspección o atendida por un mantenimiento: vínculo entre módulos del mismo nivel, **pendiente (P36)**; su dirección se fija en un ADR (`docs/ARCHITECTURE.md`, regla 2 de dependencias). No se modela.
- Índices:
  - `incidents_incident_open_idx` `(vehicle_id) WHERE status IN ('OPEN','IN_REVIEW') AND voided_at IS NULL`: novedades abiertas del vehículo y bandeja del Supervisor.
  - `incidents_incident_occurred_idx` `(occurred_at)`: gráfico de incidencias reportadas por periodo.
- Fotos: `incidents_attachment` (abajo). Una novedad grave puede originar una retención (`vehicles_vehicle_hold.origin = 'INCIDENT'`, vinculada por `vehicle_hold_id`) si P10 y P21 lo confirman.

## `incidents_attachment` — PROVISIONAL (P21)
Fotos y archivos de una novedad. Subclase concreta del modelo abstracto de adjuntos de `core` (bloque **[ADJ]**, [`../README.md`](../README.md) § 7) con FK `NOT NULL` `incident_id` → `incidents_incident` `RESTRICT`. Sustituye a `documents_attachment.incident_id` de la v1. Restricciones del bloque **[ADJ]** con el prefijo de la tabla; índice de la FK.

## `assignments_license_category_rule`
Correspondencia configurable **tipo de unidad + peso bruto vehicular → categorías de licencia permitidas** (`docs/PROJECT.md`). Sustituye a la columna `vehicles_vehicle.required_license_category_id` de la v1: la categoría no se teclea en cada unidad, sino que se deduce de su tipo y su peso, y cambiar la norma es cambiar filas.

**Ubicación: app `assignments`** (`docs/ARCHITECTURE.md`, "Dónde viven los catálogos"). Cruza un dato de `vehicles` (tipo de unidad) con uno de `drivers` (categoría), y su único consumidor es la política de elegibilidad de la asignación. En `drivers` (v1, `drivers_license_category_rule`) obligaba a `drivers` a depender de `vehicles`, que es del mismo nivel. Desde `assignments` sus dos FK van hacia abajo. La tabla se crea en MILESTONE-05, con la app `assignments`, para poder configurarla junto con las licencias. Consultas como "conductores habilitados para esta unidad" se sirven desde un selector de `assignments`.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `unit_type_id` | `bigint` | NO | | FK `vehicles_unit_type` `RESTRICT` |
| `license_category_id` | `bigint` | NO | | FK `drivers_license_category` `RESTRICT`. Categoría que permite conducir la unidad |
| `gross_weight_over_kg` | `numeric(10,2)` | SÍ | | Límite inferior **exclusivo** del PBV ("más de 3,5 t" → `3500`). Nulo = sin límite inferior |
| `gross_weight_up_to_kg` | `numeric(10,2)` | SÍ | | Límite superior **inclusivo** del PBV ("hasta 3,5 t" → `3500`). Nulo = sin límite superior |
| `weight_range` | `numrange` | NO | generada | `numrange(gross_weight_over_kg, gross_weight_up_to_kg, '(]')`. Columna generada almacenada |
| `is_active` | `boolean` | NO | `true` | |
| `notes` | `text` | SÍ | | Referencia normativa (**a verificar** con la ANT, P62) |
| bloques **[T]** y **[A]** | | | | |

- Semántica: las categorías permitidas para una unidad son las de las reglas activas con su `unit_type_id` cuyo `weight_range` contiene su `gross_vehicle_weight_kg`. El conductor debe tener una licencia vigente con **al menos una** de ellas. Varias filas para la misma unidad expresan "C o E". Si los límites son inclusivos o exclusivos lo confirma P7; el esquema admite cualquier respuesta cambiando el tercer argumento del constructor de la columna generada.
- Restricciones:
  - `assignments_license_category_rule_weights_chk`: `(gross_weight_over_kg IS NULL OR gross_weight_over_kg >= 0) AND (gross_weight_up_to_kg IS NULL OR gross_weight_up_to_kg > 0) AND (gross_weight_over_kg IS NULL OR gross_weight_up_to_kg IS NULL OR gross_weight_over_kg < gross_weight_up_to_kg)`.
  - `assignments_license_category_rule_overlap_excl`: `EXCLUDE USING gist (unit_type_id WITH =, license_category_id WITH =, weight_range WITH &&) WHERE (is_active)`. La misma categoría no se declara dos veces para tramos de peso que se cruzan (evita reglas duplicadas o contradictorias al editarlas). `ExclusionConstraint` nativa de Django.
- Índices: el GiST de la exclusión sirve la consulta de la asignación (`unit_type_id = T AND weight_range @> W`).
- **Propuesta de precarga, no aprobada (P7)**. TASK-002 (P7) establece que las descripciones de C, E y G orientan, pero que la tabla inicial la aporta o valida el usuario, porque es regla de seguridad operativa. Por eso la migración de datos **no** carga esta tabla hasta que el usuario la valide. La propuesta, deducida de las descripciones y **a verificar** con la ANT, es:

| Tipo de unidad | Tramo de PBV | Categoría |
|---|---|---|
| `RIGID_TRUCK` | hasta 3.500 kg | C |
| `RIGID_TRUCK` | más de 3.500 kg | E |
| `DUMP_TRUCK` | cualquiera | E |
| `TRACTOR_TRUCK` | cualquiera | E |
| `SEMITRAILER`, `TRAILER` | cualquiera | E |

  Las filas de las remolcadas solo tendrían efecto si la validación de la asignación considera también las unidades enganchadas (**DB-8 parte 1 ↔ P53**). La categoría G no tiene filas: la flota no incluye maquinaria pesada ni montacargas.
- **Pendiente (DB-8)**: qué unidades se comprueban al asignar (parte 1 ↔ P53) y qué ocurre con una unidad para la que no hay ninguna regla configurada (parte 2 ↔ P7). Es regla de seguridad operativa: el esquema no la decide ([`../integrity.md`](../integrity.md) § 2.3).
