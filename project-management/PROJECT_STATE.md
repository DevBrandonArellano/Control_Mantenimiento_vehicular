# Project State

> Generado por `scripts/state.sh render`. No editar a mano: cualquier cambio se sobrescribe.

## Current Status
IN_PROGRESS

## Current Milestone
MILESTONE-02

## Active Task
TASK-008 (IN_PROGRESS)
TASK-013 (IN_REVIEW)

## Last Completed Task
TASK-006

## Current Objective
Crear en `src/database/initdb/` los scripts que preparan PostgreSQL con los roles y extensiones que exige `.claude/rules/stack/database.md` §1 (`fleet_owner`, `fleet_app`, `fleet_odometer_writer`, rol de pruebas, `ALTER SCHEMA public OWNER TO fleet_owner` y privilegios por defecto, también en `template1`), sin credenciales en el repositorio.

## Completed
- None

## In Progress
- [ ] Fase 2: roles y extensiones de PostgreSQL (initdb) (TASK-008 · IN_PROGRESS)
- [ ] Cambiar el backend a Rust: ADR-002, reglas de stack y arquitectura (TASK-013 · IN_REVIEW)

## Blocked
- None

## Known Risks
- TASK-008: Define roles de mínimo privilegio y credenciales
- ISSUE-037 [MAJOR] [OPEN] Seguimiento de TASK-004 (docs/database/tables/07-assignments.md:112-141): la regla de licencia usa el PBV, pero el Reglamento art. 132 separa C y E por capacidad de carga (hasta 3,5 t / desde 3,6 t, con hueco entre ambas); decidir con el usuario (P7) y corregir en una tarea nueva de database-engineer; load_capacity_kg pasaría a obligatorio en unidades motorizadas. Fuente: informe de TASK-007
- ISSUE-038 [MAJOR] [OPEN] Seguimiento de TASK-004 (docs/database/tables/10-documents.md:39 y docs/PROJECT.md:24): falta el Certificado de Operación Regular (COR, 2 años, obligatorio para unidades y remolcadas de 3,5 t o más de PBV, AM 028-2022 art. 11); el certificado precargado es el especial de un solo viaje; añadir al catálogo en una tarea nueva con aprobación del usuario. Fuente: informe de TASK-007
- ISSUE-054 [MAJOR] [OPEN] Seguimiento de TASK-013 (ADR-002, backend en Rust): docs/database/README.md:17-99,153-252 y docs/database/tables/01-users.md:6-69 dependen de django.contrib.auth (auth_group, auth_permission, django_session), FK diferibles, cascada emulada por Django y BigAutoField/TextChoices; rehacer con rol como columna con CHECK, users_session, users_login_throttle, core_job y core_periodic_task antes de la Fase 3 → database-engineer en una tarea nueva
- ISSUE-058 [MAJOR] [OPEN] Seguimiento de TASK-013 (amplía ISSUE-055): docs/ROADMAP.md:27 Fase 2 cita 'ADR-001 (stack y versiones; Celery/Redis u otra opción para tareas programadas)'; pasar a ADR-002 y cola en PostgreSQL → project-manager tras aprobar ADR-002
- ISSUE-059 [MAJOR] [OPEN] Seguimiento de TASK-013 (amplía ISSUE-054): docs/database/README.md:17,19,45,67-81,93,97, tables/01,03,04,05,06,08,10,12, integrity.md, er-model.md y open-questions.md dependen de Django (columna 'App Django', migraciones de Django, BigAutoField, TextChoices/IntegerChoices, USE_TZ/TIME_ZONE, db_default, auth_*, FK diferibles 'como las crea Django'); faltan core_job, core_periodic_task, users_session y users_login_throttle → database-engineer en una tarea nueva antes de la Fase 3
- ISSUE-073 [MAJOR] [OPEN] src/database/README.md:17: la fila apunta a tests/test_review_regressions.sh y da el comando bash src/database/tests/test_review_regressions.sh, que no existe desde 799a76a (la prueba está en tests/database/initdb/ y se ejecuta con tests/database/run.sh); documentation-policy exige ejemplos que funcionen → database-engineer (TASK-008)

## Last Validation
_TASK-008_
- Implementation: PENDING
- Build: EXEMPT
- Unit tests: EXEMPT
- Integration tests: EXEMPT
- Security scan: EXEMPT
- Documentation: PASS
- Review code-reviewer: CAMBIOS
- Review test-analyst: APROBADO
- Review qa-automation: APROBADO
- Review integration-engineer: APROBADO
- Review documentation-engineer: APROBADO
- Review security-engineer: APROBADO
- Review software-architect: APROBADO
_TASK-013_
- Implementation: PASS
- Documentation: PASS
- Review code-reviewer: APROBADO
- Review documentation-engineer: APROBADO
- Review security-engineer: APROBADO

## Next Actions
1. Abrir la sesión dentro de la carpeta del proyecto con `claude --continue`, que conserva la conversación con la especificación del usuario (si se abre una sesión nueva, pedirle que vuelva a pegarla), y confirmar que el modelo de la sesión es Fable 5.2. TASK-ID: ninguno.
2. Lanzar a `requirements-analyst` para rellenar `docs/PROJECT.md` con el contenido ya redactado; el usuario lo aprueba en el diálogo de permisos. TASK-ID: ninguno.
3. Pedir al usuario la respuesta sobre si los camiones circulan por vías públicas o solo dentro de la planta, y preguntarle si quiere el commit de los cambios de modelo de `.claude/agents/`. TASK-ID: ninguno.
4. Ejecutar `/stack-setup`: `software-architect` genera las reglas de stack y propone `ADR-001`; el usuario lo aprueba con `approve.sh`. TASK-ID: ninguno.
5. Crear la primera tarea (Fase 1, análisis, sin código) con `state.sh new`, guardar en su worktree `docs/SPEC_ORIGINAL.md` y producir los 12 entregables con requirements-analyst, software-architect y database-engineer: análisis de requerimientos, requerimientos funcionales y no funcionales, reglas de negocio, casos de uso por rol, modelo entidad-relación, tablas y campos de PostgreSQL, diagrama de arquitectura, estructura de carpetas, estrategia de alertas, riesgos, plan por fases y criterios de aceptación por módulo, más la lista de requerimientos faltantes y preguntas al usuario. TASK-ID: el que asigne `state.sh new` (todavía no existe).
6. No iniciar ninguna tarea de código hasta que `ADR-001` esté aceptado y la Fase 1 esté verificada.

## Last Updated
2026-11-30
