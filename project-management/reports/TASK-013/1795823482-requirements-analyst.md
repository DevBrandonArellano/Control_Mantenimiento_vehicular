<!-- capturado por capture-report.sh · 2026-11-27 18:51:22 · evento=PostToolUse · agent_id=a33aafe6d5172ab38 -->
He actualizado `D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/PROJECT.md` para que el backend pase a Rust según la aprobación `CHANGE:stack-backend-rust` (APPROVALS.md, línea 23). Primero comprobé que esa aprobación existe y lo cubre. Las cinco ediciones están aplicadas. No hay comandos que ejecutar para un cambio solo de documentación.

**Diff aplicado (5 ediciones):**

1. **Línea 72, Restricciones:** "transacciones y migraciones de Django." → "transacciones y migraciones versionadas." No cambia ningún requisito de negocio.
2. **Línea 85, introducción de Stack:**
   - Antes: "... genera las reglas de stack y el `ADR-001`. Hasta que apruebes `ADR-001` no se inicia ninguna tarea de código."
   - Ahora: "... genera las reglas de stack y el ADR del stack. `ADR-001` fijó el stack inicial; `ADR-002` lo reemplaza en el backend (decisión del usuario del 2026-11-27, `CHANGE:stack-backend-rust`). Hasta que apruebes `ADR-002` no se inicia ninguna tarea de código de backend."
3. **Fila Backend:** "Python + Django + Django REST Framework, arquitectura modular por aplicaciones" → "Rust (frameworks y versiones en `ADR-002`, que reemplaza a `ADR-001` en backend), arquitectura modular por dominios; decisión del usuario del 2026-11-27 (`CHANGE:stack-backend-rust`)".
4. **Fila Infraestructura:** quito "Celery + Redis permitidos 'cuando sea necesario' (lo decide `ADR-001`)" y queda "servicio de tareas programadas (su tecnología la decide `ADR-002`)". El resto de la fila no cambia.
5. **Línea "Versiones:"** → "Las propone `software-architect`: las del backend y del servicio de tareas programadas en `ADR-002`; las del resto del stack siguen en `ADR-001`."

Las filas de Frontend, Base de datos, Datos y Testing no cambian. Tampoco el alcance, los roles ni las reglas de negocio. Ya no quedan menciones a Django, Python, Celery, Redis ni DRF en el archivo.

**Decisión: frase que añade una condición nueva.** En la edición 2, "Hasta que apruebes `ADR-002` no se inicia ninguna tarea de código de backend" es redacción mía, derivada de la regla de CLAUDE.md (sin stack aprobado no se inicia ninguna tarea de código). Como restringe el inicio de las tareas de backend, conviene que lo confirmes. Si prefieres no añadir esa condición, basta con quitar esa frase.

## INFORME
TASK-ID: TASK-013
Agente: requirements-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/docs/PROJECT.md
Comandos ejecutados:
- ninguno (solo lectura y edición de docs/PROJECT.md)
Hallazgos:
- [MINOR] docs/PROJECT.md:85 — la frase "Hasta que apruebes ADR-002 no se inicia ninguna tarea de código de backend" es redacción propia, derivada de la regla de CLAUDE.md sobre el stack aprobado; hay que confirmar que se quiere esa condición → technical-lead
Pendientes:
- Confirmar o retirar la frase de condición de la línea 85.
