# Known Issues

> **Quién escribe qué**: solo `technical-lead`, siempre con `scripts/state.sh issue` (abrir) y `scripts/state.sh issue-close` (cerrar), para que los IDs y el formato sean consistentes.
> Los revisores no escriben aquí: sus hallazgos llegan en su informe y technical-lead los registra.
>
> **Formato** (lo leen los scripts; no lo cambies):
> `## ISSUE-NNN [BLOCKER|MAJOR|MINOR] [OPEN|CLOSED] Título (TASK-NNN)`
> Un issue `BLOCKER` o `MAJOR` abierto con `(TASK-NNN)` impide que esa tarea pase a `VERIFIED`.

## ISSUE-001 [MAJOR] [CLOSED] ROADMAP: C2 incoherente; la evaluación programada del núcleo de alertas está en MILESTONE-04 pero el servicio de tareas programadas (INFRA, R3, depende de ADR-001) sigue en MILESTONE-07 y el 04 figura como R2 (TASK-005)
- Detectado: 2026-11-16
- Origen: TASK-005
- Resolución: 91937a6: servicio de tareas programadas movido a MILESTONE-04 (R3, depende de ADR-001); confirmado por requirements-analyst en la 2.ª revisión (2026-11-16)

## ISSUE-002 [MAJOR] [CLOSED] ROADMAP: tras C2 no se delimita qué tipos de alerta de la sección 9 se generan en cada hito (licencias e inspecciones en 05, llantas 75/90/100 % en 04); el hito 05 no aparece como afectado por C2 (TASK-005)
- Detectado: 2026-11-16
- Origen: TASK-005
- Resolución: 91937a6: tabla de tipos de alerta por hito, marcada como lectura derivada de C2 pendiente de confirmación del usuario; confirmado en la 2.ª revisión (2026-11-16)

## ISSUE-003 [MAJOR] [CLOSED] ROADMAP: MILESTONE-05 no depende de MILESTONE-04 verificado (contradice 17.9 y la cadena estricta) y añade 'vincular defectos con mantenimiento', que no está en la especificación (TASK-005)
- Detectado: 2026-11-16
- Origen: TASK-005
- Resolución: 91937a6: MILESTONE-05 depende de MILESTONE-04 verificado; vinculación defectos-mantenimiento retirada a pregunta; confirmado en la 2.ª revisión (2026-11-16)

## ISSUE-004 [MAJOR] [CLOSED] La documentación legal del vehículo (DU-1: matrícula, revisión técnica, SOAT) no tiene fase asignada en ROADMAP.md (C20); requiere decisión del usuario (P34) y CHANGE:roadmap-*
- Detectado: 2026-11-16
- Origen: general
- Resolución: Decisión del usuario 2026-11-24 (CHANGE:p34-p18-docs-legales-offline): documentación legal en MILESTONE-05 junto a licencias; vencido solo alerta, no bloquea. ROADMAP.md y PROJECT.md actualizados (2026-11-24)

## ISSUE-005 [MAJOR] [OPEN] TASK-002: la conectividad y el modo sin conexión (P18) figuran como FASE 5 pero condicionan la arquitectura (TASK-001) y ROADMAP exige decidirlos en la Fase 1; RNF-12, AC-INS-09 y UC-CON-02 A2 fijan el borrador local sin marca SUPUESTO (TASK-002)
- Detectado: 2026-11-16
- Origen: TASK-002
- Resolución: _(pendiente)_

## ISSUE-006 [MAJOR] [OPEN] TASK-002: incorporar CHANGE:flota-quito-remolques y p34-p18 (flota mixta y remolques, catálogos de licencias y documentos, SPPAT, Quito, sin móvil ni offline) en requerimientos, casos de uso y criterios (TASK-002)
- Detectado: 2026-11-24
- Origen: TASK-002
- Resolución: _(pendiente)_

## ISSUE-007 [MAJOR] [OPEN] TASK-004: modelar tipos de unidad, peso/configuración MTOP, enganche tractocamión-remolque con kilometraje derivado, catálogos de categorías de licencia y documentos (nivel empresa y unidad), puntos de licencia (CHANGE:flota-quito-remolques) (TASK-004)
- Detectado: 2026-11-24
- Origen: TASK-004
- Resolución: _(pendiente)_
