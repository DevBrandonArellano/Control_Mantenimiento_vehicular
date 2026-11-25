---
id: TASK-008
title: Fase 2: roles y extensiones de PostgreSQL (initdb)
kind: code
status: IN_PROGRESS
risk: R3
milestone: MILESTONE-02
owner: database-engineer
specialists: security-engineer,software-architect
depends_on: 
branch: task/TASK-008-fase-2-roles-y-extensiones-de-postgresql
worktree: .worktrees/TASK-008
integrated:
verified_at:
blocked_from:
blocked_reason:
risks: Define roles de mínimo privilegio y credenciales
created: 2026-11-25
updated: 2026-11-25
---

# TASK-008: Fase 2: roles y extensiones de PostgreSQL (initdb)

## Objetivo
Crear en `src/database/initdb/` los scripts que preparan PostgreSQL con los roles y extensiones que exige `.claude/rules/stack/database.md` §1 (`fleet_owner`, `fleet_app`, `fleet_odometer_writer`, rol de pruebas, `ALTER SCHEMA public OWNER TO fleet_owner` y privilegios por defecto, también en `template1`), sin credenciales en el repositorio.

## Justificación del riesgo
R3: define roles y privilegios de la base de datos y maneja credenciales (seguridad, infraestructura).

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
| 2026-11-25 15:01 | PLANNED → IN_PROGRESS | iniciada |
