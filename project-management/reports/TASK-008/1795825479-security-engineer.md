<!-- capturado por capture-report.sh · 2026-11-27 19:24:39 · evento=PostToolUse · agent_id=a4a282ea83d4782cf -->
## TASK-008: nueva revisión de seguridad (rama en a5993dd)

Los cuatro MAJOR de seguridad (ISSUE-042, 044, 045 y 046) están corregidos, y también ISSUE-048, 052 y 053. No hay hallazgos BLOCKER ni MAJOR. `security_scan` vuelve a fallar con exit 127 porque todavía no existe `infra/scripts/ensure-env.sh`, pero el usuario lo eximió para esta tarea (`APPROVALS.md:22`). Mi veredicto es APROBADO.

La revisión es estática: aquí no hay Docker ni psql. La rama avanzó a a5993dd después del 799a76a que me indicaste. Ese commit solo añade 3 líneas de enlace en `README.md` y no afecta a la seguridad. Busqué secretos en el diff, incluidas las pruebas, y no hay ninguno: las pruebas generan los valores con `/dev/urandom` (`tests/database/lib.sh:78-84`, `harness.sh:158`).

### ISSUE por ISSUE
- **ISSUE-042 (search_path, CVE-2018-1058): corregido.**
  - `verify-roles.sql:28` fija `SET search_path = pg_catalog, pg_temp` antes de cualquier sentencia.
  - Los roles se comparan como oid con oid (`:51-55`) y los operadores de arrays van calificados con `OPERATOR(pg_catalog.<@)` (`:227-262`, `:340`, `:359`, `:370`, `:435`, `:441`, `:472`).
  - Con el search_path fijo, PostgreSQL no busca operadores en pg_temp, así que fleet_owner ya no puede plantar nada que se ejecute como superusuario.
- **ISSUE-044 (INHERIT de fleet_odometer_writer): corregido.**
  - `01-roles.sql:80` usa `GRANT fleet_odometer_writer TO fleet_owner WITH INHERIT TRUE, SET TRUE`, sin ADMIN OPTION; `verify-roles.sql:234-236` lo comprueba.
  - No permite escalar: fleet_owner ya podía hacer `SET ROLE` a ese rol, y los privilegios de columna de fleet_odometer_writer son un subconjunto de los que fleet_owner tiene como dueño de las tablas.
  - Sigue comprobado que fleet_owner es su único miembro, que nadie tiene ADMIN OPTION y que fleet_app no es miembro (`:226-277`).
- **ISSUE-045 (FLEET_OWNER_PASSWORD_SCRAM): corregido.**
  - `10-fleet-roles.sh:145-152` falla si llega `FLEET_OWNER_PASSWORD` o su `_FILE`.
  - `:154-168` exige el formato del verificador con el patrón anclado (`:68-73`), una sal no vacía y al menos 4096 iteraciones.
  - El verificador llega a psql por el entorno (`:220`, `\getenv` en `01-roles.sql:13`), no por la línea de órdenes.
  - `01-roles.sql:50-57` comprueba que PostgreSQL guardó el verificador tal cual, sin imprimirlo, y si no la transacción se deshace.
- **ISSUE-046 (base de la aplicación): corregido.** `10-fleet-roles.sh:132-142` exige `POSTGRES_DB`, rechaza `postgres`, `template0` y `template1` (`:61`) y también un valor igual a `POSTGRES_USER`. Se valida antes de cambiar nada (`:270`).
- **ISSUE-048, 052 y 053 (saltos de línea y archivos vacíos): corregidos.**
  - `read_secret` (`10-fleet-roles.sh:94-116`) lee el archivo con `cat` más un marcador final, así que no recorta nada en silencio. Del archivo quita exactamente un `\n` final, y un archivo vacío es un error (`:113`), también para `FLEET_TEST_PASSWORD_FILE`.
  - Para las contraseñas, `require_password` rechaza un `\r` final y cualquier salto de línea (`:179-182`).
  - En `FLEET_OWNER_PASSWORD_SCRAM`, el patrón anclado de `=~` rechaza cualquier `\r` o `\n`.
  - Los mensajes de error nombran la variable, nunca su valor.
- **De paso:** ISSUE-050 está corregido (`verify-roles.sh:74-86` sale con 2 sin consultar nada), y la parte de ISSUE-051 sobre `--compose` con `--database` también (`:66-68`).

### ISSUE-043: qué está hecho y qué queda
Hecho:
- search_path fijo en todas las sesiones de initdb: `session-base.sql:11`, incluido en `01:8` (a través de session-secrets), `02:15`, `03:14`, `04:9` y `query-role-exists.sql:5`.
- `log_min_duration_sample = -1`, `log_transaction_sample_rate = 0` y `password_encryption = 'scram-sha-256'` (`session-secrets.sql:10-11,17`).
- `FLEET_TEST_PASSWORD` tiene que ser distinta de `FLEET_APP_PASSWORD` (`10-fleet-roles.sh:283-284`).
- Las funciones nuevas de fleet_owner no reciben EXECUTE para PUBLIC (`04-schema-privileges.sql:39-40`, en la base de la aplicación y en template1); lo comprueba `verify-roles.sql:377-380`.

Queda:
- **Para TASK-009 (devops-engineer):**
  - Garantizar que la contraseña de fleet_owner es distinta de las de app y test. db solo ve el verificador, así que no puede comprobarlo.
  - `fleet_test` se sigue creando solo porque exista `FLEET_TEST_PASSWORD`, y si ya existe sin variable solo se avisa (`10-fleet-roles.sh:234-247`). Falta exigir una marca explícita de entorno de desarrollo y fallar si fleet_test existe fuera de desarrollo.
  - En producción, pasar las credenciales con `FLEET_*_PASSWORD_FILE`.
  - Documentar que la imagen usa `local trust` en el socket como frontera de confianza: `src/database/README.md` no lo menciona; solo aparece en un comentario de `harness.sh:401`.
- **Requiere aprobación del usuario (cambio de la regla `database.md` §1):** template1 y postgres siguen con CONNECT y TEMPORARY para PUBLIC. Como fleet_owner es dueño de public en template1, puede dejar objetos que heredaría cualquier base nueva, por ejemplo la base destino de una restauración.

### Hallazgos nuevos (MINOR)
1. **`src/database/initdb/sql/04-schema-privileges.sql:30-33`: los privilegios por defecto alcanzarán la tabla de control de migraciones.** Con el paso a sqlx-cli ejecutado como fleet_owner (ADR-002), `_sqlx_migrations` (con Django sería `django_migrations`) se creará en public y fleet_app recibirá SELECT, INSERT y UPDATE sobre ella. Con la credencial del backend se podría falsear qué migraciones constan como aplicadas, y una migración de privilegios no se aplicaría. Propuesta: que la primera migración haga `REVOKE INSERT, UPDATE ON public._sqlx_migrations FROM fleet_app` (o `REVOKE ALL`) y que `verify-roles.sql` o la prueba de privilegios lo compruebe. Dueño: database-engineer, en TASK-013 o la Fase 3.
2. **`src/database/initdb/sql/04-schema-privileges.sql:14`: `CREATE EXTENSION` como superusuario sobre un public de fleet_owner.** Si al repetir el script falta btree_gist (alguien la borró a mano), el script de la extensión correría como superusuario en un public de fleet_owner, que podría tener objetos plantados. Es poco probable. Propuesta: al repetir, si public ya es de fleet_owner y falta la extensión, fallar con un mensaje claro en vez de crearla. Dueño: database-engineer.

## INFORME
TASK-ID: TASK-008
Agente: security-engineer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-008 log --oneline main..HEAD` y `git diff --stat main...HEAD` → PASS
- `git -C .worktrees/TASK-008 diff 799a76a HEAD` (solo README.md, 3 líneas) → PASS
- `bash scripts/evidence.sh run TASK-008 security_scan` → FAIL (exit 127: falta `infra/scripts/ensure-env.sh`; exento por el usuario en APPROVALS.md:22)
Hallazgos:
- [MINOR] src/database/initdb/sql/04-schema-privileges.sql:30 — los privilegios por defecto darán a fleet_app INSERT/UPDATE en `_sqlx_migrations` (o `django_migrations`), con lo que podría falsear qué migraciones constan como aplicadas; revocarlos en la primera migración y comprobarlo (TASK-013/Fase 3) → database-engineer
- [MINOR] src/database/initdb/sql/04-schema-privileges.sql:14 — al repetir, si falta btree_gist, CREATE EXTENSION corre como superusuario en un public de fleet_owner; fallar en vez de crearla → database-engineer
- [MINOR] src/database/initdb/10-fleet-roles.sh:234 — (ISSUE-043, sigue abierto) fleet_test se crea solo por existir FLEET_TEST_PASSWORD y si ya existe sin variable solo avisa; exigir una marca de desarrollo (TASK-009) → devops-engineer / database-engineer
- [MINOR] src/database/initdb/10-fleet-roles.sh:300 — (ISSUE-043, sigue abierto) template1 y postgres conservan CONNECT/TEMPORARY para PUBLIC; cambio de regla, requiere aprobación del usuario → software-architect
- [MINOR] src/database/README.md:77 — (ISSUE-043/051, sigue abierto) documentar `local trust` de la imagen; en producción usar `FLEET_*_PASSWORD_FILE` y garantizar que la contraseña de fleet_owner es distinta de las de app y test (TASK-009) → devops-engineer
Pendientes:
- Cerrar como corregidos ISSUE-042, 044, 045, 046, 048, 052 y 053 (y 050; la parte de --compose con --database de ISSUE-051)
- Mantener abierto ISSUE-043 solo con las partes que quedan; registrar los dos MINOR nuevos
- Verificación dinámica con postgres:18 (verify-roles.sh --compose) pendiente para el equipo con Docker; security_scan real cuando exista infra/ (TASK-009)
