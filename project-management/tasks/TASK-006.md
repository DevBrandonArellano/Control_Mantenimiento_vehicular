---
id: TASK-006
title: Registrar respuestas del usuario a las preguntas de la Fase 1 (lote 1)
kind: analysis
status: IN_PROGRESS
risk: R2
milestone: MILESTONE-01
owner: requirements-analyst
specialists: 
depends_on: 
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

# TASK-006: Registrar respuestas del usuario a las preguntas de la Fase 1 (lote 1)

## Objetivo
Registrar como decisiones del usuario (DU-11 en adelante) las respuestas del 2026-11-25 a C4, P2, P24, P25, P28, P5, P4, P46 y P26, marcar esas preguntas RESPONDIDAS en `TASK-002.md` §7 y proponer el ajuste de `docs/PROJECT.md` (alcance de la flota, roles, acceso), sin tocar `ROADMAP.md`.

## Justificación del riesgo
R2: cambia el alcance (motos y camionetas) y fija reglas de seguridad operativa (P4, P5, P46) que condicionan el modelo y las Fases 2 y 3; solo documentación.

## Requisitos
Aprobación del usuario: `CHANGE:respuestas-lote1-flota-ampliada-roles` (2026-11-25, en `APPROVALS.md`). Respuestas, literales de la decisión:
- **C4**: SÍ. La fábrica de agentes sustituye al "único asistente arquitecto y desarrollador" de la `§1`. Se marca C4 RESUELTO.
- **P2**: alcance ampliado. Control y gestión de mantenimiento de vehículos: motos, camionetas, camiones, tractocamiones, semirremolques, remolques y volquetas (catálogo de tipos configurable). Categorías de licencia ANT ampliadas a **A, B, C, E y G**; los datos de carga y de configuración MTOP solo aplican a los tipos que los usan. Sigue una sola planta (Quito) salvo que el usuario diga otra cosa; volumen y número de usuarios sin responder. Cambia DU-10 (que solo tenía C, E y G y flota de carga).
- **P24**: los 5 roles fijos de la especificación (administrador del sistema, administrador de flota, supervisor, conductor, gerencia), el administrador del sistema manda. Siguen abiertos: varios roles por usuario, si la gerencia consulta vehículos y quién gestiona documentos, enganches y puntos de licencia (SUP-03 provisional).
- **P25**: usuarios locales con contraseña robusta, **sin 2FA** (el usuario lo pidió así), acceso solo desde la red interna, HTTPS con certificado interno, mínimo de 12 caracteres y bloqueo temporal tras intentos fallidos. Los valores concretos de intentos y duración siguen sin fijar.
- **P28** (solo respaldo): diario, 30 días de retención, copia en otra máquina, RPO máximo 24 h, provisional hasta confirmar con TI. Siguen abiertos servidor, SO, hardware, carga inicial desde hojas de cálculo, idioma y navegadores.
- **P5**: toda captura de kilometraje (registro manual, entrega, devolución, inspección y mantenimiento) confirma si no es inferior al último valor. La corrección a la baja la solicita el administrador de flota y la autoriza otro rol distinto del solicitante (supervisor o administrador del sistema), con motivo obligatorio y auditoría. Subpreguntas (igual a la anterior, salto máximo, corrección pendiente, cambio de instrumento DB-12) siguen abiertas con la recomendación del análisis.
- **P4**: "Asignado" se deriva de la asignación activa. En mantenimiento, Fuera de servicio y Suspendido por seguridad los pone una persona con motivo; Fuera de servicio y Suspendido solo los cambian el administrador de flota y el supervisor.
- **P46**: quien solicita no autoriza la misma operación crítica, **salvo el administrador del sistema, que puede saltarse la regla dejando un motivo auditado** (opción (c) del análisis; C14).
- **P26**: se audita lo que nombra la especificación más todo alta, modificación y anulación de usuarios, roles, vehículos, kilometraje y enganches, y todo cambio de configuración, ampliado en cada fase. Retención y consulta, Fase 7.

Entrega: (1) en `project-management/tasks/TASK-002.md` §7, marcar RESPONDIDAS esas preguntas con su DU y su CHANGE y añadir las DU nuevas en el apartado de decisiones; ajustar los requisitos, reglas y casos de uso afectados que citen C4, P2, P4, P5, P24, P25, P26 o P46 (en especial licencias A/B, 2FA, separación de funciones del ADS y tipos de unidad); (2) ajustar la tabla de supuestos si algún SUP queda superado; (3) proponer el cambio de `docs/PROJECT.md` con la rutina de aprobación (tienes `ask` sobre ese archivo); (4) en Pendientes, la lista de preguntas que quedan abiertas por cada respuesta parcial y los impactos que ven TASK-001 (reglas de stack: 2FA, roles) y TASK-004 (tipos de unidad, categorías A/B, auditoría) para convertirlos en tareas nuevas, no editarlos.
Restricciones: no toques `ROADMAP.md`, `docs/database/`, `.claude/rules/` ni `ARCHITECTURE.md`. Una pregunta respondida no se borra.

## Criterios de aceptación
_(test-analyst o technical-lead: escenarios Dado/Cuando/Entonces y casos límite)_

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
_(technical-lead: ISSUE-NNN abiertos por esta tarea)_

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
| 2026-11-25 09:45 | — → PLANNED | creada |
| 2026-11-25 09:45 | PLANNED → IN_PROGRESS | iniciada |
