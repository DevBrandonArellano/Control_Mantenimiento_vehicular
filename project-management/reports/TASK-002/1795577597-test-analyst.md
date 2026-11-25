<!-- capturado por capture-report.sh · 2026-11-24 22:33:17 · evento=PostToolUse · agent_id=a67d52dc18b2aba58 -->
He hecho la segunda revisión de los criterios de aceptación de TASK-002. Los 21 hallazgos de mi primera revisión (M1 a M11 y m1 a m10) están resueltos en el propio archivo, no solo en la tabla de correspondencia. Ningún criterio da por aprobada una regla [SO] pendiente y no queda ninguno que dependa de móvil, teléfono o borrador local. Aun así no los puedo aprobar: la cobertura nueva de enganche (ENG), de categoría por peso (DRV-09) y del certificado MTOP deja 7 hallazgos MAJOR. Hay además 8 MINOR.

No pude ejecutar `git diff`: en esta sesión solo tenía Read, Grep y Glob. Revisé `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\project-management\tasks\TASK-002.md` directamente (sección Criterios de aceptación, líneas 1480-1754), contrastada con RF-VEH-13 a 16, RF-ENG, RF-DOC y RF-DRV-08 a 12 (líneas 341-438), la tabla de reglas RN-01 a RN-46 y la lista «Reglas que NO existen» (líneas 642-714). El árbol estaba limpio al empezar la sesión, así que lo leído coincide con 77b99f6. No he modificado ningún archivo.

## 1. Hallazgos de la primera revisión (M1 a M11 y m1 a m10)
Todos están incorporados en el archivo:
- **M1, M2:** AC-VEH-03 a 05 y AC-VEH-11 a 15.
- **M3, M4:** AC-ASG-01, 06, 08, 10, 14 y 15.
- **M5:** AC-TIR-03, 10 y 11, AC-MNT-03 y 07, AC-DRV-02. El 74,9975 % de AC-TIR-03 es correcto.
- **M6:** AC-ALR-08 a 10.
- **M7:** AC-INS-04.
- **M8:** AC-DOC-02, AC-MNT-08, AC-ASG-04 y AC-INS-05.
- **M9:** AC-USR-08 a 10, AC-INF-09, AC-GEN-05 y AC-USR-02.
- **M10:** AC-ASG-13.
- **M11:** AC-GEN-04 y AC-MNT-09.
- **m1 a m10:** también están. Acepto que no se incorpore el viewport de 360 px de m5, porque DU-9 lo deja sin efecto.
- **Una sola reserva:** AC-INS-09 (línea 1619) dice «en su resolución mínima», pero ni P58 ni RNF-12 piden fijar esa resolución (va como MINOR m-c).

## 2. Comprobaciones pedidas
- **Reglas [SO] pendientes:** ningún criterio da por aprobadas P51, P53 a P57 ni P60.
  - AC-ASG-15 (segunda viñeta) y AC-ASG-04 («venció ayer») se cumplen con cualquier opción de P60.
  - AC-DRV-11 solo alerta y no supone ningún bloqueo (P51).
  - AC-DOC-04 se apoya en DU-8, que ya está decidida.
- **AC-ASG-13** incluye las siete preguntas: P51, P53, P54, P55, P56, P57 y P60. Le quedan huecos menores (m-b).
- **Móvil y sin conexión:** «devolverla a borrador» (línea 1608) es el estado borrador del servidor (RF-INS-05), no un borrador local. «teléfono» en AC-DRV-05 es un dato del conductor. AC-UI-04 prueba que no hay service worker ni datos de negocio en el navegador.

## 3. Hallazgos MAJOR, con el texto propuesto (dueño: requirements-analyst)

**E1 — Solapes de enganche sin límites exactos ni anulados** (línea 1540, AC-ENG-02). «Un período que se solape con otro ya cerrado» no da datos ni fronteras. Añadir a AC-ENG-02:
> Dado TST-0020 con un enganche cerrado a TST-0010 del 2027-03-01 08:00 al 2027-03-05 18:00:
> - un enganche nuevo a TST-0011 desde el 2027-03-04 10:00 se rechaza;
> - uno desde las 18:00 exactas del 2027-03-05 sigue la convención de P20 (recomendación: se acepta);
> - uno desde el 2027-03-05 18:01 se acepta;
> - un enganche retroactivo abierto, sin fin, desde el 2027-02-28 se rechaza.
>
> Si el enganche cerrado está anulado, el enganche del 2027-03-04 se acepta (RF-ENG-06: «no anulado»). Se rechazan también:
> - enganchar una unidad motorizada como remolcada;
> - enganchar una remolcada a otra remolcada, salvo que P55 lo admita;
> - enganchar una unidad a sí misma;
> - un desenganche con fecha igual a la de inicio y 0 km, que sigue P57.

**E2 — Enganche y desenganche concurrentes** (línea 1540). Solo se prueba la concurrencia de dos enganches. Nuevo criterio:
> **AC-ENG-09** (RF-ENG-03, RF-ENG-06, RN-43, RN-37) [SO]: Dado TST-0020 enganchado a TST-0010:
> - Con dos desenganches simultáneos, solo uno cierra el período y el otro se rechaza; queda un único fin.
> - Con un desenganche de TST-0010 y un enganche a TST-0011 simultáneos, nunca quedan dos enganches abiertos: o se aplican en orden desenganche → enganche, o se rechaza el enganche.
> - Con un desenganche simultáneo a una lectura confirmada de TST-0010, el kilometraje derivado final es el mismo que con cualquier orden secuencial coherente con las fechas.
>
> Tipo: integración con transacciones reales.

**E3 — Corrección del cabezal con un enganche abierto** (línea 1544). AC-ENG-06 solo cubre períodos cerrados. Con un enganche abierto, RF-ENG-04 usa el kilometraje actual del cabezal, así que una corrección hace bajar el kilometraje del remolcado y puede dejar un segmento negativo. Nuevo criterio:
> **AC-ENG-10** (RF-ENG-04, RF-ENG-05, RF-VEH-08, RN-44; condicionado a P5, P23 y P57) [SO]: Dado TST-0020 enganchado (abierto) a TST-0010 desde 201.500, con el actual del cabezal en 201.900 y el derivado del remolcado en 2.400:
> - cuando se aprueba la corrección del cabezal a 201.700, el derivado pasa a 2.200, y el restante del plan y el desgaste de las llantas del remolcado se recalculan;
> - las alertas del remolcado que solo provocó el valor anterior se tratan según P23, igual que en AC-VEH-14;
> - cuando la corrección pedida es 201.400, inferior al kilometraje de inicio del enganche abierto, el resultado sigue P57 o P5 (rechazar la corrección o exigir corregir el enganche) y nunca queda un segmento con kilometraje negativo;
> - la bajada del derivado no se rechaza por RN-01 del remolcado salvo que P57 lo decida.

**E4 — Coherencia del kilometraje declarado en el enganche con el historial del cabezal** (líneas 1539-1540; hueco del requisito RF-ENG-01). Hoy un enganche puede declarar 201.200 km cuando el cabezal ya tenía confirmados 201.500 en una fecha anterior, o un desenganche puede declarar más kilómetros de los que el cabezal tiene confirmados. El kilometraje derivado quedaría inflado o desfasado. El requisito no dice si ese valor debe cuadrar con las lecturas del cabezal ni si crea una lectura. requirements-analyst debe incluirlo en P57 o en P5. Criterio condicionado:
> **AC-ENG-11** (RF-ENG-01, RF-ENG-04, RN-37, RN-01; condicionado a P5 y P57) [SO]: Dadas lecturas confirmadas de TST-0010 de 201.000 el 2027-03-05 12:00 y de 201.500 el 2027-03-06 08:00, un desenganche el 2027-03-05 18:00:
> - con 200.900 km se rechaza (inferior a la última lectura anterior);
> - con 201.600 km se rechaza o registra una lectura del cabezal, según P57 y P5;
> - con 201.200 km se acepta.
>
> En ningún caso el kilometraje del enganche baja el actual del cabezal.

**E5 — Hubodómetro y lecturas manuales en remolcadas** (líneas 1510 y 1544). AC-VEH-01 solo comprueba que no hay lecturas tras el alta. Nadie prueba que la API rechace una lectura manual de una remolcada sin hubodómetro (RF-VEH-16); sin esa prueba, una petición directa se salta el kilometraje derivado. Nuevo criterio:
> **AC-ENG-12** (RF-VEH-06, RF-VEH-07, RF-VEH-16, RN-01, RN-44; condicionado a P57) [SO]:
> - Dado TST-0020 sin hubodómetro, una lectura manual enviada directamente a la API se rechaza y no crea registro.
> - Dado TST-0021 con hubodómetro en 30.000, una lectura de 29.999 se rechaza como en AC-VEH-04 y una de 30.400 se acepta; con enganches abiertos, sus cálculos usan la fuente que fije P57 y la prueba la documenta.
> - Instalar o retirar un hubodómetro en una unidad existente sigue P57.

**D1 — Límites exactos de peso en la categoría de licencia** (línea 1638, AC-DRV-09). Solo se prueba un rígido de 8.000 kg; un error del tipo «≥» en lugar de «>» pasaría. Texto reescrito:
> **AC-DRV-09 (reescrito)** (RF-DRV-09, RN-20, RN-45; condicionado a P7, P35 y P53) [SO]: Dada la correspondencia de prueba «camión rígido ≤ 3.500 kg → C o E; camión rígido > 3.500 kg → E» (datos de prueba, no la tabla de P7):
> - un rígido de 3.500 kg con un conductor que solo tiene C: se acepta;
> - uno de 3.501 kg con solo C: se rechaza nombrando RN-20 y la categoría exigida;
> - uno de 3.501 kg con un conductor que tiene C y E: se acepta;
> - uno de 8.000 kg con solo C: se rechaza;
> - si P35 admite decimales, 3.500,4 kg con solo C: se rechaza (se compara sin redondear);
> - una unidad de un tipo sin fila en la correspondencia (el «TST tipo» de AC-VEH-16): se rechaza la asignación, por denegar por defecto, salvo que P7 decida otra cosa;
> - el ADS no puede guardar filas que se solapen para un mismo tipo (SUP-12);
> - si el peso de la unidad cambia entre la autorización y la entrega, la entrega revalida la categoría (AC-ASG-08).
>
> Cuando el ADS cambia la correspondencia, la siguiente validación usa la nueva sin desplegar código. Tipo: unitaria e integración por la API.
>
> Requisito: RF-DRV-09 no dice si los límites de cada fila son inclusivos ni qué pasa con un tipo sin fila. requirements-analyst lo añade a P7.

**C1 — El certificado MTOP condicional no tiene criterio** (líneas 1549 y 1560). RF-DOC-01 y RF-DOC-06 dicen «solo si excede la Tabla», con P30 abierta, y ningún criterio lo prueba. Nuevo criterio:
> **AC-DOC-09** (RF-DOC-01, RF-DOC-02, RF-DOC-03, RF-DOC-06; condicionado a P23 y P30): Dados TST-0020 y TST-0021, cuando el ADF marca solo TST-0020 como unidad que requiere el certificado de operación del MTOP (o se cumple la condición que fije P30):
> - TST-0020 sin certificado figura como «ausente» y tiene una única alerta «Documentación pendiente»;
> - TST-0021 no lo muestra como aplicable, no figura como ausente y no genera alerta;
> - al quitar la marca, TST-0020 deja de figurar como ausente y la alerta se resuelve según P23;
> - ninguna asignación se rechaza por el certificado (DU-8);
> - el sistema no deduce la exigencia del peso ni de la configuración MTOP salvo que P30 lo decida.

## 4. Hallazgos MINOR
- **m-a (línea 1545, AC-ENG-07):** remite a «los enganches de AC-ENG-04», que no tienen fechas, así que no se puede ejecutar tal cual. Fijar estas fechas:
  - TST-0010: del 2027-03-01 08:00 al 2027-03-05 18:00;
  - TST-0011: del 2027-03-07 08:00 al 2027-03-09 18:00;
  - TST-0010: abierto desde el 2027-03-10 08:00.

  Consultas: el 2027-03-03 → TST-0010; el 2027-03-06 → ninguno; el 2027-03-05 a las 18:00 → P20; el 2027-03-12 → TST-0010. En AC-ENG-04, añadir que al anular el segmento de TST-0011 el derivado pasa de 2.400 a 1.600.
- **m-b (línea 1669, AC-ASG-13):**
  - A la lista le faltan «qué tipos de unidad pueden remolcar» (P55) y «correcciones del cabezal que afectan a un remolcado» (P57).
  - No cita RF-DRV-12.
  - Dice «no se da por VERIFIED», mientras que la línea 714 dice que la fase «no se inicia». Hay que alinearlo con «no se inicia», al menos para P55 y P57, que son BLOQUEA-INICIO de la Fase 3.
  - Siendo un criterio de la Fase 6, conviene que AC-ENG-03, AC-ENG-06 y AC-INS-11 lo citen.
- **m-c (línea 1619, AC-INS-09):** «resolución mínima» no es medible. Hay que añadir que P58 fija la resolución mínima en píxeles.
- **m-d (líneas 1639-1640, AC-DRV-10 y 11):**
  - AC-DRV-10:
    - un saldo de 0 se acepta;
    - −1, 24,5, vacío o no numérico se rechazan;
    - el máximo sigue P52;
    - un cambio sin origen se rechaza;
    - CON o GER que registran puntos por la API son rechazados [R3];
    - PUT o DELETE sobre el historial se rechazan;
    - con dos cambios simultáneos, el valor anterior de uno es el nuevo del otro.
  - AC-DRV-11:
    - sin umbral configurado no se genera ninguna alerta ni error (no hay valor por defecto, RF-DRV-11);
    - una bajada de 11 a 3 en una sola actualización da una única alerta;
    - una subida de 10 a 15 resuelve la alerta según P23;
    - subir el umbral a 20 con un saldo de 15 alerta en la siguiente evaluación.
  - AC-DRV-11 y AC-DRV-12 deben llevar [DP].
- **m-e (línea 1641, AC-DRV-12):** añadir el caso de una emisión del 2028-02-29 (+5 años sin 29 de febrero, ligado a la regla de fin de mes de P60) y una vigencia configurada distinta de 5 años (AC-GEN-03). En AC-DRV-01, añadir que cambiar los puntos iniciales no altera el saldo de los conductores existentes.
- **m-f (líneas 1559-1560 y 1580, AC-DOC-06, AC-DOC-07 y AC-MNT-17):**
  - AC-DOC-07:
    - un tractocamión no muestra «TST documento» como aplicable ni como «ausente», y no genera alerta;
    - registrar ese tipo en un tractocamión se rechaza, igual que un tipo de empresa en una unidad o viceversa;
    - un adjunto en un tipo que no lo admite se rechaza;
    - cambiar la aplicabilidad no borra los documentos ya registrados;
    - un tipo sin antelación configurada (P30 no la precarga) se comporta según P30.
  - AC-DOC-06: añadir el documento de empresa ausente (sin autorización de la ANT), que da una alerta relacionada con la empresa.
  - AC-MNT-17 no da cifras. Propuesta: con un intervalo de 7.300, K0 según P41 y «próximo» a 1.500, un derivado de 5.799 no es próximo y uno de 5.800 sí.
  - AC-TIR-12: detallar los segmentos por cabezal.
- **m-g (marcas):** les falta la marca indicada a estos criterios:
  - [SO]: AC-ENG-08 (línea 1546), porque altera RN-44.
  - [R3]: AC-USR-03, 04 y 05 (líneas 1715-1717).
  - [R3] y [DP]: AC-DRV-07 (línea 1636).
  - Condicionar a P24 y P57 el rol que registra el enganche en AC-ENG-01 (línea 1539).
  - Condicionar a P53 la parte de la remolcada de AC-DOC-04 (línea 1557).
- **m-h (líneas 1660 y 1728):**
  - AC-ASG-09 debe probar explícitamente Kf = Ki (se acepta).
  - AC-AUD-03 debe incluir los enganches, los movimientos de llanta y el historial de puntos.
  - Requisito pendiente para requirements-analyst: enganchar una unidad dada de baja o fuera de servicio no está definido (P54 o P35).

## INFORME
TASK-ID: TASK-002
Agente: test-analyst
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (requirements-analyst incorpora a la sección Criterios de aceptación de TASK-002 los criterios AC-ENG-09 a 12 y AC-DOC-09 y las reescrituras de este informe)
Archivos tocados:
- ninguno
Comandos ejecutados:
- ninguno (solo Read y Grep; no había herramienta de shell para `git diff`, así que revisé el archivo, que coincide con 77b99f6 porque el árbol estaba limpio)
Hallazgos:
- [MAJOR] project-management/tasks/TASK-002.md:1540 — solapes de enganche sin límites exactos, sin el caso de los períodos anulados y sin validar los tipos de unidad (E1) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1540 — no se prueba un enganche concurrente con un desenganche, ni dos desenganches concurrentes; falta AC-ENG-09 (E2) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1544 — corrección del cabezal con un enganche abierto: bajada del derivado y segmento negativo sin criterio; falta AC-ENG-10 (E3) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:360,1539 — el kilometraje del enganche y del desenganche no se contrasta con el historial del cabezal; hueco de requisito y falta AC-ENG-11 (E4) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1510,1544 — la API puede aceptar una lectura manual de una remolcada sin hubodómetro; casos del hubodómetro sin cubrir; falta AC-ENG-12 (E5) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1638 — AC-DRV-09 no prueba los límites de peso (3.500 frente a 3.501), el conductor con varias categorías, un tipo sin fila ni la revalidación en la entrega (D1) → requirements-analyst
- [MAJOR] project-management/tasks/TASK-002.md:1549,1560 — el certificado MTOP condicional no tiene criterio; falta AC-DOC-09 (C1) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1545 — AC-ENG-07 usa datos sin fechas; AC-ENG-04 no comprueba con cifras la anulación de un segmento (m-a) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1669,714 — AC-ASG-13: lista incompleta (tipos que remolcan, correcciones del cabezal), falta RF-DRV-12 y «no se da por VERIFIED» choca con «no se inicia» (m-b) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1619 — «resolución mínima» no es medible (m-c) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1639-1640 — puntos: faltan los límites de valor, los permisos, el umbral sin configurar, las bajadas de golpe y la marca [DP] (m-d) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1641,1624 — vigencia: 29 de febrero y valor configurable; puntos iniciales y conductores existentes (m-e) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1559-1560,1580,1599 — aplicabilidad negativa de los documentos, documento de empresa ausente, cifras en AC-MNT-17 y segmentos en AC-TIR-12 (m-f) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1539,1546,1557,1636,1715-1717 — marcas [SO], [R3] y [DP] y condicionados que faltan (m-g) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1660,1728 — Kf = Ki explícito; AC-AUD-03 sin enganches, movimientos de llanta ni puntos; enganche de una unidad dada de baja sin definir (m-h) → requirements-analyst
Pendientes:
- requirements-analyst incorpora E1 a E5, D1 y C1, y añade a P57, P5 y P7 los huecos de requisito de E4 y D1 (coherencia del kilometraje del enganche, límites inclusivos de la correspondencia, tipo sin fila). Después, test-analyst hace una tercera revisión.
- Escalado a technical-lead: las Fases 3 y 6 necesitan pruebas de concurrencia real (enganche y desenganche) y PostgreSQL efímero con reloj congelado. Sigue sin existir ese entorno de pruebas, que ya escalé en la primera revisión.

