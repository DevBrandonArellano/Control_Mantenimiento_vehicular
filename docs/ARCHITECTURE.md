# Architecture

> **Quién escribe qué**: `software-architect`. Los patrones listados aquí son obligatorios para todos los agentes (las reglas de stack los enlazan). Cambiar la arquitectura exige un ADR aprobado por ti.

> **Estado**
> - Propuesta de TASK-001 (2026-11-16). Pendiente de aprobación junto con `ADR-001`. Cubre los entregables 7 a 10 de la Fase 1: diagrama de arquitectura, estructura de carpetas, estrategia de alertas y riesgos.
> - Revisada el 2026-11-24 con las decisiones del usuario DU-7 a DU-10 de TASK-002 (`CHANGE:docs-sppat-en-lugar-de-soat`, `CHANGE:p34-p18-docs-legales-offline`, `CHANGE:flota-quito-remolques`) y con las revisiones de arquitectura de TASK-002 y TASK-004.
> - Revisada el 2026-11-25 con las revisiones de TASK-001 (ISSUE-013 y ISSUE-015 a ISSUE-020): adjuntos, cabeceras de seguridad, roles de la base, actor de la auditoría, lint de `tests/` y permisos de backend-developer.
> - Lo marcado **(pendiente Pnn)** depende de una pregunta abierta del usuario (sección 7 de `project-management/tasks/TASK-002.md`, fuente única de las preguntas) y no se da por resuelto.
>
> **Referencias**: "§N" sin otro documento = sección N de la especificación del usuario, `docs/SPEC_ORIGINAL.md`. "§Nombre" = sección de este documento.
>
> **Fuera de este documento**: el modelo de datos detallado (`docs/database/`, database-engineer, TASK-004), el contrato de la API (`docs/api/openapi.yaml`, api-architect) y los flujos de interfaz (`docs/ux/`). Las tecnologías y versiones están en `docs/DECISIONS.md` → ADR-001; las reglas por tecnología, en `.claude/rules/stack/`. El contenido de `docs/database/` llega con TASK-004, que se integra antes que TASK-001; hasta entonces las referencias a esa carpeta no tienen destino en esta rama.

## Visión general
**Monolito modular**: un backend Django con una app por área de negocio, una SPA React servida como estáticos y una base PostgreSQL única, más un worker y un planificador Celery para los procesos automáticos. Todo se despliega con Docker Compose en un servidor de la empresa (ADR-001).

Por qué así:
- La especificación fija Django, DRF, React y PostgreSQL y una "arquitectura modular por aplicaciones" (§2). Un monolito modular la cumple con el menor coste operativo para una flota de una planta: un despliegue, una base, transacciones ACID entre módulos (integridad como prioridad, §17.8).
- Los módulos tienen fronteras explícitas (servicios, selectores, eventos) para que cada uno cambie por un solo motivo y para que la evolución (correo, WhatsApp, autenticación corporativa) entre por extensión, no por reescritura.
- El backend es la única fuente de verdad (§17.7): toda regla de negocio, permiso y cálculo vive en el backend; el frontend presenta.
- **Uso en navegador, en línea, dentro de la red de la empresa** (DU-9, `CHANGE:p34-p18-docs-legales-offline`): no hay versión para celular ni modo sin conexión. Toda operación, incluida la inspección, se confirma en el servidor; lo que el servidor no ha confirmado no está guardado. El equipo de planta (PC, tableta con navegador o ambos) está pendiente (P58) y no cambia la arquitectura.

```mermaid
flowchart LR
  user[Usuario en PC o tableta, navegador en la red de la empresa] --> proxy[Proxy nginx + SPA]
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
    browser["Navegador de escritorio<br/>(y tableta si P58 la incluye)"]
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
2. **Archivos** (adjuntos de mantenimiento, fotos de inspección, documentos de la empresa y de las unidades, adjuntos de novedades): se suben por la API; el backend valida el tamaño y el tipo **por el contenido** contra una lista permitida (firma de bytes; las imágenes se verifican y recodifican con Pillow, con límite de píxeles) y guarda en el volumen `media` con un nombre aleatorio que genera el servidor (`storage_key` UUID). Para descargar, el backend localiza el adjunto **a través de su registro padre** con el selector acotado al usuario (nunca por `storage_key`), fija `Content-Type` desde el MIME validado y `Content-Disposition` (`attachment` salvo para imágenes) y responde `X-Accel-Redirect`; nginx entrega el archivo desde una ubicación `internal` con `nosniff` y `Content-Security-Policy: sandbox`. Nunca hay URL pública de `media`. Reglas concretas: `.claude/rules/stack/backend.md` §3 e `infra.md` §3. Los metadatos viven en una tabla de adjuntos por módulo dueño (§Vínculos entre módulos).
3. **Procesos automáticos**: tras confirmar una transacción, el backend encola tareas en `broker`; `scheduler` encola las evaluaciones periódicas; `worker` las ejecuta contra `db`. Redis no guarda estado de negocio: si se pierde una tarea, la siguiente evaluación periódica la recupera (ver §Estrategia de alertas).
4. **Respaldo**: `infra/backup/backup.sh` vuelca la base y archiva `media` en el volumen `backups` (y, según P28, fuera del servidor).
5. **Migraciones**: un servicio puntual `migrate` (perfil `ops`) es el único que recibe la credencial del rol propietario de la base; `backend`, `worker` y `scheduler` usan el rol de ejecución, con privilegios mínimos (`database.md` §1, `infra.md` §1).

## Módulos
### Backend (`src/backend/apps/`)
| Módulo | Responsabilidad | Ruta | Depende de | Agente dueño |
|---|---|---|---|---|
| core | Núcleo técnico sin negocio: errores tipados y traducción de `IntegrityError` por nombre de restricción, reloj, contexto de petición (usuario, IP, `request_id`), eventos, permisos base, paginación, almacenamiento de archivos, modelos abstractos (bloques de catálogo, trazabilidad, anulación y adjunto), almacén de parámetros globales escalares (`core_setting`: guarda y lee; el servicio que cambia un parámetro y lo audita vive en la app dueña de su significado, §Dónde viven los catálogos) | `apps/core` | — | backend-developer (modelos abstractos y `core_setting`: database-engineer) |
| audit | Registro de auditoría append-only: servicio de escritura (Fase 3) y consulta (Fase 7) | `apps/audit` | core | backend-developer / database-engineer |
| users | Usuarios, roles (grupos de Django), permisos, autenticación, sesión, `/me` | `apps/users` | core, audit | backend-developer / database-engineer |
| alerts | Motor de alertas genérico: registro de reglas, evaluación, deduplicación, ciclo de vida, configuración por tipo y umbrales. No conoce los dominios | `apps/alerts` | core, audit, users | backend-developer / database-engineer |
| notifications | Centro de notificaciones y canales enchufables (aplicación; correo y WhatsApp preparados), bandeja de salida | `apps/notifications` | core, users, alerts | backend-developer / database-engineer |
| vehicles | Unidades de la flota mixta, motorizadas y remolcadas (DU-10), con sus catálogos: tipos de unidad, configuraciones MTOP, reglas de enganche entre tipos, marcas y modelos. Estados operativos y retenciones genéricas; lecturas de kilometraje y su corrección auditada; historial de enganche (agrupación funcional ENG); **selector único de kilometraje** de cualquier unidad, actual o en un instante pasado | `apps/vehicles` | core, audit, users, alerts | backend-developer / database-engineer |
| documents | Documentación legal de la empresa y de las unidades (DU-8, DU-10): catálogo de tipos de documento (nivel empresa o unidad, tipos de unidad a los que aplica, si vence, antelación, adjunto), documentos, vencimientos y su alerta. El SPPAT va dentro de la matrícula, sin tipo propio (DU-7). Un documento vencido solo alerta, nunca bloquea (DU-8). MILESTONE-05 | `apps/documents` | vehicles + niveles inferiores | backend-developer / database-engineer |
| drivers | Conductores, licencias, renovaciones y vencimientos, catálogo de categorías de licencia ANT y puntos de licencia (DU-10) | `apps/drivers` | core, audit, users, alerts | backend-developer / database-engineer |
| maintenance | Planes preventivos, mantenimientos preventivos y correctivos, repuestos, costos, garantías; catálogos de tipos de mantenimiento y talleres | `apps/maintenance` | vehicles + niveles inferiores | backend-developer / database-engineer |
| tires | Llantas, esquema de posiciones de cada unidad, montaje, rotación, reparación, retiro, vida útil; catálogo de motivos de retiro | `apps/tires` | vehicles + niveles inferiores | backend-developer / database-engineer |
| inspections | Plantillas configurables, inspección semanal, resultados por elemento, fotos, defectos | `apps/inspections` | vehicles + niveles inferiores; además drivers (si P15 lo decide) | backend-developer / database-engineer |
| incidents | Novedades que reporta el conductor y gestiona el Supervisor; su definición (entidad, estados, flujo, si incluye accidentes) está pendiente (P21). MILESTONE-05 | `apps/incidents` | vehicles + niveles inferiores | backend-developer / database-engineer |
| assignments | Entrega, devolución, historial de uso, política de elegibilidad y correspondencia tipo de unidad y peso → categorías de licencia permitidas (DU-10) | `apps/assignments` | vehicles, drivers, inspections; además maintenance (si P9 lo decide) e incidents (si P21 o P54 lo deciden) | backend-developer / database-engineer |
| reports | Dashboard, indicadores, reportes de costos (solo lectura) | `apps/reports` | selectores de todos los módulos | backend-developer |

"backend-developer / database-engineer": `models` y `migrations` de la app son de database-engineer; el resto, de backend-developer (`.claude/rules/stack/backend.md` §2).

Prefijo de tabla = nombre de la app (`<app>_<entidad>`, `.claude/rules/stack/database.md` §5): `core_`, `audit_`, `users_`, `alerts_`, `notifications_`, `vehicles_`, `documents_`, `drivers_`, `maintenance_`, `tires_`, `inspections_`, `incidents_`, `assignments_`.

### Dónde viven los catálogos
**Decisión (propuesta)**: cada catálogo vive en la app que es dueña de su significado; no hay app `catalogs`. Los parámetros escalares globales viven en `core_setting`.

| Alternativa | Coste |
|---|---|
| *App `catalogs` central* (versión del 2026-11-16) | Cambia por los motivos de todos los dominios (rompe la responsabilidad única). Varios catálogos gobiernan lógica (`is_motorized` del tipo de unidad, nivel del tipo de documento) y otras tablas los protegen con FK compuestas: su significado es del dominio. Las tablas que cruzan dos catálogos (tipo de unidad × categoría de licencia) obligarían a `catalogs` a conocer ambos dominios |
| **Cada catálogo en su app de dominio** (elegida) | La pantalla de configuración de catálogos llama a varios recursos de la API (la agrupa el módulo de frontend `catalogs`). El bloque común de catálogo (código, nombre, activo, orden) se escribe una vez como modelo abstracto de `core` (DRY) |

| Catálogo | App | Tablas (detalle en `docs/database/`, TASK-004) |
|---|---|---|
| Tipos de unidad (motorizado o remolcado), configuraciones MTOP, reglas de enganche entre tipos, marcas, modelos | `vehicles` | `vehicles_unit_type`, `vehicles_axle_configuration`, `vehicles_unit_type_coupling_rule`, `vehicles_*` |
| Categorías de licencia ANT | `drivers` | `drivers_license_category` |
| Correspondencia tipo de unidad y peso → categorías permitidas | `assignments` | `assignments_license_category_rule` |
| Tipos de documento y tipos de unidad a los que aplican | `documents` | `documents_document_type`, `documents_document_type_unit_type` |
| Tipos de mantenimiento, talleres | `maintenance` | `maintenance_*` |
| Motivos de retiro de llantas, esquemas de posiciones | `tires` | `tires_*` |
| Plantillas de inspección | `inspections` | `inspections_template` y sus hijas |
| Configuración por tipo de alerta y umbrales | `alerts` | `alerts_alert_rule`, `alerts_alert_rule_threshold` |
| Parámetros escalares (puntos iniciales, vigencia de licencia, definición de semana) | almacén en `core`; cada clave la declara y la edita la app dueña de su significado | `core_setting` |

Estos nombres son los de referencia; `docs/database/` (TASK-004) los usa.

**Parámetros de `core_setting`**: `core` solo guarda y lee valores (no puede importar `audit`, que está por encima). Cada app declara sus claves en `AppConfig.ready()` con su tipo y su validación (p. ej. `drivers` los puntos iniciales y la vigencia de la licencia; `inspections` la definición de semana), y su servicio `update_<parámetro>(actor, valor, motivo)` valida, escribe con la función de bajo nivel de `core` y llama a `audit.services.record` en la misma transacción. La pantalla de configuración llama al recurso de cada app. Alternativa descartada: un servicio genérico en `core` con un puerto de auditoría inyectado; añade una indirección para un solo caso y deja la validación lejos del dominio que la entiende.

Por qué la correspondencia de categorías va en `assignments` y no en `drivers`: cruza un dato de `vehicles` (tipo de unidad y peso) con uno de `drivers` (categoría), y su único consumidor es la política de elegibilidad. En `drivers` obligaría a `drivers` a depender de `vehicles`. La app `assignments` se crea con esta tabla en el hito en que se precargue (MILESTONE-05 según TASK-004) y recibe el resto en MILESTONE-06.

### Frontend (`src/frontend/src/modules/`)
Un módulo por funcionalidad, alineado con el backend: `auth`, `dashboard`, `vehicles` (incluye el enganche), `documents`, `drivers`, `maintenance`, `tires`, `inspections`, `incidents`, `assignments`, `alerts` (centro de notificaciones), `reports`, `users`, `audit`, `catalogs` (pantalla de configuración que agrupa los catálogos de cada app). Dueño: frontend-developer. Cada módulo se crea en la fase que lo implementa.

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
  users --> alerts
  alerts --> notifications
  alerts --> vehicles
  alerts --> drivers
  vehicles --> documents
  vehicles --> maintenance
  vehicles --> tires
  vehicles --> inspections
  vehicles --> incidents
  vehicles --> assignments
  drivers --> assignments
  inspections --> assignments
  drivers -. "si P15" .-> inspections
  maintenance -. "si P9" .-> assignments
  incidents -. "si P21 o P54" .-> assignments
  assignments --> reports
  vehicles --> reports
  drivers --> reports
  documents --> reports
  maintenance --> reports
  tires --> reports
  inspections --> reports
  incidents --> reports
  notifications --> reports
```
(Es un grafo de **dependencia permitida**, no de uso: la flecha va del módulo inferior al que puede depender de él. Un módulo puede depender de cualquier módulo del que le llegue un camino de flechas, no solo de los contiguos; dos módulos sin camino entre ellos no pueden depender uno del otro. Las de trazo discontinuo solo existen si el usuario decide la regla. `reports` lee de todos los dominios, por eso se dibujan todas sus flechas.)

1. Un módulo solo importa de módulos inferiores según el grafo, y solo sus `services`, `selectors`, `events` y la API pública de `alerts`/`core`. Nunca importa `models` de otra app para consultar; las FK usan la referencia `"app.Model"`. **Las FK siguen la misma dirección que las importaciones**: una tabla solo apunta a tablas de su app o de apps inferiores (§Vínculos entre módulos), con la única excepción de la regla 5.
2. Los módulos sin camino entre ellos son independientes entre sí: `documents`, `maintenance`, `tires`, `inspections` e `incidents` (todos sobre `vehicles`) no dependen unos de otros, y `drivers` no depende de `vehicles` ni de ninguno de ellos. Si el usuario decide vincular defectos de inspección o novedades con mantenimiento (P36), la dirección se fija en un ADR.
   - **Conductor de la inspección (arista `drivers → inspections`, si P15)**: hoy la inspección guarda solo quién la registra (columna de actor, regla 5); el conductor de una inspección de entrega o recepción se obtiene por la asignación. Si P15 exige guardar un conductor distinto de quien inspecciona también en las inspecciones sin asignación, el grafo admite la arista sin ciclo (`drivers` no depende de `inspections` y `assignments` ya está encima de ambos). Se añade así: flecha continua en el diagrama, contrato de `import-linter` y orden de capas de la prueba de dirección de FK actualizados, y `inspections_inspection.driver_id` con FK a `drivers` en una migración de `inspections`. Al ser un cambio del grafo, entra con la tarea que implemente P15 y la revisión de software-architect; no necesita ADR propio porque la flecha discontinua ya lo prevé.
   - **Taller de una reparación de llanta**: queda como texto en `tires`. `tires` y `maintenance` no tienen camino entre ellos, así que no hay FK a `maintenance_provider`. Coste: los informes no agrupan de forma fiable las reparaciones de llantas por taller. Si el usuario pide costos por taller que incluyan llantas, se decide en un ADR entre (a) llevar el catálogo de talleres a una app inferior a ambos, que se crearía para eso, o (b) añadir la arista `maintenance → tires` y registrar la reparación como mantenimiento. No se baja de nivel ahora (KISS: sin consumidor que lo exija).
3. `alerts` es un motor genérico: no conoce los dominios. Cada módulo registra sus reglas de alerta en `alerts` y le pide evaluar (llamada hacia abajo). Así se añade un tipo de alerta sin editar el motor.
4. Los eventos de dominio de un módulo solo los consumen el propio módulo o módulos superiores. Lo que un módulo superior necesita que ocurra en uno inferior lo hace llamando a su servicio (p. ej. `assignments` llama a `vehicles.services.record_odometer_reading` al recibir un vehículo).
5. **Excepción única y cerrada a la dirección de las FK: el actor.** `audit` está debajo de `users` (porque `users` audita inicios de sesión y cambios de roles) y los modelos abstractos de `core` llevan `created_by` y `voided_by`; todos necesitan señalar a un usuario. Por eso **cualquier app puede tener columnas de actor** (`actor_id`, `created_by`, `voided_by`, `authorized_by`…) con FK al modelo de usuario mediante `settings.AUTH_USER_MODEL` y `on_delete=PROTECT`, sin importar `users` ni leer sus tablas (los módulos superiores a `users` leen los datos del usuario por sus selectores; `core` y `audit` no los leen). Ninguna otra FK puede apuntar hacia arriba. Alternativas descartadas:
   - *Poner `audit` encima de `users`*: `users` no podría auditar sus propias operaciones críticas sin invertir la llamada con eventos, y la auditoría dejaría de estar en la misma transacción.
   - *Guardar el actor sin FK (entero suelto)*: se pierde la integridad referencial del dato más importante de la trazabilidad, a cambio solo de una regla más pura.
   - *Llevar el modelo de usuario a `core`*: mezcla autenticación y roles en el núcleo técnico, que debe quedar sin negocio.
   - En la auditoría el actor es `actor_id` **anulable** más `actor_username` (texto **`NOT NULL`**: con un nombre nulo la comparación daría `NULL` y el `CHECK` la dejaría pasar), con un `CHECK` en los dos sentidos, `actor_username IS NOT NULL AND (actor_id IS NULL) = (actor_username LIKE 'system:%')`: sin usuario, el nombre es `system:<tarea>` (procesos automáticos); con usuario, guarda su nombre en el momento del hecho y nunca empieza por `system:`, de modo que un usuario real no puede figurar como proceso automático aunque un directorio externo (P25) admita `:` en los nombres. Así cabe `system:<tarea>` sin un usuario ficticio, y el registro sigue siendo legible aunque el usuario cambie de nombre.
6. `reports` está arriba del todo y nadie depende de él.
7. Frontend: un módulo importa de otro solo por su `index.ts`; `components/`, `hooks/`, `services/` y `utils/` no importan de `modules/`.

Se hace cumplir con `import-linter` (backend) y `no-restricted-imports` de ESLint (frontend), dentro del comando `lint`. La dirección de las FK la revisa software-architect en cada tarea de modelo de datos y la comprueba una prueba que recorre `_meta` de los modelos con el mismo orden de capas que `import-linter`; la prueba admite como único destino hacia arriba `settings.AUTH_USER_MODEL` (regla 5) y falla con cualquier otro.

### Vínculos entre módulos
**Principio**: la tabla genérica vive en el módulo inferior y el vínculo con el registro de dominio vive en el módulo de ese dominio. Ningún módulo inferior guarda una FK hacia uno superior ni hacia uno sin camino en el grafo (salvo las columnas de actor de la regla 5).

| Caso | Tabla genérica (módulo inferior) | Vínculo (módulo del dominio) |
|---|---|---|
| Adjuntos y fotos | Modelo abstracto en `core`: metadatos (nombre original, MIME, tamaño, `sha256`, `storage_key`), `CHECK` comunes y servicio de almacenamiento | Una tabla concreta por cada tabla dueña (un módulo puede tener varias) con FK `NOT NULL` a su registro: `maintenance_attachment`, `inspections_photo`, `documents_vehicle_document_attachment`, `documents_company_document_attachment`, `incidents_attachment`… Sin arco de FK nulas. El bloqueo de una inspección finalizada se aplica dentro de `inspections` |
| Alertas | `alerts_alert` con tipo, clave de deduplicación, prioridad, estado y tipo de sujeto (código) | `<dominio>_alert_link(alert_id UNIQUE, <registro>_id)` en el módulo de la regla: p. ej. `maintenance_alert_link`, `documents_alert_link`, `drivers_alert_link` |
| Retenciones de la unidad | `vehicles_vehicle_hold` (motivo, desde, hasta, liberación) sin FK al origen | El registro superior que la origina guarda la FK a la retención, o una tabla `<dominio>_<registro>_hold` en su módulo (p. ej. `inspections_inspection_hold(hold_id UNIQUE, inspection_id)`) |
| Cambios de estado de la unidad | `vehicles_vehicle_status_change` sin FK al origen | Igual que las retenciones: la FK la guarda el registro de `maintenance` o `assignments` que causa el cambio |
| Esquema de llantas de la unidad | Configuración MTOP en `vehicles` | Tabla de asignación del esquema de posiciones a la unidad en `tires` (no `vehicles_vehicle.tire_layout_id`) |

- La integridad tras restaurar un respaldo (cada adjunto referenciado existe en `media` y su `sha256` coincide) se comprueba recorriendo las tablas concretas que derivan del modelo abstracto de `core` (registro de subclases), no con una tabla central.
- Alternativa descartada para adjuntos: tabla central en `core` más tablas de unión por módulo. La exclusividad "un adjunto, un solo dueño" deja de ser declarativa (cruza tablas) y exigiría un disparador fuera de la lista cerrada de `database.md`.
- Alternativa descartada: arco exclusivo de FK nulas en la tabla genérica (TASK-004 v1). Es declarativo, pero apunta de un módulo inferior a todos los superiores y obliga a migrar la tabla genérica cada vez que aparece un dueño nuevo.

## Patrones obligatorios
| Patrón | Dónde aplica | Motivo |
|---|---|---|
| Servicios de aplicación (casos de uso) con `transaction.atomic()` | `apps/*/services` | Un solo lugar por operación para validar, escribir, auditar y publicar; transacciones (§13) |
| Selectores de lectura | `apps/*/selectors` | Frontera de lectura entre módulos; querysets acotados al usuario (anti-IDOR) |
| Dominio puro | `apps/*/domain` | Reglas probables sin BD; la lógica no conoce HTTP ni BD (coding-standards §4) |
| Selector único de kilometraje de la unidad | `apps/vehicles/selectors` | Una sola definición del kilometraje de cualquier unidad (lecturas propias, hubodómetro o derivado del enganche), actual o en un instante pasado (§Kilometraje de las unidades) |
| Restricción declarativa, validada desde su declaración | `Meta.constraints` + `Model.validate_constraints()` + traducción del `IntegrityError` por nombre de restricción en `core.errors` | La regla se escribe una vez (DRY); el servicio no la reprograma; la base la garantiza ante concurrencia |
| Vínculo en el módulo del dominio | adjuntos, alertas, retenciones, cambios de estado | FK en la dirección del grafo de módulos (§Vínculos entre módulos) |
| Puertos e implementaciones enchufables (`Protocol`) | correo, WhatsApp, almacenamiento, reloj, autenticación externa | Inversión de dependencias; canales futuros sin tocar el dominio |
| Eventos de dominio tras commit | `apps/*/events`, `core.events` | Desacoplar efectos (alertas, notificaciones) sin efectos fantasma si la transacción se revierte |
| Motor de alertas con reglas registradas (estrategia) | `apps/alerts`, `apps/*/rules.py` | Nuevos tipos sin editar el motor (abierto/cerrado) |
| Deduplicación por clave + índice único parcial | alertas, notificaciones | Sin alertas ni envíos duplicados para el mismo evento (§9) |
| Bandeja de salida (outbox) de notificaciones | `apps/notifications` | Envío idempotente y reintentable, separado de la transacción de negocio |
| Auditoría explícita en la misma transacción | servicios de operaciones críticas | Valores anteriores y nuevos, actor, IP (§12) |
| Anulación lógica | entidades históricas | No borrar historial (§12) |
| Creación idempotente con UUID del cliente | inspecciones y sus fotos | Un reenvío tras un fallo de red no duplica la inspección (no es un modo sin conexión, DU-9). El registro existente solo se devuelve a quien lo creó; con el UUID de otro actor, `Conflict` sin datos. El UUID del cliente nunca es el `storage_key` (`database.md` §1) |
| RBAC denegado por defecto + permiso por vista + alcance por recurso | `apps/*/api` | Permisos verificados en el backend (§11) |
| Política de elegibilidad compuesta | `apps/assignments/domain` | Las reglas de seguridad de asignación (§Decisiones abiertas) se añaden como comprobaciones sin reestructurar |
| Errores tipados + manejador central | `apps/core/errors`, `EXCEPTION_HANDLER` | Manejo centralizado de errores (§13) sin filtrar detalles |
| Contrato primero | `docs/api/openapi.yaml` → backend, `api.gen.ts`, pruebas de contrato | Una sola definición de la API; frontend y backend no divergen |
| Configuración por entorno | `config/settings`, `.env` | Secretos fuera del código; misma imagen en todos los entornos |

### Política de elegibilidad de la asignación
Cada comprobación es una función pura en `assignments/domain` que se activa solo cuando el usuario decide la regla; mientras no la decida, ni se rechaza ni se permite por defecto en silencio. **Qué hace el sistema mientras una comprobación está sin decidir lo decide también el usuario**, por comprobación: (a) la operación de asignación no se habilita en producción hasta que la regla esté decidida, o (b) la asignación se permite y la comprobación aparece al autorizador como "pendiente de decisión", sin aplicarse. La arquitectura admite las dos con la misma política compuesta; ninguna se elige aquí (es una regla de seguridad operativa, RT-01). Se ejecutan en el servicio con `select_for_update` sobre la unidad y el conductor, no en disparadores (`database.md` §1).

| Comprobación | Estado |
|---|---|
| Unidad no fuera de servicio ni suspendida | Especificación §8 (estados: P4) |
| Sin inspección crítica pendiente | Especificación §8 (definición: P10, P17) |
| Una sola asignación activa por unidad; conductor sin asignaciones incompatibles | Especificación §8 (restricción en BD) |
| Licencia vigente y de la categoría que exige la unidad, según la correspondencia tipo y peso → categorías | Especificación §8; tabla vigente P7; día de vencimiento P60; licencia que vence durante la asignación P44 |
| Unidad sin regla de categoría configurada: rechazar o permitir | pendiente (DB-8 parte 2, P53 o P7) |
| Categoría exigida por la combinación cabezal + remolcado y qué se asigna | pendiente (P53) |
| Efecto del estado, la inspección, el mantenimiento o la retención del remolcado sobre el cabezal | pendiente (P54, DB-13) |
| Mantenimiento vencido | pendiente (P9) |
| Puntos de licencia bajos o agotados | pendiente (P51) |
| Condición de entrega o novedad crítica de la devolución anterior | pendiente (P10, P21, P38) |
| Documento de empresa o de unidad vencido | **No bloquea** (DU-8): solo alerta |

## Kilometraje de las unidades (agrupación ENG, dentro de `vehicles`)
- El enganche (historial tractocamión ↔ semirremolque o remolque) vive en `vehicles`: el kilometraje derivado y el de la unidad cambian por el mismo motivo. No hay app propia.
- **Una sola definición**: `vehicles/selectors` expone un selector parametrizado (p. ej. `with_unit_km(at=None)`) que construye con el ORM (`Subquery`, `Sum`, `Coalesce`) el kilometraje de cualquier unidad: lecturas propias de una motorizada, hubodómetro de una remolcada que lo tenga o suma de los tramos de enganche no anulados. Con `at=None` da el valor actual; con un instante, el valor en ese instante. `tires` (vida útil), `maintenance` (kilometraje restante) y las reglas de alerta lo usan solo a través de este selector. No se crea una vista SQL salvo que `reports` necesite SQL crudo, con justificación en `docs/database/`.
- Precedencia hubodómetro/derivado, kilometraje inicial del remolcado y efecto de una corrección del cabezal sobre un tramo cerrado: pendientes (P57) [SO]. El selector admite cualquiera de las respuestas; no se fija ninguna en silencio.
- **Reevaluación del remolcado**: `vehicles` publica, tras commit, `UnitOdometerChanged(unit_id)` para la unidad cuya lectura cambia y para cada remolcado afectado cuando se confirma o se anula una lectura del cabezal enganchado, se registra o anula un enganche o desenganche, o se aprueba una corrección del cabezal (RF-ENG-05). `maintenance` y `tires` (módulos superiores) lo consumen y piden a `alerts` la evaluación de sus tipos para esa unidad.
- Integridad física del enganche (sin solapes por remolcado, desenganche no anterior al enganche): `ExclusionConstraint` nativas y `CHECK` (`database.md` §1). El número de remolcados por cabezal es P55.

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
        core/ audit/ users/ alerts/ notifications/
        vehicles/ documents/ drivers/ maintenance/ tires/ inspections/ incidents/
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
| `apps/core` añadida | Núcleo técnico compartido (errores, reloj, eventos, contexto, archivos, modelos abstractos) para no duplicarlo en cada app (DRY) |
| `apps/documents` añadida | La documentación legal de la empresa y de las unidades entra al alcance por decisión del usuario (2026-11-16, ampliada el 2026-11-24 con DU-10); tiene catálogo, vencimientos y alertas propios |
| `apps/incidents` añadida | Las "novedades" (§8, §11, Fase 5) no tienen módulo en la especificación; las reporta el conductor y las gestiona el Supervisor, con un ciclo propio. Su definición está pendiente (P21); si el usuario las reduce a un campo de la inspección o de la devolución, la app no se crea |
| Sin app `catalogs` | Cada catálogo vive en la app dueña de su significado (§Dónde viven los catálogos); la pantalla de configuración los agrupa en el frontend |
| `apps/notifications` se divide en `alerts` + `notifications` | Motivos de cambio distintos: las reglas de alerta cambian con el negocio; los canales, con las integraciones (responsabilidad única) |
| Frontend: sin `src/pages` de primer nivel; páginas en `modules/<module>/pages` | Cada funcionalidad queda junta (páginas, componentes, hooks y API); `pages` global mezclaría módulos |
| Frontend: `src/app` y `src/styles` añadidas | Arranque (router, proveedores, guardas) y entrada de Tailwind con lugar propio |
| Las demás carpetas sugeridas se conservan con el mismo nombre | `vehicles`, `drivers`, `maintenance`, `tires`, `inspections`, `assignments`, `users`, `audit`, `reports`; `components`, `modules`, `services`, `hooks`, `types`, `layouts`, `utils` |

## Estrategia de alertas automáticas
Fases (ROADMAP aprobado, `CHANGE:roadmap-c1-c3`): el **núcleo del motor** (entidad de alerta, evaluación por evento y programada, tipos y prioridades de la especificación, visualización en la aplicación) llega en la **Fase 4** con las alertas por kilometraje como primer uso. Envío por correo, destinatarios, escalamiento y el resto de tipos llegan en la **Fase 7** reutilizando el mismo motor.

### Componentes
- **`AlertRule`** (estrategia): una por tipo de alerta, en el `rules.py` del módulo dueño. Expone el tipo, cómo encontrar candidatos en una evaluación completa (`scan`) y para un sujeto concreto (`evaluate_subject`). Devuelve **candidatos** (`AlertCandidate`: tipo, tipo de sujeto, sujeto, clave de deduplicación, prioridad, descripción, datos del cálculo); no escribe alertas.
- **Registro de reglas** en `alerts` (los módulos registran sus reglas en `AppConfig.ready()`).
- **Servicio de evaluación** (`alerts.services`): reconcilia candidatos con las alertas existentes (crear, actualizar, escalar, resolver) dentro de una transacción y publica `AlertRaised`, `AlertEscalated`, `AlertResolved`. Al crear una alerta llama al enlazador que la regla registró, que escribe la fila de `<dominio>_alert_link` en el módulo dueño dentro de la misma transacción (§Vínculos entre módulos).
- **Configuración por tipo** (tabla editable por el Administrador del sistema, con auditoría): activado, umbrales, prioridad por umbral, antelaciones, responsable por defecto, política de resolución. Los parámetros propios del dominio (intervalos de un plan, vida útil de una llanta, antelación de un tipo de documento) viven en su módulo.

### Tipos de alerta de la especificación (§9) y de DU-10
| Tipo | Módulo dueño | Disparo por evento | Disparo periódico | Sujeto | Depende de |
|---|---|---|---|---|---|
| Mantenimiento próximo / vencido | maintenance | `UnitOdometerChanged` (incluido el derivado del remolcado), mantenimiento cerrado o anulado, plan cambiado | sí (planes por tiempo, P8) | unidad (motorizada o remolcada) | P8, P9, P57 |
| Vida útil de llanta próxima a terminar | tires | `UnitOdometerChanged`, montaje/rotación/retiro | sí (reconciliación) | llanta (y su unidad) | P13, P14, P57 |
| Garantía próxima a vencer | maintenance | mantenimiento con garantía registrado; kilometraje si la garantía es por km | sí (por fecha) | unidad | P12 |
| Licencia próxima a vencer | drivers | licencia registrada o renovada | sí (diaria, por fecha) | conductor | intervalos 6/3/1 mes y al vencer (configurables); P60 |
| Puntos de licencia bajo el umbral (DU-10) | drivers | registro de puntos | no | conductor | umbral configurable; P52 |
| Inspección semanal pendiente | inspections | inspección finalizada (cierra la pendiente) | sí (al empezar y durante la semana) | unidad o conductor | P15, P16, P56 |
| Vehículo fuera de servicio | vehicles | cambio de estado operativo | no | unidad | P4 |
| Defecto crítico detectado | inspections | inspección finalizada con resultado crítico (inmediato) | no | unidad | P10 |
| Documentación pendiente | documents | documento registrado, renovado o anulado; tipo de documento cambiado | sí (diaria, por fecha) | **empresa** (documentos de nivel empresa) o unidad | P30, P60, P61; solo alerta (DU-8) |

Prioridades: Informativa, Baja, Media, Alta, Crítica (§9). La correspondencia umbral → prioridad es configuración, no código.

### Cómo se evalúan
- **Por evento**: el servicio que cambia un dato relevante llama, con `transaction.on_commit`, a `alerts.services.request_evaluation(subject, alert_types)`, que encola la tarea `alerts.evaluate_subject`. Los defectos críticos se evalúan así, sin esperar a la evaluación periódica. Los cambios de kilometraje llegan a `maintenance` y `tires` por el evento `UnitOdometerChanged` de `vehicles`, que incluye a los remolcados afectados (§Kilometraje de las unidades).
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
  S->>B: on_commit: evaluate_subject(unidad, tipos)
  B->>W: tarea
  W->>E: reglas del tipo → candidatos
  E->>DB: upsert por dedup_key (índice único parcial) + vínculo del dominio
  E-->>N: AlertRaised / AlertEscalated (tras commit)
  N->>DB: notificación en bandeja de salida (clave idempotente)
  Note over N: canal en la aplicación (Fase 4), correo (Fase 7 si se aprueba), WhatsApp (futuro)
```

### Cómo se evita duplicar alertas
- **Clave de deduplicación** determinista que identifica *la condición concreta*, no el momento en que se detectó:
  `<tipo>:<tipo_sujeto>:<id_sujeto>:<referencia_de_la_causa>`
  **Sujeto "empresa"**: no es una entidad ni tiene tabla. El sistema gestiona una sola empresa, así que `company` es un tipo de sujeto fijo (`subject_type = COMPANY`) sin identificador: su clave omite `<id_sujeto>` y el vínculo con el documento lo da `documents_alert_link` sin unidad. Si algún día hubiera varias empresas, el cambio exige un ADR.
  Ejemplos: `maintenance.due:vehicle:42:plan:7:cycle:150000` (ciclo del plan que vence a los 150 000 km) · `tire.wear:tire:88:mount:301` (llanta 88 en su montaje 301) · `driver.license_expiring:driver:5:license:12` (licencia 12) · `document.expiring:company:document:31` (documento de empresa 31) · `inspection.critical_defect:vehicle:42:inspection:900:item:15`.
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
- **Recurrencia**: si una alerta se cerró y la condición sigue presente en la siguiente evaluación, el motor puede reabrirla o crear una nueva con la misma clave. Para condiciones de seguridad (defecto crítico, licencia vencida) esto es una regla de seguridad operativa y la decide el usuario (P10, P23). **Propuesta**, sin decidir: las alertas de defecto crítico solo se cierran con la liberación autorizada del vehículo. Sigue siendo una propuesta hasta que el usuario responda P10 y P23, y no se traslada a las reglas de stack ni a las pruebas como regla aprobada.
- **Responsable**: por defecto el rol que fije la configuración del tipo; asignable a una persona **(pendiente P23)**.

### Configuración de umbrales e intervalos
- Ningún umbral está en el código (§17.3, §17.4). Los valores iniciales que la especificación da como tales (llantas 75 %, 90 % y límite; licencias 6, 3 y 1 mes y al vencer) y los precargados por DU-10 (30 puntos iniciales, 5 años de vigencia) se cargan como configuración inicial editable; los intervalos de mantenimiento los aporta el usuario por plan.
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
- **Qué se guarda** por operación: actor (`actor_id` anulable con FK al usuario y `actor_username`, que guarda el nombre de usuario o `system:<tarea>` para procesos automáticos; §Reglas de dependencia, regla 5), fecha y hora (`timestamptz`), tipo de operación, registro afectado (tabla e id), valores anteriores y nuevos (`jsonb`, solo los campos cambiados), IP cuando esté disponible, `request_id` y motivo cuando la operación lo exige (corrección de kilometraje, anulación, modificación de inspección finalizada).
- **Cómo**: `apps.audit.services.record(...)` se llama desde el servicio de la operación crítica **dentro de la misma transacción**: o se guardan el cambio y su auditoría, o ninguno. Un middleware coloca usuario, IP y `request_id` en el contexto de la petición (variable de contexto); las tareas Celery reciben el `request_id` de origen.
- **IP**: la que ve nginx. nginx **sobrescribe** `X-Forwarded-For` con `$remote_addr` (y fija `X-Forwarded-Proto`), y Django lee ese único valor; nunca una lista enviada por el cliente (`infra.md` §3, `backend.md` §1). Si no hay IP fiable, se guarda vacía (la especificación dice "cuando esté disponible"). Si P25 pone un proxy corporativo delante, la lista de proxies de confianza se fija con esa decisión.
- **Inmutable**: disparadores que rechazan `UPDATE`, `DELETE` y `TRUNCATE`, y privilegios mínimos del rol de ejecución; el detalle es de `database.md` §1 (tipo 2 de la lista cerrada y Roles).
- **Datos sensibles**: nunca se guardan contraseñas, hashes ni tokens; los datos personales de conductores sí pueden aparecer en valores anteriores/nuevos, por eso la consulta de auditoría es solo del Administrador del sistema y la retención la fija el usuario (P26, Ley Orgánica de Protección de Datos Personales; ver §Tensiones con la protección de datos).
- **Qué operaciones son críticas**: las decide el usuario (P26, requerida antes de la Fase 3). Como mínimo técnico: inicio y cierre de sesión y fallos de autenticación, cambios de usuarios, roles y permisos, configuración de alertas y catálogos, corrección de kilometraje, registro, anulación y corrección de enganches, anulaciones, modificación de inspecciones finalizadas y liberaciones de vehículos.
- Las pruebas de cada operación crítica verifican su registro (`testing.md`).

### Anulación lógica (§12)
- Mantenimientos, inspecciones, asignaciones, registros de kilometraje, enganches y las demás entidades históricas que fije `docs/database/` no se borran: se **anulan** con un servicio `void_<entidad>(actor, motivo)` que marca `voided_at`, `voided_by`, `void_reason` y audita.
- En la base: disparadores que rechazan `DELETE` y `TRUNCATE` en esas tablas, rol de ejecución sin esos privilegios (`database.md` §1) y FK con `PROTECT`. En la API: no hay `DELETE` para ellas; el contrato expone una acción de anulación.
- El gestor por defecto devuelve todas las filas; las consultas filtran explícitamente las anuladas (`.active()`) en los selectores, y el historial puede mostrarlas marcadas. Un registro anulado no cuenta para cálculos (kilometraje actual y derivado, vida útil, costos), lo que se prueba.
- Las correcciones (kilometraje, inspección finalizada) se registran como un registro nuevo vinculado al anterior, con autorización y auditoría, no como edición del original.

### RBAC verificado en el backend (§11)
- Roles iniciales de la especificación como grupos de Django, creados por migración de datos; permisos finos por acción como permisos personalizados (`assignments.authorize_assignment`, `vehicles.release_vehicle`…). Roles fijos o configurables y usuarios con varios roles: **pendiente P24**; el modelo de grupos admite ambas opciones sin cambio de arquitectura.
- **Denegado por defecto**: toda vista exige sesión y declara su permiso; una meta-prueba falla si alguna vista no lo declara.
- **Por recurso**: los selectores acotan los querysets al alcance del usuario (el conductor ve sus asignaciones, inspecciones y novedades); los objetos fuera de alcance responden como el contrato indique, sin revelar su existencia.
- **Separación de funciones** donde la especificación la sugiere (quien autoriza una asignación o una liberación): pendiente P20.
- La SPA recibe los permisos en `/me` solo para mostrar u ocultar opciones.
- **Autenticación**: sesión de Django (cookie `HttpOnly`, `SameSite=Lax`, `Secure` con TLS), CSRF (exigido de forma explícita también en la vista de inicio de sesión), contraseñas con Argon2, límite de intentos de inicio de sesión con contadores en una caché compartida entre procesos (Redis, con usuario ACL propio limitado a su prefijo de claves; sin dependencia nueva), con el límite por IP como barrera principal y bloqueo por usuario solo temporal, caducidad por inactividad y absoluta configurables (la absoluta, con un middleware de `users`). Mecanismos concretos en `backend.md` §1. Directorio corporativo, OIDC o segundo factor: **pendiente P25**; entran como backends de autenticación adicionales sin cambiar la SPA ni la API.
- **Cabeceras de seguridad**: CSP (como mínimo `default-src 'self'; frame-ancestors 'none'; object-src 'none'`), `nosniff`, `Referrer-Policy`, `Permissions-Policy` y HSTS, fijadas una sola vez por respuesta: nginx en la SPA y los archivos, Django en la API (`infra.md` §3, `backend.md` §1).

### Respaldo y restauración (§2, Fase 8)
- **Qué**: un par coherente con la misma marca de tiempo: volcado de PostgreSQL (`pg_dump -Fc`) y archivo del volumen `media` (adjuntos y fotos). Los secretos (`.env`) no van en el paquete de respaldo; los custodia la empresa aparte.
- **Cómo**: `infra/backup/backup.sh` (ejecutado desde el host o por un servicio programado) con suma de verificación, rotación por retención y destino en el volumen `backups`; copia fuera del servidor y cifrado según P28.
- **Restauración**: `infra/backup/restore.sh` sobre una base vacía (operación destructiva: aprobación del usuario) y restauración de `media`; después `migrate --check`, consultas de integridad (`src/database/scripts/`) y comprobación de que los adjuntos referenciados en las tablas de adjuntos de cada módulo existen y su `sha256` coincide.
- **Prueba de restauración**: `infra/backup/verify.sh` restaura en un proyecto Compose aislado y verifica; es criterio de salida de la Fase 8 y se repite periódicamente.
- **Frecuencia, retención, RPO y RTO**: **pendiente P28**. Retención de archivos: P59. Si el RPO exigido es menor de 24 h, se añade archivado continuo de WAL (recuperación a un punto en el tiempo) con un ADR.
- **Cifrado de los respaldos**: el script admite cifrar el paquete; si se cifra por defecto y quién custodia la clave es una pregunta para el usuario (§Tensiones con la protección de datos).

### Tensiones con la protección de datos (para decidir por el usuario)
Estas tensiones se registran aquí; **no se deciden** en la arquitectura. Ninguna regla de stack ni prueba asume una respuesta.
| Tensión | Qué choca | Qué admite la arquitectura | Pregunta |
|---|---|---|---|
| Derecho de supresión frente a anulación lógica | La LOPDP de Ecuador reconoce al titular el derecho a pedir la eliminación de sus datos; la especificación (§12) prohíbe borrar historial y la base rechaza `DELETE` y `TRUNCATE` en las tablas protegidas | Una vía de **anonimización** auditada (sustituir los datos personales de un conductor por un seudónimo, conservando los registros y sus cifras) cabe como servicio propio sin cambiar el esquema de forma destructiva. No se implementa hasta que el usuario decida | ¿Se ofrece anonimización, con qué plazo de conservación previo y quién la autoriza? (P26) |
| Auditoría inmutable frente a supresión | Los valores anteriores y nuevos de la auditoría pueden contener datos personales y la tabla es solo de inserción | Retención por antigüedad o anonimización de los `jsonb` con un procedimiento excepcional (fuera del rol de ejecución, con su propia auditoría). Ninguna se fija aquí | ¿Cuánto se conserva la auditoría y si se anonimiza al vencer? (P26) |
| Fotos y adjuntos | Pueden contener datos personales y ubicación (EXIF) | Recodificar conservando o quitando EXIF, con retención configurable | ¿Se quitan los metadatos y cuánto se conservan los archivos? (P12, P59) |
| Copias fuera del servidor | Una copia sin cifrar fuera del servidor expone todos los datos personales | El script de respaldo admite cifrar; el valor por defecto no se fija aquí | ¿Se cifran por defecto las copias fuera del servidor y quién custodia la clave? (P28) |

## Decisiones abiertas que condicionan la arquitectura
Ninguna se supone resuelta; la arquitectura admite cualquiera de las respuestas.
| Pregunta | Cómo queda preparada la arquitectura |
|---|---|
| P18 Conectividad (**decidida por DU-9**: sin modo sin conexión) | Todo en línea. El contrato acepta un identificador generado por el cliente (UUID) al crear inspecciones y subir fotos, solo para que un reenvío tras un fallo de red no duplique el registro. Fotos obligatorias y versionado de plantillas siguen en P18 |
| P58 Equipo de planta (PC, tableta o ambos) | No cambia la arquitectura (navegador en línea). Fija la compatibilidad de navegadores, los objetivos táctiles y si la foto se captura con la cámara del equipo o se adjunta como archivo |
| P25 Autenticación corporativa, 2FA | Backends de autenticación enchufables sobre la sesión de Django |
| P25 Acceso desde fuera de la red | Un solo punto de entrada (`proxy`); se expone detrás de la VPN o del proxy corporativo con `ALLOWED_HOSTS`/`CSRF_TRUSTED_ORIGINS` por entorno. Exponerlo a internet exige revisión de seguridad R3 |
| P25 HTTPS con certificado interno | `proxy` termina TLS; producción exige TLS por defecto |
| P22 Envío real de correo | `EmailChannel` detrás del puerto de canales; desactivado hasta la decisión |
| P23 Estados, responsable, frecuencia, resolución de alertas | Máquina de estados, política de resolución y frecuencia como configuración del motor |
| P3, P7, P9, P10, P17, P44, P51, P53, P54, P60, DB-8, DB-13: qué bloquea una asignación | Política de elegibilidad compuesta (§Política de elegibilidad); cada bloqueo es una comprobación que se activa cuando el usuario la decide. Los documentos vencidos no bloquean (DU-8) |
| P10 Bloqueo automático por defecto crítico o decisión del Supervisor | El evento de inspección crítica existe en ambos casos; lo que cambia es si el servicio crea una retención de la unidad o solo alerta |
| P55, P57 Remolcados por cabezal, precedencia hubodómetro/derivado, correcciones del cabezal | Selector único de kilometraje parametrizable; posición de enganche en el esquema sin fijar el número; evento de reevaluación del remolcado |
| P21 Novedades e incidencias | App `incidents` reservada; se crea solo si la respuesta define una entidad propia |
| P24 Roles fijos o configurables | Grupos y permisos de Django |
| P26 Operaciones críticas y retención de auditoría | Servicio de auditoría genérico; la lista se mantiene en la documentación y en pruebas |
| P28 Servidor, respaldos, RPO/RTO, navegadores | Compose portable a cualquier host Linux con Docker; los parámetros de respaldo son configuración |
| P12, P59 Formatos, tamaño y retención de adjuntos; P18 fotos obligatorias | Validación y límites como configuración del almacenamiento de `core`. Quitar o conservar los metadatos EXIF de las fotos (pueden contener ubicación) también es decisión del usuario |
| P62 Normativa vigente (ANT, AMT, MTOP) | Tipos de unidad, configuraciones MTOP, categorías y tipos de documento son catálogos editables; la precarga sin verificar se marca "a verificar" |

## Requisitos no funcionales
Los objetivos marcados como **propuesta** se confirman con el usuario (P2, P28, P58) y se miden en la Fase 8.
| Atributo | Objetivo medible |
|---|---|
| Rendimiento | Propuesta: p95 < 500 ms en lecturas paginadas y < 1 s en escrituras de la API con la carga esperada; carga inicial de la SPA < 3 s en el equipo de planta (P58) con la red interna. El selector de kilometraje (incluido el derivado) cumple el p95 de lectura con el volumen previsto |
| Capacidad | Propuesta a confirmar (P2): hasta 500 unidades (motorizadas y remolcadas), 1 000 llantas montadas, 300 usuarios registrados y 50 concurrentes sin cambiar la arquitectura |
| Disponibilidad | Propuesta: disponible en el horario operativo de la planta; reinicio automático de contenedores; sin alta disponibilidad multi-servidor (no pedida). Al requerir conexión toda operación (DU-9), una caída del servidor detiene inspecciones y entregas: entra en el plan de operación de la Fase 8 |
| Respaldo | RPO y RTO pendientes (P28); restauración probada antes del release |
| Integridad | Toda invariante estructural expresable en SQL como restricción; operaciones de escritura en transacción; cero borrados físicos de historial; una escritura no confirmada por el servidor no se da por guardada |
| Seguridad | OWASP ASVS 4.0 nivel 2 en autenticación, sesión, control de acceso, validación, archivos y cabeceras HTTP (V14.4); `security_scan` sin hallazgos altos |
| Privacidad | Datos personales mínimos (incluidos puntos de licencia), no en logs, acceso restringido; ningún dato de negocio persistido en el navegador; conforme a la LOPDP de Ecuador (a confirmar por el usuario, con las tensiones de §Tensiones con la protección de datos) |
| Accesibilidad | WCAG 2.2 AA en las pantallas del producto; si P58 incluye tableta, objetivos táctiles de 44 × 44 px en inspección, entrega y devolución |
| Compatibilidad | Propuesta (P28, P58): dos últimas versiones de Chrome, Edge y Firefox en escritorio y, si P58 incluye tableta, el navegador que fije P58 en ella. Teléfonos excluidos (DU-9) |
| Mantenibilidad | Cobertura ≥ 80 % en `domain` y `services`; `lint` sin errores; grafo de dependencias verificado por `import-linter` y dirección de las FK por prueba |
| Observabilidad | Logs JSON a stdout con `request_id`; endpoints de salud (vida y disponibilidad de BD y broker), sin sesión y sin exponer versiones ni detalles internos; rotación de logs de Docker |
| Localización | Español; `America/Guayaquil`; USD; formatos `es-EC` |

## Riesgos técnicos y operativos
Probabilidad e impacto: Alta / Media / Baja.
| # | Riesgo | Prob. | Impacto | Mitigación |
|---|---|---|---|---|
| RT-01 | Implementar reglas de seguridad operativa inventadas por falta de respuestas (P3, P9, P10, P17, P20, P44, P51, P53, P54, P55, P57) | Alta | Alto | Política de elegibilidad con comprobaciones activables; ninguna regla sin decisión registrada; ni rechazo ni permiso por defecto en silencio; pruebas por regla con la referencia a la decisión |
| RT-02 | Alertas duplicadas o perdidas por evaluaciones concurrentes o tareas perdidas en Redis | Media | Alto | Clave de deduplicación + índice único parcial; evaluación periódica de reconciliación; bloqueo consultivo; tareas idempotentes |
| RT-03 | Kilometraje inconsistente (lecturas concurrentes, correcciones a la baja) | Media | Alto | `select_for_update` sobre la unidad, restricción de no decrecimiento, corrección solo por procedimiento auditado (P5) |
| RT-04 | Doble asignación activa de un camión por condición de carrera | Media | Alto | Índice único parcial o restricción de exclusión en BD + bloqueo en el servicio; prueba de concurrencia con dos transacciones reales |
| RT-05 | Pérdida de datos o fotos por respaldo incompleto o no probado | Media | Alto | Par coherente BD + `media`, sumas de verificación, copia fuera del servidor (P28), prueba de restauración periódica |
| RT-06 | Exposición de datos personales de conductores o de adjuntos | Media | Alto | `media` protegido por permiso, RBAC por recurso, sin datos personales en logs, auditoría restringida, revisión R3 de security-engineer |
| RT-07 | Fuga de secretos (`.env`, credenciales SMTP, credencial del rol propietario) al repositorio, a imágenes o a contenedores que no la necesitan | Baja | Alto | `.env` no versionado y bloqueado a agentes; `gitleaks` sobre el árbol y el historial de la rama en `security_scan`; secretos solo por entorno; credencial del propietario de la base solo en el servicio `migrate` |
| RT-08 | Cortes de red en la planta durante una inspección o una entrega: el usuario cree que guardó algo que el servidor no confirmó (DU-9) | Media | Medio | La interfaz solo da por guardado lo que el servidor confirma y lo indica; el formulario conserva lo escrito en memoria para reintentar; envío idempotente con UUID del cliente para que el reintento no duplique; inspección en borrador guardada en el servidor (RF-INS-05) |
| RT-09 | Fotos grandes (cámara de tableta o archivos) que saturan disco o red | Media | Medio | Límite de tamaño en nginx y backend, redimensionado y miniaturas, retención configurable (P12, P59, P28), alerta de espacio en disco en operación |
| RT-10 | Sin TLS en la red interna (P25): cookies de sesión interceptables | Media | Alto | Producción con TLS por defecto; servir sin TLS exige decisión explícita y queda registrada |
| RT-11 | Django 6.1 sin soporte desde 2027-12; dependencias que tarden en soportar 6.x (p. ej. extensiones de DRF) | Media | Medio | Tarea planificada de migración a Django 6.2 LTS (prevista para 2027-04); pocas dependencias de producción; `pip-audit` |
| RT-12 | Diferencias entre desarrollo en Windows y servidor Linux (fin de línea, montajes lentos, recarga en caliente) | Alta | Bajo | Todo corre en contenedores Linux; `.gitattributes` con LF; `node_modules` en volumen; sondeo de archivos en Vite si hace falta |
| RT-13 | Servidor de destino desconocido (P28): recursos insuficientes o sin Docker | Media | Alto | Requisitos mínimos documentados en la Fase 2; Compose portable; prueba de despliegue en la Fase 8 |
| RT-14 | Licencia de Redis 8 (RSALv2 / SSPLv1 / AGPLv3) no aceptable para la empresa | Baja | Medio | Uso interno sin modificar ni ofrecer como servicio; alternativa compatible Valkey (BSD) sin cambiar código (ADR-001) |
| RT-15 | Cuello de botella en aprobaciones del usuario (ADR, R3, merges) | Alta | Medio | Decisiones agrupadas por hito; resúmenes de una pantalla |
| RT-16 | Valores de mantenimiento y vida útil no disponibles (§17.3) | Alta | Medio | Todo configurable por plan; el sistema funciona sin valores ficticios; la carga de valores reales es una tarea del usuario antes de la Fase 4 |
| RT-17 | Falta de adopción por los conductores (formularios de inspección largos en el equipo de planta, P58) | Media | Alto | Flujo de inspección corto, una columna, resultados por defecto rápidos, pruebas con usuarios (ux-ui-designer) |
| RT-18 | Mensajería WhatsApp requiere internet y proveedor externo, en tensión con el despliegue local | Media | Bajo | Solo punto de extensión; decisión del usuario antes de implementarlo |
| RT-19 | Comandos de la fábrica fallan hasta que exista la infraestructura (Fase 2) | Alta | Bajo | Las tareas de la Fase 1 son de documentación y no exigen build ni pruebas; la Fase 2 deja los comandos en verde como criterio de salida |
| RT-20 | Kilometraje derivado de remolcados incoherente (enganches con fecha atrasada, tramos abiertos sin lectura, correcciones del cabezal) que desfasa llantas y mantenimiento | Media | Alto | Selector único; exclusiones GiST sin solapes; el servicio impide tramos que resten kilómetros; evento `UnitOdometerChanged` que reevalúa al remolcado; reglas de P57 sin fijar en silencio; pruebas con reloj congelado y con dos transacciones |
| RT-21 | FK compuestas y disparadores creados por `RunSQL` que desaparecen o divergen del modelo en una migración posterior | Media | Alto | Lista cerrada en `database.md`; nombre explícito y `reverse_sql`; prueba que consulta `pg_constraint` y `pg_trigger` y falla si falta alguno |
| RT-22 | Normativa ecuatoriana sin verificar (P62) precargada como si fuera vigente | Media | Medio | Catálogos editables; precarga marcada "a verificar"; ninguna regla de código depende de un valor normativo |
