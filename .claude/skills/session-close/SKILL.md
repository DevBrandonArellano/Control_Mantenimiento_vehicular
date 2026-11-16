---
name: session-close
description: Cierre de sesión de la AI Factory. Guarda el progreso, regenera el estado desde la evidencia, registra el resumen de la sesión y deja preparadas las siguientes acciones. Úsalo antes de terminar una sesión o cuando el usuario diga que cierra por hoy.
---

# Session Close

Lo dirige **technical-lead**; el resumen lo redacta **project-manager**.

## 1. Guardar el progreso de las tareas en curso
Para cada tarea activa (`bash scripts/state.sh list`), comprueba su worktree:

```bash
git -C .worktrees/TASK-NNN status --short
```

- Si hay cambios sin commit de un agente, haz que queden guardados en la rama de la tarea:
  `git -C .worktrees/TASK-NNN add -A && git -C .worktrees/TASK-NNN commit -m "TASK-NNN: wip <qué queda a medias>"`
- Un commit `wip` **no** cambia el estado: la tarea sigue `IN_PROGRESS`. No ejecutes `state.sh set` para "cerrar" algo que no tiene evidencia.

## 2. Regenerar el estado y auditar

```bash
bash scripts/state.sh render
bash scripts/state.sh check
```

Si `check` muestra incoherencias, resuélvelas ahora o anótalas para el resumen. No las ocultes.

## 3. Resumen de la sesión (project-manager)
Lanza a `project-manager` con este encargo:

```
TASK-ID: ninguno (cierre de sesión)
Añade una entrada al final de project-management/SESSION_LOG.md con el formato de su cabecera.
Objetivo de la sesión: <lo que pidió el usuario>
Datos: salida de `bash scripts/state.sh list`, `bash scripts/state.sh check`, TEST_REPORT.md,
       historial de estados de las tareas tocadas hoy, APPROVALS.md (aprobaciones de hoy).
"Hecho" solo incluye lo que tiene evidencia; lo demás va en "Pendiente".
"Next Actions": 3 a 5 acciones numeradas, concretas, con TASK-ID.
Al terminar ejecuta `bash scripts/state.sh render`.
```

Comprueba después que `PROJECT_STATE.md → Next Actions` refleja lo escrito.

## 4. Guardar la gestión en main
Los archivos de gestión viven en el checkout principal:

```bash
git status --short
git add project-management docs/DECISIONS.md docs/ROADMAP.md docs/PROJECT.md
git commit -m "chore(pm): cierre de sesión YYYY-MM-DD"
```

Solo se añaden esas rutas. Si `git status` muestra cambios en otras rutas del checkout principal, no los incluyas: repórtalos al usuario.

No hagas `git push`: requiere la aprobación del usuario y solo si lo pide.

## 5. Informe final al usuario (breve)

```
## Cierre de sesión — YYYY-MM-DD
**Hecho (con evidencia)**: ...
**Queda a medias**: TASK-NNN · <estado> · <qué falta>
**Bloqueos**: ...
**Pendiente de tu aprobación**: ...
**Siguiente sesión**: 1. ... 2. ... 3. ...
```

Al salir, el hook `session-close.sh` vuelve a regenerar las vistas por si algo cambió después.
