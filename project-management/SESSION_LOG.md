# Session Log

> **Quién escribe qué**: `project-manager`, con el skill `session-close`. Solo se añaden entradas al final; las anteriores no se editan.
> El bloque `### Next Actions` de la **última** entrada pasa a `PROJECT_STATE.md`.
>
> **Formato de cada entrada** (lo leen los scripts; respeta los encabezados):
>
> ```
> ## SESSION YYYY-MM-DD HH:MM
> ### Objetivo de la sesión
> ### Hecho (con evidencia)
> - TASK-NNN: ESTADO_ANTERIOR → ESTADO_ACTUAL · evidencia: ...
> ### Pendiente
> ### Bloqueos
> ### Decisiones
> - ADR-NNN / aprobaciones registradas en APPROVALS.md
> ### Pruebas ejecutadas
> - TASK-NNN · criterio · PASS/FAIL (de TEST_REPORT.md)
> ### Next Actions
> 1. ...
> 2. ...
> 3. ...
> ```

## SESSION 2026-11-16 12:05
### Objetivo de la sesión
Arrancar el proyecto "Sistema de Gestión y Control de Flota Vehicular" (camiones de una planta industrial en Ecuador) usando la fábrica de agentes de `D:\BACSS\PRODUCTOS\Agents`, y preparar la Fase 1 (análisis y arquitectura, sin código).

### Hecho (con evidencia)
- Proyecto creado con `bash scripts/new-project.sh` desde la plantilla `D:\BACSS\PRODUCTOS\Agents`: la fábrica se copió con el estado en blanco y se inicializó git en `main`. Evidencia: `git log --oneline` muestra dos commits, `3778260 chore: init AI Factory 1.0.0` y `6513d23 chore(pm): estado inicial`. La comprobación de integridad dio 489 correctas, 0 errores y 5 avisos; los avisos no se revisaron.
- El usuario entregó la especificación completa del producto (17 secciones: vehículos, mantenimiento preventivo y correctivo, llantas, inspección semanal, conductores y licencias, asignaciones, alertas, dashboard, roles, auditoría, seguridad, interfaz, arquitectura y 8 fases) y la primera tarea: un análisis técnico y funcional con 12 entregables, sin código. Evidencia: solo la conversación; la especificación no está guardada en ningún archivo (ver Pendiente).
- Modelo de 13 agentes cambiado a `fable` en `.claude/agents/`: technical-lead, project-manager, software-architect, requirements-analyst, database-engineer, api-architect, security-engineer, ux-ui-designer, code-reviewer, test-analyst, reliability-engineer, performance-engineer e integration-engineer. Los otros 9 agentes siguen en `sonnet`. Evidencia: `git status --short` muestra esos 13 archivos modificados y sin commit; `grep -n "^model:" .claude/agents/*.md` devuelve 13 líneas `model: fable` y 9 `model: sonnet`.
- No se creó ninguna tarea ni se registró ningún cambio de estado.

### Pendiente
- `docs/PROJECT.md` sigue con la plantilla vacía. El contenido ya está redactado en la conversación (visión, alcance, roles, reglas de negocio, restricciones y stack) y debe escribirlo `requirements-analyst` con aprobación del usuario.
- La especificación íntegra del usuario no está guardada en ningún archivo. Debe incorporarse como `docs/SPEC_ORIGINAL.md` dentro del worktree de la primera tarea.
- `ADR-001` (stack) está sin proponer y `/stack-setup` está sin ejecutar.
- Los 12 entregables del análisis de la Fase 1 están sin empezar.
- Falta el commit de los cambios de modelo en `.claude/agents/`. Es un cambio protegido y el usuario aún no lo ha pedido.
- Los 5 avisos de la comprobación de integridad están sin revisar.

### Bloqueos
- La sesión se abrió antes de que existiera el proyecto, así que los 22 agentes de la fábrica no estuvieron registrados durante casi toda la sesión y no se pudo lanzar a `requirements-analyst`. El hook `guard-paths.sh` bloqueó correctamente la escritura directa de `docs/PROJECT.md` (fuera de las rutas de technical-lead) y de `docs/SPEC_ORIGINAL.md` (entregable que va en el worktree de una tarea). No se saltaron los controles. Al final de la sesión los agentes ya aparecían disponibles.
- Pregunta sin responder por el usuario: ¿los camiones circulan por vías públicas o solo dentro de la planta? De la respuesta depende si la matrícula, la revisión técnica vehicular y el SOAT entran al alcance.

### Decisiones
- Reparto de modelos decidido por el usuario: Fable 5.2 hace todo el razonamiento (análisis, arquitectura, datos, seguridad, contratos y revisión) y la programación se baja después a un modelo de código más económico (backend-developer, frontend-developer, devops-engineer y qa-automation). Se aprobó verbalmente en la conversación; no está registrado en APPROVALS.md.
- Stack declarado por el usuario como obligatorio: Python + Django + Django REST Framework, PostgreSQL, React + TypeScript + Vite + Tailwind CSS, Docker + Docker Compose y Celery + Redis. Está pendiente de formalizar en `ADR-001`.
- El sistema debe ajustarse a Ecuador: licencias ANT, cédula/RUC, zona horaria America/Guayaquil, USD e IVA.
- ADR aceptados: ninguno. Aprobaciones registradas en APPROVALS.md: ninguna.

### Pruebas ejecutadas
- Ninguna: no hay código ni tareas.

### Next Actions
1. Abrir la sesión dentro de la carpeta del proyecto con `claude --continue`, que conserva la conversación con la especificación del usuario (si se abre una sesión nueva, pedirle que vuelva a pegarla), y confirmar que el modelo de la sesión es Fable 5.2. TASK-ID: ninguno.
2. Lanzar a `requirements-analyst` para rellenar `docs/PROJECT.md` con el contenido ya redactado; el usuario lo aprueba en el diálogo de permisos. TASK-ID: ninguno.
3. Pedir al usuario la respuesta sobre si los camiones circulan por vías públicas o solo dentro de la planta, y preguntarle si quiere el commit de los cambios de modelo de `.claude/agents/`. TASK-ID: ninguno.
4. Ejecutar `/stack-setup`: `software-architect` genera las reglas de stack y propone `ADR-001`; el usuario lo aprueba con `approve.sh`. TASK-ID: ninguno.
5. Crear la primera tarea (Fase 1, análisis, sin código) con `state.sh new`, guardar en su worktree `docs/SPEC_ORIGINAL.md` y producir los 12 entregables con requirements-analyst, software-architect y database-engineer: análisis de requerimientos, requerimientos funcionales y no funcionales, reglas de negocio, casos de uso por rol, modelo entidad-relación, tablas y campos de PostgreSQL, diagrama de arquitectura, estructura de carpetas, estrategia de alertas, riesgos, plan por fases y criterios de aceptación por módulo, más la lista de requerimientos faltantes y preguntas al usuario. TASK-ID: el que asigne `state.sh new` (todavía no existe).
6. No iniciar ninguna tarea de código hasta que `ADR-001` esté aceptado y la Fase 1 esté verificada.

## SESSION 2026-11-30 16:50
### Objetivo de la sesión
Retomar el proyecto y, con el usuario ausente, avanzar en dos tareas sin tomar decisiones que le corresponden: TASK-008 (corregir ISSUE-073 y los MINOR de la revisión) y TASK-013 (corregir los hallazgos de la revisión de ADR-002, el backend en Rust).

> Las sesiones del 2026-11-25 y del 2026-11-27 no se cerraron y no se reconstruyen aquí. Lo ocurrido en ellas está en el historial de estados de `project-management/tasks/TASK-001.md` a `TASK-013.md` y en `project-management/APPROVALS.md`. El commit `91f007a` (2026-11-30 09:04) registra en `main` la gestión que quedó pendiente de esas sesiones: revisiones de TASK-008 y TASK-013, exenciones sin Docker, la decisión de pasar el backend a Rust y las ISSUE-048 a ISSUE-074.

### Hecho (con evidencia)
- TASK-013: IN_PROGRESS → IN_REVIEW. Hubo tres rondas de corrección de software-architect, con tres ciclos de estado registrados en el historial de la tarea:
  - 09:25 IN_PROGRESS → IMPLEMENTED → IN_REVIEW (commit `7a3c2d2`); 09:32 vuelve a IN_PROGRESS por la 2.ª revisión (ISSUE-075 MAJOR, ISSUE-076 e ISSUE-077 MINOR).
  - 09:39 IMPLEMENTED → IN_REVIEW (`a608907`); 09:45 vuelve a IN_PROGRESS: la 3.ª revisión salió aprobada, pero se corrigen dentro de la tarea los MINOR ISSUE-079 e ISSUE-080.
  - 09:54 IMPLEMENTED → IN_REVIEW (`0e620db`).
  - Evidencia: `git -C .worktrees/TASK-013 log` (`7a3c2d2`, `a608907` y `0e620db`, todos del 2026-11-30).
- TASK-013, 4.ª revisión, sobre `0e620db`: la aprobaron code-reviewer (`reports/TASK-013/1796050820-code-reviewer.md`, solo MINOR) y security-engineer (`1796050673-security-engineer.md`, solo MINOR). documentation-engineer había aprobado en la 2.ª ronda (`1796048828-documentation-engineer.md`). `state.sh gate TASK-013` da PASS en implementation y documentation, los tres informes exigidos en APROBADO y solo queda pendiente la aprobación del usuario (`approve.sh TASK-013:verify`).
- ADR-002 (PROPOSED) actualizado en `main` con cada ronda: commits `cd4e2a0`, `bf5fc1e`, `5c887e1` y `9d49974`. En el último, software-architect alinea la sección «Comandos de la fábrica» con `factory.config.json` del worktree (`reports/TASK-013/1796050927-software-architect.md`, comparación literal con `grep -F` en PASS).
- KNOWN_ISSUES.md:
  - Cerrados: ISSUE-063 a ISSUE-070 (de la revisión del 2026-11-27), ISSUE-075 a ISSUE-077, ISSUE-079 e ISSUE-080.
  - Abiertos hoy: ISSUE-075 a ISSUE-082. Siguen abiertos ISSUE-078 (`tests/integration/database/lib/harness.sh:15`, en la rama de TASK-008), ISSUE-081 e ISSUE-082 (MINOR de la 4.ª revisión, para pulir las reglas antes de TASK-010).
- TASK-014: — → PLANNED (09:05), R3, dueño database-engineer, depende de TASK-013. Rehace la documentación de base de datos sin Django (ISSUE-054 e ISSUE-059). Evidencia: historial de `tasks/TASK-014.md`.
- TASK-008: IN_PROGRESS → IMPLEMENTED (16:51), registrado en el historial de `tasks/TASK-008.md`. La transición se concedió mientras se cerraba esta sesión. database-engineer hizo los commits `887c1d0` (ISSUE-062) y `90925f4` (ISSUE-072, ISSUE-073 e ISSUE-074; su parte), ambos a las 16:48 en `.worktrees/TASK-008`. Su informe es `reports/TASK-008/1796075460-database-engineer.md`: APROBADO, sin hallazgos, con pendientes para qa-automation, integration-engineer y security-engineer.

### Pendiente
- **TASK-008 (IMPLEMENTED)**: ISSUE-062, 071, 072, 073 y 074 siguen OPEN en KNOWN_ISSUES.md; nadie ha confirmado todavía la corrección. `state.sh gate TASK-008` muestra:
  - ISSUE-073 (MAJOR) abierto;
  - los informes de code-reviewer, security-engineer y software-architect en STALE;
  - la aprobación del usuario pendiente.

  Quedan de su informe:
  - qa-automation: pruebas de ISSUE-072 e ISSUE-074 y quitar el `printf` muerto de `test_validation.sh`;
  - integration-engineer: ISSUE-062 con PostgreSQL efímero;
  - security-engineer: el criterio de ISSUE-062.

  El informe de database-engineer queda sin commit en `main`, igual que `tasks/TASK-008.md` y `evidence/TASK-008/implementation.log`.
- **Decisiones del usuario** (ninguna está en APPROVALS.md):
  - Aceptar ADR-002 y los cambios de `.claude/rules/stack/` y `factory.config.json`. Esto incluye la excepción 1 (sesión y CSRF propios) y las dependencias de producción: entra `time` >= 0.3.55 y salen `chrono`, `chrono-tz` y `hex`.
  - Caducidades de sesión: 30 min de inactividad y 12 h absoluta (DECISIONS.md:159 y :239).
  - Límite de 512 MiB por contenedor de `backend` y `worker` (P28).
  - Tamaño máximo de subida de imagen, `FLEET_IMAGE_MAX_UPLOAD_MIB` (P18; `backend.md:62` en el worktree de TASK-013).
  - Umbrales, ventana y esperas del límite de intentos de inicio de sesión.
  - Verificar TASK-013 (R3) y después TASK-008 (R3).
- **Cambios sin commit en archivos protegidos de la fábrica, sin aprobación registrada**:
  - `scripts/lib/evidence-lib.sh`: con el cambio, la exención vale también para comandos configurados que no se pueden ejecutar sin Docker.
  - `.claude/skills/testing/SKILL.md` y `docs/FACTORY.md`: documentan ese cambio.
  - Ojo: los EXEMPT de build y test_unit que hoy muestra `gate TASK-008` dependen de ese cambio sin aprobar.
- **Issues de normativa**: ISSUE-037 (licencia C/E por capacidad de carga) e ISSUE-038 (certificado COR), ambos MAJOR y OPEN.
- **Issues para project-manager tras aceptar ADR-002**: ISSUE-055 y 058 (ROADMAP.md todavía cita Django y Celery/Redis en la Fase 2). Para replantear TASK-009 a TASK-012 según ADR-002: ISSUE-056.
- **Sin revisar**: `state.sh check` avisa de 34 informes sin TASK-ID en `project-management/reports/_untagged/`.

### Bloqueos
- TASK-013 solo espera la aprobación del usuario. TASK-014 depende de TASK-013.
- TASK-008 no puede pasar a VERIFIED mientras ISSUE-073 (MAJOR) siga abierto y no se repitan las revisiones que están en STALE.
- El orden de integración depende de TASK-008: los comandos nuevos de la fábrica (TASK-013) ejecutan `tests/database/run.sh`, que llega con TASK-008.
- Mientras no se integre TASK-013, `factory.config.json` de `main` mantiene los comandos de Django. `security_scan` de TASK-013 falló por eso (ver Pruebas).

### Decisiones
- No hay aprobaciones nuevas del usuario: la última entrada de APPROVALS.md es del 2026-11-27 18:48 (`CHANGE:stack-backend-rust`). No hay ADR aceptados hoy; ADR-002 sigue PROPOSED.
- Orden de integración fijado por technical-lead: TASK-008 antes que TASK-013. No es una aprobación del usuario.
- Los MINOR ISSUE-079 e ISSUE-080 se corrigieron dentro de TASK-013 antes de pedir la aprobación del usuario. ISSUE-081 e ISSUE-082 se dejan para pulir las reglas antes de TASK-010, e ISSUE-078 para la rama de TASK-008/TASK-009.

### Pruebas ejecutadas
- TASK-013 · security_scan · FAIL · commit `7a3c2d2` · 2026-11-30 09:29. Salió con código 127 porque `infra/scripts/ensure-env.sh` no existe: es el comando de Django que sigue en `main`. Este criterio no se exige para una tarea `docs` R3. Fuente: TEST_REPORT.md y `evidence/TASK-013/security_scan.json`.
- TASK-008: `evidence.sh` no registró hoy ninguna ejecución de prueba; solo la de implementation. En TEST_REPORT.md, build, test_unit, test_integration y security_scan figuran EXEMPT (aprobado el 2026-11-25; ver Pendiente sobre `evidence-lib.sh`) y lint PENDING. database-engineer dice en su informe que `tests/database/run.sh` dio 486 aprobadas, 0 fallidas y 2 omitidas, pero ese resultado no está en `evidence/` y no cuenta como PASS.

### Next Actions
1. TASK-008: pasar la tarea de IMPLEMENTED a IN_REVIEW, con el informe `reports/TASK-008/1796075460-database-engineer.md` sobre `887c1d0` y `90925f4`, y relanzar a qa-automation (pruebas de ISSUE-072 y 074), a integration-engineer (ISSUE-062) y a code-reviewer, security-engineer y software-architect, cuyos informes están en STALE. Cerrar ISSUE-062, 072, 073 y 074 solo cuando la revisión confirme la corrección.
2. TASK-013: pedir al usuario, con `approve.sh`, la aceptación de ADR-002 (excepción 1 y dependencias de producción `time`, `chrono`, `chrono-tz` y `hex`) y de los valores pendientes: caducidades de 30 min y 12 h, 512 MiB (P28), `FLEET_IMAGE_MAX_UPLOAD_MIB` (P18) y umbrales del límite de intentos. Pedirle también una decisión sobre los cambios sin commit en `scripts/lib/evidence-lib.sh`, `.claude/skills/testing/SKILL.md` y `docs/FACTORY.md`.
3. TASK-008 y TASK-013: con la aprobación del usuario, verificar e integrar primero TASK-008 y después TASK-013 (`state.sh integrate`).
4. TASK-014: tras integrar TASK-013, pulir las reglas (ISSUE-081 y 082; ISSUE-078 con TASK-009), replantear TASK-009 a TASK-012 para Rust (ISSUE-056), actualizar ROADMAP.md (ISSUE-055 y 058; project-manager, con aprobación del usuario) e iniciar TASK-014.
