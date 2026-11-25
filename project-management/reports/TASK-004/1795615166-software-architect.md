<!-- capturado por capture-report.sh · 2026-11-25 08:59:26 · evento=PostToolUse · agent_id=adf20fe656624f5d9 -->
Revisé la arquitectura del diseño en `docs/database/` en HEAD `1a4b8e2`. Mi veredicto es APROBADO: no encontré problemas BLOCKER ni MAJOR. ISSUE-008, ISSUE-009 e ISSUE-021 están resueltos en el diseño y se pueden cerrar. Quedan 4 MINOR.

**ISSUE-009 [MAJOR]: resuelto.**
- Recorrí todas las FK de `tables/*.md` y las relaciones de los diagramas de `er-model.md`. No hay ninguna FK de un módulo inferior hacia uno superior ni hacia uno sin camino en el grafo de `ARCHITECTURE.md`. La única excepción son las columnas de actor de la regla 5.
- Los vínculos viven en el módulo de cada dominio:
  - los seis `<app>_alert_link`;
  - `inspections_inspection_hold`;
  - `incidents_incident.vehicle_hold_id`;
  - las FK de cambio de estado en `assignments_assignment` y en `maintenance_record`;
  - `tires_vehicle_tire_layout`;
  - una tabla de adjuntos concreta por dueño.
- Las dos FK compuestas que cruzan apps van hacia abajo (`assignments → inspections` y `documents → alerts`), como dice README §9.2.
- `assignments_license_category_rule` vive en `assignments`. README §15 coincide con `ARCHITECTURE.md` §Vínculos entre módulos.

**ISSUE-021: resuelto y alineado con `database.md` del commit `650b1a1`.**
- **Funciones y disparadores:** el tipo 3 tiene dos funciones y tres disparadores, con los mismos nombres que la regla.
  - El `BEFORE INSERT` es INVOKER: bloquea la unidad con `FOR UPDATE`, rechaza las unidades `DERIVED` y las lecturas fuera de orden (`ODOMETER_READING_OUT_OF_ORDER`, reintentable) y fija `previous_km`.
  - `apply_km_fn` recalcula por `id DESC` y no copia `NEW.reading_km`. Tiene las dos sentencias fijas más `RETURN NULL`, `search_path` con `pg_temp` al final, `REVOKE EXECUTE FROM PUBLIC` y dueño `fleet_odometer_writer` (con el `GRANT`/`REVOKE CREATE` temporal).
  - El disparador de `INSERT` no lleva `WHEN` con `OLD`, y el de `UPDATE` es `OF voided_at` con `IS DISTINCT FROM`.
- **Privilegios:** `UPDATE` por columnas en las dos tablas de la lista cerrada, con `REVOKE` de tabla y `reverse_sql`. `fleet_odometer_writer` tiene exactamente los privilegios de la regla y un solo miembro, `fleet_owner`.
- **Pruebas:** coinciden con `database.md` §1 y §4 (`has_column_privilege`, `aclexplode`, `pg_auth_members`, `pg_has_role`, comportamiento y concurrencia).
- **Otros puntos:** el paso a tablas de solo inserción con el tipo 2 y la congelación de plantillas con el tipo 5 son coherentes con la regla. Los nombres caben en 63 caracteres; comprobé el más largo.

**ISSUE-008: resuelto.** Todos los `CHECK` de texto no vacío sobre columnas que admiten NULL llevan `IS NOT NULL` explícito: bloque [V], `correction_chk`, `hold_release_chk`, `points_record_source_chk`, y `assignments_assignment_cancel_chk`, que no deja pasar NULL. Los que quedan sin `IS NOT NULL` están sobre columnas `NOT NULL` y lo justifican.

**Coherencia con `ARCHITECTURE.md`:** módulos, prefijos y catálogos coinciden. La auditoría coincide (inmutable con el tipo 2, `actor_username` `NOT NULL` con el `CHECK` en los dos sentidos). La anulación lógica también (gestor por defecto sin filtrar, servicio `void_*`). `UnitOdometerChanged` aparece en `tables/12-coupling.md:114`; el hallazgo 3 pide citarlo también en la anulación.

## INFORME
TASK-ID: TASK-004
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-004 diff 8357076 1a4b8e2` → PASS
- `git -C .worktrees/TASK-001 show 650b1a1:.claude/rules/stack/database.md` → PASS
- `git -C .worktrees/TASK-001 show 650b1a1:docs/ARCHITECTURE.md` → PASS
- recorrido con grep de las FK de `tables/*.md`, de las relaciones de `er-model.md` y de los `CHECK` con `char_length(btrim(...))` → PASS
Hallazgos:
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/README.md:227 y :233 — el diseño excluye `id` además de `current_odometer_km` del `UPDATE` por columnas de `vehicles_vehicle`. La regla `database.md` (650b1a1, líneas 36 y 46) dice "todas salvo `current_odometer_km`" y su prueba espera positivo en todas las demás, también `id`. La prueba de §9.5 recorre `pg_attribute` y no dice qué espera para `id`. La opción más estricta (sin `UPDATE` sobre `id`) es la buena: la regla debe nombrar `id` y la prueba del diseño debe esperar falso en `id` → software-architect (regla, en TASK-001) y database-engineer (prueba)
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/02-vehicles.md:81 — `fleet_app` tiene `UPDATE` sobre `distance_source`, pero no puede hacer el paso HUBODOMETER↔DERIVED. Exige escribir `current_odometer_km`, sobre la que no tiene privilegio; `vehicles_vehicle_distance_values_chk` lo rechaza y el tipo 3 rechaza las lecturas de una unidad DERIVED. Hay que anotar en DB-12 (↔ P5, P45, P57) que, si el usuario admite ese cambio, cambia la regla de stack (lista cerrada) → database-engineer
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/integrity.md:94 — anular una lectura ahora puede bajar `current_odometer_km`. El apartado debería remitir a que el servicio de anulación publica `UnitOdometerChanged` tras el commit para la unidad y para los remolcados enganchados (`ARCHITECTURE.md` §Kilometraje, RF-ENG-05), para que `maintenance` y `tires` se reevalúen. Hoy solo lo dice de forma genérica `tables/12-coupling.md:114` → database-engineer
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/integrity.md:88 — que `current_odometer_km` sea la última lectura vigente solo se cumple desde la lectura `INITIAL`. Nada en la base impide dar de alta una unidad no DERIVED sin lecturas. Conviene añadir esa comprobación a la consulta de consistencia de `src/database/scripts/` y pedir una prueba del servicio de alta → database-engineer
Pendientes:
- technical-lead: cerrar ISSUE-008, ISSUE-009 e ISSUE-021 con este informe y registrar los 4 MINOR si procede.
- La validez del diseño depende de `database.md` y `ARCHITECTURE.md` en el commit `650b1a1` de TASK-001: si cambian al aprobarse TASK-001, hay que reconciliar.
- `build` y `test_unit` están NOT_CONFIGURED: para VERIFIED hace falta que el usuario los exima (`approve.sh`) o configurarlos.

