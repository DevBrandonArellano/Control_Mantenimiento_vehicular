# Testing Policy — Testing automatizado

> Aplica a todos los agentes. Los frameworks y comandos concretos los fija `.claude/rules/stack/testing.md` y `factory.config.json → commands`.

## Principios
- Toda funcionalidad y toda corrección llevan pruebas automatizadas. Un bug corregido lleva una prueba que lo reproduce.
- Las pruebas verifican **comportamiento** (criterios de aceptación), no detalles de implementación.
- Deterministas: sin dependencia del orden, la hora real, la red externa o datos compartidos.
- Rápidas las unitarias; las de integración usan dobles o entornos efímeros, nunca datos de producción.
- **No hay PASS sin ejecución**: un resultado solo existe si `scripts/evidence.sh run` lo registró. Decir "las pruebas pasan" sin evidencia no cuenta.

## Quién hace qué
| Rol | Responsabilidad |
|---|---|
| test-analyst | **Qué** se prueba: escenarios Dado/Cuando/Entonces, casos límite y criterios de aceptación en la tarea |
| qa-automation | **Cómo** se prueba: escribe y ejecuta las pruebas automatizadas en `tests/` |
| integration-engineer | Pruebas de integración contra el contrato (`docs/api/openapi.yaml`) en `tests/integration/` |
| Desarrolladores (04–07, 20) | Pruebas unitarias de su propio código, en su área |

## Exigencia por nivel de riesgo
La lista exacta de criterios y revisores la define `factory.config.json → risk_policy` y la hace cumplir `state.sh`.

| Nivel | Pruebas exigidas para VERIFIED |
|---|---|
| R1 | Build + unitarias |
| R2 | R1 + integración |
| R3 | R2 + análisis de seguridad (`security_scan`) |

## Comando no configurado
Si un comando exigido está vacío en `factory.config.json`, el criterio queda `NOT_CONFIGURED` y **bloquea** `VERIFIED`. Solo el usuario puede eximirlo: `approve.sh TASK-NNN:exempt:<criterio>` (una tarea) o `approve.sh '*:exempt:<criterio>'` (todo el proyecto).

## Evidencia caducada
La evidencia se ata al commit. Si el código cambia después de ejecutar las pruebas, la evidencia pasa a `STALE` y hay que repetirla. Los cambios sin commit no cuentan.
