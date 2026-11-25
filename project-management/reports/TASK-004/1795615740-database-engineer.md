<!-- capturado por capture-report.sh · 2026-11-25 09:09:00 · evento=PostToolUse · agent_id=a75b55de90d4254ab -->
He corregido el MAJOR de duplicación (ISSUE-029) y los seis MINOR (ISSUE-030) y lo he commiteado como `74af194` en la rama de TASK-004. Solo he tocado `docs/database/`: sin migraciones, sin código y sin cambios en `.claude/rules`. `build` y `test_unit` siguen NOT_CONFIGURED, así que no pido IMPLEMENTED ni VERIFIED. ISSUE-029 e ISSUE-030 quedan corregidos a falta de una nueva revisión: los informes de code-reviewer y software-architect han quedado STALE con este commit.

**Qué cambia, por punto**
1. **Duplicación (MAJOR)**
   - `integrity.md` §3 punto 6 ya no copia la "Excepción SECURITY DEFINER". Enlaza la regla y deja solo lo propio del esquema: nombres de la función y de los disparadores, las dos tablas que toca y un enlace a la copia de privilegios en README §9.5.
   - README §9.3 también enlaza en lugar de repetir.
   - README §9.5:
     - La tabla de roles se queda solo con lo que depende de este esquema. Es la única copia interna de los privilegios de columna de `fleet_odometer_writer`. Salen de ella los atributos del rol, la pertenencia y el `CREATE` temporal.
     - El párrafo sobre `UPDATE` por columnas enlaza el mecanismo en lugar de explicarlo.
     - Las pruebas copiadas pasan a ser una lista de lo que aporta el esquema: qué listas recorren, las comprobaciones que el diseño añade, qué tablas se usan con `SET ROLE fleet_app`, y `vehicles_vehicle_distance_values_chk`, `ODOMETER_LAST_ACTIVE_READING`, `ODOMETER_READING_ON_DERIVED_UNIT` y `ODOMETER_READING_OUT_OF_ORDER`.
2. **"Solo inserción"**: `integrity.md` §16 y la ficha `tires_tire_event` dicen ahora "protegida con anulación (tipos 1 y 4)", con enlace a §5.1.
3. **"Vale siempre"**: ahora pone "debe valer". Hay un punto 8 nuevo en §3 (regla de SERVICIO del alta), una fila nueva en la tabla de §9 y una consulta de consistencia en `src/database/scripts/`. Esa consulta busca unidades no DERIVED sin lectura vigente y unidades cuyo valor no coincide con su última lectura. También se pide una prueba del servicio de alta a backend-developer.
4. **Fichas de solo inserción**: `inspections_inspection_hold` y los seis `<app>_alert_link` dicen ahora "sin UPDATE ni DELETE" y enlazan §5.1 (tipo 2).
5. **`id`**: hay una nota en README §9.5. `id` nunca se actualiza, no se concede por mínimo privilegio y la exclusión no exige nada que la regla prohíba. La prueba espera falso en `id` y en `current_odometer_km`.
6. **DB-12**: anotado en la ficha de `vehicles_vehicle` y en `open-questions.md`. `fleet_app` no puede hacer el paso DERIVED↔HUBODOMETER; si el usuario lo admite, cambia la regla de stack y necesita su aprobación.
7. **Anulación**: `integrity.md` §3 explica ahora que, al anular una lectura, el servicio publica `UnitOdometerChanged` tras el commit para la unidad y los remolcados enganchados (ARCHITECTURE §Kilometraje, RF-ENG-05).

**Qué hace falta para cerrar**
- Una nueva revisión de code-reviewer y software-architect sobre `74af194`. Con ella se pueden cerrar ISSUE-029 e ISSUE-030.
- `state.sh gate` todavía bloquea VERIFIED por ISSUE-029 abierto y por esos dos informes STALE.

**Conflicto con la regla de stack**: la regla (`database.md` en `650b1a1`, líneas 36 y 46) dice "todas salvo `current_odometer_km`" y su prueba espera positivo en todas las demás columnas, también `id`. El diseño espera falso en `id`. La nota del README lo presenta como más estricto, pero eso solo se resuelve del todo con ISSUE-031 (que la regla nombre `id`). Si TASK-001 se aprueba sin ese cambio, habrá que reconciliar.

No hay ninguna migración irreversible.

## INFORME
TASK-ID: TASK-004
Agente: database-engineer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/README.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/integrity.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/open-questions.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/02-vehicles.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/03-maintenance.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/04-tires.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/05-inspections.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/06-drivers.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/10-documents.md
Comandos ejecutados:
- `git -C .worktrees/TASK-004 add -A && git -C .worktrees/TASK-004 commit -m "TASK-004: link database rule instead of copying it, single copy of role privileges, fix append-only wording (ISSUE-029, ISSUE-030)"` → PASS (74af194)
- `bash scripts/evidence.sh run TASK-004 build` → NOT_CONFIGURED
- `bash scripts/evidence.sh run TASK-004 test_unit` → NOT_CONFIGURED
- `bash scripts/state.sh gate TASK-004` → PASS (implementation PASS; VERIFIED pendiente: informes de code-reviewer y software-architect STALE, ISSUE-029 abierto)
Hallazgos:
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-001/.claude/rules/stack/database.md:36,46 — la regla y su prueba no nombran `id` entre las columnas sin UPDATE de vehicles_vehicle; el diseño espera falso en `id` (ISSUE-031) → software-architect
Pendientes:
- technical-lead: nueva revisión de code-reviewer y software-architect sobre 74af194; con ella, cerrar ISSUE-029 (MAJOR) e ISSUE-030 (MINOR), corregidos en este commit.
- backend-developer (fase de implementación): prueba del servicio de alta de vehicles (unidad no DERIVED con exactamente una lectura INITIAL vigente igual a current_odometer_km; DERIVED sin lecturas) y publicación de UnitOdometerChanged al anular una lectura.
- database-engineer (fase de implementación): consulta de consistencia del kilometraje en src/database/scripts/ (integrity.md §3 punto 8).
- build y test_unit NOT_CONFIGURED: para VERIFIED hace falta configurarlos o la exención del usuario.
- Sin migraciones irreversibles.
