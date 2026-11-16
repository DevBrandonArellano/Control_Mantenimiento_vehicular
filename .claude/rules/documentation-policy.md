# Documentation Policy — Documentación técnica

> Aplica a todos los agentes. Cada documento tiene un solo dueño; nadie duplica información que ya vive en otro sitio: se enlaza.

## Qué se actualiza con cada tipo de cambio
| Cambio | Documento | Quién |
|---|---|---|
| Visión, alcance, stack | `docs/PROJECT.md` | Usuario (requirements-analyst propone con aprobación) |
| Fases e hitos | `docs/ROADMAP.md` | project-manager (cambios de alcance: aprobación) |
| Arquitectura, módulos, patrones, diagramas | `docs/ARCHITECTURE.md` | software-architect |
| Decisión técnica relevante | `docs/DECISIONS.md` (ADR) | software-architect propone; usuario aprueba |
| Contrato de API | `docs/api/openapi.yaml` + `docs/API.md` | api-architect |
| Esquema y migraciones de BD | `docs/database/` | database-engineer |
| Flujos y sistema visual | `docs/ux/` | ux-ui-designer |
| Reglas por tecnología | `.claude/rules/stack/` | software-architect (aprobación) |
| Guías de uso, instalación, operación, resto de `docs/` | `README.md` y `docs/` | documentation-engineer |
| Historial de cambios | `project-management/CHANGELOG.md` | state.sh integrate + release-manager |

## Reglas
- La documentación de un cambio de código va **en la misma rama** que el código (dentro del worktree de la tarea).
- Los documentos de gestión (`project-management/`, `PROJECT.md`, `ROADMAP.md`, `DECISIONS.md`) se editan solo en el checkout principal.
- En cada tarea R2/R3, `documentation-engineer` actualiza la documentación o declara en su informe `Impacto documental: NINGUNO` con la justificación.
- En R1, basta con que `code-reviewer` declare `Impacto documental: NINGUNO` si no hubo cambios en `docs/` ni en `README.md`.
- Ejemplos de código en la documentación: mínimos y que funcionen con la versión actual.
- Fechas `YYYY-MM-DD`. Idioma de la documentación: español. Identificadores, rutas y código: inglés.
- Diagramas en Mermaid dentro del Markdown (versionables y revisables en diff).
