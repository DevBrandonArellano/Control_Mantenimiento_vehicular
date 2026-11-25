---
id: TASK-002
title: Fase 1: análisis de requerimientos, reglas de negocio, casos de uso y criterios de aceptación
kind: analysis
status: IN_PROGRESS
risk: R2
milestone: MILESTONE-01
owner: requirements-analyst
specialists: software-architect,test-analyst
depends_on: 
branch:
worktree:
integrated:
verified_at:
blocked_from:
blocked_reason:
risks: 
created: 2026-11-16
updated: 2026-11-24
---

# TASK-002: Fase 1: análisis de requerimientos, reglas de negocio, casos de uso y criterios de aceptación

## Objetivo
Entregar en la sección Requisitos de esta tarea el análisis de requerimientos, los requerimientos funcionales y no funcionales, las reglas de negocio, los casos de uso por rol, los criterios de aceptación por módulo y la lista de requerimientos faltantes y preguntas al usuario (entregables 1 a 4 y 12 de la Fase 1).

## Justificación del riesgo
R2: análisis que abarca todos los módulos del producto y condiciona las fases siguientes; no cambia código.

## Requisitos

### 0. Convenciones de este análisis
- **Fuentes**. `SPEC §N` es la sección N de `docs/SPEC_ORIGINAL.md` (manda sobre `docs/PROJECT.md` salvo decisiones posteriores del usuario). `DU-N` es una decisión del usuario ya registrada:
  - DU-1: los camiones circulan por vías públicas y la documentación legal del vehículo (matrícula, revisión técnica vehicular y SOAT o su denominación vigente) entra al alcance. El detalle está abierto (`PROJECT.md`, Restricciones).
  - DU-2: contexto Ecuador, es decir licencias ANT, cédula/RUC, zona horaria `America/Guayaquil`, USD e IVA (`PROJECT.md`, Restricciones).
  - DU-3: stack obligatorio Django + DRF, PostgreSQL, React + TypeScript + Vite + Tailwind, Docker Compose y servicio de tareas programadas (`SPEC §2`).
  - DU-4: C1 opción B, con auditoría mínima en la Fase 3 (`ROADMAP.md`, `CHANGE:roadmap-c1-c3`).
  - DU-5: C2 opción B, con el núcleo del motor de alertas en la Fase 4 y las alertas por kilometraje como primer uso.
  - DU-6: C3 opción A. El dashboard inicial de la Fase 3 lleva solo usuarios, vehículos y kilometraje, con los indicadores concretos sin definir.
- **Prefijos**: `RF-<MÓDULO>-NN` (funcional) · `RNF-NN` (no funcional) · `RN-NN` (regla de negocio) · `UC-<ROL>-NN` (caso de uso) · `C-N` o `CN` (conflicto) · `PN` (pregunta; P1 a P28 vienen del análisis previo y conservan su número) · `SUP-NN` (supuesto) · `AC-<MÓDULO>-NN` (criterio de aceptación).
- **Módulos**:
  - VEH: vehículos y kilometraje
  - DOC: documentación legal del vehículo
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
  - **SUPUESTO (pendiente de confirmar)**: decisión provisional para poder avanzar. Nunca se usa en reglas [SO].
  - **a verificar**: normativa o hecho externo que no he podido comprobar. No se afirma como hecho.
- **Valores de ejemplo**: 10.000 km, 5.000 km, 40.000 km, 75 %, 90 %, 6/3/1 meses, "cuatro llantas" y "120.000 km" son ilustrativos o valores iniciales configurables (`SPEC §4`, `§5`, `§7`, `§17.3`, `§17.4`). Ningún requisito de este documento los fija como definitivos.
- **Fuera de alcance de esta tarea**: arquitectura, contrato de API, modelo de datos (TASK-001, TASK-004), diseño de interfaz y casos de prueba detallados. Cuando un requisito o una pregunta condiciona el modelo entidad-relación, se indica "afecta a TASK-004".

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
  - Definición de kilometraje "confirmado", sus fuentes (registro manual, asignación, inspección, mantenimiento) y quién autoriza la corrección a la baja (P5).
  - Transiciones de estado, quién las ejecuta y cuáles son automáticas (P4).
  - Si los estados "En mantenimiento" y "Suspendido por seguridad" permiten asignar (P3).
  - Horómetro (P6).
  - Categoría de licencia que exige cada vehículo, sin campo en `§3` (P7).
  - Unidad de la capacidad de carga, unicidad de los identificadores y baja del vehículo (P35).
  - Configuración de ejes y posiciones para las llantas (P13).
  - Tipo de vehículo, por si hay otros equipos (P2).

#### 1.2 Documentación legal del vehículo (DU-1; enlaza con `SPEC §6` "Documentación del vehículo" y `SPEC §9` "Documentación pendiente")
- **Qué pide**: controlar matrícula, revisión técnica vehicular y SOAT o su denominación vigente, sus vencimientos y su alerta.
- **Qué supone**: que cada documento tiene una fecha de vencimiento y que su vencimiento es un evento de alerta.
- **Qué falta**:
  - Denominación vigente del seguro obligatorio: SOAT o SPPAT, **a verificar** (P29).
  - Campos de cada documento, antelación de las alertas, adjuntos e historial de renovaciones (P30).
  - Si un documento vencido bloquea la asignación [SO] (P31).
  - Otros documentos exigibles (P30).
  - En qué fase del roadmap se construye: hoy no está asignada a ninguna (C20, P34).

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

#### 1.5 Inspección semanal (`SPEC §6`)
- **Qué pide**:
  - Protocolo visual semanal con plantilla configurable sin tocar código, con 4 bloques sugeridos.
  - 4 resultados por elemento: Correcto, Observación, Defectuoso y No aplica.
  - Comentarios, fotografías, fecha y hora, kilometraje y conductor responsable.
  - 6 reglas, entre ellas que la inspección finalizada no se modifica sin autorización y que la condición crítica debe poder bloquear la asignación.
- **Qué supone**:
  - Que conductor y camión forman una pareja estable.
  - Que hay conectividad donde se inspecciona.
  - Que la criticidad es evidente.
- **Qué falta**:
  - Quién inspecciona: "cada conductor" frente a "cada camión" (P15, C6).
  - Semana calendario o ventana móvil (P16).
  - Qué es "crítico" y si el bloqueo es automático o lo decide el Supervisor [SO] (P10).
  - Significado de "inspección crítica pendiente" y si la falta de inspección bloquea [SO] (P17).
  - Fotos obligatorias, modo sin conexión y versionado de plantillas (P18).
  - Si el kilometraje de la inspección actualiza el del vehículo (P5).
  - Vínculo de un defecto con un mantenimiento correctivo (P36).
  - Qué son las "novedades" que el conductor reporta y el Supervisor gestiona (P21, C15).
  - Qué rol edita la plantilla (P24).
  - Uso de tabletas compartidas por varios conductores (P48).

#### 1.6 Conductores y licencias (`SPEC §7`)
- **Qué pide**:
  - 11 datos del conductor.
  - Alertas de licencia a 6, 3 y 1 mes y al vencer, configurables.
  - Prohibición de asignar con licencia vencida o sin la categoría del vehículo.
  - Historial de licencias renovadas.
- **Qué supone**: una sola licencia por conductor ("tipo de licencia" en singular) y que la categoría exigida se deduce del vehículo.
- **Qué falta**:
  - Si el conductor es usuario del sistema, si puede tener varias licencias o categorías, valores de "estado laboral" y control de puntos o suspensiones (P19).
  - Correspondencia entre categoría de licencia ANT y tipo de vehículo, con las categorías vigentes **a verificar** (P7).
  - Tipos de identificación: cédula, pasaporte o extranjeros (DU-2, P19).
  - Tratamiento de datos personales conforme a la Ley Orgánica de Protección de Datos Personales de Ecuador, con aplicabilidad y obligaciones **a verificar** (P32) [R3].
  - Qué pasa si la licencia vence durante una asignación activa [SO] (P44).

#### 1.7 Asignación y uso (`SPEC §8`)
- **Qué pide**:
  - 11 datos por asignación.
  - Proceso de entrega (condición física y kilometraje) y de recepción (nueva revisión y novedades).
  - 6 reglas.
  - Consulta de quién usó un camión en una fecha.
- **Qué supone**: un flujo lineal (se asigna, se entrega y se devuelve) con un único autorizador.
- **Qué falta**:
  - Qué es una asignación "incompatible", si hay asignaciones futuras, cuál es el flujo completo y si quien crea puede autorizar (P20, P46) [SO].
  - Qué estados del vehículo permiten asignar (P3) [SO].
  - Si bloquean un mantenimiento vencido (P9) o un documento vencido (P31) [SO].
  - Unidad del nivel de combustible (P21).
  - Estructura de la "condición física" y si reutiliza la plantilla de inspección (P38).
  - Devolución tardía o no registrada, kilometraje final menor que el inicial, y quién registra la devolución si el conductor no puede (P45).
  - Si el kilometraje final alimenta el historial de kilometraje (P5, C21).

#### 1.8 Alertas y notificaciones (`SPEC §9`)
- **Qué pide**:
  - 9 tipos de alerta, 8 atributos y 5 prioridades.
  - Visualización dentro de la aplicación.
  - Arquitectura preparada para correo electrónico y, más adelante, WhatsApp.
  - Sin alertas duplicadas para el mismo evento.
- **Qué supone**: evaluación periódica automática y una noción clara de "mismo evento".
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
  - Indicadores del dashboard inicial (P33, DU-6).
  - Fórmula de la disponibilidad, reportes concretos y formato de exportación (P27).
  - Definición de "incidencias" (P21, C15).
  - Costos con o sin IVA (P12).

#### 1.10 Roles y permisos (`SPEC §11`)
- **Qué pide**: RBAC con 5 roles y sus permisos, verificados en el backend.
- **Qué supone**: roles fijos, un rol por usuario y permisos que cubren todas las funciones.
- **Qué falta**:
  - Funciones sin rol asignado: llantas, plantilla de inspección, registro de kilometraje, documentación legal y corrección de kilometraje (P24, C16).
  - Roles fijos o configurables y roles múltiples (P24).
  - Mecanismo de autenticación, contraseñas, 2FA y directorio corporativo (P25) [R3].
  - Separación de funciones: si quien solicita puede autorizar y si el Administrador del sistema ejecuta operaciones de flota (P46, C14) [SO][R3].
  - Dispositivos compartidos (P48).

#### 1.11 Auditoría (`SPEC §12`)
- **Qué pide**:
  - 7 datos por registro.
  - Auditoría de las operaciones críticas.
  - Sin borrado físico de la información histórica (mantenimientos, inspecciones, asignaciones y kilometraje), con anulación lógica.
- **Qué supone**: que se sabe cuáles son las operaciones críticas y que el registro no puede alterarse.
- **Qué falta**:
  - Lista de operaciones críticas, requerida antes de la Fase 3 por DU-4 (P26).
  - Retención y quién consulta la auditoría (P26).
  - Quién puede anular cada tipo de registro y si se exige motivo (P47).
  - La lista de `§12` dice "como", así que no es exhaustiva: ¿entran también los movimientos de llantas, las licencias, las alertas y los documentos? (P26).
  - La dirección IP es un dato personal (P32) [R3].

#### 1.12 Infraestructura y respaldo (`SPEC §1`, `§2`, `§16` Fase 8)
- **Qué pide**:
  - Ejecución local en la infraestructura de la empresa con Docker Compose.
  - Contenedores independientes de frontend, backend y base de datos, más el servicio de tareas programadas.
  - Volúmenes y variables de entorno en `.env`.
  - Preparación para respaldo y restauración.
  - Documentación de instalación y operación.
- **Qué supone**: un único servidor con acceso solo desde la red interna.
- **Qué falta**:
  - Servidor (sistema operativo y hardware), frecuencia y retención de respaldos, RPO/RTO, dónde se guardan las copias y carga inicial de datos (P28).
  - Acceso remoto y HTTPS (P25).
  - Horario de operación y disponibilidad esperada (P43).
  - Almacenamiento y respaldo de fotos y facturas (P12, P18).

#### 1.13 Interfaz (`SPEC §2` Frontend, `§14`)
- **Qué pide**:
  - Menú lateral, dashboard, tablas con filtros, búsqueda y paginación, y formularios con validaciones.
  - Indicadores visuales de estado, calendario de mantenimientos, historial por vehículo y centro de notificaciones.
  - Diseño responsive y cómodo en tabletas y teléfonos, sin interfaces recargadas.
- **Qué falta**:
  - Idioma y navegadores (P28).
  - Nivel de accesibilidad y condiciones de uso en campo: sol, guantes, conectividad (P42, P18).
  - Las validaciones de formulario en el frontend chocan en apariencia con "no duplicar lógica" (`§17.6`); lo resuelve la arquitectura (C17).

#### 1.14 Transversal
- Volumen de vehículos, conductores y usuarios, una o varias plantas, y otros equipos además de camiones (P2). Afecta al dimensionamiento y a TASK-004.
- Integraciones con GPS o telemetría, facturación electrónica u otros sistemas: no están ni incluidas ni excluidas (`PROJECT.md`, Excluido).
- La especificación pide prevenir accidentes (`§1`), pero ningún módulo registra accidentes o siniestros. ¿Son "incidencias" o "novedades"? (P21).

### 2. Requerimientos funcionales

Cada requerimiento indica quién actúa, qué hace, en qué condición y qué resultado se observa. El Administrador del sistema tiene "acceso completo" (`SPEC §11`). Cuando un requerimiento nombra otro rol, se entiende "y el Administrador del sistema", salvo que la respuesta a P46 diga lo contrario. Si un requerimiento depende de una pregunta abierta, se indica.

#### 2.1 VEH — Vehículos y kilometraje
- **RF-VEH-01**: el ADF registra un vehículo con código interno, placa, marca, modelo, año de fabricación, número de chasis, número de motor, kilometraje actual inicial, fecha de adquisición, capacidad de carga, tipo de combustible y estado operativo. El sistema rechaza el alta si falta un dato obligatorio, e indica cuál. Origen: `§3`, `§11`. La obligatoriedad de cada dato y la unidad de la capacidad de carga dependen de P35.
- **RF-VEH-02**: el ADF modifica los datos descriptivos de un vehículo. Cada cambio queda auditado con el valor anterior y el nuevo si la operación se declara crítica (P26). El kilometraje no se edita por esta vía, solo por RF-VEH-06 y RF-VEH-08. Origen: `§3`, `§12`.
- **RF-VEH-03**: los roles con permiso de consulta (ADF, SUP, GER y ADS) listan vehículos con búsqueda por código, placa, marca y modelo, filtro por estado y paginación. Origen: `§2` Frontend, `§11`.
- **RF-VEH-04**: cada vehículo tiene una ficha individual con sus datos y su historial completo. El historial muestra kilometraje, estados, mantenimientos, llantas, inspecciones, asignaciones, alertas y documentación legal. Cada bloque aparece cuando su módulo existe, para no simular funcionalidades (`§17.10`). Origen: `§3`, `§14`.
- **RF-VEH-05**: el vehículo tiene en todo momento exactamente uno de los 5 estados de `§3`, visible con un indicador visual. Cada cambio de estado registra quién lo hizo, cuándo y el motivo. Las transiciones permitidas, sus responsables y las que son automáticas se definen en P4 [SO]. Origen: `§3`, `§12`, `§14`.
- **RF-VEH-06**: un usuario autorizado (rol por definir en P24) registra una lectura de kilometraje. El sistema guarda automáticamente el kilometraje anterior, el usuario autenticado y la fecha y hora; el usuario aporta el kilometraje nuevo y, si quiere, observaciones. Origen: `§3`.
- **RF-VEH-07**: el sistema rechaza una lectura inferior al último kilometraje confirmado e informa del último valor confirmado. El rechazo se aplica en la aplicación y en la base de datos [SO]. Origen: `§3`, `§2` Backend.
- **RF-VEH-08**: un usuario solicita una corrección a la baja indicando el valor y el motivo, y un rol autorizado (P5) la aprueba o la rechaza. Solo la corrección aprobada cambia el kilometraje vigente. La solicitud, la decisión y los valores anterior y nuevo quedan auditados [SO]. Origen: `§3`, `§12`, DU-4.
- **RF-VEH-09**: el historial de kilometraje se consulta por vehículo en orden cronológico. Las lecturas anuladas o corregidas siguen visibles y marcadas como tales. Origen: `§3`, `§12`.
- **RF-VEH-10**: el kilometraje actual que se muestra en la ficha, los listados y los cálculos de mantenimiento y llantas coincide siempre con el último registro confirmado del historial. Origen: `§3`, `§17.7`, `§17.8`.
- **RF-VEH-11**: un vehículo con historial no se elimina físicamente, sino que se da de baja o se anula de forma lógica conservando todo su historial. Las condiciones de la baja dependen de P35. Origen: `§12`.
- **RF-VEH-12**: **SUPUESTO (pendiente de confirmar, P35)**: código interno, placa, número de chasis y número de motor son únicos entre los vehículos no anulados.

#### 2.2 DOC — Documentación legal del vehículo
- **RF-DOC-01**: el rol responsable (P24) registra por vehículo los documentos legales para circular: matrícula, revisión técnica vehicular y el seguro obligatorio (denominación vigente a verificar en P29). Cada documento lleva como mínimo su fecha de vencimiento. El resto de campos se define en P30. Origen: DU-1.
- **RF-DOC-02**: la ficha del vehículo muestra el estado de cada documento: vigente, próximo a vencer o vencido. La antelación de "próximo" es configurable (P30) y se calcula en la zona `America/Guayaquil`. Origen: DU-1, DU-2.
- **RF-DOC-03**: el motor de alertas genera alertas del tipo "Documentación pendiente" ante un documento próximo a vencer, vencido o ausente. El caso "ausente" depende de P30. Origen: `§9`, DU-1.
- **RF-DOC-04**: **SUPUESTO (pendiente de confirmar, P30)**: al renovar un documento se conserva el anterior en un historial, igual que en las licencias (`§7`), y se puede adjuntar una copia digital.
- **RF-DOC-05**: el efecto de un documento vencido sobre la asignación no está definido. No se implementa ningún bloqueo hasta que el usuario responda P31 [SO].

#### 2.3 MNT — Mantenimiento
- **RF-MNT-01**: el ADF registra un mantenimiento con vehículo, tipo, descripción, fecha de realización, kilometraje en ese momento, taller o proveedor, técnico responsable, repuestos utilizados, costo de mano de obra, costo de repuestos, costo total, garantía, fecha de inicio y de vencimiento de la garantía, documento o factura adjunta y observaciones. Origen: `§4`, `§11`.
- **RF-MNT-02**: el tipo de mantenimiento se elige de un catálogo con los 10 valores iniciales de `§4`, que el ADS amplía sin modificar código ("configuración de catálogos"). Origen: `§4`, `§11`.
- **RF-MNT-03**: el sistema distingue mantenimiento preventivo (vinculado a un plan) de correctivo. Cómo se clasifica y si existe un flujo de estados de la orden se define en P11. Origen: título de `§4`.
- **RF-MNT-04**: el sistema valida que la fecha de vencimiento de la garantía no es anterior a la de inicio y que los costos no son negativos. Origen: `§2` Backend, `§13`.
- **RF-MNT-05**: **SUPUESTO (pendiente de confirmar, P12, C19)**: el costo total es igual a mano de obra más repuestos, lo calcula el backend y no se introduce a mano. El tratamiento del IVA depende de P12.
- **RF-MNT-06**: se adjunta al mantenimiento uno o varios documentos o facturas. Formatos, tamaño máximo y retención se definen en P12. Origen: `§4`.
- **RF-MNT-07**: el ADF, el SUP (consulta), la GER (consulta) y el ADS consultan el historial de mantenimientos con filtros por vehículo, tipo, fechas y taller. Origen: `§4`, `§11`.
- **RF-MNT-08**: hay una vista de garantías vigentes, es decir con fecha de vencimiento igual o posterior a hoy en `America/Guayaquil`, y de las próximas a vencer. La antelación de "próxima" depende de P12. Origen: `§4`, `§9`.
- **RF-MNT-09**: el ADF configura planes preventivos por vehículo o por modelo. Cada regla del plan indica el tipo de mantenimiento y su intervalo. La unidad del intervalo (kilómetros, y si procede tiempo u horas) y la precedencia entre plan de vehículo y plan de modelo dependen de P8. Origen: `§4`.
- **RF-MNT-10**: los planes se crean, modifican y desactivan sin tocar código. Un plan modificado no altera los mantenimientos ya registrados. Origen: `§4`, `§17.4`.
- **RF-MNT-11**: el sistema calcula y muestra para cada vehículo y regla de plan el kilometraje restante hasta el siguiente mantenimiento, que es el kilometraje objetivo menos el actual. El kilometraje objetivo es el del último mantenimiento del tipo más el intervalo. El punto de partida cuando no hay mantenimiento previo depende de P41. Origen: `§4`.
- **RF-MNT-12**: el sistema clasifica cada regla de plan de cada vehículo como próxima, pendiente o vencida según umbrales configurables, y genera la alerta correspondiente a través del motor (RF-ALR). La definición de los tres estados depende de P9 [SO]. Origen: `§4`, `§9`, DU-5.
- **RF-MNT-13**: el kilometraje restante y la clasificación se recalculan al confirmarse una lectura de kilometraje y al registrarse o anularse un mantenimiento. Origen: `§4`, `§17.8`.
- **RF-MNT-14**: un mantenimiento no se elimina físicamente. Se anula de forma lógica con motivo, queda visible como anulado y deja de contar para los cálculos. Origen: `§12`.
- **RF-MNT-15**: hay un calendario de mantenimientos (`§14`). Qué fecha se muestra para los planes por kilometraje depende de P37.

#### 2.4 TIR — Llantas
- **RF-TIR-01**: el rol responsable (P24) registra una llanta con marca, modelo, medida, número de serie, vida útil estimada en kilómetros y estado actual. Origen: `§5`.
- **RF-TIR-02**: se instala una llanta en un vehículo y en una posición, con fecha y kilometraje de instalación. El esquema de posiciones depende de P13. Origen: `§5`.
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
- **RF-INS-03**: la inspección permite añadir comentarios y fotografías, y registra fecha y hora, kilometraje y conductor responsable. Fecha y hora y usuario los pone el sistema. Si las fotos son obligatorias depende de P18. Origen: `§6`, `§16` Fase 5.
- **RF-INS-04**: el sistema registra qué usuario realizó la inspección. Origen: `§6` R3.
- **RF-INS-05**: una inspección pasa de borrador a finalizada. Una inspección finalizada no se modifica salvo mediante un procedimiento autorizado (rol por definir en P10 y P26) que deja traza de quién, cuándo, el motivo y los valores anteriores y nuevos [SO]. Origen: `§6` R4, DU-4.
- **RF-INS-06**: el sistema identifica, para cada camión y período semanal, si la inspección está hecha o pendiente, y lo muestra en un listado de pendientes. La definición del período depende de P16 y el sujeto de la obligación de P15 [SO]. Origen: `§6` R1 y R2.
- **RF-INS-07**: una inspección con observaciones críticas genera una alerta del tipo "Defectos críticos detectados". Qué resultado o elemento es crítico depende de P10 [SO]. Origen: `§6` R5, `§9`.
- **RF-INS-08**: una condición crítica de seguridad puede bloquear la asignación del vehículo hasta su revisión y liberación autorizada. Si el bloqueo es automático o lo decide el Supervisor depende de P10 [SO]. Origen: `§6` R6.
- **RF-INS-09**: el SUP revisa las inspecciones, deja constancia de la revisión y libera, si procede, el vehículo bloqueado. La liberación registra quién, cuándo y el motivo. Origen: `§6` R6, `§11`.
- **RF-INS-10**: **SUPUESTO (pendiente de confirmar, P18)**: un cambio de plantilla no altera las inspecciones ya finalizadas, que conservan los elementos con los que se respondieron.
- **RF-INS-11**: el conductor reporta novedades y el SUP las gestiona. La entidad, los datos, los estados y el flujo de las novedades dependen de P21. Origen: `§11`, `§16` Fase 5.
- **RF-INS-12**: el formulario de inspección se completa en un teléfono o una tableta, con captura de foto desde la cámara del dispositivo. El modo sin conexión depende de P18. Origen: `§14`.

#### 2.6 DRV — Conductores y licencias
- **RF-DRV-01**: el ADF registra un conductor con nombres y apellidos, número de identificación, teléfono, correo, fecha de ingreso, estado laboral, número de licencia, tipo de licencia, fecha de emisión, fecha de vencimiento y observaciones. Los tipos de identificación (cédula y otros), los valores de estado laboral y la posibilidad de varias licencias dependen de P19 [R3]. Origen: `§7`, `§11`, DU-2.
- **RF-DRV-02**: el ADF consulta, filtra y modifica conductores. Los datos personales solo los ven los roles autorizados (RNF-08). Origen: `§7`, `§11`.
- **RF-DRV-03**: el tipo de licencia se elige de un catálogo de categorías que mantiene el ADS. Las categorías ANT vigentes y su correspondencia con los vehículos están **a verificar** (P7). Origen: `§7`, DU-2.
- **RF-DRV-04**: el motor de alertas genera alertas de vencimiento de licencia en los intervalos configurados: 6, 3 y 1 mes antes y al vencer, como valores iniciales editables por el ADS. Origen: `§7`, `§9`.
- **RF-DRV-05**: al renovar una licencia, la anterior se conserva en el historial de licencias del conductor, que es consultable. Origen: `§7`.
- **RF-DRV-06**: el conductor puede vincularse a un usuario del sistema con rol Conductor para consultar sus asignaciones e inspeccionar. Si todo conductor es usuario depende de P19 y P48. Origen: `§11`.
- **RF-DRV-07**: un conductor con historial no se elimina físicamente, sino que se desactiva de forma lógica. Origen: `§12`.

#### 2.7 ASG — Asignación y uso
- **RF-ASG-01**: el ADF registra una asignación con vehículo, conductor, fecha y hora de salida y de devolución, kilometraje inicial y final, nivel de combustible inicial y final, motivo, observaciones y responsable de autorización. Origen: `§8`, `§11`.
- **RF-ASG-02**: el SUP autoriza o rechaza la asignación y el sistema registra al autorizador. El flujo completo (solicitud, autorización, entrega y devolución), las asignaciones futuras y si el creador puede autorizar dependen de P20 y P46 [SO]. Origen: `§8`, `§11`.
- **RF-ASG-03**: en la entrega se registran la condición física del vehículo, el kilometraje inicial y el nivel de combustible inicial. La estructura de la condición física depende de P38 y la unidad del combustible de P21. Origen: `§8`.
- **RF-ASG-04**: en la devolución se registra una nueva revisión con novedades, el kilometraje final, el nivel de combustible final y la fecha y hora de devolución. Origen: `§8`.
- **RF-ASG-05**: al crear, autorizar y entregar una asignación, el sistema la rechaza y explica la regla incumplida en estos casos [SO]:
  - (a) el vehículo ya tiene otra asignación activa (RN-22)
  - (b) el conductor tiene una asignación incompatible (RN-23, P20)
  - (c) el vehículo está fuera de servicio (RN-24)
  - (d) el vehículo tiene una inspección crítica pendiente (RN-25, P17)
  - (e) la licencia del conductor está vencida (RN-19)
  - (f) la licencia no corresponde a la categoría del vehículo (RN-20, P7)
  
  Origen: `§7`, `§8`.
- **RF-ASG-06**: las validaciones de RF-ASG-05 se aplican en el backend y resisten la concurrencia: dos operaciones simultáneas no producen dos asignaciones activas del mismo vehículo. Origen: `§8` R1, `§13`, `§17.7`.
- **RF-ASG-07**: el historial de asignaciones se conserva. Una asignación no se borra físicamente; se anula de forma lógica con motivo. Origen: `§8` R6, `§12`.
- **RF-ASG-08**: el ADF, el SUP y el ADS consultan quién tenía asignado un camión en una fecha y hora dadas. Si no había ninguna asignación, el sistema lo indica. Origen: `§8`.
- **RF-ASG-09**: el conductor ve solo sus propias asignaciones (activas e históricas). Origen: `§11`.
- **RF-ASG-10**: el conductor registra la entrega y la devolución de sus asignaciones. Origen: `§11`.
- **RF-ASG-11**: si los kilometrajes de entrega y devolución pasan al historial de kilometraje del vehículo depende de P5 y C21. Origen: `§8`, `§16` Fase 6.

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
  
  En la Fase 4 solo existen las de kilometraje (DU-5). Origen: `§9`.
- **RF-ALR-03**: cada alerta tiene tipo, prioridad, fecha de generación, vehículo o conductor relacionado, descripción, estado, responsable y fecha de resolución. Origen: `§9`.
- **RF-ALR-04**: la prioridad es una de 5: Informativa, Baja, Media, Alta o Crítica. Qué prioridad recibe cada tipo o umbral, y si es configurable, depende de P39. Origen: `§9`.
- **RF-ALR-05**: hay un centro de notificaciones dentro de la aplicación con las alertas visibles para el usuario, filtrables por tipo, prioridad, estado y vehículo o conductor. Qué alertas ve cada rol depende de P23. Origen: `§9`, `§14`.
- **RF-ALR-06**: el motor no crea una segunda alerta abierta para el mismo evento. Qué es el "mismo evento" depende de P40. Origen: `§9`.
- **RF-ALR-07**: una alerta cambia de estado y se resuelve registrando responsable y fecha de resolución. Los estados y si la resolución es automática o manual dependen de P23. Origen: `§9`.
- **RF-ALR-08**: el ADS configura umbrales e intervalos de alerta (mantenimiento, llantas, licencias, documentos y garantías) sin modificar código. Origen: `§11`, `§17.4`.
- **RF-ALR-09**: la entrega de notificaciones admite canales adicionales sin cambiar la lógica de generación. En la primera versión solo hay canal en la aplicación; el envío real por correo depende de P22 y WhatsApp queda para más adelante. Origen: `§9`, `PROJECT.md` Excluido.

#### 2.9 DSH — Dashboard y reportes
- **RF-DSH-01**: el dashboard inicial (Fase 3) muestra indicadores solo de usuarios, vehículos y kilometraje. Cuáles son, en concreto, depende de P33. Origen: DU-6.
- **RF-DSH-02**: el dashboard gerencial muestra los 10 indicadores de `§10`: total, disponibles, asignados, en mantenimiento y fuera de servicio, mantenimientos próximos y vencidos, llantas próximas a reemplazo, inspecciones pendientes y licencias próximas a vencer. Origen: `§10`.
- **RF-DSH-03**: el dashboard gerencial muestra gráficos de costos de mantenimiento por mes, costos por vehículo, historial de mantenimientos, disponibilidad de la flota, vida útil de llantas e incidencias reportadas. La fórmula de disponibilidad depende de P27 y la definición de incidencias de P21. Origen: `§10`.
- **RF-DSH-04**: los indicadores y gráficos se filtran por rango de fechas y por vehículo. Origen: `§10`.
- **RF-DSH-05**: la GER, el ADF y el ADS consultan reportes de costos. Los reportes concretos y el formato de exportación dependen de P27. Origen: `§11`, `§16` Fase 7.
- **RF-DSH-06**: el backend calcula todas las cifras; el frontend no recalcula reglas de negocio. Origen: `§17.6`, `§17.7`.
- **RF-DSH-07**: el estado "suspendido por seguridad" no figura entre los indicadores de `§10`. Si se añade depende de P33 y P27.

#### 2.10 USR — Usuarios, roles y permisos
- **RF-USR-01**: el acceso exige autenticación. El mecanismo, la política de contraseñas, el 2FA y la integración con un directorio corporativo dependen de P25 [R3]. Origen: `§2`, `§13`.
- **RF-USR-02**: el ADS crea, modifica y desactiva usuarios y les asigna rol. Un usuario con historial no se borra físicamente [R3]. Origen: `§11`, `§12`.
- **RF-USR-03**: existen los 5 roles iniciales con los permisos de `§11`. Los permisos no asignados, si los roles son fijos o configurables y si un usuario puede tener varios roles dependen de P24 [R3]. Origen: `§11`.
- **RF-USR-04**: el backend comprueba el permiso en cada operación y por recurso. Una operación no permitida se rechaza aunque se invoque directamente contra la API, sin pasar por la interfaz [R3]. Origen: `§11`.
- **RF-USR-05**: la GER no puede crear, modificar ni anular información operativa. Origen: `§11`.
- **RF-USR-06**: el conductor solo accede a sus asignaciones, sus inspecciones y sus novedades. Origen: `§11`.
- **RF-USR-07**: la sesión caduca por inactividad y el usuario puede cerrarla. Los tiempos dependen de P25 [R3]. Origen: `§13`.
- **RF-USR-08**: la interfaz oculta las opciones no permitidas. Ocultarlas no sustituye a RF-USR-04. Origen: `§11`.

#### 2.11 AUD — Auditoría y trazabilidad
- **RF-AUD-01**: cada operación auditada registra usuario, fecha y hora, tipo de operación, registro afectado, valores anteriores, valores nuevos y dirección IP cuando esté disponible [R3]. Origen: `§12`.
- **RF-AUD-02**: desde la Fase 3 quedan auditadas al menos las operaciones que la especificación exige expresamente que estén autorizadas, sean trazables o no se borren:
  - corrección de kilometraje a la baja (`§3`)
  - modificación de una inspección finalizada (`§6` R4)
  - liberación de un vehículo bloqueado (`§6` R6)
  - anulaciones lógicas (`§12`)
  
  La lista completa de operaciones críticas depende de P26. Origen: `§12`, DU-4.
- **RF-AUD-03**: los mantenimientos, inspecciones, asignaciones y registros de kilometraje no se eliminan físicamente desde la aplicación; se anulan de forma lógica con usuario, fecha y motivo. Quién puede anular cada tipo de registro depende de P47. Origen: `§12`.
- **RF-AUD-04**: ningún rol puede modificar ni borrar registros de auditoría desde la aplicación [R3]. Origen: `§12`, `security-policy.md`.
- **RF-AUD-05**: el ADS consulta la auditoría con filtros por usuario, fechas, tipo de operación y registro afectado (Fase 7). Quién más la consulta y cuánto se retiene depende de P26. Origen: `§11`, DU-4.

#### 2.12 INF — Infraestructura y respaldo
- **RF-INF-01**: el sistema se despliega en la infraestructura de la empresa con Docker Compose. Frontend, backend, base de datos y servicio de tareas programadas van en contenedores independientes. Origen: `§1`, `§2`.
- **RF-INF-02**: los datos de la base de datos y los archivos subidos (fotos y facturas) persisten en volúmenes y sobreviven a la recreación de los contenedores. Origen: `§2`, `§16` Fase 8.
- **RF-INF-03**: la configuración y los secretos se leen de variables de entorno. Solo se versiona un `.env.example` sin valores [R3]. Origen: `§2`, `§13`.
- **RF-INF-04**: existe un procedimiento documentado de respaldo y restauración de la base de datos y de los archivos, probado restaurando un respaldo real. La frecuencia, la retención y el RPO/RTO dependen de P28. Origen: `§2`, `§16` Fase 8.
- **RF-INF-05**: existe documentación de instalación y operación. Origen: `§16` Fase 8.
- **RF-INF-06**: la API REST está documentada. Origen: `§2`.
- **RF-INF-07**: la evolución del esquema se gestiona con migraciones de Django. Origen: `§13`.

#### 2.13 UI — Interfaz transversal
- **RF-UI-01**: menú lateral con acceso a los módulos permitidos para el rol. Origen: `§14`.
- **RF-UI-02**: tablas con filtros, búsqueda y paginación en los listados de cada módulo. Origen: `§2`, `§14`.
- **RF-UI-03**: formularios con validación y mensajes de error comprensibles por campo. Las reglas de negocio las decide el backend (C17). Origen: `§2`, `§14`, `§17.6`.
- **RF-UI-04**: indicadores visuales de estado en vehículos, alertas, llantas, documentos y licencias. Origen: `§14`.
- **RF-UI-05**: historial por vehículo (RF-VEH-04), calendario de mantenimientos (RF-MNT-15) y centro de notificaciones (RF-ALR-05). Origen: `§14`.

### 3. Requerimientos no funcionales

Las cifras marcadas SUPUESTO son propuestas para tener una meta verificable. No son requisitos del usuario hasta que este las confirme.

- **RNF-01 — Autenticación y sesiones [R3]**:
  - Autenticación con librerías estándar del stack.
  - Contraseñas con hash adaptativo (argon2id o bcrypt).
  - Sesiones o tokens con caducidad y rotación.
  - Bloqueo o retardo ante intentos fallidos repetidos.
  - Los parámetros concretos dependen de P25.
  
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
  - Cifrado en tránsito (TLS) dentro de la red de la empresa y, cuando aplique, en reposo.
  - Retención definida.
  - Aplicabilidad y obligaciones de la Ley Orgánica de Protección de Datos Personales de Ecuador **a verificar** (P32).
  
  Origen: `security-policy.md`, `ROADMAP.md` Riesgos.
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
  - La frecuencia, la retención, el RPO/RTO y una copia fuera del servidor dependen de P28.
  
  Origen: `§2`, `§16` Fase 8.
- **RNF-12 — Usabilidad en tableta y teléfono**:
  - Las pantallas de inspección, entrega, devolución y novedades se completan en un teléfono de gama media y en una tableta, en vertical, sin desplazamiento horizontal.
  - Controles táctiles de tamaño suficiente y contraste legible al aire libre.
  - Captura de foto con la cámara del dispositivo.
  - Un borrador de inspección no se pierde si se interrumpe la conexión. El modo sin conexión completo depende de P18.
  
  Origen: `§14`.
- **RNF-13 — Accesibilidad**: **SUPUESTO (pendiente de confirmar, P42)**: WCAG 2.1 nivel AA como referencia. Origen: `§14`, sin nivel explícito.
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
- **RNF-18 — Compatibilidad de navegadores**: **SUPUESTO (pendiente de confirmar, P28)**: últimas dos versiones de Chrome, Edge y Firefox en escritorio, y Chrome en Android y Safari en iOS en móvil.

### 4. Reglas de negocio

Las reglas **[SO]** afectan a la seguridad operativa. "Abierta" significa que el texto de origen no basta para implementarla sin la respuesta indicada.

| ID | Regla | Origen | SO | Depende de |
|---|---|---|---|---|
| RN-01 | No se registra un kilometraje inferior al último confirmado, salvo mediante el procedimiento de RN-02 | `§3` | [SO] | P5 (qué es "confirmado") |
| RN-02 | La corrección a la baja del kilometraje requiere autorización de un rol habilitado y queda auditada con valores anterior y nuevo y motivo | `§3`, `§12` | [SO] | P5 (quién autoriza), P46 |
| RN-03 | El vehículo está en uno y solo uno de los 5 estados de `§3` | `§3` | [SO] | P4 (transiciones) |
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
| RN-15 | Se registra quién realizó cada inspección | `§6` R3 | | P48 |
| RN-16 | Una inspección finalizada no se modifica sin autorización y trazabilidad | `§6` R4 | [SO] | P26, P46 |
| RN-17 | Las observaciones críticas de una inspección generan alertas | `§6` R5 | [SO] | P10 |
| RN-18 | Una condición crítica de seguridad debe poder bloquear la asignación del vehículo hasta su revisión y liberación autorizada | `§6` R6 | [SO] | P10, P17 |
| RN-19 | No se asigna un camión a un conductor con licencia vencida | `§7`, `§8` R5 | [SO] | P44 (vencimiento durante la asignación) |
| RN-20 | No se asigna un camión a un conductor sin la categoría de licencia correspondiente al vehículo | `§7` | [SO] | P7 |
| RN-21 | Se alerta del vencimiento de licencias en intervalos configurables (6, 3 y 1 mes antes y al vencer, como valores iniciales) | `§7` | [SO] | P40 |
| RN-22 | Un camión no puede tener dos asignaciones activas simultáneas | `§8` R1 | [SO] | P20 (qué es "activa") |
| RN-23 | Un conductor no puede tener asignaciones incompatibles | `§8` R2 | [SO] | P20 (abierta: sin definición) |
| RN-24 | No se asigna un camión fuera de servicio | `§8` R3 | [SO] | — |
| RN-25 | No se asigna un camión con inspección crítica pendiente | `§8` R4 | [SO] | P17 (abierta: significado) |
| RN-26 | Las asignaciones conservan su historial | `§8` R6 | | — |
| RN-27 | En la entrega se registran la condición física y el kilometraje; en la devolución, una nueva revisión y las novedades | `§8` | [SO] | P38 |
| RN-28 | La asignación tiene un responsable de autorización; el Supervisor autoriza asignaciones | `§8`, `§11` | [SO] | P20, P46 |
| RN-29 | La liberación de un vehículo bloqueado la autoriza el Supervisor | `§6` R6, `§11` | [SO] | P46 |
| RN-30 | No se generan alertas duplicadas para el mismo evento | `§9` | | P40 |
| RN-31 | Los permisos se verifican en el backend, no solo ocultando opciones | `§11` | | — |
| RN-32 | La Gerencia no modifica información operativa | `§11` | | — |
| RN-33 | El conductor consulta solo sus asignaciones | `§11` | | P24 |
| RN-34 | Las operaciones críticas quedan auditadas | `§12` | | P26 |
| RN-35 | Mantenimientos, inspecciones, asignaciones y registros de kilometraje no se eliminan físicamente: anulación lógica con historial | `§12` | | P47 |
| RN-36 | El backend es la fuente de verdad; no se duplica lógica entre frontend y backend | `§17.6`, `§17.7` | | — |
| RN-37 | La integridad de la información es prioritaria: validación en la aplicación y en la base de datos, y transacciones | `§2`, `§13`, `§17.8` | | — |
| RN-38 | Se controla la documentación legal del vehículo (matrícula, revisión técnica vehicular y seguro obligatorio) y su vencimiento, con alerta "Documentación pendiente" | DU-1, `§9` | [SO] | P29, P30, P31 |
| RN-39 | Fechas y vencimientos se evalúan en `America/Guayaquil`; los importes van en USD | DU-2 | | P12 (IVA) |
| RN-40 | Las plantillas de inspección, los planes de mantenimiento y los umbrales de alerta se configuran sin modificar código | `§4`, `§6`, `§17.4` | | — |

**Reglas que NO existen hasta que el usuario decida**. No se implementan ni como bloqueo ni como permiso por defecto, por `§17.1`. Todas son [SO]:
- Si "En mantenimiento" o "Suspendido por seguridad" impiden asignar (P3). Nótese que "Suspendido por seguridad" sugiere que sí, pero la especificación no lo dice.
- Si un mantenimiento vencido impide asignar (P9).
- Si un documento legal vencido impide asignar (P31).
- Si una llanta que alcanzó su límite estimado impide asignar o pone el vehículo en otro estado (P14).
- Si la falta de la inspección semanal impide asignar (P17).
- Si un conductor con estado laboral distinto de "activo" puede recibir asignaciones (P19).
- Qué ocurre con una asignación activa cuando la licencia vence durante su transcurso (P44).
- Si el bloqueo por condición crítica es automático o manual (P10).
- Qué combinación de asignaciones es "incompatible" para un conductor (P20).

La fase que necesita cada regla (sobre todo la Fase 6, de asignaciones) no se inicia sin la respuesta. Tampoco se implementa un "permitir" por defecto presentado como regla aprobada.

### 5. Casos de uso por rol

Precondición común a todos los casos: el usuario está autenticado (RF-USR-01) y su rol tiene el permiso, que el backend comprueba (RN-31). Flujo alternativo común (FA-0): si el rol no tiene permiso, el sistema rechaza la operación sin efectos y lo indica. Los casos marcados con P-N tienen pasos que dependen de esa pregunta.

#### 5.1 Administrador del sistema (ADS)

**UC-ADS-01 — Gestionar usuarios y roles** (`§11`) [R3]
- Actor: ADS.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADS crea un usuario con sus datos y su rol.
  2. El sistema valida que el identificador del usuario es único.
  3. El sistema guarda el usuario y lo audita.
  4. El usuario puede autenticarse.
- Flujos alternativos:
  - A1: el identificador ya existe y el sistema lo rechaza.
  - A2: el ADS desactiva un usuario. Sus sesiones dejan de ser válidas y su historial se conserva.
  - A3: el ADS cambia el rol de un usuario y el cambio queda auditado.
- Reglas: RN-31, RN-34, P24, P25, P26.

**UC-ADS-02 — Configurar catálogos** (`§11`)
- Actor: ADS.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADS mantiene los catálogos: tipos de mantenimiento, categorías de licencia, tipos de combustible y, cuando se definan, posiciones de llanta y tipos de documento.
  2. El ADS crea o desactiva valores.
  3. El sistema guarda los cambios.
- Flujos alternativos:
  - A1: el ADS intenta eliminar un valor en uso. El sistema lo impide y ofrece desactivarlo; los registros históricos conservan el valor.
- Reglas: RN-35, RN-37, RN-40.

**UC-ADS-03 — Configurar alertas** (`§11`)
- Actor: ADS.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADS edita los umbrales e intervalos: porcentajes de llantas, intervalos de licencias, antelación de documentos y garantías, umbrales de mantenimiento y, si P39 lo permite, la prioridad por tipo.
  2. El sistema valida los valores. Por ejemplo, porcentajes entre 1 y 100 y, en las licencias, intervalos distintos entre sí.
  3. El sistema guarda los cambios y los aplica en la siguiente evaluación.
- Flujos alternativos:
  - A1: valor fuera de rango; el sistema lo rechaza indicando el rango.
- Reglas: RN-05, RN-09, RN-21, RN-40, P23, P39.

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
  1. El ADF introduce los datos de RF-VEH-01.
  2. El sistema valida los obligatorios y la unicidad (SUP-01).
  3. El sistema crea el vehículo con su estado inicial (P4) y su primer registro de kilometraje.
- Flujos alternativos:
  - A1: placa o código repetidos. El sistema rechaza el alta.
  - A2: falta un dato obligatorio. El sistema lo rechaza indicando cuál.
- Reglas: RN-03, RN-37, P4, P35.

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
- Reglas: RN-01, RN-06, P5.

**UC-ADF-03 — Solicitar una corrección de kilometraje a la baja** (`§3`)
- Actor: ADF (solicita); rol autorizador según P5 (aprueba).
- Precondiciones: existe un registro confirmado que se considera erróneo.
- Flujo principal:
  1. El ADF solicita la corrección con el valor y el motivo.
  2. El autorizador la aprueba.
  3. El sistema aplica el nuevo valor, conserva el registro anterior marcado como corregido, audita la operación y recalcula.
- Flujos alternativos:
  - A1: el autorizador rechaza la solicitud. No hay cambios y la decisión queda registrada.
  - A2: el solicitante intenta autorizar su propia solicitud. El resultado depende de P46.
- Reglas: RN-01, RN-02, RN-34, P5, P46.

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
  - A1: el kilometraje del mantenimiento es superior al actual del vehículo. Si actualiza el kilometraje o se rechaza depende de P5.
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
  1. El ADF registra al conductor con su licencia.
  2. Cuando la licencia se renueva, el ADF registra la nueva.
  3. El sistema conserva la anterior en el historial y reevalúa las alertas.
- Flujos alternativos:
  - A1: identificación repetida. El sistema la rechaza.
  - A2: fecha de vencimiento anterior a la de emisión. El sistema la rechaza.
- Reglas: RN-19, RN-20, RN-21, P7, P19, P32.

**UC-ADF-08 — Crear una asignación** (`§8`) [SO]
- Actor: ADF.
- Precondiciones: el vehículo y el conductor existen.
- Flujo principal:
  1. El ADF indica vehículo, conductor, salida prevista y motivo.
  2. El sistema valida RN-19, RN-20, RN-22, RN-23, RN-24 y RN-25.
  3. La asignación queda pendiente de autorización (UC-SUP-01).
- Flujos alternativos:
  - A1: no se cumple alguna regla. El sistema rechaza la asignación nombrando cada regla incumplida.
  - A2: la asignación tiene fecha futura. Se admite o no según P20.
- Reglas: RN-19 a RN-28, P3, P9, P17, P20, P31.

**UC-ADF-09 — Gestionar la documentación legal del vehículo** (DU-1)
- Actor: ADF, según SUP-03 (P24).
- Precondiciones: el vehículo existe.
- Flujo principal:
  1. El ADF registra o renueva un documento con su vencimiento.
  2. El sistema actualiza su estado y reevalúa la alerta.
- Flujos alternativos:
  - A1: vencimiento anterior a la emisión. El sistema lo rechaza.
- Reglas: RN-38, P29, P30, P31.

**UC-ADF-10 — Consultar costos y garantías** (`§4`, `§11`)
- Actor: ADF.
- Precondiciones: ninguna adicional.
- Flujo principal:
  1. El ADF filtra los mantenimientos por vehículo y fechas.
  2. El sistema muestra los costos totales y las garantías vigentes.
- Reglas: RN-39, P12.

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
  - A3: el SUP es también quien la creó. El resultado depende de P46.
- Reglas: RN-22 a RN-28, P20, P46.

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
- Reglas: RN-18, RN-29, RN-34, P10, P36.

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
- Precondiciones: hay una plantilla publicada y el vehículo le corresponde según P15.
- Flujo principal:
  1. El conductor abre la inspección pendiente en el teléfono o la tableta.
  2. Responde cada elemento con uno de los 4 resultados y añade comentarios y fotos.
  3. Introduce el kilometraje.
  4. Finaliza la inspección.
  5. El sistema registra usuario, fecha y hora, la marca como finalizada y la quita de pendientes.
- Flujos alternativos:
  - A1: hay un resultado crítico (P10). El sistema genera la alerta de defecto crítico y, según P10, bloquea el vehículo o lo pone a disposición del SUP.
  - A2: se pierde la conexión. El borrador se conserva (RNF-12; offline completo según P18).
  - A3: el kilometraje es inferior al último confirmado. Se aplica RN-01 (P5).
  - A4: el conductor intenta editar la inspección después de finalizarla. El sistema lo impide (RN-16).
- Reglas: RN-13 a RN-18, P10, P15, P16, P18.

**UC-CON-03 — Registrar la entrega (recibir el vehículo)** (`§8`, `§11`) [SO]
- Actor: CON.
- Precondiciones: hay una asignación autorizada del conductor.
- Flujo principal:
  1. El conductor registra la condición física (P38), el kilometraje inicial y el combustible inicial.
  2. El sistema revalida las reglas.
  3. La asignación pasa a activa y el vehículo a "Asignado" (P4).
- Flujos alternativos:
  - A1: la regla ya no se cumple, por ejemplo porque la licencia venció. El sistema impide la entrega.
  - A2: el kilometraje inicial difiere del último confirmado. El tratamiento depende de P5.
- Reglas: RN-19 a RN-27, P5, P38.

**UC-CON-04 — Registrar la devolución** (`§8`, `§11`)
- Actor: CON.
- Precondiciones: hay una asignación activa del conductor.
- Flujo principal:
  1. El conductor registra la revisión de devolución, las novedades, el kilometraje final y el combustible final.
  2. El sistema cierra la asignación y libera el vehículo según P4.
- Flujos alternativos:
  - A1: kilometraje final menor que el inicial. El sistema lo rechaza (RN-01).
  - A2: se informa una novedad crítica. Se genera la alerta (P10, P21).
  - A3: el conductor no puede registrar la devolución. Quién la registra depende de P45.
- Reglas: RN-01, RN-26, RN-27, P21, P45.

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
| C1 | La auditoría está en la Fase 7, pero la Fase 3 (corrección de kilometraje auditada) y la Fase 5 (modificación de inspecciones con trazabilidad) la necesitan antes | `§3`, `§6`, `§16` | **RESUELTO** (DU-4, opción B) | Auditoría mínima en la Fase 3; consulta y retención en la Fase 7. Sigue abierta P26 (qué operaciones), necesaria antes de la Fase 3 |
| C2 | Las alertas por kilometraje están en la Fase 4 y el motor de alertas en la Fase 7 | `§16` | **RESUELTO** (DU-5, opción B) | Núcleo del motor en la Fase 4. Sigue abierta P23 (estados, responsable, frecuencia), necesaria antes de la Fase 4 |
| C3 | Hay un dashboard inicial en la Fase 3 y uno gerencial en la Fase 7 sin delimitar | `§16` | **RESUELTO en parte** (DU-6, opción A) | Falta P33: qué indicadores concretos lleva el inicial |
| C4 | La `§1` pide un único asistente que haga de arquitecto y desarrollador; el proyecto se construye con la fábrica de agentes | `§1`, `CLAUDE.md` | **PENDIENTE** | El usuario debe confirmar que la fábrica sustituye a ese método. Es necesario para cerrar MILESTONE-01 |
| C5 | La visión dice "camiones que operan dentro de una planta industrial", pero los camiones también circulan por vías públicas | `§1`, `PROJECT.md` Visión, DU-1 | ABIERTO (menor) | Matizar la visión en `PROJECT.md` con aprobación del usuario. No cambia requisitos |
| C6 | La inspección la hace "cada conductor" una vez por semana, pero la regla 1 dice "cada camión" | `§6` | ABIERTO | P15 |
| C7 | La `§7` prohíbe asignar con licencia vencida **o sin la categoría**; la `§8` R5 solo menciona la licencia vencida. Además, el vehículo no tiene un campo de categoría exigida (`§3`) | `§3`, `§7`, `§8` | ABIERTO | Se aplican ambas reglas (la más estricta: RN-19 y RN-20). Falta definir cómo se sabe qué categoría exige cada vehículo (P7). Afecta a TASK-004 |
| C8 | El estado "Asignado" (`§3`) y la existencia de una asignación activa (`§8`) son dos fuentes de verdad que pueden contradecirse | `§3`, `§8`, `§17.7` | ABIERTO | P4. Recomendación: que "Asignado" se derive de la asignación activa y no se edite a mano |
| C9 | El estado "En mantenimiento" no tiene un hecho que lo sostenga: el mantenimiento solo tiene "fecha de realización", sin inicio ni fin | `§3`, `§4` | ABIERTO | P4 y P11 |
| C10 | "Cambio de llantas" es a la vez un tipo de mantenimiento (`§4`) y un movimiento del módulo de llantas (`§5`): riesgo de doble registro y de cifras distintas | `§4`, `§5` | ABIERTO | P13. Recomendación: un único registro de origen enlazado desde ambos módulos (lo diseña software-architect) |
| C11 | La `§4` pide alertas de mantenimiento "próximo, pendiente y vencido"; la `§9` y la `§10` solo nombran "próximos" y "vencidos" | `§4`, `§9`, `§10` | ABIERTO | P9 |
| C12 | "Vehículos fuera de servicio" figura como tipo de alerta, pero es un estado, no un evento: no está claro cuándo se genera ni cuándo se resuelve | `§9` | ABIERTO | P23 |
| C13 | El resultado de elemento se llama "Observación", y la regla 5 dice que "las observaciones críticas generan alertas": puede leerse como que todo resultado "Observación" es crítico | `§6` | ABIERTO | P10 |
| C14 | El ADS tiene "acceso completo", lo que le permitiría solicitar y autorizar su propia corrección de kilometraje, asignación o liberación. Choca con el objetivo de control de `§6` R4 y R6 y de `§3` ("autorizado y auditado") | `§3`, `§6`, `§11` | ABIERTO | P46 |
| C15 | "Novedades" (roles, `§8`, Fase 5) e "Incidencias reportadas" (gráfico de `§10`) se usan sin que ningún módulo las defina; tampoco se registran accidentes, pese a que el objetivo es prevenirlos (`§1`) | `§1`, `§8`, `§10`, `§11`, `§16` | ABIERTO | P21 |
| C16 | Ningún rol tiene asignadas la gestión de llantas, la edición de la plantilla de inspección, el registro de kilometraje, la documentación legal ni la autorización de la corrección de kilometraje | `§11` | ABIERTO | P24 (SUP-03 propone un reparto provisional) |
| C17 | La `§2` pide formularios con validaciones en el frontend; la `§17.6` pide no duplicar lógica entre frontend y backend | `§2`, `§17.6` | ABIERTO (técnico) | No es decisión de negocio: lo resuelve software-architect en TASK-001. Recomendación: el backend es la única autoridad de las reglas, y el frontend solo valida formato y obligatoriedad o muestra los errores del backend |
| C18 | El calendario de mantenimientos (`§14`) necesita fechas, pero todos los planes de ejemplo son por kilometraje | `§4`, `§14` | ABIERTO | P37 y P8 |
| C19 | El "costo total" es un campo más, junto a mano de obra y repuestos: puede introducirse un total que no cuadre. Además, no se dice si los importes llevan IVA (DU-2) | `§4`, DU-2 | ABIERTO | P12; SUP-02 |
| C20 | La documentación legal del vehículo entra al alcance (DU-1), pero no está asignada a ninguna fase del `ROADMAP.md` | DU-1, `ROADMAP.md` | ABIERTO | P34 (cambio de roadmap: aprobación del usuario) |
| C21 | El kilometraje se captura en cuatro sitios: registro manual (`§3`, Fase 3), entrega y devolución (`§8`, Fase 6, "Registro de kilometraje"), inspección (`§6`) y mantenimiento (`§4`). No se dice cuáles actualizan el kilometraje confirmado ni qué pasa si discrepan | `§3`, `§4`, `§6`, `§8`, `§16` | ABIERTO | P5 |
| C22 | La garantía tiene tres campos ("garantía del trabajo", inicio y vencimiento): no está claro si el primero es una descripción, una duración o un sí/no, ni si la garantía puede ser por kilometraje | `§4` | ABIERTO (menor) | P12 |
| C23 | El estado "Suspendido por seguridad" (`§3`) y el bloqueo de asignación por condición crítica (`§6` R6) pueden ser el mismo mecanismo o dos distintos, y no se dice quién pone ni quita ese estado | `§3`, `§6`, `§11` | ABIERTO | P4, P10 y P3 |
| C24 | La Fase 3 pide un "CRUD de vehículos", es decir con borrado, pero la `§12` prohíbe eliminar información histórica | `§12`, `§16` | ABIERTO (menor) | Se resuelve con RF-VEH-11 (baja lógica). Confirmar en P35 las condiciones de baja |

### 7. Requerimientos faltantes y preguntas al usuario

**Estado de P1**: respondida en parte por DU-1 (vías públicas y documentación legal dentro del alcance). El detalle pendiente pasa a P29, P30, P31 y P34. Las preguntas P2 a P28 conservan su número. Las nuevas empiezan en P29.

**Prioridad**:
- **BLOQUEA-INICIO**: hace falta para cerrar la Fase 1 (modelo de TASK-004 y arquitectura de TASK-001) o para iniciar las Fases 2 y 3.
- **FASE-N**: puede esperar, pero debe estar respondida antes de crear las tareas de la fase N. TASK-004 puede modelar esa parte como provisional.

#### 7.1 Bloquean el inicio del desarrollo (por orden de urgencia)

1. **P5 — Kilometraje "confirmado", fuentes y corrección** (VEH) [SO] · BLOQUEA-INICIO (Fase 3, TASK-004)
   - Por qué importa: es la base de mantenimiento, llantas y asignaciones, y RN-01 lo prohíbe todo "salvo" un procedimiento que nadie ha definido. Además, hay cuatro sitios donde se captura el kilometraje (C21).
   - Opciones:
     - (a) Solo el registro manual confirma; entrega, devolución, inspección y mantenimiento solo informan.
     - (b) Todas las capturas confirman automáticamente si no son inferiores al último valor.
     - (c) Toda captura queda "por confirmar" hasta que un rol la valida.
   - Recomendación: (b), con rechazo de valores inferiores en cualquier fuente. La corrección a la baja la solicita el ADF y la autoriza un rol distinto del solicitante (SUP o ADS), con motivo obligatorio y auditoría. Falta también decidir si se admite una lectura igual a la anterior (recomiendo que sí) y si hay un salto máximo que exija confirmación (recomiendo un umbral configurable, sin valor por defecto hasta que el usuario lo dé).
2. **P4 — Estados del vehículo: transiciones, responsables y automatismos** (VEH) [SO] · BLOQUEA-INICIO (Fase 3, TASK-004)
   - Por qué importa: los 5 estados se crean en la Fase 3, y "Asignado", "En mantenimiento" y "Suspendido por seguridad" chocan con otros módulos (C8, C9 y C23).
   - Opciones:
     - (a) Todos manuales.
     - (b) "Asignado" derivado de la asignación activa y el resto manuales con motivo.
     - (c) Derivar también "En mantenimiento" (orden abierta) y "Suspendido por seguridad" (bloqueo crítico).
   - Recomendación: (b) en la Fase 3, revisable en las Fases 4 a 6. "Fuera de servicio" y "Suspendido por seguridad" solo los ponen y los quitan el ADF y el SUP, con motivo. Quitar "Suspendido por seguridad" equivale a la liberación del SUP (RN-29).
3. **P46 — Separación de funciones** (USR) [SO][R3] · BLOQUEA-INICIO (Fase 3)
   - Por qué importa: sin esta regla, una misma persona puede solicitar y autorizar la corrección de kilometraje, la asignación o la liberación de un vehículo, lo que anula el control (C14).
   - Opciones:
     - (a) Sin restricción.
     - (b) Quien solicita nunca autoriza la misma operación, incluido el ADS.
     - (c) Como (b), pero el ADS puede saltarse la regla dejando un motivo auditado.
   - Recomendación: (b) para la corrección de kilometraje, la autorización de asignaciones y la liberación de vehículos.
4. **P24 — Roles fijos o configurables, roles múltiples y funciones sin rol** (USR) [R3] · BLOQUEA-INICIO (Fase 3, TASK-004)
   - Por qué importa: el RBAC se construye en la Fase 3 y la `§11` deja sin dueño varias funciones (C16).
   - Opciones:
     - (a) Los 5 roles fijos, un rol por usuario.
     - (b) Roles fijos y varios roles por usuario.
     - (c) Roles y permisos configurables por el ADS.
   - Recomendación: (b) para la primera versión. Por ejemplo, un supervisor que también conduce. Reparto provisional de las funciones sin dueño en SUP-03, que el usuario debe confirmar.
5. **P25 — Autenticación, contraseñas, 2FA, directorio corporativo, acceso de red y HTTPS** (USR/INF) [R3] · BLOQUEA-INICIO (Fases 2 y 3)
   - Por qué importa: es R3 y condiciona la infraestructura de la Fase 2 (certificados, exposición) y la de la Fase 3.
   - Opciones:
     - (a) Usuarios locales con contraseña.
     - (b) Usuarios locales con 2FA opcional u obligatorio por rol.
     - (c) Integración con el directorio corporativo (LDAP o Active Directory).
     - Acceso: solo desde la red interna, o también desde fuera mediante VPN o publicación.
   - Recomendación: (a) con política de contraseñas robusta, 2FA obligatorio para ADS y opcional para el resto, solo red interna y HTTPS con certificado interno. Si existe directorio corporativo, decidirlo ahora porque cambia el modelo de usuarios.
6. **P26 — Operaciones críticas auditadas (lista), retención y consulta** (AUD) [R3] · BLOQUEA-INICIO (Fase 3, por DU-4)
   - Por qué importa: DU-4 exige auditar desde la Fase 3 y la `§12` no da la lista.
   - Opciones:
     - (a) Solo las que la especificación nombra (RF-AUD-02).
     - (b) (a) más todo alta, modificación y anulación de los módulos de la Fase 3 (usuarios, roles, vehículos, kilometraje) y todo cambio de configuración.
     - (c) Auditar toda escritura.
   - Recomendación: (b) en la Fase 3, ampliada en cada fase a sus módulos. La retención se decide en la Fase 7 (sugiero no menos que la retención legal de los registros de flota, **a verificar**).
7. **P2 — Alcance y volumen** (transversal) · BLOQUEA-INICIO (TASK-001, TASK-004, Fase 2)
   - Por qué importa: el alcance y el volumen deciden el modelo (otros tipos de equipo, varias plantas) y el dimensionamiento.
   - Pregunta: ¿solo camiones, o también remolques, montacargas u otros equipos? ¿Una planta o varias? ¿Cuántos vehículos, conductores y usuarios simultáneos, hoy y dentro de 5 años?
   - Opciones:
     - (a) Solo camiones y una planta.
     - (b) Varios tipos de vehículo y una planta.
     - (c) Varias plantas.
   - Recomendación: (b) si existe la mínima probabilidad de otros equipos: un tipo de vehículo configurable cuesta poco ahora y mucho después. Varias plantas solo si ya es real.
8. **P28 — Servidor, respaldos, RPO/RTO, carga inicial, idioma y navegadores** (INF) · BLOQUEA-INICIO (Fase 2)
   - Por qué importa: la Fase 2 configura Docker sobre ese servidor, y la Fase 8 debe probar la restauración.
   - Opciones de respaldo:
     - (a) Diario con retención de 30 días en otro equipo.
     - (b) Varias veces al día.
     - (c) Según la política de TI de la empresa.
   - Recomendación: (c) si existe; si no, (a) con una copia fuera del servidor y RPO de 24 h, como mínimo provisional. Confirmar también si existe una carga inicial desde hojas de cálculo, porque no está en ninguna fase.
9. **P33 — Indicadores concretos del dashboard inicial** (DSH) · BLOQUEA-INICIO (Fase 3, por DU-6)
   - Por qué importa: el criterio de salida de MILESTONE-03 exige el dashboard inicial y DU-6 no fija su contenido.
   - Opciones: un subconjunto de
     - (a) total de vehículos por estado (los 5)
     - (b) usuarios activos por rol
     - (c) vehículos sin lectura de kilometraje en N días (N configurable)
     - (d) kilometraje recorrido por vehículo en el período
   - Recomendación: (a) y (c). El usuario fija N, sin valor por defecto.
10. **P32 — Datos personales: Ley Orgánica de Protección de Datos Personales de Ecuador** (DRV/USR/AUD) [R3] · BLOQUEA-INICIO (Fase 3: usuarios e IP; Fase 5: conductores)
    - Por qué importa: el texto vigente, sus obligaciones (base legal, información al titular, derechos, retención, responsable o delegado) y su aplicabilidad están **a verificar**. Esta tarea no afirma ninguna.
    - Opciones:
      - (a) El área legal o el delegado de datos de la empresa define los requisitos.
      - (b) El equipo aplica por defecto minimización, acceso por rol, retención limitada y no registro en logs, y el área legal lo revisa.
    - Recomendación: (b) ya, más (a) antes de la Fase 5.
11. **C4 — Método de trabajo** (proceso) · BLOQUEA-INICIO (cierre de MILESTONE-01)
    - Pregunta: confirmar que la fábrica de agentes sustituye al "único asistente" de la `§1`.
    - Opciones: (a) sí; (b) no.
    - Recomendación: (a).
12. **P6 — Horómetro** (VEH) · BLOQUEA-INICIO (TASK-004, Fase 3)
    - Por qué importa: los camiones que operan dentro de la planta suelen trabajar con el motor en marcha sin recorrer kilómetros. Si hace falta, afecta a los planes (P8) y al modelo del vehículo.
    - Opciones: (a) no; (b) sí, como lectura paralela al kilometraje; (c) solo en algunos tipos de vehículo.
    - Recomendación: preguntarlo a mantenimiento de la planta. Si duda, (b), porque es opcional por vehículo y reversible.
13. **P35 — Identificadores, obligatoriedad y baja del vehículo** (VEH) · BLOQUEA-INICIO (Fase 3, TASK-004)
    - Pregunta: ¿son únicos el código interno, la placa, el chasis y el motor? ¿Qué datos son obligatorios? ¿En qué unidad va la capacidad de carga (kg o t)? ¿Cómo se da de baja un vehículo vendido o siniestrado (C24)?
    - Opciones: (a) los cuatro identificadores únicos y obligatorios; (b) solo código y placa únicos.
    - Recomendación: (a) para código, placa y chasis, y motor único pero editable (los motores se reemplazan). Capacidad en kg. Baja lógica con motivo y fecha.
14. **P48 — Dispositivos compartidos** (USR/INS) [R3] · BLOQUEA-INICIO (Fase 3, condiciona P25)
    - Pregunta: ¿cada conductor usa su propio teléfono, o hay tabletas de planta compartidas?
    - Por qué importa: de ello depende cómo se garantiza "quién realizó la inspección" (RN-15).
    - Opciones: (a) dispositivo personal; (b) tableta compartida con inicio de sesión por persona y caducidad corta; (c) tableta compartida con identificación por PIN.
    - Recomendación: (b).
15. **P34 — Fase de la documentación legal** (DOC) · BLOQUEA-INICIO (`ROADMAP.md`, requiere `CHANGE:roadmap-*`)
    - Por qué importa: la documentación legal no está asignada a ninguna fase (C20).
    - Opciones: (a) Fase 3, con vehículos; (b) Fase 4, con el núcleo de alertas; (c) Fase 7, con el resto de alertas.
    - Recomendación: (b). Necesita el motor de alertas, y debe existir antes de la Fase 6 si P31 resulta en bloqueo.
16. **P47 — Quién anula cada tipo de registro** (AUD) · BLOQUEA-INICIO (Fase 3, para el kilometraje)
    - Opciones: (a) el dueño del registro; (b) solo ADF o SUP con motivo; (c) solo el ADS.
    - Recomendación: (b), con motivo obligatorio y auditado. El kilometraje va siempre por la corrección de RN-02, nunca por anulación directa.
17. **P7 — Correspondencia entre categoría de licencia y vehículo** (DRV/VEH) [SO] · recomendado antes de la Fase 3 (afecta al modelo del vehículo); obligatorio antes de la Fase 5
    - Por qué importa: las categorías ANT vigentes y cuáles habilitan a conducir camiones están **a verificar**.
    - Opciones: (a) el vehículo guarda la categoría mínima exigida; (b) un tipo de vehículo guarda la lista de categorías válidas; (c) lo decide el ADF en cada asignación.
    - Recomendación: (b). Nunca (c) para una regla [SO]. El usuario debe aportar la tabla de correspondencias vigente.

#### 7.2 Pueden esperar a su fase (agrupadas por módulo)

**Documentación legal (DOC)**: antes de la fase que fije P34.
- **P29 — Denominación vigente del seguro obligatorio** · FASE (P34)
  - Por qué importa: según el conocimiento del analista, el SOAT se sustituyó en 2015 por el SPPAT, que se paga con la matrícula. Esto está **a verificar** y no se afirma.
  - Opciones:
    - (a) Registrar el SPPAT como documento propio.
    - (b) Considerarlo incluido en la matrícula.
    - (c) Otra denominación vigente.
  - Recomendación: que el usuario la confirme con su área legal. Mientras tanto, la interfaz usa "seguro obligatorio".
- **P30 — Campos, antelación, adjuntos, historial y otros documentos** · FASE (P34)
  - Opciones de campos:
    - (a) Número, emisión, vencimiento y adjunto.
    - (b) (a) más entidad emisora y costo.
  - Opciones de otros documentos: los permisos de operación para transporte de carga u otros que exija la normativa, **a verificar**.
  - Recomendación: (a) con historial de renovaciones (SUP-05) y una antelación configurable por tipo de documento, sin valor por defecto hasta que el usuario lo dé. Los documentos adicionales, como catálogo ampliable.
- **P31 — ¿Un documento legal vencido bloquea la asignación?** [SO] · FASE 6 (y antes de P34 si se elige bloqueo)
  - Opciones:
    - (a) Bloquea siempre.
    - (b) Solo alerta.
    - (c) Bloquea según el tipo de documento.
  - Recomendación: la decide el usuario. Señalo que circular por vía pública sin matrícula, revisión técnica o seguro vigente puede tener consecuencias legales, **a verificar**.

**Vehículos (VEH)**
- **P3 — ¿Qué estados permiten asignar?** [SO] · FASE 6
  - Opciones:
    - (a) Solo "Disponible".
    - (b) "Disponible" y "En mantenimiento", si el mantenimiento no impide el uso.
    - (c) Todo salvo "Fuera de servicio", que es lo único que dice `§8`.
  - Recomendación: (a).

**Mantenimiento (MNT)**: FASE 4.
- **P8 — Unidad de los planes y precedencia**
  - Opciones de unidad: (a) solo km; (b) km o tiempo, lo que ocurra primero; (c) km, tiempo u horas.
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
- **P12 — Garantía, IVA y adjuntos**
  - Opciones de garantía: por fecha, por kilometraje o por ambos.
  - IVA: subtotal + IVA desglosado, o importes con IVA incluido.
  - Recomendación: garantía por fecha y, opcionalmente, por km. Subtotal e IVA desglosados, con la tarifa de IVA configurable, sin fijar el porcentaje vigente (**a verificar**). Adjuntos en PDF, JPG o PNG con un tamaño máximo configurable.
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
- **P49 — Valores reales de los planes**
  - Por qué importa: los ejemplos no son definitivos (`§17.3`).
  - Opciones: (a) el usuario los carga desde la configuración; (b) el usuario entrega una tabla para la carga inicial.
  - Recomendación: (a) o (b), sin valores de ejemplo precargados.

**Llantas (TIR)**: FASE 4.
- **P13 — Posiciones, repuesto y bodega**
  - Opciones: (a) posiciones libres en texto; (b) esquema de posiciones por configuración de ejes asociado al tipo o modelo de vehículo.
  - Recomendación: (b), con las llantas de repuesto como posición propia y la bodega como ubicación sin vehículo. Resolver también C10.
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
- **P15 — ¿Quién inspecciona?** (C6)
  - Opciones: (a) el conductor asignado en esa semana; (b) cualquier conductor habilitado; (c) una persona designada por camión.
  - Recomendación: la obligación es por camión, la ejecuta un conductor autenticado y el sistema registra quién fue, opción (b). Confirmar.
- **P16 — Período semanal**
  - Opciones: (a) semana calendario de lunes a domingo en `America/Guayaquil`; (b) 7 días desde la última inspección.
  - Recomendación: (a).
- **P17 — "Inspección crítica pendiente"** [SO]
  - Opciones: (a) hallazgo crítico sin liberar; (b) inspección semanal no realizada; (c) ambas.
  - Recomendación: (a) para RN-25. Si la falta de inspección bloquea lo decide el usuario.
- **P18 — Fotos, conectividad y versionado**
  - Opciones de fotos: obligatorias si "Defectuoso", opcionales o siempre.
  - Conectividad: en línea con borrador local, o modo sin conexión completo.
  - Recomendación: foto obligatoria en "Defectuoso" de elementos críticos, en línea con borrador local, y versionado de plantillas (SUP-04).
- **P21 — Novedades, incidencias y combustible** (también ASG y DSH)
  - Pregunta: ¿una entidad "novedad" con tipo, descripción, fotos, estado (abierta, en gestión, cerrada) y responsable? ¿Las "incidencias" del dashboard son las mismas? ¿Se registran accidentes? ¿El combustible se mide en fracción de tanque, porcentaje o galones? ¿Se registran cargas de combustible?
  - Recomendación: una sola entidad "novedad" con un tipo que incluya "incidente o accidente", y el combustible en fracción de tanque. Las cargas y el consumo, fuera de alcance salvo que el usuario los pida.

**Conductores (DRV)**: FASE 5.
- **P19 — Conductor como usuario, varias licencias, estado laboral, puntos y exámenes**
  - Recomendación:
    - Todo conductor activo tiene usuario.
    - Una o varias licencias vigentes, con categoría cada una.
    - Estado laboral en catálogo, con activo, vacaciones, licencia médica, suspendido y desvinculado como propuesta para que el usuario la valide.
    - Si un estado distinto de "activo" impide asignar lo decide el usuario [SO].
    - Puntos y exámenes médicos fuera de alcance salvo petición.
  - Tipos de identificación: cédula y pasaporte.
- **P44 — Licencia que vence durante una asignación activa** [SO] · FASE 6
  - Opciones: (a) se valida solo al crear y entregar; (b) además, alerta crítica al vencer durante la asignación; (c) además, impedir asignaciones cuyo período previsto supere el vencimiento.
  - Recomendación: (b) más (c). La decide el usuario.

**Asignaciones (ASG)**: FASE 6.
- **P20 — Incompatibilidad, flujo y asignaciones futuras** [SO]
  - Opciones de incompatibilidad: (a) un conductor no tiene dos asignaciones activas a la vez; (b) tampoco períodos previstos que se solapen.
  - Opciones de flujo: (a) solicitud → autorización → entrega → devolución; (b) asignación directa con autorización posterior.
  - Recomendación: incompatibilidad (b) y flujo (a), con asignaciones futuras permitidas pero validadas de nuevo en la entrega.
- **P38 — Condición física en entrega y devolución**
  - Opciones: (a) texto libre y fotos; (b) checklist breve configurable; (c) reutilizar la plantilla de inspección.
  - Recomendación: (b), configurable igual que la plantilla, con fotos opcionales.
- **P45 — Devoluciones anómalas**
  - Pregunta: ¿qué pasa si el conductor no registra la devolución o la registra tarde? ¿Quién la registra en su lugar?
  - Recomendación: el SUP o el ADF pueden registrarla con motivo auditado, con una alerta por devolución vencida respecto a la hora prevista.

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
- **P42 — Accesibilidad y condiciones de campo** · FASE 3 (diseño UX)
  - Opciones: (a) WCAG 2.1 AA; (b) sin nivel formal.
  - Recomendación: (a) como referencia (RNF-13), con prueba en exteriores.
- **P43 — Horario de operación y disponibilidad** · FASE 2 (dimensionamiento) y FASE 8
  - Opciones: (a) horario laboral; (b) 24/7 por turnos.
  - Recomendación: preguntarlo a operaciones. Influye en las ventanas de respaldo y de mantenimiento.
- **P50 — Integraciones** (GPS o telemetría, facturación electrónica, nómina o RR. HH., ERP) · sin fase hasta decisión (`PROJECT.md`, Excluido)
  - Recomendación: fuera de la primera versión, con la API documentada como punto de integración futuro.

### 8. Supuestos adoptados (pendientes de confirmar)

Ninguno de estos supuestos afecta a la seguridad operativa. Las reglas [SO] abiertas siguen como preguntas, no como supuestos.

| ID | Supuesto | Pregunta | Dónde se usa |
|---|---|---|---|
| SUP-01 | Código interno, placa, chasis y motor son únicos entre vehículos no anulados | P35 | RF-VEH-12, UC-ADF-01 |
| SUP-02 | El costo total del mantenimiento lo calcula el backend como mano de obra + repuestos; no se introduce a mano | P12, C19 | RF-MNT-05 |
| SUP-03 | Reparto provisional de las funciones sin dueño:<br>- ADS edita la plantilla de inspección.<br>- ADF gestiona llantas y documentación legal.<br>- ADF registra lecturas de kilometraje (también el conductor en entrega, devolución e inspección, según P5).<br>- SUP o ADS autorizan la corrección de kilometraje.<br>- SUP y ADF consultan llantas. | P24, P5 | UC-ADS-04, UC-ADF-06, UC-ADF-09 |
| SUP-04 | Las plantillas de inspección se versionan: un cambio no altera las inspecciones ya finalizadas | P18 | RF-INS-10, UC-ADS-04 |
| SUP-05 | Los documentos legales conservan un historial de renovaciones, como las licencias, y admiten adjunto | P30 | RF-DOC-04 |
| SUP-06 | Las cifras de rendimiento de RNF-09 (2 s en listados y 3 s en el dashboard) son metas provisionales | P2, P43 | RNF-09 |
| SUP-07 | Disponibilidad durante el horario operativo con reinicio automático de servicios | P43 | RNF-10 |
| SUP-08 | WCAG 2.1 AA como referencia de accesibilidad | P42 | RNF-13 |
| SUP-09 | Navegadores soportados: últimas dos versiones de Chrome, Edge y Firefox; Chrome Android y Safari iOS | P28 | RNF-18 |
| SUP-10 | La interfaz usa el término genérico "seguro obligatorio" hasta confirmar su denominación | P29 | RF-DOC-01 |

## Criterios de aceptación

### Convenciones
- Cada criterio enlaza con los RF y RN de la sección Requisitos.
- "Condicionado a PN" significa que el criterio se completa con la respuesta del usuario. Hasta entonces, describe el comportamiento con el parámetro abierto y no se puede dar por VERIFIED la funcionalidad que depende de él.
- Los valores numéricos que aparecen (por ejemplo 75 % o 10.000 km) son datos de ejemplo de la prueba, no valores del producto (RN-05).
- Estos criterios son de nivel de módulo. Los escenarios detallados y los casos límite los completa test-analyst en las tareas de cada fase.
- **Criterio transversal AC-GEN-01** (RN-31, RN-36): toda regla de negocio de este documento se cumple también cuando la operación se invoca directamente contra la API, sin pasar por la interfaz.
- **Criterio transversal AC-GEN-02** (RNF-07): ningún error devuelto al usuario contiene trazas, SQL ni rutas internas.

### AC-VEH — Vehículos y kilometraje
- **AC-VEH-01** (RF-VEH-01, RN-37): Dado un ADF autenticado, cuando registra un vehículo con todos los datos obligatorios, entonces el vehículo aparece en el listado con su estado inicial y un primer registro de kilometraje. Si falta un dato obligatorio, el alta se rechaza indicando el dato, y no se crea nada.
- **AC-VEH-02** (RF-VEH-12, SUP-01; condicionado a P35): Dado un vehículo con placa X, cuando se registra otro vehículo con la placa X, entonces el alta se rechaza. Lo mismo se aplica al código interno y al chasis.
- **AC-VEH-03** (RF-VEH-06, RF-VEH-07, RN-01): Dado un vehículo con último kilometraje confirmado K, cuando un usuario autorizado registra K+n (n > 0), entonces el historial guarda anterior = K, nuevo = K+n, el usuario autenticado y la fecha y hora del servidor, y el kilometraje actual pasa a K+n.
- **AC-VEH-04** (RF-VEH-07, RN-01): Dado un último confirmado K, cuando se registra K−1 por cualquier vía, incluida la API directa, entonces se rechaza, el mensaje muestra K y el kilometraje actual sigue en K.
- **AC-VEH-05** (RF-VEH-08, RN-02; condicionado a P5 y P46): Dado un ADF que solicita corregir K a K−m con motivo, cuando el autorizador la aprueba, entonces el kilometraje actual pasa a K−m, el registro anterior sigue visible marcado como corregido y la auditoría guarda solicitante, autorizador, valores anterior y nuevo, motivo, fecha y hora e IP. Si la rechaza, no cambia nada y la decisión queda registrada. Si la decisión la toma el propio solicitante, se aplica lo que responda P46.
- **AC-VEH-06** (RF-VEH-10): Dado cualquier cambio confirmado del kilometraje, entonces la ficha, el listado y los cálculos de mantenimiento y llantas muestran el mismo valor.
- **AC-VEH-07** (RF-VEH-05, RN-03; condicionado a P4): Dado un vehículo, cuando cambia de estado, entonces tiene exactamente uno de los 5 estados y el historial registra el estado anterior y el nuevo, el usuario, la fecha y el motivo. Una transición no permitida por la tabla de P4 se rechaza.
- **AC-VEH-08** (RF-VEH-04, RF-VEH-09): Dado un vehículo con historial, cuando se abre su ficha, entonces muestra sus datos y el historial de kilometraje en orden cronológico, con los registros corregidos o anulados visibles y marcados.
- **AC-VEH-09** (RF-VEH-11, RN-35): Dado un vehículo con historial, cuando se intenta eliminarlo, entonces no se borra: queda dado de baja de forma lógica y su historial sigue consultable.
- **AC-VEH-10** (RF-VEH-03): Dado un listado con más registros que el tamaño de página, cuando se busca por placa o se filtra por estado, entonces solo aparecen los coincidentes, paginados.

### AC-DOC — Documentación legal del vehículo
- **AC-DOC-01** (RF-DOC-01, RN-38; condicionado a P29 y P30): Dado un vehículo, cuando el rol responsable registra la matrícula, la revisión técnica y el seguro obligatorio con su vencimiento, entonces la ficha muestra cada documento con su estado.
- **AC-DOC-02** (RF-DOC-02, RN-39): Dado un documento que vence hoy en `America/Guayaquil`, entonces figura como vigente hasta el final del día. A partir del día siguiente figura como vencido. Que "vencer hoy" cuente como vigente o como vencido se confirma en P30.
- **AC-DOC-03** (RF-DOC-03; condicionado a P30 y P40): Dado un documento que entra en el período de antelación configurado, cuando se ejecuta la evaluación de alertas, entonces existe una única alerta "Documentación pendiente" abierta para ese documento.
- **AC-DOC-04** (RF-DOC-05, P31): Mientras P31 no esté respondida, ningún documento vencido bloquea una asignación, y esa funcionalidad no figura como VERIFIED.

### AC-MNT — Mantenimiento
- **AC-MNT-01** (RF-MNT-01, RF-MNT-04): Dado un ADF, cuando registra un mantenimiento con los datos de `§4`, entonces queda en el historial del vehículo. Si la fecha de vencimiento de la garantía es anterior a la de inicio, o si algún costo es negativo, se rechaza.
- **AC-MNT-02** (RF-MNT-05, SUP-02; condicionado a P12): Dado un mantenimiento con mano de obra A y repuestos B, entonces el costo total mostrado y guardado es A+B, sin posibilidad de introducir un total distinto.
- **AC-MNT-03** (RF-MNT-09, RF-MNT-11, RN-04, RN-06): Dada una regla de plan con intervalo I para el tipo T y un último mantenimiento de T a los K0 km, cuando el kilometraje actual es K, entonces el kilometraje restante mostrado es (K0 + I) − K. Ejemplo de prueba: I = 10.000, K0 = 50.000, K = 57.500, restante = 2.500.
- **AC-MNT-04** (RF-MNT-13): Dado el escenario anterior, cuando se confirma una nueva lectura o se registra un mantenimiento de T, entonces el restante se recalcula sin intervención manual.
- **AC-MNT-05** (RF-MNT-10, RN-04, RN-40): Dados dos vehículos con planes distintos para el mismo tipo T, entonces cada uno calcula con su propio intervalo. Un cambio de intervalo hecho desde la configuración, sin desplegar código, se refleja en el siguiente cálculo.
- **AC-MNT-06** (RF-MNT-09; condicionado a P8): Dado un vehículo con plan propio y plan de su modelo para el mismo tipo, entonces se aplica la regla de precedencia que fije P8 y solo se calcula un objetivo por tipo.
- **AC-MNT-07** (RF-MNT-12, RN-07; condicionado a P9 y P40): Dada una regla de plan que cruza el umbral de "próximo", "pendiente" o "vencido", cuando se ejecuta la evaluación, entonces existe una única alerta abierta para ese vehículo y esa regla, con el estado correspondiente.
- **AC-MNT-08** (RF-MNT-08): Dados mantenimientos con garantías que vencen ayer, hoy y mañana, cuando se consulta "garantías vigentes", entonces aparecen las de hoy y mañana y no la de ayer, con las fechas evaluadas en `America/Guayaquil`.
- **AC-MNT-09** (RF-MNT-14, RN-35): Dado un mantenimiento registrado, cuando se anula con motivo, entonces sigue visible como anulado, deja de contar para el cálculo del restante y la anulación queda auditada. No existe forma de borrarlo físicamente.
- **AC-MNT-10** (RF-MNT-07): Dado un historial con varios vehículos y tipos, cuando se filtra por vehículo, tipo y rango de fechas, entonces solo aparecen los registros coincidentes.

### AC-TIR — Llantas
- **AC-TIR-01** (RF-TIR-02, RF-TIR-03, RN-08): Dada una llanta con vida útil estimada V instalada a los K0 km, entonces el kilometraje de retiro estimado es K0 + V. Ejemplo de `§5`: 120.000 + 40.000 = 160.000.
- **AC-TIR-02** (RF-TIR-04): Dado el ejemplo anterior y un kilometraje actual de 150.000, entonces se muestran 30.000 km consumidos, 10.000 km restantes, un desgaste estimado del 75 % y 160.000 km como reemplazo estimado.
- **AC-TIR-03** (RF-TIR-05, RN-09; condicionado a P40): Dados umbrales configurados en 75 %, 90 % y 100 % (datos de prueba), cuando el consumo pasa del 74 % al 76 %, entonces se genera una única alerta. Al cruzar el 90 % no se crea una segunda alerta abierta si P40 adopta la opción (a), o se crea una nueva si adopta la (b).
- **AC-TIR-04** (RF-TIR-05, RN-40): Dado un ADS que cambia los umbrales, entonces la siguiente evaluación usa los nuevos sin desplegar código.
- **AC-TIR-05** (RF-TIR-06, RF-TIR-07, RN-11): Dada una llanta instalada, cuando se rota, se cambia de posición, se repara y se retira, entonces su historial muestra los cuatro movimientos con fecha, kilometraje, posición de origen y destino, usuario y, en el retiro, el motivo. Ningún movimiento puede editarse ni borrarse; las correcciones se hacen por anulación con motivo.
- **AC-TIR-06** (RN-12; condicionado a P13): Dada una posición ocupada, cuando se intenta instalar otra llanta en ella, entonces se rechaza. Una llanta montada no puede instalarse a la vez en otra posición.
- **AC-TIR-07** (RF-TIR-09, RN-10): Dada una llanta al 40 % de consumo, cuando se retira por un hallazgo de inspección, entonces el retiro se acepta sin restricción.
- **AC-TIR-08** (RF-TIR-08): La ficha y el listado de llantas muestran el aviso de que la vida útil es una estimación que no reemplaza la inspección física.
- **AC-TIR-09** (RF-TIR-03; condicionado a P14): Dada una llanta retirada del camión A después de recorrer 15.000 km e instalada en el camión B, entonces su consumo se calcula según la regla de acumulación que fije P14.

### AC-INS — Inspecciones y novedades
- **AC-INS-01** (RF-INS-01, RN-40): Dado un rol autorizado (P24), cuando añade un elemento a la plantilla y la publica desde la aplicación, entonces la siguiente inspección muestra el elemento, sin desplegar código.
- **AC-INS-02** (RF-INS-02): Dada una inspección en curso, entonces cada elemento solo admite Correcto, Observación, Defectuoso o No aplica. No se finaliza con elementos sin responder.
- **AC-INS-03** (RF-INS-03, RF-INS-04, RN-15): Dada una inspección finalizada, entonces guarda el usuario autenticado que la realizó, la fecha y hora del servidor, el kilometraje y los comentarios y fotos adjuntos.
- **AC-INS-04** (RF-INS-05, RN-16): Dada una inspección finalizada, cuando el conductor intenta editarla, entonces se rechaza. Cuando un rol autorizado (P26, P46) la modifica mediante el procedimiento con motivo, entonces el cambio queda auditado con los valores anteriores y nuevos.
- **AC-INS-05** (RF-INS-06, RN-13, RN-14; condicionado a P15 y P16): Dados 3 camiones activos y una sola inspección finalizada en el período semanal vigente, entonces el listado de pendientes muestra los otros 2. Al finalizar una de ellas, el camión sale del listado.
- **AC-INS-06** (RF-INS-07, RN-17; condicionado a P10): Dada una inspección con un resultado que cumple la definición de crítico de P10, cuando se finaliza, entonces existe una alerta "Defectos críticos detectados" ligada al vehículo, y una sola aunque haya varios elementos críticos (P40).
- **AC-INS-07** (RF-INS-08, RF-INS-09, RN-18, RN-29; condicionado a P10): Dado un vehículo bloqueado por una condición crítica, cuando se intenta asignarlo, entonces se rechaza nombrando el bloqueo. Cuando el SUP registra la liberación con motivo, entonces la asignación vuelve a ser posible y la liberación queda auditada.
- **AC-INS-08** (RF-INS-10, SUP-04): Dada una inspección finalizada con la versión 1 de la plantilla, cuando se publica la versión 2, entonces la inspección sigue mostrando los elementos y resultados de la versión 1.
- **AC-INS-09** (RF-INS-12, RNF-12): Dado un teléfono de gama media en vertical, entonces la inspección completa se rellena sin desplazamiento horizontal y permite tomar la foto con la cámara. Si se pierde la conexión antes de finalizar, lo ya respondido no se pierde.
- **AC-INS-10** (RF-INS-11; condicionado a P21): Dado un conductor, cuando reporta una novedad sobre un vehículo, entonces el SUP la ve entre las novedades abiertas y puede cerrarla con una resolución.

### AC-DRV — Conductores y licencias
- **AC-DRV-01** (RF-DRV-01; condicionado a P19): Dado un ADF, cuando registra un conductor con los datos de `§7`, entonces queda registrado. Una identificación repetida o un vencimiento anterior a la emisión se rechazan.
- **AC-DRV-02** (RF-DRV-04, RN-21; condicionado a P40): Dados los intervalos configurados en 6, 3 y 1 meses (datos de prueba) y una licencia que vence el día D, cuando la evaluación se ejecuta en D−6 meses, D−3 meses, D−1 mes y D+1, entonces se genera el aviso correspondiente a cada hito, sin duplicados para el mismo hito.
- **AC-DRV-03** (RF-DRV-04, RN-40): Dado un ADS que cambia los intervalos, entonces la siguiente evaluación usa los nuevos sin desplegar código.
- **AC-DRV-04** (RF-DRV-05): Dado un conductor con licencia vigente, cuando se registra su renovación, entonces la licencia nueva pasa a ser la vigente, la anterior aparece en el historial y las alertas de la anterior se resuelven según P23.
- **AC-DRV-05** (RF-DRV-02, RNF-08) [R3]: Dado un usuario con rol Conductor o Gerencia, cuando solicita los datos personales de otro conductor, incluso llamando a la API, entonces se rechaza. Los logs de la aplicación no contienen la identificación, el teléfono ni el correo de los conductores.

### AC-ASG — Asignaciones
- **AC-ASG-01** (RF-ASG-05a, RF-ASG-06, RN-22): Dado un vehículo con una asignación activa, cuando se intenta crear, autorizar o entregar otra asignación activa del mismo vehículo, entonces se rechaza. Con dos peticiones simultáneas sobre el mismo vehículo libre, solo una tiene éxito.
- **AC-ASG-02** (RF-ASG-05c, RN-24): Dado un vehículo "Fuera de servicio", cuando se intenta asignarlo, entonces se rechaza nombrando la regla.
- **AC-ASG-03** (RF-ASG-05d, RN-25; condicionado a P17): Dado un vehículo con una inspección crítica pendiente, tal como la define P17, cuando se intenta asignarlo, entonces se rechaza.
- **AC-ASG-04** (RF-ASG-05e, RN-19): Dado un conductor cuya licencia venció ayer en `America/Guayaquil`, cuando se intenta asignarle un vehículo, entonces se rechaza. Si la licencia vence hoy, el resultado sigue la regla que fije P44 y se documenta en la prueba.
- **AC-ASG-05** (RF-ASG-05f, RN-20; condicionado a P7): Dado un conductor cuya categoría de licencia no corresponde a la exigida por el vehículo según la tabla de P7, cuando se intenta asignar, entonces se rechaza.
- **AC-ASG-06** (RF-ASG-05b, RN-23; condicionado a P20): Dado un conductor con una asignación activa, o con un período previsto solapado si P20 lo incluye, cuando se le intenta crear otra incompatible, entonces se rechaza.
- **AC-ASG-07** (RF-ASG-05): Dada una asignación que incumple varias reglas a la vez, entonces el rechazo enumera todas las reglas incumplidas.
- **AC-ASG-08** (RF-ASG-02, RF-ASG-03, RN-27, RN-28; condicionado a P20, P38 y P46): Dada una asignación autorizada por el SUP, cuando el conductor registra la entrega con la condición física, el kilometraje inicial y el combustible inicial, entonces la asignación queda activa con el autorizador registrado y las reglas se revalidan en ese momento.
- **AC-ASG-09** (RF-ASG-04, RN-01, RN-27): Dada una asignación activa con kilometraje inicial Ki, cuando se registra la devolución con un kilometraje final Kf < Ki, entonces se rechaza. Con Kf ≥ Ki, la asignación se cierra con la revisión, las novedades, el combustible final y la fecha y hora de devolución.
- **AC-ASG-10** (RF-ASG-08): Dadas las asignaciones del camión X de 08:00 a 12:00 con el conductor A y de 13:00 a 17:00 con el conductor B, cuando se consulta X a las 10:00, entonces el resultado es A; a las 12:30, ninguna asignación; a las 15:00, B.
- **AC-ASG-11** (RF-ASG-07, RN-26, RN-35): Dada una asignación, cuando se anula con motivo, entonces sigue en el historial marcada como anulada y no existe forma de borrarla físicamente.
- **AC-ASG-12** (RF-ASG-09, RN-33): Dado un conductor A, cuando consulta asignaciones, entonces solo ve las suyas. Al pedir una de B, incluso directamente a la API, se rechaza.

### AC-ALR — Alertas y notificaciones
- **AC-ALR-01** (RF-ALR-01, DU-5): Dada una condición de alerta nueva, por ejemplo un mantenimiento que entra en "próximo", cuando se ejecuta el proceso programado, entonces la alerta aparece en el centro de notificaciones sin intervención humana.
- **AC-ALR-02** (RF-ALR-03, RF-ALR-04): Dada cualquier alerta generada, entonces tiene tipo, una de las 5 prioridades, fecha de generación, vehículo o conductor relacionado, descripción, estado y responsable, y fecha de resolución cuando se resuelve.
- **AC-ALR-03** (RF-ALR-06, RN-30; condicionado a P40): Dada una alerta abierta para un evento, cuando el proceso programado se ejecuta N veces más sin cambios, entonces sigue existiendo una sola alerta abierta para ese evento.
- **AC-ALR-04** (RF-ALR-07; condicionado a P23): Dada una alerta abierta, cuando se resuelve, automática o manualmente según P23, entonces registra la fecha de resolución y el responsable y deja de figurar entre las abiertas. Si la condición reaparece después, se aplica la regla de P40.
- **AC-ALR-05** (RF-ALR-05; condicionado a P23): Dado un usuario de un rol, cuando abre el centro de notificaciones, entonces solo ve las alertas que le corresponden según P23 y puede filtrarlas por tipo, prioridad y estado.
- **AC-ALR-06** (RNF-10): Dado un proceso programado que no se ejecutó durante una caída, cuando el servicio vuelve, entonces la siguiente ejecución genera las alertas pendientes sin duplicar las existentes.
- **AC-ALR-07** (RF-ALR-09; condicionado a P22): Si el envío por correo entra en el alcance, dada una alerta de un tipo configurado para correo, entonces se envía un único correo al destinatario definido, y un fallo de envío queda registrado sin perder la alerta dentro de la aplicación.

### AC-DSH — Dashboard y reportes
- **AC-DSH-01** (RF-DSH-01; condicionado a P33): Dado el dashboard inicial, entonces muestra exactamente los indicadores aprobados en P33, calculados por el backend, y cada cifra coincide con la del listado filtrado equivalente.
- **AC-DSH-02** (RF-DSH-02): Dado un conjunto de prueba con vehículos en cada estado, entonces los indicadores de total, disponibles, asignados, en mantenimiento y fuera de servicio coinciden con el recuento por estado del listado de vehículos.
- **AC-DSH-03** (RF-DSH-03, RF-DSH-04): Dados mantenimientos con costos en varios meses y vehículos, cuando se filtra por un rango de fechas y un vehículo, entonces el gráfico de costos por mes suma exactamente los costos totales de los mantenimientos no anulados de ese vehículo y ese rango.
- **AC-DSH-04** (RF-DSH-03; condicionado a P27): La disponibilidad de la flota se calcula con la fórmula aprobada en P27, documentada junto al gráfico.
- **AC-DSH-05** (UC-GER-01, `§17.10`): Dado un rango sin datos, entonces el dashboard muestra "sin datos" o ceros, nunca cifras simuladas.
- **AC-DSH-06** (RF-DSH-05; condicionado a P27): Dada la GER, cuando genera un reporte de costos de un período, entonces las cifras coinciden con el historial de mantenimientos del mismo período y, si P27 lo pide, se exportan en el formato acordado.

### AC-USR — Roles y permisos
- **AC-USR-01** (RF-USR-01, RNF-01; condicionado a P25) [R3]: Dado un usuario no autenticado, cuando accede a cualquier pantalla o a la API, salvo el inicio de sesión, entonces se le rechaza. Las contraseñas se almacenan con hash adaptativo, nunca en claro.
- **AC-USR-02** (RF-USR-04, RN-31) [R3]: Para cada rol y cada operación de la matriz de permisos aprobada (P24), dado un usuario de ese rol, cuando invoca la operación directamente contra la API, entonces el resultado coincide con la matriz. Se aceptan solo las operaciones permitidas; el resto se rechaza.
- **AC-USR-03** (RF-USR-05, RN-32): Dado un usuario de Gerencia, cuando intenta crear, modificar o anular cualquier registro operativo, incluso desde la API, entonces se rechaza y no hay cambios.
- **AC-USR-04** (RF-USR-02): Dado un usuario desactivado por el ADS, cuando intenta usar una sesión existente o iniciar una nueva, entonces se rechaza, y su historial de acciones sigue consultable.
- **AC-USR-05** (RF-USR-07; condicionado a P25): Dada una sesión inactiva durante más del tiempo configurado, cuando el usuario intenta operar, entonces debe autenticarse de nuevo.
- **AC-USR-06** (RF-USR-08): Dado un rol, entonces el menú solo muestra las opciones permitidas. AC-USR-02 se cumple con independencia de lo que muestre la interfaz.
- **AC-USR-07** (P46; condicionado a P46) [SO]: Dado un usuario que solicitó una operación que requiere autorización (corrección de kilometraje, asignación o liberación), cuando intenta autorizarla él mismo, entonces el resultado sigue la regla aprobada en P46.

### AC-AUD — Auditoría
- **AC-AUD-01** (RF-AUD-01, RF-AUD-02, RN-34) [R3]: Dada cada operación de la lista de operaciones críticas aprobada (P26), cuando se ejecuta, entonces existe un registro de auditoría con usuario, fecha y hora del servidor, tipo de operación, registro afectado, valores anteriores y nuevos, e IP cuando esté disponible.
- **AC-AUD-02** (RF-AUD-02, DU-4): Desde la Fase 3, la corrección de kilometraje y las anulaciones de los módulos existentes quedan auditadas. Desde la Fase 5, también la modificación de inspecciones finalizadas y la liberación de vehículos.
- **AC-AUD-03** (RF-AUD-03, RN-35): Para mantenimientos, inspecciones, asignaciones y registros de kilometraje, no existe ninguna operación de la aplicación ni de la API que los elimine físicamente. La anulación conserva el registro, lo marca y guarda usuario, fecha y motivo.
- **AC-AUD-04** (RF-AUD-04, RNF-06) [R3]: Dado cualquier rol, incluido el ADS, cuando intenta modificar o borrar un registro de auditoría desde la aplicación o la API, entonces se rechaza.
- **AC-AUD-05** (RNF-06): Ningún registro de auditoría contiene contraseñas, tokens ni secretos en los valores anteriores o nuevos.
- **AC-AUD-06** (RF-AUD-05; condicionado a P26): Dado un ADS, cuando filtra la auditoría por usuario, rango de fechas y tipo de operación (Fase 7), entonces solo aparecen los registros coincidentes.

### AC-INF — Infraestructura y respaldo
- **AC-INF-01** (RF-INF-01, RNF-16): Dada una máquina limpia con Docker, cuando se siguen los pasos de la documentación de instalación y se ejecuta `docker compose up`, entonces frontend, backend, base de datos y servicio de tareas programadas arrancan en contenedores independientes y la aplicación responde.
- **AC-INF-02** (RF-INF-02): Dados datos y archivos subidos (fotos y facturas), cuando se destruyen y recrean los contenedores conservando los volúmenes, entonces los datos y archivos siguen disponibles.
- **AC-INF-03** (RF-INF-03, RNF-04) [R3]: El repositorio no contiene secretos y solo incluye `.env.example` sin valores reales. El análisis de seguridad configurado (`security_scan`) no reporta secretos.
- **AC-INF-04** (RF-INF-04, RNF-11; condicionado a P28): Dado un respaldo generado con el procedimiento documentado, cuando se restaura en un entorno vacío, entonces la base de datos y los archivos quedan íntegros: los recuentos de registros por tabla y una muestra de archivos coinciden con el origen. El tiempo de restauración cumple el RTO de P28.
- **AC-INF-05** (RF-INF-07): El esquema de la base de datos se crea desde cero aplicando solo las migraciones de Django, sin pasos manuales.
- **AC-INF-06** (RF-INF-06, RNF-17): Cada operación expuesta por la API está descrita en `docs/api/openapi.yaml`, y las pruebas de integración contra el contrato pasan.
- **AC-INF-07** (RNF-10): Dado un reinicio del servidor, cuando el sistema operativo arranca, entonces los servicios vuelven a estar operativos sin intervención manual.
- **AC-INF-08** (RNF-14, RN-39): Las fechas y horas se muestran en `America/Guayaquil` y los importes en USD con dos decimales, con independencia de la zona horaria del navegador.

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
