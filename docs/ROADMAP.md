# Roadmap

> **Quién escribe qué**: `project-manager` mantiene fases e hitos. Cambiar alcance, fechas o el orden de los hitos requiere tu aprobación (`approve.sh CHANGE:roadmap-<slug>`).
>
> **Formato** (lo leen los scripts): cada hito es un encabezado `## MILESTONE-NN — Nombre`. El hito actual es el primero que tiene tareas sin verificar (o ninguna tarea todavía). Las tareas se asocian con `--milestone MILESTONE-NN` en `state.sh new`.

> **Plan vigente**: los hitos MILESTONE-01 a MILESTONE-08 reproducen las 8 fases de la sección 16 de la especificación del usuario, en su orden original y con sus nombres literales. La regla 9 de la sección 17 ("no avances a una fase nueva sin verificar la anterior") rige entre hitos: cada hito depende del anterior verificado.
> **Cambios aprobados**: C1, C2 y C3 están incorporados al plan vigente (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); se marcan en los hitos 03, 04, 05 y 07 y se resumen en el registro del final. El reparto de los tipos de alerta entre hitos es una lectura derivada de C2, pendiente de confirmación del usuario (apartado "Tipos de alerta por hito").
> **Propuestas**: al final del documento, en el apartado **PROPUESTA — pendiente de aprobación del usuario** (C4, preguntas nuevas y otras propuestas). No forman parte del plan vigente hasta que el usuario las apruebe.
> **Fechas**: el usuario no ha dado plazos; todas las fechas están "por definir". No hay estimaciones de duración.
> **Tareas**: las descomposiciones y los niveles de riesgo son orientativos; las tareas las crea technical-lead y el riesgo final lo fija `state.sh`. Convención de tipos: API = contrato `docs/api/openapi.yaml`; BD = esquema y migración; BE = backend; FE = frontend; UX = diseño; QA = pruebas; INFRA = infraestructura.

## MILESTONE-01 — Análisis y arquitectura (Fase 1)
- Objetivo: análisis completo y arquitectura aprobada, sin código de aplicación.
- Alcance (sección 16, Fase 1): analizar los requerimientos; identificar reglas de negocio; identificar posibles conflictos; diseñar arquitectura; diseñar modelo entidad-relación; definir relaciones entre entidades; identificar índices y restricciones; definir estructura del proyecto; definir estrategia de notificaciones. Los 12 entregables de la "PRIMERA TAREA" (incluido este plan por fases) forman parte de esta fase.
- Dependencias: ninguna.
- Criterio de salida: TASK-001 a TASK-005 VERIFIED e integradas; `ADR-001` (stack y versiones, incluida la opción para el servicio de tareas programadas) en estado ACCEPTED por el usuario; ningún ADR en estado PROPOSED en `docs/DECISIONS.md` al cerrar el hito; preguntas abiertas P1 a P28 y conflictos C1 a C4 respondidos por el usuario o registrados como decisión pendiente con responsable.
- Decisiones del usuario necesarias antes de empezar: ninguna bloqueante (ya iniciado). Para cerrarlo: aprobar `ADR-001` y la arquitectura; la conectividad (P18) ya está decidida: sin versión para celular ni modo sin conexión, uso on-premise con conexión al servidor (decisión del usuario del 2026-11-24); responder las preguntas de `docs/PROJECT.md` y del informe del analista de requisitos.
- Tareas orientativas: documentación de análisis y arquitectura, modelo ER y diseño de BD (tareas de análisis/documentación, sin BD real), estrategia de notificaciones, plan por fases (esta tarea). Riesgo probable: R1 a R3 (la arquitectura es R3 por política).
- Fecha objetivo: por definir.

## MILESTONE-02 — Infraestructura (Fase 2)
- Objetivo: repositorio y entorno de desarrollo reproducibles, con los servicios comunicándose entre sí.
- Alcance (sección 16, Fase 2): crear estructura del repositorio; configurar Docker; crear Docker Compose; configurar PostgreSQL; configurar Django; configurar React, TypeScript y Tailwind; verificar comunicación entre servicios.
- Dependencias: MILESTONE-01 verificado (sin `ADR-001` aprobado no se inicia código).
- Criterio de salida: `docker compose up` levanta base de datos, backend y frontend desde cero; verificación de comunicación entre servicios con evidencia (`evidence.sh`); `factory.config.json → commands` rellenos para build, test y lint (hoy un comando vacío bloquea VERIFIED); tareas R3 de infraestructura con aprobación del usuario.
- Decisiones del usuario necesarias antes de empezar: `ADR-001` (stack y versiones; Celery/Redis u otra opción para tareas programadas); servidor de destino (SO y hardware, P28) en la medida en que condicione Docker; gestión de secretos; idioma (solo español o no) y navegadores objetivo (P28), que condicionan el esqueleto del frontend.
- Tareas orientativas: INFRA (Dockerfiles, Compose, variables de entorno y `.env.example`); BE (esqueleto Django y conexión a PostgreSQL); FE (esqueleto React, TypeScript, Tailwind); QA (prueba de humo de comunicación entre servicios); configuración de comandos de build/test/lint. Riesgo probable: R3 en infraestructura, secretos y el esqueleto Django con conexión a PostgreSQL (maneja credenciales); R1 a R2 en el esqueleto del frontend.
- Fecha objetivo: por definir.

## MILESTONE-03 — Usuarios y vehículos (Fase 3)
- Objetivo: acceso autenticado con permisos por rol y gestión de vehículos con kilometraje.
- Alcance (sección 16, Fase 3): autenticación; roles y permisos; CRUD de vehículos; registro de kilometraje; dashboard inicial. La sección 3 exige además que un kilometraje inferior al último confirmado solo se registre mediante un procedimiento administrativo autorizado y auditado. Aprobado el 2026-11-24 (`CHANGE:flota-quito-remolques`): catálogo de tipos de unidad (camión rígido, tractocamión, semirremolque, remolque, volqueta), peso bruto vehicular y configuración MTOP por unidad, e historial de enganche tractocamión ↔ remolcado con kilometraje derivado del cabezal o del hubodómetro.
  - Incorporado por C1 (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`, opción B): infraestructura mínima de auditoría, es decir, tabla de registro con los campos de la especificación (sección 12), servicio de escritura reutilizable y registro de las operaciones críticas de la Fase 3 según P26 (incluida la corrección de kilometraje auditada). Las operaciones de la Fase 5 se registran en MILESTONE-05 con el mismo servicio. La consulta, filtros, retención y cobertura del resto de operaciones quedan en la Fase 7.
  - Incorporado por C3 (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`, opción A): el dashboard inicial muestra indicadores solo de usuarios, vehículos y kilometraje. Los indicadores concretos NO están definidos (decisión pendiente del usuario).
- Dependencias: MILESTONE-02 verificado.
- Criterio de salida: contrato de API de los módulos en `docs/api/openapi.yaml` VERIFIED antes de implementarlos; autenticación y RBAC VERIFIED con `security_scan` y revisión de security-engineer y software-architect; CRUD de vehículos y registro de kilometraje VERIFIED con pruebas de reglas de negocio; corrección de kilometraje a la baja solo mediante el procedimiento autorizado y auditado (sección 3); infraestructura mínima de auditoría VERIFIED y registrando las operaciones críticas de la Fase 3 según P26, incluida la corrección de kilometraje (C1, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); dashboard inicial VERIFIED con indicadores solo de usuarios, vehículos y kilometraje, una vez definidos por el usuario (C3, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); todo integrado.
- Decisiones del usuario necesarias antes de empezar: mecanismo de autenticación, política de contraseñas, 2FA y directorio corporativo (P25); roles fijos o configurables y roles múltiples (P24); estados del vehículo, quién los cambia y transiciones (P4); definición de kilometraje "confirmado", fuentes y quién autoriza la corrección a la baja (P5); horómetro (P6); alcance de vehículos (P1, P2); campo de categoría de licencia requerida en el vehículo y su correspondencia con el tipo de licencia (P7); qué operaciones son críticas y deben auditarse (P26, requerida antes de la Fase 3 por C1, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); qué indicadores concretos lleva el dashboard inicial (pendiente de definición por el usuario, C3).
- Tareas orientativas: API (auth, usuarios, vehículos, kilometraje); BD (usuarios, roles, vehículos, historial de kilometraje, tabla de auditoría); BE (autenticación, RBAC, vehículos, kilometraje, corrección autorizada de kilometraje, servicio de escritura de auditoría); FE (login, administración, vehículos, dashboard inicial); UX (flujos y sistema visual); QA (reglas de kilometraje, permisos, registro de auditoría). Riesgo probable: R3 en autenticación y RBAC, en la auditoría (IP y datos de usuarios) y en la corrección de kilometraje a la baja (procedimiento autorizado); R2 en vehículos, registro de kilometraje y dashboard.
- Fecha objetivo: por definir.

## MILESTONE-04 — Mantenimientos y llantas (Fase 4)
- Objetivo: planes de mantenimiento configurables, historial, garantías, llantas y su vida útil, con las alertas de estos módulos generadas por el núcleo del motor de alertas.
- Alcance (sección 16, Fase 4): planes preventivos; historial de mantenimientos; control de garantías; gestión de llantas; cálculo de vida útil; alertas por kilometraje.
  - Incorporado por C2 (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`, opción B): núcleo del motor de alertas, es decir, entidad de alerta con los campos de la sección 9, catálogo de tipos y de las 5 prioridades de la sección 9, deduplicación (no generar alertas duplicadas para el mismo evento, sección 9), evaluación programada y alertas visibles dentro de la aplicación.
  - Consecuencia de C2: la evaluación programada necesita el servicio de tareas programadas (sección 2, "Servicio de tareas programadas para notificaciones y procesos automáticos"), por lo que la tarea INFRA de ese servicio (worker y planificador, con la opción que fije `ADR-001`) se construye en este hito.
  - Alertas que genera este hito sobre el núcleo (lectura derivada de C2 hecha por technical-lead, pendiente de confirmación del usuario; ver "Tipos de alerta por hito"): mantenimiento próximo, pendiente y vencido (sección 4); vida útil de llantas al 75 %, al 90 % y al alcanzar el límite, con porcentajes configurables (sección 5); garantías próximas a vencer (sección 9).
- Dependencias: MILESTONE-03 verificado (vehículos y kilometraje); `ADR-001` ACCEPTED (opción del servicio de tareas programadas).
- Criterio de salida: contrato de API de los módulos VERIFIED antes de implementarlos; planes, historial, garantías, llantas y vida útil VERIFIED; intervalos y vida útil configurables, sin valores de ejemplo como definitivos (sección 17.3 y 17.4); porcentajes de alerta de llantas configurables (sección 5); servicio de tareas programadas VERIFIED (tarea INFRA R3 con aprobación del usuario); núcleo del motor de alertas VERIFIED con deduplicación probada y con las alertas de este hito visibles en la aplicación (C2, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); todo integrado.
- Decisiones del usuario necesarias antes de empezar: planes por kilometraje, tiempo u horas y precedencia vehículo/modelo (P8); definición de próximo, pendiente y vencido y si bloquea asignación (P9); flujo de estados del mantenimiento, talleres, repuestos (P11); garantía por fecha o kilometraje, antelación de "próxima a vencer", IVA, adjuntos (P12); esquema de posiciones de llantas, repuestos y bodega (P13); vida útil de llantas, reencauche y bloqueos (P14); estados de la alerta, responsable y frecuencia de evaluación (P23, requerida antes de la Fase 4 por C2, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`). Los valores reales de planes e intervalos no bloquean este hito: al ser configurables (17.4), son datos para la puesta en marcha (17.3) y se piden en MILESTONE-08.
- Tareas orientativas: API (mantenimientos, garantías, llantas, alertas); BD (planes, mantenimientos, garantías, llantas, posiciones, adjuntos, alertas); INFRA (servicio de tareas programadas: worker y planificador según `ADR-001`); BE (cálculo de kilometraje restante, vida útil, garantías vigentes, núcleo del motor de alertas con deduplicación y evaluación programada, alertas de mantenimiento, llantas y garantías; C2); FE (módulo de mantenimiento, llantas, vista de alertas en la aplicación); UX; QA (reglas de negocio de intervalos, vida útil, umbrales de llantas y deduplicación de alertas). Riesgo probable: R3 en el servicio de tareas programadas (infraestructura); R2 en el resto; R3 si el almacenamiento de adjuntos o algún bloqueo de seguridad lo exige.
- Fecha objetivo: por definir.

## MILESTONE-05 — Conductores e inspecciones (Fase 5)
- Objetivo: gestión de conductores y licencias e inspección semanal con registro fotográfico y reporte de novedades.
- Alcance (sección 16, Fase 5): gestión de conductores; control de licencias; protocolo semanal; registro fotográfico; reporte de novedades. Aprobado el 2026-11-24 (`CHANGE:p34-p18-docs-legales-offline`, `CHANGE:flota-quito-remolques`): catálogo de categorías de licencia ANT (C, E, G) con correspondencia tipo de unidad y peso → categoría, puntos de licencia con alerta por umbral, y control de documentación legal con catálogo de documentos de empresa (autorización ANT de transporte por cuenta propia) y de unidad (habilitación, póliza de responsabilidad civil, matrícula con SPPAT, revisión técnica AMT, certificado MTOP cuando aplique); un documento vencido solo genera alerta.
  - Afectado por C1 (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`): la modificación de inspecciones finalizadas solo con autorización y trazabilidad (sección 6, regla 4) se registra con la infraestructura de auditoría de la Fase 3.
  - Afectado por C2 (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`): este hito genera, sobre el núcleo del motor de alertas de la Fase 4, las alertas de sus módulos: licencias próximas a vencer (6, 3 y 1 meses antes, intervalos configurables) y licencia vencida (sección 7); inspecciones semanales pendientes (sección 6, regla 2); defectos u observaciones críticas (sección 6, regla 5; sección 9); documentación pendiente en la medida en que derive del elemento de inspección "Documentación del vehículo" (sección 6). Lectura derivada de C2 hecha por technical-lead, pendiente de confirmación del usuario (ver "Tipos de alerta por hito").
- Dependencias: MILESTONE-04 verificado (cadena estricta, regla 17.9); usa la infraestructura de auditoría de la Fase 3 y el núcleo del motor de alertas y el servicio de tareas programadas de la Fase 4.
- Criterio de salida: contrato de API de los módulos VERIFIED antes de implementarlos; conductores, licencias con historial de renovaciones, plantilla configurable y registro de inspección semanal, fotos y novedades VERIFIED; modificación de inspecciones finalizadas solo con autorización y registrada en la auditoría (C1, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); alertas de este hito generadas sobre el núcleo del motor, sin duplicados y visibles en la aplicación (C2); datos personales tratados conforme a `security-policy.md`; revisión de security-engineer; todo integrado.
- Decisiones del usuario necesarias antes de empezar: conductor como usuario del sistema, varias licencias, estado laboral (P19); quién inspecciona (conductor o camión) (P15); semana calendario o móvil (P16); qué es "crítico" y si bloquea automáticamente (P10); inspección crítica pendiente (P17); fotos obligatorias en defectos y versionado de plantillas (P18; la conectividad ya decidida en la Fase 1); almacenamiento, formatos, tamaño y retención de las fotos de inspección (P18 y P28; ver pregunta nueva propuesta al final); definición de "novedades" e "incidencias" (P21). La correspondencia entre categoría de licencia y vehículo (P7) ya está decidida antes de la Fase 3.
- Tareas orientativas: API; BD (conductores, licencias e historial de renovaciones, plantillas, inspecciones, fotos, novedades); BE (incluidas las alertas de licencias, inspecciones pendientes y defectos críticos sobre el núcleo del motor); FE (formulario de inspección apto para uso en campo, conductores); UX; QA; revisión de seguridad por almacenamiento de archivos. Riesgo probable: R3 en datos personales de conductores (identificación, teléfono, correo, licencia) y en la modificación autorizada de inspecciones finalizadas (sección 6, regla 4); R2 en inspecciones y novedades.
- Fecha objetivo: por definir.

## MILESTONE-06 — Asignaciones (Fase 6)
- Objetivo: entrega y devolución de vehículos con historial de uso y validaciones de seguridad.
- Alcance (sección 16, Fase 6): entrega de vehículos; devolución; registro de kilometraje; historial de utilización; validaciones de seguridad.
- Dependencias: MILESTONE-05 verificado (cadena estricta, regla 17.9); estado del vehículo (03), mantenimiento (04), licencias e inspecciones (05) alimentan las validaciones.
- Criterio de salida: contrato de API de los módulos VERIFIED antes de implementarlos; entrega y devolución VERIFIED con condición física, kilometraje y novedades (sección 8); validaciones de seguridad cubiertas por pruebas de reglas de negocio, una por cada regla: las 6 reglas de la sección 8 (1, un camión sin dos asignaciones activas simultáneas; 2, un conductor sin asignaciones incompatibles, según P20; 3, no asignar un camión fuera de servicio; 4, no asignar un camión con inspección crítica pendiente, según P17; 5, no asignar a un conductor con licencia vencida; 6, todas las asignaciones conservan su historial), la categoría de licencia correspondiente al vehículo (sección 7, según P7) y el bloqueo por condición crítica de seguridad hasta su revisión y liberación autorizada (sección 6, regla 6, según P10), más las que el usuario decida en P3 y P9; consulta de quién usó un camión en una fecha VERIFIED; todo integrado.
- Decisiones del usuario necesarias antes de empezar: qué estados del vehículo permiten asignación (P3); asignación incompatible (P20); flujo de solicitud, autorización, entrega y devolución y asignaciones futuras (P20); bloqueo automático o decisión del Supervisor (P10); si mantenimiento vencido bloquea (P9); unidad del combustible y cargas (P21).
- Tareas orientativas: API; BD (asignaciones, historial); BE (reglas de validación, autorización de asignaciones y liberaciones, kilometraje de entrega y devolución); FE; UX; QA (reglas de negocio, concurrencia de asignaciones). Riesgo probable: R3 (autorización de asignaciones y liberaciones por el Supervisor, sección 11 y P20; datos del conductor); R2 en historial y consultas.
- Fecha objetivo: por definir.

## MILESTONE-07 — Reportes y alertas (Fase 7)
- Objetivo: visión gerencial, reportes de costos, notificaciones automáticas y auditoría completa, sobre lo adelantado en las Fases 3, 4 y 5.
- Alcance (sección 16, Fase 7): dashboard gerencial; indicadores; reportes de costos; notificaciones automáticas; auditoría. Aprobado el 2026-11-16 (`CHANGE:roadmap-c1-c3`), este hito amplía lo anterior en lugar de crearlo:
  - C1 (opción B): consulta de auditoría, filtros, retención y cobertura del resto de operaciones críticas, sobre la infraestructura de la Fase 3.
  - C2 (opción B), sobre el núcleo del motor de la Fase 4 y las alertas de las Fases 4 y 5: notificaciones por canales externos, con la arquitectura preparada para correo y, posteriormente, WhatsApp (sección 9); envío real por correo solo si P22 lo confirma; destinatarios; escalamiento solo si P23 lo confirma; configuración de alertas (rol Administrador del sistema, sección 11) y consulta de alertas. No se crean aquí los tipos de alerta de otros módulos (ver "Tipos de alerta por hito").
  - C3 (opción A): el dashboard gerencial amplía el dashboard inicial de la Fase 3 con todos los módulos, costos y disponibilidad de flota.
- Dependencias: MILESTONE-06 verificado (y con él MILESTONE-03 a MILESTONE-05: datos a reportar y eventos a notificar); infraestructura de auditoría (Fase 3), núcleo del motor de alertas y servicio de tareas programadas (Fase 4) y dashboard inicial (Fase 3).
- Criterio de salida: contrato de API de los módulos VERIFIED antes de implementarlos; dashboard gerencial (ampliación del inicial), indicadores, reportes de costos, notificaciones automáticas y auditoría completa VERIFIED; registro de auditoría con los campos de la especificación, con consulta, filtros, retención y cobertura de las operaciones críticas; notificaciones por canales externos según lo que decida el usuario en P22 y P23, reutilizando el motor de alertas y el servicio de tareas programadas de la Fase 4 sin duplicar lógica; todo integrado.
- Decisiones del usuario necesarias antes de empezar: cálculo de disponibilidad de flota y reportes concretos con formato de exportación (P27); destinatarios de cada tipo de alerta y si hay escalamiento (P23; estados, responsable y frecuencia ya decididos para la Fase 4); envío real por correo y servidor SMTP (P22); retención y quién consulta la auditoría (P26; las operaciones críticas ya decididas para la Fase 3).
- Tareas orientativas: API; BD (ampliaciones de alertas y auditoría); BE (agregaciones, notificaciones por canales externos sobre el motor existente, nuevas tareas programadas sobre el servicio de la Fase 4, consulta y retención de auditoría); FE (ampliación del dashboard, reportes, consulta de auditoría y de alertas); UX; INFRA (SMTP, solo si P22 confirma el envío real); QA. Riesgo probable: R3 en auditoría (IP y datos de usuarios) y, si hay envío real, en secretos de correo; R2 en dashboard y reportes.
- Fecha objetivo: por definir.

## MILESTONE-08 — Pruebas y despliegue (Fase 8)
- Objetivo: sistema probado de extremo a extremo y desplegable en el servidor de destino, con respaldo y documentación.
- Alcance (sección 16, Fase 8): pruebas unitarias; pruebas de integración; pruebas de reglas de negocio; pruebas de seguridad; verificación de persistencia Docker; procedimiento de respaldo y restauración; documentación de instalación y operación.
- Dependencias: MILESTONE-07 verificado.
- Criterio de salida: suites unitaria, de integración, de reglas de negocio y de seguridad ejecutadas con evidencia registrada; persistencia Docker verificada; restauración de un respaldo probada; documentación de instalación y operación completa; release aprobado por el usuario.
- Decisiones del usuario necesarias antes de empezar: servidor de destino, respaldos, RPO/RTO (P28); carga inicial de datos (P28); planes, intervalos y vida útil reales para la puesta en marcha (sección 17.3); autorización explícita de despliegue y release (solo el usuario). El idioma y los navegadores (P28) ya están decididos antes de la Fase 2.
- Tareas orientativas: QA (completar y consolidar pruebas); INFRA (respaldo, restauración, persistencia, despliegue); revisión de seguridad; documentación; release. Riesgo probable: R3 (infraestructura, secretos, release).
- Fecha objetivo: por definir.

## Tipos de alerta por hito (lectura derivada de C2, pendiente de confirmación del usuario)
> Lectura de C2 hecha por technical-lead el 2026-11-16, no aprobada todavía por el usuario: el núcleo del motor (MILESTONE-04) define el catálogo de tipos y prioridades, la deduplicación y las alertas visibles en la aplicación; cada fase genera, sobre ese núcleo, las alertas de sus propios módulos; MILESTONE-07 añade canales externos, destinatarios, escalamiento, configuración y consulta. El usuario puede corregirla en la auditoría del roadmap.

| Tipo de alerta (sección 9 salvo indicación) | Hito que la genera | Origen en la especificación | Decisiones que la condicionan |
|---|---|---|---|
| Mantenimiento próximo, pendiente y vencido | MILESTONE-04 | Sección 4 (preventivos) y sección 9 | P8, P9 |
| Vida útil de llantas próxima a terminar (75 %, 90 % y límite, porcentajes configurables) | MILESTONE-04 | Sección 5 y sección 9 | P14 |
| Garantías próximas a vencer | MILESTONE-04 | Sección 9 y sección 4 (garantías) | P12 (antelación; por fecha o kilometraje) |
| Licencias próximas a vencer (6, 3 y 1 meses, configurables) y licencia vencida | MILESTONE-05 | Sección 7 y sección 9 | P19 |
| Inspecciones semanales pendientes | MILESTONE-05 | Sección 6, regla 2, y sección 9 | P15, P16 |
| Defectos u observaciones críticas | MILESTONE-05 | Sección 6, regla 5, y sección 9 | P10 |
| Documentación pendiente | MILESTONE-05: elemento de inspección "Documentación del vehículo" y vencimientos de matrícula, revisión técnica y SPPAT (solo alerta, no bloquea la asignación; decisión del usuario del 2026-11-24) | Sección 9 y sección 6; `docs/PROJECT.md` | P1 y detalle pendiente en `docs/PROJECT.md` |
| Vehículos fuera de servicio | Sin hito en la lectura de technical-lead. Propuesta de project-manager: MILESTONE-04, porque el estado del vehículo existe desde la Fase 3 y el núcleo nace en la 4 | Sección 9 y sección 3 (estados) | P4 |

- Las garantías no son una alerta "por kilometraje" (salvo que P12 lo defina así); entran en MILESTONE-04 porque el control de garantías es alcance de la Fase 4. El usuario debe confirmarlo junto con el resto de la lectura.
- MILESTONE-07 no genera tipos de alerta nuevos de otros módulos: añade notificaciones por canales externos (correo condicionado a P22; WhatsApp posterior), destinatarios, escalamiento (condicionado a P23), configuración y consulta.

## Riesgos de planificación y dependencias externas
- **Decisiones del usuario pendientes (P1 a P28)**: es el mayor riesgo. Cada hito lista las que necesita; las respuestas deben llegar antes de iniciar el hito. Sin ellas se corre el riesgo de implementar reglas inventadas (sección 17.1).
- **Reglas de seguridad operativa sin definir**: P3, P9, P10, P17 y P20 deciden qué bloquea una asignación; afectan MILESTONE-03, 04, 05 y 06.
- **Valores de mantenimiento**: la sección 17.3 prohíbe valores ficticios definitivos. Como los planes, intervalos y vida útil son configurables (17.4), no bloquean la implementación; el usuario debe aportar los valores reales para la puesta en marcha (MILESTONE-08).
- **Comandos de la fábrica sin configurar**: un comando vacío en `factory.config.json` bloquea VERIFIED; deben definirse al terminar `ADR-001` y antes de cerrar MILESTONE-02.
- **Servicio de tareas programadas en MILESTONE-04**: por C2 pasa a ser infraestructura R3 de ese hito (aprobación del usuario) y depende de la opción que fije `ADR-001`.
- **Servidor y accesos de destino**: SO, hardware, red interna o acceso externo, certificados HTTPS, SMTP corporativo (solo si P22 confirma el envío real) y directorio corporativo no están definidos; condicionan MILESTONE-02, 07 y 08.
- **Cumplimiento de datos personales**: aplica la Ley Orgánica de Protección de Datos Personales de Ecuador, que la especificación no menciona; afecta a MILESTONE-05 y 07 y debe confirmarse con el usuario.
- **Cuello de botella de aprobaciones**: ADR, tareas R3, merges y releases requieren al usuario; el flujo se detiene si no está disponible.
- **Cadena estricta de fases**: por la regla 9, un defecto sin resolver en una fase bloquea las siguientes; el retraso se propaga.
- **Carga inicial de datos**: si existen datos en hojas de cálculo (P28), su migración no está en ninguna fase.
- **C4**: la especificación pide un único asistente arquitecto y desarrollador; el proyecto se construye con la fábrica de agentes. Este roadmap mapea las 8 fases a hitos, pero el usuario debe confirmar que ese método sustituye al descrito en la sección 1.

### Requisitos de la especificación sin fase en la sección 16 (mapeo pendiente)
> Están en la especificación o en `docs/PROJECT.md`, pero la sección 16 no los asigna a ninguna fase. No se incorporan a ningún hito hasta que el usuario confirme el mapeo; la columna "Lectura propuesta" es solo una propuesta.

| Requisito | Origen | Lectura propuesta (pendiente del usuario) |
|---|---|---|
| Calendario de mantenimientos | Sección 14 | MILESTONE-04 (módulo de mantenimiento) |
| Centro de notificaciones | Sección 14 | La vista de alertas en la aplicación nace en MILESTONE-04 (C2); falta confirmar si es ya el centro de notificaciones o se completa en MILESTONE-07 con la consulta de alertas |
| Anulación lógica de la información histórica (sin borrado físico) | Sección 12 | Transversal: cada hito la aplica a sus propios registros (03 kilometraje, 04 mantenimientos, 05 inspecciones, 06 asignaciones) |
| Filtros por fechas y vehículo del dashboard | Sección 10 | Parte del dashboard gerencial de MILESTONE-07; falta confirmar si aplica también al dashboard inicial de MILESTONE-03 |
| Control de la documentación legal del vehículo (matrícula, revisión técnica vehicular, SPPAT) | `docs/PROJECT.md` (decisiones del usuario del 2026-11-16 y 2026-11-24) | Decidido: MILESTONE-05, junto a licencias; un documento vencido solo genera alerta, no bloquea la asignación (`CHANGE:p34-p18-docs-legales-offline`). Pendiente: campos de cada documento y antelación de las alertas |

---

# Registro de decisiones aprobadas

## APROBADO el 2026-11-16 (`CHANGE:roadmap-c1-c3`)
Incorporado al plan vigente en MILESTONE-03, 04, 05 y 07. Este registro solo conserva qué se decidió.
- **C1 — Auditoría**: APROBADO, opción B. Infraestructura mínima de auditoría en la Fase 3 (registro con los campos de la especificación, servicio de escritura reutilizable, registro de las operaciones críticas de la Fase 3 según P26; la Fase 5 registra con ese servicio la modificación de inspecciones). Consulta, filtros, retención y cobertura del resto de operaciones en la Fase 7. Exige decidir P26 antes de la Fase 3.
- **C2 — Alertas por kilometraje**: APROBADO, opción B. Núcleo del motor de alertas en la Fase 4, con las alertas por kilometraje como primer uso. Envío por correo, destinatarios, escalamiento y demás tipos en la Fase 7. Exige decidir P23 (estados, responsable, frecuencia) antes de la Fase 4. Consecuencias aplicadas en el plan: el servicio de tareas programadas que necesita la evaluación programada pasa a MILESTONE-04 (R3, según `ADR-001`); el reparto de tipos de alerta entre hitos es una lectura derivada de technical-lead, pendiente de confirmación del usuario (apartado "Tipos de alerta por hito").
- **C3 — Dashboards**: APROBADO, opción A. Dashboard inicial (Fase 3) con indicadores solo de usuarios, vehículos y kilometraje; dashboard gerencial (Fase 7) lo amplía con todos los módulos, costos y disponibilidad. DECISIÓN PENDIENTE del usuario: qué indicadores concretos lleva el dashboard inicial (no se asume ninguno).

---

# PROPUESTA — pendiente de aprobación del usuario

> Nada de este apartado forma parte del plan vigente. Cambiar el orden o el alcance de las fases requiere `approve.sh CHANGE:roadmap-<slug>`. El plan vigente sigue como arriba hasta entonces.

## C4 — Método de trabajo (PENDIENTE)
- La especificación (sección 1) pide un único asistente arquitecto y desarrollador; el proyecto se construye con la fábrica de agentes. Pendiente de que el usuario confirme que la fábrica sustituye a ese método. Hasta entonces el plan mapea las 8 fases a hitos sin cambio de alcance.

## Preguntas nuevas propuestas (PENDIENTES)
> Sin número P asignado: la numeración de preguntas la lleva requirements-analyst. No son alcance.
- **Defectos de inspección y mantenimiento**: ¿un defecto u observación crítica detectado en la inspección semanal debe vincularse con un mantenimiento correctivo (por ejemplo, abrirlo o referenciarlo)? La especificación no lo pide.
- **Fotos de inspección**: ¿qué formatos y tamaño máximo se admiten, dónde se almacenan y cuánto se retienen? P18 y P28 lo rozan, pero ninguna pregunta lo cubre de forma explícita.

## Otras propuestas (PENDIENTES)
- **Momento de pedir las decisiones por hito**: las decisiones listadas en "Decisiones del usuario necesarias antes de empezar" que en la Fase 1 queden registradas como decisión pendiente se piden al usuario, como tarde, antes de crear las tareas del hito que las necesita. Esto no relaja el criterio de salida del MILESTONE-01: P1 a P28 tienen que estar respondidas o registradas como pendientes, con responsable, al cerrar la Fase 1.
- **Orden de la cadena de hitos**: sin otros cambios de orden propuestos. La Fase 6 depende de las Fases 4 y 5, y ya viene después de ambas.
