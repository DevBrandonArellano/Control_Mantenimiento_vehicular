---
name: session-start
description: Inicio de sesión de la AI Factory. Presenta el informe de continuidad (estado real, tareas incompletas, trabajo sin validar, bloqueos y propuesta de siguiente paso) a partir de los scripts, no de la memoria. Úsalo al empezar cada sesión o cuando el usuario pregunte "¿dónde estamos?".
---

# Session Start — informe de continuidad

Lo ejecuta **technical-lead** (hilo principal). No lances subagentes para esto.

## 1. Obtener el estado real
El hook `session-start.sh` ya inyectó el "contexto de continuidad" al abrir la sesión. Si no está en el contexto, o si ya pasó tiempo desde que se abrió, ejecútalo de nuevo:

```bash
bash scripts/state.sh context
```

Ese comando regenera `PROJECT_STATE.md`, el tablero de `BACKLOG.md` y `TEST_REPORT.md` desde las tareas, la evidencia y git, y además reconcilia: una tarea cuyo código cambió después de verificarse vuelve sola a `IMPLEMENTED`.

No leas a mano los nueve archivos de gestión para reconstruir el estado: la fuente es la salida del script.

## 2. Comprobar lo que el script no puede saber
- Si `SESSION_LOG.md` tiene entradas, lee solo la **última** (objetivo, pendientes, decisiones).
- Si hay informes en `project-management/reports/_untagged/`, revísalos: son informes de agentes sin `TASK-ID` que no cuentan como evidencia. Indica a qué tarea pertenecen o que hay que repetirlos.
- Si la carpeta no es un repositorio git, dilo: sin git no se pueden iniciar tareas.

## 3. Presentar el informe (formato fijo, breve)

```
## Informe de continuidad — YYYY-MM-DD

**Estado**: <Current Status> · Hito: <Current Milestone>
**Última tarea completada**: <TASK-NNN título>

**En curso**
- TASK-NNN · <estado> · <dueño> · <qué falta según `state.sh gate`>

**Sin validar** (implementado pero no verificado, evidencia caducada, cambios sin commit)
- ...

**Bloqueos**
- TASK-NNN: <motivo> → <qué lo desbloquea>

**Issues abiertos BLOCKER/MAJOR**
- ...

**Pendiente de tu aprobación**
- <ADR en PROPOSED, tareas R3 listas para verificar, tareas VERIFIED sin integrar, stack sin aprobar>

**Propuesta para esta sesión**
1. <acción concreta con TASK-ID>
2. ...
```

Reglas del informe:
- Cada línea sale de la salida del script o de un archivo; si un apartado está vacío, escribe "Ninguno".
- Para cada tarea en curso ejecuta `bash scripts/state.sh gate TASK-NNN` y resume qué evidencia falta.
- La propuesta sigue este orden: resolver lo sin validar → desbloquear → terminar lo que está en curso → primera tarea `PLANNED` por prioridad.
- Si no hay stack aprobado (`ADR-001`) y `docs/PROJECT.md` tiene la sección Stack rellena, propone ejecutar `/stack-setup`. Si `PROJECT.md` está vacío, pide al usuario que describa el proyecto.

## 4. Esperar
Termina el turno con el informe. **No empieces a trabajar** hasta que el usuario elija o confirme la propuesta.
