<!-- capturado por capture-report.sh · 2026-11-16 13:55:20 · evento=PostToolUse · agent_id=a6ebabb4f0a7faf90 -->
He revisado los criterios de aceptación de TASK-002 y no los puedo aprobar todavía: hay 11 hallazgos MAJOR y 10 MINOR. Los criterios están bien redactados y son trazables. Los problemas son casos límite de seguridad operativa que no se cubren, varios huecos de permisos en el backend y una regla que no está cubierta: RN-05 no tiene criterio (los RF sin criterio están en el apartado 1).

Revisé `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\project-management\tasks\TASK-002.md`, sección `## Criterios de aceptación` (líneas 1243-1369), contrastada con `## Requisitos` y con `docs/SPEC_ORIGINAL.md` (§5, §6, §11). Ese archivo tiene cambios sin confirmar respecto al commit 9167192 (aparece modificado en git status). Leí esa copia de trabajo y los números de línea son los suyos. No he modificado ningún archivo. No hay reglas de stack en `.claude/rules/stack/` (no existe ningún archivo), así que apliqué solo `testing-policy.md`.

## 1. Cobertura

**Reglas de negocio.** RN-01 a RN-40 tienen al menos un criterio, salvo **RN-05** (los valores de ejemplo no son definitivos). Solo la menciona la convención de la línea 1248; propongo AC-GEN-03.

**RF sin ningún criterio:**
- RF-VEH-02 (MAJOR, M2)
- RF-DOC-04
- RF-MNT-02, RF-MNT-03, RF-MNT-06, RF-MNT-15
- RF-TIR-01
- RF-DRV-03, RF-DRV-06, RF-DRV-07
- RF-ASG-01, RF-ASG-11
- RF-ALR-02
- RF-USR-06 (MAJOR, M9)
- RF-INF-05
- RF-UI-02 a RF-UI-05 (RF-UI-01 queda cubierto por AC-USR-06)

RF-DSH-07 no necesita criterio porque no describe ningún comportamiento.

**RF cubiertos solo en parte:**
- RF-VEH-03: falta buscar por código, marca y modelo.
- RF-DOC-02: falta el estado "próximo".
- RF-DOC-03: faltan "vencido" y "ausente".
- RF-MNT-07: falta el filtro por taller.
- RF-MNT-08: faltan las garantías "próximas a vencer".
- RF-MNT-10: falta desactivar un plan y comprobar que modificarlo no altera lo ya registrado.
- RF-MNT-11: falta el punto de partida (P41).
- RF-ALR-05: falta el filtro por vehículo o conductor.
- RF-ALR-08: faltan los umbrales de mantenimiento, documentos y garantías.
- RF-USR-02: falta el alta con rol y el no borrado.
- RF-USR-07: falta el cierre de sesión.

**RNF sin criterio:**
- RNF-01: intentos fallidos.
- RNF-03: CSRF, XSS y archivos.
- RNF-05: estados inconsistentes.
- RNF-09, RNF-13 y RNF-18: son supuestos; pueden ir como criterios condicionados.

## 2. Hallazgos MAJOR, con el texto propuesto

Los valores numéricos son datos de prueba. Todas las fechas usan reloj congelado y America/Guayaquil (UTC−5, sin horario de verano), con el servidor en UTC.

### M1 — Kilometraje: lectura igual, concurrencia, otras fuentes y corrección a la baja
Líneas 1256-1258, 1321-1322. Faltan cuatro cosas:
- La lectura igual a la última (n = 0).
- Dos lecturas simultáneas.
- La restricción en la propia base de datos, que exige RF-VEH-07.
- Kilometrajes menores que llegan por entrega, devolución, inspección o mantenimiento con fecha pasada, y el recálculo y las alertas después de una corrección.

- **AC-VEH-03 (reescrito)** (RF-VEH-06, RF-VEH-07, RN-01; n = 0 condicionado a P5) [SO]: Dado K = 85.000, cuando un usuario autorizado registra 85.420, entonces el historial guarda anterior 85.000, nuevo 85.420, el usuario autenticado y la fecha y hora del servidor (si la petición envía otro usuario u otra fecha, se ignoran) y el kilometraje actual pasa a 85.420. Cuando registra exactamente 85.000, el resultado sigue P5 (recomendación: se acepta sin cambiar el actual) y la prueba lo documenta. Tipo: integración.
- **AC-VEH-04 (reescrito)** (RF-VEH-07, RN-01) [SO]: Dado K = 85.000, cuando se registra 84.999, 0, un negativo, un no entero o un no numérico, por la UI o directamente por la API, entonces se rechaza, el mensaje muestra 85.000, el actual sigue en 85.000 y no se crea ningún registro. Un salto por encima del máximo configurable sigue P5. Tipo: unitaria e integración.
- **AC-VEH-11** (RF-VEH-07, RN-01, RN-37) [SO]: Dado K = 85.000, cuando llegan a la vez una lectura de 85.500 y otra de 85.200, entonces nunca queda el actual en 85.200 con 85.500 en el historial: o se aceptan las dos en orden ascendente, o se rechaza la que sea inferior a la ya confirmada. Tipo: integración con dos transacciones reales.
- **AC-VEH-12** (RF-VEH-07, RNF-05): Dado K, cuando en el entorno de prueba se inserta una lectura inferior escribiendo directamente en PostgreSQL, sin pasar por la aplicación, entonces la base de datos la rechaza. Tipo: integración con base de datos efímera.
- **AC-VEH-13** (RF-VEH-07, RF-ASG-03, RF-ASG-04, RF-INS-03, RF-MNT-01, RN-01; condicionado a P5) [SO]:
  - Dado K = 85.000, cuando se registra 84.000 como kilometraje de entrega, de devolución o de inspección, entonces se rechaza si P5 hace de esa fuente una fuente que confirma; en ningún caso baja el actual.
  - Cuando se registra un mantenimiento realizado hace un mes a 80.000 km, entonces se acepta como dato histórico y no baja el actual.
- **AC-VEH-05 (añadir)**:
  - Una solicitud sin motivo, o con un motivo de solo espacios, se rechaza.
  - Mientras haya una corrección pendiente en un vehículo, la regla para otra solicitud o una lectura nueva la fija P5, y la prueba la documenta.
  - Si el autorizador es el propio solicitante, se aplica P46.
- **AC-VEH-14** (RF-VEH-08, RF-VEH-10, RF-MNT-13; condicionado a P23 y P40) [SO]: Dada una lectura errónea de 185.000 sobre 85.000 que puso un mantenimiento en "vencido" y una llanta al 100 %, cuando se aprueba la corrección a 85.300, entonces el restante y el desgaste se recalculan con 85.300 y las alertas que solo provocó la lectura errónea dejan de figurar como abiertas, según P23.

### M2 — RF-VEH-02 sin criterio: vía para saltarse RN-01 (línea 279)
- **AC-VEH-15** (RF-VEH-02, RN-01, RN-34; condicionado a P26) [SO]: Dado un vehículo con K = 85.000, cuando el ADF modifica la marca y en la misma petición envía kilometraje 70.000 o 90.000, entonces el kilometraje no cambia y no se crea ninguna lectura. El contrato fija si se ignora el campo o se rechaza la petición entera. La marca cambia y, si P26 la declara operación crítica, queda auditada con su valor anterior y el nuevo.

### M3 — Asignaciones solapadas y límites exactos de tiempo
Líneas 1314, 1319 y 1323. No se prueban los extremos de los intervalos (por ejemplo 12:00 exactas), ni la concurrencia por conductor, ni un vehículo con asignaciones futuras.
- **AC-ASG-06 (reescrito)** (RF-ASG-05b, RN-23; condicionado a P20) [SO]: Dado el conductor A con una asignación de 08:00 a 12:00 del día D, cuando se le crea otra:
  - de 11:59 a 14:00: se rechaza;
  - de 12:00 a 14:00: sigue la convención de intervalos de P20 (recomendación: [salida, devolución), así que se acepta) y la prueba la documenta;
  - de 12:01 a 14:00: se acepta;
  - de 09:00 a 10:00 o de 07:00 a 13:00: se rechaza.
- **AC-ASG-01 (añadir)**: con dos peticiones simultáneas para el mismo conductor y dos vehículos libres distintos, solo una tiene éxito.
- **AC-ASG-14** (RF-ASG-05a, RN-22; condicionado a P20) [SO]: Dado el camión X con una asignación futura de 08:00 a 12:00 del día D, cuando se crea otra para X de 10:00 a 14:00 del día D, entonces se rechaza. De 12:00 a 14:00 se aplica la misma convención de límites que en AC-ASG-06.
- **AC-ASG-10 (reescrito)** (RF-ASG-08): Con las asignaciones de 08:00 a 12:00 (conductor A) y de 13:00 a 17:00 (conductor B), cuando se consulta X:
  - a las 10:00: A;
  - a las 12:00 exactas: ninguna, con intervalo semiabierto;
  - a las 12:30: ninguna;
  - a las 13:00 exactas: B.
  Una asignación activa sin devolución aparece como vigente hasta el momento de la consulta. Una asignación anulada no se devuelve como vigente.

### M4 — Licencia que vence durante una asignación (líneas 1317 y 1321)
- **AC-ASG-15** (RF-ASG-05e, RN-19; condicionado a P44 y P20) [SO]:
  - Dada una licencia que vence el día D y una asignación prevista de D−1 08:00 a D+1 17:00, cuando se crea, entonces se acepta con P44 (a) o (b) y se rechaza con P44 (c).
  - Dada una asignación autorizada en D−5 con salida en D+1, cuando el conductor registra la entrega en D+1, entonces se rechaza por licencia vencida.
  - Dada una asignación activa al llegar D+1 a las 00:00, cuando corre la evaluación, entonces se genera una única alerta con P44 (b) y ninguna con P44 (a). La asignación no se modifica sola salvo que P44 lo diga.
- **AC-ASG-08 (reescrito)** (RF-ASG-02, RF-ASG-03, RF-ASG-10, RN-27, RN-28, RN-33; condicionado a P20, P38 y P46) [SO]: Dada una asignación autorizada, si entre la autorización y la entrega el vehículo queda bloqueado, pasa a "Fuera de servicio" o vence la licencia, cuando el conductor registra la entrega, entonces se rechaza nombrando la regla. También se rechazan:
  - la entrega de una asignación no autorizada;
  - la entrega que un conductor registra sobre una asignación de otro conductor;
  - un kilometraje inicial menor que el actual del vehículo (RN-01).
  Si todo es válido, queda activa con autorizador, condición física, kilometraje y combustible inicial.

### M5 — Umbrales exactos (llantas al 75 %, 90 % y 100 %; mantenimiento; licencias)
Líneas 1274, 1278, 1285-1286 y 1308.
- **AC-TIR-03 (reescrito)** (RF-TIR-05, RN-09; condicionado a P39 y P40) [SO]: Dada una llanta instalada a 120.000 con vida útil V = 40.000 y umbrales de 75, 90 y 100 %:
  - a 149.999 km (74,99 %) no hay alerta, porque se compara sin redondear;
  - a 150.000 km (75 % exacto) se alerta el primer umbral (alcanzar significa ≥);
  - a 156.000 km (90 % exacto), el segundo;
  - a 160.000 km (100 % exacto), el límite.
  Con P40 (a) hay una sola alerta abierta que sube de prioridad; con P40 (b), una por umbral. Si una sola lectura salta de 140.000 a 158.000, se refleja el umbral más alto alcanzado y no aparecen como abiertas aparte alertas atrasadas incompatibles con P40.
- **AC-TIR-10** (RF-TIR-04): Con el kilometraje actual a 170.000, se muestran 50.000 km consumidos y un desgaste del 125 %, con el restante como excedido en 10.000 y sin error. Con el actual a 120.000, el desgaste es 0 %.
- **AC-TIR-11** (RF-TIR-01; condicionado a P14 y P24): Se rechaza el alta de una llanta con vida útil 0, negativa o vacía (evita la división por cero) o con un número de serie repetido (P14).
- **AC-MNT-03 (añadir)**: con objetivo 60.000, un actual de 60.000 da restante 0; un actual de 61.000 da restante −1.000, mostrado como "superado en 1.000 km".
- **AC-MNT-07 (añadir)**: con "próximo" a N = 1.500 km, un restante de 1.501 no es próximo y uno de exactamente 1.500 sí; restante 0 o negativo según P9.
- **AC-DRV-02 (reescrito)** (RF-DRV-04, RN-21, RN-39; condicionado a P40) [SO]: Dada una licencia que vence el 2027-08-31 con hitos de 6, 3 y 1 mes:
  - el 2027-02-27 no hay aviso;
  - el 2027-02-28 se genera el de 6 meses (si el día no existe en el mes se toma el último día; regla que debe confirmar requirements-analyst);
  - el 2027-05-31, el de 3 meses;
  - el 2027-07-31, el de 1 mes;
  - el aviso "al vencer" sale en D o en D+1, según se fije.
  Una licencia registrada a 20 días de vencer solo genera el hito vigente, nunca los de 6 y 3 meses atrasados. Si la evaluación no corrió el día del hito, la siguiente lo genera una sola vez.

### M6 — Deduplicación de alertas
Línea 1330. Solo se prueban ejecuciones secuenciales.
- **AC-ALR-08** (RF-ALR-06, RN-30, RNF-10): Dadas dos ejecuciones simultáneas del proceso programado (dos trabajadores a la vez), entonces hay una sola alerta por evento.
- **AC-ALR-09** (RF-ALR-06, RN-30; condicionado a P40): Dos llantas del mismo vehículo al 75 %, o dos documentos próximos a vencer, generan alertas distintas. La deduplicación no fusiona eventos diferentes.
- **AC-ALR-10** (RF-ALR-07, RN-30; condicionado a P23 y P40): Dada una alerta resuelta a mano cuando la condición persiste, la siguiente ejecución sigue P23 y nunca crea duplicados en cada ejecución. Dada una condición que desaparece y vuelve a aparecer, se genera exactamente una alerta nueva según P40.

### M7 — Intento de modificar una inspección finalizada (línea 1298)
- **AC-INS-04 (reescrito)** (RF-INS-05, RN-16, RN-34; condicionado a P10, P26 y P46) [SO]: Dada una inspección finalizada, se rechaza por la vía ordinaria (UI, API o panel de administración de Django si está habilitado), venga de quien la hizo, de otro conductor, del ADF, del SUP o del ADS:
  - cambiar un resultado, un comentario o el kilometraje;
  - añadir o borrar una foto;
  - devolverla a borrador.
  La inspección queda idéntica, campo a campo y archivo a archivo. Por el procedimiento autorizado:
  - con motivo, el cambio se aplica y se auditan quién, cuándo, el motivo y los valores anteriores y nuevos;
  - sin motivo, se rechaza;
  - un rol no autorizado, se rechaza;
  - si el solicitante es el autorizador, se aplica P46.
  Si el cambio vuelve crítico un elemento o deja de serlo, la alerta y el bloqueo se recalculan según P10. Dos peticiones simultáneas de finalizar producen una sola finalización.

### M8 — Zona horaria America/Guayaquil en vencimientos
Líneas 1267, 1279, 1299 y 1317. AC-DOC-02 se contradice: afirma que "vence hoy" es vigente y a la vez lo deja a P30, pero no se marca como condicionado. Ningún criterio prueba la frontera UTC/local.
- **AC-DOC-02 (reescrito)** (RF-DOC-02, RN-39; condicionado a P30): Con el servidor en UTC, un documento que vence el 2027-03-15 y una antelación de 30 días:
  - 2027-02-13 a las 23:59 de Guayaquil: vigente;
  - 2027-02-14 a las 00:00: próximo a vencer (si el límite es inclusivo lo fija P30);
  - 2027-03-15 a las 23:59:59 (2027-03-16 04:59:59Z): no vencido, si P30 confirma que el día de vencimiento es válido;
  - 2027-03-16 a las 00:00:00 (05:00:00Z): vencido.
  El resultado no cambia con otra zona horaria del servidor o del navegador.
- Mismo patrón en tres criterios más:
  - AC-MNT-08: garantía que vence a las 23:59 de Guayaquil frente a las 00:00 en UTC.
  - AC-ASG-04: intentos a las 23:59:30 del día de vencimiento y a las 00:00:30 del día siguiente.
  - AC-INS-05: una inspección finalizada el domingo a las 23:30 de Guayaquil (lunes 04:30Z) cuenta para la semana de ese domingo, con P16 (a).

### M9 — Permisos negados en el backend aunque la UI los oculte, y seguridad
Líneas 1325 y 1345-1350. Faltan cuatro cosas:
- La protección de inspecciones, novedades y archivos del conductor frente a accesos de otros usuarios (IDOR, RF-USR-06).
- Que un cambio de rol se aplique a la sesión activa.
- El control de intentos fallidos (RNF-01).
- Los archivos subidos, XSS y CSRF (RNF-03).

Además, AC-USR-02 no se marca como condicionado a P24.
- **AC-USR-08** (RF-USR-06, RNF-02) [R3] [datos personales]: Dados los conductores A y B, cuando A pide por la API la inspección, la novedad, una foto o un adjunto de B (por id o por URL directa del archivo), entonces se rechaza sin devolver contenido ni revelar si existe.
- **AC-USR-09** (RF-USR-02, RF-USR-04) [R3]: Dado un usuario con sesión activa como ADF, cuando el ADS le cambia el rol a Conductor, entonces su siguiente petición se evalúa ya con el rol nuevo. Un usuario que no es ADS no puede cambiar su rol ni el de otros por la API.
- **AC-USR-10** (RNF-01, RF-USR-07; condicionado a P25) [R3]: Tras N intentos fallidos (N configurado), el siguiente se bloquea o se retrasa según P25, aunque traiga la contraseña correcta. El mensaje no distingue un usuario inexistente de una contraseña incorrecta. Cerrar la sesión invalida el token o la sesión.
- **AC-INF-09** (RNF-03, RF-MNT-06, RF-INS-03; condicionado a P12 y P18) [R3] [datos personales]: Se rechazan:
  - un archivo con extensión permitida y contenido HTML o ejecutable;
  - un archivo mayor que el máximo configurado;
  - un nombre de archivo con "../".
  Ningún archivo se sirve sin autenticación ni a un rol sin permiso sobre su registro.
- **AC-GEN-05** (RNF-03) [R3]: Un texto `<script>` en observaciones, comentarios o descripciones se muestra como texto literal. Si se usan cookies de sesión, una escritura sin token CSRF se rechaza.
- **AC-USR-02**: añadir "condicionado a P24" y la comprobación por recurso, además de por operación.

### M10 — Reglas [SO] pendientes de decisión sin criterio de control
Líneas 589-598 frente a la línea 1269. Solo P31 tiene un criterio de este tipo (AC-DOC-04). P3, P9, P10, P14, P17 (b), P19, P20 y P44 no lo tienen.
- **AC-ASG-13** (RF-ASG-05, §4 "Reglas que no existen"; condicionado a P3, P9, P10, P14, P17, P19, P20 y P44) [SO]: Mientras alguna de esas preguntas no tenga respuesta registrada, la Fase 6 no se da por VERIFIED, y ninguna prueba ni configuración por defecto trata como regla aprobada ni el bloqueo ni el permiso en estos casos:
  - vehículo en "En mantenimiento" o "Suspendido por seguridad";
  - mantenimiento vencido;
  - llanta al 100 %;
  - falta de inspección semanal;
  - conductor que no está "activo".
  Cada respuesta añade, antes de la tarea de la Fase 6, su criterio con el resultado que corresponda.

### M11 — Casos negativos de la anulación lógica
Líneas 1262, 1280, 1288, 1324 y 1356.
- **AC-GEN-04** (RN-35, RF-AUD-03, RF-MNT-14, RF-ASG-07, RF-TIR-07, RF-VEH-09; condicionado a P47): Para mantenimientos, inspecciones, asignaciones, movimientos de llanta y lecturas de kilometraje (estas solo si P47 lo admite):
  - (a) sin motivo, o con motivo vacío o de solo espacios: se rechaza;
  - (b) un rol no autorizado por P47, incluidos GER y CON: se rechaza sin cambios;
  - (c) volver a anular algo anulado: se rechaza y la primera anulación queda intacta;
  - (d) un registro anulado no se edita;
  - (e) un DELETE por la API se rechaza y el registro sigue en la base de datos;
  - (f) lo anulado no cuenta en cálculos, indicadores, inspecciones pendientes ni reglas de asignación, y sigue visible y marcado en los historiales.
- **AC-MNT-09 (añadir)**: al anular el último mantenimiento del tipo T (K0 = 60.000) teniendo uno anterior a 50.000, el restante se recalcula desde 50.000.

## 3. Hallazgos MINOR

- **m1 — RF sin criterio (apartado 1).** Texto propuesto:
  - AC-DOC-05 (RF-DOC-04, SUP-05; condicionado a P30): al renovar, el documento anterior pasa al historial y el estado refleja el nuevo.
  - AC-DOC-06 (RF-DOC-03, RN-38, RN-30; condicionado a P30 y P40): un documento vencido o ausente genera una única alerta "Documentación pendiente"; al renovarse, la alerta se resuelve según P23.
  - AC-MNT-11 (RF-MNT-02, RN-40): un tipo añadido por el ADS se puede elegir sin desplegar; un tipo desactivado ya no se elige y los históricos lo conservan.
  - AC-MNT-12 (RF-MNT-03; condicionado a P11): un preventivo ligado a una regla del plan reinicia el cálculo de esa regla; el efecto de un correctivo del mismo tipo lo fija P11.
  - AC-MNT-13 (RF-MNT-06; condicionado a P12): se pueden adjuntar varios archivos y un formato no permitido se rechaza.
  - AC-MNT-14 (RF-MNT-10): un plan desactivado no calcula ni alerta, y cambiar un intervalo no modifica los mantenimientos registrados.
  - AC-MNT-15 (RF-MNT-11, RN-06; condicionado a P41): sin mantenimiento previo, el restante parte del valor de P41 y nunca queda en blanco ni da error.
  - AC-MNT-16 (RF-MNT-15; condicionado a P37): el calendario.
  - AC-DRV-06 (RF-DRV-03): el ADS mantiene el catálogo de categorías.
  - AC-DRV-07 (RF-DRV-06; condicionado a P19 y P48): un usuario con rol CON sin conductor vinculado no ve ninguna asignación.
  - AC-DRV-08 (RF-DRV-07): un conductor desactivado no se puede asignar y su historial sigue visible.
  - AC-ASG-16 (RF-ASG-01): se rechazan una devolución prevista anterior a la salida y un combustible fuera de rango (P21).
  - AC-ASG-17 (RF-ASG-11; condicionado a P5 y C21).
  - AC-ALR-11 (RF-ALR-02, DU-5): en la Fase 4 solo existen los tipos de kilometraje.
  - AC-USR-11 (RF-USR-02): el ADS crea un usuario con rol; un usuario con historial no se borra.
  - AC-INF-10 (RF-INF-05): un operador ajeno al equipo arranca, para, respalda y restaura siguiendo solo la documentación.
  - AC-UI-01 (RF-UI-03, RF-UI-04): el error del backend aparece junto a su campo, y cada uno de los 5 estados tiene un indicador con texto, no solo con color.
- **m2 — Configurabilidad (líneas 1276, 1287 y 1309).** Ningún criterio fija como definitivo un valor de ejemplo: la convención de la línea 1248 lo cumple, y el 75 % de AC-TIR-02 es un resultado calculado, no un umbral. Pero las pruebas de configuración solo pueden fallar si usan valores distintos de los de ejemplo:
  - AC-TIR-04: umbrales de 60, 80 y 95 %; una llanta al 65 % alerta y una al 59 % no.
  - AC-DRV-03: hitos de 4 y 2 meses; hay aviso en D−4 meses y ninguno en D−6 meses.
  - AC-MNT-05: intervalos de 7.300 y 12.500.
  - AC-ALR-12 (RF-ALR-08): se rechazan los umbrales a 0, negativos, por encima del 100 %, no crecientes o repetidos, y se configuran sin desplegar la antelación de mantenimiento, documentos y garantías.
  - AC-GEN-03 (RN-05, RNF-15): cambiar cada parámetro de negocio a un valor distinto del de ejemplo cambia el comportamiento observable.
- **m3 — Falta la marca "condicionado a PN" en el encabezado**, aunque el cuerpo lo menciona o la dependencia existe:
  - AC-VEH-01 (P4, P35), AC-VEH-03 (P5, P24), AC-VEH-09 (P35)
  - AC-DOC-02 (P30)
  - AC-MNT-09 (P47)
  - AC-INS-01 (P24), AC-INS-03 (P18, P48), AC-INS-04 (P10, P26, P46), AC-INS-09 (P18)
  - AC-DRV-04 (P23), AC-DRV-05 (P24, P32)
  - AC-ASG-01 (P20), AC-ASG-11 (P47)
  - AC-ALR-02 (P23)
  - AC-USR-02 (P24)
- **m4 — Trazabilidad:**
  - AC-VEH-09 (línea 1262) cita RN-35, que no incluye vehículos; debe citar RF-VEH-11.
  - AC-DOC-03 (línea 1268) no cita RN-38 ni RN-30.
  - AC-USR-07 (línea 1351) solo cita P46; le faltan RF-VEH-08, RF-ASG-02, RF-INS-09, RN-02, RN-28 y RN-29.
  - AC-MNT-08 y AC-ASG-04 no citan RN-39; AC-ALR-06 no cita RN-30.
  - AC-DSH-05 no cita ningún RF.
  - AC-ASG-07 (línea 1320) exige enumerar todas las reglas incumplidas, cuando RF-ASG-05 habla de "la regla incumplida". Hay que ajustar el RF o el criterio (requirements-analyst).
- **m5 — Criterios poco verificables:**
  - AC-INS-09: "teléfono de gama media" debe concretarse como viewport de 360×800 px en Chrome Android, con scrollWidth ≤ ancho de la ventana, y el borrador debe sobrevivir a una recarga sin conexión.
  - AC-INF-01: "responde" debe ser que el healthcheck da 200 en menos de N minutos.
  - AC-INF-04: comparar el checksum de todos los archivos, no una muestra.
  - AC-DSH-05: elegir una sola salida por indicador ("sin datos" o cero).
  - AC-GEN-01: es demasiado amplio para un solo criterio; cada criterio [SO] debería llevar su prueba de integración por la API.
- **m6 — Faltan el tipo de prueba, los datos de prueba y las marcas [SO], [R3] y datos personales.** Propuesta:
  - Unitarias: cálculos de VEH, MNT, TIR, DRV y DOC; intervalos de ASG; clave de deduplicación de alertas.
  - Integración (API y PostgreSQL efímero con reloj congelado): todos los criterios [SO], USR, AUD, concurrencia y AC-INF-06.
  - Extremo a extremo: AC-VEH-10, AC-INS-01, AC-INS-09, AC-USR-06, DSH, AC-TIR-08, AC-INF-08 y AC-ALR-05.
  - Operativas, con evidencia: AC-INF-01, 02, 04, 05 y 07.
  - Datos de prueba: placas TST-0001 y siguientes, nombres y cédulas ficticios generados (nunca reales), un usuario por rol, archivos de prueba (PDF, JPG, HTML disfrazado, archivo mayor que el límite) y ninguna foto de personas reales.
  - Marcar [SO] en VEH-03 a VEH-05 y VEH-11 a VEH-15, MNT-07, TIR-03, TIR-07, INS-04 a INS-07, DRV-02, DOC-04 y todos los ASG.
  - Marcar datos personales en DRV-01, DRV-05, INS-03, AUD-01 y USR-*.
- **m7 — AC-VEH-02 (línea 1255):** faltan el número de motor; la normalización de placas (mayúsculas, guiones y espacios); que se pueda reutilizar la placa de un vehículo anulado; y que, con dos altas simultáneas con la misma placa, solo una tenga éxito.
- **m8 — Auditoría (líneas 1354 y 1357):**
  - Si la operación falla, no queda auditoría; si la auditoría falla, la operación no se confirma (RNF-05).
  - La auditoría tampoco se puede cambiar desde el panel de administración de Django.
  - Una cabecera X-Forwarded-For enviada por el cliente no se registra como IP salvo que venga de un proxy de confianza.
- **m9 — Fallos de dependencias:** con la base de datos caída, el disco lleno al subir un archivo o el almacenamiento no disponible, el error se devuelve sin detalles internos (AC-GEN-02) y no se guardan registros a medias.
- **m10 — Requisitos que no se pueden comprobar o están incompletos** (para requirements-analyst):
  - Si una corrección puede dejar el kilometraje por debajo de una lectura válida anterior (P5).
  - Qué pasa con el estado "Asignado" y con el kilometraje al anular una asignación activa (P20 y P47).
  - Si los vehículos fuera de servicio o dados de baja deben inspección semanal (P15).
  - Si se admite un mantenimiento con fecha futura (P11).
  - Si K0 es el último mantenimiento por fecha o por kilometraje (P41 y P5).
  - Si el hito "al vencer" es el día D o D+1, y cómo se calcula D−N meses a fin de mes.
  - Qué significa "fecha de vencimiento" en las licencias: no hay una pregunta equivalente a P30.
  - Si el número de umbrales de llanta es configurable.
  - RF-VEH-03 da a la GER acceso a consultar vehículos, y §11 no se lo da.

## INFORME
TASK-ID: TASK-002
Agente: test-analyst
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (incorporar a la sección Criterios de aceptación de TASK-002 los criterios reescritos y nuevos de este informe; lo hace requirements-analyst)
Archivos tocados:
- ninguno
Comandos ejecutados:
- ninguno (solo lectura con Read, Grep y Glob)
Hallazgos:
- [MAJOR] project-management/tasks/TASK-002.md:1256-1258,1321-1322 — kilometraje: faltan lectura igual, concurrencia, restricción en base de datos, otras fuentes con valor menor y recálculo y alertas tras la corrección (M1) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:279 — RF-VEH-02 sin criterio; la modificación de datos puede saltarse RN-01 (M2) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1314,1319,1323 — asignaciones solapadas: faltan límites exactos, concurrencia por conductor y asignaciones futuras del vehículo (M3) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1317,1321 — licencia que vence durante la asignación y revalidación observable en la entrega (M4) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1274,1278,1285-1286,1308 — umbrales exactos de llantas (75 %, 90 % y 100 %), mantenimiento e hitos de licencia; consumo por encima del 100 % y vida útil 0 (M5) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1330 — deduplicación: faltan ejecuciones concurrentes, eventos distintos y resolución manual con la condición aún presente (M6) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1298 — intento de modificar una inspección finalizada: solo se prueba con el conductor y no se cubren fotos, otros roles ni la vuelta a borrador (M7) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1267,1279,1299,1317 — zona horaria America/Guayaquil: falta la frontera UTC/local y AC-DOC-02 se contradice (M8) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1325,1345-1350 — permisos en el backend: acceso a recursos de otros conductores en inspecciones, novedades y archivos (RF-USR-06), cambio de rol con sesión activa, intentos fallidos, archivos, XSS y CSRF (M9) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:589-598,1269 — las reglas [SO] pendientes de decisión, salvo P31, no tienen criterio de control (M10) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1262,1280,1288,1324,1356 — faltan los casos negativos de la anulación lógica (M11) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1243-1369 — RF y RN-05 sin criterio, con el texto propuesto (m1) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1276,1287,1309 — las pruebas de configurabilidad solo fallan si usan valores distintos de los de ejemplo (m2) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1254-1351 — falta la marca "condicionado a PN" en 18 criterios (m3) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1262,1268,1320,1351 — trazabilidad incorrecta o incompleta; AC-ASG-07 exige más que RF-ASG-05 (m4) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1303,1341,1362,1365 — términos no medibles (m5) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1245-1251 — faltan tipo de prueba, datos de prueba y marcas [SO], [R3] y datos personales (m6) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1255 — duplicados: motor, normalización, reutilización tras anulación y concurrencia (m7) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1354,1357 — auditoría: atomicidad, panel de administración de Django y falsificación de la IP (m8) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1251 — fallos de dependencias externas sin criterio (m9) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:280,309,332 — requisitos incompletos que impiden cerrar algunos criterios (m10) → requirements-analyst
Pendientes:
- requirements-analyst incorpora los criterios propuestos y responde los puntos de m10; después, test-analyst vuelve a revisar.
- Escalado a technical-lead: el riesgo de seguridad operativa es mayor de lo declarado (M10) y las Fases 3 y 6 necesitan entornos de prueba con reloj congelado, PostgreSQL efímero y concurrencia real, que hoy no existen.
- Escalado a technical-lead: TASK-002.md tiene cambios sin confirmar respecto al commit 9167192; hay que confirmar qué versión es la evidencia.
