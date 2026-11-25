<!-- capturado por capture-report.sh · 2026-11-25 15:09:55 · evento=PostToolUse · agent_id=a0b00e3f5a5872d8c -->
Ya no queda ninguna contradicción BLOCKER ni MAJOR entre las DU y los criterios de TASK-006, así que mi veredicto es APROBADO. Mi MAJOR anterior (la autoaprobación del ADS en la corrección de kilometraje) queda resuelto en los criterios con DU-34. Al reescribir han salido dos huecos nuevos. Son MINOR y los he marcado como "no definido", pero el primero es [SO][R3] y conviene preguntarlo junto con P46, antes de que empiece la Fase 3.

No he ejecutado ningún comando: solo he leído y editado. En `TASK-002.md` solo he tocado la sección Criterios de aceptación, y en `TASK-006.md` solo el campo Criterios de aceptación.

**Qué cambia en TASK-002 (cuarta revisión; ningún criterio cambia de número)**
- **Convenciones:**
  - el máximo de 30 puntos es rígido y no es un parámetro configurable;
  - el COR "aplica" desde 3.500 kg y su falta o vencimiento solo genera alerta (DU-35);
  - los 2 años de vigencia del COR están decididos, pero no se prueban como comportamiento hasta que se responda P30;
  - nueva convención "No definido (Pn)": ninguna opción se prueba como aprobada, ni como permiso ni como rechazo.
- **AC-GEN-03:**
  - el máximo de 30 sale de lo configurable: un intento de cambiarlo por la API se rechaza (o la operación no existe) y un saldo de 31 se sigue rechazando;
  - si el máximo sigue al saldo inicial queda no definido (P52);
  - sale de la lista la vigencia del COR, porque su efecto no está definido (P30) y no se puede probar.
- **AC-VEH-05:**
  - se acepta que ADS-1 solicite y autorice su propia corrección con motivo de excepción; se audita como excepción, con ADS-1 como solicitante y autorizador y los dos motivos;
  - sin motivo, vacío o solo con espacios se rechaza y el kilometraje sigue en 85.000. El motivo de la corrección no sustituye al de la excepción, porque RF-VEH-08 pide los dos;
  - que SUP-1 autorice la solicitud de ADS-1 es una autorización ordinaria;
  - ADF-2 sobre ADF-1 sigue rechazado;
  - quedan no definidos el cambio de rol (P46) y las subpreguntas de P5.
- **AC-USR-07:**
  - la excepción del ADS cubre también la corrección de kilometraje;
  - el rol distinto del solicitante solo se exige en la corrección;
  - la liberación solo entra en la lista si P10 le aplica la regla;
  - el paso de ADF a ADS queda no definido (P46).
- **AC-USR-12:**
  - cubre la corrección de kilometraje;
  - la marca de excepción la pone el servidor; un campo "excepción" enviado en la petición se ignora;
  - dos autorizaciones simultáneas de la misma solicitud: solo una tiene éxito;
  - el cambio de rol (P46) queda no definido en los dos sentidos, y la liberación también (P10).
- **AC-DOC-01, 04 y 09:**
  - el COR "aplica"; ausente o vencido no bloquea ninguna asignación, tampoco por la API, y el estado de la unidad no cambia;
  - en la remolcada, la parte de asignación sigue P53 y P54;
  - qué hace el sistema con la vigencia de 2 años queda no definido (P30, opciones (a), (b) y (c)).
- **AC-DRV-01 y AC-DRV-10:** el máximo de 30 no es editable; con otro saldo inicial (y con un saldo inicial por encima de 30) queda no definido (P52).
- **Marcados como "no definido":**
  - AC-VEH-09 (P35, fechas de la baja y baja de una unidad en uso);
  - AC-VEH-16 (P35, cambio de motorizado a remolcado de un tipo con unidades);
  - AC-VEH-19 (P6 (4) horómetro en remolcadas y (5) auditoría de las horas);
  - AC-DSH-01 (P33 (1) límite exacto de N y (2) fórmula de (d); ninguna prueba fija una cifra esperada de (d));
  - AC-INS-07 (P10, quién solicita la liberación).

**TASK-006:** he añadido el resumen de esta cuarta revisión y un CA-4 nuevo. Comprueba que ningún criterio deja pendiente la autoaprobación del ADS, ni trata el COR como bloqueante o el máximo de 30 como configurable, y que las subpreguntas abiertas aparecen como "no definido".

**Huecos nuevos (requirements-analyst, para preguntar al usuario)**
- **ADS-2 autorizando la corrección que solicitó ADS-1.** Los dos tienen el mismo rol, y RF-VEH-08 y RN-02 se pueden leer de dos maneras: que "salvo el ADS con motivo auditado" valga para cualquier ADS con motivo, o solo para el propio solicitante ("la suya"). Lo he dejado como no definido en AC-VEH-05 y AC-USR-12. Propongo añadirlo como subpregunta de P46, que ya bloquea el inicio de la Fase 3.
- **Si la aprobación de una corrección cuenta como "lectura" en el indicador (c) del dashboard.** Ningún requisito lo dice; encaja en P33.

## INFORME
TASK-ID: TASK-006
Agente: test-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-002.md (solo la sección Criterios de aceptación)
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-006.md (solo la sección Criterios de aceptación)
Comandos ejecutados:
- ninguno
Hallazgos:
- [MINOR] project-management/tasks/TASK-002.md:418,749 (RF-VEH-08, RN-02) — ADS-2 autorizando la corrección de kilometraje solicitada por ADS-1: mismo rol y la excepción admite dos lecturas; se ha marcado "no definido" en AC-VEH-05 y AC-USR-12 [SO][R3]. Conviene añadirlo a P46 antes de la Fase 3 → requirements-analyst
- [MINOR] project-management/tasks/TASK-002.md:571-576 (RF-DSH-01) — no se dice si la aprobación de una corrección cuenta como lectura en el indicador (c); se ha marcado "no definido" en AC-DSH-01; encaja en P33 → requirements-analyst
Pendientes:
- Preguntas al usuario que bloquean el inicio de la Fase 3: P46 (cambio de rol y, propuesto, ADS-2 sobre ADS-1), P35, P33 y P6. Antes de la Fase 5: P10 y P30. Además, la subpregunta de P52 (máximo con otro saldo inicial) → technical-lead
- Entornos ya señalados en la ronda anterior: acceso desde fuera de la red interna para AC-USR-13 y segunda máquina para AC-INF-04 → technical-lead y devops-engineer
