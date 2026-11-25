---
id: TASK-010
title: Fase 2: esqueleto de Django, DRF y Celery con conexión a PostgreSQL
kind: code
status: PLANNED
risk: R3
milestone: MILESTONE-02
owner: backend-developer
specialists: security-engineer,software-architect
depends_on: TASK-009
branch:
worktree:
integrated:
verified_at:
blocked_from:
blocked_reason:
risks: Settings por entorno, credenciales y rol fleet_app
created: 2026-11-25
updated: 2026-11-25
---

# TASK-010: Fase 2: esqueleto de Django, DRF y Celery con conexión a PostgreSQL

## Objetivo
Crear en `src/backend/` el esqueleto de Django y DRF (settings por entorno, urls, wsgi, Celery, apps vacías según `docs/ARCHITECTURE.md`) conectado a PostgreSQL con el rol `fleet_app`, con endpoint de salud y las pruebas base, según `.claude/rules/stack/backend.md`.

## Justificación del riesgo
R3: maneja credenciales de base de datos y configura la seguridad base de Django (settings de producción).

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
