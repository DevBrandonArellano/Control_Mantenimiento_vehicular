<!-- capturado por capture-report.sh · 2026-11-25 03:03:30 · evento=PostToolUse · agent_id=adb295d90cef473f3 -->
Cerré los 12 MINOR que me tocaban y respondí las cuatro consultas de database-engineer. Va todo en el commit `4b9df10` del worktree de TASK-001. No reabrí ninguna decisión, no añadí dependencias y ningún ADR pasó a ACCEPTED. `check-factory.sh` da 528 comprobaciones correctas, 0 errores y 1 aviso (el esperado). El hook no bloqueó nada.

Hay una decisión de diseño que conviene que mires antes de aprobar: en a) amplié el tipo 5 de disparadores en lugar de dejar la inmutabilidad de plantillas solo en el servicio (detalle abajo).

## Hallazgo → corrección
Las rutas son relativas al worktree `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\`, salvo ADR-001.

| Hallazgo | Corrección (archivo:línea) |
|---|---|
| CR testing.md:81, falta un salto de línea | `.claude/rules/stack/testing.md:81-82`: la viñeta de seguridad y dependencias vuelve a estar separada |
| CR database.md:35-36 y :94, la prueba de privilegios no detecta fallos | `database.md:35`: los privilegios por defecto se aplican también en `template1`, porque son de cada base y las `test_*` los heredan de ahí. `:37`: el rol de pruebas es miembro de `fleet_owner` y `fleet_app`, y ejecuta `SET ROLE fleet_owner` en cada conexión a `test_*` (señal `connection_created`), así las migraciones crean objetos propiedad de `fleet_owner`. `:38`: la prueba comprueba primero el propietario de las tablas, después lo que `fleet_app` debe tener y lo que no debe tener, y ejecuta de verdad las sentencias prohibidas con `SET ROLE fleet_app` esperando `InsufficientPrivilege`. `:100`: el resumen de §4 queda alineado |
| CR ARCHITECTURE.md:421, frase de P25 en la viñeta equivocada | `docs/ARCHITECTURE.md:423`: pasa a la viñeta "Autenticación" |
| CR DECISIONS.md:94, el deny "se propone" | `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\DECISIONS.md:94`: dice ahora que TASK-001 añade `agents.backend-developer.deny: ["@database"]` y que entra en vigor cuando el usuario apruebe la integración. ADR-001 sigue en PROPOSED y no cambié nada más. Está sin commit |
| CR ARCHITECTURE.md:13, orden de integración | Sin cambios, como indicaste |
| SEC CHECK del actor en un solo sentido | `docs/ARCHITECTURE.md:196`: `(actor_id IS NULL) = (actor_username LIKE 'system:%')` |
| SEC ACL de Redis por base lógica | `infra.md:35`: el aislamiento es por patrón de claves (`~login_rl:*` con `KEY_PREFIX`, y las claves y canales de kombu para Celery), con `-select` en ambos usuarios. La base lógica queda solo como orden. En la Fase 2 se verifica que cada usuario recibe `NOPERM` sobre las claves del otro. También `backend.md:24` y `ARCHITECTURE.md:423` |
| SEC bloqueo de cuentas ajenas | `backend.md:24`: el límite por IP es la barrera principal. El bloqueo por usuario es siempre temporal, con espera creciente hasta un máximo configurable, y nunca permanente. Los umbrales siguen siendo configuración |
| SEC variables por contenedor | `infra.md:34`: queda prohibido `env_file: .env`. Cada servicio recibe solo sus variables, `POSTGRES_PASSWORD` solo existe en `db`, y cada credencial de Redis solo en sus servicios. Se verifica con `docker compose config` |
| DOC ARCHITECTURE.md:440, instrucción de gestión | Frase borrada; la instrucción pasa a Pendientes |

## Respuestas a database-engineer (TASK-004)
- **a) Inmutabilidad de las plantillas publicadas: se amplía el tipo 5, sin crear un sexto tipo** (`database.md:58`).
  - Motivo: la inspección apunta a la versión exacta de la plantilla y no copia los textos, así que esa versión forma parte del historial de la inspección. Cambia por el mismo motivo que el tipo 5.
  - El disparador de la versión solo admite el paso `PUBLISHED → RETIRED`. En secciones y elementos rechaza `INSERT`, `UPDATE` y `DELETE` cuando la versión no está en borrador.
  - Descarté dejarlo solo en el servicio: deja el historial de la inspección sin protección en la base. También descarté copiar los textos en cada respuesta: duplica datos (DRY).
  - Esto deroga el "riesgo aceptado" de `integrity.md:115`. Lo apruebas tú con la regla de stack al integrar TASK-001.
- **b) Taller de una reparación de llanta: se queda como texto** (`ARCHITECTURE.md:189`). Coste: los informes no agrupan bien las reparaciones de llantas por taller. Si pides costos por taller que incluyan llantas, se decide en un ADR entre dos opciones: llevar el catálogo a una app inferior a `tires` y `maintenance`, o añadir la arista `maintenance → tires`.
- **c) Arista `drivers → inspections`: la arquitectura la admite sin ciclo.** No decidí P15. Queda como flecha discontinua "si P15" (`ARCHITECTURE.md:171`, `:102` y `:188`). Mientras tanto, el conductor de una entrega o recepción se obtiene por la asignación. Si P15 la exige, se añade la flecha continua, se actualizan el contrato de `import-linter` y la prueba de dirección de FK, y se crea `inspections_inspection.driver_id` en una migración de `inspections`.
- **d) Las FK compuestas nuevas sí encajan en el punto 1.** El punto 1 ahora cubre dos fines con la misma técnica: coherencia de tipo y coherencia de pertenencia, con `UniqueConstraint (id, <padre>_id)` en el destino (`database.md:45-52`). Ahí cito tus casos (renovación de licencia, saldo de puntos, tarea de plan, inspecciones de la asignación, foto y retención de un elemento). Deben respetar la dirección del grafo, no ser diferibles y tener nombre explícito y prueba de presencia.
  - Desdoblar `documents_attachment` en dos tablas es coherente con ARCHITECTURE: la regla es una tabla de adjuntos por cada tabla dueña, y un módulo puede tener varias. Actualicé el ejemplo en `ARCHITECTURE.md:207`.

## INFORME
TASK-ID: TASK-001
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\docs\ARCHITECTURE.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\infra.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\backend.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\testing.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\DECISIONS.md (solo la línea 94 de ADR-001, sin commit)
Comandos ejecutados:
- `bash scripts/check-factory.sh` (desde el worktree) → PASS (528 correctas, 0 errores, 1 aviso esperado)
- `git -C .worktrees/TASK-001 add -A && git -C .worktrees/TASK-001 commit -m "TASK-001: fix review MINOR findings and answer TASK-004 design questions"` → PASS (commit 4b9df10)
Hallazgos:
- ninguno
Pendientes:
- technical-lead: hacer commit en main del cambio de `docs/DECISIONS.md:94` (`chore(pm): ...`). El checkout principal tiene además otros cambios que no son míos (BACKLOG, KNOWN_ISSUES, PROJECT_STATE, TEST_REPORT, evidence/TASK-004 y un informe nuevo de TASK-004).
- technical-lead: registrar, si aún no están en `project-management/tasks/TASK-002.md` §7, las preguntas de §Tensiones con la protección de datos, junto con P26, P28 y P59 (instrucción retirada de ARCHITECTURE.md).
- Los informes de code-reviewer y security-engineer quedan STALE con 4b9df10. Hay que repetir esas revisiones.
- database-engineer, para alinear TASK-004:
  - (a) Llevar la versión de plantilla publicada o retirada al tipo 5 de disparadores y quitar el "riesgo aceptado" de `integrity.md:115`.
  - (b) Mantener como texto el taller de `tires` (`04-tires.md:134`).
  - (c) Mantener `inspections_inspection.driver_id` retirado mientras P15 no se decida, y citar la flecha "si P15".
  - (d) Las FK compuestas de pertenencia encajan en el punto 1 de `database.md`. Hay que declarar `UniqueConstraint (id, <padre>_id)` en cada destino, con nombre explícito y prueba de presencia. El desdoble de adjuntos de `documents` es correcto.
  - (Fase 2) Implementar en `src/database/initdb/` los privilegios por defecto también en `template1`, y la prueba de privilegios con propietario `fleet_owner`.
- devops-engineer (Fase 2): ACL de Redis por prefijo con `-select`, y variables explícitas por contenedor (`infra.md:34-35`).
- Usuario, al integrar: aprobar ADR-001, las reglas de stack modificadas (incluida la ampliación del tipo 5) y `factory.config.json`.
