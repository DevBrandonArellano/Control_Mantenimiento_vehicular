<!-- capturado por capture-report.sh · 2026-11-25 08:47:55 · evento=PostToolUse · agent_id=af292db2ea316aeb7 -->
Cuarta revisión de TASK-001 (solo el diff `80b854c..650b1a1`: database.md, backend.md, infra.md y docs/ARCHITECTURE.md). Veredicto: **APROBADO**. ISSUE-023 queda cerrado y el diseño es correcto en PostgreSQL. Los MINOR de la 3.ª revisión están resueltos. Quedan 5 MINOR que no impiden verificar.

## ISSUE-023: cerrado
Lo comprobé contra el comportamiento de PostgreSQL 18:
- **Dos disparadores:** PostgreSQL rechaza `OLD` en el `WHEN` de un disparador de `INSERT`, así que hacen falta `apply_km_trg` y `apply_km_update_trg` (`database.md:71-73`). El disparador `UPDATE OF voided_at` se activa siempre que la columna está en el `SET`, y `WHEN (OLD IS DISTINCT FROM NEW)` descarta los casos sin cambio. Con `save(update_fields=[voided_at,...])` sí se activa. La función solo usa `NEW`, que sirve en los dos disparadores, y `RETURN NULL` es correcto en un `AFTER`.
- **Privilegios:** `FOR UPDATE` exige `UPDATE` sobre al menos una columna. `fleet_app` lo tiene en `vehicles_vehicle` (resto de columnas) y `fleet_odometer_writer` lo tiene en `current_odometer_km`. El cuerpo (`:86-92`) solo lee las columnas concedidas en `:41`.
- **Bloqueo en sentencia propia (`:94`):** el razonamiento es correcto. En `READ COMMITTED`, la subconsulta del `SET` usa la instantánea tomada al empezar la sentencia, también después de esperar el bloqueo de fila. Con `PERFORM ... FOR UPDATE` por separado, el `UPDATE` toma una instantánea nueva. Esto vale porque las funciones `plpgsql` de disparador son `VOLATILE`.
- **Orden `id DESC` y concurrencia (`:65`, `:69`):** el `DEFAULT nextval()` se evalúa antes del `BEFORE ROW`, así que `NEW.id` ya existe cuando se comprueba "hay otra con `id` mayor". Recorrí los cruces posibles (inserción contra inserción, anulación contra anulación, inserción contra anulación, con y sin el bloqueo del servicio). En todos, el valor final es la última lectura vigente. Una inserción que lee el valor antes de que una anulación concurrente lo recalcule puede rechazarse por decreciente, pero el error es reintentable y correcto.
- **El invariante se mantiene sin confirmación:** cada inserción añade un valor mayor o igual que la última lectura vigente, y anular solo quita elementos. Por eso la secuencia de lecturas vigentes no decrece, salvo por las correcciones autorizadas, que la regla trata aparte.
- **Anular la única lectura vigente (`:75`, prueba `:142`):** el recálculo da `NULL`, el `CHECK` lo rechaza y el servicio avisa antes. Es coherente, pero ver MINOR 1.
- **Pruebas (`:137-147`):** cubren los tres disparadores, el caso 14800/150000/15000, la corrección seguida de anulación, la anulación de una lectura intermedia, la de la única lectura, la confirmación y las dos concurrencias.

## MINOR previos: cerrados
- **`update_fields`:** está en `database.md:40`, con remisión desde `backend.md:87` (§3, la sección es correcta) y prueba de `services` en `database.md:145`.
- **Redis:** `infra.md:97` fija la base 0 para los dos usuarios y explica bien por qué. redis-py y kombu solo envían `SELECT` si la base no es la 0.
- **Actor de la auditoría:** `ARCHITECTURE.md:196` declara la columna `NOT NULL` y añade `IS NOT NULL` en el `CHECK`. Es redundante, pero sirve de defensa en profundidad.
- **Miembros del rol:** la prueba está en `database.md:46` (`pg_auth_members` más `pg_has_role('fleet_app', …)` falso). También comprueba con `aclexplode` que el rol no tiene más privilegios ni conserva `CREATE`.
- **`WHEN` de la confirmación (MINOR 3 anterior):** cerrado en `:72`.
- **Coherencia:** §1 Roles (`:41`), las salvaguardas del tipo 3 (`:82`, que remite a §1 sin repetir la lista) y las pruebas (`:46`, `:137`) cuadran. "Dos funciones y tres disparadores" aparece igual en `:64` y `:79`. `ARCHITECTURE.md:261` añade la anulación al evento `UnitOdometerChanged`.

## Hallazgos nuevos (MINOR)
1. **`database.md:65` y `:75` contra `:40`: el valor inicial del alta no es una lectura.**
   - `:40` dice que el alta guarda el valor inicial de `current_odometer_km` sin crear una lectura. Entonces no se cumplen "siempre el `reading_km` de la última lectura vigente" ni "conserva siempre al menos una lectura vigente": una unidad recién dada de alta no tiene ninguna lectura.
   - Además, el recálculo nunca puede volver a ese valor inicial. Si la primera lectura de una unidad nueva está mal tecleada, anularla se rechaza, aunque el valor anterior sea conocido.
   - Recomiendo que el alta registre el valor inicial como primera lectura (así el invariante se cumple al pie de la letra y queda en el historial). La alternativa es matizar la frase y documentar el caso.
2. **`database.md:65` y `:72`: con la confirmación posterior de P5, la frase "el valor es siempre el final de la cadena que ha comprobado la base" deja de ser cierta.**
   - `previous_km` se toma de `current_odometer_km`, que excluye las lecturas sin confirmar.
   - Ejemplo: A (id 10, 1000, sin confirmar) y después B (id 11, 900, confirmada, con `previous_km` del valor anterior). Al confirmar A, el valor pasa a 900 (B), aunque A, con 1000, va antes en la cadena. La base nunca comparó B con A.
   - Hay que añadir la confirmación a los casos de P5 que obligan a cambiar la regla, o definir cómo se encadena `previous_km` en ese modo. Depende de una decisión que aún está pendiente.
3. **`database.md:66-70`: un `INSERT` de varias filas para la misma unidad (`bulk_create`, importación o migración de datos) rompe la cadena.**
   - Los disparadores `AFTER ROW` se ejecutan al terminar la sentencia. Por eso la segunda fila toma `previous_km` del valor anterior a la primera.
   - La comprobación de "`id` mayor" no lo detecta, porque la primera fila tiene un `id` menor.
   - Hay que prohibir las inserciones de lecturas de varias filas (una sentencia por lectura) o indicar que el `BEFORE INSERT` tome la base de la última lectura vigente y no de `current_odometer_km`.
4. **`backend.md:87` repite casi palabra por palabra la prohibición de `database.md:40`** (`save()` sin `update_fields`, `ModelSerializer.update`, formularios y admin). `documentation-policy.md` pide enlazar y no duplicar. Basta con que una de las dos tenga la regla completa (lo natural es `backend.md`, porque describe cómo escribe la aplicación) y que la otra remita.
5. **`database.md:41` dice que `fleet_owner` es el "**único** miembro" de `fleet_odometer_writer`, y la prueba de `:46` comprueba el "único miembro directo".** En desarrollo, el rol de pruebas (miembro de `fleet_owner`, `:45`) es miembro indirecto. Conviene escribir "único miembro directo" también en `:41` para que la regla y la prueba digan lo mismo.

Una observación, sin hallazgo: si un servicio con `select_for_update` del vehículo y una anulación directa sin bloqueo coinciden sobre la misma lectura, toman los bloqueos en orden contrario. PostgreSQL detecta el interbloqueo y aborta una de las dos con un error reintentable (40P01). No se pierde la integridad.

## INFORME
TASK-ID: TASK-001
Agente: code-reviewer
Veredicto: APROBADO
Estado solicitado: VERIFIED
Impacto documental: ACTUALIZADO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-001 diff 80b854c 650b1a1` → PASS
- `bash scripts/check-factory.sh` (desde el worktree) → PASS (528 correctas, 0 errores, 1 aviso esperado)
- `bash scripts/evidence.sh status TASK-001` → PASS (implementation y documentation PASS; criterios de ejecución NOT_CONFIGURED, ya conocidos; informes de code-reviewer y security-engineer STALE hasta esta ronda)
Hallazgos:
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md:65 — el valor inicial del alta (:40) no es una lectura: "siempre la última lectura vigente" y "conserva siempre al menos una lectura vigente" (:75) no se cumplen tras el alta, y el recálculo no puede volver al valor inicial; registrar el valor inicial como primera lectura o matizar la frase → software-architect
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md:65 — con la confirmación posterior de P5, previous_km se toma solo de las confirmadas y al confirmar una lectura anterior la cadena puede decrecer sin que la base lo compruebe; añadir la confirmación a los casos de P5 que cambian la regla → software-architect
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md:70 — un INSERT de varias filas de la misma unidad deja mal previous_km a partir de la segunda fila (los AFTER ROW se ejecutan al terminar la sentencia); prohibir los INSERT de varias filas o tomar la base de la tabla → software-architect
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\backend.md:87 — repite la prohibición de database.md:40; dejar una sola versión completa y que la otra remita → software-architect
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md:41 — "único miembro" frente al "único miembro directo" de la prueba (:46); el rol de pruebas es miembro indirecto → software-architect
Pendientes:
- security-engineer: volver a revisar el cambio, porque la excepción SECURITY DEFINER ahora lee vehicles_odometer_reading; su informe está STALE.
- Usuario: aprobar VERIFIED de la tarea R3 y eximir los criterios NOT_CONFIGURED de una tarea de documentación, si procede.
- database-engineer (TASK-004): alinear integrity.md con la versión final del tipo 3 y definir en docs/database/ la restricción de current_odometer_km para las unidades que no son DERIVED, a la que remite :75.
- technical-lead: cerrar ISSUE-023 y decidir si los MINOR 1 a 3 se registran como ISSUE (el 2 depende de P5).
