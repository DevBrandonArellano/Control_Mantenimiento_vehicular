<!-- capturado por capture-report.sh · 2026-11-24 22:43:33 · evento=PostToolUse · agent_id=a802ca61e1091a5e2 -->
He actualizado la arquitectura y las reglas de stack de TASK-001 con DU-7 a DU-10 y con lo que pidieron las revisiones de TASK-002 y TASK-004. Va todo en un commit, `79096de`, en el worktree de TASK-001. ADR-001 no cambia y sigue en PROPOSED. No he creado ADR-002. Ningún hook bloqueó una edición.

## Cambios

**1. Sin teléfono ni modo sin conexión (DU-9)**
- `ARCHITECTURE.md`: el teléfono y el modo sin conexión salen de la visión, de los dos diagramas, de la compatibilidad y de los riesgos RT-08, RT-09 y RT-17. Safari iOS y 360 px también salen.
- P18 queda como decidida. El UUID del cliente se mantiene solo para que reenviar una inspección o una foto no la duplique.
- Compatibilidad: Chrome, Edge y Firefox de escritorio, y tableta si P58 la incluye. Los objetivos táctiles de 44 px solo aplican con tableta.
- Fila nueva para P58, y nota de disponibilidad: si el servidor cae, se paran las inspecciones y las entregas.
- `frontend.md`: ningún dato de negocio se guarda en el navegador y nada se da por guardado sin confirmación del servidor. Un service worker, solo para recursos estáticos y con ADR.

**2. Mapa de módulos (DU-7, DU-8, DU-10)**
- `vehicle_documents` pasa a `documents`, con nivel empresa y unidad. El SPPAT va dentro de la matrícula. Un documento vencido solo genera alerta.
- Añado la app `incidents` (novedades). Solo se crea si la respuesta a P21 define una entidad propia.
- La app `catalogs` desaparece. Comparé dos opciones: una app central de catálogos o cada catálogo en la app dueña de su significado. Elegí la segunda; la tabla de ubicación está en la sección "Dónde viven los catálogos".
- La correspondencia tipo de unidad y peso → categorías de licencia va a `assignments`. Si fuera a `drivers`, esa app tendría que depender de `vehicles`.
- `assignments` deja de depender de documentos. Las dependencias de maintenance (P9) e incidents (P21 o P54) quedan como opcionales.
- La política de elegibilidad tiene ahora su propia tabla: P3, P7, P9, P10, P17, P44, P51, P53, P54, P60, DB-8 y DB-13. Los documentos no bloquean.
- Alertas: la empresa puede ser sujeto de "Documentación pendiente", y entra el tipo nuevo "puntos de licencia bajo el umbral".
- El enganche (ENG) va dentro de `vehicles`:
  - Un único selector, `with_unit_km(at=None)`, construido con el ORM y sin vista SQL. Lo usan tires, maintenance y alerts.
  - El evento `UnitOdometerChanged` reevalúa las alertas del remolcado (RF-ENG-05).
- Riesgos nuevos: RT-20 (kilometraje derivado), RT-21 (objetos creados por RunSQL) y RT-22 (normativa sin verificar, P62).

**3. Principio de vínculos entre módulos (ISSUE-009)**
- La tabla genérica vive en el módulo inferior y el vínculo con el registro de dominio, en el módulo de ese dominio.
- Adjuntos: modelo abstracto en `core` y una tabla concreta por módulo con FK `NOT NULL`. Alertas: `<dominio>_alert_link`. Las retenciones y los cambios de estado no guardan FK a su origen: la guarda el registro superior. El esquema de llantas de cada unidad pasa a `tires`.
- Las FK siguen la misma dirección que las importaciones, y lo comprueba una prueba. Dejé registradas las alternativas descartadas.

**4. `database.md`**
- Lista cerrada de lo que va por RunSQL:
  - FK compuestas: con FK simple y `UniqueConstraint` destino en el modelo, nombre `_fk`, `RESTRICT`, `reverse_sql` y sin `DEFERRABLE`.
  - Exactamente los 5 tipos de disparador: prohibir `DELETE`, auditoría solo de inserción, kilometraje, filas anuladas inmutables e inspecciones finalizadas inmutables.
  - Vistas, solo con justificación escrita.
  - Prueba de presencia en `pg_constraint`, `pg_trigger` o `pg_views`.
- Sin `django-pgtrigger`.
- `ExclusionConstraint` nativas, más `BtreeGistExtension()` en la migración.
- `validate_constraints()` y traducción del `IntegrityError` por el nombre de la restricción (`diag.constraint_name`). Las reglas compuestas que dependen del usuario van en el servicio, no en disparadores.
- El gestor por defecto no filtra; los selectores usan `.active()`.
- Rol de ejecución sin `DELETE` sobre las tablas protegidas, y rol propietario para las migraciones.
- `Meta.db_table` en snake_case con prefijo de app, nombres de restricciones de 63 caracteres como máximo y convención para los disparadores.

**5. `testing.md`**
- Ni ADR-001 ni `testing.md` cubrían del todo lo que pidió test-analyst; ahora sí:
  - PostgreSQL real y nunca SQLite: base `test_*` en `test_unit`, perfil `test` en `test_integration`.
  - Reloj congelado a través del puerto de `core` con `time-machine`, probando alrededor de la medianoche local.
  - Pruebas de concurrencia con dos transacciones reales (`transaction=True`, dos hilos con `Barrier`, marcador `concurrency`), obligatorias en las Fases 3 y 6.
- No añade dependencias.

**6. `backend.md` y `frontend.md`:** listas de apps y módulos, y ejemplos actualizados.

**7. Por qué no hay ADR-002:** ADR-001 no menciona el móvil, el modo sin conexión ni los documentos, y ya incluye `pytest-django` y `time-machine`. La política de RunSQL queda en `database.md`, que también necesita tu aprobación. Además, ADR-001 vive en el `docs/DECISIONS.md` del checkout principal, que no podía tocar. Si technical-lead prefiere un ADR, sería ADR-002 en el checkout principal.

## Qué debe alinear database-engineer en TASK-004
1. **Apps y prefijos:** `core_`, `audit_`, `users_`, `alerts_`, `notifications_`, `vehicles_`, `documents_`, `drivers_`, `maintenance_`, `tires_`, `inspections_`, `incidents_`, `assignments_`.
   - `notifications_alert*` pasa a `alerts_alert`, `alerts_alert_rule` y `alerts_alert_rule_threshold`. `notifications_` se queda solo con la bandeja y los canales.
   - Las tablas `documents_*` se quedan.
   - No hay app `catalogs`.
2. **Catálogos:**
   - En `vehicles` (tal como están): `vehicles_unit_type`, `vehicles_axle_configuration`, `vehicles_unit_type_coupling_rule`, marcas y modelos.
   - En `drivers`: `drivers_license_category`.
   - `drivers_license_category_rule` pasa a `assignments_license_category_rule`.
   - En `documents`: `documents_document_type` y `documents_document_type_unit_type`.
   - Los tipos de mantenimiento y los talleres, en `maintenance`; los motivos de retiro y los esquemas de posiciones, en `tires`; los parámetros escalares, en `core_setting`. El bloque común de catálogo es un modelo abstracto de `core`.
3. **Adjuntos:** `documents_attachment` deja de ser un arco de 9 FK. Pasa a un modelo abstracto en `core` y una tabla concreta por módulo (`maintenance_attachment`, `inspections_photo`, `documents_attachment`, `incidents_attachment`…).
4. **Alertas:** se quitan las FK por dominio de `alerts_alert` y se crea `<dominio>_alert_link(alert_id UNIQUE, <registro>_id)` en cada módulo. Se añade el sujeto "empresa".
5. **Retenciones y cambios de estado:** `vehicles_vehicle_status_change` y `vehicles_vehicle_hold` se quedan sin FK hacia assignments, maintenance, inspections ni incidents; la FK la guarda el registro que los origina. `vehicles_vehicle.tire_layout_id` se sustituye por una tabla de asignación en `tires`.
6. **Kilometraje derivado:** la vista `vehicles_unit_odometer` se sustituye por el selector único. Hay que corregir la parte de `12-coupling.md` que la daba como definición única.
7. **Reglas de base de datos:**
   - Disparadores, solo los 5 de la lista. Salen de `integrity.md` los de elegibilidad y los de la tabla §9.
   - Hay que eliminar el "el servicio siempre valida" de `integrity.md`:15 y sustituirlo por `validate_constraints()`.
   - Gestor por defecto sin filtrar (`integrity.md`:90).
   - FK compuestas sin `DEFERRABLE`, con su prueba de presencia (README §9 y §10).
   - Las referencias a "ADR de TASK-001" pasan a citar `database.md` §1.

## INFORME
TASK-ID: TASK-001
Agente: software-architect
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\docs\ARCHITECTURE.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\database.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\testing.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\backend.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-001\.claude\rules\stack\frontend.md
Comandos ejecutados:
- `bash scripts/check-factory.sh` (worktree TASK-001) → PASS (0 errores; 1 aviso: reglas de stack sin ADR-001 aprobado, el esperado)
- `grep` de términos retirados (vehicle_documents, teléfono, Safari, 360 px, PWA, SOAT, odometerreading) → PASS (no queda ninguno)
- `git -C .worktrees/TASK-001 add -A && git -C .worktrees/TASK-001 commit` → PASS (commit 79096de)
Hallazgos:
- [MINOR] D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\README.md:17-35 — los prefijos `notifications_alert*`, `drivers_license_category_rule` y el arco de `documents_attachment` no siguen el nuevo mapa de módulos de TASK-001 (lista de alineación arriba) → database-engineer
Pendientes:
- Usuario: aprobar ADR-001 (sigue en PROPOSED, sin cambios) y, al integrar TASK-001, las reglas de stack modificadas (database.md, testing.md, backend.md, frontend.md).
- technical-lead: decidir si la política de RunSQL se queda en database.md (lo que propongo) o pasa a un ADR-002 en el docs/DECISIONS.md del checkout principal.
- database-engineer (TASK-004): los 7 puntos de alineación de arriba (ISSUE-009 y el MINOR de prefijos).
- Revisores de TASK-001: code-reviewer, documentation-engineer y security-engineer (roles de BD, ningún dato de negocio en el navegador, reenvío idempotente).

