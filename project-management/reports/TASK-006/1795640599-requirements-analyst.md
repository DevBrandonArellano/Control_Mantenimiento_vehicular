<!-- capturado por capture-report.sh · 2026-11-25 16:03:19 · evento=PostToolUse · agent_id=a3a9dc0bd47444819 -->
Cuarta pasada hecha: las cuatro respuestas del lote 6 quedan registradas en `TASK-002.md` como DU-36 a DU-39. Solo he editado el cuerpo de `TASK-002.md` y la sección `## Requisitos` de `TASK-006.md`. No he tocado el estado, los criterios de aceptación, `ROADMAP.md`, `docs/database/`, `.claude/rules/`, `ARCHITECTURE.md`, `docs/PROJECT.md` ni los worktrees.

**Decisiones registradas (§0)**
- **DU-36 (P46):** la excepción del ADS solo vale si era ADS al solicitar y al autorizar; un cambio de rol posterior no la habilita. Si ADS-2 autoriza lo que solicitó ADS-1, es una autorización ordinaria: se acepta sin motivo de excepción y la auditoría no la marca como excepción. Precisa DU-18 y DU-34.
- **DU-37 (P35):** la baja no admite fecha futura ni anterior a la adquisición, y se rechaza si la unidad tiene una asignación activa o un enganche abierto, como cabezal o como remolcado. Precisa DU-23.
- **DU-38 (P33):** N = 15 días, configurable. Precisa DU-20.
- **DU-39 (P6):** solo las unidades motorizadas pueden tener horómetro, y sus lecturas de horas se auditan igual que el kilometraje. Precisa DU-22 y amplía DU-19.

**Qué cambia en `TASK-002.md`**
- **Requisitos:** reescritos o ampliados RF-VEH-08, RF-VEH-11, RF-VEH-13, RF-VEH-17, RF-DSH-01, RF-USR-09 y RF-AUD-02 (este último añade las lecturas de horas a lo auditado).
- **Reglas:** ajustadas RN-02 y RN-48; nuevas RN-51 (baja) y RN-52 (horómetro).
- **Casos de uso:** UC-ADF-01 (A5: una remolcada no puede tener horómetro); UC-ADF-03 (actor, A3 y nuevos A6, A7 y A8); nuevo UC-ADF-13 (dar de baja una unidad). En UC-ADF-13 el actor es el ADF más el ADS por la convención general; RF-VEH-11 no nombra actor, así que lo tomé del alta y la modificación.
- **Conflictos:** actualizados C3, C14 y C24; ninguno cambia de estado.
- **Resto:** tabla 7.0 (P6, P33, P35, P46), textos de esas cuatro preguntas, secciones 1.1, 1.9 y 1.10, lista de reglas pendientes de la sección 4, fila DB-1 y nota de supuestos (ninguno nuevo ni superado).

**Dos subpreguntas nuevas, abiertas y sin respuesta inventada**
- **P46:** en la corrección de kilometraje, si el solicitante cambió de rol, ¿qué rol suyo cuenta para exigir un autorizador de rol distinto, el de la solicitud o el actual? Ejemplo: ADF-1 solicita, pasa a SUP, y SUP-2 quiere autorizar. Recomiendo el rol que tenía al solicitar, coherente con DU-36.
- **P33:** ¿la aprobación de una corrección cuenta como lectura en (c)? Recomiendo que no.

La respuesta de P35 solo nombra la adquisición, así que sigue abierto si la fecha de baja puede ser anterior a la última lectura, asignación o enganche de la unidad.

Hay dos frases de `docs/PROJECT.md` que ya no encajan; no las he tocado porque el encargo no lo pedía, y cambiarlas requiere la aprobación del usuario:
- La línea 52 dice que "en los demás casos la autoriza un rol distinto del solicitante". Con DU-36, un ADS sí puede autorizar lo que solicitó otro ADS, aunque tengan el mismo rol.
- La línea 15 dice "horómetro opcional por vehículo". Con DU-39, solo lo tienen las motorizadas.

## INFORME
TASK-ID: TASK-006
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: PENDIENTE (docs/PROJECT.md líneas 15 y 52 desalineadas con DU-36 y DU-39; corregirlas requiere la aprobación del usuario)
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-002.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-006.md
Comandos ejecutados:
- ninguno
Hallazgos:
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/PROJECT.md:52 — "en los demás casos la autoriza un rol distinto del solicitante" contradice DU-36 (un ADS puede autorizar lo que solicitó otro ADS) → technical-lead (con aprobación del usuario)
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/PROJECT.md:15 — "horómetro opcional por vehículo" no recoge que solo lo tienen las motorizadas (DU-39) → technical-lead (con aprobación del usuario)
Pendientes:
- Criterios que test-analyst debe reescribir en TASK-002:
  - AC-VEH-05: ADS-2 sobre ADS-1 es ordinaria y se acepta; un cambio de rol en cualquier sentido se rechaza (DU-36); el caso de P46 queda no definido.
  - AC-USR-12, y también AC-USR-07: el cambio de rol pasa de "no definido" a rechazo; ADS-2 sobre ADS-1 sin marca de excepción.
  - AC-VEH-09: fecha futura o anterior a la adquisición rechazada; baja con asignación activa o enganche abierto rechazada (DU-37, RN-51, UC-ADF-13); fecha anterior al último hecho registrado no definida (P35).
  - AC-VEH-19: (4) remolcada sin horómetro, rechazado en alta, modificación y lectura; (5) lecturas de horas auditadas; (1) a (3) siguen no definidas.
  - AC-DSH-01: N = 15 en una instalación nueva y configurable; siguen no definidos el límite de N, la definición y el período de (d), la corrección como lectura en (c), las remolcadas y las bajas.
  - Revisar también: AC-VEH-01 (horómetro en remolcadas), AC-AUD-01 y AC-AUD-02 (auditoría de horas, DU-39) y AC-VEH-16 (cambio de tipo en uso, sigue P35).
- Preguntas que siguen abiertas:
  - P46: rol del solicitante que cuenta para el rol distinto tras un cambio de rol (nueva, BLOQUEA-INICIO Fase 3).
  - P35: cambio de motorizado a remolcado de un tipo en uso; fecha de baja anterior a la última lectura, asignación o enganche; además DB-14, tipos que usan datos de carga y MTOP, resto de datos obligatorios y de las remolcadas, ámbito de la unicidad de código y motor.
  - P33: límite exacto de N; definición y período de (d); si una corrección aprobada cuenta como lectura en (c) (nueva); remolcadas y bajas.
  - P6: subpreguntas (1) capturas que registran horas, (2) lectura inferior y corrección, (3) sustitución del horómetro.

