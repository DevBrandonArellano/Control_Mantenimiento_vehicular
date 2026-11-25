<!-- capturado por capture-report.sh · 2026-11-25 09:17:09 · evento=PostToolUse · agent_id=a4fff56af7c93e189 -->
ISSUE-033, ISSUE-032 e ISSUE-034 están corregidos y commiteados en 7c25c69. Solo cambié documentación de `docs/database/`, sin migraciones ni código, y no toqué la regla de stack ni ARCHITECTURE. `build` y `test_unit` no se pueden dar en PASS: los dos comandos están sin configurar (NOT_CONFIGURED). Por eso no pido IMPLEMENTED aunque `gate` da la evidencia de implementación en PASS. Los informes de code-reviewer y software-architect quedan STALE y hacen falta revisiones nuevas sobre 7c25c69.

**ISSUE-033 [MAJOR]: anular lecturas del cabezal.** La regla vive en un solo sitio, el apartado nuevo "Anular una lectura de un cabezal" en `integrity.md` § 3. Los demás documentos lo enlazan.
- **Bloqueo:** el servicio de anulación de `vehicles` bloquea la fila del cabezal con `select_for_update`. Es la misma fila que bloquea el servicio de enganche, así que una anulación y un enganche a la vez se ejecutan uno detrás de otro.
- **Punto 1, lectura referenciada:** si la lectura es `coupling_reading_id` o `uncoupling_reading_id` de un enganche no anulado, la anulación se rechaza con `ODOMETER_READING_IN_COUPLING`. Solo se admite dentro de una `COUPLING_CORRECTION` que anule antes ese enganche en la misma transacción y registre el correcto con su propia lectura.
- **Punto 2, tramo negativo:** el servicio calcula el kilometraje que dejaría la anulación. Si queda por debajo de `towing_km_at_coupling` de un enganche abierto no anulado, la anulación no se aplica (`ODOMETER_VOID_NEGATIVE_COUPLING_SEGMENT`). Es la misma elección P57 E3 que la corrección a la baja; como ninguna de las dos opciones deja un tramo negativo, la comprobación no depende de la respuesta.
- **Ejemplo:** se documenta el caso 150000/14800 por los dos caminos (enganche con lectura y enganche sin lectura).
- **Textos extendidos a "corrección o anulación":** la fila de la tabla de § 9 (con la consulta de consistencia), § 13, `12-coupling.md` en la línea 118 y en la lista de validaciones de servicio, y `02-vehicles.md:125`.
- **Consulta de consistencia** (`12-coupling.md:105`): ahora busca también enganches vigentes que apuntan a una lectura anulada. Se ejecuta en las pruebas de integración después de los casos de corrección y anulación del cabezal, tras una restauración o carga inicial, y periódicamente.
- **Registro:** añadí una línea en el registro de cambios del 2026-11-25 de `README.md`.

**ISSUE-032 [MINOR]:** `README.md:230` ya no dice "no contradice la regla". Ahora lo presenta como divergencia más estricta registrada: la regla concede `UPDATE` en todas las columnas salvo `current_odometer_km`, `id` incluida, y este diseño también la retira. Hasta que ISSUE-031 lo resuelva en TASK-001, prevalece el README para las pruebas de este esquema.

**ISSUE-034 [MINOR]:** la fila de `fleet_odometer_writer` en `README.md:221` ya no copia los privilegios. Enlaza `database.md` § 1 ("Rol del disparador de kilometraje") como la única referencia. `README.md:233` y `integrity.md:84` apuntan ahora a la regla y no a la antigua "copia única". Ajusté la frase de "única copia interna" de § 9.5.

**Qué ISSUE se pueden cerrar:** ISSUE-033, ISSUE-032 e ISSUE-034, cuando una revisión nueva lo confirme. Lo pide `gate`, que sigue listando ISSUE-033 como abierta. ISSUE-031 sigue abierta y corresponde a software-architect en TASK-001.

## INFORME
TASK-ID: TASK-004
Agente: database-engineer
Veredicto: APROBADO
Estado solicitado: ninguno (IMPLEMENTED en cuanto `build` y `test_unit` den PASS o el usuario los exima)
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/integrity.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/12-coupling.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/02-vehicles.md
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/README.md
Comandos ejecutados:
- `git -C .worktrees/TASK-004 add -A && git -C .worktrees/TASK-004 commit -m "TASK-004: guard odometer reading void on towing units ... (ISSUE-033); record id divergence and link writer privileges to the rule (ISSUE-032, ISSUE-034)"` → PASS (7c25c69)
- `bash scripts/evidence.sh run TASK-004 build` → NOT_CONFIGURED
- `bash scripts/evidence.sh run TASK-004 test_unit` → NOT_CONFIGURED
- `bash scripts/state.sh gate TASK-004` → PASS (implementation y documentation en PASS; informes de code-reviewer y software-architect STALE; ISSUE-033 aún abierta en el registro)
Hallazgos:
- [MINOR] D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-004/docs/database/tables/12-coupling.md:47 — `vehicles_coupling_coupling_reading_uniq` y `..._uncoupling_reading_uniq` son `UNIQUE` completos, no parciales. En una `COUPLING_CORRECTION` en la que la lectura era correcta y solo fallaban las fechas, el enganche correcto no puede reutilizar esa lectura, porque el anulado la sigue ocupando. Lo mismo pasa con las FK únicas `odometer_reading_id` de otros registros (`02-vehicles.md:124`). Hay que decidir si pasan a `WHERE voided_at IS NULL` o si la corrección exige siempre una lectura nueva. No lo cambio aquí porque queda fuera del encargo → database-engineer (registrar como ISSUE nueva)
Pendientes:
- backend-developer, prueba del servicio de anulación de lecturas (`services`, PostgreSQL real):
  - (a) anular la lectura referenciada por un enganche vigente se rechaza con `ODOMETER_READING_IN_COUPLING`, y se admite dentro de una `COUPLING_CORRECTION` que anula antes el enganche;
  - (b) el caso 14800/150000 con enganche abierto declarado a 150000 y sin lectura se rechaza con `ODOMETER_VOID_NEGATIVE_COUPLING_SEGMENT`;
  - (c) anular una lectura que no es la última no se rechaza por el punto 2;
  - (d) prueba de concurrencia con dos transacciones: una anulación y un enganche a la vez sobre el mismo cabezal.
- integration-engineer o qa-automation: ejecutar la consulta de tramos negativos y de enganches con lectura anulada de `12-coupling.md` en las pruebas de integración.
- technical-lead: cerrar ISSUE-032, ISSUE-033 e ISSUE-034 tras una revisión nueva sobre 7c25c69; volver a pedir code-reviewer y software-architect (informes STALE); registrar el MINOR de las `UNIQUE` no parciales.
- `build` y `test_unit` en NOT_CONFIGURED: hace falta configurarlos o una exención del usuario (`approve.sh TASK-004:exempt:<criterio>`).
- Migraciones irreversibles: ninguna (no hay migraciones).
