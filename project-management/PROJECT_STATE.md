# Project State

> Generado por `scripts/state.sh render`. No editar a mano: cualquier cambio se sobrescribe.

## Current Status
IN_PROGRESS

## Current Milestone
MILESTONE-01

## Active Task
TASK-004 (IN_PROGRESS)

## Last Completed Task
TASK-001

## Current Objective
Entregar en docs/database/ el modelo entidad-relación (Mermaid) y la propuesta de tablas, campos, relaciones, índices y restricciones de PostgreSQL (entregables 5 y 6 de la Fase 1), sin migraciones ni código.

## Completed
- [x] Definir stack y reglas del proyecto (TASK-001)
- [x] Fase 1: análisis de requerimientos, reglas de negocio, casos de uso y criterios de aceptación (TASK-002)
- [x] Guardar la especificación original del usuario en docs (TASK-003)
- [x] Fase 1: plan de implementación por fases y hitos del roadmap (TASK-005)

## In Progress
- [ ] Fase 1: modelo entidad-relación y propuesta de tablas PostgreSQL (TASK-004 · IN_PROGRESS)

## Blocked
- None

## Known Risks
- TASK-004: Se diseña en paralelo al análisis de requerimientos; habrá que reconciliarlo con las respuestas del usuario
- ISSUE-033 [MAJOR] [OPEN] integrity.md:95,202,263 y tables/12-coupling.md:118: anular la última lectura de un cabezal con enganche abierto puede dejar negativo el tramo del remolque (solo se protege la corrección a la baja) y anular una lectura referenciada por coupling_reading_id/uncoupling_reading_id no tiene regla; añadir regla de servicio de anulación con la unidad bloqueada (rechazar o exigir corregir el enganche antes), extender fila de §9, §13 y 12-coupling.md a 'corrección o anulación' y pedir prueba de servicio a backend-developer (TASK-004)

## Last Validation
_TASK-004_
- Implementation: PASS
- Documentation: PASS
- Review code-reviewer: APROBADO
- Review documentation-engineer: APROBADO
- Review software-architect: CAMBIOS

## Next Actions
1. Abrir la sesión dentro de la carpeta del proyecto con `claude --continue`, que conserva la conversación con la especificación del usuario (si se abre una sesión nueva, pedirle que vuelva a pegarla), y confirmar que el modelo de la sesión es Fable 5.2. TASK-ID: ninguno.
2. Lanzar a `requirements-analyst` para rellenar `docs/PROJECT.md` con el contenido ya redactado; el usuario lo aprueba en el diálogo de permisos. TASK-ID: ninguno.
3. Pedir al usuario la respuesta sobre si los camiones circulan por vías públicas o solo dentro de la planta, y preguntarle si quiere el commit de los cambios de modelo de `.claude/agents/`. TASK-ID: ninguno.
4. Ejecutar `/stack-setup`: `software-architect` genera las reglas de stack y propone `ADR-001`; el usuario lo aprueba con `approve.sh`. TASK-ID: ninguno.
5. Crear la primera tarea (Fase 1, análisis, sin código) con `state.sh new`, guardar en su worktree `docs/SPEC_ORIGINAL.md` y producir los 12 entregables con requirements-analyst, software-architect y database-engineer: análisis de requerimientos, requerimientos funcionales y no funcionales, reglas de negocio, casos de uso por rol, modelo entidad-relación, tablas y campos de PostgreSQL, diagrama de arquitectura, estructura de carpetas, estrategia de alertas, riesgos, plan por fases y criterios de aceptación por módulo, más la lista de requerimientos faltantes y preguntas al usuario. TASK-ID: el que asigne `state.sh new` (todavía no existe).
6. No iniciar ninguna tarea de código hasta que `ADR-001` esté aceptado y la Fase 1 esté verificada.

## Last Updated
2026-11-25
