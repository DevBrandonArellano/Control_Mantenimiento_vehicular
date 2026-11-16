---
name: release
description: Prepara y publica una release del proyecto con la AI Factory - comprobación previa, versión, notas en el CHANGELOG, plan de rollback, aprobación del usuario, etiqueta y despliegue. Úsalo cuando el usuario pida cerrar una versión o publicar.
argument-hint: "[versión propuesta]"
disable-model-invocation: true
---

# Release

Lo dirige **technical-lead**. Solo se ejecuta cuando el usuario lo pide. Una release es siempre **R3**. Versión sugerida: $ARGUMENTS

## 1. Comprobación previa (bloqueante)
```bash
bash scripts/state.sh render
bash scripts/state.sh check
bash scripts/state.sh list
```
Deben cumplirse todas:
- Ninguna tarea destinada a la release está sin `VERIFIED` e integrada.
- `state.sh check` sin incoherencias.
- Ningún issue `BLOCKER`/`MAJOR` abierto en `KNOWN_ISSUES.md`.
- Checkout principal en `main`, sin cambios sin commit.
- Build y pruebas en PASS sobre `main` (ejecútalos con los comandos de `factory.config.json → commands`).

Si algo falla, informa al usuario y detente. No se publica "con excepciones" sin su aprobación explícita.

## 2. Tarea de release
```bash
bash scripts/state.sh new "Release vX.Y.Z" --kind analysis --risk R3 --owner release-manager \
  --specialists reliability-engineer
bash scripts/state.sh start TASK-NNN
```

## 3. Preparación — release-manager
Encargo: decidir la versión (SemVer) y justificarla; convertir `[Unreleased]` de `project-management/CHANGELOG.md` en `## [X.Y.Z] - YYYY-MM-DD` agrupando en Added / Changed / Fixed / Removed / Security; añadir en esa entrada el **plan de rollback**; dejar un `[Unreleased]` vacío; entregar la lista de comprobación y los comandos pendientes de aprobación.

Si la versión debe cambiarse dentro del código (p. ej. un archivo de manifiesto), eso es una tarea R1 del agente dueño que debe integrarse antes.

## 4. Revisión
```bash
bash scripts/state.sh set TASK-NNN IMPLEMENTED
bash scripts/state.sh set TASK-NNN IN_REVIEW
```
Lanza a `software-architect` (obligatorio en R3: coherencia de la release con la arquitectura y cambios incompatibles) y a `reliability-engineer` (plan de rollback, migraciones irreversibles, riesgos de despliegue). Añade `security-engineer` a `specialists` si la release incluye cambios de seguridad.

## 5. Aprobación del usuario
Presenta: versión, cambios incluidos, cambios incompatibles, plan de rollback y riesgos. Después:
```bash
bash scripts/approve.sh TASK-NNN:verify "Release vX.Y.Z"
bash scripts/state.sh set TASK-NNN VERIFIED
```

## 6. Publicar (cada comando abre el diálogo de aprobación)
```bash
git add project-management && git commit -m "chore(release): vX.Y.Z"
git tag -a vX.Y.Z -m "Release vX.Y.Z"
git push origin main --follow-tags        # solo si hay remoto y el usuario quiere publicar
```
El despliegue lo ejecuta `devops-engineer` siguiendo el procedimiento documentado, únicamente si el usuario lo aprueba en el diálogo del comando de despliegue.

## 7. Después
- Verifica que el despliegue quedó sano (comprobaciones de salud definidas por devops-engineer). Si falla, aplica el plan de rollback con la aprobación del usuario y registra un issue `BLOCKER`.
- `bash scripts/state.sh render` y `/session-close`.
