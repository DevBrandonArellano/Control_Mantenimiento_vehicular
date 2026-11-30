#!/usr/bin/env bash
# Prepara PostgreSQL para la aplicación: roles, pertenencias, extensiones, propietario
# del esquema public y privilegios por defecto (.claude/rules/stack/database.md §1, Roles).
#
# Cuándo se ejecuta:
#   - Lo ejecuta la imagen oficial postgres:18 la primera vez que arranca con el volumen
#     de datos vacío (este directorio se monta en /docker-entrypoint-initdb.d/).
#   - Se puede repetir sin error (idempotente) dentro del contenedor db, p. ej. tras rotar
#     una credencial:  docker compose exec db /docker-entrypoint-initdb.d/10-fleet-roles.sh
#     (el contenedor debe recibir las mismas variables que en el arranque inicial, con
#     POSTGRES_DB y POSTGRES_USER como variables normales: exec no resuelve sus _FILE; y
#     depende de la autenticación local trust de la imagen). Al repetir no crea btree_gist:
#     si falta, se detiene (sql/04-schema-privileges.sql explica por qué).
#
# Variables de entorno (las credenciales nunca se escriben en el repositorio; contrato
# completo en src/database/README.md):
#   POSTGRES_USER                superusuario de la imagen (por defecto postgres)
#   POSTGRES_DB                  obligatoria; base de la aplicación. No puede ser postgres,
#                                template0, template1 ni coincidir con POSTGRES_USER (que
#                                es lo que la imagen pone cuando no se define).
#   FLEET_OWNER_PASSWORD_SCRAM   obligatoria; verificador SCRAM-SHA-256 ya calculado de la
#                                contraseña de fleet_owner. El contenedor db nunca recibe
#                                esa contraseña en claro: solo la tiene el servicio migrate
#                                (database.md §1, infra.md §1). Si llega FLEET_OWNER_PASSWORD
#                                (o su _FILE), el script falla.
#   FLEET_APP_PASSWORD           obligatoria; contraseña de fleet_app (backend, worker, scheduler)
#   FLEET_TEST_PASSWORD          opcional; SOLO en desarrollo y pruebas (compose.override.yaml):
#                                si está definida se crea fleet_test con CREATEDB. En producción
#                                no se define y el rol no existe.
#   Cada una admite la variante <VARIABLE>_FILE con la ruta de un secreto de Docker, como
#   POSTGRES_PASSWORD_FILE en la imagen oficial. Definir las dos variantes es un error.
#   Nada se recorta en silencio: la variable se toma tal cual (sin saltos de línea) y del
#   archivo solo se descarta un \n final; un archivo vacío o con \r final es un error.
#   Todas se validan antes de cambiar nada; los mensajes de error nunca incluyen sus valores.
#
# Qué NO hace (queda para las migraciones de la Fase 3, escritas con la herramienta de
# migraciones del proyecto como SQL con su reversión):
#   - DELETE de fleet_app en las tablas no protegidas y retirada de UPDATE en las de solo
#     inserción (docs/database/integrity.md §5.1).
#   - REVOKE del UPDATE de tabla y GRANT UPDATE (<columnas>) de fleet_app en vehicles_vehicle
#     y vehicles_odometer_reading (docs/database/README.md §9.5).
#   - Privilegios de columna de fleet_odometer_writer: SELECT (id) y UPDATE
#     (current_odometer_km) en vehicles_vehicle; SELECT (id, vehicle_id, reading_km,
#     voided_at) en vehicles_odometer_reading (más is_confirmed si P5 crea la confirmación).
#   - GRANT/REVOKE CREATE temporal en public a fleet_odometer_writer para el ALTER FUNCTION
#     ... OWNER de vehicles_odometer_reading_apply_km_fn, y su REVOKE EXECUTE FROM PUBLIC.
#   - Declarar también btree_gist en la primera migración que use una restricción de exclusión.
# Esas tablas aún no existen; concederlo aquí no es posible y ampliaría privilegios a ciegas.

# La imagen oficial "sourcea" los *.sh sin bit de ejecución: en ese caso se relanza en un
# proceso propio para no alterar las opciones ni las variables del entrypoint.
if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
    bash "${BASH_SOURCE[0]}" "$@"
    return $?
fi

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly SQL_DIR="${SCRIPT_DIR}/sql"
readonly TEMPLATE_DATABASE="template1"
# Bases que nunca pueden ser la de la aplicación: 03 les quitaría CONNECT a PUBLIC.
readonly RESERVED_DATABASES=(postgres template0 template1)
readonly TEST_ROLE="fleet_test"
# Longitud mínima de las contraseñas en claro (ensure-env.sh, TASK-009, genera más largas).
readonly MIN_PASSWORD_LENGTH=16
# Iteraciones mínimas del verificador SCRAM: el valor por defecto de PostgreSQL
# (scram_iterations).
readonly MIN_SCRAM_ITERATIONS=4096
# Verificador de pg_authid: SCRAM-SHA-256$<iteraciones>:<sal>$<StoredKey>:<ServerKey>, con
# sal y claves en base64; cada clave es un SHA-256 (32 bytes = 43 caracteres más "=").
readonly BASE64_TEXT='([A-Za-z0-9+/]{4})*([A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?'
readonly SCRAM_KEY='[A-Za-z0-9+/]{43}='
readonly SCRAM_VERIFIER_PATTERN='^SCRAM-SHA-256[$]([0-9]{1,9}):('"${BASE64_TEXT}"')[$]'"${SCRAM_KEY}:${SCRAM_KEY}"'$'
readonly SCRAM_VERIFIER_FORMAT='SCRAM-SHA-256$<iteraciones>:<sal>$<StoredKey>:<ServerKey>'
readonly LINE_FEED=$'\n'
readonly CARRIAGE_RETURN=$'\r'
# Se añade tras leer un archivo para que la sustitución de órdenes no recorte sus saltos de
# línea finales.
readonly END_OF_FILE_MARK='.'

log() {
    printf 'fleet-initdb: %s\n' "$1"
}

die() {
    printf 'fleet-initdb: ERROR: %s\n' "$1" >&2
    exit 1
}

# read_secret <VAR> <variable de salida>: guarda en la variable de salida el valor de VAR o
# el contenido del archivo de VAR_FILE. No se devuelve por $(...) porque eso recortaría en
# silencio los saltos de línea finales (ISSUE-052, ISSUE-053): la variable se toma tal cual
# y del archivo se descarta exactamente un \n final, el que deja un editor. Un archivo que
# queda vacío es un error, no "sin definir" (ISSUE-048).
read_secret() {
    local var_name="$1"
    local output_name="$2"
    local file_var_name="${var_name}_FILE"
    local value="${!var_name:-}"
    local file_path="${!file_var_name:-}"
    local content

    if [[ -n "${value}" && -n "${file_path}" ]]; then
        die "${var_name} y ${file_var_name} están definidas a la vez; usa solo una."
    fi
    if [[ -n "${file_path}" ]]; then
        [[ -f "${file_path}" && -r "${file_path}" ]] \
            || die "${file_var_name} apunta a un archivo que no se puede leer."
        # cat y no $(<archivo): el bash de MSYS descarta el \r de un final CRLF con $(<...).
        content="$(cat -- "${file_path}" && printf '%s' "${END_OF_FILE_MARK}")" \
            || die "${file_var_name} apunta a un archivo que no se puede leer."
        content="${content%"${END_OF_FILE_MARK}"}"
        value="${content%"${LINE_FEED}"}"
        [[ -n "${value}" ]] || die "falta ${var_name}: ${file_var_name} apunta a un archivo vacío."
    fi
    printf -v "${output_name}" '%s' "${value}"
}

# Nombre de la variable por la que llegó la credencial, para los mensajes de error.
secret_source() {
    local var_name="$1"
    local file_var_name="${var_name}_FILE"

    if [[ -n "${!file_var_name:-}" ]]; then
        printf '%s' "${file_var_name}"
    else
        printf '%s' "${var_name}"
    fi
}

# Qué hacer con un \r final según por dónde llegó la credencial (secret_source).
carriage_return_hint() {
    local source_name="$1"

    if [[ "${source_name}" == *_FILE ]]; then
        printf 'el archivo tiene final CRLF; guárdalo con final LF.'
    else
        printf 'la variable no admite saltos de línea; quítalo (p. ej. un .env guardado con final CRLF).'
    fi
}

# Al arrancar, el entrypoint de la imagen resuelve POSTGRES_DB_FILE y POSTGRES_USER_FILE en
# sus variables (y borra las _FILE); al repetir con docker compose exec no pasa por él. Sin
# este control, la repetición usaría postgres como superusuario o diría que falta la base
# sin explicar por qué (ISSUE-072).
reject_unresolved_image_files() {
    local var_name file_var_name

    for var_name in POSTGRES_DB POSTGRES_USER; do
        file_var_name="${var_name}_FILE"
        if [[ -z "${!var_name:-}" && -n "${!file_var_name:-}" ]]; then
            die "falta ${var_name}: solo llega ${file_var_name}, que docker compose exec no resuelve; define también ${var_name} como variable normal."
        fi
    done
}

# APP_DATABASE: obligatoria, ni la base de mantenimiento ni una plantilla. La imagen pone
# POSTGRES_DB=POSTGRES_USER cuando no se define; eso también se rechaza.
validate_app_database() {
    local reserved

    [[ -n "${APP_DATABASE}" ]] || die "falta POSTGRES_DB: define de forma explícita la base de la aplicación."
    for reserved in "${RESERVED_DATABASES[@]}"; do
        [[ "${APP_DATABASE}" != "${reserved}" ]] \
            || die "POSTGRES_DB no puede ser ${reserved}: usa una base propia para la aplicación."
    done
    [[ "${APP_DATABASE}" != "${POSTGRES_USER}" ]] \
        || die "POSTGRES_DB no puede coincidir con POSTGRES_USER (es la base por defecto del superusuario): define una base propia para la aplicación."
}

# La contraseña en claro de fleet_owner solo la recibe migrate (database.md §1, infra.md §1).
reject_owner_plain_password() {
    local var_name

    for var_name in FLEET_OWNER_PASSWORD FLEET_OWNER_PASSWORD_FILE; do
        [[ -z "${!var_name:-}" ]] \
            || die "${var_name} no debe llegar al contenedor db: pasa solo el verificador en FLEET_OWNER_PASSWORD_SCRAM (o FLEET_OWNER_PASSWORD_SCRAM_FILE)."
    done
}

require_scram_verifier() {
    local var_name="$1"
    local value="$2"
    local iterations salt

    [[ -n "${value}" ]] || die "falta ${var_name} (o ${var_name}_FILE)."
    # Sin este control, PostgreSQL trataría un texto mal formado como contraseña en claro.
    [[ "${value}" =~ ${SCRAM_VERIFIER_PATTERN} ]] \
        || die "${var_name} no tiene el formato ${SCRAM_VERIFIER_FORMAT}."
    iterations="${BASH_REMATCH[1]}"
    salt="${BASH_REMATCH[2]}"
    [[ -n "${salt}" ]] || die "${var_name} tiene la sal vacía."
    (( 10#${iterations} >= MIN_SCRAM_ITERATIONS )) \
        || die "${var_name} debe usar al menos ${MIN_SCRAM_ITERATIONS} iteraciones."
}

require_password() {
    local var_name="$1"
    local value="$2"
    local source_name

    [[ -n "${value}" ]] || die "falta ${var_name} (o ${var_name}_FILE)."
    source_name="$(secret_source "${var_name}")"
    # Un \r final quedaría dentro de la contraseña y los servicios no podrían iniciar sesión
    # (ISSUE-048). En un archivo suele ser un final CRLF (Windows); en una variable, un .env
    # con CRLF o un valor copiado con el retorno (ISSUE-074).
    [[ "${value}" != *"${CARRIAGE_RETURN}" ]] \
        || die "${source_name} termina en un retorno de carro (\\r): $(carriage_return_hint "${source_name}")"
    [[ "${value}" != *["${LINE_FEED}${CARRIAGE_RETURN}"]* ]] \
        || die "${source_name} contiene saltos de línea: la variable no admite ninguno y el archivo, solo un \\n final."
    if (( ${#value} < MIN_PASSWORD_LENGTH )); then
        die "${var_name} debe tener al menos ${MIN_PASSWORD_LENGTH} caracteres."
    fi
    # PostgreSQL guardaría un hash tal cual y el servicio no podría iniciar sesión con él.
    if [[ "${value}" == 'SCRAM-SHA-256$'* || "${value}" =~ ^md5[0-9a-f]{32}$ ]]; then
        die "${var_name} parece un hash de PostgreSQL: se espera la contraseña en claro."
    fi
}

# psql como superusuario por el socket local del contenedor (como hace docker-entrypoint.sh:
# durante la inicialización el servidor temporal no escucha por TCP). Cada sesión fija
# search_path con sql/session-base.sql.
run_psql() {
    PGHOST='' PGHOSTADDR='' psql \
        --no-psqlrc \
        --no-password \
        --quiet \
        --set ON_ERROR_STOP=1 \
        --username "${POSTGRES_USER}" \
        "$@"
}

# Imprime t si el rol existe y f si no. Se llama fuera de un if para que set -e detenga el
# script si psql falla (dentro de un if, un fallo se leería como "no existe").
query_role_exists() {
    local role_name="$1"

    run_psql --dbname "${APP_DATABASE}" --tuples-only --no-align \
        --set role_name="${role_name}" \
        --file "${SQL_DIR}/query-role-exists.sql"
}

apply_roles() {
    local owner_verifier="$1"
    local app_password="$2"

    log "roles fleet_owner, fleet_app y fleet_odometer_writer"
    FLEET_OWNER_PASSWORD_SCRAM="${owner_verifier}" FLEET_APP_PASSWORD="${app_password}" \
        run_psql --dbname "${APP_DATABASE}" --single-transaction \
        --file "${SQL_DIR}/01-roles.sql"
}

apply_test_role() {
    local test_password="$1"

    log "rol de pruebas ${TEST_ROLE} (solo desarrollo y pruebas)"
    FLEET_TEST_PASSWORD="${test_password}" \
        run_psql --dbname "${APP_DATABASE}" --single-transaction \
        --file "${SQL_DIR}/02-test-role.sql"
}

warn_if_test_role_exists() {
    local test_role_present

    test_role_present="$(query_role_exists "${TEST_ROLE}")"
    case "${test_role_present}" in
        f) ;;
        t)
            # No se borra automáticamente: eliminar un rol es una operación manual y aprobada.
            log "AVISO: ${TEST_ROLE} existe pero FLEET_TEST_PASSWORD no está definida; no se modifica."
            log "AVISO: en producción ${TEST_ROLE} no debe existir (src/database/scripts/verify-roles.sh lo detecta)."
            ;;
        *) die "respuesta inesperada al comprobar si existe ${TEST_ROLE}." ;;
    esac
}

apply_app_database_acl() {
    log "privilegios sobre la base ${APP_DATABASE}"
    run_psql --dbname "${APP_DATABASE}" --single-transaction \
        --set app_database="${APP_DATABASE}" \
        --file "${SQL_DIR}/03-app-database-acl.sql"
}

apply_schema_privileges() {
    local database_name="$1"

    log "extensiones, esquema public y privilegios por defecto en ${database_name}"
    run_psql --dbname "${database_name}" --single-transaction \
        --file "${SQL_DIR}/04-schema-privileges.sql"
}

main() {
    reject_unresolved_image_files
    : "${POSTGRES_USER:=postgres}"
    APP_DATABASE="${POSTGRES_DB:-}"
    readonly APP_DATABASE

    # 1. Validar todas las entradas antes de cambiar nada.
    validate_app_database
    reject_owner_plain_password

    local owner_verifier app_password test_password
    read_secret FLEET_OWNER_PASSWORD_SCRAM owner_verifier
    read_secret FLEET_APP_PASSWORD app_password
    read_secret FLEET_TEST_PASSWORD test_password

    require_scram_verifier FLEET_OWNER_PASSWORD_SCRAM "${owner_verifier}"
    require_password FLEET_APP_PASSWORD "${app_password}"
    if [[ -n "${test_password}" ]]; then
        require_password FLEET_TEST_PASSWORD "${test_password}"
        # fleet_test puede hacer SET ROLE fleet_owner: con la credencial de fleet_app no.
        [[ "${test_password}" != "${app_password}" ]] \
            || die "FLEET_TEST_PASSWORD y FLEET_APP_PASSWORD deben ser distintas."
    fi
    # Que la contraseña de fleet_owner sea distinta de las demás no se puede comprobar aquí
    # (db solo ve su verificador): lo garantiza quien genera las credenciales (TASK-009).

    # 2. Aplicar.
    apply_roles "${owner_verifier}" "${app_password}"
    if [[ -n "${test_password}" ]]; then
        apply_test_role "${test_password}"
    else
        warn_if_test_role_exists
    fi
    apply_app_database_acl
    # template1: las bases test_* que crea el rol de pruebas se copian de ella y heredan
    # propietario del esquema, extensión y privilegios por defecto.
    apply_schema_privileges "${APP_DATABASE}"
    apply_schema_privileges "${TEMPLATE_DATABASE}"
    log "listo"
}

main "$@"
