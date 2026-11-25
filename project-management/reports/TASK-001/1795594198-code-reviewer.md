<!-- capturado por capture-report.sh · 2026-11-25 03:09:58 · evento=PostToolUse · agent_id=abe30036082fe5ae1 -->
Tercera revisión de TASK-001: **CAMBIOS_REQUERIDOS**. Hay un hallazgo MAJOR nuevo, que nace de la decisión de ISSUE-021. Los 14 MINOR anteriores (5 míos, 4 de security-engineer, 1 de documentation-engineer y las 4 respuestas a database-engineer) están resueltos.

Leí el diff completo `20b1b9f..80b854c` (5 archivos), `database.md` entero y la línea 94 de ADR-001 en `8bf9a9a`. `check-factory.sh` desde el worktree da 528 comprobaciones correctas, 0 errores y 1 aviso, que es el esperado.

## Hallazgos anteriores
- **Mis 5 MINOR:**
  - `testing.md:81-82`: las dos viñetas vuelven a estar separadas.
  - `database.md:37-40`: la propiedad se reproduce en pruebas (`template1`, `SET ROLE fleet_owner`, comprobación del propietario, comprobaciones positivas y negativas, sentencias reales con `InsufficientPrivilege`).
  - La frase de P25 está ahora en la viñeta de autenticación.
  - `DECISIONS.md:94` en main ya refleja el deny, y `factory.config.json:63` lo tiene (`"deny": ["@database"]`).
  - ARCHITECTURE:13 no cambia, como indicó technical-lead; el orden de integración queda escrito en la tarea.
- **Los 4 de security-engineer:**
  - El CHECK del actor funciona en los dos sentidos.
  - Redis se aísla por prefijo con `-select` (ver el MINOR 2).
  - El bloqueo por usuario es temporal con espera creciente, y el límite por IP es la barrera principal.
  - Cada contenedor recibe solo sus variables y `POSTGRES_PASSWORD` solo está en `db`.
- **El de documentation-engineer:** la instrucción de gestión ya no está en ARCHITECTURE.
- **Respuestas a database-engineer:**
  - a) El tipo 5 se amplía sin crear un sexto tipo.
  - b) El taller de llantas queda como texto, con su coste y sus salidas.
  - c) La arista discontinua `drivers -.-> inspections` no crea ciclo y aparece en la tabla, el diagrama y la regla 2.
  - d) Las FK de pertenencia se añaden al punto 1 con las mismas condiciones.
- **Coherencia interna de `database.md`:** la lista de 5 tipos se mantiene. Los tipos 1 y 2 se excluyen entre sí. El número de funciones y disparadores por tipo es correcto. El rol `fleet_odometer_writer` es coherente en :36, :66 y :111. El `ALTER OWNER` (miembro del rol más el `CREATE` temporal) y la nota sobre `EXECUTE` en disparadores son correctos. `proconfig` coincide con la prueba de §4.
- **Coherencia con ARCHITECTURE:** la tabla de módulos, el diagrama y la autenticación son coherentes.

## Hallazgo nuevo MAJOR
**`database.md:60` y `:65-70`: tal como está escrita la excepción, anular o corregir una lectura de kilometraje deja `current_odometer_km` mal, sin aviso y sin forma de arreglarlo.**
- `apply_km` solo se dispara en `AFTER INSERT` (y en la confirmación, si existe).
- Las lecturas son tablas históricas con anulación (`:30`).
- `fleet_app` ya no tiene `UPDATE` sobre la columna (`:35`).
- La función no puede recalcular el valor: el cuerpo es una sola sentencia "sin leer otras tablas" y el rol dueño solo tiene `SELECT (id)` sobre `vehicles_vehicle`.

Resultado: si se anula la última lectura (por ejemplo, un 150000 tecleado en lugar de 15000), la unidad se queda con el valor anulado. Además, `previous_km_fn` toma ese valor como base, así que la lectura correcta, que es menor, se rechaza por kilometraje decreciente. Eso choca con el historial que se corrige con un registro nuevo (`:102`) y con la anulación y la corrección del cabezal que prevé ARCHITECTURE:261.

Para arreglarlo hay que decidirlo en la regla. Una opción es que `apply_km` se dispare también con `AFTER UPDATE OF voided_at` y recalcule desde la última lectura no anulada, con `SELECT` sobre las columnas necesarias de `vehicles_odometer_reading` para `fleet_odometer_writer`, y que su prueba de comportamiento cubra la anulación. La otra es justificar otra vía en la regla.

## MINOR
1. **`database.md:35`:** con `UPDATE` por columnas, cualquier `Model.save()` sin `update_fields` (también `ModelSerializer.update` de DRF y el admin) escribe todas las columnas, incluida `current_odometer_km`, y falla con `InsufficientPrivilege` en cada edición de un vehículo. El fallo se ve, pero la regla debería decir cómo escribe la aplicación esa tabla (`update_fields` explícitos o excluir el campo de `save()`) y `backend.md` debería remitir a ello.
2. **`infra.md:97`:** "la base lógica distinta se mantiene" no es compatible con `-select`. redis-py y kombu envían `SELECT <n>` al conectar si la base no es la 0, y eso daría `NOPERM` en todas las conexiones (inicio de sesión cerrado con 503). Hay que fijar la base 0 para los dos usuarios y quitar esa frase, o permitir `SELECT` solo para su base.
3. **`database.md:60`:** con confirmación posterior, el cuerpo de una sola sentencia sin condición aplicaría en el `AFTER INSERT` también las lecturas sin confirmar. Hay que indicar una cláusula `WHEN` en el disparador, o que el `AFTER INSERT` no exista cuando hay confirmación.

## INFORME
TASK-ID: TASK-001
Agente: code-reviewer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: IN_PROGRESS
Impacto documental: ACTUALIZADO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-001 diff 20b1b9f 80b854c` → PASS
- `git show 8bf9a9a -- docs/DECISIONS.md` → PASS
- `bash scripts/check-factory.sh` (desde el worktree) → PASS (528 correctas, 0 errores, 1 aviso esperado)
- `bash scripts/evidence.sh status TASK-001` → PASS (implementation y documentation PASS; criterios de ejecución NOT_CONFIGURED, ya conocidos)
Hallazgos:
- [MAJOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md:60 — apply_km_fn solo en AFTER INSERT, sin UPDATE de fleet_app ni lectura de otras tablas (:65-70): anular o corregir la última lectura deja current_odometer_km con el valor anulado y bloquea la lectura correcta por kilometraje decreciente; falta la vía de recálculo y su prueba → software-architect
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md:35 — Model.save() sin update_fields (DRF, admin) escribe current_odometer_km y falla con InsufficientPrivilege; fijar cómo escribe la aplicación vehicles_vehicle y remitir desde backend.md → software-architect
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\infra.md:97 — "-select" no es compatible con una base lógica distinta de 0 (redis-py y kombu envían SELECT al conectar → NOPERM); fijar la base 0 o permitir solo SELECT de su base → software-architect (devops-engineer en la Fase 2)
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md:60 — con confirmación posterior, el AFTER INSERT sin condición aplicaría lecturas sin confirmar; indicar una cláusula WHEN o que no exista AFTER INSERT en ese caso → software-architect
Pendientes:
- software-architect: resolver el MAJOR (recalcular al anular) en database.md y, si la solución amplía los privilegios de fleet_odometer_writer, actualizar :36, :66 y la prueba de :40/:111. Después, nueva revisión de code-reviewer y security-engineer (el MAJOR toca la excepción SECURITY DEFINER).
- database-engineer (TASK-004): alinear integrity.md con la versión final del tipo 3, cuando se cierre el MAJOR.
- technical-lead: registrar el MAJOR como ISSUE con state.sh issue.
