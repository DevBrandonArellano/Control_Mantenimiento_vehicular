<!-- capturado por capture-report.sh · 2026-11-25 02:38:26 · evento=PostToolUse · agent_id=ac41a7fbb50888f7d -->
La segunda ronda de correcciones de TASK-002 está terminada. Ningún criterio da por aprobada una regla [SO] pendiente, y la sección 7 es ahora la única lista de preguntas: incluye las DB-1 a DB-15 en la tabla 7.3, y cada P afectada cita su DB-n. Solo edité el cuerpo de `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\project-management\tasks\TASK-002.md`, sin tocar el frontmatter ni el historial.

**Qué había dejado la sesión cortada.** Antes de editar nada busqué en el archivo con Grep:
- **Ya estaba hecho:** los requisitos (RF-ENG-01 a 06, RF-DRV-09), AC-GEN-04, AC-ENG-01 a 12, la sección 4 «Reglas que NO existen», UC-ADS-02 A2, toda la sección 7 (subpreguntas de P5, P7, P35 y P57; P63 nueva; P42, P43 y P59 reclasificadas) y la tabla 7.3.
- **Lo que he hecho yo:**
  - AC-DOC-04, 06 y 07; AC-DOC-09 nuevo.
  - AC-MNT-17, AC-TIR-12 y AC-INS-09.
  - AC-DRV-01, 07 y 09 a 12.
  - AC-ASG-09 y 13, y la cita en AC-ENG-03.
  - AC-AUD-03, AC-USR-03 a 05 y AC-UI-04.
  - El traslado de P58 a la Fase 5.
- No hay IDs duplicados ni preguntas borradas. Comprobé que `open-questions.md` sigue teniendo DB-1 a DB-15, sin entradas nuevas.

## Dónde quedó resuelto cada hallazgo
| Hallazgo | Dónde quedó |
|---|---|
| E1 (ISSUE-010) | AC-ENG-02 ampliado (límites del 2027-03-04 10:00, 18:00 exactas y 18:01, retroactivo abierto, anulado, motorizada, a sí misma, remolcada a remolcada según P55, duración cero según P57); RF-ENG-06; P57 «duración cero» |
| E2 (ISSUE-010) | AC-ENG-09 |
| E3 (ISSUE-010) | AC-ENG-10; RF-ENG-04; P57 «corrección con enganche abierto» |
| E4 (ISSUE-010) | AC-ENG-11; RF-ENG-01; P57 «coherencia del kilometraje del enganche» |
| E5 (ISSUE-010) | AC-ENG-12; P57 «hubodómetro» (DB-12) |
| D1 (ISSUE-011) | AC-DRV-09 reescrito (3.500 / 3.501 / C+E / 8.000 / 3.500,4 / revalidación en la entrega). El tipo sin fila **queda condicionado a P7 [SO]**, no como «denegar por defecto». Las filas que se solapan van a P7, no a SUP-12, que trata otra cosa. RF-DRV-09 y P7 incluyen ya límites inclusivos, tipo sin fila, solapes, equivalencias y cambio con asignaciones activas |
| C1 (ISSUE-012) | AC-DOC-09 nuevo, condicionado a P23 y P30 |
| m-a | AC-ENG-07 con fechas y consultas; AC-ENG-04 con la anulación que baja de 2.400 a 1.600 |
| m-b | AC-ASG-13: añade RF-DRV-12, P5, P7, P45, P55, P57 y P63, y dice «no se inicia» en lugar de «no se da por VERIFIED». AC-ENG-03, AC-ENG-06 y AC-INS-11 lo citan |
| m-c | AC-INS-09 (resolución en píxeles que fija P58; sin ese dato no puede pasar a VERIFIED); subpregunta en P58; RNF-12 |
| m-d | AC-DRV-10 (0, −1, 24,5, máximo según P52, origen, CON/GER [R3], PUT/DELETE, concurrencia); AC-DRV-11 (sin umbral no hay alerta, 11→3, 10→15, umbral a 20) con [DP]; subpregunta del máximo en P52 |
| m-e | AC-DRV-12 (2028-02-29 y vigencia de 3 años) con [DP]; AC-DRV-01 (los puntos iniciales nuevos no alteran a los conductores existentes); subpregunta en P60 |
| m-f | AC-DOC-07 (aplicabilidad negativa, nivel, adjunto, historial, antelación según P30); AC-DOC-06 (documento de empresa ausente); AC-MNT-17 (5.799 / 5.800); AC-TIR-12 (segmentos 12.000 + 10.000 + 8.000) |
| m-g | AC-ENG-08 [SO]; AC-USR-03, 04 y 05 [R3]; AC-DRV-07 [R3][DP]; AC-ENG-01 condicionado a P24 y P57; AC-DOC-04 condicionado a P53 y P54 en la parte de la remolcada |
| m-h | AC-ASG-09 (Kf = Ki se acepta, Ki − 1 se rechaza); AC-AUD-03 (enganches, movimientos de llanta, puntos); enganche de una unidad dada de baja → P63 nueva |
| A-1 | P57 «anulación y corrección de enganches»; P47 lo remite a P57; RF-ENG-02; AC-ENG-08; AC-GEN-04 |
| A-2, A-3, A-7 | Son de database-engineer (ISSUE-007). En A-3 mantengo la recomendación de P57 («recalcular siempre»), así que `12-coupling.md` debe marcar su opción como provisional ligada a P57 |
| A-4 | P7 «unidad sin fila» (DB-8 parte 2); sección 4; AC-ASG-13 |
| A-5 | Subpregunta DB-12 en P5 (fuera de una asignación), en P57 (hubodómetro) y en P45; sección 4 |
| A-6 | P63 nueva (DB-13 parte 1); P54 la cita; sección 4 |
| A-8 | P55 sin [SO], justificado (ver más abajo); RF-ENG-03; AC-ENG-03; sección 4. Que el `CHECK` se quede o se retire lo decide database-engineer: puede quedar como provisional, pero no cuenta como aprobado |
| A-9 | Subpregunta DB-14 en P35 |
| A-10 | UC-ADS-02 A2 corregido; P7 «cambio con asignaciones activas»; sección 4 |
| A-11 | AC-UI-04 describe solo el comportamiento (ningún dato de negocio en el navegador; una escritura sin servidor no se da por guardada ni se reenvía sola) |
| A-12 | P42 y P43 → supuesto (SUP-08, SUP-06/07), no bloqueo; P58 → FASE-5; P59 → FASES 4, 5 y 8; P55 y P57 bloquean la Fase 3 y no el cierre de TASK-004 |
| Matiz de AC-INS-09 | «la inspección no queda finalizada», compatible con el borrador del servidor de RF-INS-05 |

**Justificación de la reclasificación (sección 7.1):**
- **P42 y P43:** se quedan como supuesto. P42, porque WCAG 2.1 AA es la opción más exigente y no obliga a rehacer nada. P43, porque el reinicio automático de la Fase 2 vale para cualquier horario.
- **P58:** ninguna opción cambia la arquitectura ni la Fase 2. Las pantallas de la Fase 3 son de administración en escritorio y SUP-09 las cubre. Si ux-ui-designer necesita los tamaños de tableta antes, P58 vuelve a la sección 7.1.
- **P59:** el volumen de archivos existe con cualquier respuesta.
- **P55 y P57:** el enganche está en MILESTONE-03, y el esquema de TASK-004 admite cualquier respuesta.

**P55 y la marca [SO]:** la retiro. El número de remolcados por cabezal y qué tipos remolcan a cuáles describen la flota física: son datos del catálogo, no una regla que permita o prohíba una operación insegura. La parte legal, qué combinaciones admite la Tabla MTOP, está en P62, que sigue «a verificar». Aun así, P55 sigue bloqueando el inicio de la Fase 3, y ninguna restricción provisional cuenta como aprobada.

## Preguntas para el usuario (consolidadas)
Formato de cada línea: pregunta · opciones · recomendación · [SO] · DB-n. Una pregunta va en el primer grupo que bloquea. «RESP. parcial» indica una pregunta respondida en parte.

**A. Cierre de MILESTONE-01 (TASK-001 y TASK-004)**
- C4 — ¿La fábrica de agentes sustituye al «único asistente» de la §1? · sí / no · sí · — · —
- P62 — ¿Quién verifica la normativa (resolución de cuenta propia, AMT y semirremolques, periodicidad de la revisión técnica, Tabla MTOP y las combinaciones de P55)? · área legal / equipo + validación del usuario / configurable y verificar en MILESTONE-08 · el área legal para la resolución y la Tabla; configurable para la periodicidad · — · —
- P2 (RESP. parcial) — ¿Una o varias plantas, maquinaria o montacargas, y volumen actual y a 5 años? · una planta y solo los tipos de DU-10 / una planta + maquinaria / varias plantas · la primera · — · —
- P35 — ¿Qué identificadores son únicos y obligatorios, unidad del peso, baja, datos de las remolcadas, placa normalizada y su reutilización, código MTOP del conjunto o de cada unidad? · los 4 únicos / solo código y placa; MTOP del conjunto / de cada unidad · código, placa y chasis únicos; motor editable; kg; baja lógica; MTOP del conjunto + combinación real en el enganche · — · DB-1, DB-2, DB-14
- P6 — ¿Hace falta horómetro? · no / lectura paralela / en algunos tipos · consultar a mantenimiento; si hay duda, lectura paralela · — · —

**B. Inicio de la Fase 2**
- P25 — ¿Autenticación, 2FA, directorio corporativo, acceso remoto, intentos fallidos? · local / local + 2FA / LDAP o AD · local con 2FA obligatorio para el ADS, solo red interna, HTTPS, retardo progresivo · [R3] · —
- P28 — ¿Servidor, respaldos, RPO/RTO, carga inicial? · diario 30 días / varias veces al día / política de TI · la política de TI; si no hay, diario con copia externa y RPO de 24 h · — · —

**C. Inicio de la Fase 3** (por urgencia)
- P5 — ¿Qué fuentes confirman el kilometraje, quién autoriza la corrección a la baja, si se admite una lectura igual, salto máximo, corrección pendiente, cambio de odómetro fuera de una asignación? · solo manual / todas confirman si no bajan / todo por confirmar; cambio de odómetro como corrección o como evento con desfase · todas confirman si no bajan; autoriza SUP o ADS distinto del solicitante; evento de cambio de instrumento · [SO] · DB-12
- P4 — ¿Transiciones de estado y automatismos? · todos manuales / «Asignado» derivado / derivar más estados · «Asignado» derivado y el resto manuales con motivo · [SO] · —
- P46 — ¿Puede quien solicita autorizar su propia operación? · sin restricción / nunca / el ADS con motivo · nunca, en las tres operaciones · [SO][R3] · —
- P24 — ¿Roles fijos o configurables, varios por usuario, qué ve la GER, quién registra enganches, documentos de empresa y puntos? · fijos 1 por usuario / fijos varios / configurables · fijos y varios por usuario; GER en solo lectura; el ADF para los tres · [R3] · —
- P57 — ¿Cómo se obtiene y corrige el kilometraje de una remolcada (precedencia del hubodómetro, kilometraje inicial, corrección del cabezal con el período cerrado o abierto, coherencia del enganche, anulación de enganches, duración cero, cambio de hubodómetro)? · hubodómetro / derivado / hubodómetro + alerta por margen · hubodómetro + alerta; recalcular siempre; anulación con la autorización de P5 y P46; rechazar la duración cero · [SO] · DB-12
- P55 — ¿Cuántos remolcados por cabezal y qué tipos remolcan a cuáles? · 1 y solo tractocamión / 1 + rígido con remolque / N según MTOP · la segunda si no hay doble remolque · no [SO] (parte legal en P62) · DB-6, DB-15
- P63 — ¿Se puede enganchar una unidad dada de baja, fuera de servicio, suspendida, en mantenimiento o con retención (las retenciones, en la Fase 5)? · rechazar siempre / rechazar salvo «En mantenimiento» / permitir y validar al asignar · la decide el usuario; la baja, rechazarla en cualquier caso · [SO] · DB-13 parte 1
- P26 — ¿Qué operaciones se auditan? · solo las de la especificación / esas + escrituras de la Fase 3 y configuración / toda escritura · la segunda, con enganches · [R3] · —
- P33 — ¿Qué indicadores tiene el dashboard inicial? · subconjunto de estados / usuarios / sin lectura en N días / km · estados (por tipo de unidad) + sin lectura en N días, con N que da el usuario · — · —
- P32 — ¿Qué exige la LOPDP (a verificar) y quién lo define? · área legal / mínimos por defecto + revisión legal · mínimos ya y revisión legal antes de la Fase 5 · [R3][DP] · —
- P48 — ¿Comparten varios conductores el equipo? · uno por conductor / compartido con sesión corta / PIN · compartido con sesión corta · [R3] · —
- P7 (RESP. parcial; recomendado antes de la Fase 3, obligatorio antes de la Fase 5) — ¿Cuál es la tabla de correspondencia, si los límites son inclusivos, qué pasa sin fila, si hay solapes, si hay equivalencias y qué pasa con asignaciones activas? · ≤ inclusivo / al revés / por fila; sin fila: rechazar / advertir / impedir el alta · ≤ inclusivo; sin fila, rechazar (solo recomendación); solapes rechazados; sin equivalencias · [SO] · DB-8 parte 2

**D. Fase 4**
- P60 — ¿El día D es válido, el aviso sale en D o D+1, regla de fin de mes, 29 de febrero? · D válido y aviso en D+1 / vencido desde D · D válido, último día del mes · [SO] en licencias · —
- P23 — ¿Estados, resolución y frecuencia de las alertas (el resto, Fase 7)? · 4 estados / 2 · 4 estados; automática por condición; diaria + al registrar kilometraje · — · —
- P39 — ¿Prioridad por tipo y umbral, número de umbrales, validaciones de SUP-12? · fija / configurable · configurable · — · —
- P40 — ¿Qué es el «mismo evento»? · una alerta que escala / una por umbral · una que escala · — · —
- P8 — ¿Unidad de los planes y precedencia? · km / km o tiempo / km, tiempo u horas · km o tiempo, gana el plan del vehículo · — · —
- P9 — ¿Próximo, pendiente, vencido (el bloqueo, Fase 6)? · N y M configurables / solo próximo y vencido · la primera · [SO] · —
- P11 — ¿Flujo de la orden, talleres con RUC, fecha futura? · registro de hechos / flujo · flujo; RUC opcional; sin fecha futura · — · —
- P12 — ¿Garantía, IVA y adjuntos? · por fecha / km / ambos; IVA incluido o desglosado · garantía por fecha (+km opcional); IVA desglosado con tarifa configurable (a verificar) · — · DB-3
- P13 — ¿Posiciones, repuesto, bodega, esquema por modelo o por unidad? · texto / esquema por ejes · esquema por unidad derivado de la configuración MTOP · — · DB-4
- P14 — ¿Acumulación de la vida útil, reencauche (el bloqueo por límite, Fase 6)? · suma / reinicio · suma · [SO] en el límite · —
- P41 — ¿Punto de partida sin mantenimiento previo y qué K0 se toma? · alta del vehículo / alta del plan / valor del ADF · valor del ADF; K0 = el de mayor km · — · —
- P36, P37, P49 — ¿Vínculo novedad→correctivo, calendario, valores de los planes? · opcional / obligatorio / ninguno; solo planes por tiempo / estimado; carga desde la configuración o por tabla · opcional; solo planes por tiempo; sin valores precargados · — · —
- P47 — ¿Quién anula cada registro, anulación de una asignación activa? · dueño / ADF o SUP / ADS · ADF o SUP con motivo; no anular una activa · [SO] en la asignación activa · —
- P59 — ¿Formatos, tamaño, volumen y retención de archivos (fotos en la Fase 5, volumen en la Fase 8)? · indefinida / plazo / política documental · la política; si no hay, plazo fijo con PDF, JPG y PNG · [DP] · —

**E. Fase 5**
- P58 — ¿Desde qué equipo se inspecciona y con qué resolución mínima en píxeles? · PC / tableta / ambos · la decide el usuario · — · —
- P56 — ¿Inspección semanal de las remolcadas? · plantilla propia / sección del cabezal / no semanal · la decide el usuario · [SO] · DB-11
- P10 — ¿Qué es crítico y si el bloqueo es automático? · marca por elemento / todo defectuoso / el conductor decide · marca por elemento · [SO] · —
- P15 — ¿Quién inspecciona, fuera de servicio y bajas, varias inspecciones por semana? · el asignado / cualquier habilitado / designado · cualquier habilitado; varias, cuenta la primera · [SO] en las de fuera de servicio · DB-5
- P16 — ¿Período semanal? · lunes a domingo / 7 días desde la última · lunes a domingo · — · DB-5
- P18 (RESP. parcial) — ¿Fotos obligatorias, versionado de plantillas? · — · foto en «Defectuoso» crítico; versionado · — · —
- P19 (RESP. parcial) — ¿Conductor como usuario, licencias, estado laboral, uso de la vigencia de 5 años, unicidad? · copiar / proponer / avisar · avisar · [SO] en la asignabilidad · —
- P52 — ¿Fuente, frecuencia, «alcanzar», máximo del saldo? · manual del ADF / integración ANT · manual; menor o igual; máximo = saldo inicial (a verificar) · — · DB-10
- P30 (RESP. parcial) — ¿Campos, antelación, aplicabilidad, «ausente», cómo se exige el certificado MTOP? · lo marca el ADF / se deduce · campos básicos + historial; lo marca el ADF · — · —
- P61 — ¿Hay seguro privado de flota? · no / documento de unidad / de empresa · según la póliza · — · —
- P21 — ¿Novedades, accidentes, medida del combustible? · — · una entidad «novedad»; combustible en fracción de tanque · — · —

**F. Fase 6**
- P53 — ¿Se asigna el cabezal o la combinación, y qué categoría exige? · cabezal / combinación / cabezal con peso combinado / cada unidad · la decide el usuario · [SO] · DB-7, DB-8 parte 1
- P54 — ¿Afecta la condición del remolcado a la asignación del cabezal? · no / sí, todas / algunas · la decide el usuario · [SO] · DB-13 parte 2
- P51 — ¿Unos puntos bajos o agotados impiden asignar? · solo alerta / a cero / umbral / licencia suspendida · la decide el usuario (efecto legal a verificar) · [SO] · DB-9
- P3 — ¿Qué estados permiten asignar? · solo Disponible / + En mantenimiento / todo salvo Fuera de servicio · solo Disponible · [SO] · —
- P17 — ¿Qué es una «inspección crítica pendiente»? · hallazgo sin liberar / falta de inspección / ambas · hallazgo sin liberar · [SO] · —
- P20 — ¿Incompatibilidad, flujo, límites de los intervalos? · — · sin solapes previstos; solicitud→autorización→entrega; intervalos [salida, devolución) · [SO] · —
- P44 — ¿Licencia que vence durante una asignación? · validar solo al crear y entregar / + alerta / + impedir · alerta + impedir · [SO] · —
- P38 — ¿Condición física en la entrega y la devolución? · texto / checklist / plantilla · checklist · — (su efecto es [SO] con P10 y P21) · —
- P45 — ¿Devoluciones tardías y odómetro cambiado durante la asignación? · — · el SUP o el ADF con motivo; evento de cambio de odómetro · [SO] en el odómetro · DB-12

**G. Fases 7 y 8, y sin fase**
- P22 — ¿Correo real y SMTP? · primera versión / solo arquitectura · primera versión si hay SMTP · — · —
- P27 — ¿Fórmula de disponibilidad y exportación? · instantánea / días-vehículo · ambas; Excel/CSV · — · —
- P42 — ¿Nivel de accesibilidad? (supuesto SUP-08) · WCAG 2.1 AA / sin nivel · AA · — · —
- P43 — ¿Horario de operación? (supuestos SUP-06 y SUP-07) · laboral / 24/7 · preguntar a operaciones · — · —
- P50 — ¿Integraciones? · — · fuera de la primera versión · — · —

## Para technical-lead
- **database-engineer (ISSUE-007):** quedan suyos A-2, A-3, A-7 y la decisión sobre el `CHECK` de A-8. `open-questions.md` debe citar la P equivalente de la tabla 7.3. En A-3, `12-coupling.md` contradice la recomendación de P57 y debe quedar como provisional.
- **Entorno de pruebas sin crear:** test-analyst sigue escalando que no existe el entorno que piden AC-ENG-09, AC-VEH-11 y AC-DRV-10: PostgreSQL efímero, reloj congelado y transacciones concurrentes reales.
- **Siguiente paso:** hace falta una tercera revisión de test-analyst. A software-architect le toca solo comprobar el traslado de P58 a la Fase 5, que aplica el hallazgo 12. La sesión anterior lo había dejado como bloqueo de la UX de la Fase 3.

## INFORME
TASK-ID: TASK-002
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\project-management\tasks\TASK-002.md (solo el cuerpo: criterios AC-DOC, MNT, TIR, INS, DRV, ASG, AUD, USR y UI; P58 movida de 7.1 a 7.2)
Comandos ejecutados:
- ninguno (sin shell; solo Read, Grep y Edit)
Hallazgos:
- [MINOR] .worktrees/TASK-004/docs/database/tables/12-coupling.md — la precedencia y los tramos cerrados deben quedar como provisionales ligados a P57; el CHECK de un remolcado por cabezal, provisional y no aprobado (P55) → database-engineer
- [MINOR] .worktrees/TASK-004/docs/database/open-questions.md — debe citar la P equivalente según la tabla 7.3 y dejar DB-9 como pendiente de P51 → database-engineer
Pendientes:
- tercera revisión de test-analyst sobre los criterios nuevos y reescritos
- software-architect: comprobar solo el traslado de P58 a la Fase 5
- respuestas del usuario a las preguntas de la sección 7, empezando por los grupos A, B y C
- entorno de pruebas con PostgreSQL efímero, reloj congelado y concurrencia real (escalado por test-analyst) → technical-lead
