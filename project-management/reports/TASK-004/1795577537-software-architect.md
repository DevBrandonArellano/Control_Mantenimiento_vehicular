<!-- capturado por capture-report.sh · 2026-11-24 22:32:17 · evento=PostToolUse · agent_id=a4a92a5f0529ea40c -->
## Revisión de arquitectura de TASK-004 (commits 676ac68 y 3a591af, ISSUE-007)

**Veredicto: CAMBIOS_REQUERIDOS.** Hay un problema MAJOR: la dirección de varias FK no respeta el grafo de módulos de la arquitectura que propuse en TASK-001. Las cinco piezas que me pediste revisar son correctas por separado y ninguna obliga a cambiar ADR-001. No he modificado nada.

### Lo que se puede aprobar
- **Una sola tabla `vehicles_vehicle` con FK compuestas a `(id, is_motorized)` y `(id, unit_type_id)`.** Es correcto y es la opción más simple. La alternativa de dos tablas (motorizadas y remolcadas) duplicaría las FK de llantas, mantenimiento, documentos, inspecciones, alertas y adjuntos. Las invariantes de tipo quedan en restricciones declarativas, sin disparadores. La cadena unidad → tipo → regla de enganche (`integrity.md` §12.2) es correcta.
- **Historial de enganche (`tables/12-coupling.md`).** Las dos exclusiones GiST sobre `tstzrange` son correctas, usan rangos `[)` y cubren historial, registros con fecha atrasada y concurrencia. `hitch_position` deja abierta DB-6 sin rehacer la tabla. Son `ExclusionConstraint` nativas de Django (`django.contrib.postgres`, con `condition`), **no necesitan RunSQL**: lo que dice la petición no es exacto, y `README.md:120-121` sí lo distingue bien.
- **Categoría de licencia por tipo de unidad y peso (`06-drivers.md:75-106`).** El `numrange` generado `(]` con exclusión parcial `WHERE is_active` es correcto. Que falten tramos o qué unidades se comprueban (DB-8) lo decide el usuario. El único problema es en qué app vive (ver MAJOR).
- **Arco exclusivo de 9 FK en `documents_attachment`.** Como patrón cumple mi regla de stack (`database.md` §3: "FK reales con CheckConstraint de exclusividad", sin `GenericForeignKey`). Su problema también es de ubicación (ver MAJOR).

### RunSQL y Django: aceptable, ADR-001 no cambia
- **FK compuestas por RunSQL: aceptable.** Django 6.1 no crea FK de varias columnas: `ForeignObject` es una API interna y la ticket #35956 ("Add composite foreign keys") no aparece como publicada. Condiciones para aceptarlas:
  - El modelo declara la FK simple (para navegar con el ORM) y el `UniqueConstraint` destino en `Meta`, para que el autodetector los conozca.
  - Solo la FK compuesta va en `RunSQL`, con `reverse_sql` y nombre explícito.
  - Una prueba consulta `pg_constraint` y falla si alguna desaparece.
- **Disparadores por RunSQL:** ya los prevé `database.md` §1 de TASK-001 para prohibir `DELETE` y para la auditoría. No hace falta `django-pgtrigger` (sería una dependencia nueva que el usuario tendría que aprobar). `btree_gist` es una extensión incluida en PostgreSQL, no una dependencia.
- **Conclusión:** ADR-001 se queda como está. Lo que hay que corregir es el texto de TASK-001 (ver Pendientes). `README.md:122` e `integrity.md:12` piden "un ADR de TASK-001"; propongo que la decisión quede en `database.md`. Si technical-lead prefiere un ADR, sería ADR-002.

### Kilometraje derivado: vista, tabla materializada o cálculo en la aplicación
- **Tabla materializada o columna mantenida por disparadores:** bien descartada (`12-coupling.md:98`). Se desfasaría o exigiría recalcular en cascada en cada corrección.
- **Vista simple:** funciona. Con el volumen previsto (300 unidades, miles de enganches al año) el rendimiento no es un problema. Sigue la regla de kilometraje no decreciente: solo baja por anulación o corrección de un enganche, por `DERIVED_KM_BASE_CORRECTION` o por corrección del cabezal, todas auditadas (`integrity.md` §13).
- **El argumento DRY de la vista (`12-coupling.md:99`) no se sostiene.** Según ARCHITECTURE, los demás módulos no consultan tablas ajenas: leen a través de los `selectors` de `vehicles`. Ese único punto de entrada ya existe.
- **Y la vista crea su propia duplicación.** El kilometraje en un instante pasado se calcula aparte, "en el servicio o en SQL" (`12-coupling.md:103`): la misma fórmula de negocio quedaría en dos sitios.
- **Lo que recomiendo:** un único selector en `vehicles/selectors` (por ejemplo `with_unit_km(at=None)`) que construya la expresión con el ORM (`Subquery`/`Sum`/`Coalesce`). Sirve para el valor actual y para el instante pasado, sin RunSQL ni modelo `managed=False`. Llantas, mantenimiento y el evaluador de alertas lo usan a través de ese selector. Solo se añadiría una vista si `reports` necesitara SQL crudo. No es bloqueante, pero hay que decidirlo antes de la v2.

### Qué vive en la base y qué en el dominio
- **En la base:** invariantes estructurales y estables, es decir, `CHECK`, únicas, exclusiones, coherencia de tipo por FK compuesta y coherencia de anulación. Disparadores solo para cinco cosas:
  - prohibir `DELETE` en las tablas protegidas;
  - auditoría solo de inserción;
  - fijar `previous_km` y actualizar `current_odometer_km`;
  - impedir modificar filas anuladas;
  - impedir modificar inspecciones finalizadas.
- **No en disparador:** la política de elegibilidad de la asignación (`integrity.md:36-40`) ni la tabla §9 (`integrity.md:123-141`). Duplicarían en plpgsql la política compuesta de `assignments/domain`, que depende de P3, P9, P10, P17 y DB-8, y cada respuesta del usuario obligaría a cambiarla en dos sitios. Esas reglas van en el servicio, con `select_for_update` y pruebas de integración sobre PostgreSQL.
- **Las restricciones declarativas no se vuelven a programar en el servicio** (`integrity.md:15` dice "siempre existe"). Django las valida desde la misma declaración de `Meta.constraints` con `Model.validate_constraints()`, y el `IntegrityError` se traduce a un error con código según el nombre de la restricción. Solo las reglas por RunSQL necesitan código en el servicio.

### ISSUE-007
Queda resuelto en lo que pedía. Están modelados:
- tipos de unidad;
- peso y configuración del MTOP;
- enganche con kilometraje derivado;
- categorías de licencia por tipo y peso;
- puntos de licencia;
- documentos de empresa y de unidad.

La integridad es coherente, y lo que no está decidido está marcado como SUPUESTO o DB-n. Ninguna regla de seguridad operativa se aplica sin decisión del usuario (DB-6 a DB-15 siguen siendo suyas).

El MAJOR es otro problema, anterior a ISSUE-007 y más amplio, aunque ISSUE-007 lo agrava. Propongo cerrar ISSUE-007 y registrar el MAJOR como un issue nuevo de TASK-004.

## INFORME
TASK-ID: TASK-004
Agente: software-architect
Veredicto: CAMBIOS_REQUERIDOS
Estado solicitado: ninguno
Impacto documental: PENDIENTE (docs/database/ debe corregir la dirección de las FK entre módulos; TASK-001 debe reconciliar ARCHITECTURE.md y database.md, ver Pendientes)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `git log --oneline -8` y `git diff --stat main...HEAD` en .worktrees/TASK-004 → PASS
- `git log` y `git diff --stat main...HEAD` en .worktrees/TASK-001 → PASS
Hallazgos:
- [MAJOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\10-documents.md:128-142, tables\08-notifications.md:82-93, tables\02-vehicles.md:107,188-190,205-207, tables\06-drivers.md:81 — Varias FK apuntan de un módulo inferior a uno superior o del mismo nivel. Eso va contra el grafo acíclico y las reglas 1 a 3 de ARCHITECTURE (TASK-001, líneas 116-146). Casos: el arco de adjuntos apunta a maintenance, inspections, assignments, incidents y drivers; el arco de alertas a todos los dominios, aunque `alerts` es un motor genérico que no conoce dominios; `vehicles_vehicle_status_change` apunta a assignments y maintenance; `vehicles_vehicle_hold` a inspections e incidents; `vehicles_vehicle.tire_layout_id` a tires; `drivers_license_category_rule` a vehicles (drivers no depende de vehicles). `README.md:35` dice que reubicar una tabla "solo cambia su prefijo", y no es así: cambia la estructura. Corrección propuesta, un mismo principio para todos los casos: la tabla genérica vive en el módulo inferior y el vínculo con el registro de dominio vive en el módulo de ese dominio. (a) Adjuntos: modelo abstracto `core` con metadatos, `CHECK` y servicio de almacenamiento, más una tabla concreta por módulo dueño con FK `NOT NULL` (sin arco, el bloqueo de inspección finalizada queda dentro de inspections, la comprobación de integridad tras restaurar se hace con UNION desde `core`); alternativa descartada: tabla central con tablas de unión, porque la exclusividad entre tablas deja de ser declarativa. (b) Alertas: tabla de vínculo por módulo (`<dominio>_alert_link(alert_id UNIQUE, <registro>_id)`). (c) Retenciones y cambios de estado: la FK la guarda el registro superior que los origina. (d) Esquema de llantas: tabla de asignación en tires. (e) Regla de categoría: en assignments, o en catalogs si el tipo de unidad y la categoría pasan allí → database-engineer
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\12-coupling.md:74-103 — La fórmula del kilometraje derivado queda en dos sitios: la vista para el valor actual y el servicio o SQL para un instante pasado. Proponer un único selector parametrizado en `vehicles/selectors` y dejar la vista solo si `reports` necesita SQL crudo. Detalles: en la vista, mover `v.distance_source = 'DERIVED'` dentro de la subconsulta LATERAL; y un tramo abierto con el cabezal por debajo de `towing_km_at_coupling` (enganches históricos sin lectura) resta kilómetros, lo que el servicio debe impedir o la vista debe señalar → database-engineer
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\integrity.md:36-40,123-141 — Disparadores propuestos para la elegibilidad de la asignación y las reglas de la tabla §9: duplican la política de `assignments/domain`, que todavía depende de respuestas del usuario. Limitar los disparadores a: prohibir DELETE, auditoría solo de inserción, kilometraje (`previous_km` y `current_odometer_km`), filas anuladas inmutables e inspecciones finalizadas inmutables. El resto, en el servicio con bloqueo de fila → database-engineer
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\integrity.md:15 — "El servicio siempre valida" duplica las restricciones declarativas. Usar `Model.validate_constraints()` y traducir el `IntegrityError` por nombre de restricción; código propio en el servicio solo para las reglas por RunSQL → database-engineer
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\README.md:121 — Las FK compuestas por RunSQL son aceptables. Falta fijar: FK simple y `UniqueConstraint` destino declarados en el modelo; nombre explícito y `reverse_sql`; si son `DEFERRABLE` o no (README §10 solo lo dice de las de Django); prueba de presencia en `pg_constraint` → database-engineer
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\integrity.md:90 — Los gestores por defecto que filtran `voided_at` contradicen `database.md` §1 (TASK-001): el gestor por defecto devuelve todo y los selectores filtran con `.active()`. Alinear con la regla de stack → database-engineer
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\README.md:17-31 — Los prefijos `notifications_alert*` y `documents_*` y los catálogos repartidos por app no coinciden con las apps `alerts`, `vehicle_documents` y `catalogs` de ARCHITECTURE (TASK-001). Se resuelve cuando software-architect actualice el mapa de módulos (Pendientes) → database-engineer
Pendientes:
- software-architect (TASK-001, ARCHITECTURE.md): actualizar el mapa de módulos a la flota mixta. `vehicle_documents` pasa a `documents` (empresa y unidad) y se quita la mención a SOAT (línea 90, ahora SPPAT). Añadir `incidents`. Decidir dónde viven `vehicles_unit_type`, `drivers_license_category` y `drivers_license_category_rule` (catalogs o assignments). Documentar el principio de vínculo en el módulo del dominio (adjuntos, alertas, retenciones) y el enganche dentro de `vehicles`.
- software-architect (TASK-001, .claude/rules/stack/database.md): fijar qué va por RunSQL (FK compuestas, la lista cerrada de disparadores y vistas solo con justificación), con `reverse_sql` y prueba de presencia. Adoptar la convención `Meta.db_table` en snake_case de TASK-004 (README §2) en lugar de las tablas por defecto de Django (`database.md` §5). Al ser una regla de stack, necesita aprobación del usuario con la integración de TASK-001.
- ADR-001: no hace falta cambiarlo. ADR-002 solo si technical-lead prefiere registrar la política de RunSQL como ADR en lugar de en la regla de stack.
- technical-lead: cerrar ISSUE-007 (resuelto en lo que pedía) y registrar el MAJOR de dirección de FK entre módulos como issue nuevo de TASK-004.
- Preguntas DB-6 a DB-15: siguen siendo del usuario; esta revisión no cambia ninguna.

Fuentes: [Django 6.1 release notes](https://docs.djangoproject.com/en/stable/releases/6.1), [Ticket #35956: Add composite foreign keys](https://groups.google.com/g/django-updates/c/syYYbmz0u7E/m/fPO3nc4HAwAJ), [ForeignObject como API interna (django-updates)](https://groups.google.com/g/django-updates/c/h6izJXkV8ug/m/faeWM6wpAAAJ)
