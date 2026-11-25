---
id: TASK-012
title: Fase 2: prueba de humo de la comunicación entre servicios
kind: code
status: PLANNED
risk: R2
milestone: MILESTONE-02
owner: qa-automation
specialists: 
depends_on: TASK-010,TASK-011
branch:
worktree:
integrated:
verified_at:
blocked_from:
blocked_reason:
risks: 
created: 2026-11-25
updated: 2026-11-25
---

# TASK-012: Fase 2: prueba de humo de la comunicación entre servicios

## Objetivo
Añadir en `tests/integration/smoke/` la prueba de humo que verifica con evidencia que frontend, backend, PostgreSQL y Redis se comunican entre sí tras `docker compose up` (criterio de salida de MILESTONE-02).

## Justificación del riesgo
R2: pruebas de integración entre varios módulos; no cambia código de producto.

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
| 2026-11-25 14:10 | — → PLANNED | creada |
