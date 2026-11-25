# Dominio 10 — Documentos legales y sus adjuntos

> Convenciones y bloques **[T]**, **[A]**, **[V]**, **[C]** y **[ADJ]** (adjunto): ver [`../README.md`](../README.md) (§ 5 y § 7). Diagrama: [`../er-model.md`](../er-model.md) § 11. Reglas de integridad: [`../integrity.md`](../integrity.md) § 15.
> Documentación legal: decisiones del usuario del 2026-11-16 (las unidades circulan por vías públicas) y del 2026-11-24 (`CHANGE:docs-sppat-en-lugar-de-soat`, `CHANGE:p34-p18-docs-legales-offline`, `CHANGE:flota-quito-remolques`), recogidas en `docs/PROJECT.md` (Alcance › Incluido y Restricciones). Documentos de dos niveles: **empresa** (autorización de la ANT para transporte por cuenta propia) y **unidad** (habilitación, póliza de responsabilidad civil, matrícula AMT con SPPAT, revisión técnica AMT y certificado de operación del MTOP cuando la unidad excede la Tabla). Fase 5 (MILESTONE-05).
> **App `documents`** (`docs/ARCHITECTURE.md` de TASK-001: documentación legal de la empresa y de las unidades, DU-8 y DU-10). Depende de `vehicles` y de los niveles inferiores (`alerts`, `users`, `audit`, `core`). Su catálogo de tipos de documento vive aquí (abajo), no en una app de catálogos.
> Corrección del 2026-11-24 (ISSUE-009): la tabla central de adjuntos `documents_attachment` con un arco de nueve FK nulas hacia otros módulos **se retira**. Los adjuntos de cada dominio viven en una tabla concreta de su módulo, sobre el modelo abstracto común de `core` ([`../README.md`](../README.md) § 7). Esta app conserva solo los escaneos de sus propios documentos, en una tabla concreta por dueño con FK `NOT NULL` (`documents_vehicle_document_attachment` y `documents_company_document_attachment`, abajo): el `documents_attachment` que cita ARCHITECTURE se desdobla así para no tener un arco de FK nulas ni siquiera dentro de la app.

## Decisiones
- **Un documento vencido solo genera alerta y no bloquea la asignación** (decisión del usuario del 2026-11-24, `CHANGE:p34-p18-docs-legales-offline`). Ninguna tabla, restricción ni disparador de este dominio participa en la validación de una asignación, y `vehicles_vehicle_hold` no tiene un origen "documento".
- **Las fechas de vencimiento se registran desde cada documento**: el sistema no calcula el calendario de la AMT (cambia por resolución). Por eso no hay vigencias por defecto en el tipo.
- **SPPAT**: es la tasa que sustituyó al SOAT en 2015 y se paga con la matrícula anual; no es un documento aparte, sino parte de la matrícula (`AMT_REGISTRATION`). Si la empresa contrata además un seguro privado de flota, sería otro tipo de documento (P61): se añade desde el catálogo, sin migración.
- **Tablas separadas por nivel** (`documents_company_document` y `documents_vehicle_document`) en lugar de una tabla con `vehicle_id` nulo: cada una tiene su unicidad ("un documento actual por tipo" y "por unidad y tipo") y su FK obligatoria, sin `CHECK` condicionales. El nivel del tipo lo garantiza una FK compuesta.
- Documentos del conductor (exámenes médicos, P19): si se confirman, nivel `DRIVER` en el tipo y tabla `documents_driver_document` con la misma forma (cambio compatible; `documents` pasaría a depender también de `drivers`, lo que ARCHITECTURE tendría que recoger).

## `documents_document_type`
Tipo de documento legal (catálogo configurable, `docs/PROJECT.md`): nivel, si vence, si requiere adjunto y si es exigible por defecto. Vive en `documents` porque su nivel, su exigibilidad y su aplicabilidad son reglas del dominio documental y solo lo usan tablas de esta app (ARCHITECTURE, "Dónde viven los catálogos").

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| bloque **[C]** | | | | Modelo abstracto de `core` |
| `level` | `varchar(10)` | NO | | `COMPANY` (documento de la empresa) o `UNIT` (documento de cada unidad). `DRIVER` se añadiría si P19 pide documentos del conductor |
| `has_expiry` | `boolean` | NO | | El documento vence. Sin valor por defecto |
| `requires_attachment` | `boolean` | NO | | Exige al menos un adjunto (escaneo) al registrarlo o renovarlo. Sin valor por defecto |
| `is_mandatory` | `boolean` | NO | | Exigible por defecto: a la empresa (`COMPANY`) o a toda unidad de un tipo al que aplica (`UNIT`); una unidad concreta puede tener una excepción (`documents_vehicle_document_requirement`). Si falta o venció, es "documentación pendiente" (sección 9). Sin valor por defecto |

- Restricciones: únicas de **[C]**; `documents_document_type_level_chk`: `level IN ('COMPANY','UNIT')`; `documents_document_type_level_uniq`: `UNIQUE (id, level)`, destino de las FK compuestas que garantizan que un documento de empresa usa un tipo de empresa y uno de unidad, un tipo de unidad. Un tipo en uso no puede cambiar de nivel (`ON UPDATE RESTRICT`).
- **Tipos de unidad a los que aplica**: `documents_document_type_unit_type` (abajo).
- **Antelación de las alertas**: no es una columna, sino umbrales de la regla `DOCUMENT_PENDING` vinculados al tipo por `documents_document_type_alert_threshold` (abajo). Así cada tipo puede tener varios avisos (p. ej. 60 y 15 días antes, y al vencer) con su prioridad, con el mismo mecanismo que licencias y garantías. Sin valores precargados: la antelación está **pendiente** en `docs/PROJECT.md`.
- **No hay columna de bloqueo**: un documento vencido no bloquea la asignación (`CHANGE:p34-p18-docs-legales-offline`).
- **Precarga** (lista de `docs/PROJECT.md`, `CHANGE:flota-quito-remolques`; editable; migración de datos de `documents`). Los valores marcados "propuesta" no los fijó el usuario y debe confirmarlos:

| `code` | `name` | `level` | `has_expiry` | `requires_attachment` | `is_mandatory` | Tipos de unidad |
|---|---|---|---|---|---|---|
| `ANT_OWN_ACCOUNT_AUTHORIZATION` | Autorización de operación de la ANT para transporte por cuenta propia | `COMPANY` | `true` (10 años, renovable) | `true` (propuesta) | `true` | — |
| `ANT_UNIT_ENABLEMENT` | Habilitación de la unidad en la autorización de la ANT | `UNIT` | `true` (propuesta: ligada a la autorización) | `true` (propuesta) | `true` | los cinco |
| `CIVIL_LIABILITY_POLICY` | Póliza de responsabilidad civil (exigida a personas jurídicas para la habilitación) | `UNIT` | `true` | `true` (propuesta) | `true` | los cinco |
| `AMT_REGISTRATION` | Matrícula anual ante la AMT (incluye el SPPAT) | `UNIT` | `true` | `true` (propuesta) | `true` | los cinco |
| `AMT_TECHNICAL_REVIEW` | Revisión técnica vehicular ante la AMT (vigencia 1 año) | `UNIT` | `true` | `true` (propuesta) | `true` | motorizadas; `SEMITRAILER` y `TRAILER` **a verificar** (P62: si la AMT revisa los semirremolques por separado) |
| `MTOP_OPERATION_CERTIFICATE` | Certificado de operación del MTOP (unidad o carga que excede la Tabla Nacional de Pesos y Dimensiones) | `UNIT` | `true` (**a verificar**) | `true` (propuesta) | `false`: se exige por unidad con una excepción `is_required = true` | los cinco |

  Hasta que se verifique si la AMT revisa los remolcados por separado, la precarga **incluye** `SEMITRAILER` y `TRAILER` en la revisión técnica, porque olvidar un documento exigible es peor que un aviso de más; el usuario puede retirar las dos filas sin cambiar código. No es una regla de seguridad operativa: un documento solo alerta.

## `documents_company_document`
Documento de la empresa con su vigencia e historial de renovaciones (precarga: autorización de operación de la ANT para transporte por cuenta propia, vigencia de 10 años y renovable según `docs/PROJECT.md`). Una sola empresa: no hay tabla de empresas (**SUPUESTO**: si hubiera varias razones sociales, se añade `core_company` y una FK, cambio compatible).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `document_type_id` | `bigint` | NO | | FK simple a `documents_document_type` y FK compuesta con `document_level` |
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
  - `documents_company_document_type_fk`: `FOREIGN KEY (document_type_id, document_level) REFERENCES documents_document_type (id, level)` `RESTRICT` (FK compuesta, [`../README.md`](../README.md) § 9.2). Solo tipos de nivel empresa.
  - `documents_company_document_id_type_uniq`: `UNIQUE (id, document_type_id)`. Destino de las FK compuestas de la renovación y del vínculo de alerta.
  - `documents_company_document_renewal_fk`: `FOREIGN KEY (renewal_of_id, document_type_id) REFERENCES documents_company_document (id, document_type_id)` `RESTRICT`. **La renovación es del mismo tipo** (corrección del 2026-11-24: en la v1 lo validaba solo el servicio).
  - `documents_company_document_dates_chk`: `valid_until IS NULL OR valid_until >= valid_from`; `issued_on IS NULL OR issued_on <= valid_from`.
  - `documents_company_document_current_uniq`: `UNIQUE (document_type_id) WHERE superseded_at IS NULL AND voided_at IS NULL`. Un documento actual por tipo.
  - `documents_company_document_renewal_uniq`: `UNIQUE (renewal_of_id)`; `CHECK (renewal_of_id <> id)`.
  - Coherencia **[V]**.
- Índices:
  - `documents_company_document_expiry_idx` `(valid_until) WHERE superseded_at IS NULL AND voided_at IS NULL`: evaluador de "documentación pendiente" de la empresa.
  - `documents_company_document_history_idx` `(document_type_id, valid_from DESC)`: historial de renovaciones.
- Escaneos: `documents_company_document_attachment` (abajo).

## `documents_vehicle_document`
Documento legal de una unidad (motorizada o remolcada) con su vigencia e historial de renovaciones. Genérico: el tipo es un catálogo configurable; añadir un tipo no requiere migración.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT`. Unidad |
| `document_type_id` | `bigint` | NO | | FK simple y FK compuesta con `document_level` |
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
  - `documents_vehicle_document_id_vehicle_type_uniq`: `UNIQUE (id, vehicle_id, document_type_id)`. Destino de las FK compuestas de la renovación y del vínculo de alerta.
  - `documents_vehicle_document_renewal_fk`: `FOREIGN KEY (renewal_of_id, vehicle_id, document_type_id) REFERENCES documents_vehicle_document (id, vehicle_id, document_type_id)` `RESTRICT`. **La renovación es de la misma unidad y del mismo tipo** (corrección del 2026-11-24: en la v1 lo validaba solo el servicio).
  - `documents_vehicle_document_dates_chk`: `valid_until IS NULL OR valid_until >= valid_from`; `issued_on IS NULL OR issued_on <= valid_from`.
  - `documents_vehicle_document_current_uniq`: `UNIQUE (vehicle_id, document_type_id) WHERE superseded_at IS NULL AND voided_at IS NULL`. Un solo documento actual por tipo y unidad; las renovaciones quedan como historial.
  - `documents_vehicle_document_renewal_uniq`: `UNIQUE (renewal_of_id)`; `CHECK (renewal_of_id <> id)`.
  - Coherencia **[V]**.
  - Validaciones que cruzan tablas (servicio; [`../integrity.md`](../integrity.md) § 9): `valid_until` obligatorio si el tipo vence; el tipo aplica al tipo de la unidad (`documents_document_type_unit_type`); si el tipo exige adjunto, el documento tiene al menos uno no anulado (se comprueba antes de confirmar la transacción de alta o renovación).
- Índices:
  - `documents_vehicle_document_expiry_idx` `(valid_until) WHERE superseded_at IS NULL AND voided_at IS NULL`: evaluador de "documentación pendiente" (próximos a vencer y vencidos).
  - La única parcial sirve "documentos actuales de la unidad" en su ficha y la detección de documentos exigibles que faltan.
  - `documents_vehicle_document_history_idx` `(vehicle_id, document_type_id, valid_from DESC)`: historial de renovaciones.
- Escaneos: `documents_vehicle_document_attachment` (abajo).
- Campos específicos por tipo, si el usuario los pide: columnas comunes nulas (`issuer`, `document_number`) cubren los tipos precargados; si aparecen campos muy distintos, se valorará `attributes jsonb` validado por un esquema del tipo, antes que una tabla por tipo. **Pendiente (P30, `docs/PROJECT.md`)**: qué campos lleva cada documento.

## `documents_document_type_unit_type`
A qué tipos de unidad aplica cada tipo de documento de nivel unidad (configurable).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `document_type_id` | `bigint` | NO | | FK simple y FK compuesta con `document_level` |
| `document_level` | `varchar(10)` | NO | `'UNIT'` | Constante (`CHECK`), parte de la FK compuesta: solo tipos de nivel unidad |
| `unit_type_id` | `bigint` | NO | | FK `vehicles_unit_type` `RESTRICT` (hacia `vehicles`, app inferior) |

- Restricciones: `documents_document_type_unit_type_uniq`: `UNIQUE (document_type_id, unit_type_id)`; `documents_document_type_unit_type_type_fk` (FK compuesta, `RunSQL`): `(document_type_id, document_level) → documents_document_type (id, level)`.
- Índices: la única cubre `document_type_id`; `unit_type_id` con el índice de Django ("documentos exigibles a un semirremolque").
- Un tipo de nivel unidad sin filas no aplica a ninguna unidad (explícito, sin "vacío = todos").
- Precarga: ver `documents_document_type` (arriba).

## `documents_vehicle_document_requirement`
Excepción por unidad a la exigibilidad por defecto de un tipo de documento. Caso que la motiva: el certificado de operación del MTOP solo se exige si **esa** unidad (o su carga) excede la Tabla Nacional de Pesos y Dimensiones, cosa que el tipo de unidad no determina.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `vehicle_id` | `bigint` | NO | | FK `vehicles_vehicle` `RESTRICT` |
| `document_type_id` | `bigint` | NO | | FK simple y FK compuesta con `document_level` (`'UNIT'`) |
| `document_level` | `varchar(10)` | NO | `'UNIT'` | Constante (`CHECK`) |
| `is_required` | `boolean` | NO | | `true`: se exige aunque el tipo no sea obligatorio por defecto. `false`: no se exige aunque lo sea. Sin valor por defecto |
| `reason` | `text` | NO | | Motivo (p. ej. "PBV superior al de la Tabla para 3S3") |
| bloques **[T]** y **[A]** | | | | |

- Restricciones: `documents_vehicle_document_requirement_uniq`: `UNIQUE (vehicle_id, document_type_id)`; `..._reason_chk`: `char_length(btrim(reason)) > 0` (`reason` es `NOT NULL`, así que no hace falta el `IS NOT NULL`); `documents_vehicle_document_requirement_type_fk` (FK compuesta, `RunSQL`): `(document_type_id, document_level) → documents_document_type (id, level)`.
- Índices: la única cubre `vehicle_id` (ficha de la unidad y evaluador).
- Cada alta, cambio o baja se audita (cambia qué alertas genera la unidad).
- La aplicación puede **sugerir** la excepción del certificado MTOP cuando `gross_vehicle_weight_kg` supera `vehicles_axle_configuration.max_gross_weight_kg`, pero no la crea sola: el exceso depende también de dimensiones y carga, y la Tabla vigente está **a verificar** (P62).

### Qué documentos son exigibles a una unidad
Un tipo `T` es exigible a la unidad `U` si `T.level = 'UNIT'`, `T.is_active`, `T` aplica al tipo de `U` (`documents_document_type_unit_type`) y:
- hay excepción para `(U, T)` con `is_required = true`, o
- no hay excepción y `T.is_mandatory = true`.

Un tipo de nivel empresa es exigible si `is_active` e `is_mandatory`. Un documento exigible que falta o está vencido es "documentación pendiente" (sección 9): genera alerta y **nada más**.

## `documents_vehicle_document_attachment` y `documents_company_document_attachment`
Escaneos de los documentos de unidad y de empresa. Cada tabla es una subclase concreta del modelo abstracto de adjuntos de `core` (bloque **[ADJ]**: metadatos del archivo, `storage_key`, `sha256`, autor y anulación; [`../README.md`](../README.md) § 7) más **una FK `NOT NULL`** a su dueño. Sin arco.

| Tabla | Columna propia | Tipo | Nulo | Notas |
|---|---|---|---|---|
| `documents_vehicle_document_attachment` | `vehicle_document_id` | `bigint` | NO | FK `documents_vehicle_document` `RESTRICT` |
| `documents_company_document_attachment` | `company_document_id` | `bigint` | NO | FK `documents_company_document` `RESTRICT` |

- Restricciones: las del bloque **[ADJ]**, con el prefijo de la tabla (`documents_vehicle_document_attachment_storage_key_uniq`, `..._size_chk`, `..._sha256_chk`, `..._kind_chk`, coherencia **[V]**).
- Índices: el de la FK de dueño (Django): "escaneos de este documento", la única consulta.
- Anular el único adjunto de un documento cuyo tipo exige adjunto lo impide el servicio (cruza tablas).

## `documents_document_type_alert_threshold`
Umbrales de la regla `DOCUMENT_PENDING` propios de un tipo de documento ("antelación de las alertas" del catálogo de documentos, `docs/PROJECT.md`). Sustituye a la columna `document_type_id` que la v1 tenía en el umbral del motor de alertas (FK de `alerts` hacia `documents`, ISSUE-009).

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `document_type_id` | `bigint` | NO | | FK `documents_document_type` `RESTRICT` |
| `threshold_id` | `bigint` | NO | | FK simple a `alerts_alert_rule_threshold` `RESTRICT` y FK compuesta con `stage_code` |
| `stage_code` | `varchar(20)` | NO | | Copia del nivel del umbral, garantizada por la FK compuesta |
| bloques **[T]** y **[A]** | | | | |

- Restricciones:
  - `documents_document_type_alert_threshold_threshold_uniq`: `UNIQUE (threshold_id)`. Un umbral es general o de un solo tipo.
  - `documents_document_type_alert_threshold_stage_fk`: `FOREIGN KEY (threshold_id, stage_code) REFERENCES alerts_alert_rule_threshold (id, stage_code)` `RESTRICT` (FK compuesta).
  - `documents_document_type_alert_threshold_stage_uniq`: `UNIQUE (document_type_id, stage_code)`. Un tipo de documento no declara dos veces el mismo nivel.
  - Que el umbral sea de la regla `DOCUMENT_PENDING` cruza apps: servicio de configuración de `documents`.
- Índices: la única por tipo y nivel cubre `document_type_id`.
- Semántica para el evaluador: un tipo con filas aquí usa solo esos umbrales; uno sin filas usa los umbrales generales de la regla (los que no aparecen en esta tabla).

## `documents_alert_link`
Vínculo entre una alerta `DOCUMENT_PENDING` (`alerts_alert`, [`08-notifications.md`](08-notifications.md)) y el documento, el tipo y la unidad a los que se refiere. El motor de alertas no conoce los documentos: el vínculo vive en esta app.

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `alert_id` | `bigint` | NO | | FK `alerts_alert` `RESTRICT` |
| `document_type_id` | `bigint` | NO | | FK `documents_document_type` `RESTRICT`. Tipo del documento vencido, por vencer **o que falta** (cuando falta no hay fila de documento a la que apuntar) |
| `vehicle_id` | `bigint` | SÍ | | FK `vehicles_vehicle` `RESTRICT`. Unidad, en documentos de nivel unidad (también cuando el documento falta) |
| `vehicle_document_id` | `bigint` | SÍ | | FK `documents_vehicle_document` `RESTRICT` |
| `company_document_id` | `bigint` | SÍ | | FK `documents_company_document` `RESTRICT` |

- Restricciones:
  - `documents_alert_link_alert_uniq`: `UNIQUE (alert_id)`.
  - `documents_alert_link_subject_chk`: `num_nonnulls(vehicle_document_id, company_document_id) <= 1 AND (company_document_id IS NULL OR vehicle_id IS NULL) AND (vehicle_document_id IS NULL OR vehicle_id IS NOT NULL)`. Cuatro casos válidos: documento de unidad (unidad + documento), documento de unidad que falta (unidad sin documento), documento de empresa (documento sin unidad) y documento de empresa que falta (solo el tipo).
  - `documents_alert_link_vehicle_document_fk`: `FOREIGN KEY (vehicle_document_id, vehicle_id, document_type_id) REFERENCES documents_vehicle_document (id, vehicle_id, document_type_id)` `RESTRICT` (FK compuesta; con `vehicle_document_id` nulo no se comprueba). El documento es de esa unidad y de ese tipo.
  - `documents_alert_link_company_document_fk`: `FOREIGN KEY (company_document_id, document_type_id) REFERENCES documents_company_document (id, document_type_id)` `RESTRICT`.
- Índices: `documents_alert_link_vehicle_idx` `(vehicle_id) WHERE vehicle_id IS NOT NULL`: alertas de documentos de la unidad en su ficha; `documents_alert_link_company_idx` `(document_type_id) WHERE vehicle_id IS NULL`: alertas de la documentación de la empresa (panel del administrador). Las FK de documento llevan el índice de Django.
- Tabla **de solo inserción** (tipo 2, [`../integrity.md`](../integrity.md) § 5.1): sin `UPDATE` ni `DELETE`; `fleet_app` solo tiene `INSERT` y `SELECT`.
