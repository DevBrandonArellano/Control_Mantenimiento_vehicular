<!-- capturado por capture-report.sh · 2026-11-24 22:26:48 · evento=PostToolUse · agent_id=a3d17d30a60a5c689 -->
ISSUE-007 is resolved in the design. `docs/database/` in the TASK-004 worktree now models unit types, MTOP configuration, coupling history with derived mileage, ANT license categories and points, and company and unit documents. It is committed in two commits (676ac68, 3a591af), with no migrations or code. `build` and `test_unit` came back NOT_CONFIGURED (no stack until ADR-001), not PASS. `state.sh gate` gives `implementation PASS` for IMPLEMENTED. For VERIFIED it lacks the code-reviewer and documentation-engineer reports, and ISSUE-007 is still open.

## Tables and constraints, new or changed

**New**
- **`vehicles_unit_type`**: configurable catalog with `is_motorized` and no default. Preload: RIGID_TRUCK, TRACTOR_TRUCK, DUMP_TRUCK, SEMITRAILER, TRAILER. It has `UNIQUE (id, is_motorized)` so other tables can point a composite FK at it.
- **`vehicles_axle_configuration`**: the MTOP configuration is a **catalog, not an attribute**.
  - Why: the codes come from a closed official table that changes by resolution, each code carries its own data (axles, maximum weight, regulation reference), and free text breaks reports.
  - `scope` is UNIT or COMBINATION.
  - Preload: 2D, 3A, 3S2, 3S3, 2R2. Weights and regulation reference stay empty, marked "a verificar".
- **`vehicles_unit_type_coupling_rule`**: which motorized type can tow which towed type. Composite FKs to `(id, is_motorized)` mean a towed type can never be a towing unit (cabezal).
- **`vehicles_coupling`** (new file `tables/12-coupling.md`): towing unit, towed unit, from/to and the towing unit's km at coupling and uncoupling.
  - Composite FKs to `vehicles_vehicle (id, unit_type_id)` and to the type rule. Together these guarantee that only a motorized unit allowed to tow acts as towing unit.
  - Exclusion on `(towed_vehicle_id, coupling_period)`: a towed unit cannot be on two towing units at once, and history cannot overlap. A second exclusion on `(towing_vehicle_id, hitch_position, period)`.
  - `hitch_position = 1` is an assumption. Allowing several towed units only means dropping a `CHECK`, without redoing the table.
  - CHECKs ensure no segment subtracts km.
  - Logical voiding: a correction is void plus re-register, audited as `COUPLING_CORRECTION`.
- **View `vehicles_unit_odometer`**: current km of every unit.
  - Source of truth: own readings (odometer, or hubodometer if fitted). Otherwise `DERIVED`, computed as `derived_initial_km` plus closed segments plus the open segment.
  - A plain view, so no derived value is ever stored that could go stale. Not a materialized view, which would lag between refreshes. Not app-side calculation, which would repeat the formula across several consumers.
  - It feeds tires (snapshots in the unit's own km), maintenance plans and alerts.
  - Derived km only goes down through an authorized, audited correction. A downward correction of a towing unit below the km of an open coupling is rejected.
- **`drivers_license_category_rule`**: unit type plus gross weight (PBV) maps to allowed categories, using a weight range (more than X, up to Y) with a GiST exclusion. Preload follows PROJECT.md: rigid ≤3.5 t → C; >3.5 t, dump truck, tractor and towed units → E; G has no rows.
- **`drivers_license_points_record`**: history of observed balances (`>= 0`, one per driver and day). Recommended over balance-only or a movement ledger (DB-10).
- **`documents_company_document`**: company documents (ANT authorization).
- **`documents_document_type_unit_type`**: which unit types each document type applies to.
- **`documents_vehicle_document_requirement`**: per-unit exception. Covers the MTOP certificate, which is required only for a unit that exceeds the weights-and-dimensions table.

**Changed**
- **`vehicles_vehicle`**:
  - Adds `unit_type_id`, a copied `is_motorized` (guaranteed by composite FK), `axle_configuration_id`, `gross_vehicle_weight_kg` and `distance_source` (ODOMETER, HUBODOMETER or DERIVED).
  - `engine_number`, `fuel_type_id` and `current_odometer_km` are now nullable, with CHECKs that make them depend on `is_motorized`. `derived_initial_km` is added.
  - **`required_license_category_id` is removed**; the category comes from the type-and-weight rule.
- **`vehicles_odometer_reading`**: new sources COUPLING and UNCOUPLING.
- **`drivers_driver_license`**: `renewal_of_id` (unique).
- **`drivers_license_category`**: preloaded with C, E and G.
- **`documents_document_type`**:
  - New columns `level` (COMPANY or UNIT), `has_expiry`, `requires_attachment` and `is_mandatory`.
  - The six-type preload from PROJECT.md is loaded as editable data.
  - Alert lead times are per-type thresholds, not a column.
- **`documents_vehicle_document`**: now has a level column with a composite FK, and `renewal_of_id`.
- **`documents_attachment`**: the exclusive owner arc goes from 7 to 9 FKs.
- **`notifications_*`**:
  - New rule `LICENSE_POINTS_LOW`.
  - New threshold unit `POINTS`.
  - Thresholds can carry `document_type_id`.
  - Alerts gain `company_document_id`, `license_points_record_id` and `document_type_id`, and the target CHECK now admits company alerts.
- **`tires_tire_position_layout`**: `unit_type_id` and `axle_configuration_id`.
- **`inspections_template`**: `unit_type_id`, with uniqueness by purpose and type.
- **Text-only updates**: assignment validation now uses the category rule, documents explicitly do not block, and new audit actions are listed. The maintenance and tire formulas use the view.
- **Removed wording**: SOAT is replaced by SPPAT, which is part of the AMT registration. Mentions of offline mode and tablets are gone.
- **Composite FKs and the view**: Django does not create them, so they go in `RunSQL`. I left that as a decision for TASK-001, alongside the triggers.

## Questions for the user (new)
1. **DB-6** Can a towing unit pull one towed unit or several at once?
   - Options: A, one; B, several, with a maximum per type.
   - Recommendation: A, which is the current assumption.
   - Blocks: the final MILESTONE-03 preload.
2. **DB-7** Is the towed unit assigned to the driver?
   - Options: A, no, it is deduced from the coupling history; B, yes, through its own assignment table, and the towed unit becomes ASSIGNED.
   - Recommendation: A.
   - Blocks: MILESTONE-06 and the meaning of ASSIGNED for towed units (P4).
3. **DB-8** License category check (safety rule).
   - Part 1, which units are checked: A, only the motorized one; B, the motorized one plus each coupled unit; C, the motorized one with the combination weight.
   - Part 2, a unit with no rule configured: A, reject; B, warn.
   - Recommendation: B for part 1 and A for part 2, not applied without confirmation.
   - Blocks: MILESTONE-06.
4. **DB-9** Do low or zero license points block assignment?
   - Options: A, alert only; B, block below a threshold; C, block only at zero.
   - Recommendation: A, and verify whether ANT suspends the license at zero.
   - Blocks: MILESTONE-06.
5. **DB-10** How are points recorded?
   - Options: A, current balance only; B, history of observed balances; C, a movement ledger.
   - Recommendation: B, which is the current design. Whether points survive a renewal is to be verified.
   - Blocks: MILESTONE-05.
6. **DB-11** Do towed units get their own weekly inspection?
   - Options: A, yes, with a template per unit type; B, inspect the combination with the towing unit; C, no separate inspection.
   - Recommendation: A.
   - Blocks: MILESTONE-05.
7. **DB-12** What happens when a hubodometer or odometer is installed, fails or is replaced?
   - Options: A, treat it as a mileage correction; B, an instruments table with an offset.
   - Recommendation: B, because with A a new meter starting at zero breaks the tire and plan segments.
   - Blocks: MILESTONE-04 if any unit changes meter.
8. **DB-13** (safety) Does a hold on a towed unit stop it being coupled, and does it block the departure of the towing unit it is coupled to?
   - Options: A or B for each.
   - Recommendation: A and A (SPEC §6 rule 6), but the user decides.
   - Blocks: MILESTONE-05 and MILESTONE-06.
9. **DB-14** Which MTOP code goes on an articulated unit?
   - Options: A, the combination code on each unit (e.g. 3S2); B, its own code, with the combination recorded on the coupling.
   - Recommendation: A, plus the actual combination on the coupling when it differs.
   - Blocks: the MILESTONE-03 configuration preload.
10. **DB-15** Which unit types tow which?
    - Proposed preload: tractor → semitrailer and rigid → trailer; nothing for dump trucks.
    - Recommendation: confirm, and say whether any dump truck or rigid truck in the fleet tows.
    - Blocks: the MILESTONE-03 coupling-rule preload.

Marked "a verificar", not turned into rules: the current version of the MTOP weights table and its maximum weights; whether the AMT inspects semitrailers separately (they are included in the preload because it only produces alerts, and the user can remove the rows); the validity of the MTOP certificate; and what happens to points at renewal.

## INFORME
TASK-ID: TASK-004
Agente: database-engineer
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\README.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\er-model.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\integrity.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\open-questions.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\02-vehicles.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\03-maintenance.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\04-tires.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\05-inspections.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\06-drivers.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\07-assignments.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\08-notifications.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\09-audit.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\10-documents.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\11-catalogs.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\12-coupling.md (nuevo)
Comandos ejecutados:
- `git -C .worktrees/TASK-004 commit` → PASS (676ac68, 3a591af)
- `bash scripts/evidence.sh run TASK-004 build` → NOT_CONFIGURED (sin stack; ADR-001 en PROPOSED)
- `bash scripts/evidence.sh run TASK-004 test_unit` → NOT_CONFIGURED
- `bash scripts/state.sh gate TASK-004` → PASS (implementation PASS; VERIFIED pendiente de informes de code-reviewer y documentation-engineer y del cierre de ISSUE-007)
Hallazgos:
- [MINOR] docs/database/README.md:§9 — las FK compuestas y la vista `vehicles_unit_odometer` requieren `RunSQL`; su admisión es una decisión de arquitectura de TASK-001 (si se rechaza, esas reglas pasan a disparador o servicio) → software-architect
Pendientes:
- Respuestas del usuario a DB-6 a DB-15 (open-questions.md), en especial las de seguridad operativa DB-8, DB-9 y DB-13.
- Normativa a verificar: Tabla MTOP vigente y pesos máximos, revisión técnica AMT de semirremolques, vigencia del certificado MTOP, conservación de puntos al renovar.
- Campos por tipo de documento y antelación de las alertas (pendiente en docs/PROJECT.md).
- Revisión de code-reviewer y documentation-engineer (R2); technical-lead debe cerrar ISSUE-007.
- Migraciones irreversibles: ninguna (sin migraciones en esta tarea).
