---
id: TASK-004
title: Fase 1: modelo entidad-relación y propuesta de tablas PostgreSQL
kind: docs
status: VERIFIED
risk: R2
milestone: MILESTONE-01
owner: database-engineer
specialists: software-architect
depends_on: 
branch: task/TASK-004-fase-1-modelo-entidad-relaci-on-y-propue
worktree: 
integrated: 2026-11-25
verified_at: 2026-11-25 09:34:12
blocked_from:
blocked_reason:
risks: Se diseña en paralelo al análisis de requerimientos; habrá que reconciliarlo con las respuestas del usuario
created: 2026-11-16
updated: 2026-11-25
---

# TASK-004: Fase 1: modelo entidad-relación y propuesta de tablas PostgreSQL

## Objetivo
Entregar en docs/database/ el modelo entidad-relación (Mermaid) y la propuesta de tablas, campos, relaciones, índices y restricciones de PostgreSQL (entregables 5 y 6 de la Fase 1), sin migraciones ni código.

## Justificación del riesgo
R2: diseño de esquema que afecta a todos los módulos; solo documentación, sin migraciones.

## Requisitos
_(requirements-analyst o technical-lead: requisitos funcionales, reglas de negocio y ambigüedades pendientes)_

## Criterios de aceptación
_(test-analyst o technical-lead: escenarios Dado/Cuando/Entonces y casos límite)_

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
_(technical-lead: ISSUE-NNN abiertos por esta tarea)_

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
| 2026-11-16 12:13 | — → PLANNED | creada |
| 2026-11-16 12:14 | PLANNED → IN_PROGRESS | iniciada |
| 2026-11-24 22:27 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-24 22:27 | especialistas [] → especialistas [software-architect] | - |
| 2026-11-24 22:27 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-24 22:32 | IN_REVIEW → IN_PROGRESS | CAMBIOS de code-reviewer (ISSUE-008, CHECK con NULL + 6 MINOR) y software-architect (ISSUE-009, dirección de FK + 6 MINOR) |
| 2026-11-25 08:55 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-25 08:55 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-25 09:02 | IN_REVIEW → IN_PROGRESS | CAMBIOS de code-reviewer: MAJOR de texto de la regla copiado en vez de enlazado (README.md §9.5, integrity.md §3) y 6 MINOR; software-architect APROBADO con 4 MINOR |
| 2026-11-25 09:09 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-25 09:09 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-25 09:13 | IN_REVIEW → IN_PROGRESS | CAMBIOS de software-architect (4.ª revisión): MAJOR de anulación de lectura de cabezal con enganche abierto y 2 MINOR (ISSUE-033, 034 y 032); code-reviewer APROBADO sobre 74af194 |
| 2026-11-25 09:17 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-25 09:17 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-25 09:34 | IN_REVIEW → VERIFIED | evidencia comprobada por state.sh |
| 2026-11-25 09:34 | VERIFIED → VERIFIED (integrada en main) | merge aprobado por el usuario |
