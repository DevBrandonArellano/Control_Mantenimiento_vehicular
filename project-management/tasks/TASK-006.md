---
id: TASK-006
title: Registrar respuestas del usuario a las preguntas de la Fase 1 (lote 1)
kind: analysis
status: VERIFIED
risk: R2
milestone: MILESTONE-01
owner: requirements-analyst
specialists: test-analyst
depends_on: 
branch:
worktree:
integrated:
verified_at: 2026-11-25 15:10:04
blocked_from:
blocked_reason:
risks: 
created: 2026-11-25
updated: 2026-11-25
---

# TASK-006: Registrar respuestas del usuario a las preguntas de la Fase 1 (lote 1)

## Objetivo
Registrar como decisiones del usuario (DU-11 en adelante) las respuestas del 2026-11-25 a C4, P2, P24, P25, P28, P5, P4, P46 y P26, marcar esas preguntas RESPONDIDAS en `TASK-002.md` §7 y proponer el ajuste de `docs/PROJECT.md` (alcance de la flota, roles, acceso), sin tocar `ROADMAP.md`.

## Justificación del riesgo
R2: cambia el alcance (motos y camionetas) y fija reglas de seguridad operativa (P4, P5, P46) que condicionan el modelo y las Fases 2 y 3; solo documentación.

## Requisitos
Aprobación del usuario: `CHANGE:respuestas-lote1-flota-ampliada-roles` (2026-11-25, en `APPROVALS.md`). Respuestas, literales de la decisión:
- **C4**: SÍ. La fábrica de agentes sustituye al "único asistente arquitecto y desarrollador" de la `§1`. Se marca C4 RESUELTO.
- **P2**: alcance ampliado. Control y gestión de mantenimiento de vehículos: motos, camionetas, camiones, tractocamiones, semirremolques, remolques y volquetas (catálogo de tipos configurable). Categorías de licencia ANT ampliadas a **A, B, C, E y G**; los datos de carga y de configuración MTOP solo aplican a los tipos que los usan. Sigue una sola planta (Quito) salvo que el usuario diga otra cosa; volumen y número de usuarios sin responder. Cambia DU-10 (que solo tenía C, E y G y flota de carga).
- **P24**: los 5 roles fijos de la especificación (administrador del sistema, administrador de flota, supervisor, conductor, gerencia), el administrador del sistema manda. Siguen abiertos: varios roles por usuario, si la gerencia consulta vehículos y quién gestiona documentos, enganches y puntos de licencia (SUP-03 provisional).
- **P25**: usuarios locales con contraseña robusta, **sin 2FA** (el usuario lo pidió así), acceso solo desde la red interna, HTTPS con certificado interno, mínimo de 12 caracteres y bloqueo temporal tras intentos fallidos. Los valores concretos de intentos y duración siguen sin fijar.
- **P28** (solo respaldo): diario, 30 días de retención, copia en otra máquina, RPO máximo 24 h, provisional hasta confirmar con TI. Siguen abiertos servidor, SO, hardware, carga inicial desde hojas de cálculo, idioma y navegadores.
- **P5**: toda captura de kilometraje (registro manual, entrega, devolución, inspección y mantenimiento) confirma si no es inferior al último valor. La corrección a la baja la solicita el administrador de flota y la autoriza otro rol distinto del solicitante (supervisor o administrador del sistema), con motivo obligatorio y auditoría. Subpreguntas (igual a la anterior, salto máximo, corrección pendiente, cambio de instrumento DB-12) siguen abiertas con la recomendación del análisis.
- **P4**: "Asignado" se deriva de la asignación activa. En mantenimiento, Fuera de servicio y Suspendido por seguridad los pone una persona con motivo; Fuera de servicio y Suspendido solo los cambian el administrador de flota y el supervisor.
- **P46**: quien solicita no autoriza la misma operación crítica, **salvo el administrador del sistema, que puede saltarse la regla dejando un motivo auditado** (opción (c) del análisis; C14).
- **P26**: se audita lo que nombra la especificación más todo alta, modificación y anulación de usuarios, roles, vehículos, kilometraje y enganches, y todo cambio de configuración, ampliado en cada fase. Retención y consulta, Fase 7.

Entrega: (1) en `project-management/tasks/TASK-002.md` §7, marcar RESPONDIDAS esas preguntas con su DU y su CHANGE y añadir las DU nuevas en el apartado de decisiones; ajustar los requisitos, reglas y casos de uso afectados que citen C4, P2, P4, P5, P24, P25, P26 o P46 (en especial licencias A/B, 2FA, separación de funciones del ADS y tipos de unidad); (2) ajustar la tabla de supuestos si algún SUP queda superado; (3) proponer el cambio de `docs/PROJECT.md` con la rutina de aprobación (tienes `ask` sobre ese archivo); (4) en Pendientes, la lista de preguntas que quedan abiertas por cada respuesta parcial y los impactos que ven TASK-001 (reglas de stack: 2FA, roles) y TASK-004 (tipos de unidad, categorías A/B, auditoría) para convertirlos en tareas nuevas, no editarlos.
Restricciones: no toques `ROADMAP.md`, `docs/database/`, `.claude/rules/` ni `ARCHITECTURE.md`. Una pregunta respondida no se borra.

### Registro de la entrega (requirements-analyst, 2026-11-25)
- Decisiones registradas en `TASK-002.md` §0: DU-11 (C4) · DU-12 (P2, cambia DU-10) · DU-13 (P24) · DU-14 (P25) · DU-15 (P28, provisional) · DU-16 (P5) · DU-17 (P4) · DU-18 (P46) · DU-19 (P26).
- Estado en `TASK-002.md` §7: **RESPONDIDAS** C4 y P46; **RESPONDIDAS en parte** P2, P4, P5, P24, P25, P26 y P28 (lo abierto, en la tabla 7.0 y en cada pregunta).
- Requisitos y reglas nuevos: RF-USR-09 (separación de funciones), RF-USR-10 (acceso de red), RN-47 (estados), RN-48 (separación de funciones), RN-49 (kilometraje confirmado), UC-ADF-12 (cambio de estado).
- Conflictos: C4, C5, C8 y C14 resueltos; C9, C16, C21 y C23 resueltos en parte; nuevos C29 (ADS y estados reservados) y C30 (categoría B frente a la descripción de C).
- Subpreguntas nuevas, sin cambiar la numeración: P4 (5), P5 (mantenimiento registrado tarde), P7 (A, B y C30), P13 (posiciones de motos y camionetas), P15 (inspección de motos y camionetas), P18 (plantilla por tipo), P25 (5), P35 (datos por tipo), P55 (camioneta con remolque).
- Supuestos: SUP-03 superado en parte; ninguno nuevo.
- `docs/PROJECT.md`: visión, flota, categorías, roles, separación de funciones y acceso, aprobado en el diálogo de permisos.
- Los criterios de aceptación de TASK-002 no se tocaron: los que cambian se listan en el informe para test-analyst.

### Segunda pasada: lotes 2 a 4, C29 y normativa (technical-lead, 2026-11-25)
Aprobación: `CHANGE:respuestas-lotes-2-4-normativa` (en `APPROVALS.md`). Registra como DU-20 en adelante, marca RESPONDIDAS en `TASK-002.md` §7 y ajusta los requisitos, reglas, casos y conflictos que cambian. No toques los criterios de aceptación (los hace test-analyst después).
- **P33**: el dashboard inicial lleva (a) vehículos por estado, desglosado por tipo de unidad, (c) vehículos sin lectura de km en N días y (d) km recorrido por vehículo en el período. **El valor de N sigue sin respuesta: queda pendiente del usuario, sin valor por defecto.**
- **P32**: buenas prácticas de datos personales desde ya (mínimo de datos, acceso por rol, retención limitada, sin datos personales en logs) y revisión del área legal antes de la Fase 5.
- **P6**: horómetro opcional por vehículo, como lectura paralela al kilometraje.
- **P35**: código, placa y chasis únicos y obligatorios; motor único y editable (no aplica a remolcadas); placa normalizada y no reutilizable tras la baja; capacidad de carga y peso en kg; baja lógica con motivo y fecha. Sigue abierto el código MTOP por unidad (DB-14), que TASK-007 aclara: la unidad guarda el código de la unidad sola y el enganche registra la combinación.
- **P55**: un solo remolcado por cabezal; remolcan el tractocamión (→ semirremolque) y el camión rígido (→ remolque); sin reglas para volquetas. Subpregunta P55 camioneta con remolque sigue abierta.
- **P57**: el kilometraje de una unidad remolcada es **siempre el derivado del cabezal** (sin hubodómetro, sin alerta de discrepancia). Quedan sin objeto las subpreguntas de hubodómetro (E5, DB-12 parte hubodómetros); siguen abiertas las demás de P57 (corrección con enganche abierto, coherencia, anulación de enganches, duración cero, quién registra el enganche).
- **P63**: el enganche **se permite siempre** y la condición de la unidad se valida solo al asignar (opción (c), contra la recomendación del análisis; el usuario lo decidió así). Anótalo como riesgo aceptado.
- **P48**: equipo compartido con sesión por persona y caducidad corta (opción (b)).
- **P24** (corrige el lote 1): **un solo rol por usuario**.
- **P7**: sin fila de correspondencia para el tipo o peso de una unidad, **se rechaza la asignación** hasta que el administrador la configure. Fuente normativa (TASK-007, informe en `project-management/reports/TASK-007/`): la licencia C/E se decide por **capacidad de carga**, no por PBV: C hasta 3.500 kg inclusive, E desde 3.501 kg (el hueco entre 3,5 y 3,6 t del Reglamento se trata como E, decisión del usuario); tractocamión y volqueta siempre E; moto A (A1 si es comercial); camioneta B o C; maquinaria G. No se precarga "E cubre C". Resuelve C30 en lo que respecta a C/E; la parte de camioneta B/C queda abierta.
- **P62**: el equipo consulta fuentes oficiales y el usuario valida (opción (b)); TASK-007 lo entregó. El usuario ha validado la licencia C/E por capacidad de carga, el COR y el tope de puntos; **siguen sin validar**: peso exacto frente a la ANT, si E habilita lo de C, la póliza de responsabilidad civil de cuenta propia, la versión vigente de la Tabla MTOP y el nombre actual del ministerio.
- **COR** (nuevo, de TASK-007): se añade el Certificado de Operación Regular como documento de unidad, vigencia de 2 años, obligatorio para unidades y remolcadas de 3,5 t o más de PBV; se retira de la precarga el certificado especial de un solo viaje (queda como dato opcional sin vencimiento). Sustituye la mención a MTOP certificado en RF-DOC y en `docs/PROJECT.md` (con la rutina de aprobación).
- **Puntos de licencia**: 30 como **máximo rígido** (decisión del usuario), 5 años de vigencia. Anota que el art. 98 (2 puntos extra por año) puede no coincidir: A VERIFICAR.
- **Cuenta propia**: si los camiones circulan fuera del Distrito Metropolitano de Quito (decide si la autorización es de la ANT o del Municipio) queda **sin respuesta**: pendiente con responsable el área legal.
- **C29**: el administrador del sistema **también puede** cambiar "Fuera de servicio" y "Suspendido por seguridad" (los cambia con motivo, auditado). Resuelve C29; ajusta RN-47, UC-ADF-12 y el reparto del lote 1 (DU-17 queda precisado por esta DU).
- `docs/PROJECT.md`: quita "E1", el COR en la lista de documentos y las tres últimas decisiones que le afecten, con la rutina de aprobación (tienes `ask`).
- Entrega: igual que la primera pasada, y en Pendientes la lista de impactos en TASK-001 y TASK-004 para convertirlos en tareas nuevas (ya listados por ti en el informe de la primera pasada, más los de esta tanda).

### Registro de la segunda entrega (requirements-analyst, 2026-11-25)
- Decisiones registradas en `TASK-002.md` §0: DU-20 (P33) · DU-21 (P32) · DU-22 (P6) · DU-23 (P35) · DU-24 (P55) · DU-25 (P57, cambia DU-10) · DU-26 (P63, riesgo aceptado) · DU-27 (P48) · DU-28 (P24, un rol) · DU-29 (P7) · DU-30 (P62) · DU-31 (COR) · DU-32 (puntos) · DU-33 (C29). La cuenta propia fuera del DMQ no es DU: queda sin respuesta, responsable el área legal (en DU-30 y P62).
- Estado en `TASK-002.md` §7: **RESPONDIDAS** P6, P32, P48, P63 y C29; **RESPONDIDAS en parte** P7, P24, P30, P33 (N sigue sin valor), P35, P52, P55, P57 y P62.
- Requisitos y reglas: RF-VEH-17 nuevo (horómetro), RN-50 nueva (enganche sin validar condición); reescritos RF-VEH-01, 05, 06, 11, 12, 14, 16, RF-ENG-01, 03, 04, 06, RF-DOC-01, 06, RF-DRV-03, 06, 09, 10, RF-ASG-05, 13, RF-DSH-01, 07, RF-INS-04, RF-USR-03, 07, RNF-08, RN-15, 20, 38, 43 a 47; casos UC-ADS-01, UC-ADS-02, UC-ADF-01, 02, 07, 08, 11, 12, UC-CON-02.
- Conflictos: C24 y C29 resueltos; C3, C7, C21, C26, C28 y C30 resueltos en parte.
- Subpreguntas nuevas (sin cambiar la numeración): P6 (reglas de las horas), P7 (camioneta B/C, A1, maquinaria), P24 (persona con dos funciones), P30 (matrícula de Quito en dos documentos; registro del certificado especial), P33 (período, remolcadas, bajas), P35 (DB-14 con recomendación cambiada a (b); obligatoriedad de la capacidad en camión rígido; ámbito de unicidad), P48 (a quién se aplica la caducidad corta), P52 (máximo si cambia el saldo inicial), P55 (camioneta con remolque, que ya estaba).
- Supuestos: SUP-01 superado; ninguno nuevo.
- `docs/PROJECT.md`: horómetro e identificadores, enganches sin hubodómetro, licencias por capacidad de carga y puntos, COR y certificado especial, emisor de la autorización y póliza pendientes, E1 retirada, un rol por usuario, ADS y estados, equipos compartidos, normativa y datos personales.
- Los criterios de aceptación de TASK-002 no se tocaron.

### Tercera pasada: lote 5 y hallazgos de test-analyst (encargo de technical-lead, transcrito por requirements-analyst, 2026-11-25)
Aprobación: `CHANGE:respuestas-lote5-ads-km-cor` (en `APPROVALS.md`). Origen: informe de test-analyst `project-management/reports/TASK-006/1795634813-test-analyst.md` (un MAJOR y siete MINOR).
- **DU-34**: el ADS puede solicitar y autorizar él mismo una corrección de kilometraje a la baja, con motivo auditado; la excepción de P46 aplica también a la corrección de kilometraje. Resuelve la contradicción DU-16/RF-USR-09 frente a DU-18/RF-VEH-08: donde se exige "otro rol", se lee "salvo el ADS con motivo auditado".
- **DU-35**: un COR ausente o vencido solo genera alerta y no bloquea la asignación, como el resto de documentos legales (DU-8). En DU-31 y en las reglas del COR, "obligatorio" pasa a "aplica, y su falta o vencimiento genera alerta".
- Además, corregir los MINOR de test-analyst y dejar como subpreguntas abiertas, sin inventar respuesta, los puntos sin definir (baja con fechas, horómetro en remolcadas, cambio de tipo en uso, N, ADS tras cambio de rol).

### Registro de la tercera entrega (requirements-analyst, 2026-11-25)
- Decisiones registradas en `TASK-002.md` §0: DU-34 (P5 y P46; precisa DU-16 y DU-18) · DU-35 (COR; precisa DU-31). DU-16, DU-18 y DU-31 llevan la nota "Precisada por".
- Ajustados por DU-34: RF-VEH-08 (solicita el ADF o el ADS; rol distinto salvo el ADS con motivo auditado), RF-USR-09 (última frase reescrita), RN-02, RN-48, UC-ADF-03 (actor y A3), C14, C16, P5 (ya decidido y nota en la recomendación), P46, la tabla 7.0 (P5, P46), §1.1 y la recomendación de P57 sobre la anulación de enganches.
- Ajustados por DU-35: DU-31, §1.2 (dos puntos), RF-DOC-01, RF-DOC-05, RF-DOC-06, RN-38, RN-42, P30 (tabla 7.0 y subpregunta del certificado MTOP). Se retira "obligatorio" y "exigible" del COR en la sección Requisitos.
- MINOR corregidos:
  - §0, valores de ejemplo: el máximo de 30 puntos deja de figurar como editable (DU-32); su relación con el saldo inicial sigue en P52.
  - C23 y P4 ("Ya decidido") recogen DU-33: ADF, SUP y ADS.
  - C1: P26 respondida en parte por DU-19; ya no se da por abierta antes de la Fase 3.
  - RF-DRV-09: la camioneta, sin fila, se rechaza al asignar por DU-29 hasta que P7 decida (riesgo operativo anotado); deja de decir "ni rechazo ni permiso".
  - "Desde 3.501 kg": DU-29 ya lo decía; se añade en RF-DRV-09, RN-20, P7 (tabla 7.0 y tabla inicial) con la aclaración "sin hueco entre filas".
  - P7: "Sigue abierto: la tabla inicial de correspondencias" queda tachado y marcado RESPONDIDA en parte por DU-29.
- Subpreguntas nuevas, abiertas y sin respuesta inventada (con opciones y recomendación): P46 (ADS tras un cambio de rol), P6 (4: horómetro en remolcadas; 5: auditoría de horas), P35 (fechas de la baja, baja con asignación activa o enganche abierto, cambio motorizado/remolcado de un tipo en uso), P33 (límite exacto de N y definición de (d); el valor de N sigue sin respuesta), P10 (quién solicita una liberación) y P30 (uso de la vigencia de 2 años del COR). Se enlazan desde RF-VEH-11, RF-VEH-13, RF-VEH-17, RF-DSH-01, RF-INS-09, RF-USR-09 y RN-48.
- Supuestos: ninguno nuevo ni superado.
- `docs/PROJECT.md`: C y E por capacidad de carga, COR que aplica y solo alerta, y excepción del ADS también en la corrección de kilometraje, con la rutina de aprobación.
- Los criterios de aceptación de TASK-002 no se tocaron.

### Cuarta pasada: lote 6 (encargo de technical-lead, transcrito por requirements-analyst, 2026-11-25)
Aprobación: `CHANGE:respuestas-lote6-fase3` (en `APPROVALS.md`). La tarea sigue VERIFIED; solo se edita el cuerpo de `TASK-002.md` y de esta tarea. Registra como DU-36 en adelante:
- **P46**: la excepción del ADS solo vale si era ADS tanto al solicitar como al autorizar; un cambio de rol posterior no la habilita. Un ADS-2 que autoriza lo que solicitó ADS-1 hace una autorización ordinaria, no una excepción.
- **P35**: la fecha de baja no es futura ni anterior a la adquisición; la baja se rechaza si la unidad tiene una asignación activa o un enganche abierto, que hay que cerrar antes. Sigue abierto el cambio de motorizado a remolcado de un tipo que ya tiene unidades.
- **P33**: N = 15 días, configurable. Siguen abiertas la definición exacta de "kilometraje recorrido en el período" (d) y si una corrección aprobada cuenta como lectura en (c).
- **P6**: las unidades remolcadas no tienen horómetro; las lecturas de horas de las motorizadas se auditan igual que el kilometraje.
- Sin tocar los criterios de aceptación, `ROADMAP.md`, `docs/database/`, `.claude/rules/`, `ARCHITECTURE.md` ni los worktrees.

### Registro de la cuarta entrega (requirements-analyst, 2026-11-25)
- Decisiones registradas en `TASK-002.md` §0: DU-36 (P46; precisa DU-18 y DU-34) · DU-37 (P35; precisa DU-23) · DU-38 (P33; precisa DU-20) · DU-39 (P6; precisa DU-22 y amplía DU-19). Las DU precisadas llevan la nota "Precisada por" (o "Ampliada por").
- Estado en `TASK-002.md` §7: **RESPONDIDAS** la subpregunta de P46 (cambio de rol), "baja de una unidad en uso" de P35, el valor de N de P33 y las subpreguntas (4) y (5) de P6; **RESPONDIDA en parte** "fechas de la baja" de P35. Tabla 7.0 actualizada (P6, P33, P35 y P46).
- Requisitos: RF-VEH-08, RF-VEH-11, RF-VEH-13, RF-VEH-17, RF-DSH-01, RF-USR-09 y RF-AUD-02 reescritos o ampliados. Reglas: RN-02 y RN-48 ajustadas; nuevas RN-51 (baja) y RN-52 (horómetro). Casos: UC-ADF-01 (A5), UC-ADF-03 (actor, A3 y nuevos A6, A7 y A8) y nuevo UC-ADF-13 (dar de baja una unidad).
- Secciones 1.1, 1.9 y 1.10, la lista de reglas [SO] pendientes de la sección 4, la tabla DB-n (DB-1) y la nota de supuestos recogen las DU nuevas.
- Conflictos: C3 (N fijado), C14 (DU-36) y C24 (DU-37) actualizados; ninguno cambia de estado.
- Subpreguntas nuevas, abiertas y sin respuesta inventada: P46 (con qué rol del solicitante se comprueba el rol distinto de la corrección de kilometraje si cambió de rol; recomiendo el rol al solicitar) y P33 (si la aprobación de una corrección cuenta como lectura en (c); recomiendo que no). La parte de la fecha de baja anterior al último hecho registrado sigue abierta en P35: la respuesta solo nombra la adquisición.
- Supuestos: ninguno nuevo ni superado. `docs/PROJECT.md` no se toca en esta pasada: el encargo no lo pide.
- Los criterios de aceptación de TASK-002 no se tocaron.

## Criterios de aceptación
Tercera y cuarta revisión de los criterios de `TASK-002.md` (test-analyst, 2026-11-25), coherentes con DU-11 a DU-35. Ningún criterio cambia de número; los cambiados llevan "(reescrito el 2026-11-25)" o "(ajustado el 2026-11-25 por DU-n)".

**Resumen de lo cambiado en `TASK-002.md` → Criterios de aceptación**
- Convenciones: tercera revisión registrada; los valores decididos por el usuario (12 caracteres, 3.500 kg de capacidad entre C y E, 3.500 kg de peso y 2 años del COR, máximo de 30 puntos, 5 años, valores provisionales de DU-15) se prueban como valores del producto; los no dados (N, intentos y duración del bloqueo, tiempos de sesión, antelaciones, umbral de puntos, RTO) se expresan como "el valor que fije el usuario", sin número ni valor por defecto; datos de prueba por tipo de unidad y dos usuarios por rol para la separación de funciones. AC-GEN-03 recoge el máximo rígido de puntos.
- VEH: AC-VEH-01 (DU-23 obligatorios, motor no aplica a remolcadas, sin hubodómetro, horómetro, motos y camionetas según P35, estado inicial según P4); 02 (placa normalizada y no reutilizable, motor único y editable, unicidad con bajas según P35); 03 (lectura confirmada por DU-16; lectura igual abierta); 05 (DU-16 y DU-18: ADF solicita, SUP o ADS autoriza, otro ADF no; autoaprobación del ADS pendiente de aclarar); 07 (5 estados e historial; reparto en AC-VEH-18); 09 (baja con motivo y fecha, DU-23); 13 (entrega, devolución e inspección inferiores se rechazan; mantenimiento tarde [SO] abierto, ya no se da por aceptado); 15 (modificación auditada por DU-19); 16 (siete tipos precargados); 17 (kg, MTOP solo donde aplica, DB-14 abierto). **Nuevos** AC-VEH-18 (cambio de estado, UC-ADF-12, DU-17 y DU-33) y AC-VEH-19 (horómetro, RF-VEH-17, reglas de P6 [SO] abiertas).
- ENG: AC-ENG-02 y 03 (parejas de DU-24, un remolcado por cabezal, volqueta sin enganche, camioneta con remolque abierta); 04, 06 y 12 (sin hubodómetro ni alerta de discrepancia, DU-25); 08 (auditoría por DU-19). **Nuevo** AC-ENG-13 (enganche sin validar baja, estado ni retención, RN-50, riesgo aceptado; efecto en la asignación según P54).
- DOC: AC-DOC-01 (COR en la precarga, certificado especial sin vencimiento, un solo tipo de autorización de cuenta propia); 04 (COR vencido no bloquea); 09 (COR aplicable por peso bruto de 3.500 kg o más, sustituye a la marca manual del certificado del MTOP).
- INS: AC-INS-03 (DU-27); 04 y 07 (DU-18 y DU-19).
- DRV: AC-DRV-01 (saldo inicial por encima de 30, según P52); 05 (DU-21); 06 (A, B, C, E y G); 07 (P48 respondida); 09 (tabla de DU-29 por capacidad de carga, sin "E cubre C", unidad sin fila rechazada, camioneta sin fila hasta P7); 10 (31 puntos se rechaza).
- ASG: AC-ASG-05 y 08 (DU-29, DU-16, DU-18); 13 (sin P63, sin unidad sin fila, sin hubodómetro, sin segundo remolcado; añade P4, P5 y P6); 17 (entrega y devolución confirman, DU-16).
- DSH: AC-DSH-01 (los tres indicadores de DU-20; N sin valor ni valor por defecto).
- USR: AC-USR-01 (12 caracteres, sin 2FA); 05 (DU-27); 07 (separación de funciones de RF-USR-09, por usuario y no por rol); 09 y 11 (un solo rol, roles fijos, auditoría); 10 (bloqueo, no retardo, con los valores que fije el usuario). **Nuevos** AC-USR-12 (excepción del ADS con motivo auditado) y AC-USR-13 (HTTPS y solo red interna, RF-USR-10).
- AUD: AC-AUD-01 y 02 (lista de DU-19 completa desde la Fase 3). INF: AC-INF-04 (diario, 30 días, otra máquina, RPO de 24 h, provisional; RTO abierto).

**Cuarta revisión (test-analyst, 2026-11-25): DU-34, DU-35 y subpreguntas de la tercera entrega**
- Convenciones: el máximo de 30 puntos es rígido y no configurable; el COR "aplica" y solo genera alerta (DU-35); la vigencia de 2 años del COR no se prueba como comportamiento (P30). Nueva convención "No definido (Pn)".
- AC-GEN-03: el máximo de 30 sale de lo configurable y un intento de cambiarlo se rechaza; sale también la vigencia del COR, porque su efecto no está definido (P30).
- AC-VEH-05: el caso del ADS pasa a probarse. ADS-1 que solicita y autoriza con motivo de excepción se acepta y se audita como excepción. Sin motivo, vacío o de solo espacios se rechaza, y el motivo de la corrección no sustituye al de la excepción. SUP-1 sobre ADS-1 es ordinario. ADF-2 sobre ADF-1 sigue rechazado. Quedan no definidos ADS-2 sobre ADS-1 (hallazgo nuevo) y el cambio de rol (P46).
- AC-USR-07 y AC-USR-12: la excepción del ADS cubre la corrección de kilometraje, con marca de excepción puesta por el servidor y autorizaciones simultáneas. El rol distinto solo se exige en la corrección. Quedan no definidos el cambio de rol (P46, en los dos sentidos) y la liberación (P10).
- AC-DOC-01, 04 y 09: el COR "aplica"; ausente o vencido solo genera alerta y no bloquea, también por la API. La vigencia de 2 años queda no definida (P30, opciones (a), (b) y (c)).
- AC-DRV-01 y 10: el máximo de 30 no es editable. Con otro saldo inicial queda no definido (P52).
- Marcados como "no definido": AC-VEH-09 y 16 (P35), AC-VEH-19 (P6 (4) y (5)), AC-DSH-01 (P33 (1) y (2); además, si una corrección cuenta como lectura en (c), hallazgo nuevo) y AC-INS-07 (P10).

**Criterios de esta tarea**
- **CA-1** (Requisitos de TASK-006, entrega 1): Dado `TASK-002.md`, cuando se revisan sus criterios de aceptación, entonces ninguno da por abierta una decisión que DU-11 a DU-33 ya tomaron ni da por aprobada una opción de una subpregunta que sigue abierta. Tipo: revisión documental.
- **CA-2**: Dados RF-USR-09, RF-USR-10, RF-VEH-17, UC-ADF-12 y RN-50, entonces cada uno tiene al menos un criterio Dado/Cuando/Entonces con casos negativos. Tipo: revisión documental.
- **CA-3**: Ningún criterio usa un número para un valor que el usuario no ha dado. Tipo: revisión documental.
- **CA-4** (tercera entrega de TASK-006, DU-34 y DU-35): Dado `TASK-002.md`, cuando se revisan sus criterios de aceptación, entonces:
  - ninguno deja pendiente la autoaprobación del ADS en la corrección de kilometraje;
  - ninguno trata el COR como bloqueante ni el máximo de 30 puntos como configurable;
  - cada subpregunta abierta de P6, P10, P30, P33, P35, P46 y P52 aparece como "no definido", sin opción aprobada.

  Tipo: revisión documental.
- Las incoherencias entre DU encontradas en esta revisión se listan en el informe de test-analyst para requirements-analyst; no se resuelven aquí.

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
_(technical-lead: ISSUE-NNN abiertos por esta tarea)_

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
| 2026-11-25 09:45 | — → PLANNED | creada |
| 2026-11-25 09:45 | PLANNED → IN_PROGRESS | iniciada |
| 2026-11-25 14:11 | especialistas [] → especialistas [test-analyst] | - |
| 2026-11-25 14:11 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-25 14:11 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-25 15:10 | IN_REVIEW → VERIFIED | evidencia comprobada por state.sh |
