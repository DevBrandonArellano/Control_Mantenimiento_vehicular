---
id: TASK-014
title: Rehacer la documentación de base de datos sin Django para el backend en Rust
kind: docs
status: PLANNED
risk: R3
milestone: MILESTONE-02
owner: database-engineer
specialists: security-engineer
depends_on: TASK-013
branch:
worktree:
integrated:
verified_at:
blocked_from:
blocked_reason:
risks: Define las tablas de sesión y límite de intentos (autenticación)
created: 2026-11-30
updated: 2026-11-30
---

# TASK-014: Rehacer la documentación de base de datos sin Django para el backend en Rust

## Objetivo
Reescribir `docs/database/` (README, `tables/*.md`, `integrity.md`, `er-model.md`, `open-questions.md`) para que no dependa de Django. El diseño queda conforme a ADR-002 y a `.claude/rules/stack/database.md` una vez integrada TASK-013:
- migraciones SQL de sqlx;
- rol como columna con CHECK en lugar de `auth_group`/`auth_permission`;
- tablas `users_session`, `users_login_throttle`, `core_job` y `core_periodic_task`;
- claves e identificadores sin BigAutoField/TextChoices;
- cascadas en la base de datos, no emuladas por el ORM.

Cierra ISSUE-054 e ISSUE-059.

## Justificación del riesgo
R3: define las tablas de sesión y del límite de intentos de inicio de sesión (autenticación) y el modelo de datos completo que usará la Fase 3. Empieza solo cuando ADR-002 esté aceptado y TASK-013 integrada.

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
| 2026-11-30 09:05 | — → PLANNED | creada |
