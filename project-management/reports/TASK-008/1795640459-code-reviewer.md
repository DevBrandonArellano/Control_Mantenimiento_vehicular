<!-- capturado por capture-report.sh · 2026-11-25 16:00:59 · evento=PostToolUse · agent_id=a1bf09e02049052f8 -->
Revisión de TASK-008, commit 99789de. Diff revisado: `git diff main...99789de`, con tres puntos. Con dos puntos aparecen archivos de project-management que no son de esta rama: `main` avanzó después.

Leí entero el diff de los 8 archivos de `src/database/`. Lo comparé con `database.md` §1, con `infra.md` §1 (credenciales por servicio) y con `coding-standards.md`. No ejecuté nada: aquí no hay Docker ni psql.

## Resumen
El trabajo es de buena calidad.
- **Shell:** correcto. Tiene `set -euo pipefail`, declara `local` aparte de la asignación (así no se oculta el código de salida de `$(...)`) y falla pronto. Se relanza con bash si la imagen lo carga con `source`, y en ese caso `set -Eeo` del entrypoint propaga el fallo. Admite variables `_FILE`. Funciona como el entrypoint oficial: `PGHOST=''` y `--no-password`.
- **SQL de roles:** correcto en PostgreSQL 18.
  - `\getenv` existe desde la 15 y `:{?var}` desde la 10.
  - `:'var'` escapa con `PQescapeLiteral` y `:"app_database"` cita el identificador.
  - `GRANT ... WITH INHERIT FALSE, SET TRUE` es sintaxis válida desde la 16, y repetido actualiza las opciones de la pertenencia.
  - `pg_has_role(...,'SET')` existe desde la 16 y `MAINTAIN` desde la 17.
  - Los `SET` que evitan registrar sentencias son SUSET y se ejecutan como superusuario.
- **Credenciales:** no hay ninguna en el repositorio. Las contraseñas llegan a psql por su entorno, no por argumentos.
- **`verify-roles.sql`:** no deja nada persistente; solo hay `set_config` de sesión y un `DO`. Las comprobaciones con `aclexplode` y con `pg_default_acl` (`r`/`S`) son correctas. Al cambiar el dueño de `public`, su ACL queda exactamente como espera el script.

## Lo que pediste valorar: NOINHERIT, INHERIT FALSE y sin TEMPORARY
- **Migraciones de `test_*` con `SET ROLE`:** no se rompen.
  - `fleet_test` tiene `SET TRUE` sobre `fleet_owner` y `fleet_app`.
  - Las bases `test_*` se copian de `template1`, donde el dueño de `public`, `btree_gist` y los privilegios por defecto ya están.
  - `ALTER FUNCTION ... OWNER TO fleet_odometer_writer` exige poder hacer SET ROLE al nuevo dueño (PG16+), no heredar sus privilegios: funciona.
- **NOINHERIT en los roles:** no cambia nada. En PG16+ solo fija el valor por defecto de las pertenencias nuevas, y aquí todas lo dicen explícitamente.
- **`INHERIT FALSE` en `fleet_odometer_writer → fleet_owner`:** no es inocuo (primer MAJOR).
- **Sin TEMPORARY para `fleet_app`:** coherente y no rompe nada conocido; Django no usa tablas temporales. Pero las bases `test_*` no lo reproducen, porque los privilegios de base no se copian de la plantilla (MINOR).

## Hallazgos
- [MAJOR] `src/database/initdb/sql/01-roles.sql:249-252` (y `README.md:26`, `verify-roles.sql:205-207`) — Con `INHERIT FALSE`, `fleet_owner` deja de contar como dueño de los objetos de `fleet_odometer_writer`: desde PG16, comprobar la propiedad exige heredar. Consecuencias para las migraciones del tipo 3 tal como las describe `database.md`:
  - (a) El `reverse_sql` con `DROP FUNCTION vehicles_odometer_reading_apply_km_fn` falla con "must be owner".
  - (b) Si el `REVOKE EXECUTE ... FROM PUBLIC` va después del `ALTER ... OWNER`, solo da un WARNING ("no privileges could be revoked") y no revoca nada; Django no falla.
  - (c) Un `CREATE OR REPLACE` posterior, o recrear los disparadores tras el REVOKE (p. ej. con P5), exige `SET ROLE fleet_odometer_writer` y conceder CREATE de forma temporal.
  - Además, la justificación de la línea 251 no aplica: `fleet_owner` ya es dueño de esas tablas.
  - Hay que decidir ahora una de dos cosas. O se quita `INHERIT FALSE` de esa pertenencia, como dice literalmente la regla (`GRANT fleet_odometer_writer TO fleet_owner`). O se modifica `database.md` tipo 3 (con tu aprobación) para fijar el orden y el `SET ROLE` en `reverse_sql`.
  - → database-engineer + software-architect
- [MAJOR] `src/database/initdb/10-fleet-roles.sh:166` / `README.md:41` — El contenedor `db` recibe en claro `FLEET_OWNER_PASSWORD`, y debe conservarla para la repetición con `exec`. Pero `database.md` §1 dice que la credencial de `fleet_owner` "solo existe en el servicio puntual migrate", e `infra.md` §1 que "solo la recibe" migrate. El README lo declara como algo normal ("Además de db"), sin excepción aprobada.
  - Opciones: aceptar un verificador SCRAM ya calculado, de modo que `db` solo vea el hash (`ALTER ROLE ... PASSWORD 'SCRAM-SHA-256$...'`). O que software-architect documente la excepción en la regla, con tu aprobación.
  - → database-engineer + software-architect (y devops-engineer para TASK-009)
- [MAJOR] `src/database/initdb/10-fleet-roles.sh:159` + `sql/03-app-database-acl.sql:20` — Si `POSTGRES_DB` no se define, y el script lo admite como valor por defecto, la base de la aplicación es `postgres`. Entonces `REVOKE ALL ... FROM PUBLIC` quita el CONNECT a la base de mantenimiento. `fleet_test` no tiene CONNECT propio, así que Django no puede crear `test_*` (falla en `postgres` y también en la base de reserva).
  - Corrección: rechazar `postgres` como ocurre con las bases plantilla, o conceder CONNECT a `fleet_test` en 02.
  - → database-engineer
- [MAJOR] `project-management/tasks/TASK-008.md` (§Requisitos y §Criterios de aceptación vacíos) — Es una tarea R3 sin ningún criterio contra el que comprobar. Además, ni `verify-roles.sh` ni los scripts de initdb se han ejecutado nunca: build y test_unit en FAIL, el resto en PENDING.
  - → technical-lead / test-analyst
- [MINOR] `10-fleet-roles.sh:128` — `FLEET_TEST_PASSWORD` se valida después de aplicar 01. Conviene validar todas las entradas antes de cambiar nada. → database-engineer
- [MINOR] `10-fleet-roles.sh:101-112,135` — Como `role_exists` se llama dentro de un `if`, `set -e` no actúa: un fallo de psql se lee como "no existe" y el aviso se omite sin decir nada. → database-engineer
- [MINOR] `verify-roles.sql:318-320, 327-328, 338-342` y `155-160/169-175` — Las listas de privilegios esperados aparecen tres veces y la de columnas de writer, dos. Según DRY, a la tercera se extrae a un CTE único. → database-engineer
- [MINOR] `verify-roles.sql:417-418` — Comparar `proconfig` con la cadena exacta `search_path=pg_catalog, public, pg_temp` es frágil: depende de cómo se escriba el SET en la migración. → database-engineer
- [MINOR] `verify-roles.sql:73-90` — Falta comprobar que ninguna pertenencia de los roles fleet_* tiene `admin_option`. Con ella, `fleet_owner` podría conceder `fleet_odometer_writer` a otros roles. → database-engineer
- [MINOR] `verify-roles.sql:137-176, 391-421` — Comprueba ya cosas de la Fase 3 (columnas, SECURITY DEFINER) que hoy pasan sin comprobar nada y que solapan con la futura prueba de integración de privilegios. Hay riesgo de tener dos versiones de la misma regla: hay que acordar cuál es la fuente única. → test-analyst / integration-engineer
- [MINOR] `sql/03-app-database-acl.sql:10-11` — En `test_*`, PUBLIC conserva CONNECT y TEMPORARY, así que las pruebas no reproducen la restricción de producción. La prueba de privilegios de la Fase 3 debe tenerlo en cuenta (anotarlo en `docs/database` §9.5). → database-engineer

## Escalado a technical-lead
- **Dependencia circular:** TASK-009 (infraestructura) depende de TASK-008, pero TASK-008 no puede tener evidencia de build ni de pruebas sin la infraestructura de TASK-009. Hay que decidir: eximir criterios, reordenar o verificar las dos juntas.
- **Fuera de mi rol:** que security-engineer y software-architect revisen la política de credenciales en `db` y las decisiones más estrictas que la regla.

## INFORME
TASK-ID: TASK-008
Agente: code-reviewer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (src/database/README.md:26 debe corregirse según se resuelva lo de INHERIT FALSE; si cambia el procedimiento del tipo 3 o la excepción de credenciales, hay que actualizar .claude/rules/stack/database.md e infra.md con aprobación; anotar en docs/database/README.md §9.5 que test_* no reproduce el ACL de base)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git diff --stat main...99789de` → PASS
- `bash scripts/evidence.sh status TASK-008` → PASS (build FAIL, test_unit FAIL, resto PENDING)
Hallazgos:
- [MAJOR] src/database/initdb/sql/01-roles.sql:252 — INHERIT FALSE impide a fleet_owner actuar como dueño de la función SECURITY DEFINER: reverse_sql DROP FUNCTION falla y un REVOKE EXECUTE tras ALTER OWNER no revoca nada → database-engineer + software-architect
- [MAJOR] src/database/initdb/10-fleet-roles.sh:166 — FLEET_OWNER_PASSWORD queda en claro en el contenedor db, contra database.md §1 e infra.md §1 ("solo migrate") → database-engineer + software-architect
- [MAJOR] src/database/initdb/10-fleet-roles.sh:159 — con POSTGRES_DB por defecto (postgres), 03 quita el CONNECT a la base de mantenimiento y fleet_test no puede crear test_* → database-engineer
- [MAJOR] project-management/tasks/TASK-008.md — tarea R3 sin requisitos ni criterios de aceptación; scripts nunca ejecutados → technical-lead / test-analyst
- [MINOR] src/database/initdb/10-fleet-roles.sh:128 — validación tardía de FLEET_TEST_PASSWORD → database-engineer
- [MINOR] src/database/initdb/10-fleet-roles.sh:135 — role_exists dentro de un if: set -e no actúa ante un fallo de psql → database-engineer
- [MINOR] src/database/scripts/verify-roles.sql:318 — listas esperadas repetidas tres veces (DRY) → database-engineer
- [MINOR] src/database/scripts/verify-roles.sql:418 — comparación frágil de proconfig → database-engineer
- [MINOR] src/database/scripts/verify-roles.sql:73 — no comprueba admin_option en pertenencias → database-engineer
- [MINOR] src/database/scripts/verify-roles.sql:391 — comprobaciones de la Fase 3 que solapan con la futura prueba de integración → test-analyst / integration-engineer
- [MINOR] src/database/initdb/sql/03-app-database-acl.sql:10 — test_* no reproduce la falta de TEMPORARY/CONNECT → database-engineer
Pendientes:
- Ejecutar initdb y verify-roles.sh contra postgres:18 real cuando exista la infraestructura
- Resolver la dependencia circular TASK-008 ↔ TASK-009 (technical-lead)
- Revisión de security-engineer y software-architect (R3)
