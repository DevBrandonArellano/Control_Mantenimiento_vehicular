<!-- capturado por capture-report.sh · 2026-11-16 13:22:32 · evento=PostToolUse · agent_id=a9918c15dcb1cd691 -->
He revisado `docs/ROADMAP.md` (commit 8cbb634) y pido cambios: hay 3 hallazgos MAJOR y 15 MINOR. No he modificado ningún archivo.

Lo que está bien:
- **Alcance:** las 8 fases de la sección 16 están completas y en su orden.
- **Decisiones C1 a C3:** su texto coincide con el de `APPROVALS.md` (`CHANGE:roadmap-c1-c3`).
- **Pendientes separados:** C4, el renombrado y las otras propuestas siguen marcados como pendientes, fuera del plan vigente.
- **Preguntas:** P1 a P28 están asignadas a algún hito.
- **Fechas:** no hay fechas ni estimaciones de duración.
- **Reglas de negocio:** no hay reglas nuevas, salvo lo indicado en los hallazgos 3 y 12.

Los MAJOR:

1. **C2 queda incoherente entre los hitos 04 y 07.** La "evaluación programada" del núcleo de alertas se adelanta a la Fase 4, pero el servicio de tareas programadas sigue en el 07 y el riesgo del 04 sigue en R2. Ese servicio es infraestructura (R3) y lo tiene que decidir `ADR-001`.
2. **No queda claro en qué hito va cada tipo de alerta tras C2.** El hito 05 no menciona C2, aunque la Fase 5 ("Control de licencias", inspecciones) incluye alertas que la especificación pide (sección 7 y sección 6, reglas 2 y 5). Tampoco se dice si las alertas de llantas al 75 % y 90 % entran en el 04. Si la lectura de C2 es dudosa, hay que elevarla al usuario.
3. **Las dependencias del hito 05 contradicen la regla 17.9.** Solo exige el 03 verificado y deja el 04 como condicional, frente a la cadena estricta que el propio documento declara. Además añade una funcionalidad que no está en la especificación (vincular defectos con mantenimiento).

En los MINOR destacan:
- una cita de sección equivocada (la corrección de kilometraje está en la sección 3, no en la 7);
- tres preguntas o partes de pregunta asignadas a un hito más tardío del que afectan (P7, P18 y la parte de idioma y navegadores de P28);
- riesgos orientativos en R2 o condicionales donde la política marca R3;
- requisitos de la especificación fuera de la sección 16 que no tienen hito, como el calendario de mantenimientos y la anulación lógica.

## INFORME
TASK-ID: TASK-005
Agente: requirements-analyst
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (correcciones en docs/ROADMAP.md por project-manager)
Archivos tocados: ninguno
Comandos ejecutados:
- ninguno (solo lectura con Read y Grep de ROADMAP.md, SPEC_ORIGINAL.md, TASK-005.md, APPROVALS.md y el informe 1794849104-requirements-analyst.md)
Hallazgos:
- [MAJOR] docs/ROADMAP.md:45,49,79 — C2 queda incoherente. El hito 04 incluye la "evaluación programada" del núcleo de alertas, pero el servicio de tareas programadas (INFRA, Celery/Redis u otra opción según ADR-001) sigue en el hito 07 ("INFRA (servicio de tareas programadas, SMTP)"; "BE ... tareas programadas"). El riesgo del 04 sigue en R2 sin la parte INFRA, que es R3. Corrección: mover al 04 la tarea INFRA del servicio de tareas programadas, con riesgo R3 y dependencia de ADR-001, y dejar en el 07 solo SMTP y las tareas programadas nuevas → project-manager
- [MAJOR] docs/ROADMAP.md:45,54-57,74 — C2 no se aplica al hito 05 y la frontera entre tipos de alerta es ambigua. La línea 45 mete en el núcleo "tipos y prioridades que la especificación define" y la 74 deja "demás tipos de alerta" en la Fase 7. Queda sin delimitar si las alertas de vencimiento de licencias (sección 7, "Control de licencias" de la Fase 5), las de observaciones críticas (sección 6, regla 5) y las de inspecciones pendientes (sección 6, regla 2) se construyen en el 05 o en el 07. Tampoco se dice si las alertas de llantas al 75 %, 90 % y 100 % (sección 5) cuentan como "alertas por kilometraje" del 04. Corrección: listar por hito los tipos de alerta de la sección 9 que se generan en cada uno, aclarar que el núcleo define el catálogo de tipos y prioridades pero solo genera las de kilometraje, y marcar el hito 05 como afectado por C2. Si esta lectura de C2 no es inequívoca, elevarla al usuario como decisión pendiente → project-manager
- [MAJOR] docs/ROADMAP.md:55 — las dependencias del hito 05 ("MILESTONE-03 ...; MILESTONE-04 para vincular defectos con mantenimiento si el usuario así lo define") permiten empezar la Fase 5 sin verificar la 4. Eso contradice la regla 17.9, la línea 7 ("rige entre hitos") y la línea 99 ("cadena estricta"). Además, "vincular defectos con mantenimiento" no aparece en la especificación. Corrección: dependencia "MILESTONE-04 verificado" y retirar esa vinculación o convertirla en pregunta para el usuario → project-manager
- [MINOR] docs/ROADMAP.md:33 — "La sección 7 menciona además corrección de kilometraje auditada": está en la sección 3, no en la 7 → project-manager
- [MINOR] docs/ROADMAP.md:34,37,109 — el alcance del hito 03 incluye "registro de las operaciones de las Fases 3 y 5", pero las operaciones de la Fase 5 aún no existen en la Fase 3 (el 05 ya lo resuelve en la línea 54). El criterio de salida (línea 37) solo comprueba la corrección de kilometraje. Debería decir "operaciones críticas de la Fase 3 según P26" → project-manager
- [MINOR] docs/ROADMAP.md:65 — el criterio "por ejemplo licencia vencida, ..." no es exhaustivo, así que no se puede verificar. Debe cubrir las 6 reglas de la sección 8, la categoría de licencia de la sección 7 (P7) y el bloqueo de la sección 6, regla 6 (P10) → project-manager
- [MINOR] docs/ROADMAP.md:57 — se cita P12 para "formatos y retención de fotos", pero P12 trata de los adjuntos y facturas de mantenimiento. Ninguna pregunta P cubre los formatos y la retención de las fotos de inspección. Citar P18 y P28 o registrar una pregunta nueva → project-manager
- [MINOR] docs/ROADMAP.md:27,87 y 57 — preguntas asignadas a un hito más tardío del que afectan (punto 4). El idioma y los navegadores (P28) aparecen en el 08, pero condicionan el frontend desde el 02 y el 03. La conectividad y el modo sin conexión (P18) aparecen en el 05, pero son una decisión de arquitectura del 01 → project-manager
- [MINOR] docs/ROADMAP.md:57 — P7 (falta el campo de categoría de licencia requerida en el vehículo) afecta a la entidad vehículo del hito 03, pero solo se cita en el 05 → project-manager
- [MINOR] docs/ROADMAP.md:93 — "P3, P9, P10, P17 y P20 ... afectan MILESTONE-03, 05 y 06": P9 pertenece al 04, así que falta ese hito → project-manager
- [MINOR] docs/ROADMAP.md:28,39,58,67 — riesgo orientativo por debajo de la política (punto 6):
  - el esqueleto Django con conexión a PostgreSQL maneja secretos y credenciales, así que es R3;
  - la corrección de kilometraje a la baja es un procedimiento autorizado (autorización), así que es R3;
  - la modificación autorizada de inspecciones finalizadas (sección 6, regla 4) es R3;
  - el hito 06 debería ser R3 probable, no condicional: autorización de asignaciones por el Supervisor (sección 11, P20) y datos del conductor.
  → project-manager
- [MINOR] docs/ROADMAP.md:74,78 — "envío de notificaciones por correo" y "escalamiento" figuran como alcance del 07, pero la sección 9 solo exige "dejar preparada una arquitectura" para el correo, y P22 y P23 siguen preguntando si habrá envío real y escalamiento. Marcarlos como condicionados a P22 y P23 → project-manager
- [MINOR] docs/ROADMAP.md:91-101 — hay requisitos de la especificación fuera de la sección 16 sin hito asignado ni riesgo anotado: calendario de mantenimientos y centro de notificaciones (sección 14), anulación lógica de los datos históricos (sección 12, transversal a los hitos 03 a 06) y filtros por fechas y vehículo del dashboard (sección 10). Registrarlos como riesgo o mapeo pendiente, como ya se hace con la carga inicial → project-manager
- [MINOR] docs/ROADMAP.md:123 — la propuesta de renombrado del MILESTONE-01 no dice el nombre propuesto ni el motivo, así que el usuario no puede aprobarla. Además, el nombre vigente coincide literalmente con la sección 16 → project-manager
- [MINOR] docs/ROADMAP.md:126 — la redacción "al menos antes de crear las tareas de cada hito, y no antes" es contradictoria. Además choca con el criterio de salida del hito 01 (línea 17), que exige P1 a P28 respondidas o registradas como pendientes durante la Fase 1 → project-manager
- [MINOR] docs/ROADMAP.md:47,37 — criterios incompletos:
  - el hito 04 no incluye los porcentajes configurables de alerta de llantas (sección 5) ni evitar alertas duplicadas (sección 9) en el núcleo del motor;
  - el criterio "contrato de API VERIFIED antes de implementar" solo aparece en el hito 03 y falta en los hitos 04 a 07.
  → project-manager
- [MINOR] docs/ROADMAP.md:17 — "ADR de arquitectura aprobados" no dice qué ADR, así que no se puede verificar → project-manager
- [MINOR] docs/ROADMAP.md:48,94 — pedir los "valores reales de intervalos" antes de empezar el hito 04 lo bloquea sin necesidad. Como son configurables (17.4), son datos que hacen falta para la puesta en marcha (17.3), no para implementar → project-manager
Pendientes:
- project-manager corrige los 3 MAJOR y, si quiere, los MINOR en docs/ROADMAP.md (checkout principal, `chore(pm)`). Cualquier cambio de alcance u orden derivado (hallazgos 2 y 3) requiere `approve.sh CHANGE:roadmap-<slug>`.
- Si la delimitación de los tipos de alerta por fase (hallazgo 2) no se deduce de C2, technical-lead la eleva al usuario.
- Siguen abiertos C4, el renombrado del MILESTONE-01, las "Otras propuestas" y los indicadores concretos del dashboard inicial (C3).

