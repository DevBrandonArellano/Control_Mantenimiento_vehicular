---
id: TASK-006
title: Registrar respuestas del usuario a las preguntas de la Fase 1 (lote 1)
kind: analysis
status: IN_REVIEW
risk: R2
milestone: MILESTONE-01
owner: requirements-analyst
specialists: test-analyst
depends_on: 
branch:
worktree:
integrated:
verified_at:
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

## Criterios de aceptación
_(test-analyst o technical-lead: escenarios Dado/Cuando/Entonces y casos límite)_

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
