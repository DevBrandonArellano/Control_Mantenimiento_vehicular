<!-- capturado por capture-report.sh · 2026-11-16 13:52:23 · evento=PostToolUse · agent_id=a9a42443daa2fd659 -->
TASK-001 está terminada. Las reglas de stack, `factory.config.json` y `docs/ARCHITECTURE.md` están en el commit `9fd8812` del worktree. ADR-001 está escrito en `docs/DECISIONS.md` del checkout principal con `- Estado: PROPOSED` y sin commit (lo guarda technical-lead). `check-factory.sh` en el worktree da 528 comprobaciones correctas, 0 errores y 1 aviso, el esperado: "hay reglas de stack sin ADR-001 aprobado".

Docker no está en el PATH de Git Bash en esta máquina (`docker: command not found`). Los cinco comandos configurados lo necesitan, así que hay que instalar Docker Desktop o ponerlo en el PATH antes de la Fase 2. Ningún hook ni diálogo me denegó nada.

## Resumen de una pantalla

**Tecnologías y versiones** (verificadas el 2026-11-16; el parche exacto lo fija el lockfile en la Fase 2):
| Área | Versión | Motivo |
|---|---|---|
| Python | 3.14.x | La 3.15 es demasiado nueva: Celery declara soporte hasta la 3.14 |
| Django | 6.1.x | Soporte principal hasta abril de 2027. Se planifica la migración a 6.2 LTS (abril de 2027). La 5.2 LTS ya solo recibe parches de seguridad |
| Django REST Framework | 3.18.x | Soporta Django 5.2, 6.0 y 6.1 |
| PostgreSQL | 18.x | Fin de vida 2030-11 |
| Driver y servidor | psycopg 3.3, gunicorn 27 | — |
| Tareas programadas | Celery 5.7 (worker + beat) con Redis 8.10 como broker | Decidido en el ADR frente a cron con comandos de gestión y frente a Procrastinate |
| Proxy | nginx 1.30 | Sirve la SPA y hace de proxy inverso |
| Frontend | React 19, TypeScript 6.0, Vite 8, Tailwind 4 | No uso TypeScript 7 porque typescript-eslint solo soporta versiones anteriores a la 6.1 |
| Node | 26 LTS | Solo para construir y probar |
| Gestores de paquetes | uv 0.13, npm | — |

- **Dependencias de producción propuestas** (aprobar el ADR las aprueba):
  - Backend: argon2-cffi, django-filter y Pillow.
  - Frontend: react-router 8, @tanstack/react-query 5 y react-hook-form 7.
  - Gráficos y calendario se eligen con su propio ADR cuando llegue su fase.

**Estructura de directorios**
- `src/backend/` con 14 apps: `core`, `audit`, `users`, `catalogs`, `alerts`, `notifications`, `vehicles`, `vehicle_documents`, `drivers`, `maintenance`, `tires`, `inspections`, `assignments`, `reports`.
- `src/frontend/src/`: `app`, `layouts`, `modules/<módulo>/{pages,components,hooks,api.ts}`, `components`, `hooks`, `services`, `types`, `utils`, `styles`.
- `src/database/` (`initdb`, `scripts`), `infra/` (`docker`, `nginx`, `backup`, `scripts`, `security`), `compose.yaml` y `compose.override.yaml` en la raíz, y `tests/` (`integration`, `business_rules`, `e2e`).
- Diferencias con la sección 15, justificadas en `ARCHITECTURE.md`: apps nuevas `core`, `catalogs` y `vehicle_documents`; `alerts` separada de `notifications`; las páginas viven dentro de cada módulo en lugar de un `src/pages` global.
- **Reparto con Django**: `apps/*/models.py`, `apps/*/models/` y `apps/*/migrations/` son de database-engineer; el resto de `src/backend/` es de backend-developer.
- **Área de datos**: no hay regla `data.md` porque el proyecto no tiene canalizaciones de datos. Dejé `paths.data` sin cambios.

**Comandos** (se ejecutan desde la raíz del worktree en Git Bash; todos empiezan por `bash infra/scripts/ensure-env.sh`, que creará un `.env` de desarrollo con secretos aleatorios):
| Comando | Qué ejecuta |
|---|---|
| `build` | Construye las imágenes de producción, `manage.py check` y `makemigrations --check --dry-run` |
| `test_unit` | pytest en el contenedor del backend y Vitest en el del frontend |
| `test_integration` | `docker compose --profile test run --rm -T --build integration-tests` |
| `lint` | `compose config`, ruff check y format, mypy, import-linter y `npm run lint` (ESLint, Prettier, tsc) |
| `security_scan` | pip-audit, reglas S de ruff, `check --deploy` con la configuración de producción, `npm audit --audit-level=high` y gitleaks |

- **Antes de la Fase 2**: no existe `infra/scripts/ensure-env.sh`, así que los cinco comandos salen con código 127 y quedan en FAIL, nunca en un PASS falso. Las tareas de la Fase 1 son de documentación y su política de riesgo no exige build ni pruebas.
- pip-audit y npm audit necesitan salida a internet.

**Patrones obligatorios**
- Capas por app: `api` → `services`/`selectors` → `domain` puro, sin Django.
- Grafo de dependencias acíclico entre apps, verificado por import-linter.
- Eventos de dominio que se publican tras el commit.
- Puertos enchufables para correo, WhatsApp, archivos y reloj.
- Motor de alertas con reglas registradas por cada módulo. Deduplicación por `dedup_key` con índice único parcial sobre las alertas abiertas, y bandeja de salida idempotente para las notificaciones.
- Auditoría explícita dentro de la misma transacción, con tabla append-only.
- Anulación lógica, con un disparador que rechaza `DELETE` en las tablas históricas.
- RBAC denegado por defecto, con permiso declarado por vista, alcance por recurso y una meta-prueba que lo vigila.
- Política de elegibilidad de asignación compuesta por comprobaciones activables.
- Contrato primero: el `openapi.yaml` se valida en las pruebas y genera los tipos del frontend.
- Sesión de Django con CSRF y la SPA en el mismo origen.

**Excepciones a reglas generales**: ninguna. El ADR explica una lectura propia de SOLID-D: el ORM se usa directamente en los servicios y el dominio queda puro. Si un revisor lo considera una excepción, el ADR es el que la propone.

**Preguntas para el usuario** (la arquitectura admite cualquier respuesta; ninguna se ha supuesto):
- P18: modo sin conexión para inspecciones. El contrato debe aceptar un UUID generado por el cliente.
- P25: autenticación corporativa, 2FA, acceso desde fuera de la red y TLS con certificado interno.
- P22: envío real de correo y servidor SMTP.
- P23: estados, responsable, frecuencia y resolución de las alertas; si cruzar un umbral mayor escala la misma alerta o crea otra; reapertura de alertas de seguridad.
- P3, P9, P10, P17 y documentos vencidos: qué bloquea una asignación.
- P24: roles fijos o configurables.
- P26: qué operaciones son críticas y retención de la auditoría.
- P28: servidor, RPO/RTO, navegadores y capacidad (P2).
- P12: formatos y tamaño de los adjuntos; si se quitan o se conservan los metadatos EXIF (ubicación) de las fotos.
- WhatsApp necesita salida a internet.
- Si la licencia de Redis 8 es aceptable; la alternativa es Valkey, sin cambiar código.

Fuentes: [djangoproject.com/download](https://www.djangoproject.com/download/) · [FAQ de instalación de Django 6.1](https://docs.djangoproject.com/en/6.1/faq/install/) · [devguide.python.org/versions](https://devguide.python.org/versions/) · [hub.docker.com/_/python](https://hub.docker.com/_/python) · [pypi djangorestframework](https://pypi.org/project/djangorestframework/) · [pypi celery](https://pypi.org/project/celery/) · [releases de Redis](https://github.com/redis/redis/releases) · [licencia de Redis](https://github.com/redis/redis/blob/unstable/LICENSE.txt) · [versiones de PostgreSQL](https://www.postgresql.org/support/versioning/) · [pypi psycopg](https://pypi.org/project/psycopg/) · [pypi gunicorn](https://pypi.org/project/gunicorn/) · [releases de Node.js](https://nodejs.org/en/about/previous-releases) · [npm react](https://registry.npmjs.org/react/latest) · [npm vite](https://registry.npmjs.org/vite/latest) · [npm typescript](https://registry.npmjs.org/typescript/latest) · [versiones de typescript-eslint](https://typescript-eslint.io/users/dependency-versions/) · [npm tailwindcss](https://registry.npmjs.org/tailwindcss/latest) · [descargas de nginx](https://nginx.org/en/download.html) · [pypi uv](https://pypi.org/project/uv/) · [pypi pytest](https://pypi.org/project/pytest/) · [pypi django-filter](https://pypi.org/project/django-filter/) · [pypi argon2-cffi](https://pypi.org/project/argon2-cffi/) · [notas de Pillow 12.3.0](https://pillow.readthedocs.io/en/stable/releasenotes/12.3.0.html) · [pypi drf-spectacular](https://pypi.org/project/drf-spectacular/) · [noticias de TypeScript 6.0](https://socket.dev/blog/typescript-6-0-released-final-javascript-based-version)

## INFORME
TASK-ID: TASK-001
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\backend.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\frontend.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\infra.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\testing.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\factory.config.json (solo commands y paths)
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\docs\ARCHITECTURE.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\DECISIONS.md (ADR-001 PROPOSED, sin commit; lo guarda technical-lead)
Comandos ejecutados:
- `git -C .worktrees/TASK-001 add -A && git -C .worktrees/TASK-001 commit -m "TASK-001: reglas de stack, configuración y arquitectura"` → PASS (9fd8812)
- `bash scripts/check-factory.sh` (worktree) → PASS (0 errores, 1 aviso esperado)
- `node -e` para validar el JSON de factory.config.json → PASS
- Lectura de commands y paths con `scripts/lib/common.sh` (cfg y path_matches) → PASS
- `bash infra/scripts/ensure-env.sh && docker compose config --quiet` → FAIL esperado (exit 127: el script no existe hasta la Fase 2; además docker no está en el PATH)
Hallazgos:
- [MINOR] factory.config.json:63 — `agents.backend-developer.write` (`@backend` = `src/backend/*`) incluye los modelos y migraciones de database-engineer; propongo añadir `"deny": ["src/backend/apps/*/models.py", "src/backend/apps/*/models/*", "src/backend/apps/*/migrations/*"]` (clave fuera de mi encargo; requiere aprobación del usuario) → technical-lead
- [MINOR] entorno de desarrollo — `docker` no está en el PATH de Git Bash; los cinco comandos lo necesitan → devops-engineer (Fase 2) / usuario
- [MINOR] docs/DECISIONS.md ADR-001 — no pude confirmar el parche exacto de TypeScript 6.0.x ni el de Pillow, y los clasificadores de gunicorn 27 llegan a Python 3.13; se verifican al crear los lockfiles en la Fase 2 → devops-engineer / backend-developer
Pendientes:
- Aprobación del usuario: `approve.sh ADR-001` (stack, versiones y dependencias de producción) y la integración de TASK-001 (reglas de stack y factory.config.json)
- Revisión de code-reviewer y documentation-engineer (política R3 de tipo docs)
- Respuestas del usuario a P2, P3, P9, P10, P12, P17, P18, P22, P23, P24, P25, P26 y P28; licencia de Redis 8 o cambio a Valkey; salida a internet para WhatsApp
- Fase 2: crear infra/scripts/ensure-env.sh, compose.yaml, compose.override.yaml (servicios integration-tests y secret-scan) y los Dockerfiles, y dejar los cinco comandos en verde
