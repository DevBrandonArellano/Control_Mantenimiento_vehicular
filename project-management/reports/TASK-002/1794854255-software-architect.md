<!-- capturado por capture-report.sh · 2026-11-16 13:37:35 · evento=PostToolUse · agent_id=abe5bdd852cff4625 -->
Revisión de arquitectura de TASK-002 (commit 9167192, project-management/tasks/TASK-002.md). Ha sido de solo lectura: no he modificado ningún archivo ni he hecho commits.

Mi veredicto es CAMBIOS_REQUERIDOS: hay 1 hallazgo MAJOR, y su corrección es pequeña.

## Lo que está bien
- **Identificadores:** los comprobé con un script. Todo P, RN, RF, RNF y SUP citado está definido y no hay definiciones duplicadas. P1 a P28 tienen el mismo significado que en el análisis previo (reports/_untagged/1794849104-requirements-analyst.md) y que en ROADMAP.md.
- **Trazabilidad:** cada RF y RN cita su sección de la especificación o una decisión del usuario (DU-N). Las normas ecuatorianas (SOAT o SPPAT, categorías ANT, ley de protección de datos, IVA) quedan "a verificar" y no se afirman como hecho.
- **Reglas de seguridad operativa:** la lista "Reglas que NO existen hasta que el usuario decida" (líneas 589-600) cumple la sección 17.1 de la especificación.
- **C17:** está bien identificado como decisión técnica y remitido a TASK-001. Su recomendación es compatible con la arquitectura que preparo.
- **No funcionales:** RNF-01 a RNF-18 son verificables. Las cifras sin origen en la especificación van como SUPUESTO.
- **Modelo de datos:** se deja a TASK-004 y se marca "afecta a TASK-004".

## Hallazgos

**[MAJOR] TASK-002.md:1157-1160 (P18) y sección 7.1 (líneas 962-1063): la conectividad y el modo sin conexión no figuran como bloqueantes.**
- El análisis los clasifica como "FASE 5". Sin embargo, ROADMAP.md:18 exige decidirlos para cerrar MILESTONE-01, porque condicionan la arquitectura del frontend y de las inspecciones, y ROADMAP.md:61 da la conectividad por "ya decidida en la Fase 1".
- Para TASK-001 la decisión es estructural: un modo sin conexión completo implica almacenamiento local, sincronización y resolución de conflictos.
- También choca con reglas de seguridad operativa que el backend debe evaluar en el momento: rechazo del kilometraje inferior (RN-01), alerta y bloqueo por defecto crítico (RN-17 y RN-18), e identificación de quién inspecciona (RN-15).
- Además, RNF-12 (línea 514), AC-INS-09 (línea 1303) y UC-CON-02 A2 (línea 862) fijan ya como requisito firme, sin la marca SUPUESTO, que el borrador local se conserva. Eso adelanta en parte la respuesta a P18.
- Corrección: mover la parte de conectividad de P18 a la sección 7.1 como BLOQUEA-INICIO (TASK-001). Las fotos obligatorias y el versionado pueden seguir en la Fase 5. Marcar el borrador local de RNF-12 como SUPUESTO ligado a P18.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:1234 (SUP-03) frente a las líneas 64 y 1228: un supuesto toca una regla de seguridad operativa.**
- El punto "SUP o ADS autorizan la corrección de kilometraje" asigna con carácter provisional al autorizador de RN-02, que está marcada [SO] y depende de P5.
- Eso contradice la convención "un SUPUESTO nunca se usa en reglas [SO]" y la frase "Ninguno de estos supuestos afecta a la seguridad operativa".
- El riesgo práctico es bajo porque P5 bloquea el inicio, pero la garantía que da el documento es falsa.
- Corrección: quitar ese punto de SUP-03 y dejarlo solo como recomendación dentro de P5.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:1269 (AC-DOC-04) frente a las líneas 589 y 600: el criterio describe un "permitir por defecto".**
- AC-DOC-04 dice "mientras P31 no esté respondida, ningún documento vencido bloquea". Es justo el permiso por defecto en una regla de seguridad operativa que la sección 4 dice que no se implementa.
- Además, el criterio queda vacío: las asignaciones no existen antes de la Fase 6, y la Fase 6 no se inicia sin P31.
- Corrección: sustituirlo por "La Fase 6 no se inicia sin P31; el criterio se redacta con la respuesta".
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:589-598: la lista de reglas de seguridad operativa sin decidir está incompleta.**
- Falta el efecto sobre la asignación de una condición física defectuosa en la entrega o de una novedad crítica en la devolución (RN-27 en la línea 574, UC-CON-04 A2 en la línea 887, y P10, P21 y P38).
- Corrección: añadirlo a la lista.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:383 (RF-ALR-02): contradicción sobre qué alertas existen en la Fase 4.**
- RF-ALR-02 dice "En la Fase 4 solo existen las de kilometraje".
- Sin embargo, ROADMAP.md:47 incluye en la Fase 4 las garantías próximas a vencer, que son por fecha. La recomendación de P34 (línea 1056) también propone la documentación legal en la Fase 4, que es igualmente por fecha.
- Para la arquitectura, el núcleo del motor de alertas debe admitir condiciones por fecha desde la Fase 4.
- Corrección: alinear el texto de RF-ALR-02 con el ROADMAP.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:194, 886 y 1322: una pregunta que no existe y un rechazo dado como firme.**
- La sección 1.7 atribuye a P45 la pregunta del "kilometraje final menor que el inicial", pero P45 (línea 1186) no la recoge.
- UC-CON-04 A1 y AC-ASG-09 rechazan ese caso citando RN-01. Eso supone que el kilometraje de la asignación es una lectura "confirmada", algo que sigue abierto en P5 y C21.
- Corrección: incluir el caso en P45 o en P5, o justificar el rechazo como validación propia de la asignación.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:1317 (AC-ASG-04): referencia equivocada.**
- El criterio remite a P44 el caso "la licencia vence hoy", pero P44 trata del vencimiento durante una asignación activa. El límite del día de vencimiento no tiene pregunta propia; en los documentos legales se remite a P30.
- Corrección: añadir el caso a P19 o crear una pregunta.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:425 (RF-INF-01) y 1362 (AC-INF-01): decisión técnica fijada en el análisis.**
- Ambos fijan que el servicio de tareas programadas va en "contenedores independientes". La topología (worker, planificador, broker) corresponde a ADR-001 y TASK-001.
- Corrección: redactarlo como "el servicio de tareas programadas forma parte del despliegue con Docker Compose; su topología la fija ADR-001".
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:284 (RF-VEH-07) frente a la línea 467 (RNF-05): decisión de mecanismo fijada en el análisis.**
- RF-VEH-07 exige de forma absoluta el rechazo "en la base de datos" del kilometraje inferior. Es una regla entre filas que, además, tiene una vía de excepción autorizada.
- RNF-05 dice "donde sea posible". El mecanismo concreto corresponde a TASK-004 y TASK-001.
- Corrección: usar la misma redacción que RNF-05 y remitir el mecanismo a TASK-004.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:959 frente a las líneas 1217, 1220 y 1057: clasificación de prioridad incoherente.**
- Por la propia definición de BLOQUEA-INICIO (lo necesario para iniciar las Fases 2 y 3), P43 ("FASE 2") y P42 ("FASE 3") lo serían, y no están en la sección 7.1.
- P47 figura como bloqueante "para el kilometraje", pero su recomendación excluye anular kilometrajes. En la Fase 3 solo aplicaría a vehículos (P35) y usuarios.
- Corrección: revisar estas clasificaciones.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:490 (RNF-08) y P12/P18: falta una pregunta numerada sobre retención y volumen de archivos.**
- RNF-08 pide una "retención definida", pero no hay pregunta numerada sobre la retención y el volumen esperado de fotos y facturas.
- Condiciona el dimensionamiento de volúmenes y respaldos. ROADMAP.md:158 ya la propone sin número.
- El almacenamiento técnico lo decido yo en TASK-001.
- Corrección: numerar la pregunta.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:752, 1307 y 638: validaciones nuevas sin origen ni marca SUPUESTO.**
- UC-ADF-07 A1 y AC-DRV-01 rechazan una "identificación repetida" del conductor.
- UC-ADS-03 limita los porcentajes a entre 1 y 100 y exige intervalos de licencia distintos entre sí.
- Ninguna de estas validaciones afecta a la seguridad operativa.
- Corrección: marcarlas como SUPUESTO ligado a P19 o P39.
- Dueño: requirements-analyst.

**[MINOR] TASK-002.md:35 (DU-2) frente a la línea 1173 (P19): el RUC no se recoge en ningún requisito.**
- DU-2 incluye cédula/RUC, pero ningún RF recoge el RUC, y P19 lo reduce a "cédula y pasaporte" sin decirlo.
- Si el RUC es para talleres y proveedores, debería figurar en P11.
- Dueño: requirements-analyst.

## Sobre las preguntas bloqueantes
Las 17 de la sección 7.1 están justificadas, con el matiz sobre P47 que señalo arriba. Aparte de P18, no echo en falta ninguna decisión que bloquee la arquitectura. P2 (volumen y número de plantas), P25 (directorio corporativo y acceso de red), P28 (servidor y RPO/RTO) y P48 (dispositivos compartidos) cubren lo que necesita TASK-001.

## INFORME
TASK-ID: TASK-002
Agente: software-architect
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados: ninguno
Comandos ejecutados:
- `git diff project-management/tasks/TASK-002.md` → PASS
- `grep` de comprobación de identificadores definidos y referenciados (P, RN, RF, RNF, SUP y duplicados) en TASK-002.md → PASS
Hallazgos:
- [MAJOR] project-management/tasks/TASK-002.md:1157 — la conectividad y el modo sin conexión de P18 figuran como FASE 5, pero condicionan la arquitectura de TASK-001 y el ROADMAP (líneas 18 y 61) exige decidirlos en la Fase 1; además RNF-12 (línea 514) y AC-INS-09 (línea 1303) fijan el borrador local sin la marca SUPUESTO → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1234 — SUP-03 asigna con carácter provisional al autorizador de la corrección de kilometraje (RN-02, [SO]), contra las líneas 64 y 1228 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1269 — AC-DOC-04 describe un permitir por defecto en una regla [SO], contra las líneas 589 y 600, y es un criterio vacío → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:589 — falta en la lista de reglas [SO] sin decidir el efecto de la condición física o novedad crítica en entrega y devolución sobre la asignación → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:383 — "en la Fase 4 solo existen las de kilometraje" contradice ROADMAP.md:47 (garantías) y la recomendación de P34 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:194 — cita P45 para un caso que P45 no recoge; UC-CON-04 A1 (línea 886) y AC-ASG-09 (línea 1322) presuponen P5 resuelto → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1317 — AC-ASG-04 remite a P44 el caso de la licencia que vence hoy, que P44 no trata → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:425 — RF-INF-01 y AC-INF-01 (línea 1362) fijan la topología de contenedores del servicio de tareas programadas, que corresponde a ADR-001 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:284 — RF-VEH-07 impone el mecanismo en la base de datos de forma absoluta, en contra de RNF-05 ("donde sea posible"); el mecanismo es de TASK-004 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:959 — P43 (FASE 2) y P42 (FASE 3) son bloqueantes según la propia definición y no están en la sección 7.1; P47 está sobreclasificada → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:490 — falta una pregunta numerada sobre la retención y el volumen de fotos y facturas (ROADMAP.md:158) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:752 — la unicidad de la identificación del conductor y los rangos de UC-ADS-03 (línea 638) son validaciones nuevas sin la marca SUPUESTO → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1173 — el RUC de DU-2 no se recoge en ningún RF y desaparece en P19 sin decirlo → requirements-analyst
Pendientes:
- Corrección del hallazgo MAJOR (P18) por requirements-analyst y nueva revisión de software-architect
- technical-lead: elevar al usuario la decisión de conectividad y modo sin conexión (P18) junto con las bloqueantes de la sección 7.1, porque la necesita TASK-001
- C17 queda recogido por software-architect en TASK-001
