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

# Antes de las dos pasadas: sin POSTGRES_DB en db no hay base de la aplicación
# (initdb/10-fleet-roles.sh la exige) y es un error de uso, no un FAIL (CA-13, ISSUE-050).
# Solo lee el entorno del contenedor; no consulta la base.
require_compose_app_database() {
    local answer

    # shellcheck disable=SC2016  # la variable se expande en el contenedor, no aquí
    answer="$(cd "${REPO_ROOT}" && docker compose exec -T db \
        sh -c 'if [ -n "${POSTGRES_DB:-}" ]; then echo defined; else echo undefined; fi')" \
        || { printf 'verify-roles: ERROR: no se pudo consultar el servicio db (¿está levantada la pila?).\n' >&2; exit 1; }
    case "${answer}" in
        defined) ;;
        undefined) die "el servicio db no define POSTGRES_DB." ;;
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
        # La base y el usuario se resuelven con las variables del propio contenedor db.
        # Sin POSTGRES_DB no hay base de la aplicación (initdb/10-fleet-roles.sh la exige).
        # shellcheck disable=SC2016  # las variables se expanden en el contenedor, no aquí
        (cd "${REPO_ROOT}" && docker compose exec -T db sh -c '
            app_marker="$1"; database_name="$2"; shift 2
            if [ "${database_name}" = "${app_marker}" ]; then
                if [ -z "${POSTGRES_DB:-}" ]; then
                    echo "verify-roles: ERROR: el servicio db no define POSTGRES_DB." >&2
                    exit 2
                fi
                database_name="${POSTGRES_DB}"
            fi
            exec psql --username "${POSTGRES_USER:-postgres}" --dbname "${database_name}" "$@"
        ' sh "${CONTAINER_APP_DATABASE}" "${database_name}" "${psql_options[@]}") < "${SQL_FILE}"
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
