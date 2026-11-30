<!-- capturado por capture-report.sh · 2026-11-27 19:27:15 · evento=PostToolUse · agent_id=ac50c23e04ec53a18 -->
Revisé la seguridad de TASK-013 (ADR-002 y la rama del worktree, commit 9e00916). Veredicto: CAMBIOS_REQUERIDOS. Hay 3 MAJOR: uno es que `chrono` y `chrono-tz` están declarados sin mantenimiento en RustSec, así que el nuevo `security_scan` fallaría desde el primer día. Además, `security_scan` dio FAIL al ejecutarse.

**Excepción 1 (sesión y CSRF propios frente a tower-sessions): está justificada.** Recomiendo al usuario aprobarla con condiciones.
- Las primitivas son estándar y cumplen OWASP ASVS V3 y V4.2 en sus puntos clave:
  - token de 32 bytes del CSPRNG; la base solo guarda su SHA-256, así que buscar la sesión por ese hash no filtra nada por tiempo;
  - cookie `__Host-` con `HttpOnly`, `Secure` y `SameSite=Strict`, lo que impide la fijación de sesión desde subdominios;
  - sesión nueva en cada inicio de sesión y borrado de la anterior; cierre de sesión que borra la fila;
  - revocación de todas las sesiones del usuario en la misma transacción al cambiar contraseña o rol o al desactivarlo, y usuario inactivo rechazado en cada petición;
  - caducidad por inactividad y absoluta;
  - CSRF en dos capas: `Origin` exacto, o `Sec-Fetch-Site: same-origin` si falta `Origin`, también en el inicio de sesión; y token por sesión en `X-CSRF-Token` comparado en tiempo constante (`subtle`).
- tower-sessions 0.15 no es más "estándar" en sentido de seguridad: es un crate 0.x que guarda la sesión como un blob sin índice por usuario. La revocación por usuario exigiría igualmente código propio, y además arrastra `rmp-serde`, `async-trait` y `time`.
- Condiciones para aprobarla: el hallazgo de pruebas obligatorias (MAJOR, más abajo), el código en un único módulo `users::session`, y que la tarea que lo implemente sea R3 con revisión de security-engineer.

**Lo que se conserva bien:**
- **Roles de la base:**
  - `fleet_owner` solo en el servicio `migrate` (`fleet migrate`);
  - `backend` y `worker` solo reciben `fleet_app`, sin `TRUNCATE`, `REFERENCES` ni `TRIGGER`;
  - `fleet_odometer_writer` es `NOLOGIN` y su único miembro es `fleet_owner`;
  - `db` solo recibe su verificador SCRAM (infra.md:38);
  - `fleet_test` solo existe en desarrollo;
  - la primera migración deja `_sqlx_migrations` en solo `SELECT` para `fleet_app`;
  - sqlx-cli queda como herramienta de desarrollo.
- **`security_scan`** sigue incluyendo gitleaks (servicio `secret-scan`: árbol de trabajo e historial de la rama), más `cargo deny check advisories`, `fleet check-config` y `npm audit`.
- **Imagen de ejecución:** distroless `nonroot` fijada por digest y sin shell.
- **Cola de trabajos:** carga útil solo con identificadores y JSON, encolado en la misma transacción, manejadores idempotentes.
- **Fotos:** tipo por firma de bytes, `image` solo con `jpeg` y `png`, `image::Limits` y recodificación.
- **Sin dependencias nuevas con CVE:** ninguna dependencia de producción propuesta tiene avisos de seguridad abiertos en las versiones elegidas, según consulté en crates.io y en la base RustSec el 2026-11-27. tokio 1.54.0 está afectada por RUSTSEC-2026-0384; la 1.54.1 está corregida.
- **Sin secretos** en el diff revisado.

## INFORME
TASK-ID: TASK-013
Agente: security-engineer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (ADR-002, backend.md y testing.md según los hallazgos)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `bash scripts/evidence.sh run TASK-013 security_scan` → FAIL (exit 127: `infra/scripts/ensure-env.sh` no existe todavía; ejecutó el comando de `factory.config.json` del checkout principal, el de Django, porque el nuevo no rige hasta integrar. Es el FAIL esperado antes de TASK-009 y TASK-010. La política R3 docs no exige este criterio, pero sin exención no puedo dar APROBADO)
- `git -C .worktrees/TASK-013 diff main...HEAD` → PASS
- `git diff docs/DECISIONS.md` (checkout principal) → PASS
- `curl` de solo lectura a la API pública de crates.io y a rustsec/advisory-db (versiones y avisos) → PASS
- `bash scripts/state.sh gate TASK-013` → PASS (informe de security-engineer pendiente)
Hallazgos:
- [MAJOR] docs/DECISIONS.md:132, 141 y 186; .claude/rules/stack/backend.md:54 y 57 — Componentes con vulnerabilidades o sin mantenimiento (OWASP A06): `chrono` y `chrono-tz` están declarados sin mantenimiento en RustSec (RUSTSEC-2026-0543 y RUSTSEC-2026-0555, 2026-09-14, sin versión corregida). Esto incumple "sin dependencias abandonadas" de security-policy.md, y `cargo deny check advisories` trata estos avisos como error por defecto, así que el nuevo `security_scan` fallaría siempre. Exposición: si sale un fallo en el cálculo de fechas o zonas horarias, nadie lo corrige. → Cambiar a `jiff` 1.0.x con `jiff-sqlx` 1.0.0 (que requiere sqlx ^0.9), o a `time` 0.3.55 o posterior (función `time` de sqlx; RUSTSEC-2026-0009 afecta a versiones anteriores a 0.3.47) con una solución explícita para `America/Guayaquil`. Actualizar la tabla, la lista de dependencias, las alternativas, backend.md §1 y las funciones de sqlx → software-architect
- [MAJOR] .claude/rules/stack/backend.md:34, 144-145 y 155 — Denegación de servicio por agotamiento de memoria (A04 Diseño inseguro; ASVS V2.2.1). Argon2id con m = 19 MiB va en `spawn_blocking`, cuyo pool admite hasta 512 hilos por defecto, y la regla no fija que el límite de intentos se compruebe antes del hash. Exposición: cualquier equipo de la red interna lanza cientos de inicios de sesión en paralelo, el pool reserva varios GB y el contenedor `backend` muere por falta de memoria. Lo mismo vale para decodificar imágenes en paralelo. → Fijar en backend.md §3: (1) comprobar y reservar el intento en `users_login_throttle` antes de calcular el hash; (2) un semáforo de `tokio` con permisos configurables para Argon2 y otro para la decodificación de imágenes, con 503 o 429 si no hay permiso en un tiempo límite; (3) `fleet check-config` comprueba que memoria de Argon2 × permisos cabe en el límite de memoria del contenedor → software-architect
- [MAJOR] .claude/rules/stack/testing.md:35 (y backend.md:135-145) — Control de compensación de la excepción 1 no exigido (A07 Fallos de autenticación; ASVS V3). La sesión y el CSRF son código propio, pero testing.md solo exige 401/403/CSRF por endpoint. No obliga a probar el ciclo de vida de la sesión, que es lo que justifica no usar una librería. Exposición: una regresión que no rote la sesión al iniciar sesión, o que no revoque las sesiones al cambiar el rol, llegaría a producción sin que falle ninguna prueba. → Añadir a testing.md una lista obligatoria con pruebas de que:
  - el inicio de sesión emite un token nuevo e invalida el que traía la cookie (fijación);
  - el cierre de sesión borra la fila y envía la cookie caducada;
  - cambiar contraseña o rol, o desactivar al usuario, revoca todas sus sesiones;
  - las caducidades por inactividad y absoluta se cumplen con `FixedClock`;
  - la cookie lleva exactamente sus atributos y el prefijo `__Host-` en producción;
  - la base nunca guarda el token en claro;
  - `X-CSRF-Token` de otra sesión, `Origin: null`, `Sec-Fetch-Site: same-site` y la ausencia de ambas cabeceras dan 403, también en el inicio de sesión;
  - el límite de intentos funciona por IP y por usuario, con espera creciente, no permanente, y falla cerrado (503) si la base no responde;
  - un usuario inexistente se verifica contra el hash fijo.

  → software-architect (regla); test-analyst y qa-automation en la tarea que lo implemente
- [MINOR] .claude/rules/stack/backend.md:145 — Carrera en el límite de intentos (A07): si el contador solo sube tras un fallo, N peticiones en paralelo pasan todas la comprobación antes del primer incremento. Además, si los contadores por usuario solo se crean para usuarios que existen, la respuesta revela qué cuentas existen. → Reservar el intento de forma atómica (`INSERT ... ON CONFLICT DO UPDATE ... RETURNING count`) antes de verificar, y reiniciarlo al acertar; contar por nombre normalizado exista o no el usuario; respuesta idéntica en todos los casos → software-architect
- [MINOR] .claude/rules/stack/backend.md:144 — Contraseñas (ASVS V2.1 y V2.4): falta una longitud máxima (p. ej. 128 caracteres; hoy solo la limita el cuerpo de la petición), volver a calcular el hash al iniciar sesión si los parámetros guardados en el PHC están por debajo de los actuales (`needs_rehash`) y exigir la contraseña actual para cambiarla (ASVS 2.1.5) → software-architect
- [MINOR] .claude/rules/stack/backend.md:137-138 y 40 — Caducidades (ASVS 3.3.2): no hay límites. → `fleet check-config` debe rechazar valores por encima de un máximo (propuesta para la decisión del usuario: 30 min de inactividad y 12 h absoluta). El cierre de sesión debe enviar también un `Set-Cookie` caducado. Precisar si el token CSRF se guarda en claro en `users_session` (aceptable, pero que quede escrito) y que el endpoint que lo entrega responde con `Cache-Control: no-store` → software-architect
- [MINOR] .claude/rules/stack/backend.md:44 — Respuestas de la API sin `Cache-Control: no-store` (ASVS 8.2.1; datos personales de conductores y token CSRF en `/me` o en el inicio de sesión). Ya faltaba en ADR-001. → Añadirlo a la capa de cabeceras de `/api/` → software-architect
- [MINOR] docs/DECISIONS.md:128 y 141 — `hex` 0.4.3 no publica desde 2021-03-03 (security-policy.md: "sin dependencias abandonadas"). No hace falta: basta aplicar SHA-256 a la cadena de la cookie, o codificar con `std::fmt`. → Quitarla de las dependencias de producción, o usar `base16ct` de RustCrypto → software-architect
- [MINOR] docs/DECISIONS.md:119 — tokio 1.54.0 está afectada por RUSTSEC-2026-0384 (uso de memoria liberada en `Interval`, que usará el planificador del `worker`). → Declarar la versión mínima `"1.54.1"` en `[workspace.dependencies]`, no `"1.54"` → software-architect (regla); backend-developer en TASK-010
- [MINOR] .claude/rules/stack/backend.md:195 y factory.config.json (`security_scan`) — Hay que fijar en `deny.toml`: `yanked = "deny"`, avisos de dependencias sin mantenimiento como error, y que todo `ignore` lleve motivo e `ISSUE-NNN`. Usar `cargo deny --locked` si la versión lo admite. Desaparece el análisis estático de seguridad que hacía `ruff --select S` y no tiene sustituto. → Valorar los lints de clippy `indexing_slicing` y `cast_possible_truncation` (la clase de fallo de RUSTSEC-2024-0363 en sqlx) → software-architect
- [MINOR] .claude/rules/stack/infra.md:47-51 — Endurecimiento de contenedores no fijado. → Para `backend`, `worker` y `migrate`: `read_only: true`, `cap_drop: [ALL]`, `security_opt: [no-new-privileges:true]` (la imagen distroless lo permite; los temporales van al volumen `media`) → software-architect (regla); devops-engineer en TASK-009
- [MINOR] .claude/rules/stack/backend.md:161 — `fleet bootstrap-admin` no se limita a la creación inicial. → Que falle si ya existe un Administrador del sistema activo, para que no sirva de puerta trasera permanente; cualquier otra alta pasa por el producto → software-architect
- [MINOR] .claude/rules/stack/database.md:24-28 — Las migraciones `.down.sql` borran datos (p. ej. `DROP TABLE`). → Dejar explícito que `fleet migrate` solo aplica hacia arriba y que revertir en producción es una migración destructiva (R3, aprobación del usuario y respaldo verificado) → software-architect
Pendientes:
- `security_scan` en FAIL (falta la infraestructura de TASK-009 y TASK-010). Para cerrar TASK-013 hace falta, además de corregir los MAJOR, que el usuario la exima (`approve.sh TASK-013:exempt:security_scan`) o un nuevo informe de security-engineer cuando el criterio sea aplicable.
- Recomiendo al usuario aprobar la excepción 1 condicionada al MAJOR de pruebas y a la revisión R3 de la tarea que implemente `users::session`. La excepción 2 (`Cargo.lock` y `.sqlx/` generados) no tiene impacto de seguridad mientras code-reviewer revise esos cambios.
- La conexión `backend` → `db` sin TLS dentro de la red `internal` es aceptable solo con la base en el mismo host. Ya está declarado que cifrarla requiere un ADR. Si `db` se mueve de host, hay que reabrirlo.
