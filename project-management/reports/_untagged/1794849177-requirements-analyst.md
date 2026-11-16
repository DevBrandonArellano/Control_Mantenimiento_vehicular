<!-- capturado por capture-report.sh · 2026-11-16 12:12:57 · evento=PostToolUse · agent_id=a35907babfd85c780 -->
`docs/PROJECT.md` ya refleja la decisión del usuario: los camiones circulan por vías públicas y la documentación legal del vehículo entra al alcance. Las tres ediciones se aplicaron sin que el hook ni el diálogo de permisos las denegaran.

Archivo: `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\PROJECT.md`

## Líneas cambiadas

**1. Alcance → Incluido (línea nueva, insertada tras la de conductores y licencias)**

- Antes: no existía.
- Después: `- Control de la documentación legal del vehículo para circular por vías públicas en Ecuador (matrícula, revisión técnica vehicular y SOAT) y de sus vencimientos, enlazado con el tipo de alerta "Documentación pendiente" (sección 9 de la especificación) y con el elemento de inspección "Documentación del vehículo" (sección 6). Decisión del usuario del 2026-11-16, no figura en la especificación original; el detalle está pendiente de definir en el análisis de la Fase 1 (ver Restricciones).`

**2. Alcance → Excluido (última viñeta)**

- Antes: `- **(pendiente de confirmar)** Matrícula, revisión técnica vehicular y SOAT: dependen de si los camiones circulan por vías públicas o solo dentro de la planta (ver Restricciones).`
- Después: `- **(pendiente de confirmar)** Otros documentos del vehículo exigibles además de matrícula, revisión técnica vehicular y SOAT (que sí entran al alcance por decisión del usuario del 2026-11-16, ver Incluido y Restricciones): no están ni incluidos ni excluidos hasta que el usuario decida.`

**3. Restricciones (una viñeta sustituida por dos)**

- Antes: `- **(pendiente de confirmar)** Si los camiones circulan por vías públicas o solo dentro de la planta. De la respuesta depende que matrícula, revisión técnica vehicular y SOAT entren al alcance. No se asume ninguna de las dos opciones.`
- Después:
  - `- Los camiones circulan por vías públicas (decisión del usuario del 2026-11-16, no figura en la especificación original). Por tanto, la documentación legal del vehículo para circular en Ecuador (matrícula, revisión técnica vehicular y SOAT) entra al alcance.`
  - `- **(pendiente de confirmar)** Detalle del control de esa documentación, a definir con el usuario en el análisis de la Fase 1: qué campos lleva cada documento, con qué antelación se alerta de su vencimiento, si existen otros documentos exigibles y si un documento vencido bloquea la asignación del vehículo. Esto último es una regla de seguridad operativa y la decide el usuario; no se asume ninguna respuesta.`

No toqué nada más: los pendientes de correo, GPS/telemetría, facturación electrónica e integraciones siguen igual, y tampoco cambié Reglas de negocio, encabezados ni notas de plantilla. No añadí ninguna regla de bloqueo por documento vencido.

## Dos puntos que no edité y conviene decidir

- **Visión (línea 11)**: sigue diciendo "camiones que operan dentro de una planta industrial". No es una mención de la pregunta pendiente y no la toqué, pero puede leerse como contradictoria con la circulación por vías públicas. Sugiero que el usuario decida si se matiza.
- **Término "SOAT"**: lo escribí tal como venía en el encargo. Según mi conocimiento, en Ecuador el SOAT fue sustituido en 2015 por el SPPAT, que se paga junto con la matrícula; no lo he verificado contra una fuente. Conviene confirmar la denominación vigente con el usuario en la Fase 1.

## INFORME
TASK-ID: ninguno
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\docs\PROJECT.md
Comandos ejecutados:
- ninguno (solo lectura y edición del archivo)
Hallazgos:
- [MINOR] docs/PROJECT.md:11 — la Visión dice "camiones que operan dentro de una planta industrial"; puede leerse como contradictoria con la decisión de que circulan por vías públicas. No editado por estar fuera del encargo → technical-lead (elevar al usuario)
- [MINOR] docs/PROJECT.md:20 — el término "SOAT" podría estar desactualizado en Ecuador (sustituido por el SPPAT desde 2015, según mi conocimiento, sin verificar); confirmar la denominación vigente con el usuario → technical-lead (elevar al usuario en la Fase 1)
Pendientes:
- Definir con el usuario en la Fase 1: campos de cada documento del vehículo
- Definir con el usuario en la Fase 1: antelación de las alertas de vencimiento
- Definir con el usuario en la Fase 1: si existen otros documentos exigibles
- Decisión del usuario: si un documento vencido bloquea la asignación del vehículo (regla de seguridad operativa)
- Siguen sin decidir: envío real de correo, GPS/telemetría, facturación electrónica e integraciones
