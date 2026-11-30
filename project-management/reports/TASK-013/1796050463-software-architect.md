<!-- capturado por capture-report.sh · 2026-11-30 09:54:23 · evento=PostToolUse · agent_id=a06fbc761ea800303 -->
Los cuatro puntos de ISSUE-079 e ISSUE-080 quedan corregidos en el commit `0e620db` del worktree. No ejecuté nada de Rust ni de Docker, solo `check-factory.sh` y `evidence.sh implementation`, que pasaron. Los cambios a ADR-002 en `docs/DECISIONS.md` (checkout principal) están **sin commitear**: los tienes que commitear tú con `chore(pm): ...`. ADR-002 sigue en PROPOSED (línea 99).

**Un punto por línea (archivo:línea):**
1. **Feature test-fixtures:**
   - `resolver = "3"` en `.claude/rules/stack/backend.md:20` y `:111`.
   - La prueba de arquitectura revisa todas las secciones (incluidas `[features]`, `[workspace.dependencies]` y `[target.*]`) y solo permite tres sitios: `backend.md:162-166`. Esto sustituye la antigua línea 150, que era ambigua.
   - Comprobación con `cargo tree` en `build` mediante `scripts/check-release-features.sh`: `backend.md:255-257`, `factory.config.json:9`, `infra.md:34`.
   - Elegí permitir `test-fixtures = ["<dep directa>/test-fixtures"]` en `[features]`, la forma habitual en Cargo, en lugar de exigir que cada módulo liste las dev-dependencies de los inferiores: `testing.md:99-101` y `:105-110`, `ARCHITECTURE.md:110`, `DECISIONS.md:167`.
2. **Conexión de fleet_owner:**
   - `TestDb` da dos pools separados, `db.app_pool()` (el del `AppState`) y `db.owner_pool()` (nunca en el `AppState`). Queda prohibido `SET ROLE` sobre el pool de `fleet_app`: `testing.md:35-37`.
   - Todos los constructores tienen la misma firma, `create(self, state, ctx, owner: &PgPool)`; el SQL directo va sobre `owner`: `testing.md:102-104`.
3. **Barrido de bases de prueba:**
   - Ya no está en `TestDb::new()`, así que no hace falta `OnceLock` ni `OnceCell`. Ahora es un paso único antes de nextest: `scripts/run-nextest.sh` ejecuta el binario `sweep-test-databases` de `fleet-test-support` y después `cargo nextest run`. Está en `testing.md:40`, `:92` y `:137`, `infra.md:44`, `factory.config.json:10` y `backend.md:27`, `:112` y `:116`.
   - Por qué así: con nextest cada prueba es un proceso, así que el barrido se repetiría en cada prueba y en paralelo. Como paso único se ejecuta una sola vez, no necesita `block_on` y su error se puede comunicar sin `eprintln!`.
   - Si el barrido falla, no hace fallar ninguna prueba: el script escribe una línea `AVISO` en la salida de errores, queda en el log de `evidence.sh` y siguen las pruebas. Así se mantiene que el único `print_stderr` permitido sea el del `Drop` (`testing.md:41`).
   - El borrado usa `DROP DATABASE IF EXISTS "<nombre>" WITH (FORCE)`. El nombre se vuelve a comprobar con la expresión exacta y se entrecomilla con una función propia; `AssertSqlSafe` solo se permite ahí: `testing.md:38-39`.
4. **Presupuesto de memoria:**
   - Cálculo en KiB con `u64` y `checked_mul`/`checked_add`; un desbordamiento rechaza la configuración. Divisor con nombre `HEAVY_WORK_MEMORY_DIVISOR = 2`: `backend.md:51-55`.
   - Máximo con nombre de permisos por semáforo, `MAX_HEAVY_WORK_PERMITS = 64` (valor técnico): `backend.md:48`.
   - Orden obligatorio de los búferes de imagen (decodificar desde el archivo temporal, soltar el original tras rotar, recodificar en streaming a un segundo archivo temporal), con lo que justifica el factor 3: `backend.md:56-61` y `:208`.
   - Variable `FLEET_IMAGE_MAX_UPLOAD_MIB`, valor pendiente del usuario (P18): `backend.md:62` y `:209`.
   - Peor caso de la Fase 8 (PNG incompresible RGBA de dimensiones máximas con orientación EXIF 6 u 8): `backend.md:63`.
   - Pruebas nuevas en `testing.md:124`: el redondeo a MiB, un desbordamiento (`FLEET_IMAGE_MAX_ALLOC_MIB = u64::MAX`) y permisos en 0 o por encima del máximo.
   - En ADR-002: `DECISIONS.md:161`.

## INFORME
TASK-ID: TASK-013
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/backend.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/testing.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/.claude/rules/stack/infra.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/docs/ARCHITECTURE.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-013/factory.config.json
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/DECISIONS.md (checkout principal, sin commitear; ADR-002 sigue en PROPOSED)
Comandos ejecutados:
- `python -c "json.load(factory.config.json)"` → PASS
- `git -C .worktrees/TASK-013 add -A && git -C .worktrees/TASK-013 commit -m "TASK-013: cerrar MINOR de la 3.ª revisión (...)"` → PASS (0e620db)
- `bash scripts/check-factory.sh` (en el worktree) → PASS (529 correctas, 0 errores, 0 avisos)
- `bash scripts/evidence.sh implementation TASK-013` (checkout principal) → PASS
Hallazgos:
- ninguno
Pendientes:
- technical-lead: commitear `docs/DECISIONS.md` en main (`chore(pm): ADR-002 (PROPOSED) tras la 3.ª revisión de TASK-013`).
- Nueva revisión de code-reviewer y security-engineer sobre 0e620db (los informes anteriores quedan STALE) y, después, cerrar ISSUE-079 e ISSUE-080.
- Aprobación del usuario: ADR-002, los cambios en `.claude/rules/stack/` y en `factory.config.json` (los comandos `build` y `test_unit` ahora llaman a `scripts/check-release-features.sh` y `scripts/run-nextest.sh`, que crea backend-developer en TASK-010), e integración R3.
- TASK-009 (devops-engineer o integration-engineer): el servicio `integration-tests` usa `working_dir` `/workspace/src/backend` y su comando por defecto es `bash scripts/run-nextest.sh -p fleet-tests`.
- Siguen pendientes del usuario: P18 (`FLEET_IMAGE_MAX_UPLOAD_MIB`), P28 (límite de 512 MiB), la excepción 1 de ADR-002 y las caducidades de 30 min y 12 h.
