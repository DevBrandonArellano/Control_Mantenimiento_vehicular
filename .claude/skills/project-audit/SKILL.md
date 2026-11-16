---
name: project-audit
description: Auditoría de la AI Factory que contrasta el estado declarado con el estado real - tareas frente a git y evidencia, documentación frente a código, issues huérfanos y deuda técnica. Úsalo periódicamente, antes de una release, al retomar un proyecto tras tiempo parado o cuando el usuario dude del estado.
---

# Project Audit

Lo dirige **technical-lead**. La auditoría **no cambia estados a mano**: lo que el script reconcilia lo reconcilia solo; lo demás se convierte en issues o tareas.

## 1. Estado declarado frente a estado real (scripts)
```bash
bash scripts/check-factory.sh        # integridad de la propia fábrica
bash scripts/state.sh render         # reconcilia: VERIFIED/IN_REVIEW con evidencia caducada vuelven a IMPLEMENTED
bash scripts/state.sh check          # incoherencias
bash scripts/state.sh list
git worktree list
git branch --list "task/*"
```
Para cada tarea no integrada: `bash scripts/state.sh gate TASK-NNN`.

Busca y anota:
- Tareas `IMPLEMENTED` o `IN_REVIEW` paradas, y `VERIFIED` sin integrar.
- Worktrees o ramas `task/*` sin tarea activa; tareas activas sin worktree.
- Cambios sin commit en worktrees o en el checkout principal.
- Commits en `main` que no son merges de tareas ni `chore(pm)`/`chore(release)` (código que entró sin tarea): `git log --oneline --first-parent main`.
- Informes en `project-management/reports/_untagged/`.
- ADR en `PROPOSED` desde hace tiempo; ADR `ACCEPTED` sin aprobación registrada.
- Criterios `NOT_CONFIGURED` y exenciones vigentes en `APPROVALS.md`.

## 2. Documentación frente a código — documentation-engineer y code-reviewer
Crea una tarea `--kind analysis --risk R1 --owner documentation-engineer --specialists code-reviewer` y encarga: comprobar que `README.md`, `docs/ARCHITECTURE.md`, `docs/API.md` + `openapi.yaml` y `docs/database/` describen lo que hay en `main`; listar cada discrepancia con archivo, línea y dueño del documento.

## 3. Deuda técnica — refactoring-specialist
Crea una tarea `--kind analysis --risk R1 --owner refactoring-specialist --specialists software-architect` y encarga la auditoría del alcance acordado con el usuario (un módulo, un área o todo). Entrega propuestas priorizadas con riesgo y esfuerzo.

## 4. Issues
Revisa `KNOWN_ISSUES.md`: issues abiertos sin tarea de corrección, issues de tareas ya integradas, duplicados. Cierra con `state.sh issue-close` solo los que tengan resolución comprobable.

## 5. Convertir hallazgos en trabajo
- Incoherencia de estado → se corrige con el flujo normal (evidencia, revisión), nunca editando archivos.
- Discrepancia de documentación → tarea `docs` para el dueño del documento.
- Deuda técnica aceptada por el usuario → tareas con el riesgo propuesto.
- Código en `main` sin tarea → issue `MAJOR` y tarea de revisión retroactiva.

## 6. Informe al usuario
```
## Auditoría — YYYY-MM-DD
**Integridad de la fábrica**: <resultado de check-factory.sh>
**Estado**: N tareas verificadas e integradas · N en curso · N sin validar · N bloqueadas
**Incoherencias encontradas**: ...
**Reconciliadas automáticamente**: ...
**Documentación desalineada**: ...
**Deuda técnica (top 5)**: ...
**Decisiones que necesito de ti**: ...
**Tareas creadas**: TASK-NNN ...
```
