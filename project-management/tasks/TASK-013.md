---
id: TASK-013
title: Cambiar el backend a Rust: ADR-002, reglas de stack y arquitectura
kind: docs
status: IN_REVIEW
risk: R3
milestone: 
owner: software-architect
specialists: security-engineer
depends_on: 
branch: task/TASK-013-cambiar-el-backend-a-rust-adr-002-reglas
worktree: .worktrees/TASK-013
integrated:
verified_at:
blocked_from:
blocked_reason:
risks: 
created: 2026-11-27
updated: 2026-11-30
---

# TASK-013: Cambiar el backend a Rust: ADR-002, reglas de stack y arquitectura

## Objetivo
Sustituir el backend Python + Django + DRF + Celery de ADR-001 por un backend en Rust: ADR-002 (PROPOSED, reemplaza a ADR-001 solo en backend, tareas programadas y herramientas asociadas), reglas de stack, `factory.config.json` (commands y paths) y `docs/ARCHITECTURE.md` reescritos para Rust, conservando PostgreSQL 18, React + TypeScript + Vite + Tailwind, Docker Compose y nginx.

## Justificación del riesgo
R3: cambio de arquitectura y de stack (fija cómo se construye todo el backend, la autenticación, las migraciones y la infraestructura).

## Requisitos
- Decisión del usuario `CHANGE:stack-backend-rust` (2026-11-27): backend en Rust; motivo declarado: rendimiento.
- Se mantiene todo lo decidido que no depende del lenguaje: contrato primero (`docs/api/openapi.yaml`), sesión con cookie `HttpOnly` + CSRF en el mismo origen, contraseñas con Argon2id, roles de PostgreSQL de `database.md` §1 (fleet_owner migra, fleet_app ejecuta, fleet_odometer_writer), integridad en la base de datos (triggers, CHECK, función SECURITY DEFINER), alertas sin duplicados con estado en PostgreSQL, despliegue local con Docker Compose, desarrollo en Windows 11 con Git Bash.
- La programación la hace un modelo económico: preferir crates maduros y muy documentados y patrones simples.
- Lo que hoy cubre Django y hay que resolver explícitamente en Rust: framework HTTP, acceso a datos y migraciones, sesiones y CSRF, autenticación y permisos por rol, validación de entrada, tareas programadas y en segundo plano (con o sin Redis), subida y validación de fotos, auditoría, panel o herramientas de administración, validación de respuestas contra OpenAPI en pruebas, lint, análisis estático y auditoría de dependencias.
- Indicar qué partes de TASK-008 (initdb) y de las reglas `database.md`, `infra.md` y `testing.md` cambian y cuáles siguen valiendo, y qué hay que replantear en TASK-009, TASK-010 y TASK-012.

## Criterios de aceptación
- CA-1: `docs/DECISIONS.md` tiene `ADR-002` en `PROPOSED`, que declara reemplazar a ADR-001 en backend, tareas programadas y herramientas de backend, con tecnologías y versiones verificadas en fuentes con fecha, dependencias de producción propuestas, alternativas consideradas (al menos dos frameworks HTTP y dos opciones de acceso a datos y de tareas programadas) y consecuencias, incluida la comparación honesta de rendimiento y coste de desarrollo frente a Django.
- CA-2: `.claude/rules/stack/backend.md` y `testing.md` reescritas para Rust con las seis secciones de la plantilla; `database.md` e `infra.md` sin referencias a Django, Celery ni Python salvo como historia; `frontend.md` sin cambios salvo lo que dependa del backend.
- CA-3: `factory.config.json → commands` (build, test_unit, test_integration, lint, security_scan) con comandos reales de Rust ejecutables desde la raíz del worktree, y `paths` coherentes con la estructura de directorios; ninguna otra clave cambia.
- CA-4: `docs/ARCHITECTURE.md` sin dependencias de Django: módulos, reglas de dependencia, patrones obligatorios, requisitos no funcionales y diagrama Mermaid para el backend en Rust.
- CA-5: Ninguna regla de stack contradice una regla general; cualquier excepción está descrita en ADR-002.
- CA-6: Una sección de impacto en ADR-002 lista qué cambia en TASK-008, TASK-009, TASK-010 y TASK-012.

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
_(technical-lead: ISSUE-NNN abiertos por esta tarea)_

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
| 2026-11-27 18:48 | — → PLANNED | creada |
| 2026-11-27 18:48 | PLANNED → IN_PROGRESS | iniciada |
| 2026-11-27 19:20 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-27 19:20 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-27 19:20 | especialistas [] → especialistas [security-engineer] | - |
| 2026-11-27 19:28 | IN_REVIEW → IN_PROGRESS | Revisión: 5 MAJOR (ISSUE-063, 064, 065 de security-engineer; ISSUE-067, 068 de code-reviewer) y MINOR (ISSUE-066, 069, 070) → software-architect |
| 2026-11-30 09:25 | IN_PROGRESS → IMPLEMENTED | corrección de ISSUE-063 a ISSUE-070 en 7a3c2d2 y ADR-002 |
| 2026-11-30 09:25 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-30 09:32 | IN_REVIEW → IN_PROGRESS | 2.ª revisión: MAJOR ISSUE-075 (code-reviewer) y MINOR ISSUE-076 e ISSUE-077 → software-architect |
| 2026-11-30 09:39 | IN_PROGRESS → IMPLEMENTED | corrección de ISSUE-075 a 077 en a608907 y ADR-002 |
| 2026-11-30 09:39 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-30 09:45 | IN_REVIEW → IN_PROGRESS | 3.ª revisión aprobada por code-reviewer, security-engineer y documentation-engineer; se corrigen en la tarea los MINOR ISSUE-079 e ISSUE-080 (redacción de reglas) antes de pedir la aprobación del usuario |
| 2026-11-30 09:54 | IN_PROGRESS → IMPLEMENTED | ISSUE-079 e ISSUE-080 corregidos en 0e620db |
| 2026-11-30 09:54 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
