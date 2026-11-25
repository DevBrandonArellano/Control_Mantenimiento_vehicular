# `src/database/` — inicialización y verificación de PostgreSQL

> Dueño: `database-engineer`. Regla: [`.claude/rules/stack/database.md`](../../.claude/rules/stack/database.md) § 1 (Roles). Aplicación al esquema: [`docs/database/README.md`](../../docs/database/README.md) § 9.5. Creado en TASK-008 (2026-11-25).

## Contenido
| Ruta | Qué hace |
|---|---|
| `initdb/10-fleet-roles.sh` | Punto de entrada. Lo ejecuta la imagen `postgres:18` al inicializar un volumen vacío (este directorio se monta en `/docker-entrypoint-initdb.d/`). Valida las variables y aplica los `sql/` en orden |
| `initdb/sql/01-roles.sql` | Crea `fleet_owner`, `fleet_app` y `fleet_odometer_writer`, fija sus atributos y contraseñas y la pertenencia `fleet_odometer_writer → fleet_owner` |
| `initdb/sql/02-test-role.sql` | Solo desarrollo y pruebas: `fleet_test` (`CREATEDB`, miembro de `fleet_owner` y `fleet_app`) |
| `initdb/sql/03-app-database-acl.sql` | Base de la aplicación: `PUBLIC` sin privilegios; `CONNECT` solo a `fleet_owner` y `fleet_app` |
| `initdb/sql/04-schema-privileges.sql` | En la base de la aplicación **y en `template1`**: `btree_gist`, `ALTER SCHEMA public OWNER TO fleet_owner`, `USAGE` explícito y privilegios por defecto para `fleet_app` |
| `scripts/verify-roles.sh` + `verify-roles.sql` | Comprueba contra una base real roles, pertenencias y privilegios (`pg_roles`, `pg_auth_members`, `pg_has_role`, `has_*_privilege`, `aclexplode`). Solo lee |

Los `.sql` están en `initdb/sql/` para que el entrypoint de la imagen no los ejecute por su cuenta: solo procesa el primer nivel del directorio.

## Roles que se crean
| Rol | Atributos | Pertenencia | Privilegios que concede este directorio |
|---|---|---|---|
| `fleet_owner` | `LOGIN`, `NOINHERIT`, sin `SUPERUSER`, `CREATEDB`, `CREATEROLE`, `REPLICATION` ni `BYPASSRLS` | Miembro de `fleet_odometer_writer` con `SET TRUE, INHERIT FALSE` | Dueño de `public`; `CONNECT` en la base |
| `fleet_app` | `LOGIN`, `NOINHERIT`, sin atributos elevados | Ninguna | `CONNECT` en la base; `USAGE` en `public`; por defecto `SELECT, INSERT, UPDATE` en tablas y `USAGE, SELECT` en secuencias que cree `fleet_owner` |
| `fleet_odometer_writer` | `NOLOGIN`, sin contraseña, sin atributos elevados | Su único miembro es `fleet_owner` | `USAGE` en `public` |
| `fleet_test` (solo desarrollo y pruebas) | `LOGIN`, `CREATEDB`, `NOINHERIT` | Miembro de `fleet_owner` y `fleet_app` con `SET TRUE, INHERIT FALSE` | Ninguno propio: actúa con `SET ROLE` |

Decisiones de este directorio que la regla no fija (más estrictas, a revisar por `security-engineer` y `software-architect`):
- `NOINHERIT` y pertenencias con `INHERIT FALSE`: los privilegios de otro rol solo se usan con `SET ROLE` explícito, que es como los usan las migraciones (`fleet_owner` → `fleet_odometer_writer`) y las pruebas (`fleet_test` → `fleet_owner` / `fleet_app`).
- Base de la aplicación sin `CONNECT` ni `TEMPORARY` para `PUBLIC`, y `fleet_app` sin `TEMPORARY`: la sesión de la aplicación no puede crear `pg_temp`. Si algún componente necesitara tablas temporales, se concede en una tarea.
- `PUBLIC` sin `USAGE` en `public` (lo conservaba tras el cambio de propietario); los roles que lo necesitan lo reciben de forma explícita.

## Qué queda para las migraciones de la Fase 3
Las tablas aún no existen, así que estos privilegios los concede o revoca la migración que crea cada tabla o columna (`RunSQL` con `reverse_sql`), según `database.md` § 1 y `docs/database/README.md` § 9.5:
- `DELETE` de `fleet_app` en las tablas no protegidas y retirada de `UPDATE` en las de solo inserción ([`docs/database/integrity.md`](../../docs/database/integrity.md) § 5.1).
- `REVOKE UPDATE` de tabla y `GRANT UPDATE (<columnas>)` de `fleet_app` en `vehicles_vehicle` y `vehicles_odometer_reading`.
- Privilegios de columna de `fleet_odometer_writer` y el `GRANT`/`REVOKE CREATE ON SCHEMA public` temporal para el cambio de dueño de `vehicles_odometer_reading_apply_km_fn`, con su `REVOKE EXECUTE ... FROM PUBLIC`.
- `BtreeGistExtension()` en la primera migración con una restricción de exclusión (aquí ya está creada, así que esa operación no exige privilegios).

## Variables de entorno (las aporta `devops-engineer`, `infra.md` § 1)
| Variable | Obligatoria | Uso |
|---|---|---|
| `POSTGRES_USER`, `POSTGRES_DB` | Las de la imagen | Superusuario y base de la aplicación |
| `FLEET_OWNER_PASSWORD` | Sí | Contraseña de `fleet_owner`. Además de `db`, solo la recibe el servicio `migrate` |
| `FLEET_APP_PASSWORD` | Sí | Contraseña de `fleet_app`. Además de `db`, la reciben `backend`, `worker` y `scheduler` |
| `FLEET_TEST_PASSWORD` | No | Solo en `compose.override.yaml`. Si falta, `fleet_test` no se crea |

- Cada una admite `<VARIABLE>_FILE` (ruta de un secreto de Docker), como `POSTGRES_PASSWORD_FILE`. Definir las dos variantes es un error.
- Mínimo 16 caracteres; `FLEET_OWNER_PASSWORD` y `FLEET_APP_PASSWORD` distintas.
- Las contraseñas llegan a `psql` por su entorno (`\getenv`), no por la línea de órdenes, y la sesión que las fija desactiva el registro de sentencias (`log_statement`, `log_min_duration_statement`, `log_min_error_statement`, `pg_stat_statements.track_utility`).

## Ejecución
- **Inicialización**: automática la primera vez que arranca `db` con el volumen vacío. Para la imagen, montar `src/database/initdb` en `/docker-entrypoint-initdb.d` (solo lectura). El script es ejecutable; si el bit de ejecución se pierde, se relanza solo.
- **Repetición** (idempotente; p. ej. tras rotar una contraseña): `docker compose exec db /docker-entrypoint-initdb.d/10-fleet-roles.sh`. Vuelve a fijar atributos, contraseñas, pertenencias y privilegios; no borra nada. Si `fleet_test` existe y no se recibe `FLEET_TEST_PASSWORD`, solo avisa: borrar un rol es manual y requiere aprobación.
- **Verificación**, con la pila levantada, desde la raíz del repositorio:
  - desarrollo: `bash src/database/scripts/verify-roles.sh --compose --expect-test-role`
  - producción: `bash src/database/scripts/verify-roles.sh --compose`
  - fuera de Compose: `bash src/database/scripts/verify-roles.sh --database <base>`, con la conexión en las variables de libpq.
  Imprime `PASS`/`FAIL` por comprobación y sale con código distinto de 0 si alguna falla. Las comprobaciones que dependen de tablas de la Fase 3 pasan trivialmente mientras no existan; las que necesitan las listas de tablas protegidas, de solo inserción y de columnas son de la prueba de integración de privilegios de la Fase 3.
