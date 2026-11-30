<!-- capturado por capture-report.sh · 2026-11-25 19:05:56 · evento=PostToolUse · agent_id=aab96744d8a47061f -->
Los cuatro MAJOR de TASK-008 (ISSUE-042, 044, 045 y 046) están corregidos en el commit `09f3de2` de la rama `task/TASK-008-fase-2-roles-y-extensiones-de-postgresql`. El worktree queda limpio y `evidence.sh implementation TASK-008` da PASS. Nada se ha probado contra un PostgreSQL real: aquí no hay Docker ni psql. CA-1, CA-2, CA-5, CA-6 y CA-7 en ejecución, y el comportamiento real del SQL, siguen sin probarse.

**Cómo lo he comprobado**
- `bash -n` de los dos scripts de shell: PASS.
- 22 casos de validación de `10-fleet-roles.sh` con un `psql` falso que guardé en el scratchpad: todos con el código esperado. Los casos de error salen con código 1 antes de llamar a psql, y ningún mensaje muestra valores. También se comprueba que un fallo de psql en la consulta de existencia detiene el script y que el script falla bien cuando la imagen lo carga con `source`.
- El SQL solo se ha revisado en estático.

**ISSUE-045 cambia un criterio de aceptación.** Como `db` ya solo recibe el hash de la contraseña de `fleet_owner`, ahí no se puede comprobar su longitud (16) ni que sea distinta de las otras dos (parte de CA-3). Eso pasa a ser obligación de quien genere las credenciales, `ensure-env.sh` en TASK-009.

**Un efecto de ISSUE-044 que conviene saber.** Quitar `INHERIT FALSE` sin más no basta: como `fleet_owner` es NOINHERIT, en PostgreSQL 16+ la pertenencia seguiría naciendo sin herencia. Por eso escribí `WITH INHERIT TRUE, SET TRUE` explícito, que equivale a lo que pide la regla.

## INFORME
TASK-ID: TASK-008
Agente: database-engineer
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO (`src/database/README.md`: pertenencia con herencia, contrato de `FLEET_OWNER_PASSWORD_SCRAM`, variables, seguridad de las sesiones de superusuario; `docs/database/README.md` §9.5: nota de que `test_*` no reproduce el ACL de la base)
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/10-fleet-roles.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/01-roles.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/02-test-role.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/03-app-database-acl.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/04-schema-privileges.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/session-base.sql (nuevo; venía sin commit, completado)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/session-secrets.sql (nuevo; venía sin commit, completado)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/query-role-exists.sql (nuevo)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/scripts/verify-roles.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/scripts/verify-roles.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/README.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/docs/database/README.md
Comandos ejecutados:
- `bash -n src/database/initdb/10-fleet-roles.sh` y `bash -n src/database/scripts/verify-roles.sh` → PASS
- `bash <scratchpad>/run-cases.sh` (22 casos de validación con psql falso: falta POSTGRES_DB, postgres, template0, template1, POSTGRES_DB igual a POSTGRES_USER, owner en claro y su _FILE, verificador ausente, mal formado, con menos de 4096 iteraciones, con sal vacía, VAR y VAR_FILE a la vez, verificador por _FILE, app corta, app con forma de hash, test corta, test igual a app, falta app, fallo de psql en la consulta, rol de pruebas existente sin variable, caminos correctos) → PASS
- `git -C .worktrees/TASK-008 commit` → PASS (09f3de2)
- `bash scripts/evidence.sh implementation TASK-008` → PASS
- No ejecutados, por encargo: build, test_unit y security_scan
Hallazgos:
- Resuelto ISSUE-042 (MAJOR):
  - `verify-roles.sql:28`: `SET search_path = pg_catalog, pg_temp` antes de cualquier otra sentencia.
  - `verify-roles.sql:51-55`: los OID de los roles y de PUBLIC van en variables `oid`, así que todas las comparaciones son `oid = oid` (antes `oid = regrole` y `oid = integer`).
  - `<@` calificado como `OPERATOR(pg_catalog.<@)` en :227-262, :340, :359, :370, :435, :441 y :472.
  - Los `||` se sustituyen por `pg_catalog.format`.
  - En initdb, toda sesión incluye `session-base.sql:11`: 01:8, 02:15, 03:14, 04:9 y query-role-exists.sql:5.
- Resuelto ISSUE-044 (MAJOR):
  - `01-roles.sql:80`: `GRANT fleet_odometer_writer TO fleet_owner WITH INHERIT TRUE, SET TRUE`. La herencia explícita evita el efecto de NOINHERIT y corrige una pertenencia previa con INHERIT FALSE al repetir el script.
  - `verify-roles.sql:234-237`: ahora exige SET y USAGE.
  - `src/database/README.md:23,30`: tabla de roles y justificación de la herencia.
- Resuelto ISSUE-045 (MAJOR):
  - `10-fleet-roles.sh:113`: si llega `FLEET_OWNER_PASSWORD` o su `_FILE`, el script falla.
  - `10-fleet-roles.sh:69,122`: valida el formato `SCRAM-SHA-256$<iter>:<sal>$<StoredKey>:<ServerKey>` (al menos 4096 iteraciones, sal no vacía, claves de 32 bytes en base64) sin imprimirlo; admite `FLEET_OWNER_PASSWORD_SCRAM_FILE`.
  - `01-roles.sql:50-57`: tras el `ALTER ROLE` comprueba que `pg_authid` guardó el verificador tal cual. Si PostgreSQL no lo reconociera, lo trataría como contraseña en claro sin avisar; en ese caso falla y la transacción se deshace.
  - Contrato de la variable en `src/database/README.md:60`. La generación queda para TASK-009.
- Resuelto ISSUE-046 (MAJOR):
  - `10-fleet-roles.sh:100,230`: exige `POSTGRES_DB` explícito y rechaza `postgres`, `template0` y `template1` antes de cambiar nada.
  - También rechaza un valor igual a `POSTGRES_USER`: es lo que pone la imagen cuando `POSTGRES_DB` no se define, y así se cubre "sin definir" durante initdb.
  - `verify-roles.sh:75` falla en modo `--compose` si `db` no define `POSTGRES_DB`.
- Resuelto en parte ISSUE-043 (MINOR):
  - `session-secrets.sql:10-11,17`: añade `log_min_duration_sample = -1`, `log_transaction_sample_rate = 0` y `password_encryption = 'scram-sha-256'`.
  - `10-fleet-roles.sh:244`: `FLEET_TEST_PASSWORD` debe ser distinta de `FLEET_APP_PASSWORD`.
  - `04-schema-privileges.sql:39-40`: `ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC` va **sin** `IN SCHEMA`. La versión por esquema que se propuso no haría nada: un privilegio por defecto por esquema solo puede añadir a los globales. Lo comprueba `verify-roles.sql:377`.
- Resuelto en parte ISSUE-047 (MINOR):
  - `10-fleet-roles.sh:241`: `FLEET_TEST_PASSWORD` se valida antes de aplicar 01.
  - `10-fleet-roles.sh:167,194`: la existencia de `fleet_test` se consulta fuera de un `if` y una respuesta inesperada detiene el script.
  - `verify-roles.sql:74,83`: cada lista esperada aparece una sola vez (DRY).
  - `verify-roles.sql:464`: `proconfig` se compara sin espacios ni comillas.
  - `verify-roles.sql:269`: nueva comprobación de que ninguna pertenencia de los roles fleet_* tiene ADMIN OPTION.
  - `docs/database/README.md` §9.5: nota de que `test_*` no reproduce CONNECT ni TEMPORARY de la base.
- [MINOR] (TASK-009) `infra/scripts/ensure-env.sh` y Compose: generar el verificador SCRAM (RFC 5802/7677, sal aleatoria, al menos 4096 iteraciones) a partir de la contraseña de `migrate`; pasar a `db` solo `FLEET_OWNER_PASSWORD_SCRAM` y `FLEET_APP_PASSWORD` (o sus `_FILE`); garantizar que la contraseña de owner tiene al menos 16 caracteres y es distinta de app y test, porque `db` ya no puede comprobarlo; definir `POSTGRES_DB` con un nombre propio → devops-engineer
Pendientes:
- Ejecución real con postgres:18 cuando exista TASK-009: initdb dos veces y `verify-roles.sh --compose [--expect-test-role]`. Sin probar en ejecución: CA-1, CA-2, CA-5 (SET ROLE, herencia y DROP/REVOKE como dueño), CA-6, CA-7 (que search_path y la lectura de catálogos funcionen), la comprobación del verificador guardado en 01 y el `\if` sobre `\gset`. CA-3, CA-4 y CA-8 solo se han comprobado en los caminos del shell, con psql falso.
- CA-3, parte de fleet_owner: longitud y que sea distinta de las demás no se pueden comprobar en `db`; quedan para TASK-009 (hallazgo anterior). Technical-lead debe decidir si se ajusta el texto de CA-3.
- Sigue abierto de ISSUE-043:
  - exigir una marca explícita de entorno de desarrollo para crear `fleet_test` y fallar si existe fuera de desarrollo (cambia el contrato con TASK-009);
  - REVOKE CONNECT/TEMPORARY de PUBLIC en template1 y postgres (requiere aprobación del usuario; no lo he tocado);
  - usar `_FILE` en producción y documentar `local trust` de la imagen (devops).
- Sigue abierto de ISSUE-047: el solape de verify-roles.sql con la futura prueba de integración de privilegios de la Fase 3 → test-analyst / integration-engineer.
- Sin migraciones irreversibles: los scripts no borran nada.
- build, test_unit y security_scan siguen sin poder ejecutarse (infra/ de TASK-009 y Docker) → technical-lead.
