---
# Regla de stack del backend. Debe coincidir con factory.config.json → paths.backend.
# Las migraciones (src/backend/migrations/) y las pruebas del esquema
# (src/backend/crates/schema-tests/) están dentro de src/backend/ pero las gobierna
# database.md (dueño: database-engineer); ver §2.
paths:
  - "src/backend/**"
  - ".worktrees/*/src/backend/**"
---

# Reglas de stack — Backend (Rust 1.100 · edición 2024 · axum 0.8 · tokio 1 · sqlx 0.9)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-002 (reemplaza a ADR-001 en backend, tareas programadas y herramientas de backend). Dueño: software-architect. Cambios: solo con tu aprobación.
> Arquitectura de referencia: `docs/ARCHITECTURE.md` (módulos, reglas de dependencia, patrones obligatorios, alertas, auditoría, anulación lógica, RBAC).

## 1. Estándares de programación
### Lenguaje, toolchain y dependencias
- Rust estable 1.100.x, edición 2024, fijado en `src/backend/rust-toolchain.toml` (componentes `rustfmt` y `clippy`) y coherente con la imagen `rust:1.100-slim-trixie` de `infra.md` §1. `[workspace.package]` declara `edition = "2024"` y `rust-version = "1.100"`. Subir de versión es una tarea propia (sale una cada seis semanas; no hace falta seguirlas todas, sí no quedarse sin parches de seguridad).
- Workspace de Cargo con raíz en `src/backend/Cargo.toml`. Su `[workspace]` fija **`resolver = "3"`**: el workspace es virtual (sin `[package]` en la raíz) y en ese caso Cargo no deduce el resolver de la edición, usaría el 1 y mezclaría las funciones activadas en `[dev-dependencies]` con las de la compilación normal (dejaría pasar los constructores de `test-fixtures` al binario, §3). Cada dependencia se declara **una sola vez** en `[workspace.dependencies]`, con versión y, cuando el crate lo permite, `default-features = false` y solo las funciones que se usan; los crates miembros la heredan con `dep.workspace = true`. `Cargo.lock` se versiona y todos los comandos usan `--locked`. Una dependencia de producción nueva requiere aprobación del usuario (ADR o `approve.sh`); las de desarrollo van en `[dev-dependencies]` y deben figurar en ADR-002 o en un ADR posterior.
- **Versiones mínimas por seguridad** en `[workspace.dependencies]` (se escribe la versión completa, no solo `mayor.menor`, para que Cargo no resuelva una afectada): `tokio = "1.54.1"` (RUSTSEC-2026-0384 afecta a 1.54.0, retirada), `time = "0.3.55"` (RUSTSEC-2026-0009 afecta a < 0.3.47). En `Cargo.lock`, `cookie` (vía `axum-extra`) queda en ≥ 0.18.3 (RUSTSEC-2026-0594). Subir una versión mínima por un aviso nuevo lo hace la tarea que lo corrige.
- **Quién añade una dependencia**: `[workspace.dependencies]` es de backend-developer. Si qa-automation (`tests/Cargo.toml`) o database-engineer (`crates/schema-tests/Cargo.toml`) necesitan una dependencia de desarrollo que aún no está declarada, la tarea la pide: primero se aprueba en un ADR (o se amplía la lista de ADR-002), después backend-developer la añade a `[workspace.dependencies]` en la misma tarea y el dueño del crate la usa con `workspace = true`. Nadie declara una versión fuera de `[workspace.dependencies]`.
- Lints comunes en `[workspace.lints]`, heredados por todos los crates con `[lints] workspace = true`:
  - `rust`: `unsafe_code = "forbid"`.
  - `clippy`, en `deny`: `unwrap_used`, `expect_used`, `panic`, `todo`, `unimplemented`, `dbg_macro`, `print_stdout`, `print_stderr`, `let_underscore_must_use`, `let_underscore_future`, `indexing_slicing` (índices y cortes que pueden entrar en pánico: usar `get`) y `cast_possible_truncation` (conversiones numéricas con pérdida: usar `try_from`). Estos dos son el análisis estático de seguridad del backend: cubren la clase de fallo de RUSTSEC-2024-0363 (longitudes truncadas al convertirlas a un entero más pequeño).
  - `clippy.toml`: `allow-unwrap-in-tests = true`, `allow-expect-in-tests = true` (cubre `#[test]` y `#[cfg(test)] mod tests`).
  - **Crates y binarios solo de pruebas** (`fleet-test-support` con su binario `sweep-test-databases`, `fleet-schema-tests`, la biblioteca `support/` y cada `main.rs` de suite de `fleet-tests`, y cada archivo de `crates/*/tests/`): se compilan sin `cfg(test)` en su raíz, así que su `lib.rs` o `main.rs` (o el archivo de `tests/`) empieza por `#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic, clippy::indexing_slicing)]` con el comentario `// Código solo de pruebas: un fallo de preparación debe abortar la prueba.` Ningún crate de producción lleva ese `allow`, tampoco su módulo `fixtures` (`testing.md` §3, Constructores), que devuelve `Result`. `print_stderr` no entra en ese `allow`: su único uso permitido es el `Drop` de `TestDb`, con un `#[allow(clippy::print_stderr)]` local y su motivo (`testing.md` §1).
  - Un `#[allow(...)]` lleva un comentario con el motivo (y `ISSUE-NNN` si es temporal). `#[allow(unsafe_code)]` está prohibido.

### Errores
- Jerarquía en `fleet-core::error`: `AppError` (`enum` con `thiserror`) con las variantes `Validation { fields }`, `Unauthenticated`, `PermissionDenied`, `NotFound`, `BusinessRule { code }`, `InvalidStateTransition { code }`, `Conflict { code }`, `RateLimited { retry_after_secs }` (429 con `Retry-After`: límite de intentos de inicio de sesión), `Unavailable { retry_after_secs: Option<u32> }` (503, con `Retry-After` si se conoce: base caída en el inicio de sesión o sin permiso libre de un semáforo, §3) y `Unexpected(...)`. Cada `code` es un `&'static str` estable en `snake_case`.
- Cada crate define sus errores con `thiserror` y los convierte en `AppError` con `From`. Un único `impl IntoResponse for AppError` en `core` produce el formato de error del contrato (`docs/api/openapi.yaml`). `Unexpected` responde 500 con el `request_id` y se registra con su cadena de causas; el mensaje interno nunca sale al cliente.
- Errores de la base: `core::db_error` traduce `sqlx::Error::Database` por **nombre de restricción** (`constraint()`) y, para los disparadores, por `SQLSTATE` y código estable del mensaje (`database.md` §1), con el mapa nombre → error que declara cada crate en `error.rs`. Lo que no está en el mapa es `Unexpected`.
- `?` para propagar. Prohibidos: `unwrap`, `expect`, `panic!`, `let _ =` o `.ok()` para descartar un `Result`, e índices sobre datos externos sin comprobar el límite. `main` devuelve `Result` y el proceso termina con un código distinto de 0 si falla. Un pánico que escape lo convierte en 500 la capa `CatchPanicLayer` (sin detalles).

### Asíncrono
- tokio con el planificador multihilo. Nada bloqueante dentro de una tarea asíncrona: el hash de contraseñas (Argon2), la decodificación y recodificación de imágenes y cualquier cálculo pesado van en `tokio::task::spawn_blocking`; los archivos, con `tokio::fs`. Prohibidos `std::thread::sleep` y `block_on` dentro del runtime (la única excepción es el borrado de bases de prueba de `fleet-test-support`, `testing.md` §1, que usa un hilo propio).
- **Trabajo pesado con límite de concurrencia** (protege la memoria del contenedor: el pool de `spawn_blocking` admite cientos de hilos). Antes de cada `spawn_blocking` de Argon2 o de decodificación de imágenes se toma un permiso de un `tokio::sync::Semaphore` del `AppState`:
  - `password_hash_permits` (`FLEET_ARGON2_MAX_CONCURRENT`) para verificar o calcular hashes;
  - `image_decode_permits` (`FLEET_IMAGE_MAX_CONCURRENT`) para decodificar y recodificar imágenes.
  El permiso se pide con `tokio::time::timeout(espera, semaphore.acquire_owned())` (`FLEET_ARGON2_PERMIT_WAIT_MS`, `FLEET_IMAGE_PERMIT_WAIT_MS`); si no llega a tiempo, la petición responde `AppError::Unavailable` (503 con `Retry-After`) sin calcular nada. El permiso (`OwnedSemaphorePermit`) se mueve dentro del cierre de `spawn_blocking` para que se libere al terminar el cálculo, no al abandonar la petición. Una función de `core` (`core::limits::run_limited`) encapsula los dos pasos; nadie llama a `spawn_blocking` para estos cálculos sin ella.
- Rasgos (`trait`) con métodos asíncronos: firma `fn x(&self, ...) -> impl Future<Output = ...> + Send` en el rasgo y `async fn` en la implementación, con despacho estático (genéricos) o con un `enum` cuando la implementación se elige por configuración. Sin `async-trait` ni `dyn` para rasgos asíncronos (ADR-002). Un rasgo síncrono (p. ej. el reloj) sí se usa como `Arc<dyn Rasgo + Send + Sync>`.

### Configuración
- `fleet-core::config::AppConfig::from_env()` lee **todas** las variables al arrancar y falla con un mensaje que nombra la variable (nunca su valor) si falta una obligatoria o no es válida. Se lee con `std::env`, sin crates de configuración. Prefijo `FLEET_` (§5).
- `FLEET_ENV` = `production` | `development`. Son los dos únicos perfiles que acepta el entorno; las pruebas no leen el entorno, construyen `AppConfig::for_tests()` en código (`testing.md` §1).
- **Reglas de configuración** (una sola función, `core::config::validate`, que usan `fleet serve`, `fleet worker` y `fleet check-config`; el proceso no arranca si falla):
  - **Comunes a los dos perfiles** (nunca se relajan): todas las variables obligatorias presentes y válidas; parámetros de Argon2 ≥ mínimo de OWASP (m = 19 456 KiB, t = 2, p = 1); caducidades de sesión > 0 y ≤ los máximos de §3; permisos de cada semáforo (`FLEET_ARGON2_MAX_CONCURRENT`, `FLEET_IMAGE_MAX_CONCURRENT`) entre 1 y `MAX_HEAVY_WORK_PERMITS = 64` (constante con nombre en `core::config`; valor técnico, no del usuario); presupuesto de memoria (abajo); el usuario de la URL de la base no es `fleet_owner`; límites de cuerpo y de imagen dentro de sus máximos.
  - **Solo `production`**: `FLEET_PUBLIC_ORIGIN` con `https://` y un host que no sea de bucle local; cookie `__Host-fleet_session` con `Secure`; HSTS.
  - **Solo `development`**: `FLEET_PUBLIC_ORIGIN` con `http://` o `https://` y host `localhost`, `127.0.0.1` o `[::1]` (nunca un nombre de la red de la empresa); cookie `fleet_session` sin `Secure` si el origen es `http://`. Como el CSRF exige que `Origin` coincida con ese valor, un servidor real configurado por error en `development` rechazaría todas las escrituras de los navegadores de la planta: el error se ve, no abre nada.
  - **Presupuesto de memoria**, calculado **en KiB con `u64`** (nunca dividiendo KiB entre 1024, que redondea a la baja) y **solo con `checked_mul` y `checked_add`**: si una operación devuelve `None` (desbordamiento), `validate` rechaza la configuración con un error que nombra las variables implicadas. En release no se comprueba el desbordamiento de `*` y `+`, por eso están prohibidos en este cálculo.
    - `argon2_kib = FLEET_ARGON2_MEMORY_KIB × FLEET_ARGON2_MAX_CONCURRENT`;
    - `image_kib = FLEET_IMAGE_MAX_ALLOC_MIB × 1024 × IMAGE_WORK_MEMORY_FACTOR × FLEET_IMAGE_MAX_CONCURRENT`;
    - se acepta si `argon2_kib + image_kib ≤ FLEET_MEMORY_LIMIT_MIB × 1024 / HEAVY_WORK_MEMORY_DIVISOR`, con `HEAVY_WORK_MEMORY_DIVISOR = 2` (constante con nombre: la mitad del límite para el trabajo pesado; la otra mitad queda para el runtime, el pool y los búferes). Esa división redondea a la baja el límite, que es el lado conservador.
    - `FLEET_MEMORY_LIMIT_MIB` es el mismo valor que Compose usa como límite de memoria del contenedor (`infra.md` §1), así que la comprobación compara con el límite real.
    - `IMAGE_WORK_MEMORY_FACTOR = 3` (constante con nombre en `core::config`): `image::Limits` solo acota lo que reserva el decodificador. El factor 3 solo vale con este **orden obligatorio** del procesamiento de una imagen (`core::storage`, dentro de `run_limited`), que nunca deja vivos más de tres búferes del tamaño de la imagen decodificada:
      1. la subida se escribe en streaming en el archivo temporal (§3, Adjuntos); sus bytes nunca se cargan enteros en memoria;
      2. se decodifica **desde el archivo temporal** con un lector con búfer (`image::ImageReader` sobre `std::io::BufReader<std::fs::File>`; `std::fs` es correcto aquí porque todo el paso corre dentro de `spawn_blocking`), nunca desde un `Vec<u8>` con el archivo entero;
      3. se aplica la orientación y el búfer original se suelta (`drop`) en cuanto existe el rotado, antes de recodificar (con `DynamicImage::apply_orientation`, que sustituye la imagen, o soltando el original de forma explícita si se usa una función que devuelve una copia);
      4. se recodifica **en streaming a un segundo archivo temporal** del volumen (el codificador escribe en un `std::io::BufWriter<std::fs::File>`, nunca en un `Vec<u8>`) y después se hace `rename` al `storage_key`.
      Picos que cubre el 3: original + rotado durante la rotación (2), y rotado + la conversión de color o los búferes internos del codificador durante la recodificación (hasta 3).
    - **Tamaño máximo de subida de una imagen**: variable `FLEET_IMAGE_MAX_UPLOAD_MIB`, límite propio de la ruta de subida de imágenes (§3, Adjuntos). **Valor pendiente del usuario (P18)**: la variable se añade a `.env.example`, `ensure-env.sh` y `validate` en la tarea que implemente la subida de fotos, que no se cierra sin ese valor. `validate` comprueba además `FLEET_IMAGE_MAX_UPLOAD_MIB ≤ FLEET_IMAGE_MAX_ALLOC_MIB` (defensa adicional: si una implementación leyera el archivo a memoria, ese búfer seguiría acotado).
    - El factor es una estimación sin medir: la Fase 8 (performance-engineer) lo confirma o lo ajusta midiendo el pico de memoria en el **peor caso**: un PNG incompresible (píxeles aleatorios, RGBA de 8 bits) de las dimensiones máximas que admite `image::Limits`, con orientación EXIF que obliga a rotar 90° (valores 6 u 8). El cambio de valor se hace en una tarea.
- `fleet migrate` no usa estas reglas: solo lee la URL de la base con el rol propietario (la única configuración que recibe el servicio `migrate`, `infra.md` §1) y falla si falta.
- `fleet check-config --expect-env <production|development>` evalúa la configuración del entorno con `core::config::validate` y falla si algo es inseguro o falta, o si `FLEET_ENV` no es el perfil esperado. **La opción es obligatoria**: sin ella, o con un valor distinto de esos dos, el subcomando termina con un error de uso y código distinto de 0 sin validar nada (quien comprueba una configuración dice siempre qué perfil espera; así un `.env` de desarrollo nunca pasa por bueno en el servidor). No se conecta a la base ni imprime valores. Usos:
  - `security_scan` lo ejecuta con `--expect-env development` sobre el `.env` de desarrollo que genera `ensure-env.sh` (`infra.md` §1): comprueba las reglas comunes con los valores reales de desarrollo;
  - el procedimiento de despliegue lo ejecuta con `--expect-env production` sobre el `.env` del servidor antes de `docker compose up` (`infra.md` §1);
  - las reglas de `production` se prueban en `test_unit` con pruebas de `core::config::validate` que usan valores con forma de producción (origen `https://` aceptado; `http://`, host de bucle local, Argon2 bajo, caducidad por encima del máximo y memoria insuficiente rechazados). Así ninguna regla de producción se relaja para que `security_scan` pase en desarrollo.
- Cada variable obligatoria nueva se añade a la vez a `.env.example` y a `infra/scripts/ensure-env.sh` (`infra.md` §1).

### HTTP
- axum 0.8 sobre tokio, con capas de `tower-http`. Las capas se montan en `fleet-server`, de fuera hacia dentro: id de petición (`SetRequestIdLayer` + `PropagateRequestIdLayer`; el id lo genera **siempre** el servidor, se ignora el que envíe el cliente), traza (`TraceLayer`), `CatchPanicLayer`, límite de tiempo (`TimeoutLayer`), límite de cuerpo (`RequestBodyLimitLayer`; las rutas de subida tienen su propio límite), cabeceras de seguridad, contexto de petición, sesión y CSRF (§3).
- **Cabeceras de seguridad de las respuestas del backend** (`/api/` y `/health/`; política común en `infra.md` §3), con `SetResponseHeaderLayer::overriding`: `Content-Security-Policy: default-src 'none'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'` (una respuesta JSON no necesita cargar nada), `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: same-origin`, `Cross-Origin-Opener-Policy: same-origin`, `Permissions-Policy` con el mismo valor que `infra.md` §3, `Cache-Control: no-store` (las respuestas llevan datos personales y el token CSRF; ningún navegador ni proxy intermedio las guarda; ASVS 8.2.1) y `Strict-Transport-Security` con TLS (`production`). Las respuestas de descarga con `X-Accel-Redirect` no las repiten: las fija nginx en la ubicación `internal`.
- **IP del cliente**: el contexto de petición de `core` toma `X-Forwarded-For` como **un único valor** (el que fija nginx, `infra.md` §3) y lo valida con `std::net::IpAddr::from_str`; si falta o no es válido, queda vacío. Nunca se recorre una lista enviada por el cliente.
- Los rechazos de los extractores (`Json`, `Query`, `Path`, `Multipart`) se traducen a `AppError::Validation` con el formato del contrato; nunca se devuelve el texto por defecto de axum.

### Validación de entrada
- Los DTO de entrada (`api/dto.rs`) se deserializan con `serde` y `#[serde(deny_unknown_fields)]` y se validan en el borde con `validator` (`#[derive(Validate)]`: longitudes, rangos, formatos). Sus errores se traducen a `AppError::Validation` con la ruta del campo.
- La forma se valida en el borde; las invariantes de integridad las garantiza la base (`database.md`) y no se reprograman en el servicio; las reglas de negocio viven en `domain` y `service`.
- Tipos con significado (newtypes) donde evitan confusiones entre enteros: `VehicleId(i64)`, `Km(i64)`, `ActorId(i64)`. Sus constructores validan.

### Fechas, dinero y unidades
- Crate de fechas: **`time` 0.3** (≥ 0.3.55; funciones `std`, `macros` y `serde-well-known`; nunca `local-offset`), con la función `time` de sqlx (ADR-002). `chrono` y `chrono-tz` están prohibidos (sin mantenimiento según RustSec: RUSTSEC-2026-0543 y RUSTSEC-2026-0555); `deny.toml` los bloquea en `[bans]` (§6).
- Instantes `time::OffsetDateTime` (`timestamptz`), **siempre en UTC** dentro del programa (lo que llega de la base ya viene en UTC; lo que llega de la API se normaliza con `.to_offset(UtcOffset::UTC)` en el borde). Fechas `time::Date` (`date`). En los DTO, los instantes se serializan en RFC 3339 (`#[serde(with = "time::serde::rfc3339")]`) y las fechas como `AAAA-MM-DD` con el formato que declara `core::time` (`time::serde::format_description!`); nunca con el formato por defecto implícito.
- **Hora local de `America/Guayaquil`**: un único lugar, `core::time`, con la constante `AMERICA_GUAYAQUIL_OFFSET: UtcOffset = offset!(-5)` y las funciones `local_date(instante) -> Date` y `local_day_start(fecha) -> OffsetDateTime`. Motivo (verificado en la base IANA tzdb 2026f, archivo `southamerica`): Ecuador continental está en UTC−5 sin horario de verano desde el 1993-02-05. Si el país volviera a cambiar de hora o el sistema necesitara otra zona (p. ej. Galápagos, UTC−6), se cambia esta constante o se pasa a `jiff` con un ADR (ADR-002, Alternativas). Nadie convierte a hora local fuera de `core::time`.
- La hora actual sale **solo** del puerto `Clock` de `core` (`SystemClock` en producción, `FixedClock` en pruebas). Prohibido `OffsetDateTime::now_utc()`, `OffsetDateTime::now_local()` o `std::time::SystemTime::now()` fuera de `SystemClock` (la prueba de arquitectura lo busca, §3). Las columnas técnicas `created_at` y `updated_at` usan el `DEFAULT now()` de la base; las fechas de negocio (lectura, entrega, vencimiento, finalización) las pone el servicio a partir de `Clock`.
- Dinero: `rust_decimal::Decimal` (nunca `f32` ni `f64`), moneda USD. Kilometraje: entero `i64` de kilómetros. Sin coma flotante en reglas de negocio.
- sqlx se compila con la función `time` y **sin** `chrono`: las macros asignan `timestamptz` → `OffsetDateTime` y `date` → `Date` sin anotaciones ni `sqlx.toml`.

### Acceso a datos y transacciones
- Consultas con las macros comprobadas en compilación `sqlx::query!`, `query_as!` y `query_scalar!`. Los datos del modo sin conexión (`src/backend/.sqlx/`) se regeneran con `cargo sqlx prepare --workspace -- --all-targets` y se versionan; `build` comprueba que están al día (§6).
- `sqlx::query()` sin macro, o `QueryBuilder`, solo para SQL que no se conoce en compilación (filtros opcionales de listados), siempre con `push_bind` y nunca con texto que venga del usuario. `AssertSqlSafe` está prohibido con datos externos.
- Las funciones de acceso a datos reciben `conn: &mut PgConnection`; una transacción se pasa como `&mut *tx` y una lectura suelta toma una conexión del pool. Así la misma función sirve dentro y fuera de una transacción.
- Cada caso de uso que escribe abre **una** transacción (`state.db.begin()`), hace todo dentro y termina en `tx.commit()`. Un `?` antes del commit la revierte al soltarse. Las invariantes entre filas se protegen con `SELECT ... FOR UPDATE` sobre el agregado y con la restricción de la base (`database.md`). Nivel de aislamiento: `READ COMMITTED`.
- **Todo `UPDATE` nombra sus columnas** (no existe "guardar el objeto entero"). En `vehicles_vehicle` y `vehicles_odometer_reading`, solo las columnas concedidas a `fleet_app` (`database.md` §1, Roles).
- **Efectos tras confirmar**: lo que debe ocurrir después (evaluar alertas, notificar, avisar a otros módulos) se encola como trabajo en `core_job` **dentro de la misma transacción** (§3, Trabajos). Nunca se llama a un canal externo dentro de una transacción ni se lanza un `tokio::spawn` de negocio desde un caso de uso.
- Pool (`PgPoolOptions`): tamaño máximo, tiempo de adquisición y `statement_timeout` (en `after_connect`) por configuración. `backend` y `worker` se conectan con el rol `fleet_app` (`infra.md` §1).

### Logs
- `tracing` + `tracing-subscriber` con salida JSON a stdout. Cada línea lleva `request_id`, id de usuario (no datos personales) y módulo (`target`).
- Nunca se registran contraseñas, tokens, cookies, las cabeceras `Cookie` y `X-CSRF-Token`, cuerpos de petición ni datos personales de conductores. `#[instrument(skip_all, fields(...))]` con campos elegidos, nunca con todos los argumentos.

### Trabajos y salud
- Manejadores de trabajo pequeños, idempotentes y reintentables, que reciben identificadores (no objetos) y delegan en `service`. Carga útil JSON (`serde`) con un `KIND` estable; nunca formatos binarios ni datos personales en la carga útil. Reintentos con espera exponencial y límite; el trabajo que agota los intentos queda `FAILED` y se registra.
- `GET /health/live` (el proceso responde) y `GET /health/ready` (base disponible y migraciones al día): sin sesión, solo `GET`, sin versiones, nombres de host, trazas ni configuración. `fleet healthcheck` los consulta desde dentro del contenedor (la imagen de producción no tiene `curl`) **sin cliente HTTP**: abre una conexión TCP con `tokio::net::TcpStream` a `127.0.0.1` en el puerto de escucha de la configuración, escribe `GET /health/ready HTTP/1.1` con `Host: localhost` y `Connection: close`, lee la línea de estado y sale con 0 solo si es `200`, todo con un límite de tiempo. Unas veinte líneas en `fleet-server`, con su prueba contra el router en un puerto efímero; no se añade una dependencia de producción (`reqwest` es solo de desarrollo).
- Al arrancar, `fleet serve` y `fleet worker` comparan las migraciones embebidas con `_sqlx_migrations` (versión y suma de comprobación) y no arrancan si falta alguna o difiere. Nunca migran solos: eso lo hace `fleet migrate` (`infra.md` §1).

## 2. Estructura de directorios
```
src/backend/
  Cargo.toml                # [workspace]: resolver = "3", miembros, [workspace.dependencies], [workspace.lints]
  Cargo.lock
  rust-toolchain.toml  rustfmt.toml  clippy.toml  deny.toml
  .sqlx/                    # datos de consultas para compilar sin base (generados; se versionan)
  migrations/               # database-engineer (database.md)
  scripts/                  # check-sqlx-offline.sh, check-release-features.sh (§6), run-nextest.sh
                            #   (testing.md §1, barrido) y utilidades de desarrollo del backend
  crates/
    core/  audit/  users/  alerts/  notifications/
    vehicles/  documents/  drivers/  maintenance/  tires/  inspections/  incidents/
    assignments/  reports/
    server/                 # binario `fleet`: composición, router, capas, despacho de trabajos
    test-support/           # solo dev-dependency: bases de prueba, AppState de prueba, reloj fijo, pending_jobs,
                            #   binario sweep-test-databases (testing.md §1); depende solo de core
    schema-tests/           # database-engineer: pruebas del esquema (database.md §4)
```
Paquete `fleet-<carpeta>` (p. ej. `fleet-vehicles`), biblioteca `fleet_<carpeta>`. La responsabilidad, las dependencias y el dueño de cada módulo están en `docs/ARCHITECTURE.md` §Módulos (fuente única; no se repiten aquí).

Cada crate de módulo:
```
crates/<módulo>/
  Cargo.toml
  src/
    lib.rs                  # API pública: solo re-exporta lo que otros módulos pueden usar
    domain.rs | domain/     # reglas puras: sin sqlx, axum, tower, tokio ni E/S
    service.rs | service/   # casos de uso que escriben: transacción, auditoría, trabajos
    selectors.rs            # lecturas; API pública de lectura para otros módulos
    db.rs | db/             # SQL del módulo y tipos de fila; pub(crate), nunca público
    api/                    # mod.rs (registro de rutas), handlers.rs, dto.rs
    error.rs                # errores del módulo y mapa restricción → error
    permissions.rs          # permisos que declara el módulo
    events.rs               # cargas útiles de los eventos que publica (si aplica)
    jobs.rs                 # manejadores de los trabajos que consume (si aplica)
    rules.rs                # reglas de alerta que aporta al motor (si aplica)
    fixtures.rs             # constructores de datos de prueba; solo con la función test-fixtures (testing.md §3)
  tests/                    # pruebas del crate con base de datos (testing.md)
```
- Coincide con `factory.config.json → paths.backend` (`src/backend/*`).
- **Reparto de rutas dentro de `src/backend/`**: `migrations/` y `crates/schema-tests/` son de database-engineer (`paths.database`); el resto, de backend-developer, que no las edita (`factory.config.json → agents.backend-developer.deny` = `@database`). Si una tarea necesita una columna, la pide como hallazgo o la tarea incluye a database-engineer.
- `.sqlx/` y `Cargo.lock` los regenera cargo: la tarea que cambia consultas o dependencias commitea ese cambio y el revisor lo revisa.
- Un crate de módulo se crea en la fase que lo implementa, no antes (sin crates vacíos), y en el mismo cambio se añade al grafo de la prueba de arquitectura (§3). No se crean módulos que no estén en `docs/ARCHITECTURE.md` (software-architect).
- El crate de pruebas de integración vive en `tests/` (raíz del repositorio) y es miembro de este workspace con `package.workspace = "../src/backend"` (`testing.md` §2).

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones obligatorios. En este stack:
- **Capas dentro de cada crate**: `api` → `service` / `selectors` → `domain`; `service` y `selectors` usan `db`. `api` no tiene reglas de negocio ni SQL: deserializa y valida la forma, el registro de rutas comprueba el permiso, llama a un servicio o selector y serializa el resultado. `db` no decide reglas: ejecuta SQL y mapea filas.
- **Frontera entre módulos = frontera de crate**: un módulo solo usa lo que otro exporta en `lib.rs` (`service`, `selectors`, `events`, tipos de dominio públicos, `permissions`, `rules` si es `alerts`). `db` es privado: ningún crate consulta por SQL las tablas de otro; las FK sí apuntan a tablas de módulos inferiores (`database.md` §3).
- **Prueba de arquitectura** (`crates/server/tests/architecture.rs`, en `test_unit`), que falla si:
  - un `Cargo.toml` de módulo declara una dependencia `fleet-*` que no está permitida por el grafo de `docs/ARCHITECTURE.md` §Reglas de dependencia (Cargo ya impide los ciclos). **Fuente única**: la prueba lee `docs/ARCHITECTURE.md` (montado en solo lectura en `backend-dev`, `infra.md` §1; ruta `CARGO_MANIFEST_DIR/../../../../docs/ARCHITECTURE.md`), toma las líneas `<a> --> <b>` del bloque Mermaid de esa sección (las de trazo discontinuo `-.->` no cuentan hasta que el usuario decide la regla) y calcula qué módulos son alcanzables. No copia el grafo; si el documento no se encuentra o el bloque no tiene aristas, la prueba falla;
  - un crate técnico rompe su regla fija, escrita en la prueba porque no forma parte del grafo de negocio (`docs/ARCHITECTURE.md` §Módulos, crates técnicos): `fleet-test-support` solo depende de `fleet-core`; `fleet-schema-tests` solo de `fleet-core` y `fleet-test-support`; ningún crate depende de `fleet-server` salvo `fleet-tests`;
  - las `[dev-dependencies]` `fleet-*` de un módulo no siguen el grafo: solo puede nombrar a sí mismo, a los módulos que ya alcanza en el grafo, a `fleet-core` y a `fleet-test-support` (una dependencia de desarrollo hacia un módulo superior compilaría el módulo dos veces);
  - la función `test-fixtures` (`testing.md` §3, Constructores) aparece fuera de los tres sitios permitidos. La prueba recorre **todas** las secciones de cada `Cargo.toml` del workspace, raíz incluida: `[dependencies]`, `[dev-dependencies]`, `[build-dependencies]`, `[target.*.dependencies]`, `[target.*.dev-dependencies]`, `[target.*.build-dependencies]`, `[features]` y `[workspace.dependencies]`. Busca tanto `features = [..., "test-fixtures", ...]` en una dependencia como `"test-fixtures"` o `"<crate>/test-fixtures"` en `[features]`. Solo se permiten:
    1. `features = ["test-fixtures"]` en una entrada de `[dev-dependencies]` (no de `[target.*.dev-dependencies]`) de un crate de módulo o de `fleet-server`, hacia un crate que esa sección ya puede nombrar según la regla anterior;
    2. en `[features]` de un crate de módulo, la entrada `test-fixtures = [...]`, cuya lista está vacía o solo contiene `"<dep>/test-fixtures"`, donde `<dep>` es una dependencia `fleet-*` que el mismo crate declara en `[dependencies]` (así la función de un módulo activa la de sus dependencias directas y no hay que repetirlas en `[dev-dependencies]`). Ninguna otra entrada de `[features]`, tampoco `default`, nombra `test-fixtures`;
    3. cualquier sección de `tests/Cargo.toml` (`fleet-tests`, que solo se compila para pruebas).
    Todo lo demás falla; en particular, `[dependencies]` y `[target.*]` de un crate de producción, y `[workspace.dependencies]` (una función ahí se activaría en todos los crates que heredan la dependencia). La garantía final la da `build` con `scripts/check-release-features.sh` (§6), que comprueba el grafo resuelto del binario;
  - un archivo de `domain` usa `sqlx`, `axum`, `tower`, `tokio` o `std::fs`;
  - aparece `OffsetDateTime::now_utc`, `now_local` o `SystemTime::now` fuera de `core::time::SystemClock` (§1);
  - aparece `Router::route` o `.route(` fuera de `core::http` (toda ruta pasa por el registro con permiso).
- **Servicios (casos de uso)**: funciones `async` con nombre de acción (`record_odometer_reading`, `void_maintenance`, `finalize_inspection`) con la firma `(state: &AppState, ctx: &RequestContext, input: <entrada validada>) -> Result<<salida>, AppError>`. Abren la transacción, bloquean, aplican el dominio, escriben, auditan, encolan trabajos y confirman. **Como máximo tres parámetros** (`coding-standards.md` §1): todo lo que la operación necesita además del estado y el contexto va en el `struct` de entrada (p. ej. `VoidMaintenanceInput { id, reason }`); lo mismo para las funciones de `core` (`enqueue(conn, NewJob { .. })`).
- **Selectores**: funciones de lectura que reciben el alcance del usuario (p. ej. `for_actor`), única vía para que otro módulo lea datos de este.
- **Dominio puro**: cálculos y políticas (kilometraje restante, desgaste de llanta, vencimientos, elegibilidad de asignación, transiciones de estado) como funciones y tipos inmutables sin E/S, probados sin base.
- **Puertos**, solo donde hay o habrá varias implementaciones: `Clock` (sistema o fijo) y `NotificationChannel` (aplicación, correo, WhatsApp; un `enum` elegido por configuración). El almacenamiento de archivos es una sola implementación concreta (`core::storage::LocalStorage`, volumen `media`) que en pruebas apunta a un directorio temporal, sin rasgo (KISS). sqlx se usa directamente en `db`, sin capa de repositorios (ADR-002).
- **Composición en `fleet-server`**: es el único crate que conoce todos los módulos. Monta el `AppState` (pool, reloj, almacenamiento, configuración), une los registros de rutas, registra las reglas de alerta y despacha los trabajos con un `match` por `KIND`. Añadir un suscriptor a un evento o una regla de alerta es una línea aquí, sin tocar al publicador ni al motor.
- **Rutas con acceso declarado (RBAC denegado por defecto)**: las rutas solo se registran con `core::http::Routes`, y cada una declara `Access::Permission(p)`, `Access::Authenticated` o `Access::Public("<motivo>")`. No hay otra forma de registrar una ruta (prueba de arquitectura). El registro conserva la tabla (método, ruta, acceso) para la meta-prueba de permisos (`testing.md` §3). Los selectores acotan las lecturas al alcance del usuario (p. ej. el conductor solo ve sus asignaciones) para evitar IDOR.
- **Permisos y roles**: cada módulo declara sus permisos en `permissions.rs` como `core::auth::Permission` con código `<módulo>.<verbo>_<objeto>`. `users` fija los cinco roles de la especificación (decisión del usuario: roles fijos, un rol por usuario) y la matriz rol → códigos de permiso. Una prueba de `fleet-server` falla si la matriz nombra un código que ningún módulo declara o si un permiso declarado no aparece en la matriz.
- **Sesión** (todo en un único módulo, `users::session`; ADR-002, excepción 1): sesión de servidor en PostgreSQL (`users_session`), sin crate de sesiones:
  - Token opaco de 32 bytes de `getrandom`, codificado en hexadecimal en minúsculas con `std::fmt` (sin crate de codificación) en la cookie `__Host-fleet_session` (`HttpOnly`, `Secure`, `SameSite=Strict`, `Path=/`, sin `Domain`); en `development` con origen `http://`, `fleet_session` sin `Secure`. En la base solo se guarda el SHA-256 (`sha2`) de la cadena de la cookie y la búsqueda es por ese hash. Una cookie que no tiene exactamente 64 caracteres `[0-9a-f]` se trata como ausente, sin consultar la base.
  - Caducidad por inactividad (`FLEET_SESSION_IDLE_SECONDS`) y absoluta (`FLEET_SESSION_ABSOLUTE_SECONDS`): cada petición autenticada comprueba las dos en la misma consulta y renueva la de inactividad. `core::config::validate` rechaza valores por encima de los máximos `MAX_SESSION_IDLE_SECONDS` y `MAX_SESSION_ABSOLUTE_SECONDS`. **Propuesta, pendiente de confirmar por el usuario (ADR-002)**: máximos y valores por defecto de 30 min de inactividad y 12 h absoluta.
  - Al iniciar sesión se crea siempre una sesión nueva y se borra la que traía la cookie (rotación). Cerrar sesión borra la fila **y** responde con un `Set-Cookie` del mismo nombre, vacío, con `Max-Age=0` y los mismos atributos. Cambiar la contraseña o el rol de un usuario, o desactivarlo, borra todas sus sesiones en la misma transacción. Un trabajo periódico borra las caducadas.
  - El middleware carga el usuario y su rol en cada petición y deja `core::auth::CurrentUser` en las extensiones de la petición. Un usuario inactivo no tiene sesión válida.
- **CSRF**, dos capas en todo método que escribe (`POST`, `PUT`, `PATCH`, `DELETE`), incluido el inicio de sesión:
  1. `Origin` debe ser igual a `FLEET_PUBLIC_ORIGIN`; si falta `Origin`, `Sec-Fetch-Site` debe ser `same-origin`; si faltan los dos, se rechaza. `Origin: null` es distinto de `FLEET_PUBLIC_ORIGIN` y se rechaza.
  2. Con sesión, la cabecera `X-CSRF-Token` debe coincidir, comparada en tiempo constante (`subtle`), con el token de la sesión (32 bytes aleatorios, nuevo en cada inicio de sesión).
  - El token CSRF se guarda **en claro** en `users_session` (sin la cookie de sesión no sirve de nada y hay que compararlo con la cabecera); nunca se registra en logs. La respuesta que lo entrega a la SPA lleva `Cache-Control: no-store` (como toda `/api/`, §1). El contrato fija cómo lo recibe la SPA. El rechazo es un 403 con el código del contrato.
- **Contraseñas** (ASVS V2.1 y V2.4):
  - Argon2id (`argon2`) con parámetros por configuración, nunca por debajo del mínimo de OWASP (m = 19 456 KiB, t = 2, p = 1). Parámetros más bajos solo en `AppConfig::for_tests()`, que no se puede construir desde el entorno.
  - Longitud mínima de 12 caracteres (decisión del usuario) y **máxima de 128** (ASVS 2.1.2), comprobadas en el borde antes de cualquier hash; una contraseña más larga se rechaza con un error de validación, nunca se trunca.
  - Verificación y cálculo siempre con `core::limits::run_limited` (semáforo + `spawn_blocking`, §1). Con un usuario inexistente se verifica contra un hash fijo con los parámetros actuales, para que el tiempo de respuesta no revele si existe.
  - **Nuevo hash al entrar** (`needs_rehash`): tras una verificación correcta, si los parámetros guardados en la cadena PHC son menores que los actuales, se calcula el hash nuevo y se guarda en la misma transacción que crea la sesión.
  - **Cambiar la propia contraseña exige la contraseña actual** (ASVS 2.1.5), verificada como en el inicio de sesión. El restablecimiento por un Administrador del sistema es otro servicio, con motivo y auditoría. Los dos revocan todas las sesiones del usuario.
- **Límite de intentos de inicio de sesión** (`users_login_throttle`, compartido por todas las réplicas). Orden obligatorio del servicio de inicio de sesión:
  1. Validar la forma (longitudes) y el CSRF (capa HTTP).
  2. **Reservar el intento antes de calcular nada**: en una transacción corta y confirmada, `INSERT ... ON CONFLICT DO UPDATE ... RETURNING` incrementa de forma atómica el contador de la IP y el del **nombre de usuario normalizado** (minúsculas y sin espacios en los extremos), **exista o no el usuario**, y devuelve el recuento y el bloqueo vigente. Si alguno está bloqueado, responde `AppError::RateLimited` (429 con `Retry-After`) sin tocar Argon2. Si la base no responde, falla cerrado con `AppError::Unavailable` (503) y se registra.
  3. Tomar el permiso del semáforo de Argon2 y verificar. Si `run_limited` devuelve `AppError::Unavailable` (no llegó el permiso a tiempo), **se devuelve el intento** antes de responder 503: en una transacción corta, resta uno a los dos contadores, el de la IP y el del usuario (sin bajar de cero), y retira el bloqueo si fue esta reserva la que lo fijó, de modo que quedan como antes de la petición. Es seguro porque la contraseña no llegó a verificarse; así, saturar Argon2 no lleva a usuarios legítimos al bloqueo. Si esa transacción falla, se registra y se responde igualmente 503.
  4. Si acierta: pone a cero el contador del usuario, descuenta su intento del de la IP y crea la sesión, en una transacción. Si falla: audita el intento y responde 401 con el mismo cuerpo, código y forma que para un usuario inexistente.
  - **El contador por IP es la barrera principal.** El bloqueo por usuario es siempre **temporal, con espera creciente** hasta un máximo configurable y nunca permanente, para que nadie pueda dejar bloqueada una cuenta ajena conociendo solo su nombre. Los contadores caducan por ventana de tiempo y los borra el trabajo periódico de limpieza. Umbrales, ventana y esperas por configuración (pendientes del usuario).
- **Trabajos** (`core::jobs`): cola en la tabla `core_job` (`database.md`).
  - `enqueue(conn, NewJob { kind, payload, dedup_key, run_after })` se llama dentro de la transacción del caso de uso; la clave de deduplicación opcional evita encolar dos veces la misma evaluación pendiente.
  - El bucle de ejecución vive en `core::jobs::run_next(state, dispatcher)`, que recibe el despachador como parámetro; el despachador real (`match` por `KIND`) es `fleet_server::jobs::Dispatcher`, público para que `fleet-tests` lo use. Cada módulo expone sus manejadores como funciones (`jobs::handle_<kind>`), que sus propias pruebas llaman de forma directa (`testing.md` §1, Trabajos).
  - El `worker` reserva trabajos con `UPDATE ... WHERE id = (SELECT ... FOR UPDATE SKIP LOCKED LIMIT 1) RETURNING`, ejecuta el manejador fuera de esa transacción, marca `DONE` o lo reprograma con espera exponencial, y devuelve a `PENDING` los `RUNNING` abandonados tras un tiempo límite (caída del proceso). Varias réplicas de `worker` no se pisan.
  - Los eventos de dominio son trabajos con el `KIND` del evento (`vehicles.unit_odometer_changed`); `fleet-server` llama a cada suscriptor en orden y todos son idempotentes, así que un reintento del trabajo completo es seguro.
- **Tareas periódicas** (`core::schedule`): el planificador del `worker` revisa cada minuto `core_periodic_task` (última ejecución de cada tarea) y, con `pg_try_advisory_xact_lock` por tarea, encola la que toca y actualiza su marca en la misma transacción. Varias réplicas no duplican y un reinicio no pierde una pasada. Frecuencias por configuración (`docs/ARCHITECTURE.md` §Estrategia de alertas). Sin crate de cron.
- **Auditoría explícita**: los servicios de operaciones críticas llaman a `fleet_audit::record(&mut *tx, ctx, entrada)` en la misma transacción (`docs/ARCHITECTURE.md` §Auditoría). `RequestContext` (actor, IP, `request_id`) se pasa de forma explícita a los servicios; los trabajos guardan el `request_id` de origen y actúan como `system:<kind>`.
- **Adjuntos y fotos** (subida y descarga; la parte de nginx está en `infra.md` §3):
  - **Lista permitida** de tipos, configurable en `core::storage`; formatos y tamaños los fija el usuario (P12, P59, P18). Propuesta inicial: JPEG, PNG y PDF. SVG, HTML y cualquier tipo con scripts quedan fuera siempre.
  - **Tipo detectado por el contenido**, nunca por la extensión ni por el `Content-Type` que envía el cliente: firma de los primeros bytes comprobada por código propio de `core` (sin dependencias). Si la firma, la extensión y el tipo declarado no coinciden, se rechaza con un error tipado.
  - **Imágenes**: se decodifican con `image` (solo las funciones `jpeg` y `png`) con `image::Limits` (ancho y alto máximos y memoria máxima `FLEET_IMAGE_MAX_ALLOC_MIB`, que entra en el presupuesto de memoria de §1 multiplicada por `IMAGE_WORK_MEMORY_FACTOR`, porque la orientación y la recodificación necesitan búferes que `image::Limits` no cuenta; superar un límite es un error), siguiendo el orden obligatorio de decodificación, rotación y recodificación de §1 (Presupuesto de memoria), dentro de `core::limits::run_limited` con el semáforo `image_decode_permits` (503 si no hay permiso a tiempo), se aplica la orientación y se **recodifican** al guardarlas, lo que elimina el contenido incrustado y los metadatos EXIF. Conservar EXIF (P12, P59) exigiría otra dependencia y un ADR; la tarea que implemente las fotos no se cierra sin esa decisión del usuario.
  - **Subida**: `Multipart` de axum con el límite de tamaño de la ruta (en la de imágenes, `FLEET_IMAGE_MAX_UPLOAD_MIB`, §1; valor pendiente de P18); escritura en un archivo temporal del volumen calculando el `sha256` mientras se escribe, y `rename` al `storage_key` (UUID v4 generado por el servidor).
  - **Metadatos**: se guarda el MIME **validado** (no el declarado), el tamaño, el `sha256` y el `storage_key` (`database.md` §1); el nombre original solo como metadato, nunca como ruta.
  - **Descarga**: el handler obtiene el adjunto **a través del registro padre** con el selector acotado al usuario (p. ej. el mantenimiento visible para él y, dentro, su adjunto); nunca busca un archivo por `storage_key` ni lo expone en la API. La respuesta lleva `Content-Type` desde el MIME guardado, `Content-Disposition` (`inline` solo para imágenes de la lista; `attachment` para el resto) con el nombre original codificado según RFC 6266 (`filename*`, función propia de `core` con pruebas) y `X-Accel-Redirect` hacia la ubicación `internal`.
- **Anulación lógica**: las entidades históricas se anulan con un servicio `void_<entidad>(state, ctx, input)`, cuya entrada lleva el identificador y el motivo (`Void<Entidad>Input { id, reason }`); nunca un `DELETE`.
- **Motor de alertas**: cada módulo que genera alertas implementa `fleet_alerts::AlertRule` en `rules.rs` y `fleet-server` la registra; el motor no conoce los dominios (`docs/ARCHITECTURE.md` §Estrategia de alertas).
- **Sin panel de administración técnico**: no existe ni se añade. La administración funcional es parte del producto (pantallas del Administrador del sistema, con servicios y auditoría). El soporte técnico usa subcomandos del binario `fleet` (`serve`, `worker`, `migrate`, `healthcheck`, `check-config` y `bootstrap-admin`) y `psql` en el contenedor `db` para el DBA. Ningún subcomando salta servicios, auditoría ni anulación lógica. Los subcomandos se leen con `std::env::args` y un `match`, sin crate de línea de comandos.
- **`fleet bootstrap-admin`** solo sirve para el **primer** Administrador del sistema: en una transacción con un bloqueo consultivo propio, comprueba que no hay ningún Administrador del sistema activo y, si lo hay, termina con error sin crear nada (no es una puerta trasera permanente; cualquier otra alta pasa por el producto). Lee la contraseña de la entrada estándar, nunca de argumentos ni variables, la valida con las mismas reglas de longitud y la audita como `system:bootstrap-admin`.
- **API**: solo JSON; paginación obligatoria con tamaño máximo (`core::pagination`); filtros con parámetros tipados (`Query<Filtro>`) y `QueryBuilder` con `push_bind`. Las rutas, cuerpos y errores los fija el contrato `docs/api/openapi.yaml` (api-architect): los DTO se escriben a mano para cumplirlo y las pruebas de contrato lo verifican. No se genera código ni esquema desde el contrato ni el contrato desde el código.

## 4. Frameworks de testing
- Unitarias: arnés de `cargo test` ejecutado con `cargo nextest`, `#[tokio::test]` para lo asíncrono. El dominio se prueba en `#[cfg(test)] mod tests` del mismo archivo; servicios, selectores, `db` y API del crate, en `crates/<módulo>/tests/` contra PostgreSQL real con `fleet-test-support` → comando `test_unit`.
- Integración: crate `fleet-tests` (`tests/`), con el router completo en proceso (`tower::ServiceExt::oneshot`) y validación de las respuestas contra `docs/api/openapi.yaml` → comando `test_integration`.
- Ubicación y nomenclatura: `crates/<módulo>/tests/<capa>_<tema>.rs` (p. ej. `service_odometer.rs`, `api_vehicles.rs`); constructores de datos en el módulo `fixtures` de cada crate, con la función `test-fixtures` (`testing.md` §3).
- Mínimo por caso de uso: camino feliz, cada regla de negocio rechazada, permiso denegado por rol, auditoría escrita (si es operación crítica) y ausencia de borrado físico (si es entidad histórica).
- La sesión, el CSRF, el inicio de sesión y los límites de concurrencia tienen una lista de pruebas obligatorias propia (`testing.md` §3, Pruebas obligatorias de la excepción 1).
- Cobertura: `cargo llvm-cov`, con objetivo del 80 % de líneas en `domain` y `service`, exigido desde la Fase 3.
- Detalle común: `testing.md`.

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos / módulos | `snake_case.rs` | `odometer.rs`, `service_odometer.rs` |
| Crates | paquete `fleet-<módulo>` (`kebab-case`) en `crates/<módulo>`; módulos de negocio en plural inglés | `fleet-vehicles`, `fleet-assignments` |
| Clases / tipos (`struct`, `enum`, `trait`) | `UpperCamelCase` | `Vehicle`, `MaintenancePlan`, `AlertRule` |
| Funciones / variables | `snake_case`; servicios con verbo | `record_odometer_reading`, `km_remaining` |
| Constantes | `SCREAMING_SNAKE_CASE` | `MAX_PAGE_SIZE` |
| Errores | `enum <Módulo>Error` con una variante por motivo; código `snake_case` | `OdometerError::Decrease` → `odometer_decrease` |
| Eventos | `UpperCamelCase` en pasado; `KIND` `<módulo>.<evento>` | `OdometerRecorded` → `vehicles.odometer_recorded` |
| Trabajos | `KIND` `<módulo>.<verbo>_<objeto>` | `alerts.evaluate_subject` |
| Permisos | `<módulo>.<verbo>_<objeto>` | `assignments.authorize_assignment`, `vehicles.release_vehicle` |
| URLs | `kebab-case`, sustantivos en plural, prefijo `/api/v1/` (lo fija el contrato) | `/api/v1/odometer-readings` |
| Variables de entorno | `FLEET_` + `SCREAMING_SNAKE_CASE`; unidad al final (`_SECONDS`, `_MS`, `_KIB`, `_MIB`) | `FLEET_PUBLIC_ORIGIN`, `FLEET_SESSION_IDLE_SECONDS`, `FLEET_ARGON2_MAX_CONCURRENT`, `FLEET_MEMORY_LIMIT_MIB` |
| Tablas / columnas (BD) | ver `database.md` | `vehicles_vehicle.current_odometer_km` |

Identificadores, código y mensajes de log en inglés; textos mostrados al usuario en español.

## 6. Herramientas de análisis estático
- Linter / formateador → comando `lint` (en el contenedor `backend-dev`, con `SQLX_OFFLINE=true`, sin base):
  - `cargo fmt --all --check` (`rustfmt.toml`);
  - `cargo clippy --workspace --all-targets --locked -- -D warnings` con los lints de §1 (incluye las pruebas y el crate `fleet-tests`);
  - `cargo deny --locked check bans licenses sources` (`deny.toml`: lista de licencias permitidas, solo el registro crates.io, crates prohibidos).
- **`deny.toml`** (formato de cargo-deny 0.22):
  - `[advisories]`: `yanked = "deny"` (una versión retirada del registro hace fallar), `unmaintained = "all"` y `unsound = "all"` (los avisos de crates sin mantenimiento o con fallos de solidez cuentan como error también en dependencias indirectas). Cada entrada de `ignore` es una tabla con `id`, `reason` que cita un `ISSUE-NNN` y `expiry` (fecha de revisión); ignorar un aviso es una decisión que revisa security-engineer.
  - `[bans]`: `deny` con `chrono` y `chrono-tz` (RUSTSEC-2026-0543 y RUSTSEC-2026-0555; se usa `time`, §1) y `multiple-versions = "warn"`.
  - `[sources]`: solo el registro de crates.io; sin dependencias de git.
- Seguridad / dependencias → comando `security_scan`: `cargo deny --locked check advisories` (base RustSec; necesita salida a internet desde el equipo de desarrollo) y `fleet check-config --expect-env development` (§1: reglas comunes con los valores reales de desarrollo; las de producción las prueba `test_unit`). `unsafe_code = "forbid"` en todo el workspace; `indexing_slicing` y `cast_possible_truncation` en `deny` (§1).
- En `build`: imagen de producción compilada en modo sin conexión de sqlx (siempre con `-p fleet-server`, nunca para todo el workspace: sin `-p`, Cargo uniría las funciones de las dependencias de `fleet-tests`, `infra.md` §1) y dos scripts en `backend-dev`:
  - `scripts/check-sqlx-offline.sh`, que crea una base `test_build_*`, aplica las migraciones como `fleet_owner` y ejecuta `cargo sqlx prepare --workspace --check -- --all-targets`. Falla si una consulta no encaja con el esquema o si `.sqlx/` no está al día;
  - `scripts/check-release-features.sh`, que ejecuta `cargo tree -p fleet-server -e normal,features --locked` y falla si el comando falla o si su salida contiene `test-fixtures` (los constructores llegarían al binario `fleet`). Con `set -euo pipefail`; un `grep` sin coincidencias es el resultado correcto, no un error.
- Grafo de módulos, pureza del dominio y registro de rutas: prueba de arquitectura (§3), dentro de `test_unit`.
