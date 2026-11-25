<!-- capturado por capture-report.sh · 2026-11-25 03:01:33 · evento=PostToolUse · agent_id=a7538580c57ec2361 -->
Ya están en `docs/database/` los tres puntos, en el commit **8357076**. Las fuentes eran `database.md` §1 y la regla 5 de `docs/ARCHITECTURE.md`, ambos de TASK-001. Al revisarlo encontré una contradicción con `database.md` que no he resuelto; va como MAJOR en Hallazgos. `build` y `test_unit` salen `NOT_CONFIGURED`: el cambio es solo de documentación y esa evidencia sigue pendiente.

## INFORME
TASK-ID: TASK-004
Agente: database-engineer
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\09-audit.md
  - :16 `actor_id` queda como la excepción de actor: `settings.AUTH_USER_MODEL`, `on_delete=PROTECT`, regla 5 de ARCHITECTURE.
  - :17 `actor_username` pasa a NOT NULL.
  - :28 nueva restricción `audit_log_actor_chk`: `(actor_id IS NULL) = (actor_username LIKE 'system:%')`. Obliga en los dos sentidos y nunca da NULL.
  - :41 la auditoría solo admite INSERT y SELECT para el rol de ejecución, con enlace a database.md §1. El tipo 2 queda como `audit_log_append_only_fn` más `_trg` (por fila) y `_truncate_trg` (por sentencia).
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\integrity.md
  - :14 la etiqueta PRIVILEGIO enlaza database.md §1 (Roles), sin copiar la regla.
  - :83-84 §5.1 dice que esa lista es la de "tablas protegidas": sin DELETE para el rol de ejecución, con anti-DELETE y anti-TRUNCATE del tipo 1, y `audit_log` con el tipo 2. Ninguna tabla da TRUNCATE al rol de ejecución.
  - :92 tipo 1: una función y dos disparadores, `<tabla>_no_delete_trg` y `<tabla>_no_delete_truncate_trg`, con SECURITY INVOKER y `search_path` fijo.
  - :94 privilegios: sin TRUNCATE, REFERENCES ni TRIGGER, y comprobación con `has_table_privilege`.
  - :157-158 §10: tipo 2 con sus dos disparadores, más la restricción del actor.
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\README.md
  - :67 `client_request_id` único por actor.
  - :104 nueva viñeta sobre columnas de actor: todas las de [A], [V], [ADJ], `audit_log.actor_id` y las propias de cada tabla son la excepción de la regla 5 (`AUTH_USER_MODEL` y `PROTECT`).
  - :114 qué tablas son protegidas, con enlace a integrity.md §5.1 y a database.md §1 (Roles).
  - :154 la fila de Privilegios de §9.1 enlaza database.md §1.
  - :169-170 tipos 1 y 2 con TRUNCATE por sentencia.
  - :175-177 tipos 1 y 2 con una función y dos disparadores (`_trg` y `_truncate_trg`); todas las funciones `SECURITY INVOKER` explícito y `SET search_path = pg_catalog, public`.
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\05-inspections.md
  - :104 `inspections_inspection_client_request_uniq` pasa a `UNIQUE (performed_by_id, client_request_id)`. Si el UUID es de otro actor, el servicio responde `Conflict` (anti-IDOR).
  - :171 `inspections_photo_client_request_uniq` pasa a `UNIQUE (uploaded_by_id, client_request_id)`.
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\er-model.md
  - :349 `client_request_id` "UK con performed_by_id".
  - :601-602 `actor_id` nula si y solo si es `system:`, y `actor_username` NOT NULL.
Comandos ejecutados:
- `git -C .worktrees/TASK-004 add -A && git commit -m "TASK-004: make audit actor_username NOT NULL with two-way system CHECK, link roles and anti-TRUNCATE rules, scope client_request_id to actor"` → PASS (8357076)
- `bash scripts/evidence.sh run TASK-004 build` → NOT_CONFIGURED
- `bash scripts/evidence.sh run TASK-004 test_unit` → NOT_CONFIGURED
Hallazgos:
- [MAJOR] docs/database/integrity.md:66 (§3, punto 6) — El diseño del kilometraje choca con `database.md:54`. Dice que el disparador de kilometraje (tipo 3) se ejecuta como `SECURITY DEFINER` del propietario, porque el rol de ejecución no tiene UPDATE sobre la columna `current_odometer_km`. `database.md:54` exige `SECURITY INVOKER` en todas las funciones. Con INVOKER, el disparador actualizaría esa columna con el rol `fleet_app` y fallaría. Hay que elegir: (a) quitar la retirada de UPDATE por columna y confiar en el disparador más el servicio, o (b) una excepción DEFINER en la regla de stack, que requiere la aprobación del usuario. No lo he resuelto → software-architect
- [MINOR] docs/database/integrity.md:108 (§6, punto 5) — `inspections_amendment` se describe "sin UPDATE para el rol de ejecución". `database.md:34-35` solo prevé retirar UPDATE en la auditoría. Es más restrictivo, así que va a favor del mínimo privilegio, pero la regla no lo recoge. Hay que confirmar si se añade a database.md o se deja solo en el disparador tipo 4/1 → software-architect
- [MINOR] docs/database/tables/09-audit.md:28 — `audit_log_actor_chk` rechaza el registro de un usuario real cuyo nombre empiece por `system:`. Hace falta que `users` impida crear nombres de usuario con ese prefijo → backend-developer
Pendientes:
- La evidencia de `build` y `test_unit` queda en NOT_CONFIGURED, porque el comando no está configurado para esta tarea de solo documentación. Para llegar a VERIFIED hace falta configurarlo o que el usuario lo exima.
- Ninguna migración irreversible: no se han escrito migraciones.
