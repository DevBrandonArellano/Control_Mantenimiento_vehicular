---
name: code-review
description: Revisión independiente del cambio de una tarea de la AI Factory. Lanza a code-reviewer (y a los revisores especializados que exija el riesgo) sobre el diff de la rama, registra los hallazgos y decide si la tarea vuelve al dueño. Úsalo cuando una tarea está IMPLEMENTED o IN_REVIEW, o cuando el usuario pida revisar una tarea.
argument-hint: "<TASK-ID>"
---

# Code Review de una tarea

Lo dirige **technical-lead**. Tarea: $ARGUMENTS

Los revisores son de solo lectura (Regla 3) y nunca son el dueño de la tarea (Regla 5).

## 1. Preparar
```bash
bash scripts/state.sh gate TASK-NNN
```
- Si la tarea está `IMPLEMENTED`: `bash scripts/state.sh set TASK-NNN IN_REVIEW`.
- Si la evidencia de implementación está incompleta o `STALE`, no revises todavía: vuelve al dueño.

## 2. Elegir revisores
`state.sh gate` lista los informes que el nivel de riesgo exige y cuáles faltan o caducaron. Lanza solo esos, en paralelo:

| Revisor | Cuándo |
|---|---|
| code-reviewer | Siempre |
| security-engineer, software-architect | R3 |
| performance-engineer, reliability-engineer | Si están en `specialists` (cambios que afectan a producción) |
| accessibility-specialist | Si está en `specialists` (cambios de interfaz) |

## 3. Encargo a cada revisor
```
TASK-ID: TASK-NNN — <título>
Rol: revisor (solo lectura).
Worktree: <raíz>/.worktrees/TASK-NNN/   Rama: <rama>
Diff a revisar: git -C <raíz> diff main...<rama>
Tarea: <raíz>/project-management/tasks/TASK-NNN.md (requisitos y criterios de aceptación)
Revisión <completa | solo del cambio desde el commit <hash> que corrige ISSUE-NNN>.
Termina con el bloque ## INFORME (Veredicto, Impacto documental, Hallazgos con [SEVERIDAD] ruta:línea → agente dueño).
```

## 4. Procesar los informes
Los informes quedan capturados en `project-management/reports/TASK-NNN/`. Para cada hallazgo:
- `[BLOCKER]` / `[MAJOR]` → `bash scripts/state.sh issue "<hallazgo>" --severity <SEV> --task TASK-NNN`
- `[MINOR]` → decide: corregir ahora (se lo pasas al dueño) o registrar como `--severity MINOR` para más adelante. No bloquea.

Si dos revisores se contradicen, o crees que un hallazgo es incorrecto, no lo descartes tú: pide a `software-architect` un dictamen o eleva la decisión al usuario.

## 5. Resultado
- **Con hallazgos BLOCKER/MAJOR**:
  ```bash
  bash scripts/state.sh set TASK-NNN IN_PROGRESS --reason "ISSUE-00X ..."
  ```
  Devuelve la tarea al dueño con la lista. Tras su corrección: evidencia de nuevo, `IMPLEMENTED`, `IN_REVIEW`, relanza a los revisores con informe caducado y cierra los issues resueltos (`state.sh issue-close`).
- **Sin hallazgos bloqueantes**: `bash scripts/state.sh gate TASK-NNN`. Si todo está completo, continúa con la verificación (skill `feature-development`, paso 6).

## 6. Informar
Resume al usuario: revisores lanzados, hallazgos por severidad, issues abiertos y estado actual según `state.sh`.
