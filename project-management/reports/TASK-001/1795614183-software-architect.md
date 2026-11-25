<!-- capturado por capture-report.sh · 2026-11-25 08:43:03 · evento=PostToolUse · agent_id=a86d59e8a0d953845 -->
He cerrado ISSUE-023 (MAJOR) y los 7 MINOR de la 3.ª revisión, y lo he commiteado en el worktree (commit `650b1a1`). He revisado el cambio sin commit que había en §1 Roles y lo he dado por bueno: lo he completado con el cuerpo del tipo 3, las pruebas y las remisiones. No he ejecutado pruebas: en la Fase 1 no hay código que probar. `check-factory.sh` desde el worktree da 528 comprobaciones correctas, 0 errores y 1 aviso, que es el esperado.

**Diseño final del tipo 3** (`database.md` §Qué se crea con `RunSQL`, tipo 3; ahora son dos funciones y tres disparadores):
- **Qué vale `current_odometer_km`:** siempre el `reading_km` de la última lectura vigente de la unidad. Vigente quiere decir no anulada, y también confirmada si P5 crea la confirmación posterior. El orden es el de registro (`id DESC`), el mismo con el que se encadena `previous_km` y se compara el no decrecimiento.
- **`previous_km_fn`** (`BEFORE INSERT`, `SECURITY INVOKER`), en este orden:
  1. bloquea el vehículo con `SELECT ... FOR UPDATE` (MINOR 5);
  2. rechaza la lectura de una unidad `DERIVED`;
  3. ya con una instantánea nueva, rechaza con un error codificado y reintentable la lectura si existe otra de la unidad con `id` mayor (inserción concurrente sin el bloqueo del servicio);
  4. fija `previous_km`.
- **`apply_km_fn`** (`SECURITY DEFINER`, sigue siendo la única) ya no copia `NEW.reading_km`: recalcula desde la tabla. Su cuerpo son dos sentencias fijas, sin ramas, más `RETURN NULL`:
  ```sql
  PERFORM 1 FROM public.vehicles_vehicle WHERE id = NEW.vehicle_id FOR UPDATE;
  UPDATE public.vehicles_vehicle SET current_odometer_km = (
    SELECT r.reading_km FROM public.vehicles_odometer_reading AS r
     WHERE r.vehicle_id = NEW.vehicle_id AND r.voided_at IS NULL
     ORDER BY r.id DESC LIMIT 1)
   WHERE id = NEW.vehicle_id;
  ```
  Con confirmación posterior se añade `AND r.is_confirmed`. El bloqueo va aparte para que dos anulaciones concurrentes de la misma unidad recalculen viendo la anterior.
- **Dos disparadores sobre esa función:** hacen falta dos porque PostgreSQL no admite `OLD` en el `WHEN` de un disparador de `INSERT`.
  - `apply_km_trg`: `AFTER INSERT`, con `WHEN (NEW.is_confirmed)` si hay confirmación posterior. El `WHEN` solo ahorra trabajo, porque la consulta ya filtra (MINOR 4).
  - `apply_km_update_trg`: `AFTER UPDATE OF voided_at` (y `is_confirmed`), con `WHEN (OLD.voided_at IS DISTINCT FROM NEW.voided_at [OR OLD.is_confirmed IS DISTINCT FROM NEW.is_confirmed])`.
- **Si no queda ninguna lectura vigente:** el recálculo da `NULL` y la restricción de `vehicles_vehicle` rechaza la anulación. Para corregir la única lectura, primero se registra la corrección y después se anula la equivocada; el servicio lo comprueba antes para dar un error claro.
- **Inmutables tras la inserción** (MINOR 6): `vehicle_id`, `reading_km`, `previous_km` y el resto de datos de la lectura, porque `fleet_app` solo tiene `UPDATE` en las columnas de anulación (y de confirmación).
- **`fleet_odometer_writer`:**
  - sobre `vehicles_vehicle`: `SELECT (id)` y `UPDATE (current_odometer_km)`, que también le permite el `FOR UPDATE`;
  - sobre `vehicles_odometer_reading`: `SELECT (id, vehicle_id, reading_km, voided_at)`, más `is_confirmed` si existe;
  - `USAGE` en el esquema;
  - su único miembro es `fleet_owner`.

**Resto de hallazgos:**
- **MINOR 2:** `backend.md` §3 tiene una viñeta nueva que obliga a usar `update_fields` en las dos tablas y prohíbe `ModelSerializer.update`, los formularios y el admin con edición. Remite a `database.md` §4, donde hay una prueba de servicio con `SET ROLE fleet_app`.
- **MINOR 3:** en `infra.md:35`, los dos usuarios ACL de Redis usan la base lógica 0. He quitado la frase de la "base lógica distinta".
- **MINOR 7:** la prueba de privilegios lee `pg_auth_members` y `pg_has_role('fleet_app', 'fleet_odometer_writer', 'MEMBER')`. También revisa los privilegios por tabla y por columna con `aclexplode`, que en `vehicles_odometer_reading` se comprueban columna a columna, y que el rol no conserva `CREATE` en el esquema.
- **MINOR 8:** en `ARCHITECTURE.md:196` el `CHECK` dice ahora `actor_username IS NOT NULL AND (actor_id IS NULL) = (actor_username LIKE 'system:%')` y explica por qué.
- **Prueba que pedía la regla** (`database.md` §4):
  - con lecturas de 14800 y 150000, anular la de 150000 deja 14800, y una lectura normal de 15000 se acepta después;
  - una corrección decreciente y la anulación posterior de la equivocada deja el valor de la corrección;
  - anular una lectura que no es la última no cambia nada;
  - anular la única vigente se rechaza;
  - si hay confirmación posterior, confirmar una lectura cambia el valor;
  - un `UPDATE` de `current_odometer_km`, `reading_km` o `vehicle_id` da `InsufficientPrivilege`.

  Añadí pruebas de concurrencia sin el bloqueo del servicio: dos anulaciones y dos inserciones a la vez.
- **Cambio que no pedía la revisión:** en `ARCHITECTURE.md:261`, anular una lectura del cabezal enganchado también publica `UnitOdometerChanged`, porque cambia el kilometraje derivado del remolcado.

ADR-001 no necesita cambios: no menciona el tipo 3, la base de Redis ni `update_fields`. La excepción `SECURITY DEFINER` es más amplia que en la revisión anterior (lee otra tabla y tiene dos sentencias), así que code-reviewer y security-engineer tienen que volver a revisarla.

## INFORME
TASK-ID: TASK-001
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IN_REVIEW
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-001/.claude/rules/stack/database.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-001/.claude/rules/stack/backend.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-001/.claude/rules/stack/infra.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-001/docs/ARCHITECTURE.md
Comandos ejecutados:
- `bash scripts/check-factory.sh` (desde el worktree) → PASS (528 correctas, 0 errores, 1 aviso esperado)
- `git -C .worktrees/TASK-001 add -A && git -C .worktrees/TASK-001 commit -m "TASK-001: recalculate current_odometer_km on void (ISSUE-023) and close 3rd-review MINOR"` → PASS (650b1a1)
Hallazgos:
- ninguno abierto en mi área. ISSUE-023 (MAJOR) y los MINOR 2 a 8 de la 3.ª revisión están resueltos en 650b1a1.
Pendientes:
- technical-lead: nueva revisión de code-reviewer y security-engineer sobre 650b1a1. Que security-engineer revise en especial la excepción `SECURITY DEFINER`, que ahora tiene dos sentencias y lee `vehicles_odometer_reading` por columnas. Cuando la revisión sea favorable, cerrar ISSUE-023.
- technical-lead: la exención `TASK-001:exempt:security_scan` sigue dependiendo del usuario (approve.sh).
- ADR-001: no necesita cambios.
- database-engineer (TASK-004): alinear con `database.md` de 650b1a1, sin duplicar el texto de la regla (enlazar a la regla):
  1. `docs/database/integrity.md` §3, tabla de funciones y disparadores: tres filas. `vehicles_odometer_reading_previous_km_fn`/`_trg` (`BEFORE INSERT`, INVOKER); `vehicles_odometer_reading_apply_km_fn` con `vehicles_odometer_reading_apply_km_trg` (`AFTER INSERT`, `WHEN (NEW.is_confirmed)` si hay confirmación posterior) y con `vehicles_odometer_reading_apply_km_update_trg` (`AFTER UPDATE OF voided_at[, is_confirmed]` con `WHEN (OLD.voided_at IS DISTINCT FROM NEW.voided_at [OR OLD.is_confirmed IS DISTINCT FROM NEW.is_confirmed])`).
  2. integrity.md §3, punto 2: el `BEFORE INSERT` lee el vehículo con `SELECT ... FOR UPDATE`. Después rechaza la lectura si existe otra de la unidad con `id` mayor (código propuesto `ODOMETER_READING_OUT_OF_ORDER`, reintentable). Después aplica el rechazo `DERIVED` y fija `previous_km`.
  3. integrity.md §3, punto 5: sustituir "actualiza `current_odometer_km := reading_km`" y el `WHEN (NEW.is_confirmed AND NEW.voided_at IS NULL)` por la semántica de recálculo: última lectura no anulada (y confirmada) por `id DESC`. Quitar el `WHEN ... NOT OLD.is_confirmed` del disparador de `INSERT`, porque PostgreSQL no admite `OLD` ahí y la confirmación va en `apply_km_update_trg`.
  4. integrity.md §3, punto 6: el cuerpo pasa a ser las dos sentencias de `database.md` (`PERFORM ... FOR UPDATE` + `UPDATE ... SET current_odometer_km = (SELECT ... ORDER BY r.id DESC LIMIT 1)`) con `RETURN NULL`. Privilegios de `fleet_odometer_writer`: además, `SELECT (id, vehicle_id, reading_km, voided_at[, is_confirmed])` sobre `vehicles_odometer_reading`.
  5. integrity.md §3, punto 7: el pendiente escalado queda resuelto. `fleet_app` tiene `UPDATE` por columnas en `vehicles_odometer_reading`: solo `voided_at`, `voided_by_id`, `void_reason` y, si P5 la crea, `is_confirmed`, `confirmed_at`, `confirmed_by_id`. Todo lo demás es inmutable tras la inserción.
  6. integrity.md §3, "Pendiente (P5)": el efecto de anular la última lectura deja de ser propuesta. Es el recálculo de la regla. Anular la única lectura vigente se rechaza por `vehicles_vehicle_distance_values_chk`, y el servicio da antes el error (código propuesto `ODOMETER_LAST_ACTIVE_READING`). Siguen pendientes de P5 el criterio de orden para lecturas con fecha anterior a la última y la definición de "confirmado".
  7. README.md §9.3, línea 187: "dos funciones y tres disparadores" y la descripción del recálculo. Tabla de líneas 202-203: añadir la fila de `apply_km_update_trg`.
  8. README.md §9.5:
     - línea 215, fila de `fleet_odometer_writer`: añadir el `SELECT` por columnas sobre `vehicles_odometer_reading` y que su único miembro es `fleet_owner`;
     - nuevo apartado de `UPDATE` por columnas de `vehicles_odometer_reading`, junto al de `vehicles_vehicle` de la línea 217, con `REVOKE UPDATE` de tabla, la lista concedida y `reverse_sql`;
     - pruebas de las líneas 221-225: comprobar por columna en las dos tablas, `reading_km` con `InsufficientPrivilege`, los miembros con `pg_auth_members` y `pg_has_role('fleet_app','fleet_odometer_writer','MEMBER')` falso, los privilegios del rol con `aclexplode` y los casos de comportamiento de `database.md` §4 (14800/150000/15000, corrección y anulación, anular una que no es la última, anular la única, confirmación, concurrencia).
  9. Índice para el recálculo y la comprobación de orden: `(vehicle_id, id)` en `vehicles_odometer_reading`, o parcial con `WHERE voided_at IS NULL`, con su justificación en `tables/02-vehicles.md` y en README.md §12. Revisar si el índice actual `(vehicle_id, recorded_at DESC)` sigue haciendo falta para el selector con instante.
  10. `tables/12-coupling.md:88` y open-questions P5: anotar que el selector con `at=T` ordena por `recorded_at`. Coincide con `current_odometer_km` (`at=None`) mientras `recorded_at` siga el orden de registro. Si P5 admite lecturas con fecha anterior, el criterio se decide en una sola regla para los dos.
  11. `tables/02-vehicles.md:49`: la descripción de `current_odometer_km` pasa a "última lectura vigente (no anulada y confirmada) en orden de registro; la recalcula el disparador al insertar, anular o confirmar".
- backend-developer (Fase 3): servicios de `vehicles` con `select_for_update` también en la anulación de lecturas, `update_fields` en las dos tablas y la prueba de escritura por columnas de `database.md` §4.
- devops-engineer (Fase 2): URL de Redis con la base 0 para los dos usuarios ACL (`infra.md` §1).
