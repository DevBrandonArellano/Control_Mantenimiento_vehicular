# Known Issues

> **Quién escribe qué**: solo `technical-lead`, siempre con `scripts/state.sh issue` (abrir) y `scripts/state.sh issue-close` (cerrar), para que los IDs y el formato sean consistentes.
> Los revisores no escriben aquí: sus hallazgos llegan en su informe y technical-lead los registra.
>
> **Formato** (lo leen los scripts; no lo cambies):
> `## ISSUE-NNN [BLOCKER|MAJOR|MINOR] [OPEN|CLOSED] Título (TASK-NNN)`
> Un issue `BLOCKER` o `MAJOR` abierto con `(TASK-NNN)` impide que esa tarea pase a `VERIFIED`.

## ISSUE-001 [MAJOR] [CLOSED] ROADMAP: C2 incoherente; la evaluación programada del núcleo de alertas está en MILESTONE-04 pero el servicio de tareas programadas (INFRA, R3, depende de ADR-001) sigue en MILESTONE-07 y el 04 figura como R2 (TASK-005)
- Detectado: 2026-11-16
- Origen: TASK-005
- Resolución: 91937a6: servicio de tareas programadas movido a MILESTONE-04 (R3, depende de ADR-001); confirmado por requirements-analyst en la 2.ª revisión (2026-11-16)

## ISSUE-002 [MAJOR] [CLOSED] ROADMAP: tras C2 no se delimita qué tipos de alerta de la sección 9 se generan en cada hito (licencias e inspecciones en 05, llantas 75/90/100 % en 04); el hito 05 no aparece como afectado por C2 (TASK-005)
- Detectado: 2026-11-16
- Origen: TASK-005
- Resolución: 91937a6: tabla de tipos de alerta por hito, marcada como lectura derivada de C2 pendiente de confirmación del usuario; confirmado en la 2.ª revisión (2026-11-16)

## ISSUE-003 [MAJOR] [CLOSED] ROADMAP: MILESTONE-05 no depende de MILESTONE-04 verificado (contradice 17.9 y la cadena estricta) y añade 'vincular defectos con mantenimiento', que no está en la especificación (TASK-005)
- Detectado: 2026-11-16
- Origen: TASK-005
- Resolución: 91937a6: MILESTONE-05 depende de MILESTONE-04 verificado; vinculación defectos-mantenimiento retirada a pregunta; confirmado en la 2.ª revisión (2026-11-16)

## ISSUE-004 [MAJOR] [CLOSED] La documentación legal del vehículo (DU-1: matrícula, revisión técnica, SOAT) no tiene fase asignada en ROADMAP.md (C20); requiere decisión del usuario (P34) y CHANGE:roadmap-*
- Detectado: 2026-11-16
- Origen: general
- Resolución: Decisión del usuario 2026-11-24 (CHANGE:p34-p18-docs-legales-offline): documentación legal en MILESTONE-05 junto a licencias; vencido solo alerta, no bloquea. ROADMAP.md y PROJECT.md actualizados (2026-11-24)

## ISSUE-005 [MAJOR] [CLOSED] TASK-002: la conectividad y el modo sin conexión (P18) figuran como FASE 5 pero condicionan la arquitectura (TASK-001) y ROADMAP exige decidirlos en la Fase 1; RNF-12, AC-INS-09 y UC-CON-02 A2 fijan el borrador local sin marca SUPUESTO (TASK-002)
- Detectado: 2026-11-16
- Origen: TASK-002
- Resolución: DU-9 (CHANGE:p34-p18-docs-legales-offline): sin versión móvil ni modo sin conexión; borrador local retirado de RNF-12, AC-INS-09 y UC-CON-02 A2 (77b99f6); confirmado por software-architect en la 2.ª revisión (2026-11-24). Ajustes de ARCHITECTURE.md quedan en TASK-001 (2026-11-24)

## ISSUE-006 [MAJOR] [CLOSED] TASK-002: incorporar CHANGE:flota-quito-remolques y p34-p18 (flota mixta y remolques, catálogos de licencias y documentos, SPPAT, Quito, sin móvil ni offline) en requerimientos, casos de uso y criterios (TASK-002)
- Detectado: 2026-11-24
- Origen: TASK-002
- Resolución: DU-7 a DU-10 incorporadas en requisitos, casos de uso y criterios (77b99f6); confirmado por software-architect (2026-11-24). Cobertura de criterios restante en ISSUE-010 a ISSUE-012 (2026-11-24)

## ISSUE-007 [MAJOR] [CLOSED] TASK-004: modelar tipos de unidad, peso/configuración MTOP, enganche tractocamión-remolque con kilometraje derivado, catálogos de categorías de licencia y documentos (nivel empresa y unidad), puntos de licencia (CHANGE:flota-quito-remolques) (TASK-004)
- Detectado: 2026-11-24
- Origen: TASK-004
- Resolución: 676ac68 y 3a591af: tipos de unidad, configuración MTOP, enganche con kilometraje derivado, categorías ANT con regla tipo+peso, puntos, documentos de empresa y unidad; confirmado por code-reviewer y software-architect (2026-11-24). Defectos de integridad restantes en ISSUE-008 e ISSUE-009 (2026-11-24)

## ISSUE-008 [MAJOR] [CLOSED] TASK-004: los CHECK de motivo no vacío (bloque [V] de README.md:100, vehicles_odometer_reading_correction_chk, vehicles_vehicle_hold_release_chk, drivers_license_points_record_source_chk) aceptan NULL porque un CHECK que da NULL se cumple (TASK-004)
- Detectado: 2026-11-24
- Origen: TASK-004
- Resolución: Verificado en 1a4b8e2 por code-reviewer y software-architect (2026-11-25) (2026-11-25)

## ISSUE-009 [MAJOR] [CLOSED] TASK-004: FK de módulos inferiores hacia superiores contra el grafo acíclico de ARCHITECTURE (arco de adjuntos y de alertas hacia dominios, vehicle_status_change y vehicle_hold hacia assignments/maintenance/inspections/incidents, tire_layout_id hacia tires, license_category_rule hacia vehicles); el vínculo debe vivir en el módulo del dominio (TASK-004)
- Detectado: 2026-11-24
- Origen: TASK-004
- Resolución: Verificado en 1a4b8e2 por code-reviewer y software-architect (2026-11-25) (2026-11-25)

## ISSUE-010 [MAJOR] [CLOSED] TASK-002: criterios ENG incompletos: límites exactos y anulados en solapes de enganche (E1), enganche/desenganche concurrentes (E2), corrección del cabezal con enganche abierto (E3), kilometraje del enganche frente al historial del cabezal (E4), lecturas manuales y hubodómetro en remolcadas (E5) (TASK-002)
- Detectado: 2026-11-24
- Origen: TASK-002
- Resolución: 4d87829: criterios incorporados (AC-ENG-02, AC-ENG-09 a 12, AC-DRV-09, AC-DOC-09); confirmado por test-analyst en la 3.ª revisión (2026-11-25) (2026-11-25)

## ISSUE-011 [MAJOR] [CLOSED] TASK-002: AC-DRV-09 no prueba límites exactos de peso (3.500 frente a 3.501 kg), conductor con varias categorías, tipo sin fila ni revalidación en la entrega; RF-DRV-09 no fija límites inclusivos (D1) (TASK-002)
- Detectado: 2026-11-24
- Origen: TASK-002
- Resolución: 4d87829: criterios incorporados (AC-ENG-02, AC-ENG-09 a 12, AC-DRV-09, AC-DOC-09); confirmado por test-analyst en la 3.ª revisión (2026-11-25) (2026-11-25)

## ISSUE-012 [MAJOR] [CLOSED] TASK-002: el certificado de operación MTOP condicional (solo si excede la Tabla) no tiene criterio de aceptación (C1, falta AC-DOC-09) (TASK-002)
- Detectado: 2026-11-24
- Origen: TASK-002
- Resolución: 4d87829: criterios incorporados (AC-ENG-02, AC-ENG-09 a 12, AC-DRV-09, AC-DOC-09); confirmado por test-analyst en la 3.ª revisión (2026-11-25) (2026-11-25)

## ISSUE-013 [MAJOR] [CLOSED] TASK-001: ARCHITECTURE.md:111-123 cita nombres de tablas de TASK-004 que no coinciden con su rama (assignments_license_category_rule frente a drivers_license_category_rule; alerts_alert_rule* frente a notifications_alert_rule*) y enlaza a docs/database aún no integrado; alinear e integrar TASK-004 antes que TASK-001 (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: 20b1b9f: ARCHITECTURE.md:119-131 con los nombres de referencia, que coinciden con la rama de TASK-004; nota de que docs/database llega con TASK-004. Orden de integración obligado: TASK-004 antes que TASK-001. Confirmado por documentation-engineer (2026-11-25) (2026-11-25)

## ISSUE-014 [MINOR] [OPEN] TASK-002: redacción: AC-ENG-10 y AC-ENG-11 deben terminar con 'hasta que P57 responda, ninguna prueba trata como aprobada ninguna opción' (n-1); AC-DRV-09 remite a AC-ASG-08 para la revalidación de categoría, que AC-ASG-08 no recoge (n-2) (TASK-002)
- Detectado: 2026-11-25
- Origen: TASK-002
- Resolución: _(pendiente)_

## ISSUE-015 [MAJOR] [CLOSED] TASK-001: adjuntos servidos en el mismo origen sin detección de tipo por contenido, nosniff, Content-Disposition ni CSP sandbox (XSS almacenado, infra.md:64, ARCHITECTURE.md:76) (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: 20b1b9f: corregido en backend.md, infra.md y database.md; confirmado por security-engineer en la 2.ª revisión (2026-11-25) (2026-11-25)

## ISSUE-016 [MAJOR] [CLOSED] TASK-001: sin política de cabeceras HTTP de seguridad (CSP, frame-ancestors, nosniff, Referrer-Policy, Permissions-Policy) en nginx y Django (infra.md:52, backend.md:20) (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: 20b1b9f: corregido en backend.md, infra.md y database.md; confirmado por security-engineer en la 2.ª revisión (2026-11-25) (2026-11-25)

## ISSUE-017 [MAJOR] [CLOSED] TASK-001: roles de BD: TRUNCATE salta los disparadores anti-DELETE y de auditoría; credencial del rol propietario en el contenedor backend por migrate; faltan privilegios explícitos, ALTER DEFAULT PRIVILEGES y exclusión de CREATEDB (database.md:31-43, infra.md:36) (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: 20b1b9f: corregido en backend.md, infra.md y database.md; confirmado por security-engineer en la 2.ª revisión (2026-11-25) (2026-11-25)

## ISSUE-018 [MAJOR] [CLOSED] TASK-001: la FK de audit hacia AUTH_USER_MODEL va de un módulo inferior a uno superior (ARCHITECTURE.md:173 frente a :169, :180 y database.md:80); la prueba de dirección de FK fallaría; system:<tarea> no cabe en la FK (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: 20b1b9f: excepción única y cerrada para columnas de actor hacia AUTH_USER_MODEL (ARCHITECTURE.md:189-197), actor_id anulable + actor_username con CHECK system:; confirmado por code-reviewer (2026-11-25) (2026-11-25)

## ISSUE-019 [MAJOR] [CLOSED] TASK-001: el comando lint de factory.config.json no ejecuta ruff/mypy sobre tests/, como exige testing.md:198 (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: 20b1b9f: lint ejecuta ruff y mypy sobre tests/ en integration-tests (factory.config.json:12, testing.md:37,50,81); confirmado por code-reviewer (2026-11-25) (2026-11-25)

## ISSUE-020 [MAJOR] [CLOSED] TASK-001: backend-developer puede escribir apps/*/models* y migrations/ (de database-engineer); falta agents.backend-developer.deny en factory.config.json (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: 20b1b9f: agents.backend-developer.deny = [@database] (factory.config.json:63); confirmado por code-reviewer (2026-11-25) (2026-11-25)

## ISSUE-021 [MAJOR] [CLOSED] TASK-004: el disparador de kilometraje (tipo 3, integrity.md:66) se diseña SECURITY DEFINER porque fleet_app no tiene UPDATE sobre current_odometer_km, contra database.md:54 (SECURITY INVOKER en todas); decidir (a) sin retirada de UPDATE por columna o (b) excepción DEFINER en la regla de stack (aprobación del usuario) (TASK-004)
- Detectado: 2026-11-25
- Origen: TASK-004
- Resolución: Verificado en 1a4b8e2 por code-reviewer y software-architect (2026-11-25); tipo 3 alineado con database.md 650b1a1 (2026-11-25)

## ISSUE-022 [MINOR] [OPEN] Fase 3: el registro de usuarios debe impedir nombres con el prefijo system:, que audit_log_actor_chk reserva a procesos automáticos (TASK-004 09-audit.md:28) → backend-developer
- Detectado: 2026-11-25
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-023 [MAJOR] [CLOSED] TASK-001: database.md:60,65-70: apply_km_fn solo en AFTER INSERT y sin poder leer lecturas; anular o corregir la última lectura deja current_odometer_km con el valor anulado y bloquea la lectura correcta por kilometraje decreciente; falta vía de recálculo y su prueba (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: Resuelto en 650b1a1: apply_km_fn recalcula la última lectura vigente al insertar, anular y confirmar; code-reviewer y security-engineer (4.ª revisión, 2026-11-25) sin BLOCKER ni MAJOR (2026-11-25)

## ISSUE-024 [MINOR] [OPEN] database.md:40,65,75: el valor inicial del alta de current_odometer_km no es una lectura; rompe la invariante 'última lectura vigente' y el recálculo no puede volver a ese valor (registrar el valor inicial como primera lectura o matizar la regla) (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: _(pendiente)_

## ISSUE-025 [MINOR] [OPEN] database.md:65-70: INSERT de varias filas de la misma unidad deja mal previous_km desde la 2.ª fila (los AFTER ROW corren al terminar la sentencia); prohibir el INSERT multifila de lecturas o tomar la base de la tabla (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: _(pendiente)_

## ISSUE-026 [MINOR] [OPEN] database.md:65,72: con la confirmación posterior (P5) la cadena puede decrecer al confirmar fuera de orden y is_confirmed true→false es posible; resolver con P5 (una pendiente por unidad o encadenar con la última no anulada; confirmación solo false→true) (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: _(pendiente)_

## ISSUE-027 [MINOR] [OPEN] database.md:69: fleet_app puede insertar una lectura con id explícito (identidad BY DEFAULT); un id máximo bloquea las lecturas de la unidad; conceder INSERT por columnas sin id o rechazarlo, con prueba (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: _(pendiente)_

## ISSUE-028 [MINOR] [OPEN] backend.md:87 duplica database.md:40 (update_fields) y database.md:41 dice 'único miembro' donde la prueba dice 'único miembro directo'; dejar una sola versión y alinear la redacción (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: _(pendiente)_

## ISSUE-029 [MAJOR] [CLOSED] integrity.md:82-87 y README.md:221,230-242 copian texto de database.md (excepción SECURITY DEFINER, privilegios de fleet_odometer_writer, pruebas) en vez de enlazarlo; documentation-policy.md prohíbe duplicar; dejar solo lo propio del esquema y una única copia interna de privilegios (TASK-004)
- Detectado: 2026-11-25
- Origen: TASK-004
- Resolución: Verificado en 74af194 por code-reviewer (2026-11-25): texto de la regla sustituido por enlaces, una sola copia interna de privilegios (2026-11-25)

## ISSUE-030 [MINOR] [CLOSED] TASK-004 MINOR de revisión: 'solo inserción' mal usado para montajes y eventos de llantas (integrity.md:289, tables/04-tires.md:121); 'vale siempre' de current_odometer_km sin consulta de consistencia ni regla de servicio del alta (integrity.md:57,88); tables/05-inspections.md:203 y fichas <app>_alert_link sin enlace a integrity.md §5.1; README.md:227,233 excluye id del UPDATE por columnas; tables/02-vehicles.md:81 distance_source HUBODOMETER↔DERIVED sin anotar en DB-12; integrity.md:94 sin remitir a UnitOdometerChanged al anular (TASK-004)
- Detectado: 2026-11-25
- Origen: TASK-004
- Resolución: Verificado en 74af194 por code-reviewer (2026-11-25): los seis puntos cerrados (2026-11-25)

## ISSUE-031 [MINOR] [OPEN] database.md:36,46 dice 'todas salvo current_odometer_km' pero el diseño de TASK-004 excluye también id del UPDATE por columnas de vehicles_vehicle; nombrar id en la regla (próxima tarea que toque reglas de stack) (TASK-001)
- Detectado: 2026-11-25
- Origen: TASK-001
- Resolución: _(pendiente)_

## ISSUE-032 [MINOR] [CLOSED] README.md:230 de docs/database dice que excluir id del UPDATE por columnas 'no contradice la regla', pero database.md:36,46 dice 'todas salvo current_odometer_km'; redactar que difiere de la letra de la regla hasta resolver ISSUE-031 (TASK-004)
- Detectado: 2026-11-25
- Origen: TASK-004
- Resolución: Verificado en 7c25c69 por code-reviewer y software-architect (2026-11-25) (2026-11-25)

## ISSUE-033 [MAJOR] [CLOSED] integrity.md:95,202,263 y tables/12-coupling.md:118: anular la última lectura de un cabezal con enganche abierto puede dejar negativo el tramo del remolque (solo se protege la corrección a la baja) y anular una lectura referenciada por coupling_reading_id/uncoupling_reading_id no tiene regla; añadir regla de servicio de anulación con la unidad bloqueada (rechazar o exigir corregir el enganche antes), extender fila de §9, §13 y 12-coupling.md a 'corrección o anulación' y pedir prueba de servicio a backend-developer (TASK-004)
- Detectado: 2026-11-25
- Origen: TASK-004
- Resolución: Verificado en 7c25c69 por code-reviewer y software-architect (2026-11-25) (2026-11-25)

## ISSUE-034 [MINOR] [CLOSED] README.md:221 de docs/database repite la fila de privilegios de fleet_odometer_writer de database.md:41 palabra por palabra; enlazar la lista de la regla o declarar que la de la regla es la referencia y esta fila un índice para la prueba (TASK-004)
- Detectado: 2026-11-25
- Origen: TASK-004
- Resolución: Verificado en 7c25c69 por code-reviewer y software-architect (2026-11-25) (2026-11-25)

## ISSUE-035 [MINOR] [OPEN] tables/12-coupling.md:47 y 02-vehicles.md:124: los UNIQUE de coupling_reading_id, uncoupling_reading_id y odometer_reading_id son completos, no parciales; en una COUPLING_CORRECTION donde solo fallaban las fechas, el enganche correcto no puede reutilizar la lectura porque el anulado la sigue ocupando; decidir UNIQUE parcial WHERE voided_at IS NULL o exigir siempre una lectura nueva (TASK-004)
- Detectado: 2026-11-25
- Origen: TASK-004
- Resolución: _(pendiente)_

## ISSUE-036 [MINOR] [OPEN] TASK-004 MINOR de la 5.ª revisión: README.md:243 sin prueba de servicio nombrada para anulación de lecturas del cabezal (dos códigos y caso anular frente a enganchar); integrity.md:98 cita §10 donde el procedimiento está en §12.4 y 'con su propia lectura' no cubre enganche inexistente; integrity.md:206 nombrar las dos comprobaciones de la consulta; tables/12-coupling.md:63 el índice towing_open_idx también sirve la anulación; falta orden fijo de bloqueo cabezal→remolcada (frase en el diseño o regla de backend) (TASK-004)
- Detectado: 2026-11-25
- Origen: TASK-004
- Resolución: _(pendiente)_

## ISSUE-037 [MAJOR] [OPEN] Seguimiento de TASK-004 (docs/database/tables/07-assignments.md:112-141): la regla de licencia usa el PBV, pero el Reglamento art. 132 separa C y E por capacidad de carga (hasta 3,5 t / desde 3,6 t, con hueco entre ambas); decidir con el usuario (P7) y corregir en una tarea nueva de database-engineer; load_capacity_kg pasaría a obligatorio en unidades motorizadas. Fuente: informe de TASK-007
- Detectado: 2026-11-25
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-038 [MAJOR] [OPEN] Seguimiento de TASK-004 (docs/database/tables/10-documents.md:39 y docs/PROJECT.md:24): falta el Certificado de Operación Regular (COR, 2 años, obligatorio para unidades y remolcadas de 3,5 t o más de PBV, AM 028-2022 art. 11); el certificado precargado es el especial de un solo viaje; añadir al catálogo en una tarea nueva con aprobación del usuario. Fuente: informe de TASK-007
- Detectado: 2026-11-25
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-039 [MINOR] [OPEN] Seguimiento de TASK-004 por normativa (TASK-007): descripciones de C y E del catálogo de licencias (11-catalogs.md:139), configuraciones de la Tabla MTOP precargables (11-catalogs.md:80; '2D' de 7 t probablemente no aplica), matrícula de Quito como especie de 5 años más documento anual (10-documents.md:37), tope de 30 puntos frente a los 2 puntos extra del art. 98 (11-catalogs.md:172) y referencia a 'licencia E1' inexistente en docs/PROJECT.md:39
- Detectado: 2026-11-25
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-040 [MINOR] [OPEN] Seguimiento de TASK-007/TASK-002: DU-29 (TASK-002:91) dice 'E desde 3.501 kg' y deja hueco con decimales (dejar '> 3.500 kg'); TASK-002:1455 sigue diciendo que la tabla de correspondencias está abierta; PROJECT.md:21 no dice 'capacidad de carga' en C y E; atribuyen al art. 132 filas que vienen de la ficha de la ANT (volqueta y tractocamión, 'con o sin remolque'); faltan los A VERIFICAR de reformas al art. 132 después de 2017 y exámenes anuales de profesionales (DU-30)
- Detectado: 2026-11-25
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-041 [MINOR] [OPEN] Imprecisiones del informe de TASK-007 (software-architect): rango de artículos del SOAT 332-379 frente a 332-347 leído; COE tipo I 48-59 t frente a 48-60 t de la fuente; nombre del ministerio frente al título del enlace de prensa; 'más de 3,5 t' frente a 'igual o superior' del art. 11; 'volquetas no exentas' sin decir de qué (TASK-007)
- Detectado: 2026-11-25
- Origen: TASK-007
- Resolución: _(pendiente)_

## ISSUE-042 [MAJOR] [CLOSED] src/database/scripts/verify-roles.sql:20 se ejecuta como superusuario sin SET search_path; operadores sin calificar (<@ text[], oid = integer, oid = regrole) permiten a fleet_owner plantar operadores en public y escalar a superusuario (CVE-2018-1058); fijar SET search_path = pg_catalog, pg_temp al inicio y calificar o comparar en text (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: Corregido en la rama de TASK-008 (09f3de2/4fa40d7); confirmado por code-reviewer, security-engineer e integration-engineer sobre a5993dd (2026-11-27)

## ISSUE-043 [MINOR] [OPEN] TASK-008 MINOR de security-engineer: initdb sin search_path fijo al repetirse como superusuario; faltan log_transaction_sample_rate=0, log_min_duration_sample=-1 y password_encryption='scram-sha-256'; FLEET_TEST_PASSWORD no se exige distinta de owner y app; fleet_test se crea solo por existir la variable (exigir marca de desarrollo y fallar si existe fuera de desarrollo); template1 y postgres conservan CONNECT/TEMPORARY para PUBLIC (cambio de regla, aprobación del usuario); falta REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC en los privilegios por defecto; en producción usar FLEET_*_PASSWORD_FILE y documentar local trust de la imagen (TASK-009) (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-044 [MAJOR] [CLOSED] initdb: fleet_odometer_writer concedido a fleet_owner con INHERIT FALSE impide a fleet_owner actuar como dueño de la función SECURITY DEFINER (DROP FUNCTION de reverse_sql y REVOKE EXECUTE tras ALTER OWNER fallan o no hacen nada); quitar INHERIT FALSE como dice database.md; corregir README.md:26 y verify-roles.sql:205 (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: Corregido en la rama de TASK-008 (09f3de2/4fa40d7); confirmado por code-reviewer, security-engineer e integration-engineer sobre a5993dd (2026-11-27)

## ISSUE-045 [MAJOR] [CLOSED] 10-fleet-roles.sh:166: FLEET_OWNER_PASSWORD llega en claro al contenedor db contra database.md §1 e infra.md §1 ('solo migrate'); aceptar un verificador SCRAM ya calculado (FLEET_OWNER_PASSWORD_SCRAM) para que db solo vea el hash; TASK-009 debe generarlo (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: Corregido en la rama de TASK-008 (09f3de2/4fa40d7); confirmado por code-reviewer, security-engineer e integration-engineer sobre a5993dd (2026-11-27)

## ISSUE-046 [MAJOR] [CLOSED] 10-fleet-roles.sh:159 y 03-app-database-acl.sql:20: con POSTGRES_DB sin definir o igual a postgres, REVOKE ALL FROM PUBLIC quita CONNECT a la base de mantenimiento y fleet_test no puede crear test_*; rechazar postgres, template0 y template1 como base de la aplicación y exigir POSTGRES_DB explícito (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: Corregido en la rama de TASK-008 (09f3de2/4fa40d7); confirmado por code-reviewer, security-engineer e integration-engineer sobre a5993dd (2026-11-27)

## ISSUE-047 [MINOR] [OPEN] TASK-008 MINOR de code-reviewer: validar FLEET_TEST_PASSWORD antes de aplicar 01; role_exists dentro de if oculta fallos de psql; listas esperadas repetidas tres veces en verify-roles.sql (DRY); comparación frágil de proconfig; comprobar admin_option en pertenencias; verify-roles.sql comprueba cosas de la Fase 3 que solapan con la futura prueba de integración; test_* no reproduce CONNECT/TEMPORARY de producción (anotar en docs/database §9.5) (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-048 [MINOR] [CLOSED] TASK-008 MINOR de test-analyst: 10-fleet-roles.sh:236,240 un FLEET_TEST_PASSWORD_FILE vacío trata el rol de pruebas como no definido sin avisar (app y owner sí fallan); 10-fleet-roles.sh:93 un CR final en _FILE (archivo editado en Windows) queda dentro de la contraseña de app/test sin aviso; decisión: ambos deben fallar (fallar pronto) (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: Corregido en 4fa40d7 con pruebas en tests/database/initdb/test_review_regressions.sh; confirmado por code-reviewer y security-engineer sobre a5993dd (2026-11-27)

## ISSUE-049 [MINOR] [OPEN] Para TASK-009 (de test-analyst en TASK-008, escenario I-10): si initdb aborta, la imagen postgres deja el volumen inicializado y no repite initdb; db podría arrancar sin roles fleet_* y con permisos por defecto; usar verify-roles.sh como healthcheck o puerta de arranque de backend/migrate (TASK-009)
- Detectado: 2026-11-25
- Origen: TASK-009
- Resolución: _(pendiente)_

## ISSUE-050 [MAJOR] [CLOSED] src/database/scripts/verify-roles.sh:101-102 (con 72-82): en --compose sin POSTGRES_DB en db el exit 2 interno se convierte en status=1, la pasada de template1 se ejecuta igual y sale 1/FAIL; CA-13 exige 2 sin consultar nada; comprobar POSTGRES_DB antes de las dos pasadas o propagar el 2 (I-24) (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: Corregido en la rama de TASK-008 (09f3de2/4fa40d7); confirmado por code-reviewer, security-engineer e integration-engineer sobre a5993dd (2026-11-27)

## ISSUE-051 [MINOR] [OPEN] TASK-008 MINOR de integration-engineer: verify-roles.sh:47-53 --compose con --database ignora --database sin avisar; CA-2 debe precisar que solo fleet_owner conserva el hash idéntico al repetir (app y test reciben sal nueva: se comprueba que la contraseña sigue valiendo); src/database/README.md:72 documentar que repetir con compose exec depende de local trust de la imagen (TASK-009) (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-052 [MINOR] [CLOSED] src/database/initdb/10-fleet-roles.sh:234: read_secret descarta los saltos de línea finales de FLEET_OWNER_PASSWORD_SCRAM pasado por variable y lo acepta; CA-3c/E-13 piden rechazarlo (decisión: rechazar) (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: Corregido en 4fa40d7 con pruebas en tests/database/initdb/test_review_regressions.sh; confirmado por code-reviewer y security-engineer sobre a5993dd (2026-11-27)

## ISSUE-053 [MINOR] [CLOSED] TASK-008 MINOR de test-analyst: 10-fleet-roles.sh:93 read_secret descarta todos los saltos de línea finales de un _FILE (sin decidir si se admite más de uno) y 10-fleet-roles.sh:235-236 FLEET_APP_PASSWORD/FLEET_TEST_PASSWORD por variable con salto final se aceptan recortadas (mismo patrón que ISSUE-052); propuesta del technical-lead: _FILE admite un solo salto final y las variables ninguno; pendiente de añadir a CA-3 y corregir (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: Corregido en 4fa40d7 con pruebas en tests/database/initdb/test_review_regressions.sh; confirmado por code-reviewer y security-engineer sobre a5993dd (2026-11-27)

## ISSUE-054 [MAJOR] [OPEN] Seguimiento de TASK-013 (ADR-002, backend en Rust): docs/database/README.md:17-99,153-252 y docs/database/tables/01-users.md:6-69 dependen de django.contrib.auth (auth_group, auth_permission, django_session), FK diferibles, cascada emulada por Django y BigAutoField/TextChoices; rehacer con rol como columna con CHECK, users_session, users_login_throttle, core_job y core_periodic_task antes de la Fase 3 → database-engineer en una tarea nueva
- Detectado: 2026-11-27
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-055 [MINOR] [OPEN] Seguimiento de TASK-013: docs/ROADMAP.md:24,28 dice 'configurar Django' en la Fase 2; alinear con ADR-002 → project-manager
- Detectado: 2026-11-27
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-056 [MINOR] [OPEN] Seguimiento de TASK-013: TASK-009, TASK-010 y TASK-012 citan Redis, Django, DRF y Celery; replantear según ADR-002 §Impacto, decidir el orden TASK-009/TASK-010 (la imagen del backend necesita el workspace) y añadir database-engineer a TASK-010 para la primera migración (_sqlx_migrations) → technical-lead tras aprobar ADR-002
- Detectado: 2026-11-27
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-057 [MINOR] [OPEN] Seguimiento de TASK-013: docs/api/openapi.yaml debe fijar cómo recibe la SPA el token CSRF (cabecera X-CSRF-Token) cuando defina la autenticación → api-architect
- Detectado: 2026-11-27
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-058 [MAJOR] [OPEN] Seguimiento de TASK-013 (amplía ISSUE-055): docs/ROADMAP.md:27 Fase 2 cita 'ADR-001 (stack y versiones; Celery/Redis u otra opción para tareas programadas)'; pasar a ADR-002 y cola en PostgreSQL → project-manager tras aprobar ADR-002
- Detectado: 2026-11-27
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-059 [MAJOR] [OPEN] Seguimiento de TASK-013 (amplía ISSUE-054): docs/database/README.md:17,19,45,67-81,93,97, tables/01,03,04,05,06,08,10,12, integrity.md, er-model.md y open-questions.md dependen de Django (columna 'App Django', migraciones de Django, BigAutoField, TextChoices/IntegerChoices, USE_TZ/TIME_ZONE, db_default, auth_*, FK diferibles 'como las crea Django'); faltan core_job, core_periodic_task, users_session y users_login_throttle → database-engineer en una tarea nueva antes de la Fase 3
- Detectado: 2026-11-27
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-060 [MINOR] [OPEN] Seguimiento de TASK-013: docs/SPEC_ORIGINAL.md:26-28,55,479,554 pide Python/Django/DRF/Celery; añadir solo una nota inicial de que ADR-002 reemplaza el backend, sin editar el contenido original → documentation-engineer con aprobación del usuario
- Detectado: 2026-11-27
- Origen: general
- Resolución: _(pendiente)_

## ISSUE-061 [MINOR] [OPEN] src/database/initdb/sql/04-schema-privileges.sql:30: los privilegios por defecto darán a fleet_app SELECT/INSERT/UPDATE en _sqlx_migrations; la primera migración (TASK-010) debe revocar INSERT y UPDATE (o ALL) y verify-roles o la prueba de privilegios comprobarlo → database-engineer (TASK-008)
- Detectado: 2026-11-27
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-062 [MINOR] [OPEN] src/database/initdb/sql/04-schema-privileges.sql:14: al repetir initdb, si falta btree_gist, CREATE EXTENSION corre como superusuario sobre un public de fleet_owner; fallar con mensaje claro en vez de crearla → database-engineer (TASK-008)
- Detectado: 2026-11-27
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-063 [MAJOR] [CLOSED] docs/DECISIONS.md:132,141,186 y backend.md:54,57: chrono y chrono-tz están declarados sin mantenimiento en RustSec (RUSTSEC-2026-0543 y RUSTSEC-2026-0555, 2026-09-14), contra security-policy y haciendo fallar cargo deny desde el primer día; sustituir por jiff 1.0.x + jiff-sqlx o time >= 0.3.55 con solución para America/Guayaquil (A06) (TASK-013)
- Detectado: 2026-11-27
- Origen: TASK-013
- Resolución: 7a3c2d2 y cd4e2a0: confirmado por security-engineer en su 2.ª revisión (2026-11-30)

## ISSUE-064 [MAJOR] [CLOSED] backend.md:34,144-145,155: Argon2id (m=19 MiB) en spawn_blocking sin límite de concurrencia ni comprobación previa del límite de intentos permite agotar la memoria de backend con inicios de sesión en paralelo (igual con decodificación de imágenes); fijar reserva del intento antes del hash, semáforos tokio configurables con 503/429 y comprobación en fleet check-config (A04, ASVS V2.2.1) (TASK-013)
- Detectado: 2026-11-27
- Origen: TASK-013
- Resolución: 7a3c2d2 y cd4e2a0: confirmado por security-engineer en su 2.ª revisión (2026-11-30)

## ISSUE-065 [MAJOR] [CLOSED] testing.md:35 y backend.md:135-145: la excepción de sesión y CSRF propios no exige las pruebas que la compensan; añadir lista obligatoria (rotación al iniciar sesión, cierre con cookie caducada, revocación al cambiar contraseña/rol/desactivar, caducidades con FixedClock, atributos __Host-, token nunca en claro, CSRF 403 con Origin null/same-site/sin cabeceras incluido login, límite de intentos por IP y usuario que falla cerrado, hash fijo para usuario inexistente) (A07, ASVS V3) (TASK-013)
- Detectado: 2026-11-27
- Origen: TASK-013
- Resolución: 7a3c2d2 y cd4e2a0: confirmado por security-engineer en su 2.ª revisión (2026-11-30)

## ISSUE-066 [MINOR] [CLOSED] TASK-013 MINOR de security-engineer: carrera en el límite de intentos (reservar atómicamente con ON CONFLICT y contar por nombre normalizado exista o no); contraseña sin longitud máxima, sin needs_rehash ni contraseña actual para cambiarla; caducidades sin máximo en check-config (propuesta 30 min/12 h, decisión del usuario) y logout sin Set-Cookie caducado; Cache-Control: no-store en /api/; quitar hex 0.4.3; tokio mínimo 1.54.1 (RUSTSEC-2026-0384); deny.toml con yanked=deny, unmaintained como error e ignore con ISSUE; lints clippy indexing_slicing y cast_possible_truncation; endurecer contenedores (read_only, cap_drop ALL, no-new-privileges); bootstrap-admin solo si no hay ADS activo; fleet migrate solo hacia arriba y revertir en producción es destructivo (R3) → software-architect (TASK-013)
- Detectado: 2026-11-27
- Origen: TASK-013
- Resolución: 7a3c2d2 y cd4e2a0: confirmado por security-engineer en su 2.ª revisión (2026-11-30)

## ISSUE-067 [MAJOR] [CLOSED] backend.md:39-40 e infra.md:37: fleet check-config aplica reglas de producción (FLEET_PUBLIC_ORIGIN https://) y security_scan debe pasar en desarrollo sin TLS; o falla siempre o el origen https:// rompe el CSRF de desarrollo; definir con qué valores se ejecuta check-config en security_scan o TLS en el proxy de desarrollo (TASK-013)
- Detectado: 2026-11-27
- Origen: TASK-013
- Resolución: 7a3c2d2: perfiles production/development de check-config con --expect-env; confirmado por code-reviewer (2026-11-30)

## ISSUE-068 [MAJOR] [CLOSED] docs/DECISIONS.md:213-216 (ADR-002 Impacto): lo dicho sobre TASK-008 está desactualizado (las líneas citadas ya no mencionan Django) y omite sus suites de shell tests/database/ y tests/integration/database/, que ningún comando nuevo (cargo nextest, integration-tests en imagen Rust) ejecuta y que chocan con la estructura de fleet-tests de testing.md §2; decidir dónde viven y cómo entran en test_unit/test_integration (TASK-013)
- Detectado: 2026-11-27
- Origen: TASK-013
- Resolución: 7a3c2d2 y cd4e2a0: suites de shell de TASK-008 en tests/database/ como primer paso de test_unit/test_integration; impacto reescrito; confirmado por code-reviewer (2026-11-30)

## ISSUE-069 [MINOR] [CLOSED] TASK-013 MINOR de code-reviewer: ARCHITECTURE.md:108 test-support depende de server por run_pending_jobs; testing.md:33 DROP DATABASE en Drop choca con la prohibición de block_on; backend.md:159 y ARCHITECTURE.md:138,439 firmas de 4 parámetros (usar objeto de entrada); infra.md:45 backend→db sin TLS no justificado frente a security-policy; testing.md:66 cómo añaden dependencias qa-automation y database-engineer; backend.md:24 allow-unwrap-in-tests no cubre fleet-test-support ni support/; backend.md:125 la prueba de arquitectura no tiene montado ARCHITECTURE.md; backend.md:74 fleet healthcheck sin cliente HTTP de producción → software-architect (TASK-013)
- Detectado: 2026-11-27
- Origen: TASK-013
- Resolución: 7a3c2d2: los 8 puntos confirmados por code-reviewer (2026-11-30)

## ISSUE-070 [MINOR] [CLOSED] TASK-013 MINOR de documentation-engineer: residuos de Django/pytest/ruff en database.md, backend.md e infra.md; ARCHITECTURE.md:234,420 'puerto' frente a enum en NotificationChannel; ARCHITECTURE.md:495 comparación histórica con Django en texto normativo; DECISIONS.md:110,205 referencias a 'rama de TASK-013'; DECISIONS.md:106 lista de roles sin fleet_test; ADR-001 sin marca de reemplazo parcial (se añade al aprobar ADR-002) → software-architect (TASK-013)
- Detectado: 2026-11-27
- Origen: TASK-013
- Resolución: 7a3c2d2 y cd4e2a0: confirmado por documentation-engineer; la marca de reemplazo parcial de ADR-001 se añade al aceptar ADR-002 (2026-11-30)

## ISSUE-071 [MINOR] [OPEN] TASK-008 MINOR de software-architect y documentation-engineer: verify-roles.sql:403-409 exige SELECT e INSERT de fleet_app en todas las tablas de public y chocará con _sqlx_migrations solo SELECT (ver ISSUE-061); src/database/README.md:17 cita src/database/tests/test_review_regressions.sh, movida a tests/database/initdb/ en 799a76a; README.md:76 describe el montaje en /docker-entrypoint-initdb.d como hecho (pendiente de TASK-009); 04-schema-privileges.sql:11-13 CREATE EXTENSION IF NOT EXISTS como fleet_owner sin prueba (añadir a I-13 o I-20, integration-engineer); texto Django residual (RunSQL/reverse_sql, BtreeGistExtension(), scheduler) en README.md:31,40,44,52, 10-fleet-roles.sh:23, 01-roles.sql:59,74 y test_static_sql.sh:64, a cambiar al aceptarse ADR-002 → database-engineer (TASK-008)
- Detectado: 2026-11-27
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-072 [MINOR] [OPEN] TASK-008 MINOR de integration-engineer: POSTGRES_DB y POSTGRES_USER deben llegar a db como variables normales (docker compose exec no resuelve POSTGRES_*_FILE; con _FILE --compose da un 2 engañoso o usa postgres como superusuario); documentarlo en README y cabecera de verify-roles.sh y declararlo así en TASK-009; verify-roles.sh:78 docker compose exec -T sin < /dev/null consume el stdin del llamador; sin pila levantada la comprobación previa sale 1 como un FAIL y un healthcheck no distingue db inaccesible de privilegios mal (decidir código propio); con ADR-002 el soporte de pruebas debe crear test_* como fleet_test desde postgres, no con #[sqlx::test] (_sqlx_test_*) → database-engineer / devops-engineer (TASK-009) / backend-developer (TASK-010) (TASK-008)
- Detectado: 2026-11-27
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-073 [MAJOR] [OPEN] src/database/README.md:17: la fila apunta a tests/test_review_regressions.sh y da el comando bash src/database/tests/test_review_regressions.sh, que no existe desde 799a76a (la prueba está en tests/database/initdb/ y se ejecuta con tests/database/run.sh); documentation-policy exige ejemplos que funcionen → database-engineer (TASK-008)
- Detectado: 2026-11-27
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-074 [MINOR] [OPEN] TASK-008 MINOR de code-reviewer: test_validation.sh:121-123,193-195 printf muerto y roto hacia cr_probe; verify-roles.sh:80,84 ramas de error de require_compose_app_database sin prueba (qa-automation); verify-roles.sh:97-105 comprobación de POSTGRES_DB redundante cuyo 2 se convierte en 1; 10-fleet-roles.sh:180 el mensaje de CR final habla de archivo CRLF también cuando llega por variable (database-engineer) (TASK-008)
- Detectado: 2026-11-27
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-075 [MAJOR] [CLOSED] .claude/rules/stack/testing.md:87 (con testing.md:39, backend.md:110,145, ARCHITECTURE.md:110): los constructores fleet_test_support::fixtures por entidad crean datos a través del servicio, pero fleet-test-support solo puede depender de fleet-core y la prueba de arquitectura lo hace cumplir; mover los constructores de entidad a cada módulo (feature test-fixtures) o a fleet-tests → software-architect (TASK-013)
- Detectado: 2026-11-30
- Origen: TASK-013
- Resolución: a608907: constructores en crates/<módulo>/src/fixtures.rs tras la feature test-fixtures; confirmado por code-reviewer (3.ª revisión) (2026-11-30)

## ISSUE-076 [MINOR] [CLOSED] TASK-013 MINOR de code-reviewer (2.ª revisión): testing.md:33 Drop de TestDb escribe en stderr con print_stderr en deny y fuera del allow de crates de prueba (backend.md:25); testing.md:30 y database.md:50 test_<uuid> frente a test_<segundos>_<uuid> del barrido, sin decir qué pasa con test_build_* y test_ci; testing.md:77 FLEET_IT_POSTGRES_IMAGE sin mecanismo para llegar al comando; infra.md:35 ejemplo check-config sin --expect-env y backend.md:53 no dice si es obligatoria; DECISIONS.md:195 argumento contra tower-sessions basado en chrono obsoleto → software-architect (TASK-013)
- Detectado: 2026-11-30
- Origen: TASK-013
- Resolución: a608907 y bf5fc1e: los 5 puntos confirmados por code-reviewer (3.ª revisión) (2026-11-30)

## ISSUE-077 [MINOR] [CLOSED] TASK-013 MINOR de security-engineer (2.ª revisión): backend.md:173-174 si run_limited devuelve Unavailable (503) el intento reservado no se devuelve, y saturar Argon2 lleva a usuarios legítimos al bloqueo; descontarlo de ambos contadores y añadir la prueba a testing.md:98. backend.md:51 y :187 el presupuesto de memoria de imágenes (FLEET_IMAGE_MAX_ALLOC_MIB × permisos) no cuenta rotación, recodificación ni bytes del archivo; aplicar un factor con nombre (p. ej. IMAGE_WORK_MEMORY_FACTOR = 3) → software-architect (TASK-013)
- Detectado: 2026-11-30
- Origen: TASK-013
- Resolución: a608907 y bf5fc1e: confirmado por security-engineer en su 3.ª revisión (2026-11-30)

## ISSUE-078 [MINOR] [OPEN] tests/integration/database/lib/harness.sh:15 (rama de TASK-008): si FLEET_IT_POSTGRES_IMAGE no está definida debe tomar la imagen de db con 'docker compose -f compose.yaml config --images db' cuando exista compose.yaml y fallar si no la obtiene (testing.md:83 de ADR-002) → integration-engineer en TASK-009 (TASK-009)
- Detectado: 2026-11-30
- Origen: TASK-009
- Resolución: _(pendiente)_

## ISSUE-079 [MINOR] [CLOSED] MINOR de security-engineer (3.ª revisión de TASK-013), corregir en las reglas antes de TASK-010: (1) backend.md:101,150 fijar resolver = "3" en el workspace y comprobar con cargo tree que test-fixtures no llega al binario fleet; vigilar [features], [workspace.dependencies] y [target.*]; (2) backend.md:51 presupuesto de memoria en KiB u64 con checked_mul/div_ceil y máximo de permisos; (3) testing.md:35,95 conexión explícita de fleet_owner para los constructores, nunca SET ROLE sobre el pool de fleet_app; (4) backend.md:52-53 fijar el orden de liberación de búferes de imagen y medir el peor caso (PNG incompresible con rotación de 90°) en la Fase 8 → software-architect (TASK-013)
- Detectado: 2026-11-30
- Origen: TASK-013
- Resolución: 0e620db y 5c887e1: los 4 puntos confirmados por security-engineer (4.ª revisión) (2026-11-30)

## ISSUE-080 [MINOR] [CLOSED] MINOR de code-reviewer (3.ª revisión de TASK-013): (1) testing.md:94-95 y backend.md:150 test-fixtures = [] frente a constructores que usan los de un módulo inferior: permitir test-fixtures = ["<dep directa>/test-fixtures"] o exigir las dev-dependencies inferiores, y aclarar la redacción de :150; (2) testing.md:35 y :95 cómo reciben los constructores el pool de fleet_owner (coincide con ISSUE-079 punto 3); (3) testing.md:37 barrido con nextest (un proceso por prueba): DROP DATABASE IF EXISTS ... WITH (FORCE), qué hacer si el barrido falla y tokio::sync::OnceCell en lugar de OnceLock sin block_on; (4) backend.md:51-52 KiB/1024 redondea a la baja, liberar el original y los bytes del archivo o justificar el factor 3, y dar nombre a la variable del tamaño máximo de subida de imagen (valor pendiente de P18) → software-architect (TASK-013)
- Detectado: 2026-11-30
- Origen: TASK-013
- Resolución: 0e620db y 5c887e1: los 4 puntos confirmados por code-reviewer (4.ª revisión) (2026-11-30)

## ISSUE-081 [MINOR] [OPEN] MINOR de security-engineer (4.ª revisión de TASK-013), para TASK-010 y la tarea de fotos: (1) backend.md:257 check-release-features.sh puede dar PASS en falso con 'cargo tree | grep -q' dentro de if; capturar la salida en una orden aparte, comprobar que contiene fleet-server y luego grep; (2) testing.md:40 la consulta del barrido depende del orden de evaluación del WHERE (substr(...)::bigint antes de la regex): protegerla con CASE o una CTE MATERIALIZED, o calcular la edad en Rust; (3) backend.md:60,209 limpiar los dos temporales de subida y recodificación en toda salida con error (guardián Drop), con pruebas, y barrido periódico de temporales antiguos en media; notas: referencia en backend.md:92 a la excepción AssertSqlSafe y errores sin URL de conexión → software-architect (regla) / backend-developer (TASK-010)
- Detectado: 2026-11-30
- Origen: TASK-010
- Resolución: _(pendiente)_

## ISSUE-082 [MINOR] [OPEN] MINOR de code-reviewer (4.ª revisión de TASK-013), corregir en las reglas antes de TASK-010 junto con ISSUE-081: (1) testing.md:81 src/bin/sweep_test_databases.rs frente a --bin sweep-test-databases de :40 (renombrar o [[bin]]); (2) testing.md:39 la excepción AssertSqlSafe debe cubrir también CREATE DATABASE de TestDb::new(), citarse en backend.md:92 y comprobar el formato con código propio sin la crate regex; (3) testing.md:40 orden de evaluación del WHERE del barrido (= ISSUE-081.2); (4) backend.md:257 pipefail en check-release-features.sh (= ISSUE-081.1); (5) backend.md:60 frente a :209-210 sha256 y tamaño sobre el archivo recodificado que se guarda y borrado del temporal de subida (también en error) → software-architect (TASK-010)
- Detectado: 2026-11-30
- Origen: TASK-010
- Resolución: _(pendiente)_
