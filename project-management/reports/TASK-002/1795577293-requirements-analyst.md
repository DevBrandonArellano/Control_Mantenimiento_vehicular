<!-- capturado por capture-report.sh · 2026-11-24 22:28:13 · evento=PostToolUse · agent_id=a394c10979e519086 -->
He corregido el análisis de TASK-002. Resuelve los 13 hallazgos de software-architect, los 21 de test-analyst, ISSUE-005 e ISSUE-006. Deja 12 preguntas nuevas (P51 a P62) y 22 cambiadas para el usuario.

Solo he editado el cuerpo de `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\project-management\tasks\TASK-002.md`: secciones 0 a 8 de Requisitos y la sección Criterios de aceptación. No he tocado el frontmatter, el historial de estados ni ningún otro archivo, y no he hecho commit.

Reglas que he seguido:
- **IDs:** ninguno se reutiliza ni cambia de significado.
- **Preguntas respondidas:** P29, P31 y P34 se marcan RESPONDIDA, con su DU y su CHANGE, sin borrarlas. P1, P2, P7, P18, P19 y P30 quedan respondidas en parte. Hay una tabla resumen nueva en la sección 7.0.
- **SUP-10:** queda RETIRADO, no borrado.
- **Decisiones nuevas del usuario:**
  - DU-7: SPPAT en lugar de SOAT.
  - DU-8: documentación legal en MILESTONE-05; un documento vencido solo genera alerta.
  - DU-9: sin versión para celular ni modo sin conexión.
  - DU-10: flota mixta, Quito y catálogos.
- **DU-1** queda corregida.
- **Módulo nuevo ENG:** enganche y kilometraje derivado.
- **Ninguna regla [SO] nueva va como SUPUESTO.** Todos los casos dudosos van a la lista "Reglas que NO existen" y al criterio de control AC-ASG-13.
- **Normativa sin confirmar:** queda "a verificar" y la recoge P62.

## Correspondencia de hallazgos

| Hallazgo | Dónde quedó resuelto |
|---|---|
| A-MAJOR (P18, conectividad) | Respondida por DU-9: P18 marcada "conectividad RESPONDIDA", y fotos y versionado siguen en la Fase 5. El borrador local se quita de RNF-12, AC-INS-09 y UC-CON-02 A2. La pregunta nueva P58 (equipo de inspección) es BLOQUEA-INICIO. |
| A-m SUP-03 | Retirado el autorizador de la corrección de kilometraje; queda solo como recomendación en P5. |
| A-m AC-DOC-04 | Reescrito según DU-8: un documento vencido no bloquea y genera alerta (RF-DOC-05, RN-42). |
| A-m lista [SO] | Añadido el efecto de una condición física defectuosa en la entrega o de una novedad crítica en la devolución. Añadidos P51, P53 a P57 y P60. Retirado P31. RN-27 actualizada. |
| A-m RF-ALR-02 | Alineado con ROADMAP: en la Fase 4 entran mantenimiento, llantas y garantías (por fecha), y en la Fase 5 el resto. AC-ALR-11 adaptado. |
| A-m P45/P5 | RN-41 nueva (integridad: kilometraje final ≥ inicial). El odómetro sustituido va a P45. Ajustados RF-ASG-12, UC-CON-04 A1/A4, AC-ASG-09 y la sección 1.7. |
| A-m AC-ASG-04 | Remite a P60 (pregunta nueva sobre el día de vencimiento), no a P44. |
| A-m RF-INF-01/AC-INF-01 | La topología del servicio de tareas programadas se remite a ADR-001. |
| A-m RF-VEH-07 | Redactado como "donde sea posible"; el mecanismo lo fija TASK-004. AC-VEH-12 queda condicionado. |
| A-m P42/P43/P47 | P42 y P43 pasan a BLOQUEA-INICIO (ítems 18 y 19 de la sección 7.1). P47 pasa a FASE-4, en el bloque Auditoría de la sección 7.2. |
| A-m retención de archivos | P59 nueva. |
| A-m validaciones sin SUPUESTO | SUP-11 (identificación única del conductor) y SUP-12 (rangos de configuración). UC-ADF-07 y UC-ADS-03 actualizados. |
| A-m RUC | P11 (talleres) y P19 (no aplica a conductores); RF-MNT-01. |
| M1 | AC-VEH-03 y AC-VEH-04 reescritos; AC-VEH-05 ampliado; AC-VEH-11 a 14 nuevos. |
| M2 | AC-VEH-15; RF-VEH-02 ampliado. |
| M3 | AC-ASG-06 y AC-ASG-10 reescritos; AC-ASG-01 ampliado; AC-ASG-14; convención de intervalos en P20. |
| M4 | AC-ASG-15; AC-ASG-08 reescrito (kilometraje condicionado a P5). |
| M5 | AC-TIR-03 y AC-DRV-02 reescritos; AC-TIR-10 y 11; AC-MNT-03 y 07 ampliados; fin de mes en P60. |
| M6 | AC-ALR-08, 09 y 10. |
| M7 | AC-INS-04 reescrito. |
| M8 | AC-DOC-02 reescrito (condicionado a P30 y P60); frontera horaria UTC/Guayaquil en AC-MNT-08, AC-ASG-04 y AC-INS-05; reloj y zona horaria en Convenciones. |
| M9 | AC-USR-08 a 10, AC-INF-09, AC-GEN-05; AC-USR-02 condicionado a P24 y "por recurso". |
| M10 | AC-ASG-13, ampliado con las preguntas nuevas. |
| M11 | AC-GEN-04 (incluye los enganches); AC-MNT-09 ampliado. |
| m1 | AC-DOC-05 y 06, AC-MNT-11 a 16, AC-DRV-06 a 08, AC-ASG-16 y 17, AC-ALR-11 (adaptado), AC-USR-11, AC-INF-10, AC-UI-01 a 04. |
| m2 | AC-TIR-04 (60/80/95), AC-DRV-03 (4 y 2 meses), AC-MNT-05 (7.300 y 12.500), AC-ALR-12, AC-GEN-03. |
| m3 | Añadida la marca "condicionado a PN" en todos los criterios que listaba. |
| m4 | AC-VEH-09 cita RF-VEH-11. AC-DOC-03 cita RN-38 y RN-30. AC-USR-07 completo. AC-MNT-08 y AC-ASG-04 citan RN-39; AC-ALR-06 cita RN-30; AC-DSH-05 cita sus RF. RF-ASG-05 ahora exige enumerar todas las reglas incumplidas. |
| m5 | El viewport de 360 px **no se incorpora**: lo deja sin efecto DU-9. AC-INS-09 queda condicionado a P58. AC-INF-01 usa healthcheck 200; AC-INF-04 usa checksum de todos los archivos; AC-DSH-05 fija una salida por indicador; AC-GEN-01 se verifica en cada criterio [SO]. |
| m6 | Convenciones: tipo de prueba por familia, datos de prueba y marcas [SO]/[R3]/[DP] en los criterios. |
| m7 | AC-VEH-02 ampliado; normalización de placa y reutilización en P35. |
| m8 | AC-AUD-01 (atomicidad), AC-AUD-04 (panel de administración de Django), AC-AUD-07 (X-Forwarded-For). |
| m9 | AC-GEN-06. |
| m10 | Convertidos en preguntas: corrección por debajo de una lectura válida (P5); anular una asignación activa (P47); vehículos fuera de servicio o de baja (P15); mantenimiento con fecha futura (P11); K0 por fecha o por kilometraje (P41); día D o D+1 y fin de mes (P60); vencimiento de licencias (P60); número de umbrales de llanta (P39); GER y vehículos (P24, RF-VEH-03). |
| ISSUE-005 | DU-9. Cambiados P18, RNF-12, RNF-18, SUP-09, RF-INS-12, RF-UI-06, UC-CON-02 A2, AC-INS-09, AC-UI-04 y C25. P58 es la pregunta sobre el equipo de inspección. |
| ISSUE-006 | **SPPAT:** DU-7 y DU-1; sin tipo SOAT/SPPAT (RF-DOC-01/06). **Quito/AMT:** DU-10 y RF-DOC-06. **Flota mixta:** RF-VEH-13 a 16, secciones 1.15 y 1.1, C26. **Enganche y kilometraje derivado:** RF-ENG-01 a 07, RN-43, RN-44, UC-ADF-11, AC-ENG-01 a 08, AC-MNT-17, AC-TIR-12. **Categorías ANT C/E/G y correspondencia:** RF-DRV-03 y 09, AC-DRV-06 y 09. **Vigencia de 5 años y puntos:** RF-DRV-08, 10 a 12, RN-46, AC-DRV-10 a 12. **Catálogo de documentos por nivel:** RF-DOC-06, AC-DOC-01 y 07, C27. **P31 y P34:** RESPONDIDAS; AC-DOC-04 reescrito. **Exclusiones** (mercancías peligrosas, título habilitante): Convenciones, sección 1.14, RF-DOC-06. **Casos [SO]:** P51, P53 a P57. |

## Preguntas para el usuario (nuevas o cambiadas)

**Nuevas**
- **P51 [SO]** · Fase 6 · ¿Unos puntos de licencia bajos o agotados impiden asignar?
  - Opciones: (a) solo alerta; (b) bloquea al llegar a 0; (c) bloquea al alcanzar un umbral; (d) bloquea solo si la licencia consta como suspendida.
  - Recomendación: la decide el usuario; el efecto legal está a verificar.
- **P52** · Fase 5 · ¿De dónde salen los puntos, cada cuánto se actualizan y "alcanzar el umbral" es ≤ o <?
  - Opciones: (a) registro manual del ADF tras consultar la ANT; (b) integración con la ANT.
  - Recomendación: (a), con "alcanzar" = ≤ y la integración fuera de la primera versión.
- **P53 [SO]** · Fase 6 (antes de cerrar TASK-004) · ¿Se asigna solo el cabezal o la combinación con el remolcado, y qué categoría exige?
  - Opciones: (a) solo el cabezal; (b) la combinación; (c) solo el cabezal, pero la categoría se valida con el peso de la combinación.
  - Recomendación: la decide el usuario.
- **P54 [SO]** · Fase 6 · ¿La condición del remolcado (estado, inspección crítica, mantenimiento vencido, falta de inspección) afecta al cabezal enganchado?
  - Opciones: (a) no; (b) sí, todas las reglas; (c) solo algunas.
  - Recomendación: la decide el usuario. Sus documentos vencidos ya solo generan alerta por DU-8.
- **P55 [SO]** · BLOQUEA-INICIO (Fase 3, TASK-004) · ¿Cuántos remolcados puede llevar un cabezal, y puede un camión rígido llevar remolque (2R2)?
  - Opciones: (a) uno y solo los tractocamiones remolcan; (b) uno, y también camiones rígidos con remolque; (c) hasta N según la configuración MTOP.
  - Recomendación: (b) si hoy no hay doble remolque.
- **P56 [SO]** · Fase 5 · ¿Las unidades remolcadas deben inspección semanal propia?
  - Opciones: (a) sí, con plantilla propia; (b) como sección de la inspección del cabezal; (c) no semanal.
  - Recomendación: la decide el usuario.
- **P57 [SO]** · BLOQUEA-INICIO (Fase 3) · ¿Cómo se obtiene y se corrige el kilometraje del remolcado (precedencia del hubodómetro, discrepancias, correcciones del cabezal, kilometraje inicial, quién registra el enganche)?
  - Opciones: (a) siempre el hubodómetro; (b) siempre el derivado; (c) el hubodómetro, con alerta si discrepa más de un margen.
  - Recomendación: (c), con el margen sin valor por defecto; el ADF registra los enganches.
- **P58** · BLOQUEA-INICIO (TASK-001, Fases 2 y 3) · ¿Desde qué equipo inspecciona y registra entregas el conductor?
  - Opciones: (a) PC de planta; (b) tableta con navegador en la red interna; (c) ambos.
  - Recomendación: no la supongo, la decide el usuario.
- **P59** · BLOQUEA-INICIO (Fase 2) · ¿Qué formatos, tamaño, volumen y retención tienen las fotos y facturas?
  - Opciones: (a) retención indefinida; (b) plazo por tipo de archivo; (c) política documental de la empresa.
  - Recomendación: (c) si existe; si no, (b).
- **P60 [SO para las licencias]** · Fase 4 · ¿Una fecha "vence el día D" es válida todo ese día? ¿El aviso "al vencer" sale en D o en D+1? ¿Cómo se calcula D−N meses a fin de mes?
  - Opciones: (a) válida hasta las 23:59:59 de D, aviso en D+1; (b) vencida desde D a las 00:00.
  - Recomendación: (a), con el último día del mes cuando el día no existe.
- **P61** · Fase 5 · ¿Hay un seguro privado de flota que controlar?
  - Opciones: (a) no; (b) sí, como documento de nivel unidad; (c) sí, como documento de nivel empresa.
  - Recomendación: (b) o (c), según cómo esté emitida la póliza.
- **P62** · BLOQUEA-INICIO (cierre de MILESTONE-01) · ¿Quién confirma la normativa a verificar (resolución de cuenta propia, revisión de semirremolques por la AMT, periodicidad de la revisión técnica, Tabla MTOP)?
  - Opciones: (a) área legal o administrativa; (b) el equipo consulta y el usuario valida; (c) dato configurable que se verifica en MILESTONE-08.
  - Recomendación: (a) para la resolución y la Tabla; (c) para la periodicidad.

**Cambiadas**
- **P2** (BLOQUEA-INICIO): queda abierto el número de plantas, la maquinaria o los montacargas y el volumen. Recomiendo una planta y solo los tipos de DU-10.
- **P5 [SO]** (BLOQUEA-INICIO): añade la corrección por debajo de una lectura válida (recomiendo no) y la corrección pendiente (recomiendo admitir lecturas superiores y rechazar una segunda solicitud).
- **P7 [SO]** (antes de la Fase 3): falta solo que el usuario aporte o valide la tabla de correspondencia.
- **P11** (Fase 4): RUC de los talleres (recomiendo opcional) y mantenimiento con fecha futura (recomiendo no).
- **P13** (Fase 4): derivar las posiciones de llanta de la configuración MTOP.
- **P15 [SO]** (Fase 5): ¿deben inspección los vehículos fuera de servicio o dados de baja? Recomiendo que los dados de baja no; el resto lo decide el usuario.
- **P18** (Fase 5): quedan solo las fotos obligatorias y el versionado de plantillas.
- **P19** (Fase 5): uso de la vigencia de 5 años (recomiendo copiar la fecha y avisar si no coincide), RUC no aplicable a conductores, identificación única.
- **P20 [SO]** (Fase 6): intervalos semiabiertos [salida, devolución).
- **P24** (BLOQUEA-INICIO): si la GER consulta vehículos (recomiendo que sí, solo lectura) y quién registra enganches, documentos de empresa y puntos (recomiendo el ADF).
- **P25** (BLOQUEA-INICIO): número de intentos fallidos y bloqueo o retardo.
- **P26:** incluir los enganches en la auditoría de la Fase 3.
- **P30** (Fase 5): campos, antelación, aplicabilidad por tipo de unidad, documento "ausente" y certificado MTOP (recomiendo que lo marque el ADF).
- **P33:** desglose por tipo de unidad.
- **P35** (BLOQUEA-INICIO): datos que aplican a las remolcadas, normalización de placa y no reutilizar placas.
- **P39** (Fase 4): número de umbrales configurable, validaciones de SUP-12 y prioridad de la alerta de puntos.
- **P41** (Fase 4): K0 por mayor kilometraje.
- **P42 y P43:** reclasificadas como BLOQUEA-INICIO.
- **P45** (Fase 6): odómetro sustituido durante la asignación.
- **P47** (pasa a Fase 4; [SO] en la parte de asignaciones): anular una asignación activa; recomiendo no permitirlo.
- **P48** (BLOQUEA-INICIO): equipos compartidos, sin teléfono.

## INFORME
TASK-ID: TASK-002
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: PENDIENTE (propuestas para PROJECT.md y ROADMAP.md en Pendientes; los edita su dueño con aprobación del usuario)
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\project-management\tasks\TASK-002.md (solo el cuerpo: Requisitos y Criterios de aceptación)
Comandos ejecutados:
- ninguno (solo Read, Grep y Edit; comprobé con Grep que no hay IDs de RF ni de AC duplicados y que no quedan menciones a SOAT, teléfono ni borrador local fuera del registro histórico)
Hallazgos:
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\PROJECT.md:11 — la Visión sigue diciendo "camiones que operan dentro de una planta industrial" (C5); habría que matizarla con vías públicas, flota mixta y Quito → usuario / technical-lead
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\ROADMAP.md:17 — el criterio de salida de MILESTONE-01 solo cita P1 a P28; las bloqueantes de la sección 7.1 llegan ahora a P62 (P42, P43, P55, P57, P58, P59, P62) → project-manager
Pendientes:
- Elevar al usuario las preguntas BLOQUEA-INICIO nuevas o reclasificadas (P42, P43, P55, P57, P58, P59, P62), junto con las ya existentes de la sección 7.1 (technical-lead).
- project-manager, con aprobación del usuario:
  - ROADMAP: añadir P55 y P57 a las decisiones de MILESTONE-03; P52, P56 y P61 a las de MILESTONE-05; P51, P53, P54 y P60 a las de MILESTONE-06.
  - ROADMAP, "Preguntas nuevas propuestas": la de fotos ya es P59 y la de defectos ↔ mantenimiento es P36.
- PROJECT.md (con aprobación del usuario):
  - Matizar la Visión (C5).
  - Precisar que la revisión técnica "vigencia 1 año" es informativa y queda a verificar para vehículos de carga (P62).
- TASK-004 (ISSUE-007): considerar C26 (datos de las remolcadas) y C27 (alertas de nivel empresa).
- Nueva revisión de software-architect y test-analyst sobre esta versión. ISSUE-005 e ISSUE-006 los cierra technical-lead tras esa revisión.
