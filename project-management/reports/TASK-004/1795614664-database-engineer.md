<!-- capturado por capture-report.sh · 2026-11-25 08:51:04 · evento=PostToolUse · agent_id=a2eee8464e47ef607 -->
He terminado la alineación de `docs/database/` con la regla final (`database.md`, commit `650b1a1`) y la he commiteado en `1a4b8e2`. ISSUE-008, ISSUE-009 e ISSUE-021 se pueden cerrar desde el diseño, pero falta la revisión de code-reviewer y software-architect: el gate los da por STALE. `build` y `test_unit` salen NOT_CONFIGURED, no en PASS, porque `factory.config.json` todavía no tiene comandos de stack.

**Estado de los tres ISSUE**
- **ISSUE-008**: ya estaba corregido en commits anteriores (`44940c2`, `21b9691`). Todos los CHECK citados llevan ya `IS NOT NULL` explícito: el bloque [V] en README.md §6, `vehicles_odometer_reading_correction_chk`, `vehicles_vehicle_hold_release_chk`, `drivers_license_points_record_source_chk` y `assignments_assignment_cancel_chk`. En esta ronda no he tocado nada de esto.
- **ISSUE-009**: también estaba corregido (`34f2c23`, `1b61e5f`, `df5230d`). No queda ninguna referencia a la tabla de adjuntos con arco, a las FK de dominio en las alertas, a `tire_layout_id`, a los orígenes de `vehicle_status_change` y `vehicle_hold`, ni a la regla de categorías en `drivers`. Los vínculos viven en el módulo de cada dominio (README §15).
- **ISSUE-021**: corregido en `1a4b8e2`, según los 11 puntos del encargo.

**Qué cambia en `1a4b8e2`** (incluye los cambios parciales que había sin commit, que he completado):
- **integrity.md §3**: tabla con dos funciones y tres disparadores, incluido `apply_km_update_trg`.
  - El BEFORE INSERT bloquea la unidad con `SELECT ... FOR UPDATE`, rechaza las unidades `DERIVED`, rechaza con `ODOMETER_READING_OUT_OF_ORDER` (reintentable) si hay otra lectura con `id` mayor, y fija `previous_km`.
  - `apply_km_fn` recalcula por `id DESC` y ya no copia `NEW.reading_km`; he quitado el `WHEN` con `OLD` del disparador de INSERT. El cuerpo son las dos sentencias de la regla más `RETURN NULL`.
  - `fleet_odometer_writer` tiene `SELECT` por columnas sobre `vehicles_odometer_reading`.
  - Punto 7: `UPDATE` por columnas en `vehicles_odometer_reading`. Sustituye al "pendiente de software-architect" que había antes.
  - Anular la última lectura es un recálculo; anular la única vigente lo rechaza `vehicles_vehicle_distance_values_chk`, y antes el servicio da `ODOMETER_LAST_ACTIVE_READING`. Siguen pendientes de P5 el criterio de orden y qué es "confirmado".
  - §5.2 punto 5 recoge el `UPDATE` por columnas.
- **README.md**:
  - Commit de referencia actualizado de `79096de` a `650b1a1`.
  - §9.3: "dos funciones y tres disparadores", con la tabla de nombres actualizada.
  - He puesto §9.4 antes de §9.5, que estaban en orden inverso.
  - §9.5: fila de `fleet_odometer_writer`, con `fleet_owner` como único miembro.
  - §9.5: apartado de `UPDATE` por columnas de las dos tablas, con `REVOKE UPDATE` de tabla y `reverse_sql`.
  - §9.5, pruebas: `has_column_privilege` columna a columna, los tres disparadores, `aclexplode`, `pg_auth_members` y `pg_has_role`, y los casos de comportamiento y concurrencia de `database.md` §4.
  - §12 recoge los índices.
- **tables/02-vehicles.md**:
  - Nueva descripción de `current_odometer_km`.
  - La lectura deja de describirse como "solo inserción": se anula con un `UPDATE`.
  - Nuevos índices: `vehicles_odometer_reading_vehicle_order_idx (vehicle_id, id)`, completo y no parcial, porque la comprobación de orden también mira las lecturas anuladas; sustituye al índice de la FK.
  - Mantengo `vehicle_recent_idx (vehicle_id, recorded_at DESC, id DESC)` para el historial y para `with_unit_km(at=T)`.
- **tables/12-coupling.md**: la fórmula con `at=T` ordena por `recorded_at`, y una nota explica que coincide con `at=None` mientras `recorded_at` siga el orden de registro.
- **open-questions.md**: P5 actualizada, commit de referencia actualizado, y la congelación de plantillas pasa de "escalada a software-architect" a resuelta con el tipo 5.

## INFORME
TASK-ID: TASK-004
Agente: database-engineer
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/README.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/integrity.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/open-questions.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/02-vehicles.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/12-coupling.md
Comandos ejecutados:
- `git -C .worktrees/TASK-004 add -A && git -C .worktrees/TASK-004 commit -m "TASK-004: align odometer trigger, column-level UPDATE and roles with final database rule (ISSUE-021)"` → PASS (1a4b8e2)
- `bash scripts/evidence.sh run TASK-004 build` → NOT_CONFIGURED
- `bash scripts/evidence.sh run TASK-004 test_unit` → NOT_CONFIGURED
- `bash scripts/state.sh gate TASK-004` → PASS para IMPLEMENTED (implementation PASS); para VERIFIED: documentation PASS, informes de code-reviewer y software-architect STALE, ISSUE-008/009/021 todavía OPEN en KNOWN_ISSUES
Hallazgos:
- ninguno
Pendientes:
- technical-lead: cerrar ISSUE-008 (ya corregido en 44940c2/21b9691), ISSUE-009 (ya corregido en 34f2c23/1b61e5f/df5230d) e ISSUE-021 (corregido en 1a4b8e2), después de la nueva revisión de code-reviewer y software-architect, cuyos informes están STALE.
- build y test_unit están NOT_CONFIGURED: es una tarea solo de documentación, sin comandos de stack. Para VERIFIED hace falta una exención del usuario o que se configuren.
- P5 abierta: qué es "confirmado" y el criterio de orden de las lecturas con fecha anterior. Si cambia, cambian la regla de stack (TASK-001), la función del tipo 3, los privilegios y `vehicle_order_idx`.
- El diseño depende de `database.md` en el commit 650b1a1 de TASK-001; si cambia al aprobarse TASK-001, hay que reconciliar.
- Sin migraciones: no hay migraciones irreversibles.

