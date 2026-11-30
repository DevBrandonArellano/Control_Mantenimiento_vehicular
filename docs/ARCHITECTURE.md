# Architecture

> **Quién escribe qué**: `software-architect`. Los patrones listados aquí son obligatorios para todos los agentes (las reglas de stack los enlazan). Cambiar la arquitectura exige un ADR aprobado por ti.

> **Estado**
> - Propuesta de TASK-001 (2026-11-16), aprobada con `ADR-001`. Cubre los entregables 7 a 10 de la Fase 1: diagrama de arquitectura, estructura de carpetas, estrategia de alertas y riesgos.
> - Revisada el 2026-11-24 con las decisiones del usuario DU-7 a DU-10 de TASK-002 (`CHANGE:docs-sppat-en-lugar-de-soat`, `CHANGE:p34-p18-docs-legales-offline`, `CHANGE:flota-quito-remolques`) y con las revisiones de arquitectura de TASK-002 y TASK-004.
> - Revisada el 2026-11-25 con las revisiones de TASK-001 (ISSUE-013 y ISSUE-015 a ISSUE-020): adjuntos, cabeceras de seguridad, roles de la base, actor de la auditoría, lint de `tests/` y permisos de backend-developer.
> - **Revisada el 2026-11-27 en TASK-013 para el backend en Rust** (decisión del usuario `CHANGE:stack-backend-rust`, `ADR-002` en `PROPOSED`): sin Django, DRF, Celery ni Redis. Lo que no dependía del lenguaje (módulos, grafo, alertas, auditoría, anulación lógica, RBAC, adjuntos, respaldo, decisiones abiertas) se conserva. Entra en vigor si el usuario aprueba `ADR-002` y la integración de TASK-013.
> - Corregida el 2026-11-30 en TASK-013 con las revisiones de security-engineer, code-reviewer y documentation-engineer (ISSUE-063 a ISSUE-070): fechas con `time` en lugar de `chrono`, límites de concurrencia del trabajo pesado, dependencias de los crates técnicos, firmas con objeto de entrada y lectura del grafo por la prueba de arquitectura.
> - Lo marcado **(pendiente Pnn)** depende de una pregunta abierta del usuario (sección 7 de `project-management/tasks/TASK-002.md`, fuente única de las preguntas) y no se da por resuelto.
>
> **Referencias**: "§N" sin otro documento = sección N de la especificación del usuario, `docs/SPEC_ORIGINAL.md`. "§Nombre" = sección de este documento.
>
> **Fuera de este documento**: el modelo de datos detallado (`docs/database/`, database-engineer, TASK-004), el contrato de la API (`docs/api/openapi.yaml`, api-architect) y los flujos de interfaz (`docs/ux/`). Las tecnologías y versiones están en `docs/DECISIONS.md` → ADR-001 (frontend, base de datos, infraestructura) y ADR-002 (backend); las reglas por tecnología, en `.claude/rules/stack/`.

## Visión general
**Monolito modular**: un backend en Rust (un workspace de Cargo con un crate por área de negocio y un binario `fleet`), una SPA React servida como estáticos y una base PostgreSQL única, que además guarda la cola de trabajos de los procesos automáticos. Todo se despliega con Docker Compose en un servidor de la empresa (ADR-001, ADR-002).

Por qué así:
- La especificación pide una "arquitectura modular por aplicaciones" (§2); el usuario cambió el lenguaje del backend a Rust por rendimiento (`CHANGE:stack-backend-rust`). Un monolito modular lo cumple con el menor coste operativo para una flota de una planta: un despliegue, una base, transacciones ACID entre módulos (integridad como prioridad, §17.8).
- Los módulos tienen fronteras explícitas (servicios, selectores, eventos) y en Rust esas fronteras son **crates**: Cargo impide los ciclos y la visibilidad de Rust impide que un módulo lea las tablas de otro (su SQL es privado). Cada módulo cambia por un solo motivo y la evolución (correo, WhatsApp) entra por extensión, no por reescritura.
- El backend es la única fuente de verdad (§17.7): toda regla de negocio, permiso y cálculo vive en el backend; el frontend presenta.
- **Sin broker**: los trabajos en segundo plano y las tareas periódicas se encolan en PostgreSQL en la misma transacción que el cambio que los provoca, así que un trabajo no se pierde ni se encola por un cambio revertido. Quedan cuatro contenedores en producción en lugar de seis (ADR-002).
- **Uso en navegador, en línea, dentro de la red de la empresa** (DU-9, `CHANGE:p34-p18-docs-legales-offline`): no hay versión para celular ni modo sin conexión. Toda operación, incluida la inspección, se confirma en el servidor; lo que el servidor no ha confirmado no está guardado. El equipo de planta (PC, tableta con navegador o ambos) está pendiente (P58) y no cambia la arquitectura.

```mermaid
flowchart LR
  user[Usuario en PC o tableta, navegador en la red de la empresa] --> proxy[Proxy nginx + SPA]
  proxy --> api["Backend Rust (axum)<br/>fleet serve"]
  api --> db[(PostgreSQL<br/>datos + cola de trabajos)]
  worker["Worker Rust<br/>fleet worker"] --> db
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
      backend["backend · fleet serve<br/>axum + sqlx · API REST /api/v1/,<br/>sesión, CSRF, RBAC"]
      worker["worker · fleet worker<br/>trabajos (alertas, notificaciones)<br/>y planificador de tareas periódicas"]
      migrate["migrate · fleet migrate<br/>puntual (perfil ops), rol propietario"]
      db[("db · PostgreSQL 18<br/>datos, alertas, auditoría,<br/>cola de trabajos, salida de notificaciones")]
    end
    vol_pg[["volumen pgdata"]]
    vol_media[["volumen media<br/>adjuntos y fotos"]]
    vol_bk[["volumen backups"]]
  end

  smtp["Servidor SMTP corporativo<br/>(pendiente P22)"]
  wa["Proveedor WhatsApp<br/>(futuro, no implementado)"]

  browser -- "HTTPS (certificado interno)" --> proxy
  proxy -- "/api/* y /health/* HTTP" --> backend
  proxy -. "lee archivo autorizado" .-> vol_media
  backend -- "SQL (fleet_app): datos + encola trabajos en la misma transacción" --> db
  backend -- "escribe y valida archivos" --> vol_media
  worker -- "SQL (fleet_app): toma trabajos con SKIP LOCKED" --> db
  worker -- "lee archivos" --> vol_media
  worker -. "canal correo (Fase 7, si se aprueba)" .-> smtp
  worker -. "canal WhatsApp (futuro)" .-> wa
  migrate -- "SQL (fleet_owner): migraciones" --> db
  db --- vol_pg
  backup["infra/backup/backup.sh<br/>pg_dump + archivo de media"] -.-> db
  backup -.-> vol_media
  backup -.-> vol_bk
```

Flujos:
1. **Petición de usuario**: navegador → `proxy` (HTTPS) → `backend` (`/api/v1/`). La SPA y la API comparten origen: cookie de sesión `HttpOnly` (`__Host-`, `SameSite=Strict`) + token CSRF y comprobación de `Origin`, sin CORS.
2. **Archivos** (adjuntos de mantenimiento, fotos de inspección, documentos de la empresa y de las unidades, adjuntos de novedades): se suben por la API; el backend valida el tamaño y el tipo **por el contenido** contra una lista permitida (firma de bytes; las imágenes se decodifican con límites y se recodifican con el crate `image`) y guarda en el volumen `media` con un nombre aleatorio que genera el servidor (`storage_key` UUID). Para descargar, el backend localiza el adjunto **a través de su registro padre** con el selector acotado al usuario (nunca por `storage_key`), fija `Content-Type` desde el MIME validado y `Content-Disposition` (`attachment` salvo para imágenes) y responde `X-Accel-Redirect`; nginx entrega el archivo desde una ubicación `internal` con `nosniff` y `Content-Security-Policy: sandbox`. Nunca hay URL pública de `media`. Reglas concretas: `.claude/rules/stack/backend.md` §3 e `infra.md` §3. Los metadatos viven en una tabla de adjuntos por módulo dueño (§Vínculos entre módulos).
3. **Procesos automáticos**: el caso de uso inserta el trabajo en `core_job` **dentro de su transacción**; si la transacción se revierte, el trabajo no existe. El planificador del `worker` encola las evaluaciones periódicas (con un bloqueo consultivo, así que varias réplicas no duplican) y el `worker` ejecuta los trabajos contra `db`. La evaluación periódica sigue sirviendo de reconciliación (§Estrategia de alertas).
4. **Respaldo**: `infra/backup/backup.sh` vuelca la base (incluida la cola de trabajos) y archiva `media` en el volumen `backups` (y, según P28, fuera del servidor).
5. **Migraciones**: el servicio puntual `migrate` (perfil `ops`, `fleet migrate`) es el único que recibe la credencial del rol propietario; `backend` y `worker` usan el rol de ejecución, con privilegios mínimos, y no arrancan si hay migraciones pendientes (`database.md` §1, `infra.md` §1).

## Módulos
### Backend (`src/backend/crates/`)
Cada módulo es un crate `fleet-<módulo>` con capas internas `api` → `service`/`selectors` → `domain`, más `db` (SQL privado del módulo). Estructura y nomenclatura: `.claude/rules/stack/backend.md` §2.

| Módulo | Responsabilidad | Ruta | Depende de | Agente dueño |
|---|---|---|---|---|
| core | Núcleo técnico sin negocio: errores tipados y traducción de errores de la base por nombre de restricción, configuración, reloj, contexto de petición (actor, IP, `request_id`), tipos de autenticación (`CurrentUser`, `Permission`, `ActorId`), registro de rutas con acceso declarado, paginación, almacenamiento de archivos, cola de trabajos y planificador de tareas periódicas, tipos de los bloques comunes (catálogo, trazabilidad, anulación, adjunto), almacén de parámetros globales escalares (`core_setting`: guarda y lee; el servicio que cambia un parámetro y lo audita vive en el módulo dueño de su significado, §Dónde viven los catálogos) | `crates/core` | — | backend-developer (tablas: database-engineer) |
| audit | Registro de auditoría append-only: servicio de escritura (Fase 3) y consulta (Fase 7) | `crates/audit` | core | backend-developer / database-engineer |
| users | Usuarios, los cinco roles fijos (un rol por usuario) y su matriz de permisos, autenticación (Argon2id), sesión de servidor, CSRF, límite de intentos, `/me` | `crates/users` | core, audit | backend-developer / database-engineer |
| alerts | Motor de alertas genérico: rasgo `AlertRule`, evaluación, deduplicación, ciclo de vida, configuración por tipo y umbrales. No conoce los dominios | `crates/alerts` | core, audit, users | backend-developer / database-engineer |
| notifications | Centro de notificaciones y canales (aplicación; correo y WhatsApp preparados), bandeja de salida | `crates/notifications` | core, users, alerts | backend-developer / database-engineer |
| vehicles | Unidades de la flota mixta, motorizadas y remolcadas (DU-10), con sus catálogos: tipos de unidad, configuraciones MTOP, reglas de enganche entre tipos, marcas y modelos. Estados operativos y retenciones genéricas; lecturas de kilometraje y su corrección auditada; historial de enganche (agrupación funcional ENG); **selector único de kilometraje** de cualquier unidad, actual o en un instante pasado | `crates/vehicles` | core, audit, users, alerts | backend-developer / database-engineer |
| documents | Documentación legal de la empresa y de las unidades (DU-8, DU-10): catálogo de tipos de documento (nivel empresa o unidad, tipos de unidad a los que aplica, si vence, antelación, adjunto), documentos, vencimientos y su alerta. El SPPAT va dentro de la matrícula, sin tipo propio (DU-7). Un documento vencido solo alerta, nunca bloquea (DU-8). MILESTONE-05 | `crates/documents` | vehicles + niveles inferiores | backend-developer / database-engineer |
| drivers | Conductores, licencias, renovaciones y vencimientos, catálogo de categorías de licencia ANT y puntos de licencia (DU-10) | `crates/drivers` | core, audit, users, alerts | backend-developer / database-engineer |
| maintenance | Planes preventivos, mantenimientos preventivos y correctivos, repuestos, costos, garantías; catálogos de tipos de mantenimiento y talleres | `crates/maintenance` | vehicles + niveles inferiores | backend-developer / database-engineer |
| tires | Llantas, esquema de posiciones de cada unidad, montaje, rotación, reparación, retiro, vida útil; catálogo de motivos de retiro | `crates/tires` | vehicles + niveles inferiores | backend-developer / database-engineer |
| inspections | Plantillas configurables, inspección semanal, resultados por elemento, fotos, defectos | `crates/inspections` | vehicles + niveles inferiores; además drivers (si P15 lo decide) | backend-developer / database-engineer |
| incidents | Novedades que reporta el conductor y gestiona el Supervisor; su definición (entidad, estados, flujo, si incluye accidentes) está pendiente (P21). MILESTONE-05 | `crates/incidents` | vehicles + niveles inferiores | backend-developer / database-engineer |
| assignments | Entrega, devolución, historial de uso, política de elegibilidad y correspondencia tipo de unidad y peso → categorías de licencia permitidas (DU-10) | `crates/assignments` | vehicles, drivers, inspections; además maintenance (si P9 lo decide) e incidents (si P21 o P54 lo deciden) | backend-developer / database-engineer |
| reports | Dashboard, indicadores, reportes de costos (solo lectura) | `crates/reports` | selectores de todos los módulos | backend-developer |

Crates técnicos, fuera del grafo de negocio:
| Crate | Responsabilidad | Ruta | Dueño |
|---|---|---|---|
| server | Binario `fleet` (`serve`, `worker`, `migrate`, `healthcheck`, `check-config`, `bootstrap-admin`). **Raíz de composición**: monta el `AppState`, une los registros de rutas, aplica las capas HTTP (id de petición, traza, cabeceras, sesión, CSRF), registra las reglas de alerta y despacha los trabajos por `KIND` (despachador público `jobs::Dispatcher`). Es el único crate que depende de todos los módulos. Ningún crate de producción depende de él; solo el crate de integración `fleet-tests`, que usa su router y su despachador | `crates/server` | backend-developer |
| test-support | Solo pruebas y solo lo genérico: base `test_*` por prueba, `AppState` de prueba, reloj fijo, consulta de trabajos encolados y ayudas de SQL en bruto. **Depende solo de `core`**: si dependiera de `server` o de un módulo, las pruebas de ese módulo lo compilarían dos veces (ciclo de dependencias de desarrollo con tipos duplicados). Por eso no tiene constructores de entidades: cada módulo tiene los suyos en su módulo `fixtures`, detrás de la función `test-fixtures`, que solo activan las `[dev-dependencies]` del propio módulo y de los módulos que ya dependen de él (directamente o en cadena desde su propia `test-fixtures`), y `fleet-tests`; el workspace usa `resolver = "3"` y `build` comprueba que el binario `fleet` no la incluye (`.claude/rules/stack/testing.md` §3, Constructores). Las dependencias de desarrollo no añaden aristas al grafo de módulos (lo comprueba la prueba de arquitectura). La ejecución de trabajos con el despachador real vive en `fleet-tests` | `crates/test-support` | backend-developer |
| schema-tests | Solo pruebas del esquema: restricciones, disparadores, privilegios, `SECURITY DEFINER`, dirección de las FK, ida y vuelta de las migraciones. Depende de `core` y `test-support` | `crates/schema-tests` | database-engineer |
| fleet-tests (en `tests/`) | Pruebas de integración, contrato, reglas de negocio y humo. Puede depender de todos los crates, incluido `server`; nada depende de él | `tests/` | qa-automation, integration-engineer |

"backend-developer / database-engineer": las migraciones SQL del módulo (`src/backend/migrations/`) son de database-engineer; el código del crate (incluidas sus consultas en `db`), de backend-developer (`.claude/rules/stack/backend.md` §2). Un crate de módulo se crea en la fase que lo implementa.

Prefijo de tabla = nombre del módulo (`<módulo>_<entidad>`, `.claude/rules/stack/database.md` §5): `core_`, `audit_`, `users_`, `alerts_`, `notifications_`, `vehicles_`, `documents_`, `drivers_`, `maintenance_`, `tires_`, `inspections_`, `incidents_`, `assignments_`.

### Dónde viven los catálogos
**Decisión (propuesta)**: cada catálogo vive en el módulo que es dueño de su significado; no hay módulo `catalogs`. Los parámetros escalares globales viven en `core_setting`.

| Alternativa | Coste |
|---|---|
| *Módulo `catalogs` central* (versión del 2026-11-16) | Cambia por los motivos de todos los dominios (rompe la responsabilidad única). Varios catálogos gobiernan lógica (`is_motorized` del tipo de unidad, nivel del tipo de documento) y otras tablas los protegen con FK compuestas: su significado es del dominio. Las tablas que cruzan dos catálogos (tipo de unidad × categoría de licencia) obligarían a `catalogs` a conocer ambos dominios |
| **Cada catálogo en su módulo de dominio** (elegida) | La pantalla de configuración de catálogos llama a varios recursos de la API (la agrupa el módulo de frontend `catalogs`). El bloque común de catálogo (código, nombre, activo, orden) se define una vez: columnas en `docs/database/` y tipo Rust en `core` (DRY) |

| Catálogo | Módulo | Tablas (detalle en `docs/database/`, TASK-004) |
|---|---|---|
| Tipos de unidad (motorizado o remolcado), configuraciones MTOP, reglas de enganche entre tipos, marcas, modelos | `vehicles` | `vehicles_unit_type`, `vehicles_axle_configuration`, `vehicles_unit_type_coupling_rule`, `vehicles_*` |
| Categorías de licencia ANT | `drivers` | `drivers_license_category` |
| Correspondencia tipo de unidad y peso → categorías permitidas | `assignments` | `assignments_license_category_rule` |
| Tipos de documento y tipos de unidad a los que aplican | `documents` | `documents_document_type`, `documents_document_type_unit_type` |
| Tipos de mantenimiento, talleres | `maintenance` | `maintenance_*` |
| Motivos de retiro de llantas, esquemas de posiciones | `tires` | `tires_*` |
| Plantillas de inspección | `inspections` | `inspections_template` y sus hijas |
| Configuración por tipo de alerta y umbrales | `alerts` | `alerts_alert_rule`, `alerts_alert_rule_threshold` |
| Parámetros escalares (puntos iniciales, vigencia de licencia, definición de semana) | almacén en `core`; cada clave la declara y la edita el módulo dueño de su significado | `core_setting` |

Estos nombres son los de referencia; `docs/database/` (TASK-004) los usa.

**Parámetros de `core_setting`**: `core` solo guarda y lee valores (no puede depender de `audit`, que está por encima). Cada módulo declara sus claves como constantes tipadas (`SettingKey<T>` con su validación) en su crate (p. ej. `drivers` los puntos iniciales y la vigencia de la licencia; `inspections` la definición de semana), y su servicio `update_<parámetro>(state, ctx, input)` (la entrada lleva el valor y el motivo) valida, escribe con la función de bajo nivel de `core` y llama a `fleet_audit::record` en la misma transacción. La pantalla de configuración llama al recurso de cada módulo. Alternativa descartada: un servicio genérico en `core` con un puerto de auditoría inyectado; añade una indirección para un solo caso y deja la validación lejos del dominio que la entiende.

Por qué la correspondencia de categorías va en `assignments` y no en `drivers`: cruza un dato de `vehicles` (tipo de unidad y peso) con uno de `drivers` (categoría), y su único consumidor es la política de elegibilidad. En `drivers` obligaría a `drivers` a depender de `vehicles`. El crate `assignments` se crea con esta tabla en el hito en que se precargue (MILESTONE-05 según TASK-004) y recibe el resto en MILESTONE-06.

### Frontend (`src/frontend/src/modules/`)
Un módulo por funcionalidad, alineado con el backend: `auth`, `dashboard`, `vehicles` (incluye el enganche), `documents`, `drivers`, `maintenance`, `tires`, `inspections`, `incidents`, `assignments`, `alerts` (centro de notificaciones), `reports`, `users`, `audit`, `catalogs` (pantalla de configuración que agrupa los catálogos de cada módulo). Dueño: frontend-developer. Cada módulo se crea en la fase que lo implementa.

### Infraestructura y pruebas
| Componente | Ruta | Dueño |
|---|---|---|
| Compose, Dockerfiles, nginx, respaldo, scripts | `compose*.yaml`, `infra/` | devops-engineer |
| Migraciones SQL y pruebas del esquema | `src/backend/migrations/`, `src/backend/crates/schema-tests/` | database-engineer |
| Roles y extensiones de PostgreSQL | `src/database/initdb/` | database-engineer |
| Pruebas de integración, contrato y reglas de negocio | `tests/` (crate `fleet-tests` del workspace) | qa-automation, integration-engineer |
| Pruebas de los scripts de `src/database/` (shell, sin Rust) | `tests/database/`, `tests/integration/database/` | qa-automation, integration-engineer |

## Reglas de dependencia entre módulos
**Dentro de cada crate** (capas): `api` → `service` / `selectors` → `domain`; `service` y `selectors` usan `db`.
- `domain` no usa sqlx, axum, tower, tokio ni E/S: funciones y tipos puros.
- `api` no contiene reglas de negocio ni SQL: solo llama a `service` y `selectors`.
- `db` es `pub(crate)`: ningún otro crate ejecuta SQL sobre las tablas de este módulo.
- `jobs` (manejadores de trabajos) son delgados: delegan en `service`.

**Entre módulos** (grafo acíclico, de abajo arriba):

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
(Es un grafo de **dependencia permitida**, no de uso: la flecha va del módulo inferior al que puede depender de él. Un módulo puede depender de cualquier módulo del que le llegue un camino de flechas, no solo de los contiguos; dos módulos sin camino entre ellos no pueden depender uno del otro. Las de trazo discontinuo solo existen si el usuario decide la regla. `reports` lee de todos los dominios, por eso se dibujan todas sus flechas. `server` está fuera del grafo, encima de todo: compone pero no aporta reglas.)

1. Un módulo solo depende de módulos inferiores según el grafo (dependencia en su `Cargo.toml`) y solo usa lo que exportan en `lib.rs`: `service`, `selectors`, `events`, tipos de dominio públicos, `permissions` y la API pública de `alerts`/`core`. Nunca lee las tablas de otro módulo por SQL. **Las FK siguen la misma dirección que las dependencias**: una tabla solo apunta a tablas de su módulo o de módulos inferiores (§Vínculos entre módulos), con la única excepción de la regla 5.
2. Los módulos sin camino entre ellos son independientes entre sí: `documents`, `maintenance`, `tires`, `inspections` e `incidents` (todos sobre `vehicles`) no dependen unos de otros, y `drivers` no depende de `vehicles` ni de ninguno de ellos. Si el usuario decide vincular defectos de inspección o novedades con mantenimiento (P36), la dirección se fija en un ADR.
   - **Conductor de la inspección (arista `drivers → inspections`, si P15)**: hoy la inspección guarda solo quién la registra (columna de actor, regla 5); el conductor de una inspección de entrega o recepción se obtiene por la asignación. Si P15 exige guardar un conductor distinto de quien inspecciona también en las inspecciones sin asignación, el grafo admite la arista sin ciclo (`drivers` no depende de `inspections` y `assignments` ya está encima de ambos). Se añade así: flecha continua en el diagrama, grafo de la prueba de arquitectura y orden de capas de la prueba de dirección de FK actualizados, dependencia `fleet-drivers` en `crates/inspections/Cargo.toml` e `inspections_inspection.driver_id` con FK a `drivers` en una migración. Al ser un cambio del grafo, entra con la tarea que implemente P15 y la revisión de software-architect; no necesita ADR propio porque la flecha discontinua ya lo prevé.
   - **Taller de una reparación de llanta**: queda como texto en `tires`. `tires` y `maintenance` no tienen camino entre ellos, así que no hay FK a `maintenance_provider`. Coste: los informes no agrupan de forma fiable las reparaciones de llantas por taller. Si el usuario pide costos por taller que incluyan llantas, se decide en un ADR entre (a) llevar el catálogo de talleres a un módulo inferior a ambos, que se crearía para eso, o (b) añadir la arista `maintenance → tires` y registrar la reparación como mantenimiento. No se baja de nivel ahora (KISS: sin consumidor que lo exija).
3. `alerts` es un motor genérico: no conoce los dominios. Cada módulo implementa sus reglas de alerta (rasgo `AlertRule` de `alerts`) y `server` las registra; los módulos piden evaluar a `alerts` (llamada hacia abajo). Así se añade un tipo de alerta sin editar el motor.
4. Los eventos de dominio de un módulo solo los consumen el propio módulo o módulos superiores (la suscripción se declara en `server`). Lo que un módulo superior necesita que ocurra en uno inferior lo hace llamando a su servicio (p. ej. `assignments` llama a `fleet_vehicles::service::record_odometer_reading` al recibir un vehículo).
5. **Excepción única y cerrada a la dirección de las FK: el actor.** `audit` está debajo de `users` (porque `users` audita inicios de sesión y cambios de usuarios) y los bloques comunes llevan `created_by_id` y `voided_by_id`; todos necesitan señalar a un usuario. Por eso **cualquier módulo puede tener columnas de actor** (`actor_id`, `created_by_id`, `voided_by_id`, `authorized_by_id`…) con FK a `users_user(id)` y `ON DELETE RESTRICT`, sin depender del crate `fleet-users` ni leer sus tablas: en el código el actor es `core::auth::ActorId` (los módulos superiores a `users` leen los datos del usuario por sus selectores; `core` y `audit` no los leen). Ninguna otra FK puede apuntar hacia arriba. Alternativas descartadas:
   - *Poner `audit` encima de `users`*: `users` no podría auditar sus propias operaciones críticas sin invertir la llamada con eventos, y la auditoría dejaría de estar en la misma transacción.
   - *Guardar el actor sin FK (entero suelto)*: se pierde la integridad referencial del dato más importante de la trazabilidad, a cambio solo de una regla más pura.
   - *Llevar el usuario a `core`*: mezcla autenticación y roles en el núcleo técnico, que debe quedar sin negocio.
   - En la auditoría el actor es `actor_id` **anulable** más `actor_username` (texto **`NOT NULL`**: con un nombre nulo la comparación daría `NULL` y el `CHECK` la dejaría pasar), con un `CHECK` en los dos sentidos, `actor_username IS NOT NULL AND (actor_id IS NULL) = (actor_username LIKE 'system:%')`: sin usuario, el nombre es `system:<tarea>` (procesos automáticos); con usuario, guarda su nombre en el momento del hecho y nunca empieza por `system:`, de modo que un usuario real no puede figurar como proceso automático. Así cabe `system:<tarea>` sin un usuario ficticio, y el registro sigue siendo legible aunque el usuario cambie de nombre.
6. `reports` está arriba del todo y ningún módulo depende de él (solo `server`, que lo compone).
7. Frontend: un módulo importa de otro solo por su `index.ts`; `components/`, `hooks/`, `services/` y `utils/` no importan de `modules/`.

Se hace cumplir así: Cargo impide los ciclos entre crates; la **prueba de arquitectura** de `server` (`backend.md` §3, dentro de `test_unit`) **lee este documento** (las aristas continuas `a --> b` del diagrama anterior, que es la fuente única del grafo) y falla si un `Cargo.toml` declara una dependencia `fleet-*` fuera de él o si un crate técnico rompe su regla (§Módulos), si un `domain` usa sqlx, axum, tower, tokio o E/S, o si una ruta se registra fuera de `core::http`; `no-restricted-imports` de ESLint (frontend), dentro del comando `lint`. La dirección de las FK la revisa software-architect en cada tarea de modelo de datos y la comprueba una prueba de `schema-tests` que lee `pg_constraint` y ordena las tablas por el módulo de su prefijo con el mismo orden de capas que la prueba de arquitectura; admite como único destino hacia arriba `users_user` en columnas de actor (regla 5) y falla con cualquier otro.

### Vínculos entre módulos
**Principio**: la tabla genérica vive en el módulo inferior y el vínculo con el registro de dominio vive en el módulo de ese dominio. Ningún módulo inferior guarda una FK hacia uno superior ni hacia uno sin camino en el grafo (salvo las columnas de actor de la regla 5).

| Caso | Tabla genérica (módulo inferior) | Vínculo (módulo del dominio) |
|---|---|---|
| Adjuntos y fotos | Bloque de columnas común definido una vez en `docs/database/` (nombre original, MIME, tamaño, `sha256`, `storage_key`, `CHECK` comunes) y servicio de almacenamiento de `core` | Una tabla concreta por cada tabla dueña (un módulo puede tener varias) con FK `NOT NULL` a su registro: `maintenance_attachment`, `inspections_photo`, `documents_vehicle_document_attachment`, `documents_company_document_attachment`, `incidents_attachment`… Sin arco de FK nulas. El bloqueo de una inspección finalizada se aplica dentro de `inspections` |
| Alertas | `alerts_alert` con tipo, clave de deduplicación, prioridad, estado y tipo de sujeto (código) | `<dominio>_alert_link(alert_id UNIQUE, <registro>_id)` en el módulo de la regla: p. ej. `maintenance_alert_link`, `documents_alert_link`, `drivers_alert_link` |
| Retenciones de la unidad | `vehicles_vehicle_hold` (motivo, desde, hasta, liberación) sin FK al origen | El registro superior que la origina guarda la FK a la retención, o una tabla `<dominio>_<registro>_hold` en su módulo (p. ej. `inspections_inspection_hold(hold_id UNIQUE, inspection_id)`) |
| Cambios de estado de la unidad | `vehicles_vehicle_status_change` sin FK al origen | Igual que las retenciones: la FK la guarda el registro de `maintenance` o `assignments` que causa el cambio |
| Esquema de llantas de la unidad | Configuración MTOP en `vehicles` | Tabla de asignación del esquema de posiciones a la unidad en `tires` (no `vehicles_vehicle.tire_layout_id`) |

- La integridad tras restaurar un respaldo (cada adjunto referenciado existe en `media` y su `sha256` coincide) se comprueba recorriendo las tablas de adjuntos que declaran el bloque común (lista registrada en `docs/database/` y comprobada por `schema-tests`), no con una tabla central.
- Alternativa descartada para adjuntos: tabla central en `core` más tablas de unión por módulo. La exclusividad "un adjunto, un solo dueño" deja de ser declarativa (cruza tablas) y exigiría un disparador fuera de la lista cerrada de `database.md`.
- Alternativa descartada: arco exclusivo de FK nulas en la tabla genérica (TASK-004 v1). Es declarativo, pero apunta de un módulo inferior a todos los superiores y obliga a migrar la tabla genérica cada vez que aparece un dueño nuevo.

## Patrones obligatorios
| Patrón | Dónde aplica | Motivo |
|---|---|---|
| Servicios de aplicación (casos de uso) con una transacción sqlx (`begin` … `commit`) | `crates/*/src/service` | Un solo lugar por operación para validar, escribir, auditar y encolar; transacciones (§13) |
| Selectores de lectura | `crates/*/src/selectors` | Frontera de lectura entre módulos; consultas acotadas al usuario (anti-IDOR) |
| SQL privado del módulo, comprobado en compilación | `crates/*/src/db` (`sqlx::query!`) | Ningún módulo lee tablas ajenas; una consulta que no encaja con el esquema no compila |
| Dominio puro | `crates/*/src/domain` | Reglas probables sin base; la lógica no conoce HTTP ni la base (coding-standards §4) |
| Selector único de kilometraje de la unidad | `crates/vehicles/src/selectors` | Una sola definición del kilometraje de cualquier unidad (lecturas propias, hubodómetro o derivado del enganche), actual o en un instante pasado (§Kilometraje de las unidades) |
| Restricción declarativa + traducción por nombre | migraciones SQL + mapa restricción → error de cada módulo + `core::db_error` | La regla se escribe una vez, en la base (DRY); el servicio no la reprograma y da el error accionable; la base la garantiza ante concurrencia |
| Vínculo en el módulo del dominio | adjuntos, alertas, retenciones, cambios de estado | FK en la dirección del grafo de módulos (§Vínculos entre módulos) |
| Puertos solo donde hay varias implementaciones | reloj (`Clock`, rasgo síncrono), canales de notificación (`NotificationChannel`, puerto implementado como `enum` con una variante por canal, sin rasgo asíncrono; `backend.md` §1) | Inversión de dependencias donde aporta; canales futuros sin tocar el dominio. El almacenamiento es una implementación concreta (KISS) |
| Trabajo pesado con límite de concurrencia | Argon2 y decodificación de imágenes (`core::limits`) | Un pico de inicios de sesión o de subidas no agota la memoria del contenedor: semáforo con espera máxima y 503; presupuesto de memoria comprobado al arrancar (`backend.md` §1) |
| Raíz de composición única | `crates/server` | Un solo lugar conoce todos los módulos: rutas, reglas de alerta y suscripciones a eventos se añaden sin editar al publicador ni al motor (abierto/cerrado) |
| Cola de trabajos transaccional (outbox) | `core::jobs`, tabla `core_job` | Los efectos posteriores se encolan en la misma transacción: sin trabajos perdidos ni fantasmas si la transacción se revierte |
| Eventos de dominio como trabajos | `crates/*/src/events`, despacho en `server` | Desacoplar efectos (alertas, notificaciones) entre módulos |
| Motor de alertas con reglas registradas (estrategia) | `crates/alerts`, `crates/*/src/rules.rs` | Nuevos tipos sin editar el motor (abierto/cerrado) |
| Deduplicación por clave + índice único parcial | alertas, notificaciones, trabajos pendientes | Sin alertas, envíos ni evaluaciones duplicados para el mismo evento (§9) |
| Bandeja de salida (outbox) de notificaciones | `crates/notifications` | Envío idempotente y reintentable, separado de la transacción de negocio |
| Auditoría explícita en la misma transacción | servicios de operaciones críticas | Valores anteriores y nuevos, actor, IP (§12) |
| Anulación lógica | entidades históricas | No borrar historial (§12) |
| Creación idempotente con UUID del cliente | inspecciones y sus fotos | Un reenvío tras un fallo de red no duplica la inspección (no es un modo sin conexión, DU-9). El registro existente solo se devuelve a quien lo creó; con el UUID de otro actor, `Conflict` sin datos. El UUID del cliente nunca es el `storage_key` (`database.md` §1) |
| RBAC denegado por defecto + acceso declarado por ruta + alcance por recurso | `core::http::Routes`, `crates/*/src/api`, selectores | Permisos verificados en el backend (§11): una ruta no se puede registrar sin declarar su acceso |
| Política de elegibilidad compuesta | `crates/assignments/src/domain` | Las reglas de seguridad de asignación (§Decisiones abiertas) se añaden como comprobaciones sin reestructurar |
| Errores tipados + traductor central | `core::error::AppError` (`IntoResponse`) | Manejo centralizado de errores (§13) sin filtrar detalles |
| Contrato primero | `docs/api/openapi.yaml` → DTO del backend, `api.gen.ts`, pruebas de contrato | Una sola definición de la API; frontend y backend no divergen |
| Configuración por entorno con fallo al arrancar | `core::config`, `.env`, `fleet check-config` | Secretos fuera del código; misma imagen en todos los entornos; producción segura por defecto |

### Política de elegibilidad de la asignación
Cada comprobación es una función pura en `assignments/src/domain` que se activa solo cuando el usuario decide la regla; mientras no la decida, ni se rechaza ni se permite por defecto en silencio. **Qué hace el sistema mientras una comprobación está sin decidir lo decide también el usuario**, por comprobación: (a) la operación de asignación no se habilita en producción hasta que la regla esté decidida, o (b) la asignación se permite y la comprobación aparece al autorizador como "pendiente de decisión", sin aplicarse. La arquitectura admite las dos con la misma política compuesta; ninguna se elige aquí (es una regla de seguridad operativa, RT-01). Se ejecutan en el servicio con `SELECT ... FOR UPDATE` sobre la unidad y el conductor, no en disparadores (`database.md` §1).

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
- El enganche (historial tractocamión ↔ semirremolque o remolque) vive en `vehicles`: el kilometraje derivado y el de la unidad cambian por el mismo motivo. No hay módulo propio.
- **Una sola definición**: `vehicles/src/selectors` expone un selector parametrizado (p. ej. `unit_km(conn, unit_id, at: Option<OffsetDateTime>)` y su versión por lotes) que calcula en una consulta SQL comprobada en compilación el kilometraje de cualquier unidad: lecturas propias de una motorizada, hubodómetro de una remolcada que lo tenga o suma de los tramos de enganche no anulados. Con `at = None` da el valor actual; con un instante, el valor en ese instante. `tires` (vida útil), `maintenance` (kilometraje restante) y las reglas de alerta lo usan solo a través de este selector. No se crea una vista SQL salvo que `reports` la necesite, con justificación en `docs/database/`.
- Precedencia hubodómetro/derivado, kilometraje inicial del remolcado y efecto de una corrección del cabezal sobre un tramo cerrado: pendientes (P57) [SO]. El selector admite cualquiera de las respuestas; no se fija ninguna en silencio.
- **Reevaluación del remolcado**: `vehicles` encola, en la transacción del cambio, el evento `UnitOdometerChanged { unit_id }` para la unidad cuya lectura cambia y para cada remolcado afectado cuando se confirma o se anula una lectura del cabezal enganchado, se registra o anula un enganche o desenganche, o se aprueba una corrección del cabezal (RF-ENG-05). `server` lo entrega a `maintenance` y `tires` (módulos superiores), que piden a `alerts` la evaluación de sus tipos para esa unidad.
- Integridad física del enganche (sin solapes por remolcado, desenganche no anterior al enganche): restricciones de exclusión GiST y `CHECK` (`database.md` §1). El número de remolcados por cabezal es P55.

## Estructura de carpetas
```
/                                   raíz del repositorio
  compose.yaml                      pila base / producción (devops-engineer)
  compose.override.yaml             desarrollo y pruebas, perfiles test y tools (devops-engineer)
  .env.example                      variables documentadas, sin secretos
  src/
    backend/                        workspace de Cargo (backend-developer; migrations/ y schema-tests/: database-engineer)
      Cargo.toml  Cargo.lock  rust-toolchain.toml  rustfmt.toml  clippy.toml  deny.toml
      .sqlx/                        datos de consultas para compilar sin base (generados)
      migrations/                   migraciones SQL reversibles de sqlx
      scripts/                      check-sqlx-offline.sh
      crates/
        core/ audit/ users/ alerts/ notifications/
        vehicles/ documents/ drivers/ maintenance/ tires/ inspections/ incidents/
        assignments/ reports/
        server/                     binario fleet y raíz de composición
        test-support/  schema-tests/
    frontend/                       React + Vite (frontend-developer)
      src/
        app/ layouts/ modules/ components/ hooks/ services/ types/ utils/ styles/
    database/                       database-engineer
      initdb/                       roles y extensiones de PostgreSQL
      scripts/                      verificación de integridad
  infra/                            devops-engineer
    docker/                         backend.Dockerfile (dev, builder, runtime), frontend.Dockerfile (+ .dockerignore)
    nginx/                          proxy, SPA, /media interno, TLS
    backup/                         backup.sh, restore.sh, verify.sh
    scripts/                        ensure-env.sh y utilidades
    security/                       configuración de gitleaks
  tests/                            crate fleet-tests, miembro del workspace (qa-automation, integration-engineer)
    support/                        aplicación en proceso, clientes por rol, validador de contrato
    integration/                    API + contrato (incluye smoke/); integration/database/: suite de shell de initdb
    business_rules/                 escenarios de reglas de negocio
    database/                       suites de shell de src/database/ (sin Docker)
    e2e/                            Playwright (Fase 8)
  docs/                             documentación (cada documento con su dueño)
```
El árbol detallado de cada área está en su regla de stack (`.claude/rules/stack/*.md` §2) y coincide con `factory.config.json → paths`.

**Diferencias con la estructura sugerida (especificación §15) y su justificación**:
| Cambio | Justificación |
|---|---|
| Código en `src/backend/` y `src/frontend/` (no en la raíz) | Rutas por área de la fábrica (`factory.config.json → paths`): cada agente escribe solo en la suya |
| Backend en crates de Cargo en lugar de "aplicaciones" de Django | El lenguaje cambió a Rust (ADR-002); el crate es la unidad de módulo de Rust y hace cumplir la frontera (dependencias declaradas, SQL privado) |
| `crates/core` añadido | Núcleo técnico compartido (errores, reloj, contexto, rutas, archivos, cola de trabajos, bloques comunes) para no duplicarlo en cada módulo (DRY) |
| `crates/server`, `test-support` y `schema-tests` añadidos | Raíz de composición y binario único; apoyo de pruebas; pruebas del esquema con dueño propio (database-engineer) |
| `crates/documents` añadido | La documentación legal de la empresa y de las unidades entra al alcance por decisión del usuario (2026-11-16, ampliada el 2026-11-24 con DU-10); tiene catálogo, vencimientos y alertas propios |
| `crates/incidents` añadido | Las "novedades" (§8, §11, Fase 5) no tienen módulo en la especificación; las reporta el conductor y las gestiona el Supervisor, con un ciclo propio. Su definición está pendiente (P21); si el usuario las reduce a un campo de la inspección o de la devolución, el crate no se crea |
| Sin módulo `catalogs` | Cada catálogo vive en el módulo dueño de su significado (§Dónde viven los catálogos); la pantalla de configuración los agrupa en el frontend |
| `notifications` se divide en `alerts` + `notifications` | Motivos de cambio distintos: las reglas de alerta cambian con el negocio; los canales, con las integraciones (responsabilidad única) |
| Frontend: sin `src/pages` de primer nivel; páginas en `modules/<module>/pages` | Cada funcionalidad queda junta (páginas, componentes, hooks y API); `pages` global mezclaría módulos |
| Frontend: `src/app` y `src/styles` añadidas | Arranque (router, proveedores, guardas) y entrada de Tailwind con lugar propio |
| Las demás carpetas sugeridas se conservan con el mismo nombre | `vehicles`, `drivers`, `maintenance`, `tires`, `inspections`, `assignments`, `users`, `audit`, `reports`; `components`, `modules`, `services`, `hooks`, `types`, `layouts`, `utils` |

## Procesos en segundo plano (trabajos y tareas periódicas)
Sustituye a Celery + Redis (ADR-002). Mecanismo concreto: `.claude/rules/stack/backend.md` §3; tablas: `database.md` y `docs/database/`.

- **Cola**: tabla `core_job` (tipo `KIND`, carga útil JSON, estado `PENDING`/`RUNNING`/`DONE`/`FAILED`, intentos, próxima ejecución, último error sin datos sensibles, `request_id` de origen, clave de deduplicación opcional con índice único parcial para los pendientes).
- **Encolar** es una inserción en la transacción del caso de uso: si se revierte, el trabajo no existe; si confirma, el trabajo existe. No hay "tras el commit".
- **Ejecutar**: el `worker` reserva un trabajo con `FOR UPDATE SKIP LOCKED` (varias réplicas no toman el mismo), ejecuta el manejador que `server` asocia a su `KIND`, lo marca `DONE` o lo reprograma con espera exponencial hasta un máximo de intentos (`FAILED`, registrado y visible para operación), y recupera los que quedaron `RUNNING` tras una caída. Entrega **al menos una vez**: todo manejador es idempotente.
- **Periódicas**: el planificador del `worker` mira cada minuto `core_periodic_task` y, con un bloqueo consultivo por tarea, encola la que toca y anota la ejecución en la misma transacción. Una réplica más de `worker` no duplica pasadas; un reinicio no pierde la que tocaba.
- **Limpieza**: un trabajo periódico borra los trabajos `DONE` antiguos, las sesiones caducadas y los contadores de intentos vencidos (tablas técnicas, `database.md` §1).

```mermaid
sequenceDiagram
  participant S as Servicio del módulo (p. ej. vehicles)
  participant DB as PostgreSQL
  participant W as worker
  participant D as server (despacho por KIND)
  participant E as alerts (motor)
  participant N as notifications
  S->>DB: transacción: kilometraje + auditoría + core_job(UnitOdometerChanged)
  DB-->>S: commit (los tres o ninguno)
  W->>DB: reserva trabajo (FOR UPDATE SKIP LOCKED)
  W->>D: KIND = vehicles.unit_odometer_changed
  D->>E: maintenance y tires piden evaluar sus tipos para la unidad
  E->>DB: upsert por dedup_key (índice único parcial) + vínculo del dominio + core_job(AlertRaised)
  W->>D: KIND = alerts.alert_raised
  D->>N: notificación en bandeja de salida (clave idempotente)
  Note over N: canal en la aplicación (Fase 4), correo (Fase 7 si se aprueba), WhatsApp (futuro)
  W->>DB: trabajo DONE
```

## Estrategia de alertas automáticas
Fases (ROADMAP aprobado, `CHANGE:roadmap-c1-c3`): el **núcleo del motor** (entidad de alerta, evaluación por evento y programada, tipos y prioridades de la especificación, visualización en la aplicación) llega en la **Fase 4** con las alertas por kilometraje como primer uso. Envío por correo, destinatarios, escalamiento y el resto de tipos llegan en la **Fase 7** reutilizando el mismo motor.

### Componentes
- **`AlertRule`** (estrategia; rasgo de `alerts` con métodos asíncronos de despacho estático, `backend.md` §1): una por tipo de alerta, en el `rules.rs` del módulo dueño. Expone el tipo, cómo encontrar candidatos en una evaluación completa (`scan`) y para un sujeto concreto (`evaluate_subject`). Devuelve **candidatos** (`AlertCandidate`: tipo, tipo de sujeto, sujeto, clave de deduplicación, prioridad, descripción, datos del cálculo) y escribe su vínculo de dominio cuando el motor se lo pide; no escribe alertas.
- **Registro de reglas** en `server` (raíz de composición): la lista de reglas activas y, para cada tipo, la función que evalúa y el enlazador del módulo dueño.
- **Servicio de evaluación** (`alerts::service`): reconcilia candidatos con las alertas existentes (crear, actualizar, escalar, resolver) dentro de una transacción y encola `AlertRaised`, `AlertEscalated` o `AlertResolved`. Al crear una alerta llama al enlazador de la regla, que escribe la fila de `<dominio>_alert_link` en el módulo dueño dentro de la misma transacción (§Vínculos entre módulos).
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
- **Por evento**: el servicio que cambia un dato relevante llama, dentro de su transacción, a `fleet_alerts::service::request_evaluation(conn, subject, alert_types)`, que encola el trabajo `alerts.evaluate_subject` (con clave de deduplicación, para no encolar dos veces la misma evaluación pendiente). Los defectos críticos se evalúan así, sin esperar a la evaluación periódica. Los cambios de kilometraje llegan a `maintenance` y `tires` por el evento `UnitOdometerChanged` de `vehicles`, que incluye a los remolcados afectados (§Kilometraje de las unidades).
- **Periódica**: el planificador del `worker` encola `alerts.evaluate_all` (vencimientos por fecha e inspecciones pendientes). Sirve además de **reconciliación**: si un trabajo por evento agotó sus intentos, la siguiente evaluación periódica produce el mismo resultado. Frecuencia en configuración (`FLEET_ALERTS_RECONCILE_SECONDS` y hora local de la pasada diaria); **propuesta**: cada hora para reconciliación y una pasada diaria temprana en `America/Guayaquil` para vencimientos por fecha **(pendiente P23)**.
- **Sin solapes**: cada pasada periódica toma un bloqueo consultivo de PostgreSQL (`pg_try_advisory_lock`) por tipo; si ya hay una en curso, la nueva termina sin hacer nada.
- **Idempotente**: evaluar dos veces el mismo estado no cambia nada.

### Cómo se evita duplicar alertas
- **Clave de deduplicación** determinista que identifica *la condición concreta*, no el momento en que se detectó:
  `<tipo>:<tipo_sujeto>:<id_sujeto>:<referencia_de_la_causa>`
  **Sujeto "empresa"**: no es una entidad ni tiene tabla. El sistema gestiona una sola empresa, así que `company` es un tipo de sujeto fijo (`subject_type = COMPANY`) sin identificador: su clave omite `<id_sujeto>` y el vínculo con el documento lo da `documents_alert_link` sin unidad. Si algún día hubiera varias empresas, el cambio exige un ADR.
  Ejemplos: `maintenance.due:vehicle:42:plan:7:cycle:150000` (ciclo del plan que vence a los 150 000 km) · `tire.wear:tire:88:mount:301` (llanta 88 en su montaje 301) · `driver.license_expiring:driver:5:license:12` (licencia 12) · `document.expiring:company:document:31` (documento de empresa 31) · `inspection.critical_defect:vehicle:42:inspection:900:item:15`.
- **Una sola alerta abierta por clave**: índice único parcial sobre `dedup_key` para los estados abiertos. Lo garantiza la base aunque coincidan una evaluación por evento y una periódica; el servicio hace "crear o actualizar" (`INSERT ... ON CONFLICT`) y trata el conflicto de unicidad como "ya existe".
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
- La frecuencia de evaluación es configuración del despliegue (variable de entorno), no de la base, salvo que el usuario pida cambiarla desde la aplicación (P23); en ese caso se guardaría en `core_periodic_task` con su pantalla y auditoría, sin dependencias nuevas.

### Canales de notificación enchufables
- Puerto `NotificationChannel` en `notifications`, **implementado como `enum`** (no como rasgo): un método `send(message) -> DeliveryResult` que hace `match` sobre la variante, y una variante por canal, elegidas por configuración (`backend.md` §1 y §3):
  - `InApp`: centro de notificaciones de la aplicación (Fase 4 para alertas visibles; Fase 7 para notificaciones por usuario).
  - `Email`: SMTP con plantillas por tipo, solo si el usuario aprueba el envío real (P22). Necesita servidor SMTP corporativo, credenciales en `.env` (solo en `worker`) y un crate de SMTP que se propondrá con su ADR en la Fase 7.
  - `WhatsApp`: **no se implementa**. Solo queda el punto de extensión. Requiere elegir proveedor y salida a internet desde el servidor, lo que hoy contradice "funciona localmente" y debe decidirlo el usuario (P25).
- Los canales activos se eligen por configuración (`FLEET_NOTIFICATION_CHANNELS`); añadir un canal es añadir una variante con su implementación, sin tocar `alerts` ni los módulos de negocio.
- **Bandeja de salida**: cada aviso se guarda en PostgreSQL (estado `PENDING`, `SENT`, `FAILED`, intentos, último error sin datos sensibles) y un trabajo lo entrega con reintentos y espera exponencial; una pasada periódica reencola los pendientes. Un fallo del canal nunca revierte la alerta.
- **Destinatarios y escalamiento** (por rol, por tipo, por vehículo): Fase 7, pendientes de P23.

## Auditoría, anulación lógica, RBAC y respaldo
### Auditoría (§12; infraestructura mínima en la Fase 3 por C1)
- **Qué se guarda** por operación: actor (`actor_id` anulable con FK al usuario y `actor_username`, que guarda el nombre de usuario o `system:<tarea>` para procesos automáticos; §Reglas de dependencia, regla 5), fecha y hora (`timestamptz`), tipo de operación, registro afectado (tabla e id), valores anteriores y nuevos (`jsonb`, solo los campos cambiados), IP cuando esté disponible, `request_id` y motivo cuando la operación lo exige (corrección de kilometraje, anulación, modificación de inspección finalizada).
- **Cómo**: `fleet_audit::record(&mut *tx, ctx, entrada)` se llama desde el servicio de la operación crítica **dentro de la misma transacción**: o se guardan el cambio y su auditoría, o ninguno. Una capa HTTP construye el `RequestContext` (actor, IP, `request_id`) y el handler lo pasa de forma explícita al servicio (sin estado global ni variables de hilo); los trabajos guardan el `request_id` de origen y actúan como `system:<kind>`.
- **IP**: la que ve nginx. nginx **sobrescribe** `X-Forwarded-For` con `$remote_addr` (y fija `X-Forwarded-Proto`), y el backend lee ese único valor; nunca una lista enviada por el cliente (`infra.md` §3, `backend.md` §1). Si no hay IP fiable, se guarda vacía (la especificación dice "cuando esté disponible"). Si P25 pone un proxy corporativo delante, la lista de proxies de confianza se fija con esa decisión.
- **Inmutable**: disparadores que rechazan `UPDATE`, `DELETE` y `TRUNCATE`, y privilegios mínimos del rol de ejecución; el detalle es de `database.md` §1 (tipo 2 de la lista cerrada y Roles).
- **Datos sensibles**: nunca se guardan contraseñas, hashes ni tokens; los datos personales de conductores sí pueden aparecer en valores anteriores/nuevos, por eso la consulta de auditoría es solo del Administrador del sistema y la retención la fija el usuario (P26, Ley Orgánica de Protección de Datos Personales; ver §Tensiones con la protección de datos).
- **Qué operaciones son críticas**: las decide el usuario (P26, requerida antes de la Fase 3). Como mínimo técnico: inicio y cierre de sesión y fallos de autenticación, cambios de usuarios, roles y permisos, configuración de alertas y catálogos, corrección de kilometraje, registro, anulación y corrección de enganches, anulaciones, modificación de inspecciones finalizadas, liberaciones de vehículos y la creación del Administrador inicial (`fleet bootstrap-admin`).
- Las pruebas de cada operación crítica verifican su registro (`testing.md`).

### Anulación lógica (§12)
- Mantenimientos, inspecciones, asignaciones, registros de kilometraje, enganches y las demás entidades históricas que fije `docs/database/` no se borran: se **anulan** con un servicio `void_<entidad>(state, ctx, input)` (la entrada lleva el identificador y el motivo) que marca `voided_at`, `voided_by_id`, `void_reason` y audita.
- En la base: disparadores que rechazan `DELETE` y `TRUNCATE` en esas tablas, rol de ejecución sin esos privilegios (`database.md` §1) y FK con `ON DELETE RESTRICT`. En la API: no hay `DELETE` para ellas; el contrato expone una acción de anulación.
- Ninguna consulta oculta las anuladas por defecto: los selectores filtran de forma explícita (`voided_at IS NULL`, funciones `*_active`) y el historial puede mostrarlas marcadas. Un registro anulado no cuenta para cálculos (kilometraje actual y derivado, vida útil, costos), lo que se prueba.
- Las correcciones (kilometraje, inspección finalizada) se registran como un registro nuevo vinculado al anterior, con autorización y auditoría, no como edición del original.

### RBAC verificado en el backend (§11)
- **Roles**: los cinco de la especificación, **fijos** y **uno por usuario** (decisiones del usuario `CHANGE:respuestas-lote1-flota-ampliada-roles` y `CHANGE:respuestas-lotes-2-4-normativa`): una columna de rol en `users_user` con `CHECK` y un `enum` en `users`. **Permisos** finos por acción (`assignments.authorize_assignment`, `vehicles.release_vehicle`…) declarados por cada módulo; la matriz rol → permisos vive en el código de `users` (se revisa en code review y la verifica una prueba frente a la matriz de §11), no en tablas editables, porque los roles no son configurables. Si el usuario pidiera roles configurables, el cambio es un ADR con tablas de roles y permisos.
- **Denegado por defecto**: toda ruta declara su acceso al registrarse (`core::http::Routes`); una meta-prueba falla si alguna operación del contrato no tiene ruta con acceso declarado o si una ruta pública no está en la lista permitida.
- **Por recurso**: los selectores acotan las consultas al alcance del usuario (el conductor ve sus asignaciones, inspecciones y novedades); los objetos fuera de alcance responden como el contrato indique, sin revelar su existencia.
- **Separación de funciones** (decidida por el usuario): quien solicita una operación crítica no la autoriza, salvo el Administrador del sistema con motivo auditado; se aplica en los servicios de cada operación.
- La SPA recibe los permisos en `/me` solo para mostrar u ocultar opciones.
- **Autenticación**: usuarios locales con contraseña de al menos 12 caracteres, sin segundo factor ni directorio corporativo (decisión del usuario), Argon2id; **sesión de servidor** en PostgreSQL con cookie `HttpOnly`, `Secure` y `SameSite=Strict` (prefijo `__Host-`), token opaco del que la base solo guarda el hash, caducidad por inactividad y absoluta configurables, rotación al iniciar sesión y revocación de todas las sesiones de un usuario al cambiar su contraseña o rol o al desactivarlo; **CSRF** con comprobación de `Origin` (también en el inicio de sesión) y token de sesión en la cabecera `X-CSRF-Token`; **límite de intentos** con contadores en PostgreSQL compartidos entre réplicas, reservados de forma atómica **antes** de calcular el hash, con el límite por IP como barrera principal y bloqueo por usuario solo temporal; contraseñas de 12 a 128 caracteres, nuevo hash si los parámetros quedaron por debajo de los actuales y contraseña actual para cambiarla; `fleet bootstrap-admin` solo crea el primer Administrador del sistema. Caducidades de la sesión: propuesta de 30 min de inactividad y 12 h absoluta, pendiente de confirmar por el usuario (ADR-002). Mecanismos concretos en `backend.md` §3 y pruebas obligatorias en `testing.md` §3.
- **Cabeceras de seguridad**: CSP (como mínimo `default-src 'self'; frame-ancestors 'none'; object-src 'none'` en la SPA y `default-src 'none'` en la API), `nosniff`, `Referrer-Policy`, `Permissions-Policy`, `Cache-Control: no-store` en la API y HSTS, fijadas una sola vez por respuesta: nginx en la SPA y los archivos, el backend en la API (`infra.md` §3, `backend.md` §1).

### Respaldo y restauración (§2, Fase 8)
- **Qué**: un par coherente con la misma marca de tiempo: volcado de PostgreSQL (`pg_dump -Fc`, que incluye la cola de trabajos y la bandeja de salida) y archivo del volumen `media` (adjuntos y fotos). Los secretos (`.env`) no van en el paquete de respaldo; los custodia la empresa aparte.
- **Cómo**: `infra/backup/backup.sh` (ejecutado desde el host o por un servicio programado) con suma de verificación, rotación por retención y destino en el volumen `backups`; copia fuera del servidor y cifrado según P28.
- **Restauración**: `infra/backup/restore.sh` sobre una base vacía (operación destructiva: aprobación del usuario) y restauración de `media`; después comprobación de que las migraciones aplicadas coinciden con las del binario (el propio `fleet serve` se niega a arrancar si no), consultas de integridad (`src/database/scripts/`) y comprobación de que los adjuntos referenciados en las tablas de adjuntos de cada módulo existen y su `sha256` coincide.
- **Prueba de restauración**: `infra/backup/verify.sh` restaura en un proyecto Compose aislado y verifica; es criterio de salida de la Fase 8 y se repite periódicamente.
- **Frecuencia, retención, RPO y RTO**: **pendiente P28**. Retención de archivos: P59. Si el RPO exigido es menor de 24 h, se añade archivado continuo de WAL (recuperación a un punto en el tiempo) con un ADR.
- **Cifrado de los respaldos**: el script admite cifrar el paquete; si se cifra por defecto y quién custodia la clave es una pregunta para el usuario (§Tensiones con la protección de datos).

### Tensiones con la protección de datos (para decidir por el usuario)
Estas tensiones se registran aquí; **no se deciden** en la arquitectura. Ninguna regla de stack ni prueba asume una respuesta.
| Tensión | Qué choca | Qué admite la arquitectura | Pregunta |
|---|---|---|---|
| Derecho de supresión frente a anulación lógica | La LOPDP de Ecuador reconoce al titular el derecho a pedir la eliminación de sus datos; la especificación (§12) prohíbe borrar historial y la base rechaza `DELETE` y `TRUNCATE` en las tablas protegidas | Una vía de **anonimización** auditada (sustituir los datos personales de un conductor por un seudónimo, conservando los registros y sus cifras) cabe como servicio propio sin cambiar el esquema de forma destructiva. No se implementa hasta que el usuario decida | ¿Se ofrece anonimización, con qué plazo de conservación previo y quién la autoriza? (P26) |
| Auditoría inmutable frente a supresión | Los valores anteriores y nuevos de la auditoría pueden contener datos personales y la tabla es solo de inserción | Retención por antigüedad o anonimización de los `jsonb` con un procedimiento excepcional (fuera del rol de ejecución, con su propia auditoría). Ninguna se fija aquí | ¿Cuánto se conserva la auditoría y si se anonimiza al vencer? (P26) |
| Fotos y adjuntos | Pueden contener datos personales y ubicación (EXIF) | La recodificación con el crate `image` elimina EXIF; conservarlos exigiría otra dependencia (ADR). Retención configurable | ¿Se quitan los metadatos y cuánto se conservan los archivos? (P12, P59) |
| Copias fuera del servidor | Una copia sin cifrar fuera del servidor expone todos los datos personales | El script de respaldo admite cifrar; el valor por defecto no se fija aquí | ¿Se cifran por defecto las copias fuera del servidor y quién custodia la clave? (P28) |

## Decisiones abiertas que condicionan la arquitectura
Ninguna se supone resuelta; la arquitectura admite cualquiera de las respuestas.
| Pregunta | Cómo queda preparada la arquitectura |
|---|---|
| P18 Conectividad (**decidida por DU-9**: sin modo sin conexión) | Todo en línea. El contrato acepta un identificador generado por el cliente (UUID) al crear inspecciones y subir fotos, solo para que un reenvío tras un fallo de red no duplique el registro. Fotos obligatorias y versionado de plantillas siguen en P18 |
| P58 Equipo de planta (PC, tableta o ambos) | No cambia la arquitectura (navegador en línea). Fija la compatibilidad de navegadores, los objetivos táctiles y si la foto se captura con la cámara del equipo o se adjunta como archivo |
| P25 Autenticación (**decidida en parte**: usuarios locales, sin 2FA ni directorio) | La autenticación vive en `users` detrás de la sesión propia; un mecanismo adicional, si algún día se pide, entra en `users` sin cambiar la SPA ni la API (con su ADR) |
| P25 Acceso desde fuera de la red (**decidido**: solo red interna) | Un solo punto de entrada (`proxy`); `FLEET_PUBLIC_ORIGIN` por entorno. Exponerlo a internet exigiría revisión de seguridad R3 |
| P25 HTTPS con certificado interno (**decidido**) | `proxy` termina TLS; producción exige TLS por defecto |
| P22 Envío real de correo | Variante `Email` del canal; desactivada hasta la decisión |
| P23 Estados, responsable, frecuencia, resolución de alertas | Máquina de estados, política de resolución y frecuencia como configuración del motor |
| P3, P7, P9, P10, P17, P44, P51, P53, P54, P60, DB-8, DB-13: qué bloquea una asignación | Política de elegibilidad compuesta (§Política de elegibilidad); cada bloqueo es una comprobación que se activa cuando el usuario la decide. Los documentos vencidos no bloquean (DU-8) |
| P10 Bloqueo automático por defecto crítico o decisión del Supervisor | El evento de inspección crítica existe en ambos casos; lo que cambia es si el servicio crea una retención de la unidad o solo alerta |
| P55, P57 Remolcados por cabezal, precedencia hubodómetro/derivado, correcciones del cabezal | Selector único de kilometraje parametrizable; posición de enganche en el esquema sin fijar el número; evento de reevaluación del remolcado |
| P21 Novedades e incidencias | Crate `incidents` reservado; se crea solo si la respuesta define una entidad propia |
| P24 Roles (**decidido**: cinco roles fijos, un rol por usuario) | Rol como columna con `CHECK` y matriz de permisos en el código de `users`; roles configurables exigirían un ADR |
| P26 Operaciones críticas y retención de auditoría | Servicio de auditoría genérico; la lista se mantiene en la documentación y en pruebas |
| P28 Servidor, respaldos, RPO/RTO, navegadores | Compose portable a cualquier host Linux con Docker; imagen del backend pequeña y sin dependencias del sistema; los parámetros de respaldo son configuración |
| P12, P59 Formatos, tamaño y retención de adjuntos; P18 fotos obligatorias | Validación y límites como configuración del almacenamiento de `core`. Quitar o conservar los metadatos EXIF de las fotos (pueden contener ubicación) también es decisión del usuario |
| P62 Normativa vigente (ANT, AMT, MTOP) | Tipos de unidad, configuraciones MTOP, categorías y tipos de documento son catálogos editables; la precarga sin verificar se marca "a verificar" |

## Requisitos no funcionales
Los objetivos marcados como **propuesta** se confirman con el usuario (P2, P28, P58) y se miden en la Fase 8.
| Atributo | Objetivo medible |
|---|---|
| Rendimiento | Propuesta: p95 < 300 ms en lecturas paginadas y < 600 ms en escrituras de la API con la carga esperada (la mayor parte del tiempo será de la base); carga inicial de la SPA < 3 s en el equipo de planta (P58) con la red interna. El selector de kilometraje (incluido el derivado) cumple el p95 de lectura con el volumen previsto |
| Recursos | Propuesta: `backend` y `worker` juntos por debajo de 256 MiB de memoria en reposo y con la carga esperada (sin contar PostgreSQL), para caber en un servidor modesto (P28). Límite duro por contenedor (`FLEET_MEMORY_LIMIT_MIB`, propuesta 512 MiB) que el peor caso de Argon2 e imágenes en paralelo no puede superar: lo comprueba la configuración al arrancar (`backend.md` §1) |
| Capacidad | Propuesta a confirmar (P2): hasta 500 unidades (motorizadas y remolcadas), 1 000 llantas montadas, 300 usuarios registrados y 50 concurrentes sin cambiar la arquitectura |
| Disponibilidad | Propuesta: disponible en el horario operativo de la planta; reinicio automático de contenedores; sin alta disponibilidad multi-servidor (no pedida). Al requerir conexión toda operación (DU-9), una caída del servidor detiene inspecciones y entregas: entra en el plan de operación de la Fase 8 |
| Respaldo | RPO y RTO pendientes (P28); restauración probada antes del release |
| Integridad | Toda invariante estructural expresable en SQL como restricción; operaciones de escritura en transacción; trabajos encolados en la misma transacción; cero borrados físicos de historial; una escritura no confirmada por el servidor no se da por guardada |
| Seguridad | OWASP ASVS 4.0 nivel 2 en autenticación, sesión, control de acceso, validación, archivos y cabeceras HTTP (V14.4); `unsafe_code` prohibido; `security_scan` sin hallazgos altos |
| Privacidad | Datos personales mínimos (incluidos puntos de licencia), no en logs ni en cargas útiles de trabajos, acceso restringido; ningún dato de negocio persistido en el navegador; conforme a la LOPDP de Ecuador (a confirmar por el usuario, con las tensiones de §Tensiones con la protección de datos) |
| Accesibilidad | WCAG 2.2 AA en las pantallas del producto; si P58 incluye tableta, objetivos táctiles de 44 × 44 px en inspección, entrega y devolución |
| Compatibilidad | Chrome y Edge actuales en escritorio (decisión del usuario recogida en TASK-009) y, si P58 incluye tableta, el navegador que fije P58 en ella. Teléfonos excluidos (DU-9) |
| Mantenibilidad | Cobertura ≥ 80 % en `domain` y `service`; `lint` sin errores (clippy con `-D warnings`); grafo de módulos verificado por la prueba de arquitectura y dirección de las FK por `schema-tests`; consultas comprobadas contra el esquema en `build` |
| Observabilidad | Logs JSON a stdout con `request_id`; endpoints de salud (vida y disponibilidad de la base), sin sesión y sin exponer versiones ni detalles internos; trabajos `FAILED` visibles para operación; rotación de logs de Docker |
| Localización | Español; `America/Guayaquil`; USD; formatos `es-EC` |

## Riesgos técnicos y operativos
Probabilidad e impacto: Alta / Media / Baja. Los identificadores no se reutilizan: los riesgos que ADR-002 elimina quedan marcados como retirados.
| # | Riesgo | Prob. | Impacto | Mitigación |
|---|---|---|---|---|
| RT-01 | Implementar reglas de seguridad operativa inventadas por falta de respuestas (P3, P9, P10, P17, P20, P44, P51, P53, P54, P55, P57) | Alta | Alto | Política de elegibilidad con comprobaciones activables; ninguna regla sin decisión registrada; ni rechazo ni permiso por defecto en silencio; pruebas por regla con la referencia a la decisión |
| RT-02 | Alertas duplicadas o perdidas por evaluaciones concurrentes o trabajos que agotan sus intentos | Media | Alto | Clave de deduplicación + índice único parcial; trabajos encolados en la misma transacción; evaluación periódica de reconciliación; bloqueo consultivo; manejadores idempotentes |
| RT-03 | Kilometraje inconsistente (lecturas concurrentes, correcciones a la baja) | Media | Alto | `SELECT ... FOR UPDATE` sobre la unidad, restricción de no decrecimiento, corrección solo por procedimiento auditado (P5) |
| RT-04 | Doble asignación activa de un camión por condición de carrera | Media | Alto | Índice único parcial o restricción de exclusión en BD + bloqueo en el servicio; prueba de concurrencia con dos transacciones reales |
| RT-05 | Pérdida de datos o fotos por respaldo incompleto o no probado | Media | Alto | Par coherente BD + `media`, sumas de verificación, copia fuera del servidor (P28), prueba de restauración periódica |
| RT-06 | Exposición de datos personales de conductores o de adjuntos | Media | Alto | `media` protegido por permiso, RBAC por recurso, sin datos personales en logs, auditoría restringida, revisión R3 de security-engineer |
| RT-07 | Fuga de secretos (`.env`, credenciales SMTP, credencial del rol propietario) al repositorio, a imágenes o a contenedores que no la necesitan | Baja | Alto | `.env` no versionado y bloqueado a agentes; `gitleaks` sobre el árbol y el historial de la rama en `security_scan`; secretos solo por entorno; credencial del propietario de la base solo en el servicio `migrate` |
| RT-08 | Cortes de red en la planta durante una inspección o una entrega: el usuario cree que guardó algo que el servidor no confirmó (DU-9) | Media | Medio | La interfaz solo da por guardado lo que el servidor confirma y lo indica; el formulario conserva lo escrito en memoria para reintentar; envío idempotente con UUID del cliente para que el reintento no duplique; inspección en borrador guardada en el servidor (RF-INS-05) |
| RT-09 | Fotos grandes (cámara de tableta o archivos) que saturan disco, memoria o red | Media | Medio | Límite de tamaño en nginx y backend, límites de decodificación de `image` (bombas de descompresión), redimensionado y miniaturas, retención configurable (P12, P59, P28), alerta de espacio en disco en operación |
| RT-10 | Sin TLS en la red interna: cookies de sesión interceptables | Baja | Alto | Decidido HTTPS con certificado interno; producción con TLS por defecto y cookie `__Host-`; servir sin TLS exige decisión explícita y queda registrada |
| RT-11 | Productividad y calidad del backend en Rust con un modelo económico: más código propio (sin admin, ORM, sesiones ni serializadores de framework), errores de compilación iterativos, uso incorrecto de async (bloqueos en el runtime) | Alta | Medio | Patrones simples y fijados en `backend.md` (funciones `async` con `&mut PgConnection`, despacho por `match`, sin `dyn` asíncrono), crates maduros, ejemplos de referencia en el primer módulo (Fase 3), clippy estricto, revisión de arquitectura en cada tarea de backend R3 |
| RT-12 | Diferencias entre desarrollo en Windows y servidor Linux (fin de línea, montajes lentos, compilación de Rust sobre un montaje de Windows) | Alta | Medio | Todo corre en contenedores Linux; `.gitattributes` con LF (también `*.sql`, que cambia la suma de las migraciones); cachés de cargo y `target/` en volúmenes con nombre; `node_modules` en volumen; sondeo de archivos en Vite si hace falta |
| RT-13 | Servidor de destino desconocido (P28): recursos insuficientes o sin Docker | Media | Alto | Requisitos mínimos documentados en la Fase 2; Compose portable; imagen del backend pequeña; prueba de despliegue en la Fase 8 |
| RT-14 | *(Retirado por ADR-002: ya no hay Redis.)* Licencia de Redis 8 no aceptable para la empresa | — | — | — |
| RT-15 | Cuello de botella en aprobaciones del usuario (ADR, R3, merges) | Alta | Medio | Decisiones agrupadas por hito; resúmenes de una pantalla |
| RT-16 | Valores de mantenimiento y vida útil no disponibles (§17.3) | Alta | Medio | Todo configurable por plan; el sistema funciona sin valores ficticios; la carga de valores reales es una tarea del usuario antes de la Fase 4 |
| RT-17 | Falta de adopción por los conductores (formularios de inspección largos en el equipo de planta, P58) | Media | Alto | Flujo de inspección corto, una columna, resultados por defecto rápidos, pruebas con usuarios (ux-ui-designer) |
| RT-18 | Mensajería WhatsApp requiere internet y proveedor externo, en tensión con el despliegue local | Media | Bajo | Solo punto de extensión; decisión del usuario antes de implementarlo |
| RT-19 | Comandos de la fábrica fallan hasta que exista la infraestructura (Fase 2) | Alta | Bajo | Las tareas de la Fase 1 son de documentación y no exigen build ni pruebas; la Fase 2 deja los comandos en verde como criterio de salida |
| RT-20 | Kilometraje derivado de remolcados incoherente (enganches con fecha atrasada, tramos abiertos sin lectura, correcciones del cabezal) que desfasa llantas y mantenimiento | Media | Alto | Selector único; exclusiones GiST sin solapes; el servicio impide tramos que resten kilómetros; evento `UnitOdometerChanged` que reevalúa al remolcado; reglas de P57 sin fijar en silencio; pruebas con reloj congelado y con dos transacciones |
| RT-21 | FK compuestas y disparadores que desaparecen o divergen del diseño en una migración posterior | Media | Alto | Lista cerrada en `database.md`; nombre explícito y `.down.sql`; migraciones inmutables con suma de comprobación; prueba que consulta `pg_constraint` y `pg_trigger` y falla si falta alguno |
| RT-22 | Normativa ecuatoriana sin verificar (P62) precargada como si fuera vigente | Media | Medio | Catálogos editables; precarga marcada "a verificar"; ninguna regla de código depende de un valor normativo |
| RT-23 | Crates en versión 0.x (axum 0.8, sqlx 0.9, tower-http 0.7) con cambios incompatibles entre versiones menores | Media | Medio | Versiones fijadas por `Cargo.lock`; una tarea de actualización por versión menor, con las pruebas como red; pocas dependencias de producción; `cargo deny` para avisos de seguridad |
| RT-24 | Sesión, CSRF y cola de trabajos escritos en el proyecto (sin framework que los aporte) con un error de seguridad o de concurrencia | Media | Alto | Diseño cerrado en `backend.md` §3 con primitivas estándar (CSPRNG, SHA-256, Argon2id, comparación en tiempo constante, `SKIP LOCKED`); tareas R3 con revisión de security-engineer y software-architect; pruebas de seguridad por endpoint y de concurrencia de la cola |
| RT-25 | Tiempos de compilación largos en Docker (imagen de release y pruebas) que ralentizan la evidencia | Alta | Bajo | Cachés de BuildKit y volúmenes de `target/`; crates por módulo (compilación incremental); `nextest`; perfiles de compilación ajustados en el workspace |
| RT-26 | Cambio de la hora oficial de Ecuador (vuelta al horario de verano, como en 1992-1993) que desplace las fechas locales calculadas con el desfase fijo UTC−5 | Baja | Medio | Un único lugar (`core::time`, `backend.md` §1); pruebas en la medianoche local; revisión de la base IANA tzdb en cada actualización del toolchain; si cambia, ADR para pasar a `jiff` con base de zonas horarias (ADR-002, Alternativas) |
| RT-27 | Denegación de servicio por memoria: inicios de sesión o subidas de fotos en paralelo que agoten la memoria del contenedor `backend` (Argon2 usa 19 MiB por cálculo) | Media | Alto | Intento reservado antes del hash; semáforos con espera máxima y 503; presupuesto de memoria comprobado contra el límite del contenedor; límites de `image`; pruebas obligatorias (`testing.md` §3) |
