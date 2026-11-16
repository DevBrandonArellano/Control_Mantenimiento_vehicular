# Agent Teams

> Estado en esta fábrica: **desactivado por defecto** (`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=0` en `.claude/settings.json`). Activarlo es decisión tuya: `approve.sh AGENT_TEAMS "<motivo>"` y luego cambiar ese valor a `1` (el cambio en `.claude/` también te pide aprobación).

## Qué es
Funcionalidad **experimental** de Claude Code: varias sesiones de Claude trabajan a la vez, con una lista de tareas compartida, y se envían mensajes directamente entre ellas. La sesión principal (aquí, `technical-lead`) es el líder del equipo.

## Por qué la base son los subagentes
| | Subagentes (base) | Agent Teams |
|---|---|---|
| Comunicación | Devuelven su informe a technical-lead | Se hablan entre sí |
| Coste en tokens | Menor | Bastante mayor (cada miembro es una instancia completa) |
| Captura de informes | Automática (`capture-report.sh` en SubagentStop) | No garantizada: los mensajes entre miembros no pasan por SubagentStop |
| Reanudar sesión | Sí | No restaura a los miembros en proceso |
| Aislamiento `worktree` desde la definición | Sí | No: los miembros trabajan en el directorio de la sesión principal |

## Cuándo se usa (deben cumplirse las tres)
1. Tres o más agentes tienen que trabajar **a la vez**.
2. Necesitan **comunicarse entre sí durante el trabajo**, no solo informar a technical-lead.
3. Sus **rutas son disjuntas** (dos miembros editando el mismo archivo se pisan).

Casos previstos:
- **Investigar un fallo con hipótesis rivales**: cada miembro defiende una hipótesis e intenta refutar las demás.
- **Revisión R3 desde varios ángulos**: seguridad, rendimiento y fiabilidad revisan a la vez y contrastan hallazgos.

No se usa para: tareas secuenciales, cambios en los mismos archivos, trabajo con muchas dependencias o tareas rutinarias.

## Reglas que no cambian
- Los miembros se crean desde las definiciones de `.claude/agents/` (heredan `tools` y `model`), así que la matriz de permisos y `guard-paths.sh` siguen aplicando.
- Estado, evidencia y aprobaciones: igual que siempre. Solo technical-lead ejecuta `state.sh`; tú apruebas lo de alto riesgo.
- Como los informes entre miembros no se capturan solos, **cada miembro revisor debe terminar con su informe en el formato de CLAUDE.md** y technical-lead lo relanza como subagente normal si hace falta evidencia formal para `VERIFIED`. Un equipo produce análisis; la evidencia de verificación sigue saliendo de subagentes y scripts.
- Un aviso de la documentación: con Agent Teams activo, un subagente al que Claude ponga nombre se lanza como miembro del equipo. Por eso se desactiva al terminar el trabajo que lo justificó.

## Cómo pedirlo (cuando esté activo)
> Crea un equipo de 3 miembros con los tipos de agente security-engineer, performance-engineer y reliability-engineer para revisar TASK-042. Cada uno termina con su informe en el formato de CLAUDE.md.
