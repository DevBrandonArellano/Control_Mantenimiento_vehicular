---
name: stack-setup
description: Especializa la AI Factory para el stack del proyecto. software-architect lee el stack declarado en docs/PROJECT.md y genera las reglas de stack, los comandos y rutas de factory.config.json, la arquitectura inicial y el ADR-001 para que el usuario lo apruebe. Úsalo una vez al empezar un proyecto y cada vez que cambie el stack.
disable-model-invocation: false
---

# Stack Setup

Lo dirige **technical-lead**; el trabajo lo hace **software-architect**. Nada entra en vigor sin la aprobación del usuario.

## Paso 0 · Condición previa
`docs/PROJECT.md` debe tener rellena la sección **Stack** (y, a ser posible, visión y restricciones). Si está vacía, pide al usuario el stack por área (backend, frontend, base de datos, infraestructura, datos, testing) y que confirme antes de seguir. El stack lo declara el usuario; el arquitecto no lo elige por él, aunque puede recomendar.

## Paso 1 · Crear la tarea

```bash
bash scripts/state.sh new "Definir stack y reglas del proyecto" --kind docs --risk R3 --owner software-architect
bash scripts/state.sh start TASK-NNN
```

Es R3 porque fija la arquitectura. Si ya existe `ADR-001` aceptado (cambio de stack), el ADR nuevo lleva el siguiente número y declara que reemplaza al anterior.

## Paso 2 · Encargo a software-architect
Lánzalo con este encargo (rutas absolutas del worktree):

```
TASK-ID: TASK-NNN — Definir stack y reglas del proyecto
Rol: dueño. Worktree: <raíz>/.worktrees/TASK-NNN/
Lee <raíz>/docs/PROJECT.md (sección Stack) y produce:

A. En el worktree, una regla por área que el proyecto use, copiando
   docs/templates/stack-rule.md a .claude/rules/stack/<área>.md
   (áreas: backend, frontend, database, infra, data, testing). Cada una con sus SEIS secciones:
   1. Estándares de programación
   2. Estructura de directorios
   3. Patrones arquitectónicos
   4. Frameworks de testing
   5. Convenciones de nomenclatura
   6. Herramientas de análisis estático
   y con `paths:` en el frontmatter (incluida la variante `.worktrees/*/...`).

B. En el worktree, factory.config.json:
   - commands: build, test_unit, test_integration, lint, security_scan (comandos reales del stack,
     ejecutables desde la raíz del proyecto; deja "" solo si el stack no tiene esa herramienta y dilo).
   - paths: globs por área que coincidan con la "Estructura de directorios" de cada regla.
   No cambies ninguna otra clave.

C. En el worktree, docs/ARCHITECTURE.md: visión, módulos, reglas de dependencia,
   patrones obligatorios, requisitos no funcionales, diagrama Mermaid.

D. En el checkout principal, <raíz>/docs/DECISIONS.md: añade
   "## ADR-001: Stack del proyecto" con "- Estado: PROPOSED", contexto, decisión
   (tecnologías y versiones), alternativas consideradas y consecuencias.

Las reglas de stack especializan las generales; no las contradicen. Si necesitas una excepción, descríbela en el ADR.
Commit en el worktree: "TASK-NNN: reglas de stack, configuración y arquitectura".
Termina con el bloque ## INFORME.
```

## Paso 3 · Revisión
```bash
bash scripts/state.sh set TASK-NNN IMPLEMENTED
bash scripts/state.sh set TASK-NNN IN_REVIEW
```
Lanza en paralelo a `code-reviewer` (coherencia entre reglas, config y plantilla; que ninguna regla de stack contradiga una general; que `paths` y `commands` sean correctos) y a `documentation-engineer` (claridad y completitud de `ARCHITECTURE.md`). Corrige con el arquitecto lo que encuentren.

## Paso 4 · Aprobación del usuario
Presenta al usuario un resumen de una pantalla: tecnologías y versiones, estructura de directorios, comandos configurados, patrones obligatorios y cualquier excepción a una regla general. Después:

```bash
bash scripts/approve.sh ADR-001 "Stack: <resumen en una línea>"
bash scripts/approve.sh TASK-NNN:verify "Reglas de stack revisadas"
bash scripts/state.sh set TASK-NNN VERIFIED
bash scripts/state.sh integrate TASK-NNN
```

Cada `approve.sh` y el `integrate` abren el diálogo: el usuario decide ahí. Si rechaza, recoge sus cambios y vuelve al paso 2.

Al integrar, las reglas de `.claude/rules/stack/` y la nueva configuración pasan a `main` y empiezan a aplicarse. Desde ese momento `state.sh start` permite tareas de código.

## Paso 5 · Comprobar
```bash
bash scripts/check-factory.sh
bash scripts/state.sh check
```
Si algún comando quedó vacío, avisa al usuario: ese criterio bloqueará `VERIFIED` hasta que se configure o lo exima.

## Herencia: qué reglas lee cada agente
| Agentes | Reglas de stack |
|---|---|
| backend-developer, api-architect | `backend.md`, `testing.md` |
| frontend-developer, ux-ui-designer, accessibility-specialist | `frontend.md`, `testing.md` |
| database-engineer | `database.md` |
| devops-engineer, release-manager, reliability-engineer | `infra.md` |
| data-engineer | `data.md`, `database.md` |
| qa-automation, test-analyst, integration-engineer | `testing.md` + la del área que prueban |
| code-reviewer, security-engineer, performance-engineer, refactoring-specialist | la del área que revisan |
| project-manager, software-architect, technical-lead, requirements-analyst, documentation-engineer | todas (lectura) |

Las reglas con `paths:` se cargan solas cuando un agente trabaja con archivos de esa área; además cada agente tiene esta herencia escrita en su definición.
