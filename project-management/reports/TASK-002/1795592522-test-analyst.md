<!-- capturado por capture-report.sh · 2026-11-25 02:42:02 · evento=PostToolUse · agent_id=a991675249913530c -->
He hecho la tercera revisión de los criterios de aceptación de TASK-002 y la apruebo. Los 7 MAJOR de mi segunda revisión están resueltos en el propio archivo: ISSUE-010, ISSUE-011 e ISSUE-012 quedan cerrados. Los 8 MINOR (m-a a m-h) también están incorporados. Quedan 4 MINOR nuevos y ningún MAJOR.

Revisé `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\project-management\tasks\TASK-002.md`, sección Criterios de aceptación (líneas 1558-1915), y la contrasté con RF-ENG-01 a 06 (líneas 361-366), P57 y P63 (líneas 1258-1286) y la sección 4 (línea 720). No tenía shell, así que no pude ejecutar `git diff`: leí el archivo tal como está en 4d87829, con el árbol limpio. No he modificado nada.

## 1. Los tres ISSUE
**ISSUE-010 (E1 a E5): resuelto.**
- **E1:** AC-ENG-02 (líneas 1619-1631) tiene todos los casos que propuse:
  - los límites 2027-03-04 10:00, 18:00 exactas (según P20) y 18:01;
  - el retroactivo abierto y el enganche cerrado anulado;
  - la motorizada como remolcada, la unidad a sí misma y la remolcada a remolcada (según P55);
  - la duración cero (según P57).
  - Añade además el desenganche con kilometraje o fecha anteriores al enganche, que cumple RF-ENG-06.
- **E2:** AC-ENG-09 (líneas 1642-1647) está completo, con prueba de integración en transacciones reales.
- **E3:** AC-ENG-10 (líneas 1648-1654) está presente. Tiene un matiz que dejo como MINOR (n-1).
- **E4:** AC-ENG-11 (líneas 1655-1660) está presente, y el hueco del requisito ya figura en RF-ENG-01 y en la subpregunta de P57 (línea 1267). Matiz en n-1.
- **E5:** AC-ENG-12 (líneas 1661-1664) está presente: el primer caso se apoya en DU-10, y los demás están condicionados a P57 y DB-12.

**ISSUE-011 (D1): resuelto.** AC-DRV-09 está reescrito (líneas 1769-1779):
- Los casos de 3.500, 3.501, C+E, 8.000 y 3.500,4 kg usan la opción (a) de P7 solo como dato de la prueba, y se reescriben si P7 elige otra.
- El tipo sin fila queda condicionado a P7 [SO] (DB-8 parte 2) y no se trata como aprobado ni el rechazo ni el permiso.
- Las filas que se solapan van a P7.
- La entrega revalida la categoría.
- El requisito RF-DRV-09 y P7 recogen los límites inclusivos, el tipo sin fila y los solapes.

**ISSUE-012 (C1): resuelto.** AC-DOC-09 (líneas 1685-1692) está completo, condicionado a P23 y P30, con DU-8 y RN-42. Además prevé reescribirse si P30 elige deducir la exigencia en vez de marcarla.

## 2. Los MINOR de la segunda revisión
Todos están en el archivo:
- **m-a:** AC-ENG-07 tiene fechas y consultas (línea 1636); AC-ENG-04 prueba la anulación que baja de 2.400 a 1.600 (línea 1633).
- **m-b:** AC-ASG-13 (línea 1825) cita RF-DRV-12, incluye P55 y P57, dice «no se inicia» y coincide con la línea 720. AC-ENG-03, AC-ENG-06 y AC-INS-11 lo citan.
- **m-c:** AC-INS-09 pide la resolución en píxeles que fije P58 (línea 1750).
- **m-d:** AC-DRV-10 y AC-DRV-11 tienen todos los casos, y AC-DRV-11 lleva [DP] (líneas 1780-1794).
- **m-e:** AC-DRV-12 (29 de febrero y vigencia de 3 años) y AC-DRV-01 (los puntos iniciales nuevos no alteran a los conductores existentes).
- **m-f:** AC-DOC-06 y AC-DOC-07 cubren la aplicabilidad negativa y el documento de empresa ausente. AC-MNT-17 (5.799 y 5.800) y AC-TIR-12 (12.000 + 10.000 + 8.000 = 30.000; con 322.999, 74,9975 %) dan cifras, y las he recalculado: son correctas.
- **m-g:** las marcas están en AC-ENG-08, AC-USR-03 a 05 y AC-DRV-07; AC-ENG-01 está condicionado a P24 y P57, y AC-DOC-04 a P53 y P54.
- **m-h:** AC-ASG-09 prueba Kf = Ki (se acepta) y Ki − 1 (se rechaza); AC-AUD-03 incluye enganches, movimientos de llanta y puntos; el enganche de una unidad dada de baja pasa a P63.

## 3. Reglas [SO] pendientes
- **AC-ASG-13** incluye las nueve: P5, P7, P51, P53, P54, P56, P57, P60 y P63.
- **P51:** AC-DRV-11 solo genera la alerta y remite el efecto a P51.
- **P53 y P54:** AC-DOC-04, AC-ASG-05 y AC-ASG-18 están condicionados.
- **P56:** AC-INS-05 y AC-INS-11 están condicionados.
- **P60:** AC-DOC-02, AC-MNT-08, AC-DRV-02, AC-DRV-12 y AC-ASG-04 están condicionados. AC-ASG-15 vale con cualquier opción.
- **P63:** solo aparece en AC-ASG-13, y RF-ENG-01 lo remite a P63.
- **P5 y P7:** condicionados en todos los criterios que los usan.

La única reserva es de redacción (n-1): ningún criterio implanta una regla abierta y la convención de la línea 1562 se aplica a todos.

## 4. Hallazgos nuevos (todos MINOR)
- **n-1 (líneas 1648-1660, AC-ENG-10 y AC-ENG-11):** algunos casos se leen como reglas aprobadas, aunque RF-ENG-01 y RF-ENG-04 los dejan en P57 [SO]. La convención de «condicionado» los cubre, así que no es MAJOR, pero conviene aclararlo.
  - En AC-ENG-10, la frase final solo deja abierto el caso de 201.400. Eso sugiere que el recálculo a 2.200 y que RN-01 no se aplique al remolcado ya están decididos, cuando P57 pregunta precisamente si esa bajada se admite sin RN-02.
  - En AC-ENG-11, el rechazo con 200.900 km da por aprobada la regla de coherencia, que P57 aún pregunta.
  - El texto de esos dos casos lo propuse yo en la segunda revisión, así que la ambigüedad es en parte mía.
  - Propuesta: terminar ambos criterios con «Hasta que P57 responda, ninguna prueba trata como aprobada ninguna de estas opciones (AC-ASG-13)».
- **n-2 (línea 1777 frente a línea 1811):** AC-DRV-09 remite a AC-ASG-08 para la revalidación en la entrega, pero AC-ASG-08 no menciona el cambio de peso ni de categoría. Hay que añadir ese caso a AC-ASG-08, o quitar la remisión, porque AC-DRV-09 ya lo prueba.
- **n-3 (`.worktrees/TASK-001/.claude/rules/stack/testing.md:57`):** el patrón de concurrencia dice que «exactamente uno confirma y el otro recibe el error o espera». No encaja con dos criterios en los que lo correcto es que ambas operaciones se apliquen:
  - AC-DRV-10: dos cambios de puntos simultáneos, sin perder ninguno;
  - AC-ENG-09, tercer caso: desenganche simultáneo a una lectura, con un resultado igual al de un orden secuencial.
  - Además, la lista de invariantes y la obligatoriedad por fase (Fases 3 y 6) no incluyen los puntos de licencia (Fase 5), la placa duplicada (AC-VEH-02) ni la doble finalización de una inspección (AC-INS-04).
  - Corresponde a software-architect.
- **n-4 (sin línea concreta):** `testing.md` vive aún en el worktree de TASK-001 (commit 79096de). Es una regla de stack que solo el usuario aprueba, y no cuenta hasta que se integre.

## 5. Entorno de pruebas
Con los matices de n-3, el `testing.md` de TASK-001 cubre lo que necesitan los criterios:
- **PostgreSQL efímero** (línea 27): PostgreSQL 18 desde las migraciones y nunca SQLite. Cubre AC-VEH-11, AC-ENG-09, AC-DRV-10 y AC-VEH-12; para este último, la línea 58 añade las pruebas de restricciones y disparadores por nombre.
- **Reloj congelado** (líneas 24-26): puerto de reloj en `core`, `time-machine`, medianoche de Guayaquil y registros con fecha atrasada. Cubre AC-DOC-02, AC-MNT-08, AC-DRV-02, AC-DRV-12, AC-ASG-04, AC-ASG-15, AC-INS-05 y AC-ENG-07. Para fijar el servidor en UTC, como pide la línea 1567, basta con la configuración de prueba.
- **Concurrencia real** (línea 57): dos conexiones y dos transacciones, sincronizadas con `threading.Barrier`, sin `sleep` y con el marcador `concurrency`. Cubre AC-VEH-11, AC-ENG-02 y AC-ENG-09; para AC-DRV-10 y el tercer caso de AC-ENG-09, ver n-3.

Retiro el escalado a technical-lead, salvo n-3 y n-4. Como dices, el entorno no tiene que estar montado en esta fase.

## INFORME
TASK-ID: TASK-002
Agente: test-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- ninguno
Comandos ejecutados:
- ninguno (solo Read, Grep y Glob; árbol limpio en 4d87829)
Hallazgos:
- [MINOR] project-management/tasks/TASK-002.md:1648-1660 — AC-ENG-10 (recálculo a 2.200; RN-01 no aplicado al remolcado) y AC-ENG-11 (rechazo con 200.900 km) se leen como reglas aprobadas de P57 [SO]; añadir la cláusula «hasta que P57 responda» a los dos criterios enteros (n-1) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1777,1811 — AC-DRV-09 remite a AC-ASG-08 para la revalidación de la categoría en la entrega, pero AC-ASG-08 no la incluye (n-2) → requirements-analyst
- [MINOR] .worktrees/TASK-001/.claude/rules/stack/testing.md:57 — el patrón de concurrencia supone que siempre falla una de las dos operaciones; no cubre los casos en que ambas deben aplicarse (AC-DRV-10, AC-ENG-09 tercer caso) y deja fuera los puntos de licencia (Fase 5), AC-VEH-02 y AC-INS-04 (n-3) → software-architect
- [MINOR] .worktrees/TASK-001/.claude/rules/stack/testing.md — regla de stack pendiente de aprobación del usuario y de integración; hasta entonces no cubre el escalado (n-4) → technical-lead
Pendientes:
- ISSUE-010, ISSUE-011 e ISSUE-012 se pueden cerrar: están resueltos en el archivo
- n-1 y n-2 son correcciones de redacción, que no impiden VERIFIED
- n-3 se puede incorporar en TASK-001 antes de aprobar testing.md

