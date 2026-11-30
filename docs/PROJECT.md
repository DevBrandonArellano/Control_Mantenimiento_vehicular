# Project

> **Quién escribe qué**: tú. `requirements-analyst` puede proponer cambios, pero cada edición pasa por tu aprobación (diálogo de permisos). Cambiar alcance exige tu aprobación (§ "Lo que solo tú apruebas" en CLAUDE.md).

> **Especificación completa del usuario**: `docs/SPEC_ORIGINAL.md` (texto íntegro en 17 secciones, fuente de los requerimientos; el archivo se crea en la primera tarea del proyecto). Este documento es su resumen: si difieren, manda la especificación. Lo marcado **(pendiente de confirmar)** no está decidido y lo resuelve el usuario en la Fase 1.

## Nombre
Sistema de Gestión y Control de Flota Vehicular

## Visión
Aplicación web empresarial para gestionar integralmente los vehículos de la empresa (motos, camionetas, camiones, tractocamiones, semirremolques, remolques y volquetas), con base en su planta industrial de Quito y que también circulan por vías públicas (decisiones del usuario del 2026-11-16, del 2026-11-24 y del 2026-11-25, `CHANGE:respuestas-lote1-flota-ampliada-roles`). Su fin es prevenir accidentes, controlar el mantenimiento preventivo y correctivo, administrar la vida útil de los componentes, gestionar a los conductores y mantener trazabilidad completa del uso de cada vehículo. No es un simple CRUD de vehículos: es un sistema de gestión de flota con reglas de negocio, alertas automáticas, trazabilidad, indicadores y controles operativos.

## Alcance
### Incluido
- Gestión de vehículos: ficha individual con historial completo, estados operativos (disponible, asignado, en mantenimiento, fuera de servicio, suspendido por seguridad), historial de kilometraje y horómetro opcional por vehículo como lectura paralela al kilometraje (`CHANGE:respuestas-lotes-2-4-normativa`). Código interno, placa y chasis únicos y obligatorios; la placa no se reutiliza tras la baja, que es lógica, con motivo y fecha; pesos y capacidades en kg.
- Flota mixta (decisión del usuario del 2026-11-24, `CHANGE:flota-quito-remolques`, ampliada el 2026-11-25, `CHANGE:respuestas-lote1-flota-ampliada-roles`): motos, camionetas, camiones rígidos, tractocamiones, semirremolques, remolques y volquetas. Cada unidad, motorizada o remolcada, es un registro propio con placa, peso bruto vehicular, documentos, llantas, plan de mantenimiento e inspecciones. Los datos de carga y la configuración según la Tabla Nacional de Pesos y Dimensiones del MTOP (p. ej. 2D, 3A, 3S2, 3S3, 2R2) solo se registran en los tipos de unidad que los usan **(cuáles, pendiente de confirmar)**. El tipo de unidad es un catálogo configurable. Una sola planta, en Quito, salvo que el usuario indique otra cosa.
- Historial de enganche (desde, hasta y kilometraje del cabezal): tractocamión ↔ semirremolque y camión rígido ↔ remolque, con un solo remolcado por cabezal (`CHANGE:respuestas-lotes-2-4-normativa`). El kilometraje de una unidad remolcada es siempre el derivado del cabezal mientras estuvo enganchada, sin hubodómetro; con él se controlan sus llantas y su mantenimiento. El enganche se registra sea cual sea el estado de las unidades, que se valida al asignar (riesgo aceptado por el usuario).
- Mantenimiento correctivo y preventivo (módulo prioritario): registro con taller, técnico, repuestos, costos, garantía y documento adjunto; planes preventivos configurables por vehículo o modelo; cálculo del kilometraje restante; consulta de históricos y de garantías vigentes.
- Gestión individual de cada llanta: vida útil estimada por kilometraje, posición en el camión, rotaciones, reparaciones y retiros, con historial de cada movimiento.
- Inspección visual semanal por conductor, con plantilla configurable sin modificar código, resultado por elemento (correcto, observación, defectuoso, no aplica), comentarios y fotografías.
- Gestión de conductores y control de vencimiento de licencias, con historial de licencias renovadas. Las categorías de licencia de la ANT son un catálogo configurable, precargado con A, B, C, E y G (`CHANGE:respuestas-lote1-flota-ampliada-roles`): C (hasta 3.500 kg de capacidad de carga), E (más de 3.500 kg de capacidad de carga, con o sin remolque, tractocamiones y volquetas) y G (maquinaria pesada y montacargas). La correspondencia tipo de unidad y capacidad de carga → categorías permitidas es configurable, con esta tabla inicial (`CHANGE:respuestas-lotes-2-4-normativa`, Reglamento de la Ley de Tránsito, art. 132): camión rígido C hasta 3.500 kg de capacidad de carga inclusive y E por encima; tractocamión y volqueta, E; moto, A (A1 si es comercial); maquinaria, G; sin equivalencia "E cubre C". Si una unidad no tiene fila aplicable, no se asigna. **(pendiente de confirmar)** la camioneta (B o C) y si E habilita lo de C ante la ANT. Por conductor se registran la vigencia de la licencia (5 años) y sus puntos (30 iniciales y como máximo), con alerta configurable por umbral de puntos.
- Control de la documentación legal del vehículo para circular por vías públicas en Ecuador (matrícula, revisión técnica vehicular y SPPAT, la tasa que sustituyó al SOAT en 2015 y se paga junto con la matrícula) y de sus vencimientos, enlazado con el tipo de alerta "Documentación pendiente" (sección 9 de la especificación) y con el elemento de inspección "Documentación del vehículo" (sección 6). Decisión del usuario del 2026-11-16, no figura en la especificación original. Los tipos de documento son un catálogo configurable (a qué nivel aplica, empresa o unidad; a qué tipos de unidad; si vence; antelación de las alertas; adjunto), precargado con (`CHANGE:flota-quito-remolques`):
  - Empresa: autorización de operación para transporte por cuenta propia (vigencia 10 años, renovable). **(pendiente de confirmar, área legal)** si la emite la ANT o el Municipio, según si los camiones circulan fuera del Distrito Metropolitano de Quito.
  - Unidad: habilitación del vehículo en esa autorización; póliza de responsabilidad civil (**pendiente de confirmar** si se exige para cuenta propia); matrícula anual ante la AMT (incluye el SPPAT); revisión técnica vehicular ante la AMT (vigencia 1 año); Certificado de Operación Regular (COR) del ministerio de transporte, vigencia 2 años, que aplica a unidades motorizadas y remolcadas de 3.500 kg o más de peso bruto vehicular (`CHANGE:respuestas-lotes-2-4-normativa`, Acuerdo Ministerial 028-2022); su falta o vencimiento genera alerta y no bloquea la asignación, como el resto de documentos (`CHANGE:respuestas-lote5-ads-km-cor`). El certificado especial de un solo viaje queda como dato opcional sin vencimiento.
  - Las fechas de vencimiento se registran desde cada documento; el sistema no calcula el calendario de la AMT, que cambia por resolución.
- Asignación y uso de vehículos: proceso de entrega y recepción con condición física, kilometraje, nivel de combustible y responsable de autorización; consulta de quién usó un camión en cualquier fecha.
- Motor de alertas (mantenimientos, llantas, garantías, licencias, inspecciones pendientes, vehículos fuera de servicio, defectos críticos, documentación pendiente) con cinco prioridades, y centro de notificaciones dentro de la aplicación.
- Arquitectura preparada para notificaciones por correo electrónico y, posteriormente, WhatsApp.
- Dashboard gerencial con indicadores y gráficos, filtrable por fechas y vehículo; reportes de costos; calendario de mantenimientos.
- Control de acceso basado en roles (RBAC) verificado en el backend.
- Auditoría de las operaciones críticas (usuario, fecha y hora, operación, registro, valores anteriores y nuevos, IP cuando esté disponible).
- API REST documentada.
- Despliegue local con Docker Compose, persistencia en volúmenes, procedimiento de respaldo y restauración, y documentación de instalación y operación.

### Excluido
- Envío de notificaciones por WhatsApp en la primera versión: la especificación lo sitúa "posteriormente" y solo pide dejar la arquitectura preparada.
- **(pendiente de confirmar)** Envío real de notificaciones por correo electrónico en la primera versión: la especificación pide "dejar preparada una arquitectura", sin aclarar si el envío entra ya.
- **(pendiente de confirmar)** GPS/telemetría, facturación electrónica e integración con otros sistemas de la empresa: la especificación no los menciona; no están ni incluidos ni excluidos hasta que el usuario decida.
- Transporte de mercancías peligrosas o combustible (NTE INEN 2266) y título habilitante de transporte comercial: la empresa transporta solo carga propia y ninguna peligrosa (decisión del usuario del 2026-11-24, `CHANGE:flota-quito-remolques`). Otros documentos podrán añadirse desde el catálogo sin cambiar código.

## Usuarios y roles
| Rol | Necesidad principal |
|---|---|
| Administrador del sistema | Acceso completo: configuración de catálogos, gestión de usuarios, configuración de alertas, auditoría |
| Administrador de flota | Registrar vehículos, gestionar mantenimientos, consultar costos, administrar asignaciones, gestionar conductores |
| Supervisor | Consultar vehículos, autorizar asignaciones, revisar inspecciones, gestionar novedades, autorizar liberaciones de vehículos |
| Conductor | Consultar sus asignaciones, realizar inspecciones, reportar novedades, registrar entrega y devolución |
| Gerencia | Consultar dashboard, reportes, costos e indicadores; sin permisos para modificar información operativa |

Son los 5 roles fijos de la especificación; no hay roles configurables y el administrador del sistema manda (decisión del usuario del 2026-11-25, `CHANGE:respuestas-lote1-flota-ampliada-roles`). Cada usuario tiene un solo rol (`CHANGE:respuestas-lotes-2-4-normativa`). El administrador del sistema también puede cambiar los estados "fuera de servicio" y "suspendido por seguridad", con motivo. En equipos compartidos, cada persona inicia su propia sesión, con caducidad corta. **(pendiente de confirmar)** si la gerencia consulta vehículos, qué se hace con una persona que tiene dos funciones y quién gestiona documentos, enganches y puntos de licencia. Los permisos se verifican en el backend, no solo ocultando opciones en el frontend.

Separación de funciones (misma decisión): quien solicita una operación crítica no la autoriza, salvo el administrador del sistema, que puede saltarse la regla dejando un motivo auditado. La excepción aplica también a la corrección de kilometraje a la baja: el administrador del sistema puede solicitarla y autorizarla él mismo con motivo auditado; en los demás casos la autoriza un rol distinto del solicitante (`CHANGE:respuestas-lote5-ads-km-cor`).

## Reglas de negocio clave
- No se registra un kilometraje inferior al último valor confirmado, salvo mediante un procedimiento administrativo autorizado y auditado.
- Los intervalos de mantenimiento y la vida útil de llantas son configurables por plan; no hay valores fijos para todos los vehículos, y los valores de ejemplo de la especificación no son definitivos.
- Los porcentajes de alerta de llantas (75 %, 90 % y límite, como valores iniciales) y los intervalos de alerta de licencias (6, 3 y 1 mes antes, más alerta al vencer) son configurables.
- La vida útil de una llanta por kilometraje es una estimación administrativa: no reemplaza la inspección física.
- Cada camión debe tener su inspección semanal; el sistema identifica las pendientes y registra quién la realizó.
- Una inspección finalizada no se modifica sin autorización y trazabilidad.
- Las observaciones críticas de una inspección generan alertas; una condición crítica de seguridad debe poder bloquear la asignación del vehículo hasta su revisión y liberación autorizada.
- Un camión no puede tener dos asignaciones activas simultáneas; un conductor no puede tener asignaciones incompatibles.
- No se asigna un camión fuera de servicio ni con inspección crítica pendiente.
- No se asigna un camión a un conductor con licencia vencida o sin la categoría correspondiente al vehículo.
- No se generan alertas duplicadas para el mismo evento.
- Mantenimientos, inspecciones, asignaciones y registros de kilometraje no se eliminan físicamente: anulación lógica conservando el historial.
- El backend es la fuente de verdad; no se duplica lógica entre frontend y backend.

## Restricciones
- Funciona localmente dentro de la infraestructura de la empresa, mediante Docker.
- Seguridad operativa: no se inventan reglas de negocio que puedan afectarla; las decisiones dudosas se identifican y las confirma el usuario antes de implementarlas.
- Integridad de la información como prioridad: validaciones en la aplicación y en la base de datos, transacciones y migraciones versionadas.
- Seguridad y calidad: autenticación segura y gestión de sesiones, protección contra CSRF y XSS, gestión segura de secretos, logs, manejo centralizado de errores, pruebas unitarias y de integración.
- Acceso (decisión del usuario del 2026-11-25, `CHANGE:respuestas-lote1-flota-ampliada-roles`): usuarios locales con contraseña robusta de al menos 12 caracteres, **sin segundo factor de autenticación (2FA)**, sin directorio corporativo, acceso solo desde la red interna, HTTPS con certificado interno y bloqueo temporal tras intentos fallidos. **(pendiente de confirmar)** número de intentos, duración del bloqueo y tiempos de sesión.
- Interfaz moderna y sobria para uso en navegador dentro de la red de la empresa (on-premise). Sin versión para celular ni modo sin conexión (decisión del usuario del 2026-11-24, `CHANGE:p34-p18-docs-legales-offline`): todas las operaciones, incluidas las inspecciones, requieren conexión al servidor.
- Desarrollo por fases (1 a 8 de la especificación); no se avanza a una fase sin verificar la anterior. Sin código incompleto ni funcionalidades simuladas.
- Contexto Ecuador (indicación del usuario, no figura en la especificación): licencias ANT, identificación por cédula/RUC, zona horaria `America/Guayaquil`, moneda USD e IVA. La planta opera en Quito (DMQ): matrícula y revisión técnica ante la AMT (`CHANGE:flota-quito-remolques`).
- Normativa: el equipo consultó las fuentes oficiales el 2026-11-25 (TASK-007) y el usuario validó la licencia C/E por capacidad de carga, el COR y el tope de 30 puntos (`CHANGE:respuestas-lotes-2-4-normativa`). **(pendiente de confirmar)** con la ANT o el ministerio: el peso exacto que separa C de E, si E habilita lo de C, la póliza de responsabilidad civil de cuenta propia, la versión vigente de la Tabla Nacional de Pesos y Dimensiones (hoy, Acuerdo Ministerial 028-2022), el nombre actual del ministerio de transporte (antes MTOP) y si el máximo de 30 puntos coincide con el art. 98 de la Ley de Tránsito.
- Datos personales (`CHANGE:respuestas-lotes-2-4-normativa`): desde ya, mínimo de datos, acceso por rol, retención limitada y ningún dato personal en los logs; el área legal revisa el tratamiento antes de la Fase 5.
- Los camiones circulan por vías públicas (decisión del usuario del 2026-11-16, no figura en la especificación original). Por tanto, la documentación legal del vehículo para circular en Ecuador (matrícula, revisión técnica vehicular y SPPAT) entra al alcance. El SPPAT se paga con la matrícula anual; si la empresa contrata además un seguro privado de flota, su control es un documento aparte (pendiente de confirmar).
- **(pendiente de confirmar)** Detalle del control de esa documentación, a definir con el usuario en el análisis de la Fase 1: qué campos lleva cada documento y con qué antelación se alerta de su vencimiento (el catálogo inicial está en Incluido). Decidido por el usuario el 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`): un documento vencido genera alerta pero **no bloquea** la asignación del vehículo; el control se implementa en MILESTONE-05, junto a licencias.
- Reparto de modelos (indicación del usuario, no figura en la especificación): los agentes de razonamiento (análisis, arquitectura, datos, seguridad, contratos, revisión) trabajan con `fable`; la programación la hace un modelo más económico.

## Stack
> Lo declaras tú. Con esta sección rellena, `software-architect` ejecuta el skill `stack-setup`, que genera las reglas de stack y el ADR del stack. `ADR-001` fijó el stack inicial; `ADR-002` lo reemplaza en el backend (decisión del usuario del 2026-11-27, `CHANGE:stack-backend-rust`). Hasta que apruebes `ADR-002` no se inicia ninguna tarea de código de backend.

| Área | Tecnología y versión |
|---|---|
| Backend | Rust (frameworks y versiones en `ADR-002`, que reemplaza a `ADR-001` en backend), arquitectura modular por dominios; decisión del usuario del 2026-11-27 (`CHANGE:stack-backend-rust`) |
| Frontend | React + TypeScript + Vite + Tailwind CSS |
| Base de datos | PostgreSQL |
| Infraestructura | Docker + Docker Compose: contenedores independientes para frontend, backend y base de datos, volúmenes, variables de entorno en `.env`, servicio de tareas programadas (su tecnología la decide `ADR-002`) |
| Datos | No aplica: la especificación no pide canalizaciones de datos |
| Testing | Pruebas unitarias y de integración; sin herramienta preferida en la especificación |

Versiones: la especificación no fija ninguna. Las propone `software-architect`: las del backend y del servicio de tareas programadas en `ADR-002`; las del resto del stack siguen en `ADR-001`.
