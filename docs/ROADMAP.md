# Roadmap

> **Quién escribe qué**: `project-manager` mantiene fases e hitos. Cambiar alcance, fechas o el orden de los hitos requiere tu aprobación (`approve.sh CHANGE:roadmap-<slug>`).
>
> **Formato** (lo leen los scripts): cada hito es un encabezado `## MILESTONE-NN — Nombre`. El hito actual es el primero que tiene tareas sin verificar (o ninguna tarea todavía). Las tareas se asocian con `--milestone MILESTONE-NN` en `state.sh new`.

> **Plan vigente**: los hitos MILESTONE-01 a MILESTONE-08 reproducen las 8 fases de la sección 16 de la especificación del usuario, en su orden original. La regla 9 de la sección 17 ("no avances a una fase nueva sin verificar la anterior") rige entre hitos.
> **Cambios aprobados**: C1, C2 y C3 están incorporados al plan vigente (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); se marcan en los hitos 03, 04, 05 y 07 y se resumen en el registro del final.
> **Propuestas**: al final del documento, en el apartado **PROPUESTA — pendiente de aprobación del usuario** (C4, renombrado del MILESTONE-01 y otras propuestas). No forman parte del plan vigente hasta que el usuario las apruebe.
> **Fechas**: el usuario no ha dado plazos; todas las fechas están "por definir". No hay estimaciones de duración.
> **Tareas**: las descomposiciones y los niveles de riesgo son orientativos; las tareas las crea technical-lead y el riesgo final lo fija `state.sh`. Convención de tipos: API = contrato `docs/api/openapi.yaml`; BD = esquema y migración; BE = backend; FE = frontend; UX = diseño; QA = pruebas; INFRA = infraestructura.

## MILESTONE-01 — Análisis y arquitectura (Fase 1)
- Objetivo: análisis completo y arquitectura aprobada, sin código de aplicación.
- Alcance (sección 16, Fase 1): analizar los requerimientos; identificar reglas de negocio; identificar posibles conflictos; diseñar arquitectura; diseñar modelo entidad-relación; definir relaciones entre entidades; identificar índices y restricciones; definir estructura del proyecto; definir estrategia de notificaciones. Los 12 entregables de la "PRIMERA TAREA" (incluido este plan por fases) forman parte de esta fase.
- Dependencias: ninguna.
- Criterio de salida: TASK-001 a TASK-005 VERIFIED e integradas; `ADR-001` (stack) en estado ACCEPTED por el usuario; ADR de arquitectura aprobados; preguntas abiertas P1 a P28 y conflictos C1 a C4 respondidos por el usuario o registrados como decisión pendiente con responsable.
- Decisiones del usuario necesarias antes de empezar: ninguna bloqueante (ya iniciado). Para cerrarlo: aprobar `ADR-001` y la arquitectura, y responder las preguntas de `docs/PROJECT.md` y del informe del analista de requisitos.
- Tareas orientativas: documentación de análisis y arquitectura, modelo ER y diseño de BD (tareas de análisis/documentación, sin BD real), estrategia de notificaciones, plan por fases (esta tarea). Riesgo probable: R1 a R3 (la arquitectura es R3 por política).
- Fecha objetivo: por definir.

## MILESTONE-02 — Infraestructura (Fase 2)
- Objetivo: repositorio y entorno de desarrollo reproducibles, con los servicios comunicándose entre sí.
- Alcance (sección 16, Fase 2): crear estructura del repositorio; configurar Docker; crear Docker Compose; configurar PostgreSQL; configurar Django; configurar React, TypeScript y Tailwind; verificar comunicación entre servicios.
- Dependencias: MILESTONE-01 verificado (sin `ADR-001` aprobado no se inicia código).
- Criterio de salida: `docker compose up` levanta base de datos, backend y frontend desde cero; verificación de comunicación entre servicios con evidencia (`evidence.sh`); `factory.config.json → commands` rellenos para build, test y lint (hoy un comando vacío bloquea VERIFIED); tareas R3 de infraestructura con aprobación del usuario.
- Decisiones del usuario necesarias antes de empezar: `ADR-001` (stack y versiones; Celery/Redis u otra opción para tareas programadas); servidor de destino (SO y hardware, P28) en la medida en que condicione Docker; gestión de secretos.
- Tareas orientativas: INFRA (Dockerfiles, Compose, variables de entorno y `.env.example`); BE (esqueleto Django y conexión a PostgreSQL); FE (esqueleto React, TypeScript, Tailwind); QA (prueba de humo de comunicación entre servicios); configuración de comandos de build/test/lint. Riesgo probable: R3 en infraestructura y secretos; R1 a R2 en esqueletos.
- Fecha objetivo: por definir.

## MILESTONE-03 — Usuarios y vehículos (Fase 3)
- Objetivo: acceso autenticado con permisos por rol y gestión de vehículos con kilometraje.
- Alcance (sección 16, Fase 3): autenticación; roles y permisos; CRUD de vehículos; registro de kilometraje; dashboard inicial. La sección 7 menciona además corrección de kilometraje auditada.
  - Incorporado por C1 (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`, opción B): infraestructura mínima de auditoría, es decir, tabla de registro con los campos de la especificación, servicio de escritura reutilizable y registro de las operaciones de las Fases 3 y 5 (incluida la corrección de kilometraje auditada). La consulta, filtros, retención y cobertura del resto de operaciones quedan en la Fase 7.
  - Incorporado por C3 (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`, opción A): el dashboard inicial muestra indicadores solo de usuarios, vehículos y kilometraje. Los indicadores concretos NO están definidos (decisión pendiente del usuario).
- Dependencias: MILESTONE-02 verificado.
- Criterio de salida: autenticación y RBAC VERIFIED con `security_scan` y revisión de security-engineer y software-architect; CRUD de vehículos y registro de kilometraje VERIFIED con pruebas de reglas de negocio; contrato de API de los módulos en `docs/api/openapi.yaml` VERIFIED antes de implementarlos; infraestructura mínima de auditoría VERIFIED y registrando la corrección de kilometraje (C1, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); dashboard inicial VERIFIED con indicadores solo de usuarios, vehículos y kilometraje, una vez definidos por el usuario (C3, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); todo integrado.
- Decisiones del usuario necesarias antes de empezar: mecanismo de autenticación, política de contraseñas, 2FA y directorio corporativo (P25); roles fijos o configurables y roles múltiples (P24); estados del vehículo, quién los cambia y transiciones (P4); definición de kilometraje "confirmado", fuentes y quién autoriza la corrección a la baja (P5); horómetro (P6); alcance de vehículos (P1, P2); qué operaciones son críticas y deben auditarse (P26, requerida antes de la Fase 3 por C1, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); qué indicadores concretos lleva el dashboard inicial (pendiente de definición por el usuario, C3).
- Tareas orientativas: API (auth, usuarios, vehículos, kilometraje); BD (usuarios, roles, vehículos, historial de kilometraje, tabla de auditoría); BE (autenticación, RBAC, vehículos, kilometraje, servicio de escritura de auditoría); FE (login, administración, vehículos, dashboard inicial); UX (flujos y sistema visual); QA (reglas de kilometraje, permisos, registro de auditoría). Riesgo probable: R3 en autenticación y RBAC y en la auditoría (IP y datos de usuarios); R2 en vehículos y kilometraje; R2 en dashboard.
- Fecha objetivo: por definir.

## MILESTONE-04 — Mantenimientos y llantas (Fase 4)
- Objetivo: planes de mantenimiento configurables, historial, garantías, llantas y su vida útil, con alertas por kilometraje.
- Alcance (sección 16, Fase 4): planes preventivos; historial de mantenimientos; control de garantías; gestión de llantas; cálculo de vida útil; alertas por kilometraje.
  - Incorporado por C2 (aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`, opción B): núcleo del motor de alertas (entidad de alerta, evaluación programada, tipos y prioridades que la especificación define, alertas visibles en la aplicación), con las alertas por kilometraje como primer uso. El envío por correo, destinatarios, escalamiento y demás tipos de alerta quedan en la Fase 7.
- Dependencias: MILESTONE-03 verificado (vehículos y kilometraje).
- Criterio de salida: planes, historial, garantías, llantas y vida útil VERIFIED; intervalos y vida útil configurables, sin valores de ejemplo como definitivos (sección 17.3 y 17.4); núcleo del motor de alertas VERIFIED con las alertas por kilometraje visibles en la aplicación (C2, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); todo integrado.
- Decisiones del usuario necesarias antes de empezar: planes por kilometraje, tiempo u horas y precedencia vehículo/modelo (P8); definición de próximo, pendiente y vencido y si bloquea asignación (P9); flujo de estados del mantenimiento, talleres, repuestos (P11); garantía por fecha o kilometraje, IVA, adjuntos (P12); esquema de posiciones de llantas, repuestos y bodega (P13); vida útil de llantas, reencauche y bloqueos (P14); valores reales de intervalos de mantenimiento; estados de la alerta, responsable y frecuencia de evaluación (P23, requerida antes de la Fase 4 por C2, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`).
- Tareas orientativas: API (mantenimientos, garantías, llantas, alertas); BD (planes, mantenimientos, garantías, llantas, posiciones, adjuntos, alertas); BE (cálculo de kilometraje restante, vida útil, garantías vigentes, núcleo del motor de alertas y evaluación programada, alertas por kilometraje; C2); FE (módulo de mantenimiento, llantas); UX; QA (reglas de negocio de intervalos y vida útil). Riesgo probable: R2; R3 si el almacenamiento de adjuntos o algún bloqueo de seguridad lo exige.
- Fecha objetivo: por definir.

## MILESTONE-05 — Conductores e inspecciones (Fase 5)
- Objetivo: gestión de conductores y licencias e inspección semanal con registro fotográfico y reporte de novedades.
- Alcance (sección 16, Fase 5): gestión de conductores; control de licencias; protocolo semanal; registro fotográfico; reporte de novedades. La sección 6 menciona modificación de inspecciones con trazabilidad: se registra con la infraestructura de auditoría de la Fase 3 (C1, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`).
- Dependencias: MILESTONE-03 (usuarios, vehículos, infraestructura de auditoría); MILESTONE-04 para vincular defectos con mantenimiento si el usuario así lo define.
- Criterio de salida: conductores, licencias, plantilla y registro de inspección semanal, fotos y novedades VERIFIED; modificación de inspecciones registrada en la auditoría (C1, aprobado el 2026-11-16, `CHANGE:roadmap-c1-c3`); datos personales tratados conforme a `security-policy.md`; revisión de security-engineer; todo integrado.
- Decisiones del usuario necesarias antes de empezar: conductor como usuario del sistema, varias licencias, estado laboral (P19); correspondencia de categoría de licencia y vehículo (P7); quién inspecciona (conductor o camión) (P15); semana calendario o móvil (P16); qué es "crítico" y si bloquea automáticamente (P10); inspección crítica pendiente (P17); fotos obligatorias, conectividad, versionado de plantillas (P18); definición de "novedades" e "incidencias" (P21); formatos y retención de fotos (P12, P28).
- Tareas orientativas: API; BD (conductores, licencias, plantillas, inspecciones, fotos, novedades); BE; FE (formulario de inspección apto para uso en campo, conductores); UX; QA; revisión de seguridad por almacenamiento de archivos. Riesgo probable: R3 en datos personales de conductores (identificación, teléfono, correo, licencia); R2 en inspecciones y novedades.
- Fecha objetivo: por definir.

## MILESTONE-06 — Asignaciones (Fase 6)
- Objetivo: entrega y devolución de vehículos con historial de uso y validaciones de seguridad.
- Alcance (sección 16, Fase 6): entrega de vehículos; devolución; registro de kilometraje; historial de utilización; validaciones de seguridad.
- Dependencias: MILESTONE-03, MILESTONE-04 y MILESTONE-05 verificados (estado del vehículo, mantenimiento, licencias e inspecciones alimentan las validaciones).
- Criterio de salida: entrega y devolución VERIFIED; validaciones de seguridad cubiertas por pruebas de reglas de negocio (por ejemplo licencia vencida, vehículo fuera de servicio, inspección crítica pendiente, tal como las define la sección 8); consulta de quién usó un camión en una fecha VERIFIED; todo integrado.
- Decisiones del usuario necesarias antes de empezar: qué estados del vehículo permiten asignación (P3); asignación incompatible (P20); flujo de solicitud, autorización, entrega y devolución y asignaciones futuras (P20); bloqueo automático o decisión del Supervisor (P10); si mantenimiento vencido bloquea (P9); unidad del combustible y cargas (P21).
- Tareas orientativas: API; BD (asignaciones, historial); BE (reglas de validación, kilometraje de entrega y devolución); FE; UX; QA (reglas de negocio, concurrencia de asignaciones). Riesgo probable: R2; R3 si las validaciones de seguridad se consideran autorización o datos personales.
- Fecha objetivo: por definir.

## MILESTONE-07 — Reportes y alertas (Fase 7)
- Objetivo: visión gerencial, reportes de costos, notificaciones automáticas y auditoría completa, sobre lo adelantado en las Fases 3 y 4.
- Alcance (sección 16, Fase 7): dashboard gerencial; indicadores; reportes de costos; notificaciones automáticas; auditoría. Aprobado el 2026-11-16 (`CHANGE:roadmap-c1-c3`), este hito amplía lo anterior en lugar de crearlo:
  - C1 (opción B): consulta de auditoría, filtros, retención y cobertura del resto de operaciones críticas, sobre la infraestructura de la Fase 3.
  - C2 (opción B): envío de notificaciones por correo, destinatarios, escalamiento y demás tipos de alerta, sobre el núcleo del motor de la Fase 4.
  - C3 (opción A): el dashboard gerencial amplía el dashboard inicial de la Fase 3 con todos los módulos, costos y disponibilidad de flota.
- Dependencias: MILESTONE-03 a MILESTONE-06 verificados (datos a reportar y eventos a notificar); infraestructura de auditoría (Fase 3), núcleo del motor de alertas (Fase 4) y dashboard inicial (Fase 3).
- Criterio de salida: dashboard gerencial (ampliación del inicial), indicadores, reportes de costos, notificaciones automáticas y auditoría completa VERIFIED; registro de auditoría con los campos de la especificación, con consulta, filtros, retención y cobertura de las operaciones críticas; envío de notificaciones según lo que apruebe el usuario, reutilizando el motor de alertas de la Fase 4 sin duplicar lógica; todo integrado.
- Decisiones del usuario necesarias antes de empezar: cálculo de disponibilidad de flota y reportes concretos con formato de exportación (P27); destinatarios y escalamiento de alertas, y los demás tipos de alerta (P23; estados, responsable y frecuencia ya decididos para la Fase 4); envío real por correo y servidor SMTP (P22); retención y quién consulta la auditoría (P26; las operaciones críticas ya decididas para la Fase 3).
- Tareas orientativas: API; BD (ampliaciones de alertas y auditoría); BE (agregaciones, envío de notificaciones sobre el motor existente, tareas programadas, consulta y retención de auditoría); FE (ampliación del dashboard, reportes, consulta de auditoría); UX; INFRA (servicio de tareas programadas, SMTP); QA. Riesgo probable: R3 en auditoría (IP y datos de usuarios) y en secretos de correo; R2 en dashboard y reportes.
- Fecha objetivo: por definir.

## MILESTONE-08 — Pruebas y despliegue (Fase 8)
- Objetivo: sistema probado de extremo a extremo y desplegable en el servidor de destino, con respaldo y documentación.
- Alcance (sección 16, Fase 8): pruebas unitarias; pruebas de integración; pruebas de reglas de negocio; pruebas de seguridad; verificación de persistencia Docker; procedimiento de respaldo y restauración; documentación de instalación y operación.
- Dependencias: MILESTONE-07 verificado.
- Criterio de salida: suites unitaria, de integración, de reglas de negocio y de seguridad ejecutadas con evidencia registrada; persistencia Docker verificada; restauración de un respaldo probada; documentación de instalación y operación completa; release aprobado por el usuario.
- Decisiones del usuario necesarias antes de empezar: servidor de destino, respaldos, RPO/RTO (P28); navegadores e idioma; carga inicial de datos; autorización explícita de despliegue y release (solo el usuario).
- Tareas orientativas: QA (completar y consolidar pruebas); INFRA (respaldo, restauración, persistencia, despliegue); revisión de seguridad; documentación; release. Riesgo probable: R3 (infraestructura, secretos, release).
- Fecha objetivo: por definir.

## Riesgos de planificación y dependencias externas
- **Decisiones del usuario pendientes (P1 a P28)**: es el mayor riesgo. Cada hito lista las que necesita; las respuestas deben llegar antes de iniciar el hito. Sin ellas se corre el riesgo de implementar reglas inventadas (sección 17.1).
- **Reglas de seguridad operativa sin definir**: P3, P9, P10, P17 y P20 deciden qué bloquea una asignación; afectan MILESTONE-03, 05 y 06.
- **Valores de mantenimiento**: la sección 17.3 prohíbe valores ficticios definitivos; hace falta que el usuario aporte los planes e intervalos reales para MILESTONE-04.
- **Comandos de la fábrica sin configurar**: un comando vacío en `factory.config.json` bloquea VERIFIED; deben definirse al terminar `ADR-001` y antes de cerrar MILESTONE-02.
- **Servidor y accesos de destino**: SO, hardware, red interna o acceso externo, certificados HTTPS, SMTP corporativo y directorio corporativo no están definidos; condicionan MILESTONE-02, 07 y 08.
- **Cumplimiento de datos personales**: aplica la Ley Orgánica de Protección de Datos Personales de Ecuador, que la especificación no menciona; afecta a MILESTONE-05 y 07 y debe confirmarse con el usuario.
- **Cuello de botella de aprobaciones**: ADR, tareas R3, merges y releases requieren al usuario; el flujo se detiene si no está disponible.
- **Cadena estricta de fases**: por la regla 9, un defecto sin resolver en una fase bloquea las siguientes; el retraso se propaga.
- **Carga inicial de datos**: si existen datos en hojas de cálculo (P28), su migración no está en ninguna fase.
- **C4**: la especificación pide un único asistente arquitecto y desarrollador; el proyecto se construye con la fábrica de agentes. Este roadmap mapea las 8 fases a hitos, pero el usuario debe confirmar que ese método sustituye al descrito en la sección 1.

---

# Registro de decisiones aprobadas

## APROBADO el 2026-11-16 (`CHANGE:roadmap-c1-c3`)
Incorporado al plan vigente en MILESTONE-03, 04, 05 y 07. Este registro solo conserva qué se decidió.
- **C1 — Auditoría**: APROBADO, opción B. Infraestructura mínima de auditoría en la Fase 3 (registro con los campos de la especificación, servicio de escritura reutilizable, registro de las operaciones de las Fases 3 y 5). Consulta, filtros, retención y cobertura del resto de operaciones en la Fase 7. Exige decidir P26 antes de la Fase 3.
- **C2 — Alertas por kilometraje**: APROBADO, opción B. Núcleo del motor de alertas en la Fase 4, con las alertas por kilometraje como primer uso. Envío por correo, destinatarios, escalamiento y demás tipos en la Fase 7. Exige decidir P23 (estados, responsable, frecuencia) antes de la Fase 4.
- **C3 — Dashboards**: APROBADO, opción A. Dashboard inicial (Fase 3) con indicadores solo de usuarios, vehículos y kilometraje; dashboard gerencial (Fase 7) lo amplía con todos los módulos, costos y disponibilidad. DECISIÓN PENDIENTE del usuario: qué indicadores concretos lleva el dashboard inicial (no se asume ninguno).

---

# PROPUESTA — pendiente de aprobación del usuario

> Nada de este apartado forma parte del plan vigente. Cambiar el orden o el alcance de las fases requiere `approve.sh CHANGE:roadmap-<slug>`. El plan vigente sigue como arriba hasta entonces.

## C4 — Método de trabajo (PENDIENTE)
- La especificación (sección 1) pide un único asistente arquitecto y desarrollador; el proyecto se construye con la fábrica de agentes. Pendiente de que el usuario confirme que la fábrica sustituye a ese método. Hasta entonces el plan mapea las 8 fases a hitos sin cambio de alcance.

## Renombrado del MILESTONE-01 (PENDIENTE)
- Propuesta de renombrado del MILESTONE-01 pendiente de confirmación del usuario; el nombre vigente sigue siendo "Análisis y arquitectura (Fase 1)".

## Otras propuestas (PENDIENTES)
- **Decisiones previas por hito**: se propone que technical-lead solicite al usuario las decisiones listadas en "Decisiones del usuario necesarias antes de empezar" al menos antes de crear las tareas de cada hito, y no antes.
- **Orden de la cadena de hitos**: sin otros cambios de orden propuestos. La Fase 6 depende de las Fases 4 y 5, y ya viene después de ambas.
