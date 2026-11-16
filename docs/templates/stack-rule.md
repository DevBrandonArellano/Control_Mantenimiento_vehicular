---
# Plantilla de regla de stack. La copia software-architect (skill stack-setup) a
# .claude/rules/stack/<área>.md y rellena las seis secciones.
# Vive fuera de .claude/rules/ porque Claude Code carga como regla todo .md que haya allí.
#
# "paths" hace que la regla se cargue sola cuando un agente trabaja con esos archivos.
# Debe coincidir con factory.config.json → paths.<área> (añade también la variante del worktree).
paths:
  - "src/<área>/**"
  - ".worktrees/*/src/<área>/**"
---

# Reglas de stack — <Área> (<Tecnología y versión>)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-001 (o el ADR que la cambió). Dueño: software-architect. Cambios: solo con tu aprobación.

## 1. Estándares de programación
- _(versión del lenguaje, modo estricto, manejo de errores propio del stack, async, inmutabilidad…)_

## 2. Estructura de directorios
```
src/<área>/
  _(árbol obligatorio)_
```
- Debe coincidir con `factory.config.json → paths.<área>`.

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones: _(lista y cómo se aplican en este stack)_

## 4. Frameworks de testing
- Unitarias: _(framework)_ → comando `test_unit`
- Integración: _(framework)_ → comando `test_integration`
- Ubicación de las pruebas y nomenclatura de archivos: _(…)_

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos | _(…)_ | _(…)_ |
| Clases / tipos | _(…)_ | _(…)_ |
| Funciones / variables | _(…)_ | _(…)_ |
| Tablas / columnas (BD) | _(…)_ | _(…)_ |

## 6. Herramientas de análisis estático
- Linter / formateador: _(herramienta + config)_ → comando `lint`
- Seguridad / dependencias: _(herramienta)_ → comando `security_scan`
