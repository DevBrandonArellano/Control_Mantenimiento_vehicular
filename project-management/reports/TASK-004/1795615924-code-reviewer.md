<!-- capturado por capture-report.sh · 2026-11-25 09:12:04 · evento=PostToolUse · agent_id=a5c37011507734dcb -->
He revisado el diff completo `1a4b8e2..74af194` (un commit, 9 archivos de `docs/database/`; worktree limpio en `74af194`). Lo he comparado con `.claude/rules/stack/database.md` de TASK-001 en `650b1a1`, que no ha cambiado desde entonces.

**Veredicto: APROBADO.** No hay BLOCKER ni MAJOR. Queda un MINOR de redacción sobre `id`.

**ISSUE-029 [MAJOR]: cerrado.**
- **`integrity.md` § 3, punto 6 (líneas 82-85):** ya no reproduce la excepción `SECURITY DEFINER`, el cambio de dueño, el `search_path`, el cuerpo SQL ni el `REVOKE EXECUTE`. Enlaza la regla y deja solo lo propio del esquema: nombres, tablas, el enlace a la copia única de privilegios y el enlace a las pruebas.
- **`README.md` § 9.5 (líneas 214-244):**
  - Los atributos de los roles, la pertenencia (`fleet_owner` como único miembro) y el mecanismo `REVOKE`/`GRANT` se remiten a la regla.
  - Los privilegios por columna de `fleet_odometer_writer` aparecen en un solo sitio interno (tabla de roles), y `integrity.md:84` la enlaza como "copia única".
  - Las pruebas que se habían copiado se sustituyen por lo que aporta el esquema: listas, la comprobación de `id`, el dueño de las funciones, las tablas para `SET ROLE`, los nombres y códigos de error, y la prueba del alta.
- **No quedan copias:** el grep de `GRANT CREATE`, `REVOKE EXECUTE`, `pg_temp`, `rolcanlogin`, `aclexplode` y "único miembro" en `docs/` no devuelve nada fuera del enlace de `integrity.md:82`.
- **Coincide con la regla:** lo que queda en `README.md` (por ejemplo, el `DELETE` que se concede en la migración, las clases de `SET ROLE` y `ODOMETER_READING_ON_DERIVED_UNIT`) concuerda con `database.md:34-46`, `:68` y `:137-147`.

**ISSUE-030 [MINOR]: cerrado, los seis puntos.**
1. **"Solo inserción":**
   - `integrity.md:291` y `tables/04-tires.md:121` describen ahora montajes y eventos como protegidos con anulación (tipos 1 y 4).
   - `tires_tire_event` tiene de verdad el bloque [V] y no tiene `updated_at`.
   - El resto de usos del término en `docs/database/` es correcto (auditoría, enmiendas, cambios de estado, vínculos).
2. **Regla de servicio del alta y consulta de consistencia:**
   - `integrity.md:57` dice "debe valer" en lugar de "vale siempre", y el nuevo punto 8 (`:87-89`) explica el hueco de la base, la prueba del servicio y la consulta en `src/database/scripts/`.
   - Hay una fila nueva en la tabla de § 9 (`:203`) y está enlazada en `README.md:239`.
3. **Fichas:**
   - Las seis `<app>_alert_link` (`02:191`, `03:187`, `04:174`, `05:188`, `06:135`, `10:198`) y `inspections_inspection_hold` (`05:204`) enlazan § 5.1 y dicen "sin `UPDATE` ni `DELETE`".
   - Comprobé que ninguna de esas siete fichas tiene [V], [T] ni `updated_at`, así que encajan con el tipo 2.
4. **Nota sobre `id`:** está en `README.md:230`, y la prueba exige falso en `id` (`README.md:236`).
5. **DB-12:**
   - `open-questions.md:99` y `tables/02-vehicles.md:81` explican por qué el paso DERIVED ↔ HUBODOMETER es imposible hoy.
   - Es correcto en los dos sentidos: `vehicles_vehicle_distance_values_chk` (`02-vehicles.md:70`) obliga a cambiar `current_odometer_km` de nulo a valor o al revés, y `fleet_app` no tiene privilegio sobre esa columna.
6. **`UnitOdometerChanged` al anular:**
   - Está en `integrity.md:95`.
   - Coincide con `docs/ARCHITECTURE.md:261` de TASK-001 (`on_commit`, la unidad y los remolcados afectados, RF-ENG-05).
   - La sección solo existe en la rama de TASK-001. Es la misma dependencia ya declarada en `README.md:4`, igual que las referencias anteriores a "Vínculos entre módulos".

**Enlaces:** todos resuelven. `integrity.md` § 5.1 y § 9, `README.md` § 9.3 y § 9.5, el bloque "**Pruebas**" de `README.md:232`, `tables/02-vehicles.md` y `open-questions.md` existen, y las rutas relativas `../` de las fichas son correctas.

**Hallazgo**
- **[MINOR]** `README.md:230` dice que excluir `id` "no contradice la regla". La regla dice literalmente lo contrario: `database.md:36` concede "todas las columnas salvo `current_odometer_km`", y la prueba de `database.md:46` espera "positiva en todas salvo `current_odometer_km`". Sin embargo, `README.md:236` exige falso en `id`. El diseño es el más seguro y la diferencia ya está registrada en ISSUE-031, así que no bloquea. Basta con decir que difiere de la letra de la regla hasta que se resuelva ISSUE-031, en lugar de afirmar que no la contradice. Dueño: database-engineer.

**Escalado (sin cambios desde mi informe anterior):** el diseño `SECURITY DEFINER` y los privilegios por columna deberían pasar por security-engineer como mucho en la tarea R3 de migraciones e `initdb`.

## INFORME
TASK-ID: TASK-004
Agente: code-reviewer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-004 log --oneline 1a4b8e2..74af194` → PASS
- `git -C .worktrees/TASK-004 diff --stat 1a4b8e2 74af194` → PASS
- `git -C .worktrees/TASK-004 diff 1a4b8e2 74af194` → PASS
- `git -C .worktrees/TASK-001 log --oneline -5` (la regla sigue en 650b1a1) → PASS
- `grep` en docs/database de "solo inserción", "vale siempre", textos copiados de la regla (GRANT CREATE, REVOKE EXECUTE, pg_temp, rolcanlogin, aclexplode, único miembro) y [V]/updated_at en las fichas de los vínculos → PASS
- `grep` de UnitOdometerChanged, RF-ENG-05 y §Kilometraje de las unidades en ARCHITECTURE.md (TASK-001 y TASK-004) → PASS
- `bash scripts/evidence.sh status TASK-004` → PASS (implementation y documentation PASS; build, test_unit, test_integration, lint y security_scan NOT_CONFIGURED; informes de code-reviewer y software-architect STALE)
Hallazgos:
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/README.md:230 — dice que excluir id del UPDATE "no contradice la regla", pero database.md:36 y :46 dicen literalmente "todas salvo current_odometer_km", y README.md:236 exige falso en id; decir que difiere de la letra de la regla hasta que se resuelva ISSUE-031 → database-engineer
Pendientes:
- technical-lead: ISSUE-029 e ISSUE-030 se pueden cerrar (verificados en 74af194)
- software-architect: su informe está STALE; hace falta revisar de nuevo 74af194
- Criterios NOT_CONFIGURED (build, test_unit, test_integration, lint, security_scan): para VERIFIED hace falta configurarlos o una exención del usuario
- Las referencias a docs/ARCHITECTURE.md §Kilometraje de las unidades solo resuelven cuando se integra TASK-001 (dependencia ya declarada en README.md:4)
- security-engineer: revisión del diseño SECURITY DEFINER y de los privilegios por columna, como mucho en la tarea R3 de migraciones e initdb
