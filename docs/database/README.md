# Base de datos — índice y decisiones transversales

> **Dueño**: `database-engineer`. **Estado**: propuesta v1 de la Fase 1 (TASK-004), fechada el 2026-11-16, ampliada el 2026-11-24 (ISSUE-007) con las decisiones del usuario `CHANGE:docs-sppat-en-lugar-de-soat`, `CHANGE:p34-p18-docs-legales-offline` y `CHANGE:flota-quito-remolques` (flota mixta con tipos de unidad, peso y configuración del MTOP, historial de enganche y kilometraje derivado de las unidades remolcadas, categorías y puntos de licencia ANT, y documentos de empresa y de unidad) y corregida el 2026-11-25 (ISSUE-008, ISSUE-009 y alineación con el mapa de módulos de TASK-001). Todavía no hay migraciones ni código.
> **Alineación con TASK-001**: apps, prefijos, ubicación de los catálogos, vínculos entre módulos y objetos creados por `RunSQL` siguen `docs/ARCHITECTURE.md` y `.claude/rules/stack/database.md` de TASK-001 (commit `650b1a1`, pendientes de aprobación del usuario al integrar TASK-001). Si cambian al aprobarse, este diseño se reconcilia en una v2. Cada apartado indica si es **FIRME** o si **depende de una respuesta** (marcado **SUPUESTO (pendiente de confirmar, Pnn)**).
> **Fuentes**: `docs/SPEC_ORIGINAL.md` (manda), `docs/PROJECT.md`, `docs/ROADMAP.md`, las decisiones del usuario registradas en `project-management/APPROVALS.md` y las preguntas de la sección 7 de `project-management/tasks/TASK-002.md` (fuente única de preguntas). Las preguntas que surgen del diseño de datos llevan el prefijo DB-n y citan su Pn equivalente ([`open-questions.md`](open-questions.md)).

## Documentos
| Documento | Contenido |
|---|---|
| [`er-model.md`](er-model.md) | Diagrama general y diagramas por dominio (Mermaid `erDiagram`); relaciones y cardinalidades explicadas |
| [`tables/`](tables/) | Diccionario de datos: una ficha por tabla con columnas, tipos, nulabilidad, valores por defecto, claves, `ON DELETE`, `UNIQUE`, `CHECK` e índices justificados |
| [`integrity.md`](integrity.md) | Cómo garantiza la base de datos (y no solo la aplicación) las reglas de integridad de la especificación |
| [`open-questions.md`](open-questions.md) | Supuestos y preguntas que condicionan el esquema, con su número P |

Fichas del diccionario de datos, por dominio:

| Nº | Dominio | Archivo | App Django | Tablas |
|---|---|---|---|---|
| 1 | Usuarios, roles y permisos | [`tables/01-users.md`](tables/01-users.md) | `users` (+ `auth` de Django) | 6 |
| 2 | Unidades (vehículos), estados, retenciones y kilometraje | [`tables/02-vehicles.md`](tables/02-vehicles.md) | `vehicles` | 6 |
| 3 | Mantenimiento, planes y garantías | [`tables/03-maintenance.md`](tables/03-maintenance.md) | `maintenance` | 8 |
| 4 | Llantas | [`tables/04-tires.md`](tables/04-tires.md) | `tires` | 7 |
| 5 | Inspecciones y plantillas | [`tables/05-inspections.md`](tables/05-inspections.md) | `inspections` | 10 |
| 6 | Conductores, licencias y puntos | [`tables/06-drivers.md`](tables/06-drivers.md) | `drivers` | 7 |
| 7 | Asignaciones, correspondencia de categorías y novedades | [`tables/07-assignments.md`](tables/07-assignments.md) | `assignments`, `incidents` | 4 |
| 8 | Alertas y notificaciones | [`tables/08-notifications.md`](tables/08-notifications.md) | `alerts`, `notifications` | 5 |
| 9 | Auditoría | [`tables/09-audit.md`](tables/09-audit.md) | `audit` | 1 |
| 10 | Documentos de empresa y de unidad | [`tables/10-documents.md`](tables/10-documents.md) | `documents` | 9 |
| 11 | Catálogos (bloque [C]) y parámetros | [`tables/11-catalogs.md`](tables/11-catalogs.md) | cada catálogo en su app (`vehicles`, `maintenance`, `tires`, `drivers`, `incidents`) + `core` | 13 |
| 12 | Enganche y kilometraje de unidades remolcadas | [`tables/12-coupling.md`](tables/12-coupling.md) | `vehicles` | 1 |
| | **Total** | | | **77, sin vistas** |

Cambios del 2026-11-24 (ISSUE-007): **nuevas** `vehicles_unit_type`, `vehicles_axle_configuration`, `vehicles_unit_type_coupling_rule`, `vehicles_coupling`, `drivers_license_points_record`, `documents_company_document`, `documents_document_type_unit_type`, `documents_vehicle_document_requirement` y la correspondencia de categorías (hoy `assignments_license_category_rule`); **cambiadas** `vehicles_vehicle` (tipo, peso, configuración, fuente del kilometraje; sin `required_license_category_id`), `vehicles_odometer_reading` (fuentes de enganche), `drivers_driver_license` (`renewal_of_id`), `drivers_license_category` y `documents_document_type` (precarga y nivel), `documents_vehicle_document`, `alerts_alert_rule`, `alerts_alert_rule_threshold`, `alerts_alert`, `tires_tire_position_layout`, `inspections_template`.

Cambios del 2026-11-25 (ISSUE-008, ISSUE-009 y mapa de módulos de TASK-001):
- **Prefijos**: `notifications_alert*` pasa a `alerts_alert`, `alerts_alert_rule` y `alerts_alert_rule_threshold`; `drivers_license_category_rule` pasa a `assignments_license_category_rule`. No hay app `catalogs` (§ 15).
- **Nuevas** (vínculos en el módulo del dominio): `vehicles_alert_link`, `maintenance_alert_link`, `tires_alert_link`, `inspections_alert_link`, `drivers_alert_link`, `documents_alert_link`; `maintenance_attachment`, `inspections_photo`, `drivers_driver_license_attachment`, `drivers_license_points_record_attachment`, `documents_vehicle_document_attachment`, `documents_company_document_attachment`, `incidents_attachment`; `inspections_inspection_hold`; `tires_vehicle_tire_layout`; `documents_document_type_alert_threshold`.
- **Retiradas**: la tabla con arco de nueve FK `documents_attachment` y la vista `vehicles_unit_odometer` (sustituida por el selector `with_unit_km`, [`tables/12-coupling.md`](tables/12-coupling.md)).
- **Columnas retiradas** por apuntar hacia un módulo superior o del mismo nivel: las FK por dominio de `alerts_alert` y `alerts_alert_rule_threshold.document_type_id`; `vehicles_vehicle.tire_layout_id`; `vehicles_vehicle_status_change.assignment_id` y `maintenance_record_id`; `vehicles_vehicle_hold.inspection_id`, `inspection_answer_id` e `incident_id`; `inspections_inspection.assignment_id` y `driver_id`; `incidents_incident.assignment_id`, `inspection_id`, `maintenance_record_id` y `driver_id`; `tires_tire_event.provider_id`. Su sustituto se indica en cada ficha.
- **Restricciones**: los `CHECK` de "texto no vacío" sobre columnas nulas exigen `IS NOT NULL` (§ 6); se retira `CHECK (hitch_position = 1)` (P55); nuevas FK compuestas para la renovación de licencia, el registro de puntos, las tareas de mantenimiento y las inspecciones de la asignación.
- **Kilometraje, disparadores y privilegios** (ISSUE-021 y regla de stack final de TASK-001, commit `650b1a1`): el disparador tipo 3 pasa a dos funciones y tres disparadores, con `current_odometer_km` **recalculado** como la última lectura vigente en orden de registro también al anular (§ 9.3, [`integrity.md`](integrity.md) § 3); `UPDATE` por columnas de `fleet_app` en `vehicles_vehicle` y `vehicles_odometer_reading` y rol `fleet_odometer_writer` (§ 9.5); tablas de solo inserción con el tipo 2 ([`integrity.md`](integrity.md) § 5.1); congelación de plantillas publicadas con el tipo 5; nuevo índice `vehicles_odometer_reading_vehicle_order_idx` (§ 12).

## Migraciones
No hay migraciones todavía: la Fase 1 es solo diseño. Cuando se escriban (a partir de la Fase 3, con migraciones de Django según la sección 13), cada una se documentará aquí con: qué cambia, en qué tarea, cómo se revierte o por qué es irreversible.

| Migración | Tarea | Qué cambia | Reversión |
|---|---|---|---|
| _(ninguna)_ | | | |

Orden de creación previsto, alineado con el roadmap aprobado (C1 y C2). Como toda FK apunta a la propia app o a una inferior (§ 15), cada tabla se crea en el hito en que ya existen las tablas a las que apunta; no hace falta añadir más tarde FK nulas hacia tablas futuras.

| Hito | Tablas que se crean |
|---|---|
| MILESTONE-02 (infraestructura) | Ninguna de negocio. Extensión `btree_gist` y roles de base de datos separados (`database.md` § 1, `src/database/initdb/`) |
| MILESTONE-03 (usuarios y vehículos) | `core_setting` y modelos abstractos de `core`; `audit_log` (C1); dominio 1; dominio 2 sin `vehicles_alert_link`; catálogos de `vehicles` con su precarga; dominio 12 (`vehicles_coupling`) |
| MILESTONE-04 (mantenimiento y llantas) | `alerts_alert_rule`, `alerts_alert_rule_threshold`, `alerts_alert`, `notifications_notification` con canal `IN_APP` (C2); `vehicles_alert_link`; dominios 3 y 4 con sus catálogos, adjuntos y vínculos de alerta |
| MILESTONE-05 (conductores, inspecciones y documentos) | Dominio 6 con sus catálogos (precarga de categorías); dominio 5; dominio 10 (`CHANGE:p34-p18-docs-legales-offline`); `incidents_*` (si P21 lo confirma); app `assignments` con `assignments_license_category_rule` (sin precarga hasta P7) |
| MILESTONE-06 (asignaciones) | `assignments_assignment` (y `assignments_assignment_incident` si P21 o P54 lo piden) |
| MILESTONE-07 (reportes y alertas) | `notifications_alert_rule_recipient` (P23), ampliaciones de auditoría (retención, P26) |

---

## Decisiones de diseño transversales

### 1. Clave primaria — FIRME
- Todas las tablas propias usan `id bigint GENERATED BY DEFAULT AS IDENTITY`, que es lo que genera Django con `DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"` sobre PostgreSQL.
- **Por qué no UUID**: hay una sola base de datos local, sin réplicas que generen claves ni fusión de datos entre sedes. `bigint` ocupa la mitad, indexa mejor (inserciones secuenciales) y es lo nativo en Django. La enumeración de identificadores no es un riesgo de seguridad si la autorización se comprueba por recurso en el servidor (`security-policy.md`, IDOR).
- **Excepciones**: `core_setting` usa `key` como clave natural; los adjuntos guardan además un `storage_key uuid` que da nombre al archivo en disco, para no exponer ni la clave numérica ni el nombre original del archivo en el sistema de ficheros; inspecciones y fotos llevan un `client_request_id uuid` para el reenvío idempotente, único **por actor** (`UNIQUE (performed_by_id, client_request_id)` y `UNIQUE (uploaded_by_id, client_request_id)`), según `.claude/rules/stack/database.md` § 1 (Identificadores).
- Las tablas de Django (`auth_group`, `auth_permission`, `django_content_type`) conservan sus claves `integer`; las referencias a ellas usan `integer`.

### 2. Convención de nombres — FIRME (`database.md` § 5)
- **Tablas**: `<app>_<entidad_en_snake_case_singular>`, fijado con `Meta.db_table` (p. ej. `vehicles_odometer_reading`). Conserva el prefijo de app que usa Django, lo que evita choques con `auth_*` y `django_*`, pero separa las palabras con guion bajo. Si el nombre de la entidad ya empieza por el de la app, no se repite: `maintenance_record` (no `maintenance_maintenance_record`), `audit_log`. Prefijos: `core_`, `audit_`, `users_`, `alerts_`, `notifications_`, `vehicles_`, `documents_`, `drivers_`, `maintenance_`, `tires_`, `inspections_`, `incidents_`, `assignments_`.
- **Columnas**: `snake_case` en inglés. Claves foráneas `<rol>_id` (lo que crea Django para un campo `<rol>`), p. ej. `authorized_by_id`. Sufijo de unidad cuando la hay: `_km`, `_kg`, `_percent`, `_days`. `*_on` para `date`, `*_at` para `timestamptz`.
- **Restricciones e índices**: nombres explícitos, máximo 63 caracteres (límite de PostgreSQL), con sufijo de tipo: `_uniq`, `_chk`, `_excl`, `_idx`, `_fk`. Disparadores: función `<tabla>_<regla>_fn` y disparador `<tabla>_<regla>_trg`.
- **Valores codificados** (estados, tipos): mayúsculas en inglés (`AVAILABLE`, `SAFETY_SUSPENDED`). La etiqueta en español la pone la aplicación.

### 3. Marcas de tiempo y zona horaria — FIRME
- Todo instante se guarda en `timestamptz` (Django `USE_TZ = True`): PostgreSQL lo almacena en UTC y lo devuelve en la zona de la sesión. La zona de presentación es `America/Guayaquil` (`TIME_ZONE`).
- Las fechas sin hora (vencimiento de licencia, adquisición, inicio y fin de garantía, vigencia de documentos) son `date`. **Regla**: un `date` de vencimiento se interpreta en la fecha local de `America/Guayaquil`; "hoy" se calcula en esa zona, nunca en UTC (a las 19:00 de Ecuador ya es el día siguiente en UTC). Qué pasa el mismo día del vencimiento es P60.
- Columnas estándar de trazabilidad (bloque **[T]**): `created_at timestamptz NOT NULL DEFAULT now()` y `updated_at timestamptz NOT NULL DEFAULT now()`. El valor por defecto de base de datos (Django `db_default`) garantiza la marca aunque la fila no la escriba el ORM.
- No tienen `updated_at` las tablas cuyas filas no se editan después de escribirse, salvo para anularlas o confirmarlas: las **tablas de solo inserción** en sentido estricto (auditoría, enmiendas, cambios de estado y vínculos; [`integrity.md`](integrity.md) § 5.1) y los historiales con **[V]** que solo se anulan (lecturas de kilometraje, eventos de llantas). Solo las primeras son "de solo inserción" a efectos de `database.md` § 1 (tipo 2 de disparador y privilegios `INSERT`/`SELECT`).

### 4. Importes monetarios y cantidades — FIRME
- Moneda única: dólar estadounidense (USD). No se guarda columna de moneda (KISS); si algún día hubiera otra, se añade como cambio compatible.
- Importes: `numeric(12,2)` (hasta 9.999.999.999,99 USD). **Nunca** `real` ni `double precision`. `CHECK (importe >= 0)`.
- IVA: los costos de mantenimiento se guardan desglosados (`labor_cost`, `parts_cost`, `tax_amount`) y el total es una columna generada; si el IVA se registra o no, y si los costos se capturan con o sin IVA, es **SUPUESTO (pendiente de confirmar, P12; DB-3)**: `tax_amount` es nulo mientras no se decida.
- Kilometraje: `integer` en kilómetros enteros (la especificación no pide decimales); el kilometraje derivado que calcula el selector es `bigint` (suma) y se guarda como `integer` en las instantáneas. Porcentajes: `numeric(5,2)`. Cantidades de repuestos: `numeric(10,2)`. Peso y capacidad de carga: `numeric(10,2)` en kilogramos (**SUPUESTO**, DB-2 ↔ P35).

### 5. Enumeraciones frente a tablas de catálogo — FIRME
| Criterio | Representación | Ejemplos |
|---|---|---|
| El valor gobierna lógica del código (transiciones, bloqueos, cálculos) y añadir uno exige programar | `varchar(n)` + `CHECK (col IN (...))` (Django `TextChoices`) | estado del vehículo, estado de asignación, resultado de inspección, unidad de un umbral |
| La lista la mantiene el usuario y el código no ramifica por valor | Tabla de catálogo con FK `ON DELETE RESTRICT` y `is_active` | marca, modelo, tipo de unidad, configuración del MTOP, tipo de mantenimiento, taller, categoría de licencia, tipo de documento, motivo de retiro de llanta |
| El catálogo es configurable, pero un atributo suyo gobierna lógica | Catálogo con una columna booleana o codificada que el código sí lee, protegida por FK compuesta cuando otra tabla depende de ella | `vehicles_unit_type.is_motorized`, `documents_document_type.level` |
| Un módulo inferior guarda un código que define un módulo superior | `varchar` con `CHECK` **solo de formato**; la lista la declara el código del módulo dueño | `alerts_alert_rule.code`, `alerts_alert.subject_type`, `audit_log.action` |
| Escala ordinal fija | `smallint` + `CHECK BETWEEN` (Django `IntegerChoices`) | prioridad de alerta 1 a 5 |

- **No se usan tipos `ENUM` nativos de PostgreSQL**: Django no los gestiona y alterarlos en migraciones es incómodo y no siempre transaccional.
- Un valor de catálogo nunca se borra si está referenciado (FK `RESTRICT`): se desactiva (`is_active = false`). Así el historial conserva su significado.
- **Cada catálogo vive en la app dueña de su significado** (no hay app `catalogs`; `docs/ARCHITECTURE.md`, "Dónde viven los catálogos"). Índice de ubicación: [`tables/11-catalogs.md`](tables/11-catalogs.md).
- Bloque estándar de catálogo (**[C]**), escrito una vez como **modelo abstracto de `core`**: `id`, `code varchar(40) NOT NULL` (único sin distinguir mayúsculas), `name varchar(120) NOT NULL` (único sin distinguir mayúsculas), `description text NULL`, `is_active boolean NOT NULL DEFAULT true`, `sort_order smallint NOT NULL DEFAULT 0`, más **[T]**.

### 6. Anulación lógica, autoría y `CHECK` con columnas nulas — FIRME en el mecanismo; alcance a confirmar
- Bloque **[A]** (autoría): `created_by_id` y `updated_by_id`, `bigint NULL`, FK a `users_user` `ON DELETE RESTRICT`. Nulos solo cuando la fila la crea un proceso del sistema (p. ej. el evaluador de alertas). Lo declara un modelo abstracto de `core` con referencia a `AUTH_USER_MODEL`; la FK la tiene cada tabla concreta, que está en una app superior a `users`.
- **Columnas de actor** (todas: las de **[A]**, **[V]** y **[ADJ]**, `audit_log.actor_id` y las propias de cada tabla, como `authorized_by_id`, `performed_by_id`, `recorded_by_id`, `released_by_id`…): son la excepción única y cerrada a la dirección de las FK (`docs/ARCHITECTURE.md` §Reglas de dependencia, regla 5). Se declaran con `settings.AUTH_USER_MODEL` y `on_delete=PROTECT` (en las fichas, "FK `users_user` `RESTRICT`"), sin importar `users`. Ninguna otra FK del esquema apunta hacia arriba. La auditoría añade `actor_username` `NOT NULL` con el `CHECK` en los dos sentidos de [`tables/09-audit.md`](tables/09-audit.md).
- Bloque **[V]** (anulación lógica): `voided_at timestamptz NULL`, `voided_by_id bigint NULL` (FK a `users_user`, `RESTRICT`), `void_reason text NULL`, con `CHECK` de coherencia `<tabla>_void_chk` "las tres nulas o las tres informadas y motivo no vacío":
  `(voided_at IS NULL AND voided_by_id IS NULL AND void_reason IS NULL) OR (voided_at IS NOT NULL AND voided_by_id IS NOT NULL AND void_reason IS NOT NULL AND char_length(btrim(void_reason)) > 0)`.
- **Regla para todo el esquema (ISSUE-008)**: en un `CHECK`, un resultado `NULL` cuenta como cumplido, y `char_length(btrim(NULL))` es `NULL`. Por eso todo `CHECK` que exige un texto no vacío sobre una columna que admite nulos lleva el `col IS NOT NULL AND ...` explícito. Revisión completa del 2026-11-25:
  - corregidos: bloque **[V]** (todas las tablas protegidas), `vehicles_odometer_reading_correction_chk`, `vehicles_vehicle_hold_release_chk`, `drivers_license_points_record_source_chk` y `assignments_assignment_cancel_chk` (exigía `cancellation_reason IS NOT NULL` pero admitía un texto en blanco);
  - correctos tal como están, porque la columna es `NOT NULL`: `vehicles_vehicle_hold_reason_chk`, `inspections_amendment_reason_chk`, `documents_vehicle_document_requirement_reason_chk`;
  - correctos porque el nulo **debe** pasar: comparaciones sobre columnas opcionales (`renewal_of_id <> id`, `end_odometer_km >= start_odometer_km`, rangos de combustible, `from_status IN (...)` en el alta), que solo se comprueban cuando hay valor;
  - FK compuestas con columnas nulas: con `MATCH SIMPLE` (el de PostgreSQL) no se comprueban si **alguna** columna es nula. En todas las de este diseño, la columna que puede ser nula es la que hace opcional la relación, y las demás son `NOT NULL` o las exige un `CHECK` (p. ej. `documents_alert_link_subject_chk`).
  Cada restricción de este tipo lleva una prueba que inserta el caso nulo (`database.md` § 4).
- Las restricciones `UNIQUE` y de exclusión que expresan reglas de negocio son **parciales** (`WHERE voided_at IS NULL`): un registro anulado no ocupa el hueco del válido.
- Tablas protegidas contra el borrado físico: las que exige la sección 12 (mantenimientos, inspecciones, asignaciones, lecturas de kilometraje) y, por la misma razón de trazabilidad, sus tablas hijas y los historiales (montajes y eventos de llantas, cambios de estado y retenciones de la unidad, enganches, licencias y puntos, documentos de empresa y de unidad, adjuntos, vínculos de alerta y de retención, alertas, auditoría). La lista completa y el mecanismo están en [`integrity.md`](integrity.md) § 5.1: **esa lista es la de "tablas protegidas"** a efectos de `.claude/rules/stack/database.md` § 1 (Roles): el rol de ejecución no tiene `DELETE` sobre ellas. Las protegidas con anulación llevan el anti-`DELETE` y el anti-`TRUNCATE` del disparador tipo 1; las **de solo inserción** (`audit_log`, `inspections_amendment`, `vehicles_vehicle_status_change`, los seis `<app>_alert_link` e `inspections_inspection_hold`) llevan el tipo 2 en su lugar, no tienen **[V]** y el rol de ejecución solo tiene `INSERT` y `SELECT`. Sobre las tablas no protegidas el rol de ejecución recibe `DELETE` en la migración que las crea; sobre ninguna tabla recibe `TRUNCATE`.
- **Gestor por defecto sin filtrar** (`database.md` § 1): `objects` devuelve todas las filas, también las anuladas; los selectores filtran siempre con métodos explícitos (`.active()`, `.voided()`).
- Los usuarios tampoco se borran: se desactivan (`is_active = false`), porque la auditoría y la autoría los referencian.

### 7. Adjuntos y fotografías — FIRME en el principio; detalle pendiente (P59)
- **Metadatos en la base, archivo en volumen**: el binario vive en el volumen `media`, fuera de la raíz web, y se sirve solo a través de un endpoint que comprueba permisos (`X-Accel-Redirect`, ARCHITECTURE). Nada de `bytea` en la base: inflaría los respaldos y la memoria compartida.
- **Modelo abstracto de `core` y una tabla concreta por dueño** (`docs/ARCHITECTURE.md`, "Vínculos entre módulos"; ISSUE-009). El bloque **[ADJ]** lo declara el modelo abstracto:

| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `storage_key` | `uuid` | NO | | Nombre del archivo en el volumen (ruta derivada, p. ej. `ab/cd/<uuid>`). Generado por la aplicación |
| `original_filename` | `varchar(255)` | NO | | Nombre original (solo para mostrar y descargar; nunca se usa como ruta) |
| `content_type` | `varchar(100)` | NO | | Tipo MIME comprobado en el servidor (no el que declara el cliente) |
| `size_bytes` | `bigint` | NO | | |
| `sha256` | `char(64)` | NO | | Huella en hexadecimal: integridad tras restaurar y detección de duplicados |
| `description` | `varchar(255)` | SÍ | | |
| `uploaded_by_id` | `bigint` | NO | | FK `users_user` `RESTRICT` |
| `uploaded_at` | `timestamptz` | NO | `now()` | |
| bloque **[V]** | | | | |

  Restricciones comunes (nombre con el prefijo de cada tabla): `<tabla>_storage_key_uniq` `UNIQUE (storage_key)`; `<tabla>_size_chk` `size_bytes > 0` (el máximo lo fija la configuración, P59); `<tabla>_sha256_chk` `sha256 ~ '^[0-9a-f]{64}$'`; `<tabla>_void_chk`. El tipo de archivo (factura, foto, escaneo) lo da la tabla en que está, así que no hay columna `kind`.
- Cada tabla concreta añade **una FK `NOT NULL`** a su dueño, sin arco: `maintenance_attachment`, `inspections_photo`, `drivers_driver_license_attachment`, `drivers_license_points_record_attachment`, `documents_vehicle_document_attachment`, `documents_company_document_attachment`, `incidents_attachment`. Un dueño nuevo es una tabla nueva en su módulo, sin migrar las demás.
- **Alternativas descartadas** (ARCHITECTURE): la tabla central con arco de FK nulas de la v1 (apuntaba desde un módulo inferior a todos los superiores); una tabla central en `core` con tablas de unión (la exclusividad "un adjunto, un dueño" dejaría de ser declarativa).
- **Integridad tras restaurar** (P28): una consulta recorre las tablas concretas que derivan del modelo abstracto (registro de subclases de `core`) y comprueba que cada `storage_key` existe en `media` y su `sha256` coincide. Base y volumen se respaldan juntos.
- Formatos admitidos, tamaño máximo, obligatoriedad de fotos y retención: **pendiente (P59, P18)**; no se fijan en el esquema.

### 8. Configuración sin valores fijos — FIRME
- Ningún intervalo, umbral ni porcentaje de la especificación (10.000 km, 5.000 km, 40.000 km, 75 %, 90 %, 6/3/1 meses) aparece como `DEFAULT` en el esquema. Las columnas de configuración son `NOT NULL` **sin valor por defecto** cuando el dato es obligatorio, para que quien configura tenga que decidirlo; los valores iniciales los carga una migración de datos o la pantalla de configuración con valores **que aporte el usuario** (sección 17.3).
- Los parámetros globales escalares (p. ej. definición de "semana" de inspección, P16) van en `core_setting`, con clave documentada y valor validado por la aplicación.

### 9. Integridad en dos capas — FIRME (`database.md` § 1 de TASK-001)
La sección 2 pide validaciones "tanto a nivel de aplicación como de base de datos". Cada regla se clasifica en [`integrity.md`](integrity.md) según cómo la garantiza la base.

#### 9.1 Capas
| Capa | Mecanismo | Cómo se crea |
|---|---|---|
| Declarativa, nativa de Django | `NOT NULL`, FK, `UNIQUE` (también parcial y por expresión), `CHECK`, `ExclusionConstraint` (`django.contrib.postgres`), columnas generadas | `Meta.constraints`, `GeneratedField`; **no** van por `RunSQL` |
| Declarativa, fuera de Django | Claves foráneas compuestas (§ 9.2) | `migrations.RunSQL` |
| Procedimental | Exactamente los cinco tipos de disparador de § 9.3 | `migrations.RunSQL` |
| Privilegios | Roles y privilegios de `.claude/rules/stack/database.md` § 1 (Roles); su aplicación a este esquema, en § 9.5. Son la primera barrera; los disparadores, la segunda | `src/database/initdb/` (roles y privilegios por defecto, Fase 2, con `devops-engineer`); `DELETE` de las no protegidas, retirada de `UPDATE` en las de solo inserción y `UPDATE` por columnas de `vehicles_vehicle` y `vehicles_odometer_reading`, en la migración que crea cada tabla o columna (`RunSQL` con `reverse_sql`) |
| Servicio | Reglas que cruzan tablas o dependen de decisiones del usuario | `services` de cada app, con `select_for_update` |

No hay vistas: el kilometraje derivado es un selector ([`tables/12-coupling.md`](tables/12-coupling.md)). Una vista solo se añadiría con justificación escrita (consulta que el ORM no puede expresar o SQL crudo de `reports`). No se usa `django-pgtrigger` ni otra dependencia para disparadores.

#### 9.2 Claves foráneas compuestas
Django 6.1 no crea FK de varias columnas. Condiciones (`database.md` § 1), comunes a todas las de este diseño:
- El modelo declara la **FK simple** de Django (para navegar con el ORM y para que el autodetector la conozca) y, en el modelo destino, el **`UniqueConstraint`** sobre las columnas referenciadas (`(id, is_motorized)`, `(id, unit_type_id)`, `(id, level)`, `(id, driver_id)`…).
- Solo la FK compuesta va en `RunSQL`, en la misma migración que crea la tabla origen o en la siguiente, con **nombre explícito** `<tabla>_<columnas>_fk` (≤ 63 caracteres), `ON DELETE RESTRICT` y `ON UPDATE RESTRICT`, y **`reverse_sql`** que la elimina.
- **Sin `DEFERRABLE`**: la violación aparece en la sentencia que la causa (SQLSTATE `23503`) y el servicio la traduce por el nombre de la restricción. Ningún caso de este diseño necesita diferirla (no hay inserciones circulares en una transacción); si apareciera, se justificaría en la ficha.
- **Prueba de presencia** por app: consulta `pg_constraint` con la lista de nombres que la app declara, **tanto las FK compuestas (`contype = 'f'`) como las `UniqueConstraint` de destino (`contype = 'u'`)**, y falla si alguna falta; más una prueba de comportamiento que inserta el caso prohibido.
- Dos fines con la misma técnica (`database.md` § 1, punto 1): **tipo** (la fila origen lleva una copia de un atributo del destino que gobierna lógica) y **pertenencia** (la fila referenciada es del mismo padre que la fila origen). En los dos, el destino declara en `Meta.constraints` un `UniqueConstraint` con nombre explícito sobre `(id, <columna>)`, aunque sea redundante como clave: PostgreSQL exige una restricción única exacta como destino de una FK.

| FK compuesta (origen) | Fin | Destino: `UniqueConstraint` con nombre |
|---|---|---|
| `vehicles_vehicle_unit_type_fk`, `vehicles_unit_type_coupling_rule_towing_fk`, `..._towed_fk` | tipo | `vehicles_unit_type_motorized_uniq` `(id, is_motorized)` |
| `vehicles_coupling_towing_fk`, `..._towed_fk` | tipo | `vehicles_vehicle_id_unit_type_uniq` `(id, unit_type_id)` |
| `vehicles_coupling_rule_fk` | tipo | `vehicles_unit_type_coupling_rule_pair_uniq` `(towing_unit_type_id, towed_unit_type_id)` |
| `documents_company_document_type_fk`, `documents_vehicle_document_type_fk`, `documents_document_type_unit_type_type_fk`, `documents_vehicle_document_requirement_type_fk` | tipo | `documents_document_type_level_uniq` `(id, level)` |
| `documents_document_type_alert_threshold_stage_fk` | tipo | `alerts_alert_rule_threshold_id_stage_uniq` `(id, stage_code)` |
| `maintenance_record_item_plan_item_type_fk` | pertenencia (la tarea es del tipo de la tarea del plan) | `maintenance_plan_item_id_type_uniq` `(id, maintenance_type_id)` |
| `inspections_photo_answer_fk`, `inspections_inspection_hold_answer_fk` | pertenencia (el elemento es de la misma inspección) | `inspections_inspection_answer_id_inspection_uniq` `(id, inspection_id)` |
| `drivers_driver_license_renewal_fk`, `drivers_license_points_record_license_fk`, `drivers_alert_link_license_fk` | pertenencia (la licencia es del mismo conductor) | `drivers_driver_license_id_driver_uniq` `(id, driver_id)` |
| `assignments_assignment_delivery_inspection_fk`, `..._return_inspection_fk` | pertenencia (la inspección es de la unidad de la asignación) y tipo (propósito) | `inspections_inspection_id_vehicle_purpose_uniq` `(id, vehicle_id, purpose)` |
| `documents_company_document_renewal_fk`, `documents_alert_link_company_document_fk` | pertenencia (mismo tipo de documento) | `documents_company_document_id_type_uniq` `(id, document_type_id)` |
| `documents_vehicle_document_renewal_fk`, `documents_alert_link_vehicle_document_fk` | pertenencia (misma unidad y mismo tipo) | `documents_vehicle_document_id_vehicle_type_uniq` `(id, vehicle_id, document_type_id)` |

  Todas respetan la dirección del grafo de módulos (§ 15). Las dos que cruzan apps van hacia abajo por aristas existentes: `assignments → inspections` (entrega y recepción) y `documents → alerts` (umbral por tipo de documento).

#### 9.3 Disparadores: lista cerrada
Solo estos cinco tipos (`database.md` § 1); cualquier otro exige cambiar la regla de stack (aprobación del usuario) o un ADR:
1. rechazar el borrado físico en las tablas protegidas con anulación: `DELETE` por fila y `TRUNCATE` por sentencia ([`integrity.md`](integrity.md) § 5);
2. solo inserción: rechazar `UPDATE` y `DELETE` por fila y `TRUNCATE` por sentencia en `audit_log` y en las demás tablas de solo inserción ([`integrity.md`](integrity.md) § 5.1 y § 10). Sustituye al tipo 1 en esas tablas, no se suma;
3. kilometraje, **dos funciones y tres disparadores** en `vehicles_odometer_reading`: la primera (`BEFORE INSERT`, `SECURITY INVOKER`) bloquea la unidad, rechaza las lecturas de una unidad `DERIVED` y las que llegan fuera de orden, y fija `previous_km`; la segunda (`SECURITY DEFINER`), llamada por un disparador `AFTER INSERT` y otro `AFTER UPDATE OF voided_at`, **recalcula** `current_odometer_km` como la última lectura vigente en orden de registro ([`integrity.md`](integrity.md) § 3);
4. filas anuladas inmutables: rechazar `UPDATE` de una fila con `voided_at` informado ([`integrity.md`](integrity.md) § 5);
5. inspecciones finalizadas inmutables: rechazar `UPDATE` de una inspección finalizada, de sus respuestas y de sus fotos, salvo por el procedimiento de enmienda ([`integrity.md`](integrity.md) § 6); **y la versión de plantilla publicada o retirada**: en la versión solo se admite `PUBLISHED → RETIRED`, y en sus secciones y elementos se rechazan `INSERT`, `UPDATE` y `DELETE` si la versión no está en borrador ([`integrity.md`](integrity.md) § 7).

Cada uno: función `<tabla>_<regla>_fn()` y disparador `<tabla>_<regla>_trg` en `RunSQL` con `reverse_sql` que elimina todos; mensaje con código estable (`ERRCODE` y texto) que traduce `core.errors`; prueba de presencia en `pg_trigger` y prueba de comportamiento. Además (`.claude/rules/stack/database.md` § 1):
- **Tipos 1 y 2: una función y dos disparadores** por tabla: `<tabla>_<regla>_trg` (por fila) y `<tabla>_<regla>_truncate_trg` (`BEFORE TRUNCATE ... FOR EACH STATEMENT`, porque `TRUNCATE` no activa los disparadores de `DELETE`); la función distingue `TG_OP`. El anti-`TRUNCATE` no es un sexto tipo. La prueba de presencia exige los dos disparadores y la de comportamiento incluye un `TRUNCATE` con el rol propietario.
- **Tipo 3: dos funciones y tres disparadores** (PostgreSQL no admite `OLD` en el `WHEN` de un disparador de `INSERT`, así que la función de recálculo la llaman un disparador de `INSERT` y otro de `UPDATE`); tipos 4 y 5: una función y un disparador por tabla.
- **Todas las funciones** se declaran `SECURITY INVOKER` de forma explícita y con `SET search_path = pg_catalog, public`, **salvo una**: `vehicles_odometer_reading_apply_km_fn`, la única `SECURITY DEFINER` del esquema, con dueño `fleet_odometer_writer`, `SET search_path = pg_catalog, public, pg_temp` y las demás salvaguardas de `database.md` § 1 (Excepción `SECURITY DEFINER`), detalladas en [`integrity.md`](integrity.md) § 3, punto 6.

**Lista de nombres** (la que consultan las pruebas de presencia de cada app en `pg_trigger` y `pg_proc`; todos ≤ 63 caracteres, el más largo es `drivers_license_points_record_attachment_no_delete_truncate_trg`, con 63):

| Tipo | Tablas | Función | Disparadores |
|---|---|---|---|
| 1 | Cada tabla protegida con anulación ([`integrity.md`](integrity.md) § 5.1) | `<tabla>_no_delete_fn` | `<tabla>_no_delete_trg`, `<tabla>_no_delete_truncate_trg` |
| 2 | `audit_log`, `inspections_amendment`, `vehicles_vehicle_status_change`, `vehicles_alert_link`, `maintenance_alert_link`, `tires_alert_link`, `inspections_alert_link`, `drivers_alert_link`, `documents_alert_link`, `inspections_inspection_hold` | `<tabla>_append_only_fn` | `<tabla>_append_only_trg`, `<tabla>_append_only_truncate_trg` |
| 3 | `vehicles_odometer_reading` | `vehicles_odometer_reading_previous_km_fn` (`INVOKER`) | `vehicles_odometer_reading_previous_km_trg` (`BEFORE INSERT`) |
| 3 | `vehicles_odometer_reading` | `vehicles_odometer_reading_apply_km_fn` (`DEFINER`) | `vehicles_odometer_reading_apply_km_trg` (`AFTER INSERT`; con `WHEN (NEW.is_confirmed)` si P5 crea la confirmación posterior) y `vehicles_odometer_reading_apply_km_update_trg` (`AFTER UPDATE OF voided_at` con `WHEN (OLD.voided_at IS DISTINCT FROM NEW.voided_at)`; con `is_confirmed` en las dos cláusulas si P5 crea la confirmación posterior) |
| 4 | Cada tabla con bloque **[V]**: `vehicles_odometer_reading`, `vehicles_vehicle_hold`, `vehicles_coupling`, `maintenance_record`, `maintenance_warranty`, `tires_tire_mount`, `tires_tire_event`, `inspections_inspection`, `drivers_driver_license`, `drivers_license_points_record`, `assignments_assignment`, `incidents_incident`, `documents_company_document`, `documents_vehicle_document` y las siete tablas de adjuntos | `<tabla>_void_lock_fn` | `<tabla>_void_lock_trg` |
| 5 | `inspections_inspection`, `inspections_inspection_answer`, `inspections_photo` | `<tabla>_finalized_lock_fn` | `<tabla>_finalized_lock_trg` |
| 5 | `inspections_template_version`, `inspections_template_section`, `inspections_template_item` | `<tabla>_published_lock_fn` | `<tabla>_published_lock_trg` |

#### 9.4 Qué valida la base y qué el servicio
- Las restricciones declarativas **no se vuelven a programar en el servicio**: el servicio llama a `Model.validate_constraints()` (o `full_clean()`) para dar el error accionable antes de escribir, y traduce el `IntegrityError` que llegue por concurrencia a un error tipado de `core.errors` por el **nombre de la restricción** (`exc.__cause__.diag.constraint_name`), con un mapa nombre → código por app.
- Solo las reglas creadas por `RunSQL` (FK compuestas, disparadores) necesitan, si se quiere un mensaje propio, una comprobación previa en el servicio, y también se traducen por nombre.
- Las reglas de negocio compuestas que dependen de decisiones del usuario (elegibilidad de la asignación, efectos de una inspección o de una retención) y las que cruzan tablas van **en el servicio** con `select_for_update`, nunca en disparadores ni en restricciones. Cada una tiene prueba de integración sobre PostgreSQL real y, las de concurrencia, con dos transacciones (`testing.md` § 3).

#### 9.5 Roles y privilegios aplicados a este esquema
Los roles y sus reglas generales son los de `.claude/rules/stack/database.md` § 1 (Roles), que no se repiten; los crea `src/database/initdb/` en la Fase 2. Aquí solo lo que depende de las tablas de este diseño:

| Rol | Login | Qué tiene en este esquema |
|---|---|---|
| `fleet_owner` | solo el servicio `migrate` | Dueño del esquema, de todas las tablas y de todas las funciones salvo una. **Único miembro** de `fleet_odometer_writer` (`GRANT fleet_odometer_writer TO fleet_owner`), para poder asignarle la función del tipo 3 |
| `fleet_app` | `backend`, `worker`, `scheduler` | `SELECT`, `INSERT`, `UPDATE` en las tablas de negocio; `DELETE` solo en las no protegidas; **solo `INSERT` y `SELECT`** en las de solo inserción ([`integrity.md`](integrity.md) § 5.1); en `vehicles_vehicle` y `vehicles_odometer_reading`, **`UPDATE` por columnas** (abajo) en lugar del `UPDATE` de tabla; `USAGE`, `SELECT` en las secuencias. Nunca `TRUNCATE`, `REFERENCES` ni `TRIGGER`. No es miembro de `fleet_odometer_writer` |
| `fleet_odometer_writer` | `NOLOGIN` | Dueño de `vehicles_odometer_reading_apply_km_fn` y de nada más. Sus únicos privilegios, los que necesita el recálculo ([`integrity.md`](integrity.md) § 3, punto 6): `USAGE` en el esquema; `SELECT (id)` y `UPDATE (current_odometer_km)` sobre `vehicles_vehicle`; `SELECT (id, vehicle_id, reading_km, voided_at)` sobre `vehicles_odometer_reading` (más `is_confirmed` si P5 crea la confirmación posterior, y la columna de orden si P5 cambia el criterio de "última lectura"). Sin `SUPERUSER`, `CREATEDB`, `CREATEROLE` ni `BYPASSRLS`. El `CREATE` en el esquema solo lo tiene durante la migración que le cambia el dueño a la función (`GRANT` justo antes y `REVOKE` justo después). Lo crea `src/database/initdb/` con los demás roles |

**`UPDATE` por columnas** (lista cerrada de dos tablas de `database.md` § 1, Roles). PostgreSQL no permite retirar una columna de un `UPDATE` concedido a nivel de tabla, así que la migración que crea cada tabla ejecuta, en un `RunSQL`, `REVOKE UPDATE ON <tabla> FROM fleet_app` (quita el `UPDATE` de tabla de los privilegios por defecto) y `GRANT UPDATE (<columnas>) ON <tabla> TO fleet_app`; su `reverse_sql` revoca el `UPDATE` por columnas y restituye el de tabla. Una migración que añada una columna a una de estas tablas concede su `UPDATE` en la misma migración solo si la aplicación debe modificarla; si lo olvida, falla con `InsufficientPrivilege`, nunca abre un acceso sin aviso. Cómo escribe la aplicación esas tablas (`save(update_fields=[...])`, sin `ModelSerializer.update` ni admin con edición): `database.md` § 1 y `backend.md` § 3.

| Tabla | `UPDATE` concedido a `fleet_app` | Sin `UPDATE` (inmutable para `fleet_app`) |
|---|---|---|
| `vehicles_vehicle` | `internal_code, plate, unit_type_id, is_motorized, axle_configuration_id, gross_vehicle_weight_kg, vehicle_model_id, manufacture_year, chassis_number, engine_number, fuel_type_id, distance_source, derived_initial_km, acquisition_date, load_capacity_kg, operational_status, notes, created_at, updated_at, created_by_id, updated_by_id`: todas las de [`tables/02-vehicles.md`](tables/02-vehicles.md) menos las de la columna siguiente | `current_odometer_km` (columna derivada: la escribe solo el tipo 3) e `id` (Django nunca la actualiza) |
| `vehicles_odometer_reading` | `voided_at, voided_by_id, void_reason` y, solo si P5 crea la confirmación posterior, `is_confirmed, confirmed_at, confirmed_by_id` | Todas las demás: `id, vehicle_id, previous_km, reading_km, recorded_at, source, recorded_by_id, notes, is_correction, correction_reason, authorized_by_id, created_at` (y las de confirmación si toda lectura nace confirmada). Una lectura equivocada se anula o se corrige con una lectura nueva ([`integrity.md`](integrity.md) § 3, punto 7) |

**Prueba de privilegios** (integración, `database.md` § 1, Pruebas, y § 4), además de las comprobaciones generales de la regla:
- propietario `fleet_owner` en todas las tablas de negocio (`pg_tables.tableowner`; si no, la prueba falla antes de seguir) y en todas las funciones de disparador menos una (`pg_proc.proowner`);
- `has_table_privilege('fleet_app', t, 'UPDATE')` y `'DELETE'` falsos en las diez tablas de solo inserción; `INSERT` y `SELECT` verdaderos;
- en las dos tablas con `UPDATE` por columnas, `has_table_privilege('fleet_app', t, 'UPDATE')` falso (no queda `UPDATE` de tabla) y comprobación **columna a columna** con `has_column_privilege('fleet_app', t, col, 'UPDATE')`, recorriendo `pg_attribute` de la tabla (sin columnas de sistema ni borradas) para que una columna nueva sin decidir haga fallar la prueba: en `vehicles_vehicle`, verdadero en cada columna de la lista y falso en `current_odometer_km`; en `vehicles_odometer_reading`, verdadero solo en las de anulación (y de confirmación, si existen con confirmación posterior) y falso en todas las demás;
- `pg_proc` del esquema: el conjunto de funciones con `prosecdef` es exactamente `{vehicles_odometer_reading_apply_km_fn}`; su dueño es `fleet_odometer_writer`; `proconfig` fija `search_path=pg_catalog, public, pg_temp`; `has_function_privilege('fleet_app', ..., 'EXECUTE')` es falso;
- `pg_trigger`: existen los tres disparadores del tipo 3 (`vehicles_odometer_reading_previous_km_trg`, `vehicles_odometer_reading_apply_km_trg` y `vehicles_odometer_reading_apply_km_update_trg`) y cada uno llama a su función;
- `fleet_odometer_writer`:
  - `rolcanlogin` falso;
  - sus únicos privilegios sobre tablas y columnas son los de la tabla de roles de arriba, leídos con `aclexplode` de `pg_class.relacl` (ningún privilegio de tabla) y de `pg_attribute.attacl` (exactamente las columnas listadas), y no conserva `CREATE` en el esquema (`has_schema_privilege(..., 'public', 'CREATE')` falso al terminar las migraciones);
  - miembros: en `pg_auth_members` su único miembro directo es `fleet_owner`, y `pg_has_role('fleet_app', 'fleet_odometer_writer', 'MEMBER')` es falso;
- confirmación con `SET ROLE fleet_app`, esperando `InsufficientPrivilege`: `DELETE` de una tabla protegida (`maintenance_record`); `UPDATE` de `audit_log`, de `inspections_amendment` y de `vehicles_vehicle_status_change`; `UPDATE` de `vehicles_vehicle.current_odometer_km` y de `vehicles_odometer_reading.reading_km` y `vehicle_id`;
- comportamiento del tipo 3 con `SET ROLE fleet_app`: los casos de `database.md` § 4 (`SECURITY DEFINER`), aplicados a este esquema: insertar una lectura actualiza `current_odometer_km`; con lecturas de 14800 y 150000, anular la de 150000 deja 14800 y una lectura normal posterior de 15000 se acepta y deja 15000; registrar una corrección decreciente y anular después la equivocada deja el valor de la corrección; anular una lectura que no es la última no cambia el valor; anular la única lectura vigente se rechaza por `vehicles_vehicle_distance_values_chk`; si P5 crea la confirmación posterior, una lectura sin confirmar no cambia el valor y confirmarla sí; una lectura de una unidad `DERIVED` se rechaza con `ODOMETER_READING_ON_DERIVED_UNIT`;
- concurrencia (dos transacciones reales, sin el bloqueo del servicio; `database.md` § 4): dos anulaciones concurrentes de la misma unidad y dos inserciones concurrentes, en las que la segunda espera o se rechaza con `ODOMETER_READING_OUT_OF_ORDER`; al terminar, `current_odometer_km` es siempre la última lectura vigente.

### 10. Transacciones y concurrencia — FIRME
- Nivel de aislamiento: `READ COMMITTED` (el de PostgreSQL y Django). Cada operación de negocio con varias escrituras va en una transacción (`transaction.atomic`) junto con su registro de auditoría.
- Las reglas sobre "el último valor" (kilometraje, estado del vehículo) bloquean la fila del vehículo con `SELECT ... FOR UPDATE` antes de leer y escribir.
- Las reglas de no solapamiento (asignaciones, montajes de llantas, enganches) se apoyan en restricciones de exclusión, que son seguras ante concurrencia sin bloqueos explícitos: la segunda transacción falla con `exclusion_violation` (SQLSTATE `23P01`), que la aplicación traduce a un error de negocio.
- **Diferibilidad**: las FK simples que crea Django son `DEFERRABLE INITIALLY DEFERRED` (comportamiento de Django en PostgreSQL); las **FK compuestas** de `RunSQL` son **no diferibles** (§ 9.2); las exclusiones, las `UNIQUE` y los `CHECK` son inmediatos.

### 11. Estrategia de índices — FIRME
- Django crea un índice B-tree por cada FK. Se mantiene salvo cuando un índice compuesto o una restricción ya empieza por esa columna (entonces `db_index=False` para no duplicar).
- **Índices parciales** para las consultas sobre "lo activo" (asignaciones en curso, montajes vigentes, alertas abiertas, licencias vigentes): son pequeños y coinciden con las restricciones de unicidad.
- **GiST** para rangos temporales (los crean las restricciones de exclusión y sirven también la consulta "¿quién usaba el camión en la fecha T?").
- **BRIN** sobre `occurred_at` de `audit_log` (tabla de solo inserción y orden temporal natural): ocupa una fracción de un B-tree.
- Unicidad sin distinguir mayúsculas mediante restricciones por expresión (`UniqueConstraint(Upper("plate"))`).
- Búsqueda de texto libre (filtros de tablas, sección 2): de inicio, B-tree sobre los identificadores normalizados (placa, código interno, serie de llanta); si las búsquedas parciales lo justifican, GIN con `pg_trgm` (otra extensión, a aprobar). No se crean índices especulativos: cada índice de las fichas cita la consulta que sirve.
- Extensiones necesarias: `btree_gist` (restricciones de exclusión con `=` sobre `bigint`), creada en `src/database/initdb/` y declarada con `BtreeGistExtension()` en la primera migración que la necesita. Opcional: `pg_trgm`.

### 12. Previsión de volumen — SUPUESTO (pendiente de confirmar, P2 y P28)
La especificación no da cifras. Para dimensionar se toma un escenario holgado, **que el usuario debe corregir**: 300 unidades (motorizadas y remolcadas), 400 conductores, 50 usuarios concurrentes, 11 posiciones de llanta por unidad. `vehicles_coupling` crece en unos miles de filas al año (decenas de enganches por remolcada), lo que permite calcular el kilometraje derivado en cada consulta sin materializarlo (ver [`tables/12-coupling.md`](tables/12-coupling.md)).

| Tabla | Crecimiento estimado por año | Comentario |
|---|---|---|
| `inspections_inspection_answer` | ~600.000 filas (300 × 52 semanas × ~37 elementos) | La mayor tabla de negocio; índices por `inspection_id` |
| `vehicles_odometer_reading` | ~200.000 (2 por asignación) | Índice `(vehicle_id, id)` para el recálculo y la comprobación de orden del disparador tipo 3 (cada inserción y cada anulación); índice parcial `(vehicle_id, recorded_at DESC, id DESC) WHERE voided_at IS NULL` para el historial y el kilometraje en un instante pasado ([`tables/02-vehicles.md`](tables/02-vehicles.md)) |
| `assignments_assignment` | ~100.000 | GiST por exclusión |
| `audit_log` | 1 a 3 millones | BRIN; particionado mensual solo si la retención (P26) y el volumen real lo exigen |
| `alerts_alert` y sus vínculos | decenas de miles | Deduplicación por clave única |
| Tablas de adjuntos (todas) | ~50.000 metadatos en total, la mayoría en `inspections_photo` | El peso real está en el volumen de archivos (fotos de 0,5 a 3 MB: decenas de GB al año), a dimensionar con P59 y P28 |

Con estos órdenes de magnitud PostgreSQL no necesita particionado ni réplicas al inicio; los planes de ejecución se revisarán con datos reales en la Fase 8.

### 13. Datos personales — FIRME en el principio
- Datos personales en el esquema: conductores (identificación, teléfono, correo, licencia, puntos, escaneos), usuarios (nombre, correo) e IP en la auditoría. Aplica la Ley Orgánica de Protección de Datos Personales de Ecuador (pendiente de confirmar con el usuario, ver `docs/ROADMAP.md`). Las tareas que creen estas tablas son R3.
- Minimización: no se guarda ningún dato personal que la especificación no pida (nada de dirección, fecha de nacimiento, foto de rostro).
- La auditoría excluye siempre secretos (hash de contraseña, tokens). Si guarda valores personales anteriores y nuevos, su acceso queda restringido al rol de auditoría (P26).
- Semillas y datos de prueba: sin datos personales reales.

### 14. Unidad, vehículo y precarga — FIRME
- **"Unidad" en el diseño = `vehicle` en los identificadores.** Cada unidad de la flota mixta, motorizada o remolcada, es una fila de `vehicles_vehicle`; tablas y columnas conservan `vehicle` (`vehicle_id`, `documents_vehicle_document`) para no duplicar el modelo ni romper el vocabulario de la especificación. El tipo de unidad (`vehicles_unit_type`) decide qué columnas aplican.
- **Precarga**: los datos iniciales de los catálogos aprobados por el usuario (tipos de unidad, categorías de licencia, tipos de documento, códigos del MTOP) y de `core_setting` (30 puntos, 5 años) los carga una migración de datos de la app dueña como filas editables. No son `DEFAULT` del esquema ni constantes del código, y cambiarlos no requiere programar. La normativa sin confirmar (pesos de la Tabla del MTOP, revisión técnica de remolcados; P62) se precarga vacía o se marca **a verificar**.
- **Documentos vencidos no bloquean nada** en el esquema (decisión del usuario). El efecto de los puntos bajos está **pendiente (DB-9 ↔ P51)**: el esquema no impone ninguna de las opciones.

### 15. Dependencias entre apps y dirección de las FK — FIRME (ISSUE-009)
`docs/ARCHITECTURE.md` (TASK-001, "Reglas de dependencia entre módulos" y "Vínculos entre módulos") fija un grafo acíclico de apps. **Una tabla solo apunta a tablas de su app o de apps inferiores**, igual que las importaciones; lo comprueba una prueba que recorre `_meta` de los modelos con el mismo orden de capas que `import-linter`.

| App | Sus FK apuntan a (además de a sí misma) |
|---|---|
| `core` | — (`core_setting` no tiene FK) |
| `audit` | `users` solo por `AUTH_USER_MODEL` (regla 5 de ARCHITECTURE) |
| `users` | `auth` de Django |
| `alerts` | `users` |
| `notifications` | `alerts`, `users`, `auth` |
| `vehicles` | `alerts`, `users` |
| `drivers` | `alerts`, `users` |
| `documents`, `maintenance`, `tires`, `inspections`, `incidents` | `vehicles`, `alerts`, `users` |
| `assignments` | `vehicles`, `drivers`, `inspections`, `users` (y `maintenance` o `incidents` solo si P9, P21 o P54 lo deciden) |

Principio: **la tabla genérica vive en el módulo inferior y el vínculo con el registro de dominio vive en el módulo de ese dominio**. Así se resuelven los casos que en la v1 apuntaban hacia arriba o hacia el mismo nivel:

| Caso | Tabla genérica (módulo inferior) | Vínculo (módulo del dominio) |
|---|---|---|
| Alertas | `alerts_alert` sin FK de dominio, con `subject_type` | `<app>_alert_link (alert_id UNIQUE, <registro>_id)` en `vehicles`, `maintenance`, `tires`, `inspections`, `drivers` y `documents` |
| Umbrales propios de un tipo de documento | `alerts_alert_rule_threshold` | `documents_document_type_alert_threshold` |
| Adjuntos | modelo abstracto de `core` (§ 7) | una tabla concreta por dueño |
| Retenciones | `vehicles_vehicle_hold` sin FK al origen | `inspections_inspection_hold`; `incidents_incident.vehicle_hold_id` |
| Cambios de estado | `vehicles_vehicle_status_change` sin FK al origen | `assignments_assignment.departure_status_change_id` y `return_status_change_id`; `maintenance_record.start_status_change_id` y `end_status_change_id` |
| Lecturas de kilometraje | `vehicles_odometer_reading` sin FK al origen | FK única a la lectura en la asignación, la inspección, el mantenimiento y el enganche |
| Esquema de llantas | configuración MTOP en `vehicles` | `tires_vehicle_tire_layout` |
| Inspecciones de entrega y recepción | `inspections_inspection` sin FK a la asignación | `assignments_assignment.delivery_inspection_id` y `return_inspection_id` |
| Correspondencia tipo de unidad y peso → categorías | `vehicles_unit_type`, `drivers_license_category` | `assignments_license_category_rule` |

Que cada fila genérica tenga como mucho un origen (una alerta, un vínculo; un cambio de estado, un origen) cruza tablas de varias apps y no es declarativo: lo asegura el servicio del módulo superior, que escribe ambas filas en la misma transacción, y una consulta de consistencia (`src/database/scripts/`) lo verifica en las pruebas de integración. Reubicar una tabla a otra app no es solo cambiar su prefijo: puede invertir la dirección de sus FK.

Casos que necesitan una decisión de arquitectura (no se modelan): vínculo entre novedades, inspecciones y mantenimiento (mismo nivel, P36: ADR); taller de una reparación de llanta (`tires` no puede apuntar a `maintenance_provider`); conductor responsable de una inspección distinto de quien la realiza (requeriría `drivers → inspections`, P15).
