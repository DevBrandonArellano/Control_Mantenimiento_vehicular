<!-- capturado por capture-report.sh · 2026-11-27 19:19:38 · evento=PostToolUse · agent_id=afd5cae9148e50b4a -->
He terminado los cuatro entregables de TASK-013. Las reglas de stack, `factory.config.json` y `docs/ARCHITECTURE.md` están commiteados en el worktree (`9e00916`). ADR-002 está añadido en `docs/DECISIONS.md` del checkout principal, **sin commitear**: los cambios de gestión los commitea technical-lead con `chore(pm)`. No he ejecutado ningún comando de evidencia: fallarían porque aún no existe la infraestructura de TASK-009 ni el workspace de TASK-010. Solo he ejecutado `check-factory.sh`, en el principal y en el worktree, y pasa sin errores.

**Tecnologías elegidas** (versiones verificadas hoy en crates.io y en las fuentes oficiales, citadas con fecha en ADR-002):
- **Lenguaje e imágenes:** Rust 1.100.x, edición 2024. Imagen `rust:1.100-slim-trixie` para compilar y desarrollar, y `gcr.io/distroless/cc-debian13:nonroot` para ejecutar.
- **HTTP:** axum 0.8.9, tokio 1.54.1, tower 0.5 y tower-http 0.7.1.
- **Datos y migraciones:** sqlx 0.9.1, con consultas comprobadas al compilar y migraciones SQL reversibles. Sin ORM ni capa de repositorios.
- **Sesiones:** propias en PostgreSQL. Token opaco del que la base solo guarda el hash, cookie `__Host-` con `SameSite=Strict`, y caducidad por inactividad y absoluta.
- **CSRF:** se comprueba `Origin` o `Sec-Fetch-Site` (también en el inicio de sesión) y además un token de sesión en `X-CSRF-Token`.
- **Contraseñas:** argon2 0.6.0 (Argon2id, mínimo de OWASP).
- **Validación:** validator 0.21.
- **Tareas en segundo plano y periódicas:** cola propia en PostgreSQL. Los trabajos se encolan en la misma transacción y el planificador usa un bloqueo consultivo. **Redis desaparece:** el límite de intentos de inicio de sesión pasa a una tabla de PostgreSQL. Quedan 4 contenedores (`proxy`, `backend`, `worker`, `db`) más `migrate` puntual.
- **Logs:** tracing 0.1.44 y tracing-subscriber 0.3.23, en JSON.
- **Fotos:** image 0.25.10 (solo JPEG y PNG, con límites de tamaño).
- **Otros:** serde, chrono con chrono-tz, rust_decimal, uuid y thiserror.
- **OpenAPI en pruebas:** jsonschema 0.63 y serde-saphyr 2.2.
- **Herramientas de desarrollo:** clippy con `-D warnings`, rustfmt, cargo-deny 0.22.2 (sustituye a pip-audit; cargo-audit sobra), cargo-nextest 0.9.152, cargo-llvm-cov 0.9.2 y sqlx-cli 0.9.1.

ADR-002 compara alternativas para cada pieza: actix-web y Loco/Rocket; SeaORM y Diesel; apalis-postgres, Redis + apalis, tokio-cron-scheduler y underway; tower-sessions y axum-login. Incluye también la comparación honesta con Django: el usuario notará poca diferencia de velocidad en las operaciones normales y algo en fotos, informes y picos; la ganancia real está en memoria, contenedores y seguridad de tipos; el coste estimado es entre un 30 % y un 60 % más de esfuerzo de backend en las fases 2 a 4.

**Excepciones a reglas generales que propone ADR-002:**
1. **`security-policy.md`, "librerías estándar" en autenticación:** las primitivas criptográficas son estándar, pero la sesión y el CSRF son código del proyecto. Si no se acepta, la alternativa es tower-sessions con su store de sqlx.
2. **`coding-standards.md` §4, cada agente solo en su área:** `src/backend/Cargo.lock` y `.sqlx/` los regenera cargo. Propongo que otra área (qa-automation, database-engineer) pueda commitear el cambio generado en esos archivos sin editarlos a mano, con revisión de code-reviewer.

**Para decidir tú (technical-lead):**
- **Orden de TASK-009 y TASK-010:** la imagen del backend no se puede construir sin el workspace de TASK-010. Hay que decidir si TASK-010 crea antes un workspace mínimo o si las dos se verifican juntas.
- **TASK-010:** necesita a database-engineer para la primera migración (revocar `INSERT` y `UPDATE` de `fleet_app` sobre `_sqlx_migrations`).
- **Aprobaciones del usuario:** `approve.sh ADR-002`, la integración de TASK-013 (cambia `.claude/` y `factory.config.json`) y el cambio de estado de ADR-001 a reemplazado en backend.

## INFORME
TASK-ID: TASK-013
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/backend.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/testing.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/database.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/infra.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/frontend.md (solo la cabecera CSRF y un texto)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/factory.config.json (solo commands y paths.database)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/docs/ARCHITECTURE.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/DECISIONS.md (ADR-002 añadido, sin commitear; ADR-001 intacto)
Comandos ejecutados:
- `python -c "import json; json.load(open('factory.config.json'))"` → PASS
- `bash scripts/check-factory.sh` (checkout principal) → PASS (529 correctas, 0 errores)
- `bash scripts/check-factory.sh` (worktree TASK-013) → PASS (529 correctas, 0 errores)
- `git -C .worktrees/TASK-013 add -A && git -C .worktrees/TASK-013 commit -m "TASK-013: reglas de stack, configuración y arquitectura para backend en Rust"` → PASS (9e00916)
Hallazgos:
- [MINOR] .worktrees/TASK-008/src/database/initdb/10-fleet-roles.sh:31 y .worktrees/TASK-008/src/database/initdb/sql/02-test-role.sql:7-8 — los comentarios citan las migraciones de Django y pytest-django; pasan a "migraciones SQL de sqlx" y "fleet-test-support (after_connect)". La lógica y los criterios de aceptación de TASK-008 siguen valiendo → database-engineer
- [MINOR] docs/database/README.md:17-99,153-252 y docs/database/tables/01-users.md:6-69 — el diseño depende de django.contrib.auth (auth_group, auth_permission, django_session), de FK diferibles, de la cascada emulada por Django y de BigAutoField/TextChoices; hay que rehacerlo con rol como columna con CHECK, users_session, users_login_throttle, core_job y core_periodic_task antes de la Fase 3 → database-engineer (tarea nueva)
- [MINOR] docs/ROADMAP.md:24,28 — dice "configurar Django" en la Fase 2 → project-manager
- [MINOR] project-management/tasks/TASK-009.md, TASK-010.md y TASK-012.md — los objetivos citan Redis, Django, DRF y Celery; el replanteo está en la sección "Impacto en tareas existentes" de ADR-002 → technical-lead
- [MINOR] docs/api/openapi.yaml — el contrato debe fijar cómo recibe la SPA el token CSRF (cabecera X-CSRF-Token) cuando defina la autenticación → api-architect
Pendientes:
- Aprobación del usuario de ADR-002 (approve.sh ADR-002), incluidas sus dos excepciones y las dependencias de producción listadas.
- Aprobación de la integración de TASK-013 (cambios en .claude/rules/stack/ y factory.config.json).
- technical-lead commitea docs/DECISIONS.md en main (chore(pm)) y decide el orden entre TASK-009 y TASK-010.
- Revisiones R3 de la tarea (code-reviewer, documentation-engineer, y software-architect como revisor distinto del autor o la persona que designe technical-lead).
- La sección Stack de docs/PROJECT.md la actualiza requirements-analyst en paralelo; no la he tocado.
