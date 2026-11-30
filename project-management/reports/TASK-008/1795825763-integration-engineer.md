<!-- capturado por capture-report.sh · 2026-11-27 19:29:23 · evento=PostToolUse · agent_id=ad1598ab16af42c2d -->
La corrección de ISSUE-050 encaja con I-24 y con la decisión sobre CA-13, y `bash tests/database/run.sh` pasa entero. Quedan cuatro MINOR y ningún BLOCKER ni MAJOR, así que el veredicto es APROBADO. Ojo con esto: I-01 a I-24 siguen sin ejecutarse porque aquí no hay Docker; `test_integration` cuenta como EXEMPT por tu exención, no como PASS.

**Lo que comprobé**
- **ISSUE-050 está corregido.** `require_compose_app_database` (`verify-roles.sh:74-86`) se ejecuta antes de las dos pasadas. Hace una sola llamada a `docker compose exec -T db sh -c …` que solo lee el entorno del contenedor, sin psql. Si `db` no define `POSTGRES_DB`, sale con 2 sin la pasada de `template1`. Cumple tu decisión: 0 llamadas a psql y como máximo 1 `exec`. `test_verify_compose.sh` lo comprueba contando las llamadas, también con `--expect-test-role`.
- **ISSUE-051 está corregido.** `--compose` y `--database` juntos dan 2 en cualquier orden, con un mensaje que nombra las dos opciones y sin llamar a psql ni a docker.
- **I-24 es coherente con el código.** Recrea `db` sin `POSTGRES_DB` sobre el volumen de `prod` y espera:
  - código 2;
  - el mensaje "no define POSTGRES_DB";
  - que no aparezca el NOTICE `verify-roles: base template1`, que `verify-roles.sql:67` sí emite. La aserción tiene contenido real.

  El doble `compose-shim/docker` acepta la nueva llamada sin cambios: traduce `compose exec -T db <cmd>` a `docker exec -i`. La imagen oficial no declara `POSTGRES_DB` como ENV de la imagen; su valor por defecto solo existe dentro del entrypoint. Por eso `docker exec` ve la variable sin definir y el caso es reproducible.
- **El montaje de initdb y el doble de compose siguen cuadrando.** No se referencian rutas que el commit 799a76a haya movido.
- **El arnés está listo para un equipo con Docker.**
  - `bash -n` pasa en todos los scripts.
  - `--list` devuelve 0 y muestra los 24 casos; sin Docker sale con 2, como está documentado.
  - El README de `tests/integration/database/` explica cómo ejecutarlo: requisitos, `FLEET_IT_POSTGRES_IMAGE`, `--only`, `--keep` (y que hay que borrar el directorio después), códigos 0/1/2, y la tabla de cada I-* con su CA, su función y su clúster.
  - No hacía falta ningún caso nuevo: no he editado `tests/integration/`.

**Coherencia con TASK-009** (detalle en los hallazgos)
- `--compose` y la repetición manual (`docker compose exec db …/10-fleet-roles.sh`) solo ven las variables definidas directamente en el servicio, no las que el entrypoint resuelve a partir de `_FILE`. Por eso `POSTGRES_DB` y `POSTGRES_USER` tienen que llegar a `db` como variables normales. No son secretos.
- Las credenciales `FLEET_*` sí admiten `_FILE`, porque es el propio script quien las lee.

## INFORME
TASK-ID: TASK-008
Agente: integration-engineer
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: PENDIENTE (src/database/README.md:17 apunta a una ruta que ya no existe; falta documentar el contrato de `POSTGRES_DB`/`POSTGRES_USER` sin `_FILE` y la dependencia de la autenticación local `trust`)
Archivos tocados:
- ninguno
Comandos ejecutados:
- `bash tests/database/run.sh` (en D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/.worktrees/TASK-008, HEAD 799a76a) → PASS (486 aprobadas, 0 fallidas, 2 omitidas: E-26 por permisos del sistema de archivos y E-79 secret-scan por falta de Docker; test_verify_compose.sh 30/30)
- `bash -n` sobre tests/integration/database/run-initdb-roles.sh, lib/*.sh y compose-shim/docker → PASS
- `bash tests/integration/database/run-initdb-roles.sh --list` → PASS (código 0); `--only I-24` sin Docker → código 2, el esperado
- `bash scripts/evidence.sh status TASK-008` → test_integration EXEMPT (no ejecuté `evidence.sh run … test_integration`: necesita Docker y el criterio está eximido por el usuario)
- Pruebas de integración I-01 a I-24 → NO EJECUTADAS (sin Docker)
Hallazgos:
- [MINOR] src/database/README.md:17 — la fila sigue citando `tests/test_review_regressions.sh` y `bash src/database/tests/test_review_regressions.sh`, pero el commit 799a76a lo movió a `tests/database/initdb/test_review_regressions.sh`, dentro de `bash tests/database/run.sh`. La instrucción falla → database-engineer
- [MINOR] src/database/scripts/verify-roles.sh:74-86 y 99-108, y src/database/README.md:77 (repetición manual) — la imagen admite `POSTGRES_DB_FILE` y `POSTGRES_USER_FILE`, pero `docker compose exec` no los resuelve. Con `POSTGRES_DB_FILE`, `--compose` diría "no define POSTGRES_DB" (2, engañoso). Con `POSTGRES_USER_FILE`, psql usaría `postgres` como superusuario (1). La repetición también fallaría. Propuesta: documentar en el README y en la cabecera del script que `POSTGRES_DB` y `POSTGRES_USER` van como variables normales, y opcionalmente que el mensaje mencione `POSTGRES_DB_FILE` si está definida → database-engineer; en TASK-009, declararlas así en `db` → devops-engineer
- [MINOR] src/database/README.md:77-82 — sigue abierta la tercera parte de ISSUE-051: `--compose` y la repetición usan `psql --no-password` por el socket local y dependen de la autenticación local `trust` de la imagen. Si TASK-009 endurece `POSTGRES_INITDB_ARGS` (`--auth-local`) o `pg_hba`, las dos fallan. No está documentado → database-engineer (documentación), devops-engineer (TASK-009)
- [MINOR] src/database/scripts/verify-roles.sh:78 — la comprobación previa lanza `docker compose exec -T` sin redirigir stdin, y `-T` reenvía el stdin del llamador. Usado dentro de un bucle `while read`, de un healthcheck o con la entrada por tubería, puede consumir la entrada de quien lo llama. Propuesta: añadir `< /dev/null` → database-engineer
Pendientes:
- Ejecutar `bash tests/integration/database/run-initdb-roles.sh` en un equipo con Docker y adjuntar la salida a la evidencia. Hasta entonces CA-1, CA-2, CA-5, CA-6, CA-14 y la parte real de CA-7 y de CA-9 a CA-15 no tienen evidencia de ejecución.
- Para decidir (technical-lead o test-analyst): si la pila no está levantada, la comprobación previa sale con 1, igual que un FAIL de las comprobaciones. CA-13 no lo cubre. Un consumidor como el healthcheck de ISSUE-049 no puede distinguir "db inaccesible" de "privilegios mal". El código 2 interno de `run_verify` (líneas 101-105) ya solo sirve de defensa en profundidad.
- TASK-009 (devops-engineer, technical-lead): enganchar el arnés a `test_integration` según la propuesta del README de `tests/integration/database/` (requiere aprobación del usuario para `factory.config.json`) y resolver ISSUE-049.
- Si se aprueba ADR-002 (todavía PROPOSED): comprobar que el soporte de pruebas en Rust crea las bases de prueba conectándose como `fleet_test` a `postgres`, que conserva el `CONNECT` de `PUBLIC` (CA-6, I-16). Si se usa `#[sqlx::test]`, crea un esquema en la base de mantenimiento y nombra las bases `_sqlx_test_*`, no `test_*`. Eso no cuadra con lo que prueba I-13 → database-engineer y backend-developer en TASK-010.
