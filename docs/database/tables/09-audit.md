# Dominio 9 — Auditoría

> Convenciones: ver [`../README.md`](../README.md). Diagrama: [`../er-model.md`](../er-model.md) § 10. Reglas de integridad: [`../integrity.md`](../integrity.md) § 10.
> Sección 12 de la especificación. Tabla e infraestructura mínima en la Fase 3 (C1 aprobado el 2026-11-16); consulta, filtros, retención y cobertura completa en la Fase 7. **Contiene IP y valores personales: R3.**

## Decisión: tabla única, de solo inserción, escrita por un servicio
- Una sola tabla para todas las entidades: la consulta "qué pasó con este registro" y "qué hizo este usuario" es transversal, y la Fase 7 solo añade consulta y retención sobre ella.
- La escribe un servicio de auditoría reutilizable (C1) **en la misma transacción** que el cambio auditado: si el cambio se revierte, su registro de auditoría también, y viceversa. El servicio conoce lo que la base no sabe por sí sola: usuario autenticado, IP, motivo.
- **Refuerzo por disparador, descartado** (2026-11-25): la v1 proponía disparadores que comprobaran o escribieran la auditoría de cada fila protegida. No están en la lista cerrada de `.claude/rules/stack/database.md` § 1 (que solo admite, para la auditoría, el disparador que la hace de solo inserción), así que la cobertura de la auditoría la garantizan el servicio y sus pruebas. Ver [`../integrity.md`](../integrity.md) § 10.

## `audit_log`
| Columna | Tipo | Nulo | Defecto | Notas |
|---|---|---|---|---|
| `id` | `bigint` identity | NO | | PK |
| `occurred_at` | `timestamptz` | NO | `now()` | Fecha y hora (instante de la transacción) |
| `actor_id` | `bigint` | SÍ | | FK al modelo de usuario declarada con `settings.AUTH_USER_MODEL` y `on_delete=PROTECT`, sin importar `users`: `audit` está por debajo de `users` en el grafo y esta columna es la excepción única de actor (`docs/ARCHITECTURE.md` §Reglas de dependencia, regla 5). Usuario que realizó la acción. Nulo si y solo si fue un proceso del sistema (`audit_log_actor_chk`) |
| `actor_username` | `varchar(150)` | NO | | Nombre de usuario en ese momento (el registro sigue siendo legible aunque el usuario cambie de nombre) o `system:<tarea>` para un proceso automático |
| `action` | `varchar(40)` | NO | | Tipo de operación: `CREATE`, `UPDATE`, `VOID`, `STATUS_CHANGE`, `AUTHORIZE`, `ODOMETER_CORRECTION`, `COUPLE`, `UNCOUPLE`, `COUPLING_CORRECTION`, `DERIVED_KM_BASE_CORRECTION`, `INSPECTION_AMENDMENT`, `DOCUMENT_RENEWAL`, `DOCUMENT_REQUIREMENT_CHANGE`, `LICENSE_RENEWAL`, `LICENSE_POINTS_RECORD`, `LOGIN`, `LOGIN_FAILED`, `PERMISSION_CHANGE`… (lista cerrada en el código; P26) |
| `entity_table` | `varchar(63)` | NO | | Tabla del registro afectado |
| `entity_id` | `bigint` | NO | | Clave del registro afectado. Sin FK: apunta a cualquier tabla |
| `old_values` | `jsonb` | SÍ | | Valores anteriores (solo campos cambiados en `UPDATE`; nulo en `CREATE`) |
| `new_values` | `jsonb` | SÍ | | Valores nuevos (fila completa en `CREATE`) |
| `reason` | `text` | SÍ | | Motivo, obligatorio en correcciones, anulaciones y enmiendas (lo exige el servicio) |
| `ip_address` | `inet` | SÍ | | Dirección IP cuando esté disponible |
| `request_id` | `uuid` | SÍ | | Identificador de la petición: agrupa los registros de una misma operación y los enlaza con los logs de aplicación |

- Restricciones:
  - `audit_log_actor_chk`: `(actor_id IS NULL) = (actor_username LIKE 'system:%')`. Obliga en los dos sentidos (hallazgo de security-engineer): un proceso sin usuario lleva siempre la etiqueta `system:`, y un usuario real cuyo nombre empiece por `system:` no puede hacerse pasar por un proceso automático (la fila con `actor_id` informado y nombre `system:...` se rechaza). Las dos columnas son `NOT NULL` o se comparan con `IS NULL`, así que el `CHECK` nunca da `NULL` ([`../README.md`](../README.md) § 6). Qué hace el servicio con un usuario cuyo nombre real empieza por `system:` (rechazarlo al crearlo en `users`) es responsabilidad de backend-developer; la base solo impide la suplantación en la auditoría.
  - `audit_log_action_chk`: `action ~ '^[A-Z][A-Z_]{2,39}$'`. Solo formato: la lista de acciones crecerá en la Fase 7 y cerrarla en un `CHECK` obligaría a una migración por acción; la valida el servicio con una enumeración del código.
  - `audit_log_values_chk`: `(old_values IS NULL OR jsonb_typeof(old_values) = 'object') AND (new_values IS NULL OR jsonb_typeof(new_values) = 'object')`.
  - `audit_log_entity_chk`: `entity_id > 0 AND char_length(entity_table) > 0`.
- Índices:
  - `audit_log_entity_idx` `(entity_table, entity_id, occurred_at DESC)`: historial de un registro (p. ej. todas las correcciones de kilometraje de un vehículo, cambios de una inspección).
  - `audit_log_actor_idx` `(actor_id, occurred_at DESC)`: qué hizo un usuario. Sustituye al de la FK.
  - `audit_log_occurred_brin` BRIN `(occurred_at)`: filtros por rango de fechas y futura purga por retención; la tabla crece en orden temporal, así que BRIN ocupa muy poco.
  - `audit_log_action_idx` `(action, occurred_at DESC)`: filtro por tipo de operación (Fase 7). Se crea en la Fase 7 si la consulta lo justifica.
- Reglas de contenido (las cumple el servicio; se verifican con pruebas):
  - nunca se guardan secretos: hash de contraseña, tokens, claves;
  - los valores de datos personales sí pueden figurar (son el cambio auditado); por eso el acceso a esta tabla está restringido al rol de auditoría (P26);
  - los importes se serializan como texto decimal (no como número de coma flotante JSON) para no perder precisión.
- Inmutabilidad: ni `UPDATE`, ni `DELETE`, ni `TRUNCATE`. Primera barrera, privilegios: el rol de ejecución solo tiene `INSERT` y `SELECT` sobre `audit_log` (`.claude/rules/stack/database.md` § 1, Roles; la retirada de `UPDATE` va en la migración que crea la tabla, con `RunSQL` y `reverse_sql`). Segunda barrera, disparador tipo 2: función `audit_log_append_only_fn()` con `audit_log_append_only_trg` (`BEFORE UPDATE OR DELETE ... FOR EACH ROW`) y `audit_log_append_only_truncate_trg` (`BEFORE TRUNCATE ... FOR EACH STATEMENT`). Ver [`../integrity.md`](../integrity.md) § 10. La purga por retención (P26) la hace un procedimiento de mantenimiento con un rol distinto, y se documenta como migración o tarea operativa propia.
- Volumen y particionado: ver [`../README.md`](../README.md) § 12. Si hiciera falta particionar por mes, la clave primaria pasaría a `(id, occurred_at)`; es un cambio que se decide con datos reales.
- Operaciones de la flota mixta que este diseño propone como críticas (`CHANGE:flota-quito-remolques`; la lista definitiva es P26):
  - enganche y desenganche (`COUPLE`, `UNCOUPLE`, con unidad, cabezal, instante y kilometraje del cabezal en `new_values`);
  - corrección de un enganche (`COUPLING_CORRECTION`: anulación del erróneo y alta del correcto con el mismo `request_id`) y del punto de partida del kilometraje derivado (`DERIVED_KM_BASE_CORRECTION`);
  - corrección de kilometraje (`ODOMETER_CORRECTION`), también la de un hubodómetro;
  - excepciones de exigibilidad de documentos (`DOCUMENT_REQUIREMENT_CHANGE`) y registros de puntos de licencia (`LICENSE_POINTS_RECORD`).
- **Pendiente (P26)**: qué operaciones son críticas (requerido antes de la Fase 3), retención y quién consulta. **Pendiente (P25)**: si los inicios de sesión se auditan aquí o en el registro de la librería de autenticación.
