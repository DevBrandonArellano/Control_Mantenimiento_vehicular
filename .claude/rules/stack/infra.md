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
- **Imágenes**: Dockerfiles multi-etapa en `infra/docker/` (`backend.Dockerfile`, `frontend.Dockerfile`), con su `<nombre>.Dockerfile.dockerignore` al lado. Imágenes base oficiales con etiqueta fijada a mayor.menor (`python:3.14-slim-trixie`, `node:26-alpine` solo en la etapa de construcción, `nginx:1.30-alpine`, `postgres:18`, `redis:8.10-alpine`); se actualizan los parches con una tarea. Procesos como usuario no root. La imagen de producción del backend no lleva herramientas de desarrollo; la del frontend solo contiene los estáticos construidos y la configuración de nginx.
- **Secretos y configuración**: variables de entorno desde `.env` (no versionado; bloqueado a los agentes). Se versiona `.env.example` con cada variable documentada y **sin valores secretos**. Nada de secretos en Dockerfiles, `ARG`, etiquetas, imágenes ni logs. `infra/scripts/ensure-env.sh` crea un `.env` de desarrollo con secretos aleatorios si no existe (cada worktree tiene el suyo); nunca sobrescribe uno existente.
- **Red**: solo `proxy` publica puerto (80/443) en producción. `db` y `broker` no publican puertos y están en una red interna. Redis exige contraseña. En desarrollo, `compose.override.yaml` puede publicar el puerto de Vite y de `proxy`, pero no los de `db` ni `broker` (evita choques entre worktrees y exposición accidental).
- **TLS**: `proxy` termina HTTPS con el certificado que aporte la empresa (decisión pendiente P25); producción es segura por defecto (cookies `Secure`, HSTS). Servir sin TLS en producción requiere decisión explícita del usuario.
- **Volúmenes con nombre**: `pgdata` (PostgreSQL), `media` (adjuntos y fotos; montado en `backend` y `worker`), `backups` (destino local de respaldos, ver §3). Redis sin persistencia obligatoria: es solo broker y el estado vive en PostgreSQL. Atención: la imagen `postgres:18` cambió la ruta de datos por defecto; el volumen se monta según la documentación de esa versión y se verifica la persistencia (Fase 2).
- **Salud y arranque**: `healthcheck` en `db` (`pg_isready`), `broker` (`redis-cli ping`), `backend` (endpoint de salud) y `proxy`; `depends_on` con `condition: service_healthy`. Las migraciones se aplican con un paso explícito (`docker compose run --rm backend python manage.py migrate`) documentado en la operación, no automáticamente al arrancar cada réplica.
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
  nginx/                     # configuración del proxy: SPA, /api, /media protegido, TLS, cabeceras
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
- **Archivos protegidos**: `/media/` no es público. El backend comprueba el permiso y responde con `X-Accel-Redirect` a una ubicación `internal` de nginx. Límite de tamaño de subida en nginx (`client_max_body_size`) y validación de tipo y tamaño en el backend.
- **Respaldo y restauración** (`docs/ARCHITECTURE.md` §Respaldo y restauración): `infra/backup/backup.sh` genera un par coherente `pg_dump -Fc` + archivo del volumen `media`, con suma de verificación y rotación; `restore.sh` restaura sobre una base vacía y es destructivo (requiere aprobación del usuario); `verify.sh` comprueba una restauración en un proyecto Compose aislado. Frecuencia, retención, copia fuera del servidor y cifrado dependen de P28.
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
| Clases / tipos | servicios Compose en minúsculas por función | `proxy`, `backend`, `worker`, `scheduler`, `db`, `broker` |
| Funciones / variables | variables de entorno `UPPER_SNAKE_CASE` con prefijo por componente | `DJANGO_SECRET_KEY`, `POSTGRES_PASSWORD`, `REDIS_PASSWORD`, `EMAIL_HOST` |
| Volúmenes / redes | `snake_case` | `pgdata`, `media`, `internal` |
| Tablas / columnas (BD) | no aplica (ver `database.md`) | — |

## 6. Herramientas de análisis estático
- Linter / formateador: `docker compose config --quiet` (valida Compose e interpolación) → comando `lint`. Se recomienda añadir `hadolint` (Dockerfiles) y `shellcheck` (scripts) como servicios del perfil `tools` en la Fase 2; incorporarlos a `lint` cambia `factory.config.json` y requiere aprobación.
- Seguridad / dependencias: `gitleaks` (servicio `secret-scan`, perfil `tools`, analiza el árbol del worktree excluyendo `.env`) → comando `security_scan`. El análisis de vulnerabilidades de imágenes (p. ej. Trivy) queda como propuesta para la Fase 8.
