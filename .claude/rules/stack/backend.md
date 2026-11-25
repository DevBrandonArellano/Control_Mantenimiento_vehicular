---
# Regla de stack del backend. Debe coincidir con factory.config.json → paths.backend.
# Los modelos y las migraciones están dentro de src/backend/ pero los gobierna database.md
# (dueño: database-engineer); ver §2.
paths:
  - "src/backend/**"
  - ".worktrees/*/src/backend/**"
---

# Reglas de stack — Backend (Python 3.14 · Django 6.1 · Django REST Framework 3.18 · Celery 5.7)

> Especializa las reglas generales (`coding-standards.md`, `testing-policy.md`, `security-policy.md`, `documentation-policy.md`); no las contradice. Si hay conflicto, gana la general salvo un ADR aprobado.
> Origen: ADR-001. Dueño: software-architect. Cambios: solo con tu aprobación.
> Arquitectura de referencia: `docs/ARCHITECTURE.md` (módulos, reglas de dependencia, patrones obligatorios, alertas, auditoría, anulación lógica, RBAC).

## 1. Estándares de programación
- Python 3.14 (imagen `python:3.14-slim-trixie`). Django 6.1.x; se migra a Django 6.2 LTS cuando se publique (prevista para 2027-04) mediante una tarea propia.
- Dependencias con `uv`: `pyproject.toml` + `uv.lock` versionado; versiones fijadas por el lockfile. Una dependencia de producción nueva requiere aprobación del usuario (ADR o `approve.sh`); las de desarrollo van en el grupo `dev`.
- Tipado: anotaciones de tipo obligatorias en funciones públicas de `domain`, `services` y `selectors`. `mypy` con `django-stubs` y `djangorestframework-stubs` sin errores.
- Configuración: `config/settings/{base,development,test,production}.py`. Toda configuración variable o secreta se lee de variables de entorno en `base.py` con un helper propio que falla al arrancar si falta un valor obligatorio. Nada de valores por defecto inseguros en `production.py` (`DEBUG=False`, cookies `Secure`, `ALLOWED_HOSTS` y `CSRF_TRUSTED_ORIGINS` explícitos). Cada variable obligatoria nueva se añade también a `.env.example` y a `ensure-env.sh` (`infra.md` §1).
- **Cabeceras de seguridad de las respuestas de Django** (`/api/`, `/admin/`; política común en `infra.md` §3): `SecurityMiddleware` y `django.middleware.csp.ContentSecurityPolicyMiddleware` (CSP nativa de Django 6) con `SECURE_CSP = {"default-src": [CSP.NONE], "frame-ancestors": [CSP.NONE], "base-uri": [CSP.NONE], "form-action": [CSP.SELF]}` para la API (JSON no necesita cargar nada); `SECURE_CONTENT_TYPE_NOSNIFF=True`, `X_FRAME_OPTIONS="DENY"`, `SECURE_REFERRER_POLICY="same-origin"`, `SECURE_CROSS_ORIGIN_OPENER_POLICY="same-origin"`, `SECURE_HSTS_SECONDS` con TLS, `SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")`. `Permissions-Policy` no tiene ajuste en Django: la añade un middleware de `core` con el mismo valor que `infra.md` §3. Si se activa el admin, su CSP se ajusta con `csp_override` solo en esas vistas.
- **IP del cliente**: el contexto de petición de `core` toma la IP de `X-Forwarded-For` como un único valor (el que fija nginx, `infra.md` §3) y la valida como dirección IP; si falta o no es válida, queda vacía. Nunca se recorre una lista enviada por el cliente.
- **Sesión**: caducidad por inactividad (`SESSION_COOKIE_AGE` con `SESSION_SAVE_EVERY_REQUEST=True`) y caducidad absoluta con un middleware de `users` que guarda en la sesión el instante de inicio y la cierra al superar el máximo; ambos valores son configuración. `cycle_key()` al iniciar sesión (lo hace `login()`). La vista de inicio de sesión exige CSRF de forma explícita (`csrf_protect`), porque `SessionAuthentication` de DRF no lo comprueba para usuarios anónimos.
- **Límite de intentos de inicio de sesión**: contador por usuario y por IP en una caché **compartida** entre procesos de gunicorn: el backend de caché nativo `django.core.cache.backends.redis.RedisCache` sobre Redis, con un usuario ACL distinto del de Celery y limitado a su prefijo de claves (`KEY_PREFIX`; `infra.md` §1). Usa `redis-py`, que ya llega con `celery[redis]` (ADR-001): no es una dependencia nueva. Prohibida la caché local en memoria para esto. Si Redis no responde, el inicio de sesión falla cerrado (error 503) y se registra. Umbrales y bloqueo son configuración; los intentos fallidos se auditan. **El contador por IP es la barrera principal.** El bloqueo por usuario es siempre **temporal, con espera creciente** (cada bloqueo consecutivo dura más, hasta un máximo configurable) y nunca permanente, para que nadie pueda dejar bloqueada a propósito una cuenta ajena conociendo solo su nombre; el desbloqueo manual por un administrador es opcional y se audita.
- Zona horaria: `USE_TZ=True`, `TIME_ZONE="America/Guayaquil"`. En BD se guarda UTC; las fechas de vencimiento (licencias, documentos, garantías) son `date`. La hora actual se obtiene de `apps.core.clock` (inyectable en pruebas), nunca de `datetime.now()` directo en `domain`/`services`.
- Dinero: `Decimal` (nunca `float`), moneda USD. Kilometraje: entero de kilómetros.
- Transacciones: cada caso de uso que escribe se ejecuta en `transaction.atomic()` dentro de `services`. Las invariantes entre filas (una asignación activa por vehículo, kilometraje no decreciente) se protegen con `select_for_update()` sobre el agregado y, cuando es expresable, con restricción en BD (ver `database.md`).
- Efectos tras confirmar: los eventos de dominio y las tareas Celery se publican con `transaction.on_commit`; nunca dentro de una transacción que puede revertirse.
- Errores: jerarquía tipada en `apps.core.errors` (`DomainError` con `code`, y subclases `ValidationFailed`, `NotFound`, `PermissionDenied`, `BusinessRuleViolation`, `InvalidStateTransition`, `Conflict`). Un único `EXCEPTION_HANDLER` de DRF las traduce al formato de error del contrato (`docs/api/openapi.yaml`). Los errores inesperados devuelven 500 con el `request_id` y se registran con traza completa; nunca se exponen detalles internos.
- Prohibido: `except Exception: pass`, `print`, SQL concatenado (`raw`/`extra`/`cursor.execute` solo con parámetros), `eval`/`exec`, `pickle` para datos externos, `mark_safe` con datos de usuario, `GenericForeignKey` en relaciones de negocio, `delete()` sobre entidades históricas (ver anulación lógica en `docs/ARCHITECTURE.md`).
- Logs: `logging` estándar, salida JSON a stdout con `request_id`, usuario (id, no datos personales) y módulo. Nunca se registran contraseñas, tokens, cookies ni datos personales de conductores.
- Celery: tareas pequeñas, idempotentes y reintentables que reciben identificadores (no objetos) y delegan en `services`. `acks_late=True`, reintentos con espera exponencial y límite. Serialización solo JSON: `task_serializer="json"`, `result_serializer="json"`, `accept_content=["json"]` (nunca `pickle`). Conexión al broker con el usuario ACL de Celery (`infra.md` §1). En pruebas, `CELERY_TASK_ALWAYS_EAGER=True`.
- Endpoint de salud: sin sesión, solo `GET`, responde el estado (vida; disponibilidad de BD y broker) sin versiones, nombres de host, trazas ni configuración.

## 2. Estructura de directorios
```
src/backend/
  manage.py
  pyproject.toml            # dependencias, ruff, mypy, pytest, import-linter, coverage
  uv.lock
  config/
    settings/ base.py development.py test.py production.py
    urls.py  wsgi.py  celery.py
  apps/
    core/ audit/ users/ alerts/ notifications/
    vehicles/ documents/ drivers/ maintenance/ tires/ inspections/ incidents/
    assignments/ reports/
```
La responsabilidad, las dependencias y el dueño de cada app están en `docs/ARCHITECTURE.md` §Módulos (fuente única; no se repiten aquí).
Cada app:
```
apps/<app>/
  __init__.py  apps.py
  models.py | models/       # database-engineer (database.md)
  migrations/               # database-engineer (database.md)
  domain.py | domain/       # reglas puras: sin imports de django, rest_framework ni celery
  services.py | services/   # casos de uso que escriben: transacción, auditoría, eventos
  selectors.py              # consultas de lectura; API pública de lectura para otras apps
  api/  serializers.py views.py urls.py permissions.py filters.py
  rules.py                  # reglas de alerta que la app registra en el motor (si aplica)
  events.py  handlers.py    # eventos que publica / suscripciones a eventos de otras apps
  tasks.py                  # tareas Celery delgadas (si aplica)
  admin.py                  # opcional, solo soporte técnico (ver §3)
  tests/                    # pruebas unitarias del desarrollador (testing.md)
```
- Coincide con `factory.config.json → paths.backend` (`src/backend/*`).
- **Reparto de rutas dentro de `src/backend/`**: `apps/*/models.py`, `apps/*/models/` y `apps/*/migrations/` son de database-engineer (`paths.database`); el resto de `src/backend/` es de backend-developer. backend-developer no crea ni edita modelos ni migraciones (lo hace cumplir `factory.config.json → agents.backend-developer.deny` = `@database`): si una tarea necesita un campo, lo pide como hallazgo o la tarea incluye a database-engineer.
- No se crean apps nuevas sin actualizar `docs/ARCHITECTURE.md` (software-architect).
- Las apps sugeridas en la especificación §15 se conservan; las diferencias (`core`, `documents`, `incidents`, sin app `catalogs`, `alerts` separada de `notifications`) se justifican en `docs/ARCHITECTURE.md` §Estructura de carpetas.

## 3. Patrones arquitectónicos
- Obligatorios según `docs/ARCHITECTURE.md` §Patrones obligatorios. En este stack:
- **Capas dentro de cada app**: `api` → `services`/`selectors` → `domain`; `models` es el esquema. Las vistas y los serializers no contienen reglas de negocio: validan forma (tipos, longitudes, formatos), llaman a un servicio y serializan el resultado. Ni `Model.save()`, ni señales de Django, ni serializers contienen lógica de negocio.
- **Servicios (casos de uso)**: funciones con nombre de acción (`record_odometer_reading`, `void_maintenance`, `finalize_inspection`) que reciben un `actor` y datos validados, abren la transacción, aplican el dominio, escriben auditoría y publican eventos.
- **Selectores**: única vía para que otra app lea datos de esta. Ninguna app consulta tablas de otra app directamente (las FK con `"app.Model"` sí están permitidas).
- **Dominio puro**: cálculos y políticas (kilometraje restante, desgaste de llanta, vencimientos, elegibilidad de asignación, transiciones de estado) como funciones o dataclasses inmutables sin Django; se prueban sin BD.
- **Puertos para infraestructura externa**: correo, WhatsApp, almacenamiento de archivos y reloj se acceden mediante interfaces (`Protocol`) en `core` o en la app dueña, con la implementación elegida por configuración. El ORM de Django se usa directamente en `services`/`selectors` (no se añade capa de repositorios; ver ADR-001).
- **Eventos de dominio**: `apps.core.events.publish(event)` (dataclass inmutable) despacha tras el commit a los `handlers` registrados en `AppConfig.ready()`. Los handlers solo encolan tareas o llaman a servicios idempotentes.
- **Auditoría explícita**: los servicios de operaciones críticas llaman a `apps.audit.services.record(...)` dentro de la misma transacción (ver `docs/ARCHITECTURE.md` §Auditoría).
- **Adjuntos y fotos** (subida y descarga; la parte de nginx está en `infra.md` §3):
  - **Lista permitida** de tipos, configurable en el almacenamiento de `core`; formatos y tamaños los fija el usuario (P12, P59, P18). Propuesta inicial: JPEG, PNG y PDF. SVG, HTML y cualquier tipo con scripts quedan fuera siempre.
  - **Tipo detectado por el contenido**, nunca por la extensión ni por el `Content-Type` que envía el cliente: firma de los primeros bytes (*magic bytes*) comprobada por código propio de `core` (sin dependencias nuevas). Si la firma, la extensión y el tipo declarado no coinciden, se rechaza con un error tipado.
  - **Imágenes**: se abren y verifican con Pillow y se **recodifican** al guardarlas (lo que también elimina contenido incrustado). `Image.MAX_IMAGE_PIXELS` se fija a una constante con nombre en la configuración y `DecompressionBombWarning` se trata como error (bombas de descompresión). Conservar o quitar los metadatos EXIF al recodificar lo decide el usuario (P12, P59); hasta entonces el código no fija ninguna de las dos opciones en silencio.
  - **Metadatos**: se guarda el MIME **validado** (no el declarado), el tamaño, el `sha256` y un `storage_key` generado por el servidor (`database.md` §1); el nombre original solo como metadato, nunca como ruta.
  - **Descarga**: la vista obtiene el adjunto **a través del registro padre** con el selector acotado al usuario (p. ej. el mantenimiento visible para él y, dentro, su adjunto); nunca se busca un archivo por `storage_key` ni este se expone en la API. La respuesta fija `Content-Type` desde el MIME guardado, `X-Content-Type-Options: nosniff` y `Content-Disposition` (`inline` solo para imágenes de la lista; `attachment` para el resto), con el nombre original codificado según RFC 6266 (`filename*`, utilidad `content_disposition_header` de Django), y `X-Accel-Redirect` hacia la ubicación `internal`.
- **Anulación lógica**: las entidades históricas se anulan con un servicio `void_<entidad>(actor, motivo)`; nunca `delete()`.
- **Tablas con `UPDATE` por columnas** (`vehicles_vehicle` y `vehicles_odometer_reading`; `database.md` §1, Roles): los servicios modifican sus filas solo con `save(update_fields=[...])` o `QuerySet.update(...)` y solo con columnas concedidas. Nunca `save()` sin `update_fields`, `ModelSerializer.update` ni formularios o admin con edición sobre ellas. Prueba en `database.md` §4.
- **RBAC denegado por defecto**: `DEFAULT_PERMISSION_CLASSES` exige autenticación y un permiso declarado por vista (`required_permissions`); una vista sin declaración responde 403. Los querysets de cada vista se acotan al alcance del usuario (p. ej. el conductor solo ve sus asignaciones) para evitar IDOR.
- **Autenticación por sesión** de Django con cookie `HttpOnly` y CSRF (la SPA se sirve en el mismo origen). Hash de contraseñas Argon2 (`argon2-cffi`). Los backends de autenticación son enchufables (directorio corporativo u OIDC si el usuario lo decide, P25).
- **Motor de alertas**: cada app que genera alertas implementa reglas (`AlertRule`) en `rules.py` y las registra en `alerts`; el motor no conoce los dominios (ver `docs/ARCHITECTURE.md` §Estrategia de alertas).
- **Django admin**: no es interfaz de producto. Desactivado en producción salvo decisión explícita (variable de entorno) y, si se activa, solo para superusuarios técnicos y sin operaciones que salten servicios, auditoría o anulación lógica.
- API: DRF con `JSONRenderer` únicamente en producción (sin API navegable), paginación por defecto obligatoria con tamaño máximo, filtros con `django-filter`. Las rutas, cuerpos y errores los fija el contrato `docs/api/openapi.yaml` (api-architect); el backend lo implementa, no lo redefine.

## 4. Frameworks de testing
- Unitarias: `pytest` + `pytest-django` + `factory_boy` + `time-machine` → comando `test_unit` (`pytest` en el contenedor `backend`, `testpaths = ["apps"]`).
- Integración: `pytest` + `pytest-django` + `APIClient` de DRF contra PostgreSQL real en Docker, con validación de respuestas contra `docs/api/openapi.yaml` (`openapi-core`) → comando `test_integration` (servicio `integration-tests`, pruebas en `tests/integration/`).
- Ubicación y nomenclatura: `apps/<app>/tests/test_<capa>_<tema>.py` (p. ej. `test_domain_tire_wear.py`, `test_services_odometer.py`, `test_api_vehicles.py`); fábricas en `apps/<app>/tests/factories.py`.
- Mínimo por caso de uso: camino feliz, cada regla de negocio rechazada, permiso denegado por rol, auditoría escrita (si es operación crítica) y ausencia de borrado físico (si es entidad histórica).
- Cobertura: `pytest-cov` con objetivo del 80 % de líneas en `domain` y `services`, exigido en `pyproject.toml` desde la Fase 3.
- Detalle común: `testing.md`.

## 5. Convenciones de nomenclatura
| Elemento | Convención | Ejemplo |
|---|---|---|
| Archivos / módulos | `snake_case.py` | `odometer.py`, `test_services_odometer.py` |
| Apps | plural en inglés, `snake_case` | `documents`, `assignments` |
| Clases / tipos | `PascalCase` | `Vehicle`, `MaintenancePlan`, `TireWearPolicy` |
| Funciones / variables | `snake_case`; servicios con verbo | `record_odometer_reading`, `km_remaining` |
| Constantes | `UPPER_SNAKE_CASE` | `MAX_PAGE_SIZE` |
| Errores | `<Motivo>Error` o subclase de `DomainError` con `code` en `snake_case` | `OdometerDecreaseError`, `code="odometer_decrease"` |
| Eventos | `PascalCase` en pasado | `OdometerRecorded`, `InspectionFinalized` |
| Tareas Celery | `<app>.<verbo>_<objeto>` | `alerts.evaluate_subject` |
| Permisos | `<app>.<verbo>_<objeto>` | `assignments.authorize_assignment`, `vehicles.release_vehicle` |
| URLs | `kebab-case`, sustantivos en plural, prefijo `/api/v1/` (lo fija el contrato) | `/api/v1/odometer-readings/` |
| Tablas / columnas (BD) | ver `database.md` | `vehicles_vehicle.current_odometer_km` |

Identificadores, código y mensajes de log en inglés; textos mostrados al usuario en español.

## 6. Herramientas de análisis estático
- Linter / formateador: `ruff check` (reglas `E,F,W,I,B,UP,S,DJ,SIM,PL,RUF`) y `ruff format --check`; tipos con `mypy` (`django-stubs`, `djangorestframework-stubs`); dependencias entre capas y apps con `import-linter` (`lint-imports`, contratos en `pyproject.toml`: `domain` sin Django, apps según el grafo de `docs/ARCHITECTURE.md`) → comando `lint`.
- Seguridad / dependencias: `pip-audit` (CVE en dependencias), `ruff check --select S` (reglas de seguridad tipo bandit) y `python manage.py check --deploy` con `config.settings.production` → comando `security_scan`.
- Además, en `build`: `python manage.py check` y `python manage.py makemigrations --check --dry-run` (falla si un cambio de modelos no tiene migración).
