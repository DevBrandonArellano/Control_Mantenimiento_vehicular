# Architecture Decision Records

> **Quién escribe qué**
> - `software-architect` redacta los ADR con `- Estado: PROPOSED`.
> - Solo `scripts/approve.sh ADR-NNN "<motivo>"` los pasa a `ACCEPTED`, y eso exige tu aprobación. El hook bloquea cualquier otro intento.
> - Un ADR aceptado no se edita: se reemplaza con otro ADR (`- Estado: SUPERSEDED por ADR-NNN` lo añade software-architect con la aprobación del nuevo).
> - Cuando haya más de 20 ADR, se mueven a `docs/decisions/ADR-NNN.md` y este archivo queda como índice.
>
> **Formato** (lo leen los scripts):
>
> ```
> ## ADR-NNN: Título
> - Estado: PROPOSED | ACCEPTED (fecha) | SUPERSEDED por ADR-NNN | REJECTED
> - Fecha: YYYY-MM-DD
> - Tarea: TASK-NNN (si aplica)
> ### Contexto
> ### Decisión
> ### Alternativas consideradas
> ### Consecuencias
> ```
>
> `ADR-001` está reservado para la decisión de stack (skill `stack-setup`).

## ADR-001: Stack del proyecto
- Estado: ACCEPTED (2026-11-25)
- Fecha: 2026-11-16
- Tarea: TASK-001

### Contexto
- El usuario fija el stack en la especificación (`docs/SPEC_ORIGINAL.md` §2) y en `docs/PROJECT.md` → Stack: Python + Django + Django REST Framework con arquitectura modular por aplicaciones; PostgreSQL; React + TypeScript + Vite + Tailwind CSS; Docker + Docker Compose con contenedores independientes para frontend, backend y base de datos, volúmenes y `.env`; un servicio de tareas programadas para notificaciones y procesos automáticos ("puedes utilizar Celery y Redis cuando sea necesario"). No fija versiones.
- Restricciones que condicionan la elección: despliegue local en un servidor de la empresa; integridad de la información como prioridad (§17.8); seguridad (§13); alertas automáticas sin duplicados y arquitectura preparada para correo y WhatsApp (§9); auditoría desde la Fase 3 y núcleo del motor de alertas en la Fase 4 (`CHANGE:roadmap-c1-c3`); desarrollo en Windows 11 con Git Bash; la programación la hace un modelo económico, por lo que conviene tecnología muy documentada.
- Este ADR elige versiones, herramientas de soporte y la opción de tareas programadas. La arquitectura que lo usa está en `docs/ARCHITECTURE.md`; las reglas por área, en `.claude/rules/stack/`.

### Decisión
**Tecnologías y versiones** (verificadas el 2026-11-16; la versión de parche exacta la fija el lockfile en la Fase 2):
| Área | Tecnología | Versión | Soporte y licencia | Fuente |
|---|---|---|---|---|
| Lenguaje backend | Python | 3.14.x (imagen `python:3.14-slim-trixie`, hoy 3.14.10) | corrección de errores; fin de vida 2030-10; PSF | [devguide.python.org/versions](https://devguide.python.org/versions/), [hub.docker.com/_/python](https://hub.docker.com/_/python) |
| Framework | Django | 6.1.x (hoy 6.1.3); migración planificada a 6.2 LTS (abril de 2027) | soporte principal hasta abril de 2027, seguridad hasta diciembre de 2027; BSD-3 | [djangoproject.com/download](https://www.djangoproject.com/download/), [FAQ de instalación 6.1](https://docs.djangoproject.com/en/6.1/faq/install/) (Python 3.12–3.15) |
| API | Django REST Framework | 3.18.x (hoy 3.18.3, 2026-10-06) | soporta Django 5.2, 6.0 y 6.1; BSD-3 | [pypi.org/project/djangorestframework](https://pypi.org/project/djangorestframework/) |
| Base de datos | PostgreSQL | 18.x (hoy 18.7, imagen `postgres:18`) | fin de vida 2030-11-14; licencia PostgreSQL | [postgresql.org/support/versioning](https://www.postgresql.org/support/versioning/) |
| Driver de BD | psycopg | 3.3.x (hoy 3.3.9) | Python 3.10–3.15; LGPL-3.0 | [pypi.org/project/psycopg](https://pypi.org/project/psycopg/) |
| Servidor WSGI | gunicorn | 27.x (hoy 27.0.1) | MIT; los clasificadores llegan a Python 3.13: verificar 3.14 en la Fase 2 | [pypi.org/project/gunicorn](https://pypi.org/project/gunicorn/) |
| Tareas asíncronas y programadas | Celery (worker + beat) | 5.7.x (hoy 5.7.0) | Python 3.10–3.14; BSD-3 | [pypi.org/project/celery](https://pypi.org/project/celery/) |
| Broker | Redis | 8.10.x (hoy 8.10.3, 2026-10-26; imagen `redis:8.10-alpine`) | triple licencia RSALv2 / SSPLv1 / AGPLv3 (ver Consecuencias) | [github.com/redis/redis/releases](https://github.com/redis/redis/releases), [LICENSE.txt](https://github.com/redis/redis/blob/unstable/LICENSE.txt) |
| Cliente Redis | redis-py (vía `celery[redis]`) | 8.x (hoy 8.1.0) | MIT | [pypi.org/project/redis](https://pypi.org/project/redis/) |
| Proxy y estáticos | nginx | 1.30.x estable (hoy 1.30.6; imagen `nginx:1.30-alpine`) | BSD-2 | [nginx.org/en/download.html](https://nginx.org/en/download.html) |
| Lenguaje frontend | TypeScript | 6.0.x | Apache-2.0. La última es 7.0.2 (compilador nativo), pero `typescript-eslint` soporta `>=4.8.4 <6.1.0` | [npm typescript](https://registry.npmjs.org/typescript/latest), [typescript-eslint: versiones](https://typescript-eslint.io/users/dependency-versions/) |
| UI | React | 19.x (hoy 19.3.1) | MIT | [npm react](https://registry.npmjs.org/react/latest) |
| Empaquetador | Vite | 8.x (hoy 8.3.8; exige Node `^20.19 \|\| >=22.12`) | MIT | [npm vite](https://registry.npmjs.org/vite/latest) |
| Estilos | Tailwind CSS (+ `@tailwindcss/vite`) | 4.x (hoy 4.3.5) | MIT | [npm tailwindcss](https://registry.npmjs.org/tailwindcss/latest) |
| Runtime de construcción | Node.js | 26 LTS "Lithium" (hoy 26.13.1; imagen `node:26-alpine`, solo construcción y pruebas) | LTS; MIT | [nodejs.org: releases](https://nodejs.org/en/about/previous-releases) |
| Orquestación | Docker Engine + Docker Compose v2 | la versión instalada en el servidor (mínimo con `docker compose run --build`, Compose ≥ 2.13) | Apache-2.0 | — |
| Gestor de paquetes Python | uv | 0.13.x (hoy 0.13.8) | MIT / Apache-2.0 | [pypi.org/project/uv](https://pypi.org/project/uv/) |
| Gestor de paquetes JS | npm (incluido en Node) | el de Node 26 | Artistic-2.0 | — |

**Tareas programadas: Celery + Redis.** Un contenedor `worker` (Celery) y un único `scheduler` (Celery beat) con Redis como broker. El estado de negocio (alertas, bandeja de notificaciones) vive en PostgreSQL; Redis solo transporta tareas y la evaluación periódica reconcilia cualquier tarea perdida (`docs/ARCHITECTURE.md` §Estrategia de alertas). La programación de beat es estática en la configuración; `django-celery-beat` solo si el usuario pide cambiar frecuencias desde la aplicación (P23), con otro ADR.

**Dependencias de producción propuestas** (aprobar este ADR las aprueba; cualquier otra necesita aprobación aparte, `security-policy.md`):
- Backend: `Django`, `djangorestframework`, `psycopg`, `gunicorn`, `celery[redis]`, `argon2-cffi` 25.x (MIT; hash Argon2 de contraseñas), `django-filter` 26.x (BSD; soporta Django 6.1; filtros de listados), `Pillow` (HPND; última estable, 12.x o 13.0; validación y redimensionado de fotos).
- Frontend: `react`, `react-dom`, `react-router` 8.x (hoy 8.5.1, MIT), `@tanstack/react-query` 5.x (hoy 5.107.1, MIT; estado de servidor), `react-hook-form` 7.x (hoy 7.92.0, MIT; formularios).
- Gráficos y calendario no se eligen ahora: se proponen con su ADR en la fase que los use (calendario de mantenimientos, dashboard gerencial).

**Herramientas de desarrollo** (no van a producción; versiones fijadas en los lockfiles en la Fase 2): pytest 9.x (hoy 9.2.0), pytest-django, factory_boy, time-machine, pytest-cov, openapi-core, ruff, mypy + django-stubs + djangorestframework-stubs, import-linter, pip-audit; Vitest 5.x (hoy 5.1.0) + `@vitest/coverage-v8` (proveedor de cobertura; misma versión que Vitest, hoy 5.1.1, MIT, [npm](https://registry.npmjs.org/@vitest/coverage-v8/latest)), Testing Library, jsdom, MSW, ESLint (hoy 10.15.0; 9.x si algún plugin aún no soporta 10) + typescript-eslint + eslint-plugin-react-hooks + eslint-plugin-jsx-a11y + `eslint-config-prettier` 10.x (hoy 10.1.8, MIT, [npm](https://registry.npmjs.org/eslint-config-prettier/latest); desactiva las reglas de ESLint que chocan con Prettier), Prettier + prettier-plugin-tailwindcss, openapi-typescript; gitleaks 8.30.x (imagen Docker `zricethezav/gitleaks` con etiqueta fijada, hoy `v8.30.1`, del 2026-03-21; MIT; [releases](https://github.com/gitleaks/gitleaks/releases). El ritmo de publicación bajó en 2026 y su autor publicó un sucesor; se revisa en la Fase 2 junto con las demás versiones).

**Decisiones de diseño ligadas al stack**:
- Autenticación por **sesión de Django** con cookie `HttpOnly` y CSRF, SPA servida en el mismo origen por nginx (sin CORS). Backends de autenticación adicionales (directorio corporativo, OIDC, segundo factor) se añaden si el usuario los pide (P25).
- **Contrato primero**: `docs/api/openapi.yaml`, escrito por api-architect, es la única definición de la API. El backend la implementa y las pruebas de integración validan las respuestas contra ella (`openapi-core`); el frontend genera sus tipos con `openapi-typescript`. No se genera un segundo esquema desde el código.
- **ORM de Django directamente en servicios y selectores**, sin capa de repositorios; el dominio puro (`domain`) no importa Django y la infraestructura externa (correo, WhatsApp, archivos, reloj) se accede por puertos (`Protocol`). Es la lectura de `coding-standards.md` §2 (D) y §4 para Django: el dominio no depende de la BD; los servicios de aplicación usan el ORM como infraestructura. No es una excepción a una regla general; si un revisor lo considerase excepción, este ADR es el que la propone.
- **Comandos de la fábrica** (`factory.config.json → commands`), ejecutados desde la raíz del worktree con Docker Compose: `build` (imágenes de producción + `manage.py check` + `makemigrations --check`), `test_unit` (pytest y Vitest), `test_integration` (servicio `integration-tests`), `lint` (Compose, ruff, mypy, import-linter, ESLint, Prettier, tsc) y `security_scan` (pip-audit, reglas S de ruff, `check --deploy`, `npm audit`, gitleaks). Todos empiezan por `infra/scripts/ensure-env.sh`, que crea un `.env` de desarrollo con secretos aleatorios si falta.

### Alternativas consideradas
- **Tareas programadas**:
  - *Celery + Redis* (elegida): la nombra el usuario; programación periódica y tareas asíncronas con reintentos en una sola herramienta; la más documentada (menos errores de implementación). Coste: tres contenedores más (`worker`, `scheduler`, `broker`) y la configuración de Celery.
  - *Contenedor con cron (p. ej. supercronic) que ejecuta comandos de gestión de Django + bandeja de salida en PostgreSQL*: el más simple (sin broker), pero obliga a escribir a mano bloqueos, reintentos y encolado bajo demanda, que se vuelven necesarios con correo y WhatsApp. Coste a medio plazo mayor que Celery.
  - *Cola sobre PostgreSQL (Procrastinate, o el marco de tareas de Django 6 con un backend de terceros)*: sin Redis y con encolado transaccional, pero menos maduro y peor conocido; más riesgo de implementación con un modelo económico. Reconsiderable si Redis resultara un problema operativo.
- **Versión de Django**: *5.2 LTS* (soporte solo de seguridad desde diciembre de 2025 hasta abril de 2028; pasar después a 6.2 LTS supone saltar tres versiones) frente a *6.1* (elegida: soporte principal vigente; el paso a 6.2 LTS en abril de 2027 es una sola versión). *6.0* se descarta: su soporte termina en abril de 2027.
- **Versión de Python**: *3.13* (solo seguridad) y *3.15* (publicada el 2026-10-09; soporte de bibliotecas aún incompleto: Celery declara hasta 3.14) frente a *3.14* (elegida).
- **PostgreSQL**: *17* (fin de vida 2029) frente a *18* (elegida, fin de vida 2030; Django 6.1 lo soporta).
- **Broker**: *Redis 8.10* (elegido, el que nombra el usuario) frente a *Valkey* (bifurcación BSD-3 de la Linux Foundation, compatible con el protocolo; sustituto sin cambio de código si la licencia de Redis no fuese aceptable) y *RabbitMQ* (más pesado de operar para este volumen).
- **TypeScript**: *7.0* (compilador nativo, más rápido) frente a *6.0* (elegida: `typescript-eslint` aún no soporta ≥ 6.1). Se revisa con un ADR cuando haya soporte.
- **Node.js**: *24 LTS* (mantenimiento) frente a *26 LTS* (elegida, LTS activo). Solo se usa para construir.
- **Autenticación**: *JWT (simplejwt)* frente a *sesión de Django* (elegida): con la SPA en el mismo origen, la sesión con cookie `HttpOnly` evita guardar tokens en el navegador, aporta CSRF y caducidad del lado del servidor (§13 "gestión de sesiones") y no añade dependencias.
- **Documentación de la API**: *drf-spectacular* (genera el esquema desde el código; hoy declara hasta Django 6.0) frente a *contrato escrito a mano y validado por pruebas* (elegida): una sola fuente de verdad, coherente con la regla 2 de la fábrica.
- **Gestor de paquetes Python**: *pip + pip-tools* o *Poetry* frente a *uv* (elegida: lockfile multiplataforma, rápido, un solo binario). **JS**: *pnpm* frente a *npm* (elegida: viene con Node; KISS).
- **Capa de repositorios sobre el ORM**: descartada (KISS); el ORM de Django ya abstrae la base y la capa duplicaría código sin un segundo motor previsto.
- **Formularios**: *react-hook-form + zod* frente a *react-hook-form solo* (elegida): la validación del cliente es solo de forma y las reglas viven en el backend; zod duplicaría reglas.

### Consecuencias
- Positivas: tecnologías con soporte vigente hasta 2027–2030; pila documentada y conocida; integridad y transacciones en PostgreSQL; un solo origen y sesión de Django simplifican la seguridad; el motor de alertas y los canales crecen por extensión.
- Negativas y costes: seis contenedores en producción (`proxy`, `backend`, `worker`, `scheduler`, `db`, `broker`); Django 6.1 obliga a una tarea de actualización a 6.2 LTS en 2027; los comandos de la fábrica tardan más al correr en Docker; `pip-audit` y `npm audit` necesitan salida a internet desde el equipo de desarrollo.
- Licencia de Redis 8: uso interno sin modificar ni ofrecer Redis como servicio a terceros; con la opción AGPLv3 no hay obligación adicional en ese uso. Si el área legal de la empresa no lo acepta, se cambia a Valkey sin cambiar código.
- Mientras no exista la infraestructura (hasta la Fase 2), los cinco comandos fallan (`infra/scripts/ensure-env.sh` no existe) y dan FAIL, no un falso PASS. Las tareas de la Fase 1 son de documentación y su política de riesgo no exige build ni pruebas. La Fase 2 deja los cinco comandos en verde como criterio de salida.
- Reparto de rutas: `src/backend/apps/*/models*` y `migrations/` son de database-engineer; el resto de `src/backend/` de backend-developer. El permiso de escritura de backend-developer (`src/backend/*`) incluye esas rutas, así que TASK-001 añade `agents.backend-developer.deny: ["@database"]` en `factory.config.json`; entra en vigor cuando el usuario apruebe la integración de TASK-001.
- Sin excepciones a las reglas generales.
- Requiere tu aprobación: este ADR (stack, versiones y dependencias de producción listadas) y la integración de TASK-001 (reglas de stack y `factory.config.json`).
