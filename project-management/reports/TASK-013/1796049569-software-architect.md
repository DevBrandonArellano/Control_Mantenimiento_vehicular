<!-- capturado por capture-report.sh · 2026-11-30 09:39:29 · evento=PostToolUse · agent_id=a094c77c840121bdf -->
Los tres issues de la 2.ª revisión están corregidos en el commit `a608907` del worktree y en ADR-002, que sigue en PROPOSED. `check-factory.sh` pasa (529 comprobaciones, 0 errores, 0 avisos) y la evidencia de implementación queda en PASS. No se ha compilado nada: en este equipo no hay Rust ni Docker.

Te toca a ti hacer el commit `chore(pm)` de `docs/DECISIONS.md`: lo edité en el checkout principal y lo dejé sin commitear.

**ISSUE-075 (MAJOR): cerrado.**
- **Decisión:** los constructores de cada entidad viven en el crate de su módulo (`src/fixtures.rs`, detrás de la función `test-fixtures = []`, sin dependencias opcionales).
  - Crean los datos con el servicio del propio módulo. El SQL directo como `fleet_owner` solo se usa en tablas del propio módulo.
  - Devuelven `Result`, así que no necesitan el `allow` de pruebas.
  - `test-fixtures` solo la activan las `[dev-dependencies]` del propio módulo y de los módulos que ya dependen de él, más `fleet-tests`. El binario `fleet` no incluye los constructores.
- **`fleet-test-support`:** se queda solo con lo genérico: `TestDb`, el `AppState` de prueba, `FixedClock`, `pending_jobs` y las ayudas de SQL en bruto.
- **Dónde:**
  - `testing.md:94-97` (§3, Constructores), `testing.md:70-73` (§2, estructura) y `testing.md:134` (§5).
  - Frontmatter de `testing.md`: añadí `crates/*/src/fixtures.rs`.
  - `backend.md`: `:27`, `:113` (comentario de test-support), `:133` (estructura del crate) y `:205`.
  - Dos reglas nuevas en la prueba de arquitectura, `backend.md:149-150`: las dev-dependencies deben seguir el grafo, y `test-fixtures` no se puede activar fuera de `[dev-dependencies]` salvo en `fleet-tests`.
  - `ARCHITECTURE.md:110`: "las dependencias de desarrollo no añaden aristas".
  - ADR-002: `DECISIONS.md:167` y una alternativa nueva en `DECISIONS.md:206`, que la compara con poner los constructores en `fleet-tests` o en test-support con SQL en bruto.

**ISSUE-076 (MINOR): cerrado.**
- **`print_stderr`:** el `Drop` de `TestDb` usa `eprintln!` con un `#[allow(clippy::print_stderr)]` local y su motivo. Es el único uso permitido, y `print_stderr` no entra en el `allow` de los crates de pruebas (`testing.md:36`, `backend.md:27`).
- **Nombre de las bases de prueba:** un solo formato, `test_<10 dígitos de segundos>_<12 caracteres hexadecimales del UUID>`, en `testing.md:33` y `database.md:50`.
  - El barrido solo borra los nombres que encajan con `^test_[0-9]{10}_[0-9a-f]{12}$` y tienen más de 6 h.
  - Ignora siempre `test_build_*` (la borra `check-sqlx-offline.sh`), `test_ci` de I-13 y cualquier otro nombre (`testing.md:37`).
- **`FLEET_IT_POSTGRES_IMAGE`:** el script toma la imagen de `db` con `docker compose -f compose.yaml config --images db` si la variable no está definida; sin `compose.yaml` usa `postgres:18`. La variable solo sirve para forzar otra imagen a mano (`testing.md:83`, `DECISIONS.md:244` y el punto de TASK-009 en el ADR).
- **`--expect-env`:** es obligatoria; sin ella `check-config` termina con un error de uso (`backend.md:55`, `DECISIONS.md:162`). Corregí el ejemplo de `infra.md:35`.
- **tower-sessions:** reescribí el argumento en `DECISIONS.md:195`. Ahora usa `time` como el proyecto, así que esa diferencia desaparece; quedan `async-trait`, el formato binario `rmp-serde`, el blob sin índice por usuario y la tabla acoplada a la versión del crate.

**ISSUE-077 (MINOR): cerrado.**
- **Intento devuelto en el 503:** si `run_limited` devuelve `Unavailable`, una transacción corta resta uno a los contadores de IP y de usuario (sin bajar de cero) y retira el bloqueo si lo puso esa reserva. Si esa transacción falla, se registra y se responde 503 igualmente (`backend.md:179`, `DECISIONS.md:160`).
  - La prueba obligatoria está en `testing.md:108`: el 503 deja los contadores como estaban y tantos 503 seguidos como el umbral no llevan al 429.
- **Memoria de imágenes:** la fórmula de `validate` ahora multiplica la memoria de imagen por `IMAGE_WORK_MEMORY_FACTOR = 3`.
  - `validate` también comprueba que el tamaño máximo de subida de una imagen no supera `FLEET_IMAGE_MAX_ALLOC_MIB`.
  - El factor se confirma midiendo en la Fase 8 (`backend.md:51-53` y `:192`).
  - La prueba está en `testing.md:111`.
- **Cambio en los valores iniciales:** con el factor, los anteriores (4 permisos de Argon2 y 2 de imágenes de 64 MiB) ya no cabían en 256 MiB y `validate` los habría rechazado. Propongo 2 permisos de Argon2 y 1 de imágenes de 64 MiB: 2 × 19 + 1 × 64 × 3 = 230 MiB, que cabe en 256 MiB (`DECISIONS.md:161`). Son valores técnicos, no del usuario.

Orden de integración: `DECISIONS.md:246` ya dice que TASK-008 se integra antes que TASK-013, como decidiste. Los valores que decide el usuario siguen marcados como pendientes (30 min / 12 h, 512 MiB, umbrales del límite de intentos y el cambio de dependencias).

## INFORME
TASK-ID: TASK-013
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/testing.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/backend.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/database.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/infra.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/docs/ARCHITECTURE.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/DECISIONS.md (checkout principal, ADR-002 en PROPOSED, sin commitear)
Comandos ejecutados:
- `git -C .worktrees/TASK-013 add -A && git -C .worktrees/TASK-013 commit` → PASS (a608907)
- `bash scripts/check-factory.sh` (en el worktree) → PASS (529 OK, 0 errores, 0 avisos)
- `bash scripts/evidence.sh implementation TASK-013` → PASS
Hallazgos:
- [MINOR] tests/integration/database/lib/harness.sh:15 (rama de TASK-008) — si FLEET_IT_POSTGRES_IMAGE no está definida, debe tomar la imagen de db con `docker compose -f compose.yaml config --images db` cuando exista compose.yaml, y fallar si no la obtiene (testing.md:83) → integration-engineer (TASK-009)
Pendientes:
- technical-lead: commit chore(pm) de docs/DECISIONS.md en main y cierre de ISSUE-075, ISSUE-076 e ISSUE-077 tras la nueva revisión
- Nueva revisión de code-reviewer y security-engineer (sus informes quedan STALE)
- Aprobación del usuario: ADR-002 (incluye los valores pendientes de DECISIONS.md:232-236), exención de security_scan para TASK-013 e integración R3 (después de TASK-008)

