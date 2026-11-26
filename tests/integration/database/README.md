# `tests/integration/database/` — integración de initdb (TASK-008)

> Dueño: `integration-engineer`. Bajo prueba: `src/database/initdb/` y `src/database/scripts/verify-roles.*` (dueño `database-engineer`). Escenarios: `project-management/tasks/TASK-008.md`, «Integración: `postgres:18` real», I-01 a I-24. Creado el 2026-11-25.

**Estado: escritas y sin ejecutar.** No había Docker en el equipo donde se escribieron. Solo se han comprobado en estático (`bash -n`) y con un `docker` falso para la lógica del arnés. Hasta que `run-initdb-roles.sh` se ejecute con Docker, los escenarios I-01 a I-24 no tienen evidencia.

## Qué hacen
Cada escenario usa la imagen `postgres:18` real en contenedores desechables (`--network none`, etiqueta `fleet-it.run=<id>`), con volúmenes vacíos que inicializa el `docker-entrypoint.sh` de la imagen con `src/database/initdb/` montado en solo lectura, como lo montará Compose. Las pruebas:
- leen `src/database/` y nunca lo copian ni lo modifican: el directorio `initdb/` se empaqueta en un volumen al arrancar;
- ejecutan `verify-roles.sh --compose` real con un doble de `docker compose exec -T db` (`compose-shim/docker`) que apunta al contenedor de la prueba;
- usan credenciales sintéticas generadas en cada ejecución (prefijo `SENTINEL-`); el verificador SCRAM de `fleet_owner` lo calcula un PostgreSQL de referencia aparte (rol desechable en una transacción que se deshace). En el repositorio no hay ningún literal de contraseña ni de verificador;
- pasan las credenciales a `docker` solo por el entorno del proceso (`docker --env NOMBRE`, sin valor en los argumentos) y nunca las imprimen: toda salida se redacta.

## Ejecución
```bash
bash tests/integration/database/run-initdb-roles.sh            # todos
bash tests/integration/database/run-initdb-roles.sh --only I-01,I-09
bash tests/integration/database/run-initdb-roles.sh --list
```
- Requisitos: Docker (Engine o Desktop), bash 4.4+, `tar`, `od`, `sha256sum` o `shasum`. En Windows, Git Bash; el arnés desactiva la conversión de rutas de MSYS.
- `FLEET_IT_POSTGRES_IMAGE`: imagen bajo prueba; por defecto `postgres:18`. Cuando exista `compose.yaml`, usa la misma referencia fijada por digest que el servicio `db` (`infra.md` §1).
- `FLEET_IT_READY_TIMEOUT`: segundos de espera a que el servidor acepte conexiones (por defecto 180).
- Código de salida: 0 si todo pasa, 1 si algo falla y 2 si no se puede ejecutar.
- `--keep` deja contenedores, volúmenes y el directorio de trabajo para depurar. Ese directorio contiene las credenciales sintéticas: bórralo después.

## Trazabilidad
| ID | CA | Archivo · función | Clúster |
|---|---|---|---|
| I-01 | CA-1, CA-5, CA-10, CA-11 | `lib/cases-bootstrap.sh` · `case_i01_initdb_dev` | `dev` |
| I-02 | CA-1, CA-10, CA-13 | `lib/cases-bootstrap.sh` · `case_i02_initdb_production` | `prod` |
| I-03 | CA-1, CA-14 | `lib/cases-credentials.sh` · `case_i03_tcp_logins` | `dev` |
| I-04 | CA-14 | `lib/cases-credentials.sh` · `case_i04_scram_with_md5_server` | `md5` |
| I-05 | CA-14, CA-8 | `lib/cases-credentials.sh` · `case_i05_unrecognized_verifier_rolls_back` | `dev` |
| I-06 | CA-2 (y CA-10, rol de pruebas existente sin la variable) | `lib/cases-idempotence.sh` · `case_i06_repeat_is_idempotent` | `dev` |
| I-07 | CA-2 | `lib/cases-credentials.sh` · `case_i07_credential_rotation` | `dev` |
| I-08 | CA-2 | `lib/cases-idempotence.sh` · `case_i08_repeat_fixes_drift` | `dev` |
| I-09 | CA-13 (M-01 a M-12) | `lib/cases-idempotence.sh` · `case_i09_verify_roles_detects_mutations` | `dev` |
| I-10 | CA-3, CA-4, CA-8 | `lib/cases-bootstrap.sh` · `case_i10_initdb_rejects_invalid_environment` | propios |
| I-11 | CA-5 | `lib/cases-privileges.sh` · `case_i11_set_role` | `dev` |
| I-12 | CA-5 (ISSUE-044) | `lib/cases-privileges.sh` · `case_i12_type3_migration_as_owner` | `dev` |
| I-13 | CA-10, CA-11 | `lib/cases-privileges.sh` · `case_i13_test_role_creates_test_database` | `dev` |
| I-14 | CA-6 | `lib/cases-privileges.sh` · `case_i14_least_privilege_on_database_and_schema` | `dev` |
| I-15 | CA-6 | `lib/cases-privileges.sh` · `case_i15_default_privileges_on_new_objects` | `dev` |
| I-16 | CA-6, CA-4 | `lib/cases-privileges.sh` · `case_i16_maintenance_database_untouched` | `dev` |
| I-17 | CA-7 | `lib/cases-idempotence.sh` · `case_i17_verify_roles_is_read_only` | `dev` |
| I-18 | CA-7 (ISSUE-042) | `lib/cases-idempotence.sh` · `case_i18_planted_operators_are_not_invoked` | `dev` |
| I-19 | CA-8 | `lib/cases-credentials.sh` · `case_i19_no_secrets_in_logs` | `dev` |
| I-20 | CA-11 | `lib/cases-privileges.sh` · `case_i20_new_database_inherits_template` | `dev` |
| I-21 | CA-11, CA-4 | `lib/cases-bootstrap.sh` · `case_i21_mixed_case_database` | `mixedcase` |
| I-22 | CA-9 | `lib/cases-idempotence.sh` · `case_i22_failure_and_recovery` | `dev` |
| I-23 | CA-12 | `lib/cases-bootstrap.sh` · `case_i23_initdb_sourced` | `noexec` |
| I-24 | CA-13 | `lib/cases-bootstrap.sh` · `case_i24_verify_roles_without_database` | volumen de `prod` |

Clústeres compartidos (`lib/clusters.sh`): `reference` (imagen limpia, sin initdb de la flota), `dev` (ENV_DEV con `log_statement=all`, `log_min_duration_statement=0`, `log_min_error_statement=error` y `pg_stat_statements` con `track_utility=on`), `prod` (ENV_OK), `md5`, `mixedcase` (`POSTGRES_DB=Fleet-App`) y `noexec`. Dentro de un clúster, los casos van en el orden fijo de `run-initdb-roles.sh`. Cada caso que altera algo lo restaura al terminar, también si falla (`trap ... EXIT`), y los que alteran catálogos comparan la instantánea de antes y la de después (`sql/catalog-snapshot.sql`).

**Instantánea y credenciales.** La instantánea no incluye `rolpassword`. `fleet_owner` se compara por huella SHA-256 (su verificador llega ya calculado y debe quedar idéntico). `fleet_app` y `fleet_test` llegan en claro: PostgreSQL calcula una sal nueva en cada `ALTER ROLE ... PASSWORD`, así que su `rolpassword` cambia en cada repetición por diseño. Para ellos se comprueba que la misma contraseña sigue valiendo (I-06).

## Relación con `verify-roles.sql` (ISSUE-047)
Las pruebas **invocan** `verify-roles.sh` y `verify-roles.sql`; no copian sus comprobaciones. Lo que añaden:
- operaciones reales con cada rol (`SET ROLE`, conexiones, `CREATE`, `DELETE`, `TRUNCATE`, `ALTER FUNCTION ... OWNER`, `REVOKE`, `DROP` como dueño), que el catálogo solo deja suponer;
- que `verify-roles.sql` también **sabe fallar** (mutaciones de I-09 y deriva de I-08), es de solo lectura (I-17) y es inmune a objetos plantados (I-18);
- logs y `pg_stat_statements` (I-19), recuperación (I-22), idempotencia y rotación (I-06, I-07), y el arranque real de la imagen (I-01, I-10, I-23, I-24).

Solapamientos que quedan, a propósito:
- I-01 e I-02 leen `pg_roles` y `pg_auth_members` directamente. Hacen de oráculo independiente del propio `verify-roles.sql`: sin ellos, un fallo común a initdb y al verificador pasaría inadvertido. Además comprueban `inherit_option` y `set_option` exactos de cada pertenencia, que el verificador solo comprueba a través de `pg_has_role`.
- I-15, I-20 e I-21 leen `has_table_privilege`, `pg_default_acl` y `datacl`, que el verificador también comprueba. Aquí se confirman además con sentencias reales (I-15) o sobre bases que el verificador no recorre (`it_i20_new`).
- La prueba de privilegios de la Fase 3 debe reutilizar `verify-roles.sql` para las comprobaciones genéricas y añadir solo las listas de tablas protegidas, de solo inserción y de columnas. Las comprobaciones de `fleet_odometer_writer` sobre columnas y la función `SECURITY DEFINER` no se ejercitan aquí: pasan trivialmente sin las tablas de la Fase 3 (CA-15).

## Cómo se engancha a TASK-009 (`integration-tests`)
`factory.config.json → commands.test_integration` lanza `docker compose --profile test run --rm -T --build integration-tests`: pytest dentro de la imagen de desarrollo del backend, contra el servicio `db` ya inicializado. Estas pruebas necesitan además controlar el ciclo de vida de PostgreSQL: volúmenes vacíos, opciones del servidor (`-c`), reinicios y entornos inválidos. Eso no se puede hacer desde dentro de `integration-tests` sin darle el socket de Docker, y darle el socket equivale a dar root en el anfitrión, en contra del mínimo privilegio de `infra.md` §1. Propuesta para `devops-engineer` y `technical-lead` (cambiar `factory.config.json` requiere la aprobación del usuario):
1. **Recomendada**: ejecutar este arnés en el anfitrión como parte de `test_integration`, después del servicio de Compose, por ejemplo `... && FLEET_IT_POSTGRES_IMAGE="<imagen de db fijada por digest>" bash tests/integration/database/run-initdb-roles.sh`.
2. Además, cuando exista `compose.yaml`, añadir a las pruebas de humo de `tests/integration/smoke/` una que ejecute `bash src/database/scripts/verify-roles.sh --compose --expect-test-role` contra el `db` real de la pila de pruebas. Es una sola llamada y no duplica nada de este arnés.

Mientras no se decida, el arnés se lanza a mano en un equipo con Docker y su salida se adjunta a la evidencia de la tarea.

## Archivos
| Ruta | Qué es |
|---|---|
| `run-initdb-roles.sh` | Punto de entrada: opciones, orden de los casos y resumen |
| `lib/harness.sh` | Docker, psql, estado, centinelas, redacción y aserciones |
| `lib/clusters.sh` | Credenciales sintéticas y clústeres compartidos |
| `lib/cases-*.sh` | Un archivo por grupo de escenarios (tabla anterior) |
| `sql/catalog-snapshot.sql` | Instantánea de catálogos (CA-2, CA-7); solo lee |
| `sql/scram-verifier.sql` | Cálculo del verificador SCRAM en el contenedor de referencia |
| `compose-shim/docker` | Doble de `docker compose exec -T db` para `verify-roles.sh --compose` |
