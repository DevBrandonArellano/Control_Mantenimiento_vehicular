# Backlog

> **Quién escribe qué**
> - **Prioridad**: la mantiene `project-manager`. Una línea `- TASK-NNN` por tarea; la primera es la más prioritaria. `state.sh new` añade las tareas nuevas al final.
> - **Tablero**: lo genera `scripts/state.sh render`. No lo edites; se sobrescribe.
> - El detalle de cada tarea vive en `project-management/tasks/TASK-NNN.md` (fuente única).

## Prioridad
<!-- PRIORITY:START -->
- TASK-001
- TASK-002
- TASK-003
- TASK-004
- TASK-005
- TASK-006
- TASK-007
- TASK-008
- TASK-009
- TASK-010
- TASK-011
- TASK-012
- TASK-013
- TASK-014
<!-- PRIORITY:END -->

## Tablero
<!-- GENERATED:START -->
| Prioridad | Tarea | Título | Tipo | Estado | Riesgo | Dueño | Hito | Depende de |
|---|---|---|---|---|---|---|---|---|
| 1 | TASK-001 | Definir stack y reglas del proyecto | docs | VERIFIED ✓ integrada | R3 | software-architect | MILESTONE-01 |  |
| 2 | TASK-002 | Fase 1: análisis de requerimientos, reglas de negocio, casos de uso y criterios de aceptación | analysis | VERIFIED | R2 | requirements-analyst | MILESTONE-01 |  |
| 3 | TASK-003 | Guardar la especificación original del usuario en docs | docs | VERIFIED ✓ integrada | R1 | documentation-engineer | MILESTONE-01 |  |
| 4 | TASK-004 | Fase 1: modelo entidad-relación y propuesta de tablas PostgreSQL | docs | VERIFIED ✓ integrada | R2 | database-engineer | MILESTONE-01 |  |
| 5 | TASK-005 | Fase 1: plan de implementación por fases y hitos del roadmap | analysis | VERIFIED | R1 | project-manager | MILESTONE-01 |  |
| 6 | TASK-006 | Registrar respuestas del usuario a las preguntas de la Fase 1 (lote 1) | analysis | VERIFIED | R2 | requirements-analyst | MILESTONE-01 |  |
| 7 | TASK-007 | Verificar la normativa ecuatoriana de licencias, pesos y documentación de vehículos (P7 y P62) | analysis | VERIFIED | R2 | software-architect | MILESTONE-01 |  |
| 8 | TASK-008 | Fase 2: roles y extensiones de PostgreSQL (initdb) | code | IMPLEMENTED | R3 | database-engineer | MILESTONE-02 |  |
| 9 | TASK-009 | Fase 2: infraestructura base con Docker Compose, Dockerfiles, nginx y ensure-env | code | PLANNED | R3 | devops-engineer | MILESTONE-02 | TASK-008 |
| 10 | TASK-010 | Fase 2: esqueleto de Django, DRF y Celery con conexión a PostgreSQL | code | PLANNED | R3 | backend-developer | MILESTONE-02 | TASK-009 |
| 11 | TASK-011 | Fase 2: esqueleto de React, TypeScript, Vite y Tailwind | code | PLANNED | R2 | frontend-developer | MILESTONE-02 | TASK-009 |
| 12 | TASK-012 | Fase 2: prueba de humo de la comunicación entre servicios | code | PLANNED | R2 | qa-automation | MILESTONE-02 | TASK-010,TASK-011 |
| 13 | TASK-013 | Cambiar el backend a Rust: ADR-002, reglas de stack y arquitectura | docs | IN_REVIEW | R3 | software-architect |  |  |
| 14 | TASK-014 | Rehacer la documentación de base de datos sin Django para el backend en Rust | docs | PLANNED | R3 | database-engineer | MILESTONE-02 | TASK-013 |

_Actualizado: 2026-11-30 16:52_
<!-- GENERATED:END -->
