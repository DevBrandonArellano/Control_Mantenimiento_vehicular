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

## ISSUE-042 [MAJOR] [OPEN] src/database/scripts/verify-roles.sql:20 se ejecuta como superusuario sin SET search_path; operadores sin calificar (<@ text[], oid = integer, oid = regrole) permiten a fleet_owner plantar operadores en public y escalar a superusuario (CVE-2018-1058); fijar SET search_path = pg_catalog, pg_temp al inicio y calificar o comparar en text (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-043 [MINOR] [OPEN] TASK-008 MINOR de security-engineer: initdb sin search_path fijo al repetirse como superusuario; faltan log_transaction_sample_rate=0, log_min_duration_sample=-1 y password_encryption='scram-sha-256'; FLEET_TEST_PASSWORD no se exige distinta de owner y app; fleet_test se crea solo por existir la variable (exigir marca de desarrollo y fallar si existe fuera de desarrollo); template1 y postgres conservan CONNECT/TEMPORARY para PUBLIC (cambio de regla, aprobación del usuario); falta REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC en los privilegios por defecto; en producción usar FLEET_*_PASSWORD_FILE y documentar local trust de la imagen (TASK-009) (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-044 [MAJOR] [OPEN] initdb: fleet_odometer_writer concedido a fleet_owner con INHERIT FALSE impide a fleet_owner actuar como dueño de la función SECURITY DEFINER (DROP FUNCTION de reverse_sql y REVOKE EXECUTE tras ALTER OWNER fallan o no hacen nada); quitar INHERIT FALSE como dice database.md; corregir README.md:26 y verify-roles.sql:205 (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-045 [MAJOR] [OPEN] 10-fleet-roles.sh:166: FLEET_OWNER_PASSWORD llega en claro al contenedor db contra database.md §1 e infra.md §1 ('solo migrate'); aceptar un verificador SCRAM ya calculado (FLEET_OWNER_PASSWORD_SCRAM) para que db solo vea el hash; TASK-009 debe generarlo (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-046 [MAJOR] [OPEN] 10-fleet-roles.sh:159 y 03-app-database-acl.sql:20: con POSTGRES_DB sin definir o igual a postgres, REVOKE ALL FROM PUBLIC quita CONNECT a la base de mantenimiento y fleet_test no puede crear test_*; rechazar postgres, template0 y template1 como base de la aplicación y exigir POSTGRES_DB explícito (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: _(pendiente)_

## ISSUE-047 [MINOR] [OPEN] TASK-008 MINOR de code-reviewer: validar FLEET_TEST_PASSWORD antes de aplicar 01; role_exists dentro de if oculta fallos de psql; listas esperadas repetidas tres veces en verify-roles.sql (DRY); comparación frágil de proconfig; comprobar admin_option en pertenencias; verify-roles.sql comprueba cosas de la Fase 3 que solapan con la futura prueba de integración; test_* no reproduce CONNECT/TEMPORARY de producción (anotar en docs/database §9.5) (TASK-008)
- Detectado: 2026-11-25
- Origen: TASK-008
- Resolución: _(pendiente)_
