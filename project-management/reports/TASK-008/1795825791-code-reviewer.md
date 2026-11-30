<!-- capturado por capture-report.sh · 2026-11-27 19:29:51 · evento=PostToolUse · agent_id=a5e4cb8ed6aebbaa6 -->
Revisión de TASK-008 en el worktree, HEAD a5993dd. Revisé 1c23262..HEAD completo y el commit a5993dd de documentation-engineer, que llegó después del encargo y solo añade una sección a README.md (correcta). También revisé el estado actual de 10-fleet-roles.sh, verify-roles.sh, 01-roles.sql, 03, las session-*.sql, query-role-exists.sql y las partes de verify-roles.sql que tocan los issues.

Todos los MAJOR anteriores están corregidos, pero el veredicto es CAMBIOS_REQUERIDOS por un MAJOR nuevo en la documentación: el README da un comando que no funciona. Se arregla en una línea.

`bash tests/database/run.sh`: 486 aprobados, 0 fallidos, 2 omitidos (E-26 por permisos y secret-scan por falta de Docker). Los casos con CR (E-16, E-30) sí se ejecutaron en Git Bash, ninguno quedó omitido.

## Estado de los issues
- **ISSUE-042 (MAJOR): corregido.**
  - `verify-roles.sql:27-28`: lo primero tras `\set ON_ERROR_STOP` es `SET search_path = pg_catalog, pg_temp`.
  - Todo `<@` va como `OPERATOR(pg_catalog.<@)` (líneas 227, 240, 261, 340, 359, 370, 435, 441, 472), y las comparaciones usan tipos idénticos (p. ej. `:380`, `0::oid`).
  - Los SQL de initdb incluyen `session-base.sql` antes de cualquier sentencia (E-78 en verde).
- **ISSUE-044 (MAJOR): corregido.** `01-roles.sql:80` usa `GRANT fleet_odometer_writer TO fleet_owner WITH INHERIT TRUE, SET TRUE`. `src/database/README.md:31` está coherente y `verify-roles.sql:231-236` comprueba `SET` y `USAGE`.
- **ISSUE-045 (MAJOR): corregido.**
  - `10-fleet-roles.sh:145-152` rechaza `FLEET_OWNER_PASSWORD` y su `_FILE`.
  - `10-fleet-roles.sh:154-168` valida formato e iteraciones (en base 10).
  - `01-roles.sql:13,43-57` lee el verificador por `\getenv` y comprueba que se guardó tal cual.
- **ISSUE-046 (MAJOR): corregido.** `10-fleet-roles.sh:60-61,132-142` rechaza `postgres`, `template0`, `template1`, una base vacía y una igual a `POSTGRES_USER`.
- **ISSUE-050 (MAJOR): corregido.** `verify-roles.sh:74-86,121`: la comprobación se hace antes de las dos pasadas y sale con 2. Cumple tu decisión sobre CA-13: 0 llamadas a psql y 1 sola a `docker compose exec`; `test_verify_compose.sh:14-25` lo prueba (sin pasada de `template1` y sin `FAIL`).
- **ISSUE-047 (MINOR): corrección parcial, como se esperaba.**
  - Corregido:
    - `FLEET_TEST_PASSWORD` se valida antes de aplicar 01 (`10-fleet-roles.sh:280-285`).
    - La consulta de existencia ya no va dentro de un `if` (`:207-213,237`).
    - Se comprueba `admin_option` (`verify-roles.sql:266-276`).
    - La comparación de `proconfig` está normalizada (`verify-roles.sql:454-466`).
    - La nota de `test_*` está en `docs/database/README.md:238`.
  - Sigue abierto: el DRY de las listas esperadas solo se resuelve en parte (la expresión común de tabla `expected_default_acl`), y el solapamiento con la Fase 3 queda documentado (`verify-roles.sql:14-19`).
- **ISSUE-048 (MINOR): corregido.** Un archivo vacío o con solo `\n` es error (`10-fleet-roles.sh:105-113`) y un `\r` final también (`:179-180`). Lo prueban `test_review_regressions.sh:62-86`.
- **ISSUE-051, parte de código (MINOR): corregido.** `verify-roles.sh:56,66-68`; lo prueba `test_verify_compose.sh:29-43`, con los dos órdenes y con `--expect-test-role`.
- **ISSUE-052 (MINOR): corregido.** La variable se toma tal cual (`10-fleet-roles.sh:98,115`, sin pasar por `$(...)`) y la expresión regular de `:161` la rechaza. Lo prueban `test_review_regressions.sh:20-28`.
- **ISSUE-053 (MINOR): corregido.** Del archivo se quita exactamente un `\n` final (`10-fleet-roles.sh:109-112`) y la variable no admite ninguno (`:181-182`). Lo prueban `test_review_regressions.sh:30-48`.

## Hallazgos nuevos
- **[MAJOR] `src/database/README.md:17`**: la fila apunta a `tests/test_review_regressions.sh` y da el comando `bash src/database/tests/test_review_regressions.sh`. Ese directorio ya no existe: la prueba está en `tests/database/initdb/test_review_regressions.sh` y se ejecuta con `tests/database/run.sh`.
  - Por qué importa: incumple `documentation-policy.md` ("ejemplos … que funcionen con la versión actual"), y esa tabla describe `src/database/`, no `tests/`.
  - documentation-engineer lo anotó como MINOR; lo subo a MAJOR porque es una regla de `.claude/rules/`. Dueño: database-engineer.
- **[MINOR] `tests/database/initdb/test_validation.sh:121-123` y `:193-195`**: queda un `printf 'a<LF><LF>' > cr_probe` partido en tres líneas, restos de un `\r\n` que se rompió. Es código muerto: `file_keeps_cr` reescribe ese archivo. Dueño: qa-automation.
- **[MINOR] `src/database/scripts/verify-roles.sh:80,84`**: no hay pruebas de las dos ramas de error de `require_compose_app_database` (docker falla y respuesta inesperada, las dos salen con 1). Dueño: qa-automation.
- **[MINOR] `src/database/scripts/verify-roles.sh:97-105`**: la comprobación de `POSTGRES_DB` dentro del contenedor ahora es redundante. Si llegara a ejecutarse (contenedor recreado entre dos llamadas), su `exit 2` se convierte en `status=1`, el mismo patrón que ISSUE-050. Conviene quitarla o comentar que es un respaldo. Dueño: database-engineer.
- **[MINOR] `src/database/initdb/10-fleet-roles.sh:180`**: el mensaje de `\r` final habla de un "archivo con final CRLF" y dice "guárdalo con final LF" también cuando la credencial llega por variable. Dueño: database-engineer.
- **[MINOR] `src/database/README.md:40,44` y `tests/database/static/test_static_sql.sh:64`**: siguen los términos de Django (`RunSQL`, `reverse_sql`, `BtreeGistExtension()`), aunque en los comentarios del código ya se neutralizaron. Además, E-79 obliga a que el README contenga `BtreeGistExtension`, lo que fija ese término mientras ADR-002 está en PROPOSED. Dueños: database-engineer y qa-automation.

Para decidir: integration-engineer sigue con informe CAMBIOS en `evidence.sh status`.

## INFORME
TASK-ID: TASK-008
Agente: code-reviewer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (src/database/README.md:17 apunta a una ruta y un comando que no existen; además, términos de Django en src/database/README.md:40,44)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-008 log --oneline main..HEAD` → PASS
- `git -C .worktrees/TASK-008 diff 1c23262..HEAD` → PASS
- `git -C .worktrees/TASK-008 show a5993dd` → PASS
- `bash tests/database/run.sh` (worktree) → PASS (486 aprobados, 0 fallidos, 2 omitidos)
- `bash scripts/evidence.sh status TASK-008` → PASS (code-reviewer STALE, integration-engineer CAMBIOS, lint PENDING)
Hallazgos:
- [MAJOR] src/database/README.md:17 — ruta `tests/test_review_regressions.sh` y comando `bash src/database/tests/test_review_regressions.sh` inexistentes (la prueba está en tests/database/initdb/; documentation-policy: los ejemplos deben funcionar) → database-engineer
- [MINOR] tests/database/initdb/test_validation.sh:121-123,193-195 — `printf` muerto y roto hacia cr_probe (file_keeps_cr lo sobrescribe) → qa-automation
- [MINOR] src/database/scripts/verify-roles.sh:80,84 — ramas de error de require_compose_app_database (docker falla, respuesta inesperada) sin prueba → qa-automation
- [MINOR] src/database/scripts/verify-roles.sh:97-105 — comprobación de POSTGRES_DB redundante en el contenedor; si se alcanza, el 2 se convierte en 1 (patrón de ISSUE-050) → database-engineer
- [MINOR] src/database/initdb/10-fleet-roles.sh:180 — el mensaje de \r final habla de archivo CRLF también cuando llega por variable → database-engineer
- [MINOR] src/database/README.md:40,44 — términos de Django (RunSQL, reverse_sql, BtreeGistExtension()); tests/database/static/test_static_sql.sh:64 exige "BtreeGistExtension" → database-engineer / qa-automation
Pendientes:
- Corregir el MAJOR de src/database/README.md:17 y volver a pedir revisión
- Cerrar ISSUE-042, 044, 045, 046, 048, 050, 052 y 053 (corregidos), además de la parte de código de ISSUE-051; ISSUE-047 sigue parcial (DRY de listas)
- Informe CAMBIOS de integration-engineer aún vigente en evidence.sh status
- Pruebas de integración con postgres:18 real (I-01 a I-24) cuando haya Docker

