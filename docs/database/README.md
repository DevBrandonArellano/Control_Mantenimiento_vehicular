# Base de datos — índice y decisiones transversales

> **Dueño**: `database-engineer`. **Estado**: propuesta v1 de la Fase 1 (TASK-004), fechada el 2026-11-16 y ampliada el 2026-11-24 (ISSUE-007) con las decisiones del usuario `CHANGE:docs-sppat-en-lugar-de-soat`, `CHANGE:p34-p18-docs-legales-offline` y `CHANGE:flota-quito-remolques`: flota mixta con tipos de unidad, peso y configuración del MTOP, historial de enganche y kilometraje derivado de las unidades remolcadas, categorías y puntos de licencia ANT, y documentos de empresa y de unidad. Todavía no hay migraciones ni código.
> **Reconciliación pendiente**: este diseño se redactó en paralelo con los requisitos (TASK-002, `requirements-analyst`) y con la arquitectura y las reglas de stack (TASK-001, `software-architect`). Cuando ambas tareas estén VERIFIED y el usuario responda las preguntas P1 a P28, se publica una v2. Mientras tanto, cada apartado indica si es **FIRME** o si **depende de una respuesta** (marcado **SUPUESTO (pendiente de confirmar, Pnn)**).
> **Fuentes**: `docs/SPEC_ORIGINAL.md` (manda), `docs/PROJECT.md`, `docs/ROADMAP.md`, las decisiones del usuario registradas en `project-management/APPROVALS.md` y las preguntas P1 a P28 del informe de `requirements-analyst`. Las preguntas que surgen del diseño de datos llevan el prefijo DB-n ([`open-questions.md`](open-questions.md)).

## Documentos
| Documento | Contenido |
|---|---|
| [`er-model.md`](er-model.md) | Diagrama general y diagramas por dominio (Mermaid `erDiagram`); relaciones y cardinalidades explicadas |
| [`tables/`](tables/) | Diccionario de datos: una ficha por tabla con columnas, tipos, nulabilidad, valores por defecto, claves, `ON DELETE`, `UNIQUE`, `CHECK` e índices justificados |
| [`integrity.md`](integrity.md) | Cómo garantiza la base de datos (y no solo la aplicación) las reglas de integridad de la especificación |
| [`open-questions.md`](open-questions.md) | Supuestos y preguntas que condicionan el esquema, con su número P |

Fichas del diccionario de datos, por dominio:

| Nº | Dominio | Archivo | App Django propuesta | Tablas |
|---|---|---|---|---|
| 1 | Usuarios, roles y permisos | [`tables/01-users.md`](tables/01-users.md) | `users` (+ `auth` de Django) | 6 |
| 2 | Unidades (vehículos), tipos de unidad, configuración MTOP y kilometraje | [`tables/02-vehicles.md`](tables/02-vehicles.md) | `vehicles` | 9 |
| 3 | Mantenimiento, planes y garantías | [`tables/03-maintenance.md`](tables/03-maintenance.md) | `maintenance` | 6 |
| 4 | Llantas | [`tables/04-tires.md`](tables/04-tires.md) | `tires` | 5 |
| 5 | Inspecciones y plantillas | [`tables/05-inspections.md`](tables/05-inspections.md) | `inspections` | 7 |
| 6 | Conductores, licencias, categorías por tipo y peso, y puntos | [`tables/06-drivers.md`](tables/06-drivers.md) | `drivers` | 5 |
| 7 | Asignaciones y novedades | [`tables/07-assignments.md`](tables/07-assignments.md) | `assignments`, `incidents` | 2 |
| 8 | Alertas y notificaciones | [`tables/08-notifications.md`](tables/08-notifications.md) | `notifications` | 5 |
| 9 | Auditoría | [`tables/09-audit.md`](tables/09-audit.md) | `audit` | 1 |
| 10 | Documentos de empresa y de unidad, y adjuntos | [`tables/10-documents.md`](tables/10-documents.md) | `documents` | 5 |
| 11 | Catálogos y configuración | [`tables/11-catalogs.md`](tables/11-catalogs.md) | varias (cada catálogo en la app que lo usa) + `core` | 10 |
| 12 | Enganche y kilometraje de unidades remolcadas | [`tables/12-coupling.md`](tables/12-coupling.md) | `vehicles` | 1 + 1 vista |
| | **Total** | | | **62 + 1 vista** |

Cambios del 2026-11-24 (ISSUE-007): **nuevas** `vehicles_unit_type`, `vehicles_axle_configuration`, `vehicles_unit_type_coupling_rule`, `vehicles_coupling`, vista `vehicles_unit_odometer`, `drivers_license_category_rule`, `drivers_license_points_record`, `documents_company_document`, `documents_document_type_unit_type`, `documents_vehicle_document_requirement`; **cambiadas** `vehicles_vehicle` (tipo, peso, configuración, fuente del kilometraje; sin `required_license_category_id`), `vehicles_odometer_reading` (fuentes de enganche), `drivers_driver_license` (`renewal_of_id`), `drivers_license_category` y `documents_document_type` (precarga y nivel), `documents_vehicle_document`, `documents_attachment`, `notifications_alert_rule`, `notifications_alert_rule_threshold`, `notifications_alert`, `tires_tire_position_layout`, `inspections_template`.

Las apps `users`, `vehicles`, `drivers`, `maintenance`, `tires`, `inspections`, `assignments`, `notifications` y `audit` son las de la sección 15 de la especificación. `documents`, `incidents` y `core` son **propuestas de este diseño** que debe confirmar o reubicar `software-architect` en TASK-001 (la especificación permite "proponer modificaciones justificadas"). El prefijo de tabla sigue a la app, de modo que reubicar una tabla solo cambia su prefijo.

## Migraciones
No hay migraciones todavía: la Fase 1 es solo diseño. Cuando se escriban (a partir de la Fase 3, con migraciones de Django según la sección 13), cada una se documentará aquí con: qué cambia, en qué tarea, cómo se revierte o por qué es irreversible.

| Migración | Tarea | Qué cambia | Reversión |
|---|---|---|---|
| _(ninguna)_ | | | |

Orden de creación previsto, alineado con el roadmap aprobado (C1 y C2):

| Hito | Tablas que se crean |
|---|---|
| MILESTONE-02 (infraestructura) | Ninguna de negocio. Extensión `btree_gist` y, si se aprueba, roles de base de datos separados (ver § 9) |
| MILESTONE-03 (usuarios y vehículos) | Dominio 1, dominio 2 (con tipos de unidad, configuraciones del MTOP y reglas de enganche, con su precarga), dominio 12 (`vehicles_coupling` y la vista `vehicles_unit_odometer`), `audit_log` (C1), `core_setting`, catálogos `vehicles_*` |
| MILESTONE-04 (mantenimiento y llantas) | Dominios 3 y 4; `notifications_alert_rule`, `notifications_alert_rule_threshold`, `notifications_alert`, `notifications_notification` con canal `IN_APP` (C2); `documents_attachment` (facturas) |
| MILESTONE-05 (conductores e inspecciones) | Dominios 5 y 6 (con `drivers_license_category`, `drivers_license_category_rule` y `drivers_license_points_record`, con su precarga); `incidents_incident` (si P21 lo confirma); `documents_document_type`, `documents_document_type_unit_type`, `documents_company_document`, `documents_vehicle_document` y `documents_vehicle_document_requirement` (documentación legal en MILESTONE-05, `CHANGE:p34-p18-docs-legales-offline`); columnas de alerta y de adjunto hacia estas tablas |
| MILESTONE-06 (asignaciones) | `assignments_assignment` y los disparadores que la protegen |
| MILESTONE-07 (reportes y alertas) | `notifications_alert_rule_recipient` (P23), ampliaciones de auditoría (retención, P26) |

Las claves foráneas que apuntan a una tabla de un hito posterior (por ejemplo `documents_attachment.inspection_id`) se añaden en la migración del hito en que nace la tabla destino, como columna nueva y nula: es un cambio compatible hacia atrás.

---

## Decisiones de diseño transversales

### 1. Clave primaria — FIRME
- Todas las tablas propias usan `id bigint GENERATED BY DEFAULT AS IDENTITY`, que es lo que genera Django con `DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"` sobre PostgreSQL.
- **Por qué no UUID**: hay una sola base de datos local, sin réplicas que generen claves ni fusión de datos entre sedes. `bigint` ocupa la mitad, indexa mejor (inserciones secuenciales) y es lo nativo en Django. La enumeración de identificadores no es un riesgo de seguridad si la autorización se comprueba por recurso en el servidor (`security-policy.md`, IDOR).
- **Excepciones**: `core_setting` usa `key` como clave natural; los adjuntos guardan además un `storage_key uuid` que da nombre al archivo en disco, para no exponer ni la clave numérica ni el nombre original del archivo en el sistema de ficheros.
- Las tablas de Django (`auth_group`, `auth_permission`, `django_content_type`) conservan sus claves `integer`; las referencias a ellas usan `integer`.

### 2. Convención de nombres — FIRME (salvo reubicación de apps por TASK-001)
- **Tablas**: `<app>_<entidad_en_snake_case_singular>`, fijado con `Meta.db_table` (p. ej. `vehicles_odometer_reading`). Conserva el prefijo de app que usa Django, lo que evita choques con `auth_*` y `django_*`, pero separa las palabras con guion bajo: el nombre por defecto de Django (`vehicles_odometerreading`) es ilegible en SQL, informes y planes de ejecución. Si el nombre de la entidad ya empieza por el de la app, no se repite: `maintenance_record` (no `maintenance_maintenance_record`), `audit_log` (no `audit_audit_log`).
- **Columnas**: `snake_case` en inglés. Claves foráneas `<rol>_id` (lo que crea Django para un campo `<rol>`), p. ej. `authorized_by_id`. Importes con sufijo de unidad cuando la hay: `_km`, `_kg`, `_percent`, `_days`.
- **Restricciones e índices**: nombres explícitos (Django exige nombre en `Meta.constraints` y `Meta.indexes`), máximo 63 caracteres (límite de PostgreSQL), con sufijo de tipo: `_uniq`, `_chk`, `_excl`, `_idx`, `_fk`. Ejemplo: `assignments_assignment_vehicle_overlap_excl`.
- **Valores codificados** (estados, tipos): mayúsculas en inglés (`AVAILABLE`, `SAFETY_SUSPENDED`). La etiqueta en español la pone la aplicación.

### 3. Marcas de tiempo y zona horaria — FIRME
- Todo instante se guarda en `timestamptz` (Django `USE_TZ = True`): PostgreSQL lo almacena en UTC y lo devuelve en la zona de la sesión. La zona de presentación es `America/Guayaquil` (`TIME_ZONE`).
- Las fechas sin hora (vencimiento de licencia, adquisición, inicio y fin de garantía, vigencia de documentos) son `date`. **Regla**: un `date` de vencimiento se interpreta en la fecha local de `America/Guayaquil`; "hoy" se calcula en esa zona, nunca en UTC (a las 19:00 de Ecuador ya es el día siguiente en UTC).
- Columnas estándar de trazabilidad (bloque **[T]**): `created_at timestamptz NOT NULL DEFAULT now()` y `updated_at timestamptz NOT NULL DEFAULT now()`. El valor por defecto de base de datos (Django `db_default`) garantiza la marca aunque la fila no la escriba el ORM.
- Las tablas de solo inserción (lecturas de kilometraje, eventos, auditoría) no tienen `updated_at`.

### 4. Importes monetarios y cantidades — FIRME
- Moneda única: dólar estadounidense (USD). No se guarda columna de moneda (KISS); si algún día hubiera otra, se añade como cambio compatible.
- Importes: `numeric(12,2)` (hasta 9.999.999.999,99 USD). **Nunca** `real` ni `double precision`. `CHECK (importe >= 0)`.
- IVA: los costos de mantenimiento se guardan desglosados (`labor_cost`, `parts_cost`, `tax_amount`) y el total es una columna generada; si el IVA se registra o no, y si los costos se capturan con o sin IVA, es **SUPUESTO (pendiente de confirmar, P12)**: `tax_amount` es nulo mientras no se decida.
- Kilometraje: `integer` en kilómetros enteros (la especificación no pide decimales). Porcentajes: `numeric(5,2)`. Cantidades de repuestos: `numeric(10,2)`. Capacidad de carga: `numeric(10,2)` en kilogramos (**SUPUESTO**, la especificación no da unidad).

### 5. Enumeraciones frente a tablas de catálogo — FIRME
| Criterio | Representación | Ejemplos |
|---|---|---|
| El valor gobierna lógica del código (transiciones, bloqueos, cálculos) y añadir uno exige programar | `varchar(n)` + `CHECK (col IN (...))` (Django `TextChoices`) | estado del vehículo, estado de asignación, resultado de inspección, unidad de un umbral |
| La lista la mantiene el usuario y el código no ramifica por valor | Tabla de catálogo con FK `ON DELETE RESTRICT` y `is_active` | marca, modelo, tipo de unidad, configuración del MTOP, tipo de mantenimiento, taller, categoría de licencia, tipo de documento, motivo de retiro de llanta |
| El catálogo es configurable, pero un atributo suyo gobierna lógica | Catálogo con una columna booleana o codificada que el código sí lee, protegida por FK compuesta cuando otra tabla depende de ella | `vehicles_unit_type.is_motorized`, `documents_document_type.level` |
| Escala ordinal fija | `smallint` + `CHECK BETWEEN` (Django `IntegerChoices`) | prioridad de alerta 1 a 5 |

- **No se usan tipos `ENUM` nativos de PostgreSQL**: Django no los gestiona y alterarlos en migraciones es incómodo y no siempre transaccional.
- Un valor de catálogo nunca se borra si está referenciado (FK `RESTRICT`): se desactiva (`is_active = false`). Así el historial conserva su significado.
- Bloque estándar de catálogo (**[C]**): `id`, `code varchar(40) NOT NULL` (único sin distinguir mayúsculas), `name varchar(120) NOT NULL` (único sin distinguir mayúsculas), `description text NULL`, `is_active boolean NOT NULL DEFAULT true`, `sort_order smallint NOT NULL DEFAULT 0`, más **[T]**.

### 6. Anulación lógica y autoría — FIRME en el mecanismo; alcance a confirmar
- Bloque **[A]** (autoría): `created_by_id` y `updated_by_id`, `bigint NULL`, FK a `users_user` `ON DELETE RESTRICT`. Nulos solo cuando la fila la crea un proceso del sistema (p. ej. el evaluador de alertas).
- Bloque **[V]** (anulación lógica): `voided_at timestamptz NULL`, `voided_by_id bigint NULL` (FK a `users_user`, `RESTRICT`), `void_reason text NULL`, con `CHECK` de coherencia "las tres nulas o las tres informadas y motivo no vacío":
  `(voided_at IS NULL AND voided_by_id IS NULL AND void_reason IS NULL) OR (voided_at IS NOT NULL AND voided_by_id IS NOT NULL AND char_length(btrim(void_reason)) > 0)`.
- Las restricciones `UNIQUE` y de exclusión que expresan reglas de negocio son **parciales** (`WHERE voided_at IS NULL`): un registro anulado no ocupa el hueco del válido.
- Tablas protegidas contra el borrado físico: las que exige la sección 12 (mantenimientos, inspecciones, asignaciones, lecturas de kilometraje) y, por la misma razón de trazabilidad, sus tablas hijas y los historiales (montajes y eventos de llantas, cambios de estado y retenciones de la unidad, enganches, licencias y puntos, documentos de empresa y de unidad, adjuntos, alertas, auditoría). La lista completa y el mecanismo están en [`integrity.md`](integrity.md) § 5.
- Los usuarios tampoco se borran: se desactivan (`is_active = false`), porque la auditoría y la autoría los referencian.

### 7. Adjuntos y fotografías — FIRME en el principio; detalle pendiente (P12, P18, P28)
- **Metadatos en la base, archivo en volumen**: `documents_attachment` guarda nombre original, tipo MIME, tamaño, `sha256` y una `storage_key uuid`; el binario vive en un volumen Docker (`MEDIA_ROOT`), fuera de la raíz web, y se sirve solo a través de un endpoint que comprueba permisos. Nada de `bytea` en la base: inflaría los respaldos y la memoria compartida.
- El vínculo con su dueño es un **arco exclusivo** de FK nulas (una columna por tipo de dueño) con `CHECK (num_nonnulls(...) = 1)`: integridad referencial real, a diferencia de una relación genérica (`content_type` + `object_id`), que no la tiene. Añadir un tipo de dueño es una migración compatible (columna nueva nula y ampliar el `CHECK`).
- El `sha256` permite verificar integridad tras restaurar un respaldo (base y volumen se respaldan juntos, ver P28).
- Formatos admitidos, tamaño máximo, obligatoriedad de fotos y retención: **SUPUESTO (pendiente de confirmar, P12 y P18)**; no se fijan en el esquema.

### 8. Configuración sin valores fijos — FIRME
- Ningún intervalo, umbral ni porcentaje de la especificación (10.000 km, 5.000 km, 40.000 km, 75 %, 90 %, 6/3/1 meses) aparece como `DEFAULT` en el esquema. Las columnas de configuración son `NOT NULL` **sin valor por defecto** cuando el dato es obligatorio, para que quien configura tenga que decidirlo; los valores iniciales los carga una migración de datos o la pantalla de configuración con valores **que aporte el usuario** (sección 17.3).
- Los parámetros globales escalares (p. ej. definición de "semana" de inspección, P16) van en `core_setting`, con clave documentada y valor validado por la aplicación.

### 9. Integridad en dos capas — FIRME en el principio; mecanismo a decidir con TASK-001
La sección 2 pide validaciones "tanto a nivel de aplicación como de base de datos". Cada regla se clasifica en [`integrity.md`](integrity.md) según cómo la garantiza la base:

| Capa | Mecanismo | Estado |
|---|---|---|
| Declarativa, nativa de Django | `NOT NULL`, FK, `UNIQUE` (también parcial y por expresión), `CHECK`, `ExclusionConstraint` (`django.contrib.postgres`), columnas generadas | FIRME: se implementa con `Meta.constraints` |
| Declarativa, fuera de Django | Claves foráneas compuestas (unidad–tipo, enganche–regla de tipos, documento–nivel) y la vista `vehicles_unit_odometer` | **Propuesta**: Django no crea FK de varias columnas ni vistas; se crearían con `migrations.RunSQL`, con su reversión. Misma decisión de TASK-001 que los disparadores |
| Procedimental | Disparadores (`trigger`) de PostgreSQL para reglas que cruzan filas o tablas (kilometraje monótono, inmutabilidad de inspecciones finalizadas, prohibición de `DELETE`) | **Propuesta**: Django no gestiona disparadores; se crearían con `migrations.RunSQL` (o con una dependencia como `django-pgtrigger`, que requiere aprobación del usuario). Lo decide `software-architect` en un ADR de TASK-001 |
| Privilegios | Rol de base de datos de ejecución sin `DELETE` sobre tablas protegidas ni `UPDATE`/`DELETE` sobre `audit_log`, distinto del rol propietario que ejecuta migraciones | **Propuesta** para `software-architect` y `devops-engineer` (Fase 2) |

En todos los casos la aplicación valida antes (mensajes accionables para el usuario); la base es la última línea de defensa frente a errores de programación, concurrencia y accesos directos.

### 10. Transacciones y concurrencia — FIRME
- Nivel de aislamiento: `READ COMMITTED` (el de PostgreSQL y Django). Cada operación de negocio con varias escrituras va en una transacción (`transaction.atomic`) junto con su registro de auditoría.
- Las reglas sobre "el último valor" (kilometraje, estado del vehículo) bloquean la fila del vehículo con `SELECT ... FOR UPDATE` antes de leer y escribir.
- Las reglas de no solapamiento (asignaciones, montajes de llantas) se apoyan en restricciones de exclusión, que son seguras ante concurrencia sin bloqueos explícitos: la segunda transacción falla con `exclusion_violation` (SQLSTATE `23P01`), que la aplicación traduce a un error de negocio.
- Las claves foráneas de Django se crean `DEFERRABLE INITIALLY DEFERRED`; las de exclusión y las `UNIQUE` parciales son inmediatas salvo que se indique lo contrario en la ficha.

### 11. Estrategia de índices — FIRME
- Django crea un índice B-tree por cada FK. Se mantiene salvo cuando un índice compuesto o una restricción ya empieza por esa columna (entonces `db_index=False` para no duplicar).
- **Índices parciales** para las consultas sobre "lo activo" (asignaciones en curso, montajes vigentes, alertas abiertas, licencias vigentes): son pequeños y coinciden con las restricciones de unicidad.
- **GiST** para rangos temporales (los crean las restricciones de exclusión y sirven también la consulta "¿quién usaba el camión en la fecha T?").
- **BRIN** sobre `occurred_at` de `audit_log` (tabla de solo inserción y orden temporal natural): ocupa una fracción de un B-tree.
- Unicidad sin distinguir mayúsculas mediante restricciones por expresión (`UniqueConstraint(Upper("plate"))`).
- Búsqueda de texto libre (filtros de tablas, sección 2): de inicio, B-tree sobre los identificadores normalizados (placa, código interno, serie de llanta); si las búsquedas parciales lo justifican, GIN con `pg_trgm` (otra extensión, a aprobar). No se crean índices especulativos: cada índice de las fichas cita la consulta que sirve.
- Extensiones necesarias: `btree_gist` (restricciones de exclusión con `=` sobre `bigint`). Opcional: `pg_trgm`.

### 12. Previsión de volumen — SUPUESTO (pendiente de confirmar, P2 y P28)
La especificación no da cifras. Para dimensionar se toma un escenario holgado, **que el usuario debe corregir**: 300 unidades (motorizadas y remolcadas), 400 conductores, 50 usuarios concurrentes, 11 posiciones de llanta por unidad. `vehicles_coupling` crece en unos miles de filas al año (decenas de enganches por remolcada), lo que permite calcular el kilometraje derivado en una vista sin materializar (ver [`tables/12-coupling.md`](tables/12-coupling.md)).

| Tabla | Crecimiento estimado por año | Comentario |
|---|---|---|
| `inspections_inspection_answer` | ~600.000 filas (300 × 52 semanas × ~37 elementos) | La mayor tabla de negocio; índices por `inspection_id` |
| `vehicles_odometer_reading` | ~200.000 (2 por asignación) | Índice `(vehicle_id, recorded_at DESC)` |
| `assignments_assignment` | ~100.000 | GiST por exclusión |
| `audit_log` | 1 a 3 millones | BRIN; particionado mensual solo si la retención (P26) y el volumen real lo exigen |
| `notifications_alert` | decenas de miles | Deduplicación por clave única |
| `documents_attachment` | ~50.000 metadatos | El peso real está en el volumen de archivos (fotos de 0,5 a 3 MB: decenas de GB al año), a dimensionar con P18 y P28 |

Con estos órdenes de magnitud PostgreSQL no necesita particionado ni réplicas al inicio; los planes de ejecución se revisarán con datos reales en la Fase 8.

### 13. Datos personales — FIRME en el principio
- Datos personales en el esquema: conductores (identificación, teléfono, correo, licencia), usuarios (nombre, correo) e IP en la auditoría. Aplica la Ley Orgánica de Protección de Datos Personales de Ecuador (pendiente de confirmar con el usuario, ver `docs/ROADMAP.md`). Las tareas que creen estas tablas son R3.
- Minimización: no se guarda ningún dato personal que la especificación no pida (nada de dirección, fecha de nacimiento, foto de rostro).
- La auditoría excluye siempre secretos (hash de contraseña, tokens). Si guarda valores personales anteriores y nuevos, su acceso queda restringido al rol de auditoría (P26).
- Semillas y datos de prueba: sin datos personales reales.
- Los puntos de licencia (`drivers_license_points_record`) son un dato personal más del conductor: mismo tratamiento.

### 14. Unidad, vehículo y precarga — FIRME
- **"Unidad" en el diseño = `vehicle` en los identificadores.** Cada unidad de la flota mixta, motorizada o remolcada, es una fila de `vehicles_vehicle`; tablas y columnas conservan `vehicle` (`vehicle_id`, `documents_vehicle_document`) para no duplicar el modelo ni romper el vocabulario de la especificación. El tipo de unidad (`vehicles_unit_type`) decide qué columnas aplican.
- **Precarga**: los datos iniciales de los catálogos aprobados por el usuario (tipos de unidad, categorías de licencia, tipos de documento, códigos del MTOP) y de `core_setting` (30 puntos, 5 años) los carga una migración de datos como filas editables. No son `DEFAULT` del esquema ni constantes del código, y cambiarlos no requiere programar. La normativa sin confirmar (pesos de la Tabla del MTOP, revisión técnica de remolcados) se precarga vacía o se marca **a verificar**.
- **Documentos vencidos y puntos bajos no bloquean nada** en el esquema (decisión del usuario para documentos; DB-9 para puntos).
