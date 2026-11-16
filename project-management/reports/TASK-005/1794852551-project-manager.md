<!-- capturado por capture-report.sh · 2026-11-16 13:09:11 · evento=PostToolUse · agent_id=aa4a3a183774b8a95 -->
He escrito el plan de implementación por fases en `docs/ROADMAP.md`. No ejecuté ningún comando de `state.sh` ni hice commits, y ningún hook ni diálogo denegó nada. Releí las secciones 16 y 17 de la especificación y el informe del analista de requisitos. No leí `docs/PROJECT.md` ni ejecuté `state.sh list`: las preguntas P1 a P28 y los conflictos C1 a C4 los tomé del informe del analista.

**Contenido del archivo**
- **Plan vigente:** MILESTONE-01 a MILESTONE-08, uno por fase, en el orden original del usuario. Cada hito tiene objetivo, alcance literal de la sección 16, dependencias, criterio de salida, decisiones del usuario previas (referenciadas a P1 a P28), tareas orientativas por tipo y riesgo probable. Todas las fechas dicen "por definir" y no hay estimaciones.
- **Riesgos de planificación:** sección propia con las decisiones pendientes del usuario, los comandos vacíos en `factory.config.json` que bloquean VERIFIED, el servidor, SMTP y directorio de destino, la protección de datos personales y los cuellos de botella de aprobación. También recoge C4.
- **Propuesta:** apartado final marcado **PROPUESTA — pendiente de aprobación del usuario**, separado del plan vigente.

**Resumen de la propuesta para presentar al usuario**
- **C1 (auditoría en la Fase 7):**
  - Problema: la corrección de kilometraje auditada (Fase 3) y la trazabilidad de inspecciones (Fase 5) necesitan un registro de auditoría que hoy no existe hasta la Fase 7.
  - Opciones: A) sin cambios, lo que incumple "auditada" y "trazabilidad" al entregar esas fases; B) infraestructura mínima de auditoría en la Fase 3 y la consulta, retención y cobertura completa en la Fase 7; C) sacar de las Fases 3 y 5 lo que exige auditoría.
  - Recomendación: B. Antes de la Fase 3 hay que decidir P26, qué operaciones son críticas.
- **C2 (alertas por kilometraje):**
  - Problema: la Fase 4 pide alertas por kilometraje, pero el motor de alertas está en la Fase 7.
  - Opciones: A) alertas propias en la Fase 4 y rehacerlas en la 7, lo que duplica lógica; B) núcleo del motor en la Fase 4 (entidad, evaluación programada, alertas en la aplicación), con envío por correo, destinatarios, escalamiento y demás tipos en la Fase 7; C) mover las alertas por kilometraje a la Fase 7.
  - Recomendación: B. Antes de la Fase 4 hay que decidir P23: estados de la alerta, responsable y frecuencia de evaluación.
- **C3 (dashboards):**
  - Problema: la especificación no delimita el dashboard inicial de la Fase 3 frente al gerencial de la Fase 7.
  - Opciones: A) el inicial solo con datos de usuarios, vehículos y kilometraje, y el gerencial lo amplía con todos los módulos, costos y disponibilidad; B) fusionar ambos en la Fase 7.
  - Recomendación: A. El usuario debe confirmar qué indicadores lleva el inicial, y no asumí ninguno. La disponibilidad de flota (P27) solo se necesita en la Fase 7.
- **C4:** no propuse cambio. Solo pido al usuario que confirme que la fábrica de agentes sustituye al método de asistente único de la sección 1.

## INFORME
TASK-ID: TASK-005
Agente: project-manager
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\ROADMAP.md
Comandos ejecutados:
- ninguno (solo lecturas de archivos con Read y Grep)
Hallazgos:
- [MINOR] docs/ROADMAP.md (apartado PROPUESTA) — C1, C2 y C3 cambian el orden o el alcance de fases y requieren `approve.sh CHANGE:roadmap-<slug>` del usuario → technical-lead
- [MINOR] docs/ROADMAP.md (MILESTONE-01) — la plantilla se llamaba "Fundaciones" y la renombré "Análisis y arquitectura (Fase 1)" para igualar la sección 16; confirmar con el usuario → technical-lead
- [MINOR] docs/ROADMAP.md (riesgos) — comandos de build, test y lint vacíos en `factory.config.json` bloquearán VERIFIED desde la Fase 2 → technical-lead
Pendientes:
- Presentar al usuario la propuesta C1 a C3 y obtener su decisión
- Asociar las tareas con `--milestone MILESTONE-NN` al crearlas (technical-lead)
- Confirmar con el usuario que la fábrica de agentes sustituye al método de asistente único de la sección 1 (C4)
- Resolver las preguntas P1 a P28 antes de iniciar cada hito

