# API

> **Quién escribe qué**: `api-architect`.
> La **única** definición del contrato es `docs/api/openapi.yaml`. Este archivo solo explica cómo usarlo; no repite endpoints ni esquemas.

## Contrato
- Archivo: [`docs/api/openapi.yaml`](api/openapi.yaml)
- Versión actual del contrato: _(campo `info.version`)_

## Política de versionado
- SemVer sobre `info.version`. Cambio incompatible → versión mayor y, si la API ya está publicada, convivencia de versiones (`/v1`, `/v2`) con fecha de retirada.
- Un cambio de contrato es como mínimo riesgo R2.

## Convenciones
- _(autenticación, formato de errores, paginación, fechas, idempotencia — las fija api-architect según el stack)_

## Flujo de trabajo (Regla 2)
1. `api-architect` cambia `openapi.yaml` en una tarea propia.
2. Esa tarea llega a `VERIFIED`.
3. Solo entonces backend y frontend implementan contra el contrato.
4. `integration-engineer` comprueba que la implementación cumple el contrato.

## Integraciones externas
| Servicio | Uso | Contrato / documentación | Dueño |
|---|---|---|---|
| _(servicio)_ | _(para qué)_ | _(enlace)_ | _(agente)_ |
