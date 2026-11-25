# Dominio 10 — Documentos y adjuntos

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]**: ver [`../README.md`](../README.md) (§ 7, adjuntos). Diagrama: [`../er-model.md`](../er-model.md) § 11. Catálogo `documents_document_type` y su precarga: [`11-catalogs.md`](11-catalogs.md). Reglas de integridad: [`../integrity.md`](../integrity.md) § 15.
> Documentación legal: decisiones del usuario del 2026-11-16 (las unidades circulan por vías públicas) y del 2026-11-24 (`CHANGE:docs-sppat-en-lugar-de-soat`, `CHANGE:p34-p18-docs-legales-offline`, `CHANGE:flota-quito-remolques`), recogidas en `docs/PROJECT.md` (Alcance › Incluido y Restricciones). Documentos de dos niveles: **empresa** (autorización de la ANT para transporte por cuenta propia) y **unidad** (habilitación, póliza de responsabilidad civil, matrícula AMT con SPPAT, revisión técnica AMT y certificado de operación del MTOP cuando la unidad excede la Tabla). Fase 5 (MILESTONE-05). Adjuntos: secciones 4 (factura), 6 (fotografías) y 7.

## Decisiones
- **Un documento vencido solo genera alerta y no bloquea la asignación** (decisión del usuario del 2026-11-24, `CHANGE:p34-p18-docs-legales-offline`). Ninguna tabla, restricción ni disparador de este dominio participa en la validación de una asignación, y `vehicles_vehicle_hold` no tiene un origen "documento".
- **Las fechas de vencimiento se registran desde cada documento**: el sistema no calcula el calendario de la AMT (cambia por resolución). Por eso no hay vigencias por defecto en el tipo.
- **SPPAT**: es la tasa que sustituyó al SOAT en 2015 y se paga con la matrícula anual; no es un documento aparte, sino parte de la matrícula (`AMT_REGISTRATION`). Si la empresa contrata además un seguro privado de flota, sería otro tipo de documento (pendiente de confirmar en `docs/PROJECT.md`): se añade desde el catálogo, sin migración.
- **Tablas separadas por nivel** (`documents_company_document` y `documents_vehicle_document`) en lugar de una tabla con `vehicle_id` nulo: cada una tiene su unicidad ("un documento actual por tipo" y "por unidad y tipo") y su FK obligatoria, sin `CHECK` condicionales. El nivel del tipo lo garantiza una FK compuesta.
- Documentos del conductor (exámenes médicos, P19): si se confirman, nivel `DRIVER` en el tipo y tabla `documents_driver_document` con la misma forma (cambio compatible).

## `documents_company_document`
Documento de la empresa con su vigencia e historial de renovaciones (precarga: autorización de operación de la ANT para transporte por cuenta propia, vigencia de 10 años y renovable según `docs/PROJECT.md`). Una sola empresa: no hay tabla de empresas (**SUPUESTO**: si hubiera varias razones sociales, se añade `core_company` y una FK, cambio compatible).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `document_type_id` | `bigint` | NO | | FK compuesta con `document_level` |
| `document_level` | `varchar(10)` | NO | `'COMPANY'` | Columna constante (`CHECK (document_level = 'COMPANY')`), parte de la FK compuesta |
| `document_number` | `varchar(60)` | SÍ | | Número de la resolución o del título |
| `issuer` | `varchar(120)` | SÍ | | Entidad emisora (ANT) |
| `issued_on` | `date` | SÍ | | Fecha de emisión |
| `valid_from` | `date` | NO | | Inicio de vigencia |
| `valid_until` | `date` | SÍ | | Fin de vigencia. Nulo solo si el tipo no vence |
| `renewal_of_id` | `bigint` | SÍ | | FK `documents_company_document` `RESTRICT`. Documento anterior que este renueva |
| `superseded_at` | `timestamptz` | SÍ | | Cuándo lo reemplazó una renovación. Nulo = documento actual |
| `notes` | `text` | SÍ | | |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones:
  - `documents_company_document_type_fk`: `FOREIGN KEY (document_type_id, document_level) REFERENCES documents_document_type (id, level)` `RESTRICT` (`RunSQL`, ver [`../README.md`](../README.md) § 9). Solo tipos de nivel empresa.
  - `documents_company_document_dates_chk`: `valid_until IS NULL OR valid_until >= valid_from`; `issued_on IS NULL OR issued_on <= valid_from`.
  - `documents_company_document_current_uniq`: `UNIQUE (document_type_id) WHERE superseded_at IS NULL AND voided_at IS NULL`. Un documento actual por tipo.
  - `documents_company_document_renewal_uniq`: `UNIQUE (renewal_of_id)`; `CHECK (renewal_of_id <> id)`.
  - Coherencia **[V]**.
- Índices:
  - `documents_company_document_expiry_idx` `(valid_until) WHERE superseded_at IS NULL AND voided_at IS NULL`: evaluador de "documentación pendiente" de la empresa.
  - `documents_company_document_history_idx` `(document_type_id, valid_from DESC)`: historial de renovaciones.
- Escaneo: `documents_attachment.company_document_id`.

## `documents_vehicle_document`
Documento legal de una unidad (motorizada o remolcada) con su vigencia e historial de renovaciones. Genérico: el tipo es un catálogo configurable; añadir un tipo no requiere migración.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT`. Unidad |
| `document_type_id` | `bigint` | NO | | FK compuesta con `document_level` |
| `document_level` | `varchar(10)` | NO | `'UNIT'` | Columna constante (`CHECK (document_level = 'UNIT')`), parte de la FK compuesta |
| `document_number` | `varchar(60)` | SÍ | | Número del documento o de la póliza |
| `issuer` | `varchar(120)` | SÍ | | Entidad emisora (ANT, AMT, MTOP, aseguradora) |
| `issued_on` | `date` | SÍ | | Fecha de emisión |
| `valid_from` | `date` | NO | | Inicio de vigencia |
| `valid_until` | `date` | SÍ | | Fin de vigencia. Nulo solo si el tipo no vence (`has_expiry = false`) |
| `renewal_of_id` | `bigint` | SÍ | | FK `documents_vehicle_document` `RESTRICT`. Documento anterior que este renueva |
| `superseded_at` | `timestamptz` | SÍ | | Cuándo lo reemplazó una renovación. Nulo = documento actual |
| `notes` | `text` | SÍ | | |
| bloques **[T]**, **[A]** y **[V]** | | | | |

- Restricciones:
  - `documents_vehicle_document_type_fk`: `FOREIGN KEY (document_type_id, document_level) REFERENCES documents_document_type (id, level)` `RESTRICT`. Solo tipos de nivel unidad.
  - `documents_vehicle_document_dates_chk`: `valid_until IS NULL OR valid_until >= valid_from`; `issued_on IS NULL OR issued_on <= valid_from`.
  - `documents_vehicle_document_current_uniq`: `UNIQUE (vehicle_id, document_type_id) WHERE superseded_at IS NULL AND voided_at IS NULL`. Un solo documento actual por tipo y unidad; las renovaciones quedan como historial.
  - `documents_vehicle_document_renewal_uniq`: `UNIQUE (renewal_of_id)`; `CHECK (renewal_of_id <> id)`.
  - Coherencia **[V]**.
  - Validaciones que cruzan tablas (servicio y, si se aprueban, disparador; [`../integrity.md`](../integrity.md) § 9): `valid_until` obligatorio si el tipo vence; el tipo aplica al tipo de la unidad (`documents_document_type_unit_type`); la renovación es de la misma unidad y del mismo tipo; si el tipo exige adjunto, el documento tiene al menos uno no anulado (se comprueba al cerrar la transacción de alta o renovación).
- Índices:
  - `documents_vehicle_document_expiry_idx` `(valid_until) WHERE superseded_at IS NULL AND voided_at IS NULL`: evaluador de "documentación pendiente" (próximos a vencer y vencidos).
  - La única parcial sirve "documentos actuales de la unidad" en su ficha y la detección de documentos exigibles que faltan.
  - `documents_vehicle_document_history_idx` `(vehicle_id, document_type_id, valid_from DESC)`: historial de renovaciones.
- Escaneo: `documents_attachment.vehicle_document_id`.
- Campos específicos por tipo, si el usuario los pide: columnas comunes nulas (`issuer`, `document_number`) cubren los tipos precargados; si aparecen campos muy distintos, se valorará `attributes jsonb` validado por un esquema del tipo, antes que una tabla por tipo. **Pendiente (`docs/PROJECT.md`)**: qué campos lleva cada documento.

## `documents_document_type_unit_type`
A qué tipos de unidad aplica cada tipo de documento de nivel unidad (configurable).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `document_type_id` | `bigint` | NO | | FK compuesta con `document_level` |
| `document_level` | `varchar(10)` | NO | `'UNIT'` | Constante (`CHECK`), parte de la FK compuesta: solo tipos de nivel unidad |
| `unit_type_id` | `bigint` | NO | | FK `vehicles_unit_type` `RESTRICT` |

- Restricciones: `documents_document_type_unit_type_uniq`: `UNIQUE (document_type_id, unit_type_id)`; FK compuesta `(document_type_id, document_level) → documents_document_type (id, level)`.
- Índices: la única cubre `document_type_id`; `unit_type_id` con el índice de Django ("documentos exigibles a un semirremolque").
- Un tipo de nivel unidad sin filas no aplica a ninguna unidad (explícito, sin "vacío = todos").
- Precarga: ver [`11-catalogs.md`](11-catalogs.md).

## `documents_vehicle_document_requirement`
Excepción por unidad a la exigibilidad por defecto de un tipo de documento. Caso que la motiva: el certificado de operación del MTOP solo se exige si **esa** unidad (o su carga) excede la Tabla Nacional de Pesos y Dimensiones, cosa que el tipo de unidad no determina.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `document_type_id` | `bigint` | NO | | FK compuesta con `document_level` (`'UNIT'`) |
| `document_level` | `varchar(10)` | NO | `'UNIT'` | Constante (`CHECK`) |
| `is_required` | `boolean` | NO | | `true`: se exige aunque el tipo no sea obligatorio por defecto. `false`: no se exige aunque lo sea. Sin valor por defecto |
| `reason` | `text` | NO | | Motivo (p. ej. "PBV superior al de la Tabla para 3S3") |
| bloques **[T]** y **[A]** | | | | |

- Restricciones: `documents_vehicle_document_requirement_uniq`: `UNIQUE (vehicle_id, document_type_id)`; `..._reason_chk`: `char_length(btrim(reason)) > 0`; FK compuesta al tipo.
- Índices: la única cubre `vehicle_id` (ficha de la unidad y evaluador).
- Cada alta, cambio o baja se audita (cambia qué alertas genera la unidad).
- La aplicación puede **sugerir** la excepción del certificado MTOP cuando `gross_vehicle_weight_kg` supera `vehicles_axle_configuration.max_gross_weight_kg`, pero no la crea sola: el exceso depende también de dimensiones y carga, y la Tabla vigente está **a verificar**.

### Qué documentos son exigibles a una unidad
Un tipo `T` es exigible a la unidad `U` si `T.level = 'UNIT'`, `T.is_active`, `T` aplica al tipo de `U` (`documents_document_type_unit_type`) y:
- hay excepción para `(U, T)` con `is_required = true`, o
- no hay excepción y `T.is_mandatory = true`.

Un tipo de nivel empresa es exigible si `is_active` e `is_mandatory`. Un documento exigible que falta o está vencido es "documentación pendiente" (sección 9): genera alerta y **nada más**.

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
| `company_document_id` | `bigint` | SÍ | | FK `documents_company_document` `RESTRICT` |
| `driver_license_id` | `bigint` | SÍ | | FK `drivers_driver_license` `RESTRICT` |
| `license_points_record_id` | `bigint` | SÍ | | FK `drivers_license_points_record` `RESTRICT`. Captura de la consulta de puntos a la ANT |
| `uploaded_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `uploaded_at` | `timestamptz` | NO | `now()` | |
| bloque **[V]** | | | | |

- Restricciones:
  - **`documents_attachment_owner_chk`: `num_nonnulls(maintenance_record_id, inspection_id, inspection_answer_id, assignment_id, incident_id, vehicle_document_id, company_document_id, driver_license_id, license_points_record_id) = 1`**. Arco exclusivo: cada adjunto tiene exactamente un dueño, con integridad referencial real.
  - `documents_attachment_storage_key_uniq`: `UNIQUE (storage_key)`.
  - `documents_attachment_size_chk`: `size_bytes > 0`. El máximo lo fija la configuración de la aplicación (P12, P18), no el esquema.
  - `documents_attachment_sha256_chk`: `sha256 ~ '^[0-9a-f]{64}$'`.
  - `documents_attachment_kind_chk`: valores de `kind`.
  - Coherencia **[V]**.
- Índices: una FK de dueño con índice parcial cada una, `(<dueño>_id) WHERE <dueño>_id IS NOT NULL` (nueve índices pequeños): "adjuntos de este registro", la única consulta de esta tabla. Sustituyen a los índices completos que crearía Django sobre columnas casi siempre nulas.
- Un adjunto de una inspección finalizada no se anula sin enmienda (misma regla que la inspección). Anular el único adjunto de un documento cuyo tipo exige adjunto lo impide el servicio. Una foto anulada se conserva en el volumen hasta que la política de retención (P28) diga lo contrario.
- **Pendiente (P12, P18, P28)**: formatos admitidos, tamaño máximo, compresión de fotos, obligatoriedad de fotos en defectos y retención. **Pendiente (TASK-001)**: ruta del volumen, respaldo conjunto con la base y escaneo de archivos subidos.
