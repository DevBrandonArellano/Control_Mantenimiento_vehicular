<!-- capturado por capture-report.sh · 2026-11-30 09:44:15 · evento=PostToolUse · agent_id=a958b3461d29aebe2 -->
Revisé el commit a608907 del worktree (`git diff 7a3c2d2..a608907`, 5 archivos) y ADR-002 en main (`git diff cd4e2a0..bf5fc1e -- docs/DECISIONS.md`). Los dos puntos de ISSUE-077 quedan resueltos y los cambios de ISSUE-075 y 076 no abren ninguna vulnerabilidad explotable. Encontré cuatro MINOR de endurecimiento; ninguno es BLOCKER ni MAJOR.

**Sobre `security_scan`:** acepto tu aclaración y la he comprobado yo mismo. TASK-013 es R3 de tipo `docs`, y `factory.config.json → risk_policy.R3.docs.criteria` es `["implementation", "documentation"]`. `state.sh gate TASK-013` no lista `security_scan`. No lo he ejecutado: no es un criterio de esta tarea y repetiría el FAIL conocido (exit 127, sin `infra/`). El veredicto se basa solo en el contenido.

**Issue por issue**
- **ISSUE-077: cerrado en sus dos puntos.**
  - *Devolución del intento* (backend.md:179, testing.md:108, DECISIONS.md:244): cuando `run_limited` devuelve `Unavailable`, se restan los dos contradores sin bajar de cero, se retira el bloqueo y se responde 503 aunque falle la compensación. Hay prueba obligatoria: reintentar con 503 tantas veces como el umbral no lleva a 429.
  - No abre ninguna forma de saltarse el límite: solo se devuelven intentos cuya contraseña no se verificó. Cada cálculo de Argon2 sigue contando, así que una IP no puede provocar más de N cálculos por ventana. Las condiciones de carrera solo hacen el límite más estricto, nunca más laxo.
  - Para la tarea de `users::session` (lo comprobaré en esa revisión R3): "si fue esta reserva la que lo fijó" debe salir del `RETURNING` de la reserva, y debe deshacer también el nivel de la espera creciente si esa reserva lo subió.
  - *Factor de memoria de imágenes* (backend.md:51-53, :192, testing.md:111, DECISIONS.md:245): `IMAGE_WORK_MEMORY_FACTOR = 3` es una constante con nombre. `validate` comprueba además que el tamaño máximo de subida ≤ `FLEET_IMAGE_MAX_ALLOC_MIB`. Hay prueba de un caso que solo cabe sin el factor, y la Fase 8 tiene que medirlo. Abajo dejo un MINOR sobre las condiciones en que ese 3× se cumple.
- **ISSUE-075, desde seguridad: correcto con reservas** (lo cierra code-reviewer o software-architect). Los constructores viven en cada módulo detrás de `test-fixtures` (sin dependencias opcionales), solo escriben en tablas del propio módulo y devuelven `Result`, sin el `allow` de pruebas. La prueba de arquitectura vigila dónde se activa la función (backend.md:150).
  - **¿Pueden colarse en el binario de producción?** Hoy no está garantizado (MINOR 1). Aunque llegaran, no hay vía de explotación: ninguna ruta los registra y en producción el pool es `fleet_app`, que no es miembro de `fleet_owner`, así que su SQL "como `fleet_owner`" fallaría.
- **ISSUE-076, desde seguridad: sin problemas.**
  - **Barrido de bases de prueba:** la expresión regular exacta `^test_[0-9]{10}_[0-9a-f]{12}$` (testing.md:43) solo admite caracteres seguros como identificador y respeta `test_build_*`, `test_ci` y las bases creadas a mano. `DROP DATABASE` exige ser propietario, y `fleet_test` solo es dueño de sus bases; en producción no existe ese rol. Al implementarlo: entrecomillar el nombre igualmente (`%I` / `quote_ident`).
  - **`print_stderr` en el `Drop` de `TestDb`:** el `allow` es local, tiene motivo y es el único permitido.
  - **Imagen de PostgreSQL tomada de `compose.yaml`:** falla cerrado si no la obtiene. `FLEET_IT_POSTGRES_IMAGE` es un ajuste local del desarrollador, no una frontera de confianza. El valor debe pasarse entrecomillado a `docker run`. El respaldo `postgres:18` sin digest solo rige hasta TASK-009 (ISSUE-078).
  - **`--expect-env` obligatoria** (backend.md:54, infra.md:35/106): sin la opción o con un valor inválido, el subcomando da error de uso sin validar nada, así que falla cerrado. `--no-deps` evita arrancar la base para comprobar la configuración.
  - **Argumento contra tower-sessions** (DECISIONS.md:261): corregido; no tiene impacto de seguridad.
- **Nuevos valores por defecto:** 2 permisos de Argon2 y 1 de imágenes. La cuenta es correcta: 19 456/1024 = 19 → 2×19 + 1×64×3 = 230 ≤ 256 = 512/2. Con menos permisos es más fácil provocar 503 (disponibilidad), pero la devolución del intento evita que eso acabe en bloqueos, y el valor es ajustable con medición. El límite de 512 MiB sigue pendiente del usuario (P28).

**Hallazgos nuevos (MINOR)**
1. **Los constructores pueden llegar al binario de producción** (backend.md:101 y :150, testing.md:97, infra.md:34).
   - El workspace de `src/backend/` es virtual, y las reglas no fijan `resolver`. En un workspace virtual Cargo usa `resolver = "1"` aunque `[workspace.package]` diga `edition = "2024"`; solo emite un aviso.
   - Con el resolver 1, las funciones activadas en las `[dev-dependencies]` del paquete que se compila se unifican también en la compilación normal. La regla deja a `fleet-server`, que depende de todos los módulos, activar `test-fixtures` en sus dev-dependencies. En ese caso `cargo build --release -p fleet-server` metería los constructores en `fleet`, y la prueba de arquitectura no lo detecta porque la activación está en `[dev-dependencies]`.
   - Con cualquier resolver, un `cargo build --release` sin `-p` uniría también las `[dependencies]` de `fleet-tests`.
2. **El presupuesto de memoria no es conservador** (backend.md:51).
   - Pasar de KiB a MiB con división entera redondea hacia abajo, y el perfil release desactiva por defecto la comprobación de desbordamiento.
   - Un número de permisos o un tamaño enorme puede desbordar los productos y dar un resultado pequeño que pasa la comprobación.
3. **El rol de `fleet_owner` en los constructores es ambiguo** (testing.md:35 y :95).
   - La línea 35 reserva el pool de `fleet_owner` "solo para las pruebas del esquema", pero la 95 exige que los constructores inserten como `fleet_owner`, sin decir de dónde sale esa conexión.
   - Si un constructor hace `SET ROLE fleet_owner` sobre una conexión del pool de `fleet_app`, esa conexión vuelve al pool con el rol propietario, porque `after_connect` solo se ejecuta en conexiones nuevas. El código probado después correría como `fleet_owner` y las pruebas de privilegios (42501) darían un falso PASS.
4. **El factor 3 de imágenes depende del orden en que se liberan los búferes** (backend.md:52-53).
   - El 3× solo se cumple si los bytes del archivo se liberan al decodificar (o se decodifica desde el archivo temporal), el original se libera tras la rotación y la recodificación escribe a archivo.
   - Si la recodificación se hace a memoria con todo retenido, un PNG incompresible llega a unas 4×. Una "imagen más grande admitida" típica no mide ese peor caso.

## INFORME
TASK-ID: TASK-013
Agente: security-engineer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: PENDIENTE (los 4 MINOR afectan a backend.md, testing.md e infra.md; se pueden corregir en TASK-013 o registrar como issue; no bloquean)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-013 diff 7a3c2d2..a608907` → PASS
- `git diff cd4e2a0..bf5fc1e -- docs/DECISIONS.md` → PASS
- `bash scripts/state.sh gate TASK-013` → PASS (criterios: implementation y documentation; `security_scan` no se exige; mi informe anterior aparece STALE)
- lectura de `factory.config.json → risk_policy` → PASS (R3.docs = implementation, documentation)
- `bash scripts/evidence.sh run TASK-013 security_scan` → no ejecutado: no es criterio de una tarea `docs` según `risk_policy`, y daría el FAIL conocido (exit 127) sin `infra/`. El escaneo real corresponde a TASK-009 y TASK-010.
Hallazgos:
- [MINOR] .claude/rules/stack/backend.md:101 y :150 (con testing.md:97, infra.md:34) — La regla afirma que el binario no incluye los constructores, pero eso no está garantizado (A05/A04). El workspace virtual no fija `resolver`, Cargo usa el 1, y unas `[dev-dependencies]` de `fleet-server` con `test-fixtures` (permitidas por la línea 150) meten los constructores en `cargo build --release -p fleet-server`. Sin `-p`, las `[dependencies]` de `fleet-tests` hacen lo mismo. No es explotable: no hay ruta que los use, y en producción falta el rol `fleet_owner`. → Fijar `resolver = "3"` en el `[workspace]`. Añadir a `build` o a la prueba de arquitectura una comprobación de que `cargo tree -p fleet-server -e normal,features --locked` no contiene `test-fixtures`. Ampliar la prueba para que vigile también `[features]` (`default` u otras funciones que activen `test-fixtures` o `<crate>/test-fixtures`), `[workspace.dependencies]` y `[target.*.dependencies]`. → software-architect (regla); backend-developer en TASK-010
- [MINOR] .claude/rules/stack/backend.md:51 — Presupuesto de memoria con redondeo hacia abajo y sin protección contra desbordamiento (A04/A05). `KIB / 1024` redondea a la baja, y en release no se comprueba el desbordamiento, así que un número de permisos o un tamaño enorme puede dar un producto pequeño que pase `validate`. → Calcular en KiB con `u64` y `checked_mul`/`checked_add` (un desbordamiento rechaza la configuración), o usar `div_ceil`. Poner un máximo con nombre para los permisos de los semáforos. Añadir la prueba de un valor que desborda. → software-architect (regla); backend-developer en TASK-010
- [MINOR] .claude/rules/stack/testing.md:35 y :95 — El SQL de los constructores como `fleet_owner` no tiene una conexión definida (A01, fidelidad de las pruebas de privilegios). Un `SET ROLE fleet_owner` sobre el pool de `fleet_app` devuelve al pool una conexión con el rol propietario, y el código probado después correría como `fleet_owner`, dando un falso PASS en las pruebas de 42501. → Que `TestDb` entregue de forma explícita la conexión de `fleet_owner` a los constructores (fuera de `AppState` y nunca con `SET ROLE` sobre el pool de la aplicación), y corregir "solo para las pruebas del esquema" en la línea 35. → software-architect (regla); backend-developer
- [MINOR] .claude/rules/stack/backend.md:52-53 — El factor 3 de imágenes solo se cumple con un orden de liberación de búferes que la regla no fija (A04). Con la recodificación en memoria y todos los búferes retenidos, un PNG incompresible se acerca a 4×. → Fijar en la regla que se decodifica desde el archivo temporal (o se sueltan los bytes tras decodificar), que el original se libera tras la rotación y que la recodificación escribe en streaming al archivo de destino. Que la medición de la Fase 8 use el peor caso: PNG incompresible de las dimensiones máximas que requiera rotación de 90°. → software-architect (regla); backend-developer en la tarea de fotos; performance-engineer en la Fase 8
Pendientes:
- ISSUE-077: cerrado según esta revisión (technical-lead: `state.sh issue-close ISSUE-077`).
- ISSUE-075 y ISSUE-076: sin objeción de seguridad a cerrarlos. Los cierran code-reviewer o software-architect, que los abrieron; el MINOR 1 se puede resolver aquí o registrarse aparte.
- Los 4 MINOR: corregirlos en TASK-013 (en los tres primeros basta con texto en la regla) o registrarlos como issues para TASK-010, la tarea de fotos y la Fase 8.
- Para la revisión R3 de `users::session`: que el criterio de "esta reserva fijó el bloqueo" salga del `RETURNING` y que la devolución deshaga también el nivel de la espera creciente.
- Siguen siendo decisiones del usuario: la excepción 1 de ADR-002, las caducidades de 30 min y 12 h, y el límite de 512 MiB (P28).

