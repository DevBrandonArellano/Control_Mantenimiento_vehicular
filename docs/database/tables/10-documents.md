# Dominio 10 — Documentos y adjuntos

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md) (§ 7, adjuntos). Diagrama: [`../er-model.md`](../er-model.md) § 11. Catálogo `documents_document_type`: [`11-catalogs.md`](11-catalogs.md).
> Documentación legal del vehículo: decisión del usuario del 2026-11-16 (los camiones circulan por vías públicas: matrícula, revisión técnica vehicular y SOAT o su denominación vigente). **El detalle de campos no está definido**: se modela de forma genérica y queda **SUPUESTO (pendiente de confirmar)**. Adjuntos: secciones 4 (factura), 6 (fotografías) y 7.

## `documents_vehicle_document`
Documento legal de un vehículo con su vigencia. Genérico: el tipo (matrícula, revisión técnica, SOAT, otros que decida el usuario) es un catálogo configurable; añadir un tipo no requiere migración.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `document_type_id` | `bigint` | NO | | FK `documents_document_type` `RESTRICT` |
| `document_number` | `varchar(60)` | SÍ | | Número del documento o póliza |
| `issuer` | `varchar(120)` | SÍ | | Entidad emisora (agencia, aseguradora, centro de revisión) |
| `issued_on` | `date` | SÍ | | Fecha de emisión |
| `valid_from` | `date` | NO | | Inicio de vigencia |
| `valid_until` | `date` | SÍ | | Fin de vigencia. Nulo solo si el tipo no caduca (`requires_expiry = false`) |
| `superseded_at` | `timestamptz` | SÍ | | Cuándo lo reemplazó una renovación. Nulo = documento actual |
| `notes` | `text` | SÍ | | |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones:
  - `documents_vehicle_document_dates_chk`: `valid_until IS NULL OR valid_until >= valid_from`; `issued_on IS NULL OR issued_on <= valid_from`.
  - `documents_vehicle_document_current_uniq`: `UNIQUE (vehicle_id, document_type_id) WHERE superseded_at IS NULL AND voided_at IS NULL`. Un solo documento actual por tipo y vehículo; las renovaciones quedan como historial.
  - Que `valid_until` sea obligatorio cuando el tipo caduca cruza tablas: aplicación y, si se aprueban, disparador ([`../integrity.md`](../integrity.md) § 9).
- Índices:
  - `documents_vehicle_document_expiry_idx` `(valid_until) WHERE superseded_at IS NULL AND voided_at IS NULL`: evaluador de "documentación pendiente" (próximos a vencer y vencidos).
  - La única parcial sirve "documentos actuales del vehículo" en su ficha y la detección de tipos obligatorios que faltan.
  - `documents_vehicle_document_history_idx` `(vehicle_id, document_type_id, valid_from DESC)`: historial de renovaciones.
- Escaneo del documento: `documents_attachment.vehicle_document_id`.
- **Pendiente (decisión del usuario del 2026-11-16, ver `docs/PROJECT.md`)**: qué campos lleva cada tipo (si el SOAT necesita aseguradora y número de póliza obligatorios, si la matrícula tiene año de vigencia), con qué antelación se alerta, qué otros documentos son exigibles y **si un documento vencido bloquea la asignación del vehículo**. Esto último es regla de seguridad operativa; el esquema no la impone. Si se confirma, se añade `blocks_assignment_when_expired boolean NOT NULL` al tipo y el origen `DOCUMENT` a `vehicles_vehicle_hold` o una comprobación en la validación de asignaciones.
- Campos específicos por tipo, si el usuario los pide: columnas nulas comunes (`issuer`, `document_number`) cubren los tres tipos conocidos; si aparecen campos muy distintos por tipo, se valorará `attributes jsonb` validado por un esquema del tipo, antes que una tabla por tipo.
- Documentos del conductor (exámenes médicos, puntos, P19): el catálogo de tipos tiene `applies_to`; si se confirman, se crea `documents_driver_document` con la misma forma.

## `documents_attachment`
Metadatos de un archivo adjunto (factura, foto, escaneo). El archivo vive en un volumen, no en la base.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `storage_key` | `uuid` | NO | | Nombre del archivo en el volumen (ruta derivada, p. ej. `ab/cd/<uuid>`). Generado por la aplicación |
| `original_filename` | `varchar(255)` | NO | | Nombre original (solo para mostrar y descargar; nunca se usa como ruta) |
| `content_type` | `varchar(100)` | NO | | Tipo MIME comprobado en el servidor (no el que declara el cliente) |
| `size_bytes` | `bigint` | NO | | |
| `sha256` | `char(64)` | NO | | Huella en hexadecimal: integridad tras restaurar y detección de duplicados |
| `kind` | `varchar(16)` | NO | | `INVOICE`, `PHOTO`, `DOCUMENT_SCAN`, `OTHER` |
| `description` | `varchar(255)` | SÍ | | |
| `maintenance_record_id` | `bigint` | SÍ | | FK `maintenance_record` `RESTRICT`. Factura o documento (sección 4) |
| `inspection_id` | `bigint` | SÍ | | FK `inspections_inspection` `RESTRICT`. Foto general |
| `inspection_answer_id` | `bigint` | SÍ | | FK `inspections_inspection_answer` `RESTRICT`. Foto de un elemento |
| `assignment_id` | `bigint` | SÍ | | FK `assignments_assignment` `RESTRICT`. Fotos de entrega o devolución |
| `incident_id` | `bigint` | SÍ | | FK `incidents_incident` `RESTRICT` |
| `vehicle_document_id` | `bigint` | SÍ | | FK `documents_vehicle_document` `RESTRICT` |
| `driver_license_id` | `bigint` | SÍ | | FK `drivers_driver_license` `RESTRICT` |
| `uploaded_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `uploaded_at` | `timestamptz` | NO | `now()` | |
| bloque **[V]** | | | | |

- Restricciones:
  - **`documents_attachment_owner_chk`: `num_nonnulls(maintenance_record_id, inspection_id, inspection_answer_id, assignment_id, incident_id, vehicle_document_id, driver_license_id) = 1`**. Arco exclusivo: cada adjunto tiene exactamente un dueño, con integridad referencial real.
  - `documents_attachment_storage_key_uniq`: `UNIQUE (storage_key)`.
  - `documents_attachment_size_chk`: `size_bytes > 0`. El máximo lo fija la configuración de la aplicación (P12, P18), no el esquema.
  - `documents_attachment_sha256_chk`: `sha256 ~ '^[0-9a-f]{64}$'`.
  - `documents_attachment_kind_chk`: valores de `kind`.
  - Coherencia **[V]**.
- Índices: una FK de dueño con índice parcial cada una, `(<dueño>_id) WHERE <dueño>_id IS NOT NULL` (siete índices pequeños): "adjuntos de este registro", la única consulta de esta tabla. Sustituyen a los índices completos que crearía Django sobre columnas casi siempre nulas.
- Un adjunto de una inspección finalizada no se anula sin enmienda (misma regla que la inspección). Una foto anulada se conserva en el volumen hasta que la política de retención (P28) diga lo contrario.
- **Pendiente (P12, P18, P28)**: formatos admitidos, tamaño máximo, compresión de fotos, obligatoriedad de fotos en defectos y retención. **Pendiente (TASK-001)**: ruta del volumen, respaldo conjunto con la base y escaneo de archivos subidos.
