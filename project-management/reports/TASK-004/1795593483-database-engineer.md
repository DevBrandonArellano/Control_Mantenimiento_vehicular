<!-- capturado por capture-report.sh · 2026-11-25 02:58:03 · evento=PostToolUse · agent_id=a5ffb9100e03eef18 -->
He terminado la ronda de correcciones de TASK-004. La sesión anterior había avanzado bien en vínculos, adjuntos y CHECK, y eso lo conservé. Lo único que deshice fue su app `catalogs`, que contradecía la decisión de TASK-001. Primero guardé su trabajo sin commit (44940c2) y después hice ocho commits por bloques. Solo cambié `docs/database/`: no hay migraciones ni código.

`build` y `test_unit` salen NOT_CONFIGURED, no PASS: no pueden pasar en una tarea solo de documentación. `state.sh gate` da `implementation` PASS.

## Resultado
- **Catálogos**: cada uno vuelve a su app (`vehicles_unit_type`, `drivers_license_category`, `maintenance_type`…). El tipo de documento pasa a `10-documents.md` y la correspondencia de categorías a `07-assignments.md` como `assignments_license_category_rule`. `notifications_alert*` pasa a `alerts_*`.
- **Dirección de las FK (ISSUE-009)**: ninguna tabla apunta ya a una app superior o del mismo nivel. Hay 6 `<app>_alert_link`, 7 tablas de adjuntos con FK `NOT NULL`, `inspections_inspection_hold` y `tires_vehicle_tire_layout`. `alerts_alert.subject_type` admite VEHICLE, DRIVER y COMPANY.
  - Para no apuntar hacia arriba, la asignación guarda ahora sus cambios de estado y sus inspecciones de entrega y recepción, y el mantenimiento guarda sus cambios de estado.
- **Columnas retiradas** que violaban el grafo y que no estaban en la lista de hallazgos: `inspections_inspection.assignment_id` y `driver_id`, `incidents_incident.assignment_id`, `inspection_id`, `maintenance_record_id` y `driver_id`, y `tires_tire_event.provider_id`, que pasa a texto.
- **ISSUE-008**: revisé todos los CHECK del esquema; la regla queda en README §6. Además de los 4 casos señalados, encontré `assignments_assignment_cancel_chk`, que admitía un motivo en blanco.
- **Integridad**: hay 77 tablas y ninguna vista. Solo quedan los 5 tipos de disparador; la elegibilidad y las reglas que cruzan tablas pasan al servicio. Varias reglas que antes eran de servicio o de disparador son ahora FK compuestas declarativas.
- **Preguntas DB-n**: usé la tabla 7.3 de TASK-002, que difiere de tu resumen en DB-1 a DB-5 (DB-1 y DB-2 → P35, DB-3 → P12, DB-4 → P13, DB-5 → P15 y P16). Ya existen todos los números: DB-8 parte 2 → P7, DB-12 → P5, P45 y P57, DB-13 parte 1 → P63 y DB-14 → P35. No hizo falta "pendiente de número" y no se borró ninguna DB-n.

## Correspondencia hallazgo → corrección
Todas las rutas son relativas a `docs/database/` del worktree de TASK-004.

| Hallazgo | Corrección (archivo:línea) |
|---|---|
| ISSUE-008 [MAJOR] CHECK que aceptan NULL | README.md:105 (bloque [V]) y :106 (regla y revisión de todo el esquema); tables/02-vehicles.md:114 y :169; tables/06-drivers.md:99; tables/07-assignments.md:54 (caso nuevo) |
| ISSUE-009 [MAJOR] dirección de las FK | README.md:221 (§15, apps y vínculos); 08-notifications.md:84 (alerta sin FK de dominio); 02-vehicles.md:141 (cambios de estado y retenciones sin origen); 03-maintenance.md:74; 07-assignments.md:29 y :100; 05-inspections.md:189; 04-tires.md:55; 07-assignments.md:111 |
| CR-1 integrity:40, DB-8 parte 2 decidida sin decirlo | integrity.md:44 (el esquema no decide nada); 07-assignments.md (validaciones de salida) |
| CR-2 `current_km` es bigint | tables/12-coupling.md:101; README.md §4 |
| CR-3 license_id del mismo conductor | tables/06-drivers.md:100 (FK compuesta); integrity.md:127 (tabla §9) |
| CR-4 rechazo de lecturas DERIVED por NOT NULL | tables/02-vehicles.md:118; integrity.md:59 (comprobación explícita en el disparador tipo 3) |
| CR-5 "ocho tipos" frente a nueve | tables/08-notifications.md:20 (ya corregido por la sesión anterior) |
| CR-6 DB-9 se lee como decidido | open-questions.md:96 ("Pendiente (P51); el esquema no impone ninguna de las dos"); 06-drivers.md:135 |
| SA-1 vista frente a selector, LATERAL, tramo negativo | tables/12-coupling.md:80 (selector `with_unit_km`, vista retirada) y :102 (tramo abierto: lo impide el servicio, sin recorte silencioso) |
| SA-2 disparadores de elegibilidad y de la tabla §9 | integrity.md:33 (§2.3, solo servicio) y :127 (§9, sin disparadores) |
| SA-3 "el servicio siempre valida" | integrity.md:17; README.md §9.4 |
| SA-4 condiciones de las FK compuestas | README.md:158 (§9.2, lista y prueba de presencia) y :185 (no diferibles) |
| SA-5 gestor por defecto que filtra | integrity.md:94; README.md §6 |
| SA-6 prefijos y catálogos | README.md:15-35; tables/11-catalogs.md:8 |
| Alineación 1, prefijos | README.md §2 y tabla de dominios; 08-notifications.md |
| Alineación 2, catálogos | tables/11-catalogs.md:8; 10-documents.md:15; 07-assignments.md:111 |
| Alineación 3, adjuntos | README.md:117 (§7, bloque [ADJ] abstracto de core) más una tabla por módulo |
| Alineación 4, alertas y sujeto empresa | 08-notifications.md:84 y :93 (`subject_type`); `<app>_alert_link` en cada ficha |
| Alineación 5, retenciones, estados y esquema de llantas | 02-vehicles.md:141; 03-maintenance.md:74; 07-assignments.md:29; 05-inspections.md:189; 04-tires.md:55 |
| Alineación 6, kilometraje derivado | tables/12-coupling.md:80 |
| Alineación 7, reglas de BD | README.md:166 (§9.3, los 5 disparadores) y :164 (§9.2); integrity.md:17 y :94; ya no se cita "ADR de TASK-001" |
| TASK-002 M2, 12-coupling:72 (precedencia) | tables/12-coupling.md:78, SUPUESTO ligado a P57 |
| TASK-002 M3, 12-coupling:87 (tramos cerrados) | tables/12-coupling.md:103, SUPUESTO ligado a P57 |
| TASK-002 M7, open-questions:85 (DB-9) | open-questions.md:96 |
| TASK-002 M8, CHECK `hitch_position = 1` | tables/12-coupling.md:41 (retirado; el esquema admite cualquier respuesta a P55); integrity.md §12.3 |

## INFORME
TASK-ID: TASK-004
Agente: database-engineer
Veredicto: APROBADO
Estado solicitado: IMPLEMENTED
Impacto documental: ACTUALIZADO
Archivos tocados:
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\README.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\er-model.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\integrity.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\open-questions.md
- D:\BACSS\PRODUCTOS\Control_Mantenimiento_vehicular\.worktrees\TASK-004\docs\database\tables\02-vehicles.md, 03-maintenance.md, 04-tires.md, 05-inspections.md, 06-drivers.md, 07-assignments.md, 08-notifications.md, 09-audit.md, 10-documents.md, 11-catalogs.md, 12-coupling.md
Comandos ejecutados:
- `git -C .worktrees/TASK-004 commit` (9 commits: 44940c2, 1b61e5f, 34f2c23, d5fd47b, 21b9691, bd94722, 43e664f, df5230d, 26109f8) → PASS
- `bash scripts/evidence.sh run TASK-004 build` → NOT_CONFIGURED
- `bash scripts/evidence.sh run TASK-004 test_unit` → NOT_CONFIGURED
- `bash scripts/state.sh gate TASK-004` → PASS (implementation PASS; informes de code-reviewer y software-architect STALE; ISSUE-008 e ISSUE-009 siguen OPEN hasta que se revise de nuevo)
Hallazgos:
- [MINOR] docs/database/integrity.md:115 — la inmutabilidad de las plantillas de inspección publicadas no es uno de los 5 tipos de disparador, así que queda solo en el servicio (riesgo aceptado y documentado). Hay que decidir si se amplía la lista de database.md → software-architect
- [MINOR] docs/database/tables/04-tires.md:134 — el taller de una reparación de llanta no puede ser FK a `maintenance_provider` (mismo nivel) y pasa a texto. Si los costos por taller deben incluir las llantas, el catálogo tendría que bajar de nivel → software-architect
- [MINOR] docs/database/tables/05-inspections.md:115 — se retira `inspections_inspection.driver_id`, porque `drivers` no es dependencia de `inspections`. Si P15 pide un conductor distinto de quien inspecciona, hace falta la arista drivers → inspections → software-architect
- [MINOR] docs/database/README.md:164 — hay FK compuestas nuevas (renovación de licencia, saldo de puntos, tarea de plan, inspecciones de la asignación, foto y retención de un elemento). Hay que confirmar que encajan en el punto 1 de la lista de RunSQL de database.md. El `documents_attachment` de ARCHITECTURE se desdobla en dos tablas con FK NOT NULL → software-architect
Pendientes:
- Nueva revisión de code-reviewer y software-architect (sus informes están STALE); technical-lead cierra ISSUE-008 e ISSUE-009 tras esa revisión.
- build y test_unit NOT_CONFIGURED: exención del usuario o configuración, como en la ronda anterior.
- Vínculo entre novedades, inspecciones y mantenimiento (P36): ADR, sin modelar.
- Migraciones irreversibles: ninguna, porque no hay migraciones; no hace falta plan de respaldo.

