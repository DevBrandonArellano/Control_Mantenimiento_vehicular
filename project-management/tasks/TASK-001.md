---
id: TASK-001
title: Definir stack y reglas del proyecto
kind: docs
status: VERIFIED
risk: R3
milestone: MILESTONE-01
owner: software-architect
specialists: security-engineer
depends_on: 
branch: task/TASK-001-definir-stack-y-reglas-del-proyecto
worktree: 
integrated: 2026-11-25
verified_at: 2026-11-25 08:55:33
blocked_from:
blocked_reason:
risks: 
created: 2026-11-16
updated: 2026-11-25
---

# TASK-001: Definir stack y reglas del proyecto

## Objetivo
Dejar aprobables el stack del proyecto (ADR-001 en PROPOSED), las reglas de stack, los comandos y rutas de factory.config.json y docs/ARCHITECTURE.md, incluidos el diagrama de arquitectura, la estructura de carpetas, la estrategia de alertas automáticas y los riesgos técnicos y operativos (entregables 7 a 10 de la Fase 1).

## Justificación del riesgo
R3: fija la arquitectura y cambia archivos protegidos (.claude/rules/stack/, factory.config.json).

## Requisitos
_(requirements-analyst o technical-lead: requisitos funcionales, reglas de negocio y ambigüedades pendientes)_

## Criterios de aceptación
_(test-analyst o technical-lead: escenarios Dado/Cuando/Entonces y casos límite)_

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
- ISSUE-013, ISSUE-015 a ISSUE-020: abiertos en la revisión del 2026-11-24/25 y cerrados con 20b1b9f.
- Orden de integración obligado: TASK-004 se integra antes que TASK-001 (ARCHITECTURE.md:13 remite a docs/database/, que llega con TASK-004). No se registra con `state.sh depends` porque solo admite cambios en PLANNED.
- security-engineer: veredicto BLOQUEADO solo por `security_scan` NOT_CONFIGURED (no ejecutable hasta la Fase 2, RT-19); requiere `approve.sh TASK-001:exempt:security_scan` del usuario.

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
| 2026-11-16 12:13 | — → PLANNED | creada |
| 2026-11-16 12:14 | PLANNED → IN_PROGRESS | iniciada |
| 2026-11-16 13:52 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-16 13:52 | especialistas [] → especialistas [security-engineer] | - |
| 2026-11-16 13:52 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-24 22:34 | IN_REVIEW → IN_PROGRESS | Incorporar DU-7 a DU-10 (sin móvil ni offline, flota mixta, documentos de empresa) y la política de RunSQL/disparadores que piden las revisiones de TASK-002 y TASK-004 antes de lanzar sus revisores |
| 2026-11-25 02:32 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-25 02:32 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-25 02:43 | IN_REVIEW → IN_PROGRESS | CAMBIOS de security-engineer (ISSUE-015 a 017), code-reviewer (ISSUE-018 a 020) y documentation-engineer (ISSUE-013) |
| 2026-11-25 02:55 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-25 02:55 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-25 02:59 | IN_REVIEW → IN_PROGRESS | Ronda de MINOR de las revisiones y 4 consultas de diseño de database-engineer, antes de la exención de security_scan |
| 2026-11-25 03:06 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-25 03:07 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-25 03:10 | IN_REVIEW → IN_PROGRESS | ISSUE-023 (recálculo del kilometraje al anular) y MINOR de code-reviewer y security-engineer (3.ª revisión) |
| 2026-11-25 08:43 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-25 08:43 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-25 08:55 | IN_REVIEW → VERIFIED | evidencia comprobada por state.sh |
| 2026-11-25 09:34 | VERIFIED → VERIFIED (integrada en main) | merge aprobado por el usuario |
