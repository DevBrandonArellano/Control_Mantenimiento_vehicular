# AI Factory — guía de uso

Un equipo de 22 agentes de Claude Code que diseña, construye, verifica y mantiene un proyecto. Tú controlas y apruebas las decisiones importantes; el equipo lleva el flujo.

## 1. Cómo se usa

| Quiero… | Qué hago |
|---|---|
| Empezar a trabajar | Abrir Claude Code en la carpeta. La sesión arranca como `technical-lead` y presenta el **informe de continuidad** (`/session-start`). |
| Definir el stack | Rellenar `docs/PROJECT.md` → `/stack-setup`. Sin stack aprobado (`ADR-001`) no se inicia ninguna tarea de código. |
| Construir, cambiar o corregir algo | Pedirlo con mis palabras. technical-lead aplica `/feature-development`. |
| Revisar o probar una tarea | `/code-review TASK-NNN` · `/testing TASK-NNN` |
| Saber el estado real | `/session-start`, o leer `project-management/PROJECT_STATE.md` |
| Comprobar que nada está desalineado | `/project-audit` |
| Publicar una versión | `/release` |
| Terminar por hoy | `/session-close` |

Tus aprobaciones llegan como **diálogos de permisos** de Claude Code. Aceptar el diálogo es aprobar; rechazarlo es denegar. Quedan registradas en `project-management/APPROVALS.md`.

## 2. El equipo

| Nivel | Agentes |
|---|---|
| **1 · Management** — administran y coordinan | 01 project-manager · 02 software-architect · 03 technical-lead (orquestador, hilo principal) |
| **2 · Engineering** — diseñan y desarrollan | 04 backend-developer · 05 frontend-developer · 06 database-engineer · 07 devops-engineer |
| **3 · Quality & Operations** — verifican, protegen y mantienen | 08 requirements-analyst · 09 ux-ui-designer · 10 api-architect · 11 qa-automation · 12 code-reviewer · 13 security-engineer · 14 performance-engineer · 15 test-analyst · 16 documentation-engineer · 17 refactoring-specialist · 18 integration-engineer · 19 release-manager · 20 data-engineer · 21 accessibility-specialist · 22 reliability-engineer |

Cada agente está definido en `.claude/agents/<nombre>.md` (misión, responsabilidades, entregables, rutas, límites). Sus permisos están en `factory.config.json → agents`.

## 3. Estados y evidencia

`PLANNED` → `IN_PROGRESS` → `IMPLEMENTED` → `IN_REVIEW` → `VERIFIED` · `BLOCKED` desde cualquiera.

Ningún agente marca un estado. Lo **solicita**, y `scripts/state.sh` lo concede solo si la evidencia existe:

| Criterio | Evidencia | De dónde sale |
|---|---|---|
| Implementación | Commits `TASK-NNN: …` y archivos cambiados en la rama | git |
| Compilación | Resultado del build | `evidence.sh run … build` |
| Pruebas unitarias | Reporte de ejecución | `evidence.sh run … test_unit` |
| Pruebas de integración | Reporte de ejecución | `evidence.sh run … test_integration` |
| Code review | Informe del revisor, sin hallazgos BLOCKER/MAJOR | capturado por el hook `capture-report.sh` |
| Seguridad | Análisis automático + informe de security-engineer | `evidence.sh run … security_scan` + informe capturado |
| Documentación | Documentos actualizados en la rama, o dictamen "sin impacto" | git + informe capturado |

Tres garantías:
- **La evidencia se ata al commit.** Si el código cambia después, la evidencia y las revisiones caducan (`STALE`) y la tarea vuelve sola a `IMPLEMENTED`.
- **Los informes de los agentes se capturan automáticamente** en `project-management/reports/`; el orquestador no puede transcribirlos a su manera.
- **Un comando sin configurar bloquea** (`NOT_CONFIGURED`) hasta que lo configures o lo eximas. La exención (`approve.sh TASK-NNN:exempt:<criterio>`) también cubre un comando configurado que no puede ejecutarse en el equipo actual (p. ej. sin Docker); el criterio queda `EXEMPT` y la ejecución real sigue pendiente.

## 4. Riesgo y especialistas

| Nivel | Disparadores | Revisión exigida | Tu aprobación |
|---|---|---|---|
| **R1** | Un módulo, sin contrato, datos ni seguridad | code-reviewer | Solo al integrar |
| **R2** | Contrato API, 2+ módulos, dependencia nueva, migración no destructiva, pantalla nueva | R1 + test-analyst, qa-automation, integration-engineer, documentation-engineer | Solo al integrar |
| **R3** | Autenticación, pagos, datos personales, migración destructiva, infraestructura, release, arquitectura | R2 + security-engineer, software-architect | Para verificar **y** para integrar |

La política exacta está en `factory.config.json → risk_policy`. technical-lead añade otros especialistas solo cuando aplican. Bajar el nivel de una tarea requiere tu aprobación.

## 5. Las 5 reglas de trabajo
1. **Un solo responsable de integración**: technical-lead.
2. **Contratos definidos**: `docs/api/openapi.yaml` es la única definición de la API.
3. **Los revisores no modifican código**: entregan hallazgos al dueño.
4. **Ramas y worktrees independientes**: cada tarea trabaja en `.worktrees/TASK-NNN/`.
5. **Nadie aprueba su propio trabajo**.

## 6. Lo que solo tú apruebas
ADR y cambios de arquitectura · verificar e integrar tareas R3 · merge a `main`, `git push`, despliegues y releases · migraciones destructivas y borrados · dependencias de producción · cambios en `.claude/`, `CLAUDE.md`, `scripts/`, `factory.config.json` y reglas · excepciones a una regla general · eximir un criterio de evidencia · bajar el riesgo de una tarea · cambios de alcance o hitos · activar Agent Teams.

## 7. Dónde vive cada cosa

| Archivo | Función | Quién lo escribe |
|---|---|---|
| `docs/PROJECT.md` | Visión, alcance, stack | Tú |
| `docs/ROADMAP.md` | Fases e hitos | project-manager |
| `project-management/BACKLOG.md` | Prioridad + tablero | project-manager (prioridad) · `state.sh` (tablero) |
| `project-management/tasks/TASK-NNN.md` | Fuente única de cada tarea | `state.sh` (estado) · technical-lead y analistas (contenido) |
| `project-management/PROJECT_STATE.md` | Estado actual y punto de continuidad | Solo `state.sh` |
| `project-management/TEST_REPORT.md` | Últimos resultados de validación | Solo los scripts |
| `project-management/evidence/` · `reports/` | Evidencia de comandos · informes de agentes | Solo scripts y hooks |
| `project-management/KNOWN_ISSUES.md` | Errores conocidos | technical-lead, vía `state.sh issue` |
| `project-management/CHANGELOG.md` | Historial de cambios | `state.sh integrate` · release-manager |
| `project-management/SESSION_LOG.md` | Resumen de sesiones | project-manager |
| `project-management/APPROVALS.md` | Tus aprobaciones | Solo `approve.sh` |
| `docs/DECISIONS.md` | ADR | software-architect propone · tú aceptas |
| `factory.config.json` | Comandos del stack, rutas y permisos por agente, política de riesgo | Tú (cambio protegido) |

## 8. Reglas
- **Generales** (`.claude/rules/`): Clean Code, SOLID, DRY y KISS, Separation of Concerns, manejo de errores (`coding-standards.md`) · seguridad por diseño (`security-policy.md`) · testing automatizado (`testing-policy.md`) · documentación técnica (`documentation-policy.md`).
- **De stack** (`.claude/rules/stack/`): las genera software-architect con `/stack-setup` a partir del stack de `PROJECT.md`. Seis secciones por área: estándares de programación, estructura de directorios, patrones arquitectónicos, frameworks de testing, convenciones de nomenclatura y herramientas de análisis estático. Especializan las generales; no las contradicen.

## 9. Mecanismos automáticos (hooks)

| Hook | Cuándo | Qué hace |
|---|---|---|
| `session-start.sh` | Al iniciar o reanudar | Regenera el estado y entrega el contexto de continuidad |
| `guard-paths.sh` | Antes de cada edición o comando | Hace cumplir rutas por agente, archivos generados y protegidos, y abre tus diálogos de aprobación |
| `validate-changes.sh` | Tras cada edición y al terminar un turno | Avisa de ediciones fuera de una tarea activa y de cambios sin commit |
| `capture-report.sh` | Cuando un subagente termina | Guarda su informe como evidencia |
| `session-close.sh` | Al cerrar | Regenera las vistas |

## 10. Requisitos
Git · Bash 4.2+ (en Windows, Git Bash) · **Node.js o Python** en el PATH (los hooks lo usan para leer JSON; sin él bloquean por seguridad) · Claude Code 2.1.271 o superior.

## 11. Límites conocidos
- El control sobre comandos de shell es por patrones de texto: frena los atajos y errores habituales de un agente, no un intento deliberado de saltárselo. La garantía fuerte está en las herramientas de edición y en que el estado se recalcula siempre desde git y la evidencia.
- No uses el modo `bypassPermissions`: tus aprobaciones dependen del diálogo de permisos (la configuración lo desactiva).
- Agent Teams está desactivado; ver `docs/AGENT_TEAMS.md`.
- El skill `code-review` del proyecto sustituye, dentro de este proyecto, al `/code-review` integrado de Claude Code.

## 12. Comandos de referencia
```bash
bash scripts/state.sh list                  # tareas por prioridad
bash scripts/state.sh gate TASK-NNN         # qué evidencia falta
bash scripts/state.sh check                 # incoherencias entre lo declarado y lo real
bash scripts/evidence.sh status TASK-NNN    # estado de cada criterio
bash scripts/check-factory.sh               # integridad de la fábrica
bash scripts/new-project.sh <carpeta> "Nombre"   # (en la plantilla) crear un proyecto nuevo
```
