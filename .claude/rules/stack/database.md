---
# Regla de stack de base de datos. Debe coincidir con factory.config.json → paths.database.
# Con Django el esquema vive en los modelos y migraciones de cada app: esas rutas son de
# database-engineer aunque estén dentro de src/backend/.
paths:
  - "src/backend/apps/*/models.py"
  - "src/backend/apps/*/models/**"
  - "src/backend/apps/*/migrations/**"
  - "src/database/**"
  - "docs/database/**"
  - ".worktrees/*/src/backend/apps/*/models.py"
  - ".worktrees/*/src/backend/apps/*/models/**"
  - ".worktrees/*/src/backend/apps/*/migrations/**"
  - ".worktrees/*/src/database/**"
  - ".worktrees/*/docs/database/**"
---

# Reglas de stack — Base de datos (PostgreSQL 18 · migraciones de Django 6.1 · psycopg 3.3)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-001. Dueño: software-architect. Cambios: solo con tu aprobación.
> El modelo de datos detallado lo diseña database-engineer en `docs/database/` (TASK-004); esta regla fija cómo se implementa.

## 1. Estándares de programación
- PostgreSQL 18.x (imagen oficial `postgres:18`), driver `psycopg` 3.3 (`psycopg[c]` o `psycopg[binary]`, se fija en Fase 2). Codificación UTF8; zona del servidor UTC (la aplicación convierte a `America/Guayaquil`).
- **El esquema se gestiona solo con migraciones de Django** (especificación §13). Prohibido alterar el esquema a mano en un entorno. Una migración por cambio coherente, con nombre descriptivo (`--name`), revisada y reversible cuando sea posible (`RunSQL` con `reverse_sql`, `RunPython` con función inversa).
- **Migraciones destructivas** (borrar tabla o columna, cambiar tipo con pérdida, borrar datos) solo en una tarea R3 con aprobación del usuario y respaldo previo verificado. Se aplican en dos pasos: primero se deja de usar la columna, después se elimina.
- **Integridad en la BD además de en la aplicación** (especificación §2 y §17.8): `NOT NULL` por defecto; `CheckConstraint` para rangos y valores (kilometraje ≥ 0, porcentajes 0–100, fechas coherentes); `UniqueConstraint` con `condition` para unicidades parciales (una asignación activa por vehículo, una alerta abierta por clave de deduplicación); claves foráneas con `on_delete=PROTECT` hacia entidades históricas (nunca `CASCADE` sobre historial).
- **Restricciones de exclusión nativas**: los rangos de tiempo que no deben solaparse (asignaciones, montajes de llantas, enganches) usan `django.contrib.postgres.constraints.ExclusionConstraint` en `Meta.constraints`, con `condition` para las parciales (`voided_at IS NULL`) y rangos `[)`. **No van por `RunSQL`**. La extensión `btree_gist` se crea en `src/database/initdb/` y además se declara en la primera migración que la necesita con `django.contrib.postgres.operations.BtreeGistExtension()` (idempotente), para que una base creada desde cero por las pruebas la tenga.
- **Anulación lógica**: las tablas históricas (mantenimientos, inspecciones, asignaciones, registros de kilometraje, enganches y las que fije `docs/database/`) llevan los campos de anulación (`voided_at`, `voided_by`, `void_reason`) y el disparador que rechaza `DELETE` y `TRUNCATE` (§Qué se crea con `migrations.RunSQL`, tipo 1). **El gestor por defecto (`objects`) no filtra**: devuelve todas las filas, también las anuladas, para que el historial, la auditoría y las FK no pierdan filas sin que se note. Los selectores filtran siempre con métodos explícitos del queryset (`.active()`, `.voided()`). Prohibido un gestor por defecto que oculte las anuladas.
- **Auditoría append-only**: la tabla de auditoría rechaza `UPDATE`, `DELETE` y `TRUNCATE` mediante disparador (tipo 2); el rol de ejecución solo tiene `INSERT` y `SELECT` sobre ella.
- **Roles** (mínimo privilegio; `TRUNCATE` no activa los disparadores de `DELETE` y el propietario de una tabla puede desactivar sus disparadores, así que los privilegios son la primera barrera y los disparadores la segunda):
  - **Rol propietario** (`fleet_owner`): dueño del esquema y de todas las tablas; solo lo usan las migraciones. Sin `SUPERUSER`. Su credencial solo existe en el servicio puntual `migrate` de Compose (`infra.md` §1); nunca en `backend`, `worker` ni `scheduler`.
  - **Rol de ejecución** (`fleet_app`): el que usan `backend`, `worker` y `scheduler`. Sin `SUPERUSER`, `CREATEDB`, `CREATEROLE`, `BYPASSRLS` ni propiedad de ningún objeto. Privilegios **explícitos**, nunca `GRANT ALL`: `USAGE` en el esquema; `SELECT`, `INSERT`, `UPDATE` en las tablas de negocio; `DELETE` solo en las tablas no protegidas (las que `docs/database/` no marca como históricas); `USAGE`, `SELECT` en las secuencias. **Nunca** `TRUNCATE`, `REFERENCES` ni `TRIGGER`. En la auditoría, solo `INSERT` y `SELECT`.
  - **Tablas futuras**: `ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner IN SCHEMA public GRANT SELECT, INSERT, UPDATE ON TABLES TO fleet_app` (y `USAGE, SELECT ON SEQUENCES`) en `src/database/initdb/`, ejecutado en la base de la aplicación **y en `template1`**: los privilegios por defecto son de cada base, y así las bases `test_*` que crean las pruebas los heredan. El `DELETE` de una tabla no protegida y la retirada de `UPDATE` en la auditoría se conceden o revocan en la migración que crea la tabla, con `RunSQL` y `reverse_sql` (son privilegios, no objetos nuevos: no amplían la lista cerrada).
  - **Pruebas**: pytest-django necesita crear la base `test_*`. En desarrollo y pruebas, un rol de pruebas distinto (con `CREATEDB`) definido solo en `compose.override.yaml`; en producción ningún rol de la aplicación tiene `CREATEDB`.
    - **La propiedad se reproduce en pruebas**: el rol de pruebas es miembro de `fleet_owner` y de `fleet_app`, y la configuración de pruebas ejecuta `SET ROLE fleet_owner` en cada conexión a la base `test_*` (manejador de la señal `connection_created` que comprueba el nombre de la base; la conexión de mantenimiento que crea la base no lo hace). Así las migraciones crean tablas, funciones y disparadores con propietario `fleet_owner`, como en producción, y se aplican sus privilegios por defecto y los `GRANT`/`REVOKE` de cada migración.
    - **Prueba de privilegios** (integración): primero comprueba que el propietario de cada tabla de negocio es `fleet_owner` (`pg_tables.tableowner`); si no, falla, porque el resto de la prueba no tendría sentido. Después, con `has_table_privilege('fleet_app', …)`, comprueba en positivo lo que sí debe tener (`SELECT`, `INSERT`, `UPDATE` en las tablas de negocio; `DELETE` en las no protegidas; `INSERT`, `SELECT` en la auditoría; `USAGE` en las secuencias) y en negativo lo que no (`TRUNCATE`, `REFERENCES`, `TRIGGER` en todas; `DELETE` en las protegidas; `UPDATE`, `DELETE` en la auditoría). Para al menos una tabla protegida y la auditoría, lo confirma ejecutando la sentencia con `SET ROLE fleet_app` y esperando `InsufficientPrivilege`.
  - Los scripts de creación de roles, privilegios por defecto y extensiones viven en `src/database/initdb/` (database-engineer); el reparto de credenciales entre contenedores lo implementa devops-engineer en la Fase 2 según `infra.md` §1.
- **Qué valida la base y qué el servicio**: las restricciones declarativas de `Meta.constraints` (`CHECK`, únicas, exclusiones) no se vuelven a programar en el servicio. El servicio llama a `Model.validate_constraints()` (o `full_clean()`) para dar el error accionable antes de escribir, y además traduce el `IntegrityError` que llegue por concurrencia a un error tipado de `core.errors` según el **nombre de la restricción** (`exc.__cause__.diag.constraint_name` en psycopg 3), con un mapa nombre → código de error por app. Solo las reglas creadas por `RunSQL` (FK compuestas, disparadores) necesitan, si se quiere un mensaje propio, una comprobación en el servicio, y también se traducen por nombre. Las reglas de negocio compuestas que dependen de decisiones del usuario (política de elegibilidad de la asignación, efectos de una inspección o de una retención) van en el servicio con `select_for_update`, nunca en disparadores ni en restricciones.

### Qué se crea con `migrations.RunSQL` (lista cerrada)
Django 6.1 no crea claves foráneas de varias columnas, disparadores ni vistas. Solo estos objetos van por `RunSQL`; cualquier otro exige cambiar esta regla (aprobación del usuario) o un ADR. **No se usa `django-pgtrigger`** ni otra dependencia para disparadores: sería una dependencia de producción nueva.

1. **Claves foráneas compuestas**, para dos fines con la misma técnica:
   - *coherencia de tipo*: unidad ↔ tipo de unidad motorizado o remolcado, enganche ↔ regla de enganche entre tipos, documento ↔ nivel del tipo de documento;
   - *coherencia de pertenencia*: la fila referenciada pertenece al mismo padre que la fila origen (p. ej. la licencia renovada y el saldo de puntos son del mismo conductor, la tarea es del plan del registro, las inspecciones de entrega y recepción son de la unidad de la asignación, la foto y la retención de un elemento son de la misma inspección). El destino declara `UniqueConstraint` sobre `(id, <padre>_id)`.
   Las dos cumplen las mismas condiciones:
   - El modelo declara la FK simple de Django (para navegar con el ORM y para que el autodetector la conozca) y, en el modelo destino, el `UniqueConstraint` sobre las columnas referenciadas (`(id, is_motorized)`, `(id, level)`, `(id, driver_id)`…).
   - La FK compuesta respeta la dirección del grafo de módulos como cualquier otra FK (§3).
   - Solo la FK compuesta va en `RunSQL`, en la misma migración que crea la tabla origen o en la siguiente, con nombre explícito `<tabla>_<columnas>_fk` (≤ 63 caracteres), `ON DELETE RESTRICT` y `ON UPDATE RESTRICT` salvo justificación en `docs/database/`, y `reverse_sql` que la elimina.
   - **No `DEFERRABLE`**: la violación aparece en la sentencia que la causa y el servicio la traduce por nombre. Si un caso concreto necesita diferirla (inserción circular en una transacción), se justifica en la ficha de la tabla.
2. **Disparadores**, exactamente estos cinco tipos:
   1. rechazar el borrado físico en las tablas protegidas: `DELETE` (disparador `BEFORE DELETE ... FOR EACH ROW`) y `TRUNCATE` (disparador `BEFORE TRUNCATE ... FOR EACH STATEMENT`);
   2. auditoría solo de inserción: rechazar `UPDATE` y `DELETE` (por fila) y `TRUNCATE` (por sentencia) en la tabla de auditoría;
   3. kilometraje: fijar `previous_km` de la lectura nueva y actualizar `current_odometer_km` de la unidad;
   4. filas anuladas inmutables: rechazar `UPDATE` de una fila con `voided_at` informado;
   5. inspecciones finalizadas inmutables: rechazar `UPDATE` de una inspección finalizada y de sus resultados, salvo por el procedimiento de corrección que define `docs/database/`. **Incluye la versión de plantilla publicada o retirada**: la inspección referencia la versión exacta y no copia los textos, así que esa versión forma parte del historial de la inspección y cambia por el mismo motivo. En la versión, el disparador solo admite la transición `PUBLISHED → RETIRED`; en sus secciones y elementos rechaza `INSERT`, `UPDATE` y `DELETE` cuando la versión no está en borrador. No es un sexto tipo.
   - **El anti-`TRUNCATE` no es un sexto tipo**: es la misma regla que los tipos 1 y 2 (no borrar historial ni auditoría), con el mismo motivo de cambio y el mismo código de error. PostgreSQL solo admite `TRUNCATE` en disparadores por sentencia, así que cada tabla de los tipos 1 y 2 lleva **una función y dos disparadores**: `<tabla>_<regla>_trg` (por fila) y `<tabla>_<regla>_truncate_trg` (por sentencia); la función distingue `TG_OP`. Los demás tipos llevan una función y un disparador.
   - Función `<tabla>_<regla>_fn()` y disparador(es) `<tabla>_<regla>_trg`, en `RunSQL` con `reverse_sql` que elimina todos. Las funciones son `SECURITY INVOKER` (el valor por defecto, escrito de forma explícita) y fijan `SET search_path = pg_catalog, public`, para que ningún objeto con el mismo nombre en otro esquema las suplante. El mensaje de error del disparador lleva un código (`ERRCODE` y texto estable) que `core.errors` traduce.
3. **Vistas**: solo con justificación escrita en `docs/database/` (consulta que el ORM no puede expresar o SQL crudo que necesite `reports`), con modelo `managed=False` y `reverse_sql`. El kilometraje derivado **no** es una vista: es el selector único de `vehicles` (`docs/ARCHITECTURE.md` §Kilometraje de las unidades).

Cada objeto creado por `RunSQL` tiene una **prueba de presencia** que consulta `pg_constraint`, `pg_trigger` o `pg_views` por su nombre y falla si falta, más una prueba de comportamiento (§4).
- Tipos: dinero `NUMERIC(12,2)` (`DecimalField`); kilometraje `integer`/`bigint` en km; fechas de vencimiento `date`; marcas de tiempo `timestamptz`; valores enumerados como `TextChoices` con `CheckConstraint`; datos semiestructurados (valores de auditoría, parámetros de reglas) en `jsonb`.
- Identificadores: clave primaria `bigint` autoincremental (`BigAutoField`); un `uuid` adicional solo en dos casos, que nunca son el mismo valor:
  - `client_request_id`: lo genera el navegador para que un reenvío de inspecciones y fotos no duplique el registro (no hay modo sin conexión). La unicidad en la base es la que fije `docs/database/`; el servicio **solo devuelve el registro existente si lo creó el mismo actor**. Si el UUID pertenece a otro actor responde `Conflict` sin datos del registro (evita un IDOR a través de la clave de idempotencia).
  - `storage_key`: nombre del archivo de un adjunto en disco. Lo genera **siempre el servidor** (`uuid4`), nunca se acepta del cliente y no se expone en la API.
- Consultas: siempre parametrizadas. SQL crudo solo en migraciones o selectores justificados, con parámetros.
- Modelos (`models.py`): campos, `Meta` (restricciones, índices, permisos personalizados, `ordering`), `__str__` y querysets de filtrado. Sin reglas de negocio (van en `domain`/`services`, ver `backend.md`).
- Datos iniciales: los catálogos y valores configurables se cargan con migraciones de datos solo si el usuario aportó los valores; la especificación prohíbe valores ficticios como definitivos (§17.3).

## 2. Estructura de directorios
```
src/backend/apps/<app>/
  models.py | models/         # esquema de la app (database-engineer)
  migrations/                 # migraciones de Django de la app (database-engineer)
src/database/
  initdb/                     # SQL que ejecuta el contenedor PostgreSQL al inicializar: roles, extensiones
  scripts/                    # consultas de verificación de integridad y apoyo a respaldo/restauración
docs/database/                # modelo entidad-relación (Mermaid), tablas, índices, restricciones
                              # (organización interna: database-engineer, TASK-004)
```
- Coincide con `factory.config.json → paths.database`.
- El resto de `src/backend/` es de backend-developer (`backend.md`). database-engineer no edita `services`, `domain`, `api` ni `selectors`.
- Los scripts de respaldo y restauración son de devops-engineer (`infra/backup/`); database-engineer define qué se respalda y cómo se verifica la restauración.

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones obligatorios. En este stack:
- **Integridad declarativa primero**: toda invariante expresable en SQL se declara como restricción; la aplicación valida además para dar errores accionables (defensa en profundidad).
- **Invariantes entre filas**: bloqueo pesimista en el servicio (`select_for_update`) más restricción parcial o de exclusión en BD.
- **Historial inmutable**: los registros históricos no se editan in situ cuando la especificación exige trazabilidad (kilometraje, inspección finalizada): se corrigen con un registro nuevo y auditoría.
- **Índices** guiados por consultas reales: claves foráneas, filtros de listados (estado, vehículo, fechas) y búsquedas de alertas abiertas. Cada índice no trivial se justifica en `docs/database/`.
- **Sin relaciones polimórficas genéricas** (`GenericForeignKey`) para datos de negocio: FK reales.
- **Dirección de las FK = dirección del grafo de módulos** (`docs/ARCHITECTURE.md` §Reglas de dependencia): una tabla solo apunta a tablas de su app o de apps inferiores. **Única excepción, cerrada**: las columnas de actor (`created_by`, `voided_by`, `actor_id`, `authorized_by`…) de cualquier app pueden apuntar al modelo de usuario mediante `settings.AUTH_USER_MODEL`, con `on_delete=PROTECT` y sin importar `users` (`docs/ARCHITECTURE.md` §Reglas de dependencia, regla 5). La prueba de dirección de FK admite ese destino y ningún otro. **La tabla genérica vive en el módulo inferior y el vínculo con el registro de dominio vive en el módulo de ese dominio** (§Vínculos entre módulos): adjuntos como modelo abstracto de `core` más una tabla concreta por módulo con FK `NOT NULL`; alertas con `<dominio>_alert_link(alert_id UNIQUE, <registro>_id)`; retenciones y cambios de estado de la unidad sin FK al origen, con la FK en el registro superior que los causa. No se usan arcos exclusivos de FK nulas que apunten hacia módulos superiores.
- **Catálogos**: cada uno en la app dueña de su significado (`docs/ARCHITECTURE.md` §Dónde viven los catálogos), con el bloque común (código, nombre, activo, orden, trazabilidad) como modelo abstracto de `core`. Un valor referenciado no se borra: se desactiva.

## 4. Frameworks de testing
- Unitarias: pruebas de restricciones y disparadores con `pytest-django` sobre PostgreSQL efímero, nunca SQLite (insertar datos que violan la restricción y esperar `IntegrityError` con el nombre de restricción esperado) en `apps/<app>/tests/test_models_<tema>.py` → comando `test_unit`.
- Presencia de los objetos de `RunSQL`: una prueba por app consulta `pg_constraint` y `pg_trigger` (y `pg_views` si hay vistas) con la lista de nombres que la app declara y falla si alguno falta (en los tipos 1 y 2, los dos disparadores). La de comportamiento incluye un `TRUNCATE` ejecutado con el rol propietario, que el disparador rechaza.
- Privilegios del rol de ejecución: prueba de integración con migraciones ejecutadas como `fleet_owner`, comprobación de propietario y comprobaciones positivas y negativas (§1, Roles, Pruebas).
- Concurrencia de restricciones entre filas (exclusiones, únicas parciales, `select_for_update`): pruebas con dos transacciones reales (`testing.md` §3).
- Integración: aplicar todas las migraciones desde cero sobre PostgreSQL efímero forma parte de `test_integration` (la base de pruebas se crea con migraciones, no con `--nomigrations`).
- `build` ejecuta `makemigrations --check --dry-run`: un cambio de modelo sin migración rompe el build.
- Las migraciones de datos llevan prueba de ida y, si son reversibles, de vuelta.

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos | migraciones `NNNN_<descripcion_snake>.py` | `0003_add_tire_position_constraint.py` |
| Clases / tipos | modelos `PascalCase` en singular | `OdometerReading`, `VehicleDocument` |
| Funciones / variables | campos `snake_case`, unidades en el nombre | `odometer_km`, `expires_on`, `cost_usd` |
| Tablas / columnas (BD) | `Meta.db_table` explícito: `<app>_<entidad_en_snake_case_singular>`; si la entidad empieza por el nombre de la app no se repite; columnas `snake_case`; FK `<rol>_id` | `vehicles_odometer_reading`, `maintenance_record`, `audit_log`, `authorized_by_id` |
| Restricciones | `<tabla>_<regla>_<tipo>` (`_uniq`, `_chk`, `_excl`, `_fk`), ≤ 63 caracteres, nombre explícito siempre | `assignments_assignment_vehicle_overlap_excl` |
| Índices | `<tabla>_<columnas>_idx`, ≤ 63 caracteres | `alerts_alert_status_type_idx` |
| Disparadores | función `<tabla>_<regla>_fn`, disparador `<tabla>_<regla>_trg` | `audit_log_append_only_trg` |
| Valores codificados | mayúsculas en inglés (`TextChoices`); la etiqueta en español la pone la aplicación | `AVAILABLE`, `SAFETY_SUSPENDED` |
| Fechas / horas | `*_on` para `date`, `*_at` para `timestamptz` | `expires_on`, `voided_at` |

## 6. Herramientas de análisis estático
- Linter / formateador: el de `backend.md` (`ruff`, `mypy`) cubre modelos y migraciones → comando `lint`. `makemigrations --check` en `build`.
- Seguridad / dependencias: `pip-audit` cubre `psycopg`; revisión de privilegios de roles por security-engineer en tareas R3 → comando `security_scan`.
