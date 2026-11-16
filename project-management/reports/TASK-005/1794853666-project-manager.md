<!-- capturado por capture-report.sh · 2026-11-16 13:27:46 · evento=PostToolUse · agent_id=afd7136233a66754f -->
He corregido `docs/ROADMAP.md`: los 3 MAJOR (ISSUE-001 a ISSUE-003) y los 15 MINOR están aplicados, y ninguno queda descartado. Solo he tocado ese archivo y no he hecho commits. Ningún hook ni diálogo me denegó nada. Los 8 hitos siguen en el orden de la sección 16, sin fechas ni estimaciones.

**MAJOR**
- **ISSUE-001 (aplicado).** La tarea INFRA del servicio de tareas programadas (worker y planificador según `ADR-001`) pasa al MILESTONE-04, con riesgo R3 y dependencia de `ADR-001` ACCEPTED. Está en el alcance, el criterio de salida, las tareas, el riesgo y la tabla de riesgos.
  - En el 07 solo quedan SMTP (si P22 lo confirma) y las tareas programadas nuevas sobre el servicio del 04.
- **ISSUE-002 (aplicado).** Hay un apartado nuevo, "Tipos de alerta por hito", con una tabla de qué alertas genera cada hito, de dónde salen en la especificación y qué preguntas las condicionan. Está marcado como lectura de technical-lead pendiente de confirmación del usuario, y el MILESTONE-05 aparece como afectado por C2.
  - Dos puntos los resolví yo y conviene revisarlos:
    - **Vehículos fuera de servicio:** tu lectura no le asigna hito. Propongo el MILESTONE-04, marcado como propuesta mía.
    - **Garantías:** dejo escrito que no son una alerta "por kilometraje" (salvo que P12 lo defina así). Las metí en el 04 siguiendo tu lectura, no la del revisor, que pedía limitar el núcleo a las de kilometraje.
- **ISSUE-003 (aplicado).** El MILESTONE-05 depende ahora de "MILESTONE-04 verificado (cadena estricta, regla 17.9)". Retiré "vincular defectos con mantenimiento" del alcance y lo dejé como pregunta nueva sin número en la propuesta final, no como alcance.

**MINOR (todos aplicados)**
1. La cita del kilometraje en el 03 ahora apunta a la sección 3.
2. La auditoría del 03 cubre "las operaciones críticas de la Fase 3 según P26", en el alcance, el criterio de salida y el registro de C1. Las de la Fase 5 se registran en el 05.
3. El criterio del 06 es exhaustivo: las 6 reglas de la sección 8 (con P20 y P17), la categoría de licencia (sección 7, P7), el bloqueo de la sección 6 regla 6 con liberación autorizada (P10), y lo que decidan P3 y P9.
4. Las fotos de inspección citan P18 y P28. Como ninguna pregunta cubre formatos, tamaño y retención, añadí una pregunta nueva sin número.
5. Las preguntas están en el hito correcto: P18 (conectividad y modo sin conexión) en el 01, P28 (idioma y navegadores) en el 02, P7 en el 03 y P9 en la línea de riesgos ("03, 04, 05 y 06"). El 05 y el 08 remiten a lo ya decidido.
6. Riesgos según la política:
   - R3 en el esqueleto Django con conexión a PostgreSQL (02).
   - R3 en la corrección de kilometraje a la baja (03).
   - R3 en la modificación autorizada de inspecciones finalizadas (05).
   - El 06 pasa a R3 por la autorización de asignaciones y liberaciones y por los datos del conductor.
7. En el 07, el envío real por correo queda condicionado a P22 y el escalamiento a P23. WhatsApp figura como posterior (sección 9).
8. Hay una tabla nueva, "Requisitos de la especificación sin fase en la sección 16 (mapeo pendiente)": calendario de mantenimientos, centro de notificaciones, anulación lógica transversal y filtros del dashboard.
   - Añadí también el control de la documentación legal del vehículo (matrícula, revisión técnica, SOAT), que es una decisión del usuario recogida en `docs/PROJECT.md` y tampoco tiene fase.
   - Las lecturas de esa tabla son solo propuestas y no se incorporan a ningún hito.
9. Retiré el apartado de renombrado del MILESTONE-01. El nombre ya coincide literalmente con la sección 16: solo se cambió el nombre de la plantilla ("Fundaciones"). No hay nada que aprobar.
10. Reescribí "Otras propuestas" sin la contradicción. Las decisiones que queden pendientes en la Fase 1 se piden, como tarde, antes de crear las tareas del hito que las necesita, sin relajar el criterio de salida del 01.
11. El 04 incluye los porcentajes configurables de llantas y la deduplicación probada. El criterio "contrato de API VERIFIED antes de implementar" está ahora en los hitos 04 a 07.
12. El 01 exige `ADR-001` ACCEPTED y ningún ADR en PROPOSED en `docs/DECISIONS.md` al cerrar, que se puede verificar.
13. Los valores reales de planes, intervalos y vida útil dejan de bloquear el 04. Pasan a ser datos de puesta en marcha (17.3) que se piden en el 08.

En el registro, el texto aprobado de C2 sigue diciendo "demás tipos en la Fase 7", como en `APPROVALS.md`. No lo reescribí porque ese registro solo conserva lo decidido; le añadí una nota que remite a las consecuencias aplicadas y a la lectura pendiente.

**Alertas de gestión**
- `state.sh check` avisa de que TASK-004 tiene cambios sin commit en su worktree.
- `project-management/tasks/TASK-002.md` aparece modificado sin commit en el checkout principal. No es mío.
- Siguen sin etiquetar los informes de `project-management/reports/_untagged/`.

## INFORME
TASK-ID: TASK-005
Agente: project-manager
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\ROADMAP.md
Comandos ejecutados:
- `bash scripts/state.sh render` (antes y después) → PASS
- `bash scripts/state.sh check` (antes y después) → PASS (avisos: informes en _untagged; TASK-004 con cambios sin commit en su worktree; cambios sin commit en el checkout principal)
- `git log` / `grep` de comprobación de encabezados y restos del texto anterior → PASS
Hallazgos:
- [MINOR] docs/ROADMAP.md (apartado "Tipos de alerta por hito") — el reparto de tipos de alerta es una lectura derivada de C2, aún no confirmada por el usuario; "Vehículos fuera de servicio" no tiene hito en la lectura de technical-lead (propuesta: MILESTONE-04) → technical-lead (elevar al usuario)
- [MINOR] docs/ROADMAP.md (tabla "Requisitos sin fase en la sección 16") — calendario, centro de notificaciones, anulación lógica, filtros del dashboard y documentación legal del vehículo necesitan que el usuario confirme el mapeo → technical-lead (elevar al usuario)
- [MINOR] project-management/tasks/TASK-002.md y .worktrees/TASK-004 — cambios sin commit ajenos a esta tarea → technical-lead
Pendientes:
- technical-lead: revisar el cambio, cerrar ISSUE-001 a ISSUE-003 si la nueva revisión lo confirma y commitear en main con `chore(pm): corregir hallazgos de revisión del roadmap (TASK-005)`
- Usuario: confirmar la lectura de tipos de alerta por hito, el mapeo de requisitos sin fase, C4, las dos preguntas nuevas propuestas y los indicadores del dashboard inicial (C3)
- requirements-analyst: nueva revisión de docs/ROADMAP.md y numerar, si procede, las dos preguntas nuevas
