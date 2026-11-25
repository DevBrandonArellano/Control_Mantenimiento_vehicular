<!-- capturado por capture-report.sh · 2026-11-25 09:01:29 · evento=PostToolUse · agent_id=afe0d050f2f4a9e3a -->
Revisión de TASK-004 (diff `8357076..1a4b8e2`, HEAD `1a4b8e2`, worktree limpio). He leído el diff completo y contrastado README.md, integrity.md, er-model.md, open-questions.md y todas las fichas de `tables/` con `.claude/rules/stack/database.md` de TASK-001 en `650b1a1`.

**Veredicto: CAMBIOS_REQUERIDOS.** Los tres ISSUE están cerrados en el fondo. Queda un MAJOR por texto de la regla copiado en vez de enlazado, que es justo lo que pediste comprobar.

**ISSUE-008 (CHECK con NULL): cerrado.**
- `README.md:106-113`: el bloque [V] y la regla general exigen `IS NOT NULL`.
- Los cinco CHECK citados exigen el `IS NOT NULL` o, si la columna puede ser nula, admiten el NULL a propósito: `tables/02-vehicles.md:114` y `:172`, `tables/06-drivers.md:99`, `tables/07-assignments.md:54`.

**ISSUE-009 (dirección de las FK): cerrado.**
- Repasé los destinos de FK de cada ficha. Ninguna apunta a un módulo superior o del mismo nivel, salvo las columnas de actor hacia `users_user`, que son la excepción admitida.
- Los vínculos viven en el módulo del dominio (README § 15).
- Las FK compuestas que cruzan apps van hacia abajo: `assignments → inspections` y `documents → alerts`.

**ISSUE-021 (tipo 3): alineado con la regla en contenido.**
- Dos funciones y tres disparadores. `apply_km_fn` recalcula por `id DESC` y no copia `NEW.reading_km`.
- El `BEFORE INSERT` hace `FOR UPDATE`, rechaza las unidades `DERIVED` y las lecturas fuera de orden, y fija `previous_km`.
- `UPDATE` por columnas: comprobé columna a columna `vehicles_vehicle` y `vehicles_odometer_reading` contra las fichas.
- `fleet_odometer_writer` tiene exactamente los privilegios de la regla.
- Índice `vehicle_order_idx (vehicle_id, id)` completo, justificado.
- Pruebas de presencia, de privilegios, de comportamiento y de concurrencia incluidas.
- Nombres de 63 caracteres o menos; comprobé el más largo.
- La lista del tipo 4 coincide con las 14 tablas con [V] más los 7 adjuntos.

**Las 6 MINOR previas de code-reviewer y las 6 de software-architect siguen cerradas.**

**Hallazgos**

1. **[MAJOR]** Se copia texto de la regla en lugar de enlazarlo. Incumple `documentation-policy.md` ("nadie duplica información que ya vive en otro sitio: se enlaza"), y los propios documentos dicen que no repiten la regla (`README.md:215`, `integrity.md:57`). Copias:
   - `integrity.md:82-87` reproduce casi entera la "Excepción `SECURITY DEFINER`": el cambio de dueño con `GRANT/REVOKE CREATE`, los privilegios de `fleet_odometer_writer`, el `search_path`, el cuerpo SQL literal y el `REVOKE EXECUTE`.
   - `README.md:221` repite otra vez los privilegios de `fleet_odometer_writer`, ya en `integrity.md:83` y en la regla.
   - `README.md:230-242` copia las pruebas de `database.md` § 1 (Pruebas) y § 4 casi palabra por palabra, aunque dice "además de las comprobaciones generales de la regla".

   Hoy todo coincide con `650b1a1`, pero si el usuario cambia la regla al aprobar TASK-001 habrá que reconciliar tres copias. Corrección: dejar solo lo propio del esquema (listas de columnas por tabla, tablas de solo inserción, nombres, índice, `vehicles_vehicle_distance_values_chk`, `ODOMETER_LAST_ACTIVE_READING`, `ODOMETER_READING_ON_DERIVED_UNIT`), enlazar la regla para el resto y tener una sola copia interna de los privilegios (README § 9.5, con `integrity.md` § 3 enlazándola). Dueño: database-engineer.

2. **[MINOR]** `integrity.md:289` dice "Montajes y eventos de solo inserción", y `tables/04-tires.md:121` describe `tires_tire_event` como "Solo inserción". Ahora "de solo inserción" tiene sentido estricto (tipo 2, sin [V]), y `integrity.md` § 5.1 y `README.md:81` clasifican montajes y eventos como tipo 1 con [V]. Hay que cambiar el término. Dueño: database-engineer.

3. **[MINOR]** `integrity.md:57` y `:88` dicen que `current_odometer_km` "vale siempre" la última lectura vigente. La base no garantiza que el alta registre la lectura `INITIAL`: una unidad puede quedar con valor y sin lecturas. Conviene añadirlo a la tabla de § 9 como regla de SERVICIO más una consulta de consistencia en `src/database/scripts/` (unidad no `DERIVED` sin lectura vigente, o valor distinto de su última lectura). Dueño: database-engineer.

4. **[MINOR]** `tables/05-inspections.md:203` dice "Tabla protegida (solo inserción, sin `DELETE`)" sin mencionar que tampoco admite `UPDATE` ni enlazar `integrity.md` § 5.1 (tipo 2). Las fichas de los seis `<app>_alert_link` tampoco enlazan § 5.1. Dueño: database-engineer.

**Escalado a technical-lead:** la excepción `SECURITY DEFINER` y los privilegios por columna son diseño sensible de seguridad. No veo defecto en él, pero recomiendo que security-engineer lo revise como mucho en la tarea que escriba las migraciones e `initdb` (que será R3).

## INFORME
TASK-ID: TASK-004
Agente: code-reviewer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (README.md § 9.5 e integrity.md § 3 punto 6: sustituir el texto copiado de database.md por enlaces; integrity.md § 16 y tables/04-tires.md: término "solo inserción")
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-004 log --oneline -8` → PASS
- `git -C .worktrees/TASK-004 diff --stat 8357076 1a4b8e2` → PASS
- `git -C .worktrees/TASK-004 diff 8357076 1a4b8e2` → PASS
- `git -C .worktrees/TASK-001 show 650b1a1:.claude/rules/stack/database.md` → PASS
- `grep` de los CHECK de ISSUE-008, de los destinos de FK por ficha, de los bloques [V] y de referencias obsoletas en docs/database → PASS
- `bash scripts/evidence.sh status TASK-004` → PASS (implementation y documentation PASS; build, test_unit, test_integration, lint y security_scan NOT_CONFIGURED)
Hallazgos:
- [MAJOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/integrity.md:82-87 — copia casi entera la "Excepción SECURITY DEFINER" de database.md § 1 (cambio de dueño, privilegios, search_path, cuerpo SQL literal, REVOKE EXECUTE) en lugar de enlazarla; incumple documentation-policy y contradice integrity.md:57 ("aplica y no repite") → database-engineer
- [MAJOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/README.md:221 y :230-242 — privilegios de fleet_odometer_writer copiados (también en integrity.md:83) y pruebas de database.md § 1 (Pruebas) y § 4 copiadas casi palabra por palabra pese a README.md:215 ("que no se repiten"); dejar solo lo propio del esquema y enlazar el resto → database-engineer
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/integrity.md:289 — "Montajes y eventos de solo inserción" contradice § 5.1 (son tipo 1 con [V]) → database-engineer
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/04-tires.md:121 — tires_tire_event descrita como "Solo inserción", pero tiene [V] y es tipo 1 (integrity.md § 5.1, README.md:81) → database-engineer
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/integrity.md:57 — "vale siempre" no lo garantiza la base si el alta no registra la lectura INITIAL (integrity.md:88); añadirlo a § 9 como SERVICIO más una consulta de consistencia → database-engineer
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/05-inspections.md:203 — dice "sin DELETE" pero no "sin UPDATE" ni enlaza integrity.md § 5.1 (tipo 2); tampoco lo enlazan las fichas de los seis <app>_alert_link → database-engineer
Pendientes:
- database-engineer: corregir el MAJOR (enlazar en lugar de copiar) y los MINOR; después, nueva revisión de code-reviewer
- technical-lead: ISSUE-008, ISSUE-009 e ISSUE-021 se pueden cerrar por contenido (verificados en 1a4b8e2); el MAJOR de duplicación es nuevo y puede registrarse como issue
- technical-lead: recomendar a security-engineer la revisión del diseño SECURITY DEFINER y de los privilegios por columna, como mucho en la tarea R3 de migraciones e initdb
- Criterios NOT_CONFIGURED (build, test_unit, test_integration, lint, security_scan): para VERIFIED hace falta configurarlos o una exención del usuario
- Si la regla de TASK-001 cambia al aprobarse, hay que reconciliar docs/database (README.md:4)
