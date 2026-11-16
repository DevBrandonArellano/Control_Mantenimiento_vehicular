---
name: feature-development
description: Flujo completo de la AI Factory para llevar un requerimiento desde la petición hasta su integración en main - requisitos, riesgo, contrato, implementación, evidencia, revisión independiente, verificación e integración. Úsalo cada vez que el usuario pida construir, cambiar o corregir algo del producto.
argument-hint: "<requerimiento o TASK-ID>"
---

# Feature Development

Lo ejecuta **technical-lead**. Requerimiento: $ARGUMENTS

Regla de oro: **el estado lo concede `state.sh` con evidencia**. Tú solicitas transiciones; si el script las rechaza, falta trabajo, no falta insistir.

## Paso 0 · Condiciones previas
- `bash scripts/state.sh check` sin incoherencias graves.
- Para tareas de código: stack aprobado (`ADR-001`). Si no lo está, ejecuta `/stack-setup` primero.
- Si el requerimiento ya es una tarea existente, salta al paso que le corresponde según su estado.

## Paso 1 · Entender y descomponer
1. Si el requerimiento es ambiguo o tiene reglas de negocio: crea una tarea `--kind analysis --owner requirements-analyst` o, si es pequeño, pregunta directamente al usuario con opciones concretas.
2. Divide en tareas con **un dueño y un resultado verificable** cada una. Separa siempre:
   - el **contrato** (api-architect) de su implementación,
   - el **esquema/migración** (database-engineer) del código que lo usa,
   - backend y frontend,
   - el **diseño** (ux-ui-designer) de su implementación.
3. Ordena con `--depends`.

## Paso 2 · Crear y clasificar

```bash
bash scripts/state.sh new "<título>" --kind code|docs|analysis --risk R1|R2|R3 --owner <agente> \
  [--milestone MILESTONE-NN] [--depends TASK-A,TASK-B] [--specialists a,b] [--risks "<riesgo conocido>"]
```

- Nivel de riesgo y especialistas: tabla de tu definición de agente (technical-lead). En duda, el nivel más alto.
- Edita en la tarea `## Objetivo` y `## Justificación del riesgo`.
- R2/R3: lanza a `test-analyst` para `## Criterios de aceptación` (y a `requirements-analyst` si hacen falta requisitos). En R1 puedes escribir tú criterios breves.

## Paso 3 · Iniciar

```bash
bash scripts/state.sh start TASK-NNN
```

Crea la rama `task/TASK-NNN-<slug>` y el worktree `.worktrees/TASK-NNN/`. Exige dependencias `VERIFIED` e integradas.

## Paso 4 · Implementar (dueño)
Lanza al dueño con la plantilla de encargo de tu definición de agente: TASK-ID, ruta absoluta del worktree, objetivo, criterios, contrato y restricciones. Tareas independientes y con rutas disjuntas pueden lanzarse en paralelo.

Cuando vuelva:
1. Lee su informe capturado en `project-management/reports/TASK-NNN/`.
2. Comprueba tú mismo: `bash scripts/state.sh gate TASK-NNN`.
3. Si la evidencia de implementación está completa: `bash scripts/state.sh set TASK-NNN IMPLEMENTED`. Si no, vuelve al dueño con lo que falta. Un informe sin `TASK-ID` no cuenta: pídelo de nuevo.

## Paso 5 · Revisión independiente

```bash
bash scripts/state.sh set TASK-NNN IN_REVIEW
```

Lanza **en paralelo** a los revisores que exige el nivel (los muestra `state.sh gate`) y a los de `specialists`. En R2/R3 esto incluye a qa-automation e integration-engineer (escriben y ejecutan pruebas en el worktree) y a documentation-engineer. Ninguno puede ser el dueño.

Por cada hallazgo `[BLOCKER]` o `[MAJOR]`:

```bash
bash scripts/state.sh issue "<hallazgo>" --severity MAJOR --task TASK-NNN
```

Si hay hallazgos que corregir:

```bash
bash scripts/state.sh set TASK-NNN IN_PROGRESS --reason "ISSUE-00X, ISSUE-00Y"
```

y vuelve al paso 4 con el dueño, entregándole los hallazgos. Tras la corrección: repite la evidencia (`evidence.sh run TASK-NNN all`), relanza a los revisores cuyo informe caducó (pídeles revisar solo el cambio) y cierra cada issue con `state.sh issue-close ISSUE-NNN --resolution "<commit o explicación>"`.

## Paso 6 · Verificar

```bash
bash scripts/state.sh gate TASK-NNN          # debe mostrar toda la evidencia de verificación completa
bash scripts/approve.sh TASK-NNN:verify "<resumen de evidencia>"   # solo R3: el usuario decide en el diálogo
bash scripts/state.sh set TASK-NNN VERIFIED
```

- Criterio `NOT_CONFIGURED`: no lo ignores. O se configura el comando (cambio en `factory.config.json`, con aprobación) o el usuario lo exime con `approve.sh TASK-NNN:exempt:<criterio>`.
- Antes de pedir la aprobación R3, resume al usuario qué se hizo, qué evidencia hay y qué riesgos quedan.

## Paso 7 · Integrar (Regla 1)

```bash
bash scripts/state.sh integrate TASK-NNN
```

Abre el diálogo de aprobación del usuario. Integra **una tarea cada vez**. El script revalida la evidencia, hace el merge a `main`, anota el `CHANGELOG`, elimina el worktree y ejecuta build y pruebas sobre `main`.
- Conflicto de merge: la tarea vuelve a `IN_PROGRESS`; el dueño lo resuelve en su worktree (`git -C .worktrees/TASK-NNN merge main`), se repite la evidencia y la revisión.
- Fallo post-merge: registra un issue `BLOCKER` y crea la tarea de corrección de inmediato.

Después: `git add project-management && git commit -m "chore(pm): TASK-NNN integrada"`.

## Paso 8 · Informar al usuario
Estado final según `state.sh`, evidencia (enlaces a `TEST_REPORT.md` y a los informes), issues abiertos y siguiente tarea propuesta.

## Atajos permitidos y prohibidos
- Permitido: en R1, escribir tú los criterios; lanzar revisores en paralelo; agrupar varias tareas R1 pequeñas del mismo dueño en una sola tarea.
- Prohibido: saltar `IN_REVIEW`; que el dueño revise su propia tarea; editar estados a mano; marcar `PASS` sin ejecutar; integrar sin `VERIFIED`; bajar el riesgo sin aprobación.
