<!-- capturado por capture-report.sh · 2026-11-25 03:06:45 · evento=PostToolUse · agent_id=a50737aa4ebfd7478 -->
Resolví ISSUE-021 con la opción (b) ajustada: una excepción `SECURITY DEFINER` cerrada a una sola función, cuyo dueño es un rol sin login creado para eso. También resolví la consulta MINOR: la regla ahora prevé tablas de solo inserción. Edité solo `.claude/rules/stack/database.md` (commit 80b854c). `docs/ARCHITECTURE.md` no necesitaba cambios. No ejecuté pruebas: solo cambié texto de la regla.

**Decisión ISSUE-021** (`D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md`):
- **:35** `fleet_app` no tiene `UPDATE` sobre `vehicles_vehicle.current_odometer_km`. PostgreSQL no deja retirar una columna de un `UPDATE` dado a toda la tabla, así que se retira el `UPDATE` de tabla y se da `UPDATE (<lista explícita de las demás columnas>)`. La lista de "columnas derivadas por disparador" es cerrada y hoy solo tiene esa columna.
- **:36** Rol nuevo `fleet_odometer_writer`, sin login. Su único privilegio sobre tablas es `SELECT (id), UPDATE (current_odometer_km)` sobre `vehicles_vehicle`. Se hace `GRANT fleet_odometer_writer TO fleet_owner`.
- **:58-60** El tipo 3 pasa a tener dos funciones y dos disparadores:
  - `vehicles_odometer_reading_previous_km_fn/_trg` (`BEFORE INSERT`, `INVOKER`).
  - `vehicles_odometer_reading_apply_km_fn/_trg` (`AFTER INSERT`, `DEFINER`). Es la única función `DEFINER`.
- **:64-71** La excepción y sus salvaguardas:
  - El dueño es ese rol, nunca `fleet_owner`.
  - `search_path = pg_catalog, public, pg_temp`, con `pg_temp` al final. Si no se nombra, se busca primero en el esquema temporal de la sesión y `fleet_app` podría suplantar la tabla con una tabla temporal.
  - Nombres de tabla con esquema, una sola sentencia `UPDATE` y nada de SQL dinámico.
  - `REVOKE EXECUTE FROM PUBLIC`.
- **:111** Prueba de presencia y de comportamiento de la excepción.

**Por qué esta opción:**
- La opción (a) deja que un fallo del servicio o un `UPDATE` directo salten la regla de que el kilometraje no retrocede. Va contra la regla "los privilegios son la primera barrera" (:32).
- La (b) con `fleet_owner` como dueño daría a la función los permisos del dueño de todo el esquema.
- Con un rol propio y la función dividida, el permiso elevado cubre una sola columna y una sola sentencia. Eso es mínimo privilegio.
- Para KISS: no hay dependencias nuevas ni sexto tipo de disparador. El único coste es mantener la lista de columnas en una tabla, y si se olvida una el error se ve (`InsufficientPrivilege`), nunca queda un acceso abierto sin avisar.
- Descarté un disparador de guarda con `pg_trigger_depth()`: sería una barrera solo de disparador, frágil ante disparadores futuros.

**Decisión MINOR** (:31, :34, :57):
- La regla ahora recoge "tablas de solo inserción": la auditoría y las que `docs/database/` marque así. `fleet_app` solo tiene `INSERT` y `SELECT` sobre ellas.
- El tipo 2 se amplía a esas tablas y sustituye al tipo 1, no se suma.
- Una tabla de solo inserción no lleva columnas de anulación (anular es un `UPDATE`).

Para que esto entre en vigor necesita tu aprobación: cambia una regla de stack. No hay ADR nuevo y ninguno pasa a ACCEPTED.

## INFORME
TASK-ID: TASK-001
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md
Comandos ejecutados:
- `git -C .worktrees/TASK-001 add -A && git -C .worktrees/TASK-001 commit -m "TASK-001: resolve ISSUE-021 ..."` → PASS (commit 80b854c)
Hallazgos:
- [MAJOR] .worktrees/TASK-004/docs/database/integrity.md:64 — DEFINER del propietario contradecía database.md; ya resuelto en la regla (database.md:35-36, :58-71), falta alinear TASK-004 → database-engineer
- [MINOR] .worktrees/TASK-004/docs/database/integrity.md:108 — inspections_amendment sin UPDATE; la regla ya lo recoge (database.md:31, :34, :57), falta alinear TASK-004 → database-engineer
Pendientes:
- Aprobación del usuario del cambio de regla de stack (technical-lead, con approve.sh) y cierre de ISSUE-021.
- Instrucción para database-engineer (TASK-004, docs/database/integrity.md y lo que dependa de ello):
  1. §3 punto 2: el BEFORE INSERT es `vehicles_odometer_reading_previous_km_fn/_trg`, SECURITY INVOKER.
  2. §3 punto 5: el AFTER INSERT es `vehicles_odometer_reading_apply_km_fn/_trg`. Si P5 define una confirmación posterior, añade AFTER UPDATE de los campos de confirmación.
  3. §3 punto 6: sustituir "SECURITY DEFINER del propietario" por "SECURITY DEFINER de `fleet_odometer_writer` (NOLOGIN; solo SELECT(id) y UPDATE(current_odometer_km) sobre vehicles_vehicle), con las salvaguardas de database.md §1 (Excepción SECURITY DEFINER)". Indicar que fleet_app tiene UPDATE por columnas en vehicles_vehicle, con todas menos current_odometer_km.
  4. Añadir fleet_odometer_writer a los roles de src/database/initdb/ (diseño en docs/database/), con GRANT fleet_odometer_writer TO fleet_owner.
  5. En la lista de nombres de disparadores y en la prueba de privilegios del diseño: los dos disparadores del tipo 3, la prueba de pg_proc/prosecdef y has_column_privilege sobre current_odometer_km.
  6. §6 punto 5 y §5.1: marcar inspections_amendment como tabla de solo inserción (disparador tipo 2 en lugar del tipo 1; fleet_app solo INSERT y SELECT; sin columnas [V]). Revisar qué otros historiales que nunca se editan ni se anulan se marcan igual.

