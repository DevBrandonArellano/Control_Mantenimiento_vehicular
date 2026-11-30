<!-- capturado por capture-report.sh · 2026-11-25 21:33:28 · evento=PostToolUse · agent_id=af2f6926702d847eb -->
He ajustado CA-2, CA-3, CA-10 y CA-13 de TASK-008, con sus escenarios, y solo he tocado el cuerpo de la tarea. El Objetivo, los Requisitos, el frontmatter y el Historial siguen igual. No he ejecutado nada; es un cambio de texto.

**Criterios cambiados**
- **CA-2** (reescrito):
  - Pasa a partir de ENV_DEV (los tres roles con contraseña).
  - Al repetir con las mismas variables: la instantánea de catálogos es idéntica (atributos, pertenencias con sus opciones, ACL de las bases, propietario y ACL de `public`, privilegios por defecto y extensiones), y el `rolpassword` de `fleet_owner` es idéntico al anterior y al verificador recibido.
  - Para `fleet_app` y `fleet_test`: la misma contraseña sigue entrando por TCP con SCRAM, una incorrecta no, y el hash empieza por `SCRAM-SHA-256$`. Su hash no se compara, por la sal nueva en cada `ALTER ROLE … PASSWORD`.
  - En la rotación: el `rolpassword` de `fleet_owner` es exactamente el V_OK nuevo, las credenciales antiguas de los tres roles fallan, las nuevas valen y la instantánea no cambia.
  - Puede fallar si el script recalcula el verificador de `fleet_owner` en vez de guardarlo tal cual, o si no vuelve a fijar la contraseña cuando el rol ya existe.
- **CA-3**:
  - **c**: por variable, el verificador SCRAM de `fleet_owner` no admite ningún salto de línea, tampoco al final (ISSUE-052).
  - **i** (nuevo): un `FLEET_TEST_PASSWORD_FILE` que apunta a un archivo vacío, o con solo `\n`, es error (ISSUE-048a).
  - **j** (nuevo): un `\r` final en `FLEET_APP_PASSWORD_FILE` o `FLEET_TEST_PASSWORD_FILE` es error, solo o seguido de `\n` (ISSUE-048b).
  - En los límites, el `_FILE` admite un `\n` final, nunca un `\r`.
  - Nuevo apartado "Lo que no es error": `FLEET_TEST_PASSWORD` vacía o `FLEET_TEST_PASSWORD_FILE=""` significan que no hay rol de pruebas.
- **CA-10** (ajuste fuera de tu lista, para que no contradiga a CA-3i): "sin la variable o vacía" se refiere a la variable, no al archivo. Un `_FILE` que apunta a un archivo vacío es error.
- **CA-13**: `--compose` y `--database` a la vez, en cualquier orden, sale con 2, sin llamar a psql ni a docker, con un mensaje que nombra las dos opciones (ISSUE-051). También queda escrito que, si en `--compose` `db` no define `POSTGRES_DB`, no se ejecuta la pasada de `template1` (ISSUE-050).

**Datos de prueba**
- He quitado de la instantánea la frase "las contraseñas se comparan por igualdad del hash".
- He añadido la "huella de credenciales": un resumen de `rolpassword` que la prueba lee de `pg_authid` y nunca imprime. En CA-2 solo debe coincidir la de `fleet_owner`; en CA-7, las tres.

**Escenarios cambiados**
- **E-13**: casos nuevos con el verificador seguido de `\n`, `\n\n` y `\r\n` dentro de la variable (regresión de ISSUE-052).
- **E-16**: caso nuevo con un archivo terminado solo en `\r`; los casos con CR se ejecutan en Linux/Docker.
- **E-28**: añadido `FLEET_TEST_PASSWORD_FILE` con `\n` final, que se acepta.
- **E-29** (nuevo): archivo vacío o con solo `\n`, que es error, frente a `FLEET_TEST_PASSWORD_FILE=""`, que se acepta.
- **E-30** (nuevo): CR final en app y test. Donde el bash descarte el CR se marca omitido, nunca aprobado.
- **E-72b** (nuevo): `--compose` con `--database`.
- **I-06** e **I-07**: reescritos según el nuevo CA-2.
- **I-17**: compara las tres huellas.

**Puntos para que decidas**
- He fijado que `FLEET_TEST_PASSWORD_FILE=""` (variable vacía) equivale a no tener rol de pruebas, que es lo que hace hoy `read_secret`. Si prefieres que sea error, hay que cambiar CA-3, CA-10 y E-29.
- No queda especificado qué pasa con un `_FILE` que termina en dos `\n` o más. Hoy se descartan todos y no hay escenario que lo pruebe.
- Tampoco está decidido qué pasa con `FLEET_APP_PASSWORD` o `FLEET_TEST_PASSWORD` pasadas por variable con `\n` final. Hoy se descarta en silencio, el mismo patrón que ISSUE-052.

## INFORME
TASK-ID: TASK-008
Agente: test-analyst
Veredicto: APROBADO
Estado solicitado: ninguno
Impacto documental: NINGUNO
Archivos tocados:
- D:/BACSS/PRODUCTOS/Control_Mantenimiento_vehicular/project-management/tasks/TASK-008.md (secciones Criterios de aceptación y Escenarios de prueba)
Comandos ejecutados:
- ninguno
Hallazgos:
- [MINOR] src/database/initdb/10-fleet-roles.sh:93 — `read_secret` descarta todos los saltos de línea finales de un `_FILE`. No está decidido si se admite más de uno; hoy no hay escenario → technical-lead (decidir), database-engineer
- [MINOR] src/database/initdb/10-fleet-roles.sh:235-236 — `FLEET_APP_PASSWORD` y `FLEET_TEST_PASSWORD` pasadas por variable con `\n` final se aceptan sin ese salto, el mismo patrón que ISSUE-052; no está decidido → technical-lead
Pendientes:
- qa-automation: implementar E-29, E-30 y E-72b, ajustar E-13, E-16 y E-28, y quitar el XFAIL de ISSUE-048 cuando database-engineer lo corrija.
- integration-engineer: ajustar I-06, I-07 e I-17 a la huella de credenciales.
- database-engineer: corregir ISSUE-048a/b, ISSUE-050, ISSUE-051 e ISSUE-052 según los criterios nuevos.
