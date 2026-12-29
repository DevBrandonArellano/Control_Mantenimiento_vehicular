---
name: testing
description: Ciclo de pruebas de una tarea de la AI Factory - test-analyst define qué se prueba, qa-automation e integration-engineer automatizan y ejecutan, y evidence.sh registra el resultado. Úsalo para tareas R2/R3, cuando falten pruebas o cuando el usuario pida probar una tarea.
argument-hint: "<TASK-ID>"
---

# Testing de una tarea

Lo dirige **technical-lead**. Tarea: $ARGUMENTS

Principio: **no hay PASS sin ejecución**. El único resultado válido es el que registra `scripts/evidence.sh`.

## 1. Qué exige el nivel de riesgo
| Nivel | Pruebas exigidas |
|---|---|
| R1 | build + unitarias (las escribe el desarrollador dueño) |
| R2 | R1 + integración · criterios de test-analyst · pruebas de qa-automation · integration-engineer |
| R3 | R2 + análisis de seguridad (`security_scan`, con security-engineer) |

`bash scripts/state.sh gate TASK-NNN` muestra qué falta exactamente.

## 2. Diseño (antes de implementar) — test-analyst
Encargo: escribir la sección `## Criterios de aceptación` de la tarea a partir de `## Requisitos`: criterios `CA-n` en Dado/Cuando/Entonces, casos límite, casos negativos y tipo de prueba sugerido. Si los requisitos no son comprobables, vuelve a `requirements-analyst`.

## 3. Automatización (con la implementación hecha) — qa-automation
Encargo: una o más pruebas por criterio en `tests/` dentro del worktree, commit `TASK-NNN: pruebas …`, y ejecución:
```bash
bash scripts/evidence.sh run TASK-NNN test_unit
```
Un fallo por defecto del producto es un hallazgo para el dueño; qa-automation no toca el código de producto ni desactiva pruebas.

## 4. Integración — integration-engineer (R2/R3)
Encargo: pruebas en `tests/integration/` que comprueben la implementación contra `docs/api/openapi.yaml` y la interacción entre módulos, y:
```bash
bash scripts/evidence.sh run TASK-NNN test_integration
```

## 5. Ejecución completa y registro
Después del último commit de la rama:
```bash
bash scripts/evidence.sh run TASK-NNN all
bash scripts/evidence.sh status TASK-NNN
```
El resultado queda en `project-management/evidence/TASK-NNN/` y en `TEST_REPORT.md`. La evidencia se ata al commit: cualquier commit posterior la deja `STALE` y hay que repetirla.

## 6. Casos especiales
- **`NOT_CONFIGURED`**: el comando no existe en `factory.config.json`. Bloquea `VERIFIED`. Opciones: configurarlo (cambio protegido, con aprobación del usuario) o que el usuario lo exima: `bash scripts/approve.sh TASK-NNN:exempt:<criterio> "<motivo>"`.
- **No ejecutable en este equipo** (comando configurado, falta Docker u otra herramienta): el `FAIL`/`STALE` bloquea igual. El usuario puede eximirlo con el mismo `approve.sh … :exempt:<criterio>`; el criterio pasa a `EXEMPT`. Anota en la tarea que la ejecución real queda pendiente y repítela con `evidence.sh run` cuando haya entorno.
- **`FAIL`**: lee `project-management/evidence/TASK-NNN/<criterio>.log`, registra el issue (`state.sh issue … --task TASK-NNN`) y devuelve la tarea al dueño.
- **Prueba inestable**: es un defecto. Se registra como issue `MAJOR`; no se reintenta hasta que pase.

## 7. Informar
Tabla criterio de aceptación → prueba → resultado, criterios sin cubrir y estado de cada criterio de evidencia según `evidence.sh status`.
