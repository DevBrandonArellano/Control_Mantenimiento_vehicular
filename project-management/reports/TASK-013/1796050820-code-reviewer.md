<!-- capturado por capture-report.sh · 2026-11-30 10:00:20 · evento=PostToolUse · agent_id=aa1d9731f349f2db7 -->
## Revisión de TASK-013, 4.ª ronda (commit 0e620db y ADR-002 en main, 5c887e1)

**Veredicto: APROBADO.** ISSUE-079 e ISSUE-080 están cerrados en todos sus puntos y no hay BLOCKER ni MAJOR. El cambio deja 6 MINOR nuevos, todos de redacción en las reglas o en ADR-002. Recomiendo corregirlos antes de TASK-010, porque los aplicará un modelo que sigue las reglas al pie de la letra.

Qué revisé:
- El diff completo `a608907..0e620db`: 5 archivos, +60/−29.
- El diff de `docs/DECISIONS.md` en `bf5fc1e..5c887e1`.
- Con grep, que no quedaran restos de lo anterior en el worktree y en DECISIONS.md: `OnceLock`, `HEAVY_WORK_MEMORY_SHARE`, `create(&state, &ctx)`, `/ 1024` y `nextest run`. No queda ninguno en las reglas ni en ARCHITECTURE.md. Sí quedan en ADR-002 (hallazgo 6).
- `bash scripts/check-factory.sh` en el worktree: 529 comprobaciones correctas, 0 errores, 0 avisos.
- No compilé nada: en este equipo no hay Rust ni Docker.

### ISSUE-079 (security-engineer): cerrado en sus 4 puntos
1. **`resolver = "3"` y `cargo tree`:** cerrado.
   - `backend.md:20` y `:111` fijan `resolver = "3"`. La justificación es correcta: un workspace virtual no deduce el resolver de la edición y usaría el 1.
   - `backend.md:162-166` revisa todas las secciones, incluidas `[target.*]`, `[features]` y `[workspace.dependencies]`.
   - `backend.md:257` añade la comprobación con `cargo tree -p fleet-server -e normal,features --locked`. Sin `-e dev`, `cargo tree` resuelve las funciones sin las dependencias de desarrollo, así que el resultado equivale a la compilación de release.
2. **Presupuesto de memoria:** cerrado. Se calcula en KiB con `u64` y solo `checked_mul`/`checked_add` (`backend.md:51-54`). `MAX_HEAVY_WORK_PERMITS = 64` está en `:45`. Hay pruebas para el redondeo, el valor justo en el límite, el desbordamiento y 0 o más permisos del máximo (`testing.md:124`).
   - Hice la cuenta con los valores por defecto: 2 × 19 456 + 64 × 1024 × 3 = 235 520 KiB ≤ 262 144 KiB.
3. **Pool de `fleet_owner`:** cerrado. `app_pool()` y `owner_pool()` están separados, y está prohibido `SET ROLE` sobre `app_pool()` (`testing.md:35-37`). Los constructores tienen la firma `create(self, state, ctx, owner)` (`:102-103`).
4. **Orden de los búferes y peor caso:** cerrado. El orden está en `backend.md:56-61` y el peor caso que medirá la Fase 8 en `:63`. Pero `:60` crea una incoherencia nueva (hallazgo 5).

### ISSUE-080 (mi revisión anterior): cerrado en sus 4 puntos
1. **`test-fixtures` en cadena:** cerrado. Se permite `test-fixtures = ["<dep directa>/test-fixtures"]` (`testing.md:100-101`, `backend.md:164`). La redacción ambigua de `:150` se sustituye por una lista cerrada de tres sitios permitidos (`backend.md:162-166`).
2. **Pool de `fleet_owner` para los constructores:** cerrado (es el mismo punto que ISSUE-079.3).
3. **Barrido:** cerrado. Es un paso único antes de nextest (`testing.md:40`, `infra.md:44`, `factory.config.json:10`). Usa `DROP DATABASE IF EXISTS ... WITH (FORCE)` (`testing.md:38-39`) y un fallo solo avisa (`:41`). `OnceLock` ya no aparece. Hay dos defectos nuevos en la redacción (hallazgos 1 y 3).
4. **KiB, orden de liberación y nombre de la variable:** cerrado. Se calcula en KiB, el orden de liberación es obligatorio y la variable `FLEET_IMAGE_MAX_UPLOAD_MIB` tiene nombre (`backend.md:62`, `:209`), con su valor pendiente de P18.

### Coherencia entre reglas, factory.config.json, ARCHITECTURE.md y ADR-002
- **`factory.config.json:9-10`:**
  - `build` ejecuta `check-sqlx-offline.sh && check-release-features.sh`.
  - `test_unit` ejecuta `run-nextest.sh --workspace --exclude fleet-tests`. `--locked` sigue aplicándose, ahora dentro del script.
  - Las dos coinciden con `backend.md:254-257` y `testing.md:137`.
- **Que las reglas dejan claro que los scripts los crea backend-developer en TASK-010:**
  - El dueño está claro: `infra.md:76` asigna todo `src/backend/scripts/` a backend-developer, y `testing.md:40` y `:81` lo repiten.
  - La tarea que los crea está en ADR-002:250 (TASK-010 incluye los tres scripts y el binario `sweep-test-databases`).
  - Hasta entonces, `build` y `test_unit` no se pueden ejecutar, igual que antes con `check-sqlx-offline.sh` y los servicios de TASK-009. No es nuevo.
  - Nota: `TASK-010.md` sigue describiendo Django. Es lo previsto: se reescribe cuando el usuario acepte ADR-002.
- **ARCHITECTURE.md:110 y ADR-002 (Crates técnicos):** coherentes con la cadena, `resolver = "3"`, la comprobación de `build` y el pool de propietario.
- **ADR-002, sección «Comandos de la fábrica»:** desactualizada (hallazgo 6).

### Hallazgos nuevos (todos MINOR → software-architect)
1. **`testing.md:81` frente a `:40` — el nombre del binario no coincide.**
   - El archivo es `src/bin/sweep_test_databases.rs`, pero el comando usa `--bin sweep-test-databases`.
   - Cargo llama al binario como el archivo (`sweep_test_databases`), así que `cargo run` fallaría con "no bin target named".
   - Como un fallo del barrido solo avisa (`:41`), el barrido no se ejecutaría nunca y nadie lo notaría.
   - Corrección: llamar al archivo `src/bin/sweep-test-databases.rs` o declarar `[[bin]] name = "sweep-test-databases"`.
2. **`testing.md:39` — `AssertSqlSafe se permite solo aquí`.**
   - La excepción cubre solo `DROP DATABASE`. Pero `TestDb::new()` también necesita `CREATE DATABASE` con un nombre generado: es DDL y no admite parámetros.
   - Tal como está escrita, la regla deja `CREATE DATABASE` sin forma permitida.
   - Además, `backend.md:92` no menciona la excepción.
   - "Se vuelve a comprobar en Rust contra el formato exacto" no dice que sea con código propio. `regex` no figura en ADR-002, y el modelo podría añadirla como dependencia.
3. **`testing.md:40` — el orden de evaluación en la consulta del barrido.**
   - La consulta tiene `datname ~ '...' AND to_timestamp(substr(datname, 6, 10)::bigint) < ...`, pero PostgreSQL no garantiza en qué orden evalúa las condiciones de un `WHERE`.
   - Con `test_ci`, `test_build_*`, `postgres` o `template0`, la conversión a `bigint` falla y con ella todo el barrido, que solo avisaría.
   - Corrección: `CASE WHEN datname ~ '...' THEN to_timestamp(...) < now() - interval '6 hours' ELSE false END`, o filtrar la marca de tiempo en Rust.
4. **`backend.md:257` — `check-release-features.sh` con `set -o pipefail`.**
   - La forma natural de escribirlo, `if cargo tree ... | grep -q test-fixtures; then exit 1; fi`, no detecta un fallo de `cargo tree`: el estado de la tubería es el 1 de `grep`, así que el script pasa.
   - Además, `grep -q` puede cortar la tubería y ocultar una coincidencia.
   - Conviene exigir que la salida se guarde primero (`tree="$(cargo tree ...)"`, que aborta con `set -e`) y después se busque en ella con `grep`.
5. **`backend.md:60` frente a `:209-210` — `sha256`, tamaño y archivo temporal de las imágenes.**
   - El `sha256` y el tamaño se calculan al escribir el archivo temporal de la subida.
   - Pero en las imágenes se guarda, con `rename` al `storage_key`, el segundo archivo temporal recodificado. Los metadatos no describen el archivo guardado.
   - Tampoco se dice que el primer archivo temporal se borra, también si hay error.
   - Corrección: decir sobre qué archivo se calculan el `sha256` y el tamaño en las imágenes, y que el temporal de la subida se borra.
6. **`docs/DECISIONS.md:172-174` (main) — la sección «Comandos de la fábrica» de ADR-002 está desactualizada.**
   - `build` no incluye `check-release-features.sh`.
   - `test_unit` y `integration-tests` siguen con `cargo nextest run` directo.
   - No coincide con `factory.config.json:9-10`, `infra.md:44` ni `testing.md:92`.

### Impacto documental
**PENDIENTE** (ADR-002 «Comandos de la fábrica», `DECISIONS.md:172-174`). Las reglas de stack y `docs/ARCHITECTURE.md` están actualizadas en la rama, y el resto de ADR-002 lo está en main.

## INFORME
TASK-ID: TASK-013
Agente: code-reviewer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: PENDIENTE (ADR-002 «Comandos de la fábrica», docs/DECISIONS.md:172-174: falta check-release-features.sh en build y run-nextest.sh en test_unit y test_integration)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-013 diff a608907..0e620db` → PASS
- `git diff bf5fc1e..5c887e1 -- docs/DECISIONS.md` → PASS
- `bash scripts/check-factory.sh` (en el worktree) → PASS (529 OK, 0 errores, 0 avisos)
- `bash scripts/evidence.sh status TASK-013` → PASS (consulta: implementation y documentation PASS; security_scan y el informe de code-reviewer STALE; build, test_unit, test_integration y lint PENDING)
- Búsquedas de lectura (Grep/sed) de restos (OnceLock, HEAVY_WORK_MEMORY_SHARE, create(&state, &ctx), nextest run, AssertSqlSafe, CREATE DATABASE, sha256, regex) en el worktree y en DECISIONS.md → PASS
Hallazgos:
- [MINOR] .claude/rules/stack/testing.md:81 — el archivo `src/bin/sweep_test_databases.rs` da un binario `sweep_test_databases`, pero :40 ejecuta `--bin sweep-test-databases`: cargo run falla y, como el barrido solo avisa (:41), no se ejecutaría nunca; renombrar el archivo o declarar `[[bin]]` → software-architect
- [MINOR] .claude/rules/stack/testing.md:39 — "AssertSqlSafe se permite solo aquí" deja fuera el CREATE DATABASE de TestDb::new() (también DDL con nombre generado); backend.md:92 no menciona la excepción; la comprobación del formato "en Rust" no dice que sea con código propio (regex no está en ADR-002) → software-architect
- [MINOR] .claude/rules/stack/testing.md:40 — la consulta del barrido une la expresión regular y `substr(datname,6,10)::bigint` con AND; PostgreSQL no garantiza el orden de evaluación y con test_ci, test_build_* o postgres la conversión falla; usar CASE WHEN o filtrar en Rust → software-architect
- [MINOR] .claude/rules/stack/backend.md:257 — con pipefail, `cargo tree | grep -q` oculta un fallo de cargo tree (el estado es el 1 de grep) y puede ocultar una coincidencia; exigir guardar primero la salida y buscar después → software-architect
- [MINOR] .claude/rules/stack/backend.md:60 — en las imágenes se guarda el segundo archivo temporal (recodificado), pero el sha256 y el tamaño de :209-210 se calculan sobre el archivo de la subida; tampoco se dice que el temporal de la subida se borra, también si hay error → software-architect
- [MINOR] docs/DECISIONS.md:172-174 (main) — en ADR-002 «Comandos de la fábrica», build no incluye check-release-features.sh y test_unit e integration-tests siguen con `cargo nextest run` directo; no coincide con factory.config.json:9-10 → software-architect
Pendientes:
- technical-lead puede cerrar ISSUE-079 (lo confirma security-engineer) e ISSUE-080
- Registrar los 6 MINOR nuevos; recomiendo corregirlos antes de TASK-010
- Volver a ejecutar security_scan (STALE); build, test_unit, test_integration y lint siguen PENDING (sin Rust ni Docker)
- Aprobación del usuario de ADR-002 y de la integración (R3)

