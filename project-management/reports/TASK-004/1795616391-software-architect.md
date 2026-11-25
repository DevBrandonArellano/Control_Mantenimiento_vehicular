<!-- capturado por capture-report.sh · 2026-11-25 09:19:51 · evento=PostToolUse · agent_id=a651865b8fbd83cb0 -->
Revisé solo el diff 74af194..7c25c69 de TASK-004 (4 archivos de `docs/database/`, +16/−10). El cambio cierra ISSUE-033 y no encuentro BLOCKER ni MAJOR. Recomiendo cerrar ISSUE-033. Quedan tres MINOR de redacción y de previsión.

**Por qué el hueco queda cerrado** (`docs/database/integrity.md:97-101`)
- **Lectura referenciada por un enganche:** el punto 1 rechaza con `ODOMETER_READING_IN_COUPLING` si la lectura es `coupling_reading_id` o `uncoupling_reading_id` de un enganche no anulado, esté abierto o cerrado. Solo se puede anular si antes, en la misma transacción, se anula ese enganche. Una anulación suelta del enganche seguida de la anulación de la lectura en otra transacción también queda cubierta, porque la condición es "enganche no anulado". Así ningún enganche vigente apunta a una lectura anulada.
- **Tramo abierto negativo:** el punto 2 calcula el kilometraje que dejaría la anulación. Si es la última lectura, es el de la lectura vigente anterior; si no, el actual, igual que el recálculo del tipo 3 por `id`. Rechaza con `ODOMETER_VOID_NEGATIVE_COUPLING_SEGMENT` si queda por debajo de `towing_km_at_coupling` de un enganche abierto. El ejemplo 14800/150000 se resuelve por cualquiera de las dos vías.
- **Concurrencia:** la anulación bloquea la fila del cabezal con `select_for_update`. El enganche (`12-coupling.md:52`) y la corrección a la baja (§ 13) bloquean la misma fila, así que las tres operaciones se serializan.
- **Detección:** la consulta de consistencia (`12-coupling.md:106`) detecta los dos casos: tramo abierto negativo y enganche vigente con una lectura anulada. Se ejecuta en las pruebas de integración, tras una restauración o carga inicial y de forma periódica.

**Coherencia con la arquitectura**
- **RT-20:** "el servicio impide tramos que resten kilómetros" ahora vale para las dos vías por las que baja el cabezal, corrección y anulación. Se aplica en `integrity.md` § 3, § 9 (fila 206) y § 13 (línea 267), y en las fichas `tables/02-vehicles.md:125` y `tables/12-coupling.md:56,106,119`, que remiten a `integrity.md` § 3 sin copiar la regla.
- **RF-ENG-05 / §Kilometraje:** el evento `UnitOdometerChanged` al anular una lectura del cabezal enganchado ya estaba (`integrity.md:95`) y no cambia.
- **P57 E3:** la comprobación no depende de la respuesta (rechazar o exigir corregir antes el enganche); solo cambia el flujo que se ofrece al usuario. No se fija nada en silencio, como pide ARCHITECTURE.md §Kilometraje ("no se fija ninguna en silencio").
- **Dependencias entre módulos:** el servicio, las tablas (`vehicles_odometer_reading`, `vehicles_coupling`) y la consulta están todos en `vehicles`, sin FK ni llamadas hacia módulos superiores. Las tablas y restricciones no cambian.
- **Otros cambios del diff:** la nota sobre `id` (ISSUE-032) ahora reconoce la divergencia con la regla y la remite a ISSUE-031. Los privilegios de `fleet_odometer_writer` (ISSUE-034) se enlazan a `database.md` § 1, "Rol del disparador de kilometraje". Ese apartado existe en `.worktrees/TASK-001/.claude/rules/stack/database.md:41`. Ninguno de los dos es problema de arquitectura.
- **ISSUE-035:** la frase "registre el correcto con su propia lectura" (`integrity.md:98`) se apoya en los UNIQUE completos, pero eso ya está descrito en ISSUE-035 y no lo empeora. No lo reporto otra vez.

## INFORME
TASK-ID: TASK-004
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-004 log --oneline -5` → PASS
- `git -C .worktrees/TASK-004 diff --stat 74af194 7c25c69` → PASS
- `git -C .worktrees/TASK-004 diff 74af194 7c25c69` → PASS
- `grep -n "RT-20|RF-ENG-05|Kilometraje de las unidades" .worktrees/*/docs/ARCHITECTURE.md` → PASS
- `grep -n "fleet_odometer_writer" .worktrees/TASK-001/.claude/rules/stack/database.md` → PASS
Hallazgos:
- [MINOR] docs/database/tables/12-coupling.md:63 — el índice `vehicles_coupling_towing_open_idx` dice que sirve la "validación de una corrección de kilometraje del cabezal"; ahora también sirve el punto 2 de la anulación (`integrity.md:99`). Añadir "o anulación de una lectura" para que la ficha no se quede atrás → database-engineer
- [MINOR] docs/database/integrity.md:97 y tables/12-coupling.md:52 — el enganche bloquea cabezal y remolcada, y la anulación dentro de una `COUPLING_CORRECTION` bloquea el cabezal y luego toca el enganche (y la remolcada). En ningún sitio hay un orden fijo de bloqueo (busqué "orden de bloqueo", "interbloqueo" y "deadlock" en TASK-004 y TASK-001, sin resultados). Fijar "primero el cabezal y luego la remolcada" evita interbloqueos entre transacciones concurrentes. PostgreSQL los detecta y aborta una de las dos, así que no corrompe datos. Basta una frase en el diseño o en la regla de backend para la Fase 3 → database-engineer (redacción); backend-developer (implementación)
- [MINOR] docs/database/integrity.md:97-101 — el núcleo de la corrección es que anulación y enganche concurrentes se serializan, pero solo lo cubre la frase genérica de § 9 (línea 212: concurrencia con dos transacciones). Nombrar los casos que deben probarse: anulación contra enganche concurrente; los dos códigos de error; y la anulación dentro de una `COUPLING_CORRECTION` que deja tramo no negativo. Esto atiende lo que pedía ISSUE-033 ("pedir prueba de servicio a backend-developer") → database-engineer (listar casos); test-analyst / backend-developer (Fase 3)
Pendientes:
- Cerrar ISSUE-033 (technical-lead).
- ISSUE-035 sigue abierto, sin cambios en su gravedad.
- La respuesta del usuario a P57 E3 decide el flujo que se ofrece (rechazar o exigir corregir el enganche); el esquema y la comprobación no cambian.
