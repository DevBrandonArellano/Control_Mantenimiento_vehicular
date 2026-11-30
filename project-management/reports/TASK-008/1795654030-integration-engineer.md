<!-- capturado por capture-report.sh · 2026-11-25 19:47:10 · evento=PostToolUse · agent_id=ab0f11a4189c4a30f -->
He escrito y commiteado las pruebas de integración I-01 a I-24 de TASK-008, pero **no se han ejecutado**: aquí no hay Docker. La revisión estática encontró un defecto real: `verify-roles.sh` sale con 1 donde CA-13 exige 2. Por eso el veredicto es CAMBIOS_REQUERIDOS.

**Qué hay y cómo se lanza.** Commit `7f05f68` en `task/TASK-008-fase-2-roles-y-extensiones-de-postgresql`, solo con rutas de `tests/integration/`. Se lanzan sin Compose con `bash tests/integration/database/run-initdb-roles.sh` (opciones `--only I-01,I-09`, `--keep`, `--list`). Salida: 0 si todo pasa, 1 si algo falla, 2 si no se puede ejecutar. Lo que pude comprobar: `bash -n` sin errores en todos los scripts (shellcheck no está instalado), `--list`, `--help`, salida 2 sin Docker, y la lógica del arnés con un `docker` falso en el directorio temporal. Esa prueba confirmó tres cosas: las credenciales llegan a docker solo por el entorno, nunca en los argumentos; la salida se redacta; y el doble de compose traduce `compose exec -T db` a `docker exec -i <contenedor>`.

**Cómo funciona.**
- Usa la imagen `postgres:18` real en contenedores desechables sin red y con etiqueta, que se borran al terminar.
- `src/database/initdb/` se monta en solo lectura en un volumen preparado dentro de Linux, para controlar el bit de ejecución que necesita I-23.
- `verify-roles.sh --compose` se ejecuta real, con un doble de `docker compose exec -T db` (`compose-shim/docker`).
- Las credenciales son centinelas generados en cada ejecución. El verificador SCRAM lo calcula un PostgreSQL de referencia aparte, con un rol que se deshace. No queda ningún literal en el repositorio: la entrada inválida de I-05 se compone al ejecutar.

**Enganche con TASK-009.** Está explicado en el README del directorio. El servicio `integration-tests` no puede crear volúmenes vacíos, reiniciar ni pasar opciones al servidor sin el socket de Docker, y darle el socket equivale a dar root en el anfitrión. Recomiendo ejecutar el arnés en el anfitrión dentro de `test_integration`, con la imagen de `db` fijada por digest, más una prueba de humo con `verify-roles.sh --compose`. Ese cambio en `factory.config.json` requiere la aprobación del usuario.

## Tabla I-ID → archivo
Todas las rutas cuelgan de `tests/integration/database/`.

| Archivo | Escenarios |
|---|---|
| `lib/cases-bootstrap.sh` | I-01, I-02, I-10, I-21, I-23, I-24 |
| `lib/cases-credentials.sh` | I-03, I-04, I-05, I-07, I-19 |
| `lib/cases-idempotence.sh` | I-06 (más el aviso de CA-10 con `fleet_test` ya existente), I-08, I-09 (M-01 a M-12), I-17, I-18, I-22 |
| `lib/cases-privileges.sh` | I-11, I-12, I-13, I-14, I-15, I-16, I-20 |

La tabla completa, con los CA y la función de cada escenario, está en el README.

## Comprobación estática de la integración entre scripts
- **Rutas `\ir`**: 01 y 02 incluyen `session-secrets.sql`; 03, 04, `query-role-exists.sql` y `session-secrets.sql` incluyen `session-base.sql`. Todos están en `sql/`. Cuadra.
- **Variables**: las de entorno (`FLEET_OWNER_PASSWORD_SCRAM`, `FLEET_APP_PASSWORD`, `FLEET_TEST_PASSWORD`) y las de psql (`app_database`, `role_name`, `scope`, `expect_test_role`) coinciden entre los `.sh` y los `.sql`. Comprobé que bash exporta las asignaciones puestas delante de una función (`VAR=x run_psql`) a los procesos hijos. Cuadra.
- **Contrato `FLEET_OWNER_PASSWORD_SCRAM`**: la expresión regular acepta el formato que produce PostgreSQL 18 (sal de 24 caracteres terminada en `==`, claves de 44). Cuadra.
- **Códigos de salida de `verify-roles.sh`**: no cuadran (primer hallazgo).
- **Solapamiento con `verify-roles.sql` (ISSUE-047)**: no dupliqué sus comprobaciones, lo invoco. Quedan tres solapamientos a propósito:
  - I-01 e I-02 leen `pg_roles` y `pg_auth_members` como oráculo independiente del verificador, y comprueban `inherit_option` y `set_option` exactos.
  - I-15 e I-21 confirman ACL con sentencias reales o en bases que el verificador no recorre.
  - I-20 compara `pg_default_acl` de la base nueva con el de `template1`.

  La comprobación de las columnas de `fleet_odometer_writer` y la función `SECURITY DEFINER` quedan para la prueba de privilegios de la Fase 3.

## Avisos
- El hook avisó de que TASK-008 está en IN_REVIEW mientras editaba. El commit nuevo puede dejar caducada la evidencia anterior de la tarea: decide tú si hace falta repetirla.
- No ejecuté `evidence.sh` porque `test_integration` está eximido.

## INFORME
TASK-ID: TASK-008
Agente: integration-engineer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: NINGUNO (el único documento nuevo es `tests/integration/database/README.md`, dentro de las rutas de este agente; `docs/` y `src/` no cambian)
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/run-initdb-roles.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/README.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/lib/harness.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/lib/clusters.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/lib/cases-bootstrap.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/lib/cases-credentials.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/lib/cases-idempotence.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/lib/cases-privileges.sh
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/sql/catalog-snapshot.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/sql/scram-verifier.sql
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008/tests/integration/database/compose-shim/docker
Comandos ejecutados:
- `bash -n` sobre run-initdb-roles.sh, lib/*.sh y compose-shim/docker → PASS
- `bash run-initdb-roles.sh --list` → PASS (código 0); `--only I-99` → código 2 esperado; sin Docker → código 2 esperado
- Prueba de las utilidades del arnés con un docker falso (en el directorio temporal, no versionada) → PASS
- `git -C .worktrees/TASK-008 add tests/integration && git commit -m "TASK-008: add integration tests for initdb roles"` → PASS (7f05f68)
- Pruebas de integración I-01 a I-24 → NO EJECUTADAS (sin Docker; `test_integration` eximido; no se ejecutó evidence.sh)
Hallazgos:
- [MAJOR] src/database/scripts/verify-roles.sh:101-102 (con 72-82) — CA-13 exige que `--compose` salga con 2 sin consultar nada si `db` no define `POSTGRES_DB`. Hoy el `exit 2` interno se convierte en `status=1`, la pasada de `template1` se ejecuta igualmente y el script sale con 1 y `FAIL`. I-24 lo comprobará y fallará hasta que se corrija. Propuesta: comprobar `POSTGRES_DB` en el contenedor antes de las dos pasadas, o propagar el código 2 → database-engineer
- [MINOR] src/database/scripts/verify-roles.sh:47-53 — `--compose` junto con `--database` ignora `--database` sin avisar → database-engineer
- [MINOR] project-management/tasks/TASK-008.md (CA-2) — `fleet_app` y `fleet_test` reciben la contraseña en claro, y PostgreSQL calcula una sal nueva en cada `ALTER ROLE ... PASSWORD`. Su `rolpassword` cambia siempre al repetir, así que "las contraseñas se comparan por igualdad del hash" solo vale para `fleet_owner`. La prueba compara la huella de `fleet_owner` y, para los otros dos, que la misma contraseña siga valiendo. Conviene precisar el texto del CA → test-analyst
- [MINOR] src/database/README.md (Ejecución) — riesgo previsto, pendiente de observar en I-10. Si el primer initdb falla, el volumen queda inicializado; al reiniciar, la imagen no repite initdb y `db` arranca sano según `pg_isready`, pero sin roles `fleet_*`. Hace falta un healthcheck o comprobación de arranque, o un procedimiento documentado (borrar el volumen) → devops-engineer (TASK-009), escalado a technical-lead
- [MINOR] src/database/README.md:72 — repetir el script con `docker compose exec db` depende de la autenticación local `trust` de la imagen (`--no-password`). Si TASK-009 cambia `pg_hba` o `POSTGRES_INITDB_ARGS`, la repetición falla. Hay que documentar esa suposición → database-engineer y devops-engineer
Pendientes:
- Ejecutar `bash tests/integration/database/run-initdb-roles.sh` en un equipo con Docker y adjuntar la salida a la evidencia. Hasta entonces I-01 a I-24 no tienen evidencia.
- Decidir cómo se engancha el arnés a `test_integration` (propuesta en el README: ejecutarlo en el anfitrión). Requiere cambiar `factory.config.json`, con aprobación del usuario → technical-lead y devops-engineer.
- Corregir el MAJOR de `verify-roles.sh` (CA-13) y repetir I-24.
- Nota para TASK-009: `fleet_test` no tiene `CONNECT` en la base de la aplicación (CA-6), así que pytest-django debe crear `test_*` desde la base `postgres`, que es lo que Django hace por defecto.
