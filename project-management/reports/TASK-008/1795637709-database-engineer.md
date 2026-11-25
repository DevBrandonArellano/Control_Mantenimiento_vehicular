<!-- capturado por capture-report.sh · 2026-11-25 15:15:09 · evento=PostToolUse · agent_id=a1424b567013ee82d -->
TASK-008 está implementada y commiteada (`99789de`), pero nada se ha probado contra un PostgreSQL real. En esta máquina no hay `docker` ni `psql`, y los comandos `build` y `test_unit` del stack fallan porque no existe `infra/scripts/ensure-env.sh`, que llega con TASK-009. Por eso no pido IMPLEMENTED: el SQL (sintaxis de `GRANT ... WITH INHERIT FALSE, SET TRUE`, `\getenv`, `pg_has_role(..., 'SET')`, `aclexplode`) no se ha ejecutado nunca.

**Qué se ha creado en `src/database/` (rama `task/TASK-008-...`)**
- **Roles (`01-roles.sql`):**
  - `fleet_owner`: LOGIN, sin SUPERUSER ni CREATEDB.
  - `fleet_app`: LOGIN, sin ningún atributo elevado.
  - `fleet_odometer_writer`: NOLOGIN, sin contraseña, y su único miembro es `fleet_owner` (`GRANT ... WITH INHERIT FALSE, SET TRUE`).
- **Rol de pruebas (`02-test-role.sql`):** `fleet_test` con CREATEDB, miembro de `fleet_owner` y `fleet_app`. Solo se crea si llega `FLEET_TEST_PASSWORD`, que solo debe pasar `compose.override.yaml`.
- **Base de la aplicación (`03-app-database-acl.sql`):** se quitan todos los privilegios a `PUBLIC`; solo `fleet_owner` y `fleet_app` tienen CONNECT.
- **Esquema (`04-schema-privileges.sql`, en la base de la aplicación y en `template1`):** `btree_gist`, `ALTER SCHEMA public OWNER TO fleet_owner`, `PUBLIC` sin USAGE en `public`, USAGE explícito para `fleet_app` y `fleet_odometer_writer`, y privilegios por defecto para `fleet_app` (`SELECT, INSERT, UPDATE` en tablas; `USAGE, SELECT` en secuencias). Nunca DELETE, TRUNCATE, REFERENCES ni TRIGGER.
- **Credenciales:** solo por entorno o por `<VAR>_FILE` (secretos de Docker). El script exige mínimo 16 caracteres y que las contraseñas de owner y app sean distintas. Las contraseñas llegan a psql por su entorno, no por la línea de órdenes, y esa sesión desactiva el registro de sentencias.
- **Idempotencia:** los roles se crean solo si faltan y en cada ejecución se vuelven a fijar atributos, contraseñas y privilegios. No se borra nada; si `fleet_test` existe sin contraseña, solo avisa.
- **Lo que queda para la Fase 3:** está documentado en la cabecera de `10-fleet-roles.sh` y en el README (DELETE por tabla, UPDATE por columnas, privilegios de columna de `fleet_odometer_writer`, el `GRANT CREATE` temporal y `BtreeGistExtension()`).
- **Comprobación (`scripts/verify-roles.sh` + `.sql`):** solo lee catálogos, imprime PASS/FAIL por comprobación y sale con código distinto de 0 si algo falla. Modos: `--compose`, `--expect-test-role` y `--database`. Las comprobaciones que dependen de tablas de la Fase 3 pasan trivialmente hasta que esas tablas existan.

**Decisiones mías, más estrictas que la regla (para que las revisen security-engineer y software-architect):** todos los roles son NOINHERIT y solo usan los privilegios de otro rol con `SET ROLE`; `PUBLIC` no tiene CONNECT ni TEMPORARY en la base de la aplicación; `fleet_app` tampoco tiene TEMPORARY.

No he tocado `docs/database/` porque el encargo limitaba los cambios a `src/database/`.

## INFORME
TASK-ID: TASK-008
Agente: database-engineer
Veredicto: BLOQUEADO
Estado solicitado: ninguno (pedir IMPLEMENTED cuando TASK-009 permita ejecutar `build`, `test_unit` y la verificación en PASS)
Impacto documental: ACTUALIZADO (src/database/README.md nuevo; docs/database/ sin cambios, ver Pendientes)
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/README.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/10-fleet-roles.sh (ejecutable, 100755)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/01-roles.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/02-test-role.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/03-app-database-acl.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/initdb/sql/04-schema-privileges.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/scripts/verify-roles.sh (ejecutable, 100755)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/src/database/scripts/verify-roles.sql
Comandos ejecutados:
- `bash -n src/database/initdb/10-fleet-roles.sh` y `bash -n src/database/scripts/verify-roles.sh` → PASS (solo sintaxis)
- Rutas de validación de `10-fleet-roles.sh` (sin contraseña, corta, iguales, VAR y VAR_FILE a la vez, archivo ilegible, POSTGRES_DB=template1, ejecución con `source`) → PASS (exit 1 con mensaje correcto en todas)
- `10-fleet-roles.sh` con contraseñas válidas → FAIL (`psql: command not found`, exit 127; no hay PostgreSQL local)
- `bash src/database/scripts/verify-roles.sh --compose --expect-test-role` → FAIL (`docker: command not found`)
- `git -C .worktrees/TASK-008 commit` → PASS (99789de)
- `bash scripts/evidence.sh run TASK-008 build` → FAIL (`bash: infra/scripts/ensure-env.sh: No such file or directory`, exit 127)
- `bash scripts/evidence.sh run TASK-008 test_unit` → FAIL (`bash: infra/scripts/ensure-env.sh: No such file or directory`, exit 127)
- `bash scripts/state.sh gate TASK-008` → implementation PASS; build FAIL; test_unit FAIL
Hallazgos:
- [MINOR] project-management/tasks/TASK-008.md:10 — `depends_on` está vacío, pero `build`, `test_unit` y la verificación real dependen de la pila Compose de TASK-009 → technical-lead
- [MINOR] (TASK-009) compose.yaml / compose.override.yaml — hay que montar `src/database/initdb` en `/docker-entrypoint-initdb.d` (solo lectura) y pasar a `db` `FLEET_OWNER_PASSWORD` y `FLEET_APP_PASSWORD` (o sus `_FILE`); `FLEET_TEST_PASSWORD` solo en el override; `ensure-env.sh` debe generarlas (≥16 caracteres, distintas) y `.env.example` documentarlas → devops-engineer
- [MINOR] (Fase 3, backend) en las bases `test_*` `PUBLIC` no tiene USAGE en `public`: la conexión de pruebas debe ejecutar `SET ROLE fleet_owner` antes de cualquier consulta que toque `public` → backend-developer
Pendientes:
- Ejecutar con la pila de TASK-009: inicializar `db` dos veces (idempotencia), `verify-roles.sh --compose --expect-test-role` en desarrollo y sin la opción en un perfil sin `fleet_test`, y repetir la evidencia `build` y `test_unit` hasta PASS. Hasta entonces el SQL no se ha ejecutado nunca.
- Revisión de security-engineer y software-architect (R3), en particular de las decisiones más estrictas que la regla: NOINHERIT con `INHERIT FALSE`; `PUBLIC` sin CONNECT ni TEMPORARY en la base de la aplicación; `fleet_app` sin TEMPORARY.
- Decidir si se enlaza `src/database/README.md` desde `docs/database/README.md` (fila MILESTONE-02); el encargo limitó los cambios a `src/database/`.
- Sin migraciones irreversibles: los scripts no borran nada. Eliminar `fleet_test` de un entorno donde no debe existir es manual y requiere aprobación.
- P5 (confirmación de lecturas o criterio de orden) puede ampliar los privilegios de columna de `fleet_odometer_writer`; `verify-roles.sql` ya admite `is_confirmed` si la columna existe.
