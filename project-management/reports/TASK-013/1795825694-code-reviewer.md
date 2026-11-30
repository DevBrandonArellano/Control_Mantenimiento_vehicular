<!-- capturado por capture-report.sh · 2026-11-27 19:28:14 · evento=PostToolUse · agent_id=a43061c7b9a1f7b06 -->
## Revisión de código de TASK-013 (backend a Rust)

Veredicto: **CAMBIOS_REQUERIDOS**. Hay 2 hallazgos MAJOR y 9 MINOR. No hay BLOCKER.

Leí el diff completo de la rama (commit 9e00916, 7 archivos), el ADR-002 y el `docs/PROJECT.md` sin commitear del checkout principal, y lo comparé con `main`, con la plantilla `docs/templates/stack-rule.md` y con las reglas generales. `bash scripts/check-factory.sh` en el worktree da 529 comprobaciones correctas, 0 errores y 0 avisos.

### Estado de cada criterio
- **CA-1 (cumple):** ADR-002 está en PROPOSED y declara qué reemplaza. Tiene versiones con fuente y fecha, dependencias de producción y de desarrollo, 3 frameworks HTTP, 3 opciones de acceso a datos y 5 de tareas, consecuencias y una comparación honesta con Django.
- **CA-2 (cumple):**
  - `backend.md` y `testing.md` tienen las seis secciones, tabla §5 completa y `paths:` con la variante `.worktrees/*/...`; `database.md` e `infra.md` también tienen las seis secciones.
  - Django, Celery, Redis y Python solo aparecen como historia o comparación (`backend.md:161`, `database.md:19-20,140`, `infra.md:25,29,90`, `ARCHITECTURE.md:9,23,317,329,495,526`).
  - `frontend.md` solo cambia la cabecera CSRF (`X-CSRF-Token`), la nota de origen y "app" por "módulo".
- **CA-3 (parcial):**
  - Frente a `main`, en `factory.config.json` solo cambian `commands` y `paths.database`. Las demás claves, incluido `backend-developer.deny @database`, siguen igual.
  - Las rutas encajan con la estructura (`scripts/check-sqlx-offline.sh` se resuelve desde `working_dir /workspace/src/backend`; el workspace con `../../tests` y `package.workspace = "../src/backend"` es válido).
  - Pero `security_scan` tiene una contradicción que lo hará fallar siempre en desarrollo (primer MAJOR).
- **CA-4 (cumple):** módulos, reglas de dependencia, patrones, requisitos no funcionales y diagramas Mermaid, sin depender de Django.
- **CA-5 (parcial):** las dos excepciones declaradas están bien descritas. Hay tres choques menores no declarados (MINOR 3, 4 y 5).
- **CA-6 (parcial):** hay sección de impacto para TASK-008, 009, 010 y 012, pero lo que dice de TASK-008 está desactualizado y le falta una parte (segundo MAJOR).

### Hallazgos MAJOR
1. **`security_scan` no puede pasar en desarrollo** (`.claude/rules/stack/backend.md:39-40` y `.claude/rules/stack/infra.md:37`).
   - `fleet check-config` aplica las reglas de producción sea cual sea `FLEET_ENV`, y esas reglas exigen `FLEET_PUBLIC_ORIGIN` con `https://`.
   - `infra.md` dice que `ensure-env.sh` genera valores de desarrollo para que ese comando pase, pero en desarrollo no hay TLS (`backend.md:136`) y el origen real del navegador es `http://...`.
   - Resultado: o `security_scan` falla siempre en desarrollo, o el `.env` lleva un origen `https://` que hace rechazar por CSRF todas las escrituras.
   - Corrección: definir cómo se le dan a `check-config` valores con forma de producción (un archivo de entorno propio o TLS en el proxy de desarrollo), o qué comprueba exactamente. → software-architect

2. **El impacto en TASK-008 está desactualizado e incompleto** (`docs/DECISIONS.md:213-216` en el checkout principal, sin commitear).
   - Las líneas citadas (`10-fleet-roles.sh:31`, `02-test-role.sql:7-8`) ya no mencionan Django ni pytest-django en el worktree de TASK-008 (commit a5993dd).
   - No menciona las suites de shell de TASK-008 (`tests/database/` y `tests/integration/database/`, unas 30 rutas).
   - Con los comandos nuevos (`cargo nextest`, y `integration-tests` en la imagen de Rust), ningún comando de evidencia las ejecuta.
   - Su ubicación choca con la estructura del crate `fleet-tests` de `testing.md:42-66`.
   - Hay que decir cómo se ejecutan, dónde viven o si se portan, y quitar el apartado "Cambia solo el texto". → software-architect

### Hallazgos MINOR (todos → software-architect)
1. **`server` no es "el único" del que nada depende** (`docs/ARCHITECTURE.md:108` frente a `testing.md:38`). `run_pending_jobs` "usa el mismo despacho que el worker", que vive en `fleet-server`. Eso obliga a que `test-support` dependa de `server`. Hay que declarar esa dependencia, solo de pruebas, en la arquitectura y en la prueba de arquitectura, o mover el despacho.
2. **Destrucción de `TestDb` en `Drop`** (`testing.md:33` frente a `backend.md:34`). Ejecutar `DROP DATABASE` asíncrono desde un `Drop` síncrono choca con la prohibición de `block_on` dentro del runtime. Hay que fijar el mecanismo, por ejemplo un hilo con runtime propio o un barrido de las bases `test_%`.
3. **Más de 3 parámetros** (`backend.md:159`, `ARCHITECTURE.md:138,439`). `void_<entidad>(state, ctx, id, motivo)` y `update_<parámetro>(state, ctx, valor, motivo)` tienen 4, frente a la referencia de 3 de `coding-standards.md` §1 y a la propia firma de servicio `(state, ctx, input)`. Usar un objeto de entrada.
4. **Conexión backend → db sin TLS** (`infra.md:45`; `DECISIONS.md:141`, sqlx "sin TLS"). Choca con "cifrar en tránsito (TLS)" de `security-policy.md` y no aparece en las excepciones de ADR-002 (`:206-209`). Justificar el "no aplica" (red interna del mismo host) o declararlo. Conviene la opinión de security-engineer.
5. **Quién añade dependencias de prueba** (`backend.md:20` frente a `testing.md:66`). Toda dependencia se declara en `[workspace.dependencies]` de `src/backend/Cargo.toml` (área de backend), pero no está claro cómo añade una nueva qa-automation o database-engineer (`schema-tests`). La excepción 2 solo cubre `Cargo.lock` y `.sqlx/`.
6. **`allow-unwrap-in-tests` no cubre todo el código de prueba** (`backend.md:24` frente a `testing.md:101`). No llega a `fleet-test-support` ni a la biblioteca `support/` de `fleet-tests`, que se compilan sin `cfg(test)`, así que `lint` fallará con `-D warnings`. Indicar el `#![allow(...)]` de crate con su motivo.
7. **La prueba de arquitectura no puede leer el grafo** (`backend.md:125`, `infra.md:42`). Debe comparar contra el grafo de `docs/ARCHITECTURE.md`, pero `backend-dev` solo monta `openapi.yaml`. Decir si el grafo va copiado en la prueba (duplicación deliberada) o se monta el documento.
8. **Cliente HTTP de `fleet healthcheck`** (`backend.md:74`). Consulta `/health/ready` pero no hay cliente HTTP en las dependencias de producción (`reqwest` es solo de desarrollo). Decir si usa TCP directo con tokio o declarar la dependencia.
9. **Referencias de línea obsoletas** (`docs/DECISIONS.md:215`). Las líneas que cita ya no tienen ese texto (forma parte del segundo MAJOR).

### Documentación y pendientes
- **Impacto documental: PENDIENTE.**
  - `docs/database/` (unos 13 archivos con Django) es de database-engineer.
  - `docs/ROADMAP.md:24-28` ("configurar Django", "esqueleto Django") es de project-manager.
  - ADR-002 los declara fuera de TASK-013, pero hacen falta tareas para ellos.
- `docs/DECISIONS.md` (ADR-002) y `docs/PROJECT.md` siguen sin commitear en el checkout principal; deben ir en un commit `chore(pm)` antes de pedir el gate.
- Faltan los informes de security-engineer (recomiendo que revise la sesión y el CSRF propios, la excepción 1 y el MINOR 4) y de software-architect, y la aprobación del usuario para ADR-002 y la integración (R3).
- Ordenar TASK-009 y TASK-010: la imagen del backend necesita el workspace. Lo decide technical-lead.

## INFORME
TASK-ID: TASK-013
Agente: code-reviewer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (docs/database/ con referencias a Django → database-engineer; docs/ROADMAP.md Fase 2 "configurar Django"/"esqueleto Django" → project-manager; commit de docs/DECISIONS.md y docs/PROJECT.md en main)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-013 diff main...HEAD` → PASS
- `git -C <raíz> diff docs/PROJECT.md docs/DECISIONS.md` → PASS
- `bash scripts/check-factory.sh` (en el worktree) → PASS (529 OK, 0 errores, 0 avisos)
- `bash scripts/evidence.sh status TASK-013` → PASS (consulta; security_scan FAIL, build/test PENDING, documentation-engineer CAMBIOS)
- `grep -rniE "django|celery|python|redis|..."` en reglas, ARCHITECTURE.md y factory.config.json → PASS (solo referencias históricas)
Hallazgos:
- [MAJOR] .claude/rules/stack/backend.md:39-40 — `fleet check-config` exige reglas de producción (origen https://) y infra.md:37 exige que pase en desarrollo sin TLS: security_scan fallará siempre o el CSRF de desarrollo se rompe → software-architect
- [MAJOR] docs/DECISIONS.md:213-216 — el impacto en TASK-008 está desactualizado (las líneas citadas ya no mencionan Django) y omite sus suites de shell tests/database/ y tests/integration/database/, que ningún comando nuevo ejecuta y que chocan con testing.md §2 → software-architect
- [MINOR] docs/ARCHITECTURE.md:108 — "ninguno depende de server", pero run_pending_jobs (testing.md:38) usa el despacho de server, así que test-support depende de él; declararlo o mover el despacho → software-architect
- [MINOR] .claude/rules/stack/testing.md:33 — DROP DATABASE asíncrono en Drop choca con la prohibición de block_on (backend.md:34); fijar el mecanismo → software-architect
- [MINOR] .claude/rules/stack/backend.md:159 — void_<entidad>(state, ctx, id, motivo) y update_<parámetro> (ARCHITECTURE.md:138) con 4 parámetros frente a coding-standards §1; usar objeto de entrada → software-architect
- [MINOR] .claude/rules/stack/infra.md:45 — conexión backend→db sin TLS no justificada frente a security-policy "cifrar en tránsito" ni listada en las excepciones de ADR-002 → software-architect (opinión de security-engineer)
- [MINOR] .claude/rules/stack/testing.md:66 — no está claro cómo añaden dependencias nuevas qa-automation y database-engineer si toda dependencia va en [workspace.dependencies] de src/backend (backend.md:20) → software-architect
- [MINOR] .claude/rules/stack/backend.md:24 — allow-unwrap-in-tests no cubre fleet-test-support ni la lib support/ de fleet-tests; lint fallará con -D warnings → software-architect
- [MINOR] .claude/rules/stack/backend.md:125 — la prueba de arquitectura compara con el grafo de ARCHITECTURE.md, que no está montado en backend-dev (infra.md:42) → software-architect
- [MINOR] .claude/rules/stack/backend.md:74 — `fleet healthcheck` necesita un cliente HTTP que no está en las dependencias de producción → software-architect
- [MINOR] docs/DECISIONS.md:215 — referencias de línea a TASK-008 obsoletas → software-architect
Pendientes:
- Corregir los 2 MAJOR y volver a revisar
- Commit chore(pm) de docs/DECISIONS.md (ADR-002) y docs/PROJECT.md en el checkout principal
- Informes de security-engineer y software-architect; aprobación del usuario para ADR-002 y la integración (R3)
- Tareas para docs/database/ (database-engineer) y docs/ROADMAP.md (project-manager)
- Escalado a technical-lead: orden TASK-009/TASK-010 y forma de ejecutar como evidencia las suites de shell de TASK-008 con los comandos nuevos

