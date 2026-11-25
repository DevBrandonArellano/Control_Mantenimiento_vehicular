<!-- capturado por capture-report.sh · 2026-11-25 14:11:22 · evento=PostToolUse · agent_id=abfe9f8233c1ceece -->
He registrado las respuestas de la segunda tanda como DU-20 a DU-33 en `TASK-002.md`. Antes comprobé con Grep que no existía ninguna DU-20 o posterior. No toqué los criterios de aceptación, `ROADMAP.md`, `docs/database/`, `.claude/rules/`, `ARCHITECTURE.md` ni los worktrees.

**Qué quedó registrado**
- **Decisiones (§0):**
  - DU-20 P33 · DU-21 P32 · DU-22 P6 · DU-23 P35 · DU-24 P55.
  - DU-25 P57: cambia DU-10, ya no hay hubodómetro.
  - DU-26 P63: anotado como riesgo aceptado (RN-50 nueva).
  - DU-27 P48 · DU-28 P24, un solo rol por usuario.
  - DU-29 P7: la licencia C/E se decide por capacidad de carga. C hasta 3.500 kg inclusive, E por encima. Sin fila de correspondencia se rechaza la asignación. No se precarga "E cubre C".
  - DU-30 P62 · DU-31 COR · DU-32 30 puntos como máximo rígido, con el art. 98 a verificar.
  - DU-33 C29.
  - La cuenta propia fuera del Distrito Metropolitano no es una DU: sigue sin respuesta, con el área legal como responsable.
- **Preguntas (§7):**
  - RESPONDIDAS: P6, P32, P48, P63 y C29.
  - RESPONDIDAS en parte: P7, P24, P30, P33 (N sigue sin valor y sin valor por defecto), P35, P52, P55, P57 y P62.
- **Requisitos y casos:** RF-VEH-17 nuevo (horómetro) y RN-50 nueva. Reescribí los RF de VEH, ENG, DOC, DRV, ASG, DSH, INS y USR afectados, además de RNF-08 y de RN-15, RN-20, RN-38 y RN-43 a RN-47. Ajusté UC-ADS-01 y 02, UC-ADF-01, 02, 07, 08, 11 y 12 y UC-CON-02.
- **Conflictos:** C24 y C29 resueltos; C3, C7, C21, C26, C28 y C30 resueltos en parte.
- **Supuestos:** SUP-01 queda superado; no añadí ninguno.
- **`TASK-006.md`:** añadí el registro de esta segunda entrega en la sección Requisitos.
- **`docs/PROJECT.md`:** lo edité con la rutina de aprobación. Las 9 ediciones se aplicaron sin error, pero desde aquí no puedo confirmar que el usuario viera el diálogo de permisos; conviene comprobarlo. Cambios:
  - horómetro opcional e identificadores;
  - enganches sin hubodómetro;
  - licencias por capacidad de carga y 30 puntos como máximo;
  - COR añadido y certificado especial como dato opcional sin vencimiento;
  - emisor de la autorización de cuenta propia y póliza, pendientes;
  - E1 retirada;
  - un solo rol por usuario, el ADS también cambia los dos estados reservados, y equipos compartidos con sesión por persona;
  - normativa y datos personales.

**Decisiones mías que conviene que revises**
- Abrí subpreguntas nuevas, sin números nuevos, para dudas que crean las propias respuestas. Las más relevantes:
  - A1 no está en el catálogo precargado (P7).
  - Con un solo rol, qué pasa con un supervisor que también conduce (P24).
  - A quién se aplica la caducidad corta de sesión (P48).
  - Si las remolcadas, que nunca tienen lecturas, cuentan en "sin lectura en N días" (P33).
  - La matrícula de Quito como dos documentos (P30).
  - Si el máximo de 30 cambia cuando el ADS cambia el saldo inicial (P52).
- En DB-14 cambié la recomendación a "cada unidad guarda su propio código y el enganche registra la combinación", con el dato de TASK-007. Sigue abierta.
- Rebajé la prioridad de P62: ya no bloquea el cierre de MILESTONE-01 en lo validado. Lo que falta debe estar confirmado antes de la Fase 3 (Tabla) y de la Fase 5 (catálogos de licencias y documentos).

## INFORME
TASK-ID: TASK-006
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-002.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-006.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/PROJECT.md
Comandos ejecutados:
- ninguno (solo lectura y edición de archivos)
Hallazgos:
- [MINOR] project-management/tasks/TASK-002.md, criterios de aceptación — hay criterios que contradicen DU-20 a DU-33. Los más claros: AC-ENG-06 y el bloque TST-0020/TST-0021 (hubodómetro), y el criterio que remite a P63 para el enganche de unidades no disponibles. También cambian AC-VEH-01, 02, 07, 16 y 17, AC-ENG-03, AC-DRV-09 (unidad sin fila), los de puntos, los de COR, AC-DSH y AC-USR (un solo rol) → test-analyst
- [MINOR] project-management/tasks/TASK-002.md P63 / RN-50 — riesgo aceptado: el enganche no valida baja, estado ni retención; el único control queda en P54 (Fase 6), que sigue abierta → security-engineer (para que conste) y technical-lead
Pendientes:
- Tareas nuevas para TASK-004 (`docs/database/`):
  - 07-assignments: la regla de licencia usa capacidad de carga y no PBV; C ≤ 3.500 kg, E > 3.500 kg; tractocamión y volqueta, E; sin fila → rechazo; sin "E cubre C"; capacidad de carga obligatoria en el camión rígido (pendiente de P35).
  - 10-documents: añadir el COR (2 años, aplicable por PBV ≥ 3.500 kg a motorizadas y remolcadas, lo que exige un umbral de peso en el tipo de documento); retirar el certificado especial como documento que vence; póliza a verificar; matrícula de Quito en dos documentos (pendiente).
  - 11-catalogs: descripciones de C y E; configuraciones del AM 028-2022 (pendiente de DB-14); 30 puntos como máximo rígido; A1 (pendiente).
  - 12-coupling: quitar el hubodómetro y la alternativa de `distance_source`; un remolcado por cabezal (DB-6 deja de ser provisional); parejas tractocamión→semirremolque y camión rígido→remolque (DB-15); sin validar estado al enganchar (DB-13 parte 1).
  - Vehículos: horómetro opcional con historial de horas; placa normalizada única incluidas las bajas; chasis único; motor nulo en remolcadas; baja con motivo y fecha; kg.
  - Usuarios: restricción de un solo rol.
  - `open-questions.md`: actualizar DB-1, 2, 6, 8 parte 2, 12, 13 parte 1, 14 y 15.
  - Del lote 1, siguen: tipos moto y camioneta, categorías A/B, auditoría de DU-19, estados de DU-17 y corrección de kilometraje de DU-16/DU-18.
- Tareas nuevas para TASK-001 (arquitectura y reglas de stack):
  - un rol por usuario en el RBAC (DU-28);
  - el ADS también cambia los estados reservados (DU-33);
  - sesión por persona y caducidad corta en equipos compartidos (DU-27, valor en P25);
  - ningún dato personal en los logs y mínimo de datos (DU-21);
  - módulo de lecturas de horómetro (DU-22).
  - Del lote 1, siguen: sin 2FA, solo red interna con HTTPS de certificado interno, bloqueo temporal y separación de funciones con excepción del ADS.
- Preguntas que siguen abiertas para el usuario:
  - P33: **valor de N**, período de (d), remolcadas y bajas.
  - P35: DB-14, qué tipos usan datos de carga y MTOP, resto de obligatorios y combustible en remolcadas, unicidad de código y motor tras la baja.
  - P7: camioneta B o C, A1, fila de maquinaria, filas solapadas, cambio con asignaciones activas.
  - P53 y P54.
  - P55: camioneta con remolque.
  - P57: kilometraje inicial, correcciones en período cerrado y abierto, coherencia, anulación de enganches, duración cero, quién registra y olvido del desenganche.
  - P62 sin validar: peso exacto ante la ANT, si E habilita lo de C, póliza de cuenta propia, versión de la Tabla, nombre del ministerio, art. 98.
  - Cuenta propia fuera del Distrito Metropolitano (área legal).
  - P24: GER y vehículos, persona con dos funciones, funciones sin dueño (SUP-03).
  - P25: intentos, bloqueo, tiempos de sesión, política de contraseña, certificado.
  - P48: a quién se aplica la caducidad corta.
  - P6: reglas de captura y corrección de horas.
  - P30: campos, antelaciones, aplicabilidad, matrícula de Quito, registro del certificado especial.
  - P52: fuente, frecuencia, máximo si cambia el saldo inicial.
  - Subpreguntas de P4 y P5.
  - P2: volumen y maquinaria.
  - P28: resto.
- Acción sin pregunta: revisión del área legal sobre datos personales antes de la Fase 5 (DU-21).
