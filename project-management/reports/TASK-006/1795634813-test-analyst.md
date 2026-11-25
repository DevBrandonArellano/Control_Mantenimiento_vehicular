<!-- capturado por capture-report.sh · 2026-11-25 14:26:53 · evento=PostToolUse · agent_id=a084092f4d3b4035a -->
He reescrito la sección "Criterios de aceptación" de TASK-002 para que cuadre con DU-11 a DU-33. Hay un requisito que se contradice y hay que aclararlo antes de dar por buena esa parte, así que el veredicto es CAMBIOS_REQUERIDOS: no sé si el ADS puede aprobar su propia corrección de kilometraje.

En TASK-006 solo he tocado el campo "Criterios de aceptación": resumen de lo cambiado y CA-1 a CA-3. No he ejecutado ningún comando; solo he leído, buscado y editado.

**Qué cambia en TASK-002**
- **Numeración y marcas:** ningún criterio cambia de número. Cada uno cambiado lleva "(reescrito el 2026-11-25)" o "(ajustado el 2026-11-25 por DU-n)".
- **Convenciones:**
  - Los valores que fijó el usuario (12 caracteres, 3.500 kg de capacidad entre C y E, 3.500 kg de peso y 2 años del COR, 30 puntos como máximo, 5 años, valores de respaldo de DU-15) se prueban como valores del producto.
  - Los que no ha dado (N del dashboard, intentos y duración del bloqueo, tiempos de sesión, antelaciones, umbral de puntos, RTO) se escriben como "el valor que fije el usuario", sin número y sin valor por defecto.
  - Datos de prueba nuevos: unidades por tipo y dos usuarios por rol para probar la separación de funciones.
- **Criterios reescritos o ajustados:**
  - AC-GEN-03.
  - AC-VEH-01, 02, 03, 05, 07, 09, 13, 15, 16 y 17.
  - AC-ENG-02, 03, 04, 06, 08 y 12.
  - AC-DOC-01, 04 y 09.
  - AC-INS-03, 04 y 07.
  - AC-DRV-01, 05, 06, 07, 09 y 10.
  - AC-ASG-05, 08, 13 y 17.
  - AC-DSH-01.
  - AC-USR-01, 05, 07, 09, 10 y 11.
  - AC-AUD-01 y 02.
  - AC-INF-04.
- **Criterios nuevos:**
  - AC-VEH-18: cambio de estado (UC-ADF-12, DU-17 y DU-33).
  - AC-VEH-19: horómetro (RF-VEH-17).
  - AC-ENG-13: el enganche no valida baja, estado ni retención (RN-50, DU-26); va marcado como riesgo aceptado por el usuario.
  - AC-USR-07 reescrito y AC-USR-12 nuevo: separación de funciones de RF-USR-09, comprobada por usuario y no por rol, y la excepción del ADS con motivo auditado.
  - AC-USR-13: HTTPS y acceso solo desde la red interna (RF-USR-10).
- **AC-ASG-13:** salen la parte de P63, la unidad sin fila en la correspondencia, el segundo remolcado y el hubodómetro. Entran las subpreguntas que siguen abiertas de P4, P5 y P6.
- **Criterios que antes daban por aprobada una opción abierta y ya no:**
  - AC-VEH-13 daba por aceptado el mantenimiento registrado tarde; ahora queda condicionado a P5 [SO].
  - AC-DRV-09 usaba una tabla de prueba por peso bruto; ahora usa la tabla de DU-29 por capacidad de carga.

**Contradicciones entre DU (no son de mi área; las debe resolver requirements-analyst)**
- **DU-17 y DU-33:** no se contradicen, porque DU-33 precisa a DU-17. Pero dos textos no se actualizaron y siguen diciendo "solo el ADF y el SUP": "Ya decidido" de P4 (§7.1, línea 1308) y C23 (línea 1234).
- **DU-16 frente a DU-18 (la más grave):** DU-16 y la última frase de RF-USR-09 exigen que autorice "un rol distinto del solicitante". DU-18 y RF-VEH-08 dejan que el ADS autorice su propia corrección dando un motivo. AC-VEH-05 y AC-USR-12 dejan ese caso sin probar hasta que el usuario lo aclare.
- **DU-32 frente a la §0:** DU-32 dice que el máximo de 30 puntos es rígido, pero la §0 (línea 131) dice que ese máximo "se edita desde los catálogos", y la subpregunta de P52 sigue abierta.
- **DU-29 frente a RF-DRV-09:**
  - DU-29 rechaza la asignación de toda unidad sin fila en la correspondencia.
  - RF-DRV-09 (línea 510) dice que la fila de la camioneta "no se implementa como rechazo ni como permiso".
  - El criterio sigue a DU-29 y a P7: la asignación de la camioneta se rechaza hasta que P7 decida.

**Hallazgos**
- [MAJOR] TASK-002.md:69, 71, 415 y 596: autoaprobación del ADS en la corrección de kilometraje; DU-16 y RF-USR-09 frente a DU-18 y RF-VEH-08 [SO][R3] → requirements-analyst, para preguntarlo al usuario.
- [MINOR] TASK-002.md:131: el máximo de 30 puntos aparece como editable, en contra de DU-32 y de la subpregunta abierta de P52 → requirements-analyst.
- [MINOR] TASK-002.md:1234 y 1308: C23 y P4 no recogen DU-33 → requirements-analyst.
- [MINOR] TASK-002.md:1212: C1 sigue diciendo que P26 está abierta y es necesaria antes de la Fase 3, cuando DU-19 ya la respondió → requirements-analyst.
- [MINOR] TASK-002.md:510: redacción de la fila de la camioneta en RF-DRV-09, en choque con DU-29 → requirements-analyst.
- [MINOR] TASK-002.md:489 y 596: RF-INS-09, RN-29 y RF-USR-09 no dicen quién "solicita" una liberación, así que la separación de funciones no se puede probar ahí. Depende de P10; hace falta antes de la Fase 5 → requirements-analyst.
- [MINOR] TASK-002.md:99 y 444: "obligatorio" en DU-31 debería leerse como "aplica y su falta genera alerta", sin bloquear (DU-8). Tampoco está definido qué hace el sistema con la vigencia de 2 años del COR (proponer, avisar o nada) → requirements-analyst.
- [MINOR] Puntos sin definir; los criterios los marcan como "no definido" y no los prueban → requirements-analyst:
  - TASK-002.md:424: si una unidad remolcada puede tener horómetro, y si las lecturas de horas se auditan (DU-19 solo nombra el kilometraje).
  - TASK-002.md:418: baja con fecha futura o anterior a la adquisición, y baja de una unidad con una asignación activa o un enganche abierto.
  - TASK-002.md:420: cambiar de motorizado a remolcado, o al revés, un tipo que ya tiene unidades.
  - TASK-002.md:570: el límite exacto de "N días" del indicador (c) y qué significa "kilometraje recorrido en el período" en (d).
  - TASK-002.md:596: si un usuario que solicitó con otro rol y después pasó a ADS puede usar la excepción.

**Para technical-lead**
- **Riesgos operativos:**
  - Sin la equivalencia "E cubre C" (DU-29), un conductor que solo tiene E no puede llevar un camión rígido pequeño hasta que el ADS añada E a esa fila. Si E habilita lo de C ante la ANT sigue sin verificar (DU-30).
  - Toda camioneta es inasignable hasta que P7 decida su fila.
  - Por DU-26, una unidad dada de baja que siga enganchada sigue sumando kilometraje derivado.
- **Entornos que harán falta:**
  - Un intento de acceso desde fuera de la red interna, con evidencia de devops-engineer, para AC-USR-13.
  - Una segunda máquina para la copia del respaldo, para AC-INF-04 en la Fase 8.

## INFORME
TASK-ID: TASK-006
Agente: test-analyst
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-002.md (solo la sección Criterios de aceptación)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-006.md (solo la sección Criterios de aceptación)
Comandos ejecutados:
- ninguno
Hallazgos:
- [MAJOR] project-management/tasks/TASK-002.md:69,71,415,596 — autoaprobación del ADS en la corrección de kilometraje: DU-16 y RF-USR-09 exigen un rol distinto; DU-18 y RF-VEH-08 admiten la excepción [SO][R3] → requirements-analyst (pregunta al usuario)
- [MINOR] project-management/tasks/TASK-002.md:131 — el máximo de 30 puntos aparece como editable, en contra de DU-32 y de la subpregunta abierta de P52 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1234,1308 — C23 y P4 no recogen DU-33 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:1212 — C1 da P26 por abierta pese a DU-19 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:510 — la fila de la camioneta en RF-DRV-09 choca con DU-29 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:489,596 — falta quién solicita una liberación; la separación de funciones no se puede probar (P10, antes de la Fase 5) → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:99,444 — "obligatorio" del COR frente a DU-8, y uso de la vigencia de 2 años sin definir → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:418,420,424,570,596 — sin definir: horómetro en remolcadas y su auditoría, fechas y condiciones de la baja, cambio motorizado/remolcado de un tipo en uso, límite de N y definición de (d), excepción del ADS tras cambio de rol → requirements-analyst
Pendientes:
- Resolver el MAJOR con el usuario y reescribir después el caso pendiente de AC-VEH-05 y AC-USR-12.
- Entornos para AC-USR-13 (acceso desde fuera de la red interna) y AC-INF-04 (segunda máquina) → technical-lead y devops-engineer.
