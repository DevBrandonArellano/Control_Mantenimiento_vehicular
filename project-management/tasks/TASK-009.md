---
id: TASK-009
title: Fase 2: infraestructura base con Docker Compose, Dockerfiles, nginx y ensure-env
kind: code
status: PLANNED
risk: R3
milestone: MILESTONE-02
owner: devops-engineer
specialists: security-engineer,software-architect,reliability-engineer
depends_on: TASK-008
branch:
worktree:
integrated:
verified_at:
blocked_from:
blocked_reason:
risks: Secretos, red y exposición de servicios
created: 2026-11-25
updated: 2026-11-25
---

# TASK-009: Fase 2: infraestructura base con Docker Compose, Dockerfiles, nginx y ensure-env

## Objetivo
Dejar `compose.yaml` y `compose.override.yaml`, los Dockerfiles, nginx con HTTPS de certificado interno, `infra/scripts/ensure-env.sh` y `.env.example` para que `docker compose up` levante PostgreSQL, Redis, backend y frontend desde cero, según `.claude/rules/stack/infra.md`. Decisiones del usuario: Linux (Ubuntu/Debian) en la planta, secretos en `.env` fuera del repositorio, solo español y Chrome/Edge actuales, acceso solo desde la red interna.

## Justificación del riesgo
R3: infraestructura, secretos y exposición de servicios.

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
