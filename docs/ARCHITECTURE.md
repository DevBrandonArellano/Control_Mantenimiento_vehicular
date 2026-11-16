# Architecture

> **Quién escribe qué**: `software-architect`. Los patrones listados aquí son obligatorios para todos los agentes (las reglas de stack los enlazan). Cambiar la arquitectura exige un ADR aprobado por ti.

## Visión general
_(estilo arquitectónico y por qué; enlaza el ADR correspondiente)_

```mermaid
flowchart LR
  user[Usuario] --> fe[Frontend]
  fe --> api[Backend / API]
  api --> db[(Base de datos)]
```

## Módulos
| Módulo | Responsabilidad | Ruta | Depende de | Agente dueño |
|---|---|---|---|---|
| _(módulo)_ | _(qué hace)_ | _(ruta)_ | _(módulos)_ | _(agente)_ |

## Reglas de dependencia entre módulos
- _(p. ej. el dominio no depende de infraestructura)_

## Patrones obligatorios
| Patrón | Dónde aplica | Motivo |
|---|---|---|
| _(patrón)_ | _(capa/módulo)_ | _(por qué)_ |

## Requisitos no funcionales
| Atributo | Objetivo medible |
|---|---|
| Rendimiento | _(p. ej. p95 < 300 ms)_ |
| Disponibilidad | _(p. ej. 99,5 %)_ |
| Seguridad | _(p. ej. OWASP ASVS nivel 2)_ |
| Accesibilidad | _(p. ej. WCAG 2.2 AA)_ |
