<!-- capturado por capture-report.sh · 2026-11-30 09:30:31 · evento=PostToolUse · agent_id=a1d38836a01779748 -->
## Revisión de TASK-013 tras la corrección (commit 7a3c2d2 y ADR-002 en main, cd4e2a0)

**Veredicto: CAMBIOS_REQUERIDOS.** Los tres issues de mi informe anterior quedan cerrados (ISSUE-067 y 068 del todo; ISSUE-069 en sus ocho puntos). Pero el arreglo de "test-support solo depende de core" crea una contradicción nueva, y esa prueba de arquitectura la va a hacer cumplir. La clasifico como MAJOR. Hay además 5 MINOR nuevos.

Leí el diff completo `9e00916..7a3c2d2` (6 archivos), la sección ADR-002 de `docs/DECISIONS.md` y los puntos de entrada de las suites de TASK-008 (rama en a5993dd). `bash scripts/check-factory.sh` en el worktree da 529 comprobaciones correctas, 0 errores y 0 avisos. No compilé nada (no hay Rust ni Docker en este equipo).

### Issue por issue
- **ISSUE-067: cerrado.**
  - Hay dos perfiles, `production` y `development`. Las reglas comunes nunca se relajan: Argon2 mínimo, caducidades máximas, presupuesto de memoria y que el rol no sea `fleet_owner`.
  - `security_scan` ejecuta `check-config --expect-env development` sobre el `.env` real, con origen `http://localhost`.
  - Las reglas de producción se prueban en `test_unit` y el despliegue las comprueba con `--expect-env production`.
  - Es coherente en `backend.md:46-56`, `infra.md:37-38`, `factory.config.json` y ADR-002 (líneas 162, 176 y 204). La alternativa descartada está justificada.
- **ISSUE-068: cerrado.**
  - ADR-002 ya no cita líneas obsoletas: cita el commit a5993dd y deja el texto residual en ISSUE-071.
  - Las suites siguen en `tests/database/` y `tests/integration/database/` y entran como primer paso de `test_unit` y `test_integration`.
  - El choque con `fleet-tests` queda resuelto con `autotests = false` y con el nombre `database` reservado.
  - Comprobé en la rama de TASK-008 que `tests/database/run.sh` y `tests/integration/database/run-initdb-roles.sh` existen. Los dos resuelven su propio directorio con `BASH_SOURCE`, así que funcionan desde la raíz del worktree.
  - `run.sh` no falla por un XFAIL y sí por un fallo o por un archivo sin resumen, como dice `testing.md:78`.
- **ISSUE-069: los 8 puntos, cerrados.**
  1. **Dependencia de test-support con server:** `run_pending_jobs` pasa a `fleet-tests` y test-support usa `pending_jobs` (`testing.md:39-41`, `ARCHITECTURE.md:109-112`). El arreglo no llegó a los constructores (ver el MAJOR).
  2. **Borrado de la base en `Drop`:** se hace en un hilo propio con un runtime `current_thread`, y hay barrido de restos (`testing.md:33-34`). Deja un MINOR nuevo sobre `print_stderr`.
  3. **Firmas de 4 parámetros:** ahora usan un objeto de entrada (`backend.md:149,191`, `ARCHITECTURE.md:140,444`, ADR-002:166).
  4. **Conexión a la base sin TLS:** justificada como "cuando aplique" porque todo va dentro del mismo host, con la condición escrita para el día en que `db` cambie de host (`infra.md:38`, ADR-002:229). Comprobé que security-engineer lo aceptó (su informe, línea 73).
  5. **Quién añade dependencias:** lo fija `backend.md:27` y ADR-002:152.
  6. **`allow` de pruebas en la raíz del crate:** lo fija `backend.md:24-25`.
  7. **Prueba de arquitectura:** lee `docs/ARCHITECTURE.md`, montado en solo lectura. La ruta `CARGO_MANIFEST_DIR/../../../../docs/ARCHITECTURE.md` se resuelve bien desde `crates/server` a `/workspace/docs/`, y la montan `backend-dev` (`infra.md:42`) y `test_unit`.
  8. **`fleet healthcheck`:** usa TCP con tokio, sin añadir una dependencia de producción (`backend.md:96`).

### Coherencia y criterios
- **CA-3:** frente a `main`, en `factory.config.json` solo cambian `commands` y `paths.database`. Los cinco comandos coinciden con ADR-002:171-176, con `backend.md` §6, `testing.md` §4 e `infra.md` §4.
- **CA-5:** ninguna regla de stack contradice una regla general.
  - La excepción del `join` en `Drop` está limitada a código de pruebas y declarada (`backend.md:37`, ADR-002:230).
  - Pedir un ADR para dependencias de desarrollo es más estricto que la regla general, no la contradice.
- **Orden de integración:** conviene integrar TASK-008 antes que TASK-013.
  - Si TASK-013 entra primero, `test_unit` y `test_integration` de cualquier tarea dan FAIL porque `tests/database/run.sh` aún no está en `main`. Es un FAIL, no un falso PASS, y ADR-002:245 ya lo dice. Aun así, hasta que existan `ensure-env.sh` (TASK-009) y el workspace (TASK-010), los comandos fallan de todos modos.
  - `evidence.sh` lee los comandos del `factory.config.json` de `main` (`cfg` en `scripts/lib/common.sh`), así que la decisión afecta a todas las tareas abiertas. La toma technical-lead.

### Hallazgos
**[MAJOR] Los constructores de datos no pueden cumplir la nueva regla de dependencias** (`testing.md:87` y `:124` frente a `testing.md:39`, `backend.md:110,145` y `ARCHITECTURE.md:110`).
- Problema:
  - `fleet_test_support::fixtures` tiene "uno por entidad" (`fixtures::vehicle().plate(..).insert(..)`), que "insertan con SQL directo como fleet_owner solo lo que el servicio no puede crear; el resto, a través del servicio".
  - Ahora `fleet-test-support` "solo depende de `fleet-core`", y la prueba de arquitectura lo hace fallar si no es así. Desde ahí no se puede llamar a `fleet_vehicles::service`.
  - Si se añade esa dependencia, se vuelve al problema que el propio `ARCHITECTURE.md:110` describe: la prueba de `vehicles` compila el crate dos veces, con tipos duplicados.
- Por qué importa: la primera tarea que escriba un constructor (TASK-010 o la Fase 3) no puede cumplir las dos reglas a la vez, y el modelo que programa se quedará atascado o romperá la prueba de arquitectura.
- Corrección propuesta:
  - test-support se queda solo con lo genérico: `TestDb`, `FixedClock`, `pending_jobs` y ayudas de SQL en bruto.
  - Los constructores de cada entidad pasan al crate de su módulo, detrás de una función `test-fixtures` que activan las dependencias de desarrollo de los módulos superiores, o a `fleet-tests`.
  - Hay que actualizar `testing.md` §2, §3 y §5 y `ARCHITECTURE.md:110`.
- Dueño: software-architect.

**[MINOR] (todos → software-architect)**
1. **`testing.md:33` frente a `backend.md:25`:** el `Drop` de `TestDb` "escribe en la salida de errores" un fallo al borrar. Pero `print_stderr` está en `deny` y el `#![allow(...)]` de los crates de pruebas no lo incluye (`backend.md:25`), así que `lint` fallará con `-D warnings`. Hay que añadir `clippy::print_stderr` a ese `allow`, con su motivo, o usar `tracing`.
2. **`testing.md:30` y `database.md:50` frente a `testing.md:34`:** las dos primeras siguen diciendo `test_<uuid>`, pero el barrido fija `test_<segundos>_<uuid corto>`.
   - El barrido borra las bases `test_%` antiguas sin decir qué hace con los nombres que no llevan marca de tiempo: `test_build_*` de `check-sqlx-offline.sh` (`backend.md:234`) y `test_ci` de I-13.
   - Hay que unificar el nombre y decir que se ignora todo nombre sin marca válida.
3. **`testing.md:77`:** "usa la imagen de `db` fijada por digest (`FLEET_IT_POSTGRES_IMAGE`)", pero el comando `test_integration` no define esa variable y `.env` no se carga en el shell del anfitrión. Sin un mecanismo, siempre se usará `postgres:18`. Hay que fijar cómo llega: en el comando, con aprobación, o que el script la lea de `compose.yaml`. Coordinarlo con TASK-009.
4. **`infra.md:35`:** el ejemplo `docker compose run --rm backend check-config` no lleva `--expect-env`, pero `backend.md:53` solo describe la forma con la opción. Hay que decir si la opción es obligatoria y corregir el ejemplo.
5. **`docs/DECISIONS.md:195`:** en la alternativa tower-sessions sigue el argumento "arrastra `time` (que activa `time` en sqlx y cambia los tipos de las macros si no se fija `chrono`…)". Con `time` ya elegido, ese argumento no se sostiene. Hay que reescribirlo. Está en `main`, en un commit `chore(pm)`.

### Impacto documental
**ACTUALIZADO** en lo que toca a la tarea: `docs/ARCHITECTURE.md` en la rama y ADR-002 en `main`. Siguen fuera de TASK-013, con su dueño declarado en ADR-002:254, `docs/database/` (database-engineer) y `docs/ROADMAP.md` Fase 2 (project-manager).

## INFORME
TASK-ID: TASK-013
Agente: code-reviewer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-013 diff 9e00916..7a3c2d2` → PASS
- `git -C .worktrees/TASK-013 diff main...HEAD -- factory.config.json` → PASS (solo cambian commands y paths.database)
- `bash scripts/check-factory.sh` (en el worktree) → PASS (529 OK, 0 errores, 0 avisos)
- `bash scripts/evidence.sh status TASK-013` → PASS (consulta; implementation y documentation PASS; security_scan e informes de code-reviewer y security-engineer STALE; build y pruebas PENDING)
- `git -C .worktrees/TASK-008 log` y lectura de `tests/database/run.sh` y `tests/integration/database/run-initdb-roles.sh` → PASS (existen en a5993dd y se resuelven desde la raíz)
Hallazgos:
- [MAJOR] .claude/rules/stack/testing.md:87 — los constructores fleet_test_support::fixtures por entidad crean datos "a través del servicio", pero fleet-test-support solo puede depender de fleet-core (testing.md:39, backend.md:110,145, ARCHITECTURE.md:110) y la prueba de arquitectura lo hace cumplir; mover los constructores de entidad a cada módulo (función test-fixtures) o a fleet-tests → software-architect
- [MINOR] .claude/rules/stack/testing.md:33 — el Drop de TestDb escribe en stderr, pero print_stderr está en deny y no figura en el #![allow] de los crates de pruebas (backend.md:25) → software-architect
- [MINOR] .claude/rules/stack/testing.md:30 — test_<uuid> (también database.md:50) frente a test_<segundos>_<uuid> de testing.md:34; el barrido no dice qué hace con test_build_* ni test_ci → software-architect
- [MINOR] .claude/rules/stack/testing.md:77 — FLEET_IT_POSTGRES_IMAGE no la define el comando test_integration ni llega desde .env; sin mecanismo se usa siempre postgres:18 → software-architect
- [MINOR] .claude/rules/stack/infra.md:35 — ejemplo check-config sin --expect-env, y backend.md:53 no dice si la opción es obligatoria → software-architect
- [MINOR] docs/DECISIONS.md:195 — el argumento contra tower-sessions basado en "fijar chrono" está obsoleto ahora que se elige time → software-architect
Pendientes:
- Corregir el MAJOR y volver a revisar; los informes de code-reviewer y security-engineer están STALE
- ISSUE-067, ISSUE-068 e ISSUE-069 se pueden cerrar (technical-lead)
- Escalado a technical-lead: orden de integración recomendado TASK-008 → TASK-013 (evidence.sh lee los comandos de factory.config.json en main; si no, test_unit y test_integration de todas las tareas dan FAIL por la falta de tests/database/run.sh)
- Aprobación del usuario de ADR-002 (incluidos los valores pendientes de ADR-002:232-236) y de la integración (R3)

