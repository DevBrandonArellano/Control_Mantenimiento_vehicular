<!-- capturado por capture-report.sh · 2026-11-30 16:51:00 · evento=PostToolUse · agent_id=a6327145ba04cc1ae -->
ISSUE-073 (MAJOR) está corregido y, en mi área, también ISSUE-062, ISSUE-072 y la parte de ISSUE-074 que me toca. Todo va en dos commits sobre la rama de TASK-008. `bash tests/database/run.sh` da 486 aprobadas, 0 fallidas y 2 omitidas, ya con el código commiteado. `bash scripts/evidence.sh implementation TASK-008` da PASS.

Commits: 887c1d0 (ISSUE-062) y 90925f4 (ISSUE-072, 073 y 074).

## Qué cambió

**ISSUE-073 (README):**
- La fila de `tests/test_review_regressions.sh` se quitó. En su lugar hay una nota: las pruebas viven en `tests/database/` (dueño qa-automation) y se ejecutan con `bash tests/database/run.sh`.
- Comprobé cada ruta y comando del README:
  - Existen: `.claude/rules/stack/database.md`, `docs/database/README.md` §9.5, `docs/database/integrity.md` §5.1, `src/database/scripts/verify-roles.sh` y `tests/database/run.sh`.
  - No existen todavía: `compose.override.yaml` e `infra/scripts/ensure-env.sh`. Ahora el README los marca como pendientes de TASK-009, igual que el servicio `db` y el montaje de `/docker-entrypoint-initdb.d`.
- El diff anterior había metido una nota en medio de la tabla de variables y la partía en dos. La nota va ahora debajo de la tabla.
- En `10-fleet-roles.sh`, el aviso de `fleet_test` decía `scripts/verify-roles.sh`. Dice ahora `src/database/scripts/verify-roles.sh`: desde la raíz, `scripts/` es otra carpeta.

**ISSUE-072:** el diff pendiente era correcto y lo completé.
- **POSTGRES_USER_FILE:** el diff solo trataba `POSTGRES_DB_FILE`. Faltaba el caso en que llega solo `POSTGRES_USER_FILE`, y entonces se usaba `postgres` como superusuario sin avisar.
  - En `10-fleet-roles.sh`, la nueva `reject_unresolved_image_files` se ejecuta al principio de `main` y rechaza las dos variables si solo llegan como `_FILE`.
  - En `verify-roles.sh --compose`, la comprobación previa distingue cuatro casos: todo bien, falta la base, la base solo como `_FILE` y el usuario solo como `_FILE`. Los tres errores salen con 2. Los mensajes salen de una sola función, `file_only_message`.
- Se conserva el `< /dev/null` del diff, la nota sobre la autenticación local `trust` y la cabecera actualizada.
- **Sin cambio:** si la pila no está levantada, `verify-roles.sh` sigue saliendo con 1, como ahora. Darle un código propio cambiaría el contrato 0/1/2 y las pruebas, y lo dejo como decisión pendiente (abajo).

**ISSUE-074 (mi parte):**
- **Comprobación de POSTGRES_DB redundante:** la mantengo como respaldo, pero ya conserva el 2. Si dentro del contenedor falta la base, sale con 78 (EX_CONFIG) y el script lo traduce a 2 con el mensaje de base ausente. Cambié el 64 del diff por 78 porque el `docker` falso de `tests/database/lib.sh:130` ya usa 64 para una llamada mal formada.
- **Orden de argumentos:** el diff ponía el código de salida antes del nombre de la base, y eso hacía fallar la prueba E-77 "segunda pasada contra template1". Ese orden no es parte del contrato, así que reordené los argumentos en vez de cambiar la prueba.
- **Mensaje del `\r` final:** queda el del diff. Habla de final CRLF si la contraseña llega por archivo, y de quitar el retorno si llega por variable.

**ISSUE-062:** `04-schema-privileges.sql` ya no ejecuta siempre `CREATE EXTENSION`. Un bloque `DO` hace esto:
- Si `btree_gist` ya existe, no hace nada.
- Si falta, solo la crea cuando ningún rol sin SUPERUSER puede crear objetos en `public`. Se comprueba con `has_schema_privilege(..., 'CREATE')`, que cuenta propiedad, herencia y lo concedido a PUBLIC; `pg_database_owner` se excluye porque el dueño de la base ya se evalúa directamente.
- Así se distinguen los dos casos:
  - En la primera inicialización, `public` es de `pg_database_owner` y la base es de un superusuario, así que la extensión se crea.
  - Al repetir, `public` ya es de `fleet_owner`: el script se detiene con `object_not_in_prerequisite_state`, el nombre de la base y los roles que pueden crear en `public`. La pista dice que hay que revisar `public` y crear la extensión a mano como superusuario.
- No he podido ejecutarlo contra PostgreSQL real porque aquí no hay Docker. Revisé las pruebas de integración: I-08 (que pone `public` de `template1` como `pg_database_owner`) y M-07 (que restaura con SQL directo) no deberían verse afectadas, pero queda por confirmar con PostgreSQL.

Respeté las restricciones: no toqué el texto sobre Django/Celery (ISSUE-071) ni nada fuera de `src/database/`.

## INFORME
TASK-ID: TASK-008
Agente: database-engineer
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/README.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/10-fleet-roles.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/04-schema-privileges.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/scripts/verify-roles.sh
Comandos ejecutados:
- `bash -n src/database/initdb/10-fleet-roles.sh` → PASS
- `bash -n src/database/scripts/verify-roles.sh` → PASS
- `bash tests/database/run.sh` (raíz del worktree, antes del reorden de argumentos) → FAIL (485/1: E-77 "segunda pasada contra template1", causado por el orden de argumentos del diff pendiente; corregido en el código, no en la prueba)
- `bash tests/database/run.sh` (raíz del worktree, tras commit 90925f4) → PASS (aprobados=486 fallidos=0 omitidos=2)
- prueba manual con dobles desechables en el scratchpad (fuera del repositorio): solo `POSTGRES_DB_FILE` → 2, solo `POSTGRES_USER_FILE` → 2, respaldo en contenedor 78 → 2, todo bien → 0; `10-fleet-roles.sh` con solo `_FILE` en usuario o base, y con `\r` final en una variable → mensajes correctos → PASS
- `git -C .worktrees/TASK-008 commit` (887c1d0, 90925f4) → PASS
- `bash scripts/evidence.sh implementation TASK-008` → PASS
Hallazgos:
- ninguno
Pendientes:
- qa-automation (ISSUE-074): quitar el printf muerto y roto hacia cr_probe en tests/database/initdb/test_validation.sh:121-123 y 193-195; probar las ramas de error de require_compose_app_database (respuesta inesperada del contenedor y fallo de docker, que salen con 1).
- qa-automation (ISSUE-072): pruebas nuevas en tests/database: verify-roles.sh --compose con solo POSTGRES_DB_FILE y con POSTGRES_DB más solo POSTGRES_USER_FILE (código 2, mensaje que nombra la variable, una sola llamada a docker y ninguna a psql); docker exec que no consume el stdin del llamador; respaldo de run_verify: la sonda responde que todo está bien pero la pasada sale con 78 → código 2 y "no define POSTGRES_DB", sin FAIL; 10-fleet-roles.sh con solo POSTGRES_USER_FILE o solo POSTGRES_DB_FILE → error que nombra la variable y 0 llamadas a psql.
- qa-automation (ISSUE-074): prueba del mensaje de `\r` final por variable ("la variable no admite saltos de línea"), distinto del de archivo ("final CRLF").
- integration-engineer (ISSUE-062, junto a ISSUE-071 I-13/I-20): con PostgreSQL efímero, (a) en la primera inicialización btree_gist se crea en la base de la aplicación y en template1; (b) tras DROP EXTENSION btree_gist en template1, repetir 10-fleet-roles.sh termina con código distinto de 0, mensaje con la base y "fleet_owner", y sin crear la extensión; (c) confirmar que I-08 y M-07 siguen pasando con el bloque DO nuevo (no he podido ejecutarlo: no hay Docker en este equipo).
- technical-lead / devops-engineer (ISSUE-072, TASK-009): decidir si verify-roles.sh debe tener un código propio para "db inaccesible" (hoy 1, igual que un FAIL; psql también da 1 por la pasada) antes de usarlo como healthcheck; declarar en Compose POSTGRES_DB y POSTGRES_USER como variables normales; si se endurece la autenticación local, dar la credencial del superusuario a la repetición y a --compose.
- security-engineer: revisar el criterio de ISSUE-062 (has_schema_privilege, excluyendo pg_database_owner) para crear btree_gist como superusuario.
- database-engineer (ISSUE-071, sin cambios en esta pasada): texto residual de Django/Celery pendiente de que el usuario acepte ADR-002; el SELECT/INSERT de fleet_app en _sqlx_migrations queda con ISSUE-061.
- Sin migraciones irreversibles: esta tarea no crea migraciones.
