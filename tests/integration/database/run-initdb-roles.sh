#!/usr/bin/env bash
# Pruebas de integración de TASK-008 (escenarios I-01 a I-24 de
# project-management/tasks/TASK-008.md): src/database/initdb/ y src/database/scripts/
# verify-roles.* contra la imagen postgres:18 real, en contenedores desechables.
#
# Uso:
#   bash tests/integration/database/run-initdb-roles.sh [--only I-01,I-03] [--keep] [--list]
#
#   --only <IDs>  ejecuta solo esos escenarios (separados por comas), en el orden fijo.
#   --keep        no borra contenedores, volúmenes ni el directorio de trabajo (depuración;
#                 el directorio contiene las credenciales sintéticas de la ejecución).
#   --list        lista los escenarios y sale.
#
# Entorno: FLEET_IT_POSTGRES_IMAGE (por defecto postgres:18; usa la misma imagen fijada
# por digest que el servicio db) y FLEET_IT_READY_TIMEOUT (segundos, por defecto 180).
# Necesita Docker y bash 4.4+. No necesita compose.yaml (ver README.md de este directorio).
#
# Código de salida: 0 si todos los escenarios pasan, 1 si alguno falla, 2 si no se puede
# ejecutar (uso incorrecto, sin Docker, faltan archivos).

set -Eeuo pipefail

HARNESS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly HARNESS_DIR

# shellcheck source=lib/harness.sh
source "${HARNESS_DIR}/lib/harness.sh"
# shellcheck source=lib/clusters.sh
source "${HARNESS_DIR}/lib/clusters.sh"
# shellcheck source=lib/cases-bootstrap.sh
source "${HARNESS_DIR}/lib/cases-bootstrap.sh"
# shellcheck source=lib/cases-credentials.sh
source "${HARNESS_DIR}/lib/cases-credentials.sh"
# shellcheck source=lib/cases-idempotence.sh
source "${HARNESS_DIR}/lib/cases-idempotence.sh"
# shellcheck source=lib/cases-privileges.sh
source "${HARNESS_DIR}/lib/cases-privileges.sh"

readonly EXIT_ALL_PASSED=0
readonly EXIT_SOME_FAILED=1
readonly EXIT_CANNOT_RUN=2

# ID|clúster (none: el caso crea sus contenedores)|función|título. Orden de ejecución fijo:
# los casos que repiten el script o rotan credenciales van al final de cada clúster.
readonly CASES=(
    "I-01|dev|case_i01_initdb_dev|Volumen vacío y ENV_DEV: listo, atributos, pertenencias y verify-roles"
    "I-03|dev|case_i03_tcp_logins|Inicio de sesión por TCP con SCRAM; rolpassword de fleet_owner = V_OK"
    "I-11|dev|case_i11_set_role|SET ROLE: fleet_app 42501; fleet_owner a fleet_odometer_writer sí"
    "I-14|dev|case_i14_least_privilege_on_database_and_schema|Sin CONNECT para PUBLIC; fleet_app no crea objetos"
    "I-15|dev|case_i15_default_privileges_on_new_objects|Privilegios por defecto sobre tabla, secuencia y función nuevas"
    "I-16|dev|case_i16_maintenance_database_untouched|La base postgres conserva el CONNECT de PUBLIC"
    "I-12|dev|case_i12_type3_migration_as_owner|Migración del tipo 3 simulada como fleet_owner (ISSUE-044)"
    "I-13|dev|case_i13_test_role_creates_test_database|fleet_test crea test_ci y crea objetos solo con SET ROLE"
    "I-20|dev|case_i20_new_database_inherits_template|Una base nueva hereda de template1"
    "I-17|dev|case_i17_verify_roles_is_read_only|verify-roles.sh no cambia nada y es repetible"
    "I-06|dev|case_i06_repeat_is_idempotent|Repetición con las mismas variables (y sin FLEET_TEST_PASSWORD)"
    "I-09|dev|case_i09_verify_roles_detects_mutations|verify-roles.sh detecta las mutaciones M-01 a M-12"
    "I-08|dev|case_i08_repeat_fixes_drift|La repetición corrige una deriva manual"
    "I-18|dev|case_i18_planted_operators_are_not_invoked|Operadores plantados en public no se invocan (ISSUE-042)"
    "I-22|dev|case_i22_failure_and_recovery|Fallo de psql en template1 y recuperación"
    "I-05|dev|case_i05_unrecognized_verifier_rolls_back|01-roles.sql con un verificador no reconocido se deshace"
    "I-07|dev|case_i07_credential_rotation|Rotación de credenciales"
    "I-19|dev|case_i19_no_secrets_in_logs|Ningún centinela en el log, pg_stat_statements ni salidas"
    "I-02|prod|case_i02_initdb_production|Volumen vacío y ENV_OK (producción)"
    "I-24|prod|case_i24_verify_roles_without_database|db recreado sin POSTGRES_DB: verify-roles.sh da 2"
    "I-04|md5|case_i04_scram_with_md5_server|password_encryption=md5: fleet_app y fleet_test en SCRAM"
    "I-21|mixedcase|case_i21_mixed_case_database|POSTGRES_DB=Fleet-App"
    "I-23|noexec|case_i23_initdb_sourced|Script sin bit de ejecución (source)"
    "I-10|none|case_i10_initdb_rejects_invalid_environment|initdb aborta sin POSTGRES_DB o con FLEET_OWNER_PASSWORD"
)

selected_ids=""
keep_resources=false
result_lines=()
failed_count=0
passed_count=0

usage() {
    sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

list_cases() {
    local entry id cluster function_name title

    for entry in "${CASES[@]}"; do
        IFS='|' read -r id cluster function_name title <<< "${entry}"
        printf '%s  [%s]  %s\n' "${id}" "${cluster}" "${title}"
    done
}

is_known_id() { # <ID>
    local entry
    for entry in "${CASES[@]}"; do
        [[ "${entry%%|*}" != "$1" ]] || return 0
    done
    return 1
}

parse_arguments() {
    local id

    while (( $# > 0 )); do
        case "$1" in
            --only)
                (( $# >= 2 )) || { printf 'initdb-roles: --only necesita una lista de IDs.\n' >&2; exit "${EXIT_CANNOT_RUN}"; }
                selected_ids=",$2,"
                shift
                ;;
            --keep) keep_resources=true ;;
            --list) list_cases; exit "${EXIT_ALL_PASSED}" ;;
            -h|--help) usage; exit "${EXIT_ALL_PASSED}" ;;
            *) printf 'initdb-roles: opción desconocida: %s (usa --help).\n' "$1" >&2; exit "${EXIT_CANNOT_RUN}" ;;
        esac
        shift
    done
    if [[ -n "${selected_ids}" ]]; then
        local ids=()
        IFS=',' read -r -a ids <<< "${selected_ids#,}"
        for id in "${ids[@]}"; do
            [[ -z "${id}" ]] || is_known_id "${id}" \
                || { printf 'initdb-roles: escenario desconocido: %s (usa --list).\n' "${id}" >&2; exit "${EXIT_CANNOT_RUN}"; }
        done
    fi
}

is_selected() { # <ID>
    [[ -z "${selected_ids}" || "${selected_ids}" == *",$1,"* ]]
}

record_result() { # <ID> <PASS|FAIL> <título>
    result_lines+=("$2  $1  $3")
    if [[ "$2" == PASS ]]; then
        passed_count=$(( passed_count + 1 ))
    else
        failed_count=$(( failed_count + 1 ))
    fi
}

run_case() { # <ID> <clúster> <función> <título>
    local id="$1" cluster="$2" function_name="$3" title="$4"

    printf '\n%s %s\n' "${id}" "${title}"
    if [[ "${cluster}" != none ]]; then
        ensure_cluster "${cluster}"
        if [[ "$(cluster_status "${cluster}")" != ready ]]; then
            printf '    FAIL el clúster %s no está disponible (%s)\n' "${cluster}" "$(cluster_status "${cluster}")" >&2
            record_result "${id}" FAIL "${title}"
            return 0
        fi
    fi
    run_isolated "${function_name}"
    if (( ISOLATED_RC == 0 )); then
        record_result "${id}" PASS "${title}"
    else
        record_result "${id}" FAIL "${title}"
    fi
}

print_summary() {
    local line

    printf '\nResumen (TASK-008, integración de initdb):\n'
    for line in "${result_lines[@]}"; do
        printf '  %s\n' "${line}"
    done
    printf 'initdb-roles: %d PASS, %d FAIL\n' "${passed_count}" "${failed_count}"
}

main() {
    local entry id cluster function_name title

    parse_arguments "$@"
    harness_preflight || exit "${EXIT_CANNOT_RUN}"
    harness_init
    trap 'harness_cleanup "${keep_resources}"' EXIT
    printf 'initdb-roles: ejecución %s con %s\n' "${RUN_ID}" "${POSTGRES_IMAGE}"

    run_isolated start_reference_cluster
    (( ISOLATED_RC == 0 )) || exit "${EXIT_CANNOT_RUN}"
    run_isolated generate_base_credentials
    (( ISOLATED_RC == 0 )) || exit "${EXIT_CANNOT_RUN}"

    for entry in "${CASES[@]}"; do
        IFS='|' read -r id cluster function_name title <<< "${entry}"
        if is_selected "${id}"; then
            run_case "${id}" "${cluster}" "${function_name}" "${title}"
        fi
    done

    print_summary
    if (( failed_count > 0 )); then
        exit "${EXIT_SOME_FAILED}"
    fi
    exit "${EXIT_ALL_PASSED}"
}

main "$@"
