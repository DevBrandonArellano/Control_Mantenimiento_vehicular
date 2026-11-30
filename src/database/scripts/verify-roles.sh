#!/usr/bin/env bash
# Comprueba roles, pertenencias y privilegios de PostgreSQL con verify-roles.sql, en la base
# de la aplicación (clúster + base) y en template1 (lo que heredan las bases test_*).
# Solo lee catálogos. Sale con 0 si todo es PASS, con 1 si algo falla y con 2 ante un error
# de uso (sin consultar la base).
#
# Uso:
#   verify-roles.sh [--compose] [--expect-test-role] [--database <nombre>]
#
#   --compose            ejecuta psql dentro del servicio db de Docker Compose
#                        (docker compose exec -T db), como su superusuario y contra
#                        POSTGRES_DB del contenedor. Se lanza desde cualquier directorio del
#                        repositorio con la pila levantada. Si db no define POSTGRES_DB,
#                        sale con 2 sin consultar la base.
#                        POSTGRES_DB y POSTGRES_USER deben llegar a db como variables
#                        normales: docker compose exec no pasa por el entrypoint de la
#                        imagen y no resuelve POSTGRES_DB_FILE ni POSTGRES_USER_FILE.
#                        Si db solo define una de ellas como _FILE, también sale con 2.
#                        Depende de la autenticación local trust de la imagen postgres:18
#                        (psql por el socket del contenedor, sin contraseña).
#   --expect-test-role   desarrollo y pruebas: fleet_test debe existir. Sin esta opción
#                        (producción) fleet_test no debe existir.
#   --database <nombre>  sin --compose (juntas son un error de uso): base de la aplicación
#                        (por defecto PGDATABASE).
#                        La conexión usa las variables estándar de libpq (PGHOST, PGPORT,
#                        PGUSER, PGPASSWORD o ~/.pgpass); no se pasan contraseñas por
#                        argumentos.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly SQL_FILE="${SCRIPT_DIR}/verify-roles.sql"
readonly REPO_ROOT="${SCRIPT_DIR}/../../.."
readonly TEMPLATE_DATABASE="template1"
# Marcador que el modo --compose sustituye por POSTGRES_DB dentro del contenedor.
readonly CONTAINER_APP_DATABASE="@app"
# Código con el que el respaldo de run_verify sale del contenedor si falta POSTGRES_DB
# (EX_CONFIG de sysexits.h; psql solo usa 0 a 3 y docker, 1 y 125 a 127). Se traduce al 2
# de error de uso, no a un FAIL (ISSUE-074).
readonly CONTAINER_MISSING_DATABASE_EXIT=78
readonly MISSING_DATABASE_MESSAGE="el servicio db no define POSTGRES_DB."

use_compose=false
database_option_given=false
expect_test_role=off
app_database="${PGDATABASE:-}"

usage() {
    printf 'Uso: %s [--compose] [--expect-test-role] [--database <nombre>]\n' "${0##*/}"
    printf 'Detalle de las opciones en la cabecera del script y en src/database/README.md.\n'
}

die() {
    printf 'verify-roles: ERROR: %s\n' "$1" >&2
    exit 2
}

parse_arguments() {
    while (( $# > 0 )); do
        case "$1" in
            --compose) use_compose=true ;;
            --expect-test-role) expect_test_role=on ;;
            --database)
                (( $# >= 2 )) || die "--database necesita un nombre."
                app_database="$2"
                database_option_given=true
                shift
                ;;
            -h|--help) usage; exit 0 ;;
            *) die "opción desconocida: $1 (usa --help)." ;;
        esac
        shift
    done
    # En --compose la base es la POSTGRES_DB del contenedor: no se ignora --database en
    # silencio (ISSUE-051).
    if [[ "${use_compose}" == true && "${database_option_given}" == true ]]; then
        die "--compose y --database no se pueden usar a la vez: con --compose la base es la POSTGRES_DB del servicio db."
    fi
}

file_only_message() {
    local var_name="$1"

    printf 'el servicio db no define %s como variable normal (solo %s_FILE, que docker compose exec no resuelve): defínela también como %s.' \
        "${var_name}" "${var_name}" "${var_name}"
}

# Antes de las dos pasadas: sin POSTGRES_DB en db no hay base de la aplicación
# (initdb/10-fleet-roles.sh la exige) y es un error de uso, no un FAIL (CA-13, ISSUE-050).
# Solo lee el entorno del contenedor; no consulta la base. docker compose exec no resuelve
# POSTGRES_DB_FILE ni POSTGRES_USER_FILE (lo hace el entrypoint de la imagen solo al
# arrancar): si db solo las define así, se dice en vez de consultar sin base o como el
# superusuario postgres (ISSUE-072). < /dev/null: exec -T no consume el stdin del llamador.
require_compose_app_database() {
    local answer

    # shellcheck disable=SC2016  # las variables se expanden en el contenedor, no aquí
    answer="$(cd "${REPO_ROOT}" && docker compose exec -T db sh -c '
            if [ -n "${POSTGRES_DB:-}" ]; then
                if [ -z "${POSTGRES_USER:-}" ] && [ -n "${POSTGRES_USER_FILE:-}" ]; then
                    echo user-file-only
                else
                    echo ready
                fi
            elif [ -n "${POSTGRES_DB_FILE:-}" ]; then echo database-file-only
            else echo missing-database
            fi' < /dev/null)" \
        || { printf 'verify-roles: ERROR: no se pudo consultar el servicio db (¿está levantada la pila?).\n' >&2; exit 1; }
    case "${answer}" in
        ready) ;;
        missing-database) die "${MISSING_DATABASE_MESSAGE}" ;;
        database-file-only) die "$(file_only_message POSTGRES_DB)" ;;
        user-file-only) die "$(file_only_message POSTGRES_USER)" ;;
        *) printf 'verify-roles: ERROR: respuesta inesperada del servicio db.\n' >&2; exit 1 ;;
    esac
}

# run_verify <base> <scope>
run_verify() {
    local database_name="$1"
    local scope="$2"
    local psql_options=(--no-psqlrc --no-password --quiet --set ON_ERROR_STOP=1
                        --set "scope=${scope}" --set "expect_test_role=${expect_test_role}")

    if [[ "${use_compose}" == true ]]; then
        local exit_code=0
        # La base y el usuario se resuelven con las variables del propio contenedor db.
        # Respaldo de require_compose_app_database: si POSTGRES_DB faltara aquí, psql no debe
        # conectarse con --dbname vacío (iría a la base del superusuario); sale con un código
        # propio que se traduce al 2 de error de uso, no a un FAIL (ISSUE-074).
        # shellcheck disable=SC2016  # las variables se expanden en el contenedor, no aquí
        (cd "${REPO_ROOT}" && docker compose exec -T db sh -c '
            app_marker="$1"; database_name="$2"; missing_database_exit="$3"; shift 3
            if [ "${database_name}" = "${app_marker}" ]; then
                [ -n "${POSTGRES_DB:-}" ] || exit "${missing_database_exit}"
                database_name="${POSTGRES_DB}"
            fi
            exec psql --username "${POSTGRES_USER:-postgres}" --dbname "${database_name}" "$@"
        ' sh "${CONTAINER_APP_DATABASE}" "${database_name}" "${CONTAINER_MISSING_DATABASE_EXIT}" \
            "${psql_options[@]}") < "${SQL_FILE}" || exit_code=$?
        (( exit_code != CONTAINER_MISSING_DATABASE_EXIT )) || die "${MISSING_DATABASE_MESSAGE}"
        return "${exit_code}"
    else
        psql --dbname "${database_name}" "${psql_options[@]}" < "${SQL_FILE}"
    fi
}

main() {
    parse_arguments "$@"
    [[ -r "${SQL_FILE}" ]] || die "no se encuentra ${SQL_FILE}."

    local target_app_database
    if [[ "${use_compose}" == true ]]; then
        require_compose_app_database
        target_app_database="${CONTAINER_APP_DATABASE}"
    else
        [[ -n "${app_database}" ]] || die "indica la base con --database o PGDATABASE."
        target_app_database="${app_database}"
    fi

    local status=0
    run_verify "${target_app_database}" app || status=1
    run_verify "${TEMPLATE_DATABASE}" template || status=1

    if (( status != 0 )); then
        printf 'verify-roles: FAIL (revisa las líneas FAIL anteriores)\n' >&2
        exit 1
    fi
    printf 'verify-roles: PASS en la base de la aplicación y en %s\n' "${TEMPLATE_DATABASE}"
}

main "$@"
