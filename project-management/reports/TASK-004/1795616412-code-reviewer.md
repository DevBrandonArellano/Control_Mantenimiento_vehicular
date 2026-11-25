<!-- capturado por capture-report.sh · 2026-11-25 09:20:12 · evento=PostToolUse · agent_id=ab9ac0bd83a9a4902 -->
Revisé el diff completo `74af194..7c25c69`: 4 archivos, +16/−10. ISSUE-032, ISSUE-033 e ISSUE-034 quedan resueltos. No encuentro hallazgos BLOCKER ni MAJOR, así que el veredicto es **APROBADO**, con 5 MINOR.

**ISSUE-033 [MAJOR] — resuelto.** La regla está en un solo sitio, `integrity.md:97-100` (§ 3, "Anular una lectura de un cabezal"):
- **Bloqueo:** el servicio de anulación bloquea la fila del cabezal (`select_for_update`). El enganche bloquea esa misma fila, así que anulación y enganche concurrentes se serializan. El servicio de anulación bloquea una sola fila, así que no se puede formar un ciclo de interbloqueo con el de enganche.
- **Punto 1, `ODOMETER_READING_IN_COUPLING`:** cubre `coupling_reading_id` y `uncoupling_reading_id` de cualquier enganche no anulado, también los cerrados. Solo se exime dentro de una `COUPLING_CORRECTION`.
- **Punto 2, `ODOMETER_VOID_NEGATIVE_COUPLING_SEGMENT`:** calcula bien el kilometraje que quedaría ("lectura vigente anterior si es la última; si no, el actual"), coherente con el recálculo por `id` del tipo 3. Mantiene P57 abierta sin fijarla en silencio.
- **Ejemplo:** comprobé la cuenta, 14800 − 150000 = −135200.
- **Extensión a "corrección o anulación":** está en § 9 (`integrity.md:206`), § 13 (`integrity.md:267`), `tables/12-coupling.md:56,106,119` y `tables/02-vehicles.md:125`. Cada sitio da un resumen de una frase y enlaza a § 3, sin copiar la regla.
- **Consulta de consistencia** (`12-coupling.md:106`): busca tramos abiertos negativos y enganches vigentes que apuntan a una lectura anulada, y dice cuándo se ejecuta.
- **Otros:** el registro de cambios está en `README.md:42`; no hay cambios de tablas ni de restricciones.

**ISSUE-032 — resuelto.** `README.md:231` ya no dice "no contradice la regla". Ahora declara una divergencia más estricta que la regla, registrada, citando lo que dice `database.md` (TASK-001) en las líneas 36 y 46. Que el diseño prevalezca tiene base: la regla general de mínimo privilegio gana a una regla de stack (`coding-standards.md`, cabecera).

**ISSUE-034 — resuelto.** La fila de `fleet_odometer_writer` (`README.md:222`) ya no copia los privilegios. Remite a `database.md` § 1 (Roles, "Rol del disparador de kilometraje"); confirmé que ese apartado existe en la línea 41 de la regla de TASK-001 y nombra las columnas. `integrity.md:60` y `README.md:234` se alinearon igual y no queda ningún "copia única". Que sea una referencia en texto y no un enlace Markdown sigue la convención del documento para `.claude/rules/`.

**Enlaces:** los 4 destinos de Markdown del diff existen y `git diff --check` está limpio. Dos referencias en texto no se encuentran en esta rama, `database.md` y RT-20; lo detallo en el último MINOR.

## INFORME
TASK-ID: TASK-004
Agente: code-reviewer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-004 diff --stat 74af194 7c25c69` y `diff 74af194 7c25c69` → PASS
- `git -C .worktrees/TASK-004 diff --check 74af194 7c25c69` → PASS
- `grep` de los códigos de error, encabezados de `integrity.md`, RT-20 y "Rol del disparador de kilometraje" en los worktrees de TASK-004 y TASK-001 y en main → PASS
- `ls` de los destinos de los enlaces del diff → PASS
- `bash scripts/evidence.sh status TASK-004` → PASS (implementation y documentation en PASS; los informes de code-reviewer y software-architect aparecen como STALE, pendientes del nuevo HEAD)
Hallazgos:
- [MINOR] docs/database/README.md:243 — ISSUE-033 pedía una prueba de servicio a backend-developer, pero § 9.5 no la nombra. Ya existe una viñeta parecida para el alta de la unidad. Falta una hermana para "Anulación de lecturas del cabezal" con los dos códigos nuevos y el caso de dos transacciones (anular frente a enganchar), que es lo que sostiene la frase "se serializan" de integrity.md:97. Ahora solo la cubre la norma general de § 9.4 → database-engineer
- [MINOR] docs/database/integrity.md:98 — remite a "`COUPLING_CORRECTION` (§ 10)", pero § 10 es Auditoría y solo nombra la acción. El procedimiento (anular y sustituir en una transacción) está en § 12.4 (integrity.md:253). Mejor citar § 12.4. Además, "y registre el correcto con su propia lectura" no cubre un enganche que nunca existió; mejor "y, si procede, registre el correcto" → database-engineer
- [MINOR] docs/database/integrity.md:206 — la columna de mecanismo dice "consulta de consistencia de tramos negativos", pero esa consulta (12-coupling.md:106) también detecta enganches vigentes con una lectura anulada. Nombrar las dos comprobaciones → database-engineer
- [MINOR] docs/database/README.md:231 — dice que ISSUE-031 "debe nombrar `id` antes de aprobarse" la regla (TASK-001). En cambio, el plan de resolución de ISSUE-031 en KNOWN_ISSUES dice "próxima tarea que toque reglas de stack". Hay que decidir si es condición para aprobar TASK-001 y alinear los dos textos → technical-lead
- [MINOR] docs/database/integrity.md:97 — cita `ARCHITECTURE.md` RT-20, que solo existe en el worktree de TASK-001: no está en el `docs/ARCHITECTURE.md` de esta rama ni en main. Pasa lo mismo con `.claude/rules/stack/database.md`, que no existe ni en main ni aquí. Además, TASK-001.md:41 fija que TASK-004 se integra antes que TASK-001. Al integrar TASK-004, main tendrá referencias sin destino hasta que entre TASK-001. Es una situación conocida, pero conviene que figure en la integración → technical-lead
Pendientes:
- Volver a ejecutar las revisiones de software-architect sobre 7c25c69 (su informe está STALE).
- ISSUE-035 sigue abierto y no entra en este diff. Es coherente con "con su propia lectura" de integrity.md:98, ya que los UNIQUE completos obligan a usar una lectura nueva.
