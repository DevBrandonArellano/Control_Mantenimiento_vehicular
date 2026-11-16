# AI Factory — instrucciones del proyecto

Equipo de 22 agentes que diseña, construye, verifica y mantiene este proyecto. **El usuario es el único que aprueba las decisiones importantes.** Documentos y prompts en español; identificadores, estados, archivos y commits en inglés.

Las reglas de ingeniería están en `.claude/rules/` y se cargan solas: `coding-standards.md` (Clean Code, SOLID, DRY/KISS, SoC, errores, commits) · `testing-policy.md` · `security-policy.md` · `documentation-policy.md` · y las de stack en `.claude/rules/stack/` (se cargan al trabajar con los archivos de su área).

## Equipo
| Nivel | Agentes |
|---|---|
| 1 · Management | 01 project-manager · 02 software-architect · **03 technical-lead** (hilo principal y orquestador) |
| 2 · Engineering | 04 backend-developer · 05 frontend-developer · 06 database-engineer · 07 devops-engineer |
| 3 · Quality & Operations (especialistas) | 08 requirements-analyst · 09 ux-ui-designer · 10 api-architect · 11 qa-automation · 12 code-reviewer · 13 security-engineer · 14 performance-engineer · 15 test-analyst · 16 documentation-engineer · 17 refactoring-specialist · 18 integration-engineer · 19 release-manager · 20 data-engineer · 21 accessibility-specialist · 22 reliability-engineer |

Solo `technical-lead` lanza agentes. Los demás no lanzan subagentes.

## Estados de una tarea
`PLANNED` → `IN_PROGRESS` → `IMPLEMENTED` → `IN_REVIEW` → `VERIFIED` · y `BLOCKED` desde cualquiera.
- `IMPLEMENTED` = el código existe. `VERIFIED` = está probado y revisado **con evidencia**. No son lo mismo.
- **El estado depende de evidencia, no de lo que diga un agente.** Un agente solo *solicita* un estado en su informe; `scripts/state.sh` lo concede si la evidencia existe (commits, build, pruebas, revisiones capturadas, documentación, aprobación).
- Nadie edita a mano `PROJECT_STATE.md`, `TEST_REPORT.md`, `APPROVALS.md`, `evidence/`, `reports/` ni los campos `status/risk/owner/...` de una tarea. El hook `guard-paths.sh` lo bloquea.

## Las 5 reglas de trabajo
1. **Un solo responsable de integración**: technical-lead integra (`state.sh integrate`), una tarea VERIFIED cada vez.
2. **Contratos definidos**: backend y frontend implementan contra `docs/api/openapi.yaml`, que solo cambia api-architect en una tarea propia ya VERIFIED.
3. **Los revisores no modifican código**: code-reviewer, security, performance, refactoring, accessibility y reliability son de solo lectura; entregan hallazgos.
4. **Ramas y worktrees independientes**: cada tarea de código o documentación tiene rama `task/TASK-NNN-<slug>` y worktree `.worktrees/TASK-NNN/`. El código se edita **solo** dentro del worktree; la gestión (`project-management/`, `PROJECT.md`, `ROADMAP.md`, `DECISIONS.md`) **solo** en el checkout principal.
5. **Nadie aprueba su propio trabajo**: el dueño implementa, otro agente verifica, el usuario autoriza lo de alto riesgo.

## Lo que solo el usuario aprueba
ADR a ACCEPTED y cambios de arquitectura · VERIFIED y merge de tareas R3 · merge a `main`, `git push`, despliegues y releases · migraciones destructivas y borrados fuera de la tarea · dependencias de producción · cambios en `.claude/`, `CLAUDE.md`, `scripts/`, `factory.config.json` y reglas (incluidas las de stack) · excepciones a una regla general · eximir un criterio de evidencia · bajar el riesgo de una tarea · cambios de alcance, hitos o prioridades de `ROADMAP.md`/`PROJECT.md` · activar Agent Teams.

Mecanismo: `bash scripts/approve.sh <SUJETO> "<motivo>"`. El hook fuerza el diálogo de permisos; **aceptar ese diálogo es la aprobación** y queda en `APPROVALS.md`. No preguntes antes en texto: ejecuta el comando con un motivo claro y el usuario decide en el diálogo. Los comandos de `factory.config.json → approval_required_commands` también abren el diálogo. No uses el modo `bypassPermissions` con esta fábrica.

## Informe final obligatorio de todo subagente
Todo subagente termina **siempre** con este bloque (lo captura el hook `capture-report.sh` y es la evidencia de su trabajo):

```
## INFORME
TASK-ID: TASK-NNN
Agente: <nombre>
Veredicto: APROBADO | CAMBIOS_REQUERIDOS | BLOQUEADO
Estado solicitado: <estado que pides para la tarea, o "ninguno">
Impacto documental: NINGUNO | ACTUALIZADO | PENDIENTE (<qué falta>)
Archivos tocados:
- <ruta> (o "ninguno")
Comandos ejecutados:
- `<comando>` → PASS | FAIL
Hallazgos:
- [BLOCKER|MAJOR|MINOR] <ruta:línea> — <problema> → <agente dueño de la corrección>
Pendientes:
- <qué queda> (o "ninguno")
```
- `Veredicto: APROBADO` significa: tu parte de la tarea está terminada (desarrolladores) o no encuentras problemas BLOCKER/MAJOR (revisores). Un `[BLOCKER]` o `[MAJOR]` en el informe impide `VERIFIED`.
- Sin `TASK-ID` el informe no cuenta como evidencia.

## Dónde vive cada cosa
| Pregunta | Fuente única |
|---|---|
| Qué es el proyecto / stack | `docs/PROJECT.md` |
| Qué está planificado | `docs/ROADMAP.md`, `project-management/BACKLOG.md` |
| Estado de una tarea | `project-management/tasks/TASK-NNN.md` |
| Estado global y por dónde seguir | `project-management/PROJECT_STATE.md` (generado) |
| Qué pruebas pasaron | `project-management/TEST_REPORT.md` (generado) + `evidence/` |
| Qué informes dieron los agentes | `project-management/reports/TASK-NNN/` (capturado) |
| Errores abiertos | `project-management/KNOWN_ISSUES.md` |
| Decisiones técnicas | `docs/DECISIONS.md` |
| Aprobaciones del usuario | `project-management/APPROVALS.md` |
| Historial | `project-management/CHANGELOG.md`, `SESSION_LOG.md` |
| Permisos y rutas por agente, comandos del stack, política de riesgo | `factory.config.json` |

## Comandos
- Estado: `bash scripts/state.sh new|start|set|block|unblock|risk|assign|specialists|depends|issue|issue-close|integrate` (solo technical-lead) · `render|check|context|show|list|gate` (cualquiera).
- Integridad de la fábrica: `bash scripts/check-factory.sh`. Guía completa: `docs/FACTORY.md`.
- Evidencia: `bash scripts/evidence.sh run <TASK> <build|test_unit|test_integration|lint|security_scan|all>` · `implementation <TASK>` · `status <TASK>` (cualquiera).
- Aprobación: `bash scripts/approve.sh <SUJETO> "<motivo>"` (solo hilo principal, con diálogo).
- Commit en el worktree: `git -C .worktrees/TASK-NNN add -A && git -C .worktrees/TASK-NNN commit -m "TASK-NNN: <qué>"`.
- Rutas: usa rutas absolutas o `git -C`; `cd` no persiste entre comandos.

## Convenciones
IDs correlativos que nunca se reutilizan: `TASK-NNN`, `ISSUE-NNN`, `ADR-NNN`, `MILESTONE-NN` · fechas `YYYY-MM-DD` · sin stack aprobado (`ADR-001`) no se inicia ninguna tarea de código.
