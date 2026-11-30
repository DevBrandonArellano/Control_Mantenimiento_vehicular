---
# Regla de stack de infraestructura. Debe coincidir con factory.config.json → paths.infra.
paths:
  - "infra/**"
  - "compose.yaml"
  - "compose.*.yaml"
  - ".github/**"
  - ".env.example"
  - ".gitattributes"
  - ".gitignore"
  - ".dockerignore"
  - ".worktrees/*/infra/**"
  - ".worktrees/*/compose.yaml"
  - ".worktrees/*/compose.*.yaml"
  - ".worktrees/*/.github/**"
  - ".worktrees/*/.env.example"
  - ".worktrees/*/.gitattributes"
  - ".worktrees/*/.gitignore"
  - ".worktrees/*/.dockerignore"
---

# Reglas de stack — Infraestructura (Docker Compose v2 · nginx 1.30 · PostgreSQL 18 · backend Rust 1.100)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-001 (Compose, nginx, PostgreSQL) y ADR-002 (imagen y servicios del backend en Rust; cola de trabajos en PostgreSQL, sin broker). Dueño: software-architect. Cambios: solo con tu aprobación. Toda tarea que toque infraestructura, CI/CD o secretos es R3.

## 1. Estándares de programación
- Despliegue local en la infraestructura de la empresa con Docker Engine y Docker Compose v2 (archivo `compose.yaml`; sin la clave obsoleta `version:`). Desarrollo en Windows 11 con Docker Desktop y Git Bash.
- **Contenedores de la pila** (`docs/ARCHITECTURE.md` §Diagrama de arquitectura): `proxy` (nginx: sirve la SPA construida y hace de proxy inverso hacia la API), `backend` (`fleet serve`: API axum), `worker` (`fleet worker`: trabajos en segundo plano y tareas periódicas), `db` (PostgreSQL). Frontend, backend y base de datos en contenedores independientes (especificación §2). No hay broker: la cola de trabajos vive en PostgreSQL (ADR-002).
- **Archivos Compose**: `compose.yaml` es la configuración base, válida para producción (`docker compose -f compose.yaml up -d`). `compose.override.yaml` es solo de desarrollo y Compose lo carga solo en local: servidor de Vite (`frontend`), configuración de desarrollo, el rol de pruebas y los servicios auxiliares con perfil (`backend-dev` e `integration-tests` con perfil `test`, `secret-scan` con perfil `tools`).
- **Imágenes**: Dockerfiles multi-etapa en `infra/docker/` (`backend.Dockerfile`, `frontend.Dockerfile`), con su `<nombre>.Dockerfile.dockerignore` al lado. Imágenes base oficiales: `rust:1.100-slim-trixie` (etapas de construcción y de desarrollo del backend), `gcr.io/distroless/cc-debian13:nonroot` (ejecución del backend), `node:26-alpine` (solo construcción del frontend), `nginx:1.30-alpine`, `postgres:18` y la de gitleaks del §6. **Fijadas por versión de parche y digest** (`imagen:X.Y.Z-variante@sha256:<digest>`) en `compose.yaml` y en los Dockerfiles; la etiqueta mayor.menor de la lista solo indica la rama elegida en ADR-001 y ADR-002, y la del toolchain coincide con `src/backend/rust-toolchain.toml`. Las actualizaciones de parche y digest se hacen con una tarea (devops-engineer).
- **Imagen del backend** (`backend.Dockerfile`), con contexto de construcción en la raíz del repositorio:
  - etapa `dev`: toolchain de Rust con `rustfmt` y `clippy`, más `sqlx-cli`, `cargo-nextest`, `cargo-deny` y `cargo-llvm-cov` en las versiones fijadas en ADR-002 (instaladas por versión exacta; `sqlx-cli` 0.9 ya no admite `cargo install --locked`, así que su versión se fija con `--version`) y `bash`. La usan `backend-dev` e `integration-tests`;
  - etapa `builder`: copia `src/backend/` y `tests/` (el workspace los incluye a los dos, `backend.md` §2), compila `cargo build --release --locked -p fleet-server` (siempre con `-p`: sin él Cargo uniría las funciones de `fleet-tests` y el binario incluiría los constructores de prueba, `backend.md` §6) con `SQLX_OFFLINE=true` y cachés de BuildKit para el registro y `target/`;
  - etapa final `runtime`: solo el binario `/usr/local/bin/fleet`, usuario no root (`nonroot`), `ENTRYPOINT ["/usr/local/bin/fleet"]` y `CMD ["serve"]`. Sin shell, compilador ni herramientas. `worker`, `migrate` y los subcomandos de operación usan la misma imagen con otro argumento (`docker compose run --rm --no-deps backend check-config --expect-env production`; la opción es obligatoria, `backend.md` §1).
- **Imagen del frontend**: solo contiene los estáticos construidos y la configuración de nginx. Procesos como usuario no root en todas las imágenes.
- **Secretos y configuración**: variables de entorno desde `.env` (no versionado; bloqueado a los agentes). Se versiona `.env.example` con cada variable documentada y **sin valores secretos**. Nada de secretos en Dockerfiles, `ARG`, etiquetas, imágenes ni logs. `infra/scripts/ensure-env.sh` crea un `.env` de desarrollo con secretos aleatorios si no existe (cada worktree tiene el suyo); nunca sobrescribe uno existente. Ese `.env` es del perfil **`development`** (`backend.md` §1, Configuración): `FLEET_ENV=development`, `FLEET_PUBLIC_ORIGIN=http://localhost:<puerto>` (el origen con el que el navegador abre la aplicación en desarrollo: el puerto publicado de `proxy` o el del servidor de Vite, el que fije TASK-009) y valores válidos para **todas** las demás variables obligatorias (tiempos de sesión, parámetros de Argon2 de OWASP, permisos de los semáforos, `FLEET_MEMORY_LIMIT_MIB`…), con las mismas reglas comunes que producción. Así `fleet check-config --expect-env development` del comando `security_scan` pasa sin relajar ninguna regla de producción: esas las prueba `test_unit`. Cada variable obligatoria nueva del backend se añade a la vez a `.env.example` y a `ensure-env.sh`.
- **Despliegue en el servidor**: el `.env` de producción lo prepara el operador a partir de `.env.example` con `FLEET_ENV=production`; antes de `docker compose up` se ejecuta `docker compose run --rm --no-deps backend check-config --expect-env production`, que falla si algo es inseguro (paso documentado en la guía de operación). `fleet serve` y `fleet worker` repiten la misma validación al arrancar. El backend no necesita clave de firma: los tokens de sesión y CSRF son aleatorios y se guardan en la base.
- **Credenciales de la base por servicio** (`database.md` §1, Roles): `backend` y `worker` reciben solo la del rol de ejecución (`fleet_app`). La del rol propietario solo la recibe el servicio puntual **`migrate`** (misma imagen del backend, perfil `ops`, `restart: "no"`, ejecuta `fleet migrate` y termina), por ejemplo desde un archivo de entorno propio que ningún otro servicio monta; `db` solo recibe su verificador SCRAM (TASK-008). El rol de pruebas `fleet_test` (con `CREATEDB`) solo existe en `compose.override.yaml` y solo lo reciben `backend-dev` e `integration-tests`.
- **Variables explícitas por contenedor**: ningún servicio monta el `.env` completo (`env_file: .env` prohibido). Cada servicio declara en `environment:` (con interpolación `${VAR}`) o en un archivo de entorno propio solo las variables que usa. La credencial del superusuario de la base (`POSTGRES_PASSWORD`, que solo usa `db` al crearla) existe únicamente en `db`; las del canal de correo (P22), solo en `worker`. Se verifica con `docker compose config`.
- **Red**: solo `proxy` publica puerto (80/443) en producción. `db` no publica puertos y está en la red `internal`, que en `compose.yaml` se declara `internal: true` (sin salida a internet). `proxy` está en las dos redes; `backend`, `worker`, `migrate` y `db`, solo en `internal`. Si el usuario aprueba el correo (P22), solo `worker` se une además a una red con salida hacia el SMTP. `compose.override.yaml` redefine `internal` sin `internal: true` en desarrollo, porque `backend-dev` (descarga de crates, base RustSec de `cargo deny`) y `npm audit` necesitan salida. En desarrollo, `compose.override.yaml` puede publicar el puerto de Vite y de `proxy`, pero no el de `db` (evita choques entre worktrees y exposición accidental).
- **Servicios de desarrollo** (solo `compose.override.yaml`, perfil `test`):
  - `backend-dev`: etapa `dev`, monta `src/backend/` y `tests/` en `/workspace/...` y, en solo lectura, `docs/api/openapi.yaml` (pruebas de contrato) y `docs/ARCHITECTURE.md` (grafo de módulos que lee la prueba de arquitectura, `backend.md` §3) en `/workspace/docs/`, `working_dir` `/workspace/src/backend`, `SQLX_OFFLINE=true` por defecto, depende de `db`. Lo usan `build`, `test_unit`, `lint` y `security_scan`.
  - `integration-tests`: misma imagen, montajes (salvo `docs/ARCHITECTURE.md`, que no usa) y `working_dir` (`/workspace/src/backend`) que `backend-dev`, depende de `db` y de `proxy` y `backend` sanos (suite `smoke`), y por defecto ejecuta `bash scripts/run-nextest.sh -p fleet-tests` (barrido de bases de prueba antiguas y después `cargo nextest run --locked -p fleet-tests`; `testing.md` §1 y §2).
  - **Cachés de cargo en volúmenes con nombre**, nunca en el montaje del código: `cargo_registry` (`/usr/local/cargo/registry`) y `cargo_target` (`CARGO_TARGET_DIR` fuera de `/workspace`). Compilar sobre un montaje de Windows es muy lento y llenaría el árbol de trabajo.
- **TLS**: `proxy` termina HTTPS con el certificado interno de la empresa (decisión del usuario; P25); producción es segura por defecto (cookies `Secure` con prefijo `__Host-`, HSTS). Servir sin TLS en producción requiere decisión explícita del usuario.
- **Conexión `backend`/`worker`/`migrate` → `db` sin TLS** (sqlx sin función TLS). Es la lectura de "cifrar en tránsito … cuando aplique" de `security-policy.md` para este despliegue, no una excepción (ADR-002): `db` está en el **mismo host** que el backend, en la red `internal` de Compose (`internal: true`, sin puertos publicados ni salida), así que el tráfico no sale de la máquina ni cruza la red de la empresa. Condición: si `db` pasa a otro host o a un servicio gestionado, TLS hacia la base es obligatorio y se decide en un ADR (función TLS de sqlx y `sslmode=verify-full`).
- **Volúmenes con nombre**: `pgdata` (PostgreSQL), `media` (adjuntos y fotos; montado en `backend` y `worker`, propiedad del usuario no root de la imagen), `backups` (destino local de respaldos, ver §3); en desarrollo, además, las cachés de cargo. Atención: la imagen `postgres:18` cambió la ruta de datos por defecto; el volumen se monta según la documentación de esa versión y se verifica la persistencia.
- **Salud y arranque**: `healthcheck` en `db` (`pg_isready`), `backend` (`fleet healthcheck`, que consulta `/health/ready`; la imagen no tiene `curl`), `worker` (`fleet healthcheck worker`: proceso vivo y base disponible) y `proxy`; `depends_on` con `condition: service_healthy`.
- **Migraciones**: se aplican con un paso explícito (`docker compose --profile ops run --rm migrate`) documentado en la operación, no automáticamente al arrancar ni desde `backend` o `worker`, que se niegan a arrancar si hay migraciones pendientes (`backend.md` §1). En desarrollo y pruebas, `compose.override.yaml` puede encadenar `migrate` antes de `backend` y `worker` (`service_completed_successfully`) para que `docker compose up` arranque desde cero. El endpoint de salud no exige sesión ni expone versiones, nombres de host ni detalles internos.
- **Operación**: `restart: unless-stopped`; rotación de logs (`json-file` con `max-size` y `max-file`); zona horaria del contenedor UTC. El **primer** Administrador del sistema se crea con `docker compose run --rm backend bootstrap-admin`, que falla si ya hay uno activo (`backend.md` §3).
- **Límite de memoria del backend**: `backend` y `worker` declaran su límite de memoria en Compose con la variable `FLEET_MEMORY_LIMIT_MIB` (p. ej. `mem_limit: ${FLEET_MEMORY_LIMIT_MIB}m`) y pasan **la misma variable** al proceso, para que `core::config::validate` compruebe el presupuesto de Argon2 e imágenes contra el límite real (`backend.md` §1). Un solo valor; nunca un número escrito en dos sitios. Propuesta inicial: 512 MiB por contenedor, a confirmar con P28 (servidor).
- **Endurecimiento de los contenedores del backend** (`backend`, `worker` y `migrate`): `read_only: true` (sistema de archivos raíz de solo lectura; la imagen distroless no necesita escribir en él), `cap_drop: [ALL]`, `security_opt: ["no-new-privileges:true"]` y usuario `nonroot` de la imagen. Las únicas rutas escribibles son el volumen `media` (adjuntos y sus temporales de subida, `backend.md` §3) y, si una tarea lo justifica, un `tmpfs` en `/tmp` con tamaño máximo. Una excepción a esta lista se justifica en la tarea que la necesite y la revisa security-engineer.
- **Fin de línea**: `.gitattributes` fuerza `LF` en `*.sh`, `*.sql` (la suma de comprobación de las migraciones de sqlx depende de los bytes), `*.rs`, `*.toml`, Dockerfiles, `compose*.yaml` y configuración de nginx (los contenedores son Linux y el desarrollo es Windows).
- **Scripts** en `bash` con `set -euo pipefail`, rutas entre comillas y sin datos de usuario interpolados.
- **Proyecto Compose por worktree**: el nombre de proyecto por defecto (el directorio) aísla contenedores y volúmenes de cada tarea; ningún script fija `container_name`.

## 2. Estructura de directorios
```
compose.yaml                 # base / producción
compose.override.yaml        # solo desarrollo y pruebas (perfiles test y tools)
.env.example
.gitattributes  .gitignore
infra/
  docker/
    backend.Dockerfile   backend.Dockerfile.dockerignore     # etapas dev, builder y runtime
    frontend.Dockerfile  frontend.Dockerfile.dockerignore
  nginx/                     # configuración del proxy: SPA, /api, /media protegido, TLS, cabeceras (§3)
  backup/                    # backup.sh, restore.sh, verify.sh y su documentación
  scripts/                   # ensure-env.sh y utilidades de operación
  security/                  # configuración de gitleaks
.github/                     # CI, si el usuario la aprueba (no decidido)
```
- Coincide con `factory.config.json → paths.infra`.
- `src/database/initdb/` (roles y extensiones) es de database-engineer; Compose lo monta en `db`.
- `src/backend/scripts/` (p. ej. `check-sqlx-offline.sh`) es de backend-developer; los comandos de la fábrica lo ejecutan en `backend-dev`.

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones obligatorios. En este stack:
- **Mismo origen**: el navegador habla solo con `proxy`; `/api/` y `/health/` van al `backend`; el resto sirve la SPA. Sin CORS (denegado por defecto). No hay `/admin/`.
- **Archivos protegidos** (defensa contra XSS almacenado en el mismo origen; el lado del backend está en `backend.md` §3):
  - `/media/` no es público. El backend comprueba el permiso a través del registro padre y responde con `X-Accel-Redirect` a una ubicación `internal` de nginx. Límite de tamaño de subida en nginx (`client_max_body_size`) igual o algo mayor que el del backend.
  - En la ubicación `internal`: `types {}` y `default_type application/octet-stream` (nginx nunca deduce el tipo por la extensión; el `storage_key` no la tiene). El `Content-Type` y el `Content-Disposition` los fija el backend en su respuesta a partir del MIME validado y guardado, y nginx los conserva al seguir el `X-Accel-Redirect`. Además, con `always`: `X-Content-Type-Options: nosniff`, `Content-Security-Policy: sandbox; default-src 'none'; img-src 'self'; style-src 'unsafe-inline'` (el visor del navegador puede mostrar la imagen o el PDF, pero no ejecuta scripts ni hereda el origen) y `Cache-Control: private, no-store`.
  - Un `add_header` en una `location` anula los heredados del `server`: la ubicación `internal` repite las cabeceras de seguridad de la política siguiente.
  - Una prueba comprueba que subir un HTML o un SVG con nombre y `Content-Type` de imagen se rechaza, y que la descarga de un adjunto válido lleva estas cabeceras (imagen `inline`, resto `attachment`).
- **Política de cabeceras HTTP de seguridad** (ASVS V14.4). Cada respuesta las lleva **una sola vez**: nginx las fija en lo que sirve él (SPA, estáticos, `/media/` interno) y en `/api/` y `/health/` las fija el backend (`backend.md` §1); en esas ubicaciones nginx no las añade.
  - `Content-Security-Policy` de la SPA (producción): `default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' blob: data:; font-src 'self'; connect-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none'`. Sin `'unsafe-inline'` ni `'unsafe-eval'`: el build de Vite no los necesita (`frontend.md`). Abrir una fuente nueva exige cambiar esta regla. El servidor de Vite de desarrollo no la aplica.
  - `X-Content-Type-Options: nosniff`; `X-Frame-Options: DENY` (navegadores antiguos; `frame-ancestors` es la principal); `Referrer-Policy: same-origin`; `Cross-Origin-Opener-Policy: same-origin`; `Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=(), usb=()`. Si P58 pide capturar fotos con la cámara desde la página (no con el selector de archivos), `camera=(self)` se abre con esa decisión.
  - `Strict-Transport-Security: max-age=31536000` con TLS (§1); `includeSubDomains` solo si la empresa lo confirma para su dominio (P25).
  - Todas con `always`, para que también salgan en las respuestas de error.
- **Cabeceras hacia el backend**: nginx **sobrescribe** `proxy_set_header X-Forwarded-For $remote_addr` (nunca `$proxy_add_x_forwarded_for`, que conservaría lo que envíe el cliente), `X-Forwarded-Proto $scheme` y `Host $host`, y no reenvía un `X-Request-Id` del cliente. El backend lee un único valor de `X-Forwarded-For` (el que pone nginx) para la IP de auditoría y compara `Origin` con `FLEET_PUBLIC_ORIGIN` para el CSRF (`backend.md` §3), así que nginx conserva `Origin` y `Sec-Fetch-Site`. Si P25 pone un proxy corporativo delante, la lista de proxies de confianza (`set_real_ip_from` y `real_ip_header` en nginx) se define con esa decisión.
- **Respaldo y restauración** (`docs/ARCHITECTURE.md` §Respaldo y restauración): `infra/backup/backup.sh` genera un par coherente `pg_dump -Fc` + archivo del volumen `media`, con suma de verificación y rotación; `restore.sh` restaura sobre una base vacía y es destructivo (requiere aprobación del usuario); `verify.sh` comprueba una restauración en un proyecto Compose aislado. Frecuencia, retención, copia fuera del servidor y cifrado dependen de P28: el script admite cifrar el paquete, pero si se cifra por defecto lo decide el usuario (`docs/ARCHITECTURE.md` §Tensiones con la protección de datos).
- **Configuración de los 12 factores**: la misma imagen sirve para todos los entornos; cambia solo el entorno.
- **Tareas periódicas**: las dispara el planificador de `worker`, protegido por un bloqueo consultivo de PostgreSQL (`backend.md` §3): `worker` puede tener varias réplicas sin duplicar pasadas. No hay contenedor `scheduler`.

## 4. Frameworks de testing
- Unitarias: no aplica a la infraestructura; los scripts se validan con ShellCheck (§6).
- Integración: `docker compose --profile test run --rm -T --build integration-tests` levanta `db` y, para la suite `smoke`, `proxy` y `backend` del proyecto Compose, y ejecuta las suites de `tests/` → comando `test_integration`, que antes ejecuta en el anfitrión la suite de shell de initdb (`tests/integration/database/run-initdb-roles.sh`, contenedores `postgres:18` desechables sin Compose; `testing.md` §2). La comunicación entre servicios se verifica con pruebas de humo (`tests/integration/smoke/`).
- Persistencia y restauración: prueba documentada en la Fase 8 (bajar y subir la pila conserva datos; un respaldo se restaura y se verifica).
- Ubicación y nomenclatura: las pruebas viven en `tests/` (`testing.md`); la infraestructura aporta los servicios que las ejecutan.

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos | `<servicio>.Dockerfile`; scripts `kebab-case.sh` | `backend.Dockerfile`, `ensure-env.sh` |
| Clases / tipos | servicios Compose en minúsculas por función | `proxy`, `backend`, `worker`, `db`; puntuales: `migrate` (perfil `ops`), `backend-dev` e `integration-tests` (perfil `test`), `secret-scan` (perfil `tools`) |
| Funciones / variables | variables de entorno `UPPER_SNAKE_CASE` con prefijo por componente | `FLEET_PUBLIC_ORIGIN`, `FLEET_APP_PASSWORD`, `POSTGRES_PASSWORD`, `SMTP_HOST` |
| Volúmenes / redes | `snake_case` | `pgdata`, `media`, `cargo_target`, `internal` |
| Tablas / columnas (BD) | no aplica (ver `database.md`) | — |

## 6. Herramientas de análisis estático
- Linter / formateador: `docker compose config --quiet` (valida Compose e interpolación) → comando `lint`. Se recomienda añadir `hadolint` (Dockerfiles) y `shellcheck` (scripts) como servicios del perfil `tools`; incorporarlos a `lint` cambia `factory.config.json` y requiere aprobación.
- Seguridad / dependencias: `gitleaks` (servicio `secret-scan`, perfil `tools`, imagen fijada por versión y digest según §1, hoy la rama 8.30 de ADR-001) → comando `security_scan`. El servicio ejecuta dos análisis y falla si cualquiera encuentra algo: `gitleaks dir` sobre el árbol del worktree (excluyendo `.env`) y `gitleaks git` sobre el **historial de la rama** (`--log-opts="<rama principal>..HEAD"`), para detectar un secreto que se commiteó y se borró después. La configuración vive en `infra/security/`. Las dependencias de Rust las analiza `cargo deny` en `backend-dev` (`backend.md` §6).
- Análisis de vulnerabilidades de imágenes (p. ej. Trivy): **propuesta** de adelantarlo a la Fase 2 para vigilar desde el principio las imágenes fijadas por digest. Incorporarlo a `security_scan` cambia `factory.config.json` y añade una herramienta de desarrollo: requiere aprobación del usuario.
