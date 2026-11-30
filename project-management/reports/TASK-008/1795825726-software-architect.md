<!-- capturado por capture-report.sh · 2026-11-27 19:28:46 · evento=PostToolUse · agent_id=a195b56b27ccc50eb -->
TASK-008 pasa la revisión de arquitectura: no encuentro problemas BLOCKER ni MAJOR. El initdb cumple `database.md` §1, `infra.md` §1 y `docs/ARCHITECTURE.md` (en main), y el diseño sigue valiendo con el backend en Rust de ADR-002. Las pruebas de shell y estáticas pasan: 486 casos bien, 0 fallos, 2 omitidos (uno es secret-scan, que necesita Docker). Las de integración contra `postgres:18` real (I-01 a I-24) siguen sin ejecutarse: no hay Docker en este equipo, así que CA-1, CA-2, CA-5, CA-6, CA-14 y la parte real de los demás criterios no tienen evidencia de ejecución.

## Cumplimiento de las reglas
- **`fleet_owner`**: es dueño de `public` en la base de la aplicación y en `template1`, inicia sesión, no tiene `SUPERUSER` ni atributos elevados y es `NOINHERIT`. Al contenedor `db` solo le llega su verificador SCRAM: si llega la contraseña en claro (`FLEET_OWNER_PASSWORD` o su `_FILE`), el script falla. Tras el `ALTER ROLE` se comprueba que PostgreSQL guardó el verificador tal cual (`01-roles.sql:50-57`).
- **`fleet_app` no puede hacer DDL**: no tiene `CREATE` en el esquema ni en la base, ni `TEMPORARY`, ni pertenece a ningún rol. Por defecto recibe solo `SELECT, INSERT, UPDATE` en tablas y `USAGE, SELECT` en secuencias, en las dos bases (`04-schema-privileges.sql:30-33`).
- **`fleet_odometer_writer`**: `NOLOGIN`, sin contraseña, solo `USAGE` en `public`. Su único miembro es `fleet_owner`, con `INHERIT TRUE, SET TRUE` y sin `ADMIN`. Se ajusta a la regla y deja hacer las migraciones del tipo 3 (resuelve ISSUE-044).
- **`fleet_test`**: solo se crea si llega `FLEET_TEST_PASSWORD`. Tiene `CREATEDB` y `NOINHERIT`, y pertenece a `fleet_owner` y `fleet_app` con `INHERIT FALSE, SET TRUE`. Si existe en producción, `verify-roles.sh` lo detecta. No hereda el `CONNECT` de `fleet_owner`, así que no entra en la base de la aplicación.
- **Lo que también es más estricto que la regla**, y lo acepto:
  - `PUBLIC` sin `CONNECT`/`TEMPORARY` en la base de la aplicación ni `USAGE` en `public`.
  - Funciones nuevas sin `EXECUTE` para `PUBLIC`. Consecuencia: una función futura que llame la aplicación necesitará su `GRANT` explícito en la migración.
  - `search_path = pg_catalog, pg_temp` en todas las sesiones de superusuario.
  - Base `postgres` intacta, porque `fleet_test` la necesita para crear las `test_*`.
- **Extensión**: `btree_gist` está en las dos bases. Sus objetos quedan fuera de las comprobaciones de propiedad porque `verify-roles.sql` excluye las dependencias de extensión.
- **Sin credenciales en el repositorio** (E-79 pasa). Los archivos de `src/database` y de los dos directorios de pruebas están en LF gracias a `* text=auto eol=lf`. Los `.sh` están versionados como 100755.
- **Capas y rutas**: `src/database/initdb` y `src/database/scripts` coinciden con `database.md` §2. La Fase 3 queda fuera y está documentada.

## Compatibilidad con ADR-002 (Rust, sqlx-cli, sin Django)
- **Sigue valiendo**:
  - `fleet migrate` entra directamente como `fleet_owner` y crea `_sqlx_migrations` en `public`, del que es dueño.
  - `fleet-test-support` usa `fleet_test` para crear `test_<uuid>` desde `template1`, y su `SET ROLE fleet_owner` / `SET ROLE fleet_app` en `after_connect` encaja con las pertenencias.
  - `backend` y `worker` leen `_sqlx_migrations` gracias al `SELECT` por defecto.
- **`CREATE EXTENSION IF NOT EXISTS btree_gist` como `fleet_owner`** funciona sin `CREATE` en la base: PostgreSQL comprueba si la extensión ya existe antes de comprobar privilegios. Ninguna prueba lo ejercita (hallazgo 3).
- **Un choque futuro**: ADR-002 manda que la primera migración deje a `fleet_app` solo con `SELECT` en `_sqlx_migrations`. La comprobación de `verify-roles.sql:403-409` exige `SELECT` e `INSERT` en todas las tablas de `public`, así que fallará en cuanto exista esa migración. Con las reglas de main no hay conflicto (hallazgo 1).
- **Algo que debe cuidar TASK-010**: la tabla de control de migraciones tiene que quedarse en `public`, sin configuración que haga crear esquemas, porque `fleet_owner` no tiene `CREATE` en la base.
- **Texto pensado para Django que queda**: `RunSQL`/`reverse_sql`, `BtreeGistExtension()`, `scheduler` y la prueba estática que busca `BtreeGistExtension`. Es correcto mientras rijan las reglas de main; se cambia al aceptarse ADR-002 (hallazgo 2).
- **Corrección a mi propio ADR-002**: su apartado «Impacto en tareas existentes» está desactualizado. Cita textos de Django que ya no están (en `10-fleet-roles.sh` y en `02-test-role.sql:7-8`) y dice que `src/database/README.md` no cita Django, pero sí lo hace. Lo corrijo en TASK-013.

## Lo que debe recoger TASK-009 (Compose, `ensure-env.sh`, verificador SCRAM)
1. **Servicio `db`**:
   - Montar `./src/database/initdb:/docker-entrypoint-initdb.d:ro`.
   - Definir `POSTGRES_DB` de forma explícita: no puede ser `postgres`, una plantilla ni igual a `POSTGRES_USER`.
   - Montar el volumen según la ruta de datos de `postgres:18`.
   - No usar `container_name` y mantener el nombre de servicio `db`, del que depende `verify-roles.sh --compose`.
2. **Reparto de variables** (comprobado con `docker compose config`):

   | Variable | Quién la recibe |
   |---|---|
   | `POSTGRES_PASSWORD` | solo `db` |
   | `FLEET_OWNER_PASSWORD_SCRAM` (o su `_FILE`) | solo `db` |
   | `FLEET_OWNER_PASSWORD` | solo `migrate`, por un archivo de entorno propio |
   | `FLEET_APP_PASSWORD` | `db`, `backend` y `worker` |
   | `FLEET_TEST_PASSWORD` | solo en `compose.override.yaml`, para `db`, `backend-dev` e `integration-tests`; nunca en `compose.yaml` |

3. **`ensure-env.sh`**:
   - Generar las tres contraseñas con al menos 16 caracteres (recomiendo 32 o más) y distintas entre sí. `db` solo ve el hash, así que esto no se puede comprobar allí (CA-3, «Fuera de `db`»).
   - Calcular el verificador sin poner la contraseña en los argumentos de ningún proceso.
   - Hay dos opciones; recomiendo la primera porque no añade dependencias y reutiliza lo que ya existe (DRY):
     - reutilizar la técnica de `tests/integration/database/sql/scram-verifier.sql`: un PostgreSQL efímero con `--network none`, la misma imagen fijada por digest que `db`, un rol desechable y una transacción que se deshace;
     - implementar RFC 5802/7677 a mano.
   - En cualquier caso, generar contraseña y verificador juntos, validar el formato con el mismo patrón que el script y no sobrescribir nunca un `.env` existente.
4. **Rotación** (documentarla en la operación):
   - nuevo par contraseña + verificador;
   - `docker compose up -d --force-recreate db`: el entorno de un contenedor no cambia sin recrearlo, y con el volumen ya inicializado no se repite initdb;
   - `docker compose exec db /docker-entrypoint-initdb.d/10-fleet-roles.sh`;
   - reiniciar `backend` y `worker`, y usar la contraseña nueva en `migrate`.
5. **Initdb fallido (I-10)**: el volumen queda inicializado sin los roles `fleet_*` y `pg_isready` sigue dando sano. Hay que documentar la recuperación (borrar el volumen en desarrollo) y lanzar `verify-roles.sh --compose --expect-test-role` en la prueba de humo de TASK-012.
6. **Cómo se registran las pruebas de bash como evidencia** (decisión de technical-lead; cambiar `factory.config.json` y las reglas necesita tu aprobación):
   - `tests/database/run.sh` no necesita Docker y puede entrar en `test_unit`.
   - `tests/integration/database/run-initdb-roles.sh` necesita el Docker del anfitrión: debe ir en `test_integration` después del servicio de Compose, con `FLEET_IT_POSTGRES_IMAGE` apuntando a la misma imagen de `db`, y no dentro de `integration-tests` (darle el socket de Docker equivaldría a darle root).
   - Ni el `testing.md` de main ni el de TASK-013 recogen `tests/database/` ni `tests/integration/database/` en su estructura. Lo añado yo como regla, con tu aprobación.

## INFORME
TASK-ID: TASK-008
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-008 log/diff main...HEAD --stat` → PASS
- `git -C .worktrees/TASK-008 ls-files --eol src/database` / `ls-files -s` → PASS
- `bash tests/database/run.sh` (en el worktree; psql y docker falsos) → PASS (486 bien, 0 fallos, 0 XFAIL, 2 omitidos)
Hallazgos:
- [MINOR] src/database/scripts/verify-roles.sql:403-409 — la comprobación de que `fleet_app` tiene `SELECT` e `INSERT` en todas las tablas de `public` chocará con ADR-002 (`_sqlx_migrations` solo `SELECT`) en cuanto exista la primera migración; hay que excluir esa tabla o tratarla aparte, aquí o en la tarea de la primera migración (TASK-010) → database-engineer
- [MINOR] src/database/README.md:17 — cita `tests/test_review_regressions.sh` y `bash src/database/tests/test_review_regressions.sh`, pero la prueba está en `tests/database/initdb/test_review_regressions.sh` desde 799a76a → database-engineer
- [MINOR] src/database/initdb/sql/04-schema-privileges.sql:11-13 — la afirmación «`CREATE EXTENSION IF NOT EXISTS` no exige privilegios si la extensión ya existe» es cierta en PostgreSQL, pero ninguna prueba la ejercita como `fleet_owner`; conviene añadirla a I-13 o I-20, porque la primera migración depende de ello → integration-engineer
- [MINOR] src/database/README.md:31,40,44,52; initdb/10-fleet-roles.sh:23; initdb/sql/01-roles.sql:59,74; tests/database/static/test_static_sql.sh:64 — texto de Django y Celery (`RunSQL`/`reverse_sql`, `BtreeGistExtension()`, `scheduler`); correcto con las reglas de main, se cambia solo si se acepta ADR-002 (migraciones `.up.sql`/`.down.sql`, `CREATE EXTENSION IF NOT EXISTS btree_gist`, sin `scheduler`) → database-engineer
Pendientes:
- TASK-009 debe recoger los seis puntos de «Lo que debe recoger TASK-009» (servicio `db`, reparto de variables, verificador SCRAM sin contraseña en argumentos, rotación, recuperación de un initdb fallido y registro de las pruebas de bash) → devops-engineer / technical-lead
- Decidir cómo se registran como evidencia `tests/database/run.sh` (`test_unit`) y `run-initdb-roles.sh` (`test_integration` en el anfitrión): cambia `factory.config.json` y necesita aprobación del usuario → technical-lead
- Añadir `tests/database/` y `tests/integration/database/` a la estructura de `testing.md` §2 (regla de stack; aprobación del usuario) → software-architect
- Corregir el apartado «Impacto en tareas existentes» de ADR-002 (cita líneas y textos de TASK-008 que ya cambiaron; `src/database/README.md` sí cita Django) → software-architect (TASK-013)
- Falta la evidencia de integración I-01 a I-24 en un equipo con Docker; hasta entonces no hay ejecución real de los roles → integration-engineer
