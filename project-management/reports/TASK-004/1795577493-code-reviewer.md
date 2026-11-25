<!-- capturado por capture-report.sh · 2026-11-24 22:31:33 · evento=PostToolUse · agent_id=a768ac2b2c27cad09 -->
## Revisión de código, TASK-004 (rama task/TASK-004-fase-1-modelo-entidad-relaci-on-y-propue, HEAD 3a591af)

**Veredicto: CAMBIOS_REQUERIDOS.** Hay 1 hallazgo MAJOR: varios CHECK documentados como "motivo no vacío" no se cumplen cuando el motivo es NULL. El resto son MINOR. Lo nuevo de ISSUE-007 está bien diseñado y es coherente entre documentos.

Leí el diff completo de la rama contra main en `docs/database` (16 archivos, 2904 líneas) y aparte el diff a98d9de..3a591af. Contrasté todo con PROJECT.md y APPROVALS.md del checkout principal.

### Lo que está bien
- **Coherencia entre documentos.** Cuadran los nombres de tablas y columnas, las FK simples y compuestas, los CHECK, las EXCLUDE y los índices entre er-model.md, integrity.md, README.md, open-questions.md y tables/*.md. El recuento del README también cuadra: 9 + 5 + 5 + 10 + 1, en total 62 tablas y 1 vista. El arco de `documents_attachment` tiene 9 FK de dueño en la ficha y en el ER. No queda ninguna referencia a `required_license_category_id` salvo la nota de que se retira.
- **Implementable en PostgreSQL.**
  - Las FK compuestas tienen como destino una UNIQUE existente: `(id, is_motorized)`, `(id, unit_type_id)`, `(id, level)` y el par de la regla.
  - `tstzrange` y `numrange` como columnas generadas son válidos (sus constructores son inmutables).
  - Las EXCLUDE parciales usan `btree_gist`.
  - Los `UNIQUE` con `COALESCE` son índices únicos por expresión.
  - La sintaxis `LEFT JOIN LATERAL ... ON v.distance_source = 'DERIVED'` de la vista es correcta.
- **SOAT, modo sin conexión y tablets.** SOAT solo aparece para explicar que el SPPAT lo sustituyó. El modo sin conexión solo aparece en P18 como descartado por el usuario. "Tableta" desaparece: `client_request_id` ahora se describe como generado por el navegador.
- **Seguridad operativa.**
  - Un documento vencido no bloquea: no hay origen `DOCUMENT` en `vehicles_vehicle_hold`, ni columna de bloqueo, y ningún disparador consulta documentos. Así consta en 10-documents.md:7, integrity.md:43 y §15, y 07-assignments.md:57.
  - Los puntos bajos (DB-9), las retenciones de un remolcado (DB-13), las unidades que se comprueban en un conjunto (DB-8) y las equivalencias entre categorías (P7) quedan en open-questions.md con opciones y recomendación, sin aplicarse.

### Cobertura de ISSUE-007
Cubierto todo:
- Catálogo de tipos de unidad con `is_motorized`.
- Peso bruto vehicular.
- Configuración MTOP como catálogo, con `scope` y valores "a verificar".
- Reglas de qué tipo remolca a cuál.
- Historial de enganche con exclusiones y anulación.
- Kilometraje derivado (vista `vehicles_unit_odometer`) y hubodómetro.
- Llantas, mantenimiento, inspecciones y alertas leyendo la vista.
- Categorías C, E y G.
- Regla tipo + peso → categoría con tramos `(]`.
- Vigencia de 5 años y 30 puntos en `core_setting`.
- Historial de puntos y alerta `LICENSE_POINTS_LOW` por umbral.
- Documentos de empresa y de unidad con FK de nivel, aplicabilidad por tipo de unidad, excepción por unidad (certificado MTOP), vencimiento, antelación por tipo y adjunto obligatorio.
- Precarga de la lista aprobada.

**¿ISSUE-007 resuelto?** En contenido, sí. Lo cerraría cuando se corrija el MAJOR, porque afecta también a una tabla nueva de ISSUE-007 (`drivers_license_points_record`).

### Hallazgos
- **[MAJOR] Los CHECK de "motivo no vacío" aceptan NULL.** En un CHECK, un resultado NULL cuenta como aprobado, y `char_length(btrim(NULL)) > 0` da NULL. Por eso estas restricciones dejan pasar el motivo nulo, aunque el texto dice que lo impiden:
  - README.md:100: el bloque [V] admite una anulación con `voided_at` y `voided_by_id` pero sin `void_reason`. Afecta a todas las tablas protegidas.
  - tables/02-vehicles.md:166: `vehicles_odometer_reading_correction_chk` admite una corrección sin `correction_reason`. integrity.md:55 dice que "una corrección a escondidas no puede existir".
  - tables/02-vehicles.md:218: `vehicles_vehicle_hold_release_chk` admite una liberación sin `release_notes`.
  - tables/06-drivers.md:130: `drivers_license_points_record_source_chk` admite `ADJUSTMENT` sin `notes`.

  Corrección: añadir `col IS NOT NULL AND ...` o usar `coalesce(btrim(col), '') <> ''`. Dueño: database-engineer.
- **[MINOR] integrity.md:40 (§2.3, punto 4).** Tal como está redactado, el disparador rechaza la asignación si la unidad no tiene ninguna regla de categoría, porque "ninguna de las categorías" de un conjunto vacío se cumple siempre. Eso equivale a decidir de hecho la opción A de DB-8 parte 2. Hay que decir explícitamente qué hace el esquema mientras DB-8 no tenga respuesta. Dueño: database-engineer.
- **[MINOR] tables/12-coupling.md:86 y er-model.md:686.** `SUM(integer)` devuelve `bigint`, así que `current_km` de la vista es `bigint` y no `integer` como dice el ER. Afecta al tipo del modelo no gestionado de Django. Dueño: database-engineer.
- **[MINOR] tables/06-drivers.md:115.** Nada garantiza que el `license_id` de un registro de puntos sea una licencia del mismo `driver_id`. No figura en la tabla de reglas que cruzan tablas (integrity.md §9). Se puede resolver con una FK compuesta `(license_id, driver_id)` → `drivers_driver_license (id, driver_id)`, como el patrón ya usado. Dueño: database-engineer.
- **[MINOR] tables/02-vehicles.md:142 e integrity.md:60.** El rechazo de lecturas en unidades `DERIVED` depende de una violación de NOT NULL en `previous_km` (SQLSTATE 23502), no de una comprobación explícita con error de negocio propio. Sin disparador, nada impide esas lecturas. Dueño: database-engineer.
- **[MINOR] tables/08-notifications.md:32.** "Ocho tipos cubren los nueve controles..." choca con una lista de nueve códigos. Hay que reformular. Dueño: database-engineer.
- **[MINOR] open-questions.md:85.** La situación de DB-9 dice "Solo alerta (no bloquea)" sin la marca SUPUESTO/pendiente, y se lee como decidido. Dueño: database-engineer.

### Evidencia
`evidence.sh status TASK-004`:
- `implementation` y `documentation`: PASS.
- build, test_unit, test_integration, lint y security_scan: NOT_CONFIGURED. Para R2 exigirán exención del usuario o configuración.
- Informes: falta el de software-architect.

### Escalado a technical-lead
- El MAJOR de los CHECK con NULL viene de la v1 (commit 9683ce1) y afecta al bloque [V] de todo el esquema. No es exclusivo de ISSUE-007, pero entra en el diff de esta tarea.

## INFORME
TASK-ID: TASK-004
Agente: code-reviewer
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: ACTUALIZADO
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git -C .worktrees/TASK-004 log --oneline main..HEAD` → PASS
- `git -C .worktrees/TASK-004 diff main...HEAD --stat` → PASS
- `git -C .worktrees/TASK-004 diff a98d9de 3a591af -- docs/database/...` → PASS
- `grep -rn -i "soat|sin conexi|offline|tablet|móvil" docs/database` → PASS
- `bash scripts/evidence.sh status TASK-004` → PASS
Hallazgos:
- [MAJOR] docs/database/README.md:100 — el CHECK del bloque [V] acepta void_reason NULL (un CHECK que da NULL cuenta como aprobado) → database-engineer
- [MAJOR] docs/database/tables/02-vehicles.md:166 — vehicles_odometer_reading_correction_chk acepta correction_reason NULL → database-engineer
- [MAJOR] docs/database/tables/02-vehicles.md:218 — vehicles_vehicle_hold_release_chk acepta release_notes NULL → database-engineer
- [MAJOR] docs/database/tables/06-drivers.md:130 — drivers_license_points_record_source_chk acepta ADJUSTMENT con notes NULL → database-engineer
- [MINOR] docs/database/integrity.md:40 — el disparador rechaza de hecho una unidad sin reglas de categoría (decide DB-8 parte 2 sin decirlo); hay que explicitarlo → database-engineer
- [MINOR] docs/database/tables/12-coupling.md:86 — current_km de la vista es bigint (SUM), pero er-model.md:686 dice integer → database-engineer
- [MINOR] docs/database/tables/06-drivers.md:115 — nada garantiza que license_id sea del mismo driver_id; falta en integrity.md §9 → database-engineer
- [MINOR] docs/database/tables/02-vehicles.md:142 — el rechazo de lecturas DERIVED depende de una violación de NOT NULL, no de una comprobación explícita → database-engineer
- [MINOR] docs/database/tables/08-notifications.md:32 — "ocho tipos" frente a una lista de nueve códigos → database-engineer
- [MINOR] docs/database/open-questions.md:85 — DB-9 se lee como decidido; marcarlo SUPUESTO/pendiente → database-engineer
Pendientes:
- Corregir el MAJOR y volver a revisar; después, cerrar ISSUE-007
- Falta el informe de software-architect
- Exención o configuración de los criterios NOT_CONFIGURED exigidos para R2

