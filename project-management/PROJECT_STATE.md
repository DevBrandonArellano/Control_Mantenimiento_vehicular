# Project State

> Generado por `scripts/state.sh render`. No editar a mano: cualquier cambio se sobrescribe.

## Current Status
IN_PROGRESS

## Current Milestone
MILESTONE-01

## Active Task
TASK-006 (IN_PROGRESS)
TASK-007 (IN_PROGRESS)

## Last Completed Task
TASK-004

## Current Objective
Registrar como decisiones del usuario (DU-11 en adelante) las respuestas del 2026-11-25 a C4, P2, P24, P25, P28, P5, P4, P46 y P26, marcar esas preguntas RESPONDIDAS en `TASK-002.md` §7 y proponer el ajuste de `docs/PROJECT.md` (alcance de la flota, roles, acceso), sin tocar `ROADMAP.md`.

## Completed
- [x] Definir stack y reglas del proyecto (TASK-001)
- [x] Fase 1: análisis de requerimientos, reglas de negocio, casos de uso y criterios de aceptación (TASK-002)
- [x] Guardar la especificación original del usuario en docs (TASK-003)
- [x] Fase 1: modelo entidad-relación y propuesta de tablas PostgreSQL (TASK-004)
- [x] Fase 1: plan de implementación por fases y hitos del roadmap (TASK-005)

## In Progress
- [ ] Registrar respuestas del usuario a las preguntas de la Fase 1 (lote 1) (TASK-006 · IN_PROGRESS)
- [ ] Verificar la normativa ecuatoriana de licencias, pesos y documentación de vehículos (P7 y P62) (TASK-007 · IN_PROGRESS)

## Blocked
- None

## Known Risks
- ISSUE-037 [MAJOR] [OPEN] Seguimiento de TASK-004 (docs/database/tables/07-assignments.md:112-141): la regla de licencia usa el PBV, pero el Reglamento art. 132 separa C y E por capacidad de carga (hasta 3,5 t / desde 3,6 t, con hueco entre ambas); decidir con el usuario (P7) y corregir en una tarea nueva de database-engineer; load_capacity_kg pasaría a obligatorio en unidades motorizadas. Fuente: informe de TASK-007
- ISSUE-038 [MAJOR] [OPEN] Seguimiento de TASK-004 (docs/database/tables/10-documents.md:39 y docs/PROJECT.md:24): falta el Certificado de Operación Regular (COR, 2 años, obligatorio para unidades y remolcadas de 3,5 t o más de PBV, AM 028-2022 art. 11); el certificado precargado es el especial de un solo viaje; añadir al catálogo en una tarea nueva con aprobación del usuario. Fuente: informe de TASK-007

## Last Validation
_TASK-006_
_TASK-007_

## Next Actions
1. Abrir la sesión dentro de la carpeta del proyecto con `claude --continue`, que conserva la conversación con la especificación del usuario (si se abre una sesión nueva, pedirle que vuelva a pegarla), y confirmar que el modelo de la sesión es Fable 5.2. TASK-ID: ninguno.
2. Lanzar a `requirements-analyst` para rellenar `docs/PROJECT.md` con el contenido ya redactado; el usuario lo aprueba en el diálogo de permisos. TASK-ID: ninguno.
3. Pedir al usuario la respuesta sobre si los camiones circulan por vías públicas o solo dentro de la planta, y preguntarle si quiere el commit de los cambios de modelo de `.claude/agents/`. TASK-ID: ninguno.
4. Ejecutar `/stack-setup`: `software-architect` genera las reglas de stack y propone `ADR-001`; el usuario lo aprueba con `approve.sh`. TASK-ID: ninguno.
5. Crear la primera tarea (Fase 1, análisis, sin código) con `state.sh new`, guardar en su worktree `docs/SPEC_ORIGINAL.md` y producir los 12 entregables con requirements-analyst, software-architect y database-engineer: análisis de requerimientos, requerimientos funcionales y no funcionales, reglas de negocio, casos de uso por rol, modelo entidad-relación, tablas y campos de PostgreSQL, diagrama de arquitectura, estructura de carpetas, estrategia de alertas, riesgos, plan por fases y criterios de aceptación por módulo, más la lista de requerimientos faltantes y preguntas al usuario. TASK-ID: el que asigne `state.sh new` (todavía no existe).
6. No iniciar ninguna tarea de código hasta que `ADR-001` esté aceptado y la Fase 1 esté verificada.

## Last Updated
2026-11-25
