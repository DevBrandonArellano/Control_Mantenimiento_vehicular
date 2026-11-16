<!-- capturado por capture-report.sh · 2026-11-16 13:30:55 · evento=PostToolUse · agent_id=a5215c8678727a214 -->
Los 3 MAJOR y los 15 MINOR de la primera ronda están resueltos, así que el veredicto es APROBADO. La corrección deja 6 MINOR nuevos, ninguno BLOCKER ni MAJOR. No he podido ejecutar `git diff 8cbb634 91937a6` porque no tengo shell. Según el git status inicial, `docs/ROADMAP.md` no tiene cambios locales, así que el archivo leído coincide con 91937a6. He contrastado cada hallazgo con el texto actual. No he modificado ningún archivo.

**MAJOR (ISSUE-001 a ISSUE-003)**
- **ISSUE-001, resuelto.** El servicio de tareas programadas pasa al MILESTONE-04 en todas sus partes: alcance (línea 46), dependencia de `ADR-001` ACCEPTED (48), criterio de salida (49), tareas y riesgo R3 (51) y tabla de riesgos (117). En el 07 solo quedan SMTP, condicionado a P22, y las tareas programadas nuevas sobre el servicio del 04 (83).
- **ISSUE-002, resuelto según el criterio de technical-lead.** El reparto está en la tabla de las líneas 95 a 110, marcado como lectura pendiente de confirmación del usuario. El 05 figura como afectado por C2 (58) y la frontera del núcleo está clara (45 y 96).
  - Coincide con la especificación: las secciones 4, 5, 6 y 7 piden las alertas dentro de su propio módulo, y "Control de licencias" (Fase 5) incluye las de la sección 7.
  - Pero choca con el texto literal aprobado de C2, "demás tipos en la Fase 7" (APPROVALS y línea 143): con esta lectura la Fase 7 no genera ningún tipo. El documento no lo dice de forma explícita (MINOR 1).
- **ISSUE-003, resuelto.** Dependencia "MILESTONE-04 verificado (cadena estricta, regla 17.9)" en la línea 59. La vinculación de defectos con mantenimiento se retira del alcance y pasa a pregunta (157).

**MINOR de la primera ronda: los 15 resueltos**
1. Cita de la sección 3 (línea 33).
2. Auditoría del 03 limitada a "las operaciones críticas de la Fase 3 según P26" (34, 37, 142).
3. Criterio del 06 exhaustivo, con las reglas fieles a la especificación (69).
4. Fotos con P18 y P28, más una pregunta nueva (61, 158).
5. P18 en el 01 (18), P28 en el 02 (27), P7 en el 03 (38) y P9 en los riesgos (114).
6. R3 en las líneas 28, 39, 62 y 71.
7. Correo condicionado a P22 y escalamiento a P23 (78).
8. Tabla de requisitos sin fase (125 a 134). La documentación legal se apoya en `PROJECT.md`, así que no es alcance inventado.
9. Apartado de renombrado retirado. Los 8 nombres coinciden con la sección 16.
10. "Otras propuestas" sin contradicción (161).
11. Porcentajes de llantas y deduplicación en el 04, y contrato de API en los hitos 04 a 07.
12. `ADR-001` ACCEPTED como criterio verificable (17).
13. Valores reales pasados a puesta en marcha (50, 91, 115).

No hay fechas ni estimaciones nuevas, no cambia el orden de las fases y no hay reglas de negocio inventadas. Lo pendiente aparece marcado como tal.

**Hallazgos nuevos (todos MINOR)**
1. `docs/ROADMAP.md:96,143`: la lectura de C2 vacía el "demás tipos en la Fase 7" aprobado, y el documento no lo advierte. Al elevarla, hay que darle al usuario la elección explícita:
   - (a) la lectura: cada fase genera las alertas de sus módulos.
   - (b) la literal: el 04 genera solo las de kilometraje y el resto se generan en el 07.
   - Recomiendo (a), porque se ajusta mejor a las secciones 4 a 7 y a la Fase 5.
   - En la misma pregunta conviene confirmar que entran en el 04 las alertas que no son por kilometraje: garantías y mantenimientos por tiempo u horas (P8).
2. `docs/ROADMAP.md:107`: la alerta "Vehículos fuera de servicio" no tiene hito. Recomiendo atarla a la respuesta del punto 1: MILESTONE-04 con (a) y MILESTONE-07 con (b).
3. `docs/ROADMAP.md:49,60,62`: los criterios de salida y las tareas del 04 y del 05 ("las alertas de este hito") dependen de la lectura sin confirmar, pero el propio criterio no lo marca. Hay que añadir la remisión a la lectura pendiente y advertir que el criterio cambia si el usuario la corrige.
4. `docs/ROADMAP.md:17,113`: el criterio de salida del 01 ("P1 a P28 y C1 a C4") y la línea de riesgos no cubren lo pendiente añadido después. Eso incluye:
   - las preguntas nuevas;
   - P29 a P48 y C5 a C24, que ya figuran en la copia de trabajo sin commit de `TASK-002.md`;
   - la lectura de C2, el mapeo de requisitos sin fase y los indicadores de C3.
   - Propuesta: "todas las preguntas y conflictos registrados en TASK-002, más las decisiones pendientes de este roadmap".
5. `docs/ROADMAP.md:45,106,130,132,134,157`: faltan referencias cruzadas a la numeración de `TASK-002.md`. Conviene aplicarlas cuando esa tarea esté estable:
   - El defecto vinculado a mantenimiento correctivo ya existe como P36. Es una pregunta duplicada.
   - La documentación legal corresponde a P29, P30, P31 y P34. P34 recomienda la Fase 4, así que "Sin propuesta" (134) y "P1 y detalle pendiente" (106) están desactualizados. P1 ya está respondida en parte.
   - Calendario de mantenimientos: P37 y C18.
   - Anulación lógica: P47.
   - Deduplicación: P40 ("mismo evento").
   - Prioridad por tipo: P39. Falta en las decisiones del 04.
6. `docs/ROADMAP.md:119`: el riesgo por la Ley Orgánica de Protección de Datos Personales cita los hitos 05 y 07, pero no el 03. Por C1, la auditoría con IP nace en el 03 (la línea 39 ya lo marca como R3), y P32 de `TASK-002.md` la exige antes de la Fase 3.

**Numeración de las dos preguntas nuevas**
No se puede empezar en P29: P29 a P48 ya están ocupadas en `project-management/tasks/TASK-002.md`, en su copia de trabajo sin commit.
- **Defectos de inspección y mantenimiento:** no lleva número nuevo. Es la P36 que ya existe (líneas 124 y 162 de `TASK-002.md`); la línea 157 debería remitir a ella.
- **Fotos de inspección (formatos, tamaño máximo, almacenamiento y retención):** P49, la siguiente libre. P12 cubre los adjuntos de mantenimiento, y la línea 256 de `TASK-002.md` solo cita P12 y P18 para el almacenamiento y el respaldo. La alternativa es ampliar P12.
- **Opcional,** para que cuenten en el criterio de salida del 01:
  - P50: reparto de tipos de alerta, incluida "fuera de servicio" (hallazgos 1 y 2).
  - P51: si la vista de alertas del 04 ya es el centro de notificaciones de la sección 14 o se completa en el 07.
  - P52: si los filtros por fechas y vehículo de la sección 10 se aplican también al dashboard inicial.
- Si `TASK-002.md` se renumera antes de su commit, estos números habrá que ajustarlos.

## INFORME
TASK-ID: TASK-005
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: PENDIENTE (MINOR opcionales en docs/ROADMAP.md por project-manager; numeración P49 y siguientes a confirmar por technical-lead)
Archivos tocados: ninguno
Comandos ejecutados:
- ninguno (solo lectura con Read, Grep y Glob de docs/ROADMAP.md, docs/SPEC_ORIGINAL.md, docs/PROJECT.md, project-management/APPROVALS.md, project-management/tasks/TASK-002.md y los informes de TASK-005 y _untagged; el git diff no se pudo ejecutar porque no hay shell, y según el git status inicial ROADMAP.md coincide con 91937a6)
Hallazgos:
- [MINOR] docs/ROADMAP.md:96,143 — la lectura de C2 deja la Fase 7 sin tipos de alerta, frente al "demás tipos en la Fase 7" aprobado, y no lo advierte; hay que elevarla como elección explícita entre (a) la lectura y (b) la literal (recomendada: a), incluyendo garantías y mantenimientos por tiempo en el 04 → technical-lead (elevar al usuario) / project-manager
- [MINOR] docs/ROADMAP.md:107 — "Vehículos fuera de servicio" sin hito; atarla a la respuesta anterior (04 con a, 07 con b) → technical-lead (elevar al usuario)
- [MINOR] docs/ROADMAP.md:49,60,62 — los criterios de salida y las tareas del 04 y del 05 dependen de la lectura sin confirmar y no lo marcan → project-manager
- [MINOR] docs/ROADMAP.md:17,113 — "P1 a P28 y C1 a C4" no cubre las preguntas nuevas, P29 a P48 y C5 a C24 de TASK-002, la lectura de C2, el mapeo de requisitos sin fase ni los indicadores de C3 → project-manager
- [MINOR] docs/ROADMAP.md:45,106,130,132,134,157 — faltan referencias a TASK-002: la pregunta de defectos y mantenimiento duplica P36; documentación legal P29, P30, P31 y P34 (P34 recomienda la Fase 4); P37 y C18, P47, P40 y P39 → project-manager
- [MINOR] docs/ROADMAP.md:119 — el riesgo por la Ley Orgánica de Protección de Datos Personales omite MILESTONE-03 (auditoría con IP desde la Fase 3, P32) → project-manager
Pendientes:
- technical-lead: cerrar ISSUE-001, ISSUE-002 e ISSUE-003; elevar al usuario la lectura de C2 con las opciones (a) y (b), y el hito de "Vehículos fuera de servicio"
- technical-lead: confirmar la numeración (defectos y mantenimiento = P36 ya existente; fotos = P49; opcionales P50 a P52), que depende de que TASK-002.md se commitee sin renumerar
- Usuario: C4, indicadores del dashboard inicial (C3 y P33), mapeo de requisitos sin fase y lectura de C2

