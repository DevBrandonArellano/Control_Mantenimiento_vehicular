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
- Workspace de Cargo con raíz en `src/backend/Cargo.toml`. Cada dependencia se declara **una sola vez** en `[workspace.dependencies]`, con versión y, cuando el crate lo permite, `default-features = false` y solo las funciones que se usan; los crates miembros la heredan con `dep.workspace = true`. `Cargo.lock` se versiona y todos los comandos usan `--locked`. Una dependencia de producción nueva requiere aprobación del usuario (ADR o `approve.sh`); las de desarrollo van en `[dev-dependencies]` y deben figurar en ADR-002 o en un ADR posterior.
- Lints comunes en `[workspace.lints]`, heredados por todos los crates con `[lints] workspace = true`:
  - `rust`: `unsafe_code = "forbid"`.
  - `clippy`, en `deny`: `unwrap_used`, `expect_used`, `panic`, `todo`, `unimplemented`, `dbg_macro`, `print_stdout`, `print_stderr`, `let_underscore_must_use`, `let_underscore_future`.
  - `clippy.toml`: `allow-unwrap-in-tests = true`, `allow-expect-in-tests = true` (solo en código de prueba).
  - Un `#[allow(...)]` lleva un comentario con el motivo (y `ISSUE-NNN` si es temporal). `#[allow(unsafe_code)]` está prohibido.

### Errores
- Jerarquía en `fleet-core::error`: `AppError` (`enum` con `thiserror`) con las variantes `Validation { fields }`, `Unauthenticated`, `PermissionDenied`, `NotFound`, `BusinessRule { code }`, `InvalidStateTransition { code }`, `Conflict { code }`, `Unavailable` y `Unexpected(...)`. Cada `code` es un `&'static str` estable en `snake_case`.
- Cada crate define sus errores con `thiserror` y los convierte en `AppError` con `From`. Un único `impl IntoResponse for AppError` en `core` produce el formato de error del contrato (`docs/api/openapi.yaml`). `Unexpected` responde 500 con el `request_id` y se registra con su cadena de causas; el mensaje interno nunca sale al cliente.
- Errores de la base: `core::db_error` traduce `sqlx::Error::Database` por **nombre de restricción** (`constraint()`) y, para los disparadores, por `SQLSTATE` y código estable del mensaje (`database.md` §1), con el mapa nombre → error que declara cada crate en `error.rs`. Lo que no está en el mapa es `Unexpected`.
- `?` para propagar. Prohibidos: `unwrap`, `expect`, `panic!`, `let _ =` o `.ok()` para descartar un `Result`, e índices sobre datos externos sin comprobar el límite. `main` devuelve `Result` y el proceso termina con un código distinto de 0 si falla. Un pánico que escape lo convierte en 500 la capa `CatchPanicLayer` (sin detalles).

### Asíncrono
- tokio con el planificador multihilo. Nada bloqueante dentro de una tarea asíncrona: el hash de contraseñas (Argon2), la decodificación y recodificación de imágenes y cualquier cálculo pesado van en `tokio::task::spawn_blocking`; los archivos, con `tokio::fs`. Prohibidos `std::thread::sleep` y `block_on` dentro del runtime.
- Rasgos (`trait`) con métodos asíncronos: firma `fn x(&self, ...) -> impl Future<Output = ...> + Send` en el rasgo y `async fn` en la implementación, con despacho estático (genéricos) o con un `enum` cuando la implementación se elige por configuración. Sin `async-trait` ni `dyn` para rasgos asíncronos (ADR-002). Un rasgo síncrono (p. ej. el reloj) sí se usa como `Arc<dyn Rasgo + Send + Sync>`.

### Configuración
- `fleet-core::config::AppConfig::from_env()` lee **todas** las variables al arrancar y falla con un mensaje que nombra la variable (nunca su valor) si falta una obligatoria o no es válida. Se lee con `std::env`, sin crates de configuración. Prefijo `FLEET_` (§5).
- `FLEET_ENV` = `production` | `development` | `test`. En `production` no hay valores por defecto inseguros: cookie `Secure` y con prefijo `__Host-`, `FLEET_PUBLIC_ORIGIN` explícito con `https://`, HSTS, parámetros de Argon2 de producción. Cada variable obligatoria nueva se añade a la vez a `.env.example` y a `infra/scripts/ensure-env.sh` (`infra.md` §1).
- `fleet check-config` evalúa la configuración con las reglas de `production`, sea cual sea `FLEET_ENV`, y falla si algo es inseguro o falta (comando `security_scan`; equivale al antiguo `check --deploy`).

### HTTP
- axum 0.8 sobre tokio, con capas de `tower-http`. Las capas se montan en `fleet-server`, de fuera hacia dentro: id de petición (`SetRequestIdLayer` + `PropagateRequestIdLayer`; el id lo genera **siempre** el servidor, se ignora el que envíe el cliente), traza (`TraceLayer`), `CatchPanicLayer`, límite de tiempo (`TimeoutLayer`), límite de cuerpo (`RequestBodyLimitLayer`; las rutas de subida tienen su propio límite), cabeceras de seguridad, contexto de petición, sesión y CSRF (§3).
- **Cabeceras de seguridad de las respuestas del backend** (`/api/` y `/health/`; política común en `infra.md` §3), con `SetResponseHeaderLayer::overriding`: `Content-Security-Policy: default-src 'none'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'` (una respuesta JSON no necesita cargar nada), `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: same-origin`, `Cross-Origin-Opener-Policy: same-origin`, `Permissions-Policy` con el mismo valor que `infra.md` §3 y `Strict-Transport-Security` con TLS (`production`). Las respuestas de descarga con `X-Accel-Redirect` no las repiten: las fija nginx en la ubicación `internal`.
- **IP del cliente**: el contexto de petición de `core` toma `X-Forwarded-For` como **un único valor** (el que fija nginx, `infra.md` §3) y lo valida con `std::net::IpAddr::from_str`; si falta o no es válido, queda vacío. Nunca se recorre una lista enviada por el cliente.
- Los rechazos de los extractores (`Json`, `Query`, `Path`, `Multipart`) se traducen a `AppError::Validation` con el formato del contrato; nunca se devuelve el texto por defecto de axum.

### Validación de entrada
- Los DTO de entrada (`api/dto.rs`) se deserializan con `serde` y `#[serde(deny_unknown_fields)]` y se validan en el borde con `validator` (`#[derive(Validate)]`: longitudes, rangos, formatos). Sus errores se traducen a `AppError::Validation` con la ruta del campo.
- La forma se valida en el borde; las invariantes de integridad las garantiza la base (`database.md`) y no se reprograman en el servicio; las reglas de negocio viven en `domain` y `service`.
- Tipos con significado (newtypes) donde evitan confusiones entre enteros: `VehicleId(i64)`, `Km(i64)`, `ActorId(i64)`. Sus constructores validan.

### Fechas, dinero y unidades
- Instantes `chrono::DateTime<Utc>` (`timestamptz`); fechas `chrono::NaiveDate` (`date`). La conversión a la fecha local se hace con `chrono-tz` y `America/Guayaquil` en un único lugar (`core::time`).
- La hora actual sale **solo** del puerto `Clock` de `core` (`SystemClock` en producción, `FixedClock` en pruebas). Prohibido `Utc::now()` o `Local::now()` fuera de `SystemClock`. Las columnas técnicas `created_at` y `updated_at` usan el `DEFAULT now()` de la base; las fechas de negocio (lectura, entrega, vencimiento, finalización) las pone el servicio a partir de `Clock`.
- Dinero: `rust_decimal::Decimal` (nunca `f32` ni `f64`), moneda USD. Kilometraje: entero `i64` de kilómetros. Sin coma flotante en reglas de negocio.
- sqlx se compila con la función `chrono` y **sin** `time`. Si alguna dependencia activa `time` en sqlx, `sqlx.toml` fija `chrono` como preferido para que las macros no cambien de tipo en silencio.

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
- `GET /health/live` (el proceso responde) y `GET /health/ready` (base disponible y migraciones al día): sin sesión, solo `GET`, sin versiones, nombres de host, trazas ni configuración. `fleet healthcheck` los consulta desde dentro del contenedor (la imagen de producción no tiene `curl`).
- Al arrancar, `fleet serve` y `fleet worker` comparan las migraciones embebidas con `_sqlx_migrations` (versión y suma de comprobación) y no arrancan si falta alguna o difiere. Nunca migran solos: eso lo hace `fleet migrate` (`infra.md` §1).

## 2. Estructura de directorios
```
src/backend/
  Cargo.toml                # [workspace]: miembros, [workspace.dependencies], [workspace.lints]
  Cargo.lock
  rust-toolchain.toml  rustfmt.toml  clippy.toml  deny.toml
  .sqlx/                    # datos de consultas para compilar sin base (generados; se versionan)
  migrations/               # database-engineer (database.md)
  scripts/                  # check-sqlx-offline.sh y utilidades de desarrollo del backend
  crates/
    core/  audit/  users/  alerts/  notifications/
    vehicles/  documents/  drivers/  maintenance/  tires/  inspections/  incidents/
    assignments/  reports/
    server/                 # binario `fleet`: composición, router, capas, despacho de trabajos
    test-support/           # solo dev-dependency: bases de prueba, constructores, reloj fijo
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
  - un `Cargo.toml` declara una dependencia `fleet-*` que no está en el grafo de `docs/ARCHITECTURE.md` §Reglas de dependencia (Cargo ya impide los ciclos);
  - un archivo de `domain` usa `sqlx`, `axum`, `tower`, `tokio` o `std::fs`;
  - aparece `Router::route` o `.route(` fuera de `core::http` (toda ruta pasa por el registro con permiso).
- **Servicios (casos de uso)**: funciones `async` con nombre de acción (`record_odometer_reading`, `void_maintenance`, `finalize_inspection`) con la firma `(state: &AppState, ctx: &RequestContext, input: <entrada validada>) -> Result<<salida>, AppError>`. Abren la transacción, bloquean, aplican el dominio, escriben, auditan, encolan trabajos y confirman.
- **Selectores**: funciones de lectura que reciben el alcance del usuario (p. ej. `for_actor`), única vía para que otro módulo lea datos de este.
- **Dominio puro**: cálculos y políticas (kilometraje restante, desgaste de llanta, vencimientos, elegibilidad de asignación, transiciones de estado) como funciones y tipos inmutables sin E/S, probados sin base.
- **Puertos**, solo donde hay o habrá varias implementaciones: `Clock` (sistema o fijo) y `NotificationChannel` (aplicación, correo, WhatsApp; un `enum` elegido por configuración). El almacenamiento de archivos es una sola implementación concreta (`core::storage::LocalStorage`, volumen `media`) que en pruebas apunta a un directorio temporal, sin rasgo (KISS). sqlx se usa directamente en `db`, sin capa de repositorios (ADR-002).
- **Composición en `fleet-server`**: es el único crate que conoce todos los módulos. Monta el `AppState` (pool, reloj, almacenamiento, configuración), une los registros de rutas, registra las reglas de alerta y despacha los trabajos con un `match` por `KIND`. Añadir un suscriptor a un evento o una regla de alerta es una línea aquí, sin tocar al publicador ni al motor.
- **Rutas con acceso declarado (RBAC denegado por defecto)**: las rutas solo se registran con `core::http::Routes`, y cada una declara `Access::Permission(p)`, `Access::Authenticated` o `Access::Public("<motivo>")`. No hay otra forma de registrar una ruta (prueba de arquitectura). El registro conserva la tabla (método, ruta, acceso) para la meta-prueba de permisos (`testing.md` §3). Los selectores acotan las lecturas al alcance del usuario (p. ej. el conductor solo ve sus asignaciones) para evitar IDOR.
- **Permisos y roles**: cada módulo declara sus permisos en `permissions.rs` como `core::auth::Permission` con código `<módulo>.<verbo>_<objeto>`. `users` fija los cinco roles de la especificación (decisión del usuario: roles fijos, un rol por usuario) y la matriz rol → códigos de permiso. Una prueba de `fleet-server` falla si la matriz nombra un código que ningún módulo declara o si un permiso declarado no aparece en la matriz.
- **Sesión** (en `users`): sesión de servidor en PostgreSQL (`users_session`), sin crate de sesiones (ADR-002):
  - Token opaco de 32 bytes de `getrandom`, codificado en hexadecimal, en la cookie `__Host-fleet_session` (`HttpOnly`, `Secure`, `SameSite=Strict`, `Path=/`, sin `Domain`); en desarrollo sin TLS, `fleet_session` sin `Secure`. En la base solo se guarda su SHA-256 (`sha2`) y la búsqueda es por ese hash.
  - Caducidad por inactividad y absoluta, ambas por configuración: cada petición autenticada comprueba las dos en la misma consulta y renueva la de inactividad.
  - Al iniciar sesión se crea siempre una sesión nueva y se borra la que traía la cookie (rotación). Cerrar sesión borra la fila. Cambiar la contraseña o el rol de un usuario, o desactivarlo, borra todas sus sesiones en la misma transacción. Un trabajo periódico borra las caducadas.
  - El middleware carga el usuario y su rol en cada petición y deja `core::auth::CurrentUser` en las extensiones de la petición. Un usuario inactivo no tiene sesión válida.
- **CSRF**, dos capas en todo método que escribe (`POST`, `PUT`, `PATCH`, `DELETE`), incluido el inicio de sesión:
  1. `Origin` debe ser igual a `FLEET_PUBLIC_ORIGIN`; si falta `Origin`, `Sec-Fetch-Site` debe ser `same-origin`; si faltan los dos, se rechaza.
  2. Con sesión, la cabecera `X-CSRF-Token` debe coincidir, comparada en tiempo constante (`subtle`), con el token de la sesión (32 bytes aleatorios, nuevo en cada inicio de sesión).
  El contrato fija cómo recibe la SPA el token. El rechazo es un 403 con el código del contrato.
- **Contraseñas**: Argon2id (`argon2`) con parámetros por configuración, nunca por debajo del mínimo de OWASP (m = 19 456 KiB, t = 2, p = 1); parámetros más bajos solo con `FLEET_ENV=test`. Verificación en `spawn_blocking`. Con un usuario inexistente se verifica contra un hash fijo, para no revelar por el tiempo de respuesta si existe. Longitud mínima de 12 caracteres (decisión del usuario).
- **Límite de intentos de inicio de sesión**: contadores en PostgreSQL (`users_login_throttle`, por IP y por usuario), actualizados con un `INSERT ... ON CONFLICT DO UPDATE` atómico y compartidos por todas las réplicas. **El contador por IP es la barrera principal.** El bloqueo por usuario es siempre **temporal, con espera creciente** hasta un máximo configurable y nunca permanente, para que nadie pueda dejar bloqueada una cuenta ajena conociendo solo su nombre. Si la base no responde, el inicio de sesión falla cerrado (503) y se registra. Los intentos fallidos se auditan; umbrales y duraciones por configuración (pendientes del usuario).
- **Trabajos** (`core::jobs`): cola en la tabla `core_job` (`database.md`).
  - `enqueue(conn, kind, &payload, opciones)` se llama dentro de la transacción del caso de uso; una clave de deduplicación opcional evita encolar dos veces la misma evaluación pendiente.
  - El `worker` reserva trabajos con `UPDATE ... WHERE id = (SELECT ... FOR UPDATE SKIP LOCKED LIMIT 1) RETURNING`, ejecuta el manejador fuera de esa transacción, marca `DONE` o lo reprograma con espera exponencial, y devuelve a `PENDING` los `RUNNING` abandonados tras un tiempo límite (caída del proceso). Varias réplicas de `worker` no se pisan.
  - Los eventos de dominio son trabajos con el `KIND` del evento (`vehicles.unit_odometer_changed`); `fleet-server` llama a cada suscriptor en orden y todos son idempotentes, así que un reintento del trabajo completo es seguro.
- **Tareas periódicas** (`core::schedule`): el planificador del `worker` revisa cada minuto `core_periodic_task` (última ejecución de cada tarea) y, con `pg_try_advisory_xact_lock` por tarea, encola la que toca y actualiza su marca en la misma transacción. Varias réplicas no duplican y un reinicio no pierde una pasada. Frecuencias por configuración (`docs/ARCHITECTURE.md` §Estrategia de alertas). Sin crate de cron.
- **Auditoría explícita**: los servicios de operaciones críticas llaman a `fleet_audit::record(&mut *tx, ctx, entrada)` en la misma transacción (`docs/ARCHITECTURE.md` §Auditoría). `RequestContext` (actor, IP, `request_id`) se pasa de forma explícita a los servicios; los trabajos guardan el `request_id` de origen y actúan como `system:<kind>`.
- **Adjuntos y fotos** (subida y descarga; la parte de nginx está en `infra.md` §3):
  - **Lista permitida** de tipos, configurable en `core::storage`; formatos y tamaños los fija el usuario (P12, P59, P18). Propuesta inicial: JPEG, PNG y PDF. SVG, HTML y cualquier tipo con scripts quedan fuera siempre.
  - **Tipo detectado por el contenido**, nunca por la extensión ni por el `Content-Type` que envía el cliente: firma de los primeros bytes comprobada por código propio de `core` (sin dependencias). Si la firma, la extensión y el tipo declarado no coinciden, se rechaza con un error tipado.
  - **Imágenes**: se decodifican con `image` (solo las funciones `jpeg` y `png`) con `image::Limits` (ancho, alto y memoria máximos como constantes con nombre en la configuración; superar un límite es un error), se aplica la orientación y se **recodifican** al guardarlas, lo que elimina el contenido incrustado y los metadatos EXIF. Conservar EXIF (P12, P59) exigiría otra dependencia y un ADR; la tarea que implemente las fotos no se cierra sin esa decisión del usuario.
  - **Subida**: `Multipart` de axum con el límite de tamaño de la ruta; escritura en un archivo temporal del volumen calculando el `sha256` mientras se escribe, y `rename` al `storage_key` (UUID v4 generado por el servidor).
  - **Metadatos**: se guarda el MIME **validado** (no el declarado), el tamaño, el `sha256` y el `storage_key` (`database.md` §1); el nombre original solo como metadato, nunca como ruta.
  - **Descarga**: el handler obtiene el adjunto **a través del registro padre** con el selector acotado al usuario (p. ej. el mantenimiento visible para él y, dentro, su adjunto); nunca busca un archivo por `storage_key` ni lo expone en la API. La respuesta lleva `Content-Type` desde el MIME guardado, `Content-Disposition` (`inline` solo para imágenes de la lista; `attachment` para el resto) con el nombre original codificado según RFC 6266 (`filename*`, función propia de `core` con pruebas) y `X-Accel-Redirect` hacia la ubicación `internal`.
- **Anulación lógica**: las entidades históricas se anulan con un servicio `void_<entidad>(state, ctx, id, motivo)`; nunca un `DELETE`.
- **Motor de alertas**: cada módulo que genera alertas implementa `fleet_alerts::AlertRule` en `rules.rs` y `fleet-server` la registra; el motor no conoce los dominios (`docs/ARCHITECTURE.md` §Estrategia de alertas).
- **Sin panel de administración técnico**: no hay equivalente al admin de Django y no se añade. La administración funcional es parte del producto (pantallas del Administrador del sistema, con servicios y auditoría). El soporte técnico usa subcomandos del binario `fleet` (`serve`, `worker`, `migrate`, `healthcheck`, `check-config` y `bootstrap-admin`, que crea el primer Administrador del sistema leyendo la contraseña de la entrada estándar, nunca de argumentos ni variables, y lo audita como `system:bootstrap-admin`) y `psql` en el contenedor `db` para el DBA. Ningún subcomando salta servicios, auditoría ni anulación lógica. Los subcomandos se leen con `std::env::args` y un `match`, sin crate de línea de comandos.
- **API**: solo JSON; paginación obligatoria con tamaño máximo (`core::pagination`); filtros con parámetros tipados (`Query<Filtro>`) y `QueryBuilder` con `push_bind`. Las rutas, cuerpos y errores los fija el contrato `docs/api/openapi.yaml` (api-architect): los DTO se escriben a mano para cumplirlo y las pruebas de contrato lo verifican. No se genera código ni esquema desde el contrato ni el contrato desde el código.

## 4. Frameworks de testing
- Unitarias: arnés de `cargo test` ejecutado con `cargo nextest`, `#[tokio::test]` para lo asíncrono. El dominio se prueba en `#[cfg(test)] mod tests` del mismo archivo; servicios, selectores, `db` y API del crate, en `crates/<módulo>/tests/` contra PostgreSQL real con `fleet-test-support` → comando `test_unit`.
- Integración: crate `fleet-tests` (`tests/`), con el router completo en proceso (`tower::ServiceExt::oneshot`) y validación de las respuestas contra `docs/api/openapi.yaml` → comando `test_integration`.
- Ubicación y nomenclatura: `crates/<módulo>/tests/<capa>_<tema>.rs` (p. ej. `service_odometer.rs`, `api_vehicles.rs`); constructores de datos en `fleet_test_support::fixtures`.
- Mínimo por caso de uso: camino feliz, cada regla de negocio rechazada, permiso denegado por rol, auditoría escrita (si es operación crítica) y ausencia de borrado físico (si es entidad histórica).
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
| Variables de entorno | `FLEET_` + `SCREAMING_SNAKE_CASE` | `FLEET_PUBLIC_ORIGIN`, `FLEET_SESSION_IDLE_SECONDS` |
| Tablas / columnas (BD) | ver `database.md` | `vehicles_vehicle.current_odometer_km` |

Identificadores, código y mensajes de log en inglés; textos mostrados al usuario en español.

## 6. Herramientas de análisis estático
- Linter / formateador → comando `lint` (en el contenedor `backend-dev`, con `SQLX_OFFLINE=true`, sin base):
  - `cargo fmt --all --check` (`rustfmt.toml`);
  - `cargo clippy --workspace --all-targets --locked -- -D warnings` con los lints de §1 (incluye las pruebas y el crate `fleet-tests`);
  - `cargo deny check bans licenses sources` (`deny.toml`: lista de licencias permitidas, solo el registro crates.io, sin crates prohibidos).
- Seguridad / dependencias → comando `security_scan`: `cargo deny check advisories` (base RustSec; necesita salida a internet desde el equipo de desarrollo) y `fleet check-config` con las reglas de producción. `unsafe_code = "forbid"` en todo el workspace.
- En `build`: imagen de producción compilada en modo sin conexión de sqlx y `scripts/check-sqlx-offline.sh`, que crea una base `test_build_*`, aplica las migraciones como `fleet_owner` y ejecuta `cargo sqlx prepare --workspace --check -- --all-targets`. Falla si una consulta no encaja con el esquema o si `.sqlx/` no está al día (es el equivalente del antiguo `makemigrations --check`).
- Grafo de módulos, pureza del dominio y registro de rutas: prueba de arquitectura (§3), dentro de `test_unit`.
