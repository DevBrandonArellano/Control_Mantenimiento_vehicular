<!-- capturado por capture-report.sh · 2026-11-27 19:20:27 · evento=PostToolUse · agent_id=a87019da3a561564e -->
## INFORME
TASK-ID: TASK-008
Agente: qa-automation
Veredicto: APROBADO
Estado solicitado: ninguno (test_unit, test_integration y security_scan figuran EXEMPT en evidence.sh status; no se ejecutó evidence.sh run porque esos comandos necesitan Docker)
Impacto documental: NINGUNO
Archivos tocados (commit 799a76a, worktree TASK-008):
- tests/database/initdb/test_validation.sh (quitado PENDING="ISSUE-048", los 2 XPASS pasan a casos normales; E-16 y E-ISSUE048-b/c usan file_keeps_cr)
- tests/database/lib.sh (eliminado cr_preserved_by_file_read; añadidos has_cr y file_keeps_cr, que solo comprueban que el sistema de archivos guarda el CR)
- tests/database/initdb/test_review_regressions.sh (nuevo; parte initdb de los 94 casos de database-engineer: ISSUE-048/052/053, E-28, E-29, E-30)
- tests/database/scripts/test_verify_compose.sh (nuevo; parte verify-roles: ISSUE-050 y E-72b/ISSUE-051)
- src/database/tests/test_review_regressions.sh (borrado con git rm; ya no hay duplicado)
Comandos ejecutados:
- `bash tests/database/run.sh` (dos ejecuciones completas tras el commit y antes de él) → PASS, código 0. Último resumen: aprobados=486 fallidos=0 XFAIL=0 XPASS=0 omitidos=2 archivos_rotos=0
- `bash scripts/evidence.sh status TASK-008` → test_unit, test_integration y security_scan EXEMPT; lint PENDING; documentation PASS

Totales de la suite (penúltima ejecución completa, 479 aprobados): test_calls 106, test_review_regressions 64, test_validation 204, test_verify_compose 30, test_verify_roles 49, test_static_sql 26. En la última ejecución, la suite subió a 486 porque E-16 y E-ISSUE048-b/c ya se ejecutan en Git Bash (antes se omitían). Omitidos restantes, 2 por entorno:
- E-26: archivo sin permiso de lectura. No es comprobable en Git Bash/Windows.
- E-79: secret-scan. Necesita Docker y lo cubre security_scan.

Cobertura:
- Todos los CA/E aplicables sin Docker tienen caso.
- CA-13 se prueba con la interpretación del technical-lead (0 llamadas a psql y un solo `docker compose exec` para leer POSTGRES_DB). Cubierto por ISSUE-050 con y sin `--expect-test-role`, sin POSTGRES_DB en db (código 2, sin pasada de template1) y con POSTGRES_DB (2 pasadas de psql). Todo en test_verify_compose.sh.
- E-72b (`--compose` junto con `--database`, 4 combinaciones) devuelve código 2 con 0 llamadas a psql y a docker.
- Nota de Git Bash: los finales de línea se construyen con printf, no dentro de asignaciones de array.
- Los casos I-* que necesitan PostgreSQL real siguen pendientes de un equipo con Docker (exentos por el usuario). No hay verificación contra un servidor real de initdb, de los permisos/GRANT ni de las extensiones.

Hallazgos:
- Ninguno. No encontré defectos de producto y no toqué src/database/initdb ni src/database/scripts.
- [MINOR] project-management/evidence: el informe de qa-automation figura CAMBIOS y el criterio lint PENDING. El primero se actualiza con este informe y el segundo depende de la configuración de lint. → technical-lead

Pendientes:
- Ejecutar los I-* en un equipo con Docker.
- El technical-lead debe capturar este informe para que cambie el estado de qa-automation, y evaluar el criterio lint (PENDING).
