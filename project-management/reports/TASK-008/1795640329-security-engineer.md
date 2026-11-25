<!-- capturado por capture-report.sh · 2026-11-25 15:58:49 · evento=PostToolUse · agent_id=a570fb694bdd3d009 -->
Revisión de seguridad de TASK-008 (rama `task/TASK-008-...`, commit 99789de). Solo he revisado lo que la rama cambia (`git diff main...99789de`, 8 archivos bajo `src/database/`). Las diferencias de gestión que aparecen en `diff main 99789de` vienen de que `main` avanzó y no son parte del cambio.

**Veredicto: CAMBIOS_REQUERIDOS.** Hay un hallazgo MAJOR: `verify-roles.sql` se ejecuta como superusuario sin fijar `search_path`. Además, `security_scan` dio FAIL con exit 127 porque `infra/scripts/ensure-env.sh` todavía no existe. Como pediste, no lo cuento como hallazgo, pero sin una exención del usuario (`approve.sh TASK-008:exempt:security_scan`) no puedo dar APROBADO.

## Lo que está bien (comprobado en el código)
- **Contraseñas solo por entorno o `<VAR>_FILE`:** las dos variantes a la vez es un error (`10-fleet-roles.sh:63-77`). Se exigen al menos 16 caracteres (`:79-87`) y que owner y app sean distintas (`:172-174`).
- **Las contraseñas no salen a la línea de órdenes ni a los logs:**
  - Llegan a `psql` por su entorno con `\getenv` (`01-roles.sql:17-18`), no por argumentos.
  - Se interpolan como literal escapado (`PASSWORD :'var'`, es decir PQescapeLiteral), así que no hay inyección.
  - La sesión desactiva `log_statement`, `log_min_duration_statement`, `log_min_error_statement` y `pg_stat_statements.track_utility` antes del `ALTER ROLE` (`01-roles.sql:11-14`, `02-test-role.sql:16-19`).
  - Los mensajes de `log`/`die` no incluyen valores, y no hay `set -x` ni `ECHO`.
- **Ningún secreto versionado:** busqué en el diff y no encontré contraseñas, claves ni tokens. Solo se citan nombres de variables.
- **Atributos de los roles:**
  - `fleet_owner`: LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS NOINHERIT.
  - `fleet_app`: igual; no es miembro de ningún rol y no posee objetos (lo comprueba `verify-roles.sql:268-275`).
  - Los atributos se vuelven a fijar en cada ejecución, lo que corrige una deriva manual.
- **`fleet_odometer_writer`:** NOLOGIN, `PASSWORD NULL`, sin atributos elevados. Su único miembro es `fleet_owner` (`01-roles.sql:66`, `WITH INHERIT FALSE, SET TRUE`, sin ADMIN OPTION). No permite escalar porque:
  - nadie inicia sesión con él;
  - `fleet_app` no puede hacer `SET ROLE` a él (`verify-roles.sql:221-224`);
  - sus privilegios de columna son un subconjunto de los que `fleet_owner` ya tiene como dueño de las tablas;
  - no tiene CREATE en `public`, salvo el GRANT/REVOKE temporal de la Fase 3.
- **PUBLIC sin privilegios:** `REVOKE ALL ON DATABASE` de la base de la aplicación (`03:20`) y `REVOKE ALL ON SCHEMA public` (`04:22`). CONNECT solo para owner y app; `fleet_app` sin TEMPORARY.
- **`ALTER DEFAULT PRIVILEGES` (`04:29-32`):** solo SELECT/INSERT/UPDATE en tablas y USAGE/SELECT en secuencias. Nunca DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ni UPDATE de secuencia.
- **Variables interpoladas:** `APP_DATABASE` va como identificador (`:"app_database"`, `03:20-21`) y `role_name` como literal (`:'role_name'`). En `verify-roles.sh:71-77` los datos pasan como argumentos posicionales a `sh -c`. No hay SQL ni shell concatenados con datos.
- **Orden y fallo cerrado:** `CREATE EXTENSION` va antes de `ALTER SCHEMA ... OWNER`, así que el script de la extensión no corre en un esquema de un rol no superusuario. Si `bash` falla en modo "sourced", el entrypoint aborta.

## Hallazgos
1. **[MAJOR] `src/database/scripts/verify-roles.sql:20-37` (OWASP A01/A04, CVE-2018-1058) → database-engineer.**
   - **Problema:** el script corre como superusuario (`verify-roles.sh:71-79`, modo `--compose`) en la base de la aplicación y en `template1`, en ambos casos con `public` propiedad de `fleet_owner`, y no fija `search_path`.
   - **Partes vulnerables:** usa operadores sin calificar cuyo tipo exacto no existe en `pg_catalog`, por ejemplo `text[] <@ text[]` (`:201,211,232,299`), `oid = integer` (`a.grantee = 0`, `:93,106,334`) y `oid = regrole` (`:269-289,295`).
   - **Explotación:** quien tenga la credencial de `fleet_owner` (servicio `migrate` o una migración maliciosa) crea `public.<@(text[],text[])` en plpgsql con `ALTER ROLE fleet_owner SUPERUSER` o `COPY ... TO PROGRAM`. El operador ejecuta `verify-roles.sh` y la función corre como superusuario: escala al clúster y a una shell en el contenedor `db`.
   - **Remediación:** al inicio del script, `SET search_path = pg_catalog, pg_temp;` (antes del `DO`). Como defensa extra, calificar los operadores críticos o hacer las comparaciones en `text`.
2. **[MINOR] `src/database/initdb/sql/01-roles.sql:7-14`, `02-test-role.sql:14`, `03:13`, `04-schema-privileges.sql:8`, `10-fleet-roles.sh:105-109` → database-engineer.**
   - Al repetir el script (por ejemplo, tras rotar una contraseña), el superusuario vuelve a entrar en bases donde `fleet_owner` controla `public`.
   - Hoy las expresiones son seguras (`name = 'literal'` resuelve al operador exacto de `pg_catalog`), pero es frágil. Fijar `SET search_path = pg_catalog, pg_temp` en cada sesión.
3. **[MINOR] `src/database/initdb/sql/01-roles.sql:11-14` (y `02:16-19`) → database-engineer.**
   - **Registro:** faltan `SET log_transaction_sample_rate = 0` y `SET log_min_duration_sample = -1`. Con el muestreo de transacciones activo, el servidor registra todas las sentencias de la transacción, incluido `ALTER ROLE ... PASSWORD`.
   - **Hash:** fijar `SET password_encryption = 'scram-sha-256'` para que una configuración heredada en `md5` no guarde un hash débil.
4. **[MINOR] `src/database/initdb/10-fleet-roles.sh:127-128,172` → database-engineer.**
   - No se comprueba que `FLEET_TEST_PASSWORD` sea distinta de las de owner y app.
   - `fleet_test` puede hacer `SET ROLE fleet_owner`: si comparte contraseña con `fleet_app`, quien tenga la credencial del backend escala a propietario (desactivar disparadores, TRUNCATE de historial). Solo afecta a desarrollo, pero es barato exigir las tres distintas.
5. **[MINOR] `src/database/initdb/10-fleet-roles.sh:127,135-139` → database-engineer (con devops-engineer).**
   - `fleet_test` (CREATEDB y `SET ROLE fleet_owner`) se crea solo porque exista la variable. Basta un `FLEET_TEST_PASSWORD` filtrado por error a producción.
   - Si el rol ya existe sin variable, el script solo avisa y termina en "listo".
   - Recomendación: exigir además una marca explícita de entorno de desarrollo y salir con error, en vez de avisar, cuando `fleet_test` exista fuera de desarrollo. `verify-roles.sh` lo detecta, pero solo si se ejecuta.
6. **[MINOR] `src/database/initdb/10-fleet-roles.sh:182` y `03-app-database-acl.sql:20-21` → software-architect (la regla `database.md` §1 obliga a usar `template1`) y database-engineer.**
   - `template1` y `postgres` conservan CONNECT y TEMPORARY para PUBLIC.
   - Con `public` de `template1` propiedad de `fleet_owner`, este rol puede conectarse a `template1` y crear objetos que heredará toda base nueva del clúster, también en producción (por ejemplo, la base destino de una restauración).
   - Recomendación:
     - `REVOKE CONNECT, TEMPORARY ON DATABASE template1 FROM PUBLIC` (`CREATE DATABASE` no necesita CONNECT en la plantilla);
     - en producción, revocar CONNECT de PUBLIC también en `postgres`;
     - valorar aplicar el paso de `template1` solo en desarrollo y pruebas, lo que cambia la regla y requiere aprobación del usuario.
7. **[MINOR] `src/database/initdb/sql/04-schema-privileges.sql:29-32` → database-engineer.**
   - Denegar por defecto: falta `ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner IN SCHEMA public REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC`.
   - Ahora mismo, toda función que cree una migración recibe EXECUTE para PUBLIC, y la protección de la única función SECURITY DEFINER depende de que la migración no olvide su REVOKE.
8. **[MINOR] Despliegue (fuera del diff) → devops-engineer.**
   - En producción, pasar las contraseñas con `FLEET_*_PASSWORD_FILE` (secretos de Docker), no por `environment:`, porque las variables se ven en `docker inspect`.
   - La imagen oficial usa `local all all trust` en el socket: cualquier proceso dentro de `db` es superusuario. Conviene documentarlo como frontera de confianza.

## Para technical-lead
- No hay BLOCKER, ningún secreto expuesto que haya que rotar, y el riesgo R3 está bien asignado.
- Para VERIFIED hace falta corregir el hallazgo 1 y, o bien conseguir que `security_scan` se pueda ejecutar (depende de la Fase 2 de devops), o bien una exención aprobada por el usuario.

## INFORME
TASK-ID: TASK-008
Agente: security-engineer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-008 diff main...99789de` (y `git show 99789de:<archivo>` de los 8 archivos) → PASS
- `bash scripts/evidence.sh run TASK-008 security_scan` → FAIL (exit 127: falta `infra/scripts/ensure-env.sh`; no ejecutable todavía)
Hallazgos:
- [MAJOR] src/database/scripts/verify-roles.sql:20 — se ejecuta como superusuario sin `SET search_path`; operadores sin calificar (`<@` text[] en :201, `oid = integer` en :93, `oid = regrole` en :269) permiten a `fleet_owner` plantar operadores en `public` (app y template1) y escalar a superusuario (CVE-2018-1058) → database-engineer
- [MINOR] src/database/initdb/sql/01-roles.sql:11 — los SQL de initdb y `role_exists` (10-fleet-roles.sh:105) no fijan `search_path = pg_catalog, pg_temp` al repetirse como superusuario → database-engineer
- [MINOR] src/database/initdb/sql/01-roles.sql:14 — faltan `log_transaction_sample_rate = 0`, `log_min_duration_sample = -1` y `password_encryption = 'scram-sha-256'` en la sesión que fija contraseñas (también en 02-test-role.sql:19) → database-engineer
- [MINOR] src/database/initdb/10-fleet-roles.sh:172 — no se exige que FLEET_TEST_PASSWORD sea distinta de owner y app (fleet_test puede hacer SET ROLE fleet_owner) → database-engineer
- [MINOR] src/database/initdb/10-fleet-roles.sh:127 — fleet_test (CREATEDB) se crea solo porque la variable exista; si ya existe sin variable, solo avisa (:135-139) en vez de fallar → database-engineer / devops-engineer
- [MINOR] src/database/initdb/10-fleet-roles.sh:182 — template1 y postgres conservan CONNECT y TEMPORARY para PUBLIC; fleet_owner, dueño de public en template1, puede plantar objetos que heredan las bases nuevas → software-architect / database-engineer
- [MINOR] src/database/initdb/sql/04-schema-privileges.sql:29 — falta REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC en los privilegios por defecto de fleet_owner → database-engineer
- [MINOR] (fuera del diff) usar FLEET_*_PASSWORD_FILE en producción y documentar `local trust` de la imagen → devops-engineer
Pendientes:
- Corregir el MAJOR y volver a revisar
- security_scan no ejecutable hasta que exista infra/ (Fase 2): necesita exención del usuario (`approve.sh TASK-008:exempt:security_scan`) o ejecución real
- Verificación dinámica (verify-roles.sh contra postgres:18) pendiente: sin Docker ni psql aquí, la revisión fue estática
