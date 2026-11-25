---
id: TASK-002
title: Fase 1: análisis de requerimientos, reglas de negocio, casos de uso y criterios de aceptación
kind: analysis
status: VERIFIED
risk: R2
milestone: MILESTONE-01
owner: requirements-analyst
specialists: software-architect,test-analyst
depends_on: 
branch:
worktree:
integrated:
verified_at: 2026-11-25 02:42:41
blocked_from:
blocked_reason:
risks: 
created: 2026-11-16
updated: 2026-11-25
---

# TASK-002: Fase 1: análisis de requerimientos, reglas de negocio, casos de uso y criterios de aceptación

## Objetivo
Entregar en la sección Requisitos de esta tarea el análisis de requerimientos, los requerimientos funcionales y no funcionales, las reglas de negocio, los casos de uso por rol, los criterios de aceptación por módulo y la lista de requerimientos faltantes y preguntas al usuario (entregables 1 a 4 y 12 de la Fase 1).

## Justificación del riesgo
R2: análisis que abarca todos los módulos del producto y condiciona las fases siguientes; no cambia código.

## Requisitos

### 0. Convenciones de este análisis
- **Fuentes**. `SPEC §N` es la sección N de `docs/SPEC_ORIGINAL.md` (manda sobre `docs/PROJECT.md` salvo decisiones posteriores del usuario). `DU-N` es una decisión del usuario ya registrada:
  - DU-1 (2026-11-16): los camiones circulan por vías públicas y la documentación legal del vehículo para circular en Ecuador (matrícula, revisión técnica vehicular y SPPAT, que se paga con la matrícula; ver DU-7) entra al alcance (`PROJECT.md`, Restricciones). Corregido el 2026-11-24: la primera versión decía "SOAT o su denominación vigente".
  - DU-2: contexto Ecuador, es decir licencias ANT, cédula/RUC, zona horaria `America/Guayaquil`, USD e IVA (`PROJECT.md`, Restricciones).
  - DU-3: stack obligatorio Django + DRF, PostgreSQL, React + TypeScript + Vite + Tailwind, Docker Compose y servicio de tareas programadas (`SPEC §2`).
  - DU-4: C1 opción B, con auditoría mínima en la Fase 3 (`ROADMAP.md`, `CHANGE:roadmap-c1-c3`).
  - DU-5: C2 opción B, con el núcleo del motor de alertas en la Fase 4 y las alertas por kilometraje como primer uso.
  - DU-6: C3 opción A. El dashboard inicial de la Fase 3 lleva solo usuarios, vehículos y kilometraje, con los indicadores concretos sin definir.
  - DU-7 (2026-11-24, `CHANGE:docs-sppat-en-lugar-de-soat`): el seguro obligatorio es el SPPAT, la tasa que sustituyó al SOAT en 2015 y que se paga junto con la matrícula anual. No es un documento aparte: se controla a través de la matrícula. Responde P29.
  - DU-8 (2026-11-24, `CHANGE:p34-p18-docs-legales-offline`, parte documental): la documentación legal se construye en MILESTONE-05, junto a licencias. Un documento vencido genera alerta y **no bloquea** la asignación. Responde P31 y P34 y resuelve C20.
  - DU-9 (2026-11-24, `CHANGE:p34-p18-docs-legales-offline`, parte de conectividad): no hay versión para celular ni modo sin conexión. El sistema se usa en navegador dentro de la red de la empresa (on-premise) y todas las operaciones, incluidas las inspecciones, requieren conexión al servidor. Responde la parte de conectividad de P18 y resuelve C25.
  - DU-10 (2026-11-24, `CHANGE:flota-quito-remolques`):
    - Planta en Quito (DMQ): matrícula y revisión técnica ante la AMT.
    - Carga propia y ninguna peligrosa. Quedan fuera el transporte de mercancías peligrosas o combustible (NTE INEN 2266, licencia E1) y el título habilitante de transporte comercial. Nota del 2026-11-25 (TASK-007): la licencia E1 no figura en el art. 132 vigente del Reglamento de la Ley de Tránsito; hoy la categoría E cubre las mercancías peligrosas. El alcance no cambia.
    - Flota mixta: camiones rígidos, tractocamiones, semirremolques, remolques y volquetas. Cada unidad, motorizada o remolcada, es un registro propio con placa, peso bruto vehicular, configuración según la Tabla Nacional de Pesos y Dimensiones del MTOP, documentos, llantas, plan de mantenimiento e inspecciones. **Ampliada por DU-12** (2026-11-25): la lista de tipos incluye además motos y camionetas, y la configuración MTOP solo aplica a los tipos que la usan.
    - Tipos de unidad, categorías de licencia y tipos de documento son catálogos configurables con la normativa de Ecuador precargada (lista en `PROJECT.md`, Alcance).
    - Historial de enganche tractocamión ↔ semirremolque o remolque (desde, hasta y kilometraje del cabezal). El kilometraje de la unidad remolcada se deriva del cabezal mientras estuvo enganchada, o de su hubodómetro si lo tiene. **Precisada por DU-24** (2026-11-25): remolcan el tractocamión (a un semirremolque) y el camión rígido (a un remolque). **Cambiada por DU-25** (2026-11-25): el kilometraje de la unidad remolcada es siempre el derivado del cabezal; no se registran hubodómetros.
    - Categorías de licencia ANT precargadas C, E y G, con correspondencia configurable tipo de unidad y peso → categorías permitidas. Por conductor se registran la vigencia de la licencia (5 años) y sus puntos (30 iniciales), con alerta por umbral de puntos configurable. **Ampliada por DU-12**: las categorías precargadas pasan a ser A, B, C, E y G. **Precisada por DU-29 y DU-32** (2026-11-25): la correspondencia decide C o E por la capacidad de carga, no por el peso bruto vehicular, y el saldo de puntos nunca supera 30.
    - Responde en parte P2, P7, P19 y P30.
  - DU-11 a DU-19 (2026-11-25, todas con la aprobación `CHANGE:respuestas-lote1-flota-ampliada-roles`, que recoge las respuestas literales en `TASK-006`):
    - **DU-11** (C4): la fábrica de agentes sustituye al "único asistente arquitecto y desarrollador" de la `§1`. Resuelve C4.
    - **DU-12** (P2, cambia DU-10): el alcance pasa a ser el control y la gestión del mantenimiento de vehículos en general, no solo de una flota de carga.
      - Tipos de unidad del catálogo configurable: motos, camionetas, camiones (rígidos, en la terminología de DU-10), tractocamiones, semirremolques, remolques y volquetas.
      - Categorías de licencia ANT precargadas: **A, B, C, E y G** (DU-10 tenía solo C, E y G). La correspondencia tipo de unidad y peso → categorías sigue siendo configurable y su tabla inicial sigue en P7.
      - Los datos de carga y la configuración MTOP solo aplican a los tipos de unidad que los usan. Cuáles son, en P35.
      - Sigue una sola planta, en Quito, salvo que el usuario indique otra cosa.
      - El resto de DU-10 no cambia: enganches, kilometraje derivado, carga propia y no peligrosa, lista de documentos, vigencia de 5 años y 30 puntos.
      - Responde en parte P2: el volumen de unidades, conductores y usuarios sigue sin responder.
    - **DU-13** (P24) [R3]: los 5 roles fijos de `§11` (ADS, ADF, SUP, CON y GER). No hay roles ni permisos configurables (se descarta la opción (c) de P24). "El administrador del sistema manda": conserva el acceso completo de `§11`. Responde en parte P24. **Precisada por DU-28**: un solo rol por usuario.
    - **DU-14** (P25) [R3]:
      - Usuarios locales con contraseña robusta, de al menos 12 caracteres. Sin directorio corporativo.
      - **Sin segundo factor de autenticación (2FA)**, por decisión expresa del usuario. La recomendación de este análisis era 2FA obligatorio para el ADS; el usuario la descartó.
      - Acceso solo desde la red interna; sin acceso remoto.
      - HTTPS con certificado interno.
      - Bloqueo temporal de la cuenta tras intentos fallidos. El número de intentos y la duración del bloqueo siguen sin fijar.
      - Responde en parte P25.
    - **DU-15** (P28, solo respaldo; **provisional hasta que lo confirme TI**): respaldo diario, retención de 30 días, copia en otra máquina y RPO máximo de 24 h. Responde en parte P28.
    - **DU-16** (P5) [SO]: toda captura de kilometraje (registro manual, entrega, devolución, inspección y mantenimiento) confirma el kilometraje si no es inferior al último valor confirmado (opción (b) de P5). La corrección a la baja la solicita el ADF y la autoriza un rol distinto del solicitante (SUP o ADS), con motivo obligatorio y auditoría. Las subpreguntas de P5 siguen abiertas. Responde en parte P5 y resuelve en parte C21. **Precisada por DU-34**: el rol distinto del solicitante se exige salvo al ADS, que puede solicitar y autorizar él mismo la corrección con motivo auditado.
    - **DU-17** (P4) [SO]: "Asignado" se deriva de la asignación activa. "En mantenimiento", "Fuera de servicio" y "Suspendido por seguridad" los pone una persona con motivo; "Fuera de servicio" y "Suspendido por seguridad" solo los cambian el ADF y el SUP (opción (b) de P4). Responde en parte P4 y resuelve C8. **Precisada por DU-33**: el ADS también puede cambiar esos dos estados.
    - **DU-18** (P46) [SO][R3]: quien solicita una operación crítica no la autoriza, **salvo el ADS, que puede saltarse la regla dejando un motivo auditado** (opción (c) de P46). Responde P46 y resuelve C14. **Precisada por DU-34**: la excepción aplica también a la corrección de kilometraje a la baja. **Precisada por DU-36**: la excepción solo vale si el usuario era ADS al solicitar y al autorizar; un ADS distinto del solicitante autoriza de forma ordinaria.
    - **DU-19** (P26) [R3]: se audita lo que nombra la especificación (RF-AUD-02) más toda alta, modificación y anulación de usuarios, roles, vehículos, kilometraje y enganches, y todo cambio de configuración, ampliado en cada fase (opción (b) de P26). La retención y la consulta se deciden en la Fase 7. Responde en parte P26. **Ampliada por DU-39**: las lecturas de horas de las unidades motorizadas se auditan igual que el kilometraje.
  - DU-20 a DU-33 (2026-11-25, todas con la aprobación `CHANGE:respuestas-lotes-2-4-normativa`, que recoge las respuestas literales en `TASK-006`; la normativa sale del informe de TASK-007 en `project-management/reports/TASK-007/`, con fuentes consultadas el 2026-11-25):
    - **DU-20** (P33): el dashboard inicial de la Fase 3 lleva (a) vehículos por estado, desglosado por tipo de unidad; (c) vehículos sin lectura de kilometraje en N días; y (d) kilometraje recorrido por vehículo en el período. No lleva (b), usuarios activos por rol. ~~El valor de N sigue sin respuesta y no tiene valor por defecto.~~ Responde en parte P33 y C3. **Precisada por DU-38**: N = 15 días, configurable.
    - **DU-21** (P32) [R3]: opción (b) desde ya (mínimo de datos, acceso por rol, retención limitada y ningún dato personal en los logs) y opción (a) antes de la Fase 5 (revisión del área legal). Responde P32.
    - **DU-22** (P6): horómetro opcional por vehículo, como lectura paralela al kilometraje (opción (b)). Responde P6. **Precisada por DU-39**: solo las unidades motorizadas tienen horómetro, y sus lecturas de horas se auditan igual que el kilometraje.
    - **DU-23** (P35):
      - Código interno, placa y chasis son únicos y obligatorios.
      - El número de motor es único y editable, y no aplica a las unidades remolcadas.
      - La placa se compara normalizada y no se reutiliza tras la baja.
      - Capacidad de carga y peso bruto vehicular en kg.
      - Baja lógica con motivo y fecha.
      - Responde en parte P35 y resuelve C24. Siguen abiertos el código MTOP de las unidades articuladas (DB-14) y lo que se lista en P35.
      - **Precisada por DU-37**: fechas admitidas en la baja y rechazo de la baja de una unidad en uso.
    - **DU-24** (P55): un solo remolcado por cabezal. Remolcan el tractocamión (a un semirremolque) y el camión rígido (a un remolque). Sin reglas de enganche para las volquetas (opción (b)). Responde en parte P55: sigue abierta la camioneta con remolque.
    - **DU-25** (P57) [SO]: el kilometraje de una unidad remolcada es **siempre el derivado del cabezal** (opción (b)): sin hubodómetro y sin alerta de discrepancia. Cambia DU-10, que admitía el hubodómetro. Quedan sin objeto las subpreguntas de hubodómetro de P57 (precedencia, discrepancia y E5) y la parte de hubodómetros de DB-12. Responde en parte P57.
    - **DU-26** (P63) [SO]: el enganche **se permite siempre**, y la condición de las unidades se valida solo al asignar (opción (c); el efecto sobre la asignación sigue en P54). **Riesgo aceptado por el usuario**: el análisis recomendaba rechazar al menos las unidades dadas de baja y advertía de que con (c) el sistema puede registrar como enganchada una unidad que no puede circular; el usuario eligió (c). Responde P63.
    - **DU-27** (P48) [R3]: equipo compartido con inicio de sesión por persona y caducidad corta (opción (b)). El tiempo concreto sigue en P25. Responde P48.
    - **DU-28** (P24, corrige el lote 1) [R3]: **un solo rol por usuario** (opción (a)). Responde otra parte de P24.
    - **DU-29** (P7) [SO]:
      - Si el tipo o la capacidad de carga de una unidad no tienen fila aplicable en la correspondencia, **se rechaza la asignación** hasta que el ADS configure la fila.
      - Correspondencia inicial (Reglamento de la Ley de Tránsito, art. 132, según TASK-007): la licencia C o E de un camión rígido se decide por la **capacidad de carga**, no por el peso bruto vehicular. C hasta 3.500 kg inclusive; E desde 3.501 kg, es decir, toda capacidad superior a 3.500 kg (el Reglamento dice "desde 3,6 t"; el tramo entre 3,5 y 3,6 t se trata como E por decisión del usuario). Tractocamión y volqueta, siempre E. Moto, A (A1 si es comercial). Camioneta, B o C. Maquinaria, G.
      - No se precarga ninguna equivalencia "E cubre C".
      - Responde en parte P7 y resuelve C30 en lo que toca a C y E; la camioneta (B o C) sigue abierta.
    - **DU-30** (P62): el equipo consulta las fuentes oficiales y el usuario valida (opción (b)); TASK-007 entregó la consulta.
      - Validado por el usuario: licencia C/E por capacidad de carga (DU-29), COR (DU-31) y tope de puntos (DU-32).
      - **Sin validar**: el peso exacto frente a la ANT, si E habilita lo de C, la póliza de responsabilidad civil de cuenta propia, la versión vigente de la Tabla Nacional de Pesos y Dimensiones y el nombre actual del ministerio de transporte (antes MTOP).
      - **Sin respuesta, con el área legal como responsable**: si los camiones circulan fuera del Distrito Metropolitano de Quito, que decide si la autorización de cuenta propia la emite la ANT o el Municipio.
      - Responde en parte P62.
    - **DU-31** (documentación, de TASK-007): se añade a la precarga el **Certificado de Operación Regular (COR)**, documento de unidad con vigencia de 2 años, que aplica a las unidades motorizadas y remolcadas de 3.500 kg o más de peso bruto vehicular (Acuerdo Ministerial 028-2022, art. 11, según TASK-007); su falta o vencimiento genera alerta y no bloquea la asignación (DU-8, **precisada por DU-35**; hasta el 2026-11-25 decía "obligatorio para"). El certificado especial de un solo viaje sale de la precarga como documento que vence y queda como dato opcional sin vencimiento. Sustituye al "certificado de operación del MTOP solo si la unidad o la carga excede la Tabla" de DU-10. Responde en parte P30.
    - **DU-32** (puntos de licencia): 30 puntos como **máximo rígido** del saldo y 5 años de vigencia de la licencia. **A verificar**: el art. 98 de la Ley de Tránsito (2 puntos extra por año sin sanción) puede no coincidir con ese máximo. Responde la subpregunta del máximo de P52.
    - **DU-33** (C29) [SO]: el ADS **también puede** poner y quitar "Fuera de servicio" y "Suspendido por seguridad", con motivo y auditoría. Precisa DU-17 y resuelve C29.
  - DU-34 y DU-35 (2026-11-25, con la aprobación `CHANGE:respuestas-lote5-ads-km-cor`, que recoge las respuestas literales en `APPROVALS.md`):
    - **DU-34** (P5 y P46) [SO][R3]: el ADS **puede solicitar y autorizar él mismo** una corrección de kilometraje a la baja, dejando un motivo que queda auditado. La excepción de DU-18 (P46) aplica también a la corrección de kilometraje. Resuelve la contradicción entre DU-16 y RF-USR-09 ("un rol distinto del solicitante") y DU-18 y RF-VEH-08 (excepción del ADS) que señaló la tercera revisión de test-analyst: el rol distinto del solicitante se exige **salvo al ADS con motivo auditado**. Un ADF sigue sin poder autorizar la corrección que solicitó otro ADF. Precisa DU-16 y DU-18. **Precisada por DU-36**: "el ADS" es el propio solicitante, que debe ser ADS al solicitar y al autorizar; otro ADS autoriza de forma ordinaria.
    - **DU-35** (documentación) [SO]: un COR ausente o vencido **solo genera alerta y no bloquea** la asignación, como el resto de documentos legales (DU-8). Donde DU-31 y las reglas del COR decían "obligatorio", se lee "aplica, y su falta o vencimiento genera alerta". Precisa DU-31.
  - DU-36 a DU-39 (2026-11-25, con la aprobación `CHANGE:respuestas-lote6-fase3`, que recoge las respuestas literales en `APPROVALS.md`):
    - **DU-36** (P46) [SO][R3]:
      - La excepción del ADS (DU-18, DU-34) solo vale si el usuario **era ADS tanto al solicitar como al autorizar** (opción (b) de la subpregunta de P46). Un cambio de rol posterior no la habilita: ni el usuario que solicitó con otro rol y después pasó a ADS, ni el ADS que solicitó y después dejó de serlo, pueden autorizar su propia solicitud.
      - Que un ADS-2 autorice lo que solicitó un ADS-1 es una **autorización ordinaria**, no una excepción: se acepta sin motivo de excepción y no se marca como excepción en la auditoría. En la corrección de kilometraje, la regla del rol distinto (DU-16) no impide que un ADS autorice la solicitud de otro ADS.
      - Resuelve la subpregunta de P46 (cambio de rol) y el caso ADS-2 sobre ADS-1 que la cuarta revisión de test-analyst dejó sin definir. Precisa DU-18 y DU-34.
    - **DU-37** (P35) [SO]:
      - La fecha de baja no puede ser futura ni anterior a la fecha de adquisición de la unidad; una baja con una de esas fechas se rechaza.
      - Se rechaza la baja de una unidad con una asignación activa o con un enganche abierto, como cabezal o como remolcado: antes hay que cerrar la asignación y registrar el desenganche.
      - Sigue abierto el cambio de motorizado a remolcado, o al revés, de un tipo que ya tiene unidades. Tampoco se decide si la fecha de baja puede ser anterior a la última lectura, asignación o enganche de la unidad: la recomendación lo incluía y la respuesta solo nombra la adquisición.
      - Responde en parte P35. Precisa DU-23.
    - **DU-38** (P33): **N = 15 días**, configurable. Es el valor precargado de (c) en el dashboard inicial. Siguen abiertos el límite exacto de los N días, la definición de "kilometraje recorrido en el período" en (d) y si la aprobación de una corrección cuenta como lectura en (c). También el período de (d) y si entran las unidades remolcadas y las dadas de baja. Responde en parte P33. Precisa DU-20.
    - **DU-39** (P6) [SO]:
      - Las unidades remolcadas **no tienen horómetro**: solo puede tenerlo una unidad motorizada.
      - Las lecturas de horas de las unidades motorizadas **se auditan igual que el kilometraje**: alta, modificación, corrección y anulación (DU-19).
      - Responde las subpreguntas (4) y (5) de P6. Siguen abiertas la (1) a la (3): en qué capturas se registran horas, si se rechaza una lectura inferior y cómo se corrige, y cómo se registra la sustitución del horómetro. Precisa DU-22 y amplía DU-19.
- **Prefijos**: `RF-<MÓDULO>-NN` (funcional) · `RNF-NN` (no funcional) · `RN-NN` (regla de negocio) · `UC-<ROL>-NN` (caso de uso) · `C-N` o `CN` (conflicto) · `PN` (pregunta; P1 a P28 vienen del análisis previo, P29 a P50 de la primera versión de este análisis, P51 a P62 de la corrección del 2026-11-24 y P63 de la segunda corrección del mismo día; ninguna cambia de número. Las dudas que abren las respuestas del 2026-11-25 se añaden como subpreguntas de su P, sin números nuevos) · `DB-N` (pregunta surgida del diseño de datos de TASK-004, en `docs/database/open-questions.md`; su texto vive en la P equivalente de la sección 7, que es la fuente única, ver 7.3) · `SUP-NN` (supuesto) · `AC-<MÓDULO>-NN` (criterio de aceptación). Una pregunta respondida no se borra: se marca **RESPONDIDA** con su DU y su CHANGE.
- **Unidad y vehículo**: por DU-10 y DU-12, "unidad" designa cualquier registro de la flota, motorizado (moto, camioneta, camión rígido, tractocamión, volqueta) o remolcado (semirremolque, remolque). En este documento "vehículo" equivale a "unidad", salvo que se diga "unidad motorizada", "cabezal" (unidad tractora) o "unidad remolcada". Donde un requisito conserva la palabra "camión" de la especificación, se lee "unidad" (DU-12).
- **Módulos**:
  - VEH: vehículos (unidades) y kilometraje
  - ENG: enganche de unidades remolcadas y kilometraje derivado
  - DOC: documentación legal de la empresa y de las unidades
  - MNT: mantenimiento
  - TIR: llantas
  - INS: inspecciones y novedades
  - DRV: conductores y licencias
  - ASG: asignaciones
  - ALR: alertas y notificaciones
  - DSH: dashboard y reportes
  - USR: usuarios, roles y permisos
  - AUD: auditoría
  - INF: infraestructura y respaldo
  - UI: interfaz transversal
- **Roles** (`SPEC §11`):
  - ADS: Administrador del sistema
  - ADF: Administrador de flota
  - SUP: Supervisor
  - CON: Conductor
  - GER: Gerencia
- **Marcas**:
  - **[SO]**: la regla o el requisito afecta a la seguridad operativa (`SPEC §17.1`). Si depende de una pregunta abierta, no se implementa hasta que el usuario responda.
  - **[R3]**: toca autenticación, autorización, datos personales, infraestructura o secretos (`security-policy.md`).
  - **[DP]**: trata datos personales (subconjunto de [R3]); se usa sobre todo en los criterios de aceptación.
  - **SUPUESTO (pendiente de confirmar)**: decisión provisional para poder avanzar. Nunca se usa en reglas [SO].
  - **a verificar**: normativa o hecho externo que no he podido comprobar. No se afirma como hecho.
- **Valores de ejemplo**: 10.000 km, 5.000 km, 40.000 km, 75 %, 90 %, 6/3/1 meses, "cuatro llantas" y "120.000 km" son ilustrativos o valores iniciales configurables (`SPEC §4`, `§5`, `§7`, `§17.3`, `§17.4`). Ningún requisito de este documento los fija como definitivos. Los valores de DU-10 y DU-12 (tipos de unidad, categorías A, B, C, E y G, 5 años de vigencia, 30 puntos iniciales y la lista de documentos) no son ejemplos: son valores **precargados** por decisión del usuario, editables desde los catálogos. Los 12 caracteres mínimos de contraseña (DU-14) y los valores de respaldo de DU-15 (diario, 30 días, RPO de 24 h) tampoco son ejemplos; los de DU-15 son provisionales hasta que los confirme TI. Tampoco lo son el límite de 3.500 kg de capacidad de carga entre C y E (DU-29) ni los 2 años y los 3.500 kg de peso bruto vehicular del COR (DU-31), que se precargan y se editan desde los catálogos. El máximo de 30 puntos (DU-32) tampoco es un ejemplo, pero es un **máximo rígido**: no se presenta como editable desde los catálogos. Si debe seguir al saldo inicial cuando el ADS cambie este último sigue abierto en P52 (corregido el 2026-11-25; antes decía que el máximo también se editaba).
- **Normativa (DU-10, DU-30, `PROJECT.md` Restricciones)**: TASK-007 consultó las fuentes oficiales el 2026-11-25 y el usuario validó la licencia C/E por capacidad de carga, el COR y el tope de puntos (DU-30). TASK-007 informa además, sin validación del usuario, que la revisión técnica es anual y que semirremolques y remolques la pasan por separado con su propio adhesivo (Resolución 025-DIR-2019-ANT), y que la Tabla vigente es el Acuerdo Ministerial 028-2022. Siguen **a verificar** los puntos sin validar de DU-30. Ningún requisito de este documento afirma como hecho lo que está a verificar (P62).
- **Fuera de alcance de esta tarea**: arquitectura, contrato de API, modelo de datos (TASK-001, TASK-004), diseño de interfaz y casos de prueba detallados. Cuando un requisito o una pregunta condiciona el modelo entidad-relación, se indica "afecta a TASK-004".
- **Fuera del alcance del producto por decisión del usuario**: versión para celular y modo sin conexión (DU-9); transporte de mercancías peligrosas o combustible y su documentación, y título habilitante de transporte comercial (DU-10); WhatsApp en la primera versión (`PROJECT.md`, Excluido); segundo factor de autenticación (2FA), directorio corporativo y acceso desde fuera de la red interna (DU-14); roles y permisos configurables (DU-13) y varios roles por usuario (DU-28); hubodómetro en las unidades remolcadas (DU-25); doble remolque (DU-24).

### 1. Análisis de requerimientos (lectura crítica por módulo)

#### 1.1 Vehículos y kilometraje (`SPEC §3`)
- **Qué pide**:
  - Ficha por camión con 12 datos: código interno, placa, marca, modelo, año, chasis, motor, kilometraje actual, fecha de adquisición, capacidad de carga, combustible y estado.
  - 5 estados: Disponible, Asignado, En mantenimiento, Fuera de servicio y Suspendido por seguridad.
  - Historial completo por vehículo.
  - Historial de kilometraje: anterior, nuevo, fecha, usuario y observaciones.
  - Prohibición de registrar un kilometraje inferior al último confirmado, salvo procedimiento autorizado y auditado.
- **Qué supone sin decirlo**:
  - Que hay un único odómetro fiable por camión.
  - Que "kilometraje actual" coincide siempre con el último registro confirmado.
  - Que los estados cambian de algún modo, manual o automático, sin decir cómo.
  - Que placa, código, chasis y motor identifican al camión sin repetirse.
- **Qué falta**:
  - ~~Definición de kilometraje "confirmado", sus fuentes (registro manual, asignación, inspección, mantenimiento) y quién autoriza la corrección a la baja (P5)~~: **RESPONDIDA en parte** por DU-16 (toda captura confirma si no es inferior; la corrección la solicita el ADF y la autoriza el SUP o el ADS) y DU-34 (el ADS puede solicitar y autorizar la suya con motivo auditado). Siguen abiertas las subpreguntas de P5.
  - ~~Transiciones de estado, quién las ejecuta y cuáles son automáticas (P4)~~: **RESPONDIDA en parte** por DU-17 ("Asignado" derivado; el resto manuales con motivo). Siguen abiertos el estado inicial, quién pone y quita "En mantenimiento" y cómo se vuelve a "Disponible" (P4). ~~Si el ADS cambia "Fuera de servicio" y "Suspendido por seguridad" (C29)~~: **RESPONDIDA** por DU-33 (sí, con motivo).
  - Si los estados "En mantenimiento" y "Suspendido por seguridad" permiten asignar (P3).
  - ~~Horómetro (P6)~~: **RESPONDIDA** por DU-22 (opcional por vehículo, lectura paralela) y DU-39 (solo unidades motorizadas; lecturas auditadas como el kilometraje). Siguen abiertas sus reglas de captura, rechazo y corrección, y la sustitución del horómetro (subpreguntas (1) a (3) de P6).
  - Categoría de licencia que exige cada vehículo, sin campo en `§3`. DU-10 la resuelve en parte con una correspondencia configurable; DU-29 fija que decide la capacidad de carga y da la tabla inicial salvo la camioneta y las subpreguntas que siguen en P7.
  - ~~Unidad del peso y de la capacidad de carga, unicidad y normalización de los identificadores y baja del vehículo (P35)~~: **RESPONDIDA** por DU-23 (kg; código, placa y chasis únicos y obligatorios; motor único y editable; placa normalizada y no reutilizable; baja lógica) y DU-37 (fecha de baja no futura ni anterior a la adquisición; sin baja con asignación activa o enganche abierto). Siguen en P35 los datos que aplican a las remolcadas además del motor (C26), el ámbito de la unicidad del código y del motor, el código MTOP de las articuladas (DB-14), la baja con fecha anterior al último hecho registrado y el cambio de motorizado a remolcado de un tipo en uso.
  - Configuración de ejes y posiciones para las llantas; DU-10 aporta la configuración MTOP por unidad (P13).
  - Tipo de unidad: resuelto en parte por DU-10 (catálogo de tipos) y DU-12 (motos y camionetas). Falta el volumen y si hay maquinaria o montacargas, que la categoría G precargada sugiere y que la lista de DU-12 no nombra (P2).
  - Qué datos de `§3` y de DU-10 aplican a motos y camionetas: capacidad de carga, configuración MTOP y peso bruto (DU-12, P35).
  - Kilometraje de las unidades remolcadas: siempre derivado del enganche (DU-25, que retira el hubodómetro de DU-10), con reglas de corrección y de registro por definir (P57). Ver 1.15.

#### 1.2 Documentación legal de la empresa y de las unidades (DU-1, DU-7, DU-8, DU-10; enlaza con `SPEC §6` "Documentación del vehículo" y `SPEC §9` "Documentación pendiente")
- **Qué pide**:
  - Un catálogo configurable de tipos de documento: nivel (empresa o unidad), tipos de unidad a los que aplica, si vence, antelación de las alertas y adjunto (DU-10).
  - Lista precargada (DU-10): a nivel de empresa, la autorización de operación de la ANT para transporte por cuenta propia (vigencia 10 años, renovable); a nivel de unidad, la habilitación del vehículo en esa autorización, la póliza de responsabilidad civil, la matrícula anual ante la AMT (incluye el SPPAT, DU-7), la revisión técnica vehicular ante la AMT y el certificado de operación del MTOP solo si la unidad o la carga excede la Tabla Nacional de Pesos y Dimensiones. **Cambiada por DU-31** (2026-11-25): ese certificado especial, de un solo viaje, sale de la precarga de documentos que vencen y queda como dato opcional sin vencimiento; entra el Certificado de Operación Regular (COR), de 2 años, que aplica a las unidades de 3.500 kg o más de peso bruto vehicular; su falta o vencimiento genera alerta y no bloquea la asignación (DU-35).
  - Las fechas de vencimiento se registran desde cada documento; el sistema no calcula el calendario de la AMT, que cambia por resolución (`PROJECT.md`, Alcance).
  - Un documento vencido solo genera alerta; no bloquea la asignación (DU-8). Se construye en MILESTONE-05 (DU-8).
- **Qué supone**: que cada documento que vence tiene una fecha de vencimiento y que su vencimiento es un evento de alerta; que la alerta de un documento de empresa no se refiere a ninguna unidad (C27).
- **Qué falta**:
  - ~~Denominación vigente del seguro obligatorio (P29)~~: **RESPONDIDA** por DU-7 (SPPAT, incluido en la matrícula).
  - Campos de cada documento, valor de la antelación, adjuntos e historial de renovaciones (P30).
  - ~~Cuándo es exigible el certificado de operación del MTOP a una unidad concreta (P30)~~: **RESPONDIDA** por DU-31 (el COR aplica con 3.500 kg o más de peso bruto vehicular; su falta o vencimiento solo genera alerta, DU-35).
  - Si la autorización de cuenta propia la emite la ANT o el Municipio, según si los camiones salen del Distrito Metropolitano de Quito: sin respuesta, responsable el área legal (DU-30, P62). No cambia el modelo: es el mismo tipo de documento de empresa.
  - ~~Si un documento vencido bloquea la asignación (P31)~~: **RESPONDIDA** por DU-8 (solo alerta).
  - ~~En qué fase se construye (C20, P34)~~: **RESPONDIDA** por DU-8 (MILESTONE-05).
  - Si un seguro privado de flota se controla como documento aparte (P61).
  - La periodicidad de la revisión técnica de los vehículos de carga y si la AMT revisa los semirremolques por separado: TASK-007 informa revisión anual y revisión propia de semirremolques y remolques (Resolución 025-DIR-2019-ANT), sin validación del usuario (DU-30). No afectan al modelo porque las fechas se registran desde cada documento.

#### 1.3 Mantenimiento preventivo y correctivo (`SPEC §4`, módulo prioritario)
- **Qué pide**:
  - Registro de cualquier tipo de mantenimiento: 10 tipos iniciales y 16 datos por registro.
  - Consulta de históricos y de garantías vigentes.
  - Planes configurables por vehículo o por modelo.
  - Cálculo automático del kilometraje restante.
  - Alertas de mantenimiento próximo, pendiente y vencido.
  - Ningún valor fijo común a todos los vehículos.
- **Qué supone**:
  - Que los planes son por kilometraje (todos los ejemplos lo son).
  - Que existe una noción de "modelo" con la que agrupar vehículos.
  - Que el costo total es la suma de mano de obra y repuestos.
  - Que el mantenimiento es un hecho ya realizado (solo hay "fecha de realización").
- **Qué falta**:
  - Planes por tiempo u horas y precedencia entre plan por vehículo y plan por modelo (P8).
  - Qué distingue próximo, pendiente y vencido, y si un vencido bloquea la asignación [SO] (P9).
  - Flujo de estados de la orden (programado, en curso, finalizado), catálogos de talleres, técnicos y repuestos e inventario (P11).
  - Cómo se distingue un preventivo de un correctivo (P11).
  - Garantía por fecha o por kilometraje, IVA y adjuntos (P12).
  - Punto de partida del cálculo cuando el vehículo no tiene un mantenimiento previo del tipo del plan (P41).
  - Cómo se ubican en el calendario (`SPEC §14`) planes que solo tienen kilometraje (P37).
  - Si un defecto de inspección o una novedad origina un mantenimiento correctivo (P36).
  - Relación con el estado "En mantenimiento" (C9).
  - Si se admite registrar un mantenimiento con fecha futura (P11).
  - Datos del taller o proveedor, incluido su RUC (DU-2, P11).
  - Las unidades remolcadas tienen plan propio y calculan con su kilometraje derivado (DU-10, P57).

#### 1.4 Llantas (`SPEC §5`)
- **Qué pide**:
  - Control independiente de cada llanta, con 12 datos.
  - Cálculo del kilometraje de retiro estimado, de la vida consumida y restante, del porcentaje de desgaste y del kilometraje de reemplazo.
  - Alertas a porcentajes configurables (75 %, 90 % y límite, como valores iniciales).
  - Rotaciones, cambios de posición, reparaciones y retiros con historial completo.
  - Aviso de que la vida útil por kilometraje es una estimación que no reemplaza la inspección física.
- **Qué supone**:
  - Que la llanta permanece montada en un solo camión. La fórmula del ejemplo (kilometraje de instalación + vida útil) solo vale para una única instalación.
  - Que el kilometraje del vehículo es fiable.
- **Qué falta**:
  - Esquema de posiciones por configuración de ejes y gestión de llantas de repuesto y en bodega (P13).
  - Cómo se acumula la vida útil si la llanta pasa a otro camión o se retira y se reinstala (P14).
  - Reencauche, profundidad de labrado y si alcanzar el límite bloquea algo [SO] (P14).
  - Si la vida útil se fija por llanta o por modelo de llanta, y unicidad del número de serie (P14).
  - Relación con el tipo de mantenimiento "Cambio de llantas" para no registrar dos veces (C10).
  - Qué rol gestiona las llantas (P24).
  - Las llantas de las unidades remolcadas consumen vida útil con el kilometraje derivado del remolcado (DU-10, P57); sus posiciones dependen de la configuración MTOP de la unidad (P13).

#### 1.5 Inspección semanal (`SPEC §6`)
- **Qué pide**:
  - Protocolo visual semanal con plantilla configurable sin tocar código, con 4 bloques sugeridos.
  - 4 resultados por elemento: Correcto, Observación, Defectuoso y No aplica.
  - Comentarios, fotografías, fecha y hora, kilometraje y conductor responsable.
  - 6 reglas, entre ellas que la inspección finalizada no se modifica sin autorización y que la condición crítica debe poder bloquear la asignación.
- **Qué supone**:
  - Que conductor y camión forman una pareja estable.
  - Que hay conectividad donde se inspecciona. DU-9 lo confirma como requisito: la inspección requiere conexión al servidor y no hay modo sin conexión.
  - Que la criticidad es evidente.
  - Que se inspecciona desde un teléfono o una tableta (`§14`). DU-9 excluye la versión para celular; el equipo concreto está por decidir (P58, C25).
- **Qué falta**:
  - Quién inspecciona: "cada conductor" frente a "cada camión" (P15, C6). Si los vehículos fuera de servicio o dados de baja deben inspección (P15).
  - Si las unidades remolcadas tienen inspección semanal propia [SO] (P56).
  - Semana calendario o ventana móvil (P16).
  - Qué es "crítico" y si el bloqueo es automático o lo decide el Supervisor [SO] (P10).
  - Significado de "inspección crítica pendiente" y si la falta de inspección bloquea [SO] (P17).
  - Fotos obligatorias y versionado de plantillas (P18; la conectividad la decidió DU-9).
  - Formatos, tamaño, volumen y retención de las fotos (P59).
  - ~~Si el kilometraje de la inspección actualiza el del vehículo (P5)~~: **RESPONDIDA** por DU-16 (confirma si no es inferior al último).
  - Si motos y camionetas deben la misma inspección semanal y con qué plantilla (DU-12, P15, P18).
  - Vínculo de un defecto con un mantenimiento correctivo (P36).
  - Qué son las "novedades" que el conductor reporta y el Supervisor gestiona (P21, C15).
  - Qué rol edita la plantilla (P24).
  - Desde qué equipo se inspecciona (P58). ~~Si ese equipo es compartido por varios conductores (P48)~~: **RESPONDIDA** por DU-27 (compartido, con sesión por persona y caducidad corta).

#### 1.6 Conductores y licencias (`SPEC §7`)
- **Qué pide**:
  - 11 datos del conductor.
  - Alertas de licencia a 6, 3 y 1 mes y al vencer, configurables.
  - Prohibición de asignar con licencia vencida o sin la categoría del vehículo.
  - Historial de licencias renovadas.
- **Qué supone**: una sola licencia por conductor ("tipo de licencia" en singular) y que la categoría exigida se deduce del vehículo.
- **Qué añaden DU-10 y DU-12**:
  - Catálogo configurable de categorías de licencia ANT, precargado con C (livianos hasta 3,5 t), E (pesados de más de 3,5 t con o sin remolque, tráileres y volquetas) y G (maquinaria pesada y montacargas) por DU-10, más A y B por DU-12. El usuario no ha dado la descripción de A y B; su alcance ante la ANT está **a verificar** (P62), igual que el solape entre B y la descripción "livianos hasta 3,5 t" de C (C30, P7).
  - **Qué añade DU-29** (2026-11-25): C y E se separan por la capacidad de carga (C hasta 3.500 kg inclusive; E por encima), no por el peso; tractocamión y volqueta, E; moto, A (A1 si es comercial); camioneta, B o C; maquinaria, G; sin equivalencia "E cubre C". TASK-007 da las descripciones del art. 132 vigente (A: motocicletas; B: automóviles y camionetas; A1: motos comerciales), que el usuario no ha validado como texto del catálogo. C30 queda resuelto en C y E y abierto en la camioneta.
  - Correspondencia configurable tipo de unidad y capacidad de carga → categorías permitidas (DU-29; antes "y peso").
  - Vigencia de la licencia (5 años) y puntos (30 iniciales y como máximo, DU-32) por conductor, con alerta por umbral de puntos configurable.
- **Qué falta**:
  - Si el conductor es usuario del sistema, si puede tener varias licencias o categorías y valores de "estado laboral" (P19).
  - Cómo se usa la vigencia de 5 años: si el vencimiento se copia de la licencia, se propone o se valida (P19).
  - ~~Tabla de correspondencia vigente entre categoría, tipo de unidad y peso (P7)~~: **RESPONDIDA en parte** por DU-29. Siguen la camioneta (B o C), la A1 de las motos comerciales, la fila de maquinaria si existe el tipo (P2) y qué categoría exige una combinación cabezal + remolcado (P53).
  - Cómo y con qué fuente se registran los puntos, y qué significa "bajar del umbral" (P52). El máximo del saldo lo fija DU-32 (30).
  - Si unos puntos bajos o agotados bloquean la asignación [SO] (P51).
  - Tipos de identificación: cédula, pasaporte o extranjeros (DU-2, P19). El RUC de DU-2 no aplica a conductores, sino a talleres y proveedores (P11).
  - Si "vence el día D" es válido durante todo el día D (P60).
  - Tratamiento de datos personales conforme a la Ley Orgánica de Protección de Datos Personales de Ecuador, con aplicabilidad y obligaciones **a verificar** (P32) [R3]. ~~Quién define los requisitos~~: **RESPONDIDA** por DU-21 (buenas prácticas desde ya; revisión del área legal antes de la Fase 5).
  - Qué pasa si la licencia vence durante una asignación activa [SO] (P44).

#### 1.7 Asignación y uso (`SPEC §8`)
- **Qué pide**:
  - 11 datos por asignación.
  - Proceso de entrega (condición física y kilometraje) y de recepción (nueva revisión y novedades).
  - 6 reglas.
  - Consulta de quién usó un camión en una fecha.
- **Qué supone**: un flujo lineal (se asigna, se entrega y se devuelve) con un único autorizador.
- **Qué falta**:
  - Qué es una asignación "incompatible", si hay asignaciones futuras y cuál es el flujo completo (P20) [SO]. ~~Si quien crea puede autorizar (P46)~~: **RESPONDIDA** por DU-18 (no, salvo el ADS con motivo auditado).
  - Qué estados del vehículo permiten asignar (P3) [SO].
  - Si bloquea un mantenimiento vencido (P9) [SO]. Un documento vencido no bloquea (DU-8).
  - Qué se asigna cuando el cabezal lleva una unidad remolcada: solo el cabezal o la combinación, y qué categoría exige (P53) [SO]; si la condición del remolcado afecta al cabezal (P54) [SO], que con DU-26 es el único punto donde se valida esa condición; ~~cuántos remolcados puede llevar un cabezal (P55)~~: **RESPONDIDA** por DU-24 (uno) (C28).
  - Unidad del nivel de combustible (P21).
  - Estructura de la "condición física" y si reutiliza la plantilla de inspección (P38).
  - Devolución tardía o no registrada, y quién registra la devolución si el conductor no puede (P45).
  - Kilometraje final menor que el inicial: es imposible con el mismo odómetro, así que se rechaza como integridad física de la asignación (RN-41). El caso del odómetro sustituido durante la asignación queda en P45.
  - ~~Si el kilometraje final alimenta el historial de kilometraje (P5, C21)~~: **RESPONDIDA** por DU-16 (los kilometrajes de entrega y devolución confirman si no son inferiores al último).

#### 1.8 Alertas y notificaciones (`SPEC §9`)
- **Qué pide**:
  - 9 tipos de alerta, 8 atributos y 5 prioridades.
  - Visualización dentro de la aplicación.
  - Arquitectura preparada para correo electrónico y, más adelante, WhatsApp.
  - Sin alertas duplicadas para el mismo evento.
- **Qué supone**: evaluación periódica automática y una noción clara de "mismo evento"; que toda alerta se refiere a un vehículo o a un conductor (`§9`), cosa que no se cumple con los documentos de nivel empresa (C27).
- **Qué añade DU-10**: la alerta de puntos de licencia por umbral, que no figura entre los 9 tipos de `§9`.
- **Qué falta**:
  - Estados de la alerta, asignación del responsable, resolución automática o manual, escalamiento, destinatarios y frecuencia de evaluación (P23).
  - Qué prioridad corresponde a cada tipo o umbral (P39).
  - Qué es el "mismo evento". Por ejemplo, si los avisos de licencia a 6, 3 y 1 mes son tres alertas o una que escala (P40).
  - Envío real por correo y servidor SMTP (P22).
  - "Mantenimiento pendiente" (`§4`) no figura en la lista de `§9` (C11).
  - "Vehículos fuera de servicio" es un estado, no un evento (C12).

#### 1.9 Dashboard y reportes (`SPEC §10`, `§16` Fase 7)
- **Qué pide**: 10 indicadores, 6 gráficos, filtros por fechas y por vehículo, y reportes de costos.
- **Qué supone**: que "disponibilidad de la flota" e "incidencias" tienen una definición conocida.
- **Qué falta**:
  - ~~Indicadores del dashboard inicial (P33, DU-6)~~: **RESPONDIDA en parte** por DU-20 (vehículos por estado y tipo, sin lectura en N días, km recorrido en el período) y DU-38 (N = 15 días, configurable). Siguen abiertas las subpreguntas de P33: límite exacto de N, definición y período de (d), corrección aprobada como lectura en (c), remolcadas y bajas.
  - Fórmula de la disponibilidad, reportes concretos y formato de exportación (P27).
  - Definición de "incidencias" (P21, C15).
  - Costos con o sin IVA (P12).

#### 1.10 Roles y permisos (`SPEC §11`)
- **Qué pide**: RBAC con 5 roles y sus permisos, verificados en el backend.
- **Qué supone**: roles fijos, un rol por usuario y permisos que cubren todas las funciones.
- **Qué deciden DU-13, DU-14, DU-18, DU-27 y DU-28**: 5 roles fijos con el ADS al mando (DU-13) y un solo rol por usuario (DU-28); usuarios locales con contraseña de al menos 12 caracteres, sin 2FA, solo red interna, HTTPS con certificado interno y bloqueo temporal tras intentos fallidos (DU-14); separación de funciones con excepción auditada del ADS (DU-18); equipos compartidos con sesión por persona y caducidad corta (DU-27).
- **Qué falta**:
  - Funciones sin rol asignado: llantas, plantilla de inspección, registro manual de kilometraje, documentación legal, enganches y puntos de licencia (P24, C16; SUP-03 provisional). ~~La corrección de kilometraje~~: **RESPONDIDA** por DU-16 (solicita el ADF; autoriza el SUP o el ADS).
  - ~~Roles fijos o configurables~~: **RESPONDIDA** por DU-13 (fijos). ~~Roles múltiples~~: **RESPONDIDA** por DU-28 (un solo rol). Siguen abiertos si la GER consulta vehículos y qué hacer con una persona que tiene dos funciones, por ejemplo un supervisor que también conduce (P24).
  - ~~Mecanismo de autenticación, contraseñas, 2FA y directorio corporativo (P25)~~: **RESPONDIDA en parte** por DU-14. Siguen abiertos el número de intentos, la duración del bloqueo, los tiempos de sesión y el resto de la política de contraseña (P25) [R3].
  - ~~Separación de funciones: si quien solicita puede autorizar y si el Administrador del sistema ejecuta operaciones de flota (P46, C14)~~: **RESPONDIDA** por DU-18 [SO][R3], precisada por DU-34 (corrección de kilometraje) y DU-36 (la excepción exige ser ADS al solicitar y al autorizar; ADS-2 sobre ADS-1 es ordinaria).
  - ~~Dispositivos compartidos (P48)~~: **RESPONDIDA** por DU-27. Sigue en P25 el tiempo de la caducidad corta, y en P48 a quién se aplica.

#### 1.11 Auditoría (`SPEC §12`)
- **Qué pide**:
  - 7 datos por registro.
  - Auditoría de las operaciones críticas.
  - Sin borrado físico de la información histórica (mantenimientos, inspecciones, asignaciones y kilometraje), con anulación lógica.
- **Qué supone**: que se sabe cuáles son las operaciones críticas y que el registro no puede alterarse.
- **Qué falta**:
  - ~~Lista de operaciones críticas, requerida antes de la Fase 3 por DU-4 (P26)~~: **RESPONDIDA** por DU-19 para la Fase 3 (ver RF-AUD-02).
  - Retención y quién consulta la auditoría: Fase 7 (P26, DU-19).
  - Quién puede anular cada tipo de registro y si se exige motivo (P47).
  - La lista de `§12` dice "como", así que no es exhaustiva: ¿entran también los movimientos de llantas, las licencias, las alertas y los documentos? DU-19 lo resuelve como criterio ("ampliado en cada fase"): la lista concreta de cada fase se fija al crear sus tareas (P26).
  - La dirección IP es un dato personal (P32) [R3]; se trata con las buenas prácticas de DU-21.

#### 1.12 Infraestructura y respaldo (`SPEC §1`, `§2`, `§16` Fase 8)
- **Qué pide**:
  - Ejecución local en la infraestructura de la empresa con Docker Compose.
  - Contenedores independientes de frontend, backend y base de datos, más el servicio de tareas programadas.
  - Volúmenes y variables de entorno en `.env`.
  - Preparación para respaldo y restauración.
  - Documentación de instalación y operación.
- **Qué supone**: un único servidor con acceso solo desde la red interna.
- **Qué falta**:
  - Servidor (sistema operativo y hardware), RTO y carga inicial de datos (P28). ~~Frecuencia y retención de respaldos, RPO y dónde se guardan las copias~~: **RESPONDIDA en parte** por DU-15 (diario, 30 días, otra máquina, RPO de 24 h; provisional hasta que lo confirme TI).
  - ~~Acceso remoto y HTTPS (P25)~~: **RESPONDIDA** por DU-14 (solo red interna, HTTPS con certificado interno). Quién emite ese certificado sigue abierto (P25).
  - Horario de operación y disponibilidad esperada (P43).
  - Volumen, formatos, tamaño y retención de fotos y facturas, que dimensionan los volúmenes y los respaldos (P59).

#### 1.13 Interfaz (`SPEC §2` Frontend, `§14`, DU-9)
- **Qué pide**:
  - Menú lateral, dashboard, tablas con filtros, búsqueda y paginación, y formularios con validaciones.
  - Indicadores visuales de estado, calendario de mantenimientos, historial por vehículo y centro de notificaciones.
  - Diseño responsive (`§2`) y cómodo en tabletas y teléfonos durante las inspecciones (`§14`), sin interfaces recargadas.
- **Qué decide DU-9**: uso en navegador dentro de la red de la empresa, sin versión para celular ni modo sin conexión. Esto deja sin efecto la parte "teléfonos" de `§14` (C25). La tableta no queda excluida ni confirmada (P58).
- **Qué falta**:
  - Idioma y navegadores (P28).
  - Equipo desde el que se hacen la inspección, la entrega y la devolución: PC de planta, tableta con navegador en la red interna o ambos (P58).
  - Nivel de accesibilidad y condiciones de uso en campo (sol, guantes), que dependen del equipo de P58 (P42).
  - Las validaciones de formulario en el frontend chocan en apariencia con "no duplicar lógica" (`§17.6`); lo resuelve la arquitectura (C17).

#### 1.14 Transversal
- Volumen de vehículos, conductores y usuarios, y otros equipos además de los tipos de DU-10 y DU-12, como maquinaria o montacargas (P2). DU-12 confirma una sola planta, en Quito, salvo que el usuario diga otra cosa. Afecta al dimensionamiento y a TASK-004.
- Método de trabajo: la fábrica de agentes sustituye al "único asistente" de la `§1` (DU-11, C4 resuelto).
- Integraciones con GPS o telemetría, facturación electrónica u otros sistemas: no están ni incluidas ni excluidas (`PROJECT.md`, Excluido).
- La especificación pide prevenir accidentes (`§1`), pero ningún módulo registra accidentes o siniestros. ¿Son "incidencias" o "novedades"? (P21).
- Fuera del alcance por DU-10: transporte de mercancías peligrosas o combustible (NTE INEN 2266) y título habilitante de transporte comercial. Ningún requisito los contempla. (La licencia E1 que citaba DU-10 no existe en el art. 132 vigente, según TASK-007.)
- La normativa de transporte por cuenta propia, de revisión técnica de carga y de pesos y dimensiones la consultó TASK-007; lo que el usuario validó y lo que sigue **a verificar** está en DU-30 (P62).

#### 1.15 Flota mixta y unidades remolcadas (DU-10, DU-12)
- **Qué añade DU-12**: la flota incluye también motos y camionetas. Los datos de carga y la configuración MTOP solo aplican a los tipos que los usan; qué tipos son queda en P35, y si una camioneta puede llevar remolque, en P55.
- **Qué pide**:
  - Cada unidad, motorizada o remolcada, es un registro propio con placa, peso bruto vehicular, configuración MTOP (p. ej. 2D, 3A, 3S2, 3S3, 2R2), documentos, llantas, plan de mantenimiento e inspecciones.
  - El tipo de unidad es un catálogo configurable.
  - Historial de enganche tractocamión ↔ semirremolque o remolque: desde, hasta y kilometraje del cabezal.
  - El kilometraje de la unidad remolcada se deriva del cabezal mientras estuvo enganchada, o de su hubodómetro si lo tiene; con él se controlan sus llantas y su mantenimiento.
  - Se construye en MILESTONE-03 (`ROADMAP.md`, Fase 3).
- **Qué deciden DU-24, DU-25 y DU-26** (2026-11-25): un solo remolcado por cabezal; tractocamión → semirremolque y camión rígido → remolque; sin reglas para volquetas (DU-24). El kilometraje de la remolcada es siempre el derivado del cabezal, sin hubodómetro (DU-25). El enganche se permite siempre y la condición de las unidades solo se valida al asignar (DU-26, riesgo aceptado).
- **Qué supone**:
  - Que el kilometraje del cabezal es fiable durante el enganche y que el enganche y el desenganche se registran a tiempo.
  - Que un remolcado solo está enganchado a un cabezal a la vez (integridad física, RN-43).
  - Que los 12 datos de `§3` valen para todas las unidades, cuando las remolcadas no tienen motor ni combustible (C26).
- **Qué falta**:
  - Reglas del kilometraje derivado: correcciones del cabezal que afectan a un período de enganche (cerrado o abierto), coherencia del kilometraje declarado en el enganche con las lecturas del cabezal, kilometraje inicial del remolcado, enganche de duración cero, y quién registra, anula o corrige un enganche [SO] (P57). ~~Hubodómetro frente a derivado, discrepancias e instalación o sustitución de un hubodómetro~~: sin objeto por DU-25.
  - ~~Qué estado o condición de una unidad impide engancharla (P63)~~: **RESPONDIDA** por DU-26 (ninguna; se valida al asignar).
  - ~~Cuántos remolcados puede llevar un cabezal y si un camión rígido puede llevar remolque (P55)~~: **RESPONDIDA** por DU-24. Sigue abierto si alguna camioneta remolca un remolque que deba registrarse (P55). La legalidad de cada combinación: TASK-007 informa que la Tabla vigente no contempla más de un remolcado por cabezal (**a verificar**, P62).
  - Qué se asigna al conductor (cabezal o combinación) y qué categoría exige [SO] (P53).
  - Si la condición del remolcado (estado, inspección crítica pendiente, mantenimiento vencido, falta de inspección) afecta al cabezal enganchado o a su asignación [SO] (P54). Sus documentos vencidos solo generan alerta (DU-8).
  - Si las unidades remolcadas tienen inspección semanal propia [SO] (P56).
  - Qué datos de `§3` son obligatorios para las remolcadas (P35). DU-23 ya fija que el motor no aplica.

### 2. Requerimientos funcionales

Cada requerimiento indica quién actúa, qué hace, en qué condición y qué resultado se observa. El Administrador del sistema tiene "acceso completo" (`SPEC §11`) y "manda" (DU-13). Cuando un requerimiento nombra otro rol, se entiende "y el Administrador del sistema". En las operaciones que requieren autorización, el ADS está sujeto a la separación de funciones, con la excepción auditada de DU-18 (RF-USR-09). El cambio de "Fuera de servicio" y "Suspendido por seguridad", que DU-17 reservaba literalmente al ADF y al SUP, sigue también esta convención desde DU-33, que incluye al ADS (C29 resuelto). Si un requerimiento depende de una pregunta abierta, se indica.

#### 2.1 VEH — Vehículos y kilometraje
- **RF-VEH-01**: el ADF registra una unidad con código interno, placa, marca, modelo, año de fabricación, número de chasis, número de motor, kilometraje actual inicial, fecha de adquisición, capacidad de carga, tipo de combustible y estado operativo (`§3`), más tipo de unidad, peso bruto vehicular y configuración MTOP (DU-10). La capacidad de carga y la configuración MTOP solo se piden en los tipos de unidad que los usan (DU-12, RF-VEH-13). El sistema rechaza el alta si falta un dato obligatorio, e indica cuál. Por DU-23: código interno, placa y número de chasis son obligatorios en toda unidad; el número de motor no se pide en las unidades remolcadas; la capacidad de carga y el peso bruto vehicular se introducen en kg. Si la unidad tiene horómetro, se indica en el alta (DU-22, RF-VEH-17). La obligatoriedad del resto de datos y qué otros datos aplican a las remolcadas (por ejemplo, el combustible) y a motos y camionetas dependen de P35. Origen: `§3`, `§11`, DU-10, DU-12, DU-22, DU-23.
- **RF-VEH-02**: el ADF modifica los datos descriptivos de un vehículo. Cada alta, modificación y baja o anulación de un vehículo queda auditada con el valor anterior y el nuevo (DU-19). El kilometraje no se edita por esta vía, solo por RF-VEH-06 y RF-VEH-08: si la petición de modificación lo incluye, el kilometraje no cambia [SO]. Origen: `§3`, `§12`, DU-19.
- **RF-VEH-03**: los roles con permiso de consulta (ADF, SUP y ADS; la GER solo si P24 se lo concede, porque `§11` no le da "consultar vehículos") listan vehículos con búsqueda por código, placa, marca y modelo, filtro por estado y por tipo de unidad, y paginación. Origen: `§2` Frontend, `§11`, DU-10.
- **RF-VEH-04**: cada vehículo tiene una ficha individual con sus datos y su historial completo. El historial muestra kilometraje, estados, mantenimientos, llantas, inspecciones, asignaciones, alertas y documentación legal. Cada bloque aparece cuando su módulo existe, para no simular funcionalidades (`§17.10`). Origen: `§3`, `§14`.
- **RF-VEH-05**: el vehículo tiene en todo momento exactamente uno de los 5 estados de `§3`, visible con un indicador visual. Cada cambio de estado registra quién lo hizo, cuándo y el motivo [SO, decidida por DU-17]:
  - "Asignado" se deriva de la asignación activa: el sistema lo pone al activarse la asignación y lo quita al cerrarse o anularse. Ningún usuario lo pone ni lo quita a mano, y una petición que lo intente se rechaza.
  - "En mantenimiento", "Fuera de servicio" y "Suspendido por seguridad" los pone una persona, con motivo obligatorio.
  - "Fuera de servicio" y "Suspendido por seguridad" solo los ponen y los quitan el ADF, el SUP y el ADS (DU-17 precisada por DU-33, C29 resuelto). Cualquier otro rol se rechaza.
  - Siguen en P4 [SO]: el estado inicial al dar de alta una unidad, quién pone y quita "En mantenimiento", a qué estado pasa la unidad al cerrarse la asignación o al quitarse un estado manual, y si quitar "Suspendido por seguridad" equivale a la liberación de RN-29 (C23, P10). Qué pasa si se pone un estado manual con una asignación activa depende de P3 y P4.

  Origen: `§3`, `§12`, `§14`, DU-17, DU-33.
- **RF-VEH-06**: un usuario autorizado (rol por definir en P24; SUP-03 propone el ADF) registra una lectura de kilometraje de una unidad motorizada. Las unidades remolcadas no tienen lecturas propias: su kilometraje es siempre el derivado (DU-25, RF-VEH-16). El sistema guarda automáticamente el kilometraje anterior, el usuario autenticado y la fecha y hora del servidor; el usuario aporta el kilometraje nuevo y, si quiere, observaciones. Una lectura no inferior al último kilometraje confirmado queda confirmada sin otro paso (DU-16). El kilometraje que se captura en la entrega, la devolución, la inspección y el mantenimiento es también una lectura que confirma, con las mismas reglas (DU-16; RF-ASG-11, RF-INS-03, RF-MNT-01). Origen: `§3`, DU-10, DU-16, DU-25.
- **RF-VEH-07**: el sistema rechaza una lectura inferior al último kilometraje confirmado, venga del registro manual, de la entrega, de la devolución o de la inspección, e informa del último valor confirmado [SO]. El kilometraje de un mantenimiento registrado con fecha pasada e inferior al actual se trata según la subpregunta de P5 "mantenimiento registrado tarde" [SO]. El rechazo se aplica en el backend y, donde sea posible, también como restricción de la base de datos (misma redacción que RNF-05). El mecanismo concreto, que debe respetar la vía de excepción de RF-VEH-08, lo fija TASK-004. Si se admite una lectura igual a la última y si un salto grande exige confirmación siguen en P5. Origen: `§3`, `§2` Backend, `§13`, DU-16.
- **RF-VEH-08** (ajustado el 2026-11-25 por DU-34 y DU-36): el ADF o el ADS solicita una corrección a la baja indicando el valor y un motivo obligatorio. La aprueba o la rechaza un SUP o un ADS distinto del solicitante (DU-16):
  - un ADF no autoriza una corrección solicitada por un ADF;
  - un ADS autoriza de forma ordinaria la corrección solicitada por otro ADS, sin motivo de excepción (DU-36);
  - el propio solicitante solo puede autorizarla con el procedimiento de excepción de RF-USR-09 (motivo de la excepción obligatorio y auditado), y solo si era ADS al solicitarla y lo es al autorizarla (DU-18, DU-34, DU-36). Un usuario que la solicitó como ADF y después pasó a ADS no la autoriza.

  Solo la corrección aprobada cambia el kilometraje vigente. La solicitud, la decisión, el motivo y los valores anterior y nuevo quedan auditados [SO]. Hasta dónde puede bajar una corrección y qué pasa con lecturas o solicitudes nuevas mientras hay una pendiente siguen en P5. Origen: `§3`, `§12`, DU-4, DU-16, DU-18, DU-34, DU-36.
- **RF-VEH-09**: el historial de kilometraje se consulta por vehículo en orden cronológico. Las lecturas anuladas o corregidas siguen visibles y marcadas como tales. Origen: `§3`, `§12`.
- **RF-VEH-10**: el kilometraje actual que se muestra en la ficha, los listados y los cálculos de mantenimiento y llantas coincide siempre con el último registro confirmado del historial. Origen: `§3`, `§17.7`, `§17.8`.
- **RF-VEH-11**: un vehículo con historial no se elimina físicamente, sino que se da de baja de forma lógica, con motivo y fecha obligatorios, conservando todo su historial (DU-23). Una baja sin motivo o sin fecha se rechaza. Por DU-37 [SO], el sistema rechaza, indicando la causa:
  - una fecha de baja futura o anterior a la fecha de adquisición de la unidad;
  - la baja de una unidad con una asignación activa (las asignaciones llegan en la Fase 6) o con un enganche abierto (Fase 3), como cabezal o como remolcado: primero se cierra la asignación y se registra el desenganche (UC-ADF-13).

  Si la fecha de baja puede ser anterior a la última lectura, asignación o enganche de la unidad sigue en P35 [SO]. Origen: `§12`, DU-23, DU-37.
- **RF-VEH-12** (decidido por DU-23; antes SUPUESTO SUP-01): código interno, placa y número de chasis son únicos y obligatorios. El número de motor es único y editable, porque los motores se reemplazan, y no aplica a las unidades remolcadas. La placa se compara normalizada (en mayúsculas y sin guiones ni espacios, la normalización que describía P35) y no se reutiliza tras la baja: una placa de una unidad dada de baja se rechaza en un alta nueva. Si la unicidad del código interno y del motor abarca también a las unidades dadas de baja sigue en P35. Origen: `§3`, DU-23.
- **RF-VEH-13**: el ADS mantiene sin modificar código el catálogo de tipos de unidad, precargado con moto, camioneta, camión rígido, tractocamión, semirremolque, remolque y volqueta (DU-12; DU-10 tenía solo los cinco últimos). Cada tipo indica si es motorizado o remolcado, porque de ello depende cómo obtiene su kilometraje (RF-ENG-04), y si usa datos de carga y configuración MTOP (DU-12). Qué tipos precargados usan esos datos depende de P35; moto y camioneta se precargan como motorizados. Un tipo en uso no se borra: se desactiva y los registros históricos lo conservan. Si un tipo que ya tiene unidades puede pasar de motorizado a remolcado, o al revés, sigue en P35 [SO]; con DU-39 el cambio afectaría también al horómetro, que solo pueden tener las motorizadas. Origen: DU-10, DU-12, `§11` ("configuración de catálogos").
- **RF-VEH-14**: cada unidad registra su peso bruto vehicular y, si su tipo la usa (DU-12, RF-VEH-13), su configuración según la Tabla Nacional de Pesos y Dimensiones del MTOP, elegida de un catálogo que mantiene el ADS. Si el peso bruto vehicular se exige también a motos y camionetas depende de P35; lo usa la obligatoriedad del COR (DU-31, RF-DOC-06). La capacidad de carga la usa la correspondencia de categorías (DU-29, RF-DRV-09). El catálogo se carga con las configuraciones de la versión vigente de la Tabla: TASK-007 identifica el Acuerdo Ministerial 028-2022, con códigos de unidad sola (por ejemplo T3, S2) y de combinación (por ejemplo 3S2), pero la versión vigente sigue **a verificar** (DU-30) y qué código guarda cada unidad articulada sigue en P35 (DB-14). Peso y capacidad se validan como números positivos en kg (DU-23). Origen: DU-10, DU-23.
- **RF-VEH-15**: una unidad remolcada es un registro propio con su placa, sus documentos (RF-DOC), sus llantas (RF-TIR), su plan de mantenimiento (RF-MNT) y, según P56, sus inspecciones (RF-INS). Origen: DU-10.
- **RF-VEH-16**: el kilometraje de una unidad remolcada no se introduce como lectura: se deriva siempre de los enganches (RF-ENG-04). No se registran hubodómetros (DU-25). Una petición de lectura de kilometraje sobre una unidad remolcada se rechaza. Origen: DU-10, DU-25.
- **RF-VEH-17 — Horómetro** (nuevo el 2026-11-25; ajustado por DU-39): una unidad motorizada puede tener horómetro, de forma opcional por unidad. Si lo tiene, se registran lecturas de horas como lectura paralela al kilometraje, con su propio historial (valor anterior, nuevo, usuario, fecha y hora del servidor). La lectura de horas no sustituye ni modifica el kilometraje. Por DU-39:
  - una unidad remolcada no tiene horómetro: se rechaza indicarlo en el alta o en la modificación de una remolcada, y se rechaza una lectura de horas sobre ella;
  - el alta, la modificación, la corrección y la anulación de lecturas de horas quedan auditadas igual que las de kilometraje (RF-AUD-02).

  Qué capturas registran horas, si una lectura inferior se rechaza y cómo se corrige y cómo se registra la sustitución del horómetro siguen en P6 (subpreguntas (1) a (3)) [SO]; si los planes usan horas, en P8. Origen: DU-22, DU-39.

#### 2.1b ENG — Enganche de unidades remolcadas y kilometraje derivado
- **RF-ENG-01**: el rol responsable (P24, P57) registra el enganche de una unidad remolcada a una unidad tractora con la fecha y hora de inicio y el kilometraje del cabezal en ese momento. El desenganche registra la fecha y hora de fin y el kilometraje del cabezal. Solo se admiten dos parejas (DU-24): tractocamión con semirremolque y camión rígido con remolque; cualquier otra (incluida la volqueta como cabezal) se rechaza. Si una camioneta puede remolcar un remolque sigue en P55. Si el kilometraje declarado en el enganche o el desenganche debe cuadrar con las lecturas confirmadas del cabezal, y si crea una lectura del cabezal cuando es superior a la última, dependen de P57 y P5 [SO]. El enganche se registra sea cual sea el estado, la baja o la retención de cualquiera de las dos unidades: el sistema no lo rechaza por esas condiciones, que se validan al asignar (DU-26, riesgo aceptado por el usuario; P54) [SO, decidida]. Origen: DU-10, DU-24, DU-26.
- **RF-ENG-02**: el historial de enganche se consulta por unidad, tanto desde el cabezal como desde el remolcado, con desde, hasta y kilometraje del cabezal al inicio y al fin. Un enganche no se borra físicamente: se anula de forma lógica con motivo, queda visible como anulado y deja de contar para el kilometraje derivado. Como anular o corregir un enganche puede bajar el kilometraje derivado, equivale a una corrección a la baja (RN-02): quién lo hace y con qué autorización depende de P57 [SO] (antes remitía a P47); si requiere autorización, se aplica la separación de funciones de RF-USR-09 (DU-18). El registro, la modificación y la anulación de enganches quedan auditados (DU-19). Origen: DU-10, `§12`, DU-19.
- **RF-ENG-03**: una unidad remolcada está enganchada, como mucho, a un cabezal a la vez (RN-43), y un cabezal lleva, como mucho, una unidad remolcada a la vez (DU-24): el sistema rechaza un segundo enganche abierto sobre el mismo cabezal. Origen: DU-10, DU-24, `§17.8`.
- **RF-ENG-04**: el kilometraje recorrido por una unidad remolcada es siempre la suma, por cada período de enganche no anulado, del kilometraje del cabezal al fin menos el del inicio; en un enganche abierto se usa el kilometraje confirmado actual del cabezal (DU-25). No hay hubodómetro ni alerta de discrepancia. El kilometraje inicial del remolcado y el efecto de una corrección del kilometraje del cabezal sobre un período cerrado o abierto (incluida una corrección por debajo del kilometraje de inicio del enganche abierto) dependen de P57 [SO]. Origen: DU-10, DU-25.
- **RF-ENG-05**: el kilometraje de la unidad remolcada alimenta sus cálculos de mantenimiento y de llantas igual que el de una unidad motorizada (RF-VEH-10), y se recalcula sin intervención manual al confirmarse una lectura del cabezal enganchado, al registrarse o anularse un enganche o desenganche y al aprobarse una corrección del cabezal (P57) [SO]. Origen: DU-10, `§17.8`.
- **RF-ENG-06**: el sistema rechaza un enganche cuyo período se solape con otro no anulado del mismo remolcado, un desenganche con kilometraje del cabezal inferior al del enganche o con fecha anterior a la de inicio, el enganche de una unidad motorizada como remolcada (RF-VEH-13), el de una unidad a sí misma y el de una remolcada a otra remolcada (DU-24: solo remolcan el tractocamión y el camión rígido). Un desenganche con la misma fecha de inicio y 0 km recorridos depende de P57. Origen: DU-10, DU-24, `§17.8` (integridad física, RN-43).
- **RF-ENG-07**: el ADF, el SUP y el ADS consultan a qué cabezal estaba enganchada una unidad remolcada en una fecha y hora dadas, con la misma convención de límites de intervalo que las asignaciones (P20). Origen: DU-10, `§8` (por analogía con "quién usó un camión").

#### 2.2 DOC — Documentación legal de la empresa y de las unidades
Se construye en MILESTONE-05 (DU-8). Todo lo que sigue aplica igual a unidades motorizadas y remolcadas.
- **RF-DOC-01**: el rol responsable (P24) registra documentos de la empresa y de cada unidad, con su tipo (RF-DOC-06) y, si el tipo vence, su fecha de vencimiento. La fecha la introduce el usuario desde el documento: el sistema no calcula el calendario de matriculación ni de revisión de la AMT. El SPPAT no es un documento aparte: va incluido en la matrícula (DU-7). El resto de campos (número, emisión, entidad, adjunto) se define en P30. El COR aplica a una unidad cuando su peso bruto vehicular es de 3.500 kg o más (DU-31, RF-DOC-06); su falta o vencimiento genera la alerta de RF-DOC-03 y no bloquea la asignación (DU-35, RF-DOC-05). Qué hace el sistema con la vigencia precargada de 2 años al registrarlo sigue en P30. Origen: DU-1, DU-7, DU-10, DU-31, `PROJECT.md` Alcance.
- **RF-DOC-02**: la ficha de la unidad, y una vista de documentos de la empresa, muestran el estado de cada documento: vigente, próximo a vencer o vencido, y "ausente" si el tipo aplica a la unidad y no hay documento registrado (P30). La antelación de "próximo" es la del tipo de documento y el estado se calcula en `America/Guayaquil`. Si el día de vencimiento cuenta como vigente depende de P60. Origen: DU-1, DU-2, DU-10.
- **RF-DOC-03**: el motor de alertas genera alertas del tipo "Documentación pendiente" ante un documento próximo a vencer, vencido o ausente (P30), de la empresa o de una unidad. La alerta de un documento de empresa se relaciona con la empresa, no con una unidad (C27, afecta a TASK-004). Origen: `§9`, DU-1, DU-8, DU-10.
- **RF-DOC-04**: **SUPUESTO (pendiente de confirmar, P30)**: al renovar un documento se conserva el anterior en un historial, igual que en las licencias (`§7`), y se puede adjuntar una copia digital.
- **RF-DOC-05**: un documento vencido o ausente, de la empresa o de una unidad (motorizada o remolcada), solo genera la alerta de RF-DOC-03: **no bloquea** la asignación ni cambia el estado de la unidad [SO, decidida]. Hasta el 2026-11-24 este requisito decía que el efecto estaba sin definir (P31); DU-8 lo decide. Incluye el COR (DU-35). Origen: DU-8, DU-35.
- **RF-DOC-06**: el ADS mantiene sin modificar código el catálogo de tipos de documento. Cada tipo indica su nivel (empresa o unidad), los tipos de unidad a los que aplica, si su aplicabilidad depende del peso bruto vehicular y desde qué valor (DU-31), si vence, la antelación de su alerta y si admite adjunto. El catálogo se precarga con (DU-10, DU-31):
  - Empresa: autorización de operación para transporte por cuenta propia (vigencia 10 años, renovable). La emite la ANT o el Municipio según si los camiones circulan fuera del Distrito Metropolitano de Quito, lo que sigue sin respuesta, responsable el área legal (DU-30); el tipo de documento es el mismo en los dos casos.
  - Unidad: habilitación del vehículo en esa autorización; póliza de responsabilidad civil (su exigencia para cuenta propia está **a verificar**, DU-30); matrícula anual ante la AMT, que incluye el SPPAT (DU-7); revisión técnica vehicular ante la AMT; **Certificado de Operación Regular (COR)** del ministerio de transporte (antes MTOP), con vencimiento a los 2 años, que aplica a las unidades motorizadas y remolcadas de 3.500 kg o más de peso bruto vehicular (DU-31); su falta o vencimiento genera alerta y no bloquea la asignación (DU-35, DU-8). Su aplicabilidad depende del peso, no solo del tipo de unidad: una unidad de menos de 3.500 kg no lo tiene "ausente". (Hasta el 2026-11-25 decía "obligatorio para".)
  - El certificado especial de un solo viaje (antes "certificado de operación del MTOP, solo si la unidad o la carga excede la Tabla") no se precarga como documento que vence; queda como dato opcional sin vencimiento (DU-31). Cambiado el 2026-11-25.
  - No existe un tipo "SOAT" ni "SPPAT" aparte (DU-7), ni tipos de mercancías peligrosas o título habilitante comercial (DU-10). Otros documentos se añaden desde el catálogo (`PROJECT.md`, Excluido); el seguro privado de flota, según P61.
  - El usuario no ha dado la antelación de cada tipo: queda sin valor precargado hasta P30.
  - A qué tipos de unidad aplica cada documento precargado se confirma en P30 (por ejemplo, TASK-007 informa que semirremolques y remolques pasan su propia revisión técnica, sin validación del usuario, DU-30).
  
  Origen: DU-10, DU-31, `§11` ("configuración de catálogos").

#### 2.3 MNT — Mantenimiento
- **RF-MNT-01**: el ADF registra un mantenimiento con vehículo, tipo, descripción, fecha de realización, kilometraje en ese momento, taller o proveedor, técnico responsable, repuestos utilizados, costo de mano de obra, costo de repuestos, costo total, garantía, fecha de inicio y de vencimiento de la garantía, documento o factura adjunta y observaciones. El kilometraje del mantenimiento confirma el de la unidad si no es inferior al último confirmado (DU-16, RF-VEH-06). Si un mantenimiento con fecha pasada y kilometraje inferior al actual se acepta como dato histórico o se rechaza depende de P5 [SO]. Si el taller o proveedor es un catálogo con RUC, y si se admite una fecha de realización futura, dependen de P11. Origen: `§4`, `§11`, DU-2, DU-16.
- **RF-MNT-02**: el tipo de mantenimiento se elige de un catálogo con los 10 valores iniciales de `§4`, que el ADS amplía sin modificar código ("configuración de catálogos"). Origen: `§4`, `§11`.
- **RF-MNT-03**: el sistema distingue mantenimiento preventivo (vinculado a un plan) de correctivo. Cómo se clasifica y si existe un flujo de estados de la orden se define en P11. Origen: título de `§4`.
- **RF-MNT-04**: el sistema valida que la fecha de vencimiento de la garantía no es anterior a la de inicio y que los costos no son negativos. Origen: `§2` Backend, `§13`.
- **RF-MNT-05**: **SUPUESTO (pendiente de confirmar, P12, C19)**: el costo total es igual a mano de obra más repuestos, lo calcula el backend y no se introduce a mano. El tratamiento del IVA depende de P12.
- **RF-MNT-06**: se adjunta al mantenimiento uno o varios documentos o facturas. Formatos, tamaño máximo y retención se definen en P12. Origen: `§4`.
- **RF-MNT-07**: el ADF, el SUP (consulta), la GER (consulta) y el ADS consultan el historial de mantenimientos con filtros por vehículo, tipo, fechas y taller. Origen: `§4`, `§11`.
- **RF-MNT-08**: hay una vista de garantías vigentes, es decir con fecha de vencimiento igual o posterior a hoy en `America/Guayaquil`, y de las próximas a vencer. La antelación de "próxima" depende de P12. Origen: `§4`, `§9`.
- **RF-MNT-09**: el ADF configura planes preventivos por vehículo o por modelo, también para las unidades remolcadas, que calculan con su kilometraje derivado (RF-ENG-05). Cada regla del plan indica el tipo de mantenimiento y su intervalo. La unidad del intervalo (kilómetros, y si procede tiempo u horas) y la precedencia entre plan de vehículo y plan de modelo dependen de P8; desde DU-22 existe el horómetro, así que la opción de horas de P8 es posible para las unidades que lo tengan. Origen: `§4`, DU-10, DU-22.
- **RF-MNT-10**: los planes se crean, modifican y desactivan sin tocar código. Un plan modificado no altera los mantenimientos ya registrados. Origen: `§4`, `§17.4`.
- **RF-MNT-11**: el sistema calcula y muestra para cada vehículo y regla de plan el kilometraje restante hasta el siguiente mantenimiento, que es el kilometraje objetivo menos el actual. El kilometraje objetivo es el del último mantenimiento del tipo más el intervalo. Si "último" se toma por fecha o por kilometraje, y el punto de partida cuando no hay mantenimiento previo, dependen de P41. Origen: `§4`.
- **RF-MNT-12**: el sistema clasifica cada regla de plan de cada vehículo como próxima, pendiente o vencida según umbrales configurables, y genera la alerta correspondiente a través del motor (RF-ALR). La definición de los tres estados depende de P9 [SO]. Origen: `§4`, `§9`, DU-5.
- **RF-MNT-13**: el kilometraje restante y la clasificación se recalculan al confirmarse una lectura de kilometraje y al registrarse o anularse un mantenimiento. Origen: `§4`, `§17.8`.
- **RF-MNT-14**: un mantenimiento no se elimina físicamente. Se anula de forma lógica con motivo, queda visible como anulado y deja de contar para los cálculos. Origen: `§12`.
- **RF-MNT-15**: hay un calendario de mantenimientos (`§14`). Qué fecha se muestra para los planes por kilometraje depende de P37.

#### 2.4 TIR — Llantas
- **RF-TIR-01**: el rol responsable (P24) registra una llanta con marca, modelo, medida, número de serie, vida útil estimada en kilómetros y estado actual. La vida útil se valida como número entero positivo (validación de rango en el borde, `security-policy.md` "Entradas"; evita la división por cero de RF-TIR-04). La unicidad del número de serie depende de P14. Origen: `§5`.
- **RF-TIR-02**: se instala una llanta en una unidad, motorizada o remolcada, y en una posición, con fecha y kilometraje de instalación. En una unidad remolcada el kilometraje es el derivado (RF-ENG-04). El esquema de posiciones, que puede partir de la configuración MTOP de la unidad, depende de P13. Origen: `§5`, DU-10.
- **RF-TIR-03**: para una llanta instalada, el sistema calcula el kilometraje de retiro estimado como kilometraje de instalación más vida útil estimada (ejemplo de `§5`: 120.000 + 40.000 = 160.000). Cómo se acumula la vida útil en llantas reinstaladas o movidas de camión depende de P14. Origen: `§5`.
- **RF-TIR-04**: a partir del kilometraje actual del vehículo, el sistema calcula y muestra la vida útil consumida y restante en kilómetros, el porcentaje de desgaste estimado y el kilometraje estimado de reemplazo. Origen: `§5`.
- **RF-TIR-05**: el motor de alertas genera una alerta al alcanzar cada umbral de consumo configurado: 75 %, 90 % y 100 % como valores iniciales editables por el ADS. Origen: `§5`, `§9`, `§11`.
- **RF-TIR-06**: se registran rotaciones, cambios de posición, reparaciones y retiros. El retiro guarda fecha, kilometraje y motivo. Origen: `§5`.
- **RF-TIR-07**: cada movimiento de una llanta queda en su historial, que no se edita ni se borra. Las correcciones se hacen con anulación lógica y motivo. Origen: `§5`, `§12`.
- **RF-TIR-08**: la ficha y los listados de llantas muestran de forma visible que la vida útil por kilometraje es una estimación administrativa que no reemplaza la inspección física. Origen: `§5`.
- **RF-TIR-09**: se puede retirar una llanta antes de alcanzar su kilometraje estimado, por ejemplo por un hallazgo de inspección, sin ninguna restricción ligada a la estimación [SO]. Origen: `§5`.

#### 2.5 INS — Inspección semanal y novedades
- **RF-INS-01**: el rol responsable (P24) configura sin tocar código la plantilla de inspección, con secciones y elementos. El contenido inicial son las 4 secciones y los elementos sugeridos en `§6`, todos editables. Origen: `§6`.
- **RF-INS-02**: cada elemento de una inspección se responde con uno de 4 resultados: Correcto, Observación, Defectuoso o No aplica. Origen: `§6`.
- **RF-INS-03**: la inspección permite añadir comentarios y fotografías, y registra fecha y hora, kilometraje y conductor responsable. Fecha y hora y usuario los pone el sistema. El kilometraje de la inspección confirma el de la unidad si no es inferior al último confirmado, y se rechaza si es inferior (DU-16, RF-VEH-07) [SO]. Si las fotos son obligatorias depende de P18; formatos, tamaño y retención, de P59. Origen: `§6`, `§16` Fase 5, DU-16.
- **RF-INS-04**: el sistema registra qué usuario realizó la inspección. En un equipo compartido, cada persona inicia su propia sesión, que caduca pronto (DU-27): la inspección se atribuye al usuario de la sesión. Origen: `§6` R3, DU-27.
- **RF-INS-05**: una inspección pasa de borrador a finalizada. Una inspección finalizada no se modifica salvo mediante un procedimiento autorizado (rol por definir en P10 y P24) que deja traza de quién, cuándo, el motivo y los valores anteriores y nuevos [SO]. Quien solicita la modificación no la autoriza, salvo el ADS con la excepción de RF-USR-09 (DU-18). La modificación queda auditada (`§6` R4, DU-19). Origen: `§6` R4, DU-4, DU-18.
- **RF-INS-06**: el sistema identifica, para cada camión y período semanal, si la inspección está hecha o pendiente, y lo muestra en un listado de pendientes. La definición del período depende de P16; el sujeto de la obligación y si la deben los vehículos fuera de servicio o dados de baja, de P15; si la deben las unidades remolcadas, de P56 [SO]. Origen: `§6` R1 y R2, DU-10.
- **RF-INS-07**: una inspección con observaciones críticas genera una alerta del tipo "Defectos críticos detectados". Qué resultado o elemento es crítico depende de P10 [SO]. Origen: `§6` R5, `§9`.
- **RF-INS-08**: una condición crítica de seguridad puede bloquear la asignación del vehículo hasta su revisión y liberación autorizada. Si el bloqueo es automático o lo decide el Supervisor depende de P10 [SO]. Origen: `§6` R6.
- **RF-INS-09**: el SUP revisa las inspecciones, deja constancia de la revisión y libera, si procede, el vehículo bloqueado. La liberación registra quién, cuándo y el motivo, y está sujeta a la separación de funciones de RF-USR-09 (DU-18). Quién es el "solicitante" de una liberación (quien registró la condición crítica, quien pide liberar u otro) no está definido y sigue en P10: hasta entonces la separación de funciones no se puede comprobar en esta operación. Origen: `§6` R6, `§11`, DU-18.
- **RF-INS-10**: **SUPUESTO (pendiente de confirmar, P18)**: un cambio de plantilla no altera las inspecciones ya finalizadas, que conservan los elementos con los que se respondieron.
- **RF-INS-11**: el conductor reporta novedades y el SUP las gestiona. La entidad, los datos, los estados y el flujo de las novedades dependen de P21. Origen: `§11`, `§16` Fase 5.
- **RF-INS-12**: el formulario de inspección se completa en el navegador, con conexión al servidor, desde el equipo que fije P58 (PC de planta, tableta con navegador en la red interna o ambos). No hay versión para celular ni modo sin conexión (DU-9): lo que el servidor no ha confirmado no está guardado, y si la conexión falla la operación en curso no se confirma y el sistema lo indica. Cómo se aporta la foto (cámara del equipo o archivo) depende de P58. Origen: `§6`, `§14` matizado por DU-9 (C25).

#### 2.6 DRV — Conductores y licencias
- **RF-DRV-01**: el ADF registra un conductor con nombres y apellidos, número de identificación, teléfono, correo, fecha de ingreso, estado laboral, número de licencia, tipo de licencia, fecha de emisión, fecha de vencimiento y observaciones. Los tipos de identificación (cédula y otros), los valores de estado laboral y la posibilidad de varias licencias dependen de P19 [R3]. Origen: `§7`, `§11`, DU-2.
- **RF-DRV-02**: el ADF consulta, filtra y modifica conductores. Los datos personales solo los ven los roles autorizados (RNF-08). Origen: `§7`, `§11`.
- **RF-DRV-03**: el tipo de licencia se elige de un catálogo de categorías que el ADS mantiene sin modificar código, precargado con A, B, C, E y G (DU-12). C (livianos hasta 3,5 t), E (pesados de más de 3,5 t con o sin remolque, tráileres y volquetas) y G (maquinaria pesada y montacargas) llevan la descripción de DU-10, que DU-29 precisa: C y E se separan por capacidad de carga (C hasta 3.500 kg; E más de 3.500 kg). El usuario no ha validado como texto del catálogo la descripción de A y B que da TASK-007 (A: motocicletas; B: automóviles y camionetas), ni si se añade A1 (subpregunta de P7). Una categoría en uso no se borra: se desactiva. Origen: `§7`, `§11`, DU-2, DU-10, DU-12, DU-29.
- **RF-DRV-04**: el motor de alertas genera alertas de vencimiento de licencia en los intervalos configurados: 6, 3 y 1 mes antes y al vencer, como valores iniciales editables por el ADS. Origen: `§7`, `§9`.
- **RF-DRV-05**: al renovar una licencia, la anterior se conserva en el historial de licencias del conductor, que es consultable. Origen: `§7`.
- **RF-DRV-06**: el conductor puede vincularse a un usuario del sistema con rol Conductor para consultar sus asignaciones e inspeccionar. Si todo conductor es usuario depende de P19. Con un solo rol por usuario (DU-28), el caso de una persona que conduce y tiene otro rol sigue en P24. Origen: `§11`, DU-28.
- **RF-DRV-07**: un conductor con historial no se elimina físicamente, sino que se desactiva de forma lógica. Origen: `§12`.
- **RF-DRV-08**: cada licencia registra su fecha de emisión y de vencimiento. La vigencia de 5 años (DU-10) es un dato precargado y configurable; si el sistema copia el vencimiento del documento, lo propone a partir de la emisión o lo valida contra ella depende de P19. Origen: `§7`, DU-10.
- **RF-DRV-09**: el ADS mantiene sin modificar código la correspondencia tipo de unidad y capacidad de carga → categorías de licencia permitidas (DU-29; hasta el 2026-11-25 decía "peso bruto vehicular"). Es la fuente de la regla RN-20 [SO]. Tabla inicial decidida por DU-29:
  - camión rígido con capacidad de carga de hasta 3.500 kg inclusive → C;
  - camión rígido con capacidad de carga superior a 3.500 kg (desde 3.501 kg, en la redacción del usuario; sin hueco entre filas: toda capacidad por encima de 3.500 kg es E) → E;
  - tractocamión → E, y volqueta → E, sea cual sea su capacidad;
  - moto → A (A1 si es comercial, subpregunta de P7);
  - maquinaria → G, si el tipo existe en el catálogo (P2).
  
  Reglas decididas: si el tipo o la capacidad de carga de una unidad no tienen ninguna fila aplicable, la asignación se rechaza (DU-29, RN-20); no se precarga ninguna equivalencia implícita "E cubre C" (DU-29). **Camioneta** (corregido el 2026-11-25): su fila (B o C, C30) sigue abierta en P7 y no se precarga ninguna; como no tiene fila aplicable, por DU-29 su asignación **se rechaza** hasta que el usuario decida P7 y el ADS configure la fila (riesgo operativo: ninguna camioneta es asignable hasta entonces). Antes este requisito decía que la fila de la camioneta no se implementaba ni como rechazo ni como permiso, en contra de DU-29. Siguen abiertas [SO] y no se implementan como rechazo ni como permiso por defecto: qué categoría exige una combinación cabezal + remolcado (P53), si se admiten filas que se solapen para un mismo tipo y qué pasa con una asignación activa cuando un cambio de la correspondencia deja al conductor sin la categoría exigida (P7). Si E habilita lo de C ante la ANT y el peso exacto que exige la ANT siguen **a verificar** (DU-30). Origen: `§7`, DU-10, DU-29.
- **RF-DRV-10**: cada conductor tiene un saldo de puntos de licencia, que se inicia en 30 (valor precargado y configurable, DU-10). Cada cambio del saldo registra el valor anterior y el nuevo, la fecha, el usuario y el motivo u origen, y queda en un historial que no se edita ni se borra. La fuente de los datos (registro manual, consulta a la ANT) y su frecuencia dependen de P52. El saldo se valida como entero entre 0 y 30: 30 es un máximo rígido (DU-32) y un cambio que deje el saldo por encima se rechaza. La relación con el art. 98 de la Ley de Tránsito (puntos extra por año sin sanción) está **a verificar** (DU-32). Origen: DU-10, DU-32, `§12`.
- **RF-DRV-11**: el motor de alertas genera una alerta de puntos de licencia cuando el saldo de un conductor alcanza el umbral configurado por el ADS. El usuario no ha dado el umbral, así que no hay valor precargado; si "alcanzar" es menor o igual o estrictamente menor lo fija P52. Origen: DU-10, `§9`.
- **RF-DRV-12**: el efecto de unos puntos bajos o agotados sobre la asignación no está definido. No se implementa ningún bloqueo ni permiso por defecto hasta que el usuario responda P51 [SO]. Origen: DU-10, `§17.1`.

#### 2.7 ASG — Asignación y uso
- **RF-ASG-01**: el ADF registra una asignación con vehículo, conductor, fecha y hora de salida y de devolución, kilometraje inicial y final, nivel de combustible inicial y final, motivo, observaciones y responsable de autorización. Origen: `§8`, `§11`.
- **RF-ASG-02**: el SUP autoriza o rechaza la asignación y el sistema registra al autorizador. Quien creó la asignación no la autoriza, salvo el ADS con la excepción de RF-USR-09 (DU-18) [SO]. El flujo completo (solicitud, autorización, entrega y devolución) y las asignaciones futuras dependen de P20 [SO]. Origen: `§8`, `§11`, DU-18.
- **RF-ASG-03**: en la entrega se registran la condición física del vehículo, el kilometraje inicial y el nivel de combustible inicial. La estructura de la condición física depende de P38 y la unidad del combustible de P21. Origen: `§8`.
- **RF-ASG-04**: en la devolución se registra una nueva revisión con novedades, el kilometraje final, el nivel de combustible final y la fecha y hora de devolución. Origen: `§8`.
- **RF-ASG-05**: al crear, autorizar y entregar una asignación, el sistema la rechaza y enumera todas las reglas incumplidas, no solo la primera, en estos casos [SO]:
  - (a) el vehículo ya tiene otra asignación activa (RN-22)
  - (b) el conductor tiene una asignación incompatible (RN-23, P20)
  - (c) el vehículo está fuera de servicio (RN-24)
  - (d) el vehículo tiene una inspección crítica pendiente (RN-25, P17)
  - (e) la licencia del conductor está vencida (RN-19, P60)
  - (f) la licencia no corresponde a la categoría que la tabla de RF-DRV-09 exige al vehículo o a la combinación (RN-20, P7, P53), o el vehículo no tiene ninguna fila aplicable en esa tabla (DU-29)
  
  Un documento legal vencido o ausente no es causa de rechazo (DU-8, RF-DOC-05). Enumerar todas las reglas incumplidas es un requisito de mensaje, no una regla nueva. Origen: `§7`, `§8`, DU-8, DU-29.
- **RF-ASG-06**: las validaciones de RF-ASG-05 se aplican en el backend y resisten la concurrencia: dos operaciones simultáneas no producen dos asignaciones activas del mismo vehículo. Origen: `§8` R1, `§13`, `§17.7`.
- **RF-ASG-07**: el historial de asignaciones se conserva. Una asignación no se borra físicamente; se anula de forma lógica con motivo. Origen: `§8` R6, `§12`.
- **RF-ASG-08**: el ADF, el SUP y el ADS consultan quién tenía asignado un camión en una fecha y hora dadas. Si no había ninguna asignación, el sistema lo indica. Origen: `§8`.
- **RF-ASG-09**: el conductor ve solo sus propias asignaciones (activas e históricas). Origen: `§11`.
- **RF-ASG-10**: el conductor registra la entrega y la devolución de sus asignaciones. Origen: `§11`.
- **RF-ASG-11**: los kilometrajes de entrega y de devolución pasan al historial de kilometraje del vehículo como lecturas que confirman si no son inferiores al último confirmado, y se rechazan si son inferiores (DU-16, RF-VEH-07) [SO]. Hasta el 2026-11-25 dependía de P5 y C21. Origen: `§8`, `§16` Fase 6, DU-16.
- **RF-ASG-12**: en la devolución, un kilometraje final inferior al inicial de la misma asignación se rechaza (RN-41). Es integridad física de la asignación, no depende de P5. El caso del odómetro sustituido durante la asignación depende de P45. Origen: `§8`, `§17.8`.
- **RF-ASG-13**: si una asignación de un cabezal incluye la unidad remolcada enganchada, y con qué efectos (categoría exigida, asignación activa del remolcado, consulta de quién usó un remolcado), depende de P53 [SO]. El efecto de la condición del remolcado sobre la asignación del cabezal depende de P54 [SO]; como el enganche se registra sin validar la condición de las unidades (DU-26), la asignación es el único punto de control de esa condición. Origen: DU-10, DU-26, `§8`, `§17.1`.

#### 2.8 ALR — Alertas y notificaciones
- **RF-ALR-01**: un proceso programado evalúa las condiciones de alerta y genera alertas sin intervención humana. La frecuencia depende de P23. Origen: `§2` Infraestructura, `§9`, DU-5.
- **RF-ALR-02**: el motor cubre, fase a fase, los 9 tipos de `§9`:
  - mantenimientos próximos
  - mantenimientos vencidos
  - vida útil de llantas próxima a terminar
  - garantías próximas a vencer
  - licencias próximas a vencer
  - inspecciones semanales pendientes
  - vehículos fuera de servicio
  - defectos críticos detectados
  - documentación pendiente
  
  Más la alerta de puntos de licencia (DU-10, RF-DRV-11), que no figura en `§9`.
  
  Reparto por fase, alineado con `ROADMAP.md` ("Tipos de alerta por hito", lectura pendiente de confirmación del usuario):
  - Fase 4: mantenimiento próximo, pendiente y vencido (por kilometraje), vida útil de llantas (por kilometraje) y garantías próximas a vencer (por fecha). Por tanto, el núcleo del motor admite desde la Fase 4 condiciones por kilometraje y por fecha.
  - Fase 5: licencias próximas a vencer y vencidas, puntos de licencia, inspecciones semanales pendientes, defectos críticos y documentación pendiente, incluidos los vencimientos de la documentación legal (DU-8).
  - "Vehículos fuera de servicio": sin hito asignado (`ROADMAP.md`; C12, P23).
  
  Origen: `§9`, DU-5, DU-8, DU-10, `ROADMAP.md`.
- **RF-ALR-03**: cada alerta tiene tipo, prioridad, fecha de generación, vehículo o conductor relacionado, descripción, estado, responsable y fecha de resolución. Las alertas de documentos de nivel empresa se relacionan con la empresa (C27). Origen: `§9`, DU-10.
- **RF-ALR-04**: la prioridad es una de 5: Informativa, Baja, Media, Alta o Crítica. Qué prioridad recibe cada tipo o umbral, y si es configurable, depende de P39. Origen: `§9`.
- **RF-ALR-05**: hay un centro de notificaciones dentro de la aplicación con las alertas visibles para el usuario, filtrables por tipo, prioridad, estado y vehículo o conductor. Qué alertas ve cada rol depende de P23. Origen: `§9`, `§14`.
- **RF-ALR-06**: el motor no crea una segunda alerta abierta para el mismo evento. Qué es el "mismo evento" depende de P40. Origen: `§9`.
- **RF-ALR-07**: una alerta cambia de estado y se resuelve registrando responsable y fecha de resolución. Los estados y si la resolución es automática o manual dependen de P23. Origen: `§9`.
- **RF-ALR-08**: el ADS configura umbrales e intervalos de alerta (mantenimiento, llantas, licencias, puntos de licencia, documentos y garantías) sin modificar código. Si el número de umbrales de llanta es fijo (tres) o configurable depende de P39. Las validaciones de rango de esta configuración son SUP-12. Origen: `§11`, `§17.4`, DU-10.
- **RF-ALR-09**: la entrega de notificaciones admite canales adicionales sin cambiar la lógica de generación. En la primera versión solo hay canal en la aplicación; el envío real por correo depende de P22 y WhatsApp queda para más adelante. Origen: `§9`, `PROJECT.md` Excluido.

#### 2.9 DSH — Dashboard y reportes
- **RF-DSH-01**: el dashboard inicial (Fase 3) muestra tres indicadores (DU-20):
  - (a) número de vehículos en cada uno de los 5 estados, desglosado por tipo de unidad;
  - (c) vehículos sin lectura de kilometraje en los últimos N días. N es configurable y vale **15 días** en una instalación nueva (DU-38; hasta el 2026-11-25 no tenía valor). Al cambiar N, el indicador usa el valor nuevo en la siguiente consulta y el cambio queda auditado (DU-19);
  - (d) kilometraje recorrido por cada vehículo en el período.
  
  Las cifras las calcula el backend (RF-DSH-06). Siguen en P33: el límite exacto de "N días" en (c) (si cuenta el día de hoy y desde qué hora), si la aprobación de una corrección a la baja cuenta como lectura en (c), qué significa exactamente "kilometraje recorrido en el período" en (d), qué período usa (d), si las unidades remolcadas, que no tienen lecturas (DU-25), entran en (c) y si cuentan las unidades dadas de baja. Origen: DU-6, DU-10, DU-20, DU-38.
- **RF-DSH-02**: el dashboard gerencial muestra los 10 indicadores de `§10`: total, disponibles, asignados, en mantenimiento y fuera de servicio, mantenimientos próximos y vencidos, llantas próximas a reemplazo, inspecciones pendientes y licencias próximas a vencer. Origen: `§10`.
- **RF-DSH-03**: el dashboard gerencial muestra gráficos de costos de mantenimiento por mes, costos por vehículo, historial de mantenimientos, disponibilidad de la flota, vida útil de llantas e incidencias reportadas. La fórmula de disponibilidad depende de P27 y la definición de incidencias de P21. Origen: `§10`.
- **RF-DSH-04**: los indicadores y gráficos se filtran por rango de fechas y por vehículo. Origen: `§10`.
- **RF-DSH-05**: la GER, el ADF y el ADS consultan reportes de costos. Los reportes concretos y el formato de exportación dependen de P27. Origen: `§11`, `§16` Fase 7.
- **RF-DSH-06**: el backend calcula todas las cifras; el frontend no recalcula reglas de negocio. Origen: `§17.6`, `§17.7`.
- **RF-DSH-07**: el estado "suspendido por seguridad" no figura entre los indicadores de `§10`. En el dashboard inicial sí aparece, porque (a) cuenta los 5 estados (DU-20); si se añade al gerencial depende de P27.

#### 2.10 USR — Usuarios, roles y permisos
- **RF-USR-01**: el acceso exige autenticación con usuario local y contraseña (DU-14) [R3]:
  - la contraseña tiene al menos 12 caracteres; una más corta se rechaza al crearla o cambiarla;
  - no hay segundo factor (2FA) ni integración con un directorio corporativo, por decisión del usuario;
  - tras un número de intentos fallidos consecutivos, la cuenta queda bloqueada temporalmente; durante el bloqueo, ni la contraseña correcta permite entrar. El número de intentos y la duración no tienen valor hasta que el usuario los fije (P25), y se configuran sin modificar código (si desde la aplicación o por variables de entorno lo decide la arquitectura);
  - el resto de la política "robusta" (contraseñas comunes, parecidas al usuario, solo numéricas, caducidad) depende de P25.

  Origen: `§2`, `§13`, DU-14.
- **RF-USR-02**: el ADS crea, modifica y desactiva usuarios y les asigna rol. Un usuario con historial no se borra físicamente. El alta, la modificación y la desactivación de usuarios y la asignación o retirada de roles quedan auditadas (DU-19) [R3]. Origen: `§11`, `§12`, DU-19.
- **RF-USR-03**: existen los 5 roles fijos de `§11` con sus permisos; no se crean ni se editan roles desde la aplicación (DU-13). Cada usuario tiene exactamente un rol: una petición que asigne un segundo rol a un usuario se rechaza (DU-28). El ADS tiene acceso completo. Los permisos de las funciones sin dueño (SUP-03) dependen de P24 [R3]. Origen: `§11`, DU-13, DU-28.
- **RF-USR-04**: el backend comprueba el permiso en cada operación y por recurso. Una operación no permitida se rechaza aunque se invoque directamente contra la API, sin pasar por la interfaz [R3]. Origen: `§11`.
- **RF-USR-05**: la GER no puede crear, modificar ni anular información operativa. Origen: `§11`.
- **RF-USR-06**: el conductor solo accede a sus asignaciones, sus inspecciones y sus novedades. Origen: `§11`.
- **RF-USR-07**: la sesión caduca por inactividad y el usuario puede cerrarla. En los equipos compartidos, cada persona usa su propia sesión y la caducidad es corta (DU-27). Los tiempos dependen de P25 y a qué usuarios o equipos se aplica la caducidad corta, de P48 [R3]. Origen: `§13`, DU-27.
- **RF-USR-08**: la interfaz oculta las opciones no permitidas. Ocultarlas no sustituye a RF-USR-04. Origen: `§11`.
- **RF-USR-09 — Separación de funciones** [SO][R3]: en las operaciones que requieren solicitud y autorización, el backend rechaza que las autorice el mismo usuario que las solicitó. Son, por ahora: la corrección de kilometraje a la baja (RN-02), la autorización de una asignación (RN-28), la liberación de un vehículo bloqueado (RN-29), la modificación de una inspección finalizada (RN-16) y, si P57 la hace pasar por RN-02, la anulación o corrección de un enganche. Excepción (DU-18): el ADS puede autorizar su propia solicitud solo si indica un motivo; una autorización del ADS sobre su propia solicitud sin motivo, o con un motivo vacío o de solo espacios, se rechaza. La auditoría registra que se aplicó la excepción, el usuario y el motivo. La excepción aplica también a la corrección de kilometraje (DU-34). En la corrección de kilometraje se exige además que el autorizador tenga un rol distinto del solicitante (un ADF no autoriza la corrección de otro ADF), salvo el ADS con motivo auditado, que puede solicitar y autorizar la suya (RF-VEH-08, DU-34). Por DU-36, en todas las operaciones de la lista:
  - la excepción solo se acepta si el usuario era ADS al solicitar y lo es al autorizar. Por eso el sistema conserva el rol que tenía el solicitante en el momento de la solicitud. Un usuario que solicitó con otro rol y después pasó a ADS, o un ADS que solicitó y después dejó de serlo, no autoriza su propia solicitud, ni siquiera con motivo;
  - un ADS que autoriza la solicitud de otro ADS hace una autorización ordinaria: no se le pide motivo de excepción, la auditoría no la marca como excepción y, en la corrección de kilometraje, la regla del rol distinto no la impide.

  Quién es el solicitante de una liberación sigue en P10. Con qué rol del solicitante (el de la solicitud o el actual) se comprueba el rol distinto en la corrección de kilometraje cuando el solicitante cambió de rol sigue en P46 [SO][R3]. Origen: DU-18, DU-34, DU-36, `§3`, `§6` R4 y R6, `§8`, C14.
- **RF-USR-10 — Acceso de red** [R3]: el sistema solo se usa desde la red interna de la empresa, sin acceso remoto, y siempre por HTTPS con un certificado interno (DU-14). Quién emite el certificado depende de P25. Origen: DU-9, DU-14.

#### 2.11 AUD — Auditoría y trazabilidad
- **RF-AUD-01**: cada operación auditada registra usuario, fecha y hora, tipo de operación, registro afectado, valores anteriores, valores nuevos y dirección IP cuando esté disponible [R3]. Origen: `§12`.
- **RF-AUD-02**: desde la Fase 3 quedan auditadas al menos las operaciones que la especificación exige expresamente que estén autorizadas, sean trazables o no se borren:
  - corrección de kilometraje a la baja (`§3`)
  - modificación de una inspección finalizada (`§6` R4)
  - liberación de un vehículo bloqueado (`§6` R6)
  - anulaciones lógicas (`§12`)
  
  Además, por DU-19, desde la Fase 3:
  - toda alta, modificación y anulación o baja de usuarios, de la asignación de roles a usuarios (los roles son fijos, DU-13), de vehículos, de lecturas de kilometraje, de lecturas de horas de horómetro (DU-39) y de enganches;
  - todo cambio de configuración (catálogos, umbrales, intervalos, parámetros de acceso);
  - la aplicación de la excepción de separación de funciones del ADS (RF-USR-09).
  
  Cada fase posterior amplía el mismo criterio (alta, modificación y anulación) a sus módulos; la lista concreta de cada fase se fija al crear sus tareas (P26). Origen: `§12`, DU-4, DU-18, DU-19.
- **RF-AUD-03**: los mantenimientos, inspecciones, asignaciones y registros de kilometraje no se eliminan físicamente desde la aplicación; se anulan de forma lógica con usuario, fecha y motivo. Quién puede anular cada tipo de registro depende de P47. Origen: `§12`.
- **RF-AUD-04**: ningún rol puede modificar ni borrar registros de auditoría desde la aplicación [R3]. Origen: `§12`, `security-policy.md`.
- **RF-AUD-05**: el ADS consulta la auditoría con filtros por usuario, fechas, tipo de operación y registro afectado (Fase 7). Quién más la consulta y cuánto se retiene se decide en la Fase 7 (DU-19, P26). Origen: `§11`, DU-4, DU-19.

#### 2.12 INF — Infraestructura y respaldo
- **RF-INF-01**: el sistema se despliega en la infraestructura de la empresa con Docker Compose. Frontend, backend y base de datos van en contenedores independientes (`§2`). El servicio de tareas programadas forma parte del despliegue con Docker Compose; su topología (trabajador, planificador, intermediario) la fija ADR-001. Origen: `§1`, `§2`.
- **RF-INF-02**: los datos de la base de datos y los archivos subidos (fotos y facturas) persisten en volúmenes y sobreviven a la recreación de los contenedores. El volumen esperado y la retención de los archivos dependen de P59. Origen: `§2`, `§16` Fase 8.
- **RF-INF-03**: la configuración y los secretos se leen de variables de entorno. Solo se versiona un `.env.example` sin valores [R3]. Origen: `§2`, `§13`.
- **RF-INF-04**: existe un procedimiento documentado de respaldo y restauración de la base de datos y de los archivos, probado restaurando un respaldo real. Valores provisionales de DU-15, hasta que los confirme TI: un respaldo diario, retención de 30 días, copia guardada en otra máquina distinta del servidor y una pérdida máxima de datos (RPO) de 24 h. El RTO depende de P28. Origen: `§2`, `§16` Fase 8, DU-15.
- **RF-INF-05**: existe documentación de instalación y operación. Origen: `§16` Fase 8.
- **RF-INF-06**: la API REST está documentada. Origen: `§2`.
- **RF-INF-07**: la evolución del esquema se gestiona con migraciones de Django. Origen: `§13`.

#### 2.13 UI — Interfaz transversal
- **RF-UI-01**: menú lateral con acceso a los módulos permitidos para el rol. Origen: `§14`.
- **RF-UI-02**: tablas con filtros, búsqueda y paginación en los listados de cada módulo. Origen: `§2`, `§14`.
- **RF-UI-03**: formularios con validación y mensajes de error comprensibles por campo. Las reglas de negocio las decide el backend (C17). Origen: `§2`, `§14`, `§17.6`.
- **RF-UI-04**: indicadores visuales de estado en vehículos, alertas, llantas, documentos y licencias. Origen: `§14`.
- **RF-UI-05**: historial por vehículo (RF-VEH-04), calendario de mantenimientos (RF-MNT-15) y centro de notificaciones (RF-ALR-05). Origen: `§14`.
- **RF-UI-06**: la interfaz se usa en navegador dentro de la red de la empresa, con conexión al servidor. No hay versión para celular ni modo sin conexión: la aplicación no guarda datos de negocio en el navegador para trabajar sin servidor (DU-9). Es responsive (`§2`) dentro de los equipos que fije P58. Origen: `§2`, `§14` matizado por DU-9.

### 3. Requerimientos no funcionales

Las cifras marcadas SUPUESTO son propuestas para tener una meta verificable. No son requisitos del usuario hasta que este las confirme.

- **RNF-01 — Autenticación y sesiones [R3]**:
  - Autenticación con librerías estándar del stack.
  - Contraseñas con hash adaptativo (argon2id o bcrypt).
  - Sesiones o tokens con caducidad y rotación.
  - Contraseñas de al menos 12 caracteres (DU-14).
  - Bloqueo temporal de la cuenta ante intentos fallidos repetidos (DU-14; la opción de "retardo progresivo" del análisis queda descartada).
  - Sin 2FA, por decisión del usuario (DU-14). Es un riesgo aceptado por el usuario: la cuenta del ADS, que tiene acceso completo y puede saltarse la separación de funciones (DU-18), queda protegida solo por la contraseña, el bloqueo y el acceso restringido a la red interna.
  - Número de intentos, duración del bloqueo y tiempos de sesión dependen de P25.
  
  Origen: `§2`, `§13`, `security-policy.md`.
- **RNF-02 — Autorización [R3]**:
  - Denegar por defecto y comprobar en el servidor en cada operación y por recurso, para evitar accesos a registros ajenos (IDOR).
  - Mínimo privilegio por rol.
  
  Origen: `§11`, `security-policy.md`.
- **RNF-03 — Protección web [R3]**:
  - Protección contra CSRF y XSS.
  - Cabeceras de seguridad.
  - Toda entrada validada en tipo, rango, longitud y formato, en la aplicación y en la base de datos.
  - Consultas parametrizadas.
  - Archivos subidos validados en tipo y tamaño, y nunca ejecutables.
  
  Origen: `§2`, `§13`, `security-policy.md`.
- **RNF-04 — Secretos [R3]**: ningún secreto en el código, el repositorio, los logs ni los mensajes de error. Se leen de variables de entorno. Origen: `§2`, `§13`.
- **RNF-05 — Integridad de datos**:
  - Las reglas de integridad se aplican en la aplicación y, donde sea posible, como restricciones de la base de datos.
  - Las operaciones que modifican varios registros son transaccionales: todo o nada.
  - No quedan estados inconsistentes, como un vehículo "Asignado" sin asignación activa o una llanta en dos posiciones.
  
  Origen: `§2` Backend, `§13`, `§17.8`.
- **RNF-06 — Auditoría [R3]**:
  - El registro de auditoría no se puede alterar desde la aplicación.
  - Las marcas de tiempo vienen del servidor, nunca del cliente, y se muestran en `America/Guayaquil`.
  - La auditoría no guarda contraseñas ni secretos en los valores anteriores y nuevos.
  
  Origen: `§12`, DU-2, `security-policy.md`.
- **RNF-07 — Logs y errores**:
  - Logs de aplicación con nivel, fecha, módulo e identificador de petición.
  - Manejo centralizado de errores.
  - Mensajes accionables al usuario, sin trazas, SQL ni rutas internas.
  - Los logs no contienen datos personales ni secretos.
  
  Origen: `§13`, `coding-standards.md` §5.
- **RNF-08 — Protección de datos personales [R3]**:
  - Afecta a identificación, teléfono, correo y licencia del conductor, a los datos de los usuarios, a la dirección IP de la auditoría y a las fotografías, que pueden mostrar personas.
  - Minimizar los datos recogidos.
  - Acceso solo por rol autorizado.
  - Cifrado en tránsito (TLS, con el certificado interno de DU-14) dentro de la red de la empresa y, cuando aplique, en reposo.
  - Retención definida: la de fotos y facturas se pregunta en P59; la de la auditoría, en P26.
  - Ningún dato personal en los logs (DU-21, RNF-07).
  - Estas buenas prácticas se aplican desde ya por decisión del usuario (DU-21, opción (b) de P32). Antes de la Fase 5 (conductores), el área legal revisa el tratamiento; la aplicabilidad y las obligaciones concretas de la Ley Orgánica de Protección de Datos Personales de Ecuador siguen **a verificar** hasta esa revisión.
  
  Origen: `security-policy.md`, `ROADMAP.md` Riesgos, DU-21.
- **RNF-09 — Rendimiento**:
  - **SUPUESTO (pendiente de confirmar, P2 y P43)**: con el volumen que el usuario indique en P2, los listados paginados y la ficha del vehículo responden en menos de 2 s y el dashboard en menos de 3 s, en la red interna y en condiciones normales.
  - La evaluación programada de alertas termina antes de su siguiente ejecución.
  
  Origen: no figura en la especificación; meta propuesta para que sea verificable.
- **RNF-10 — Disponibilidad**:
  - **SUPUESTO (pendiente de confirmar, P43)**: disponible durante el horario operativo de la planta.
  - Los servicios se reinician solos tras un fallo o un reinicio del servidor.
  - Las tareas programadas no ejecutadas por una caída se recuperan en la siguiente ejecución, sin perder alertas ni duplicarlas.
  
  Origen: `§2`, `§9`.
- **RNF-11 — Respaldo y recuperación**:
  - Respaldos automáticos de la base de datos y de los archivos subidos, con restauración probada.
  - Provisional hasta que lo confirme TI (DU-15): frecuencia diaria, retención de 30 días, copia en otra máquina y RPO máximo de 24 h.
  - El RTO depende de P28.
  
  Origen: `§2`, `§16` Fase 8.
- **RNF-12 — Usabilidad en el equipo de trabajo de planta** (reescrito el 2026-11-24 por DU-9; la versión anterior pedía teléfono y borrador local):
  - Las pantallas de inspección, entrega, devolución y novedades se completan en el navegador del equipo que fije P58, en la resolución mínima en píxeles que fije P58, sin desplazamiento horizontal.
  - Todas requieren conexión al servidor (DU-9). No hay versión para celular, ni borrador local, ni modo sin conexión. Lo único que se conserva es lo que el servidor ya confirmó.
  - Controles táctiles, contraste al aire libre y captura de foto con cámara solo aplican si P58 incluye tableta; si no, la foto se adjunta como archivo.
  
  Origen: `§2` Frontend (responsive), `§14` matizado por DU-9 (C25).
- **RNF-13 — Accesibilidad**: **SUPUESTO (pendiente de confirmar, P42)**: WCAG 2.1 nivel AA como referencia. Las condiciones de campo (sol, guantes) dependen del equipo de P58. Origen: `§14`, sin nivel explícito.
- **RNF-14 — Localización**:
  - Interfaz en español.
  - Fechas y horas en `America/Guayaquil`.
  - Importes en USD con dos decimales.
  - Los cálculos por fecha (vencimientos y semana de inspección) usan esa zona horaria.
  - Otros idiomas y formatos numéricos dependen de P28.
  
  Origen: DU-2.
- **RNF-15 — Mantenibilidad**:
  - Estructura modular por aplicaciones (`§15`), sin lógica de negocio duplicada entre frontend y backend.
  - El backend es la fuente de verdad.
  - Migraciones versionadas.
  - Pruebas unitarias y de integración según `testing-policy.md`.
  - Parámetros de negocio (intervalos, umbrales y plantillas) configurables sin tocar código.
  
  Origen: `§2`, `§13`, `§15`, `§17.4` a `§17.7`.
- **RNF-16 — Despliegue local y portabilidad**:
  - Funciona en la infraestructura de la empresa sin depender de servicios en Internet para operar. Las notificaciones externas son la excepción y quedan sujetas a P22.
  - Un `docker compose up` sobre una máquina limpia, siguiendo la documentación, deja el sistema operativo.
  
  Origen: `§1`, `§2`.
- **RNF-17 — Documentación de la API**: el contrato es la fuente única (`docs/api/openapi.yaml`) y se mantiene sincronizado con la implementación. Origen: `§2`, `CLAUDE.md` regla 2.
- **RNF-18 — Compatibilidad de navegadores**: **SUPUESTO (pendiente de confirmar, P28 y P58)**: últimas dos versiones de Chrome, Edge y Firefox en escritorio y, si P58 incluye tableta, el navegador que fije P58 en ella. Teléfonos excluidos (DU-9).

### 4. Reglas de negocio

Las reglas **[SO]** afectan a la seguridad operativa. "Abierta" significa que el texto de origen no basta para implementarla sin la respuesta indicada.

| ID | Regla | Origen | SO | Depende de |
|---|---|---|---|---|
| RN-01 | No se registra un kilometraje inferior al último confirmado, salvo mediante el procedimiento de RN-02 | `§3` | [SO] | "Confirmado" decidido por DU-16 (RN-49); P5 (subpreguntas: lectura igual, salto máximo, mantenimiento registrado tarde) |
| RN-02 | La corrección a la baja del kilometraje la solicita el ADF (o el ADS) y la autoriza un rol distinto del solicitante (SUP o ADS), salvo el ADS con motivo auditado, que puede solicitar y autorizar la suya (DU-34) si era ADS al solicitarla y lo es al autorizarla (DU-36). Un ADS autoriza de forma ordinaria la de otro ADS (DU-36). Lleva motivo obligatorio y queda auditada con valores anterior y nuevo y motivo | `§3`, `§12`, DU-16, DU-18, DU-34, DU-36 | [SO] (decidida) | P5 (subpreguntas: límite de la corrección, corrección pendiente, cambio de instrumento) |
| RN-03 | El vehículo está en uno y solo uno de los 5 estados de `§3` | `§3` | [SO] | Transiciones en RN-47 (DU-17); P4 (subpreguntas) |
| RN-04 | Los intervalos de mantenimiento son configurables por plan (vehículo o modelo), sin valores fijos para todos los vehículos | `§4`, `§17.4` | | P8 (precedencia) |
| RN-05 | Los valores de ejemplo de la especificación no son valores definitivos | `§4`, `§5`, `§17.3` | | — |
| RN-06 | El sistema calcula automáticamente el kilometraje restante hasta el siguiente mantenimiento | `§4` | | P41 |
| RN-07 | Se generan alertas de mantenimiento próximo, pendiente y vencido | `§4`, `§9` | [SO] | P9 |
| RN-08 | Kilometraje de retiro estimado de una llanta = kilometraje de instalación + vida útil estimada | `§5` | | P14 (reinstalaciones) |
| RN-09 | Se alerta al consumir porcentajes configurables de la vida útil de una llanta (75 %, 90 % y 100 % como valores iniciales) | `§5` | [SO] | P39 |
| RN-10 | La vida útil por kilometraje es una estimación administrativa: no reemplaza la inspección física y no impide retirar antes una llanta | `§5` | [SO] | — |
| RN-11 | Cada movimiento de una llanta (instalación, rotación, cambio de posición, reparación, retiro) conserva su historial | `§5` | | — |
| RN-12 | Una llanta está, como mucho, en una posición de un vehículo a la vez, y una posición tiene como mucho una llanta montada. Es integridad física derivada de `§5` y `§17.8`, no una regla nueva | `§5`, `§17.8` | | P13 |
| RN-13 | Cada camión debe tener su inspección semanal | `§6` R1 | [SO] | P15, P16 |
| RN-14 | El sistema identifica las inspecciones pendientes | `§6` R2 | [SO] | P16 |
| RN-15 | Se registra quién realizó cada inspección; en un equipo compartido, con la sesión propia de cada persona (DU-27) | `§6` R3, DU-27 | | — (P48 respondida por DU-27) |
| RN-16 | Una inspección finalizada no se modifica sin autorización y trazabilidad; quien la solicita no la autoriza, salvo la excepción del ADS (RN-48), y la modificación queda auditada | `§6` R4, DU-18, DU-19 | [SO] | P10, P24 (rol que autoriza) |
| RN-17 | Las observaciones críticas de una inspección generan alertas | `§6` R5 | [SO] | P10 |
| RN-18 | Una condición crítica de seguridad debe poder bloquear la asignación del vehículo hasta su revisión y liberación autorizada | `§6` R6 | [SO] | P10, P17 |
| RN-19 | No se asigna un camión a un conductor con licencia vencida | `§7`, `§8` R5 | [SO] | P44 (vencimiento durante la asignación) |
| RN-20 | No se asigna un camión a un conductor sin la categoría de licencia correspondiente al vehículo, según la correspondencia configurable tipo de unidad y capacidad de carga → categorías (RF-DRV-09), que con DU-12 cubre también motos y camionetas (categorías A y B). C hasta 3.500 kg de capacidad de carga inclusive, E por encima (desde 3.501 kg, sin hueco); tractocamión y volqueta, E. Si el vehículo no tiene fila aplicable, la asignación se rechaza. Sin equivalencias implícitas precargadas | `§7`, DU-10, DU-12, DU-29 | [SO] (decidida en parte) | P7 (camioneta, A1, filas solapadas, cambio con asignaciones activas), P53 (combinaciones) |
| RN-21 | Se alerta del vencimiento de licencias en intervalos configurables (6, 3 y 1 mes antes y al vencer, como valores iniciales) | `§7` | [SO] | P40 |
| RN-22 | Un camión no puede tener dos asignaciones activas simultáneas | `§8` R1 | [SO] | P20 (qué es "activa") |
| RN-23 | Un conductor no puede tener asignaciones incompatibles | `§8` R2 | [SO] | P20 (abierta: sin definición) |
| RN-24 | No se asigna un camión fuera de servicio | `§8` R3 | [SO] | — |
| RN-25 | No se asigna un camión con inspección crítica pendiente | `§8` R4 | [SO] | P17 (abierta: significado) |
| RN-26 | Las asignaciones conservan su historial | `§8` R6 | | — |
| RN-27 | En la entrega se registran la condición física y el kilometraje; en la devolución, una nueva revisión y las novedades. Su efecto sobre la asignación está sin decidir (lista de abajo) | `§8` | [SO] | P38, P10, P21 |
| RN-28 | La asignación tiene un responsable de autorización; el Supervisor autoriza asignaciones, y quien la creó no la autoriza, salvo la excepción del ADS (RN-48) | `§8`, `§11`, DU-18 | [SO] | P20 |
| RN-29 | La liberación de un vehículo bloqueado la autoriza el Supervisor, con la separación de funciones de RN-48 | `§6` R6, `§11`, DU-18 | [SO] | P10 |
| RN-30 | No se generan alertas duplicadas para el mismo evento | `§9` | | P40 |
| RN-31 | Los permisos se verifican en el backend, no solo ocultando opciones | `§11` | | — |
| RN-32 | La Gerencia no modifica información operativa | `§11` | | — |
| RN-33 | El conductor consulta solo sus asignaciones | `§11` | | P24 |
| RN-34 | Las operaciones críticas quedan auditadas: las que nombra la especificación más toda alta, modificación y anulación de usuarios, roles, vehículos, kilometraje y enganches, y todo cambio de configuración, ampliado en cada fase (RF-AUD-02) | `§12`, DU-19 | | P26 (retención y consulta, Fase 7; lista de cada fase posterior) |
| RN-35 | Mantenimientos, inspecciones, asignaciones y registros de kilometraje no se eliminan físicamente: anulación lógica con historial | `§12` | | P47 |
| RN-36 | El backend es la fuente de verdad; no se duplica lógica entre frontend y backend | `§17.6`, `§17.7` | | — |
| RN-37 | La integridad de la información es prioritaria: validación en la aplicación y en la base de datos, y transacciones | `§2`, `§13`, `§17.8` | | — |
| RN-38 | Se controla la documentación legal de la empresa y de cada unidad (catálogo de tipos de documento con la lista precargada de DU-10 y DU-31: autorización de cuenta propia, habilitación, póliza de responsabilidad civil, matrícula con SPPAT, revisión técnica AMT y COR de 2 años, que aplica a las unidades de 3.500 kg o más de peso bruto vehicular) y su vencimiento, con alerta "Documentación pendiente". Un COR ausente o vencido solo genera alerta (DU-35, RN-42) | DU-1, DU-7, DU-10, DU-31, DU-35, `§9` | | P30, P60, P61; emisor de la autorización y póliza (DU-30) |
| RN-39 | Fechas y vencimientos se evalúan en `America/Guayaquil`; los importes van en USD | DU-2 | | P12 (IVA), P60 (límite del día) |
| RN-40 | Las plantillas de inspección, los planes de mantenimiento y los umbrales de alerta se configuran sin modificar código | `§4`, `§6`, `§17.4` | | — |
| RN-41 | En una misma asignación, el kilometraje final no es inferior al inicial. Es integridad física derivada de `§8` y `§17.8` (mismo odómetro), no una regla nueva | `§8`, `§17.8` | | P45 (odómetro sustituido) |
| RN-42 | Un documento legal vencido o ausente, de la empresa o de una unidad, incluido el COR, genera alerta y **no bloquea** la asignación ni cambia el estado de la unidad | DU-8, DU-35 | [SO] (decidida) | — |
| RN-43 | Una unidad remolcada está enganchada, como mucho, a un cabezal a la vez, y sus períodos de enganche no se solapan (integridad física). Un cabezal lleva, como mucho, un remolcado a la vez, y solo remolcan el tractocamión (a un semirremolque) y el camión rígido (a un remolque) | DU-10, DU-24, `§17.8` | | P55 (camioneta con remolque) |
| RN-44 | El kilometraje de una unidad remolcada es siempre el derivado del cabezal durante sus períodos de enganche, sin hubodómetro, y alimenta sus cálculos de llantas y mantenimiento | DU-10, DU-25 | [SO] (decidida en parte) | P57 (correcciones, coherencia, kilometraje inicial, anulación, duración cero, quién registra) |
| RN-45 | Tipos de unidad, configuraciones MTOP, categorías de licencia, correspondencia tipo de unidad y capacidad de carga → categorías, y tipos de documento son catálogos configurables sin modificar código, con la normativa de Ecuador precargada | DU-10, DU-29, DU-31, `§11` | | P7, P62 (puntos sin validar de DU-30) |
| RN-46 | La licencia tiene una vigencia de 5 años y el conductor parte de 30 puntos, que son también el máximo rígido del saldo (valores precargados); se alerta cuando el saldo alcanza el umbral configurado | DU-10, DU-32 | | P19 (uso de la vigencia), P52; art. 98 **a verificar** |
| RN-47 | "Asignado" se deriva de la asignación activa y nadie lo pone ni lo quita a mano. "En mantenimiento", "Fuera de servicio" y "Suspendido por seguridad" los pone una persona con motivo; "Fuera de servicio" y "Suspendido por seguridad" solo los cambian el ADF, el SUP y el ADS | DU-17, DU-33 | [SO] (decidida) | P4 (estado inicial, quién pone "En mantenimiento", estado tras cerrar la asignación), P3 |
| RN-48 | Quien solicita una operación crítica no la autoriza. El ADS puede saltarse la regla dejando un motivo obligatorio, que queda auditado; la excepción aplica también a la corrección de kilometraje a la baja, donde además el autorizador es de un rol distinto del solicitante salvo el ADS con motivo auditado (DU-34). La excepción solo vale si el usuario era ADS al solicitar y al autorizar; un cambio de rol posterior no la habilita. Un ADS que autoriza lo que solicitó otro ADS hace una autorización ordinaria (DU-36) | DU-18, DU-34, DU-36, `§3`, `§6`, `§8` | [SO] (decidida) | P46 (rol del solicitante que cuenta para el rol distinto tras un cambio de rol), P10 (solicitante de la liberación) |
| RN-49 | Toda captura de kilometraje (registro manual, entrega, devolución, inspección y mantenimiento) confirma el kilometraje si no es inferior al último confirmado | DU-16 | [SO] (decidida) | P5 (subpreguntas), P57 (unidades remolcadas y enganches) |
| RN-50 | El enganche se registra sea cual sea el estado, la baja o la retención de las dos unidades; su condición se valida solo al asignar. Riesgo aceptado por el usuario | DU-26 | [SO] (decidida) | P54 (efecto en la asignación) |
| RN-51 | La baja de una unidad lleva una fecha que no es futura ni anterior a su fecha de adquisición, y se rechaza mientras la unidad tenga una asignación activa o un enganche abierto, como cabezal o como remolcado | DU-23, DU-37 | [SO] (decidida) | P35 (fecha anterior al último hecho registrado) |
| RN-52 | Solo una unidad motorizada puede tener horómetro. Las lecturas de horas se auditan igual que las de kilometraje | DU-22, DU-39 | [SO] (decidida) | P6 (subpreguntas (1) a (3): capturas, lectura inferior y corrección, sustitución) |

**Reglas que NO existen hasta que el usuario decida**. No se implementan ni como bloqueo ni como permiso por defecto, por `§17.1`. Todas son [SO]:
- Si "En mantenimiento" o "Suspendido por seguridad" impiden asignar (P3). Nótese que "Suspendido por seguridad" sugiere que sí, pero la especificación no lo dice.
- Si un mantenimiento vencido impide asignar (P9).
- Si una llanta que alcanzó su límite estimado impide asignar o pone el vehículo en otro estado (P14).
- Si la falta de la inspección semanal impide asignar (P17).
- Si un conductor con estado laboral distinto de "activo", o desactivado, puede recibir asignaciones (P19).
- Qué ocurre con una asignación activa cuando la licencia vence durante su transcurso (P44), y si la licencia es válida durante todo su día de vencimiento (P60).
- Si el bloqueo por condición crítica es automático o manual (P10).
- Qué combinación de asignaciones es "incompatible" para un conductor y con qué convención de límites de intervalo (P20).
- Qué efecto tiene sobre la asignación una condición física defectuosa registrada en la entrega o una novedad crítica informada en la devolución: impedir la entrega, bloquear el vehículo para la siguiente asignación o solo alertar (P10, P21, P38).
- Si unos puntos de licencia bajos o agotados impiden asignar (P51).
- Si la asignación de un cabezal incluye la unidad remolcada y qué categoría exige la combinación (P53).
- Qué categoría habilita una camioneta (B o C) y si una moto comercial exige A1 (P7, C30).
- Qué pasa con una asignación ya activa cuando el ADS cambia la correspondencia de categorías y el conductor deja de cumplirla, caso análogo a P44 (P7; antes UC-ADS-02 A2 fijaba que "no se modifican solas").
- Si la condición de la unidad remolcada (estado no disponible, baja, retención, inspección crítica pendiente, mantenimiento vencido, falta de inspección) afecta al cabezal enganchado o a su asignación (P54, DB-13 parte 2). Desde DU-26 es el único control de esa condición, porque el enganche no la valida.
- Si las unidades remolcadas deben inspección semanal propia (P56) y si la deben las unidades fuera de servicio o dadas de baja (P15).
- Cómo afectan a un remolcado las correcciones del cabezal (período cerrado o abierto), la coherencia del kilometraje declarado en el enganche con las lecturas del cabezal, y quién anula o corrige un enganche, que baja el kilometraje derivado (P57).
- Cómo se registra la instalación, avería o sustitución de un odómetro, que de otro modo haría retroceder el kilometraje (P5 fuera de una asignación, P45 durante ella; DB-12). El caso del hubodómetro quedó sin objeto (DU-25).
- Si un mantenimiento registrado tarde, con fecha pasada y kilometraje inferior al actual, se acepta como dato histórico o se rechaza (P5, subpregunta nueva del 2026-11-25).
- En qué estado nace una unidad, quién pone y quita "En mantenimiento" y a qué estado vuelve la unidad al cerrarse la asignación o al quitarse un estado manual (P4, subpreguntas del 2026-11-25).
- Qué reglas siguen las lecturas de horómetro (capturas, rechazo de un valor inferior, corrección y sustitución) (P6, subpreguntas (1) a (3)). Que solo las motorizadas lo tienen y que sus lecturas se auditan lo decidió DU-39 (RN-52).
- Si la fecha de baja de una unidad puede ser anterior a su última lectura, asignación o enganche, y si un tipo con unidades puede pasar de motorizado a remolcado (P35). La fecha futura o anterior a la adquisición y la baja con asignación activa o enganche abierto las decidió DU-37 (RN-51).
- Con qué rol del solicitante se comprueba el rol distinto de la corrección de kilometraje cuando el solicitante cambió de rol (P46, subpregunta nueva de DU-36).

Decididas el 2026-11-25. No figuraban en esta lista, sino como preguntas de la sección 7.1 de las que dependían RN-01, RN-02, RN-03, RN-28 y RN-29:
- Qué capturas de kilometraje confirman y quién autoriza la corrección a la baja: DU-16 (RN-02, RN-49).
- Si "Asignado" se pone a mano y quién cambia "Fuera de servicio" y "Suspendido por seguridad": DU-17 (RN-47).
- Si quien solicita puede autorizar: DU-18 (RN-48).

Decididas en la segunda tanda del 2026-11-25 (`CHANGE:respuestas-lotes-2-4-normativa`), que salen de esta lista:
- Si el ADS puede cambiar "Fuera de servicio" y "Suspendido por seguridad": sí, con motivo (DU-33, RN-47, C29).
- Qué estado o condición impide registrar un enganche: ninguna; se valida al asignar (DU-26, RN-50). Riesgo aceptado por el usuario.
- Qué pasa con una unidad sin fila en la correspondencia de categorías: se rechaza la asignación (DU-29, RN-20). Los límites de peso: C hasta 3.500 kg de capacidad de carga inclusive, E por encima (DU-29).
- Precedencia y discrepancias entre hubodómetro y kilometraje derivado: sin objeto, el kilometraje de las remolcadas es siempre el derivado (DU-25, RN-44).

Decididas en el lote 6 del 2026-11-25 (`CHANGE:respuestas-lote6-fase3`):
- Si un usuario que cambió de rol puede usar la excepción del ADS: no; debe ser ADS al solicitar y al autorizar. Un ADS que autoriza lo de otro ADS lo hace de forma ordinaria (DU-36, RN-48).
- Fechas de baja y baja de una unidad en uso: ni futura ni anterior a la adquisición; se rechaza con asignación activa o enganche abierto (DU-37, RN-51).
- Horómetro en remolcadas y auditoría de las horas: las remolcadas no lo tienen; las horas se auditan como el kilometraje (DU-39, RN-52).

Ya **no** están en esta lista:
- Si un documento legal vencido impide asignar. DU-8 lo decidió el 2026-11-24 (no impide; RN-42).
- Cuántas unidades remolcadas puede llevar a la vez un cabezal y qué tipos de unidad pueden remolcar (P55). Se retiró la marca [SO] en la segunda revisión del 2026-11-24 (hallazgo 8 de software-architect): es un hecho físico de la flota, que se registra en el catálogo de reglas de enganche, y su parte legal (qué combinación permite la Tabla MTOP) está en P62. Respondida el 2026-11-25 por DU-24 (un remolcado; tractocamión → semirremolque y camión rígido → remolque; RN-43); solo sigue abierta la camioneta con remolque.

La fase que necesita cada regla (Fase 3 para las subpreguntas de P4, P5, P6, P35 y P46 y para P57; Fase 5 para P56; Fase 6, de asignaciones, para el resto, incluidas las de P7 y P54) no se inicia sin la respuesta. Tampoco se implementa un "permitir" ni un "rechazar" por defecto presentado como regla aprobada.

### 5. Casos de uso por rol

Precondición común a todos los casos: el usuario está autenticado (RF-USR-01) y su rol tiene el permiso, que el backend comprueba (RN-31). Flujo alternativo común (FA-0): si el rol no tiene permiso, el sistema rechaza la operación sin efectos y lo indica. Los casos marcados con P-N tienen pasos que dependen de esa pregunta.

#### 5.1 Administrador del sistema (ADS)

**UC-ADS-01 — Gestionar usuarios y roles** (`§11`) [R3]
- Actor: ADS.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADS crea un usuario con sus datos, su contraseña inicial y uno solo de los 5 roles fijos (DU-13, DU-28).
  2. El sistema valida que el identificador del usuario es único y que la contraseña tiene al menos 12 caracteres (DU-14).
  3. El sistema guarda el usuario y lo audita (DU-19).
  4. El usuario puede autenticarse.
- Flujos alternativos:
  - A1: el identificador ya existe y el sistema lo rechaza.
  - A2: el ADS desactiva un usuario. Sus sesiones dejan de ser válidas y su historial se conserva.
  - A3: el ADS cambia el rol de un usuario y el cambio queda auditado (DU-19).
  - A4: contraseña de menos de 12 caracteres. El sistema la rechaza.
  - A5: un usuario supera el número de intentos fallidos. La cuenta queda bloqueada temporalmente (DU-14); número de intentos y duración según P25. Si el ADS puede desbloquearla antes de tiempo depende de P25.
  - A6: el ADS intenta asignar un segundo rol al mismo usuario. El sistema lo rechaza (DU-28).
- Reglas: RN-31, RN-34, P24, P25.

**UC-ADS-02 — Configurar catálogos** (`§11`)
- Actor: ADS.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADS mantiene los catálogos: tipos de mantenimiento, tipos de combustible, tipos de unidad (RF-VEH-13), configuraciones MTOP (RF-VEH-14), categorías de licencia (RF-DRV-03), correspondencia tipo de unidad y capacidad de carga → categorías (RF-DRV-09, DU-29), tipos de documento (RF-DOC-06) y, cuando se definan, posiciones de llanta.
  2. El ADS crea o desactiva valores.
  3. El sistema guarda los cambios.
- Flujos alternativos:
  - A1: el ADS intenta eliminar un valor en uso. El sistema lo impide y ofrece desactivarlo; los registros históricos conservan el valor.
  - A2: el ADS cambia la correspondencia de categorías. La siguiente validación de asignación usa la nueva. El efecto sobre una asignación ya activa cuyo conductor deja de cumplir la correspondencia no está definido [SO]: lo decide el usuario en P7 y, hasta entonces, no se implementa ni como permiso ni como bloqueo (sección 4, "Reglas que NO existen"). Corregido el 2026-11-24: la versión anterior fijaba que "no se modifican solas", un permitir por defecto.
- Reglas: RN-35, RN-37, RN-40, RN-45, P7, P30, P62.

**UC-ADS-03 — Configurar alertas** (`§11`)
- Actor: ADS.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADS edita los umbrales e intervalos: porcentajes de llantas, intervalos de licencias, antelación de documentos y garantías, umbrales de mantenimiento y, si P39 lo permite, la prioridad por tipo.
  2. El sistema valida los valores con las reglas de rango de SUP-12 (P39).
  3. El sistema guarda los cambios y los aplica en la siguiente evaluación.
- Flujos alternativos:
  - A1: valor fuera de rango; el sistema lo rechaza indicando el rango.
- Reglas: RN-05, RN-09, RN-21, RN-40, RN-46, P23, P39, SUP-12.

**UC-ADS-04 — Configurar la plantilla de inspección** (`§6`)
- Actor: ADS, según SUP-03 (P24).
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADS añade, edita, ordena o desactiva secciones y elementos.
  2. El ADS publica la plantilla.
  3. Las inspecciones nuevas usan la plantilla publicada.
- Flujos alternativos:
  - A1: existen inspecciones finalizadas con la versión anterior. Siguen mostrándose con sus elementos originales (SUP-04, P18).
- Reglas: RN-17, RN-40, P10 (criticidad por elemento).

**UC-ADS-05 — Consultar la auditoría** (`§11`, `§12`, Fase 7) [R3]
- Actor: ADS.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADS filtra por usuario, fecha, operación o registro.
  2. El sistema muestra los registros con sus valores anteriores y nuevos.
- Flujos alternativos:
  - A1: sin resultados. El sistema muestra una lista vacía.
- Reglas: RN-34, P26.

#### 5.2 Administrador de flota (ADF)

**UC-ADF-01 — Registrar un vehículo** (`§3`)
- Actor: ADF.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADF introduce los datos de RF-VEH-01, incluidos tipo de unidad, peso bruto vehicular y capacidad de carga en kg, configuración MTOP y, si la tiene, que la unidad lleva horómetro (DU-22).
  2. El sistema normaliza la placa y valida los obligatorios y la unicidad (RF-VEH-12, DU-23).
  3. El sistema crea la unidad con su estado inicial (subpregunta de P4). Si es motorizada, crea su primer registro de kilometraje; si es remolcada, su kilometraje se derivará siempre de los enganches (RF-ENG-04, DU-25; kilometraje inicial en P57). El alta queda auditada (DU-19).
- Flujos alternativos:
  - A1: placa (normalizada), código o chasis repetidos, o placa de una unidad dada de baja. El sistema rechaza el alta (DU-23).
  - A2: falta un dato obligatorio. El sistema lo rechaza indicando cuál.
  - A3: configuración MTOP que no está en el catálogo o peso no positivo. El sistema lo rechaza.
  - A4: la unidad es de un tipo que no usa datos de carga ni configuración MTOP (por ejemplo, según P35, una moto). El sistema no los pide (DU-12).
  - A5: la unidad es remolcada. El sistema no pide número de motor (DU-23) ni lectura de kilometraje (DU-25), y rechaza que se indique horómetro (DU-39).
- Reglas: RN-03, RN-34, RN-37, RN-45, RN-47, RN-52, P4, P35, P57.

**UC-ADF-11 — Registrar el enganche y el desenganche de una unidad remolcada** (DU-10)
- Actor: ADF, o el rol que fije P24 y P57.
- Precondiciones: el cabezal y la unidad remolcada existen y no están anulados.
- Flujo principal:
  1. El usuario indica el cabezal, la unidad remolcada, la fecha y hora y el kilometraje del cabezal.
  2. El sistema valida que el remolcado no está enganchado a otro cabezal ni tiene un período que se solape, que el cabezal no lleva ya otro remolcado y que la pareja es tractocamión con semirremolque o camión rígido con remolque (RN-43, DU-24), y que el kilometraje declarado es coherente con las lecturas del cabezal (P57). No valida el estado, la baja ni las retenciones de las unidades (RN-50, DU-26).
  3. El sistema registra el enganche abierto.
  4. Al desengancharse, el usuario registra fecha y hora y kilometraje del cabezal; el sistema cierra el período y recalcula el kilometraje, el mantenimiento y las llantas del remolcado (RF-ENG-05).
- Flujos alternativos:
  - A1: el remolcado ya está enganchado. El sistema lo rechaza indicando a qué cabezal.
  - A2: kilometraje o fecha de desenganche anteriores a los del enganche. El sistema lo rechaza.
  - A3: el cabezal ya lleva un remolcado, o la pareja de tipos no es una de las dos admitidas. El sistema lo rechaza (DU-24). Si una camioneta puede remolcar depende de P55.
  - A4: hay que corregir un enganche erróneo. Se anula o se corrige con motivo, con la autorización que fije P57 (equivale a una corrección a la baja, RN-02), y se recalcula el remolcado. Antes remitía a P47.
  - A5: una de las unidades está dada de baja, fuera de servicio, suspendida, en mantenimiento o con una retención abierta. El sistema registra el enganche igualmente (DU-26, riesgo aceptado); la condición se valida al asignar el cabezal (P54).
- Reglas: RN-02, RN-43, RN-44, RN-50, P54, P55, P57.

**UC-ADF-02 — Registrar una lectura de kilometraje** (`§3`)
- Actor: ADF u otro rol según P24.
- Precondiciones: el vehículo existe y no está anulado.
- Flujo principal:
  1. El usuario introduce el kilometraje nuevo y, si quiere, observaciones.
  2. El sistema compara con el último confirmado.
  3. El sistema guarda el registro con el anterior, el usuario y la fecha.
  4. El sistema recalcula mantenimiento y llantas.
- Flujos alternativos:
  - A1: el valor es inferior al último confirmado. El sistema lo rechaza mostrando el último valor y ofrece iniciar una corrección (UC-ADF-03).
  - A2: el valor es igual al último. Si se acepta depende de P5.
  - A3: el valor supera al último en más del salto máximo, si P5 lo establece. El resultado depende de P5.
  - A4: la unidad es remolcada. El sistema rechaza la lectura: su kilometraje es siempre derivado (DU-25, RF-VEH-16).
- Reglas: RN-01, RN-06, RN-44, RN-49, P5.

**UC-ADF-03 — Solicitar una corrección de kilometraje a la baja** (`§3`)
- Actor: ADF o ADS (solicita); SUP o ADS distinto del solicitante (aprueba; DU-16, DU-36), salvo el ADS con motivo auditado, que puede aprobar la suya si era ADS al solicitarla (DU-34, DU-36, A3).
- Precondiciones: existe un registro confirmado que se considera erróneo.
- Flujo principal:
  1. El ADF solicita la corrección con el valor y el motivo, que es obligatorio.
  2. Un SUP o un ADS la aprueba.
  3. El sistema aplica el nuevo valor, conserva el registro anterior marcado como corregido, audita la operación y recalcula.
- Flujos alternativos:
  - A1: el autorizador rechaza la solicitud. No hay cambios y la decisión queda registrada.
  - A2: el ADF solicitante, u otro ADF, intenta autorizar la solicitud. El sistema lo rechaza (DU-16, DU-18).
  - A3: la solicita un ADS y la autoriza él mismo, siendo todavía ADS. Solo se acepta con el motivo de la excepción, que queda auditado (RF-USR-09, DU-18, DU-34); sin motivo, o con un motivo vacío, se rechaza.
  - A4: solicitud sin motivo. El sistema la rechaza.
  - A5: ya hay una corrección pendiente en la unidad, o la corrección baja por debajo de la última lectura válida anterior a la errónea. El resultado depende de P5.
  - A6: la solicita ADS-1 y la autoriza ADS-2. Es una autorización ordinaria: se acepta sin motivo de excepción y no se marca como excepción (DU-36).
  - A7: el solicitante cambió de rol entre la solicitud y la autorización (la pidió como ADF y ahora es ADS, o la pidió como ADS y ya no lo es) e intenta autorizarla él mismo. El sistema lo rechaza, también con motivo (DU-36).
  - A8: el solicitante cambió de rol y otro usuario intenta autorizarla. Si cuenta el rol del solicitante en la solicitud o el actual para la regla del rol distinto depende de P46.
- Reglas: RN-01, RN-02, RN-34, RN-48, P5, P46.

**UC-ADF-04 — Registrar un mantenimiento** (`§4`)
- Actor: ADF.
- Precondiciones: el vehículo existe.
- Flujo principal:
  1. El ADF introduce los datos de RF-MNT-01 y adjunta la factura.
  2. El sistema valida fechas y costos y calcula el costo total (SUP-02).
  3. El sistema guarda el mantenimiento.
  4. Si el mantenimiento corresponde a un plan, el sistema reinicia el cálculo de esa regla.
  5. El sistema resuelve o actualiza la alerta relacionada (P23).
- Flujos alternativos:
  - A1: el kilometraje del mantenimiento es superior al actual del vehículo. Confirma y actualiza el kilometraje de la unidad (DU-16). Si es inferior al actual porque el mantenimiento se registra tarde, con fecha pasada, el resultado depende de P5 [SO].
  - A2: la fecha de vencimiento de la garantía es anterior a la de inicio. El sistema lo rechaza.
  - A3: hay que anular un registro erróneo. El ADF lo anula con motivo (RN-35).
- Reglas: RN-06, RN-07, RN-35, RN-39, P9, P11, P12.

**UC-ADF-05 — Configurar un plan preventivo** (`§4`)
- Actor: ADF.
- Precondiciones: existe el vehículo o el modelo.
- Flujo principal:
  1. El ADF crea un plan para un vehículo o para un modelo, con reglas de tipo e intervalo.
  2. El sistema muestra el kilometraje restante de cada regla en cada vehículo afectado.
- Flujos alternativos:
  - A1: el vehículo tiene a la vez plan propio y plan de su modelo. Se aplica la precedencia de P8.
  - A2: intervalo menor o igual a cero. El sistema lo rechaza.
- Reglas: RN-04, RN-05, RN-06, P8, P41.

**UC-ADF-06 — Gestionar llantas** (`§5`)
- Actor: ADF, según SUP-03 (P24).
- Precondiciones: la llanta está registrada y la posición está libre.
- Flujo principal:
  1. El ADF instala la llanta en vehículo y posición con fecha y kilometraje.
  2. El sistema calcula el kilometraje de retiro estimado y el desgaste.
  3. El ADF puede rotar la llanta, cambiarla de posición, registrar una reparación o retirarla con motivo.
  4. Cada movimiento queda en el historial.
- Flujos alternativos:
  - A1: posición ocupada. El sistema exige retirar o mover antes la llanta montada (RN-12).
  - A2: retiro antes del límite estimado. Se permite (RN-10).
  - A3: instalar en otro camión una llanta ya usada. El cálculo depende de P14.
- Reglas: RN-08 a RN-12, P13, P14.

**UC-ADF-07 — Gestionar conductores y licencias** (`§7`) [R3]
- Actor: ADF.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADF registra al conductor con su licencia y su categoría del catálogo. El saldo de puntos parte del valor precargado (30, DU-10).
  2. Cuando la licencia se renueva, el ADF registra la nueva.
  3. El sistema conserva la anterior en el historial y reevalúa las alertas.
  4. Cuando cambia el saldo de puntos, el ADF lo registra con fecha y origen (P52); el sistema conserva el historial y reevalúa la alerta de puntos.
- Flujos alternativos:
  - A1: identificación repetida. El sistema la rechaza (SUP-11, P19).
  - A2: fecha de vencimiento anterior a la de emisión. El sistema la rechaza.
  - A3: saldo de puntos negativo o superior a 30. El sistema lo rechaza (DU-32).
- Reglas: RN-19, RN-20, RN-21, RN-46, P7, P19, P32, P51, P52, P60.

**UC-ADF-08 — Crear una asignación** (`§8`) [SO]
- Actor: ADF.
- Precondiciones: el vehículo y el conductor existen.
- Flujo principal:
  1. El ADF indica vehículo, conductor, salida prevista y motivo.
  2. El sistema valida RN-19, RN-20, RN-22, RN-23, RN-24 y RN-25. Los documentos legales vencidos no se validan como bloqueo (RN-42).
  3. La asignación queda pendiente de autorización (UC-SUP-01).
- Flujos alternativos:
  - A1: no se cumple alguna regla. El sistema rechaza la asignación nombrando cada regla incumplida. Incluye el caso de un vehículo sin fila aplicable en la correspondencia de categorías (DU-29).
  - A2: la asignación tiene fecha futura. Se admite o no según P20.
  - A3: el vehículo es un cabezal con una unidad remolcada enganchada. Qué se asigna y qué se valida depende de P53 y P54.
- Reglas: RN-19 a RN-28, RN-42, P3, P9, P17, P20, P51, P53, P54.

**UC-ADF-09 — Gestionar la documentación legal de la empresa y de las unidades** (DU-1, DU-8, DU-10)
- Actor: ADF, según SUP-03 (P24).
- Precondiciones: el tipo de documento existe en el catálogo; si es de nivel unidad, la unidad existe y el tipo aplica a su tipo de unidad.
- Flujo principal:
  1. El ADF registra o renueva un documento de la empresa o de una unidad, con la fecha de vencimiento que figura en el documento si el tipo vence.
  2. El sistema actualiza su estado y reevalúa la alerta "Documentación pendiente".
- Flujos alternativos:
  - A1: vencimiento anterior a la emisión. El sistema lo rechaza.
  - A2: tipo de documento que no aplica al tipo de unidad. El sistema lo rechaza.
  - A3: el documento vence. Se genera la alerta; la unidad sigue asignable por este motivo (RN-42).
- Reglas: RN-38, RN-42, RN-45, P30, P60, P61.

**UC-ADF-10 — Consultar costos y garantías** (`§4`, `§11`)
- Actor: ADF.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADF filtra los mantenimientos por vehículo y fechas.
  2. El sistema muestra los costos totales y las garantías vigentes.
- Reglas: RN-39, P12.

**UC-ADF-12 — Cambiar el estado operativo de una unidad** (`§3`, DU-17, DU-33) [SO] · nuevo el 2026-11-25
- Actor: ADF, SUP o ADS para "Fuera de servicio" y "Suspendido por seguridad" (DU-33); para "En mantenimiento", el rol que fije P4.
- Precondiciones: la unidad existe y no está dada de baja.
- Flujo principal:
  1. El usuario elige el estado nuevo e indica el motivo, que es obligatorio.
  2. El sistema registra el cambio con el estado anterior y el nuevo, el usuario, la fecha y hora del servidor y el motivo, y lo audita (DU-19).
- Flujos alternativos:
  - A1: el usuario intenta poner o quitar "Asignado" a mano. El sistema lo rechaza: ese estado se deriva de la asignación activa (RN-47).
  - A2: un rol distinto del ADF, el SUP y el ADS (es decir, CON o GER) intenta poner o quitar "Fuera de servicio" o "Suspendido por seguridad". El sistema lo rechaza (DU-17, DU-33; C29 resuelto).
  - A3: cambio sin motivo. El sistema lo rechaza.
  - A4: la unidad tiene una asignación activa. El resultado depende de P3 y P4.
  - A5: se quita "Suspendido por seguridad". Si equivale a la liberación de UC-SUP-03 depende de P4 y P10 (C23).
- Reglas: RN-03, RN-34, RN-47, P3, P4, P10.

**UC-ADF-13 — Dar de baja una unidad** (`§12`, DU-23, DU-37) [SO] · nuevo el 2026-11-25
- Actor: ADF (y el ADS, por la convención de la sección 2).
- Precondiciones: la unidad existe y no está dada de baja.
- Flujo principal:
  1. El usuario indica el motivo y la fecha de baja, que son obligatorios.
  2. El sistema comprueba que la fecha no es futura ni anterior a la fecha de adquisición de la unidad, y que la unidad no tiene una asignación activa ni un enganche abierto, como cabezal o como remolcado (RN-51).
  3. El sistema marca la unidad como dada de baja, conserva todo su historial y audita la operación (DU-19).
- Flujos alternativos:
  - A1: falta el motivo o la fecha. El sistema lo rechaza (DU-23).
  - A2: la fecha es futura o anterior a la adquisición. El sistema lo rechaza indicando la causa (DU-37).
  - A3: la unidad tiene una asignación activa (desde la Fase 6) o un enganche abierto. El sistema rechaza la baja e indica qué hay que cerrar antes: la asignación o el enganche, y con qué unidad (DU-37).
  - A4: la fecha es anterior a la última lectura, asignación o enganche de la unidad. El resultado depende de P35.
- Reglas: RN-51, P35.

#### 5.3 Supervisor (SUP)

**UC-SUP-01 — Autorizar una asignación** (`§8`, `§11`) [SO]
- Actor: SUP.
- Precondiciones: hay una asignación pendiente de autorización.
- Flujo principal:
  1. El SUP revisa la asignación.
  2. El sistema vuelve a validar las reglas en ese momento, porque el estado pudo cambiar.
  3. El SUP autoriza y el sistema registra al autorizador.
- Flujos alternativos:
  - A1: el SUP la rechaza con motivo.
  - A2: las reglas ya no se cumplen. El sistema impide la autorización.
  - A3: el SUP es también quien la creó. El sistema rechaza la autorización (DU-18). Solo el ADS puede autorizar una asignación creada por él mismo, indicando el motivo de la excepción, que queda auditado (RF-USR-09).
- Reglas: RN-22 a RN-28, RN-48, P20.

**UC-SUP-02 — Revisar inspecciones** (`§6`, `§11`)
- Actor: SUP.
- Precondiciones: hay inspecciones finalizadas.
- Flujo principal:
  1. El SUP lista las inspecciones, con filtro de las que tienen observaciones o defectos.
  2. El SUP abre una, ve resultados y fotos y la marca como revisada.
- Flujos alternativos:
  - A1: hay que corregir una inspección finalizada. Se hace con el procedimiento autorizado y auditado (RN-16).
- Reglas: RN-14, RN-16, RN-17, P10.

**UC-SUP-03 — Liberar un vehículo bloqueado por condición crítica** (`§6` R6, `§11`) [SO]
- Actor: SUP.
- Precondiciones: el vehículo está bloqueado por una condición crítica (P10).
- Flujo principal:
  1. El SUP revisa la condición y registra la liberación con motivo.
  2. El sistema desbloquea la asignación del vehículo, audita la liberación y resuelve la alerta (P23).
- Flujos alternativos:
  - A1: la condición no está resuelta. El SUP no libera y el vehículo sigue bloqueado.
  - A2: la liberación exige un mantenimiento previo registrado. Depende de P36.
  - A3: quien pide la liberación intenta autorizarla él mismo. El sistema lo rechaza, salvo la excepción del ADS con motivo auditado (RN-48). Quién "pide" una liberación depende del flujo de P10.
- Reglas: RN-18, RN-29, RN-34, RN-48, P10, P36.

**UC-SUP-04 — Gestionar novedades** (`§11`)
- Actor: SUP.
- Precondiciones: existen novedades reportadas.
- Flujo principal:
  1. El SUP consulta las novedades abiertas.
  2. El SUP las clasifica o asigna y las cierra con una resolución.
- Los estados y el flujo se definen en P21.
- Reglas: P21, P36.

**UC-SUP-05 — Consultar vehículos y quién usó un camión** (`§8`, `§11`)
- Actor: SUP.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El SUP consulta la ficha y el historial del vehículo.
  2. El SUP indica una fecha y hora y obtiene el conductor y la asignación vigentes en ese momento.
- Flujos alternativos:
  - A1: no había ninguna asignación en ese momento. El sistema lo indica.
- Reglas: RN-26.

#### 5.4 Conductor (CON)

**UC-CON-01 — Consultar mis asignaciones** (`§11`)
- Actor: CON.
- Precondiciones: el usuario está vinculado a un conductor (P19).
- Flujo principal: el conductor ve solo sus asignaciones activas e históricas.
- Flujos alternativos:
  - A1: el conductor intenta ver la asignación de otro. El sistema lo rechaza (FA-0).
- Reglas: RN-33.

**UC-CON-02 — Realizar la inspección semanal** (`§6`) [SO]
- Actor: CON.
- Precondiciones: hay una plantilla publicada, el vehículo le corresponde según P15 (y, si es una unidad remolcada, según P56), el equipo tiene conexión con el servidor (DU-9) y el conductor ha iniciado su propia sesión, aunque el equipo sea compartido (DU-27).
- Flujo principal:
  1. El conductor abre la inspección pendiente en el navegador del equipo que fije P58.
  2. Responde cada elemento con uno de los 4 resultados y añade comentarios y fotos.
  3. Introduce el kilometraje.
  4. Finaliza la inspección.
  5. El sistema registra usuario, fecha y hora, la marca como finalizada y la quita de pendientes.
- Flujos alternativos:
  - A1: hay un resultado crítico (P10). El sistema genera la alerta de defecto crítico y, según P10, bloquea el vehículo o lo pone a disposición del SUP.
  - A2: se pierde la conexión con el servidor. La operación en curso no se confirma y el sistema lo indica; solo se conserva lo que el servidor ya había guardado. No hay borrador local ni modo sin conexión (DU-9). (Reescrito el 2026-11-24; la versión anterior conservaba un borrador local.)
  - A3: el kilometraje es inferior al último confirmado. El sistema lo rechaza (RN-01, DU-16). Si es igual o superior, confirma el kilometraje de la unidad (RN-49).
  - A4: el conductor intenta editar la inspección después de finalizarla. El sistema lo impide (RN-16).
- Reglas: RN-13 a RN-18, P10, P15, P16, P18, P56, P58.

**UC-CON-03 — Registrar la entrega (recibir el vehículo)** (`§8`, `§11`) [SO]
- Actor: CON.
- Precondiciones: hay una asignación autorizada del conductor.
- Flujo principal:
  1. El conductor registra la condición física (P38), el kilometraje inicial y el combustible inicial.
  2. El sistema revalida las reglas.
  3. La asignación pasa a activa y, por derivación, el vehículo figura como "Asignado" (RN-47, DU-17).
  4. El kilometraje inicial confirma el de la unidad si no es inferior al último confirmado (RN-49).
- Flujos alternativos:
  - A1: la regla ya no se cumple, por ejemplo porque la licencia venció. El sistema impide la entrega.
  - A2: el kilometraje inicial es inferior al último confirmado. El sistema rechaza la entrega mostrando el último valor (RN-01, DU-16). Si es igual al último, se aplica la subpregunta de P5.
- Reglas: RN-19 a RN-27, RN-47, RN-49, P5, P38.

**UC-CON-04 — Registrar la devolución** (`§8`, `§11`)
- Actor: CON.
- Precondiciones: hay una asignación activa del conductor.
- Flujo principal:
  1. El conductor registra la revisión de devolución, las novedades, el kilometraje final y el combustible final.
  2. El sistema cierra la asignación; el vehículo deja de figurar como "Asignado" (RN-47) y pasa al estado que fije la subpregunta de P4. El kilometraje final confirma el de la unidad si no es inferior al último confirmado (RN-49).
- Flujos alternativos:
  - A1: kilometraje final menor que el inicial de la misma asignación. El sistema lo rechaza (RN-41, integridad física de la asignación). Si el odómetro se sustituyó durante la asignación, se aplica P45.
  - A2: se informa una novedad crítica. Se genera la alerta (P10, P21); su efecto sobre la siguiente asignación está sin decidir (sección 4).
  - A3: el conductor no puede registrar la devolución. Quién la registra depende de P45.
  - A4: el kilometraje final es inferior al último confirmado del vehículo, aunque no al inicial (por ejemplo, porque otra fuente registró una lectura mayor durante la asignación). El sistema lo rechaza (RN-01, DU-16); cómo se corrige entonces la devolución depende de P45.
- Reglas: RN-01, RN-26, RN-27, RN-41, RN-47, RN-49, P4, P21, P45.

**UC-CON-05 — Reportar una novedad** (`§11`)
- Actor: CON.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El conductor describe la novedad sobre un vehículo y adjunta fotos.
  2. El sistema la registra y la pone a disposición del SUP.
- Reglas: P21.

#### 5.5 Gerencia (GER)

**UC-GER-01 — Consultar el dashboard** (`§10`, `§11`)
- Actor: GER.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. La GER abre el dashboard y filtra por fechas y vehículo.
  2. El sistema muestra indicadores y gráficos calculados en el backend.
- Flujos alternativos:
  - A1: no hay datos en el rango. El sistema muestra ceros o "sin datos", nunca cifras simuladas (`§17.10`).
- Reglas: RN-32, RN-36, P27, P33.

**UC-GER-02 — Consultar reportes de costos e indicadores** (`§11`)
- Actor: GER.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. La GER elige un reporte y un período.
  2. El sistema lo muestra y, según P27, lo exporta.
- Reglas: RN-32, RN-39, P12, P27.

**UC-GER-03 — Intento de modificar información operativa** (`§11`)
- Actor: GER.
- Precondiciones: ninguna adicional.
- Flujo principal: la GER intenta crear, editar o anular cualquier registro operativo, incluso llamando directamente a la API. El sistema lo rechaza y no hay cambios.
- Reglas: RN-31, RN-32.

### 6. Conflictos e inconsistencias de la especificación

| ID | Conflicto | Origen | Estado | Resolución o pregunta |
|---|---|---|---|---|
| C1 | La auditoría está en la Fase 7, pero la Fase 3 (corrección de kilometraje auditada) y la Fase 5 (modificación de inspecciones con trazabilidad) la necesitan antes | `§3`, `§6`, `§16` | **RESUELTO** (DU-4, opción B) | Auditoría mínima en la Fase 3; consulta y retención en la Fase 7. Qué operaciones se auditan lo decidió DU-19 (P26 respondida en parte, ya no bloquea la Fase 3); siguen la retención y la consulta (Fase 7) y la lista de cada fase posterior (corregido el 2026-11-25: antes decía que P26 seguía abierta y era necesaria antes de la Fase 3) |
| C2 | Las alertas por kilometraje están en la Fase 4 y el motor de alertas en la Fase 7 | `§16` | **RESUELTO** (DU-5, opción B) | Núcleo del motor en la Fase 4. Sigue abierta P23 (estados, responsable, frecuencia), necesaria antes de la Fase 4 |
| C3 | Hay un dashboard inicial en la Fase 3 y uno gerencial en la Fase 7 sin delimitar | `§16` | **RESUELTO en parte** (DU-6, opción A; DU-20; DU-38) | DU-20 fija los indicadores del inicial (RF-DSH-01) y DU-38 fija N = 15 días, configurable. Faltan las subpreguntas de P33 (límite de N, definición y período de (d), correcciones en (c), remolcadas y bajas) |
| C4 | La `§1` pide un único asistente que haga de arquitecto y desarrollador; el proyecto se construye con la fábrica de agentes | `§1`, `CLAUDE.md` | **RESUELTO** (DU-11, `CHANGE:respuestas-lote1-flota-ampliada-roles`) | La fábrica de agentes sustituye a ese método. Ya no impide cerrar MILESTONE-01 |
| C5 | La visión dice "camiones que operan dentro de una planta industrial", pero los camiones también circulan por vías públicas, la flota es mixta e incluye unidades remolcadas, la planta está en Quito y, desde DU-12, la flota incluye motos y camionetas | `§1`, `PROJECT.md` Visión, DU-1, DU-10, DU-12 | **RESUELTO** (2026-11-25, TASK-006) | El usuario aprobó en el diálogo de permisos la nueva visión de `PROJECT.md`: vehículos de la empresa en general, con base en la planta de Quito y que también circulan por vías públicas. No cambia requisitos |
| C6 | La inspección la hace "cada conductor" una vez por semana, pero la regla 1 dice "cada camión" | `§6` | ABIERTO | P15 |
| C7 | La `§7` prohíbe asignar con licencia vencida **o sin la categoría**; la `§8` R5 solo menciona la licencia vencida. Además, el vehículo no tiene un campo de categoría exigida (`§3`) | `§3`, `§7`, `§8` | ABIERTO (en parte resuelto por DU-29) | Se aplican ambas reglas (la más estricta: RN-19 y RN-20). DU-29 fija que la categoría se deduce del tipo de unidad y la capacidad de carga, con la tabla inicial de RF-DRV-09; falta la camioneta y lo que sigue en P7. Afecta a TASK-004 |
| C8 | El estado "Asignado" (`§3`) y la existencia de una asignación activa (`§8`) son dos fuentes de verdad que pueden contradecirse | `§3`, `§8`, `§17.7` | **RESUELTO** (DU-17) | "Asignado" se deriva de la asignación activa y no se edita a mano (RN-47) |
| C9 | El estado "En mantenimiento" no tiene un hecho que lo sostenga: el mantenimiento solo tiene "fecha de realización", sin inicio ni fin | `§3`, `§4` | ABIERTO (en parte resuelto por DU-17) | DU-17: lo pone una persona con motivo, así que no necesita un hecho que lo sostenga. Sigue abierto quién lo pone y lo quita (P4) y si se enlaza con un flujo de orden de mantenimiento (P11) |
| C10 | "Cambio de llantas" es a la vez un tipo de mantenimiento (`§4`) y un movimiento del módulo de llantas (`§5`): riesgo de doble registro y de cifras distintas | `§4`, `§5` | ABIERTO | P13. Recomendación: un único registro de origen enlazado desde ambos módulos (lo diseña software-architect) |
| C11 | La `§4` pide alertas de mantenimiento "próximo, pendiente y vencido"; la `§9` y la `§10` solo nombran "próximos" y "vencidos" | `§4`, `§9`, `§10` | ABIERTO | P9 |
| C12 | "Vehículos fuera de servicio" figura como tipo de alerta, pero es un estado, no un evento: no está claro cuándo se genera ni cuándo se resuelve | `§9` | ABIERTO | P23 |
| C13 | El resultado de elemento se llama "Observación", y la regla 5 dice que "las observaciones críticas generan alertas": puede leerse como que todo resultado "Observación" es crítico | `§6` | ABIERTO | P10 |
| C14 | El ADS tiene "acceso completo", lo que le permitiría solicitar y autorizar su propia corrección de kilometraje, asignación o liberación. Choca con el objetivo de control de `§6` R4 y R6 y de `§3` ("autorizado y auditado") | `§3`, `§6`, `§11` | **RESUELTO** (DU-18) | El usuario elige la opción (c) de P46: el ADS puede autorizar su propia solicitud solo dejando un motivo, que queda auditado (RF-USR-09, RN-48). El control pasa a ser a posteriori, por auditoría. DU-34 confirma que la excepción vale también para la corrección de kilometraje. DU-36 la limita a quien era ADS al solicitar y al autorizar, y trata como ordinaria la autorización de un ADS sobre la solicitud de otro ADS |
| C15 | "Novedades" (roles, `§8`, Fase 5) e "Incidencias reportadas" (gráfico de `§10`) se usan sin que ningún módulo las defina; tampoco se registran accidentes, pese a que el objetivo es prevenirlos (`§1`) | `§1`, `§8`, `§10`, `§11`, `§16` | ABIERTO | P21 |
| C16 | Ningún rol tiene asignadas la gestión de llantas, la edición de la plantilla de inspección, el registro de kilometraje, la documentación legal ni la autorización de la corrección de kilometraje | `§11` | ABIERTO (en parte resuelto por DU-13 y DU-16) | La autorización de la corrección de kilometraje es del SUP o del ADS (DU-16); el ADS puede autorizar la suya con motivo auditado (DU-34). Los roles son fijos (DU-13). El resto, más enganches y puntos de licencia, sigue en P24 (SUP-03 propone un reparto provisional) |
| C17 | La `§2` pide formularios con validaciones en el frontend; la `§17.6` pide no duplicar lógica entre frontend y backend | `§2`, `§17.6` | ABIERTO (técnico) | No es decisión de negocio: lo resuelve software-architect en TASK-001. Recomendación: el backend es la única autoridad de las reglas, y el frontend solo valida formato y obligatoriedad o muestra los errores del backend |
| C18 | El calendario de mantenimientos (`§14`) necesita fechas, pero todos los planes de ejemplo son por kilometraje | `§4`, `§14` | ABIERTO | P37 y P8 |
| C19 | El "costo total" es un campo más, junto a mano de obra y repuestos: puede introducirse un total que no cuadre. Además, no se dice si los importes llevan IVA (DU-2) | `§4`, DU-2 | ABIERTO | P12; SUP-02 |
| C20 | La documentación legal del vehículo entra al alcance (DU-1), pero no está asignada a ninguna fase del `ROADMAP.md` | DU-1, `ROADMAP.md` | **RESUELTO** (DU-8, `CHANGE:p34-p18-docs-legales-offline`) | MILESTONE-05, junto a licencias; P34 respondida |
| C21 | El kilometraje se captura en cuatro sitios: registro manual (`§3`, Fase 3), entrega y devolución (`§8`, Fase 6, "Registro de kilometraje"), inspección (`§6`) y mantenimiento (`§4`). No se dice cuáles actualizan el kilometraje confirmado ni qué pasa si discrepan. DU-10 añade una quinta vía para las unidades remolcadas: el kilometraje derivado del enganche o el hubodómetro | `§3`, `§4`, `§6`, `§8`, `§16`, DU-10 | **RESUELTO en parte** (DU-16, DU-25) | Las cuatro capturas confirman si no son inferiores al último confirmado (RN-49). La vía de las remolcadas es solo el derivado del enganche, sin hubodómetro (DU-25). Siguen abiertos el mantenimiento registrado tarde (P5) y las correcciones y la coherencia de los enganches (P57) |
| C22 | La garantía tiene tres campos ("garantía del trabajo", inicio y vencimiento): no está claro si el primero es una descripción, una duración o un sí/no, ni si la garantía puede ser por kilometraje | `§4` | ABIERTO (menor) | P12 |
| C23 | El estado "Suspendido por seguridad" (`§3`) y el bloqueo de asignación por condición crítica (`§6` R6) pueden ser el mismo mecanismo o dos distintos, y no se dice quién pone ni quita ese estado | `§3`, `§6`, `§11` | ABIERTO (en parte resuelto por DU-17 y DU-33) | DU-17 precisada por DU-33: lo ponen y lo quitan el ADF, el SUP y el ADS, con motivo (corregido el 2026-11-25: antes decía solo el ADF y el SUP). Sigue abierto si es el mismo mecanismo que el bloqueo por condición crítica y si quitarlo equivale a la liberación de RN-29 (P4, P10 y P3) |
| C24 | La Fase 3 pide un "CRUD de vehículos", es decir con borrado, pero la `§12` prohíbe eliminar información histórica | `§12`, `§16` | **RESUELTO** (DU-23) | Baja lógica con motivo y fecha (RF-VEH-11). DU-37 fija las fechas admitidas y el rechazo de la baja de una unidad en uso (RN-51, UC-ADF-13) |
| C25 | La `§14` pide una interfaz "especialmente cómoda para utilizarse desde tablets y teléfonos durante las inspecciones"; el usuario decide que no hay versión para celular ni modo sin conexión | `§14`, DU-9 | **RESUELTO** en parte (DU-9) | Manda la decisión posterior del usuario: teléfonos fuera. Se mantiene el diseño responsive de `§2`. Si la tableta entra, y desde qué equipo inspecciona el conductor, queda en P58 |
| C26 | Los 12 datos de `§3` (motor, combustible, kilometraje propio) suponen unidades motorizadas; las unidades remolcadas de DU-10 no tienen motor ni combustible y su kilometraje es derivado | `§3`, DU-10 | ABIERTO (en parte resuelto por DU-23 y DU-25) | El motor no aplica a las remolcadas (DU-23) y su kilometraje es siempre derivado (DU-25). Falta el resto de datos aplicables, como el combustible (P35). Afecta a TASK-004 |
| C27 | La `§9` relaciona cada alerta con un "vehículo o conductor", pero los documentos de nivel empresa de DU-10 (autorización ANT de cuenta propia) no se refieren a ninguno de los dos | `§9`, DU-10 | ABIERTO (técnico, menor) | RF-ALR-03 y RF-DOC-03 relacionan esas alertas con la empresa. El modelo lo resuelve TASK-004 (ISSUE-007) |
| C28 | La `§8` asigna "un camión" a un conductor; con DU-10 un tractocamión circula con una o más unidades remolcadas que también tienen estado, inspección, documentos y mantenimiento | `§8`, DU-10 | ABIERTO (en parte resuelto por DU-24 y DU-26) | Un solo remolcado por cabezal (DU-24); el enganche no valida la condición de las unidades (DU-26). Siguen P53 y P54 [SO], que con DU-26 son el único control de la condición del remolcado |
| C29 | DU-17 dice que "Fuera de servicio" y "Suspendido por seguridad" **solo** los cambian el ADF y el SUP; DU-13 dice que "el administrador del sistema manda" y `§11` le da acceso completo. No queda claro si el ADS también puede cambiar esos dos estados | DU-13, DU-17, `§11` | **RESUELTO** (DU-33, `CHANGE:respuestas-lotes-2-4-normativa`) [SO] | El ADS también puede cambiar los dos estados, con motivo y auditoría (RN-47, UC-ADF-12) |
| C30 | DU-12 precarga la categoría B (que en Ecuador cubre vehículos livianos, **a verificar**), pero la descripción de C que dio el usuario en DU-10 es "livianos hasta 3,5 t". Las dos descripciones pueden solaparse para una camioneta | DU-10, DU-12, `PROJECT.md` Alcance | ABIERTO (en parte resuelto por DU-29) [SO] | C y E se separan por capacidad de carga (DU-29), lo que resuelve su solape. Sigue abierta la camioneta: B o C (subpregunta de P7). TASK-007 da las descripciones vigentes de A y B, que el usuario no ha validado como texto del catálogo |

### 7. Requerimientos faltantes y preguntas al usuario

**Estado de P1**: respondida en parte por DU-1 (vías públicas y documentación legal dentro del alcance). El detalle pendiente pasó a P29, P30, P31 y P34. Las preguntas P2 a P28 conservan su número; P29 a P50 son de la primera versión de este análisis; P51 a P62 son de la corrección del 2026-11-24; P63 es de la segunda corrección del mismo día.

**Fuente única**: esta sección 7 es la única lista de preguntas al usuario. Las preguntas DB-n que surgieron del diseño de datos de TASK-004 (`docs/database/open-questions.md`) están incorporadas aquí, en la P equivalente que se cita en cada una (tabla en 7.3); `open-questions.md` solo explica su impacto en el esquema y remite a estos números.

**Prioridad**:
- **BLOQUEA-INICIO**: hace falta para cerrar la Fase 1 (modelo de TASK-004 y arquitectura de TASK-001) o para iniciar las Fases 2 y 3. Cada pregunta indica cuál de esas cosas bloquea; una pregunta que bloquea el inicio de la Fase 3 no bloquea el cierre de TASK-004 si el esquema admite cualquier respuesta.
- **FASE-N**: puede esperar, pero debe estar respondida antes de crear las tareas de la fase N. TASK-004 puede modelar esa parte como provisional.
- Una pregunta con un SUPUESTO vigente (sección 8) no se marca a la vez como BLOQUEA-INICIO: el supuesto permite avanzar y la pregunta indica antes de qué fase hay que confirmarlo. Las reglas [SO] nunca tienen supuesto.

#### 7.0 Preguntas respondidas por decisión del usuario (no se borran)

| Pregunta | Estado | Decisión | Qué queda abierto |
|---|---|---|---|
| C4 | **RESPONDIDA** | DU-11 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25): la fábrica de agentes sustituye al "único asistente" | — |
| P1 | RESPONDIDA en parte | DU-1 | Detalle en P30 y P61 |
| P2 | RESPONDIDA en parte | DU-10 (`CHANGE:flota-quito-remolques`): flota mixta, planta en Quito. DU-12 (`CHANGE:respuestas-lote1-flota-ampliada-roles`): vehículos en general (motos, camionetas, camiones, tractocamiones, semirremolques, remolques y volquetas), una sola planta en Quito salvo indicación contraria | Volumen de unidades por tipo, conductores y usuarios; si hay maquinaria o montacargas |
| C29 | **RESPONDIDA** | DU-33 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): el ADS también cambia "Fuera de servicio" y "Suspendido por seguridad" | — |
| P4 | RESPONDIDA en parte | DU-17 (`CHANGE:respuestas-lote1-flota-ampliada-roles`): "Asignado" derivado; el resto manuales con motivo; "Fuera de servicio" y "Suspendido por seguridad" solo ADF y SUP. DU-33 (`CHANGE:respuestas-lotes-2-4-normativa`): también el ADS | Estado inicial, quién pone y quita "En mantenimiento", estado tras cerrar la asignación, relación con la liberación (C23) |
| P5 | RESPONDIDA en parte | DU-16 (`CHANGE:respuestas-lote1-flota-ampliada-roles`): toda captura confirma si no es inferior; corrección solicitada por el ADF y autorizada por el SUP o el ADS, con motivo y auditoría. DU-34 (`CHANGE:respuestas-lote5-ads-km-cor`): el ADS puede solicitar y autorizar la suya con motivo auditado | Lectura igual, salto máximo, límite de la corrección, corrección pendiente, cambio de instrumento (DB-12), mantenimiento registrado tarde |
| P6 | **RESPONDIDA** | DU-22 (`CHANGE:respuestas-lotes-2-4-normativa`): horómetro opcional por vehículo, lectura paralela al kilometraje. DU-39 (`CHANGE:respuestas-lote6-fase3`): las remolcadas no tienen horómetro; las horas se auditan como el kilometraje | Subpreguntas (1) a (3): capturas que registran horas, lectura inferior y corrección, sustitución del horómetro |
| P7 | RESPONDIDA en parte | DU-10: catálogo de categorías C, E y G y correspondencia configurable. DU-12: categorías A, B, C, E y G. DU-29 (`CHANGE:respuestas-lotes-2-4-normativa`): sin fila se rechaza la asignación; C/E por capacidad de carga (C ≤ 3.500 kg, E > 3.500 kg, es decir, desde 3.501 kg), tractocamión y volqueta E, moto A, maquinaria G, sin "E cubre C" | Camioneta (B o C, C30), A1 de las motos comerciales, filas solapadas, cambio con asignaciones activas, combinaciones (P53) |
| P18 | RESPONDIDA en parte (conectividad) | DU-9 (`CHANGE:p34-p18-docs-legales-offline`): sin versión para celular ni modo sin conexión | Fotos obligatorias y versionado de plantillas (Fase 5); equipo de inspección (P58) |
| P19 | RESPONDIDA en parte | DU-10: vigencia de 5 años y 30 puntos iniciales | Conductor como usuario, varias licencias, estado laboral, uso de la vigencia; puntos en P51 y P52 |
| P24 | RESPONDIDA en parte | DU-13 (`CHANGE:respuestas-lote1-flota-ampliada-roles`): los 5 roles fijos de `§11`; el ADS manda. DU-28 (`CHANGE:respuestas-lotes-2-4-normativa`): un solo rol por usuario | Si la GER consulta vehículos; persona con dos funciones (por ejemplo, supervisor que conduce); quién gestiona documentos, enganches, puntos de licencia, llantas, plantilla y registro manual de kilometraje (SUP-03 provisional) |
| P25 | RESPONDIDA en parte | DU-14 (`CHANGE:respuestas-lote1-flota-ampliada-roles`): usuarios locales, contraseña de al menos 12 caracteres, **sin 2FA**, solo red interna, HTTPS con certificado interno, bloqueo temporal tras intentos fallidos | Número de intentos, duración del bloqueo, desbloqueo por el ADS, tiempos de sesión, resto de la política de contraseña, quién emite el certificado |
| P26 | RESPONDIDA en parte | DU-19 (`CHANGE:respuestas-lote1-flota-ampliada-roles`): lo que nombra la especificación más altas, modificaciones y anulaciones de usuarios, roles, vehículos, kilometraje y enganches, y todo cambio de configuración, ampliado en cada fase | Retención y consulta (Fase 7); lista concreta de cada fase posterior |
| P28 | RESPONDIDA en parte (solo respaldo, provisional) | DU-15 (`CHANGE:respuestas-lote1-flota-ampliada-roles`): diario, 30 días, copia en otra máquina, RPO de 24 h, hasta que lo confirme TI | Confirmación de TI, RTO, servidor, sistema operativo, hardware, carga inicial desde hojas de cálculo, idioma y navegadores |
| P29 | **RESPONDIDA** | DU-7 (`CHANGE:docs-sppat-en-lugar-de-soat`): SPPAT, incluido en la matrícula | Seguro privado de flota (P61) |
| P30 | RESPONDIDA en parte | DU-10: catálogo de tipos de documento por nivel con la lista precargada. DU-31 (`CHANGE:respuestas-lotes-2-4-normativa`): COR de 2 años, que aplica con 3.500 kg o más de peso bruto vehicular; el certificado especial queda como dato opcional sin vencimiento. DU-35 (`CHANGE:respuestas-lote5-ads-km-cor`): un COR ausente o vencido solo genera alerta | Campos, valores de antelación, aplicabilidad por tipo de unidad, matrícula de Quito en dos documentos, registro del certificado especial, uso de la vigencia de 2 años del COR (subpreguntas nuevas) |
| P31 | **RESPONDIDA** | DU-8 (`CHANGE:p34-p18-docs-legales-offline`): solo alerta, no bloquea | — |
| P32 | **RESPONDIDA** | DU-21 (`CHANGE:respuestas-lotes-2-4-normativa`): buenas prácticas desde ya y revisión del área legal antes de la Fase 5 | La revisión legal (acción, antes de la Fase 5) |
| P33 | RESPONDIDA en parte | DU-20 (`CHANGE:respuestas-lotes-2-4-normativa`): vehículos por estado y tipo, sin lectura en N días, km recorrido por vehículo en el período. DU-38 (`CHANGE:respuestas-lote6-fase3`): N = 15 días, configurable | Límite exacto de N; período y definición de (d); si una corrección aprobada cuenta como lectura en (c); remolcadas y bajas en los indicadores |
| P34 | **RESPONDIDA** | DU-8: MILESTONE-05, junto a licencias | — |
| P35 | RESPONDIDA en parte | DU-23 (`CHANGE:respuestas-lotes-2-4-normativa`): código, placa y chasis únicos y obligatorios; motor único y editable, no en remolcadas; placa normalizada y no reutilizable; kg; baja lógica con motivo y fecha. DU-37 (`CHANGE:respuestas-lote6-fase3`): fecha de baja no futura ni anterior a la adquisición; sin baja con asignación activa o enganche abierto | Código MTOP de las articuladas (DB-14); qué tipos usan datos de carga y MTOP; resto de obligatorios y de datos de las remolcadas; ámbito de la unicidad de código y motor; fecha de baja anterior al último hecho registrado; cambio motorizado/remolcado de un tipo en uso |
| P46 | **RESPONDIDA** | DU-18 (`CHANGE:respuestas-lote1-flota-ampliada-roles`): quien solicita no autoriza, salvo el ADS con motivo auditado (opción (c)). DU-34 (`CHANGE:respuestas-lote5-ads-km-cor`): la excepción aplica también a la corrección de kilometraje. DU-36 (`CHANGE:respuestas-lote6-fase3`): la excepción exige ser ADS al solicitar y al autorizar; ADS-2 sobre ADS-1 es ordinaria | Subpregunta nueva de DU-36: rol del solicitante que cuenta para el rol distinto de la corrección de kilometraje tras un cambio de rol |
| P48 | **RESPONDIDA** | DU-27 (`CHANGE:respuestas-lotes-2-4-normativa`): equipo compartido con sesión por persona y caducidad corta | Tiempo de la caducidad (P25) y a quién se aplica (subpregunta nueva) |
| P52 | RESPONDIDA en parte (máximo) | DU-32 (`CHANGE:respuestas-lotes-2-4-normativa`): 30 puntos como máximo rígido | Fuente, frecuencia, "alcanzar"; art. 98 **a verificar** |
| P55 | RESPONDIDA en parte | DU-24 (`CHANGE:respuestas-lotes-2-4-normativa`): un remolcado por cabezal; tractocamión → semirremolque, camión rígido → remolque; sin reglas para volquetas | Camioneta con remolque |
| P57 | RESPONDIDA en parte | DU-25 (`CHANGE:respuestas-lotes-2-4-normativa`): siempre derivado del cabezal, sin hubodómetro | Kilometraje inicial, correcciones del cabezal (período cerrado y abierto), coherencia, anulación y corrección de enganches, duración cero, quién registra y olvido del desenganche |
| P62 | RESPONDIDA en parte | DU-30 (`CHANGE:respuestas-lotes-2-4-normativa`): el equipo consulta y el usuario valida; TASK-007 entregada; validados C/E por capacidad, COR y tope de puntos | Peso exacto ante la ANT, si E habilita lo de C, póliza de cuenta propia, versión de la Tabla, nombre del ministerio; emisor de la autorización de cuenta propia (área legal) |
| P63 | **RESPONDIDA** | DU-26 (`CHANGE:respuestas-lotes-2-4-normativa`): el enganche se permite siempre y se valida al asignar (opción (c), riesgo aceptado) | — (el efecto en la asignación sigue en P54) |

#### 7.1 Bloquean el inicio del desarrollo (por orden de urgencia)

1. **P5 — Kilometraje "confirmado", fuentes y corrección** (VEH) [SO] · BLOQUEA-INICIO (Fase 3, por las subpreguntas) · **RESPONDIDA en parte** por DU-16 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25)
   - Ya decidido: opción (b). Toda captura de kilometraje (registro manual, entrega, devolución, inspección y mantenimiento) confirma si no es inferior al último valor. La corrección a la baja la solicita el ADF y la autoriza un rol distinto del solicitante (SUP o ADS), salvo el ADS con motivo auditado (DU-34, siguiente punto), con motivo obligatorio y auditoría. Es la recomendación de abajo, que el usuario hace suya.
   - Ya decidido también (DU-34, `CHANGE:respuestas-lote5-ads-km-cor`, 2026-11-25): el rol distinto del solicitante se exige **salvo al ADS**, que puede solicitar y autorizar él mismo una corrección a la baja dejando un motivo auditado (la excepción de P46 aplica también aquí). Resuelve la contradicción entre DU-16 y DU-18 que señaló test-analyst.
   - Siguen abiertas, con la recomendación del análisis: las cinco subpreguntas de abajo (lectura igual, salto máximo, límite de la corrección, corrección pendiente y cambio de instrumento, DB-12) y una nueva:
     - Nueva el 2026-11-25: **mantenimiento registrado tarde**. Si se registra hoy un mantenimiento realizado hace un mes, con un kilometraje inferior al actual de la unidad, ¿qué pasa? Opciones: (a) se acepta como dato del mantenimiento, sin crear lectura ni bajar el actual, porque era correcto en su fecha; (b) se rechaza, como cualquier captura inferior. Recomiendo (a), comprobando que no sea inferior a la última lectura confirmada anterior a su fecha; con (b) no se podría registrar ningún mantenimiento atrasado. Es [SO] porque toca RN-01.
   - Por qué importa: es la base de mantenimiento, llantas y asignaciones, y RN-01 lo prohíbe todo "salvo" un procedimiento que nadie ha definido. Además, hay cuatro sitios donde se captura el kilometraje (C21).
   - Opciones:
     - (a) Solo el registro manual confirma; entrega, devolución, inspección y mantenimiento solo informan.
     - (b) Todas las capturas confirman automáticamente si no son inferiores al último valor.
     - (c) Toda captura queda "por confirmar" hasta que un rol la valida.
   - Recomendación: (b), con rechazo de valores inferiores en cualquier fuente. La corrección a la baja la solicita el ADF y la autoriza un rol distinto del solicitante (SUP o ADS), con motivo obligatorio y auditoría. Quién autoriza es [SO]: es solo recomendación, no supuesto (se retiró de SUP-03). (Texto de la recomendación original; el usuario la decidió con DU-16 y añadió la excepción del ADS con DU-34.)
   - Subpreguntas que también decide el usuario (cambiadas el 2026-11-24):
     - ¿Se admite una lectura igual a la anterior? Recomiendo que sí, sin cambiar el actual.
     - ¿Hay un salto máximo que exija confirmación? Recomiendo un umbral configurable, sin valor por defecto hasta que el usuario lo dé.
     - ¿Puede una corrección dejar el kilometraje por debajo de una lectura válida anterior a la errónea? Recomiendo que no: la corrección solo puede bajar hasta la última lectura válida previa.
     - Mientras hay una corrección pendiente en un vehículo, ¿se admiten nuevas lecturas u otra solicitud? Recomiendo admitir lecturas superiores a la pendiente y rechazar una segunda solicitud.
     - Nueva el 2026-11-24 (segunda revisión, DB-12): si se sustituye, se avería o se reinicia el odómetro de una unidad motorizada **fuera de una asignación**, ¿cómo se registra? Opciones: (a) como corrección a la baja de RN-02, autorizada y auditada, a la lectura del instrumento nuevo; (b) como un evento propio de cambio de instrumento, autorizado y auditado, en el que el kilometraje de la unidad sigue siendo acumulado (lectura del instrumento + desfase) y nunca retrocede. Recomiendo (b): con (a) los tramos de llantas y planes ya montados quedarían negativos. Es [SO] porque toca RN-01. El mismo caso durante una asignación está en P45; el del hubodómetro de una remolcada quedó sin objeto por DU-25.
     - Para las unidades remolcadas, las reglas equivalentes se deciden en P57.
   - Equivalencia en `open-questions.md`: DB-12 (parte de motorizadas).
2. **P4 — Estados del vehículo: transiciones, responsables y automatismos** (VEH) [SO] · BLOQUEA-INICIO (Fase 3, por las subpreguntas) · **RESPONDIDA en parte** por DU-17 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25)
   - Ya decidido: opción (b). "Asignado" se deriva de la asignación activa. "En mantenimiento", "Fuera de servicio" y "Suspendido por seguridad" los pone una persona con motivo; "Fuera de servicio" y "Suspendido por seguridad" solo los cambian el ADF y el SUP. Resuelve C8. **Precisado por DU-33** (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): el ADS también cambia esos dos estados, con motivo y auditoría; el reparto vigente es ADF, SUP y ADS (RN-47).
   - Siguen abiertas (nuevas el 2026-11-25), todas [SO]:
     - **ADS y estados reservados** (C29): ¿el "solo" de DU-17 excluye al ADS, que "manda" (DU-13)? Opciones: (a) sí, solo ADF y SUP; (b) también el ADS, con motivo. Recomiendo (b), coherente con el acceso completo de `§11` y con la excepción auditada de DU-18. **RESPONDIDA** por DU-33 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): opción (b).
     - **"En mantenimiento"**: ¿quién lo pone y lo quita? Recomiendo el ADF y el SUP, igual que los otros dos.
     - **Estado inicial** de una unidad recién dada de alta. Recomiendo "Disponible".
     - **Estado al cerrar la asignación o al quitar un estado manual**. Recomiendo "Disponible", salvo que haya otro estado manual vigente. Si una unidad puede tener a la vez una asignación activa y un estado manual depende también de P3 (Fase 6).
     - **"Suspendido por seguridad" y liberación**: ¿quitar ese estado equivale a la liberación de RN-29 (C23)? Se decide con P10 (Fase 5); la recomendación del análisis era que sí.
   - Por qué importa: los 5 estados se crean en la Fase 3, y "Asignado", "En mantenimiento" y "Suspendido por seguridad" chocan con otros módulos (C8, C9 y C23).
   - Opciones:
     - (a) Todos manuales.
     - (b) "Asignado" derivado de la asignación activa y el resto manuales con motivo.
     - (c) Derivar también "En mantenimiento" (orden abierta) y "Suspendido por seguridad" (bloqueo crítico).
   - Recomendación: (b) en la Fase 3, revisable en las Fases 4 a 6. "Fuera de servicio" y "Suspendido por seguridad" solo los ponen y los quitan el ADF y el SUP, con motivo. Quitar "Suspendido por seguridad" equivale a la liberación del SUP (RN-29).
3. **P46 — Separación de funciones** (USR) [SO][R3] · **RESPONDIDA** por DU-18 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25): opción (c). Quien solicita no autoriza la misma operación crítica, salvo el ADS, que puede saltarse la regla dejando un motivo auditado. Resuelve C14. Ya no bloquea la Fase 3. La recomendación del análisis era (b); el usuario eligió (c). Se recoge en RF-USR-09 y RN-48.
   - Precisada por DU-34 (`CHANGE:respuestas-lote5-ads-km-cor`, 2026-11-25): la excepción del ADS aplica también a la corrección de kilometraje a la baja, en la que DU-16 exigía un rol distinto del solicitante (RF-VEH-08, RN-02).
   - ~~Subpregunta nueva el 2026-11-25 (hallazgo de la tercera revisión de test-analyst) [SO][R3] · BLOQUEA-INICIO (Fase 3)~~: **RESPONDIDA** por DU-36 (`CHANGE:respuestas-lote6-fase3`, 2026-11-25): opción (b), como se recomendaba. La excepción solo vale si el usuario era ADS al solicitar y al autorizar; un cambio de rol posterior no la habilita. Además, un ADS-2 que autoriza lo que solicitó un ADS-1 hace una autorización ordinaria, no una excepción (resuelve el caso que la cuarta revisión de test-analyst dejó sin definir). Se recoge en RF-VEH-08, RF-USR-09, RN-02, RN-48 y UC-ADF-03 (A3, A6 y A7).
   - Subpregunta nueva el 2026-11-25 (por DU-36) [SO][R3] · BLOQUEA-INICIO (Fase 3, porque la corrección de kilometraje se construye allí): en la corrección de kilometraje, el autorizador debe tener un rol distinto del solicitante (DU-16). Si el solicitante cambió de rol entre la solicitud y la autorización, ¿qué rol suyo cuenta? Ejemplo: ADF-1 solicita y después pasa a SUP, y SUP-2 quiere autorizar. Opciones: (a) el rol que tenía al solicitar (ADF frente a SUP: se acepta); (b) el que tiene al autorizarse (SUP frente a SUP: se rechaza); (c) un cambio de rol del solicitante deja sin autorizar sus solicitudes pendientes, que hay que repetir. Recomiendo (a), coherente con DU-36, que también mira el rol al solicitar; lo decide el usuario. Hasta la respuesta, ninguna opción se implementa ni se prueba como aprobada (UC-ADF-03 A8).
   - Texto de la subpregunta respondida: la excepción es del ADS, pero un usuario puede cambiar de rol (DU-28 solo fija un rol a la vez). ¿Puede un usuario que **solicitó con otro rol** (por ejemplo, como ADF) y **después pasó a ser ADS** autorizar con la excepción esa misma solicitud? ¿Y un ADS que solicitó y después dejó de serlo puede autorizarla con su rol nuevo? Opciones: (a) cuenta el rol del usuario en el momento de autorizar; (b) la excepción solo vale si el usuario era ADS tanto al solicitar como al autorizar; (c) un cambio de rol anula o deja sin autorizar las solicitudes pendientes de ese usuario. Recomiendo (b), porque con (a) un cambio de rol permite autoaprobar lo que se solicitó sin la excepción; lo decide el usuario. Hasta la respuesta, ninguna opción se implementa ni se prueba como aprobada.
   - Texto original. Por qué importa: sin esta regla, una misma persona puede solicitar y autorizar la corrección de kilometraje, la asignación o la liberación de un vehículo, lo que anula el control (C14).
   - Opciones:
     - (a) Sin restricción.
     - (b) Quien solicita nunca autoriza la misma operación, incluido el ADS.
     - (c) Como (b), pero el ADS puede saltarse la regla dejando un motivo auditado.
   - Recomendación: (b) para la corrección de kilometraje, la autorización de asignaciones y la liberación de vehículos.
4. **P24 — Roles fijos o configurables, roles múltiples y funciones sin rol** (USR) [R3] · BLOQUEA-INICIO (Fase 3, por lo que sigue abierto) · **RESPONDIDA en parte** por DU-13 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25) y DU-28 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25)
   - Ya decidido: los 5 roles fijos de `§11` y "el administrador del sistema manda". Queda descartada la opción (c). **Un solo rol por usuario** (opción (a)): DU-28 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25), que corrige lo que el lote 1 dejaba abierto. La recomendación era (b); el usuario eligió (a).
   - Subpregunta nueva el 2026-11-25 (por DU-28) [R3]: ¿qué se hace con una persona que tiene dos funciones, por ejemplo un supervisor que también conduce? Opciones: (a) dos usuarios, uno por rol; (b) un usuario con su rol, y su ficha de conductor se vincula a ese usuario aunque el rol no sea CON, para que pueda recibir asignaciones e inspeccionar; (c) no se admite. Recomiendo (b): con (a) una misma persona podría solicitar con un usuario y autorizar con el otro, lo que anula la separación de funciones (DU-18). Afecta a RF-DRV-06 y a los permisos de inspección, entrega y devolución.
   - Siguen abiertos, con la recomendación de abajo: si la GER consulta el listado y la ficha de vehículos; quién gestiona la documentación legal, los enganches y los puntos de licencia. También las funciones de SUP-03 (llantas, plantilla de inspección y registro manual de kilometraje), que siguen como supuesto provisional. La autorización de la corrección de kilometraje ya la decidió DU-16.
   - Texto original. Por qué importa: el RBAC se construye en la Fase 3 y la `§11` deja sin dueño varias funciones (C16).
   - Opciones:
     - (a) Los 5 roles fijos, un rol por usuario.
     - (b) Roles fijos y varios roles por usuario.
     - (c) Roles y permisos configurables por el ADS.
   - Recomendación: (b) para la primera versión. Por ejemplo, un supervisor que también conduce. Reparto provisional de las funciones sin dueño en SUP-03, que el usuario debe confirmar.
   - Cambiada el 2026-11-24, también hay que decidir:
     - Si la GER consulta el listado y la ficha de vehículos. `§11` solo le da dashboard, reportes, costos e indicadores, y RF-VEH-03 la incluía sin origen. Recomiendo que sí, en solo lectura.
     - Quién registra el enganche y el desenganche (ver P57), quién gestiona la documentación legal de la empresa y quién registra los puntos de licencia (P52). Recomiendo el ADF para los tres.
5. **P25 — Autenticación, contraseñas, 2FA, directorio corporativo, acceso de red y HTTPS** (USR/INF) [R3] · BLOQUEA-INICIO (Fase 3, por los valores) · **RESPONDIDA en parte** por DU-14 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25)
   - Ya decidido: opción (a). Usuarios locales con contraseña robusta de al menos 12 caracteres; **sin 2FA**, por decisión del usuario, que se aparta de la recomendación de abajo (2FA obligatorio para el ADS); sin directorio corporativo; acceso solo desde la red interna, sin acceso remoto; HTTPS con certificado interno; bloqueo temporal tras intentos fallidos (no retardo progresivo). Ya no bloquea la Fase 2 en lo que toca a red y HTTPS.
   - Siguen abiertos (necesarios antes de la Fase 3):
     - Número de intentos fallidos tolerados y duración del bloqueo. Sin valor por defecto; si la empresa tiene una política de TI, se toma de ella.
     - Si el ADS puede desbloquear una cuenta antes de que termine el bloqueo. Recomiendo que sí, con motivo auditado.
     - Tiempo de inactividad que cierra la sesión y duración máxima de una sesión (RF-USR-07), incluido el valor de la "caducidad corta" de los equipos compartidos (DU-27).
     - Resto de la política "robusta": recomiendo rechazar contraseñas comunes, parecidas al nombre de usuario o solo numéricas, sin caducidad periódica obligatoria. Lo confirma el usuario o su política de TI.
     - Quién emite el certificado interno (autoridad certificadora de la empresa o certificado autofirmado) y con qué nombre de equipo. Recomiendo la autoridad certificadora de TI, si existe. La Fase 2 puede trabajar con un certificado de desarrollo; el definitivo hace falta antes de la puesta en marcha (Fase 8).
   - Riesgo aceptado por el usuario (para security-engineer): sin 2FA, la cuenta del ADS, que tiene acceso completo y puede saltarse la separación de funciones (DU-18), queda protegida solo por la contraseña, el bloqueo temporal y la restricción a la red interna.
   - Texto original. Por qué importa: es R3 y condiciona la infraestructura de la Fase 2 (certificados, exposición) y la de la Fase 3.
   - Opciones:
     - (a) Usuarios locales con contraseña.
     - (b) Usuarios locales con 2FA opcional u obligatorio por rol.
     - (c) Integración con el directorio corporativo (LDAP o Active Directory).
     - Acceso: solo desde la red interna, o también desde fuera mediante VPN o publicación.
   - Recomendación: (a) con política de contraseñas robusta, 2FA obligatorio para ADS y opcional para el resto, solo red interna y HTTPS con certificado interno. Si existe directorio corporativo, decidirlo ahora porque cambia el modelo de usuarios.
   - Cambiada el 2026-11-24: también el número de intentos fallidos tolerados, si se bloquea la cuenta o se retrasa el siguiente intento, y la duración. Recomiendo retardo progresivo y bloqueo temporal, con valores que fije el usuario o su política de TI. DU-9 confirma "solo red interna" para el uso, pero no decide el acceso remoto.
6. **P26 — Operaciones críticas auditadas (lista), retención y consulta** (AUD) [R3] · **RESPONDIDA en parte** por DU-19 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25) · ya no bloquea la Fase 3; lo que queda es FASE-7
   - Ya decidido: opción (b). Se audita lo que nombra la especificación más toda alta, modificación y anulación de usuarios, roles, vehículos, kilometraje y enganches, y todo cambio de configuración, ampliado en cada fase (RF-AUD-02).
   - Sigue abierto: retención y quién consulta la auditoría, además del ADS (Fase 7); la lista concreta de las fases 4 a 8 se fija al crear sus tareas con el mismo criterio. Que la IP es un dato personal sigue en P32.
   - Texto original. Por qué importa: DU-4 exige auditar desde la Fase 3 y la `§12` no da la lista.
   - Opciones:
     - (a) Solo las que la especificación nombra (RF-AUD-02).
     - (b) (a) más todo alta, modificación y anulación de los módulos de la Fase 3 (usuarios, roles, vehículos, kilometraje) y todo cambio de configuración.
     - (c) Auditar toda escritura.
   - Recomendación: (b) en la Fase 3, ampliada en cada fase a sus módulos. En la Fase 3 incluye ya el registro y la anulación de enganches, porque cambian el kilometraje de las unidades remolcadas (DU-10). La retención se decide en la Fase 7 (sugiero no menos que la retención legal de los registros de flota, **a verificar**).
7. **P2 — Alcance y volumen** (transversal) · BLOQUEA-INICIO (TASK-001, TASK-004, Fase 2) · **RESPONDIDA en parte** por DU-10 (`CHANGE:flota-quito-remolques`) y DU-12 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25)
   - Por qué importa: el alcance y el volumen deciden el modelo (otros tipos de equipo, varias plantas) y el dimensionamiento.
   - Ya decidido: flota mixta de camiones rígidos, tractocamiones, semirremolques, remolques y volquetas, con tipo de unidad configurable (opción (b)); planta en Quito. Desde DU-12: vehículos en general, con motos y camionetas además de la flota de carga; categorías de licencia A, B, C, E y G; datos de carga y configuración MTOP solo en los tipos que los usan; una sola planta, en Quito, salvo que el usuario diga otra cosa.
   - Sigue abierto (cambiada el 2026-11-25): ¿cuántas unidades de cada tipo, conductores y usuarios simultáneos, hoy y dentro de 5 años? ¿Entran maquinaria pesada o montacargas? La categoría G precargada los sugiere, pero la lista de DU-12 no los nombra. La pregunta "¿hay una sola planta?" queda respondida por DU-12. El dimensionamiento de TASK-004 (300 unidades, 400 conductores, 50 usuarios) sigue siendo un escenario que el usuario debe corregir, y ahora puede quedarse corto con las motos y camionetas.
   - Texto de antes del 2026-11-25:
     - Sigue abierto (cambiada el 2026-11-24): ¿hay una sola planta? ¿Entran maquinaria pesada o montacargas, que la categoría G precargada sugiere? ¿Cuántas unidades de cada tipo, conductores y usuarios simultáneos, hoy y dentro de 5 años?
     - Opciones: (a) una planta y solo los tipos de DU-10; (b) una planta y además maquinaria o montacargas; (c) varias plantas.
     - Recomendación: (a) salvo que la maquinaria o los montacargas ya existan; el catálogo de tipos permite añadirlos después. Varias plantas solo si ya es real.
8. **P28 — Servidor, respaldos, RPO/RTO, carga inicial, idioma y navegadores** (INF) · BLOQUEA-INICIO (Fase 2, por el servidor) · **RESPONDIDA en parte (solo respaldo, provisional)** por DU-15 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25)
   - Ya decidido, provisional hasta que lo confirme TI: opción (a). Respaldo diario, retención de 30 días, copia en otra máquina y RPO máximo de 24 h.
   - Sigue abierto: la confirmación de TI; el RTO; el servidor (sistema operativo y hardware); si hay carga inicial desde hojas de cálculo; otros idiomas además del español de RNF-14 y navegadores (SUP-09).
   - Texto original. Por qué importa: la Fase 2 configura Docker sobre ese servidor, y la Fase 8 debe probar la restauración.
   - Opciones de respaldo:
     - (a) Diario con retención de 30 días en otro equipo.
     - (b) Varias veces al día.
     - (c) Según la política de TI de la empresa.
   - Recomendación: (c) si existe; si no, (a) con una copia fuera del servidor y RPO de 24 h, como mínimo provisional. Confirmar también si existe una carga inicial desde hojas de cálculo, porque no está en ninguna fase.
9. **P33 — Indicadores concretos del dashboard inicial** (DSH) · BLOQUEA-INICIO (Fase 3, por DU-6 y por las subpreguntas que siguen abiertas) · **RESPONDIDA en parte** por DU-20 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25) y DU-38 (`CHANGE:respuestas-lote6-fase3`, 2026-11-25)
   - Ya decidido: (a) desglosado por tipo de unidad, (c) y (d). No entra (b).
   - ~~Sigue abierto, sin valor por defecto: el valor de N de (c)~~: **RESPONDIDA** por DU-38: N = 15 días, configurable (RF-DSH-01).
   - Subpregunta nueva el 2026-11-25 (hallazgo de la cuarta revisión de test-analyst): ¿cuenta como "lectura" en (c) la aprobación de una corrección a la baja? Opciones: (a) sí, la fecha de la aprobación cuenta como última lectura; (b) no, solo cuentan las capturas de RN-49 (registro manual, entrega, devolución, inspección y mantenimiento). Recomiendo (b): (c) sirve para detectar unidades de las que nadie ha tomado el kilometraje, y una corrección de un dato antiguo no es una toma nueva; lo decide el usuario. Hasta la respuesta, ninguna prueba da por aprobada ninguna opción.
   - Subpreguntas nuevas el 2026-11-25:
     - ¿Qué período usa (d)? Recomiendo el rango de fechas que elija el usuario en el dashboard, como en RF-DSH-04, sin período por defecto inventado: si el usuario quiere uno por defecto, que lo dé.
     - ¿Entran en (c) las unidades remolcadas, que nunca tienen lecturas (DU-25)? Recomiendo que no: siempre figurarían como "sin lectura". Su kilometraje derivado sí entra en (d).
     - ¿Cuentan en (a), (c) y (d) las unidades dadas de baja? Recomiendo que no en (a) y (c), y que (d) incluya el recorrido de una unidad dada de baja dentro del período.
     - Añadidas el 2026-11-25 (hallazgo de la tercera revisión de test-analyst): (1) **límite exacto de "N días"** en (c): ¿una unidad cuya última lectura es de hace exactamente N días figura como "sin lectura"? ¿Se cuentan días naturales en `America/Guayaquil` o períodos de 24 h desde ahora? Recomiendo días naturales en `America/Guayaquil`, con la unidad "sin lectura" si su última lectura es anterior al inicio del día de hoy menos N; lo decide el usuario. (2) **Qué es "kilometraje recorrido en el período"** en (d): ¿la diferencia entre la última lectura confirmada dentro del período y la última anterior a su inicio, o la suma de los tramos entre lecturas del período? ¿Cómo cuentan las correcciones a la baja aprobadas dentro del período? Recomiendo la diferencia entre el kilometraje confirmado vigente al final del período y el vigente al inicio, ya corregidos; lo decide el usuario. Hasta la respuesta, ninguna prueba fija el límite de N ni la fórmula de (d).
   - Texto original. Por qué importa: el criterio de salida de MILESTONE-03 exige el dashboard inicial y DU-6 no fija su contenido.
   - Opciones: un subconjunto de
     - (a) total de vehículos por estado (los 5)
     - (b) usuarios activos por rol
     - (c) vehículos sin lectura de kilometraje en N días (N configurable)
     - (d) kilometraje recorrido por vehículo en el período
   - Recomendación: (a) y (c). El usuario fija N, sin valor por defecto (lo fijó DU-38: 15 días). Cambiada el 2026-11-24: decidir también si (a) se desglosa por tipo de unidad (DU-10); recomiendo que sí.
   - Siguen abiertas a 2026-11-25, tras DU-38: el límite exacto de N y la definición de (d) (subpreguntas (1) y (2) de arriba), si una corrección aprobada cuenta como lectura en (c), el período de (d) y si entran las remolcadas y las dadas de baja.
10. **P32 — Datos personales: Ley Orgánica de Protección de Datos Personales de Ecuador** (DRV/USR/AUD) [R3] · **RESPONDIDA** por DU-21 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): opción (b) desde ya y opción (a) antes de la Fase 5, como recomendaba el análisis. Ya no bloquea la Fase 3. Queda una acción, no una pregunta: la revisión del área legal antes de crear las tareas de la Fase 5 (RNF-08).
    - Texto original. Por qué importa: el texto vigente, sus obligaciones (base legal, información al titular, derechos, retención, responsable o delegado) y su aplicabilidad están **a verificar**. Esta tarea no afirma ninguna.
    - Opciones:
      - (a) El área legal o el delegado de datos de la empresa define los requisitos.
      - (b) El equipo aplica por defecto minimización, acceso por rol, retención limitada y no registro en logs, y el área legal lo revisa.
    - Recomendación: (b) ya, más (a) antes de la Fase 5.
11. **C4 — Método de trabajo** (proceso) · **RESPONDIDA** por DU-11 (`CHANGE:respuestas-lote1-flota-ampliada-roles`, 2026-11-25): opción (a), la fábrica de agentes sustituye al "único asistente". Ya no bloquea el cierre de MILESTONE-01.
    - Texto original. Pregunta: confirmar que la fábrica de agentes sustituye al "único asistente" de la `§1`.
    - Opciones: (a) sí; (b) no.
    - Recomendación: (a).
12. **P6 — Horómetro** (VEH) · **RESPONDIDA** por DU-22 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): opción (b), horómetro opcional por vehículo como lectura paralela al kilometraje (RF-VEH-17). Precisada por DU-39 (`CHANGE:respuestas-lote6-fase3`): solo en unidades motorizadas, con lecturas auditadas.
    - Subpregunta nueva el 2026-11-25 [SO] · BLOQUEA-INICIO (Fase 3, si las lecturas de horas se construyen allí): ¿qué reglas siguen las horas? (1) ¿Se capturan en las mismas operaciones que el kilometraje (registro manual, entrega, devolución, inspección y mantenimiento) cuando la unidad tiene horómetro? (2) ¿Se rechaza una lectura inferior a la última y se corrige con el mismo procedimiento autorizado que el kilometraje (RN-02)? (3) ¿Cómo se registra la sustitución del horómetro? Recomiendo aplicar las mismas reglas que al kilometraje (DU-16, RN-02 y la respuesta de P5 sobre cambio de instrumento), con la captura opcional en las demás operaciones. Si los planes usan horas se decide en P8 (Fase 4).
      - ~~(4) y (5)~~: **RESPONDIDAS** por DU-39 (`CHANGE:respuestas-lote6-fase3`, 2026-11-25), como se recomendaba: las unidades remolcadas no tienen horómetro, y las lecturas de horas de las motorizadas se auditan igual que el kilometraje (RF-VEH-17, RF-AUD-02, RN-52). Siguen abiertas la (1), la (2) y la (3), con la recomendación de arriba.
      - Texto de las subpreguntas respondidas, añadidas el 2026-11-25 (hallazgo de la tercera revisión de test-analyst): (4) ¿Puede tener horómetro una unidad remolcada? DU-22 dice "por vehículo" sin excluirlas. Recomiendo que no, salvo que la empresa tenga remolcadas con equipo propio (por ejemplo, un grupo de frío) cuyas horas quiera controlar. (5) ¿Se auditan el alta, la corrección y la anulación de lecturas de horas? DU-19 solo nombra el kilometraje. Recomiendo que sí, con el mismo criterio que el kilometraje. Las dos las decide el usuario; hasta entonces ninguna prueba las da por aprobadas.
    - Texto original. Por qué importa: los camiones que operan dentro de la planta suelen trabajar con el motor en marcha sin recorrer kilómetros. Si hace falta, afecta a los planes (P8) y al modelo del vehículo.
    - Opciones: (a) no; (b) sí, como lectura paralela al kilometraje; (c) solo en algunos tipos de vehículo.
    - Recomendación: preguntarlo a mantenimiento de la planta. Si duda, (b), porque es opcional por vehículo y reversible.
13. **P35 — Identificadores, obligatoriedad y baja del vehículo** (VEH) · BLOQUEA-INICIO (Fase 3, TASK-004, por lo que sigue abierto) · **RESPONDIDA en parte** por DU-23 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25) y DU-37 (`CHANGE:respuestas-lote6-fase3`, 2026-11-25)
    - Ya decidido: opción (a) con la recomendación de abajo. Código, placa y chasis únicos y obligatorios; motor único y editable, que no aplica a las remolcadas; placa normalizada y no reutilizable tras la baja; capacidad de carga y peso en kg; baja lógica con motivo y fecha. Resuelve C24 y las partes de baja y unidad de DB-1 y DB-2.
    - Siguen abiertos:
      - **DB-14, código MTOP de las articuladas**: TASK-007 informa que la Tabla vigente (AM 028-2022) tiene códigos de unidad sola (por ejemplo T3, S2, R2) y de combinación (por ejemplo 3S2, 2R2). Con ese dato cambio la recomendación a la opción (b): cada unidad guarda el código de la unidad sola y el enganche registra la combinación. Lo confirma el usuario.
      - Qué tipos usan datos de carga y configuración MTOP (subpregunta de DU-12, abajo). Nota de DU-29: la capacidad de carga decide la categoría C o E del camión rígido, así que recomiendo que sea obligatoria en el camión rígido; si falta, la unidad no tiene fila aplicable y su asignación se rechaza (DU-29).
      - Resto de datos obligatorios de `§3` y qué otros datos no aplican a las remolcadas, como el combustible (C26). Recomiendo que el combustible no aplique a las remolcadas.
      - Ámbito de la unicidad: la placa no se reutiliza (DU-23), pero ¿el código interno de una unidad dada de baja se puede reutilizar, y el motor de una unidad dada de baja se puede montar en otra? Recomiendo que el código no se reutilice, como la placa, y que la unicidad del motor solo cuente entre unidades no dadas de baja.
      - Nuevas el 2026-11-25 (hallazgo de la tercera revisión de test-analyst):
        - **Fechas de la baja** [SO] · **RESPONDIDA en parte** por DU-37 (`CHANGE:respuestas-lote6-fase3`, 2026-11-25): la fecha no puede ser futura ni anterior a la adquisición (RF-VEH-11, RN-51). Sigue abierto, con la recomendación del texto original, si puede ser anterior a la última lectura, asignación o enganche de la unidad. Texto original: ¿se admite una fecha de baja futura, o anterior a la fecha de adquisición o a la última lectura o asignación de la unidad? Recomiendo rechazar la fecha futura y la anterior a la adquisición o al último hecho registrado de la unidad; lo decide el usuario.
        - ~~**Baja de una unidad en uso** [SO]~~: **RESPONDIDA** por DU-37 (`CHANGE:respuestas-lote6-fase3`, 2026-11-25), como se recomendaba: se rechaza la baja con una asignación activa o un enganche abierto, que hay que cerrar antes (RF-VEH-11, RN-51, UC-ADF-13). Texto original: ¿se puede dar de baja una unidad con una asignación activa o con un enganche abierto? Recomiendo rechazar la baja hasta cerrar la asignación y registrar el desenganche, porque con DU-26 una remolcada dada de baja y aún enganchada sigue sumando kilometraje derivado; lo decide el usuario.
        - **Cambio de motorizado a remolcado de un tipo en uso** [SO] (RF-VEH-13) · sigue abierta: ¿puede el ADS cambiar si un tipo de unidad es motorizado o remolcado cuando ya tiene unidades registradas? Cambiaría cómo obtienen el kilometraje (lecturas propias o derivado), si aplica el motor y, desde DU-39, si pueden tener horómetro. Recomiendo rechazarlo en un tipo con unidades, de modo que haya que crear un tipo nuevo; lo decide el usuario.
        - Hasta la respuesta, lo que sigue abierto (fecha anterior al último hecho registrado y cambio de tipo en uso) no se implementa como rechazo ni como permiso por defecto.
    - Texto original. Pregunta: ¿son únicos el código interno, la placa, el chasis y el motor? ¿Qué datos son obligatorios? ¿En qué unidad van la capacidad de carga y el peso bruto vehicular (kg o t)? ¿Cómo se da de baja un vehículo vendido o siniestrado (C24)?
    - Cambiada el 2026-11-24, también:
      - ¿Qué datos de `§3` aplican a las unidades remolcadas, que no tienen motor ni combustible (C26)?
      - ¿Se compara la placa normalizada (mayúsculas, sin guiones ni espacios)?
      - ¿Se puede reutilizar la placa o el código de una unidad dada de baja?
    - Nueva el 2026-11-24 (segunda revisión, DB-14): en una unidad articulada (tractocamión y semirremolque), ¿qué código de la Tabla Nacional de Pesos y Dimensiones del MTOP se registra? Opciones: (a) cada unidad guarda el código del conjunto que suele formar (por ejemplo, 3S2 en el tractocamión y en el semirremolque, como en el ejemplo de `PROJECT.md`); (b) cada unidad guarda su propio código y el conjunto real se registra en el enganche. Recomiendo (a) en el alta, porque la Tabla clasifica los conjuntos y así lo expresa el usuario, y registrar además la combinación real en el enganche cuando difiera. La versión vigente de la Tabla y sus pesos máximos están **a verificar** (P62). Condiciona la precarga de configuraciones de la Fase 3.
    - Qué estado de una unidad impide engancharla, incluida la dada de baja, se pregunta en P63.
    - Nueva el 2026-11-25 (DU-12): ¿qué tipos de unidad usan datos de carga y configuración MTOP? DU-12 dice que solo aplican "a los tipos que los usan" sin nombrarlos. Opciones: (a) todos salvo moto y camioneta; (b) todos salvo moto, y la camioneta solo capacidad de carga; (c) lo marca el ADS en el catálogo de tipos, sin precarga. Recomiendo (b), porque una camioneta suele transportar carga pero no figura en la Tabla de pesos y dimensiones de los vehículos de carga pesada (**a verificar**, P62), y que el peso bruto vehicular se exija a todos los tipos motorizados, porque la correspondencia de categorías lo usa (RF-DRV-09).
    - Opciones: (a) los cuatro identificadores únicos y obligatorios; (b) solo código y placa únicos.
    - Recomendación: (a) para código, placa y chasis, y motor único pero editable (los motores se reemplazan), no aplicable a remolcadas, igual que el combustible. Capacidad y peso en kg. Placa normalizada. La placa de una unidad dada de baja no se reutiliza, porque identifica su historial. Baja lógica con motivo y fecha.
    - Equivalencia en `open-questions.md`: DB-1 (baja definitiva), DB-2 (unidad de la capacidad de carga) y DB-14 (código MTOP de las unidades articuladas).
14. **P48 — Equipos compartidos** (USR/INS) [R3] · **RESPONDIDA** por DU-27 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): opción (b), equipo compartido con inicio de sesión por persona y caducidad corta, como recomendaba el análisis. El tiempo concreto se fija en P25.
    - Subpregunta nueva el 2026-11-25 [R3] · BLOQUEA-INICIO (Fase 3, junto con los tiempos de P25): ¿a quién se aplica la caducidad corta? El sistema no distingue por sí solo un equipo compartido de uno personal. Opciones: (a) a todos los usuarios; (b) a los usuarios con rol Conductor, que son los que usan los equipos de planta; (c) a los equipos que TI marque como compartidos. Recomiendo (b), por sencillez y porque no exige identificar equipos; la decide el usuario.
    - Texto original. Cambiada el 2026-11-24 (DU-9 excluye el teléfono). Pregunta: ¿el equipo desde el que se inspecciona y se registran entregas y devoluciones (P58) lo comparten varios conductores?
    - Por qué importa: de ello depende cómo se garantiza "quién realizó la inspección" (RN-15).
    - Opciones: (a) cada conductor usa un equipo asignado a él; (b) equipo compartido con inicio de sesión por persona y caducidad corta; (c) equipo compartido con identificación por PIN.
    - Recomendación: (b).
15. **P34 — Fase de la documentación legal** (DOC) · **RESPONDIDA** por DU-8 (`CHANGE:p34-p18-docs-legales-offline`, 2026-11-24): MILESTONE-05, junto a licencias, y un documento vencido solo genera alerta.
    - Texto original: la documentación legal no estaba asignada a ninguna fase (C20). Opciones: (a) Fase 3; (b) Fase 4; (c) Fase 7. Se recomendaba (b).
16. **P47** — se movió a la sección 7.2 (Auditoría, FASE-4) el 2026-11-24: en la Fase 3 solo aplicaría a vehículos, cuya baja cubre P35, y a usuarios, y el kilometraje se corrige por RN-02, nunca por anulación. Ver allí.
17. **P7 — Correspondencia entre categoría de licencia y vehículo** (DRV/VEH) [SO] · recomendado antes de la Fase 3 (afecta al modelo de la unidad); obligatorio antes de la Fase 5 · **RESPONDIDA en parte** por DU-10 y DU-29 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25)
    - Ya decidido: catálogo de categorías ANT precargado con C, E y G, y correspondencia configurable tipo de unidad y peso → categorías permitidas (opción (b), ampliada con el peso). Desde DU-12 (2026-11-25), las categorías precargadas son A, B, C, E y G.
    - Decidido por DU-29 (2026-11-25), con la normativa de TASK-007:
      - La magnitud es la **capacidad de carga**, no el peso bruto vehicular: la correspondencia pasa a ser tipo de unidad y capacidad de carga → categorías.
      - Tabla inicial: camión rígido C hasta 3.500 kg inclusive y E por encima de 3.500 kg, es decir, desde 3.501 kg en la redacción del usuario, sin hueco entre filas (el tramo de 3,5 a 3,6 t que el Reglamento no resuelve se trata como E); tractocamión y volqueta, E; moto, A (A1 si es comercial); maquinaria, G.
      - **Límites de cada fila**: RESPONDIDA (límite superior de C inclusivo; todo lo que lo supera es E).
      - **Unidad sin fila aplicable** (DB-8 parte 2): RESPONDIDA, opción (a): se rechaza la asignación hasta que el ADS configure la fila.
      - **Equivalencias**: no se precarga "E cubre C". Si la ANT la reconoce está **a verificar** (DU-30); hasta entonces, cada fila enumera todas las categorías permitidas.
    - Siguen abiertas [SO]:
      - **Camioneta** (C30): ¿B o C? TASK-007 informa que el art. 132 da B para "automóviles y camionetas con acoplados de hasta 1,75 t de carga útil" y C para "vehículos de 4 ruedas o más con capacidad de carga de hasta 3,5 t", y que no está claro cuál exige la ANT a una camioneta de cuenta propia (**a verificar**). Opciones: (a) B; (b) C; (c) B hasta un límite de capacidad de carga y C por encima. La decide el usuario con la ANT; hasta entonces no hay fila de camioneta y, por DU-29, su asignación se rechaza.
      - **A1** (nueva el 2026-11-25): DU-29 dice "A (A1 si es comercial)", pero A1 no está en el catálogo precargado (A, B, C, E y G). ¿Se añade A1 al catálogo? ¿Cómo sabe el sistema que una moto es comercial (un dato de la unidad o un tipo de unidad propio)? Recomiendo añadir A1 y un tipo de unidad "moto comercial" solo si la empresa tiene motos de uso comercial; si no, la fila de moto exige solo A.
      - **Maquinaria**: la fila G solo tiene sentido si el catálogo de tipos incluye maquinaria o montacargas, que P2 sigue sin responder.
      - Filas que se solapan y cambio de la correspondencia con asignaciones activas (subpreguntas de abajo).
      - Qué categoría exige una combinación cabezal + remolcado (P53). Con DU-29, la del tractocamión es siempre E; queda la del camión rígido con remolque.
    - Subpregunta nueva el 2026-11-25 (C30) [SO] · **resuelta en parte** por DU-29 (C y E; la camioneta sigue arriba): el usuario no ha dado la descripción de A y B, y la de C ("livianos hasta 3,5 t") puede solaparse con B para una camioneta. ¿Qué categorías habilitan una moto y una camioneta, y cuál es la descripción vigente de A, B y C ante la ANT (**a verificar**, P62)? Recomiendo que el usuario valide las cinco descripciones y las filas de moto y camioneta junto con el resto de la tabla; hasta entonces A y B se precargan sin descripción y ninguna fila de la correspondencia se da por aprobada.
    - ~~Sigue abierto: la tabla inicial de correspondencias, que el usuario debe aportar o validar. Las descripciones de C, E y G sugieren, por ejemplo, E para tractocamiones, volquetas y camiones de más de 3,5 t, pero esta tarea no lo da por aprobado [SO]. La vigencia de esas categorías ante la ANT está **a verificar** (P62). Qué categoría exige una combinación cabezal + remolcado está en P53.~~ **RESPONDIDA en parte** por DU-29 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25; corregido el 2026-11-25, antes seguía como abierta): la tabla inicial está decidida (camión rígido, tractocamión, volqueta, moto y maquinaria, arriba). De la tabla siguen abiertos solo la fila de la camioneta, A1, la maquinaria (P2) y la categoría de las combinaciones (P53); lo que falta validar ante la ANT, en DU-30 y P62.
    - Subpreguntas nuevas el 2026-11-24 (segunda revisión), todas [SO] (ISSUE-011, DB-8 parte 2, hallazgo 10 de software-architect):
      - **Límites de cada fila** (**RESPONDIDA** por DU-29): ¿el límite de peso es inclusivo? Por ejemplo, con "C: hasta 3,5 t" y "E: más de 3,5 t", ¿un camión de exactamente 3.500 kg es de C? Opciones: (a) límite superior inclusivo y límite inferior exclusivo (≤ 3.500 → C; > 3.500 → E); (b) al revés; (c) cada fila declara si su límite es inclusivo. Recomiendo (a), que coincide con la redacción "hasta" y "más de" de las descripciones precargadas; el peso se compara sin redondear.
      - **Unidad sin fila aplicable** (DB-8 parte 2) (**RESPONDIDA** por DU-29, opción (a)): si el tipo o el peso de una unidad no tienen ninguna fila en la correspondencia, ¿qué pasa al asignarla? Opciones: (a) se rechaza la asignación hasta que el ADS configure la fila; (b) se permite con advertencia; (c) no se permite dar de alta una unidad de un tipo sin fila. Recomiendo (a), porque sin fila no se puede comprobar "la categoría correspondiente al vehículo" (`§7`), pero es [SO]: hasta la respuesta no se implementa ni el rechazo ni el permiso.
      - **Filas que se solapan**: ¿puede el ADS guardar para un mismo tipo dos filas con rangos de peso que se solapan? Recomiendo que se rechace al guardar, para que cada unidad tenga una sola fila aplicable.
      - **Equivalencias** (**RESPONDIDA en parte** por DU-29: no se precarga "E cubre C"; su validez ante la ANT, a verificar): ¿una categoría habilita implícitamente otras (por ejemplo, E también para lo que exige C)? Recomiendo que no haya equivalencias implícitas: cada fila enumera todas las categorías permitidas.
      - **Cambio de la correspondencia con asignaciones activas**: si el ADS cambia la correspondencia y un conductor con una asignación activa deja de cumplirla, ¿qué pasa? Opciones, como en P44: (a) nada hasta la siguiente asignación; (b) alerta crítica; (c) cerrar o bloquear la asignación. La decide el usuario; antes UC-ADS-02 A2 daba por hecho (a).
    - Recomendación: que el usuario valide la tabla antes de la Fase 3; nunca dejar la decisión al ADF en cada asignación. Las subpreguntas deben estar respondidas antes de la Fase 5 (configuración de la correspondencia) y, la del cambio con asignaciones activas, antes de la Fase 6.
    - Equivalencia en `open-questions.md`: DB-8 (parte 1, junto con P53; parte 2, aquí).
18. **P42 — Accesibilidad y condiciones de campo** (UI) · se devolvió a la sección 7.2 el 2026-11-24 (segunda revisión, hallazgo 12 de software-architect): queda como **SUPUESTO vigente** (SUP-08, WCAG 2.1 AA) y no como BLOQUEA-INICIO. Motivo: el supuesto es la opción más exigente, así que la UX de la Fase 3 puede diseñarse con él y, si el usuario elige "sin nivel formal", no hay que rehacer nada. Ver 7.2, "Interfaz e infraestructura".
19. **P43 — Horario de operación y disponibilidad** (INF) · se devolvió a la sección 7.2 el 2026-11-24 (segunda revisión, hallazgo 12): queda como **SUPUESTO vigente** (SUP-06 y SUP-07) y no como BLOQUEA-INICIO. Motivo: la Fase 2 configura Docker Compose con reinicio automático, que vale tanto para horario laboral como para 24/7; el horario solo cambia las ventanas de respaldo y de mantenimiento y las metas de disponibilidad, que se fijan y se prueban en la Fase 8. Ver 7.2.
20. **P55 — Unidades remolcadas por cabezal y unidades que remolcan** (ENG) · nueva · **marca [SO] retirada** el 2026-11-24 (segunda revisión) · **RESPONDIDA en parte** por DU-24 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): opción (b), la recomendada. Un solo remolcado por cabezal; tractocamión → semirremolque y camión rígido → remolque; sin reglas para la volqueta. Por tanto, una remolcada no remolca a otra. Responde DB-6 y DB-15.
    - Sigue abierto · BLOQUEA-INICIO (Fase 3, solo para la precarga del catálogo de reglas de enganche): ¿remolca alguna camioneta un remolque liviano que deba registrarse como unidad? Opciones: (a) no; (b) sí, con la pareja camioneta → remolque. Recomiendo (a) salvo que exista hoy; la pareja se puede añadir después desde el catálogo.
    - Texto original. Pregunta: ¿cuántas unidades remolcadas puede llevar a la vez un cabezal (doble remolque, por ejemplo un semirremolque más un remolque) y qué tipos de unidad pueden remolcar a cuáles (solo tractocamión → semirremolque, o también camión rígido → remolque, como la configuración 2R2; ¿remolca alguna volqueta?)? ¿Puede una remolcada engancharse a otra (dolly o tren de carretera)? Añadido el 2026-11-25 (DU-12): ¿remolca alguna camioneta un remolque liviano que deba registrarse como unidad?
    - Por qué importa: fija la estructura del historial de enganche y la precarga del catálogo de reglas de enganche, que se construyen en la Fase 3, y qué combinaciones circulan.
    - Opciones: (a) solo un remolcado por cabezal y solo tractocamiones remolcan; (b) un remolcado, y también camiones rígidos con remolque; (c) hasta N remolcados según la configuración MTOP de la combinación.
    - Recomendación: la decide el usuario según su flota real; si no hay doble remolque hoy, (b), con la precarga tractocamión → semirremolque y camión rígido → remolque, y sin reglas para la volqueta. La legalidad de cada combinación según la Tabla MTOP está **a verificar** (P62).
    - Por qué ya no lleva [SO] (hallazgo 8 de software-architect, que acepto): cuántos remolcados lleva un cabezal y qué tipos remolcan describe la flota física que tiene la empresa y se registra como datos del catálogo; no es una regla que permita o prohíba una operación insegura. La parte que sí afecta a la seguridad y a la legalidad, qué combinaciones permite la Tabla MTOP, está en P62. Consecuencia: TASK-004 puede mantener como provisional la restricción de un remolcado por cabezal (DB-6), reversible, pero ninguna prueba la trata como aprobada (AC-ENG-03) y la Fase 3 no se inicia sin la respuesta.
    - Equivalencia en `open-questions.md`: DB-6 (número de remolcados) y DB-15 (qué tipos remolcan a cuáles).
21. **P57 — Kilometraje derivado de las unidades remolcadas** (ENG) [SO] · BLOQUEA-INICIO (Fase 3, por las subpreguntas que siguen abiertas) · nueva · ampliada el 2026-11-24 (segunda revisión) · **RESPONDIDA en parte** por DU-25 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25)
    - Ya decidido: opción (b), siempre el derivado del cabezal, sin hubodómetro ni alerta de discrepancia. La recomendación era (c); el usuario eligió (b). Quedan **sin objeto** la subpregunta "con hubodómetro", la E5 (instalación o sustitución del hubodómetro) y la parte de hubodómetros de DB-12. TASK-004 ya no necesita la alternativa `distance_source` de hubodómetro.
    - Siguen abiertas, con la recomendación de abajo: kilometraje inicial del remolcado al darlo de alta; corrección del cabezal en un período cerrado; corrección con enganche abierto (E3); coherencia del kilometraje del enganche (E4); anulación y corrección de enganches; enganche de duración cero (E1); quién registra el enganche y el desenganche y qué pasa si se olvida uno. Con DU-25, el olvido de un desenganche hace que el remolcado siga sumando el recorrido del cabezal, lo que adelanta por error su mantenimiento y el desgaste estimado de sus llantas.
    - Texto original. Pregunta: ¿cómo se obtiene y se corrige el kilometraje de una unidad remolcada?
    - Subpreguntas:
      - Con hubodómetro (sin objeto por DU-25): ¿manda el hubodómetro, o el derivado del cabezal? ¿Qué pasa si discrepan más de un margen?
      - Kilometraje inicial de un remolcado al darlo de alta.
      - Si se corrige a la baja una lectura del cabezal que cae dentro de un período de enganche ya cerrado, ¿se recalcula el remolcado?
      - ¿Quién registra el enganche y el desenganche, y qué pasa si se olvida registrar uno?
      - Nuevas (segunda revisión):
        - **Corrección con enganche abierto** (E3): si se aprueba una corrección del cabezal mientras tiene un enganche abierto, el derivado del remolcado baja. ¿Se admite esa bajada sin el procedimiento de RN-02 del remolcado? ¿Y si la corrección deja el cabezal por debajo del kilometraje de inicio del enganche abierto: se rechaza la corrección o se exige corregir antes el enganche?
        - **Coherencia del kilometraje del enganche** (E4): el kilometraje del cabezal que se declara en un enganche o un desenganche, ¿debe ser coherente con las lecturas confirmadas del cabezal en esa fecha (ni inferior a la última anterior ni superior a la siguiente)? Si es superior a la última lectura del cabezal, ¿se rechaza o crea una lectura del cabezal (en relación con P5)?
        - **Anulación y corrección de enganches** (hallazgo 1 de software-architect): anular o corregir un enganche baja el kilometraje derivado, igual que una corrección a la baja (RN-02). ¿Quién lo hace y con qué autorización? Antes se remitía a la recomendación de P47 con una regla provisional; ahora se decide aquí, sin regla provisional.
        - **Enganche de duración cero** (E1): ¿se admite un desenganche con la misma fecha y hora de inicio y 0 km recorridos?
        - **Instalación, avería o sustitución del hubodómetro** (DB-12, E5) (sin objeto por DU-25): ¿cómo pasa una remolcada de kilometraje derivado a hubodómetro, o de un hubodómetro a otro, sin que su kilometraje retroceda?
    - Opciones de precedencia: (a) siempre el hubodómetro si existe; (b) siempre el derivado; (c) el hubodómetro, con alerta si discrepa del derivado más de un margen configurable.
    - Recomendación: (c), con el margen sin valor por defecto hasta que el usuario lo dé; kilometraje inicial introducido por el ADF al dar de alta; recalcular siempre tras una corrección aprobada del cabezal, con auditoría; el ADF registra los enganches. El olvido de un desenganche lo decide el usuario. Para las nuevas: admitir la bajada del derivado que provoca una corrección aprobada del cabezal, y rechazar la corrección que lo deje por debajo del inicio del enganche abierto hasta corregir el enganche; exigir coherencia con las lecturas del cabezal y que un kilometraje superior a la última lectura cree una lectura del cabezal (si P5 lo admite como fuente); anular o corregir un enganche con la misma autorización que la corrección a la baja de P5, por un rol distinto del solicitante (P46), con la excepción del ADS con motivo auditado (DU-18, DU-34); rechazar el enganche de duración cero; registrar la instalación o sustitución del hubodómetro como un evento de cambio de instrumento con desfase, como en P5 (DB-12). Todo es [SO]: son recomendaciones, no supuestos.
    - Equivalencia en `open-questions.md`: DB-12 (parte de hubodómetros). Afecta también a `12-coupling.md` de TASK-004 (precedencia y tramos cerrados, que database-engineer debe dejar como provisionales ligados a esta pregunta).
22. **P58 — Equipo desde el que se trabaja en planta** · se trasladó a la sección 7.2 el 2026-11-24 (segunda revisión, hallazgo 12 de software-architect): FASE-5. Motivo: toda la aplicación es navegador en línea (DU-9), así que ninguna opción cambia la arquitectura (TASK-001) ni la Fase 2, y las pantallas de la Fase 3 son de administración en escritorio, cubiertas por SUP-09 con cualquier respuesta. La inspección, la entrega y la devolución, que son las que se hacen desde ese equipo, llegan en las Fases 5 y 6. Ver 7.2, "Interfaz e infraestructura".
23. **P59 — Archivos: formatos, tamaño, volumen y retención** · se trasladó a la sección 7.2 el 2026-11-24 (segunda revisión, hallazgo 12 de software-architect): FASE-4 (facturas), FASE-5 (fotos) y FASE-8 (volumen y retención para dimensionar los respaldos). Motivo: la arquitectura usa un volumen de archivos cualquiera que sea la respuesta, así que la Fase 2 no depende de ella. Ver 7.2, "Interfaz e infraestructura".
24. **P62 — Verificación de la normativa ecuatoriana** (DOC/DRV/VEH) · nueva · **RESPONDIDA en parte** por DU-30 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): opción (b), el equipo consulta las fuentes oficiales y el usuario valida. TASK-007 hizo la consulta (informe en `project-management/reports/TASK-007/`).
    - Validado por el usuario: licencia C/E por capacidad de carga (DU-29), COR (DU-31) y tope de 30 puntos (DU-32).
    - Informado por TASK-007 y no validado ni rechazado por el usuario: revisión técnica anual, con revisión propia de semirremolques y remolques (Resolución 025-DIR-2019-ANT); la Tabla no contempla más de un remolcado por cabezal; la matrícula de Quito se compone de especie de 5 años y documento anual de circulación (subpregunta nueva en P30); el SPPAT probablemente no lo pagan las remolcadas.
    - **Siguen sin validar** (a verificar con la ANT o el ministerio): el peso exacto que exige la ANT para C y E; si E habilita lo de C; la póliza de responsabilidad civil para cuenta propia; la versión vigente de la Tabla Nacional de Pesos y Dimensiones (TASK-007 identifica el AM 028-2022, con posible versión posterior); el nombre actual del ministerio de transporte; la relación entre el máximo de 30 puntos y el art. 98 (DU-32).
    - **Sin respuesta, responsable el área legal**: si los camiones circulan fuera del Distrito Metropolitano de Quito, lo que decide si la autorización de cuenta propia la emite la ANT o el Municipio.
    - Prioridad: ya no bloquea el cierre de MILESTONE-01 en lo validado. Lo que sigue sin validar no cambia el modelo (son textos y datos de catálogos configurables) y debe estar confirmado antes de cargar los catálogos de la Fase 5 (licencias y documentos) y, la Tabla, antes de la precarga de configuraciones de la Fase 3.
    - Texto original. Pregunta: ¿quién confirma, y antes de cuándo, la resolución vigente de transporte por cuenta propia, si la AMT revisa los semirremolques por separado, la periodicidad de la revisión técnica de los vehículos de carga y la versión vigente de la Tabla Nacional de Pesos y Dimensiones del MTOP?
    - Opciones: (a) el área legal o administrativa de la empresa; (b) el equipo consulta las fuentes oficiales y el usuario lo valida; (c) se deja como dato configurable y se verifica antes de la puesta en marcha (MILESTONE-08).
    - Recomendación: (a) para la resolución y la Tabla MTOP, que precargan catálogos; (c) para la periodicidad de la revisión técnica, porque las fechas se registran desde cada documento y no cambian el modelo.
    - Incluye, desde la segunda revisión del 2026-11-24, qué combinaciones de cabezal y remolcados permite la Tabla MTOP (la parte legal de P55).
25. **P63 — Estado y condición de las unidades para registrar un enganche** (ENG) [SO] · nueva el 2026-11-24 (segunda revisión; DB-13 parte 1, hallazgo 6 de software-architect y m-h de test-analyst) · **RESPONDIDA** por DU-26 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): opción (c), el enganche se permite siempre y la condición solo se valida al asignar (P54). Ya no bloquea la Fase 3.
    - **Riesgo aceptado por el usuario** (para security-engineer y test-analyst): el análisis no recomendaba (c) y señalaba que una unidad dada de baja debería rechazarse en cualquier opción; con (c), el historial de enganches puede mostrar enganchada una unidad dada de baja, fuera de servicio o con una retención abierta, y su kilometraje derivado sigue sumando. El control queda solo en la asignación (P54, Fase 6), que sigue abierta.
    - Texto original. Pregunta: ¿se puede registrar el enganche de una unidad remolcada, o a un cabezal, que está dada de baja, "Fuera de servicio", "Suspendida por seguridad" o "En mantenimiento"? Y, desde la Fase 5, ¿una retención abierta por condición crítica (RF-INS-08) del remolcado o del cabezal impide engancharlos?
    - Por qué importa: el enganche es una operación propia, distinta de la asignación, y existe desde la Fase 3 junto con los estados; las retenciones llegan en la Fase 5. P54 solo trata el efecto de la condición del remolcado sobre la asignación del cabezal (Fase 6).
    - Opciones: (a) se rechaza el enganche en todos esos casos; (b) se rechaza con baja, "Fuera de servicio", "Suspendida por seguridad" o retención abierta, y se permite "En mantenimiento" (por ejemplo, para llevar el remolcado al taller); (c) se permite siempre y solo se valida al asignar (P54).
    - Recomendación: la decide el usuario. Señalo que una unidad dada de baja ya no forma parte de la flota operativa, por lo que lo coherente es rechazarla en cualquier opción, y que con (c) el sistema registraría como enganchada una unidad que no puede circular. Hasta la respuesta no se implementa ni el rechazo ni el permiso.
    - Equivalencia en `open-questions.md`: DB-13 parte 1 (la parte 2 está en P54).

#### 7.2 Pueden esperar a su fase (agrupadas por módulo)

**Documentación legal (DOC)**: FASE 5 (DU-8).
- **P29 — Denominación vigente del seguro obligatorio** · **RESPONDIDA** por DU-7 (`CHANGE:docs-sppat-en-lugar-de-soat`, 2026-11-24): es el SPPAT, que sustituyó al SOAT en 2015 y se paga con la matrícula; se controla a través de la matrícula (opción (b) del texto original). SUP-10 queda retirado.
  - Texto original: (a) registrar el SPPAT como documento propio; (b) considerarlo incluido en la matrícula; (c) otra denominación.
- **P30 — Campos, antelación, adjuntos, historial y aplicabilidad de los documentos** · FASE 5 · **RESPONDIDA en parte** por DU-10 (catálogo de tipos por nivel con la lista precargada; la opción "documentos adicionales como catálogo ampliable" queda decidida). Cambiada el 2026-11-24.
  - Sigue abierto:
    - Campos de cada documento: (a) número, emisión, vencimiento y adjunto; (b) (a) más entidad emisora y costo.
    - Antelación de la alerta de cada tipo precargado (sin valor por defecto).
    - A qué tipos de unidad aplica cada documento precargado (por ejemplo, la habilitación y la póliza a las remolcadas) y si se considera "ausente" un documento que aplica y no está registrado.
    - ~~Cómo se sabe que una unidad necesita el certificado de operación del MTOP: (a) el ADF lo marca en la unidad; (b) se deduce de su configuración y peso según la Tabla~~: **RESPONDIDA** por DU-31 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25). El documento que vence es el COR, que aplica a toda unidad de 3.500 kg o más de peso bruto vehicular, así que se deduce del peso (su falta o vencimiento solo genera alerta, DU-35); el certificado especial de un solo viaje queda como dato opcional sin vencimiento.
    - Si el día de vencimiento cuenta como vigente: pasa a P60.
    - Nueva el 2026-11-25 (TASK-007): en Quito la matrícula se compone de la especie de matrícula (5 años) y el documento anual de circulación (1 año, que exige la revisión técnica aprobada y el pago anual). ¿Se controlan como un solo documento "matrícula anual" (como hoy) o como dos tipos de documento? Recomiendo dos, porque vencen en fechas distintas; lo decide el usuario. El SPPAT sigue sin ser un documento aparte (DU-7).
    - Nueva el 2026-11-25 (DU-31): ¿cómo se registra el certificado especial de un solo viaje como "dato opcional sin vencimiento": como un tipo de documento que no vence o como una observación de la unidad? Recomiendo un tipo de documento sin vencimiento y no precargado como obligatorio, para conservar el adjunto.
    - Nueva el 2026-11-25 (DU-31 y DU-35, hallazgo de la tercera revisión de test-analyst): ¿qué hace el sistema con la vigencia precargada de 2 años del COR al registrarlo? Opciones: (a) nada, el vencimiento lo introduce siempre el usuario desde el documento; (b) propone emisión + 2 años y el usuario lo confirma; (c) copia el vencimiento del documento y avisa si no coincide con emisión + 2 años. Recomiendo (c), igual que la vigencia de la licencia en P19, porque la fecha legal es la impresa. Lo decide el usuario; hasta entonces ninguna prueba da por aprobado un uso de la vigencia.
  - Recomendación: campos (a) con historial de renovaciones (SUP-05); antelación por tipo dada por el usuario; ausente = aplica y no hay documento vigente.
- **P31 — ¿Un documento legal vencido bloquea la asignación?** [SO] · **RESPONDIDA** por DU-8 (`CHANGE:p34-p18-docs-legales-offline`, 2026-11-24): solo alerta, no bloquea (opción (b) del texto original). Se aplica a documentos de la empresa y de todas las unidades (RN-42).
  - Texto original: (a) bloquea siempre; (b) solo alerta; (c) según el tipo de documento.
- **P61 — Seguro privado de flota** · FASE 5 · nueva
  - Pregunta: además del SPPAT (incluido en la matrícula) y de la póliza de responsabilidad civil precargada, ¿la empresa contrata un seguro privado de flota cuyo vencimiento deba controlarse? (`PROJECT.md`, Restricciones, lo deja pendiente.)
  - Opciones: (a) no; (b) sí, como tipo de documento de nivel unidad; (c) sí, como documento de nivel empresa con las unidades cubiertas.
  - Recomendación: si existe, (b) o (c) según cómo esté emitida la póliza; se añade desde el catálogo sin cambiar código.

**Vehículos (VEH)**
- **P3 — ¿Qué estados permiten asignar?** [SO] · FASE 6
  - Opciones:
    - (a) Solo "Disponible".
    - (b) "Disponible" y "En mantenimiento", si el mantenimiento no impide el uso.
    - (c) Todo salvo "Fuera de servicio", que es lo único que dice `§8`.
  - Recomendación: (a).
  - Nota del 2026-11-25: DU-17 decide cómo se ponen los estados, no cuáles permiten asignar; P3 sigue abierta. También decide aquí el usuario qué pasa si se pone un estado manual a una unidad con asignación activa (RF-VEH-05, UC-ADF-12 A4).

**Mantenimiento (MNT)**: FASE 4.
- **P8 — Unidad de los planes y precedencia**
  - Opciones de unidad: (a) solo km; (b) km o tiempo, lo que ocurra primero; (c) km, tiempo u horas. Nota del 2026-11-25: DU-22 añade el horómetro opcional, así que (c) es posible para las unidades que lo tengan.
  - Opciones de precedencia: plan del vehículo sobre el del modelo, o suma de ambos.
  - Recomendación: (b), con el plan del vehículo prevaleciendo sobre el del modelo para el mismo tipo.
- **P9 — Definición de próximo, pendiente y vencido, y si un vencido bloquea** [SO]
  - Opciones:
    - (a) Próximo = faltan N km o menos; pendiente = alcanzado sin registrar; vencido = superado en más de M km o días (N y M configurables).
    - (b) Solo próximo y vencido (C11).
  - Recomendación: (a). La consecuencia del vencido para la asignación la decide el usuario; no se asume.
- **P11 — Estados de la orden, catálogos e inventario**
  - Opciones:
    - (a) Registro de hechos realizados, sin flujo.
    - (b) Flujo programado → en curso → finalizado, ligado a "En mantenimiento".
  - Catálogos: talleres y técnicos.
  - Recomendación: (b) con catálogo de talleres y técnicos. Los repuestos como texto o líneas libres; el inventario fuera de alcance salvo que el usuario lo pida.
  - Cambiada el 2026-11-24, también:
    - ¿El catálogo de talleres y proveedores registra su RUC (DU-2)? Recomiendo que sí, opcional y con validación de formato.
    - ¿Se admite registrar un mantenimiento con fecha de realización futura? Recomiendo que no en el registro de hechos; lo futuro se modela como mantenimiento programado si se elige (b).
- **P12 — Garantía, IVA y adjuntos**
  - Opciones de garantía: por fecha, por kilometraje o por ambos.
  - IVA: subtotal + IVA desglosado, o importes con IVA incluido.
  - Recomendación: garantía por fecha y, opcionalmente, por km. Subtotal e IVA desglosados, con la tarifa de IVA configurable, sin fijar el porcentaje vigente (**a verificar**). Adjuntos en PDF, JPG o PNG con un tamaño máximo configurable.
  - Equivalencia en `open-questions.md`: DB-3 (costos con o sin IVA y desglose).
- **P36 — ¿Un defecto o una novedad origina un mantenimiento correctivo?** (también INS)
  - Opciones: (a) vínculo opcional; (b) vínculo obligatorio para liberar el vehículo; (c) sin vínculo.
  - Recomendación: (a).
- **P37 — Fechas del calendario para planes por kilometraje**
  - Opciones:
    - (a) Solo los planes por tiempo y los mantenimientos programados aparecen en el calendario.
    - (b) Fecha estimada a partir del promedio de km diario.
  - Recomendación: (a). La fecha estimada de (b) es una predicción que puede inducir a error.
- **P41 — Punto de partida del cálculo sin mantenimiento previo**
  - Opciones: (a) km de alta del vehículo; (b) km de alta del plan; (c) un valor inicial que el ADF registra.
  - Recomendación: (c), obligatorio al crear el plan.
  - Cambiada el 2026-11-24: ¿el "último mantenimiento del tipo" (K0) es el más reciente por fecha o el de mayor kilometraje? Difieren si se registra tarde un mantenimiento antiguo. Recomiendo el de mayor kilometraje no anulado, coherente con un plan por kilometraje.
- **P49 — Valores reales de los planes**
  - Por qué importa: los ejemplos no son definitivos (`§17.3`).
  - Opciones: (a) el usuario los carga desde la configuración; (b) el usuario entrega una tabla para la carga inicial.
  - Recomendación: (a) o (b), sin valores de ejemplo precargados.

**Llantas (TIR)**: FASE 4.
- **P13 — Posiciones, repuesto y bodega**
  - Opciones: (a) posiciones libres en texto; (b) esquema de posiciones por configuración de ejes asociado al tipo o modelo de vehículo.
  - Recomendación: (b), con las llantas de repuesto como posición propia y la bodega como ubicación sin vehículo. Resolver también C10. Cambiada el 2026-11-24: con DU-10 cada unidad tiene configuración MTOP; recomiendo derivar de ella el esquema de ejes y que las remolcadas tengan sus propias posiciones.
  - Subpregunta (segunda revisión del 2026-11-24, DB-4): ¿hay un solo esquema de posiciones por modelo o puede variar entre unidades del mismo modelo? Recomiendo que el esquema se asigne a cada unidad, con el del modelo o la configuración MTOP como valor sugerido.
  - Subpregunta nueva el 2026-11-25 (DU-12): las motos y las camionetas no tienen, según P35, configuración MTOP. ¿De dónde sale su esquema de posiciones? Recomiendo un esquema por tipo de unidad (por ejemplo, dos posiciones para una moto), editable por unidad, como en DB-4.
  - Equivalencia en `open-questions.md`: DB-4.
- **P14 — Vida útil en reinstalaciones, reencauche, labrado y límite** [SO para el límite]
  - Opciones de acumulación: (a) suma de los km recorridos en cada montaje; (b) se reinicia en cada instalación.
  - Recomendación: (a). Vida útil por llanta, con valor sugerido desde el modelo de llanta. Número de serie único. El reencauche como un nuevo ciclo de vida que conserva el historial. El labrado como dato opcional de la inspección. Si el límite bloquea, lo decide el usuario.

**Inspecciones (INS)**: FASE 5.
- **P10 — Qué es crítico y si el bloqueo es automático** [SO]
  - Opciones:
    - (a) Cada elemento de la plantilla se marca como crítico o no, y "Defectuoso" en un elemento crítico es condición crítica.
    - (b) Todo "Defectuoso" es crítico.
    - (c) El conductor marca la criticidad.
  - Bloqueo: automático, o propuesta al SUP.
  - Recomendación: (a). Si el bloqueo es automático o una propuesta al SUP lo decide el usuario.
  - Subpregunta nueva el 2026-11-25 (hallazgo de la tercera revisión de test-analyst) [SO][R3]: la liberación de un vehículo bloqueado está sujeta a la separación de funciones (RN-29, RF-USR-09), pero ningún requisito dice quién la "solicita". Opciones: (a) el solicitante es quien registró la inspección o la condición crítica que bloqueó el vehículo; (b) hay un paso explícito de solicitud de liberación (por ejemplo, el ADF tras la reparación) y el SUP la autoriza; (c) la liberación es un acto único del SUP sin solicitud, y la separación de funciones no se le aplica. Recomiendo (b), porque deja claro quién pide y quién autoriza y encaja con la excepción del ADS (DU-18). Lo decide el usuario antes de la Fase 5; hasta entonces la separación de funciones en la liberación no se implementa ni se prueba como aprobada.
- **P15 — ¿Quién inspecciona?** (C6)
  - Opciones: (a) el conductor asignado en esa semana; (b) cualquier conductor habilitado; (c) una persona designada por camión.
  - Recomendación: la obligación es por camión, la ejecuta un conductor autenticado y el sistema registra quién fue, opción (b). Confirmar.
  - Cambiada el 2026-11-24 [SO]: ¿deben inspección semanal los vehículos "Fuera de servicio", "En mantenimiento" o dados de baja? Recomiendo que los dados de baja no; para los otros dos, lo decide el usuario. Las unidades remolcadas se tratan en P56.
  - Subpregunta nueva el 2026-11-25 (DU-12) [SO]: `§6` pide la inspección semanal de "cada camión". ¿La deben también las motos y las camionetas? Recomiendo que sí, porque DU-12 convierte "camión" en "unidad", pero lo decide el usuario. Con qué plantilla, en P18.
  - Subpregunta (segunda revisión del 2026-11-24, DB-5): ¿puede haber más de una inspección semanal del mismo vehículo en el mismo período (P16), por el mismo conductor o por varios? Recomiendo que sí, sin límite, y que cuente como hecha la primera finalizada.
  - Equivalencia en `open-questions.md`: DB-5 (también con P16).
- **P16 — Período semanal**
  - Opciones: (a) semana calendario de lunes a domingo en `America/Guayaquil`; (b) 7 días desde la última inspección.
  - Recomendación: (a).
- **P17 — "Inspección crítica pendiente"** [SO]
  - Opciones: (a) hallazgo crítico sin liberar; (b) inspección semanal no realizada; (c) ambas.
  - Recomendación: (a) para RN-25. Si la falta de inspección bloquea lo decide el usuario.
- **P18 — Fotos, conectividad y versionado** · **conectividad RESPONDIDA** por DU-9 (`CHANGE:p34-p18-docs-legales-offline`, 2026-11-24): sin versión para celular ni modo sin conexión; todo requiere conexión al servidor. Cierra el hallazgo MAJOR de software-architect (ISSUE-005): la conectividad ya no condiciona TASK-001 como pregunta abierta.
  - Sigue abierto, FASE 5:
    - Fotos: obligatorias si "Defectuoso", opcionales o siempre.
    - Versionado de plantillas (SUP-04).
    - Nueva el 2026-11-25 (DU-12): ¿una sola plantilla para todos los tipos de unidad, o una por tipo (moto, camioneta, unidades pesadas, remolcadas)? Recomiendo plantillas asignables por tipo de unidad, porque varios elementos de `§6` (limpiaparabrisas, cinturones de seguridad, triángulos, llantas de repuesto) no aplican a una moto, y con una sola plantilla habría que responder "No aplica" en cada inspección. Enlaza con P56.
  - Recomendación: foto obligatoria en "Defectuoso" de elementos críticos y versionado de plantillas. Ya no se recomienda borrador local (DU-9). El equipo de inspección se pregunta en P58 y los archivos en P59.
- **P21 — Novedades, incidencias y combustible** (también ASG y DSH)
  - Pregunta: ¿una entidad "novedad" con tipo, descripción, fotos, estado (abierta, en gestión, cerrada) y responsable? ¿Las "incidencias" del dashboard son las mismas? ¿Se registran accidentes? ¿El combustible se mide en fracción de tanque, porcentaje o galones? ¿Se registran cargas de combustible?
  - Recomendación: una sola entidad "novedad" con un tipo que incluya "incidente o accidente", y el combustible en fracción de tanque. Las cargas y el consumo, fuera de alcance salvo que el usuario los pida.
- **P56 — Inspección semanal de las unidades remolcadas** [SO] · FASE 5 (TASK-004 puede modelarla como provisional) · nueva
  - Pregunta: DU-10 dice que cada unidad remolcada tiene sus inspecciones. ¿Deben una inspección semanal propia, con su propio pendiente y su propia alerta?
  - Opciones: (a) sí, con una plantilla propia para remolcadas; (b) sí, pero como sección de la inspección del cabezal al que están enganchadas esa semana; (c) no semanal, solo en la entrega o el enganche.
  - Recomendación: la decide el usuario. Señalo que con (b) un remolcado desenganchado toda la semana quedaría sin inspeccionar, y que con (a) hace falta decidir quién la hace si no tiene conductor asignado.
  - Equivalencia en `open-questions.md`: DB-11 (el modelo de TASK-004 la deja como provisional, opción (a), lo que admite la definición de FASE-N; no es una regla aprobada).

**Conductores (DRV)**: FASE 5.
- **P19 — Conductor como usuario, varias licencias, estado laboral, puntos y exámenes** · **RESPONDIDA en parte** por DU-10 (vigencia de 5 años y 30 puntos iniciales; los puntos ya no están fuera de alcance)
  - Recomendación:
    - Todo conductor activo tiene usuario.
    - Una o varias licencias vigentes, con categoría cada una.
    - Estado laboral en catálogo, con activo, vacaciones, licencia médica, suspendido y desvinculado como propuesta para que el usuario la valide.
    - Si un estado distinto de "activo", o un conductor desactivado, impide asignar lo decide el usuario [SO].
    - Exámenes médicos fuera de alcance salvo petición. Los puntos, en P51 y P52.
  - Tipos de identificación: cédula y pasaporte. El RUC de DU-2 no se aplica a conductores (se recoge en P11 para talleres y proveedores); confirmarlo.
  - Cambiada el 2026-11-24: ¿cómo se usa la vigencia de 5 años? Opciones: (a) el vencimiento se copia siempre de la licencia; (b) se propone emisión + 5 años y el ADF lo confirma; (c) se copia de la licencia y el sistema avisa si no coincide con emisión + vigencia. Recomiendo (c): la fecha legal es la impresa y el aviso detecta errores de digitación sin inventar la fecha.
  - También: ¿la identificación del conductor es única entre conductores no desactivados? Recomiendo que sí (SUP-11).
- **P44 — Licencia que vence durante una asignación activa** [SO] · FASE 6
  - Opciones: (a) se valida solo al crear y entregar; (b) además, alerta crítica al vencer durante la asignación; (c) además, impedir asignaciones cuyo período previsto supere el vencimiento.
  - Recomendación: (b) más (c). La decide el usuario.
- **P51 — Puntos de licencia bajos o agotados y asignación** [SO] · FASE 6 (la alerta de puntos es de la Fase 5 y no depende de esta respuesta) · nueva
  - Pregunta: si el saldo de puntos de un conductor alcanza el umbral, o llega a cero, ¿se le pueden asignar vehículos?
  - Opciones: (a) solo alerta, nunca bloquea; (b) bloquea al llegar a cero; (c) bloquea al alcanzar un umbral configurable; (d) bloquea solo cuando la licencia consta como suspendida, con un estado de licencia registrado aparte.
  - Recomendación: la decide el usuario. Señalo que el efecto legal de agotar los puntos sobre la licencia está **a verificar**, y que (d) exige registrar el estado de la licencia, que hoy no está en ningún requisito.
  - Equivalencia en `open-questions.md`: DB-9. Su situación allí debe leerse como pendiente de esta pregunta: ni "solo alerta" ni el bloqueo están aprobados.
- **P52 — Registro de los puntos de licencia** · FASE 5 · nueva
  - Pregunta: ¿de dónde salen los puntos y cada cuánto se actualizan? ¿"Alcanzar el umbral" es menor o igual, o estrictamente menor? ¿Se recuperan puntos con el tiempo?
  - Opciones de fuente: (a) el ADF los registra a mano tras consultarlos en la ANT, con fecha; (b) integración con la ANT.
  - Recomendación: (a), con frecuencia de consulta que fije el usuario y alerta si un conductor lleva más de N días sin actualización (N sin valor por defecto); "alcanzar" = menor o igual; la integración (b), fuera de la primera versión (P50). La recuperación de puntos se registra como un cambio más del saldo, sin calcularla.
  - Subpregunta (segunda revisión del 2026-11-24, m-d de test-analyst): ¿tiene el saldo un máximo (por ejemplo, el saldo inicial de 30) o puede superarlo? Recomiendo que no supere el saldo inicial configurado, salvo que la normativa de la ANT diga otra cosa (**a verificar**). **RESPONDIDA** por DU-32 (`CHANGE:respuestas-lotes-2-4-normativa`, 2026-11-25): 30 es un máximo rígido. **A verificar**: el art. 98 de la Ley de Tránsito da 2 puntos extra por año sin sanción, lo que puede no coincidir con ese máximo (TASK-007).
    - Subpregunta nueva el 2026-11-25: el saldo inicial de 30 es configurable (DU-10). Si el ADS lo cambia, ¿cambia también el máximo rígido, o el máximo sigue en 30? Recomiendo que el máximo sea el mismo valor configurado que el saldo inicial, para que no puedan divergir.
  - Equivalencia en `open-questions.md`: DB-10. La forma de guardar los puntos (historial de saldos o libro de movimientos) es decisión de diseño de TASK-004, no del usuario; aquí solo se pregunta la fuente, la frecuencia y los límites.

**Vencimientos (DOC, DRV, MNT)**: FASE 4 (garantías), con efecto en las Fases 5 y 6.
- **P60 — Límite del día de vencimiento y cálculo de los hitos** [SO para las licencias] · FASE 4 · nueva
  - Pregunta: si un documento, una licencia o una garantía "vence el día D", ¿es válido durante todo el día D en `America/Guayaquil`? ¿El aviso "al vencer" sale el día D o el D+1? ¿Cómo se calcula "D − N meses" cuando el día no existe en ese mes (por ejemplo, 6 meses antes del 31 de agosto)?
  - Por qué importa: decide si una licencia que vence hoy permite asignar hoy (RN-19), el estado de los documentos (RF-DOC-02) y las garantías vigentes (RF-MNT-08). No hay una pregunta equivalente a P30 para las licencias.
  - Opciones: (a) D válido hasta las 23:59:59, vencido desde D+1 a las 00:00, aviso "al vencer" en D+1; (b) vencido desde D a las 00:00, aviso en D.
  - Recomendación: (a), que coincide con la lectura habitual de una fecha impresa; "D − N meses" sobre un día inexistente toma el último día de ese mes. Para las licencias, la decide el usuario, porque es [SO].
  - Subpregunta (segunda revisión del 2026-11-24, m-e de test-analyst): la misma regla para sumar años o meses, por ejemplo la vigencia de una licencia emitida el 2028-02-29 más 5 años (el 2033-02-29 no existe). Recomiendo la misma regla del último día del mes (2033-02-28); como la vigencia solo se usa para proponer o avisar (P19), no fija ningún vencimiento sin confirmación del usuario.

**Asignaciones (ASG)**: FASE 6.
- **P20 — Incompatibilidad, flujo y asignaciones futuras** [SO]
  - Opciones de incompatibilidad: (a) un conductor no tiene dos asignaciones activas a la vez; (b) tampoco períodos previstos que se solapen.
  - Opciones de flujo: (a) solicitud → autorización → entrega → devolución; (b) asignación directa con autorización posterior.
  - Recomendación: incompatibilidad (b) y flujo (a), con asignaciones futuras permitidas pero validadas de nuevo en la entrega.
  - Cambiada el 2026-11-24: convención de los límites. ¿Una asignación de 08:00 a 12:00 y otra de 12:00 a 14:00 se solapan? Recomiendo intervalos semiabiertos [salida, devolución): no se solapan, y a las 12:00 exactas el vehículo no está asignado a la primera. La misma convención vale para la consulta de quién usó un camión y para los enganches (RF-ENG-07).
- **P38 — Condición física en entrega y devolución**
  - Opciones: (a) texto libre y fotos; (b) checklist breve configurable; (c) reutilizar la plantilla de inspección.
  - Recomendación: (b), configurable igual que la plantilla, con fotos opcionales.
- **P45 — Devoluciones anómalas**
  - Pregunta: ¿qué pasa si el conductor no registra la devolución o la registra tarde? ¿Quién la registra en su lugar?
  - Recomendación: el SUP o el ADF pueden registrarla con motivo auditado, con una alerta por devolución vencida respecto a la hora prevista.
  - Cambiada el 2026-11-24: un kilometraje final inferior al inicial se rechaza por integridad (RN-41). ¿Qué se hace si el odómetro se sustituyó o se reinició durante la asignación? Recomiendo registrarlo como un evento propio de cambio de odómetro, autorizado y auditado, que no pase por la corrección a la baja de RN-02. El mismo caso fuera de una asignación está en P5; conviene responder las dos igual. El del hubodómetro de una remolcada quedó sin objeto por DU-25.
  - Equivalencia en `open-questions.md`: DB-12 (parte de la asignación activa).
- **P53 — Asignación con unidades remolcadas** [SO] · FASE 6 (recomendado antes de cerrar TASK-004) · nueva
  - Pregunta: cuando un tractocamión sale con un semirremolque o un remolque enganchado, ¿se asigna al conductor solo el cabezal o la combinación? ¿Qué categoría de licencia exige la combinación?
  - Opciones: (a) solo el cabezal; el remolcado se sigue por el historial de enganche; (b) la combinación, de modo que el remolcado también tiene una asignación activa y aparece en "quién usó"; (c) solo el cabezal, pero la validación de categoría usa el peso de la combinación.
  - Nota del 2026-11-25: por DU-29 el tractocamión exige siempre E, así que la categoría de la combinación tractocamión + semirremolque ya no depende de esta pregunta; sí la del camión rígido con remolque (DU-24) y si el remolcado tiene asignación activa.
  - Recomendación: la decide el usuario. Señalo que con (a) la categoría se valida solo con el cabezal, y que la categoría E precargada menciona "con o sin remolque", lo que sugiere validar la combinación. Una cuarta opción, que propone TASK-004 (DB-8 parte 1, B), es validar la categoría del conductor contra el cabezal y contra cada unidad enganchada al salir.
  - Equivalencia en `open-questions.md`: DB-7 (si se asigna el remolcado) y DB-8 parte 1 (qué unidades se comprueban para la categoría). La parte 2 de DB-8 está en P7.
- **P54 — Efecto de la condición del remolcado sobre el cabezal** [SO] · FASE 6 · nueva
  - Pregunta: si la unidad remolcada enganchada está "Fuera de servicio", "Suspendida por seguridad" o "En mantenimiento", tiene una inspección crítica pendiente, le falta la inspección semanal o tiene un mantenimiento vencido, ¿afecta a la asignación del cabezal?
  - Opciones: (a) no; cada unidad se valida por separado; (b) sí, las mismas reglas de asignación del cabezal se aplican al remolcado enganchado; (c) solo algunas (por ejemplo, fuera de servicio e inspección crítica).
  - Recomendación: la decide el usuario. Los documentos vencidos del remolcado no bloquean (DU-8), salvo que el usuario diga que esa decisión no cubre a las remolcadas.
  - Si esas mismas condiciones impiden registrar el enganche, que es una operación distinta de la asignación, se preguntaba en P63. **RESPONDIDA** por DU-26: no lo impiden. Por eso P54 es ahora el único control de la condición del remolcado, y la baja y la retención abierta del remolcado se añaden a la lista de condiciones de esta pregunta.
  - Equivalencia en `open-questions.md`: DB-13 parte 2 (la parte 1 está en P63).

**Alertas (ALR)**
- **P23 — Estados, responsable, resolución, escalamiento, destinatarios y frecuencia** · FASE 4 (estados, responsable y frecuencia), FASE 7 (resto)
  - Opciones de estados: (a) abierta → en gestión → resuelta, más descartada; (b) abierta → resuelta.
  - Opciones de resolución: automática cuando desaparece la condición, o manual.
  - Recomendación:
    - Estados (a).
    - Resolución automática para las alertas por condición (kilometraje, vencimientos) y manual para los defectos críticos.
    - Responsable por defecto según el tipo de alerta.
    - Evaluación al menos diaria y además al registrar kilometraje.
- **P39 — Prioridad por tipo y umbral** · FASE 4
  - Opciones: (a) prioridad fija por tipo; (b) configurable por tipo y umbral.
  - Recomendación: (b), con una propuesta inicial que el usuario valida. Por ejemplo, defecto crítico = Crítica.
  - Cambiada el 2026-11-24, también:
    - ¿El número de umbrales de llanta es fijo (tres: 75 %, 90 % y límite) o configurable? Recomiendo configurable, con un mínimo de uno.
    - ¿Valen las validaciones de SUP-12 (porcentajes entre 1 y 100, umbrales crecientes sin repetir, intervalos de licencia distintos)? Recomiendo que sí.
    - Prioridad de la alerta de puntos de licencia (DU-10).
- **P40 — "Mismo evento"** · FASE 4
  - Opciones:
    - (a) Una alerta por objeto y condición que sube de prioridad al cruzar cada umbral (6, 3 y 1 mes; 75 %, 90 % y 100 %).
    - (b) Una alerta distinta por umbral.
  - Recomendación: (a).
- **P22 — Envío real por correo y SMTP** · FASE 7
  - Opciones: (a) en la primera versión; (b) solo la arquitectura preparada.
  - Recomendación: (a) si existe SMTP corporativo, porque las alertas críticas solo dentro de la aplicación pueden pasar desapercibidas.

**Dashboard y reportes (DSH)**: FASE 7.
- **P27 — Disponibilidad, reportes y exportación**
  - Opciones de disponibilidad: (a) vehículos en Disponible o Asignado sobre el total no anulado, en un instante; (b) días-vehículo disponibles sobre días-vehículo del período.
  - Recomendación: (b) para los gráficos y (a) para el indicador del momento. Reportes de costos por vehículo, tipo y mes, con exportación a Excel/CSV, y PDF si se pide.

**Interfaz e infraestructura**
- **P42 — Accesibilidad y condiciones de campo** · SUPUESTO vigente (SUP-08); confirmar antes de la FASE 8 (pruebas) · historial: BLOQUEA-INICIO desde la primera corrección del 2026-11-24; devuelta aquí en la segunda revisión del mismo día (hallazgo 12 de software-architect), porque tener a la vez supuesto y bloqueo es incoherente y el supuesto es la opción más exigente.
  - Opciones: (a) WCAG 2.1 AA; (b) sin nivel formal.
  - Recomendación: (a) como referencia (RNF-13). La prueba en exteriores solo aplica si P58 incluye tableta.
- **P43 — Horario de operación y disponibilidad** · SUPUESTO vigente (SUP-06 y SUP-07); FASE 8 · historial: BLOQUEA-INICIO desde la primera corrección del 2026-11-24; devuelta aquí en la segunda revisión del mismo día (hallazgo 12), porque la configuración de la Fase 2 (reinicio automático) vale para cualquier horario.
  - Opciones: (a) horario laboral; (b) 24/7 por turnos.
  - Recomendación: preguntarlo a operaciones. Influye en las ventanas de respaldo y de mantenimiento y en las metas de disponibilidad (Fase 8).
- **P58 — Equipo desde el que se trabaja en planta** (UI/INS) · FASE-5 (antes de crear las tareas de inspección; también la usan la entrega y la devolución de la Fase 6) · nueva · historial: BLOQUEA-INICIO de TASK-001 y la Fase 2 en la primera corrección del 2026-11-24; en la segunda revisión del mismo día se dejó primero como bloqueo de la UX de la Fase 3 y después se trasladó aquí (hallazgo 12 de software-architect). Si ux-ui-designer necesita los tamaños de tableta para el sistema visual de la Fase 3, lo eleva a technical-lead y la pregunta vuelve a 7.1.
  - Pregunta: sin versión para celular (DU-9), ¿desde qué equipo hace el conductor la inspección, la entrega, la devolución y las novedades?
  - Subpregunta (m-c de test-analyst): ¿cuál es la resolución mínima de pantalla, en píxeles de ancho y alto, de ese equipo? La necesitan RNF-12 y AC-INS-09.
  - Opciones: (a) PC de escritorio de la planta, con las fotos subidas como archivo; (b) tableta con navegador conectada a la red interna, con fotos de su cámara; (c) ambos.
  - Recomendación: no la supongo; la decide el usuario. Señalo que con (a) la inspección no se hace junto al vehículo, y que (b) exige cobertura de red interna donde se inspecciona, porque no hay modo sin conexión. La resolución la da el usuario a partir de los equipos reales.
- **P59 — Archivos: formatos, tamaño, volumen y retención** [DP] · FASE 4 (formatos y tamaño de facturas), FASE 5 (fotos) y FASE 8 (volumen y retención, para dimensionar los respaldos) · nueva (`ROADMAP.md`, "Fotos de inspección", la proponía sin número) · historial: BLOQUEA-INICIO de la Fase 2 hasta la segunda revisión del 2026-11-24 (hallazgo 12 de software-architect: la arquitectura usa un volumen de archivos sea cual sea la respuesta).
  - Pregunta: ¿qué formatos y tamaño máximo se admiten en fotos y facturas, cuántas se esperan al mes y cuánto tiempo se conservan?
  - Opciones de retención: (a) indefinida; (b) un plazo fijo por tipo de archivo; (c) según la política documental de la empresa.
  - Recomendación: (c) si existe; si no, (b), con PDF, JPG y PNG y un tamaño máximo configurable. El almacenamiento técnico lo decide software-architect en TASK-001.

**Auditoría (AUD)**
- **P47 — Quién anula cada tipo de registro** · FASE 4 (primeros registros anulables: mantenimientos y movimientos de llanta) · reclasificada el 2026-11-24 desde BLOQUEA-INICIO: en la Fase 3 la baja de vehículos la cubre P35, la de usuarios RF-USR-02 y el kilometraje se corrige por RN-02. Corregido en la segunda revisión del 2026-11-24 (hallazgo 1 de software-architect): la anulación y la corrección de enganches ya no se cubren con la recomendación de abajo. Bajan el kilometraje derivado, así que equivalen a la corrección a la baja de RN-02 [SO] y se deciden en P57, que bloquea el inicio de la Fase 3, sin regla provisional.
  - Opciones: (a) el dueño del registro; (b) solo ADF o SUP con motivo; (c) solo el ADS.
  - Recomendación: (b), con motivo obligatorio y auditado. El kilometraje va siempre por la corrección de RN-02, nunca por anulación directa.
  - Nota del 2026-11-25: la auditoría de toda anulación ya está decidida (DU-19); aquí solo queda quién anula. Si la anulación requiere autorización de otro, se aplica la separación de funciones de DU-18 (RN-48).
  - Cambiada el 2026-11-24 [SO]: ¿qué pasa al anular una asignación **activa**? ¿El vehículo vuelve solo a "Disponible"? ¿El kilometraje de entrega registrado se conserva? Recomiendo exigir antes una devolución (aunque sea registrada por el SUP, P45) y no permitir anular una asignación activa; la decide el usuario.
- **P50 — Integraciones** (GPS o telemetría, facturación electrónica, nómina o RR. HH., ERP) · sin fase hasta decisión (`PROJECT.md`, Excluido)
  - Recomendación: fuera de la primera versión, con la API documentada como punto de integración futuro.

#### 7.3 Equivalencia con las preguntas DB-n de TASK-004 (fuente única)
Añadida en la segunda revisión del 2026-11-24. Comprobada contra la tabla de software-architect y contra `docs/database/open-questions.md`. Corrijo dos puntos de esa tabla: DB-1 y DB-2 van las dos a P35 (no hay una P por cada DB), y DB-5 corresponde a P15 y a P16. El texto que el usuario responde es el de la P. `open-questions.md` solo conserva el impacto en el esquema y cita la P.

| DB-n | Pregunta de esta sección | Cómo quedó incorporada |
|---|---|---|
| DB-1 | P35 | Baja definitiva de la unidad (ya estaba). **Respondida** por DU-23: baja lógica con motivo y fecha. DU-37 añade las fechas admitidas y el rechazo con asignación activa o enganche abierto (RN-51) |
| DB-2 | P35 | Unidad de la capacidad de carga y del peso (ya estaba). **Respondida** por DU-23: kg |
| DB-3 | P12 | IVA desglosado (ya estaba) |
| DB-4 | P13 | Subpregunta nueva: esquema por modelo o por unidad |
| DB-5 | P15 y P16 | Subpregunta nueva en P15: varias inspecciones en la misma semana |
| DB-6 | P55 | Número de remolcados por cabezal. **Respondida** por DU-24: uno |
| DB-7 | P53 | Si se asigna el remolcado |
| DB-8 parte 1 | P53 (y P7) | Qué unidades se comprueban para la categoría |
| DB-8 parte 2 | P7 | Subpregunta nueva: unidad sin fila en la correspondencia. **Respondida** por DU-29: se rechaza la asignación |
| DB-9 | P51 | Puntos bajos y asignación (pendiente; ninguna opción aprobada) |
| DB-10 | P52 | Fuente y límites del saldo; la forma de guardarlo es de diseño |
| DB-11 | P56 | Inspección semanal de las remolcadas |
| DB-12 | P5 (motorizadas, fuera de una asignación), P45 (durante una asignación) y P57 (hubodómetro) | Subpreguntas nuevas en P5 y P57. La parte de hubodómetros queda **sin objeto** por DU-25 |
| DB-13 parte 1 | P63 | Pregunta nueva: estado y retención al enganchar. **Respondida** por DU-26: el enganche se permite siempre |
| DB-13 parte 2 | P54 | Condición del remolcado y salida del cabezal |
| DB-14 | P35 | Subpregunta nueva: código MTOP propio o del conjunto. Sigue abierta; recomendación cambiada a (b) con el dato de TASK-007 |
| DB-15 | P55 | Qué tipos de unidad remolcan a cuáles. **Respondida** por DU-24: tractocamión → semirremolque, camión rígido → remolque |

### 8. Supuestos adoptados (pendientes de confirmar)

Ninguno de estos supuestos afecta a la seguridad operativa. Las reglas [SO] abiertas siguen como preguntas, no como supuestos.

Revisión del 2026-11-25 (DU-11 a DU-19): ningún supuesto queda superado del todo. SUP-03 queda superado en parte (DU-16). SUP-01, SUP-06 y SUP-09 siguen vigentes, porque P35, P2 y P28 siguen abiertas en lo que les toca. No se añade ningún supuesto nuevo. Lo que DU-12 deja sin definir (datos por tipo, plantillas, posiciones de llanta, descripciones de A y B) queda como subpreguntas de P35, P18, P13 y P7.

Revisión del 2026-11-25, segunda tanda (DU-20 a DU-33): SUP-01 queda **superado** por DU-23 (RF-VEH-12 ya no es supuesto). SUP-03 sigue vigente en lo que no decide DU-28 (un rol por usuario no reparte las funciones sin dueño). SUP-06 sigue vigente (P2 sin volumen). No se añade ningún supuesto: lo nuevo que abren las respuestas queda como subpreguntas de P6, P7, P24, P30, P33, P35, P48, P52 y P55.

Revisión del 2026-11-25, lote 6 (DU-36 a DU-39): ningún supuesto queda superado ni se añade ninguno. Lo que siguen sin decidir las respuestas queda como subpreguntas abiertas de P6, P33, P35 y P46, sin supuesto: las de P6, P35 y P46 son [SO], y la de P33 se deja a la respuesta del usuario, como N hasta ahora.

| ID | Supuesto | Pregunta | Dónde se usa |
|---|---|---|---|
| SUP-01 | **SUPERADO el 2026-11-25** (DU-23): código interno, placa y chasis únicos y obligatorios; motor único y editable, sin aplicar a remolcadas; placa no reutilizable tras la baja. El ámbito de la unicidad del código y del motor sigue en P35. Texto original: "Código interno, placa, chasis y motor son únicos entre vehículos no anulados" | P35 (respondida en parte) | RF-VEH-12, UC-ADF-01 |
| SUP-02 | El costo total del mantenimiento lo calcula el backend como mano de obra + repuestos; no se introduce a mano | P12, C19 | RF-MNT-05 |
| SUP-03 | Reparto provisional de las funciones sin dueño:<br>- ADS edita la plantilla de inspección.<br>- ADF gestiona llantas y documentación legal de la empresa y de las unidades.<br>- ADF registra lecturas de kilometraje (también el conductor en entrega, devolución e inspección, según P5).<br>- SUP y ADF consultan llantas.<br>Corregido el 2026-11-24: se retiró "SUP o ADS autorizan la corrección de kilometraje", porque es el autorizador de una regla [SO] (RN-02); queda solo como recomendación en P5. Tampoco incluye quién registra los enganches (P57), que afecta al kilometraje.<br>**Superado en parte el 2026-11-25**: la autorización de la corrección (SUP o ADS) la decidió DU-16, y que el conductor capture kilometraje en entrega, devolución e inspección ya no es supuesto (DU-16). DU-13 deja abiertas las demás funciones (P24), así que el resto del supuesto sigue vigente. | P24 | UC-ADS-04, UC-ADF-06, UC-ADF-09, RF-VEH-06 |
| SUP-04 | Las plantillas de inspección se versionan: un cambio no altera las inspecciones ya finalizadas | P18 | RF-INS-10, UC-ADS-04 |
| SUP-05 | Los documentos legales conservan un historial de renovaciones, como las licencias, y admiten adjunto | P30 | RF-DOC-04 |
| SUP-06 | Las cifras de rendimiento de RNF-09 (2 s en listados y 3 s en el dashboard) son metas provisionales. Confirmar antes de la Fase 8 (P43 dejó de ser BLOQUEA-INICIO el 2026-11-24). Sigue vigente tras DU-12: el volumen de P2 sigue sin respuesta y puede crecer con motos y camionetas | P2, P43 | RNF-09 |
| SUP-07 | Disponibilidad durante el horario operativo con reinicio automático de servicios. Confirmar antes de la Fase 8 | P43 | RNF-10 |
| SUP-08 | WCAG 2.1 AA como referencia de accesibilidad. Confirmar antes de la Fase 8 (P42 dejó de ser BLOQUEA-INICIO el 2026-11-24) | P42 | RNF-13 |
| SUP-09 | Navegadores soportados: últimas dos versiones de Chrome, Edge y Firefox de escritorio y, si P58 incluye tableta, el navegador que fije P58. Corregido el 2026-11-24: se retiraron Chrome Android y Safari iOS por DU-9 | P28, P58 | RNF-18 |
| SUP-10 | **RETIRADO el 2026-11-24** (DU-7): el término genérico "seguro obligatorio" ya no hace falta; el seguro es el SPPAT y va incluido en la matrícula | P29 (respondida) | — |
| SUP-11 | La identificación del conductor es única entre conductores no desactivados | P19 | UC-ADF-07, AC-DRV-01 |
| SUP-12 | Validaciones de la configuración de alertas: porcentajes de llanta entre 1 y 100, umbrales crecientes y sin repetir, intervalos de licencia distintos entre sí, umbral de puntos entre 0 y el saldo inicial, antelaciones en días enteros positivos. Son validaciones de rango, no reglas [SO]: no permiten ni bloquean ninguna operación de flota | P39 | UC-ADS-03, RF-ALR-08, AC-ALR-12 |

## Criterios de aceptación

### Convenciones
- Cada criterio enlaza con los RF y RN de la sección Requisitos.
- "Condicionado a PN" significa que el criterio se completa con la respuesta del usuario. Hasta entonces, describe el comportamiento con el parámetro abierto y no se puede dar por VERIFIED la funcionalidad que depende de él.
- Los valores numéricos que aparecen (por ejemplo 75 % o 10.000 km) son datos de ejemplo de la prueba, no valores del producto (RN-05). Excepción: los valores que la sección 0 declara precargados o decididos por el usuario (12 caracteres de DU-14; 3.500 kg de capacidad de carga entre C y E de DU-29; 3.500 kg de peso bruto vehicular desde el que aplica el COR, de DU-31; máximo de 30 puntos y 5 años de DU-32; diario, 30 días y 24 h de DU-15, provisionales) se prueban como valores del producto. Precisiones de la cuarta revisión:
  - el máximo de 30 puntos es **rígido**: no es un parámetro configurable ni aparece en los catálogos (DU-32, §0). Si sigue al saldo inicial cuando el ADS cambia este último no está definido (subpregunta de P52);
  - el COR **aplica** desde 3.500 kg y su falta o vencimiento **solo genera alerta, sin bloquear** (DU-35, que precisa el "obligatorio" de DU-31). Ningún criterio lo trata como requisito de una asignación;
  - los 2 años de vigencia del COR están decididos (DU-31), pero no lo está qué hace el sistema con ellos (subpregunta de P30: nada, proponer o avisar). Ningún criterio los prueba como comportamiento hasta la respuesta.
- **Valores que el usuario no ha dado** (N del dashboard, intentos fallidos y duración del bloqueo, tiempos de sesión, antelaciones de documentos, umbral de puntos, RTO): el criterio se expresa con "el valor que fije el usuario" y no se prueba con un número inventado. Ninguna prueba ni configuración usa un valor por defecto para ellos, y el criterio no se da por VERIFIED hasta que el valor exista.
- Estos criterios son de nivel de módulo. Los escenarios detallados y los casos límite los completa test-analyst en las tareas de cada fase.
- Revisión del 2026-11-24: incorpora los criterios reescritos y nuevos del informe de test-analyst (M1 a M11, m1 a m10), adaptados a DU-7 a DU-10. Ningún criterio existente cambia de número.
- Segunda revisión del 2026-11-24: incorpora E1 a E5, D1, C1 y m-a a m-h de test-analyst (AC-ENG-02 ampliado, AC-ENG-09 a AC-ENG-12, AC-DRV-09 reescrito y AC-DOC-09 nuevos) y los hallazgos de software-architect sobre AC-UI-04 y AC-INS-09. Donde la propuesta daba por aprobada una regla [SO] abierta (por ejemplo, "denegar por defecto" para un tipo sin fila), el criterio queda condicionado a la pregunta.
- **Tercera revisión, 2026-11-25** (TASK-006, test-analyst): adapta los criterios a DU-11 a DU-33.
  - Reescritos: AC-GEN-03; AC-VEH-01, 02, 03, 05, 07, 09, 13, 15, 16 y 17; AC-ENG-02, 03, 04, 06, 08 y 12; AC-DOC-01, 04 y 09; AC-INS-03, 04 y 07; AC-DRV-01, 05, 06, 07, 09 y 10; AC-ASG-05, 08, 13 y 17; AC-DSH-01; AC-USR-01, 05, 07, 09, 10 y 11; AC-AUD-01 y 02; AC-INF-04.
  - Nuevos: AC-VEH-18 (cambio de estado, UC-ADF-12), AC-VEH-19 (horómetro, RF-VEH-17), AC-ENG-13 (enganche sin validar la condición, RN-50), AC-USR-12 (excepción del ADS, RF-USR-09) y AC-USR-13 (acceso de red, RF-USR-10).
  - Ningún criterio cambia de número. Donde una DU decide lo que antes remitía a una pregunta, el criterio prueba la decisión; donde sigue abierta una subpregunta, el criterio la nombra y no da por aprobada ninguna opción.
- **Cuarta revisión, 2026-11-25** (TASK-006, test-analyst): adapta los criterios a DU-34 y DU-35 y a las subpreguntas abiertas de la tercera entrega de requirements-analyst.
  - Ajustados: AC-GEN-03; AC-VEH-05, 09, 16 y 19; AC-DOC-01, 04 y 09; AC-INS-07; AC-DRV-01 y 10; AC-DSH-01; AC-USR-07 y 12.
  - **"No definido (Pn)"** significa que el requisito remite a una subpregunta abierta de Pn. Ninguna prueba da por aprobada ninguna de sus opciones, ni como permiso ni como rechazo, y la funcionalidad afectada no se da por VERIFIED hasta la respuesta.
- **Reloj y zona horaria**: toda prueba con fechas usa reloj congelado, `America/Guayaquil` (UTC−5, sin horario de verano) y el servidor en UTC.
- **Marcas**: [SO] seguridad operativa · [R3] seguridad · [DP] datos personales. Todos los AC-USR tratan datos de usuarios y llevan [DP] implícito; todos los AC-ASG son [SO].
- **Tipo de prueba** (lo ejecuta qa-automation según `testing-policy.md`):
  - Unitarias: cálculos de VEH, ENG, MNT, TIR, DRV y DOC; intervalos de ASG; clave de deduplicación de alertas.
  - Integración (API y PostgreSQL efímero, con reloj congelado): todos los criterios [SO], AC-USR, AC-AUD, los de concurrencia y AC-INF-06. Cada criterio [SO] incluye su propia prueba por la API directa, sin pasar por la interfaz. Incluye AC-VEH-18, AC-VEH-19, AC-ENG-13 y AC-USR-12.
  - Extremo a extremo: AC-VEH-10, AC-INS-01, AC-INS-09, AC-USR-06, AC-DSH, AC-TIR-08, AC-INF-08, AC-ALR-05 y AC-UI.
  - Operativas, con evidencia: AC-INF-01, 02, 04, 05, 07 y 10, y la parte de red de AC-USR-13.
- **Datos de prueba**: placas TST-0001 y siguientes; nombres y cédulas ficticios generados, nunca reales; un usuario por rol; archivos de prueba (PDF, JPG, HTML disfrazado de imagen, archivo mayor que el límite); ninguna foto de personas reales. Además (tercera revisión):
  - unidades por tipo: TST-0001 a TST-0009 camiones rígidos; TST-0010 y TST-0011 tractocamiones; TST-0012 camión rígido que remolca; TST-0020 y TST-0021 semirremolques; TST-0022 y TST-0023 remolques; TST-0030 moto; TST-0031 camioneta; TST-0040 volqueta; pesos y capacidades de carga en kg, como datos de prueba;
  - para la separación de funciones, dos usuarios de cada rol que autoriza o solicita (ADF-1, ADF-2, SUP-1, SUP-2, ADS-1, ADS-2), más CON-1 y GER-1;
  - conductores ficticios con licencias de prueba: solo A, solo C, solo E, C y E.
- **Criterio transversal AC-GEN-01** (RN-31, RN-36): toda regla de negocio de este documento se cumple también cuando la operación se invoca directamente contra la API, sin pasar por la interfaz. Se verifica en cada criterio [SO] con su propia prueba de integración, no con una prueba global.
- **Criterio transversal AC-GEN-02** (RNF-07): ningún error devuelto al usuario contiene trazas, SQL ni rutas internas.
- **AC-GEN-03** (RN-05, RNF-15): cambiar cada parámetro de negocio configurable (intervalos, umbrales, antelaciones, vida útil, puntos iniciales, umbral de puntos, vigencia de licencia, límite de capacidad de carga de la correspondencia, peso desde el que aplica el COR) a un valor distinto del de ejemplo o del precargado cambia el comportamiento observable, sin desplegar código. Ajustado el 2026-11-25 (cuarta revisión):
  - el máximo de 30 puntos es rígido (DU-32, §0): no figura entre los parámetros configurables ni en los catálogos, y ninguna operación de la interfaz ni de la API lo cambia por separado. Un intento de fijarlo por la API se rechaza, o el parámetro no existe, y después un saldo de 31 se sigue rechazando (AC-DRV-10);
  - si el máximo sigue al saldo inicial cuando el ADS cambia este último no está definido (P52). Ninguna prueba da por aprobado que siga ni que se quede en 30;
  - la vigencia de 2 años del COR sale de esta lista: su efecto observable no está definido (P30), así que no se puede probar que cambiarla cambie algo.
- **AC-GEN-04** (RN-35, RF-AUD-03, RF-MNT-14, RF-ASG-07, RF-TIR-07, RF-VEH-09, RF-ENG-02; condicionado a P47 y, para los enganches, a P57): para mantenimientos, inspecciones, asignaciones, movimientos de llanta, enganches y lecturas de kilometraje (estas solo si P47 lo admite):
  - (a) sin motivo, o con un motivo vacío o de solo espacios, la anulación se rechaza;
  - (b) un rol no autorizado por P47 (por P57 en los enganches), incluidos GER y CON, se rechaza sin cambios;
  - (c) volver a anular algo ya anulado se rechaza y la primera anulación queda intacta;
  - (d) un registro anulado no se edita;
  - (e) un DELETE por la API se rechaza y el registro sigue en la base de datos;
  - (f) lo anulado no cuenta en cálculos, indicadores, inspecciones pendientes, kilometraje derivado ni reglas de asignación, y sigue visible y marcado en los historiales.
- **AC-GEN-05** (RNF-03) [R3]: un texto `<script>` en observaciones, comentarios o descripciones se muestra como texto literal y no se ejecuta. Si se usan cookies de sesión, una escritura sin token CSRF se rechaza.
- **AC-GEN-06** (RNF-05, RNF-07): con la base de datos caída, el disco lleno al subir un archivo o el almacenamiento de archivos no disponible, el error se devuelve sin detalles internos (AC-GEN-02) y no quedan registros a medias.

### AC-VEH — Vehículos y kilometraje
- **AC-VEH-01 (reescrito el 2026-11-25)** (RF-VEH-01, RF-VEH-13, RF-VEH-14, RF-VEH-16, RF-VEH-17, RN-37, DU-12, DU-22, DU-23, DU-25; estado inicial condicionado a P4 [SO]; resto de datos obligatorios y tipos que usan datos de carga y configuración MTOP, a P35; kilometraje inicial de la remolcada, a P57 [SO]): Dado un ADF autenticado:
  - cuando registra el camión rígido TST-0001 con código interno, placa, chasis, motor, tipo de unidad, peso bruto vehicular y capacidad de carga en kg, y el resto de datos que P35 declare obligatorios, entonces la unidad aparece en el listado con el estado inicial que fije P4 y con un primer registro de kilometraje;
  - en cualquier tipo de unidad, un alta sin código interno, sin placa o sin chasis se rechaza indicando el dato que falta, y no se crea nada (DU-23);
  - el semirremolque TST-0020 se registra sin número de motor (DU-23: no aplica a las remolcadas); si la petición trae uno, el contrato fija si se rechaza o se ignora, y en ningún caso queda guardado;
  - TST-0020 no tiene lecturas propias: su kilometraje se deriva de los enganches (RF-VEH-16) y parte del valor inicial que fije P57; un campo de hubodómetro o de lectura propia en el alta no crea ninguna lectura (DU-25, AC-ENG-12);
  - la moto TST-0030 y la camioneta TST-0031 se registran con o sin configuración MTOP y datos de carga según P35; hasta la respuesta, ninguna prueba da por aprobada ni la obligatoriedad ni la exención de esos datos en motos y camionetas;
  - si el alta indica que la unidad tiene horómetro, la ficha lo muestra y admite lecturas de horas (AC-VEH-19); si no lo indica, no las admite.

  Tipo: integración.
- **AC-VEH-02 (reescrito el 2026-11-25)** (RF-VEH-12, DU-23; ámbito de la unicidad del código interno y del motor frente a las unidades dadas de baja condicionado a P35): Dada la unidad activa TST-0001:
  - otra alta con la placa TST-0001, con su código interno o con su chasis se rechaza, indicando el dato repetido;
  - "tst 0001", "TST 0001" y "TST0001" se comparan normalizados (mayúsculas, sin guiones ni espacios), equivalen a TST-0001 y se rechazan;
  - otra alta con su número de motor se rechaza;
  - cambiar el motor de TST-0001 por uno que no tiene ninguna otra unidad se acepta y queda auditado con el valor anterior y el nuevo (DU-19); cambiarlo por el de otra unidad activa se rechaza;
  - dada TST-0002 dada de baja, un alta nueva con la placa TST-0002, escrita de cualquier forma equivalente, se rechaza: la placa no se reutiliza (DU-23);
  - reutilizar el código interno de una unidad dada de baja, o montar su motor en otra unidad, sigue P35; hasta la respuesta, ninguna prueba da por aprobada ninguna opción;
  - con dos altas simultáneas, una con "TST-0003" y otra con "tst 0003", solo una tiene éxito.

  Tipo: integración.
- **AC-VEH-03 (reescrito el 2026-11-25)** (RF-VEH-06, RF-VEH-07, RN-01, RN-49, DU-16; lectura igual condicionada a P5 [SO]; rol que registra condicionado a P24) [SO]: Dado TST-0001 con K = 85.000, cuando un usuario del rol autorizado registra 85.420, entonces la lectura queda confirmada sin otro paso (DU-16): el historial guarda anterior 85.000, nuevo 85.420, el usuario autenticado y la fecha y hora del servidor (si la petición envía otro usuario u otra fecha, se ignoran) y el kilometraje actual pasa a 85.420. Cuando registra exactamente 85.000, el resultado sigue la subpregunta "lectura igual" de P5; hasta la respuesta, ninguna prueba da por aprobada ni la aceptación ni el rechazo. Una lectura sobre una unidad remolcada se rechaza (AC-ENG-12). Tipo: integración.
- **AC-VEH-04 (reescrito)** (RF-VEH-07, RN-01) [SO]: Dado K = 85.000, cuando se registra 84.999, 0, un negativo, un no entero o un valor no numérico, por la interfaz o directamente por la API, entonces se rechaza, el mensaje muestra 85.000, el actual sigue en 85.000 y no se crea ningún registro. Un salto por encima del máximo configurable sigue P5. Tipo: unitaria e integración.
- **AC-VEH-05 (reescrito el 2026-11-25; ajustado por DU-34 en la cuarta revisión)** (RF-VEH-08, RF-USR-09, RN-02, RN-48, DU-16, DU-18, DU-19, DU-34; límite de la corrección y corrección pendiente condicionados a P5 [SO]; ADS tras un cambio de rol, a P46 [SO][R3]) [SO][R3]: Dado TST-0001 con K = 85.000, que es una lectura errónea, y una lectura válida anterior de 84.000:
  - **solicitud del ADF, autorización ordinaria**:
    - cuando ADF-1 solicita corregir a 84.200 con motivo y SUP-1 la aprueba, entonces el actual pasa a 84.200 y el registro erróneo sigue visible y marcado como corregido. La auditoría guarda solicitante, autorizador, valores anterior y nuevo, motivo, fecha y hora del servidor e IP, y no marca la operación como excepción;
    - con ADS-1 como autorizador de la solicitud de ADF-1, el resultado es el mismo, también sin marca de excepción;
    - si SUP-1 la rechaza, no cambia nada y la decisión queda registrada y auditada;
    - mientras la solicitud no se aprueba, el actual sigue en 85.000: solo la corrección aprobada cambia el vigente;
  - **excepción del ADS (DU-34)**:
    - cuando ADS-1 solicita corregir a 84.200 con motivo y ADS-1 la autoriza indicando el motivo de la excepción, entonces se acepta: el actual pasa a 84.200 y la auditoría guarda ADS-1 como solicitante y como autorizador, la marca de excepción, el motivo de la corrección y el de la excepción, además de los datos del primer caso (AC-USR-12). Si la solicitud y la autorización van en una sola llamada o en dos lo fija el contrato; en los dos casos se audita igual;
    - cuando ADS-1 autoriza su propia solicitud sin motivo de excepción, o con uno vacío o de solo espacios, entonces se rechaza, la solicitud sigue pendiente y el actual sigue en 85.000. El motivo de la corrección que trae la solicitud no sustituye al de la excepción: RF-VEH-08 pide los dos;
    - cuando SUP-1 autoriza la solicitud de ADS-1, entonces se acepta como autorización ordinaria (rol distinto), sin marca de excepción;
    - ADS-2 autorizando la solicitud de ADS-1 no está definido. Es del mismo rol que el solicitante, y RF-VEH-08 y RN-02 admiten dos lecturas: que "salvo el ADS" cubra a cualquier ADS con motivo, o solo al propio solicitante ("la suya"). Ninguna prueba da por aprobada la aceptación ni el rechazo (hallazgo de la cuarta revisión);
  - **rechazos que se mantienen**:
    - ADF-1 aprobando su propia solicitud, con o sin motivo, se rechaza: la excepción es solo del ADS (AC-USR-07);
    - ADF-2 aprobando la solicitud de ADF-1 se rechaza: fuera de la excepción del ADS, el autorizador debe tener un rol distinto del solicitante (DU-16, DU-34). Además, el ADF no está entre los roles que autorizan;
    - una solicitud de CON-1, de GER-1 o de SUP-1, también directamente por la API, se rechaza: solicitan el ADF o el ADS (RF-VEH-08);
    - una solicitud sin motivo, o con un motivo vacío o de solo espacios, se rechaza, venga del ADF o del ADS;
  - **no definido**:
    - un usuario que solicitó como ADF y después pasó a ADS, o que solicitó como ADS y después dejó de serlo, y quiere autorizar esa misma solicitud (P46; ver AC-USR-12). Ninguna prueba da por aprobada ninguna de las opciones (a), (b) o (c);
    - una corrección que dejaría el kilometraje por debajo de una lectura válida anterior a la errónea, y una segunda solicitud o una lectura nueva mientras hay una pendiente (P5). También vale para las correcciones del ADS por la excepción.

  Tipo: integración por la API.
- **AC-VEH-06** (RF-VEH-10): Dado cualquier cambio confirmado del kilometraje, entonces la ficha, el listado y los cálculos de mantenimiento y llantas muestran el mismo valor.
- **AC-VEH-07 (reescrito el 2026-11-25)** (RF-VEH-05, RN-03, RN-47, DU-17, DU-33; transiciones que siguen abiertas condicionadas a P4 [SO]) [SO]: Dado un conjunto de prueba con unidades en cada uno de los 5 estados, entonces cada unidad tiene en todo momento exactamente uno, y cada cambio deja en el historial el estado anterior y el nuevo, quién lo hizo, la fecha y hora del servidor y el motivo; para "Asignado", el registro remite a la asignación que lo provoca (Fase 6). Quién cambia cada estado se prueba en AC-VEH-18. El estado inicial, quién pone y quita "En mantenimiento", el estado al que vuelve la unidad y las transiciones directas entre estados manuales siguen P4; hasta la respuesta, ninguna prueba da por aprobada ni la aceptación ni el rechazo de esas transiciones.
- **AC-VEH-08** (RF-VEH-04, RF-VEH-09): Dado un vehículo con historial, cuando se abre su ficha, entonces muestra sus datos y el historial de kilometraje en orden cronológico, con los registros corregidos o anulados visibles y marcados.
- **AC-VEH-09 (reescrito el 2026-11-25)** (RF-VEH-11, DU-19, DU-23): Dado un vehículo con historial, cuando se intenta eliminarlo, también con un DELETE por la API, entonces no se borra. La baja lógica exige motivo y fecha: una baja sin motivo, con un motivo de solo espacios o sin fecha se rechaza. Tras la baja, la unidad figura como dada de baja, su historial sigue consultable y la baja queda auditada (DU-19). Dar de baja otra vez una unidad ya dada de baja se rechaza y la primera baja queda intacta. No definido (P35, subpreguntas "Fechas de la baja" y "Baja de una unidad en uso", [SO]): una fecha de baja futura, una anterior a la adquisición o al último hecho registrado de la unidad, y la baja de una unidad con una asignación activa o un enganche abierto. Ninguna prueba da por aprobado su rechazo ni su aceptación (ajustado en la cuarta revisión). (Antes citaba RN-35, que no incluye vehículos.)
- **AC-VEH-10** (RF-VEH-03; GER condicionado a P24): Dado un listado con más registros que el tamaño de página, cuando se busca por código, placa, marca o modelo, o se filtra por estado o por tipo de unidad, entonces solo aparecen los coincidentes, paginados. La GER obtiene el listado o un rechazo según P24.
- **AC-VEH-11** (RF-VEH-07, RN-01, RN-37) [SO]: Dado K = 85.000, cuando llegan a la vez una lectura de 85.500 y otra de 85.200, entonces nunca queda el actual en 85.200 con 85.500 en el historial: o se aceptan las dos en orden ascendente, o se rechaza la que sea inferior a la ya confirmada. Tipo: integración con dos transacciones reales.
- **AC-VEH-12** (RF-VEH-07, RNF-05; condicionado a TASK-004) [SO]: Si TASK-004 fija una restricción de base de datos para RN-01, dado K, cuando en el entorno de prueba se inserta una lectura inferior escribiendo directamente en PostgreSQL, sin pasar por la aplicación, entonces la base de datos la rechaza. Si TASK-004 documenta que no es posible por la vía de excepción de RF-VEH-08, este criterio se sustituye por la prueba de que ninguna operación de la aplicación ni de la API escribe una lectura inferior fuera de esa vía. Tipo: integración con base de datos efímera.
- **AC-VEH-13 (reescrito el 2026-11-25)** (RF-VEH-06, RF-VEH-07, RF-ASG-11, RF-INS-03, RF-MNT-01, RN-01, RN-49, DU-16; mantenimiento registrado tarde condicionado a P5 [SO]) [SO]: Dado K = 85.000:
  - cuando se registra 84.000 como kilometraje de entrega, de devolución o de inspección, entonces se rechaza informando 85.000, el actual no cambia y no se crea ninguna lectura;
  - cuando se registra 85.300 en una entrega, una devolución, una inspección o un mantenimiento, entonces queda en el historial como lectura confirmada y el actual pasa a 85.300, sin otro paso (DU-16);
  - cuando se registra hoy un mantenimiento realizado hace un mes a 80.000 km, el resultado sigue la subpregunta "mantenimiento registrado tarde" de P5; hasta la respuesta, ninguna prueba da por aprobada ni la aceptación como dato histórico ni el rechazo, y en ningún caso baja el actual. (La versión anterior daba por aprobada la aceptación.)

  La captura de mantenimiento se verifica en la Fase 4, la de inspección en la Fase 5 y las de entrega y devolución en la Fase 6. Tipo: integración.
- **AC-VEH-14** (RF-VEH-08, RF-VEH-10, RF-MNT-13; condicionado a P23 y P40) [SO]: Dada una lectura errónea de 185.000 sobre 85.000 que puso un mantenimiento en "vencido" y una llanta al 100 %, cuando se aprueba la corrección a 85.300, entonces el restante y el desgaste se recalculan con 85.300 y las alertas que solo provocó la lectura errónea dejan de figurar como abiertas, según P23.
- **AC-VEH-15 (reescrito el 2026-11-25)** (RF-VEH-02, RN-01, RN-32, RN-34, DU-19) [SO]: Dado un vehículo con K = 85.000, cuando el ADF modifica la marca y en la misma petición envía kilometraje 70.000 o 90.000, entonces el kilometraje no cambia y no se crea ninguna lectura. El contrato fija si se ignora el campo o se rechaza la petición entera, y la prueba lo documenta. Si se acepta, la marca cambia y queda auditada con su valor anterior y el nuevo (DU-19: toda modificación de vehículos se audita); si se rechaza, la marca no cambia. Una modificación de GER-1 o de CON-1, también por la API, se rechaza sin cambios.
- **AC-VEH-16 (reescrito el 2026-11-25)** (RF-VEH-13, RN-45, DU-12; qué tipos usan datos de carga y configuración MTOP condicionado a P35): Dada una instalación nueva, entonces el catálogo de tipos de unidad contiene exactamente moto, camioneta, camión rígido, tractocamión y volqueta, marcados como motorizados, y semirremolque y remolque, marcados como remolcados; ningún tipo de maquinaria, salvo que P2 lo añada. Cada tipo indica si usa datos de carga y configuración MTOP; los valores precargados de esa marca siguen P35 y ninguna prueba los da por aprobados hasta la respuesta. Cuando el ADS añade un tipo de prueba ("TST tipo"), entonces se puede elegir al registrar una unidad sin desplegar código; cuando lo desactiva, ya no se elige y las unidades existentes lo conservan. Un tipo en uso no se puede borrar. No definido (P35, subpregunta "Cambio de motorizado a remolcado de un tipo en uso", [SO]): cambiar de motorizado a remolcado, o al revés, un tipo que ya tiene unidades, lo que cambiaría cómo obtienen su kilometraje y si aplica el motor. Ninguna prueba da por aprobado su rechazo ni su aceptación. Cambiar esa marca en un tipo sin unidades no está en duda y se acepta (ajustado en la cuarta revisión).
- **AC-VEH-17 (reescrito el 2026-11-25)** (RF-VEH-14, DU-23, DU-30; tipos que usan configuración MTOP y peso bruto vehicular en motos y camionetas condicionados a P35; código de las articuladas a P35 (DB-14); versión de la Tabla a P62):
  - se rechazan un peso bruto vehicular o una capacidad de carga cero, negativos o no numéricos, donde se piden; los dos se guardan y se muestran en kg;
  - en un tipo que usa configuración MTOP, una configuración que no está en el catálogo se rechaza; en un tipo que no la usa, el contrato fija si se rechaza o se ignora, y en ningún caso queda guardada;
  - el código que guarda cada unidad articulada sigue DB-14 (P35; la recomendación cambió a la opción (b): código de unidad sola en cada unidad y combinación en el enganche); hasta la respuesta, ninguna prueba da por aprobada ninguna opción;
  - el catálogo de configuraciones refleja la versión de la Tabla que el usuario valide (DU-30: sigue a verificar); hasta entonces, ninguna prueba trata su contenido como definitivo.
- **AC-VEH-18 (nuevo el 2026-11-25)** (UC-ADF-12, RF-VEH-05, RN-03, RN-34, RN-47, DU-17, DU-19, DU-33; "En mantenimiento", estado al quitar un estado manual y estado manual con asignación activa condicionados a P3 y P4 [SO]; liberación condicionada a P4 y P10) [SO]: Dado TST-0001 en un estado manual de partida que P4 permita:
  - cuando ADF-1, SUP-1 o ADS-1 ponen "Fuera de servicio" con motivo, entonces el cambio se acepta, el historial guarda estado anterior y nuevo, usuario, fecha y hora del servidor y motivo, y queda auditado (DU-19); lo mismo con "Suspendido por seguridad" (DU-33 incluye al ADS);
  - cuando cualquiera de los tres quita "Fuera de servicio" o "Suspendido por seguridad" con motivo, entonces se acepta; el estado al que pasa la unidad sigue P4 y la prueba no fija ninguno hasta la respuesta;
  - CON-1 y GER-1 que ponen o quitan "Fuera de servicio" o "Suspendido por seguridad", también directamente por la API, se rechazan y el estado no cambia;
  - un cambio sin motivo, o con un motivo vacío o de solo espacios, se rechaza, sea cual sea el rol, incluido el ADS;
  - poner o quitar "Asignado" a mano se rechaza para todos los roles, incluido el ADS (RN-47);
  - "En mantenimiento" exige motivo; GER-1 no lo pone ni lo quita (RN-32); qué otros roles lo hacen sigue P4 y ninguna prueba da por aprobado ningún reparto;
  - un cambio de estado de una unidad dada de baja se rechaza (precondición de UC-ADF-12);
  - poner el estado que la unidad ya tiene: el contrato fija si se rechaza o se ignora, y en ningún caso queda en el historial un registro sin cambio de estado;
  - con dos cambios simultáneos (ADF-1 pone "Fuera de servicio" y SUP-1 pone "Suspendido por seguridad"), la unidad termina con un solo estado y el historial es una cadena coherente: el estado anterior de cada registro es el nuevo del registro previo;
  - una unidad con una asignación activa (Fase 6) sigue P3 y P4 (UC-ADF-12 A4); quitar "Suspendido por seguridad" como liberación sigue P4 y P10 (C23).

  Tipo: integración por la API.
- **AC-VEH-19 (nuevo el 2026-11-25)** (RF-VEH-17, RF-VEH-01, DU-22; reglas de captura, rechazo de lecturas inferiores y sustitución del horómetro condicionadas a P6 [SO]): Dada TST-0001 con horómetro y TST-0002 sin horómetro:
  - cuando un usuario autorizado registra una lectura de horas en TST-0001, entonces su historial de horas guarda el valor anterior y el nuevo, el usuario autenticado y la fecha y hora del servidor (si la petición envía otro usuario u otra fecha, se ignoran);
  - la lectura de horas no cambia el kilometraje ni crea una lectura de kilometraje, y una lectura de kilometraje no cambia las horas;
  - una lectura de horas en TST-0002 se rechaza;
  - un valor negativo o no numérico se rechaza; si se admiten decimales lo fija el contrato;
  - una lectura de horas inferior a la última, la captura de horas en entrega, devolución, inspección y mantenimiento, y la sustitución o retirada del horómetro siguen P6; hasta la respuesta, ninguna prueba da por aprobada ni la aceptación ni el rechazo de una lectura inferior;
  - el indicador (c) del dashboard inicial cuenta lecturas de kilometraje, no de horas (AC-DSH-01).

  No definido (P6, subpreguntas (4) y (5); ajustado en la cuarta revisión):
  - (4) si una unidad remolcada, como TST-0020, puede tener horómetro: ninguna prueba da por aprobado que el alta lo admita ni que lo rechace;
  - (5) si el alta, la corrección y la anulación de lecturas de horas se auditan (DU-19 nombra el kilometraje, no las horas): el historial de horas del primer punto se prueba igual, pero ninguna prueba exige ni descarta un registro de auditoría de las horas.

  Tipo: integración.

### AC-ENG — Enganche y kilometraje derivado
- **AC-ENG-01** (RF-ENG-01, RF-ENG-02; rol que registra condicionado a P24 y P57): Dado el tractocamión TST-0010 con kilometraje 200.000 y el semirremolque TST-0020 libre, cuando se registra el enganche el 2027-03-01 a las 08:00, entonces el historial de ambos muestra un enganche abierto desde esa fecha con 200.000 km del cabezal. Cuando se registra el desenganche el 2027-03-05 a las 18:00 con 201.200 km, entonces el período queda cerrado con su fecha y kilometraje de fin.
- **AC-ENG-02 (ampliado; ajustado el 2026-11-25 por DU-24)** (RF-ENG-03, RF-ENG-06, RN-43, DU-24; límites condicionados a P20, duración cero a P57) [SO]: Dado TST-0020 enganchado a TST-0010, cuando se intenta engancharlo a TST-0011, entonces se rechaza indicando el cabezal actual. Con dos peticiones simultáneas que enganchan TST-0020 a dos cabezales, solo una tiene éxito. Dado TST-0020 con un enganche cerrado a TST-0010 del 2027-03-01 08:00 al 2027-03-05 18:00:
  - un enganche nuevo a TST-0011 desde el 2027-03-04 10:00 se rechaza;
  - uno desde las 18:00 exactas del 2027-03-05 sigue la convención de P20 (recomendación: se acepta) y la prueba la documenta;
  - uno desde el 2027-03-05 18:01 se acepta;
  - un enganche retroactivo abierto, sin fin, desde el 2027-02-28 se rechaza;
  - un desenganche con kilometraje o fecha anteriores a los del enganche se rechaza.

  Si el enganche cerrado está anulado, el enganche desde el 2027-03-04 10:00 se acepta (RF-ENG-06: "no anulado"). Se rechazan también:
  - enganchar una unidad motorizada como remolcada;
  - enganchar una unidad a sí misma;
  - enganchar una remolcada a otra remolcada (DU-24: solo remolcan el tractocamión y el camión rígido).

  Un desenganche con la misma fecha y hora de inicio y 0 km sigue P57. Tipo: integración.
- **AC-ENG-03 (reescrito el 2026-11-25)** (RF-ENG-01, RF-ENG-03, RN-43, DU-24; camioneta con remolque condicionada a P55): Dados el tractocamión TST-0010, el camión rígido TST-0012, la volqueta TST-0040, la camioneta TST-0031, el semirremolque TST-0020 y los remolques TST-0022 y TST-0023, todos libres:
  - TST-0010 con TST-0020 y TST-0012 con TST-0022: se aceptan;
  - TST-0010 con TST-0022 (tractocamión con remolque) y TST-0012 con TST-0020 (camión rígido con semirremolque): se rechazan, nombrando la pareja no admitida;
  - TST-0040 como cabezal de cualquier remolcada: se rechaza (sin reglas de enganche para las volquetas);
  - con TST-0012 enganchado a TST-0022, un segundo enganche de TST-0012 con TST-0023 se rechaza indicando el remolcado actual; lo mismo para TST-0010 con un segundo semirremolque;
  - dos peticiones simultáneas que enganchan TST-0022 y TST-0023 al mismo TST-0012: solo una tiene éxito y queda un único enganche abierto en el cabezal;
  - tras desenganchar TST-0022, el enganche de TST-0012 con TST-0023 se acepta;
  - TST-0031 con un remolque sigue P55 (camioneta con remolque): hasta la respuesta no se precarga la pareja, ninguna prueba la da por aprobada y la Fase 3 no se inicia sin ella (AC-ASG-13).

  Las parejas admitidas son datos del catálogo de reglas de enganche: una pareja de prueba añadida desde el catálogo se aplica sin desplegar código. Sin [SO], igual que P55 (la legalidad de cada combinación está en P62). Tipo: integración.
- **AC-ENG-04 (ajustado el 2026-11-25 por DU-25)** (RF-ENG-04, RN-44, DU-25; kilometraje inicial y autorización de la anulación condicionados a P57) [SO]: Dado TST-0020, cuyo kilometraje es siempre el derivado del cabezal, enganchado a TST-0010 del 2027-03-01 08:00 al 2027-03-05 18:00 (de 200.000 a 201.200), a TST-0011 del 2027-03-07 08:00 al 2027-03-09 18:00 (de 50.000 a 50.800), y otra vez a TST-0010, abierto desde el 2027-03-10 08:00 (desde 201.500, con un actual de 201.900), entonces su kilometraje recorrido desde el alta es 1.200 + 800 + 400 = 2.400, sumado al kilometraje inicial que fije P57. Cuando se anula el enganche a TST-0011 (con la autorización de P57), el recorrido pasa de 2.400 a 1.600. Tipo: unitaria.
- **AC-ENG-05** (RF-ENG-05, RF-VEH-10; condicionado a P57) [SO]: Dado TST-0020 enganchado a TST-0010, cuando se confirma una nueva lectura de TST-0010, entonces el kilometraje de TST-0020, el restante de su plan y el desgaste de sus llantas se recalculan sin intervención manual. Una lectura de TST-0010 en un momento en que TST-0020 no estaba enganchado no cambia TST-0020.
- **AC-ENG-06 (reescrito el 2026-11-25)** (RF-ENG-04, RF-ENG-05, RN-44, DU-25; correcciones del cabezal en un período cerrado condicionadas a P57) [SO]: Dado un remolcado, entonces su kilometraje es siempre el derivado de RF-ENG-04: no existe forma de registrarle un hubodómetro ni lecturas propias (AC-ENG-12) y nunca se genera una alerta de discrepancia (DU-25). Dada una corrección aprobada del kilometraje del cabezal dentro de un período de enganche cerrado, entonces el remolcado se recalcula o no según P57; hasta la respuesta, ninguna prueba da por aprobada ninguna de las dos opciones (AC-ASG-13). (La versión anterior probaba el hubodómetro, que DU-25 retiró.)
- **AC-ENG-07** (RF-ENG-07; límites condicionados a P20): Con los enganches de AC-ENG-04 (TST-0010 del 2027-03-01 08:00 al 2027-03-05 18:00; TST-0011 del 2027-03-07 08:00 al 2027-03-09 18:00; TST-0010 abierto desde el 2027-03-10 08:00), cuando se consulta TST-0020:
  - el 2027-03-03 a las 10:00: TST-0010;
  - el 2027-03-06 a las 10:00: ninguno;
  - el 2027-03-05 a las 18:00 exactas: se aplica la convención de límites de P20;
  - el 2027-03-12 a las 10:00: TST-0010.
- **AC-ENG-08** (RF-ENG-02, RN-02, AC-GEN-04; condicionado a P57, antes a P47) [SO]: Dado un enganche registrado por error, cuando se anula con motivo por el rol y con la autorización que fije P57, entonces sigue visible como anulado, deja de contar para el kilometraje derivado, el remolcado se recalcula y la anulación queda auditada (DU-19; antes remitía a P26). Si P57 hace pasar la anulación por RN-02, quien la solicita no la autoriza (AC-USR-07). Una anulación sin motivo o de un rol no autorizado se rechaza. La marca [SO] se añadió en la segunda revisión del 2026-11-24: la anulación baja el kilometraje derivado (RN-44).
- **AC-ENG-09** (RF-ENG-03, RF-ENG-06, RN-43, RN-37) [SO]: Dado TST-0020 enganchado a TST-0010:
  - con dos desenganches simultáneos, solo uno cierra el período y el otro se rechaza; queda un único fin;
  - con un desenganche de TST-0010 y un enganche a TST-0011 simultáneos, nunca quedan dos enganches abiertos: o se aplican en orden desenganche → enganche, o se rechaza el enganche;
  - con un desenganche simultáneo a una lectura confirmada de TST-0010, el kilometraje derivado final es el mismo que con cualquier orden secuencial coherente con las fechas.

  Tipo: integración con transacciones reales.
- **AC-ENG-10** (RF-ENG-04, RF-ENG-05, RF-VEH-08, RN-44; condicionado a P5, P23 y P57) [SO]: Dado TST-0020 enganchado (abierto) a TST-0010 desde 201.500, con el actual del cabezal en 201.900 y el derivado del remolcado en 2.400 (datos de AC-ENG-04):
  - cuando se aprueba la corrección del cabezal a 201.700, el derivado pasa a 2.200, y el restante del plan y el desgaste de las llantas del remolcado se recalculan;
  - las alertas del remolcado que solo provocó el valor anterior se tratan según P23, igual que en AC-VEH-14;
  - cuando la corrección pedida es 201.400, inferior al kilometraje de inicio del enganche abierto, el resultado sigue P57 o P5 (rechazar la corrección o exigir corregir el enganche) y nunca queda un segmento con kilometraje negativo;
  - la bajada del derivado no se rechaza por RN-01 del remolcado salvo que P57 lo decida.

  Hasta que P57 responda, ninguna prueba trata como aprobada la opción elegida para 201.400.
- **AC-ENG-11** (RF-ENG-01, RF-ENG-04, RN-37, RN-01; condicionado a P5 y P57) [SO]: Dadas lecturas confirmadas de TST-0010 de 201.000 el 2027-03-05 12:00 y de 201.500 el 2027-03-06 08:00, un desenganche el 2027-03-05 18:00:
  - con 200.900 km se rechaza (inferior a la última lectura confirmada anterior del cabezal: el mismo odómetro no retrocede);
  - con 201.600 km se rechaza o registra una lectura del cabezal, según P57 y P5;
  - con 201.200 km se acepta.

  En ningún caso el kilometraje del enganche baja el actual del cabezal.
- **AC-ENG-12 (reescrito el 2026-11-25)** (RF-VEH-06, RF-VEH-16, RN-44, DU-25) [SO]:
  - Dados TST-0020 (semirremolque), TST-0022 (remolque) y una unidad de un tipo remolcado de prueba añadido por el ADS, una lectura manual de kilometraje enviada directamente a la API se rechaza en los tres y no crea registro.
  - Ninguna operación de la aplicación ni de la API registra, instala o sustituye un hubodómetro; un campo de hubodómetro en el alta o en la modificación de una remolcada no se guarda y no cambia su kilometraje.
  - Ninguna otra captura (inspección, si P56 la exige a las remolcadas; entrega o devolución, si P53 incluye el remolcado en la asignación) crea una lectura propia del remolcado: su kilometraje sigue siendo el derivado.

  (La versión anterior probaba un hubodómetro en TST-0021 y su instalación o sustitución; DU-25 los dejó sin objeto.)
- **AC-ENG-13 (nuevo el 2026-11-25)** (RF-ENG-01, RN-44, RN-50, DU-26; efecto sobre la asignación condicionado a P54 [SO]) [SO] · **riesgo aceptado por el usuario** (DU-26): Dados el tractocamión TST-0010 y el semirremolque TST-0020, cuando se registra su enganche con:
  - TST-0020 dado de baja: se acepta;
  - TST-0010 o TST-0020 en "Fuera de servicio", "Suspendido por seguridad" o "En mantenimiento": se acepta;
  - desde la Fase 5, una retención abierta por condición crítica en cualquiera de los dos: se acepta;

  entonces, en todos los casos, el enganche no cambia el estado de ninguna de las dos unidades y el kilometraje derivado de TST-0020 suma el recorrido de TST-0010 mientras dura el enganche, también si está dada de baja (RN-44). DU-26 no relaja las demás reglas de enganche: las parejas de AC-ENG-03 y los solapes de AC-ENG-02 se siguen rechazando aunque una unidad esté dada de baja. Si la condición de TST-0020 impide asignar TST-0010 sigue P54 (Fase 6); hasta la respuesta, ninguna prueba da por aprobado ni el rechazo ni el permiso (AC-ASG-13). Sustituye a la parte de P63 que figuraba en AC-ASG-13. Tipo: integración.

### AC-DOC — Documentación legal de la empresa y de las unidades (MILESTONE-05, DU-8)
- **AC-DOC-01 (reescrito el 2026-11-25; ajustado por DU-35 en la cuarta revisión)** (RF-DOC-01, RF-DOC-05, RF-DOC-06, RN-38, RN-42, RN-45, DU-7, DU-10, DU-30, DU-31, DU-35; antelaciones y aplicabilidad por tipo de unidad condicionadas a P30; uso de la vigencia de 2 años del COR, a P30; emisor de la autorización y exigencia de la póliza a DU-30, sin validar): Dada una instalación nueva, entonces el catálogo de tipos de documento contiene:
  - a nivel de empresa, un solo tipo de autorización de operación para transporte por cuenta propia, sea cual sea su emisor (ANT o Municipio, pendiente del área legal);
  - a nivel de unidad, la habilitación, la póliza de responsabilidad civil, la matrícula (que incluye el SPPAT), la revisión técnica vehicular y el Certificado de Operación Regular (COR). El COR está marcado como que vence y como aplicable por peso bruto vehicular desde 3.500 kg, a unidades motorizadas y remolcadas (AC-DOC-09). "Aplicable" significa que su falta o vencimiento genera alerta y no bloquea nada (DU-35, AC-DOC-04);
  - la vigencia de 2 años del COR (DU-31): si el catálogo la guarda como atributo y qué hace el sistema con ella al registrar un COR no está definido (P30). Ninguna prueba exige ni descarta que figure en el catálogo;
  - ningún tipo "SOAT" ni "SPPAT" aparte (DU-7), ningún tipo de mercancías peligrosas ni título habilitante comercial (DU-10), y el certificado especial de un solo viaje no figura como tipo que vence (DU-31).

  Cuando el rol responsable registra la matrícula y la revisión técnica de una unidad con su vencimiento, entonces la ficha de la unidad muestra cada documento con su estado. Cuando registra la autorización de cuenta propia, entonces aparece en la vista de documentos de la empresa y no en la ficha de ninguna unidad. Ninguna prueba da por aprobada la antelación de un tipo precargado (P30 no la ha dado).
- **AC-DOC-02 (reescrito)** (RF-DOC-02, RN-39; condicionado a P30 y P60): Con el servidor en UTC, un documento que vence el 2027-03-15 y una antelación de 30 días:
  - el 2027-02-13 a las 23:59 de Guayaquil: vigente;
  - el 2027-02-14 a las 00:00: próximo a vencer (si el límite es inclusivo lo fija P30);
  - el 2027-03-15 a las 23:59:59 (2027-03-16 04:59:59Z): no vencido, si P60 confirma que el día de vencimiento es válido;
  - el 2027-03-16 a las 00:00:00 (05:00:00Z): vencido.
  El resultado no cambia con otra zona horaria del servidor o del navegador. (La versión anterior afirmaba el resultado y a la vez lo dejaba abierto.)
- **AC-DOC-03** (RF-DOC-03, RN-38, RN-30; condicionado a P30 y P40): Dado un documento que entra en el período de antelación de su tipo, cuando se ejecuta la evaluación de alertas, entonces existe una única alerta "Documentación pendiente" abierta para ese documento. Un documento de empresa genera la alerta relacionada con la empresa (C27).
- **AC-DOC-04 (reescrito; ajustado el 2026-11-25 por DU-31 y DU-35)** (RF-DOC-05, RN-42, DU-8, DU-35) [SO]: Dada una unidad con la matrícula, la revisión técnica y el COR vencidos, la autorización de cuenta propia de la empresa vencida, y un conductor y una unidad que cumplen todas las demás reglas de asignación, cuando se crea, se autoriza y se entrega una asignación, también directamente por la API, entonces:
  - ninguna de las tres operaciones se rechaza por los documentos;
  - existe una alerta "Documentación pendiente" abierta por cada documento vencido;
  - el estado de la unidad no cambia.

  Lo mismo con el COR **ausente** en lugar de vencido, en una unidad de 3.500 kg o más: el COR aplica, y su falta o vencimiento solo genera alerta (DU-35). Para los documentos de una unidad remolcada, la parte de alertas vale igual; la parte de asignación queda condicionada a P53 (si el remolcado forma parte de la asignación) y a P54 (si su condición afecta al cabezal), y solo se prueba con la opción que el usuario elija. La parte de alertas se verifica en MILESTONE-05; la parte de asignación, en MILESTONE-06. (La versión anterior describía un "permitir por defecto" mientras P31 estaba abierta; DU-8 lo decidió.)
- **AC-DOC-05** (RF-DOC-04, SUP-05; condicionado a P30): Dado un documento vigente, cuando se registra su renovación, entonces el documento anterior pasa al historial y el estado refleja el nuevo.
- **AC-DOC-06** (RF-DOC-03, RN-38, RN-30; condicionado a P23, P30 y P40): Dado un documento vencido, o ausente para un tipo que aplica a la unidad, cuando se ejecuta la evaluación, entonces existe una única alerta "Documentación pendiente" para él. Al renovarse, la alerta se resuelve según P23. Dada la empresa sin ninguna autorización de operación de la ANT registrada (documento de empresa ausente), la evaluación genera una única alerta "Documentación pendiente" relacionada con la empresa y con ninguna unidad (C27). Si "ausente" significa "aplica y no hay documento vigente" lo fija P30.
- **AC-DOC-07** (RF-DOC-06, RN-45): Cuando el ADS añade un tipo de documento de prueba ("TST documento") de nivel unidad, que aplica solo a volquetas, que vence y con una antelación de 45 días, entonces solo las volquetas lo muestran como aplicable y su alerta usa 45 días, sin desplegar código. Un tipo marcado como "no vence" nunca figura como próximo ni vencido. Además (m-f de la segunda revisión; condicionado a P30):
  - un tractocamión no muestra "TST documento" como aplicable ni como "ausente", y no genera alerta por él;
  - registrar "TST documento" en un tractocamión se rechaza, igual que registrar un tipo de nivel empresa en una unidad o un tipo de nivel unidad en la empresa;
  - un adjunto en un tipo que no admite adjuntos se rechaza;
  - cambiar la aplicabilidad del tipo (por ejemplo, quitar las volquetas) no borra los documentos ya registrados, que siguen en el historial;
  - un tipo sin antelación configurada se comporta según P30, que no tiene valor precargado; ninguna prueba supone una antelación por defecto.
- **AC-DOC-08** (RF-DOC-01): Un documento de un tipo que vence, registrado sin fecha de vencimiento, se rechaza. El sistema no rellena la fecha de vencimiento por sí mismo (por ejemplo, a partir de la placa): siempre es la que introduce el usuario.
- **AC-DOC-09 (reescrito el 2026-11-25; ajustado por DU-35 en la cuarta revisión)** (RF-DOC-01, RF-DOC-02, RF-DOC-03, RF-DOC-05, RF-DOC-06, RN-38, RN-42, DU-8, DU-31, DU-35; resolución de la alerta condicionada a P23; antelación a P30; uso de la vigencia de 2 años, a P30; aplicabilidad en unidades sin peso registrado a P35): Dados, con el COR precargado, TST-0020 con un peso bruto vehicular de 3.500 kg, TST-0021 con 3.499 kg y TST-0010 con 18.000 kg (datos de prueba):
  - TST-0020 y TST-0010 sin COR figuran como "ausente" y tienen cada uno una única alerta "Documentación pendiente": 3.500 kg o más, límite inclusivo. El COR les **aplica**; su falta solo genera esa alerta (DU-35);
  - TST-0021 no lo muestra como aplicable, no figura como ausente y no genera alerta; si el contrato admite decimales, 3.499,9 kg tampoco hace que le aplique;
  - si el peso de TST-0020 se modifica a 3.400 kg, deja de figurar como ausente, la alerta se resuelve según P23 y el COR ya registrado, si lo hay, sigue en su historial; si se modifica de 3.400 a 3.600 kg, pasa a figurar como ausente;
  - un COR se registra con el vencimiento que introduce el usuario (AC-DOC-08). No definido (subpregunta de P30): qué hace el sistema con la vigencia precargada de 2 años al registrarlo, sea (a) nada, (b) proponer emisión + 2 años o (c) avisar si el vencimiento no coincide. Un COR cuyo vencimiento no es emisión + 2 años no se prueba ni como aceptado sin aviso, ni con aviso, ni como rechazado;
  - ninguna asignación de TST-0010 se rechaza por un COR ausente o vencido, también directamente por la API, y el estado de la unidad no cambia (DU-8, DU-35, RN-42) [SO]. En TST-0020, que es remolcada, la parte de asignación sigue P53 y P54, como en AC-DOC-04;
  - el certificado especial de un solo viaje se registra como dato opcional sin vencimiento: nunca figura como próximo, vencido ni ausente y no genera alerta;
  - en una moto o una camioneta sin peso bruto vehicular registrado (si P35 no lo exige), la aplicabilidad del COR sigue P35 y ninguna prueba la da por aprobada.

  Cuando el ADS cambia el peso desde el que aplica el COR a otro valor de prueba, la siguiente evaluación lo usa sin desplegar código (AC-GEN-03). (La versión anterior probaba una marca manual del certificado de operación del MTOP; DU-31 lo sustituyó por el COR, que aplica por peso.) Tipo: integración.

### AC-MNT — Mantenimiento
- **AC-MNT-01** (RF-MNT-01, RF-MNT-04): Dado un ADF, cuando registra un mantenimiento con los datos de `§4`, entonces queda en el historial del vehículo. Si la fecha de vencimiento de la garantía es anterior a la de inicio, o si algún costo es negativo, se rechaza. Una fecha de realización futura sigue P11.
- **AC-MNT-02** (RF-MNT-05, SUP-02; condicionado a P12): Dado un mantenimiento con mano de obra A y repuestos B, entonces el costo total mostrado y guardado es A+B, sin posibilidad de introducir un total distinto.
- **AC-MNT-03** (RF-MNT-09, RF-MNT-11, RN-04, RN-06): Dada una regla de plan con intervalo I para el tipo T y un último mantenimiento de T a los K0 km, cuando el kilometraje actual es K, entonces el kilometraje restante mostrado es (K0 + I) − K. Ejemplo de prueba: I = 10.000, K0 = 50.000, K = 57.500, restante = 2.500. Con objetivo 60.000, un actual de 60.000 da restante 0 y uno de 61.000 da −1.000, mostrado como "superado en 1.000 km".
- **AC-MNT-04** (RF-MNT-13): Dado el escenario anterior, cuando se confirma una nueva lectura o se registra un mantenimiento de T, entonces el restante se recalcula sin intervención manual.
- **AC-MNT-05** (RF-MNT-10, RN-04, RN-40): Dados dos vehículos con planes distintos para el mismo tipo T, con intervalos de 7.300 y 12.500 (datos de prueba distintos de los de ejemplo), entonces cada uno calcula con su propio intervalo. Un cambio de intervalo hecho desde la configuración, sin desplegar código, se refleja en el siguiente cálculo.
- **AC-MNT-06** (RF-MNT-09; condicionado a P8): Dado un vehículo con plan propio y plan de su modelo para el mismo tipo, entonces se aplica la regla de precedencia que fije P8 y solo se calcula un objetivo por tipo.
- **AC-MNT-07** (RF-MNT-12, RN-07; condicionado a P9 y P40) [SO]: Dada una regla de plan que cruza el umbral de "próximo", "pendiente" o "vencido", cuando se ejecuta la evaluación, entonces existe una única alerta abierta para ese vehículo y esa regla, con el estado correspondiente. Con "próximo" a N = 1.500 km (dato de prueba), un restante de 1.501 no es próximo y uno de exactamente 1.500 sí; un restante de 0 o negativo se clasifica según P9.
- **AC-MNT-08** (RF-MNT-08, RN-39; antelación condicionada a P12, límite del día a P60): Dados mantenimientos con garantías que vencen ayer, hoy y mañana, cuando se consulta "garantías vigentes", entonces aparecen las de hoy y mañana y no la de ayer, con las fechas evaluadas en `America/Guayaquil`: una garantía que vence hoy sigue vigente a las 23:59 de Guayaquil aunque en UTC ya sea el día siguiente, si P60 confirma la opción (a). Las que entran en la antelación de P12 figuran además como "próximas a vencer".
- **AC-MNT-09** (RF-MNT-14, RN-35; condicionado a P47): Dado un mantenimiento registrado, cuando se anula con motivo, entonces sigue visible como anulado, deja de contar para el cálculo del restante y la anulación queda auditada. No existe forma de borrarlo físicamente. Al anular el último mantenimiento del tipo T (K0 = 60.000) teniendo uno anterior a 50.000, el restante se recalcula desde 50.000.
- **AC-MNT-10** (RF-MNT-07): Dado un historial con varios vehículos, tipos y talleres, cuando se filtra por vehículo, tipo, taller y rango de fechas, entonces solo aparecen los registros coincidentes.
- **AC-MNT-11** (RF-MNT-02, RN-40): Un tipo de mantenimiento añadido por el ADS se puede elegir sin desplegar código; un tipo desactivado ya no se elige y los históricos lo conservan.
- **AC-MNT-12** (RF-MNT-03; condicionado a P11): Un mantenimiento preventivo ligado a una regla del plan reinicia el cálculo de esa regla. El efecto de un correctivo del mismo tipo lo fija P11.
- **AC-MNT-13** (RF-MNT-06; condicionado a P12 y P59): Se pueden adjuntar varios archivos a un mantenimiento; un formato no permitido se rechaza.
- **AC-MNT-14** (RF-MNT-10): Un plan desactivado no calcula ni alerta, y cambiar un intervalo no modifica los mantenimientos ya registrados.
- **AC-MNT-15** (RF-MNT-11, RN-06; condicionado a P41): Sin mantenimiento previo del tipo, el restante parte del valor de P41 y nunca queda en blanco ni da error. Con dos mantenimientos del tipo registrados fuera de orden (el más reciente por fecha tiene menos kilometraje), K0 se elige según P41.
- **AC-MNT-16** (RF-MNT-15; condicionado a P37): El calendario muestra los mantenimientos y planes que fije P37 en su fecha, con las fechas en `America/Guayaquil`.
- **AC-MNT-17** (RF-MNT-09, RF-ENG-05; condicionado a P57) [SO]: Dado un semirremolque con un plan de intervalo 7.300 km (dato de prueba) y kilometraje derivado, cuando su cabezal enganchado recorre la distancia que lo lleva al umbral de "próximo", entonces su restante y su alerta se actualizan igual que los de una unidad motorizada. Con cifras (m-f; condicionado también a P41 y P9): con K0 = 0 (valor inicial de prueba registrado según P41) y "próximo" a 1.500 km, un kilometraje derivado de 5.799 (restante 1.501) no es próximo y uno de 5.800 (restante 1.500) sí, y la alerta aparece una sola vez (P40).

### AC-TIR — Llantas
- **AC-TIR-01** (RF-TIR-02, RF-TIR-03, RN-08): Dada una llanta con vida útil estimada V instalada a los K0 km, entonces el kilometraje de retiro estimado es K0 + V. Ejemplo de `§5`: 120.000 + 40.000 = 160.000.
- **AC-TIR-02** (RF-TIR-04): Dado el ejemplo anterior y un kilometraje actual de 150.000, entonces se muestran 30.000 km consumidos, 10.000 km restantes, un desgaste estimado del 75 % y 160.000 km como reemplazo estimado.
- **AC-TIR-03 (reescrito)** (RF-TIR-05, RN-09; condicionado a P39 y P40) [SO]: Dada una llanta instalada a 120.000 con vida útil V = 40.000 y umbrales de 75, 90 y 100 %:
  - a 149.999 km (74,9975 %) no hay alerta, porque se compara sin redondear;
  - a 150.000 km (75 % exacto) se alerta el primer umbral: "alcanzar" significa mayor o igual;
  - a 156.000 km (90 % exacto), el segundo;
  - a 160.000 km (100 % exacto), el límite.
  Con P40 (a) hay una sola alerta abierta que sube de prioridad; con P40 (b), una por umbral. Si una sola lectura salta de 140.000 a 158.000, se refleja el umbral más alto alcanzado y no aparecen como abiertas aparte alertas atrasadas incompatibles con P40.
- **AC-TIR-04** (RF-TIR-05, RN-40): Dado un ADS que cambia los umbrales a 60, 80 y 95 % (datos de prueba distintos de los de ejemplo), entonces la siguiente evaluación usa los nuevos sin desplegar código: una llanta al 65 % alerta y una al 59 % no.
- **AC-TIR-05** (RF-TIR-06, RF-TIR-07, RN-11): Dada una llanta instalada, cuando se rota, se cambia de posición, se repara y se retira, entonces su historial muestra los cuatro movimientos con fecha, kilometraje, posición de origen y destino, usuario y, en el retiro, el motivo. Ningún movimiento puede editarse ni borrarse; las correcciones se hacen por anulación con motivo.
- **AC-TIR-06** (RN-12; condicionado a P13): Dada una posición ocupada, cuando se intenta instalar otra llanta en ella, entonces se rechaza. Una llanta montada no puede instalarse a la vez en otra posición. Con dos instalaciones simultáneas en la misma posición, solo una tiene éxito.
- **AC-TIR-07** (RF-TIR-09, RN-10) [SO]: Dada una llanta al 40 % de consumo, cuando se retira por un hallazgo de inspección, entonces el retiro se acepta sin restricción.
- **AC-TIR-08** (RF-TIR-08): La ficha y el listado de llantas muestran el aviso de que la vida útil es una estimación que no reemplaza la inspección física.
- **AC-TIR-09** (RF-TIR-03; condicionado a P14): Dada una llanta retirada del camión A después de recorrer 15.000 km e instalada en el camión B, entonces su consumo se calcula según la regla de acumulación que fije P14.
- **AC-TIR-10** (RF-TIR-04): Con la llanta de AC-TIR-01 y el kilometraje actual a 170.000, se muestran 50.000 km consumidos y un desgaste del 125 %, con el restante como "excedido en 10.000 km" y sin error. Con el actual a 120.000, el desgaste es 0 %.
- **AC-TIR-11** (RF-TIR-01; condicionado a P14 y P24): Se rechaza el alta de una llanta con vida útil 0, negativa o vacía, y, si P14 confirma la unicidad, con un número de serie repetido.
- **AC-TIR-12** (RF-TIR-02, RF-ENG-05; condicionado a P13 y P57) [SO]: Dada una llanta instalada en un semirremolque a los 10.000 km derivados, con vida útil 40.000 (dato de prueba), cuando el kilometraje derivado del semirremolque llega a 40.000 tras engancharse a distintos cabezales (30.000 km recorridos con la llanta), entonces su desgaste es del 75 % y se genera la alerta del primer umbral, igual que en una unidad motorizada. Segmentos de prueba (m-f), todos después de instalar la llanta: enganche a TST-0010 de 300.000 a 312.000 (12.000 km), a TST-0011 de 50.000 a 60.000 (10.000 km) y a TST-0010 de nuevo, abierto desde 315.000 con el actual en 323.000 (8.000 km): 12.000 + 10.000 + 8.000 = 30.000. Con el actual de TST-0010 en 322.999, el desgaste es 74,9975 % y no hay alerta (AC-TIR-03).

### AC-INS — Inspecciones y novedades
- **AC-INS-01** (RF-INS-01, RN-40; condicionado a P24): Dado un rol autorizado, cuando añade un elemento a la plantilla y la publica desde la aplicación, entonces la siguiente inspección muestra el elemento, sin desplegar código.
- **AC-INS-02** (RF-INS-02): Dada una inspección en curso, entonces cada elemento solo admite Correcto, Observación, Defectuoso o No aplica. No se finaliza con elementos sin responder.
- **AC-INS-03 (ajustado el 2026-11-25)** (RF-INS-03, RF-INS-04, RN-15, DU-27; condicionado a P18 y P58) [DP]: Dada una inspección finalizada, entonces guarda el usuario autenticado que la realizó, la fecha y hora del servidor, el kilometraje y los comentarios y fotos adjuntos. Si la petición envía otro usuario u otra fecha, se ignoran. En un equipo compartido, la inspección se atribuye al usuario de la sesión con la que se finaliza (DU-27; AC-USR-05). El kilometraje de la inspección confirma o se rechaza como en AC-VEH-13.
- **AC-INS-04 (reescrito; ajustado el 2026-11-25 por DU-18 y DU-19)** (RF-INS-05, RN-16, RN-34, RN-48; rol que autoriza condicionado a P10 y P24) [SO]: Dada una inspección finalizada, se rechaza por la vía ordinaria (interfaz, API o panel de administración de Django si está habilitado), venga de quien la hizo, de otro conductor, del ADF, del SUP o del ADS:
  - cambiar un resultado, un comentario o el kilometraje;
  - añadir o borrar una foto;
  - devolverla a borrador.
  La inspección queda idéntica, campo a campo y archivo a archivo. Por el procedimiento autorizado:
  - con motivo, el cambio se aplica y se auditan quién, cuándo, el motivo y los valores anteriores y nuevos;
  - sin motivo, se rechaza;
  - un rol no autorizado, se rechaza;
  - si el autorizador es el mismo usuario que la solicitó, se rechaza, salvo el ADS con motivo (AC-USR-07, AC-USR-12);
  - la modificación queda auditada (DU-19, RF-AUD-02).
  Si el cambio vuelve crítico un elemento o deja de serlo, la alerta y el bloqueo se recalculan según P10. Dos peticiones simultáneas de finalizar producen una sola finalización.
- **AC-INS-05** (RF-INS-06, RN-13, RN-14; condicionado a P15, P16 y P56) [SO]: Dados 3 camiones activos y una sola inspección finalizada en el período semanal vigente, entonces el listado de pendientes muestra los otros 2. Al finalizar una de ellas, el camión sale del listado. Con P16 (a), una inspección finalizada el domingo a las 23:30 de Guayaquil (lunes 04:30Z) cuenta para la semana de ese domingo. Los vehículos fuera de servicio, dados de baja y las unidades remolcadas aparecen o no en el listado según P15 y P56.
- **AC-INS-06** (RF-INS-07, RN-17; condicionado a P10 y P40) [SO]: Dada una inspección con un resultado que cumple la definición de crítico de P10, cuando se finaliza, entonces existe una alerta "Defectos críticos detectados" ligada al vehículo, y una sola aunque haya varios elementos críticos (P40).
- **AC-INS-07 (ajustado el 2026-11-25 por DU-18)** (RF-INS-08, RF-INS-09, RN-18, RN-29, RN-48, DU-18; condicionado a P10) [SO]: Dado un vehículo bloqueado por una condición crítica, cuando se intenta asignarlo, entonces se rechaza nombrando el bloqueo. Cuando SUP-1 (o ADS-1) registra la liberación con motivo, entonces la asignación vuelve a ser posible y la liberación queda auditada. Una liberación sin motivo, con un motivo de solo espacios o de un rol no autorizado (CON-1, GER-1), se rechaza. No definido (subpregunta de P10 sobre quién "solicita" una liberación, [SO][R3]; ajustado en la cuarta revisión): las opciones son (a) quien registró la inspección o la condición crítica, (b) un paso explícito de solicitud que autoriza el SUP o (c) un acto único del SUP al que no se aplica la separación de funciones. Hasta la respuesta, ninguna prueba da por aprobada la aplicación de la separación de funciones (AC-USR-07, AC-USR-12) a la liberación ni su exención. Si quitar "Suspendido por seguridad" equivale a la liberación sigue P4 y P10 (C23).
- **AC-INS-08** (RF-INS-10, SUP-04; condicionado a P18): Dada una inspección finalizada con la versión 1 de la plantilla, cuando se publica la versión 2, entonces la inspección sigue mostrando los elementos y resultados de la versión 1.
- **AC-INS-09 (reescrito)** (RF-INS-12, RNF-12, RF-UI-06, DU-9; condicionado a P58): Dado el equipo y el navegador que fije P58, con la ventana en la resolución mínima en píxeles (ancho y alto) que fije P58 (subpregunta de m-c; hasta la respuesta, la prueba no tiene un tamaño de referencia y no se da por VERIFIED), entonces la inspección completa se rellena sin desplazamiento horizontal (el ancho del documento no supera el de la ventana) y admite aportar la foto por el medio que fije P58 (cámara del equipo o archivo). Si se corta la conexión con el servidor antes de finalizar, la finalización no se confirma, el sistema lo indica y la inspección no queda finalizada: solo existe lo que el servidor ya había guardado, como borrador del servidor si RF-INS-05 lo admite. No hay almacenamiento local ni sincronización posterior (DU-9). (La versión anterior pedía un teléfono de gama media y conservar lo respondido sin conexión; DU-9 lo excluye, y con él el viewport de 360 px propuesto en m5.)
- **AC-INS-10** (RF-INS-11; condicionado a P21): Dado un conductor, cuando reporta una novedad sobre un vehículo, entonces el SUP la ve entre las novedades abiertas y puede cerrarla con una resolución.
- **AC-INS-11** (RF-VEH-15, RF-INS-06; condicionado a P56) [SO]: Dada una unidad remolcada, entonces su inspección semanal, su pendiente y su alerta existen o no según P56. Hasta que P56 responda, ninguna prueba ni configuración trata como aprobada la obligación ni la exención (ver AC-ASG-13).

### AC-DRV — Conductores y licencias
- **AC-DRV-01 (ajustado el 2026-11-25 por DU-32)** (RF-DRV-01, RF-DRV-10, RN-46, SUP-11, DU-32; condicionado a P19; máximo con otro saldo inicial, a la subpregunta de P52) [DP]: Dado un ADF, cuando registra un conductor con los datos de `§7`, entonces queda registrado con un saldo inicial de 30 puntos (valor precargado). Una identificación repetida (SUP-11) o un vencimiento anterior a la emisión se rechazan. Cuando el ADS cambia los puntos iniciales a 25 (dato de prueba), un conductor registrado después parte de 25 y el saldo de los conductores existentes no cambia (m-e). Ajustado en la cuarta revisión (DU-32, §0):
  - el máximo de 30 no es editable: la configuración y los catálogos no lo muestran como parámetro, y un intento del ADS de cambiarlo por la API se rechaza o no tiene operación (AC-GEN-03);
  - no definido (subpregunta de P52 sobre si el máximo sigue al saldo inicial): si el ADS fija los puntos iniciales por encima de 30, y, con el saldo inicial en 25, si un saldo de entre 26 y 30 se acepta o se rechaza. Ninguna prueba da por aprobada ninguna de las opciones.
- **AC-DRV-02 (reescrito)** (RF-DRV-04, RN-21, RN-39; condicionado a P40 y P60) [SO]: Dada una licencia que vence el 2027-08-31 con hitos de 6, 3 y 1 mes:
  - el 2027-02-27 no hay aviso;
  - el 2027-02-28 se genera el de 6 meses (el 31 de febrero no existe; se toma el último día del mes si P60 lo confirma);
  - el 2027-05-31, el de 3 meses;
  - el 2027-07-31, el de 1 mes;
  - el aviso "al vencer" sale el día D o el D+1, según P60.
  Una licencia registrada a 20 días de vencer solo genera el hito vigente, nunca los de 6 y 3 meses atrasados. Si la evaluación no corrió el día del hito, la siguiente lo genera una sola vez.
- **AC-DRV-03** (RF-DRV-04, RN-40): Dado un ADS que cambia los hitos a 4 y 2 meses (datos de prueba distintos de los de ejemplo), entonces la siguiente evaluación usa los nuevos sin desplegar código: hay aviso en D−4 meses y ninguno en D−6 meses.
- **AC-DRV-04** (RF-DRV-05; condicionado a P23): Dado un conductor con licencia vigente, cuando se registra su renovación, entonces la licencia nueva pasa a ser la vigente, la anterior aparece en el historial y las alertas de la anterior se resuelven según P23.
- **AC-DRV-05 (ajustado el 2026-11-25 por DU-21)** (RF-DRV-02, RNF-07, RNF-08, DU-21; condicionado a P24) [R3][DP]: Dado un usuario con rol Conductor o Gerencia, cuando solicita los datos personales de otro conductor, incluso llamando a la API, entonces se rechaza. Los logs de la aplicación no contienen la identificación, el teléfono ni el correo de los conductores (DU-21 lo aplica desde ya). La revisión del área legal antes de la Fase 5 (DU-21) puede añadir criterios a este; las tareas de la Fase 5 no se crean sin ella.
- **AC-DRV-06 (reescrito el 2026-11-25)** (RF-DRV-03, RN-45, DU-12, DU-29; texto de A y B y existencia de A1 condicionados a P7): Dada una instalación nueva, entonces el catálogo de categorías contiene A, B, C, E y G. C y E llevan la descripción por capacidad de carga de DU-29 (C hasta 3.500 kg inclusive; E por encima). El texto de A y B y si se añade A1 siguen P7: ninguna prueba compara su descripción hasta que el usuario la valide. El ADS añade una categoría de prueba y la desactiva sin desplegar código; una categoría en uso no se borra y las licencias existentes la conservan.
- **AC-DRV-07 (ajustado el 2026-11-25: P48 respondida por DU-27)** (RF-DRV-06; condicionado a P19) [R3][DP]: Un usuario con rol Conductor sin conductor vinculado no ve ninguna asignación ni inspección.
- **AC-DRV-08** (RF-DRV-07; asignabilidad condicionada a P19) [SO]: Un conductor desactivado sigue con su historial visible y no se puede borrar físicamente. Si se le puede asignar un vehículo lo fija P19; hasta entonces, ninguna prueba lo trata como regla aprobada (AC-ASG-13).
- **AC-DRV-09 (reescrito el 2026-11-25)** (RF-DRV-09, RF-ASG-05f, RN-20, RN-45, DU-29; camioneta, A1, filas que se solapan y cambio con asignaciones activas condicionados a P7 [SO]; combinaciones a P53 [SO]) [SO]: Con la correspondencia precargada de DU-29 y los conductores de prueba "solo A", "solo C", "solo E" y "C y E", cuando se intenta asignar (Fase 6):
  - un camión rígido con una capacidad de carga de 3.500 kg a "solo C": se acepta;
  - uno de 3.501 kg a "solo C": se rechaza nombrando RN-20 y la categoría exigida (E);
  - uno de 3.501 kg a "solo E" o a "C y E": se acepta;
  - si el contrato admite decimales en la capacidad, uno de 3.500,4 kg a "solo C": se rechaza, porque toda capacidad superior a 3.500 kg exige E y se compara sin redondear;
  - uno de 3.000 kg a "solo E": se rechaza, porque no se precarga "E cubre C" (DU-29); cuando el ADS añade E a esa fila, la siguiente validación lo acepta sin desplegar código;
  - uno con 3.000 kg de capacidad y 9.000 kg de peso bruto vehicular a "solo C": se acepta, porque la magnitud es la capacidad de carga y no el peso bruto;
  - un tractocamión y una volqueta con una capacidad de 2.000 kg (dato de prueba) a "solo C": se rechazan; a "solo E": se aceptan (siempre E, sea cual sea la capacidad);
  - una moto a "solo A": se acepta; a "solo C": se rechaza; si una moto comercial exige A1 sigue P7;
  - una unidad de un tipo sin fila (el "TST tipo" de AC-VEH-16): se rechaza nombrando la falta de fila aplicable (DU-29); cuando el ADS configura la fila, la misma asignación se acepta;
  - una camioneta: mientras P7 no fije su fila, no hay fila precargada y su asignación se rechaza por falta de fila (DU-29); ninguna prueba da por aprobada B ni C (C30);
  - un camión rígido sin capacidad de carga registrada, si P35 no la hace obligatoria: se rechaza por falta de fila aplicable;
  - dos filas del mismo tipo con rangos que se solapan: el resultado al guardarlas sigue P7;
  - si la capacidad de la unidad cambia entre la autorización y la entrega, la entrega revalida la categoría (AC-ASG-08);
  - la categoría exigida a un camión rígido con remolque sigue P53; la de un tractocamión con semirremolque es E (DU-29).

  El efecto de un cambio de la correspondencia sobre una asignación ya activa sigue P7 (AC-ASG-13). Si el usuario valida de otra forma el peso exacto ante la ANT o si E habilita lo de C (DU-30, a verificar), este criterio se reescribe. (La versión anterior usaba una tabla de prueba por peso y dejaba abierta la unidad sin fila; DU-29 decidió las dos cosas.) Tipo: unitaria e integración por la API.
- **AC-DRV-10 (ajustado el 2026-11-25 por DU-32; cuarta revisión: máximo no editable)** (RF-DRV-10, RN-46, DU-32; quién registra los puntos condicionado a P24; fuente y frecuencia, a P52; máximo con otro saldo inicial, a la subpregunta de P52) [DP]: Dado un conductor con 30 puntos, cuando el ADF registra un saldo de 24 con fecha y origen, entonces el saldo actual es 24 y el historial guarda 30 → 24, la fecha, el usuario y el origen. Además (m-d):
  - un saldo de 0 se acepta;
  - −1, 24,5, vacío o no numérico se rechazan sin cambios;
  - con el saldo inicial en su valor precargado (30), un saldo de 30 se acepta y uno de 31 se rechaza sin cambios, también cuando viene de una recuperación de puntos o lo registra el ADS: 30 es un máximo rígido y no editable (DU-32). Con otro saldo inicial, el máximo sigue la subpregunta de P52 (AC-DRV-01). La relación con el art. 98 (puntos extra por año) sigue a verificar y, si cambia la regla, este caso se reescribe;
  - un cambio sin origen se rechaza;
  - un usuario CON o GER que registra puntos por la API es rechazado [R3];
  - un PUT o un DELETE sobre el historial de puntos se rechaza y el historial queda intacto;
  - con dos cambios simultáneos, el valor anterior registrado de uno es el valor nuevo del otro (no se pierde ninguno). Tipo: integración.
- **AC-DRV-11** (RF-DRV-11, RN-46; condicionado a P23, P40 y P52) [DP]: Dado un umbral de puntos configurado en 10 (dato de prueba), cuando el saldo pasa de 11 a 10, entonces se genera una única alerta de puntos de licencia si P52 fija "alcanzar" como menor o igual; si fija estrictamente menor, la alerta aparece al pasar a 9. Una bajada posterior a 5 sigue P40 (una alerta que escala o una nueva). Además (m-d):
  - sin umbral configurado no se genera ninguna alerta de puntos ni ningún error (no hay valor por defecto, RF-DRV-11);
  - una bajada de 11 a 3 en una sola actualización genera una única alerta;
  - una subida de 10 a 15 resuelve la alerta según P23;
  - si el ADS sube el umbral a 20 con un saldo de 15, la siguiente evaluación genera la alerta.

  La alerta no impide ninguna asignación: ese efecto es de P51 [SO] (AC-ASG-13).
- **AC-DRV-12** (RF-DRV-08; condicionado a P19 y P60) [DP]: Dada una licencia con emisión el 2027-01-10 y un vencimiento registrado que no coincide con emisión + 5 años, entonces el sistema actúa según la opción de P19 (copiar, proponer o avisar). En ningún caso calcula un vencimiento que el usuario no haya confirmado. Además (m-e):
  - con una emisión del 2028-02-29, "emisión + 5 años" se calcula con la regla de fin de mes de P60 (recomendación: 2033-02-28) y la prueba documenta la opción elegida;
  - con la vigencia configurada en 3 años (dato de prueba, AC-GEN-03), la comparación usa emisión + 3 años sin desplegar código.

### AC-ASG — Asignaciones
- **AC-ASG-01** (RF-ASG-05a, RF-ASG-06, RN-22; condicionado a P20) [SO]: Dado un vehículo con una asignación activa, cuando se intenta crear, autorizar o entregar otra asignación activa del mismo vehículo, entonces se rechaza. Con dos peticiones simultáneas sobre el mismo vehículo libre, solo una tiene éxito. Con dos peticiones simultáneas para el mismo conductor y dos vehículos libres distintos, solo una tiene éxito.
- **AC-ASG-02** (RF-ASG-05c, RN-24) [SO]: Dado un vehículo "Fuera de servicio", cuando se intenta asignarlo, entonces se rechaza nombrando la regla.
- **AC-ASG-03** (RF-ASG-05d, RN-25; condicionado a P17) [SO]: Dado un vehículo con una inspección crítica pendiente, tal como la define P17, cuando se intenta asignarlo, entonces se rechaza.
- **AC-ASG-04** (RF-ASG-05e, RN-19, RN-39; condicionado a P60) [SO]: Dado un conductor cuya licencia venció ayer en `America/Guayaquil`, cuando se intenta asignarle un vehículo, entonces se rechaza. Si la licencia vence hoy, el resultado sigue P60 (antes remitía por error a P44): con el servidor en UTC, un intento a las 23:59:30 del día de vencimiento y otro a las 00:00:30 del día siguiente, hora de Guayaquil, dan el resultado que fije P60, y la prueba lo documenta.
- **AC-ASG-05 (ajustado el 2026-11-25 por DU-29)** (RF-ASG-05f, RN-20, RF-DRV-09, DU-29; condicionado a P7 y P53) [SO]: Dado un conductor cuya categoría de licencia no está entre las que la correspondencia de RF-DRV-09 permite para el tipo y la capacidad de carga del vehículo, o de la combinación si P53 lo fija así, o un vehículo sin fila aplicable en la correspondencia, cuando se intenta crear, autorizar o entregar la asignación, entonces se rechaza en las tres operaciones. Los casos concretos están en AC-DRV-09.
- **AC-ASG-06 (reescrito)** (RF-ASG-05b, RN-23; condicionado a P20) [SO]: Dado el conductor A con una asignación de 08:00 a 12:00 del día D, cuando se le crea otra:
  - de 11:59 a 14:00: se rechaza;
  - de 12:00 a 14:00: sigue la convención de intervalos de P20 (recomendación: [salida, devolución), así que se acepta) y la prueba la documenta;
  - de 12:01 a 14:00: se acepta;
  - de 09:00 a 10:00 o de 07:00 a 13:00: se rechaza.
- **AC-ASG-07** (RF-ASG-05) [SO]: Dada una asignación que incumple varias reglas a la vez, entonces el rechazo enumera todas las reglas incumplidas (RF-ASG-05 ya lo exige así desde el 2026-11-24).
- **AC-ASG-08 (reescrito; ajustado el 2026-11-25 por DU-16, DU-18 y DU-29)** (RF-ASG-02, RF-ASG-03, RF-ASG-10, RF-ASG-11, RN-01, RN-27, RN-28, RN-33, RN-48; condicionado a P20 y P38; lectura igual, a P5) [SO]: Dada una asignación autorizada, si entre la autorización y la entrega el vehículo queda bloqueado, pasa a "Fuera de servicio", vence la licencia o el vehículo deja de tener fila aplicable o el conductor deja de cumplirla, cuando el conductor registra la entrega, entonces se rechaza nombrando la regla. También se rechazan:
  - la entrega de una asignación no autorizada;
  - la autorización por el mismo usuario que creó la asignación, salvo el ADS con motivo (AC-USR-07, AC-USR-12);
  - la entrega que un conductor registra sobre una asignación de otro conductor;
  - un kilometraje inicial menor que el último confirmado del vehículo (DU-16, RN-01); uno igual sigue la subpregunta "lectura igual" de P5.
  Si todo es válido, queda activa con autorizador, condición física, kilometraje y combustible inicial. Un documento legal vencido no impide la entrega (AC-DOC-04).
- **AC-ASG-09** (RF-ASG-04, RF-ASG-12, RN-41, RN-27) [SO]: Dada una asignación activa con kilometraje inicial Ki, cuando se registra la devolución con un kilometraje final Kf < Ki, entonces se rechaza por integridad de la asignación (RN-41; antes citaba RN-01, que depende de P5). Con Kf ≥ Ki, la asignación se cierra con la revisión, las novedades, el combustible final y la fecha y hora de devolución; en particular, Kf = Ki (vehículo que no se movió) se acepta, y Kf = Ki − 1 se rechaza (m-h). El caso del odómetro sustituido sigue P45.
- **AC-ASG-10 (reescrito)** (RF-ASG-08; límites condicionados a P20) [SO]: Con las asignaciones del camión X de 08:00 a 12:00 (conductor A) y de 13:00 a 17:00 (conductor B), cuando se consulta X:
  - a las 10:00: A;
  - a las 12:00 exactas: ninguna, con intervalo semiabierto;
  - a las 12:30: ninguna;
  - a las 13:00 exactas: B.
  Una asignación activa sin devolución aparece como vigente hasta el momento de la consulta. Una asignación anulada no se devuelve como vigente.
- **AC-ASG-11** (RF-ASG-07, RN-26, RN-35, AC-GEN-04; condicionado a P47) [SO]: Dada una asignación cerrada, cuando se anula con motivo, entonces sigue en el historial marcada como anulada y no existe forma de borrarla físicamente. La anulación de una asignación **activa**, y su efecto sobre el estado "Asignado" y el kilometraje de entrega, siguen P47.
- **AC-ASG-12** (RF-ASG-09, RN-33) [SO][R3]: Dado un conductor A, cuando consulta asignaciones, entonces solo ve las suyas. Al pedir una de B, incluso directamente a la API, se rechaza.
- **AC-ASG-13 (reescrito el 2026-11-25)** (RF-ASG-05, RF-DRV-12, RF-ENG-01, RF-ENG-02, RF-ENG-04, RF-DRV-09, RF-VEH-05, RF-VEH-17, sección 4 "Reglas que NO existen"; condicionado a las subpreguntas abiertas de P3, P4, P5, P6, P7, P9, P10, P14, P15, P17, P19, P20, P21, P38, P44, P45, P51, P53, P54, P55, P56, P57 y P60) [SO]: Mientras alguna de esas preguntas no tenga respuesta registrada, la fase que la necesita **no se inicia** (sección 4, al final de "Reglas que NO existen": Fase 3 para las subpreguntas de P4, P5, P6 y P57 y para la camioneta con remolque de P55; Fase 5 para P56; Fase 6 para el resto, incluidas las de P7 y P54), y ninguna prueba ni configuración por defecto trata como regla aprobada ni el bloqueo ni el permiso en estos casos (corregido en la segunda revisión del 2026-11-24, m-b: antes decía "no se da por VERIFIED"). P55 no es [SO], pero sigue en la lista porque bloquea el inicio de la Fase 3 (AC-ENG-03):
  - vehículo en "En mantenimiento" o "Suspendido por seguridad" (P3);
  - estado inicial de una unidad, quién pone y quita "En mantenimiento", estado al cerrar la asignación o al quitar un estado manual, y estado manual con asignación activa (P4, P3);
  - mantenimiento vencido;
  - llanta al 100 %;
  - falta de inspección semanal, también de unidades remolcadas o fuera de servicio;
  - conductor que no está "activo" o desactivado;
  - licencia que vence durante la asignación o el mismo día;
  - condición física defectuosa en la entrega o novedad crítica en la devolución;
  - puntos de licencia bajos o agotados;
  - cabezal con unidad remolcada: qué se asigna, qué categoría exige el camión rígido con remolque y si la condición del remolcado (estado, baja, retención, inspección crítica, mantenimiento vencido, falta de inspección) le afecta (P53, P54); desde DU-26 es el único control de esa condición;
  - fila de la camioneta (B o C), A1 de las motos comerciales, filas que se solapan y asignación activa cuyo conductor deja de cumplir una correspondencia cambiada (P7);
  - camioneta con remolque (P55);
  - kilometraje inicial del remolcado, correcciones del cabezal que lo afectan (período cerrado o abierto), coherencia del kilometraje declarado en el enganche, anulación o corrección de enganches, enganche de duración cero y quién registra el enganche (P57);
  - lectura igual, salto máximo, límite de la corrección, corrección pendiente y mantenimiento registrado tarde (P5);
  - cambio o instalación de odómetro (P5 y P45);
  - lectura de horómetro inferior, captura de horas en otras operaciones y sustitución del horómetro (P6).

  Cada respuesta añade, antes de crear las tareas de su fase, su criterio con el resultado que corresponda. Salen de esta lista por las decisiones del 2026-11-25: el enganche de una unidad dada de baja, no disponible o con una retención abierta (DU-26, AC-ENG-13); la unidad sin fila en la correspondencia (DU-29, AC-DRV-09); el segundo remolcado y qué tipos remolcan a cuáles, salvo la camioneta (DU-24, AC-ENG-03); y la discrepancia del kilometraje derivado y el hubodómetro (sin objeto, DU-25). El caso "documento legal vencido" ya no está: lo decidió DU-8 (AC-DOC-04).
- **AC-ASG-14** (RF-ASG-05a, RN-22; condicionado a P20) [SO]: Dado el camión X con una asignación futura de 08:00 a 12:00 del día D, cuando se crea otra para X de 10:00 a 14:00 del día D, entonces se rechaza. De 12:00 a 14:00 se aplica la misma convención de límites que en AC-ASG-06.
- **AC-ASG-15** (RF-ASG-05e, RN-19; condicionado a P44, P20 y P60) [SO]:
  - Dada una licencia que vence el día D y una asignación prevista de D−1 08:00 a D+1 17:00, cuando se crea, entonces se acepta con P44 (a) o (b) y se rechaza con P44 (c).
  - Dada una asignación autorizada en D−5 con salida en D+1, cuando el conductor registra la entrega en D+1, entonces se rechaza por licencia vencida.
  - Dada una asignación activa al llegar D+1 a las 00:00, cuando corre la evaluación, entonces se genera una única alerta con P44 (b) y ninguna con P44 (a). La asignación no se modifica sola salvo que P44 lo diga.
- **AC-ASG-16** (RF-ASG-01; combustible condicionado a P21) [SO]: Se rechazan una asignación con devolución prevista anterior a la salida y un nivel de combustible fuera del rango de la unidad que fije P21.
- **AC-ASG-17 (reescrito el 2026-11-25)** (RF-ASG-11, RF-ASG-12, RN-01, RN-41, RN-49, DU-16; lectura igual condicionada a P5) [SO]: Dado K = 85.000:
  - cuando se registra la entrega con 85.100, entonces el historial de kilometraje del vehículo tiene una lectura confirmada de 85.100 y el actual es 85.100;
  - cuando la devolución registra 85.600, entonces hay otra lectura confirmada de 85.600 y el actual es 85.600;
  - una entrega con 84.900 se rechaza (AC-ASG-08) y no crea lectura;
  - con Ki = 85.100 y una lectura manual de 85.400 confirmada durante la asignación, una devolución con Kf = 85.300 se rechaza por RN-01 aunque no sea inferior a Ki (RN-41 no basta);
  - en ningún caso la entrega o la devolución bajan el actual; una lectura igual a la última sigue P5.

  (Antes dependía de P5 y C21; DU-16 lo decidió.) Tipo: integración.
- **AC-ASG-18** (RF-ASG-13; condicionado a P53 y P54) [SO]: Si P53 fija que la combinación se asigna, dado un semirremolque incluido en una asignación activa, cuando se intenta incluirlo en otra, entonces se rechaza, y la consulta de quién usó el semirremolque devuelve esa asignación. Si P53 fija que solo se asigna el cabezal, la consulta del semirremolque usa el historial de enganche (AC-ENG-07). El efecto de su condición sobre el cabezal sigue P54.

### AC-ALR — Alertas y notificaciones
- **AC-ALR-01** (RF-ALR-01, DU-5): Dada una condición de alerta nueva, por ejemplo un mantenimiento que entra en "próximo", cuando se ejecuta el proceso programado, entonces la alerta aparece en el centro de notificaciones sin intervención humana.
- **AC-ALR-02** (RF-ALR-03, RF-ALR-04; condicionado a P23 y P39): Dada cualquier alerta generada, entonces tiene tipo, una de las 5 prioridades, fecha de generación, vehículo, conductor o, para documentos de empresa, la empresa relacionada, descripción, estado y responsable, y fecha de resolución cuando se resuelve.
- **AC-ALR-03** (RF-ALR-06, RN-30; condicionado a P40): Dada una alerta abierta para un evento, cuando el proceso programado se ejecuta N veces más sin cambios, entonces sigue existiendo una sola alerta abierta para ese evento.
- **AC-ALR-04** (RF-ALR-07; condicionado a P23): Dada una alerta abierta, cuando se resuelve, automática o manualmente según P23, entonces registra la fecha de resolución y el responsable y deja de figurar entre las abiertas. Si la condición reaparece después, se aplica la regla de P40.
- **AC-ALR-05** (RF-ALR-05; condicionado a P23): Dado un usuario de un rol, cuando abre el centro de notificaciones, entonces solo ve las alertas que le corresponden según P23 y puede filtrarlas por tipo, prioridad, estado y vehículo o conductor.
- **AC-ALR-06** (RNF-10, RN-30): Dado un proceso programado que no se ejecutó durante una caída, cuando el servicio vuelve, entonces la siguiente ejecución genera las alertas pendientes sin duplicar las existentes.
- **AC-ALR-07** (RF-ALR-09; condicionado a P22): Si el envío por correo entra en el alcance, dada una alerta de un tipo configurado para correo, entonces se envía un único correo al destinatario definido, y un fallo de envío queda registrado sin perder la alerta dentro de la aplicación.
- **AC-ALR-08** (RF-ALR-06, RN-30, RNF-10): Dadas dos ejecuciones simultáneas del proceso programado (dos trabajadores a la vez), entonces hay una sola alerta por evento. Tipo: integración.
- **AC-ALR-09** (RF-ALR-06, RN-30; condicionado a P40): Dos llantas del mismo vehículo al 75 %, o dos documentos de la misma unidad próximos a vencer, generan alertas distintas. La deduplicación no fusiona eventos diferentes.
- **AC-ALR-10** (RF-ALR-07, RN-30; condicionado a P23 y P40): Dada una alerta resuelta a mano cuando la condición persiste, la siguiente ejecución sigue P23 y nunca crea un duplicado en cada ejecución. Dada una condición que desaparece y vuelve a aparecer, se genera exactamente una alerta nueva según P40.
- **AC-ALR-11** (RF-ALR-02, DU-5, `ROADMAP.md`): Al cerrar la Fase 4 existen exactamente los tipos de mantenimiento (próximo, pendiente y vencido), de llantas y de garantías próximas a vencer; la alerta de garantía se dispara por fecha, lo que prueba que el núcleo admite condiciones por fecha además de por kilometraje. Los tipos de la Fase 5 (licencias, puntos, inspecciones pendientes, defectos críticos y documentación pendiente) no existen hasta esa fase. (Adaptado: test-analyst proponía "solo los tipos de kilometraje", que contradecía el ROADMAP.)
- **AC-ALR-12** (RF-ALR-08, SUP-12; condicionado a P39): Se rechazan umbrales de llanta a 0, negativos, por encima del 100 %, no crecientes o repetidos, y un umbral de puntos fuera de rango. La antelación de mantenimiento, documentos y garantías y el umbral de puntos se configuran sin desplegar código y la siguiente evaluación los usa.

### AC-DSH — Dashboard y reportes
- **AC-DSH-01 (reescrito el 2026-11-25)** (RF-DSH-01, RF-DSH-06, RF-DSH-07, DU-20; valor de N, período de (d), unidades remolcadas en (c) y unidades dadas de baja condicionados a P33): Dado el dashboard inicial de la Fase 3, entonces muestra exactamente tres indicadores, calculados por el backend, y no muestra usuarios activos por rol (DU-20 descarta (b)):
  - (a) vehículos en cada uno de los 5 estados, incluido "Suspendido por seguridad", desglosados por tipo de unidad: con un conjunto de prueba con unidades de al menos tres tipos en estados distintos, cada celda coincide con el recuento del listado filtrado por ese estado y ese tipo, y la suma de las celdas coincide con el total de unidades contadas; si las dadas de baja cuentan sigue P33;
  - (c) vehículos sin lectura de kilometraje en los últimos N días: con N configurado al valor que fije el usuario, una unidad con una lectura confirmada dentro del plazo no figura, y una cuya última lectura confirmada es anterior al plazo, o que no tiene ninguna, sí figura; una lectura de horómetro no cuenta (AC-VEH-19); cambiar N desde la configuración cambia el resultado sin desplegar código. Los casos de prueba usan lecturas claramente dentro y claramente fuera del plazo. No definido (subpregunta (1) de P33): el límite exacto, es decir, si figura una unidad cuya última lectura es de hace justo N días y si se cuentan días naturales en `America/Guayaquil` o períodos de 24 h. Ninguna prueba fija ese límite. Hasta que el usuario dé N, ninguna prueba ni configuración usa un valor por defecto, el indicador no muestra una cifra calculada con un N inventado y el criterio no se da por VERIFIED. Si las remolcadas, que no tienen lecturas (DU-25), entran en (c) sigue P33;
  - (d) kilometraje recorrido por cada vehículo en el período: la cifra la calcula el backend a partir del kilometraje confirmado. Una lectura anulada nunca interviene (AC-GEN-04 (f)), y una lectura errónea sustituida por una corrección aprobada tampoco interviene como valor vigente (RF-VEH-10). No definido (subpregunta (2) de P33): la fórmula, sea la diferencia entre el vigente al final y al inicio del período o la suma de tramos, y cómo cuentan las correcciones a la baja aprobadas dentro del período. Ninguna prueba fija una cifra esperada de (d) hasta la respuesta, y el criterio no se da por VERIFIED. El período, si entran las remolcadas con su kilometraje derivado y si entran las dadas de baja también siguen P33.

  Una corrección aprobada a la baja (AC-VEH-05) se refleja en (d) en la siguiente consulta, según la fórmula que fije P33. Si la aprobación de una corrección cuenta como "lectura" en (c) no está definido: ningún requisito lo dice y no se prueba (hallazgo de la cuarta revisión). Tipo: extremo a extremo, más integración para los cálculos. (Ajustado en la cuarta revisión.)
- **AC-DSH-02** (RF-DSH-02): Dado un conjunto de prueba con vehículos en cada estado, entonces los indicadores de total, disponibles, asignados, en mantenimiento y fuera de servicio coinciden con el recuento por estado del listado de vehículos.
- **AC-DSH-03** (RF-DSH-03, RF-DSH-04): Dados mantenimientos con costos en varios meses y vehículos, cuando se filtra por un rango de fechas y un vehículo, entonces el gráfico de costos por mes suma exactamente los costos totales de los mantenimientos no anulados de ese vehículo y ese rango.
- **AC-DSH-04** (RF-DSH-03; condicionado a P27): La disponibilidad de la flota se calcula con la fórmula aprobada en P27, documentada junto al gráfico.
- **AC-DSH-05** (RF-DSH-01, RF-DSH-02, RF-DSH-03, UC-GER-01, `§17.10`): Dado un rango sin datos, entonces cada indicador muestra la única salida definida para él en el diseño (cero para los recuentos; "sin datos" para las series y para los cocientes sin denominador, como la disponibilidad), nunca cifras simuladas.
- **AC-DSH-06** (RF-DSH-05; condicionado a P27): Dada la GER, cuando genera un reporte de costos de un período, entonces las cifras coinciden con el historial de mantenimientos del mismo período y, si P27 lo pide, se exportan en el formato acordado.

### AC-USR — Roles y permisos
- **AC-USR-01 (reescrito el 2026-11-25)** (RF-USR-01, RNF-01, DU-14; resto de la política de contraseñas condicionado a P25) [R3]:
  - un usuario no autenticado que accede a cualquier pantalla o a la API, salvo el inicio de sesión, es rechazado;
  - al crear o cambiar una contraseña, también la inicial que pone el ADS (UC-ADS-01 A4), una de 11 caracteres se rechaza y una de 12 se acepta (DU-14); el mínimo cuenta caracteres, no bytes;
  - las contraseñas se almacenan con hash adaptativo (argon2id o bcrypt), nunca en claro ni con un hash rápido;
  - el inicio de sesión se completa con usuario local y contraseña, sin segundo factor y sin directorio corporativo (DU-14; riesgo aceptado por el usuario, RNF-01);
  - el rechazo de contraseñas comunes, parecidas al usuario o solo numéricas, y la caducidad, siguen P25: ninguna prueba da por aprobada otra regla que el mínimo de 12.
- **AC-USR-02** (RF-USR-04, RN-31; condicionado a P24) [R3]: Para cada rol y cada operación de la matriz de permisos aprobada (P24), dado un usuario de ese rol, cuando invoca la operación directamente contra la API, entonces el resultado coincide con la matriz. Se aceptan solo las operaciones permitidas; el resto se rechaza. La comprobación es por operación y también por recurso: un permiso sobre un tipo de registro no da acceso a registros ajenos que el rol no debe ver.
- **AC-USR-03** (RF-USR-05, RN-32) [R3]: Dado un usuario de Gerencia, cuando intenta crear, modificar o anular cualquier registro operativo, incluso desde la API, entonces se rechaza y no hay cambios.
- **AC-USR-04** (RF-USR-02) [R3]: Dado un usuario desactivado por el ADS, cuando intenta usar una sesión existente o iniciar una nueva, entonces se rechaza, y su historial de acciones sigue consultable.
- **AC-USR-05 (reescrito el 2026-11-25)** (RF-USR-07, RF-INS-04, DU-27; tiempos condicionados a P25; a quién se aplica la caducidad corta, a P48) [R3]: Dada una sesión inactiva durante más del tiempo que fije el usuario (P25), cuando el usuario intenta operar, entonces debe autenticarse de nuevo; justo antes de ese tiempo sigue operando. La caducidad corta de los equipos compartidos (DU-27) se aplica a los usuarios que fije la subpregunta de P48 y con el tiempo de P25; hasta la respuesta, ninguna prueba usa un tiempo por defecto. En un equipo compartido, cuando la sesión de CON-1 se cierra o caduca e inicia la suya otro conductor, todo lo que se registra después se atribuye al segundo, que no ve las asignaciones ni las inspecciones de CON-1 (AC-USR-08). Tipo: integración con reloj congelado.
- **AC-USR-06** (RF-USR-08): Dado un rol, entonces el menú solo muestra las opciones permitidas. AC-USR-02 se cumple con independencia de lo que muestre la interfaz.
- **AC-USR-07 (reescrito el 2026-11-25; ajustado por DU-34 en la cuarta revisión)** (RF-USR-09, RF-VEH-08, RF-ASG-02, RF-INS-05, RF-INS-09, RN-02, RN-16, RN-28, RN-29, RN-48, DU-16, DU-18, DU-34; anulación o corrección de enganches condicionada a P57; solicitante de una liberación, a P10; cambio de rol a ADS, a P46) [SO][R3]: Para cada operación con solicitud y autorización: corrección de kilometraje a la baja desde la Fase 3; modificación de una inspección finalizada desde la Fase 5; liberación desde la Fase 5, si P10 le aplica la regla; autorización de una asignación desde la Fase 6; y anulación o corrección de un enganche, si P57 la hace pasar por RN-02:
  - dado un usuario que no es ADS y que solicitó la operación, cuando intenta autorizarla él mismo, también directamente por la API, entonces se rechaza, la solicitud sigue pendiente y no cambia nada;
  - cuando la autoriza otro usuario de un rol autorizado, se acepta y la auditoría guarda dos usuarios distintos como solicitante y autorizador;
  - la única excepción es la del ADS con motivo auditado, en todas las operaciones de la lista, **incluida la corrección de kilometraje** (DU-18, DU-34). Se prueba en AC-USR-12;
  - solo en la corrección de kilometraje se exige además que el autorizador tenga un rol distinto del solicitante, salvo la excepción del ADS (RF-VEH-08, DU-16, DU-34). Por eso ADF-2 autorizando la corrección de ADF-1 se rechaza aunque sean usuarios distintos, y SUP-1 o ADS-1 autorizándola se acepta (AC-VEH-05);
  - el solicitante es siempre el usuario autenticado que creó la solicitud: un campo "solicitante" o "autorizador" enviado en la petición se ignora y no permite saltarse la regla;
  - la regla es por usuario, no por rol: si ADF-1 solicita una corrección y el ADS le cambia después el rol a SUP, ADF-1 sigue sin poder autorizarla;
  - no definido (subpregunta de P46): si ADF-1 solicita y el ADS le cambia después el rol a ADS, si puede autorizar esa solicitud con la excepción. Ninguna prueba da por aprobada ninguna opción (AC-USR-12);
  - un usuario no ADS que añade un motivo para autorizar su propia solicitud se rechaza: la excepción es solo del ADS (AC-USR-12);
  - no definido (subpregunta de P10): quién es el solicitante de una liberación y si la regla se le aplica. Ninguna prueba de la liberación da por aprobada la regla ni su exención (AC-INS-07).

  Una misma persona con dos usuarios (opción (a) de la subpregunta de P24 sobre las personas con dos funciones) no se puede detectar con esta regla; es un riesgo que se decide en P24. Tipo: integración por la API, una prueba por operación.
- **AC-USR-08** (RF-USR-06, RNF-02) [R3][DP]: Dados los conductores A y B, cuando A pide por la API la inspección, la novedad, una foto o un adjunto de B (por identificador o por URL directa del archivo), entonces se rechaza sin devolver contenido ni revelar si existe.
- **AC-USR-09 (ajustado el 2026-11-25 por DU-19 y DU-28)** (RF-USR-02, RF-USR-03, RF-USR-04, DU-19, DU-28) [R3]: Dado un usuario con sesión activa como ADF, cuando el ADS le cambia el rol a Conductor, entonces su siguiente petición se evalúa ya con el rol nuevo, el usuario tiene exactamente un rol (el nuevo sustituye al anterior) y el cambio queda auditado con el rol anterior y el nuevo. Una petición que le añade un segundo rol sin quitar el primero se rechaza (DU-28). Un usuario que no es ADS no puede cambiar su rol ni el de otros por la API.
- **AC-USR-10 (reescrito el 2026-11-25)** (RF-USR-01, RF-USR-07, RNF-01, DU-14; número de intentos y duración del bloqueo condicionados a P25; desbloqueo anticipado por el ADS, a P25) [R3]: Con el número de intentos y la duración del bloqueo que fije el usuario (P25; ninguna prueba ni configuración usa un valor por defecto):
  - tras ese número de intentos fallidos consecutivos, la cuenta queda bloqueada: el siguiente intento se rechaza aunque traiga la contraseña correcta; se bloquea, no se retrasa (DU-14 descarta el retardo progresivo);
  - un acierto antes de llegar al número reinicia la cuenta: con un fallo menos que el número, un acierto y otra vez un fallo menos que el número, la cuenta no queda bloqueada;
  - pasada la duración del bloqueo (reloj congelado), la contraseña correcta permite entrar; un instante antes, no;
  - el bloqueo se aplica también a la cuenta del ADS;
  - intentos fallidos simultáneos no permiten superar el número: la cuenta queda bloqueada igual;
  - el mensaje no distingue un usuario inexistente de una contraseña incorrecta;
  - si el ADS puede desbloquear antes de tiempo sigue P25; hasta la respuesta, ninguna prueba lo da por aprobado ni por prohibido;
  - cambiar el número o la duración no exige modificar código (RF-USR-01);
  - cerrar la sesión invalida el token o la sesión.

  Tipo: integración con reloj congelado.
- **AC-USR-11 (ajustado el 2026-11-25 por DU-13, DU-19 y DU-28)** (RF-USR-02, RF-USR-03, DU-13, DU-19, DU-28) [R3][DP]: El ADS crea un usuario con exactamente uno de los 5 roles fijos y este puede autenticarse; un alta sin rol o con dos roles se rechaza. No existe ninguna operación de la aplicación ni de la API para crear, editar o borrar roles o permisos (DU-13). El alta, la modificación y la desactivación de usuarios quedan auditadas (DU-19). Un usuario con historial no se puede borrar físicamente, ni desde la aplicación ni desde la API.
- **AC-USR-12 (nuevo el 2026-11-25; reescrito por DU-34 en la cuarta revisión)** (RF-USR-09, RF-VEH-08, RF-AUD-02, RN-02, RN-48, DU-18, DU-34; liberación condicionada a P10; cambio de rol, a P46 [SO][R3]) [SO][R3]: Dada una operación de AC-USR-07 solicitada por ADS-1, **incluida la corrección de kilometraje a la baja** (DU-34):
  - cuando ADS-1 la autoriza indicando un motivo, entonces se acepta y la auditoría registra que se aplicó la excepción, el usuario y el motivo, además de los datos de AC-AUD-01. En la corrección de kilometraje, el kilometraje vigente cambia al valor corregido (AC-VEH-05);
  - sin motivo, o con un motivo vacío o de solo espacios, se rechaza, la solicitud sigue pendiente y no cambia nada. En la corrección de kilometraje, el motivo de la corrección que trae la solicitud no sirve como motivo de la excepción;
  - la marca de excepción la pone el servidor al comprobar que solicitante y autorizador son el mismo usuario. Un campo "excepción" enviado en la petición se ignora: no marca como excepción una autorización ordinaria ni evita la marca en una autoaprobación;
  - cuando la autoriza un SUP, se acepta como autorización ordinaria y no se registra como excepción. Lo mismo cuando la autoriza ADS-2, salvo en la corrección de kilometraje, donde ADS-2 sobre ADS-1 no está definido (AC-VEH-05);
  - con dos autorizaciones simultáneas de la misma solicitud (ADS-1 por la excepción y SUP-1), solo una tiene éxito. La solicitud queda decidida una vez, y la auditoría refleja solo la autorización que se aplicó;
  - el registro de la excepción no se puede modificar ni borrar (AC-AUD-04);
  - no definido (subpregunta de P46, que bloquea el inicio de la Fase 3) en los dos sentidos: un usuario que solicitó con otro rol (por ejemplo, ADF-1) y después pasó a ADS, y un ADS que solicitó y después dejó de serlo, cuando quieren autorizar esa misma solicitud. Ninguna prueba da por aprobada ninguna de las opciones (a), (b) o (c);
  - no definido (subpregunta de P10): si la excepción se aplica a la liberación, porque no se sabe quién la solicita.

  Tipo: integración por la API.
- **AC-USR-13 (nuevo el 2026-11-25)** (RF-USR-10, RNF-08, DU-9, DU-14; emisor del certificado condicionado a P25) [R3]:
  - una petición por HTTP sin cifrar no devuelve datos ni acepta credenciales: se rechaza o se redirige a HTTPS, y ninguna cookie de sesión se envía sin cifrar;
  - la aplicación responde por HTTPS con el certificado interno; en la Fase 2 vale un certificado de desarrollo, y el definitivo, con el emisor que fije P25, se comprueba antes de la puesta en marcha (Fase 8);
  - desde fuera de la red interna, el sistema no es accesible: ningún puerto de la aplicación está publicado hacia el exterior, con evidencia de la configuración y de un intento de acceso desde fuera.

  Tipo: integración para las dos primeras; operativa, con evidencia de devops-engineer, para la tercera.

### AC-AUD — Auditoría
- **AC-AUD-01 (ajustado el 2026-11-25 por DU-19)** (RF-AUD-01, RF-AUD-02, RN-34, DU-19; lista de las fases posteriores a la Fase 3 condicionada a P26) [R3][DP]: Dada cada operación de la lista de RF-AUD-02 (AC-AUD-02), cuando se ejecuta, entonces existe un registro de auditoría con usuario, fecha y hora del servidor, tipo de operación, registro afectado, valores anteriores y nuevos, e IP cuando esté disponible. Si la operación falla, no queda registro de auditoría; si la escritura de la auditoría falla, la operación no se confirma (RNF-05).
- **AC-AUD-02 (reescrito el 2026-11-25)** (RF-AUD-02, RN-34, DU-4, DU-18, DU-19; lista de las fases posteriores condicionada a P26) [R3]: Desde la Fase 3, cada una de estas operaciones deja un registro de auditoría con los datos de AC-AUD-01, y la prueba recorre la lista completa, no una muestra:
  - corrección de kilometraje a la baja: solicitud, aprobación y rechazo;
  - alta, modificación y desactivación de usuarios, y asignación o cambio de su rol;
  - alta, modificación (incluidos el cambio de estado de AC-VEH-18 y el cambio de motor de AC-VEH-02) y baja de vehículos;
  - registro de lecturas de kilometraje;
  - registro, modificación y anulación de enganches;
  - todo cambio de configuración: catálogos (tipos de unidad, configuraciones MTOP y, desde que existen, categorías, correspondencia, tipos de documento y tipos de mantenimiento), umbrales, intervalos y parámetros de acceso (intentos y duración del bloqueo, tiempos de sesión);
  - las anulaciones lógicas de los módulos existentes;
  - cada aplicación de la excepción de separación de funciones del ADS, con su motivo (AC-USR-12).

  Desde la Fase 5, además, la modificación de inspecciones finalizadas y la liberación de vehículos. Cada fase posterior añade el alta, la modificación y la anulación de sus módulos con la lista que se fije al crear sus tareas (P26). Si las lecturas de horómetro se auditan no lo dice DU-19 (AC-VEH-19): ninguna prueba lo da por exigido ni por excluido. (La versión anterior dejaba los enganches condicionados a P26; DU-19 los incluye.)
- **AC-AUD-03** (RF-AUD-03, RN-35, RF-ENG-02, RF-TIR-07, RF-DRV-10): Para mantenimientos, inspecciones, asignaciones, registros de kilometraje, enganches, movimientos de llanta y el historial de puntos de licencia (ampliado en la segunda revisión del 2026-11-24, m-h), no existe ninguna operación de la aplicación ni de la API que los elimine físicamente. La anulación conserva el registro, lo marca y guarda usuario, fecha y motivo.
- **AC-AUD-04** (RF-AUD-04, RNF-06) [R3]: Dado cualquier rol, incluido el ADS, cuando intenta modificar o borrar un registro de auditoría desde la aplicación, la API o el panel de administración de Django si está habilitado, entonces se rechaza.
- **AC-AUD-05** (RNF-06) [R3]: Ningún registro de auditoría contiene contraseñas, tokens ni secretos en los valores anteriores o nuevos.
- **AC-AUD-06** (RF-AUD-05; condicionado a P26): Dado un ADS, cuando filtra la auditoría por usuario, rango de fechas y tipo de operación (Fase 7), entonces solo aparecen los registros coincidentes.
- **AC-AUD-07** (RF-AUD-01, RNF-06) [R3][DP]: Una cabecera `X-Forwarded-For` enviada por el cliente no se registra como IP salvo que llegue desde un proxy de confianza configurado.

### AC-INF — Infraestructura y respaldo
- **AC-INF-01** (RF-INF-01, RNF-16): Dada una máquina limpia con Docker, cuando se siguen los pasos de la documentación de instalación y se ejecuta `docker compose up`, entonces frontend, backend y base de datos arrancan en contenedores independientes, el servicio de tareas programadas arranca con la topología que fije ADR-001, y el healthcheck de la aplicación responde 200 dentro del tiempo máximo que fije la documentación de instalación. (Antes fijaba "contenedores independientes" también para las tareas programadas, que es decisión de ADR-001.)
- **AC-INF-02** (RF-INF-02): Dados datos y archivos subidos (fotos y facturas), cuando se destruyen y recrean los contenedores conservando los volúmenes, entonces los datos y archivos siguen disponibles.
- **AC-INF-03** (RF-INF-03, RNF-04) [R3]: El repositorio no contiene secretos y solo incluye `.env.example` sin valores reales. El análisis de seguridad configurado (`security_scan`) no reporta secretos.
- **AC-INF-04 (reescrito el 2026-11-25)** (RF-INF-04, RNF-11, DU-15, provisional hasta que lo confirme TI; RTO condicionado a P28):
  - dado un respaldo generado con el procedimiento documentado, cuando se restaura en un entorno vacío, entonces la base de datos y los archivos quedan íntegros: los recuentos de registros por tabla coinciden con el origen y el checksum de todos los archivos, no de una muestra, coincide;
  - el respaldo se ejecuta solo, una vez al día, sin intervención: la evidencia muestra un respaldo por cada día de un período de prueba de varios días consecutivos;
  - siguen disponibles, al menos, los respaldos de los últimos 30 días; el tratamiento exacto del día 30 lo documenta el procedimiento;
  - la copia está en una máquina distinta del servidor: con el servidor apagado o desconectado, el respaldo más reciente se puede restaurar desde la otra máquina;
  - RPO de 24 h: entre dos respaldos consecutivos no pasan más de 24 h, y un registro creado antes del último respaldo aparece en la restauración;
  - el tiempo de restauración cumple el RTO que fije P28; hasta la respuesta, no hay meta de tiempo y esa parte no se da por VERIFIED.

  Si TI cambia los valores de DU-15, este criterio se actualiza con ellos antes de la Fase 8. Tipo: operativa, con evidencia.
- **AC-INF-05** (RF-INF-07): El esquema de la base de datos se crea desde cero aplicando solo las migraciones de Django, sin pasos manuales.
- **AC-INF-06** (RF-INF-06, RNF-17): Cada operación expuesta por la API está descrita en `docs/api/openapi.yaml`, y las pruebas de integración contra el contrato pasan.
- **AC-INF-07** (RNF-10): Dado un reinicio del servidor, cuando el sistema operativo arranca, entonces los servicios vuelven a estar operativos sin intervención manual.
- **AC-INF-08** (RNF-14, RN-39): Las fechas y horas se muestran en `America/Guayaquil` y los importes en USD con dos decimales, con independencia de la zona horaria del navegador.
- **AC-INF-09** (RNF-03, RF-MNT-06, RF-INS-03; condicionado a P12, P18 y P59) [R3][DP]: Se rechazan:
  - un archivo con extensión permitida y contenido HTML o ejecutable;
  - un archivo mayor que el máximo configurado;
  - un nombre de archivo con "../".
  Ningún archivo se sirve sin autenticación ni a un rol sin permiso sobre su registro.
- **AC-INF-10** (RF-INF-05): Un operador ajeno al equipo arranca, para, respalda y restaura el sistema siguiendo solo la documentación de instalación y operación, y deja evidencia de cada paso.

### AC-UI — Interfaz transversal
- **AC-UI-01** (RF-UI-03, RF-UI-04): Un error de validación devuelto por el backend aparece junto a su campo. Cada uno de los 5 estados del vehículo, y los estados de alertas, llantas, documentos y licencias, tienen un indicador con texto, no solo con color.
- **AC-UI-02** (RF-UI-02): Cada listado de módulo admite filtros, búsqueda y paginación; con más registros que el tamaño de página, la segunda página muestra los siguientes sin repetir ninguno.
- **AC-UI-03** (RF-UI-05, RF-UI-01): El historial por vehículo, el calendario de mantenimientos y el centro de notificaciones son accesibles desde el menú lateral para los roles que tienen permiso, y solo para ellos.
- **AC-UI-04** (RF-UI-06, DU-9): La aplicación no guarda datos de negocio en el navegador (ningún almacenamiento local, caché ni cola de escrituras con datos de vehículos, conductores, inspecciones u otros registros) para operar sin servidor. Con el servidor inaccesible, cualquier operación de escritura informa del fallo, no se da por guardada y no se reenvía sola cuando el servidor vuelve. El mecanismo técnico no se fija aquí: guardar en caché solo recursos estáticos de la interfaz no contradice este criterio (corregido en la segunda revisión del 2026-11-24, hallazgo 11 de software-architect; antes prohibía un service worker).

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
_(technical-lead: ISSUE-NNN abiertos por esta tarea)_

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
| 2026-11-16 12:13 | — → PLANNED | creada |
| 2026-11-16 12:14 | PLANNED → IN_PROGRESS | iniciada |
| 2026-11-16 12:16 | especialistas [] → especialistas [software-architect] | - |
| 2026-11-16 13:32 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-16 13:32 | especialistas [software-architect] → especialistas [software-architect,test-analyst] | - |
| 2026-11-16 13:32 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-24 22:00 | IN_REVIEW → IN_PROGRESS | Cambios de software-architect y test-analyst + ISSUE-005 (sin offline) + ISSUE-006 (flota mixta, catálogos, SPPAT, Quito) |
| 2026-11-24 22:28 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-24 22:29 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-24 22:34 | IN_REVIEW → IN_PROGRESS | CAMBIOS de test-analyst (ISSUE-010 a ISSUE-012 + 8 MINOR); software-architect APROBADO con 11 MINOR |
| 2026-11-25 02:38 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-25 02:38 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-25 02:42 | IN_REVIEW → VERIFIED | evidencia comprobada por state.sh |
