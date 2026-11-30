<!-- capturado por capture-report.sh · 2026-11-25 19:17:46 · evento=PostToolUse · agent_id=aa8bc6b7d0efc0c77 -->
TASK-008 tiene ya criterios de aceptación y escenarios de prueba. Cada criterio puede fallar y cubre todos los requisitos. Solo he editado el cuerpo de `TASK-008.md`; el frontmatter, el Historial y el resto de secciones no se han tocado. No he ejecutado nada.

**Criterios (CA-1 a CA-15)**
- Mantengo los ID CA-1 a CA-8, reescritos en Dado/Cuando/Entonces, con tipo de prueba y marca [SEG] cuando tocan seguridad.
- **CA-3, reescrito por ISSUE-045:**
  - el script falla si llega `FLEET_OWNER_PASSWORD` o su `_FILE`;
  - valida el formato del verificador `SCRAM-SHA-256$iter:sal$StoredKey:ServerKey`: al menos 4096 iteraciones, sal no vacía, claves de 43+1 caracteres, y falla con `\r` o espacios;
  - límites aceptados: 4096 exactas, ceros a la izquierda y salto de línea final en `_FILE`;
  - mantiene las reglas de app y test: mínimo 16 caracteres, no aceptar algo con forma de hash, y test distinta de app;
  - la longitud mínima de la contraseña de owner y que sea distinta de las otras pasan a TASK-009.
- **CA-4** añade el rechazo de `POSTGRES_DB` igual a `POSTGRES_USER` y de `POSTGRES_DB` vacía.
- **Criterios nuevos:**
  - CA-9: un fallo de psql en cualquier paso, incluida la consulta de existencia de `fleet_test` o una respuesta que no sea t/f, detiene el script;
  - CA-10: el rol de pruebas;
  - CA-11: orden y destino de las llamadas a psql, incluido `template1`, `PGHOST` vacío y el nombre de la base sin partir;
  - CA-12: carga con `source`;
  - CA-13: `verify-roles.sh` también sabe fallar (códigos 2 y 1, y 12 mutaciones que debe detectar);
  - CA-14: cómo se guardan las credenciales (el verificador tal cual, SCRAM aunque el servidor use md5, y vuelta atrás si PostgreSQL no lo reconoce);
  - CA-15: lo de la Fase 3 queda fuera.

**Escenarios (`## Escenarios de prueba`)**
- **Shell y estáticos, E-01 a E-79** (para qa-automation, ejecutables ya con psql y docker falsos): incluyen las regresiones de ISSUE-047 (E-23, E-61) y la búsqueda de que `verify-roles.sql` solo lee y fija `search_path` (E-78).
- **Integración, I-01 a I-24** (para integration-engineer, necesitan `postgres:18` real): incluyen las regresiones de ISSUE-044 (I-12) y de ISSUE-042 (I-18, operadores plantados por `fleet_owner`), los logs y `pg_stat_statements` sin credenciales (I-19) y la recuperación tras un fallo a medias (I-22).
- Incluye los datos de prueba (centinelas y verificador generados al ejecutar, nunca como literales versionados), qué debe registrar el psql falso y la lista de catálogos de la instantánea.
- La concurrencia queda fuera de alcance y lo dejo justificado en la tarea.

**Decisiones para ti**
- Todos los comandos de evidencia (`test_unit`, `test_integration`) necesitan Docker, así que las pruebas shell no pueden registrarse con `evidence.sh` en esta máquina. Hay que decidir con qué criterio cuentan.
- Riesgo mayor que el declarado (I-10): si initdb aborta, la imagen oficial deja el volumen inicializado y, que yo sepa, no repite initdb al reiniciar. El contenedor `db` podría arrancar sin roles `fleet_*` y con los permisos por defecto. Es de TASK-009: que `verify-roles.sh` sea la comprobación de salud o una puerta para arrancar la aplicación.

## INFORME
TASK-ID: TASK-008
Agente: test-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: NINGUNO (solo la sección de criterios de aceptación y la de escenarios de la tarea)
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-008.md (secciones `## Criterios de aceptación` y `## Escenarios de prueba`, nueva)
Comandos ejecutados:
- ninguno (análisis estático del worktree en HEAD 09f3de2 y de los informes de database-engineer, code-reviewer y security-engineer)
Hallazgos:
- [MINOR] project-management/tasks/TASK-008.md §Requisitos — los requisitos no tienen ID RF/RN. Uso etiquetas de trazabilidad (O, R1, R2, R3a-c) sin cambiar el texto → requirements-analyst
- [MINOR] src/database/initdb/10-fleet-roles.sh:236,240 — si `FLEET_TEST_PASSWORD_FILE` apunta a un archivo vacío, el rol de pruebas se trata como no definido y el script sigue sin avisar; con app y owner, un archivo vacío hace fallar el script. Hay que decidir si debe fallar; no hay criterio hasta entonces → technical-lead / database-engineer
- [MINOR] src/database/initdb/10-fleet-roles.sh:93 — con `_FILE`, solo se descarta el salto de línea final; un CR final de un archivo editado en Windows se queda en la contraseña de app o test sin aviso (en el verificador, el script sí falla: E-16). Hay que decidir si se rechaza o se recorta → technical-lead / database-engineer (y devops-engineer en TASK-009)
- [MINOR] (TASK-009) — si initdb falla, el volumen puede quedar inicializado sin roles y el siguiente arranque no repite initdb (I-10). Proponer `verify-roles.sh` como comprobación de salud o puerta → technical-lead / devops-engineer
Pendientes:
- Decidir con qué criterio de evidencia se registran las pruebas shell sin Docker → technical-lead
- Ejecutar I-01 a I-24 en un equipo con Docker cuando exista la infraestructura de TASK-009 → integration-engineer
- Fuente única entre las comprobaciones de Fase 3 de `verify-roles.sql` y la futura prueba de integración de privilegios (ISSUE-047) → technical-lead / integration-engineer
- Implementar E-01 a E-79 en tests/ → qa-automation
