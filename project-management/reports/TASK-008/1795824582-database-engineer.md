<!-- capturado por capture-report.sh · 2026-11-27 19:09:42 · evento=PostToolUse · agent_id=ac652ae5760892c8f -->
TASK-008 has a new commit, `4fa40d7`, with fixes for ISSUE-048, 050, 051, 052 and 053. The four older MAJORs (042, 044, 045, 046) were already fixed in `09f3de2`, so I only checked them and left that code alone. Without Docker, two runs pass: `bash tests/database/run.sh` (383 passed, 0 failed, exit 0) and my new regression file (94 passed, exit 0). `evidence.sh implementation TASK-008` gives PASS. Nothing has been run against a real PostgreSQL.

**Already fixed in 09f3de2 (checked, not touched)**
- **ISSUE-042:** `verify-roles.sql:28` sets `SET search_path = pg_catalog, pg_temp` right after `\set ON_ERROR_STOP`. Roles are compared as `oid = oid` (:51-55) and every `<@` is written `OPERATOR(pg_catalog.<@)`. Covered by the static test E-78 (`tests/database/static/test_static_sql.sh:18-33`), which passes. The real test, I-18, needs Docker.
- **ISSUE-044:** `01-roles.sql:80` grants `GRANT fleet_odometer_writer TO fleet_owner WITH INHERIT TRUE, SET TRUE`. `verify-roles.sql:234-237` requires both SET and USAGE, and `README.md:23` already says the same. The `INHERIT FALSE` in `README.md:26` is correct: that row is `fleet_test`. The real test is I-12 (Docker).
- **ISSUE-045:** `FLEET_OWNER_PASSWORD_SCRAM` (and its `_FILE`) is accepted and its format validated (`10-fleet-roles.sh` `require_scram_verifier`). The plain-text password is rejected (`reject_owner_plain_password`). `README.md` says TASK-009 generates the verifier. Covered by E-10 to E-16 in `tests/database/initdb/test_validation.sh`, which pass.
- **ISSUE-046:** `validate_app_database` rejects a missing `POSTGRES_DB`, `postgres`, `template0`, `template1` and a value equal to `POSTGRES_USER`. Covered by E-01 to E-04, which pass.

**Fixed in 4fa40d7**
- **ISSUE-050:**
  - Change: in `verify-roles.sh`, `require_compose_app_database()` (:74) runs at :121 before both passes. It reads `POSTGRES_DB` from the `db` container with a single `docker compose exec`, then exits 2 if it is missing, with no psql and no `template1` pass. If docker itself fails or answers something unexpected, it exits 1. The check inside the pass stays as a second safeguard.
  - Tests: `CA-13` in `tests/database/scripts/test_verify_roles.sh:83-86`, which used to fail, now passes. `ISSUE-050` cases in `src/database/tests/test_review_regressions.sh` check exit 2, 0 psql calls, exactly 1 docker call and no template1 pass.
  - Decision for you: CA-13 says "neither psql nor docker", but the container's environment can't be read without one docker call. I read it as "doesn't query the database".
- **ISSUE-052:**
  - Change: `10-fleet-roles.sh` no longer reads values through `$(...)`, which was silently dropping trailing newlines. `read_secret` (:89-115) now writes the result with `printf -v`, and the calls are at :274-276. A verifier with a trailing `\n`, `\n\n`, `\r\n` or `\r` now fails with "no tiene el formato".
  - Tests: E-13 `trailing-newline` in `test_validation.sh`, which used to fail, now passes. The `ISSUE-052` cases in the new file also pass.
- **ISSUE-053:**
  - Change: a `_FILE` drops exactly one trailing `\n` (:111-112), and a variable is taken as-is. `require_password` (:181) rejects any line break in the app or test password, naming whichever variable it came from (`secret_source`, :119).
  - Tests: `ISSUE-053` cases in the new file: app and test passwords with a trailing `\n` in the variable, a `_FILE` with two `\n` (owner and app), and a file with no final newline, which is accepted. E-28 also checks that 02 receives the test password without the `\n`.
- **ISSUE-048:**
  - a) Change: a `_FILE` pointing to an empty file, or one holding only `\n`, now fails with "falta X: X_FILE apunta a un archivo vacío" (:113), and that includes `FLEET_TEST_PASSWORD_FILE`. An empty variable `FLEET_TEST_PASSWORD_FILE=""` still means "no test role". Tests: E-29 in the new file.
  - b) Change: a trailing `\r` in a `_FILE` fails with "<VAR>_FILE termina en un retorno de carro" (:179). The file is now read with `cat` plus an end marker, because `$(<file)` in Git Bash dropped the CR. Tests: E-30 (app and test, CRLF and lone CR) and E-16 (owner, which fails on format). These now run on Windows instead of being skipped.
- **ISSUE-051** (not on your list, but CA-13 and E-72b require it, and it was small):
  - Change: `--compose` together with `--database`, in any order, now exits 2 with a message naming both options, without calling psql or docker (`verify-roles.sh`:34, :56, :66).
  - Tests: E-72b in the new file, 4 combinations.
  - Not done: the other part of ISSUE-051, documenting at `README.md:72` that repeating the script depends on the image's local `trust` authentication.
- **ISSUE-047:** the trivial parts were already done in 09f3de2: `FLEET_TEST_PASSWORD` is validated before step 01, and the existence query runs outside an `if`. E-23 and E-61 pass. Still open: the overlap with the Phase 3 privilege test.

Running the new tests against the previous code gives 68 failures, so each one reproduces its issue. The exception is E-28's "accepted" boundary case, which is a limit, not a bug.

**Django references**
- `10-fleet-roles.sh:31-35`: "migraciones de Django ... RunSQL" now reads "the project's migration tool, as SQL with its reversal".
- `10-fleet-roles.sh:44`: `BtreeGistExtension()` now reads "declare btree_gist in the first migration as well".
- `02-test-role.sql:7`: "pytest-django" now reads "el ejecutor de pruebas".
- `04-schema-privileges.sql:12`: `BtreeGistExtension()` replaced by `CREATE EXTENSION IF NOT EXISTS`.
- Left as they were: `src/database/README.md:39,43` (`RunSQL`, `BtreeGistExtension()`). They use the vocabulary of `database.md`, which is unchanged, and the static test E-79 looks for "BtreeGistExtension" in that README section.

**Files outside my area**
I only edited `src/database/`, since `tests/` belongs to qa-automation. My regression tests are therefore in `src/database/tests/test_review_regressions.sh`, which reuses `tests/database/lib.sh` and is not part of `tests/database/run.sh`. qa-automation needs to:
- remove the `PENDING="ISSUE-048"` block in `test_validation.sh:184-204`, which now shows 2 XPASS;
- update `cr_preserved_by_file_read` in `lib.sh:223`, which still uses `$(<)` and keeps skipping E-16, E-ISSUE048-b and E-ISSUE048-c on Windows;
- decide whether to add the new cases to their suite.

One quirk for whoever writes tests here: Git Bash drops a trailing `$'\r'` inside an array assignment written in the script, so test values need to be built with `printf`.

## INFORME
TASK-ID: TASK-008
Agente: database-engineer
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO (src/database/README.md: reglas de saltos de línea y archivos vacíos en las credenciales, códigos de salida de verify-roles.sh, nueva prueba de regresión)
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/10-fleet-roles.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/scripts/verify-roles.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/02-test-role.sql (solo comentario)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/04-schema-privileges.sql (solo comentario)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/README.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/tests/test_review_regressions.sh (nuevo)
Comandos ejecutados:
- `bash -n` sobre 10-fleet-roles.sh, verify-roles.sh y test_review_regressions.sh → PASS
- `bash tests/database/run.sh` → PASS (383 aprobados, 0 fallidos, 2 XPASS de ISSUE-048, 4 omitidos)
- `bash src/database/tests/test_review_regressions.sh` → PASS (94 aprobados, 0 fallidos)
- La misma prueba contra el código anterior (git stash de los dos scripts) → FAIL esperado (68 fallos: reproduce cada issue)
- `git -C .worktrees/TASK-008 add -A && git -C .worktrees/TASK-008 commit` → PASS (4fa40d7)
- `bash scripts/evidence.sh implementation TASK-008` → PASS
- `bash scripts/state.sh gate TASK-008` → implementation PASS; build y test_unit EXEMPT
Hallazgos:
- [MINOR] tests/database/initdb/test_validation.sh:184-204 — el bloque PENDING de ISSUE-048 da XPASS: hay que quitar PENDING → qa-automation
- [MINOR] tests/database/lib.sh:223 — cr_preserved_by_file_read usa $(<) y sigue omitiendo E-16, E-ISSUE048-b y E-ISSUE048-c en Windows, aunque el script ya lee el CR con cat → qa-automation
- [MINOR] project-management/tasks/TASK-008.md (CA-13) — "sin consultar nada (ni psql ni docker)" no se puede cumplir al pie de la letra para POSTGRES_DB: hace falta una lectura del entorno de db; implementado como 0 psql y 1 docker exec → technical-lead / test-analyst
Pendientes:
- Cerrar ISSUE-042, 044, 045 y 046 (corregidos en 09f3de2) y ISSUE-048, 050, 052 y 053 (corregidos en 4fa40d7) → technical-lead
- ISSUE-051, parte de documentación: README.md:72, la repetición con compose exec depende del local trust de la imagen (database-engineer + devops-engineer, TASK-009)
- ISSUE-047: el solape de verify-roles.sql con la prueba de privilegios de la Fase 3 sigue abierto
- Casos de integración I-01 a I-24 (incluidos I-12, I-18 e I-24) pendientes de un equipo con Docker
- Decidir si src/database/tests/test_review_regressions.sh se suma a tests/database/run.sh → qa-automation
- Sin migraciones irreversibles: los scripts no borran nada

