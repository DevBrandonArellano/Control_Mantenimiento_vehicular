<!-- capturado por capture-report.sh · 2026-11-25 15:02:14 · evento=PostToolUse · agent_id=a173eba0b0f5d6e3f -->
He registrado DU-34 y DU-35, corregido los MINOR que pediste y convertido en subpreguntas abiertas los puntos sin definir, sin inventar respuestas. La contradicción entre DU-16 y DU-18 (el MAJOR de test-analyst) queda resuelta en los requisitos. Los criterios de aceptación que todavía la reflejan los tiene que reescribir test-analyst.

No he ejecutado comandos; solo he leído y editado. Los cambios en `docs/PROJECT.md` se pidieron con la rutina de aprobación y las tres ediciones se aplicaron.

**DU-34 (excepción del ADS en la corrección de kilometraje)**
- Nueva decisión en §0, con nota "Precisada por DU-34" en DU-16 y DU-18. Donde se exigía "otro rol" ahora dice "salvo el ADS con motivo auditado". Un ADF sigue sin poder autorizar la corrección de otro ADF.
- RF-VEH-08: la corrección la puede solicitar el ADF o el ADS.
- RF-USR-09: reescrita la última frase.
- También ajustados: RN-02, RN-48, UC-ADF-03 (actor y flujo A3), C14, C16, P5, P46, la tabla 7.0, §1.1 y la recomendación de P57 sobre anular enganches.

**DU-35 (el COR solo genera alerta)**
- Nueva decisión en §0, con nota "Precisada por DU-35" en DU-31. "Obligatorio" y "exigible" pasan a "aplica, y su falta o vencimiento genera alerta y no bloquea".
- Ajustados: §1.2, RF-DOC-01, RF-DOC-05, RF-DOC-06, RN-38, RN-42 y P30 (tabla 7.0 y subpregunta del certificado MTOP).

**MINOR corregidos**
- §0 (~línea 131): el máximo de 30 puntos ya no figura como editable. Si debe seguir al saldo inicial sigue abierto en P52.
- C23 y P4 recogen DU-33: los dos estados los cambian el ADF, el SUP y el ADS.
- C1 ya no dice que P26 está abierta: DU-19 la respondió en parte.
- RF-DRV-09: la camioneta no tiene fila, así que por DU-29 su asignación se rechaza hasta que se decida P7. Lo anoto como riesgo operativo.
- "Desde 3.501 kg": DU-29 (~línea 91) ya lo decía. Lo he añadido también en RF-DRV-09, RN-20 y P7, con la aclaración "sin hueco entre filas".
- P7 (~línea 1455): la frase "tabla inicial abierta" queda tachada y marcada como respondida en parte por DU-29.
- `docs/PROJECT.md`:
  - C y E se describen por capacidad de carga.
  - El COR "aplica" y solo genera alerta.
  - La excepción del ADS cubre también la corrección de kilometraje.

**Subpreguntas nuevas (cada una con opciones y mi recomendación; ninguna implementada ni probada como aprobada)**
- P46: si un usuario que cambió de rol puede usar la excepción del ADS. Recomiendo que solo valga si era ADS al solicitar y al autorizar. Bloquea el inicio de la Fase 3.
- P6: si una unidad remolcada puede tener horómetro y si las lecturas de horas se auditan.
- P35: fechas de baja (futura o anterior a la adquisición); baja de una unidad con asignación activa o enganche abierto; cambio de motorizado a remolcado de un tipo que ya tiene unidades.
- P33: límite exacto de "N días" y definición de (d). El valor de N sigue sin respuesta.
- P10: quién "solicita" una liberación. Es el MINOR de test-analyst sobre líneas 489 y 596; no estaba en tu lista, pero sin esto la separación de funciones no se puede probar en la liberación.
- P30: qué hace el sistema con la vigencia de 2 años del COR.

Estas subpreguntas se enlazan desde RF-VEH-11, RF-VEH-13, RF-VEH-17, RF-DSH-01, RF-INS-09, RF-USR-09 y RN-48. En `TASK-006.md` he añadido el encargo de la tercera pasada y su registro, solo dentro de la sección Requisitos.

## INFORME
TASK-ID: TASK-006
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-002.md (solo la sección Requisitos)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-006.md (solo la sección Requisitos)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/PROJECT.md (rutina de aprobación; tres ediciones aceptadas)
Comandos ejecutados:
- ninguno
Hallazgos:
- [MINOR] project-management/tasks/TASK-002.md (AC-VEH-05, AC-USR-12, AC-USR-07; ~líneas 1876, 1879, 2264-2270) — los criterios siguen diciendo que la autoaprobación del ADS está "pendiente de aclarar" entre DU-16 y DU-18; DU-34 ya lo decidió → test-analyst
- [MINOR] project-management/tasks/TASK-002.md (AC-DOC-01, AC-DOC-04, AC-DOC-09 y la convención ~línea 1813) — revisar que ningún criterio lea el COR como "obligatorio"; con DU-35 solo "aplica" y genera alerta → test-analyst
- [MINOR] project-management/tasks/TASK-002.md (AC-DRV-01, AC-DRV-10 y la convención ~línea 1813) — el máximo de 30 ya no es editable desde los catálogos (corrección de §0); comprobar que AC-GEN-03 no lo trate como configurable → test-analyst
Pendientes:
- test-analyst debe reescribir:
  - AC-VEH-05: ADS-1 que solicita y autoriza su propia corrección con motivo se acepta; sin motivo o con motivo vacío se rechaza; ADF-2 sobre ADF-1 sigue rechazado.
  - AC-USR-12: la excepción aplica también a la corrección de kilometraje (DU-34); el caso de cambio de rol queda abierto en P46.
  - AC-USR-07: alinear con la nueva frase de RF-USR-09.
  - Criterios del COR (AC-DOC-01, 04 y 09): "aplica" en lugar de "obligatorio" (DU-35); el uso de la vigencia de 2 años sigue abierto (P30).
  - Marcar "no definido" lo que ahora es subpregunta: P46 cambio de rol, P10 solicitante de la liberación, P6 (4) y (5), P35 baja y cambio de tipo, P33 límite de N y (d).
- Preguntas al usuario (technical-lead) que bloquean el inicio de la Fase 3: P46 (ADS tras cambio de rol), P35 (fechas y condiciones de la baja, cambio de tipo en uso), P33 (valor y límite de N, definición de (d)) y P6 (horómetro en remolcadas y auditoría, si las horas se construyen en la Fase 3). Antes de la Fase 5: P10 (solicitante de la liberación) y P30 (vigencia del COR).
- Para TASK-004 (nuevas tareas, sin editar): rechazo de la camioneta sin fila (DU-29); excepción del ADS en la corrección de kilometraje (DU-34, guardar el motivo de la excepción); el COR sin efecto de bloqueo (DU-35).
