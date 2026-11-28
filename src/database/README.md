# `src/database/` — inicialización y verificación de PostgreSQL

> Dueño: `database-engineer`. Regla: [`.claude/rules/stack/database.md`](../../.claude/rules/stack/database.md) § 1 (Roles). Aplicación al esquema: [`docs/database/README.md`](../../docs/database/README.md) § 9.5. Creado en TASK-008 (2026-11-25).

## Contenido
| Ruta | Qué hace |
|---|---|
| `initdb/10-fleet-roles.sh` | Punto de entrada. Lo ejecuta la imagen `postgres:18` al inicializar un volumen vacío (este directorio se monta en `/docker-entrypoint-initdb.d/`). Valida **todas** las variables antes de cambiar nada y aplica los `sql/` en orden |
| `initdb/sql/01-roles.sql` | Crea `fleet_owner`, `fleet_app` y `fleet_odometer_writer`, fija sus atributos y credenciales y la pertenencia `fleet_odometer_writer → fleet_owner` |
| `initdb/sql/02-test-role.sql` | Solo desarrollo y pruebas: `fleet_test` (`CREATEDB`, miembro de `fleet_owner` y `fleet_app`) |
| `initdb/sql/03-app-database-acl.sql` | Base de la aplicación: `PUBLIC` sin privilegios; `CONNECT` solo a `fleet_owner` y `fleet_app` |
| `initdb/sql/04-schema-privileges.sql` | En la base de la aplicación **y en `template1`**: `btree_gist`, `ALTER SCHEMA public OWNER TO fleet_owner`, `USAGE` explícito, privilegios por defecto para `fleet_app` y funciones nuevas sin `EXECUTE` para `PUBLIC` |
| `initdb/sql/session-base.sql` | Se incluye (`\ir`) en toda sesión: `search_path = pg_catalog, pg_temp` |
| `initdb/sql/session-secrets.sql` | Se incluye en las sesiones que fijan credenciales (01 y 02): `session-base.sql`, sin registro de sentencias y `password_encryption = 'scram-sha-256'` |
| `initdb/sql/query-role-exists.sql` | Consulta de solo lectura que usa el script para saber si existe `fleet_test` |
| `scripts/verify-roles.sh` + `verify-roles.sql` | Comprueba contra una base real roles, pertenencias y privilegios (`pg_roles`, `pg_auth_members`, `pg_has_role`, `has_*_privilege`, `aclexplode`). Solo lee |
| `tests/test_review_regressions.sh` | Pruebas de regresión de `database-engineer` para las correcciones de la revisión (ISSUE-048, 050, 051, 052 y 053), con `psql` y `docker` falsos; reutiliza `tests/database/lib.sh`. Sin Docker: `bash src/database/tests/test_review_regressions.sh` |

Los `.sql` están en `initdb/sql/` para que el entrypoint de la imagen no los ejecute por su cuenta: solo procesa el primer nivel del directorio.

## Roles que se crean
| Rol | Atributos | Pertenencia | Privilegios que concede este directorio |
|---|---|---|---|
| `fleet_owner` | `LOGIN`, `NOINHERIT`, sin `SUPERUSER`, `CREATEDB`, `CREATEROLE`, `REPLICATION` ni `BYPASSRLS` | Miembro de `fleet_odometer_writer` con `INHERIT TRUE, SET TRUE` (la regla: `GRANT fleet_odometer_writer TO fleet_owner`) | Dueño de `public`; `CONNECT` en la base |
| `fleet_app` | `LOGIN`, `NOINHERIT`, sin atributos elevados | Ninguna | `CONNECT` en la base; `USAGE` en `public`; por defecto `SELECT, INSERT, UPDATE` en tablas y `USAGE, SELECT` en secuencias que cree `fleet_owner` |
| `fleet_odometer_writer` | `NOLOGIN`, sin contraseña, sin atributos elevados | Su único miembro es `fleet_owner` | `USAGE` en `public` |
| `fleet_test` (solo desarrollo y pruebas) | `LOGIN`, `CREATEDB`, `NOINHERIT` | Miembro de `fleet_owner` y `fleet_app` con `SET TRUE, INHERIT FALSE` | Ninguno propio: actúa con `SET ROLE` |

Ninguna pertenencia tiene `ADMIN OPTION`.

**Por qué `fleet_owner` hereda de `fleet_odometer_writer`**: desde PostgreSQL 16, actuar como dueño de un objeto exige heredar los privilegios de su rol propietario. Las migraciones del tipo 3 (`database.md` § 1) crean `vehicles_odometer_reading_apply_km_fn` como `fleet_owner` y le cambian el dueño a `fleet_odometer_writer`; después, su `REVOKE EXECUTE`, un `CREATE OR REPLACE` y el `DROP FUNCTION` del `reverse_sql` solo funcionan si `fleet_owner` hereda. La herencia no amplía nada: los privilegios de columna de `fleet_odometer_writer` son un subconjunto de los que `fleet_owner` ya tiene como dueño de las tablas. `INHERIT TRUE` se escribe de forma explícita porque `fleet_owner` es `NOINHERIT`, y en PostgreSQL 16+ ese atributo es el valor por defecto de sus pertenencias nuevas.

Decisiones de este directorio que la regla no fija (más estrictas, a revisar por `security-engineer` y `software-architect`):
- Roles `NOINHERIT` y pertenencias de `fleet_test` con `INHERIT FALSE`: las pruebas usan los privilegios de `fleet_owner` y `fleet_app` solo con `SET ROLE` explícito, como hace la configuración de pruebas.
- Base de la aplicación sin `CONNECT` ni `TEMPORARY` para `PUBLIC`, y `fleet_app` sin `TEMPORARY`: la sesión de la aplicación no puede crear `pg_temp`. Si algún componente necesitara tablas temporales, se concede en una tarea.
- `PUBLIC` sin `USAGE` en `public` (lo conservaba tras el cambio de propietario); los roles que lo necesitan lo reciben de forma explícita.
- Funciones nuevas de `fleet_owner` sin `EXECUTE` para `PUBLIC` (`ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC`, global en cada base: uno por esquema no podría retirarlo). Las funciones de disparador se ejecutan igual; el `REVOKE EXECUTE` de la migración del tipo 3 sigue siendo obligatorio y queda como segunda barrera.

## Qué queda para las migraciones de la Fase 3
Las tablas aún no existen, así que estos privilegios los concede o revoca la migración que crea cada tabla o columna (`RunSQL` con `reverse_sql`), según `database.md` § 1 y `docs/database/README.md` § 9.5:
- `DELETE` de `fleet_app` en las tablas no protegidas y retirada de `UPDATE` en las de solo inserción ([`docs/database/integrity.md`](../../docs/database/integrity.md) § 5.1).
- `REVOKE UPDATE` de tabla y `GRANT UPDATE (<columnas>)` de `fleet_app` en `vehicles_vehicle` y `vehicles_odometer_reading`.
- Privilegios de columna de `fleet_odometer_writer` y el `GRANT`/`REVOKE CREATE ON SCHEMA public` temporal para el cambio de dueño de `vehicles_odometer_reading_apply_km_fn`, con su `REVOKE EXECUTE ... FROM PUBLIC`.
- `BtreeGistExtension()` en la primera migración con una restricción de exclusión (aquí ya está creada, así que esa operación no exige privilegios).

## Variables de entorno del servicio `db` (las aporta `devops-engineer`, `infra.md` § 1)
| Variable | Obligatoria | Uso |
|---|---|---|
| `POSTGRES_USER` | La de la imagen | Superusuario |
| `POSTGRES_DB` | Sí | Base de la aplicación. Se rechazan `postgres`, `template0`, `template1` y un valor igual a `POSTGRES_USER` (lo que pone la imagen si no se define) |
| `FLEET_OWNER_PASSWORD_SCRAM` | Sí | **Verificador SCRAM** de la contraseña de `fleet_owner`, no la contraseña (contrato abajo) |
| `FLEET_APP_PASSWORD` | Sí | Contraseña de `fleet_app`. Además de `db`, la reciben `backend`, `worker` y `scheduler` |
| `FLEET_TEST_PASSWORD` | No | Solo en `compose.override.yaml`. Si falta, `fleet_test` no se crea |

- Cada credencial admite `<VARIABLE>_FILE` (ruta de un secreto de Docker), como `POSTGRES_PASSWORD_FILE`. Definir las dos variantes es un error.
- Nada se recorta en silencio:
  - la variable se toma tal cual y no admite ningún salto de línea, tampoco al final;
  - del archivo de `_FILE` se descarta **exactamente un** `\n` final (LF). Dos o más, o un `\r` final (archivo con final CRLF), son un error que nombra la variable `_FILE`;
  - un `_FILE` que apunta a un archivo vacío (o con solo `\n`) es un error, también `FLEET_TEST_PASSWORD_FILE`. Solo la **variable** vacía (`FLEET_TEST_PASSWORD=""` o `FLEET_TEST_PASSWORD_FILE=""`) significa "sin rol de pruebas".
- `FLEET_APP_PASSWORD` y `FLEET_TEST_PASSWORD`: mínimo 16 caracteres, distintas entre sí y en claro (un texto con forma de hash de PostgreSQL se rechaza).
- `db` **nunca** recibe la contraseña en claro de `fleet_owner`: si llega `FLEET_OWNER_PASSWORD` o `FLEET_OWNER_PASSWORD_FILE`, el script falla. Esa contraseña solo la recibe el servicio `migrate` (`database.md` § 1, `infra.md` § 1).
- Todo se valida antes de cambiar nada; los mensajes de error nombran la variable, nunca su valor.
- Las credenciales llegan a `psql` por su entorno (`\getenv`), no por la línea de órdenes. Las sesiones que las fijan desactivan el registro de sentencias, también por muestreo (`log_statement`, `log_min_duration_statement`, `log_min_duration_sample`, `log_transaction_sample_rate`, `log_min_error_statement`, `pg_stat_statements.track_utility`), y fijan `password_encryption = 'scram-sha-256'`.

### Contrato de `FLEET_OWNER_PASSWORD_SCRAM`
- Formato, el mismo que guarda `pg_authid.rolpassword`: `SCRAM-SHA-256$<iteraciones>:<sal>$<StoredKey>:<ServerKey>`, en una sola línea.
  - `<iteraciones>`: entero de 4096 (valor por defecto de PostgreSQL) o más.
  - `<sal>`: base64 estándar, no vacía (PostgreSQL usa 16 bytes aleatorios).
  - `<StoredKey>` y `<ServerKey>`: base64 de 32 bytes (SHA-256), 44 caracteres.
- Se calcula según RFC 5802/7677 a partir de la contraseña que recibe `migrate`, con una sal aleatoria nueva cada vez. Lo genera quien genera las credenciales (`infra/scripts/ensure-env.sh`, TASK-009, `devops-engineer`); este directorio no lo calcula.
- Quien lo genera garantiza además lo que `db` no puede comprobar, porque solo ve el hash: que la contraseña de `fleet_owner` tiene al menos 16 caracteres y es distinta de `FLEET_APP_PASSWORD` y de `FLEET_TEST_PASSWORD`.
- El script valida el formato sin imprimirlo y, tras el `ALTER ROLE`, comprueba que PostgreSQL lo guardó tal cual (si no lo reconociera como verificador, lo trataría como una contraseña en claro); si no, falla y la transacción se deshace.
- Rotación: nueva contraseña para `migrate`, verificador nuevo para `db`, y repetir el script (abajo).

## Ejecución
- **Inicialización**: automática la primera vez que arranca `db` con el volumen vacío. Para la imagen, montar `src/database/initdb` en `/docker-entrypoint-initdb.d` (solo lectura). El script es ejecutable; si el bit de ejecución se pierde, se relanza solo.
- **Repetición** (idempotente; p. ej. tras rotar una credencial): `docker compose exec db /docker-entrypoint-initdb.d/10-fleet-roles.sh`. Vuelve a fijar atributos, credenciales, pertenencias y privilegios; no borra nada. Si `fleet_test` existe y no se recibe `FLEET_TEST_PASSWORD`, solo avisa: borrar un rol es manual y requiere aprobación. Si la consulta de existencia falla, el script se detiene.
- **Verificación**, con la pila levantada, desde la raíz del repositorio:
  - desarrollo: `bash src/database/scripts/verify-roles.sh --compose --expect-test-role`
  - producción: `bash src/database/scripts/verify-roles.sh --compose`
  - fuera de Compose: `bash src/database/scripts/verify-roles.sh --database <base>`, con la conexión en las variables de libpq.
  Imprime `PASS`/`FAIL` por comprobación y siempre ejecuta las dos pasadas (base de la aplicación y `template1`). Sale con 0 si todo pasa, con 1 si alguna comprobación falla y con 2 ante un error de uso, sin consultar la base: opción desconocida, `--database` sin valor, `--compose` y `--database` a la vez, ninguna base indicada fuera de Compose, o un servicio `db` sin `POSTGRES_DB` (en ese caso `--compose` solo lee el entorno del contenedor). Las comprobaciones que dependen de tablas de la Fase 3 pasan trivialmente mientras no existan; las que necesitan las listas de tablas protegidas, de solo inserción y de columnas son de la prueba de integración de privilegios de la Fase 3.

## Seguridad de las sesiones de superusuario
Los scripts de `initdb/` y `verify-roles.sql` se ejecutan como superusuario en bases cuyo esquema `public` es de `fleet_owner`, que podría haber dejado allí funciones u operadores con el nombre de los de `pg_catalog` (CVE-2018-1058). Por eso toda sesión fija `search_path = pg_catalog, pg_temp` antes de cualquier otra sentencia, las funciones se llaman calificadas (`pg_catalog.`) y las comparaciones de `verify-roles.sql` usan tipos idénticos u operadores calificados (`OPERATOR(pg_catalog.<@)`).
