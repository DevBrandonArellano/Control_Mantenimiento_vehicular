---
id: TASK-008
title: Fase 2: roles y extensiones de PostgreSQL (initdb)
kind: code
status: IMPLEMENTED
risk: R3
milestone: MILESTONE-02
owner: database-engineer
specialists: security-engineer,software-architect
depends_on: 
branch: task/TASK-008-fase-2-roles-y-extensiones-de-postgresql
worktree: .worktrees/TASK-008
integrated:
verified_at:
blocked_from:
blocked_reason:
risks: Define roles de mínimo privilegio y credenciales
created: 2026-11-25
updated: 2026-11-30
---

# TASK-008: Fase 2: roles y extensiones de PostgreSQL (initdb)

## Objetivo
Crear en `src/database/initdb/` los scripts que preparan PostgreSQL con los roles y extensiones que exige `.claude/rules/stack/database.md` §1 (`fleet_owner`, `fleet_app`, `fleet_odometer_writer`, rol de pruebas, `ALTER SCHEMA public OWNER TO fleet_owner` y privilegios por defecto, también en `template1`), sin credenciales en el repositorio.

## Justificación del riesgo
R3: define roles y privilegios de la base de datos y maneja credenciales (seguridad, infraestructura).

## Requisitos
- Fuente de verdad: `.claude/rules/stack/database.md` §1 (Roles) y `.claude/rules/stack/infra.md` §1. Esta tarea no cambia las reglas.
- Los privilegios sobre tablas y columnas de la Fase 3 no entran aquí; se documentan como pendientes.
- Decisiones del technical-lead tras las revisiones (2026-11-25): la pertenencia `fleet_owner` en `fleet_odometer_writer` se concede sin `INHERIT FALSE` (tal como dice la regla); `postgres` y las bases plantilla se rechazan como base de la aplicación; la credencial de `fleet_owner` no llega en claro al contenedor `db`: se acepta un verificador SCRAM ya calculado (`FLEET_OWNER_PASSWORD_SCRAM`) para que `db` solo vea el hash.

## Criterios de aceptación
**Trazabilidad.** La sección Requisitos no numera RF/RN, así que se cita así:
- **O**: el Objetivo (roles, extensiones, `public` y privilegios por defecto en la base de la aplicación y en `template1`, sin credenciales en el repositorio).
- **R1**: `database.md` §1 (Roles) e `infra.md` §1.
- **R2**: los privilegios de la Fase 3 quedan fuera y se documentan como pendientes.
- **R3a**: pertenencia de `fleet_owner` en `fleet_odometer_writer` con herencia.
- **R3b**: `postgres` y las bases plantilla se rechazan.
- **R3c**: `db` solo recibe el verificador SCRAM de `fleet_owner`.

Las marcas **[SEG]** señalan los criterios que tocan seguridad o credenciales.

**Tipos de prueba:**
- **shell**: `10-fleet-roles.sh` o `verify-roles.sh` con `psql` y `docker` falsos. Se puede ejecutar ya.
- **integración**: `postgres:18` real (Docker).
- **estática**: búsqueda o revisión en el repositorio.

En shell, "sin cambios" significa que el `psql` falso no recibe ninguna llamada.

- **CA-1** [SEG] (O, R1)
  - **Dado** un volumen vacío de `postgres:18` con una `POSTGRES_DB` propia, un verificador SCRAM válido y una `FLEET_APP_PASSWORD` válida, con y sin `FLEET_TEST_PASSWORD`.
  - **Cuando** la imagen ejecuta initdb.
  - **Entonces**:
    - el log termina en `fleet-initdb: listo`;
    - `fleet_owner` y `fleet_app` tienen `LOGIN` y `NOINHERIT`, y no tienen `SUPERUSER`, `CREATEDB`, `CREATEROLE`, `REPLICATION` ni `BYPASSRLS`;
    - `fleet_odometer_writer` tiene `NOLOGIN`, no tiene contraseña ni atributos elevados;
    - `fleet_owner` inicia sesión por TCP con la contraseña en claro de la que se calculó el verificador, y `fleet_app` con la suya;
    - `verify-roles.sh --compose` sale con 0 (con `--expect-test-role` si existe el rol de pruebas).
  - Tipo: integración.
- **CA-2** (R1)
  - **Dado** CA-1 cumplido con ENV_DEV (los tres roles con contraseña).
  - **Cuando** se repite `docker compose exec db /docker-entrypoint-initdb.d/10-fleet-roles.sh`.
  - **Entonces**:
    - con las mismas variables, sale con 0 y:
      - la instantánea de catálogos (§Escenarios, datos: atributos de rol, pertenencias con sus opciones, ACL de las bases, propietario y ACL de `public`, privilegios por defecto y extensiones) es idéntica;
      - el `rolpassword` de `fleet_owner` es idéntico al de antes de repetir y al verificador recibido (se guarda tal cual, sin recalcular);
      - `fleet_app` y `fleet_test` siguen entrando por TCP con SCRAM con las mismas `P_APP` y `P_TEST`, una contraseña incorrecta sigue sin valer, y su `rolpassword` sigue empezando por `SCRAM-SHA-256$`. Su hash **no** se compara: reciben la contraseña en claro y PostgreSQL calcula una sal nueva en cada `ALTER ROLE … PASSWORD`, así que puede cambiar en cada repetición sin que sea un fallo;
    - con credenciales nuevas (`P_APP` y `P_TEST` nuevas y un V_OK calculado desde una `P_OWNER` nueva), sale con 0: el `rolpassword` de `fleet_owner` es exactamente el V_OK nuevo; las tres credenciales antiguas dejan de valer y las tres nuevas valen; la instantánea de catálogos es idéntica;
    - si había una deriva manual de atributos de rol, de las opciones de la pertenencia `fleet_odometer_writer → fleet_owner`, del ACL de la base o del propietario o ACL de `public`, la repetición la corrige y `verify-roles.sh` vuelve a dar 0.
  - Tipo: integración.
- **CA-3** [SEG] (R1, R3c): credenciales que recibe `db`.
  - **Dado** un entorno válido en todo lo demás.
  - **Cuando** se ejecuta `10-fleet-roles.sh`.
  - **Entonces** sale con 1, sin cambios, con un mensaje en stderr que nombra la variable y nunca su valor, si:
    - a. llega `FLEET_OWNER_PASSWORD` o `FLEET_OWNER_PASSWORD_FILE` no vacía, aunque el verificador sea válido;
    - b. falta `FLEET_OWNER_PASSWORD_SCRAM` (y su `_FILE`) o está vacía;
    - c. el verificador no cumple exactamente `SCRAM-SHA-256$<iteraciones>:<sal>$<StoredKey>:<ServerKey>`: prefijo exacto, separadores, iteraciones de 1 a 9 dígitos, sal en base64 no vacía, cada clave con 43 caracteres base64 más `=`, sin espacios, saltos de línea ni `\r`. Si llega por la variable `FLEET_OWNER_PASSWORD_SCRAM`, no se admite ningún salto de línea, **tampoco al final**: no se descarta en silencio (ISSUE-052). Solo por `_FILE` se descarta un `\n` final (límites);
    - d. tiene menos de 4096 iteraciones;
    - e. falta `FLEET_APP_PASSWORD` o tiene menos de 16 caracteres;
    - f. `FLEET_APP_PASSWORD` o `FLEET_TEST_PASSWORD` tiene forma de hash de PostgreSQL (`SCRAM-SHA-256$…` o `md5` seguido de 32 hexadecimales en minúscula);
    - g. `FLEET_TEST_PASSWORD` está definida y tiene menos de 16 caracteres o es igual a `FLEET_APP_PASSWORD`;
    - h. en cualquiera de las tres credenciales se definen `VAR` y `VAR_FILE` a la vez, o `VAR_FILE` apunta a un archivo inexistente o que no se puede leer;
    - i. `FLEET_TEST_PASSWORD_FILE` está definida (no vacía) y apunta a un archivo vacío o que solo contiene un salto de línea (ISSUE-048a). No equivale a "sin rol de pruebas": el mensaje nombra `FLEET_TEST_PASSWORD_FILE`, igual que en app y owner (CA-3b, CA-3e);
    - j. el contenido de `FLEET_APP_PASSWORD_FILE` o de `FLEET_TEST_PASSWORD_FILE` termina en `\r`, solo o seguido de `\n` (archivo con final CRLF, ISSUE-048b). El mensaje nombra la variable `_FILE` y explica que hay un retorno de carro final, sin mostrar el valor.
  - **Límites que se aceptan**:
    - 4096 iteraciones exactas o más, también con ceros a la izquierda (se leen en base 10, no en octal);
    - contraseñas de 16 caracteres exactos;
    - credenciales por `_FILE` con un `\n` final (LF), que se descarta. Un `\r` final nunca se descarta: en owner falla por formato (CA-3c) y en app y test, por CA-3j.
  - **Lo que no es error**: `FLEET_TEST_PASSWORD` vacía o `FLEET_TEST_PASSWORD_FILE=""` (la variable vacía, no el archivo) significan que no hay rol de pruebas (CA-10).
  - **Fuera de `db`**: la longitud mínima de la contraseña en claro de `fleet_owner` y que sea distinta de las de app y test no se comprueban aquí (`db` solo ve el hash). Pasan a TASK-009 (`ensure-env.sh`).
  - Tipo: shell.
- **CA-4** (R3b)
  - **Dado** `POSTGRES_DB` sin definir, vacía, `postgres`, `template0`, `template1` o igual a `POSTGRES_USER` (lo que pone la imagen si falta).
  - **Cuando** se ejecuta el script.
  - **Entonces** sale con 1, sin cambios, con un mensaje que explica la regla.
  - **Y**, con un `POSTGRES_USER` distinto y una `POSTGRES_DB` propia, se acepta y psql recibe `--username <POSTGRES_USER>`; si `POSTGRES_USER` no está definida, `postgres`.
  - Tipo: shell. El caso "sin definir" se repite en integración con la imagen real.
- **CA-5** [SEG] (R1, R3a)
  - **Dado** CA-1.
  - **Entonces**:
    - si `fleet_app` hace `SET ROLE fleet_owner` o `SET ROLE fleet_odometer_writer`, recibe 42501, y no es miembro directo ni indirecto de ninguno de los dos;
    - el único miembro de `fleet_odometer_writer` es `fleet_owner`, con `inherit_option` y `set_option` verdaderos y `admin_option` falso;
    - como `fleet_owner`, en una migración del tipo 3 simulada (`GRANT CREATE` temporal, `ALTER FUNCTION … OWNER TO fleet_odometer_writer`, `REVOKE CREATE`): `REVOKE EXECUTE … FROM PUBLIC` revoca sin aviso, y `CREATE OR REPLACE FUNCTION` y `DROP FUNCTION` terminan sin error.
  - Tipo: integración.
- **CA-6** [SEG] (R1)
  - **Dado** CA-1.
  - **Entonces**:
    - en la base de la aplicación, `PUBLIC` no tiene `CONNECT` ni `TEMPORARY`: un rol de prueba sin privilegios no puede conectarse, y solo `fleet_owner` y `fleet_app` tienen `CONNECT`;
    - `fleet_app` no puede `CREATE TEMP TABLE` ni crear objetos en `public`;
    - `PUBLIC` no tiene `USAGE` en `public`, ni en la base de la aplicación ni en `template1`;
    - en una tabla y una secuencia creadas por `fleet_owner`, `fleet_app` tiene `SELECT`, `INSERT` y `UPDATE` (tabla) y `USAGE` y `SELECT` (secuencia). Nunca tiene `DELETE`, `TRUNCATE`, `REFERENCES`, `TRIGGER`, `MAINTAIN` ni `UPDATE` de secuencia: si ejecuta `DELETE` o `TRUNCATE`, recibe 42501;
    - en una función nueva de `fleet_owner`, ni `PUBLIC` ni `fleet_app` tienen `EXECUTE`;
    - la base `postgres` conserva el `CONNECT` de `PUBLIC` (`fleet_test` lo necesita para crear `test_*`).
  - Tipo: integración.
- **CA-7** [SEG] (R1): `verify-roles.sql`.
  - **Cuando** se ejecuta.
  - **Entonces**:
    - la instantánea de catálogos es idéntica antes y después, y repetirlo da el mismo resultado;
    - su primera sentencia SQL tras `\set ON_ERROR_STOP` es `SET search_path = pg_catalog, pg_temp`;
    - no contiene sentencias de escritura (`CREATE`, `ALTER`, `DROP`, `GRANT`, `REVOKE`, `INSERT`, `UPDATE`, `DELETE`, `COPY`) ni lee `pg_authid` ni `rolpassword`;
    - si `fleet_owner` ha dejado en `public` (base de la aplicación y `template1`) operadores o funciones homónimos, ejecutarlo como superusuario no los invoca y `fleet_owner` no obtiene `SUPERUSER`. Lo mismo al repetir `10-fleet-roles.sh`.
  - Tipo: estática + integración.
- **CA-8** [SEG] (O, R1)
  - **Dado** credenciales centinela generadas por la prueba.
  - **Entonces**, en ninguna ejecución, ni correcta ni fallida:
    - aparecen en stdout ni en stderr del script;
    - aparecen en los argumentos de psql: llegan solo por entorno y, con `_FILE`, solo las recibe el proceso psql que las usa;
    - aparecen en el log del servidor con `log_statement=all`, `log_min_duration_statement=0` y `log_min_error_statement=error`, ni en `pg_stat_statements`.
  - **Y** ningún archivo versionado contiene contraseñas, verificadores ni claves: lo comprueban `secret-scan` y la búsqueda de literales `PASSWORD '` y `SCRAM-SHA-256$<dígitos>`.
  - Tipo: shell + integración + estática.
- **CA-9** (R1): fallo de la dependencia psql.
  - **Dado** que las entradas son válidas.
  - **Cuando** psql sale con código distinto de 0 en cualquier paso (01, 02, la consulta de existencia de `fleet_test`, 03, 04 en la base o 04 en `template1`), o la consulta devuelve algo distinto de `t` o `f`.
  - **Entonces** el script sale con un código distinto de 0, no ejecuta los pasos siguientes y no imprime `listo` ni el `AVISO`.
  - **Y**, al repetirlo con psql sano, el estado se completa y `verify-roles.sh` da 0.
  - Tipo: shell; la recuperación, en integración.
- **CA-10** [SEG] (R1): rol de pruebas.
  - **Con `FLEET_TEST_PASSWORD` válida**: se aplica 02, y `fleet_test` queda con `LOGIN`, `CREATEDB` y `NOINHERIT`, miembro de `fleet_owner` y `fleet_app` con `SET TRUE` e `INHERIT FALSE`, sin `ADMIN`.
  - **Sin `FLEET_TEST_PASSWORD` ni `FLEET_TEST_PASSWORD_FILE`, o con la variable vacía**: no se aplica 02 y el rol no se crea. Un `FLEET_TEST_PASSWORD_FILE` que apunta a un archivo vacío no cuenta como ausencia: es error (CA-3i).
  - **Si el rol ya existía sin la variable**: el script avisa (las dos líneas `AVISO`), no lo modifica y sale con 0, y `verify-roles.sh` sin `--expect-test-role` sale con 1.
  - **En real**: `fleet_test` crea una base `test_*` y solo con `SET ROLE fleet_owner` crea objetos en ella.
  - Tipo: shell + integración.
- **CA-11** (O): orden y destino.
  - **Orden de las llamadas**: 01 → 02 o la consulta → 03 (base de la aplicación, `app_database=<POSTGRES_DB>`) → 04 (base de la aplicación) → 04 (`template1`).
  - **Opciones**:
    - de 01 a 04, cada llamada con `--single-transaction`;
    - todas con `--no-psqlrc`, `--no-password`, `ON_ERROR_STOP=1`, `--username <POSTGRES_USER>`, y `PGHOST` y `PGHOSTADDR` vacíos aunque el entorno los defina;
    - `POSTGRES_DB` llega como un único argumento, sin partirse.
  - **En real**:
    - `template1` queda con `public` de `fleet_owner`, `btree_gist` y los privilegios por defecto (`verify-roles.sql` con `scope=template` da 0);
    - una base creada después a partir de `template1` los hereda;
    - una base con mayúsculas y guion en el nombre recibe el ACL correcto.
  - Tipo: shell + integración.
- **CA-12** (R1, `infra.md` §1): carga con `source`.
  - **Dado** que la imagen carga el script con `source` (sin bit de ejecución).
  - **Entonces** se relanza en un bash propio y propaga su código de salida: un error aborta al llamador que usa `set -e`, y no cambia las opciones ni las variables del llamador.
  - Tipo: shell + integración.
- **CA-13** (R1): `verify-roles.sh` también sabe fallar.
  - Sale con 2, sin consultar nada (ni psql ni docker), ante:
    - una opción desconocida;
    - `--database` sin valor;
    - `--compose` y `--database` a la vez, en cualquier orden: es un error de uso, con un mensaje que nombra las dos opciones; no se ignora ninguna en silencio (ISSUE-051);
    - una base sin indicar (ni `--database` ni `PGDATABASE`) sin `--compose`;
    - en `--compose`, que `db` no define `POSTGRES_DB` (ISSUE-050): tampoco se ejecuta la pasada de `template1`.
  - Ejecuta siempre las dos pasadas (`app` y `template1`), aunque falle la primera.
  - Sale con 1 y `FAIL` si alguna falla, y con 0 y `PASS` si pasan las dos.
  - Ante cada mutación M-01 a M-12 (§Escenarios) sale con 1 e imprime la línea `FAIL` de su comprobación.
  - Tipo: shell + integración.
- **CA-14** [SEG] (R1, R3c): cómo se guardan las credenciales.
  - `pg_authid.rolpassword` de `fleet_owner` es exactamente el verificador recibido.
  - `fleet_app` y `fleet_test` se guardan como SCRAM-SHA-256 aunque el servidor tenga `password_encryption=md5`.
  - Si `01-roles.sql` recibe un texto que PostgreSQL no reconoce como verificador, falla con su mensaje propio y deshace la transacción: las credenciales anteriores quedan intactas.
  - Tipo: integración.
- **CA-15** (R2): la Fase 3 queda fuera.
  - initdb no concede `DELETE` a `fleet_app`, ni privilegios de columna, ni `CREATE` en `public` a `fleet_odometer_writer`, ni crea tablas o funciones.
  - El apartado "Qué queda para las migraciones de la Fase 3" de `src/database/README.md` lista esos pendientes.
  - Las comprobaciones de `verify-roles.sql` que dependen de tablas de la Fase 3 pasan sin esas tablas y no cuentan como evidencia de esos privilegios.
  - Tipo: estática + integración (`verify-roles.sh` en la base recién creada).
- **Nota de evidencia**: los escenarios shell y estáticos (E-01 a E-79) se pueden ejecutar ya, con psql falso. Los de integración (I-01 a I-24) exigen `postgres:18` real y quedan pendientes hasta tener un equipo con Docker (y la infraestructura de TASK-009). Mientras tanto, CA-1, CA-2, CA-5, CA-6, CA-7 (parte dinámica), CA-14 y la parte real de CA-9 a CA-13 y CA-15 no tienen evidencia de ejecución. Todos los comandos de evidencia (`test_unit`, `test_integration`) necesitan Docker, así que está por decidir con qué criterio se registran las pruebas shell (ver informe de test-analyst).

## Escenarios de prueba
**Datos de prueba** (todos sintéticos y generados en cada ejecución; nunca datos reales):
- **ENV_OK**:
  - `POSTGRES_DB=fleetdb`, `POSTGRES_USER` sin definir;
  - `FLEET_OWNER_PASSWORD_SCRAM=<V_OK>`;
  - `FLEET_APP_PASSWORD=<P_APP>` (24 caracteres aleatorios con el prefijo centinela `SENTINEL-APP-`);
  - sin `FLEET_TEST_*` ni `FLEET_OWNER_PASSWORD*`.
- **ENV_DEV**: ENV_OK más `FLEET_TEST_PASSWORD=<P_TEST>` (prefijo `SENTINEL-TEST-`, distinta de `P_APP`).
- **V_OK**:
  - en shell, una cadena sintética con el formato válido: `SCRAM-SHA-256$4096:` + sal base64 de 16 bytes + `$` + 43 caracteres base64 + `=` + `:` + 43 caracteres base64 + `=`. La prueba la construye al ejecutarse (no queda como literal versionado, para no disparar `secret-scan` ni E-79);
  - en integración, calculado en la prueba a partir de una `P_OWNER` aleatoria (prefijo `SENTINEL-OWNER-`): según RFC 5802/7677, o leyendo `rolpassword` de un rol desechable en un PostgreSQL efímero aparte.
- **psql falso**: guarda en un archivo temporal de la prueba, por cada llamada:
  - los argumentos completos;
  - el valor de `PGHOST`, `PGHOSTADDR`, `FLEET_OWNER_PASSWORD_SCRAM`, `FLEET_APP_PASSWORD` y `FLEET_TEST_PASSWORD`.
  
  El código de salida y la salida estándar se configuran por número de llamada o por `--file`. **docker falso**: lo mismo para `verify-roles.sh --compose`.
- **Instantánea de catálogos** (CA-2 y CA-7):
  - `pg_roles`: atributos, sin `rolpassword`;
  - `pg_auth_members`: `roleid`, `member`, `admin_option`, `inherit_option`, `set_option`;
  - `pg_database`: `datname`, `datdba`, `datacl`;
  - en la base de la aplicación y en `template1`: `nspowner` y `nspacl` de `public`, `pg_default_acl`, `pg_extension` (`extname`, `extversion`, `extnamespace`) y el número de objetos de `pg_class` y `pg_proc` en `public`.
- **Huella de credenciales** (aparte de la instantánea): resumen del `rolpassword` de `fleet_owner`, `fleet_app` y `fleet_test`, leído de `pg_authid` por la prueba como superusuario. Se compara el resumen y nunca se imprime el verificador. Qué huellas deben coincidir depende del criterio:
  - en CA-2 (repetir `10-fleet-roles.sh`), solo la de `fleet_owner`, que se guarda tal cual. `fleet_app` y `fleet_test` reciben una sal nueva en cada `ALTER ROLE … PASSWORD`; para ellos se comprueba que la misma contraseña siga autenticando;
  - en CA-7 (ejecutar `verify-roles.sql`), las tres, porque el verificador no escribe.

### Shell: `10-fleet-roles.sh` con psql falso
| ID | Tipo | CA | Dado / Cuando / Entonces |
|---|---|---|---|
| E-01 | shell | CA-4 | ENV_OK sin `POSTGRES_DB` → código 1, stderr con "falta POSTGRES_DB", 0 llamadas a psql |
| E-02 | shell | CA-4 | `POSTGRES_DB=""` (definida y vacía) → igual que E-01 |
| E-03 | shell | CA-4 | `POSTGRES_DB` = `postgres`, `template0` y `template1` (un caso cada una; también con `POSTGRES_USER=fleetadmin`) → código 1, el mensaje nombra la base reservada, 0 llamadas |
| E-04 | shell | CA-4 | `POSTGRES_USER=fleetadmin`, `POSTGRES_DB=fleetadmin` → código 1 con "coincidir con POSTGRES_USER", 0 llamadas |
| E-05 | shell | CA-4, CA-11 | `POSTGRES_USER=fleetadmin`, `POSTGRES_DB=fleetdb` → código 0; todas las llamadas llevan `--username fleetadmin` |
| E-06 | shell | CA-4, CA-11 | ENV_OK (`POSTGRES_USER` sin definir) → todas las llamadas llevan `--username postgres` |
| E-10 | shell | CA-3a, CA-8 | ENV_OK + `FLEET_OWNER_PASSWORD=<P_OWNER>` → código 1, el mensaje nombra `FLEET_OWNER_PASSWORD`, `P_OWNER` no sale en stdout ni en stderr, 0 llamadas |
| E-11 | shell | CA-3a | ENV_OK + `FLEET_OWNER_PASSWORD_FILE=<ruta existente>`, y otro caso con una ruta inexistente → código 1, el mensaje nombra `FLEET_OWNER_PASSWORD_FILE`, 0 llamadas |
| E-12 | shell | CA-3b | ENV_OK sin `FLEET_OWNER_PASSWORD_SCRAM` ni su `_FILE`, y otro caso con la variable vacía → código 1 con "falta FLEET_OWNER_PASSWORD_SCRAM", 0 llamadas |
| E-13 | shell | CA-3c, CA-8 | Verificador mal formado, un caso por fila: contraseña en claro de 24 caracteres; prefijo en minúsculas; `SCRAM-SHA-1$…`; iteraciones vacías; iteraciones no numéricas; iteraciones de 10 dígitos; sin `:` tras las iteraciones; sal con un carácter fuera de base64; sal de 3 caracteres sin relleno; StoredKey de 42 caracteres + `=`; ServerKey sin `=`; ServerKey de 45 caracteres; un campo de más; espacio al principio o al final; V_OK + `\n` final dentro de la variable (regresión de ISSUE-052: no se descarta); V_OK + `\n\n` final dentro de la variable; V_OK + `\r\n` final dentro de la variable; dos verificadores concatenados; hash `md5…` → en todos, código 1 con "no tiene el formato", el valor no aparece en la salida y 0 llamadas |
| E-14 | shell | CA-3c | Sal vacía (`SCRAM-SHA-256$4096:$<K>=:<K>=`) → código 1 con "sal vacía", 0 llamadas |
| E-15 | shell | CA-3d | Iteraciones `0` y `4095` → código 1 con "al menos 4096". `4096`, `600000`, `04096` y `0009999` → se aceptan (código 0; sin error de octal) |
| E-16 | shell | CA-3, CA-8 | `FLEET_OWNER_PASSWORD_SCRAM_FILE` con V_OK + `\n` final → código 0; la llamada a 01 recibe en su entorno V_OK sin `\n`. Con un archivo de final CRLF, y otro terminado solo en `\r` → código 1 ("no tiene el formato"), 0 llamadas. Los casos con `\r` se ejecutan donde la lectura del archivo conserve el CR (Linux/Docker) |
| E-20 | shell | CA-3e | Sin `FLEET_APP_PASSWORD` → código 1 con "falta FLEET_APP_PASSWORD", 0 llamadas |
| E-21 | shell | CA-3e | `FLEET_APP_PASSWORD` de 15 caracteres → código 1 con "al menos 16", 0 llamadas; de 16 → código 0 |
| E-22 | shell | CA-3f | `FLEET_APP_PASSWORD` = `SCRAM-SHA-256$` + 20 caracteres, y otro caso `md5` + 32 hexadecimales en minúscula → código 1 con "parece un hash", 0 llamadas. Lo mismo con `FLEET_TEST_PASSWORD` |
| E-23 | shell | CA-3g | ENV_DEV con `FLEET_TEST_PASSWORD` de 15 caracteres → código 1, 0 llamadas (01 no se aplica: regresión de ISSUE-047) |
| E-24 | shell | CA-3g, CA-8 | ENV_DEV con `FLEET_TEST_PASSWORD` = `P_APP` → código 1 con "deben ser distintas", ningún valor en la salida, 0 llamadas |
| E-25 | shell | CA-3h | Para cada una de las tres credenciales, `VAR` y `VAR_FILE` definidas a la vez → código 1 con "a la vez", que nombra las dos variables, 0 llamadas |
| E-26 | shell | CA-3h | `VAR_FILE` con una ruta inexistente, y otro caso con un archivo sin permiso de lectura (se omite si la prueba corre como root) → código 1 con "no se puede leer", 0 llamadas |
| E-27 | shell | CA-3b, CA-3e | `FLEET_OWNER_PASSWORD_SCRAM_FILE` y `FLEET_APP_PASSWORD_FILE` apuntando a archivos vacíos → código 1 con "falta …", 0 llamadas |
| E-28 | shell | CA-3 | `FLEET_APP_PASSWORD_FILE` con `P_APP` + `\n` final → código 0; 01 recibe `P_APP` sin `\n`. Lo mismo con `FLEET_TEST_PASSWORD_FILE` y `P_TEST`: código 0 y 02 recibe `P_TEST` sin `\n` |
| E-29 | shell | CA-3i, CA-10 | ENV_OK + `FLEET_TEST_PASSWORD_FILE` apuntando a un archivo vacío, y otro caso a un archivo que solo contiene `\n` → código 1, el mensaje nombra `FLEET_TEST_PASSWORD_FILE`, 0 llamadas (01 no se aplica). Contraste: ENV_OK + `FLEET_TEST_PASSWORD_FILE=""` (variable vacía) → código 0, sin 02 y con la consulta de existencia, como E-54 (regresión de ISSUE-048a) |
| E-30 | shell | CA-3j, CA-8 | `FLEET_APP_PASSWORD_FILE` con `P_APP` + `\r\n`, y otro caso con `P_APP` + `\r`; lo mismo con `FLEET_TEST_PASSWORD_FILE` y `P_TEST` (sobre ENV_OK) → en todos, código 1, el mensaje nombra la variable `_FILE` y el retorno de carro, ningún centinela en la salida, 0 llamadas (regresión de ISSUE-048b). Se ejecuta donde la lectura del archivo conserve el CR (Linux/Docker); donde no, se marca omitido, nunca aprobado |
| E-40 | shell | CA-8 | En todos los escenarios E-01 a E-66, stdout y stderr no contienen ningún centinela (`P_OWNER`, V_OK, `P_APP`, `P_TEST`) |
| E-41 | shell | CA-8 | ENV_DEV, ejecución correcta → ningún centinela aparece en los argumentos de ninguna llamada. 01 recibe en su entorno `FLEET_OWNER_PASSWORD_SCRAM` y `FLEET_APP_PASSWORD`; 02 recibe `FLEET_TEST_PASSWORD` |
| E-42 | shell | CA-8 | Las tres credenciales solo por `_FILE` (sin las variables directas) → solo la llamada a 01 tiene en su entorno `FLEET_OWNER_PASSWORD_SCRAM` y `FLEET_APP_PASSWORD`, solo la de 02 tiene `FLEET_TEST_PASSWORD`, y 03, 04 y la consulta no tienen ninguna |
| E-50 | shell | CA-11, CA-10 | ENV_OK y la consulta devuelve `f` → exactamente 5 llamadas, en este orden: `01-roles.sql` (`--dbname fleetdb --single-transaction`); `query-role-exists.sql` (`--dbname fleetdb --tuples-only --no-align --set role_name=fleet_test`); `03-app-database-acl.sql` (`--dbname fleetdb --set app_database=fleetdb`); `04-schema-privileges.sql` (`--dbname fleetdb`); `04-schema-privileges.sql` (`--dbname template1`). Código 0, última línea `fleet-initdb: listo`, sin `AVISO` |
| E-51 | shell | CA-11 | ENV_OK con `PGHOST=db.example.invalid` y `PGHOSTADDR=192.0.2.1` exportadas → todas las llamadas reciben `PGHOST` y `PGHOSTADDR` vacías, y llevan `--no-psqlrc`, `--no-password`, `--quiet` y `--set ON_ERROR_STOP=1` |
| E-52 | shell | CA-11, CA-10 | ENV_DEV → llamadas 01, `02-test-role.sql` (`--single-transaction`), 03, 04 (fleetdb), 04 (template1). No se consulta la existencia de `fleet_test` |
| E-53 | shell | CA-11 | `POSTGRES_DB='fleet db;x'` → `--dbname` y `--set app_database=` reciben el valor entero como un solo argumento |
| E-54 | shell | CA-10 | ENV_DEV con `FLEET_TEST_PASSWORD=""` → se comporta como ENV_OK: no aplica 02 y consulta la existencia |
| E-60 | shell | CA-9 | psql falla en la llamada 1 (01) → código distinto de 0, 1 sola llamada, sin `listo` |
| E-61 | shell | CA-9 | psql falla en la consulta de existencia → código distinto de 0, sin llamadas a 03 ni 04, sin `AVISO` ni `listo` (regresión de ISSUE-047) |
| E-62 | shell | CA-9 | La consulta devuelve `""`, `x`, `true` o `t f` → código 1 con "respuesta inesperada", sin llamadas a 03 ni 04 |
| E-63 | shell | CA-9 | psql falla en 02 (ENV_DEV), en 03 o en 04 sobre fleetdb → no se ejecuta ninguna llamada posterior (en particular, no la de `template1`). Si falla en 04 sobre `template1` → código distinto de 0, sin `listo` |
| E-65 | shell | CA-10 | ENV_OK y la consulta devuelve `t` → código 0, dos líneas `AVISO` (que `fleet_test` existe y que no debe existir en producción), sin llamada a 02, y 03 y 04 se aplican |
| E-66 | shell | CA-10 | La consulta devuelve `f` → sin `AVISO` (cubierto en E-50) |
| E-70 | shell | CA-12 | Un llamador `bash` con `set -Eeuo pipefail` hace `source 10-fleet-roles.sh` con `POSTGRES_DB` sin definir → el llamador termina con un código distinto de 0 y no ejecuta la línea siguiente |
| E-71 | shell | CA-12 | El mismo llamador con ENV_OK → `source` devuelve 0, la línea siguiente se ejecuta, `set -o` es idéntico antes y después, y no aparecen variables nuevas (`APP_DATABASE`, `SCRIPT_DIR`, `SQL_DIR`) ni cambia ninguna existente |

### Shell y estática: `verify-roles.sh`, SQL y repositorio
| ID | Tipo | CA | Dado / Cuando / Entonces |
|---|---|---|---|
| E-72 | shell | CA-13 | `verify-roles.sh --foo`; `--database` sin valor; sin `--database` ni `PGDATABASE` y sin `--compose` → código 2 con un mensaje que se puede seguir, 0 llamadas a psql |
| E-72b | shell | CA-13 | `--compose --database fleetdb` y `--database fleetdb --compose` (también con `--expect-test-role` añadido) → código 2, el mensaje nombra `--compose` y `--database`, 0 llamadas a psql y a docker (regresión de ISSUE-051) |
| E-73 | shell | CA-13 | `-h` → código 0 con el uso |
| E-74 | shell | CA-13 | `--database fleetdb` con psql OK → 2 llamadas: (`fleetdb`, `scope=app`, `expect_test_role=off`) y (`template1`, `scope=template`, `expect_test_role=off`), ambas con `--no-psqlrc`, `--no-password` y `ON_ERROR_STOP=1`. Código 0, stdout con "PASS" |
| E-75 | shell | CA-13 | `--expect-test-role` → `expect_test_role=on` en las dos llamadas |
| E-76 | shell | CA-13 | psql falla en la pasada `app` y funciona en `template`, y al revés → las dos pasadas se ejecutan siempre, código 1, "FAIL" en stderr |
| E-77 | shell | CA-13, CA-8 | `--compose` con docker falso → `docker compose exec -T db` lanzado desde la raíz del repositorio: la primera pasada con el marcador `@app`, la segunda con `template1`. Ningún argumento contiene credenciales |
| E-78 | estática | CA-7 | En `verify-roles.sql`, la primera sentencia SQL tras `\set ON_ERROR_STOP on` es `SET search_path = pg_catalog, pg_temp`. Fuera del `DO`, solo hay `SET`, `SELECT pg_catalog.set_config(…, false)` y metacomandos. No aparecen `CREATE`, `ALTER`, `DROP`, `GRANT`, `REVOKE`, `INSERT`, `UPDATE`, `DELETE`, `COPY` ni `TRUNCATE` como sentencias, ni `pg_authid` o `rolpassword`. Todo `<@` está calificado como `OPERATOR(pg_catalog.<@)`. Los `sql/*.sql` de initdb incluyen `session-base.sql` (01 y 02 a través de `session-secrets.sql`) antes de cualquier otra sentencia |
| E-79 | estática | CA-8, CA-15 | En `src/database/`, ningún literal `PASSWORD '…'` (solo `:'var'` y `NULL`) ni `SCRAM-SHA-256$<dígitos>` con valor. Los SQL de initdb no contienen `GRANT … DELETE`, privilegios de columna, `GRANT CREATE ON SCHEMA` a `fleet_odometer_writer`, ni `CREATE TABLE` o `CREATE FUNCTION`. El README lista los pendientes de la Fase 3. `secret-scan` (cuando haya Docker) sin hallazgos |

### Integración: `postgres:18` real (pendiente de Docker)
| ID | Tipo | CA | Dado / Cuando / Entonces |
|---|---|---|---|
| I-01 | integración | CA-1, CA-5, CA-10, CA-11 | Volumen vacío y ENV_DEV → initdb termina con `fleet-initdb: listo`. Atributos según CA-1 en `pg_roles`. En `pg_auth_members`: `fleet_odometer_writer ← fleet_owner` (inherit t, set t, admin f); `fleet_owner ← fleet_test` y `fleet_app ← fleet_test` (inherit f, set t, admin f); ninguna otra pertenencia de los roles `fleet_*`. `verify-roles.sh --compose --expect-test-role` da 0 |
| I-02 | integración | CA-1, CA-10, CA-13 | Volumen vacío y ENV_OK (producción) → `fleet_test` no existe; `verify-roles.sh --compose` da 0 y con `--expect-test-role` da 1 |
| I-03 | integración | CA-1, CA-14 | Por TCP con SCRAM: `fleet_owner` con `P_OWNER` entra y con una contraseña incorrecta no; `fleet_app` con `P_APP` entra; `fleet_test` con `P_TEST` entra (desarrollo); `fleet_odometer_writer` no puede entrar. `rolpassword` de `fleet_owner` es igual a V_OK, y el de `fleet_app` empieza por `SCRAM-SHA-256$` |
| I-04 | integración | CA-14 | Servidor arrancado con `-c password_encryption=md5` → `fleet_app` y `fleet_test` se guardan como `SCRAM-SHA-256$…` |
| I-05 | integración | CA-14, CA-8 | Sobre un clúster ya inicializado, `01-roles.sql` se lanza directamente, con las mismas opciones de psql que usa el script (`--single-transaction`, `ON_ERROR_STOP=1`), una `FLEET_APP_PASSWORD` válida y `FLEET_OWNER_PASSWORD_SCRAM='SCRAM-SHA-256$4096:no-valido'` (así se salta la validación del shell) → psql sale con un código distinto de 0 y "no es un verificador SCRAM-SHA-256 que PostgreSQL acepte"; el `rolpassword` de `fleet_owner` y de `fleet_app` no cambia; el texto no aparece en el log del servidor (con `log_min_error_statement=error`) |
| I-06 | integración | CA-2 | Sobre I-01 (ENV_DEV): se toman la instantánea y la huella de `fleet_owner`, se repite con las mismas variables y se vuelven a tomar → código 0; instantáneas idénticas; huella de `fleet_owner` idéntica a la anterior y a V_OK. Por TCP, `fleet_app` con `P_APP` y `fleet_test` con `P_TEST` entran, y con una contraseña incorrecta no. Las huellas de `fleet_app` y `fleet_test` no se comparan (sal nueva en cada repetición) |
| I-07 | integración | CA-2 | Rotación sobre I-01: se repite con `P_APP` y `P_TEST` nuevas y un V_OK nuevo, calculado desde una `P_OWNER` nueva → código 0; la huella de `fleet_owner` es la del V_OK nuevo; por TCP, las credenciales antiguas de los tres roles fallan y las nuevas valen; la instantánea es idéntica |
| I-08 | integración | CA-2 | Deriva manual: `ALTER ROLE fleet_app CREATEDB`; `ALTER ROLE fleet_owner INHERIT`; `GRANT fleet_odometer_writer TO fleet_owner WITH INHERIT FALSE`; `GRANT CONNECT, TEMPORARY ON DATABASE fleetdb TO PUBLIC`; `GRANT CREATE ON SCHEMA public TO PUBLIC`; `ALTER SCHEMA public OWNER TO pg_database_owner` en `template1`. Primero `verify-roles.sh` da 1; tras repetir el script, da 0 |
| I-09 | integración | CA-13 | Desde un estado limpio, se aplica cada mutación por separado y se restaura después → `verify-roles.sh` da 1 con la línea `FAIL` correspondiente. **M-01** `GRANT fleet_owner TO fleet_app`; **M-02** `ALTER ROLE fleet_odometer_writer LOGIN`; **M-03** `GRANT fleet_odometer_writer TO fleet_app`; **M-04** `GRANT fleet_odometer_writer TO fleet_owner WITH ADMIN OPTION`; **M-05** `ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner IN SCHEMA public GRANT DELETE ON TABLES TO fleet_app`; **M-06** `GRANT TEMPORARY ON DATABASE fleetdb TO fleet_app`; **M-07** `DROP EXTENSION btree_gist` en `template1`; **M-08** `ALTER ROLE fleet_app CREATEDB`; **M-09** `CREATE ROLE probe_createdb CREATEDB`; **M-10** `GRANT USAGE ON SCHEMA public TO PUBLIC` en `template1`; **M-11** `ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner GRANT EXECUTE ON FUNCTIONS TO PUBLIC`; **M-12** `ALTER ROLE fleet_owner SUPERUSER`. M-01, M-03 y M-09 el script no los corrige al repetirse (no quita pertenencias ni roles ajenos): basta con que `verify-roles.sh` los detecte |
| I-10 | integración | CA-3, CA-4, CA-8 | Contenedor nuevo con `POSTGRES_DB` sin definir, y otro con `FLEET_OWNER_PASSWORD` presente → initdb aborta, el contenedor no queda sano, el log contiene `fleet-initdb: ERROR` y ningún centinela. **Anotar además** qué ocurre si se reinicia sobre ese mismo volumen: si arranca sin roles `fleet_*` porque la imagen ya no repite initdb, `verify-roles.sh` debe dar 1 (riesgo escalado en el informe) |
| I-11 | integración | CA-5 | Sesión de `fleet_app`: `SET ROLE fleet_owner` y `SET ROLE fleet_odometer_writer` dan 42501. Sesión de `fleet_owner`: `SET ROLE fleet_odometer_writer` funciona |
| I-12 | integración | CA-5 | Migración del tipo 3 simulada en una base `test_*` (o en una transacción que se deshace), como `fleet_owner`: crear una tabla y una función `SECURITY DEFINER` con `SET search_path = pg_catalog, public, pg_temp`; `GRANT CREATE ON SCHEMA public TO fleet_odometer_writer`; `ALTER FUNCTION … OWNER TO fleet_odometer_writer`; `REVOKE CREATE`; `REVOKE EXECUTE … FROM PUBLIC`. Resultado: sin el WARNING "no privileges could be revoked" y `has_function_privilege('fleet_app', f, 'EXECUTE')` falso; después, `CREATE OR REPLACE` y `DROP FUNCTION` funcionan (regresión de ISSUE-044) |
| I-13 | integración | CA-10, CA-11 | `fleet_test` se conecta a `postgres` y hace `CREATE DATABASE test_ci`. En `test_ci`, sin `SET ROLE`, `CREATE TABLE public.t` da 42501; con `SET ROLE fleet_owner` funciona y el dueño es `fleet_owner`; `fleet_app` recibe `SELECT`, `INSERT` y `UPDATE` por defecto; `verify-roles.sql` con `scope=template` sobre `test_ci` da 0; `fleet_test` puede hacer `DROP DATABASE test_ci` |
| I-14 | integración | CA-6 | Rol de prueba `probe_login LOGIN`, creado y borrado por la prueba: no puede conectarse a `fleetdb` (42501); `has_schema_privilege('probe_login', 'public', 'USAGE')` es falso en `fleetdb` y en `template1`. `fleet_app`: `CREATE TEMP TABLE`, `CREATE TABLE public.x` y `CREATE SCHEMA s` dan 42501 |
| I-15 | integración | CA-6 | Como `fleet_owner` (`SET ROLE` en `test_ci`, o en una transacción que se deshace en `fleetdb`): tabla con `bigserial` y función nueva. `fleet_app` tiene `SELECT`, `INSERT` y `UPDATE`, y no tiene `DELETE`, `TRUNCATE`, `REFERENCES`, `TRIGGER` ni `MAINTAIN`; en la secuencia, `USAGE` y `SELECT` sí y `UPDATE` no; `EXECUTE` en la función, ni `fleet_app` ni `PUBLIC`. `DELETE` y `TRUNCATE` ejecutados como `fleet_app` dan 42501 |
| I-16 | integración | CA-6, CA-4 | `datacl` de `postgres` sin cambios respecto a una imagen limpia (`PUBLIC` conserva `CONNECT`) y `fleet_test` puede conectarse a `postgres` |
| I-17 | integración | CA-7 | Instantánea y huella de las tres credenciales, `verify-roles.sh` dos veces, de nuevo instantánea y huellas → idénticas, también las de `fleet_app` y `fleet_test` (el verificador no escribe), y la salida de las dos ejecuciones es la misma |
| I-18 | integración | CA-7 | `fleet_owner` crea en `public` de `fleetdb` y de `template1` una tabla trampa y funciones plpgsql que insertan en ella y ejecutan `ALTER ROLE fleet_owner SUPERUSER`, y operadores `public.<@ (text[], text[])`, `public.= (oid, integer)` y `public.= (oid, regrole)` que las llaman. Se ejecuta `verify-roles.sh` como superusuario y se repite `10-fleet-roles.sh` → la tabla trampa sigue vacía y `rolsuper` de `fleet_owner` sigue falso (regresión de ISSUE-042) |
| I-19 | integración | CA-8 | Servidor con `log_statement=all`, `log_min_duration_statement=0`, `log_min_error_statement=error`, `shared_preload_libraries=pg_stat_statements` y `pg_stat_statements.track_utility=on`. Initdb con ENV_DEV y repetición → ni el log del servidor ni `pg_stat_statements` contienen `P_OWNER`, V_OK, `P_APP` ni `P_TEST` |
| I-20 | integración | CA-11 | Como superusuario, `CREATE DATABASE nueva` (a partir de `template1`) → `public` es de `fleet_owner`, `btree_gist` está presente y existen los privilegios por defecto de `fleet_owner` |
| I-21 | integración | CA-11, CA-4 | `POSTGRES_DB=Fleet-App` → initdb da 0; el `datacl` de `"Fleet-App"` solo tiene `CONNECT` para `fleet_owner` y `fleet_app`; `postgres` no cambia |
| I-22 | integración | CA-9 | `ALTER DATABASE template1 ALLOW_CONNECTIONS false` y se repite el script → código distinto de 0, sin `listo`. Se restaura y se repite → código 0, y `verify-roles.sh` da 0 |
| I-23 | integración | CA-12 | `initdb/` montado sin el bit de ejecución en `10-fleet-roles.sh` → con ENV_DEV, el resultado es el de I-01; con `POSTGRES_DB=postgres`, initdb aborta |
| I-24 | integración | CA-13 | El contenedor `db` se recrea sin `POSTGRES_DB` sobre un volumen ya inicializado → `verify-roles.sh --compose` da 2 con "no define POSTGRES_DB" |

**Fuera de alcance de estas pruebas:**
- **Concurrencia**: initdb se ejecuta una sola vez y la repetición es manual, así que dos ejecuciones simultáneas no forman parte de los requisitos.
- **Comprobaciones de la Fase 3 en `verify-roles.sql`**: columnas de `fleet_odometer_writer` y `SECURITY DEFINER` no se ejercitan aquí; son de la prueba de integración de privilegios de la Fase 3 (ISSUE-047, fuente única pendiente de decidir).

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
_(technical-lead: ISSUE-NNN abiertos por esta tarea)_

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
| 2026-11-25 14:10 | — → PLANNED | creada |
| 2026-11-25 15:01 | PLANNED → IN_PROGRESS | iniciada |
| 2026-11-25 19:09 | IN_PROGRESS → IMPLEMENTED | corrección de ISSUE-042/044/045/046 en 09f3de2; build y test_unit eximidos por el usuario (sin Docker) |
| 2026-11-25 19:09 | IMPLEMENTED → IN_REVIEW | revisión de la corrección y revisores pendientes |
| 2026-11-25 21:29 | IN_REVIEW → IN_PROGRESS | ISSUE-050 (MAJOR) de integration-engineer y qa-automation: verify-roles.sh --compose sin POSTGRES_DB sale 1 en vez de 2; 5 pruebas fallan |
| 2026-11-27 19:10 | IN_PROGRESS → IMPLEMENTED | evidencia comprobada por state.sh |
| 2026-11-27 19:10 | IMPLEMENTED → IN_REVIEW | evidencia comprobada por state.sh |
| 2026-11-27 19:31 | IN_REVIEW → IN_PROGRESS | code-reviewer: MAJOR ISSUE-073 (README.md:17 comando inexistente) y MINOR ISSUE-071, 072, 074 → database-engineer y después qa-automation |
| 2026-11-30 16:51 | IN_PROGRESS → IMPLEMENTED | ISSUE-062 en 887c1d0; ISSUE-072, 073 y 074 (parte de database-engineer) en 90925f4; tests/database/run.sh 486/0/2 |
