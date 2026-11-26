#!/usr/bin/env bash
# Utilidades del arnés de integración de initdb (TASK-008). Se carga con source desde
# ../run-initdb-roles.sh, que define HARNESS_DIR antes; no se ejecuta sola.
#
# Principios (testing-policy.md, security-policy.md):
#   - Todo ocurre en contenedores postgres:18 desechables, sin red (--network none) y con la
#     etiqueta fleet-it.run=<RUN_ID>; se borran al terminar (salvo --keep).
#   - Las credenciales son sintéticas, aleatorias en cada ejecución y con prefijo SENTINEL-.
#     Llegan a docker solo por el entorno del proceso (docker --env NOMBRE, sin valor en los
#     argumentos) y nunca se escriben en el repositorio.
#   - El arnés no imprime credenciales: todo lo que muestra pasa por redact.

readonly IT_LABEL="fleet-it.run"
readonly IT_NAME_PREFIX="fleet-it"
readonly POSTGRES_IMAGE="${FLEET_IT_POSTGRES_IMAGE:-postgres:18}"
readonly READY_TIMEOUT_SECONDS="${FLEET_IT_READY_TIMEOUT:-180}"
readonly CONTAINER_INITDB_DIR="/docker-entrypoint-initdb.d"
# postgres:18 guarda los datos en /var/lib/postgresql/18/docker: el volumen va en el padre.
readonly CONTAINER_DATA_DIR="/var/lib/postgresql"
readonly INITDB_SCRIPT="${CONTAINER_INITDB_DIR}/10-fleet-roles.sh"
readonly SUPERUSER="postgres"
readonly MAINTENANCE_DATABASE="postgres"
readonly TEMPLATE_DATABASE="template1"
readonly LOOPBACK_HOST="127.0.0.1"
# 12 bytes aleatorios = 24 caracteres hexadecimales (los de los datos de prueba).
readonly RANDOM_TOKEN_BYTES=12

# Resultados de wait_for_server.
readonly WAIT_READY=0
readonly WAIT_EXITED=1
readonly WAIT_TIMEOUT=2

REPO_ROOT="$(cd "${HARNESS_DIR}/../../.." && pwd)"
readonly REPO_ROOT
readonly INITDB_SOURCE_DIR="${REPO_ROOT}/src/database/initdb"
readonly VERIFY_ROLES_SH="${REPO_ROOT}/src/database/scripts/verify-roles.sh"
readonly VERIFY_ROLES_SQL="${REPO_ROOT}/src/database/scripts/verify-roles.sql"
readonly SNAPSHOT_SQL="${HARNESS_DIR}/sql/catalog-snapshot.sql"
readonly SCRAM_VERIFIER_SQL="${HARNESS_DIR}/sql/scram-verifier.sql"
readonly COMPOSE_SHIM_DIR="${HARNESS_DIR}/compose-shim"

# Prepara el volumen de initdb dentro de Linux: los modos de archivo de un checkout de
# Windows no son fiables y I-23 necesita el script sin bit de ejecución.
# shellcheck disable=SC2016  # se expande en el contenedor
readonly INITDB_STAGING_SCRIPT='set -eu
tar -x -f - -C /target --no-same-owner --no-same-permissions
chown -R 0:0 /target
find /target -type d -exec chmod 0755 {} +
find /target -type f -exec chmod 0644 {} +
if [ "$1" = exec ]; then chmod 0755 /target/10-fleet-roles.sh; fi'

# Variables de ejecución (las fija harness_init).
RUN_ID=""
ISOLATED_LEVEL=0
WORK_DIR=""
STATE_DIR=""
SECRETS_DIR=""
SENTINEL_FILE=""
OUTPUTS_FILE=""
REAL_DOCKER=""
SHA256_TOOL=()
ISOLATED_RC=0

# ------------------------------------------------------------------ inicio y limpieza

harness_preflight() {
    local tool

    if (( BASH_VERSINFO[0] < 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] < 4) )); then
        printf 'initdb-roles: ERROR: se necesita bash 4.4 o posterior.\n' >&2
        return 1
    fi
    for tool in od tar grep diff tr cut; do
        command -v "${tool}" >/dev/null \
            || { printf 'initdb-roles: ERROR: falta la herramienta %s.\n' "${tool}" >&2; return 1; }
    done
    if command -v sha256sum >/dev/null; then
        SHA256_TOOL=(sha256sum)
    elif command -v shasum >/dev/null; then
        SHA256_TOOL=(shasum -a 256)
    else
        printf 'initdb-roles: ERROR: falta sha256sum (o shasum).\n' >&2
        return 1
    fi
    REAL_DOCKER="$(command -v docker || true)"
    [[ -n "${REAL_DOCKER}" ]] \
        || { printf 'initdb-roles: ERROR: no se encuentra docker; estas pruebas necesitan Docker.\n' >&2; return 1; }
    "${REAL_DOCKER}" info >/dev/null 2>&1 \
        || { printf 'initdb-roles: ERROR: el demonio de Docker no responde.\n' >&2; return 1; }
    for tool in "${INITDB_SOURCE_DIR}/10-fleet-roles.sh" "${VERIFY_ROLES_SH}" "${VERIFY_ROLES_SQL}" \
                "${SNAPSHOT_SQL}" "${SCRAM_VERIFIER_SQL}" "${COMPOSE_SHIM_DIR}/docker"; do
        [[ -r "${tool}" ]] \
            || { printf 'initdb-roles: ERROR: no se encuentra %s.\n' "${tool}" >&2; return 1; }
    done
}

harness_init() {
    RUN_ID="$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n')"
    WORK_DIR="$(mktemp -d)"
    chmod 700 "${WORK_DIR}"
    STATE_DIR="${WORK_DIR}/state"
    SECRETS_DIR="${WORK_DIR}/secrets"
    SENTINEL_FILE="${SECRETS_DIR}/sentinels"
    OUTPUTS_FILE="${SECRETS_DIR}/outputs.log"
    (umask 077 && mkdir -p "${STATE_DIR}" "${SECRETS_DIR}" && : > "${SENTINEL_FILE}" && : > "${OUTPUTS_FILE}")
    # Git Bash (Windows) reescribe argumentos y variables con forma de ruta POSIX al llamar a
    # docker.exe; aquí deben llegar tal cual. En Linux estas variables no tienen efecto.
    export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' MSYS2_ENV_CONV_EXCL='*'
    # El doble de "docker compose" (compose-shim/docker) llama al docker real.
    export FLEET_IT_REAL_DOCKER="${REAL_DOCKER}"
}

harness_cleanup() {
    local keep="$1"
    local ids=()

    [[ -n "${RUN_ID}" ]] || return 0
    if [[ "${keep}" == true ]]; then
        printf 'initdb-roles: --keep: contenedores y volúmenes con la etiqueta %s=%s; trabajo en %s\n' \
            "${IT_LABEL}" "${RUN_ID}" "${WORK_DIR}"
        return 0
    fi
    mapfile -t ids < <(docker_cli ps -aq --filter "label=${IT_LABEL}=${RUN_ID}" || true)
    (( ${#ids[@]} == 0 )) || docker_cli rm -f "${ids[@]}" >/dev/null || true
    mapfile -t ids < <(docker_cli volume ls -q --filter "label=${IT_LABEL}=${RUN_ID}" || true)
    (( ${#ids[@]} == 0 )) || docker_cli volume rm -f "${ids[@]}" >/dev/null || true
    rm -rf -- "${WORK_DIR}"
}

# Ejecuta "$@" en un subshell con errexit (un fallo detiene solo ese caso) y deja el código
# en ISOLATED_RC. Debe llamarse como sentencia simple: dentro de if, && o || bash ignora
# errexit también en el subshell.
run_isolated() {
    set +e
    (
        set -Eeuo pipefail
        ISOLATED_LEVEL="${BASH_SUBSHELL}"
        trap 'on_unexpected_error "$?" "${BASH_SOURCE[0]##*/}" "${LINENO}"' ERR
        "$@"
    )
    ISOLATED_RC=$?
    set -e
}

on_unexpected_error() {
    # Solo el nivel del caso: los fallos dentro de $(...) los trata quien los captura.
    (( BASH_SUBSHELL == ISOLATED_LEVEL )) || return 0
    printf '    FAIL error inesperado (código %s) en %s:%s\n' "$1" "$2" "$3" | redact >&2
}

# ------------------------------------------------------- estado, centinelas y salida

state_set() { (umask 077 && printf '%s' "$2" > "${STATE_DIR}/$1"); }
state_get() { cat -- "${STATE_DIR}/$1"; }
state_has() { [[ -f "${STATE_DIR}/$1" ]]; }

random_token() { # <prefijo>
    printf '%s%s' "$1" "$(od -An -N"${RANDOM_TOKEN_BYTES}" -tx1 /dev/urandom | tr -d ' \n')"
}

sha256_hex() { # <texto> (por stdin del proceso, nunca como argumento de un programa)
    local digest
    digest="$(printf '%s' "$1" | "${SHA256_TOOL[@]}")"
    printf '%s' "${digest%% *}"
}

add_sentinel() { # <nombre> <valor>
    (umask 077 && printf '%s=%s\n' "$1" "$2" >> "${SENTINEL_FILE}")
}

# Un verificador se vigila entero y también por partes (StoredKey, ServerKey).
add_verifier_sentinels() { # <nombre> <verificador>
    local name="$1" verifier="$2"
    local without_server_key="${verifier%:*}"

    add_sentinel "${name}" "${verifier}"
    add_sentinel "${name}_STORED_KEY" "${without_server_key##*\$}"
    add_sentinel "${name}_SERVER_KEY" "${verifier##*:}"
}

# Sustituye cada centinela por <NOMBRE>.
redact() {
    local text line name value

    text="$(cat)"
    while IFS= read -r line; do
        name="${line%%=*}"
        value="${line#*=}"
        if [[ -n "${value}" ]]; then
            text="${text//"${value}"/<${name}>}"
        fi
    done < "${SENTINEL_FILE}"
    printf '%s\n' "${text}"
}

# Guarda una salida capturada (scripts, verify-roles, logs) para la comprobación final de
# I-19: ningún centinela en nada de lo que se ha visto.
record_output() { printf '%s\n' "$1" >> "${OUTPUTS_FILE}"; }

note() { printf '    nota: %s\n' "$1" | redact; }

# --------------------------------------------------------------------- aserciones
# Cada aserción imprime "ok" o "FAIL" y, si falla, termina el caso (exit 1 del subshell).

pass_line() { printf '    ok   %s\n' "$1"; }

# Imprime el fallo (sin credenciales) y termina el caso. No se llama dentro de una tubería:
# allí exit solo cerraría el subshell de la tubería.
fail_case() { # <descripción> <detalle>
    { printf '    FAIL %s\n' "$1"; printf '%s\n' "$2" | sed 's/^/      /'; } | redact >&2
    exit 1
}

tail_of() { printf '%s\n' "$1" | tail -n "$2"; }

expect_equal() { # <descripción> <obtenido> <esperado>
    if [[ "$2" == "$3" ]]; then pass_line "$1"; return 0; fi
    fail_case "$1" "$(printf 'esperado: %s\nobtenido: %s' "$3" "$2")"
}

expect_same_text() { # <descripción> <antes> <después>
    if [[ "$2" == "$3" ]]; then pass_line "$1"; return 0; fi
    fail_case "$1" "$(diff <(printf '%s\n' "$2") <(printf '%s\n' "$3") || true)"
}

expect_contains() { # <descripción> <texto> <fragmento>
    if [[ "$2" == *"$3"* ]]; then pass_line "$1"; return 0; fi
    fail_case "$1" "$(printf 'falta: %s\nfinal de la salida:\n%s' "$3" "$(tail_of "$2" 15)")"
}

expect_not_contains() { # <descripción> <texto> <fragmento>
    if [[ "$2" != *"$3"* ]]; then pass_line "$1"; return 0; fi
    fail_case "$1" "no debería aparecer: $3"
}

expect_exit_code() { # <descripción> <obtenido> <esperado> [salida para el diagnóstico]
    if [[ "$2" == "$3" ]]; then pass_line "$1 (código $2)"; return 0; fi
    fail_case "$1" "$(printf 'código esperado %s, obtenido %s\n%s' "$3" "$2" "$(tail_of "${4-}" 15)")"
}

expect_nonzero() { # <descripción> <código>
    if [[ "$2" != 0 ]]; then pass_line "$1 (código $2)"; return 0; fi
    fail_case "$1" "se esperaba un código distinto de 0"
}

expect_sqlstate() { # <descripción> <código de psql> <salida> <SQLSTATE>
    if [[ "$2" != 0 && "$3" == *"ERROR:  $4:"* ]]; then pass_line "$1 ($4)"; return 0; fi
    fail_case "$1" "$(printf 'se esperaba ERROR %s; código %s\n%s' "$4" "$2" "$(tail_of "$3" 5)")"
}

expect_no_sentinels() { # <descripción> <texto>
    local line leaked=""

    while IFS= read -r line; do
        if [[ -n "${line#*=}" && "$2" == *"${line#*=}"* ]]; then
            leaked+="${line%%=*} "
        fi
    done < "${SENTINEL_FILE}"
    if [[ -z "${leaked}" ]]; then pass_line "$1"; return 0; fi
    fail_case "$1" "centinelas encontrados: ${leaked}"
}

# ------------------------------------------------------------------------ Docker

docker_cli() { "${REAL_DOCKER}" "$@"; }

container_name() { printf '%s-%s-%s' "${IT_NAME_PREFIX}" "${RUN_ID}" "$1"; }
volume_name() { printf '%s-%s-%s' "${IT_NAME_PREFIX}" "${RUN_ID}" "$1"; }

# docker <subcomando> --env N1 --env N2 ... <args>: los valores van en el entorno del
# proceso docker, leídos de un archivo NOMBRE=VALOR (0600, fuera del repositorio).
docker_with_env() { # <archivo de entorno> <subcomando> [args...]
    local env_file="$1" subcommand="$2"
    shift 2
    (
        line=""
        env_options=()
        while IFS= read -r line || [[ -n "${line}" ]]; do
            [[ -n "${line}" ]] || continue
            export "${line%%=*}=${line#*=}"
            env_options+=(--env "${line%%=*}")
        done < "${env_file}"
        docker_cli "${subcommand}" "${env_options[@]}" "$@"
    )
}

write_env_file() { # <archivo> [NOMBRE=VALOR...]
    local file="$1"
    shift
    (umask 077 && : > "${file}")
    if (( $# > 0 )); then
        printf '%s\n' "$@" >> "${file}"
    fi
}

ensure_initdb_volume() { # <exec|noexec>; imprime el nombre del volumen
    local mode="$1" volume

    volume="$(volume_name "initdb-${mode}")"
    if ! state_has "initdb-volume.${mode}"; then
        docker_cli volume create --label "${IT_LABEL}=${RUN_ID}" "${volume}" >/dev/null
        tar -C "${INITDB_SOURCE_DIR}" -cf - . \
            | docker_cli run --rm -i --network none --user 0 --entrypoint sh \
                --label "${IT_LABEL}=${RUN_ID}" --volume "${volume}:/target" \
                "${POSTGRES_IMAGE}" -c "${INITDB_STAGING_SCRIPT}" sh "${mode}" >/dev/null
        state_set "initdb-volume.${mode}" "${volume}"
    fi
    printf '%s' "${volume}"
}

# start_container --name <corto> [--env <archivo>] [--initdb exec|noexec|none]
#                 [--data <volumen corto>] [-- <comando del servidor>...]
start_container() {
    local short="" env_file="" initdb_mode="none" data_short=""
    local container data_volume initdb_volume

    while (( $# > 0 )); do
        case "$1" in
            --name) short="$2"; shift 2 ;;
            --env) env_file="$2"; shift 2 ;;
            --initdb) initdb_mode="$2"; shift 2 ;;
            --data) data_short="$2"; shift 2 ;;
            --) shift; break ;;
            *) printf 'start_container: opción desconocida: %s\n' "$1" >&2; return 2 ;;
        esac
    done
    [[ -n "${data_short}" ]] || data_short="${short}-data"
    container="$(container_name "${short}")"
    data_volume="$(volume_name "${data_short}")"
    if ! docker_cli volume inspect "${data_volume}" >/dev/null 2>&1; then
        docker_cli volume create --label "${IT_LABEL}=${RUN_ID}" "${data_volume}" >/dev/null
    fi
    local create_options=(--name "${container}" --label "${IT_LABEL}=${RUN_ID}" --network none
                          --volume "${data_volume}:${CONTAINER_DATA_DIR}")
    if [[ "${initdb_mode}" != none ]]; then
        initdb_volume="$(ensure_initdb_volume "${initdb_mode}")"
        # Solo lectura, como lo monta Compose (src/database/README.md, Ejecución).
        create_options+=(--volume "${initdb_volume}:${CONTAINER_INITDB_DIR}:ro")
    fi
    if [[ -n "${env_file}" ]]; then
        docker_with_env "${env_file}" create "${create_options[@]}" "${POSTGRES_IMAGE}" "$@" >/dev/null
    else
        docker_cli create "${create_options[@]}" "${POSTGRES_IMAGE}" "$@" >/dev/null
    fi
    docker_cli start "${container}" >/dev/null
}

# Espera a que el servidor definitivo acepte TCP (el temporal de initdb solo escucha en el
# socket) o a que el contenedor termine. Devuelve WAIT_READY, WAIT_EXITED o WAIT_TIMEOUT.
wait_for_server() { # <contenedor corto>
    local container waited=0 status

    container="$(container_name "$1")"
    while (( waited < READY_TIMEOUT_SECONDS )); do
        status="$(docker_cli inspect --format '{{.State.Status}}' "${container}")"
        case "${status}" in
            exited|dead) return "${WAIT_EXITED}" ;;
        esac
        if docker_cli exec "${container}" pg_isready --quiet --host "${LOOPBACK_HOST}" >/dev/null 2>&1; then
            return "${WAIT_READY}"
        fi
        sleep 1
        waited=$(( waited + 1 ))
    done
    return "${WAIT_TIMEOUT}"
}

container_exit_code() { docker_cli inspect --format '{{.State.ExitCode}}' "$(container_name "$1")"; }

server_log() { docker_cli logs "$(container_name "$1")" 2>&1; }

initdb_lines() { printf '%s\n' "$1" | grep '^fleet-initdb:' || true; }

last_initdb_line() { initdb_lines "$1" | tail -n 1; }

# -------------------------------------------------------------------------- psql

readonly PSQL_OPTIONS=(--no-psqlrc --quiet --no-align --tuples-only --set ON_ERROR_STOP=1
                       --set VERBOSITY=verbose)

# SQL por stdin, como superusuario por el socket. Antepone search_path sin public: el
# arnés también se ejecuta en bases donde fleet_owner pudo plantar objetos (I-18).
psql_super() { # <clúster> <base> [opciones de psql...]
    local cluster="$1" database="$2"
    shift 2
    { printf 'SET search_path = pg_catalog, pg_temp;\n'; cat; } \
        | docker_cli exec -i "$(container_name "${cluster}")" psql "${PSQL_OPTIONS[@]}" \
            --username "${SUPERUSER}" --dbname "${database}" "$@"
}

# SQL por stdin, como <rol> por TCP con SCRAM. La contraseña llega por el entorno.
psql_login() { # <clúster> <base> <rol> [contraseña; por defecto la vigente del clúster]
    local cluster="$1" database="$2" role="$3"
    local password="${4-}"

    [[ -n "${password}" ]] || password="$(state_get "${cluster}.password.${role}")"
    PGPASSWORD="${password}" docker_cli exec -i --env PGPASSWORD "$(container_name "${cluster}")" \
        psql "${PSQL_OPTIONS[@]}" --host "${LOOPBACK_HOST}" --username "${role}" --dbname "${database}"
}

# SQL por stdin, como <rol> por el socket (trust en la imagen: no hace falta contraseña).
psql_socket() { # <clúster> <base> <rol>
    docker_cli exec -i "$(container_name "$1")" psql "${PSQL_OPTIONS[@]}" --username "$3" --dbname "$2"
}

current_user_of() { # <clúster> <base> <rol> [contraseña]
    printf 'SELECT current_user;\n' | psql_login "$@"
}

cluster_database() { state_get "$1.database"; }

password_fingerprint() { # <clúster> <rol>: SHA-256 de rolpassword (nunca el valor)
    psql_super "$1" "${MAINTENANCE_DATABASE}" --set "role_name=$2" <<'SQL'
SELECT pg_catalog.encode(pg_catalog.sha256(pg_catalog.convert_to(a.rolpassword, 'UTF8')), 'hex')
  FROM pg_catalog.pg_authid AS a
 WHERE a.rolname = :'role_name';
SQL
}

password_prefix() { # <clúster> <rol>
    psql_super "$1" "${MAINTENANCE_DATABASE}" --set "role_name=$2" <<'SQL'
SELECT pg_catalog.left(a.rolpassword, 14) FROM pg_catalog.pg_authid AS a WHERE a.rolname = :'role_name';
SQL
}

postgres_datacl() { # <clúster>
    psql_super "$1" "${MAINTENANCE_DATABASE}" <<'SQL'
SELECT COALESCE(d.datacl::text, 'NULL') FROM pg_catalog.pg_database AS d WHERE d.datname = 'postgres';
SQL
}

catalog_snapshot() { # <clúster>
    local cluster="$1" database

    database="$(cluster_database "${cluster}")"
    psql_super "${cluster}" "${database}" --set scope=app < "${SNAPSHOT_SQL}"
    psql_super "${cluster}" "${TEMPLATE_DATABASE}" --set scope=template < "${SNAPSHOT_SQL}"
}

# ----------------------------------------------------- scripts bajo prueba (sin copiarlos)

# Repite 10-fleet-roles.sh como indica src/database/README.md (docker compose exec db ...).
run_initdb_script() { # <clúster> [--env <archivo>] [--unset <VARIABLE>]...
    local cluster="$1"
    shift
    local env_file="" unset_options=()

    while (( $# > 0 )); do
        case "$1" in
            --env) env_file="$2"; shift 2 ;;
            --unset) unset_options+=(-u "$2"); shift 2 ;;
            *) printf 'run_initdb_script: opción desconocida: %s\n' "$1" >&2; return 2 ;;
        esac
    done
    local command=(exec "$(container_name "${cluster}")" env "${unset_options[@]}" "${INITDB_SCRIPT}")
    if [[ -n "${env_file}" ]]; then
        docker_with_env "${env_file}" "${command[@]}"
    else
        docker_cli "${command[@]}"
    fi
}

# verify-roles.sh --compose real, con un doble de "docker compose exec -T db" que apunta al
# contenedor del clúster (compose-shim/docker). No hay Compose hasta TASK-009.
run_verify_roles() { # <clúster> [opciones de verify-roles.sh]
    local cluster="$1"
    shift
    FLEET_IT_DB_CONTAINER="$(container_name "${cluster}")" PATH="${COMPOSE_SHIM_DIR}:${PATH}" \
        bash "${VERIFY_ROLES_SH}" --compose "$@"
}

# verify-roles.sql directamente sobre una base cualquiera (I-13, I-20), con las mismas
# opciones de psql que usa verify-roles.sh.
run_verify_sql() { # <clúster> <base> <scope> <expect_test_role on|off>
    docker_cli exec -i "$(container_name "$1")" psql --no-psqlrc --no-password --quiet \
        --set ON_ERROR_STOP=1 --set "scope=$3" --set "expect_test_role=$4" \
        --username "${SUPERUSER}" --dbname "$2" < "${VERIFY_ROLES_SQL}"
}
