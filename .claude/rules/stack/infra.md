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

# Reglas de stack — Infraestructura (Docker Compose v2 · nginx 1.30 · PostgreSQL 18 · Redis 8.10 · Celery 5.7)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-001. Dueño: software-architect. Cambios: solo con tu aprobación. Toda tarea que toque infraestructura, CI/CD o secretos es R3.

## 1. Estándares de programación
- Despliegue local en la infraestructura de la empresa con Docker Engine y Docker Compose v2 (archivo `compose.yaml`; sin la clave obsoleta `version:`). Desarrollo en Windows 11 con Docker Desktop y Git Bash.
- **Contenedores** (`docs/ARCHITECTURE.md` §Diagrama de arquitectura): `proxy` (nginx: sirve la SPA construida y hace de proxy inverso hacia la API), `backend` (gunicorn + Django), `worker` (Celery worker), `scheduler` (Celery beat), `db` (PostgreSQL), `broker` (Redis). Frontend, backend y base de datos en contenedores independientes (especificación §2).
- **Archivos Compose**: `compose.yaml` es la configuración base, válida para producción (`docker compose -f compose.yaml up -d`). `compose.override.yaml` es solo de desarrollo y Compose lo carga solo en local: montajes del código, servidor de Vite (`frontend`), `DEBUG`, y los servicios auxiliares con perfil (`integration-tests` con perfil `test`, `secret-scan` con perfil `tools`).
- **Imágenes**: Dockerfiles multi-etapa en `infra/docker/` (`backend.Dockerfile`, `frontend.Dockerfile`), con su `<nombre>.Dockerfile.dockerignore` al lado. Imágenes base oficiales (`python:3.14-slim-trixie`, `node:26-alpine` solo en la etapa de construcción, `nginx:1.30-alpine`, `postgres:18`, `redis:8.10-alpine`, y la de gitleaks del §6). **Fijadas por versión de parche y digest** (`imagen:X.Y.Z-variante@sha256:<digest>`) en `compose.yaml` y en los Dockerfiles: la etiqueta mayor.menor de la lista solo indica la rama elegida en ADR-001. Las actualizaciones de parche y digest se hacen con una tarea (devops-engineer, desde la Fase 2). Procesos como usuario no root. La imagen de producción del backend no lleva herramientas de desarrollo; la del frontend solo contiene los estáticos construidos y la configuración de nginx.
- **Secretos y configuración**: variables de entorno desde `.env` (no versionado; bloqueado a los agentes). Se versiona `.env.example` con cada variable documentada y **sin valores secretos**. Nada de secretos en Dockerfiles, `ARG`, etiquetas, imágenes ni logs. `infra/scripts/ensure-env.sh` crea un `.env` de desarrollo con secretos aleatorios si no existe (cada worktree tiene el suyo); nunca sobrescribe uno existente. Genera también valores locales válidos para **todas** las variables obligatorias de `config.settings.production` (`DJANGO_ALLOWED_HOSTS`, `DJANGO_CSRF_TRUSTED_ORIGINS`, etc.), para que `manage.py check --deploy --settings=config.settings.production` del comando `security_scan` arranque en desarrollo; cada variable nueva de `production.py` se añade a la vez a `.env.example` y a `ensure-env.sh`.
- **Credenciales de la base por servicio** (`database.md` §1, Roles): `backend`, `worker` y `scheduler` reciben solo la del rol de ejecución. La del rol propietario solo la recibe el servicio puntual **`migrate`** (misma imagen del backend, perfil `ops`, `restart: "no"`, ejecuta `python manage.py migrate` y termina), por ejemplo desde un archivo de entorno propio (`env_file`) que ningún otro servicio monta. El rol de pruebas con `CREATEDB` solo existe en `compose.override.yaml`.
- **Variables explícitas por contenedor**: ningún servicio monta el `.env` completo (`env_file: .env` prohibido). Cada servicio declara en `environment:` (con interpolación `${VAR}`) o en un archivo de entorno propio solo las variables que usa. La credencial del superusuario de la base (`POSTGRES_PASSWORD`, que solo usa `db` al crearla) existe únicamente en `db`; la del usuario ACL de Celery solo en `backend`, `worker`, `scheduler` y `broker`; la de la caché del límite de intentos solo en `backend` y `broker`. Se verifica en la Fase 2 con `docker compose config`.
- **Red**: solo `proxy` publica puerto (80/443) en producción. `db` y `broker` no publican puertos y están en la red `internal`, que en `compose.yaml` se declara `internal: true` (sin salida a internet). `proxy` está en las dos redes; `backend`, `worker`, `scheduler`, `db` y `broker` solo en `internal`. Si el usuario aprueba el correo (P22), solo `worker` se une además a una red con salida hacia el SMTP. `compose.override.yaml` redefine `internal` sin `internal: true` en desarrollo, porque `pip-audit` y `npm audit` necesitan salida. Redis exige autenticación con **usuarios ACL**: uno para Celery y otro para la caché compartida del límite de intentos de inicio de sesión (`backend.md` §1); el usuario `default` queda desactivado. Las ACL de Redis no distinguen bases lógicas, así que **el aislamiento es por patrón de claves**: cada usuario solo accede a su prefijo (`~login_rl:*` para la caché, con `KEY_PREFIX` de Django; las claves de kombu y de resultados de Celery para el broker, con sus canales `&`), y ambos llevan `-select` y sin `FLUSHALL`, `FLUSHDB`, `CONFIG`, `KEYS`, `DEBUG`. Los dos usuarios usan la **base lógica 0** (URL sin número de base o con `/0`): redis-py y kombu envían `SELECT <n>` al conectar si la base no es la 0, y con `-select` esa conexión daría `NOPERM`. Se verifica en la Fase 2: cada usuario recibe `NOPERM` al leer o borrar una clave del otro y al ejecutar `SELECT`. En desarrollo, `compose.override.yaml` puede publicar el puerto de Vite y de `proxy`, pero no los de `db` ni `broker` (evita choques entre worktrees y exposición accidental).
- **TLS**: `proxy` termina HTTPS con el certificado que aporte la empresa (decisión pendiente P25); producción es segura por defecto (cookies `Secure`, HSTS). Servir sin TLS en producción requiere decisión explícita del usuario.
- **Volúmenes con nombre**: `pgdata` (PostgreSQL), `media` (adjuntos y fotos; montado en `backend` y `worker`), `backups` (destino local de respaldos, ver §3). Redis sin persistencia obligatoria: es solo broker y el estado vive en PostgreSQL. Atención: la imagen `postgres:18` cambió la ruta de datos por defecto; el volumen se monta según la documentación de esa versión y se verifica la persistencia (Fase 2).
- **Salud y arranque**: `healthcheck` en `db` (`pg_isready`), `broker` (`redis-cli ping`), `backend` (endpoint de salud) y `proxy`; `depends_on` con `condition: service_healthy`. Las migraciones se aplican con un paso explícito (`docker compose --profile ops run --rm migrate`) documentado en la operación, no automáticamente al arrancar cada réplica ni desde el contenedor `backend`. El endpoint de salud no exige sesión pero no expone versiones, nombres de host ni detalles internos (solo el estado de vida y de disponibilidad de BD y broker).
- **Operación**: `restart: unless-stopped`; rotación de logs (`json-file` con `max-size` y `max-file`); límites de memoria razonables; zona horaria del contenedor UTC.
- **Fin de línea**: `.gitattributes` fuerza `LF` en `*.sh`, Dockerfiles, `compose*.yaml` y configuración de nginx (los contenedores son Linux y el desarrollo es Windows).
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
    backend.Dockerfile   backend.Dockerfile.dockerignore
    frontend.Dockerfile  frontend.Dockerfile.dockerignore
  nginx/                     # configuración del proxy: SPA, /api, /media protegido, TLS, cabeceras (§3)
  backup/                    # backup.sh, restore.sh, verify.sh y su documentación
  scripts/                   # ensure-env.sh y utilidades de operación
  security/                  # configuración de gitleaks
.github/                     # CI, si el usuario la aprueba (no decidido)
```
- Coincide con `factory.config.json → paths.infra`.
- `src/database/initdb/` (roles y extensiones) es de database-engineer; Compose lo monta en `db`.

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones obligatorios. En este stack:
- **Mismo origen**: el navegador habla solo con `proxy`; `/api/` y `/admin/` (si se activa) van al `backend`; el resto sirve la SPA. Sin CORS (denegado por defecto).
- **Archivos protegidos** (defensa contra XSS almacenado en el mismo origen; el lado del backend está en `backend.md` §3):
  - `/media/` no es público. El backend comprueba el permiso a través del registro padre y responde con `X-Accel-Redirect` a una ubicación `internal` de nginx. Límite de tamaño de subida en nginx (`client_max_body_size`) igual o algo mayor que el del backend.
  - En la ubicación `internal`: `types {}` y `default_type application/octet-stream` (nginx nunca deduce el tipo por la extensión; el `storage_key` no la tiene). El `Content-Type` y el `Content-Disposition` los fija el backend en su respuesta a partir del MIME validado y guardado, y nginx los conserva al seguir el `X-Accel-Redirect`. Además, con `always`: `X-Content-Type-Options: nosniff`, `Content-Security-Policy: sandbox; default-src 'none'; img-src 'self'; style-src 'unsafe-inline'` (el visor del navegador puede mostrar la imagen o el PDF, pero no ejecuta scripts ni hereda el origen) y `Cache-Control: private, no-store`.
  - Un `add_header` en una `location` anula los heredados del `server`: la ubicación `internal` repite las cabeceras de seguridad de la política siguiente.
  - Una prueba de la Fase 2 comprueba que subir un HTML o un SVG con nombre y `Content-Type` de imagen se rechaza, y que la descarga de un adjunto válido lleva estas cabeceras (imagen `inline`, resto `attachment`).
- **Política de cabeceras HTTP de seguridad** (ASVS V14.4). Cada respuesta las lleva **una sola vez**: nginx las fija en lo que sirve él (SPA, estáticos, `/media/` interno) y en `/api/` y `/admin/` las fija Django (`backend.md` §1); en esas ubicaciones nginx no las añade.
  - `Content-Security-Policy` de la SPA (producción): `default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' blob: data:; font-src 'self'; connect-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none'`. Sin `'unsafe-inline'` ni `'unsafe-eval'`: el build de Vite no los necesita (`frontend.md`). Abrir una fuente nueva exige cambiar esta regla. El servidor de Vite de desarrollo no la aplica.
  - `X-Content-Type-Options: nosniff`; `X-Frame-Options: DENY` (navegadores antiguos; `frame-ancestors` es la principal); `Referrer-Policy: same-origin`; `Cross-Origin-Opener-Policy: same-origin`; `Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=(), usb=()`. Si P58 pide capturar fotos con la cámara desde la página (no con el selector de archivos), `camera=(self)` se abre con esa decisión.
  - `Strict-Transport-Security: max-age=31536000` con TLS (§1); `includeSubDomains` solo si la empresa lo confirma para su dominio (P25).
  - Todas con `always`, para que también salgan en las respuestas de error.
- **Cabeceras hacia el backend**: nginx **sobrescribe** `proxy_set_header X-Forwarded-For $remote_addr` (nunca `$proxy_add_x_forwarded_for`, que conservaría lo que envíe el cliente), `X-Forwarded-Proto $scheme` y `Host $host`. Django lee un único valor de `X-Forwarded-For` (el que pone nginx) para la IP de auditoría y usa `SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")`. Si P25 pone un proxy corporativo delante, la lista de proxies de confianza (`set_real_ip_from` y `real_ip_header` en nginx) se define con esa decisión.
- **Respaldo y restauración** (`docs/ARCHITECTURE.md` §Respaldo y restauración): `infra/backup/backup.sh` genera un par coherente `pg_dump -Fc` + archivo del volumen `media`, con suma de verificación y rotación; `restore.sh` restaura sobre una base vacía y es destructivo (requiere aprobación del usuario); `verify.sh` comprueba una restauración en un proyecto Compose aislado. Frecuencia, retención, copia fuera del servidor y cifrado dependen de P28: el script admite cifrar el paquete, pero si se cifra por defecto lo decide el usuario (`docs/ARCHITECTURE.md` §Tensiones con la protección de datos).
- **Configuración de los 12 factores**: la misma imagen sirve para todos los entornos; cambia solo el entorno.
- **Tareas programadas**: un único `scheduler` (Celery beat) en todo el despliegue; los `worker` pueden escalar.

## 4. Frameworks de testing
- Unitarias: no aplica a la infraestructura; los scripts se validan con ShellCheck (§6).
- Integración: `docker compose --profile test run --rm -T --build integration-tests` levanta `db` y `broker` efímeros del proyecto Compose y ejecuta `tests/integration/` → comando `test_integration`. La comunicación entre servicios se verifica con pruebas de humo (`tests/integration/smoke/`) en la Fase 2.
- Persistencia y restauración: prueba documentada en la Fase 8 (bajar y subir la pila conserva datos; un respaldo se restaura y se verifica).
- Ubicación y nomenclatura: las pruebas viven en `tests/` (`testing.md`); la infraestructura aporta los servicios que las ejecutan.

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos | `<servicio>.Dockerfile`; scripts `kebab-case.sh` | `backend.Dockerfile`, `ensure-env.sh` |
| Clases / tipos | servicios Compose en minúsculas por función | `proxy`, `backend`, `worker`, `scheduler`, `db`, `broker`; puntuales: `migrate` (perfil `ops`), `integration-tests` (perfil `test`), `secret-scan` (perfil `tools`) |
| Funciones / variables | variables de entorno `UPPER_SNAKE_CASE` con prefijo por componente | `DJANGO_SECRET_KEY`, `POSTGRES_PASSWORD`, `REDIS_PASSWORD`, `EMAIL_HOST` |
| Volúmenes / redes | `snake_case` | `pgdata`, `media`, `internal` |
| Tablas / columnas (BD) | no aplica (ver `database.md`) | — |

## 6. Herramientas de análisis estático
- Linter / formateador: `docker compose config --quiet` (valida Compose e interpolación) → comando `lint`. Se recomienda añadir `hadolint` (Dockerfiles) y `shellcheck` (scripts) como servicios del perfil `tools` en la Fase 2; incorporarlos a `lint` cambia `factory.config.json` y requiere aprobación.
- Seguridad / dependencias: `gitleaks` (servicio `secret-scan`, perfil `tools`, imagen fijada por versión y digest según §1, hoy la rama 8.30 de ADR-001) → comando `security_scan`. El servicio ejecuta dos análisis y falla si cualquiera encuentra algo: `gitleaks dir` sobre el árbol del worktree (excluyendo `.env`) y `gitleaks git` sobre el **historial de la rama** (`--log-opts="<rama principal>..HEAD"`), para detectar un secreto que se commiteó y se borró después. La configuración vive en `infra/security/`. Lo implementa devops-engineer en la Fase 2.
- Análisis de vulnerabilidades de imágenes (p. ej. Trivy): **propuesta** de adelantarlo a la Fase 2 para vigilar desde el principio las imágenes fijadas por digest. Incorporarlo a `security_scan` cambia `factory.config.json` y añade una herramienta de desarrollo: requiere aprobación del usuario.
