<!-- capturado por capture-report.sh · 2026-11-30 09:30:39 · evento=PostToolUse · agent_id=ade985981dec6bdbe -->
He revisado la corrección de TASK-013: commit 7a3c2d2 del worktree (diff 9e00916..7a3c2d2) y ADR-002 en main (cd4e2a0). Los tres MAJOR (ISSUE-063, 064 y 065) y el MINOR ISSUE-066 quedan cerrados. Comprobé versiones y avisos en crates.io y RustSec el 2026-11-30. El veredicto sigue siendo **BLOQUEADO**, pero no por el contenido: `security_scan` da FAIL (exit 127) y la tarea no tiene exención. Sin `security_scan` en PASS o exento no puedo dar APROBADO.

**Issue por issue**
- **ISSUE-063 (MAJOR): cerrado.**
  - `chrono` y `chrono-tz` ya no figuran como dependencias y `deny.toml` los prohíbe en `[bans]` (backend.md:71 y :231; DECISIONS.md:143 y :201).
  - Se usa `time` con mínimo `"0.3.55"` (backend.md:21; DECISIONS.md:133). Verificado: 0.3.55 es la última estable (2026-08-01). RUSTSEC-2026-0009 solo afecta a versiones anteriores a 0.3.47, y sqlx-core 0.9.1 ya exige `time ^0.3.48`. Ni `time` ni las dependencias que arrastra (`deranged`, `num-conv`, `powerfmt`, `time-core`, `time-macros`) tienen avisos en RustSec.
  - El desfase fijo UTC−5 para America/Guayaquil queda en un único lugar, `core::time`, y el riesgo de que Ecuador cambie de hora está anotado (RT-26). Se prohíbe la función `local-offset`.
  - `hex` deja de ser dependencia directa. Sigue llegando a través de sqlx-postgres y sqlx-macros-core 0.9.1, lo que verifiqué, y no tiene avisos.
- **ISSUE-064 (MAJOR): cerrado.**
  - El intento se reserva de forma atómica antes del hash, por IP y por nombre normalizado, exista o no el usuario. Si hay bloqueo responde 429 sin calcular nada; si la base no responde, falla cerrado con 503 (backend.md:171-176).
  - Argon2 y la decodificación de imágenes toman antes un permiso de semáforo con `timeout`, y si no llega responden 503 con `Retry-After`. El permiso se mueve dentro del cierre de `spawn_blocking`, así que se libera al terminar el cálculo y no al cortarse la petición. Todo pasa por una sola función, `core::limits::run_limited` (backend.md:38-41).
  - `validate` comprueba el presupuesto de memoria contra `FLEET_MEMORY_LIMIT_MIB`, que es el mismo valor que usa Compose como límite del contenedor (backend.md:51; infra.md §1).
  - Queda un detalle MINOR nuevo sobre las imágenes, abajo.
- **ISSUE-065 (MAJOR): cerrado.** testing.md:90-103 incluye todos los puntos que pedí y añade más: la carrera con `Barrier`, las contraseñas de 11 y 129 caracteres, `needs_rehash`, los semáforos, `no-store` y `bootstrap-admin`. Además obliga a que la tarea de `users::session` sea R3 y prohíbe borrar u omitir estas pruebas después.
- **ISSUE-066 (MINOR): cerrado.** Todos sus puntos están resueltos:
  - reserva atómica antes de verificar;
  - contraseñas de 12 a 128 caracteres, `needs_rehash` y contraseña actual para cambiar la propia;
  - máximos de caducidad en `validate`, cuyos valores siguen pendientes del usuario;
  - `Set-Cookie` caducado al cerrar sesión y token CSRF guardado en claro, ya documentado;
  - `Cache-Control: no-store` en toda `/api/`;
  - `hex` fuera de las dependencias directas;
  - `tokio = "1.54.1"`: verificado que la 1.54.0 está retirada del registro (RUSTSEC-2026-0384). RUSTSEC-2026-0386, de tipo unsound, está corregida desde 1.53.3, así que la 1.54.1 no está afectada;
  - `deny.toml` con `yanked = "deny"`, `unmaintained = "all"` y `unsound = "all"`, e `ignore` con `reason` y `expiry`. Lo comprobé contra la documentación de cargo-deny, y la 0.22.2 existe;
  - `--locked` en `cargo deny`;
  - lints `indexing_slicing` y `cast_possible_truncation` en `deny`;
  - `read_only`, `cap_drop: [ALL]` y `no-new-privileges` en `backend`, `worker` y `migrate`;
  - `bootstrap-admin` con bloqueo consultivo, que falla si ya hay un Administrador del sistema activo;
  - `fleet migrate` solo aplica hacia arriba, y revertir en un entorno con datos se trata como migración destructiva.
- **ISSUE-067 es de code-reviewer, pero desde seguridad la solución es correcta.** Los perfiles `production` y `development` comparten reglas comunes que no se relajan. En `development` solo se admite un origen local, así que un servidor real configurado por error en ese perfil rechaza por CSRF todos los inicios de sesión y escrituras: falla cerrado. Las reglas de producción se prueban en `test_unit`, y `serve` y `worker` vuelven a validar la configuración al arrancar.
- **Aviso de `cookie` (RUSTSEC-2026-0594):** verificado. Solo afecta a `PrivateJar`, que el proyecto no activa, y está corregido en 0.18.3.
- **Sin secretos** en el diff.

**Problemas nuevos que introduce el cambio** (los dos MINOR; ninguno impide cerrar los issues anteriores)
1. Si no llega el permiso de Argon2, el intento ya reservado no se devuelve. Un atacante que mantenga ocupado el semáforo hace que cada reintento de un usuario legítimo que recibe 503 cuente como intento fallido, y lo lleva al bloqueo temporal por usuario y por IP.
2. El presupuesto de memoria cuenta las imágenes como `FLEET_IMAGE_MAX_ALLOC_MIB × permisos`. `image::Limits` limita las reservas del decodificador, pero aplicar la orientación (una rotación crea otro búfer), la recodificación y los bytes del archivo leídos en memoria quedan fuera de esa cuenta. El peor caso real puede ser de dos a tres veces el calculado.

**Para tener en cuenta en TASK-010:** con `unmaintained = "all"`, el primer `Cargo.lock` puede destapar algún aviso de una dependencia indirecta sin mantenimiento. Cada `ignore` necesitará `ISSUE-NNN`, `expiry` y mi revisión, que es justo lo que fija la regla.

## INFORME
TASK-ID: TASK-013
Agente: security-engineer
Veredicto: BLOQUEADO
Estado solicitado: ninguno
Impacto documental: PENDIENTE (backend.md §3 y §1 por los dos MINOR nuevos; opcional antes de integrar)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `bash scripts/evidence.sh run TASK-013 security_scan` → FAIL (exit 127: `infra/scripts/ensure-env.sh` no existe hasta TASK-009. Se ejecutó el comando de `factory.config.json` del checkout principal, todavía el de Django, porque el nuevo no rige hasta integrar. Es el FAIL esperado; hace falta `approve.sh TASK-013:exempt:security_scan`)
- `git -C .worktrees/TASK-013 diff 9e00916..7a3c2d2` → PASS
- `bash scripts/state.sh gate TASK-013` → PASS (muestra mi informe anterior como STALE y los issues 063, 064, 065, 067 y 068 abiertos)
- `curl` de solo lectura a la API de crates.io (time, cookie, tokio, cargo-deny, validator_derive, sqlx-core, sqlx-postgres, sqlx-macros-core, axum-extra, argon2), a rustsec/advisory-db (avisos de 23 crates y de las dependencias de time) y a la documentación de configuración de avisos de cargo-deny → PASS
Hallazgos:
- [MINOR] .claude/rules/stack/backend.md:173-174 — Saturar Argon2 lleva a usuarios legítimos al bloqueo (A07/A04). El intento reservado en el paso 2 no se devuelve si el semáforo responde 503 en el paso 3, así que un atacante que mantenga ocupados los permisos convierte cada reintento legítimo en un intento fallido y provoca bloqueos temporales por usuario y por IP. → Cuando `run_limited` devuelva `Unavailable`, descontar el intento de los dos contadores (como ya se hace al acertar) y añadir esa prueba a la lista de testing.md:98 → software-architect (regla); backend-developer y qa-automation en la tarea de `users::session`
- [MINOR] .claude/rules/stack/backend.md:51 y :187 — El presupuesto de memoria de imágenes se queda corto (A04). `FLEET_IMAGE_MAX_ALLOC_MIB × permisos` cubre solo lo que reserva el decodificador. La rotación por orientación crea un segundo búfer, y la recodificación y los bytes del archivo en memoria quedan fuera de `image::Limits`, así que el peor caso real puede ser de 2 a 3 veces el calculado y superar el límite del contenedor. → Multiplicar por una constante con nombre (p. ej. `IMAGE_WORK_MEMORY_FACTOR = 3`) en la fórmula de `validate`, o acotar ancho × alto × 4 bytes × factor dentro del presupuesto, y confirmarlo con medición en la Fase 8 → software-architect (regla); backend-developer en la tarea de fotos
Pendientes:
- Cierre de issues: ISSUE-063, ISSUE-064, ISSUE-065 e ISSUE-066 quedan cerrados según esta revisión (technical-lead: `state.sh issue-close`). Desde seguridad, ISSUE-067 también queda resuelto; lo cierra code-reviewer.
- Único motivo del BLOQUEADO: `security_scan` en FAIL sin exención. Con `approve.sh TASK-013:exempt:security_scan` (precedente: TASK-001, TASK-008) no hay ningún BLOCKER ni MAJOR de seguridad en el contenido, y el veredicto pasa a APROBADO tras una nueva captura del informe de security-engineer, que basta con que confirme la exención.
- Los dos MINOR nuevos se pueden corregir en TASK-013 o registrar como issue para la tarea de `users::session` y la de fotos.
- Siguen siendo decisiones del usuario: la excepción 1 (recomiendo aprobarla, ya con sus condiciones cumplidas en las reglas), los máximos de caducidad de 30 min y 12 h, y el límite de memoria de 512 MiB (P28).

