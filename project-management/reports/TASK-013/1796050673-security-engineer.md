<!-- capturado por capture-report.sh · 2026-11-30 09:57:53 · evento=PostToolUse · agent_id=a0036a987a2a98194 -->
4.ª revisión de seguridad de TASK-013. Revisé el commit 0e620db del worktree (`git diff a608907..0e620db`, 5 archivos) y ADR-002 en main (`git diff bf5fc1e..5c887e1 -- docs/DECISIONS.md`). Los 4 puntos de ISSUE-079 quedan cerrados, y los puntos de ISSUE-080 que tocan a seguridad también. El barrido nuevo de bases de prueba no permite inyección SQL ni borrar bases que no sean de prueba. Encontré tres MINOR nuevos; ninguno es BLOCKER ni MAJOR. No ejecuté `security_scan`: no es criterio de esta tarea, porque `risk_policy` define R3.docs = implementation y documentation, y `state.sh gate` no lo pide.

**ISSUE-079, punto por punto**

1. **Resolver y `cargo tree`: CERRADO** (backend.md:20, :111, §3 prueba de arquitectura, :257; infra.md:35; testing.md §3).
   - El workspace fija `resolver = "3"`, así que las funciones de `[dev-dependencies]` no llegan a `cargo build --release -p fleet-server`.
   - `build` comprueba el grafo resuelto con `cargo tree -p fleet-server -e normal,features --locked`. Como `-e` no incluye `dev`, `cargo tree` resuelve sin unidades de desarrollo, igual que la compilación de release.
   - La prueba de arquitectura revisa todas las secciones, incluidas `[features]`, `[workspace.dependencies]` y `[target.*]`.
   - Las cadenas `"<dep>/test-fixtures"` solo se aceptan dentro de la propia `test-fixtures` de un módulo y hacia dependencias directas no opcionales, así que no abren un camino nuevo hacia el binario.
   - El builder y el comando `build` usan siempre `-p`.
   - Queda un detalle de implementación del script (MINOR 1, abajo).
2. **Presupuesto de memoria: CERRADO** (backend.md:48, :51-56; testing.md, pruebas de límites).
   - El cálculo es en KiB con `u64` y solo con `checked_mul` y `checked_add`; si una operación desborda, la configuración se rechaza. También el producto `FLEET_MEMORY_LIMIT_MIB × 1024` va comprobado.
   - El límite se redondea hacia abajo, que es el lado conservador. Los permisos van de 1 a `MAX_HEAVY_WORK_PERMITS = 64`.
   - Hay pruebas para cuatro casos: el redondeo de KiB a MiB, el valor exacto en el límite, `u64::MAX` y los permisos fuera de rango.
   - La prueba con `u64::MAX` detecta además cualquier `*` sin comprobar, porque en las pruebas (perfil debug) el desbordamiento provoca un pánico.
3. **Pool de `fleet_owner`: CERRADO** (testing.md:36-37, :102-103).
   - `TestDb` crea dos pools, cada uno con su propio `after_connect`. `owner_pool()` nunca entra en el `AppState`.
   - `SET ROLE` sobre `app_pool()` está prohibido de forma expresa, con el motivo (el falso PASS en 42501).
   - Todos los constructores tienen la misma firma y reciben `owner` de forma explícita.
   - database.md:51 no lo contradice.
4. **Orden de los búferes de imagen: CERRADO** (backend.md:56-61, :208).
   - El orden queda fijado: subida en streaming al archivo temporal, decodificación desde `BufReader<File>`, `drop` del original tras rotar (`apply_orientation`) y recodificación en streaming a `BufWriter<File>`, con `rename` al final.
   - `FLEET_IMAGE_MAX_UPLOAD_MIB` tiene nombre y su valor está pendiente de P18. `validate` comprueba que no supera `FLEET_IMAGE_MAX_ALLOC_MIB`.
   - La Fase 8 tiene que medir el peor caso: PNG RGBA incompresible de las dimensiones máximas con EXIF 6 u 8.
   - El paso 4 añade un segundo archivo temporal, que hace más urgente el MINOR 3 (abajo).

**ISSUE-080, solo lo que afecta a seguridad**
- (1) `test-fixtures` en cadena: sin objeción. Está acotada como se describe en el punto 1.
- (2) Igual que ISSUE-079.3: cerrado.
- (3) Barrido con nextest: cerrado. Ahora es un paso único antes de nextest y el borrado usa `IF EXISTS`. Si el barrido falla, sale un aviso y las pruebas siguen; eso es aceptable porque el barrido no es un control de seguridad. Ya no hace falta `OnceLock`/`OnceCell`.
- (4) KiB, liberación de búferes y nombre de la variable: cerrado (puntos 2 y 4).

**Barrido de bases de prueba (testing.md:38-41): sin inyección y sin borrados fuera de las bases de prueba**
- **Inyección:** el nombre pasa dos veces por el formato exacto, una en la consulta y otra en Rust antes de `format!`. Con `^…$` sin modo multilínea (en Rust y en las expresiones regulares de PostgreSQL), solo quedan caracteres `[a-z0-9_]`. El entrecomillado propio (comillas dobles por fuera y cada `"` interior duplicada) es una segunda barrera.
- **`AssertSqlSafe`:** queda limitado a ese punto y solo para nombres ya validados. backend.md:92 dice "prohibido con datos externos" y no remite a esta excepción; conviene añadir esa referencia, pero no es un hallazgo.
- **Borrado fuera de las bases de prueba:** corrijo lo que dije en la 3.ª revisión. "fleet_test solo es dueño de sus bases" no es la barrera real: `fleet_test` es miembro de `fleet_owner` (database.md:51), así que también podría borrar bases cuyo dueño sea `fleet_owner`. La barrera efectiva es el filtro por nombre exacto, que se comprueba dos veces, y es suficiente.
  - `test_build_*`, `test_ci` y las bases creadas a mano no encajan con el formato.
  - `fleet_test` solo existe en `compose.override.yaml`; en producción no hay ese rol ni ningún rol con `CREATEDB`.
  - `WITH (FORCE)` solo corta conexiones a la base que se borra.
- **Reloj:** usa el de la base y el umbral es de 6 h. Si los relojes no coinciden, como mucho no se borra algo; nunca se borra una base reciente.

**Hallazgos nuevos (MINOR)**
1. **`check-release-features.sh` puede dar PASS en falso** (backend.md:257). Si se escribe de la forma natural, `if cargo tree … | grep -q test-fixtures; then exit 1; fi`, y `cargo tree` falla:
   - `grep` no encuentra nada y devuelve 1;
   - con `pipefail`, la tubería devuelve el último código distinto de 0, que es el de `grep`;
   - dentro de un `if`, `set -e` no actúa;
   - resultado: el script da PASS sin haber comprobado nada.
   La regla dice "falla si el comando falla", pero no fija un patrón que lo garantice.
2. **El barrido depende del orden en que PostgreSQL evalúa el `WHERE`** (testing.md:40). PostgreSQL no garantiza evaluar primero la expresión regular y después `substr(datname, 6, 10)::bigint`. Si el planificador evalúa antes la conversión, una base como `postgres` o `test_build_x` provoca un error de conversión. La consulta entera falla y el barrido no borra nunca nada; solo queda el aviso, y los restos llenan el disco del entorno de desarrollo. No hay riesgo de borrar algo indebido: falla cerrado.
3. **Archivos temporales huérfanos en el volumen `media`** (backend.md:60, :209). La regla no dice qué pasa con los dos archivos temporales cuando falla la decodificación, un límite, el semáforo (503) o la escritura. Un usuario autenticado que suba imágenes no válidas una y otra vez puede llenar el volumen (A04, disponibilidad). El segundo archivo temporal de este cambio aumenta el problema; el primero ya existía.

**Notas para la implementación (sin severidad)**
- Si la comprobación del formato en Rust se escribe a mano sin `regex`, usar rangos `b'0'..=b'9'` y `b'a'..=b'f'`. `is_ascii_hexdigit` acepta también mayúsculas.
- El `Err` de `main` del barrido y el `eprintln!` del `Drop` de `TestDb` acaban en logs de `evidence/`, que se versionan. No deben incluir la URL de conexión, que lleva la contraseña de `fleet_test`.
- Los cambios en `factory.config.json` y en `.claude/rules/stack/` necesitan aprobación del usuario.

## INFORME
TASK-ID: TASK-013
Agente: security-engineer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: PENDIENTE (3 MINOR nuevos en backend.md y testing.md; se pueden corregir en TASK-013 o registrar como issue para TASK-010 y la tarea de fotos; no bloquean)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-013 diff a608907..0e620db` → PASS
- `git diff bf5fc1e..5c887e1 -- docs/DECISIONS.md` → PASS
- `bash scripts/state.sh gate TASK-013` → PASS (criterios: implementation PASS, documentation PASS; informes de code-reviewer y security-engineer STALE; aprobación del usuario PENDING)
- `bash scripts/evidence.sh run TASK-013 security_scan` → no ejecutado: no es criterio de una tarea R3 de tipo docs (risk_policy R3.docs = implementation, documentation)
Hallazgos:
- [MINOR] .claude/rules/stack/backend.md:257 — `check-release-features.sh` puede dar PASS en falso (A05): con `cargo tree … | grep -q` dentro de un `if`, si `cargo tree` falla, `pipefail` devuelve el 1 de `grep` y `set -e` no actúa → Fijar el patrón en la regla: `tree="$(cargo tree -p fleet-server -e normal,features --locked)"` como orden aparte (así `set -e` la detiene si falla), comprobar que la salida contiene `fleet-server` y después `if grep -q 'test-fixtures' <<<"$tree"; then …; exit 1; fi` → software-architect (regla); backend-developer en TASK-010
- [MINOR] .claude/rules/stack/testing.md:40 — La consulta del barrido depende del orden de evaluación del `WHERE` (robustez, falla cerrado): si la conversión `substr(datname, 6, 10)::bigint` se evalúa antes que la expresión regular, una base como `postgres` provoca un error de conversión, la consulta falla siempre y los restos se acumulan → Proteger la conversión con `CASE WHEN datname ~ '^test_[0-9]{10}_[0-9a-f]{12}$' THEN … END` o con una CTE `MATERIALIZED` que filtre primero por nombre; o traer los nombres filtrados y calcular la edad en Rust → software-architect (regla); backend-developer en TASK-010
- [MINOR] .claude/rules/stack/backend.md:60 y :209 — Sin limpieza definida de los dos archivos temporales de la subida y la recodificación si algo falla (A04, disponibilidad): las subidas fallidas repetidas pueden llenar el volumen `media` → Exigir que cada temporal se borre en toda salida con error (guardián con `Drop` que hace `remove_file`, salvo tras el `rename`), que las pruebas cubran la decodificación fallida y el 503 sin dejar archivos, y que el trabajo periódico de limpieza borre los temporales antiguos → software-architect (regla); backend-developer en la tarea de fotos
Pendientes:
- ISSUE-079: los 4 puntos quedan cerrados según esta revisión (technical-lead: `state.sh issue-close ISSUE-079`).
- ISSUE-080: sin objeción de seguridad a cerrar los puntos 1 a 4; lo cierra code-reviewer, que lo abrió.
- Los 3 MINOR nuevos: corregirlos en TASK-013 o registrarlos con `state.sh issue`.
- Notas de implementación para TASK-010: añadir en backend.md:92 la referencia a la excepción de `AssertSqlSafe` de testing.md:39; que los errores del barrido y del `Drop` de `TestDb` no incluyan la URL de conexión; comprobar el formato en Rust con rangos ASCII en minúscula.
- Siguen siendo decisiones del usuario: los cambios en `factory.config.json` y `.claude/rules/stack/`, la excepción 1 de ADR-002, las caducidades de 30 min y 12 h, el límite de 512 MiB (P28) y el tamaño máximo de subida de imagen (P18).
- Para la revisión R3 de `users::session`, sigue en pie: que "esta reserva fijó el bloqueo" salga del `RETURNING` y que la devolución deshaga también el nivel de la espera creciente.
