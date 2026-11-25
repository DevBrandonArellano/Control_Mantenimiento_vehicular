# Project State

> Generado por `scripts/state.sh render`. No editar a mano: cualquier cambio se sobrescribe.

## Current Status
IN_PROGRESS

## Current Milestone
MILESTONE-02

## Active Task
TASK-008 (IN_PROGRESS)

## Last Completed Task
TASK-006

## Current Objective
Crear en `src/database/initdb/` los scripts que preparan PostgreSQL con los roles y extensiones que exige `.claude/rules/stack/database.md` §1 (`fleet_owner`, `fleet_app`, `fleet_odometer_writer`, rol de pruebas, `ALTER SCHEMA public OWNER TO fleet_owner` y privilegios por defecto, también en `template1`), sin credenciales en el repositorio.

## Completed
- None

## In Progress
- [ ] Fase 2: roles y extensiones de PostgreSQL (initdb) (TASK-008 · IN_PROGRESS)

## Blocked
- None

## Known Risks
- TASK-008: Define roles de mínimo privilegio y credenciales
- ISSUE-037 [MAJOR] [OPEN] Seguimiento de TASK-004 (docs/database/tables/07-assignments.md:112-141): la regla de licencia usa el PBV, pero el Reglamento art. 132 separa C y E por capacidad de carga (hasta 3,5 t / desde 3,6 t, con hueco entre ambas); decidir con el usuario (P7) y corregir en una tarea nueva de database-engineer; load_capacity_kg pasaría a obligatorio en unidades motorizadas. Fuente: informe de TASK-007
- ISSUE-038 [MAJOR] [OPEN] Seguimiento de TASK-004 (docs/database/tables/10-documents.md:39 y docs/PROJECT.md:24): falta el Certificado de Operación Regular (COR, 2 años, obligatorio para unidades y remolcadas de 3,5 t o más de PBV, AM 028-2022 art. 11); el certificado precargado es el especial de un solo viaje; añadir al catálogo en una tarea nueva con aprobación del usuario. Fuente: informe de TASK-007

## Last Validation
_TASK-008_
- Implementation: PENDING
- Build: PENDING
- Unit tests: PENDING
- Integration tests: PENDING
- Security scan: PENDING
- Documentation: PENDING
- Review code-reviewer: PENDING
- Review test-analyst: PENDING
- Review qa-automation: PENDING
- Review integration-engineer: PENDING
- Review documentation-engineer: PENDING
- Review security-engineer: PENDING
- Review software-architect: PENDING

## Next Actions
1. Abrir la sesión dentro de la carpeta del proyecto con `claude --continue`, que conserva la conversación con la especificación del usuario (si se abre una sesión nueva, pedirle que vuelva a pegarla), y confirmar que el modelo de la sesión es Fable 5.2. TASK-ID: ninguno.
2. Lanzar a `requirements-analyst` para rellenar `docs/PROJECT.md` con el contenido ya redactado; el usuario lo aprueba en el diálogo de permisos. TASK-ID: ninguno.
3. Pedir al usuario la respuesta sobre si los camiones circulan por vías públicas o solo dentro de la planta, y preguntarle si quiere el commit de los cambios de modelo de `.claude/agents/`. TASK-ID: ninguno.
4. Ejecutar `/stack-setup`: `software-architect` genera las reglas de stack y propone `ADR-001`; el usuario lo aprueba con `approve.sh`. TASK-ID: ninguno.
5. Crear la primera tarea (Fase 1, análisis, sin código) con `state.sh new`, guardar en su worktree `docs/SPEC_ORIGINAL.md` y producir los 12 entregables con requirements-analyst, software-architect y database-engineer: análisis de requerimientos, requerimientos funcionales y no funcionales, reglas de negocio, casos de uso por rol, modelo entidad-relación, tablas y campos de PostgreSQL, diagrama de arquitectura, estructura de carpetas, estrategia de alertas, riesgos, plan por fases y criterios de aceptación por módulo, más la lista de requerimientos faltantes y preguntas al usuario. TASK-ID: el que asigne `state.sh new` (todavía no existe).
6. No iniciar ninguna tarea de código hasta que `ADR-001` esté aceptado y la Fase 1 esté verificada.

## Last Updated
2026-11-25
