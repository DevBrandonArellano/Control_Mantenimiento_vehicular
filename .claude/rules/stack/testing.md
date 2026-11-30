---
# Regla de stack de testing. tests/ es de qa-automation (factory.config.json → paths.tests);
# tests/integration/ también de integration-engineer. La regla se carga además con las
# pruebas unitarias que viven junto al código de backend y frontend, con el crate de apoyo
# y con los constructores de datos de cada módulo (fixtures.rs).
paths:
  - "tests/**"
  - "src/backend/crates/*/tests/**"
  - "src/backend/crates/test-support/**"
  - "src/backend/crates/*/src/fixtures.rs"
  - "src/frontend/src/**/*.test.ts"
  - "src/frontend/src/**/*.test.tsx"
  - ".worktrees/*/tests/**"
  - ".worktrees/*/src/backend/crates/*/tests/**"
  - ".worktrees/*/src/backend/crates/test-support/**"
  - ".worktrees/*/src/backend/crates/*/src/fixtures.rs"
  - ".worktrees/*/src/frontend/src/**/*.test.ts"
  - ".worktrees/*/src/frontend/src/**/*.test.tsx"
---

# Reglas de stack — Testing (cargo test + cargo-nextest · tokio · fleet-test-support · jsonschema · Vitest 5 · Testing Library · MSW)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-002 en el backend y las pruebas de integración; ADR-001 en el frontend. Dueño: software-architect. Cambios: solo con tu aprobación.
> Las versiones exactas de las herramientas de prueba (dependencias de desarrollo) las fijan `src/backend/Cargo.lock` y `package-lock.json`.

## 1. Estándares de programación
- Las pruebas verifican comportamiento observable y criterios de aceptación de la tarea (escenarios Dado/Cuando/Entonces de test-analyst), no detalles internos.
- **Deterministas**: la hora la fija el puerto de reloj (`FixedClock` de `fleet-test-support`) en el backend y `vi.setSystemTime` en el frontend; los temporizadores del `worker` se prueban con el tiempo de tokio pausado (`#[tokio::test(start_paused = true)]`); nada de `sleep`; sin red externa (correo y WhatsApp con dobles; la API en el frontend con MSW); los datos los crea cada prueba con constructores, nunca compartidos ni de producción.
- **Fechas límite**: toda regla con vencimientos o umbrales (licencias, documentos de empresa y de unidad, garantías, mantenimientos, llantas, puntos de licencia, semana de inspección) se prueba en el límite exacto, un día o kilómetro antes y uno después, en `America/Guayaquil`.
- **Reloj congelado**: el código obtiene la hora del puerto `Clock` de `core` (nunca `OffsetDateTime::now_utc()` fuera de `SystemClock`, `backend.md` §1) y las pruebas lo fijan. Las reglas por fecha se prueban además alrededor de la medianoche local (p. ej. 23:59 y 00:00 en `America/Guayaquil`, que en UTC ya son el día siguiente) y con registros de fecha atrasada (enganches, lecturas).
- **Base de datos real**: toda prueba que toca la base (servicios, selectores, `db`, API, esquema) crea su propia base con `fleet_test_support::TestDb::new().await`:
  - la crea el rol de pruebas `fleet_test` a partir de `template1`, sobre el servicio `db` del proyecto Compose (`infra.md` §1), en `test_unit` y en `test_integration`, con el nombre `test_<segundos>_<id>`: `<segundos>` son los 10 dígitos de los segundos desde la época en el momento de crearla y `<id>`, los 12 primeros caracteres hexadecimales de un UUID v4 (p. ej. `test_1796049031_3f9a0c1b7e42`);
  - aplica todas las migraciones con `SET ROLE fleet_owner` en cada conexión (`after_connect`), para que los objetos tengan el mismo propietario y privilegios que en producción (`database.md` §1, Roles, Pruebas);
  - entrega **dos pools separados**, cada uno con su propio `after_connect`, y nunca cambia el rol de una conexión ya creada:
    - `db.app_pool()`, con `SET ROLE fleet_app` (los privilegios del rol de ejecución): es el único que entra en el `AppState` de prueba y el único que usa el código bajo prueba (servicios, selectores, `db`, API, trabajos);
    - `db.owner_pool()`, con `SET ROLE fleet_owner`: **nunca** entra en el `AppState` ni se pasa al código bajo prueba. Lo usan solo las pruebas del esquema y los constructores de datos para el SQL directo (§3, Constructores). Prohibido ejecutar `SET ROLE` sobre una conexión de `app_pool()`: la conexión volvería al pool con el rol propietario (`after_connect` solo corre en conexiones nuevas) y las pruebas de privilegios (`42501`) darían un falso PASS;
  - se borra al terminar, también si la prueba falla. Como `Drop` es síncrono y dentro del runtime de la prueba está prohibido `block_on` (`backend.md` §1), el `Drop` del guardián lanza un **hilo del sistema propio** (`std::thread::spawn`) que crea un runtime `current_thread` de tokio, abre una conexión nueva como `fleet_test` a la base `postgres`, ejecuta `DROP DATABASE IF EXISTS "<nombre>" WITH (FORCE)` y termina; `Drop` espera al hilo con `join`. Un error al borrar se escribe con `eprintln!` en la salida de errores de la prueba, sin pánico: un `Drop` no puede devolver el error y en las pruebas no hay suscriptor de `tracing` que lo muestre. Esa función lleva un `#[allow(clippy::print_stderr)]` propio con ese motivo en el comentario (`backend.md` §1, Lints); es el único `print_stderr` permitido. Es la única excepción a la prohibición de `block_on`, confinada a `fleet-test-support` y comentada en el código;
  - **SQL de borrado** (aquí y en el barrido): `DROP DATABASE` no admite parámetros, así que el nombre se vuelve a comprobar en Rust contra el formato exacto (`^test_[0-9]{10}_[0-9a-f]{12}$`) y se entrecomilla como identificador con una función propia de `fleet-test-support` (comillas dobles alrededor y cada `"` interior duplicada) antes de formar el texto con `format!`. `AssertSqlSafe` se permite solo aquí (`backend.md` §1, Acceso a datos), porque el nombre lo genera `TestDb` o sale de `pg_database` y ya se validó; nunca un nombre que venga de otra fuente.
  - **barrido de restos**: no lo hace `TestDb::new()` (con nextest cada prueba es un proceso, así que se repetiría en cada prueba y en paralelo). Es un **paso único antes de nextest**: `scripts/run-nextest.sh` (`src/backend/scripts/`, de backend-developer) ejecuta primero `cargo run --locked --quiet -p fleet-test-support --bin sweep-test-databases` y después `exec cargo nextest run --locked "$@"`; lo usan `test_unit` y el servicio `integration-tests` (§2, §4). El binario se conecta como `fleet_test` a la base `postgres` y, con una sola consulta, lista las bases cuyo nombre encaja **exactamente** con el formato anterior (`datname ~ '^test_[0-9]{10}_[0-9a-f]{12}$'`) y cuya marca es de hace más de seis horas según el reloj de la base (`to_timestamp(substr(datname, 6, 10)::bigint) < now() - interval '6 hours'`); son restos de procesos abortados. Borra cada una con el SQL de borrado anterior; las recientes no se tocan, porque pueden ser de pruebas en curso. Cualquier otro nombre se ignora siempre, aunque empiece por `test_`: la `test_build_*` de `scripts/check-sqlx-offline.sh` (`backend.md` §6, la borra el propio script), la `test_ci` de I-13 (TASK-008) o una creada a mano.
    - **Si el barrido falla** (base no disponible, falta de permiso), el binario termina con código distinto de 0 y su error (`main` devuelve `Result`), y `run-nextest.sh` (con `set -euo pipefail` y el barrido dentro de un `if ! ...; then`) **no detiene las pruebas**: escribe en la salida de errores un aviso de una línea (`AVISO: barrido de bases de prueba fallido; ver el error anterior`) y sigue con nextest. El aviso queda en el log que guarda `evidence.sh`. Es un script de bash, así que no afecta a la regla de `print_stderr` del código Rust. Un error del barrido no hace fallar ninguna prueba; si la base de verdad no está disponible, fallarán las pruebas por sí mismas.
  Nunca SQLite ni una base simulada: las exclusiones GiST, las FK compuestas, los disparadores, los privilegios por columna y `FOR UPDATE` no existen o no se comportan igual.
- **Seguridad en cada endpoint**: sin sesión → 401; rol sin permiso → 403; recurso de otro usuario → 403 o 404 según el contrato (IDOR); en métodos que escriben, sin `X-CSRF-Token`, con un token de otra sesión o con un `Origin` distinto → 403. Además, una vez, las pruebas obligatorias de la sesión y el CSRF propios (§3).
- **Trazabilidad**: las operaciones críticas comprueban el registro de auditoría (valores anteriores y nuevos, actor, IP); las entidades históricas comprueban que no se borran físicamente.
- **Alertas**: cada regla de alerta prueba la generación, la no duplicación (evaluar dos veces, y por evento más periódica, produce una sola alerta abierta) y el ciclo de vida acordado.
- **Trabajos**: no hay modo "eager". `fleet-test-support` depende solo de `fleet-core` (`docs/ARCHITECTURE.md` §Módulos, crates técnicos), así que no conoce el despacho de `fleet-server` ni los servicios de ningún módulo:
  - en las pruebas de un crate de módulo, `fleet_test_support::pending_jobs(conn)` devuelve los trabajos encolados (tipo y carga útil) para comprobar que el caso de uso encoló lo esperado **dentro de su transacción** (un caso de uso que falla no deja trabajos), y la prueba llama de forma directa al manejador del módulo (`fleet_<módulo>::jobs::handle_<kind>`) para comprobar su efecto;
  - la cadena completa (encolar → despachar → efecto en otros módulos) se prueba en `fleet-tests` con `support::run_pending_jobs(&state)`, que usa `core::jobs::run_next` con el despachador real `fleet_server::jobs::Dispatcher`, el mismo que el `worker`.
- El backend en pruebas usa `AppConfig::for_tests()`, que no se puede construir desde el entorno: almacenamiento de archivos en un directorio temporal propio de la prueba y parámetros de Argon2 bajos.
- Una corrección de error lleva la prueba que lo reproduce, que falla antes del arreglo.

## 2. Estructura de directorios
```
tests/                              # qa-automation (paths.tests); paquete fleet-tests del workspace
  Cargo.toml                        # package.workspace = "../src/backend", autotests = false,
                                    # [lib] path = "support/lib.rs" y un [[test]] por suite
  support/                          # biblioteca común: aplicación en proceso, clientes por rol,
    lib.rs  client.rs  contract.rs  #   validador de contrato
  integration/                      # suite `integration` (integration-engineer): API contra PostgreSQL
    main.rs                         #   real y validación contra el contrato
    <module>/<feature>_api.rs
    smoke/                          # suite `smoke` (Fase 2): pila Compose real por HTTP
      main.rs
  business_rules/                   # suite `business_rules`: reglas de negocio de extremo a extremo vía API
    main.rs
    <module>/<rule>.rs
  e2e/                              # Playwright (Fase 8, con su ADR)
  database/                         # suites de shell de src/database/ (TASK-008), sin PostgreSQL ni Docker:
    run.sh  lib.sh                  #   `bash tests/database/run.sh`; qa-automation
    initdb/  scripts/  static/      #   test_*.sh por tema
  integration/database/             # integración de initdb contra postgres:18 real en contenedores
    run-initdb-roles.sh             #   desechables (I-01 a I-24 de TASK-008); integration-engineer.
    lib/  sql/  compose-shim/       #   No es un módulo de Rust: integration/main.rs no lo declara
src/backend/crates/<módulo>/src/**  # unitarias de dominio en #[cfg(test)] mod tests (backend-developer)
src/backend/crates/<módulo>/src/fixtures.rs  # constructores de datos de las entidades del módulo, solo con
                                    #   la función `test-fixtures` (§3, Constructores; backend-developer)
src/backend/crates/<módulo>/tests/  # unitarias con base de servicios, selectores, db y API (backend-developer)
src/backend/crates/schema-tests/    # pruebas del esquema (database-engineer, database.md §4)
src/backend/crates/test-support/    # solo lo genérico: TestDb, AppState de prueba, reloj fijo, pending_jobs,
                                    #   ayudas de SQL en bruto y el binario sweep-test-databases
                                    #   (src/bin/sweep_test_databases.rs, §1); backend-developer; sin constructores de entidad
src/frontend/src/**/<Nombre>.test.tsx  # unitarias de frontend (frontend-developer)
```
- Coincide con `factory.config.json → paths.tests` (`tests/*`); `tests/integration/` es además de integration-engineer.
- Una suite es un solo binario de pruebas (`main.rs` con `mod` por módulo): compila más rápido que un binario por archivo. `integration/main.rs` no incluye `smoke/`, que es su propia suite.
- **Suites de shell de la base** (`tests/database/` y `tests/integration/database/`): prueban los scripts de `src/database/` (initdb y `verify-roles.*`), que son SQL y bash, no Rust. Conviven con el crate porque `fleet-tests` tiene `autotests = false` y declara sus suites una a una: Cargo no las ve. Los nombres `database` quedan reservados: ningún módulo de Rust de `integration/` se llama así. Entran en la evidencia así (`factory.config.json → commands`):
  - `tests/database/run.sh` en `test_unit`, ejecutado en el anfitrión con bash 4.4+ (Git Bash en Windows), antes que `cargo nextest`: es rápido y no necesita base ni Docker;
  - `tests/integration/database/run-initdb-roles.sh` en `test_integration`, en el anfitrión (necesita Docker, que la fábrica ya exige), antes del servicio `integration-tests`. **Imagen de PostgreSQL**: la misma del servicio `db`, con `compose.yaml` como fuente única. El script la resuelve él mismo, sin depender de `.env` (que no se carga en el shell del anfitrión) ni del comando: si `FLEET_IT_POSTGRES_IMAGE` no está definida y existe `compose.yaml`, toma la imagen de `db` con `docker compose -f compose.yaml config --images db` y falla si no la obtiene; sin `compose.yaml` (antes de TASK-009) usa `postgres:18`. `FLEET_IT_POSTGRES_IMAGE` queda solo para forzar otra imagen a mano. Hoy `lib/harness.sh` (TASK-008) solo lee la variable con `postgres:18` por defecto: el cambio lo hace integration-engineer en TASK-009, junto con el `compose.yaml` que fija el digest.
  - Un caso `XFAIL` ligado a un `ISSUE-NNN` no hace fallar el comando; un fallo o un archivo sin resumen sí.
  - Pruebas nuevas del esquema de las migraciones (tablas, restricciones, disparadores, privilegios) van en Rust en `schema-tests`, no en estas suites; las suites de shell cubren solo lo que vive en `src/database/`.
- `fleet-tests` es miembro del workspace de `src/backend/` (`backend.md` §2): comparte `Cargo.lock`, lints y versiones. Sus dependencias de desarrollo se declaran en `tests/Cargo.toml` con `workspace = true`; una dependencia nueva se añade como fija `backend.md` §1 (Quién añade una dependencia). `jsonschema` va con `default-features = false` (sin resolución de referencias por HTTP ni por archivo: las pruebas no salen a la red y el contrato es un solo documento).
- El servicio `integration-tests` (perfil `test`, `infra.md` §1) usa la imagen de desarrollo del backend, monta `src/backend/`, `tests/` y `docs/api/openapi.yaml` (solo lectura), depende de `db` y, para la suite `smoke`, de `proxy` y `backend` sanos, y por defecto ejecuta `bash scripts/run-nextest.sh -p fleet-tests` (barrido de restos y después `cargo nextest run --locked -p fleet-tests`, §1).
- El comando `lint` analiza `tests/` junto con el resto del workspace en el servicio `backend-dev` (§6).

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones obligatorios. En este stack:
- **Pirámide**: muchas pruebas de `domain` sin base; pruebas de `service` con base; pocas de API por endpoint; las de extremo a extremo solo para flujos críticos (inspección, entrega y devolución).
- **Constructores** en lugar de datos fijos en archivos: uno por entidad, con valores mínimos válidos y métodos para cambiar lo que la prueba necesita. **Viven en el crate del módulo dueño de la entidad**, no en `fleet-test-support` (que depende solo de `fleet-core` y no puede llamar a ningún servicio):
  - módulo `fixtures` del crate (`crates/<módulo>/src/fixtures.rs`), declarado en `lib.rs` con `#[cfg(feature = "test-fixtures")] pub mod fixtures;`, sin dependencias opcionales. La función se declara en su `Cargo.toml` así:
    - `[features] test-fixtures = []` si sus constructores no usan los de otro módulo;
    - `[features] test-fixtures = ["fleet-vehicles/test-fixtures"]` (una entrada `"<dep>/test-fixtures"` por cada dependencia directa `fleet-*` de `[dependencies]` cuyos constructores usa) si los usa. Así, activar la función de un módulo activa en cadena la de los inferiores que necesita, y nadie tiene que listarlos en sus `[dev-dependencies]`. Es la única forma permitida en `[features]` (`backend.md` §3, prueba de arquitectura);
  - **firma única de todo constructor**: `create(self, state: &AppState, ctx: &RequestContext, owner: &PgPool) -> Result<<Entidad>, AppError>` (tres parámetros además del receptor, dentro del límite de `coding-standards.md` §1). `owner` es `db.owner_pool()` de `TestDb` (§1), que la prueba pasa de forma explícita; nunca sale del `AppState`. El constructor que no hace SQL directo recibe igualmente `owner` (y lo pasa a los constructores inferiores que llame, o lo nombra `_owner` si no llama a ninguno): con una sola firma, un constructor superior no necesita saber qué hace el inferior. Uso: `fleet_vehicles::fixtures::vehicle().plate("PBA-1234").create(&state, &ctx, &owner).await?`;
  - crean a través del servicio del propio módulo, con el `state` (pool de `fleet_app`); solo lo que el servicio no puede crear (p. ej. una fila con fecha pasada o un estado intermedio) lo insertan con SQL directo **sobre `owner`**, nunca con `SET ROLE` sobre una conexión de `state`, y siempre en tablas del propio módulo (su `db` es privado, `backend.md` §3). Un constructor que necesita una entidad de un módulo inferior usa el constructor de ese módulo, al que pasa los mismos `state`, `ctx` y `owner`;
  - devuelven `Result` y propagan con `?`: no llevan el `#![allow(...)]` de pruebas, porque se compilan dentro de un crate de producción; la prueba decide con `unwrap` o `expect`. El `AppState` (con `db.app_pool()`) y el `RequestContext` de la prueba los da `fleet-test-support` (`FixedClock`, `AppConfig::for_tests()`);
  - **quién activa `test-fixtures`** (sin aristas nuevas en el grafo; la lista exacta de sitios permitidos la hace cumplir la prueba de arquitectura, `backend.md` §3):
    - el propio módulo, para sus pruebas de `crates/<módulo>/tests/`: `fleet-vehicles = { workspace = true, features = ["test-fixtures"] }` en sus propias `[dev-dependencies]` (Cargo lo une con el mismo paquete, sin compilarlo dos veces);
    - los módulos que ya dependen de él según `docs/ARCHITECTURE.md` §Reglas de dependencia, en sus `[dev-dependencies]`, o en cadena desde su propia `[features] test-fixtures`;
    - `fleet-server` en sus `[dev-dependencies]`, si sus pruebas lo necesitan;
    - `fleet-tests` (`tests/Cargo.toml`), en cualquier sección: solo se compila para pruebas.
    Nunca desde `[dependencies]`, `[target.*]` ni `[workspace.dependencies]` de un crate de producción. Con `resolver = "3"` (`backend.md` §1), las funciones de `[dev-dependencies]` no llegan a `cargo build --release --locked -p fleet-server`, y `build` lo comprueba sobre el grafo resuelto con `scripts/check-release-features.sh` (`backend.md` §6).
- **Pruebas de contrato**: `support::contract` carga `docs/api/openapi.yaml` con `serde-saphyr`, localiza la operación (método y ruta) y valida el código de estado y el cuerpo de cada respuesta con `jsonschema` (JSON Schema 2020-12, el dialecto de OpenAPI 3.1, con las `$ref` resueltas dentro del documento). Un campo, un código de estado o una ruta fuera del contrato hace fallar la prueba.
- **Meta-prueba de permisos**: compara la tabla de rutas que guarda `core::http::Routes` con las operaciones del contrato: toda operación del contrato tiene una ruta registrada, toda ruta tiene un acceso declarado, las rutas `Public` son exactamente las de la lista permitida (inicio de sesión, salud y las que fije el contrato) y una petición sin sesión a cada ruta no pública responde 401.
- **Pruebas obligatorias de la excepción 1 de ADR-002** (sesión, CSRF e inicio de sesión escritos en el proyecto, `backend.md` §3). Son el control que compensa no usar una librería de sesiones: la tarea que implemente `users::session` (R3, con revisión de security-engineer) no se verifica sin **todas**, y ninguna se borra ni se marca como omitida después. Van en `crates/users/tests/` (servicio y capa HTTP con el router en proceso) y, las de extremo a extremo, en la suite `integration`. Nombres con el prefijo `session_`, `csrf_`, `login_` o `limits_` para poder filtrarlas.
  - **Fijación**: el inicio de sesión emite un token nuevo e invalida el que traía la cookie (la petición con la cookie anterior da 401).
  - **Cierre de sesión**: borra la fila y la respuesta lleva `Set-Cookie` del mismo nombre con `Max-Age=0`; la cookie anterior da 401 después.
  - **Revocación**: cambiar la contraseña, cambiar el rol o desactivar a un usuario borra todas sus sesiones (dos sesiones abiertas antes, las dos dan 401 después); un usuario inactivo con una fila de sesión vigente da 401.
  - **Caducidades** con `FixedClock`: un segundo antes del límite de inactividad la sesión vale y lo renueva; en el límite deja de valer; la absoluta caduca aunque haya actividad.
  - **Atributos de la cookie**: en producción, exactamente `__Host-fleet_session`, `HttpOnly`, `Secure`, `SameSite=Strict`, `Path=/` y sin `Domain`; en desarrollo con `http://`, `fleet_session` sin `Secure`.
  - **Token nunca en claro**: tras iniciar sesión, la base no contiene el valor de la cookie en ninguna columna de `users_session`, sí su SHA-256; una cookie con formato no válido da 401 sin consultar la base.
  - **CSRF**, también en `POST` de inicio de sesión: `X-CSRF-Token` de otra sesión, `Origin: null`, `Origin` distinto, `Sec-Fetch-Site: same-site` o `cross-site` sin `Origin`, y la ausencia de `Origin` y de `Sec-Fetch-Site` dan 403; `Sec-Fetch-Site: same-origin` sin `Origin` y el `Origin` exacto pasan. La respuesta que entrega el token lleva `Cache-Control: no-store`.
  - **Límite de intentos**: funciona por IP y por nombre de usuario normalizado (también para un usuario que no existe, con la misma respuesta que para uno que existe); la espera crece y termina (nunca bloqueo permanente); un acierto pone a cero el contador del usuario; con la base caída el inicio de sesión responde 503 (falla cerrado). **Sin permiso de Argon2 no se gasta intento**: con el permiso ocupado, el 503 deja los contadores de la IP y del usuario como estaban antes de la petición, y tantos reintentos con 503 como el umbral del límite no llevan al 429 ni al bloqueo. **Carrera**: N inicios de sesión en paralelo con el contador a un intento del límite (`tokio::sync::Barrier`, §3 Concurrencia) dejan pasar como mucho uno a la verificación; el resto recibe 429 sin calcular Argon2.
  - **Usuario inexistente**: se verifica contra el hash fijo (la prueba comprueba que se llamó a la verificación, no mide tiempos) y la respuesta es idéntica en estado, código y cuerpo a la de una contraseña incorrecta.
  - **Contraseñas**: 11 caracteres y 129 caracteres se rechazan en el borde sin calcular el hash; un hash guardado con parámetros menores que los actuales se sustituye al iniciar sesión (`needs_rehash`); cambiar la propia contraseña sin la actual o con una actual incorrecta se rechaza.
  - **Límites de concurrencia**: con `FLEET_ARGON2_MAX_CONCURRENT = 1` y el permiso ocupado, un inicio de sesión responde 503 con `Retry-After` al vencer la espera; lo mismo con `image_decode_permits` en la subida de una foto. `core::config::validate` rechaza un presupuesto de memoria que no cabe, contando las imágenes con `IMAGE_WORK_MEMORY_FACTOR` (`backend.md` §1; un caso que solo cabe sin el factor se rechaza); rechaza un caso que solo cabría redondeando `FLEET_ARGON2_MEMORY_KIB` a MiB hacia abajo (el cálculo es en KiB); acepta uno que cabe exactamente en el límite; rechaza, sin pánico, una configuración que desborda el cálculo (`FLEET_IMAGE_MAX_ALLOC_MIB = u64::MAX`); y rechaza un número de permisos de 0 o mayor que `MAX_HEAVY_WORK_PERMITS`.
  - **Cabeceras de `/api/`**: toda respuesta, también las de error, lleva `Cache-Control: no-store`.
  - **`fleet bootstrap-admin`**: crea el primer Administrador del sistema y lo audita; con un Administrador del sistema activo termina con error y no crea nada.
- **Dobles de prueba** para los puertos externos (`FixedClock`, `InMemoryChannel` para los canales de notificación, almacenamiento en un directorio temporal); escritos a mano, sin crates de simulación. Nunca se simula el propio código bajo prueba.
- **Concurrencia real con dos transacciones**: las invariantes entre filas se prueban con dos conexiones y dos transacciones abiertas a la vez, no con llamadas en serie. Mecánica común: `#[tokio::test(flavor = "multi_thread", worker_threads = 2)]`, dos tareas con su propia conexión del pool de `fleet_app`, sincronizadas con `tokio::sync::Barrier` para que ambas lleguen al punto crítico antes de confirmar. Sin `sleep`. El nombre de la prueba empieza por `concurrency_` (filtro de nextest `test(/concurrency_/)`). Según lo que exija el criterio de aceptación, la prueba comprueba uno de dos resultados:
  - **Exclusión** (solo una operación puede aplicarse): exactamente una confirma y la otra recibe el error tipado esperado (traducido de la restricción por nombre), también cuando primero espera al bloqueo y luego falla. Casos: una asignación activa por unidad y conductor sin asignaciones incompatibles, un enganche por remolcado sin solapes, placa duplicada (AC-VEH-02), doble finalización de una inspección (AC-INS-04), montajes de llantas en la misma posición, deduplicación de alertas (una sola abierta por clave), dos `worker` que no ejecutan el mismo trabajo.
  - **Serialización** (ambas operaciones deben aplicarse): las dos confirman, ninguna se pierde y el estado final es igual al de **algún orden secuencial** de las dos (se comprueba contra los resultados posibles calculados en serie). Casos: dos cambios de puntos de licencia simultáneos (AC-DRV-10), desenganche simultáneo a una lectura de kilometraje (AC-ENG-09, tercer caso), lecturas de kilometraje simultáneas cuando ambas son válidas.
  - Son obligatorias desde la Fase 3 (kilometraje, enganche y placa única), en la Fase 4 (deduplicación de alertas y cola de trabajos), en la Fase 5 (puntos de licencia y finalización de inspecciones) y en la Fase 6 (asignaciones), y en la fase de cada invariante nueva de la lista; van en las pruebas de `service` del crate o en `test_integration`.
- **Objetos del esquema con lista cerrada** (FK compuestas, disparadores, función `SECURITY DEFINER`): prueba de presencia por nombre en `pg_constraint`, `pg_trigger` y `pg_proc` y prueba de comportamiento de cada uno (`database.md` §1 y §4).

## 4. Frameworks de testing
- Unitarias → comando `test_unit`:
  - base de datos (scripts de `src/database/`): `bash tests/database/run.sh` en el anfitrión (§2);
  - backend: arnés de `cargo test` ejecutado con `bash scripts/run-nextest.sh --workspace --exclude fleet-tests` (barrido de restos, §1, y después `cargo nextest run`: un proceso por prueba, salida legible), `#[tokio::test]`, `fleet-test-support` sobre el servicio `db` de Compose; cobertura con `cargo llvm-cov`;
  - frontend: Vitest + Testing Library + `jsdom` + MSW (ADR-001).
- Integración → comando `test_integration`: `bash tests/integration/database/run-initdb-roles.sh` (initdb contra `postgres:18` real, §2) y `fleet-tests` con el router completo en proceso (`tower::ServiceExt::oneshot` y `http-body-util` para leer cuerpos), `jsonschema` + `serde-saphyr` para el contrato y `reqwest` (con rustls) para la suite `smoke` contra `proxy`. Las pruebas de concurrencia usan solo tokio, sin dependencias nuevas.
- Extremo a extremo: Playwright en la Fase 8 (requiere ADR y cambio de comandos con aprobación).
- Ubicación y nomenclatura de archivos: `<capa>_<tema>.rs` en `crates/<módulo>/tests/`, `<feature>_api.rs` y `<rule>.rs` en `tests/`, y `<Nombre>.test.ts(x)` (Vitest).

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos | `<capa>_<tema>.rs` / `<feature>_api.rs` / `<Nombre>.test.tsx` | `service_odometer.rs`, `vehicles_api.rs`, `InspectionForm.test.tsx` |
| Clases / tipos | dobles `Fixed<Puerto>` o `InMemory<Puerto>`; constructores `<Entidad>Builder` creados por `fleet_<módulo>::fixtures::<entidad>()` (función `test-fixtures`) | `FixedClock`, `InMemoryChannel`, `fleet_vehicles::fixtures::vehicle()` |
| Funciones / variables | `<resultado>_when_<condición>` en `snake_case` (Rust); `it("<hace algo> cuando <condición>")` (Vitest); prefijo `concurrency_` en las de concurrencia | `rejects_reading_when_lower_than_last_confirmed`, `concurrency_only_one_active_assignment` |
| Agrupación | `mod` por comportamiento dentro del archivo, solo si ayuda a leer | `mod odometer_correction` |
| Tablas / columnas (BD) | no aplica | — |

## 6. Herramientas de análisis estático
- Linter / formateador: el código de prueba pasa por los mismos linters que el de producción → comando `lint`. Backend y `tests/`: `cargo fmt --all --check` y `cargo clippy --workspace --all-targets --locked -- -D warnings` en el servicio `backend-dev` (incluye `crates/*/tests/`, `fleet-test-support`, `schema-tests` y `fleet-tests`; en código de prueba se permiten `unwrap`, `expect`, `panic` e índices con el `#![allow(...)]` de raíz de crate que fija `backend.md` §1). Frontend: ESLint y Prettier. Las suites de shell de `tests/database/` y `tests/integration/database/` no tienen linter en `lint` todavía; ShellCheck es la propuesta de `infra.md` §6.
- Seguridad / dependencias: las herramientas de prueba son dependencias de desarrollo y entran en `cargo deny --locked check` y `npm audit` → comando `security_scan`.
- Cobertura: `cargo llvm-cov` (objetivo 80 % de líneas en `domain` y `service` desde la Fase 3, medido por archivo) y `vitest --coverage` con el proveedor `@vitest/coverage-v8` (ADR-001) como informe (sin umbral hasta acordarlo).
