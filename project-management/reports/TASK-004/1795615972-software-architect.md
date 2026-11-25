<!-- capturado por capture-report.sh · 2026-11-25 09:12:52 · evento=PostToolUse · agent_id=a4139869677f667ae -->
I reviewed the change 1a4b8e2..74af194 in TASK-004. My verdict is CAMBIOS_REQUERIDOS: there is one MAJOR, plus two MINOR.

**What the change gets right (ISSUE-029 and ISSUE-030 are fixed):**
- **Nothing was lost by linking instead of copying.** Every item removed from README §9.5 and integrity.md §3.6 is still covered by `database.md` in the TASK-001 worktree (commit 650b1a1):
  - in §1 Roles (lines 34, 41, 46): never `TRUNCATE`/`REFERENCES`/`TRIGGER`, sequences, `NOLOGIN`, `fleet_owner` as the only member, `aclexplode`, `pg_auth_members`, `pg_has_role`;
  - in §1 Excepción `SECURITY DEFINER` (lines 82-96): owner, temporary `GRANT`/`REVOKE CREATE`, `search_path` with `pg_temp`, the two fixed statements, `REVOKE EXECUTE`;
  - in §4 (lines 137-147): `prosecdef`, `proconfig`, the three triggers, the behaviour cases and concurrency.
  
  What stays in the design is what belongs to this schema: names, table lists, the extra `proowner` check, the `DERIVED` case and the error codes.
- **Table lists agree.** The ten type-2 tables in README §9.3 match integrity.md §5.1, and every table card now links to §5.1. `tires_tire_event` and `tires_tire_mount` are now protected with voiding (types 1 and 4, with [V]), consistent with §9.3 and with integrity.md:291.
- **Modules and dependencies.** `UnitOdometerChanged` on void is published by the `vehicles` service after commit, as `ARCHITECTURE.md:261` defines; the database publishes nothing. The unit-creation rule is placed correctly: a service rule (backend-developer) plus a consistency query in `src/database/scripts/` (database-engineer), as rule §2 allows. DB-12 and `02-vehicles.md` agree.

**The MAJOR: voiding a towing unit's reading is not guarded.** I missed this in my previous review; the paragraph added at integrity.md:95 makes it visible.
- Since ISSUE-021, voiding the last reading can lower `current_odometer_km`. For a towing unit with an open coupling segment, that lowers or makes negative the derived km of the trailer.
- The design only guards a downward correction (integrity.md:202 and :263, `tables/12-coupling.md:118`), and voiding is a separate path. Example: the typo case of the rule itself. A reading of 150000, a coupling declared at 150000, then voiding the 150000 leaves the towing unit at 14800 and a segment of -135200.
- The same applies to voiding a reading referenced by `vehicles_coupling.coupling_reading_id` or `uncoupling_reading_id`: the coupling is left pointing at a voided reading.
- The consistency query at `12-coupling.md:105` only detects this after a restore. `ARCHITECTURE.md` RT-20 requires the service to prevent segments that subtract km.

## INFORME
TASK-ID: TASK-004
Agente: software-architect
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-004 log --oneline -5` → PASS
- `git -C .worktrees/TASK-004 diff 1a4b8e2 74af194` → PASS
- read of `.worktrees/TASK-001/.claude/rules/stack/database.md` (§1-§4) and `.worktrees/TASK-001/docs/ARCHITECTURE.md` (§Kilometraje) → PASS
- grep of `integrity.md` §3, §5.1, §9, §13, `README.md` §9.3-§9.5 and `tables/12-coupling.md` → PASS
Hallazgos:
- [MAJOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/integrity.md:95, :202 and :263 (and tables/12-coupling.md:118) — voiding the last reading of a towing unit can make an open coupling segment negative (towing unit km below `towing_km_at_coupling`), and only the downward correction is guarded. Voiding a reading referenced by `vehicles_coupling.coupling_reading_id`/`uncoupling_reading_id` also has no rule. Add a service rule to the void service, with the towing unit's row locked: reject, or require correcting the coupling first (same P57 E3 choice), when it would leave a segment negative, and reject voiding a reading referenced by a coupling (or require `COUPLING_CORRECTION` in the same transaction). Extend the §9 table row, §13 and `12-coupling.md:118` to say "correction or voiding", run the negative-segment query in the integration tests too, and ask backend-developer for the service test → database-engineer
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/README.md:230 — "No contradice la regla" is not accurate. `database.md:36` grants UPDATE on "todas las columnas salvo current_odometer_km" and its test (`database.md:46`) expects positive on all the others, `id` included, while README.md:235 expects false on `id`. Reword it as a stricter, recorded divergence until ISSUE-031 is resolved. The design is correct; the rule must name `id` before TASK-001 is approved, because TASK-004 integrates first → database-engineer (wording) and software-architect (ISSUE-031 in TASK-001)
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/README.md:221 — the `fleet_odometer_writer` privileges row repeats `database.md:41` word for word. When P5 is answered (adds `is_confirmed` or a sort column) both places must change, and the test (README.md:233) reads the README copy while the rule says "los de §1". Either link the rule's list or state that the rule's list is the reference and this row is an index for the test → database-engineer
Pendientes:
- technical-lead: register the MAJOR as a new ISSUE and close ISSUE-029 and ISSUE-030, which are fixed in 74af194.
- software-architect: resolve ISSUE-031 (name `id` in `database.md:36,46`) in TASK-001 before it is approved.
- `build` and `test_unit` are still NOT_CONFIGURED: VERIFIED needs an exemption from the user (`approve.sh`) or the commands configured.

