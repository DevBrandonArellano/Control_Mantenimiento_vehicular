# Architecture

> **Quién escribe qué**: `software-architect`. Los patrones listados aquí son obligatorios para todos los agentes (las reglas de stack los enlazan). Cambiar la arquitectura exige un ADR aprobado por ti.

> **Estado**: propuesta de TASK-001 (2026-11-16), pendiente de aprobación junto con `ADR-001`. Entregables 7 a 10 de la Fase 1 (diagrama de arquitectura, estructura de carpetas, estrategia de alertas, riesgos). Lo marcado **(pendiente Pnn)** depende de una pregunta abierta del usuario (informe de requirements-analyst, P1 a P28) y no se da por resuelto.
> **Fuera de este documento**: el modelo de datos detallado (`docs/database/`, database-engineer, TASK-004), el contrato de la API (`docs/api/openapi.yaml`, api-architect) y los flujos de interfaz (`docs/ux/`). Las tecnologías y versiones están en `docs/DECISIONS.md` → ADR-001; las reglas por tecnología, en `.claude/rules/stack/`.

## Visión general
**Monolito modular**: un backend Django con una app por área de negocio, una SPA React servida como estáticos y una base PostgreSQL única, más un worker y un planificador Celery para los procesos automáticos. Todo se despliega con Docker Compose en un servidor de la empresa (ADR-001).

Por qué así:
- La especificación fija Django, DRF, React y PostgreSQL y una "arquitectura modular por aplicaciones" (§2). Un monolito modular la cumple con el menor coste operativo para una flota de una planta: un despliegue, una base, transacciones ACID entre módulos (integridad como prioridad, §17.8).
- Los módulos tienen fronteras explícitas (servicios, selectores, eventos) para que cada uno cambie por un solo motivo y para que la evolución (correo, WhatsApp, autenticación corporativa, modo sin conexión) entre por extensión, no por reescritura.
- El backend es la única fuente de verdad (§17.7): toda regla de negocio, permiso y cálculo vive en el backend; el frontend presenta.

```mermaid
flowchart LR
  user[Usuario en PC, tablet o teléfono] --> proxy[Proxy nginx + SPA]
  proxy --> api[Backend Django / DRF]
  api --> db[(PostgreSQL)]
  api --> broker[(Redis broker)]
  broker --> worker[Worker Celery]
  scheduler[Planificador Celery beat] --> broker
  worker --> db
```

## Diagrama de arquitectura
Contenedores de Docker Compose y flujos principales. En producción solo `proxy` publica un puerto.

```mermaid
flowchart TB
  subgraph client[Red de la empresa]
    browser[Navegador: PC, tablet o teléfono]
  end

  subgraph compose[Docker Compose - servidor de la empresa]
    subgraph edge[Red pública del proyecto]
      proxy["proxy · nginx 1.30<br/>HTTPS, SPA estática, proxy inverso,<br/>/media/ interno (X-Accel-Redirect)"]
    end
    subgraph internal[Red interna sin puertos publicados]
      backend["backend · gunicorn + Django 6.1 + DRF<br/>API REST /api/v1/, sesión, CSRF, RBAC"]
      worker["worker · Celery 5.7<br/>evaluación de alertas, envío de notificaciones"]
      scheduler["scheduler · Celery beat<br/>evaluaciones periódicas (una sola instancia)"]
      broker[("broker · Redis 8.10<br/>cola de tareas, sin estado de negocio")]
      db[("db · PostgreSQL 18<br/>datos, alertas, auditoría, salida de notificaciones")]
    end
    vol_pg[["volumen pgdata"]]
    vol_media[["volumen media<br/>adjuntos y fotos"]]
    vol_bk[["volumen backups"]]
  end

  smtp["Servidor SMTP corporativo<br/>(pendiente P22)"]
  wa["Proveedor WhatsApp<br/>(futuro, no implementado)"]

  browser -- "HTTPS (TLS pendiente P25)" --> proxy
  proxy -- "/api/* HTTP" --> backend
  proxy -. "lee archivo autorizado" .-> vol_media
  backend -- "SQL" --> db
  backend -- "encola tareas tras commit" --> broker
  backend -- "escribe y valida archivos" --> vol_media
  scheduler -- "tareas programadas" --> broker
  broker -- "entrega tareas" --> worker
  worker -- "SQL" --> db
  worker -- "lee archivos" --> vol_media
  worker -. "canal correo (Fase 7, si se aprueba)" .-> smtp
  worker -. "canal WhatsApp (futuro)" .-> wa
  db --- vol_pg
  backup["infra/backup/backup.sh<br/>pg_dump + archivo de media"] -.-> db
  backup -.-> vol_media
  backup -.-> vol_bk
```

Flujos:
1. **Petición de usuario**: navegador → `proxy` (HTTPS) → `backend` (`/api/v1/`). La SPA y la API comparten origen: cookie de sesión `HttpOnly` + token CSRF, sin CORS.
2. **Archivos** (adjuntos de mantenimiento, fotos de inspección, documentos del vehículo): se suben por la API; el backend valida tipo y tamaño y guarda en el volumen `media` con nombre aleatorio. Para descargar, el backend comprueba el permiso y responde `X-Accel-Redirect`; nginx entrega el archivo desde una ubicación `internal`. Nunca hay URL pública de `media`.
3. **Procesos automáticos**: tras confirmar una transacción, el backend encola tareas en `broker`; `scheduler` encola las evaluaciones periódicas; `worker` las ejecuta contra `db`. Redis no guarda estado de negocio: si se pierde una tarea, la siguiente evaluación periódica la recupera (ver §Estrategia de alertas).
4. **Respaldo**: `infra/backup/backup.sh` vuelca la base y archiva `media` en el volumen `backups` (y, según P28, fuera del servidor).

## Módulos
### Backend (`src/backend/apps/`)
| Módulo | Responsabilidad | Ruta | Depende de | Agente dueño |
|---|---|---|---|---|
| core | Núcleo técnico sin negocio: errores tipados, reloj, contexto de petición (usuario, IP, `request_id`), eventos, permisos base, paginación, almacenamiento de archivos | `apps/core` | — | backend-developer (modelos abstractos: database-engineer) |
| audit | Registro de auditoría append-only: servicio de escritura (Fase 3) y consulta (Fase 7) | `apps/audit` | core | backend-developer / database-engineer |
| users | Usuarios, roles (grupos de Django), permisos, autenticación, sesión, `/me` | `apps/users` | core, audit | backend-developer / database-engineer |
| catalogs | Catálogos configurables (marcas, modelos, talleres, categorías de licencia y los que se definan) | `apps/catalogs` | core, audit, users | backend-developer / database-engineer |
| alerts | Motor de alertas: registro de reglas, evaluación, deduplicación, ciclo de vida, configuración de umbrales | `apps/alerts` | core, audit, users | backend-developer / database-engineer |
| notifications | Centro de notificaciones y canales enchufables (aplicación; correo y WhatsApp preparados) | `apps/notifications` | core, users, alerts | backend-developer / database-engineer |
| vehicles | Vehículos, estados operativos, historial de kilometraje y su corrección auditada | `apps/vehicles` | core, audit, users, catalogs, alerts | backend-developer / database-engineer |
| vehicle_documents | Matrícula, revisión técnica vehicular, SOAT y vencimientos (detalle pendiente) | `apps/vehicle_documents` | vehicles + niveles inferiores | backend-developer / database-engineer |
| drivers | Conductores, licencias, renovaciones y vencimientos | `apps/drivers` | core, audit, users, catalogs, alerts | backend-developer / database-engineer |
| maintenance | Planes preventivos, mantenimientos preventivos y correctivos, repuestos, costos, garantías | `apps/maintenance` | vehicles + niveles inferiores | backend-developer / database-engineer |
| tires | Llantas, posiciones, montaje, rotación, reparación, retiro, vida útil | `apps/tires` | vehicles + niveles inferiores | backend-developer / database-engineer |
| inspections | Plantillas configurables, inspección semanal, resultados por elemento, fotos, novedades | `apps/inspections` | vehicles + niveles inferiores | backend-developer / database-engineer |
| assignments | Entrega, devolución, historial de uso, política de elegibilidad | `apps/assignments` | vehicles, drivers, inspections (y maintenance, vehicle_documents si el usuario lo decide) | backend-developer / database-engineer |
| reports | Dashboard, indicadores, reportes de costos (solo lectura) | `apps/reports` | selectores de todos los módulos | backend-developer |

"backend-developer / database-engineer": `models` y `migrations` de la app son de database-engineer; el resto, de backend-developer (`.claude/rules/stack/backend.md` §2).

### Frontend (`src/frontend/src/modules/`)
Un módulo por funcionalidad, alineado con el backend: `auth`, `dashboard`, `vehicles`, `vehicle-documents`, `drivers`, `maintenance`, `tires`, `inspections`, `assignments`, `alerts` (centro de notificaciones), `reports`, `users`, `audit`, `catalogs`. Dueño: frontend-developer. Cada módulo se crea en la fase que lo implementa.

### Infraestructura y pruebas
| Componente | Ruta | Dueño |
|---|---|---|
| Compose, Dockerfiles, nginx, respaldo, scripts | `compose*.yaml`, `infra/` | devops-engineer |
| Roles y extensiones de PostgreSQL | `src/database/initdb/` | database-engineer |
| Pruebas de integración, contrato y reglas de negocio | `tests/` | qa-automation, integration-engineer |

## Reglas de dependencia entre módulos
**Dentro de cada app** (capas): `api` → `services` / `selectors` → `domain`. `models` es el esquema que usan `services` y `selectors`.
- `domain` no importa Django, DRF ni Celery: funciones y dataclasses puras.
- `api` no contiene reglas de negocio ni accede al ORM salvo a través de `selectors` y `services`.
- `tasks` y `handlers` son delgados: delegan en `services`.

**Entre apps** (grafo acíclico, de abajo arriba):

```mermaid
flowchart BT
  core --> audit
  audit --> users
  users --> catalogs
  users --> alerts
  alerts --> notifications
  catalogs --> vehicles
  alerts --> vehicles
  catalogs --> drivers
  alerts --> drivers
  vehicles --> vehicle_documents
  vehicles --> maintenance
  vehicles --> tires
  vehicles --> inspections
  vehicles --> assignments
  drivers --> assignments
  inspections --> assignments
  assignments --> reports
  maintenance --> reports
  tires --> reports
  vehicle_documents --> reports
  notifications --> reports
```
(La flecha va del módulo inferior al que puede depender de él.)

1. Un módulo solo importa de módulos de nivel inferior, y solo sus `services`, `selectors`, `events` y la API pública de `alerts`/`core`. Nunca importa `models` de otra app para consultar; las FK usan la referencia `"app.Model"`.
2. Los módulos del mismo nivel (`vehicle_documents`, `drivers`, `maintenance`, `tires`, `inspections`) son independientes entre sí. Si el usuario decide vincular defectos de inspección con mantenimiento (Fase 5), la dirección se fija en un ADR.
3. `alerts` es un motor genérico: no conoce los dominios. Cada módulo registra sus reglas de alerta en `alerts` y le pide evaluar (llamada hacia abajo). Así se añade un tipo de alerta sin editar el motor.
4. Los eventos de dominio de un módulo solo los consumen el propio módulo o módulos superiores. Lo que un módulo superior necesita que ocurra en uno inferior lo hace llamando a su servicio (p. ej. `assignments` llama a `vehicles.services.record_odometer_reading` al recibir un vehículo).
5. `audit` está debajo de `users`: guarda al actor con una FK a `AUTH_USER_MODEL` (referencia por configuración, sin importar `users`).
6. `reports` está arriba del todo y nadie depende de él.
7. Frontend: un módulo importa de otro solo por su `index.ts`; `components/`, `hooks/`, `services/` y `utils/` no importan de `modules/`.

Se hace cumplir con `import-linter` (backend) y `no-restricted-imports` de ESLint (frontend), dentro del comando `lint`.

## Patrones obligatorios
| Patrón | Dónde aplica | Motivo |
|---|---|---|
| Servicios de aplicación (casos de uso) con `transaction.atomic()` | `apps/*/services` | Un solo lugar por operación para validar, escribir, auditar y publicar; transacciones (§13) |
| Selectores de lectura | `apps/*/selectors` | Frontera de lectura entre módulos; querysets acotados al usuario (anti-IDOR) |
| Dominio puro | `apps/*/domain` | Reglas probables sin BD; la lógica no conoce HTTP ni BD (coding-standards §4) |
| Puertos e implementaciones enchufables (`Protocol`) | correo, WhatsApp, almacenamiento, reloj, autenticación externa | Inversión de dependencias; canales futuros sin tocar el dominio |
| Eventos de dominio tras commit | `apps/*/events`, `core.events` | Desacoplar efectos (alertas, notificaciones) sin efectos fantasma si la transacción se revierte |
| Motor de alertas con reglas registradas (estrategia) | `apps/alerts`, `apps/*/rules.py` | Nuevos tipos sin editar el motor (abierto/cerrado) |
| Deduplicación por clave + índice único parcial | alertas, notificaciones | Sin alertas ni envíos duplicados para el mismo evento (§9) |
| Bandeja de salida (outbox) de notificaciones | `apps/notifications` | Envío idempotente y reintentable, separado de la transacción de negocio |
| Auditoría explícita en la misma transacción | servicios de operaciones críticas | Valores anteriores y nuevos, actor, IP (§12) |
| Anulación lógica | entidades históricas | No borrar historial (§12) |
| RBAC denegado por defecto + permiso por vista + alcance por recurso | `apps/*/api` | Permisos verificados en el backend (§11) |
| Política de elegibilidad compuesta | `apps/assignments/domain` | Las reglas de seguridad de asignación (pendientes P3, P9, P10, P17) se añaden como comprobaciones sin reestructurar |
| Errores tipados + manejador central | `apps/core/errors`, `EXCEPTION_HANDLER` | Manejo centralizado de errores (§13) sin filtrar detalles |
| Contrato primero | `docs/api/openapi.yaml` → backend, `api.gen.ts`, pruebas de contrato | Una sola definición de la API; frontend y backend no divergen |
| Configuración por entorno | `config/settings`, `.env` | Secretos fuera del código; misma imagen en todos los entornos |

## Estructura de carpetas
```
/                                   raíz del repositorio
  compose.yaml                      pila base / producción (devops-engineer)
  compose.override.yaml             desarrollo y pruebas, perfiles test y tools (devops-engineer)
  .env.example                      variables documentadas, sin secretos
  src/
    backend/                        Django (backend-developer; models/ y migrations/: database-engineer)
      manage.py  pyproject.toml  uv.lock
      config/                       settings por entorno, urls, wsgi, celery
      apps/
        core/ audit/ users/ catalogs/ alerts/ notifications/
        vehicles/ vehicle_documents/ drivers/ maintenance/ tires/ inspections/
        assignments/ reports/
    frontend/                       React + Vite (frontend-developer)
      src/
        app/ layouts/ modules/ components/ hooks/ services/ types/ utils/ styles/
    database/                       database-engineer
      initdb/                       roles y extensiones de PostgreSQL
      scripts/                      verificación de integridad
  infra/                            devops-engineer
    docker/                         backend.Dockerfile, frontend.Dockerfile (+ .dockerignore)
    nginx/                          proxy, SPA, /media interno, TLS
    backup/                         backup.sh, restore.sh, verify.sh
    scripts/                        ensure-env.sh y utilidades
    security/                       configuración de gitleaks
  tests/                            qa-automation, integration-engineer
    integration/                    API + contrato (incluye smoke/ de la Fase 2)
    business_rules/                 escenarios de reglas de negocio
    e2e/                            Playwright (Fase 8)
  docs/                             documentación (cada documento con su dueño)
```
El árbol detallado de cada área está en su regla de stack (`.claude/rules/stack/*.md` §2) y coincide con `factory.config.json → paths`.

**Diferencias con la estructura sugerida (especificación §15) y su justificación**:
| Cambio | Justificación |
|---|---|
| Código en `src/backend/` y `src/frontend/` (no en la raíz) | Rutas por área de la fábrica (`factory.config.json → paths`): cada agente escribe solo en la suya |
| `apps/core` añadida | Núcleo técnico compartido (errores, reloj, eventos, contexto, archivos) para no duplicarlo en cada app (DRY) |
| `apps/catalogs` añadida | La especificación pide "configuración de catálogos" (§11) sin módulo propio; agruparlos evita repartirlos entre apps |
| `apps/vehicle_documents` añadida | Documentación legal del vehículo entra al alcance por decisión del usuario (2026-11-16); tiene vencimientos y alertas propios |
| `apps/notifications` se divide en `alerts` + `notifications` | Motivos de cambio distintos: las reglas de alerta cambian con el negocio; los canales, con las integraciones (responsabilidad única) |
| Frontend: sin `src/pages` de primer nivel; páginas en `modules/<module>/pages` | Cada funcionalidad queda junta (páginas, componentes, hooks y API); `pages` global mezclaría módulos |
| Frontend: `src/app` y `src/styles` añadidas | Arranque (router, proveedores, guardas) y entrada de Tailwind con lugar propio |
| Las demás carpetas sugeridas se conservan con el mismo nombre | `vehicles`, `drivers`, `maintenance`, `tires`, `inspections`, `assignments`, `users`, `audit`, `reports`; `components`, `modules`, `services`, `hooks`, `types`, `layouts`, `utils` |

## Estrategia de alertas automáticas
Fases (ROADMAP aprobado, `CHANGE:roadmap-c1-c3`): el **núcleo del motor** (entidad de alerta, evaluación por evento y programada, tipos y prioridades de la especificación, visualización en la aplicación) llega en la **Fase 4** con las alertas por kilometraje como primer uso. Envío por correo, destinatarios, escalamiento y el resto de tipos llegan en la **Fase 7** reutilizando el mismo motor.

### Componentes
- **`AlertRule`** (estrategia): una por tipo de alerta, en el `rules.py` del módulo dueño. Expone el tipo, cómo encontrar candidatos en una evaluación completa (`scan`) y para un sujeto concreto (`evaluate_subject`). Devuelve **candidatos** (`AlertCandidate`: tipo, sujeto, clave de deduplicación, prioridad, descripción, datos del cálculo); no escribe alertas.
- **Registro de reglas** en `alerts` (los módulos registran sus reglas en `AppConfig.ready()`).
- **Servicio de evaluación** (`alerts.services`): reconcilia candidatos con las alertas existentes (crear, actualizar, escalar, resolver) dentro de una transacción y publica `AlertRaised`, `AlertEscalated`, `AlertResolved`.
- **Configuración por tipo** (tabla editable por el Administrador del sistema, con auditoría): activado, umbrales, prioridad por umbral, antelaciones, responsable por defecto, política de resolución. Los parámetros propios del dominio (intervalos de un plan, vida útil de una llanta) viven en su módulo.

### Tipos de alerta de la especificación (§9)
| Tipo | Módulo dueño | Disparo por evento | Disparo periódico | Sujeto | Depende de |
|---|---|---|---|---|---|
| Mantenimiento próximo / vencido | maintenance | kilometraje registrado, mantenimiento cerrado o anulado, plan cambiado | sí (planes por tiempo, P8) | vehículo | P8, P9 |
| Vida útil de llanta próxima a terminar | tires | kilometraje registrado, montaje/rotación/retiro | sí (reconciliación) | llanta (y su vehículo) | P13, P14 |
| Garantía próxima a vencer | maintenance | mantenimiento con garantía registrado; kilometraje si la garantía es por km | sí (por fecha) | vehículo | P12 |
| Licencia próxima a vencer | drivers | licencia registrada o renovada | sí (diaria, por fecha) | conductor | intervalos 6/3/1 mes y al vencer (configurables) |
| Inspección semanal pendiente | inspections | inspección finalizada (cierra la pendiente) | sí (al empezar y durante la semana) | vehículo o conductor | P15, P16 |
| Vehículo fuera de servicio | vehicles | cambio de estado operativo | no | vehículo | P4 |
| Defecto crítico detectado | inspections | inspección finalizada con resultado crítico (inmediato) | no | vehículo | P10 |
| Documentación pendiente | vehicle_documents | documento registrado o renovado | sí (diaria, por fecha) | vehículo | detalle pendiente (PROJECT.md) |

Prioridades: Informativa, Baja, Media, Alta, Crítica (§9). La correspondencia umbral → prioridad es configuración, no código.

### Cómo se evalúan
- **Por evento**: el servicio que cambia un dato relevante llama, con `transaction.on_commit`, a `alerts.services.request_evaluation(subject, alert_types)`, que encola la tarea `alerts.evaluate_subject`. Los defectos críticos se evalúan así, sin esperar a la evaluación periódica.
- **Periódica**: `scheduler` encola `alerts.evaluate_all` (vencimientos por fecha e inspecciones pendientes). Sirve además de **reconciliación**: si se perdió una tarea por evento, la siguiente evaluación periódica produce el mismo resultado. Frecuencia en configuración (`ALERTS_EVALUATION_SCHEDULE`); **propuesta**: cada hora para reconciliación y una pasada diaria temprana en `America/Guayaquil` para vencimientos por fecha **(pendiente P23)**.
- **Sin solapes**: cada pasada periódica toma un bloqueo consultivo de PostgreSQL (`pg_try_advisory_lock`) por tipo; si ya hay una en curso, la nueva termina sin hacer nada.
- **Idempotente**: evaluar dos veces el mismo estado no cambia nada.

```mermaid
sequenceDiagram
  participant S as Servicio del módulo (p. ej. vehicles)
  participant DB as PostgreSQL
  participant B as broker
  participant W as worker
  participant E as alerts.services
  participant N as notifications
  S->>DB: transacción (kilometraje + auditoría)
  DB-->>S: commit
  S->>B: on_commit: evaluate_subject(vehículo, tipos)
  B->>W: tarea
  W->>E: reglas del tipo → candidatos
  E->>DB: upsert por dedup_key (índice único parcial)
  E-->>N: AlertRaised / AlertEscalated (tras commit)
  N->>DB: notificación en bandeja de salida (clave idempotente)
  Note over N: canal en la aplicación (Fase 4), correo (Fase 7 si se aprueba), WhatsApp (futuro)
```

### Cómo se evita duplicar alertas
- **Clave de deduplicación** determinista que identifica *la condición concreta*, no el momento en que se detectó:
  `<tipo>:<tipo_sujeto>:<id_sujeto>:<referencia_de_la_causa>`
  Ejemplos: `maintenance.due:vehicle:42:plan:7:cycle:150000` (ciclo del plan que vence a los 150 000 km) · `tire.wear:tire:88:mount:301` (llanta 88 en su montaje 301) · `driver.license_expiring:driver:5:license:12` (licencia 12) · `inspection.critical_defect:vehicle:42:inspection:900:item:15`.
- **Una sola alerta abierta por clave**: índice único parcial sobre `dedup_key` para los estados abiertos. Lo garantiza la base aunque coincidan una evaluación por evento y una periódica; el servicio hace "crear o actualizar" y trata el conflicto de unicidad como "ya existe".
- **Cruzar un umbral mayor no crea otra alerta**: la alerta existente sube de prioridad (escalamiento) y guarda el historial de niveles; esto sí genera una notificación nueva. **Propuesta** que el usuario debe validar con P23.
- **Las notificaciones también se deduplican**: clave `<id_alerta>:<secuencia_de_cambio>:<destinatario>:<canal>` única en la bandeja de salida; un reintento nunca envía dos veces el mismo aviso.

### Ciclo de vida de una alerta (propuesta, pendiente P23)
```mermaid
stateDiagram-v2
  [*] --> OPEN: la regla detecta la condición
  OPEN --> OPEN: escala prioridad (cruza otro umbral)
  OPEN --> ACKNOWLEDGED: responsable la toma (en atención)
  ACKNOWLEDGED --> RESOLVED: se resuelve (manual o automática)
  OPEN --> RESOLVED: la condición desaparece (resolución automática, si el tipo la permite)
  OPEN --> DISMISSED: descartada con motivo (rol autorizado)
  ACKNOWLEDGED --> DISMISSED: descartada con motivo
  RESOLVED --> [*]
  DISMISSED --> [*]
```
- Cada transición registra actor, fecha y motivo, y queda en la auditoría. La fecha de resolución y el responsable son campos de la alerta (§9).
- **Política de resolución por tipo** (configuración): automática cuando la condición desaparece (p. ej. mantenimiento realizado) o solo manual. **No se asume ninguna**: el motor admite ambas y el usuario decide por tipo (P23).
- **Recurrencia**: si una alerta se cerró y la condición sigue presente en la siguiente evaluación, el motor puede reabrirla o crear una nueva con la misma clave. Para condiciones de seguridad (defecto crítico, licencia vencida) esto es una regla de seguridad operativa y la decide el usuario (P10, P23). **Propuesta**: las alertas de defecto crítico solo se cierran con la liberación autorizada del vehículo.
- **Responsable**: por defecto el rol que fije la configuración del tipo; asignable a una persona **(pendiente P23)**.

### Configuración de umbrales e intervalos
- Ningún umbral está en el código (§17.3, §17.4). Los valores iniciales que la especificación da como tales (llantas 75 %, 90 % y límite; licencias 6, 3 y 1 mes y al vencer) se cargan como configuración inicial editable; los intervalos de mantenimiento los aporta el usuario por plan.
- Cambiar la configuración es una operación crítica: la hace el Administrador del sistema ("configuración de alertas", §11), con validación y auditoría. Tras el cambio se pide una reevaluación del tipo afectado.
- La frecuencia de evaluación es configuración del despliegue (variable de entorno), no de la base, salvo que el usuario pida cambiarla desde la aplicación (P23); en ese caso se añadiría `django-celery-beat` con un ADR.

### Canales de notificación enchufables
- Puerto `NotificationChannel` en `notifications`: `send(message) -> DeliveryResult`. Implementaciones:
  - `InAppChannel`: centro de notificaciones de la aplicación (Fase 4 para alertas visibles; Fase 7 para notificaciones por usuario).
  - `EmailChannel`: backend SMTP de Django, plantillas por tipo, solo si el usuario aprueba el envío real (P22). Necesita servidor SMTP corporativo y credenciales en `.env`.
  - `WhatsAppChannel`: **no se implementa**. Solo queda el punto de extensión. Requiere elegir proveedor y salida a internet desde el servidor, lo que hoy contradice "funciona localmente" y debe decidirlo el usuario (P25).
- Los canales activos se eligen por configuración (`NOTIFICATION_CHANNELS`); añadir un canal es añadir una implementación y registrarla, sin tocar `alerts` ni los módulos de negocio.
- **Bandeja de salida**: cada aviso se guarda en PostgreSQL (estado `PENDING`, `SENT`, `FAILED`, intentos, último error sin datos sensibles) y una tarea lo entrega con reintentos y espera exponencial; una pasada periódica reencola los pendientes. Un fallo del canal nunca revierte la alerta.
- **Destinatarios y escalamiento** (por rol, por tipo, por vehículo): Fase 7, pendientes de P23.

## Auditoría, anulación lógica, RBAC y respaldo
### Auditoría (§12; infraestructura mínima en la Fase 3 por C1)
- **Qué se guarda** por operación: actor (usuario o `system:<tarea>` para procesos automáticos), fecha y hora (`timestamptz`), tipo de operación, registro afectado (tabla e id), valores anteriores y nuevos (`jsonb`, solo los campos cambiados), IP cuando esté disponible, `request_id` y motivo cuando la operación lo exige (corrección de kilometraje, anulación, modificación de inspección finalizada).
- **Cómo**: `apps.audit.services.record(...)` se llama desde el servicio de la operación crítica **dentro de la misma transacción**: o se guardan el cambio y su auditoría, o ninguno. Un middleware coloca usuario, IP y `request_id` en el contexto de la petición (variable de contexto); las tareas Celery reciben el `request_id` de origen.
- **IP**: la que ve nginx, transmitida en `X-Forwarded-For` (nginx sobrescribe la cabecera; Django solo confía en el proxy configurado). Si no hay IP fiable, se guarda vacía (la especificación dice "cuando esté disponible").
- **Inmutable**: disparador que rechaza `UPDATE`/`DELETE` en la tabla de auditoría y rol de aplicación con solo `INSERT`/`SELECT` sobre ella.
- **Datos sensibles**: nunca se guardan contraseñas, hashes ni tokens; los datos personales de conductores sí pueden aparecer en valores anteriores/nuevos, por eso la consulta de auditoría es solo del Administrador del sistema y la retención la fija el usuario (P26, Ley Orgánica de Protección de Datos Personales).
- **Qué operaciones son críticas**: las decide el usuario (P26, requerida antes de la Fase 3). Como mínimo técnico: inicio y cierre de sesión y fallos de autenticación, cambios de usuarios, roles y permisos, configuración de alertas y catálogos, corrección de kilometraje, anulaciones, modificación de inspecciones finalizadas y liberaciones de vehículos.
- Las pruebas de cada operación crítica verifican su registro (`testing.md`).

### Anulación lógica (§12)
- Mantenimientos, inspecciones, asignaciones, registros de kilometraje y las demás entidades históricas que fije `docs/database/` no se borran: se **anulan** con un servicio `void_<entidad>(actor, motivo)` que marca `voided_at`, `voided_by`, `void_reason` y audita.
- En la base: disparador que rechaza `DELETE` en esas tablas y FK con `PROTECT`. En la API: no hay `DELETE` para ellas; el contrato expone una acción de anulación.
- Las consultas filtran explícitamente las anuladas (`.active()`), y el historial puede mostrarlas marcadas. Un registro anulado no cuenta para cálculos (kilometraje actual, vida útil, costos), lo que se prueba.
- Las correcciones (kilometraje, inspección finalizada) se registran como un registro nuevo vinculado al anterior, con autorización y auditoría, no como edición del original.

### RBAC verificado en el backend (§11)
- Roles iniciales de la especificación como grupos de Django, creados por migración de datos; permisos finos por acción como permisos personalizados (`assignments.authorize_assignment`, `vehicles.release_vehicle`…). Roles fijos o configurables y usuarios con varios roles: **pendiente P24**; el modelo de grupos admite ambas opciones sin cambio de arquitectura.
- **Denegado por defecto**: toda vista exige sesión y declara su permiso; una meta-prueba falla si alguna vista no lo declara.
- **Por recurso**: los selectores acotan los querysets al alcance del usuario (el conductor ve sus asignaciones e inspecciones); los objetos fuera de alcance responden como el contrato indique, sin revelar su existencia.
- **Separación de funciones** donde la especificación la sugiere (quien autoriza una asignación o una liberación): pendiente P20.
- La SPA recibe los permisos en `/me` solo para mostrar u ocultar opciones.
- **Autenticación**: sesión de Django (cookie `HttpOnly`, `SameSite=Lax`, `Secure` con TLS), CSRF, contraseñas con Argon2, límite de intentos de inicio de sesión, caducidad por inactividad y absoluta configurables. Directorio corporativo, OIDC o segundo factor: **pendiente P25**; entran como backends de autenticación adicionales sin cambiar la SPA ni la API.

### Respaldo y restauración (§2, Fase 8)
- **Qué**: un par coherente con la misma marca de tiempo: volcado de PostgreSQL (`pg_dump -Fc`) y archivo del volumen `media` (adjuntos y fotos). Los secretos (`.env`) no van en el paquete de respaldo; los custodia la empresa aparte.
- **Cómo**: `infra/backup/backup.sh` (ejecutado desde el host o por un servicio programado) con suma de verificación, rotación por retención y destino en el volumen `backups`; copia fuera del servidor y cifrado según P28.
- **Restauración**: `infra/backup/restore.sh` sobre una base vacía (operación destructiva: aprobación del usuario) y restauración de `media`; después `migrate --check`, consultas de integridad (`src/database/scripts/`) y comprobación de que los adjuntos referenciados existen.
- **Prueba de restauración**: `infra/backup/verify.sh` restaura en un proyecto Compose aislado y verifica; es criterio de salida de la Fase 8 y se repite periódicamente.
- **Frecuencia, retención, RPO y RTO**: **pendiente P28**. Si el RPO exigido es menor de 24 h, se añade archivado continuo de WAL (recuperación a un punto en el tiempo) con un ADR.

## Decisiones abiertas que condicionan la arquitectura
Ninguna se supone resuelta; la arquitectura admite cualquiera de las respuestas.
| Pregunta | Cómo queda preparada la arquitectura |
|---|---|
| P18 Modo sin conexión para inspecciones | Inicio solo en línea. El contrato debe aceptar un identificador generado por el cliente (UUID) para crear inspecciones y subir fotos de forma idempotente; así un modo sin conexión (PWA con cola local) se añade después sin romper la API |
| P25 Autenticación corporativa, 2FA | Backends de autenticación enchufables sobre la sesión de Django |
| P25 Acceso desde fuera de la red | Un solo punto de entrada (`proxy`); se expone detrás de la VPN o del proxy corporativo con `ALLOWED_HOSTS`/`CSRF_TRUSTED_ORIGINS` por entorno. Exponerlo a internet exige revisión de seguridad R3 |
| P25 HTTPS con certificado interno | `proxy` termina TLS; producción exige TLS por defecto |
| P22 Envío real de correo | `EmailChannel` detrás del puerto de canales; desactivado hasta la decisión |
| P23 Estados, responsable, frecuencia, resolución de alertas | Máquina de estados, política de resolución y frecuencia como configuración del motor |
| P3, P9, P10, P17, documentos vencidos: qué bloquea una asignación | Política de elegibilidad compuesta; cada bloqueo es una comprobación que se activa cuando el usuario la decide |
| P10 Bloqueo automático por defecto crítico o decisión del Supervisor | El evento de inspección crítica existe en ambos casos; lo que cambia es si el servicio suspende el vehículo o solo alerta |
| P24 Roles fijos o configurables | Grupos y permisos de Django |
| P26 Operaciones críticas y retención de auditoría | Servicio de auditoría genérico; la lista se mantiene en la documentación y en pruebas |
| P28 Servidor, respaldos, RPO/RTO, navegadores | Compose portable a cualquier host Linux con Docker; los parámetros de respaldo son configuración |
| P12 Formatos, tamaño y retención de adjuntos; P18 fotos obligatorias | Validación y límites como configuración del almacenamiento. Quitar o conservar los metadatos EXIF de las fotos (pueden contener ubicación) también es decisión del usuario |

## Requisitos no funcionales
Los objetivos marcados como **propuesta** se confirman con el usuario (P2, P28) y se miden en la Fase 8.
| Atributo | Objetivo medible |
|---|---|
| Rendimiento | Propuesta: p95 < 500 ms en lecturas paginadas y < 1 s en escrituras de la API con la carga esperada; carga inicial de la SPA < 3 s en tablet con la red interna |
| Capacidad | Propuesta a confirmar (P2): hasta 500 vehículos, 1 000 llantas montadas, 300 usuarios registrados y 50 concurrentes sin cambiar la arquitectura |
| Disponibilidad | Propuesta: disponible en el horario operativo de la planta; reinicio automático de contenedores; sin alta disponibilidad multi-servidor (no pedida) |
| Respaldo | RPO y RTO pendientes (P28); restauración probada antes del release |
| Integridad | Toda invariante expresable en SQL como restricción; operaciones de escritura en transacción; cero borrados físicos de historial |
| Seguridad | OWASP ASVS 4.0 nivel 2 en autenticación, sesión, control de acceso, validación y archivos; `security_scan` sin hallazgos altos |
| Privacidad | Datos personales mínimos, no en logs, acceso restringido; conforme a la LOPDP de Ecuador (a confirmar por el usuario) |
| Accesibilidad | WCAG 2.2 AA en las pantallas del producto; objetivos táctiles de 44 × 44 px en flujos de campo |
| Compatibilidad | Propuesta (P28): dos últimas versiones de Chrome, Edge, Firefox y Safari iOS; tablet y teléfono desde 360 px de ancho |
| Mantenibilidad | Cobertura ≥ 80 % en `domain` y `services`; `lint` sin errores; grafo de dependencias verificado por `import-linter` |
| Observabilidad | Logs JSON a stdout con `request_id`; endpoints de salud (vida y disponibilidad de BD y broker); rotación de logs de Docker |
| Localización | Español; `America/Guayaquil`; USD; formatos `es-EC` |

## Riesgos técnicos y operativos
Probabilidad e impacto: Alta / Media / Baja.
| # | Riesgo | Prob. | Impacto | Mitigación |
|---|---|---|---|---|
| RT-01 | Implementar reglas de seguridad operativa inventadas por falta de respuestas (P3, P9, P10, P17, P20) | Alta | Alto | Política de elegibilidad con comprobaciones activables; ninguna regla sin decisión registrada; pruebas por regla con la referencia a la decisión |
| RT-02 | Alertas duplicadas o perdidas por evaluaciones concurrentes o tareas perdidas en Redis | Media | Alto | Clave de deduplicación + índice único parcial; evaluación periódica de reconciliación; bloqueo consultivo; tareas idempotentes |
| RT-03 | Kilometraje inconsistente (lecturas concurrentes, correcciones a la baja) | Media | Alto | `select_for_update` sobre el vehículo, restricción de no decrecimiento en el servicio, corrección solo por procedimiento auditado (P5) |
| RT-04 | Doble asignación activa de un camión por condición de carrera | Media | Alto | Índice único parcial o restricción de exclusión en BD + bloqueo en el servicio |
| RT-05 | Pérdida de datos o fotos por respaldo incompleto o no probado | Media | Alto | Par coherente BD + `media`, sumas de verificación, copia fuera del servidor (P28), prueba de restauración periódica |
| RT-06 | Exposición de datos personales de conductores o de adjuntos | Media | Alto | `media` protegido por permiso, RBAC por recurso, sin datos personales en logs, auditoría restringida, revisión R3 de security-engineer |
| RT-07 | Fuga de secretos (`.env`, credenciales SMTP) al repositorio o a imágenes | Baja | Alto | `.env` no versionado y bloqueado a agentes, `gitleaks` en `security_scan`, secretos solo por entorno |
| RT-08 | Conectividad irregular en la planta durante inspecciones (P18) | Media | Medio | Interfaz ligera, fotos comprimidas antes de subir, envío idempotente con UUID del cliente para poder añadir modo sin conexión |
| RT-09 | Fotos de teléfono grandes que saturan disco o red | Alta | Medio | Límite de tamaño en nginx y backend, redimensionado y miniaturas, retención configurable (P12, P28), alerta de espacio en disco en operación |
| RT-10 | Sin TLS en la red interna (P25): cookies de sesión interceptables | Media | Alto | Producción con TLS por defecto; servir sin TLS exige decisión explícita y queda registrada |
| RT-11 | Django 6.1 sin soporte en diciembre de 2027; dependencias que tarden en soportar 6.x (p. ej. extensiones de DRF) | Media | Medio | Tarea planificada de migración a Django 6.2 LTS (abril de 2027); pocas dependencias de producción; `pip-audit` |
| RT-12 | Diferencias entre desarrollo en Windows y servidor Linux (fin de línea, montajes lentos, recarga en caliente) | Alta | Bajo | Todo corre en contenedores Linux; `.gitattributes` con LF; `node_modules` en volumen; sondeo de archivos en Vite si hace falta |
| RT-13 | Servidor de destino desconocido (P28): recursos insuficientes o sin Docker | Media | Alto | Requisitos mínimos documentados en la Fase 2; Compose portable; prueba de despliegue en la Fase 8 |
| RT-14 | Licencia de Redis 8 (RSALv2 / SSPLv1 / AGPLv3) no aceptable para la empresa | Baja | Medio | Uso interno sin modificar ni ofrecer como servicio; alternativa compatible Valkey (BSD) sin cambiar código (ADR-001) |
| RT-15 | Cuello de botella en aprobaciones del usuario (ADR, R3, merges) | Alta | Medio | Decisiones agrupadas por hito; resúmenes de una pantalla |
| RT-16 | Valores de mantenimiento y vida útil no disponibles (§17.3) | Alta | Medio | Todo configurable por plan; el sistema funciona sin valores ficticios; la carga de valores reales es una tarea del usuario antes de la Fase 4 |
| RT-17 | Falta de adopción por los conductores (formularios largos en el teléfono) | Media | Alto | Flujo de inspección corto, una columna, resultados por defecto rápidos, pruebas con usuarios (ux-ui-designer) |
| RT-18 | Mensajería WhatsApp requiere internet y proveedor externo, en tensión con el despliegue local | Media | Bajo | Solo punto de extensión; decisión del usuario antes de implementarlo |
| RT-19 | Comandos de la fábrica fallan hasta que exista la infraestructura (Fase 2) | Alta | Bajo | Las tareas de la Fase 1 son de documentación y no exigen build ni pruebas; la Fase 2 deja los comandos en verde como criterio de salida |
