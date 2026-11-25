# Project State

> Generado por `scripts/state.sh render`. No editar a mano: cualquier cambio se sobrescribe.

## Current Status
IN_PROGRESS

## Current Milestone
MILESTONE-01

## Active Task
TASK-001 (IN_REVIEW)
TASK-004 (IN_PROGRESS)

## Last Completed Task
TASK-002

## Current Objective
Dejar aprobables el stack del proyecto (ADR-001 en PROPOSED), las reglas de stack, los comandos y rutas de factory.config.json y docs/ARCHITECTURE.md, incluidos el diagrama de arquitectura, la estructura de carpetas, la estrategia de alertas automáticas y los riesgos técnicos y operativos (entregables 7 a 10 de la Fase 1).

## Completed
- [x] Fase 1: análisis de requerimientos, reglas de negocio, casos de uso y criterios de aceptación (TASK-002)
- [x] Guardar la especificación original del usuario en docs (TASK-003)
- [x] Fase 1: plan de implementación por fases y hitos del roadmap (TASK-005)

## In Progress
- [ ] Definir stack y reglas del proyecto (TASK-001 · IN_REVIEW)
- [ ] Fase 1: modelo entidad-relación y propuesta de tablas PostgreSQL (TASK-004 · IN_PROGRESS)

## Blocked
- None

## Known Risks
- TASK-004: Se diseña en paralelo al análisis de requerimientos; habrá que reconciliarlo con las respuestas del usuario
- ISSUE-008 [MAJOR] [OPEN] TASK-004: los CHECK de motivo no vacío (bloque [V] de README.md:100, vehicles_odometer_reading_correction_chk, vehicles_vehicle_hold_release_chk, drivers_license_points_record_source_chk) aceptan NULL porque un CHECK que da NULL se cumple (TASK-004)
- ISSUE-009 [MAJOR] [OPEN] TASK-004: FK de módulos inferiores hacia superiores contra el grafo acíclico de ARCHITECTURE (arco de adjuntos y de alertas hacia dominios, vehicle_status_change y vehicle_hold hacia assignments/maintenance/inspections/incidents, tire_layout_id hacia tires, license_category_rule hacia vehicles); el vínculo debe vivir en el módulo del dominio (TASK-004)
- ISSUE-013 [MAJOR] [OPEN] TASK-001: ARCHITECTURE.md:111-123 cita nombres de tablas de TASK-004 que no coinciden con su rama (assignments_license_category_rule frente a drivers_license_category_rule; alerts_alert_rule* frente a notifications_alert_rule*) y enlaza a docs/database aún no integrado; alinear e integrar TASK-004 antes que TASK-001 (TASK-001)

## Last Validation
_TASK-001_
- Implementation: PASS
- Documentation: PASS
- Review code-reviewer: PENDING
- Review documentation-engineer: APROBADO
- Review security-engineer: PENDING
_TASK-004_
- Implementation: PENDING
- Documentation: PASS
- Review code-reviewer: STALE
- Review documentation-engineer: APROBADO
- Review software-architect: STALE

## Next Actions
1. Abrir la sesión dentro de la carpeta del proyecto con `claude --continue`, que conserva la conversación con la especificación del usuario (si se abre una sesión nueva, pedirle que vuelva a pegarla), y confirmar que el modelo de la sesión es Fable 5.2. TASK-ID: ninguno.
2. Lanzar a `requirements-analyst` para rellenar `docs/PROJECT.md` con el contenido ya redactado; el usuario lo aprueba en el diálogo de permisos. TASK-ID: ninguno.
3. Pedir al usuario la respuesta sobre si los camiones circulan por vías públicas o solo dentro de la planta, y preguntarle si quiere el commit de los cambios de modelo de `.claude/agents/`. TASK-ID: ninguno.
4. Ejecutar `/stack-setup`: `software-architect` genera las reglas de stack y propone `ADR-001`; el usuario lo aprueba con `approve.sh`. TASK-ID: ninguno.
5. Crear la primera tarea (Fase 1, análisis, sin código) con `state.sh new`, guardar en su worktree `docs/SPEC_ORIGINAL.md` y producir los 12 entregables con requirements-analyst, software-architect y database-engineer: análisis de requerimientos, requerimientos funcionales y no funcionales, reglas de negocio, casos de uso por rol, modelo entidad-relación, tablas y campos de PostgreSQL, diagrama de arquitectura, estructura de carpetas, estrategia de alertas, riesgos, plan por fases y criterios de aceptación por módulo, más la lista de requerimientos faltantes y preguntas al usuario. TASK-ID: el que asigne `state.sh new` (todavía no existe).
6. No iniciar ninguna tarea de código hasta que `ADR-001` esté aceptado y la Fase 1 esté verificada.

## Last Updated
2026-11-25
