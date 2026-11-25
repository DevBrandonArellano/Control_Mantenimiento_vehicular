<!-- capturado por capture-report.sh · 2026-11-25 03:10:13 · evento=PostToolUse · agent_id=a6a3b4e8867f8f794 -->
Tercera revisión de seguridad de TASK-001: solo el diff `20b1b9f..80b854c` del worktree `D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\` (HEAD 80b854c). Es de solo lectura y no he modificado nada.

## Valoración de los hallazgos (por el contenido)
**No queda ningún BLOCKER ni MAJOR.** Mis 4 MINOR de la 2.ª revisión están resueltos. La excepción de ISSUE-021 está bien diseñada y no encuentro ninguna vía de escalada.

### Mis 4 MINOR anteriores: resueltos
- **CHECK del actor en los dos sentidos** (`docs/ARCHITECTURE.md:196`): correcto. Hay un matiz en M8.
- **ACL de Redis por patrón de claves con `-select`** (`infra.md:35`): el aislamiento por patrón es correcto, y `~login_rl:*` coincide con el formato `KEY_PREFIX:versión:clave` de Django. Pero choca con "base lógica distinta" (M1).
- **Bloqueo por usuario temporal con espera creciente y límite por IP como barrera principal** (`backend.md:24`): resuelto.
- **Variables explícitas por contenedor** (`infra.md:34`): resuelto. Prohíbe `env_file: .env` y reparte bien `POSTGRES_PASSWORD` y las credenciales ACL.
- **Prueba de privilegios** (`database.md:38-40`): reproduce la propiedad con `SET ROLE fleet_owner`, comprueba el propietario antes que nada, hace comprobaciones positivas y negativas por columna y ejecuta las sentencias prohibidas. Muy buena. Hay un matiz en M7.

### ISSUE-021: excepción SECURITY DEFINER (`database.md:35-36, 58-71, 111`)
- **Escalada de privilegios:** no la hay. `fleet_odometer_writer` es NOLOGIN y solo tiene `SELECT(id)` y `UPDATE(current_odometer_km)`. Es justo lo que necesita el `UPDATE ... WHERE id = ...`: la cláusula WHERE exige SELECT sobre `id`.
  - Que `fleet_owner` sea miembro de ese rol no le da nada nuevo, porque ya es dueño de la tabla.
  - El `GRANT CREATE ON SCHEMA public` temporal es necesario para `ALTER FUNCTION ... OWNER TO`. Además es atómico: la migración es transaccional en PostgreSQL, así que si falla se revierte también el GRANT.
- **Secuestro del search_path:** está cerrado.
  - `pg_catalog` va primero, de modo que los operadores y funciones del sistema no se pueden suplantar.
  - `pg_temp` va al final y la tabla está calificada.
  - `fleet_app` no tiene CREATE en `public`.
  - Las funciones INVOKER sin `pg_temp` explícito no son un riesgo: un objeto temporal solo es visible en la sesión que lo crea, y en una INVOKER el usuario solo se afectaría a sí mismo.
- **Invocación directa:** imposible. Una función `RETURNS trigger` no se puede llamar fuera de un disparador. El `REVOKE EXECUTE FROM PUBLIC` es defensa en profundidad. Es correcto que PostgreSQL comprueba EXECUTE solo en `CREATE TRIGGER`; `fleet_owner` lo conserva por ser miembro del dueño.
- **Abuso del AFTER INSERT por parte de `fleet_app`:** no le da poder nuevo.
  - Solo puede hacer que `current_odometer_km` = `reading_km` de una lectura que inserta, y eso ya podía hacerlo por el servicio.
  - No puede desactivar los disparadores: no tiene TRIGGER, no es dueño y `session_replication_role` exige superusuario.
  - El BEFORE INSERT (que rechaza las unidades DERIVED) se ejecuta antes y aborta la inserción.
  - Los valores de `NEW` son datos, no código: sin SQL dinámico no hay inyección.

### MINOR nuevos (endurecimiento y coherencia; ninguno es explotable)
- **M1 · `infra.md:35`:** `-select` es incompatible con "la base lógica distinta se mantiene como orden". redis-py envía `SELECT n` al conectar si `db != 0`, así que con `-select` la conexión da NOPERM. El login fallaría cerrado (503 permanente) y habría presión para quitar `-select`. Remediación: los dos usuarios en la base 0 y eliminar la frase sobre la base lógica distinta (también de `ARCHITECTURE.md`/`backend.md` si queda alguna mención). → software-architect
- **M2 · `database.md:35`:** `Model.save()` de Django sin `update_fields` escribe todas las columnas, incluida `current_odometer_km`. Cada guardado de un vehículo daría `InsufficientPrivilege`, con el mismo riesgo de que se relaje el control para "arreglarlo". Remediación: en `backend.md`, exigir que los servicios de `vehicles` guarden siempre con `update_fields`, o que el modelo excluya ese campo en `save()`, con una prueba. → software-architect
- **M3 · `database.md:59-60`:** el no decrecimiento depende solo del `select_for_update` del servicio. El BEFORE INSERT lee la fila del vehículo sin bloquearla, así que dos inserciones concurrentes por otra vía pueden dejar el valor menor como el último. Remediación (defensa en profundidad): `SELECT ... FOR UPDATE` en `previous_km_fn`. Ese bloqueo lo permite el UPDATE por columnas que ya tiene `fleet_app`. → software-architect / database-engineer
- **M4 · `database.md:60`:** si hay confirmación posterior y `fleet_app` conserva el UPDATE de `reading_km`, podría cambiarlo y volver a disparar `apply_km` sin pasar por la comprobación del BEFORE. Remediación: `reading_km` y `vehicle_id` inmutables tras la inserción (sin privilegio por columna, o rechazados por disparador), y `apply_km` solo en la transición de confirmación. → software-architect
- **M5 · `database.md:60` / `ARCHITECTURE.md:414`:** anular una lectura no recalcula `current_odometer_km`. La caché queda con un valor anulado y el siguiente `previous_km` sale mal. Remediación: fijar en la regla si la caché solo es "último valor confirmado" o se recalcula al anular. Cualquier ampliación de `apply_km` sigue sujeta a la excepción cerrada. → software-architect
- **M6 · `database.md:40`:** la prueba no comprueba quién es miembro de `fleet_odometer_writer`. Remediación: con `pg_auth_members`, comprobar que su único miembro es `fleet_owner` y que `fleet_app` no tiene `pg_has_role(..., 'USAGE')`. → software-architect / qa-automation
- **M7 · `database.md:37, 39`:** en la base `test_*` creada desde `template1`, el esquema `public` es de `pg_database_owner` (el rol de pruebas), no de `fleet_owner`. Las migraciones con `SET ROLE fleet_owner` no podrían crear objetos ni hacer el `GRANT CREATE` temporal. Remediación: `ALTER SCHEMA public OWNER TO fleet_owner` también en `template1`. → software-architect / database-engineer
- **M8 · `ARCHITECTURE.md:196`:** si `actor_username` es NULL, el CHECK da NULL y pasa. Ya lo cubre "NOT NULL por defecto", pero conviene escribirlo de forma explícita en la frase. → software-architect

## Motivo formal del veredicto
`security_scan` está en NOT_CONFIGURED: no se puede ejecutar hasta la Fase 2 y no hay exención aprobada. Mi rol no me permite dar APROBADO en esa situación, así que el veredicto es **BLOQUEADO solo por ese motivo formal**. Con la exención aprobada por el usuario, el veredicto pasaría a APROBADO, con los MINOR como mejoras recomendadas.

Ningún hallazgo requiere escalar: no hay BLOCKER, no hay secretos expuestos y el riesgo R3 es correcto.

## INFORME
TASK-ID: TASK-001
Agente: security-engineer
Veredicto: BLOQUEADO
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-001 diff 20b1b9f 80b854c` → PASS
- `bash scripts/evidence.sh status TASK-001` → PASS
- `bash scripts/evidence.sh run TASK-001 security_scan` → FAIL (NOT_CONFIGURED)
Hallazgos:
- [MINOR] .claude/rules/stack/infra.md:35 — `-select` incompatible con una base lógica distinta (redis-py envía SELECT al conectar si db≠0): login en 503 permanente; usar la base 0 para ambos usuarios → software-architect
- [MINOR] .claude/rules/stack/database.md:35 — `Model.save()` sin `update_fields` escribe `current_odometer_km` y da InsufficientPrivilege; exigir `update_fields` o excluir el campo, con prueba → software-architect
- [MINOR] .claude/rules/stack/database.md:59 — el BEFORE INSERT lee el vehículo sin bloqueo; añadir `SELECT ... FOR UPDATE` como defensa en profundidad del no decrecimiento → software-architect
- [MINOR] .claude/rules/stack/database.md:60 — con confirmación posterior, `reading_km`/`vehicle_id` deben ser inmutables tras la inserción, para que `apply_km` no se vuelva a disparar sin la comprobación del BEFORE → software-architect
- [MINOR] .claude/rules/stack/database.md:60 — anular una lectura no recalcula `current_odometer_km`; definir la semántica de la caché → software-architect
- [MINOR] .claude/rules/stack/database.md:40 — la prueba no comprueba los miembros de `fleet_odometer_writer` (`pg_auth_members`, `pg_has_role`) → software-architect
- [MINOR] .claude/rules/stack/database.md:37 — en `template1`, `ALTER SCHEMA public OWNER TO fleet_owner`; si no, las migraciones de prueba con SET ROLE fallan → software-architect
- [MINOR] docs/ARCHITECTURE.md:196 — el CHECK del actor pasa con `actor_username` NULL; escribir NOT NULL de forma explícita → software-architect
Pendientes:
- Exención de security_scan: `bash scripts/approve.sh TASK-001:exempt:security_scan "<motivo>"` (decisión del usuario; sin ella no puedo dar APROBADO). Con la exención aprobada, el veredicto por contenido es APROBADO.

