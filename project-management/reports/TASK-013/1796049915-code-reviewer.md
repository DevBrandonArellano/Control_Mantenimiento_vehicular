<!-- capturado por capture-report.sh · 2026-11-30 09:45:15 · evento=PostToolUse · agent_id=a1a6caa3e60cbf02c -->
## Revisión de TASK-013, 3.ª ronda (commit a608907 y ADR-002 en main, bf5fc1e)

**Veredicto: APROBADO.** ISSUE-075 (MAJOR) e ISSUE-076 (los 5 puntos) quedan cerrados. La corrección de ISSUE-077 encaja con el resto de reglas. No hay BLOCKER ni MAJOR. El cambio deja 4 MINOR nuevos, todos de redacción de reglas, y ninguno impide verificar.

Qué revisé:
- El diff completo `7a3c2d2..a608907`: 5 archivos, +36/−21.
- El diff de `docs/DECISIONS.md` entre `cd4e2a0..bf5fc1e`.
- Con grep, que no quedaran restos de lo anterior en el worktree: `fixtures`, `test_<uuid>`, `check-config` sin opción y los valores de permisos antiguos.
- `bash scripts/check-factory.sh` en el worktree: 529 comprobaciones correctas, 0 errores, 0 avisos.

No compilé nada: en este equipo no hay Rust ni Docker.

### Issue por issue
- **ISSUE-075: cerrado.**
  - Los constructores de cada entidad pasan a `crates/<módulo>/src/fixtures.rs`, detrás de `#[cfg(feature = "test-fixtures")]` (`testing.md:93-97`).
  - `fleet-test-support` se queda solo con lo genérico (`testing.md:75-76`, `backend.md:112`, `ARCHITECTURE.md:110`).
  - La prueba de arquitectura tiene dos reglas nuevas: las dependencias de desarrollo siguen el grafo, y `test-fixtures` no puede activarse fuera de `[dev-dependencies]` (`backend.md:149-150`).
  - Lo comprobé contra el funcionamiento de Cargo:
    - Que un crate se declare a sí mismo como dependencia de desarrollo para activar una función es válido.
    - Con `resolver` 2, las funciones que activan las dependencias de desarrollo no llegan a `cargo build --release -p fleet-server`, así que el binario `fleet` no incluye los constructores.
    - `check-sqlx-offline.sh` usa `-- --all-targets` (`backend.md:239`), así que las consultas de `fixtures.rs` entran en `.sqlx/`.
  - ADR-002 recoge la decisión y sus alternativas (líneas 167 y 206).
- **ISSUE-076: cerrado en sus 5 puntos.**
  1. **`print_stderr`:** el `Drop` de `TestDb` lleva un `#[allow(clippy::print_stderr)]` local con su motivo, y es el único permitido. Es coherente en `testing.md:36` y `backend.md:27`.
  2. **Nombre de las bases de prueba:** queda unificado como `test_<10 dígitos>_<12 hex>` en `testing.md:33` y `database.md:50`.
     - El barrido solo borra lo que encaja con `^test_[0-9]{10}_[0-9a-f]{12}$`.
     - `test_build_*` y `test_ci` no encajan con esa expresión, así que se ignoran, como dice `testing.md:37`.
  3. **Imagen de PostgreSQL:** el script la toma de `compose.yaml` con `docker compose -f compose.yaml config --images db` y falla si no la obtiene (`testing.md:83`). El cambio de `harness.sh` queda en ISSUE-078 (TASK-009) y también en ADR-002:243 y :250.
  4. **`--expect-env`:** es obligatoria (`backend.md:55`), el ejemplo de `infra.md:35` está corregido y ADR-002 lo recoge. Ninguna llamada a `check-config` del worktree va sin la opción (`factory.config.json:13` incluido).
  5. **Alternativa tower-sessions:** el argumento está reescrito en ADR-002:195. Ya no se apoya en `chrono` y lo que queda se sostiene (`async-trait`, blob `rmp-serde` que no se puede consultar, tabla acoplada a la versión del crate).
- **ISSUE-077 (de security-engineer): coherente con el resto.**
  - Si falta el permiso de Argon2, el 503 devuelve el intento a los dos contadores sin bajar de cero (`backend.md:179`), y hay una prueba obligatoria nueva (`testing.md:108`).
  - Así sigue siendo cierto que, en la carrera, como mucho una petición llega a la verificación, porque devolver el intento ocurre después de reservarlo.
  - `IMAGE_WORK_MEMORY_FACTOR = 3` es una constante con nombre y la Fase 8 la medirá.
  - Hice la cuenta de los valores por defecto nuevos: 2 × 19 + 1 × 64 × 3 = 230 MiB, que cabe en 256 MiB. No queda ninguna mención a los valores antiguos (4 permisos de Argon2 y 2 de imágenes) en el worktree.
  - El valor de 512 MiB sigue pendiente del usuario (P28, ADR-002:236).

### Hallazgos nuevos (todos MINOR → software-architect)
1. **`testing.md:94-95` y `backend.md:150` — constructores que usan los de otro módulo.**
   - La regla dice que un constructor que necesita una entidad de un módulo inferior usa el constructor de ese módulo. Pero la función se declara como `test-fixtures = []`.
   - La forma habitual en Cargo es `test-fixtures = ["fleet-vehicles/test-fixtures"]`, y la prueba de arquitectura la rechazaría porque activa la función en `[features]`.
   - Con las reglas tal como están, solo compila si el módulo superior lista también `fleet-vehicles` con `test-fixtures` en sus `[dev-dependencies]`, y `fleet-tests` activa la función en todos los módulos de la cadena. Por ejemplo, `cargo check -p fleet-maintenance --features test-fixtures` falla.
   - Propuesta: permitir en `[features]` la entrada `test-fixtures = ["<dependencia directa>/test-fixtures"]`, que solo se activa cuando lo hace la del propio crate, o decir de forma explícita que hay que listar las dependencias de desarrollo inferiores.
   - Además, `backend.md:150` se lee de forma ambigua ("una sección que no sea `[dev-dependencies]` de algún crate distinto de `fleet-tests`").
2. **`testing.md:95` frente a `testing.md:35` — el pool de `fleet_owner`.**
   - Los constructores insertan con SQL directo como `fleet_owner`, pero `TestDb` da el pool de `fleet_owner` "solo para las pruebas del esquema".
   - Además, la firma `create(&state, &ctx)` solo recibe un `AppState` con el pool de `fleet_app`.
   - Hay que decir cómo recibe el constructor el pool de propietario (por ejemplo, un método aparte que lo reciba de forma explícita) y ajustar la restricción de la línea 35.
   - La contradicción ya existía, pero la línea 95 se reescribió en este cambio y la mantiene.
3. **`testing.md:37` — el barrido de restos.**
   - `cargo nextest` ejecuta cada prueba en su propio proceso. Así, "la primera `TestDb::new()` de cada proceso" hace un barrido por prueba, y varios a la vez sobre las mismas bases antiguas.
   - Falta decir:
     - que se usa `DROP DATABASE IF EXISTS ... WITH (FORCE)`;
     - qué pasa si el barrido da error: si hace fallar la prueba o no, y dónde se informa, porque `eprintln!` solo está permitido en el `Drop`.
   - Además, `std::sync::OnceLock` no puede esperar un futuro: hace falta `tokio::sync::OnceCell`, o decir cómo se ejecuta el barrido sin `block_on`.
4. **`backend.md:51-52` — presupuesto de memoria.**
   - (a) `FLEET_ARGON2_MEMORY_KIB / 1024` en enteros redondea hacia abajo y la comprobación se queda corta. Conviene calcular en KiB o redondear hacia arriba con `div_ceil`.
   - (b) La justificación del factor enumera cuatro búferes "a la vez" (decodificado, copia rotada, recodificación y bytes del archivo) y fija un factor de 3. Hay que exigir que el búfer original y los bytes del archivo se liberen antes del paso siguiente, o justificar el 3.
   - (c) "El tamaño máximo de subida de una imagen" no tiene nombre de variable ni de límite de ruta: hay que nombrarlo, aunque su valor siga pendiente de P18.

### Impacto documental
**ACTUALIZADO.** `docs/ARCHITECTURE.md` está en la rama y ADR-002 en `main` (bf5fc1e). Los MINOR anteriores solo afectan a reglas de stack y, si se corrigen, a ADR-002.

## INFORME
TASK-ID: TASK-013
Agente: code-reviewer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-013 diff 7a3c2d2..a608907` → PASS
- `git diff cd4e2a0..bf5fc1e -- docs/DECISIONS.md` → PASS
- `bash scripts/check-factory.sh` (en el worktree) → PASS (529 OK, 0 errores, 0 avisos)
- `bash scripts/evidence.sh status TASK-013` → PASS (consulta: implementation y documentation PASS; security_scan y los informes de code-reviewer y security-engineer STALE; build, test_unit, test_integration y lint PENDING)
- Búsquedas de lectura (Grep) de fixtures, test_<uuid>, check-config, MAX_CONCURRENT y valores antiguos en el worktree y en DECISIONS.md → PASS
Hallazgos:
- [MINOR] .claude/rules/stack/testing.md:94 — `test-fixtures = []` frente a "un constructor que necesita una entidad de un módulo inferior usa el constructor de ese módulo" (:95): la forma habitual (`test-fixtures = ["<dep>/test-fixtures"]`) la rechaza la prueba de arquitectura (backend.md:150, redacción además ambigua); hoy solo compila por la unión de funciones de las dependencias de desarrollo → software-architect
- [MINOR] .claude/rules/stack/testing.md:95 — los constructores insertan como fleet_owner, pero testing.md:35 reserva ese pool para las pruebas del esquema y `create(&state, &ctx)` no lo recibe; decir cómo lo obtienen → software-architect
- [MINOR] .claude/rules/stack/testing.md:37 — con nextest (un proceso por prueba) el barrido se ejecuta en cada prueba y en paralelo: falta `DROP DATABASE IF EXISTS`, qué hacer con un error del barrido y cómo usar OnceLock (síncrono) sin block_on (usar tokio::sync::OnceCell) → software-architect
- [MINOR] .claude/rules/stack/backend.md:51 — KiB/1024 en enteros redondea a la baja (calcular en KiB o con div_ceil); backend.md:52 enumera cuatro búferes simultáneos con un factor de 3 (exigir liberar el original y los bytes del archivo, o justificar el 3) y "tamaño máximo de subida de una imagen" no tiene nombre → software-architect
Pendientes:
- technical-lead puede cerrar ISSUE-075 e ISSUE-076; ISSUE-077 lo confirma security-engineer
- Registrar los 4 MINOR nuevos y decidir si se corrigen en TASK-013 o en TASK-010
- Volver a ejecutar security_scan y la revisión de security-engineer (STALE); build, test_unit, test_integration y lint siguen PENDING (sin Rust ni Docker)
- Aprobación del usuario de ADR-002 y de la integración (R3); el orden de integración TASK-008 → TASK-013 está ya en ADR-002:245

