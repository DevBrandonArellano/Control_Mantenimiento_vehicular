<!-- capturado por capture-report.sh · 2026-11-30 09:25:39 · evento=PostToolUse · agent_id=a05d01e7261a2a32a -->
He corregido todos los hallazgos de la revisión (MAJOR y MINOR) en ADR-002, en las reglas de stack, en `factory.config.json` y en `ARCHITECTURE.md`. ADR-002 sigue en PROPOSED y pido que la tarea vuelva a revisión.

`check-factory.sh` en el worktree da 529 comprobaciones correctas, 0 errores y 0 avisos, y `evidence.sh implementation TASK-013` da PASS. El commit del worktree es `7a3c2d2`. ADR-002 queda editado sin commit en `D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/DECISIONS.md`.

**Cómo quedó cada issue** (rutas relativas al worktree, salvo DECISIONS.md, que está en el checkout principal):

- **ISSUE-063 (chrono sin mantenimiento):** elegí `time` 0.3.55 o posterior. Ecuador continental está fijo en UTC−5 desde 1993, así que `America/Guayaquil` es una constante en `core::time`; el riesgo de que eso cambie queda registrado como RT-26. sqlx se queda en 0.9.1: `jiff-sqlx` 1.0.0 pide `sqlx ^0.9.0`, que es compatible, así que nada obliga a cambiarlo. `jiff` queda como alternativa documentada: con sqlx necesita tipos envoltorio en cada consulta y tiene poco uso. `chrono` y `chrono-tz` quedan prohibidos en `deny.toml`.
  - DECISIONS.md:133 (tabla), :142-145 (dependencias y funciones de sqlx), :198-201 (alternativas).
  - `backend.md`:71-76 y :231; `ARCHITECTURE.md`:274 y :543.
- **ISSUE-064 (memoria con Argon2 e imágenes):**
  - El intento de inicio de sesión se reserva de forma atómica antes del hash; con bloqueo responde 429 y con la base caída, 503.
  - Argon2 y la decodificación de imágenes toman permiso de un semáforo configurable; si no llega a tiempo, responden 503 con `Retry-After`.
  - La configuración comprueba que memoria × permisos cabe en la mitad de `FLEET_MEMORY_LIMIT_MIB`, el mismo valor que usa Compose como límite del contenedor.
  - `backend.md`:31, :38-41, :47-51, :170-176; `infra.md`:52; `ARCHITECTURE.md` (patrón nuevo y RT-27 en :544); DECISIONS.md:160-161.
- **ISSUE-065 (pruebas de la sesión y el CSRF propios):** la lista obligatoria completa está en `testing.md`:90. Añadí además las pruebas de la carrera, `needs_rehash`, longitud máxima, semáforos, `no-store` y `bootstrap-admin`. La tarea que implemente `users::session` no puede verificarse sin todas (DECISIONS.md:253).
- **ISSUE-067 (check-config sin TLS en desarrollo):**
  - Hay dos perfiles, `production` y `development`. Las reglas comunes nunca se relajan.
  - `development` solo acepta un origen `localhost`. Así, un servidor real configurado por error en ese perfil rechaza todas las escrituras por CSRF: el fallo se ve y no abre nada.
  - Nuevo argumento `fleet check-config --expect-env <perfil>`: `security_scan` usa `development` y el despliegue usa `production`. Las reglas de producción se prueban en `test_unit`.
  - `backend.md`:46-56; `infra.md`:37-38; `factory.config.json`:13; DECISIONS.md:162 y :204.
- **ISSUE-068 (suites de shell de TASK-008):**
  - Se quedan en `tests/database/` y `tests/integration/database/`. No chocan con el crate porque `autotests = false` y el nombre `database` queda reservado.
  - `tests/database/run.sh` es el primer paso de `test_unit` y `run-initdb-roles.sh` el de `test_integration`; los dos se ejecutan en el anfitrión.
  - Reescribí la sección de impacto de TASK-008: ya no cita líneas obsoletas, el texto residual de Django remite a ISSUE-071 y explica el orden de integración.
  - `testing.md`:75-79; `factory.config.json`:10-11; DECISIONS.md:173-174, :205 y :239-247.
- **ISSUE-066 (MINOR de security-engineer):** todos resueltos.
  - Carrera en el límite de intentos: `backend.md`:173.
  - Contraseñas de 12 a 128 caracteres, `needs_rehash` y contraseña actual para cambiarla: :165-170.
  - Máximos de caducidad y `Set-Cookie` caducado al cerrar sesión: :158-160.
  - Token CSRF guardado en claro, con `no-store`: :164; `Cache-Control: no-store` en toda `/api/`: :61.
  - `hex` eliminado como dependencia directa: sigue en el árbol por `sqlx-postgres` 0.9.1, sin avisos (DECISIONS.md:144).
  - Mínimos `tokio` 1.54.1 y `time` 0.3.55: `backend.md`:21.
  - `deny.toml` con `yanked = "deny"`, `unmaintained = "all"` e `ignore` con motivo, ISSUE y caducidad: :229-232. Los comandos usan `cargo deny --locked`.
  - Lints `indexing_slicing` y `cast_possible_truncation`: :25.
  - Endurecimiento de contenedores (`read_only`, `cap_drop: [ALL]`, `no-new-privileges`): `infra.md`:53.
  - `bootstrap-admin` solo si no hay ningún Administrador del sistema activo: `backend.md`:194.
  - Revertir una migración en un entorno con datos es destructivo: `database.md`:30.
- **ISSUE-069 (MINOR de code-reviewer):**
  - `test-support` depende solo de `core`; si dependiera de `server`, las pruebas de un módulo lo compilarían dos veces. Solo `fleet-tests` puede depender de `server`: `ARCHITECTURE.md`:109-112; `testing.md`:39-41.
  - Borrado de las bases de prueba: un hilo propio con su runtime, más un barrido de restos de más de 6 h: `testing.md`:33-34.
  - Firmas con objeto de entrada `(state, ctx, input)`: `backend.md`:149; `ARCHITECTURE.md`:140 y :444.
  - Conexión backend → db sin TLS: justificada como "no aplica" porque el tráfico no sale del host, con la condición de pasar a TLS si la base cambia de host: `infra.md`:47; DECISIONS.md:229.
  - Cómo añaden dependencias qa-automation y database-engineer: `backend.md`:22.
  - `#![allow]` en la raíz de los crates solo de pruebas: :27.
  - La prueba de arquitectura lee `docs/ARCHITECTURE.md`, montado en solo lectura en `backend-dev`, sin copiar el grafo: `backend.md`:143; `infra.md`:43.
  - `fleet healthcheck` hace la petición por TCP con tokio, sin dependencia nueva: `backend.md`:93.
- **ISSUE-070 (MINOR de documentation-engineer):**
  - Quité los residuos de Django, pytest y ruff de las reglas; los que quedan son historia intencionada.
  - "Puerto implementado como `enum`": `ARCHITECTURE.md`:237 y :425.
  - Quitada la comparación con Django de los requisitos no funcionales: :500.
  - Quitado "rama de TASK-013" de ADR-002: DECISIONS.md:110 y :224.
  - Añadido `fleet_test` a la lista de roles: DECISIONS.md:106.
  - ADR-001 no se marca como reemplazado; se hace cuando el usuario acepte ADR-002.

**Fuentes consultadas el 2026-11-30:**
- **API de crates.io:**
  - jiff 1.0.3 (2026-11-24) y jiff-sqlx 1.0.0 (2026-11-15, pide `sqlx ^0.9.0`).
  - time 0.3.55 (2026-08-01) y sqlx 0.9.1 (2026-11-18): no tiene función `jiff`; su función `time` pide `time ^0.3.48`.
  - tokio 1.54.1 (2026-10-21; la 1.54.0 está retirada) y cookie 0.18.3 (2026-11-23).
  - Las dependencias de sqlx-postgres 0.9.1 incluyen `hex`.
- **Base de avisos de RustSec:** RUSTSEC-2026-0543 (chrono), RUSTSEC-2026-0555 (chrono-tz), RUSTSEC-2026-0384 y -0386 (tokio), RUSTSEC-2026-0009 (time), RUSTSEC-2026-0594 (cookie). No hay avisos de jiff, jiff-sqlx, hex, argon2, axum ni validator.
- **docs.rs:** jiff-sqlx 1.0.0, la macro `query!` de sqlx 0.9.1 y la referencia de `sqlx.toml`.
- **Repositorio de jiff:** el código `jiff-sqlx/src/postgres.rs` y el ejemplo `sqlx-postgres`.
- **IANA tzdb**, archivo `southamerica`, versión 2026f (2026-10-27).
- **Documentación de cargo-deny:** configuración de `[advisories]` y opciones comunes (`--locked`).

## INFORME
TASK-ID: TASK-013
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IN_REVIEW
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/backend.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/testing.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/infra.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/database.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/docs/ARCHITECTURE.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/factory.config.json
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/DECISIONS.md (ADR-002, sin commit)
Comandos ejecutados:
- `bash scripts/check-factory.sh` (worktree) → PASS (529 correctas, 0 errores, 0 avisos)
- `python -c "import json; json.load(open('factory.config.json'))"` (worktree) → PASS
- `curl` de solo lectura a la API de crates.io, a rustsec/advisory-db, a eggert/tz y al repositorio de jiff → PASS
- `git -C .worktrees/TASK-013 add -A && git -C .worktrees/TASK-013 commit` → PASS (7a3c2d2)
- `bash scripts/evidence.sh implementation TASK-013` → PASS
Hallazgos:
- [MINOR] docs/api/openapi.yaml — el inicio de sesión debe declarar 429 (con `Retry-After`) y 503; las subidas de fotos, 503; el cierre de sesión, la cookie caducada (DECISIONS.md:252) → api-architect
- [MINOR] src/database/README.md, initdb/10-fleet-roles.sh, initdb/sql/01-roles.sql, tests/database/static/test_static_sql.sh (TASK-008) — texto residual de Django; ya registrado en ISSUE-071 → database-engineer
Pendientes:
- Pendiente de confirmar por el usuario (DECISIONS.md:232-236): (1) caducidades de sesión de 30 min de inactividad y 12 h absoluta, como valor por defecto y como máximo; (2) cambio de dependencias de producción: entra `time` ≥ 0.3.55, salen `chrono`, `chrono-tz` y `hex`; (3) límite de memoria de 512 MiB por contenedor de `backend` y `worker` (depende de P28); (4) umbrales, ventana y esperas del límite de intentos.
- Aprobación del usuario de ADR-002 (las dos excepciones incluidas) y de la integración R3 de TASK-013; al aceptarlo, marcar ADR-001 como reemplazado en backend, tareas programadas y herramientas de backend.
- `security_scan` sigue en FAIL hasta TASK-009 y TASK-010: hace falta `approve.sh TASK-013:exempt:security_scan` o una nueva revisión de security-engineer cuando el criterio se pueda ejecutar.
- Commit `chore(pm)` de docs/DECISIONS.md (y docs/PROJECT.md) en el checkout principal, a cargo de technical-lead.
- Orden de integración (technical-lead): si TASK-013 entra antes que TASK-008, `test_unit` y `test_integration` fallan también porque los scripts de shell aún no están en `main`; además hay que ordenar TASK-009 y TASK-010.
- Nueva revisión de security-engineer, code-reviewer y documentation-engineer sobre el commit 7a3c2d2 y el ADR-002 editado.
