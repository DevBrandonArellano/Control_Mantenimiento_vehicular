<!-- capturado por capture-report.sh · 2026-11-24 22:33:59 · evento=PostToolUse · agent_id=a756e4de8a1ae8961 -->
Segunda revisión de arquitectura de TASK-002 (commit 77b99f6, `project-management/tasks/TASK-002.md`), de solo lectura. No he modificado archivos ni hecho commits.

Mi veredicto es APROBADO: no queda ningún BLOCKER ni MAJOR en el análisis. Lo que sigue son 11 MINOR. La mitad salen de cruzar el análisis con el modelo de TASK-004 y hay que corregirlos en los dos documentos.

## 1. Mis 13 hallazgos de la primera revisión
Los he comprobado en el archivo, no en la tabla del analista. Los 13 están resueltos:
- **MAJOR P18 (conectividad):** resuelto.
  - RNF-12 (líneas 611-616), UC-CON-02 A2 (línea 998) y AC-INS-09 (línea 1619) ya no tienen borrador local.
  - RF-INS-12 (línea 424) y RF-UI-06 (línea 539) son coherentes con DU-9.
  - P18 tiene la conectividad marcada como RESPONDIDA (líneas 1350 y 1110).
- **SUP-03** (línea 1469): sin autorizador; queda como recomendación en P5 (línea 1125).
- **AC-DOC-04** (línea 1557): reescrito según DU-8, sin "permitir por defecto" pendiente.
- **Lista de reglas [SO] sin decidir:** incluye la entrega y la devolución (línea 704).
- **RF-ALR-02** (líneas 478-481): alineado con el ROADMAP. El motor admite condiciones por fecha desde la Fase 4.
- **P45 y kilometraje final:** RN-41 (línea 688) está justificada como integridad física.
- **AC-ASG-04** (línea 1647): remite a P60.
- **RF-INF-01 y AC-INF-01** (líneas 525 y 1735): la topología se remite a ADR-001.
- **RF-VEH-07** (línea 348): usa "donde sea posible" y deja el mecanismo a TASK-004; AC-VEH-12 (línea 1529) queda condicionado.
- **Sección 7.1:** P42 y P43 entran (líneas 1227-1228) y P47 sale (línea 1222). Matiz nuevo en el hallazgo 1.
- **Retención de archivos:** P59 (línea 1247).
- **Validaciones nuevas:** SUP-11 y SUP-12 (líneas 1477-1478).
- **RUC:** P11 (línea 1301), P19 (línea 1371) y RF-MNT-01 (línea 385).
- **Identificadores:** los comprobé con un script. No hay RF, RN, SUP ni AC duplicados, y no hay RF, RN ni P citados sin definir.

## 2. ISSUE-005 e ISSUE-006
- **ISSUE-005: lo considero resuelto.** DU-9 decide la conectividad. El borrador local ya no está en ningún requisito, y lo que queda (el equipo desde el que se trabaja) está en P58.
- **ISSUE-006: lo considero resuelto en TASK-002.** DU-7 a DU-10 están incorporadas en requisitos, casos de uso y criterios, sin tipo SOAT ni SPPAT aparte. Los hallazgos 2 a 8 son de alineación con TASK-004 y no reabren la incidencia.

## 3. Módulo ENG y su encaje en la arquitectura
- **Encaje:** ENG funciona como agrupación funcional. Técnicamente debe vivir en la app `vehicles`, como propone database-engineer: el kilometraje derivado y el kilometraje del vehículo cambian por el mismo motivo. No hace falta una app nueva.
- **Fuente única de las preguntas:** la sección 7 de TASK-002, que es la que el usuario responde. `open-questions.md` debería dejar solo el impacto en el esquema, citando el número P. El propio documento ya dice que las DB-n "se proponen para que TASK-002 las incorpore".

| DB-n | Pregunta de TASK-002 | Situación |
|---|---|---|
| DB-6 | P55, primera mitad | Duplicada |
| DB-15 | P55, segunda mitad | Duplicada |
| DB-7 | P53, primera mitad | Duplicada |
| DB-8, parte 1 | P53, segunda mitad, y P7 | Duplicada |
| DB-8, parte 2 | ninguna | Falta en TASK-002 (hallazgo 4) |
| DB-9 | P51 | Duplicada y contradictoria (hallazgo 7) |
| DB-10 | P52 | Solapa en parte. La forma de guardar los puntos es de diseño, no del usuario |
| DB-11 | P56 | Duplicada. El SUPUESTO del modelo está permitido por la línea 1358 |
| DB-12 | P45, solo durante una asignación | Falta el caso general (hallazgo 5) |
| DB-13, parte 2 | P54 | Duplicada |
| DB-13, parte 1 | ninguna | Falta en TASK-002 (hallazgo 6) |
| DB-14 | ninguna | Falta en TASK-002 (hallazgo 9) |
| DB-1 a DB-5 | P35, P12, P13, P15 y P16 | Deberían citar esas P |

## 4. Reglas [SO] y decisiones de ADR-001
- No hay ninguna regla [SO] nueva adoptada como SUPUESTO.
- RN-41 y RN-43 son integridad física justificada.
- RF-DOC-05 y RN-42 son decisión del usuario (DU-8).
- Quedan tres puntos menores: la anulación de enganches cubierta con una recomendación (hallazgo 1), UC-ADS-02 A2 (hallazgo 10) y el service worker de AC-UI-04 (hallazgo 11).

## 5. Preguntas BLOQUEA-INICIO nuevas o reclasificadas
Ninguna de ellas es necesaria para TASK-001.
- **P55 y P57:** necesarias para iniciar la Fase 3, porque el enganche está en MILESTONE-03 (`ROADMAP.md`:33). No lo son para cerrar TASK-004: el esquema admite cualquier respuesta (DB-6, `distance_source`).
- **P62:** justificada, porque `PROJECT.md`:75 exige verificar la normativa antes de cerrar la Fase 1.
- **P42 y P43:** tienen SUP-08 y SUP-06/07. Llevar a la vez la marca BLOQUEA-INICIO y un supuesto es incoherente: si bloquea, el supuesto sobra. Son aceptables, pero conviene elegir una de las dos cosas.
- **P58:** no cambia la arquitectura, porque todo es navegador en línea. Su plazo real es la Fase 5 (inspección), o la Fase 3 si ux-ui-designer la necesita para el sistema visual.
- **P59:** la arquitectura usa un volumen local `media` sea cual sea la respuesta. Su plazo real es la Fase 4 (facturas) y la Fase 8 (dimensionar respaldos), no la Fase 2.

## Hallazgos
1. **[MINOR] TASK-002.md:1454 (P47): la anulación de enganches queda "cubierta con la recomendación" en la Fase 3.**
   - Anular un enganche baja el kilometraje derivado. En la práctica es una corrección a la baja, la regla [SO] RN-02.
   - `12-coupling.md`:61 exige para ella el permiso de P5, y el análisis remite a P47 (ADF o SUP). Son dos respuestas distintas.
   - Corrección: llevar "quién anula o corrige un enganche" a P57, que ya bloquea la Fase 3, sin regla provisional. Dueño: requirements-analyst.
2. **[MINOR] TASK-002.md:1241-1242 (P57, precedencia [SO]) frente a `12-coupling.md`:72.**
   - El modelo escribe "Decisión: la lectura propia prevalece". Eso decide en silencio una pregunta [SO] abierta.
   - Corrección: marcarlo como SUPUESTO ligado a P57. Dueño: database-engineer.
3. **[MINOR] TASK-002.md:1239 y 1242 frente a `12-coupling.md`:87-88 y 112-113: corrección del cabezal en un tramo ya cerrado.**
   - La vista usa el kilometraje copiado en el desenganche, así que esa corrección no recalcula el remolcado. Es la opción contraria a la recomendación de P57 ("recalcular siempre").
   - Corrección: citar P57 en el modelo como SUPUESTO, o ajustar la recomendación del análisis. Dueño: database-engineer, con requirements-analyst.
4. **[MINOR] TASK-002.md:695-710: falta un caso [SO] en "Reglas que NO existen".**
   - Es DB-8 parte 2: una unidad sin regla de categoría configurada, ¿se rechaza o se permite?
   - Corrección: añadirlo a P53 o P7 y a AC-ASG-13. Dueño: requirements-analyst.
5. **[MINOR] TASK-002.md:1126-1131 (P5) y 1405 (P45): falta el cambio de odómetro o hubodómetro fuera de una asignación (DB-12).**
   - P45 solo lo trata durante una asignación activa (Fase 6). Sin respuesta, RN-01 obliga a usar la corrección a la baja desde la Fase 3.
   - Corrección: subpregunta en P5 (BLOQUEA-INICIO) y en P57 para la instalación de un hubodómetro. Dueño: requirements-analyst.
6. **[MINOR] TASK-002.md:1410-1413 (P54): falta DB-13 parte 1.**
   - La pregunta es si una retención del remolcado impide engancharlo. El enganche es una operación propia, distinta de la asignación.
   - Corrección: añadirla a P54 y a la lista [SO]. Dueño: requirements-analyst.
7. **[MINOR] `open-questions.md`:85 (DB-9) frente a TASK-002.md:438 (RF-DRV-12).**
   - La "Situación actual" de DB-9 dice "Solo alerta (no bloquea)", que se lee como un permitir por defecto en una regla [SO] abierta (P51, SPEC §17.1).
   - Corrección: "pendiente (P51); el esquema no impone ninguna de las dos". Dueño: database-engineer.
8. **[MINOR] TASK-002.md:1229-1233, 362 y 1541 (P55 [SO]) frente a `12-coupling.md`:40: el `CHECK hitch_position = 1` es un rechazo por defecto.**
   - AC-ENG-03 prohíbe tratar como aprobado tanto el permiso como el rechazo, y el modelo implementa un rechazo.
   - Opinión de arquitectura: el número de remolcados por cabezal es un hecho físico de la flota, no una regla de seguridad. La parte legal es de P62.
   - Corrección: o quitar la marca [SO] del número en P55 (requirements-analyst), o retirar el `CHECK` hasta la respuesta (database-engineer). Fuente única: P55.
9. **[MINOR] TASK-002.md:355 (RF-VEH-14) y 1207 (P35): falta DB-14.**
   - La pregunta es si una unidad articulada guarda el código MTOP propio o el del conjunto. Condiciona la precarga de la Fase 3.
   - Corrección: subpregunta en P35. Dueño: requirements-analyst.
10. **[MINOR] TASK-002.md:745 (UC-ADS-02 A2): permitir por defecto en una regla [SO].**
    - "Las asignaciones ya activas no se modifican solas" fija el comportamiento ante un conductor que deja de cumplir la categoría a mitad de una asignación, un caso análogo a P44.
    - Corrección: llevarlo a la lista [SO] junto a P44. Dueño: requirements-analyst.
11. **[MINOR] TASK-002.md:1754 (AC-UI-04): mecanismo técnico en un criterio.**
    - "No registra un service worker" fija un mecanismo. Un service worker que solo guarde recursos estáticos no contradice DU-9.
    - Corrección: dejar solo el comportamiento (ningún dato de negocio en el navegador; una escritura sin servidor no se da por guardada). Dueño: requirements-analyst.

Hay además un matiz de redacción, por debajo de MINOR: AC-INS-09 (línea 1619) dice "no queda una inspección a medias", pero RF-INS-05 (línea 417) admite un borrador guardado en el servidor. Conviene decir "no queda finalizada" (requirements-analyst).

## INFORME
TASK-ID: TASK-002
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git log` y lectura de TASK-002.md, PROJECT.md, ROADMAP.md, APPROVALS.md, KNOWN_ISSUES.md, DECISIONS.md, el ARCHITECTURE.md de TASK-001 y docs/database de TASK-004 → PASS
- script de grep de identificadores (RF, RN, SUP y AC duplicados o sin definir; P citadas sin definir) en TASK-002.md → PASS
Hallazgos:
- [MINOR] project-management/tasks/TASK-002.md:1454 — la anulación de enganches (baja el kilometraje derivado, equivale a RN-02 [SO]) se cubre con una recomendación de P47; `12-coupling.md`:61 exige el permiso de P5. Llevarlo a P57 → requirements-analyst
- [MINOR] .worktrees/TASK-004/docs/database/tables/12-coupling.md:72 — "Decisión: la lectura propia prevalece" resuelve P57 [SO], que sigue abierta (TASK-002.md:1241); marcarlo SUPUESTO → database-engineer
- [MINOR] .worktrees/TASK-004/docs/database/tables/12-coupling.md:87 — la vista no recalcula los tramos cerrados tras corregir el cabezal, contra la recomendación de P57 (TASK-002.md:1242); citar P57 como SUPUESTO → database-engineer
- [MINOR] project-management/tasks/TASK-002.md:706 — falta el caso [SO] de DB-8 parte 2 (unidad sin regla de categoría) en "Reglas que NO existen" y en AC-ASG-13 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1126 — falta el cambio de odómetro o hubodómetro fuera de una asignación (DB-12); P45 solo cubre la asignación activa → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1410 — P54 no incluye si una retención del remolcado impide engancharlo (DB-13 parte 1) → requirements-analyst
- [MINOR] .worktrees/TASK-004/docs/database/open-questions.md:85 — DB-9 "Situación: Solo alerta (no bloquea)" es un permitir por defecto en P51 [SO] → database-engineer
- [MINOR] project-management/tasks/TASK-002.md:1229 — P55 [SO] frente a `CHECK hitch_position = 1` (12-coupling.md:40), un rechazo por defecto: quitar [SO] al número de remolcados o retirar el CHECK; fuente única P55 → requirements-analyst / database-engineer
- [MINOR] project-management/tasks/TASK-002.md:1207 — falta DB-14 (código MTOP de la unidad o del conjunto) en P35 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:745 — UC-ADS-02 A2 fija que las asignaciones activas no se modifican al cambiar la correspondencia de categorías (permitir por defecto [SO], análogo a P44) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1754 — AC-UI-04 fija un mecanismo ("no registra un service worker"); dejar solo el comportamiento → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1227 — P42, P43, P58 y P59 no bloquean TASK-001: P42 y P43 tienen supuesto (SUP-06 a SUP-08); P58 es de la Fase 5 (o de la UX de la Fase 3); P59 es de las Fases 4 y 8; P55 y P57 bloquean la Fase 3, no TASK-004 → requirements-analyst
Pendientes:
- technical-lead: cerrar ISSUE-005 (resuelto por DU-9) e ISSUE-006 (resuelto en TASK-002); la alineación de los hallazgos 2, 3, 7 y 8 con TASK-004 va por ISSUE-007.
- requirements-analyst y database-engineer: fuente única de preguntas = sección 7 de TASK-002; open-questions.md cita los P y solo explica el impacto en el esquema; DB-8 parte 2, DB-12, DB-13 parte 1 y DB-14 entran en TASK-002 como subpreguntas (o con P63 en adelante).
- TASK-001, ARCHITECTURE.md (worktree .worktrees/TASK-001/docs/ARCHITECTURE.md), por DU-9 (lo corrige software-architect):
  - Quitar el teléfono y el modo sin conexión de las líneas 13, 18, 33, 359 y 367 (Safari iOS, 360 px), y de los riesgos RT-08, RT-09 y RT-17 (líneas 383, 384 y 392).
  - Fila de P18 (línea 342): ya decidida. El UUID del cliente se mantiene solo para que un reenvío no duplique la inspección.
  - Compatibilidad: escritorio, más tableta según P58.
- TASK-001, ARCHITECTURE.md, por DU-10 y DU-8 (lo corrige software-architect):
  - Línea 90: `vehicle_documents` pasa a `documents`, con nivel empresa y unidad, y SPPAT dentro de la matrícula.
  - Tabla de alertas (línea 229 y siguientes): el sujeto puede ser la empresa (C27).
  - Línea 95: quitar la dependencia de `assignments` sobre documentos (DU-8).
  - Línea 168: actualizar la lista de la política de elegibilidad (P51, P53, P54, P60, DB-8, DB-13).
  - ENG dentro de `vehicles`, con un único selector de kilometraje actual de cualquier unidad que consumen `tires`, `maintenance` y `alerts`. Un evento al confirmar una lectura del cabezal o al registrar o anular un enganche reevalúa las alertas del remolcado (RF-ENG-05).
  - Decidir dónde viven los catálogos de tipos de unidad, configuraciones MTOP, reglas de enganche y correspondencia de categorías: `catalogs` o las apps de dominio. El modelo de TASK-004 los pone en `vehicles` y `drivers`.
- TASK-001, ADR-001 o un ADR nuevo: ADR-001 no cambia por DU-9 ni por DU-10, porque no menciona móvil ni modo sin conexión. Sí debe decidir lo que pide TASK-004 en open-questions.md:158-165:
  - Disparadores con RunSQL o `django-pgtrigger`. Esta segunda es dependencia de producción y necesita aprobación del usuario.
  - FK compuestas con RunSQL y `btree_gist`.
  - La vista `vehicles_unit_odometer` como definición única del kilometraje, frente al cálculo en la capa de dominio (patrón "dominio puro" de ARCHITECTURE.md:159).
  - Roles de base de datos separados.
- Trazabilidad, para technical-lead: el motivo registrado de `CHANGE:flota-quito-remolques` (APPROVALS.md:11) no menciona "remolques" (solo semirremolques), ni la vigencia de 5 años ni los 30 puntos. DU-10 los toma de `PROJECT.md`:16-21. Conviene confirmar que esa edición de PROJECT.md fue la aprobada.
- requirements-analyst, con los hallazgos MINOR: corrección opcional antes de VERIFIED. No hace falta otra revisión de software-architect salvo que cambie la clasificación de la sección 7.1.
