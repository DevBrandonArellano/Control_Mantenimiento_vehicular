#!/usr/bin/env bash
# ISSUE-050 y ISSUE-051 (CA-13, I-24, E-72b): verify-roles.sh --compose y combinación de
# opciones, con psql y docker falsos. Integrado desde src/database/tests/.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"

run_verify() { run_clean bash "${VERIFY_SCRIPT}" "$@"; }
docker_call_count() { # número de llamadas a docker compose exec
    [[ -f "${ST}/docker.args" ]] || { echo 0; return; }
    tr '\0' '\n' < "${ST}/docker.args" | grep -c '^compose$'
}

# ISSUE-050 (CA-13, I-24): --compose sin POSTGRES_DB en db -> 2 sin consultar la base y
# sin la pasada de template1.
for extra in "" --expect-test-role; do
    new_case; unset_env POSTGRES_DB; run_verify --compose ${extra}
    check_eq ISSUE-050 "--compose ${extra} sin POSTGRES_DB: código 2" "${RC}" 2
    check_contains ISSUE-050 "--compose ${extra} sin POSTGRES_DB: mensaje" "${ERR}" "no define POSTGRES_DB"
    check_eq ISSUE-050 "--compose ${extra} sin POSTGRES_DB: 0 llamadas a psql" "$(call_count)" 0
    check_eq ISSUE-050 "--compose ${extra} sin POSTGRES_DB: solo la lectura del entorno de db" "$(docker_call_count)" 1
    check_not_contains ISSUE-050 "--compose ${extra} sin POSTGRES_DB: sin pasada de template1" \
        "$(tr '\0' ' ' < "${ST}/docker.args")" template1
    check_not_contains ISSUE-050 "--compose ${extra} sin POSTGRES_DB: sin FAIL" "${ERR}" "FAIL"
done
new_case; set_env POSTGRES_DB fleetdb; run_verify --compose
check_eq ISSUE-050 "--compose con POSTGRES_DB: código 0" "${RC}" 0
check_eq ISSUE-050 "--compose con POSTGRES_DB: 2 pasadas de psql" "$(call_count)" 2

# ISSUE-051 (E-72b): --compose y --database a la vez -> 2 sin llamar a psql ni a docker.
declare -a COMBINED_ARGS=(
    "--compose --database fleetdb"
    "--database fleetdb --compose"
    "--expect-test-role --compose --database fleetdb"
    "--database fleetdb --expect-test-role --compose"
)
for combined in "${COMBINED_ARGS[@]}"; do
    new_case; set_env POSTGRES_DB fleetdb
    # shellcheck disable=SC2086  # se parten a propósito en argumentos
    run_verify ${combined}
    check_eq E-72b "${combined}: código 2" "${RC}" 2
    check_contains E-72b "${combined}: nombra --compose y --database" "${ERR}" "--compose y --database"
    check_eq E-72b "${combined}: 0 llamadas a psql" "$(call_count)" 0
    check_eq E-72b "${combined}: 0 llamadas a docker" "$(docker_call_count)" 0
done

finish
