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
- Fuente de verdad: `.claude/rules/stack/database.md` §1 (Roles) y `.claude/rules/stack/infra.md` §1. Esta tarea no cambia las reglas.
- Los privilegios sobre tablas y columnas de la Fase 3 no entran aquí; se documentan como pendientes.
- Decisiones del technical-lead tras las revisiones (2026-11-25): la pertenencia `fleet_owner` en `fleet_odometer_writer` se concede sin `INHERIT FALSE` (tal como dice la regla); `postgres` y las bases plantilla se rechazan como base de la aplicación; la credencial de `fleet_owner` no llega en claro al contenedor `db`: se acepta un verificador SCRAM ya calculado (`FLEET_OWNER_PASSWORD_SCRAM`) para que `db` solo vea el hash.

## Criterios de aceptación
- **CA-1**: Dado un PostgreSQL 18 vacío con las contraseñas válidas, cuando se ejecutan los scripts de `initdb`, entonces existen `fleet_owner`, `fleet_app` y `fleet_odometer_writer` con los atributos de la regla, y `verify-roles.sh` sale con código 0.
- **CA-2**: Dado el mismo entorno, cuando se ejecutan los scripts por segunda vez, entonces no hay error y el estado final es idéntico (idempotencia).
- **CA-3**: Dado que falta una contraseña, o tiene menos de 16 caracteres, o dos de las tres son iguales, o se pasan `VAR` y `VAR_FILE` a la vez, entonces el script falla antes de cambiar nada y con un mensaje sin valores secretos.
- **CA-4**: Dado `POSTGRES_DB` igual a `postgres`, `template0`, `template1` o sin definir, entonces el script falla con un mensaje claro.
- **CA-5**: `fleet_app` no puede hacer `SET ROLE` a `fleet_owner` ni a `fleet_odometer_writer`; `fleet_owner` puede hacer `SET ROLE` y actuar como dueño de la función `SECURITY DEFINER` (`DROP FUNCTION` y `REVOKE EXECUTE` funcionan).
- **CA-6**: `PUBLIC` no tiene CONNECT, TEMPORARY ni USAGE en `public` en la base de la aplicación; `fleet_app` nunca recibe DELETE, TRUNCATE, REFERENCES ni TRIGGER por defecto.
- **CA-7**: `verify-roles.sql` solo lee catálogos, fija `search_path = pg_catalog, pg_temp` y no deja nada persistente.
- **CA-8**: ningún archivo del repositorio contiene contraseñas ni claves; las contraseñas no aparecen en la línea de órdenes ni en los logs.
- **Nota de evidencia**: CA-1 y CA-2 y CA-5 no son comprobables sin Docker/PostgreSQL; hasta entonces solo se comprueban por revisión estática y `bash -n`.

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
_(technical-lead: ISSUE-NNN abiertos por esta tarea)_

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
| 2026-11-25 14:10 | — → PLANNED | creada |
| 2026-11-25 15:01 | PLANNED → IN_PROGRESS | iniciada |
