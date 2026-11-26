#!/usr/bin/env bash
# E-72 a E-77: verify-roles.sh con psql y docker falsos.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"

run_verify() { # <argumentos de verify-roles.sh>
    run_clean bash "${VERIFY_SCRIPT}" "$@"
}
pass_options() { # <N>
    has_arg "$1" --no-psqlrc && has_arg "$1" --no-password && has_pair "$1" --set ON_ERROR_STOP=1
}

# ---- E-72: uso incorrecto -> 2 y sin consultar nada
new_case; run_verify --foo
check_eq E-72 "opción desconocida: código 2" "${RC}" 2
check_contains E-72 "opción desconocida: mensaje" "${ERR}" "opción desconocida: --foo"
check_eq E-72 "opción desconocida: 0 llamadas" "$(call_count)" 0

new_case; run_verify --database
check_eq E-72 "--database sin valor: código 2" "${RC}" 2
check_contains E-72 "--database sin valor: mensaje" "${ERR}" "--database necesita un nombre"
check_eq E-72 "--database sin valor: 0 llamadas" "$(call_count)" 0

new_case; run_verify
check_eq E-72 "sin base indicada: código 2" "${RC}" 2
check_contains E-72 "sin base indicada: mensaje" "${ERR}" "indica la base"
check_eq E-72 "sin base indicada: 0 llamadas" "$(call_count)" 0

# ---- E-73: ayuda
new_case; run_verify -h
check_eq E-73 "-h: código 0" "${RC}" 0
check_contains E-73 "-h: muestra el uso" "${OUT}" "Uso:"
check_eq E-73 "-h: 0 llamadas" "$(call_count)" 0

# ---- E-74: dos pasadas con psql sano
new_case; run_verify --database fleetdb
check_eq E-74 "código 0" "${RC}" 0
check_contains E-74 "stdout con PASS" "${OUT}" "PASS"
check_eq E-74 "2 llamadas" "$(call_count)" 2
check_cmd E-74 "pasada 1: base de la aplicación" has_pair 1 --dbname fleetdb
check_cmd E-74 "pasada 1: scope=app" has_pair 1 --set scope=app
check_cmd E-74 "pasada 1: expect_test_role=off" has_pair 1 --set expect_test_role=off
check_cmd E-74 "pasada 2: template1" has_pair 2 --dbname template1
check_cmd E-74 "pasada 2: scope=template" has_pair 2 --set scope=template
check_cmd E-74 "pasada 2: expect_test_role=off" has_pair 2 --set expect_test_role=off
check_cmd E-74 "pasada 1: opciones de seguridad" pass_options 1
check_cmd E-74 "pasada 2: opciones de seguridad" pass_options 2

new_case; set_env PGDATABASE fleetdb; run_verify
check_eq E-74 "PGDATABASE sustituye a --database: código 0" "${RC}" 0
check_cmd E-74 "PGDATABASE: pasada 1 contra fleetdb" has_pair 1 --dbname fleetdb

# ---- E-75: --expect-test-role
new_case; run_verify --database fleetdb --expect-test-role
check_eq E-75 "código 0" "${RC}" 0
check_cmd E-75 "pasada 1: expect_test_role=on" has_pair 1 --set expect_test_role=on
check_cmd E-75 "pasada 2: expect_test_role=on" has_pair 2 --set expect_test_role=on

# ---- E-76: las dos pasadas se ejecutan siempre
for failing_call in 1 2; do
    new_case; fake_exit "${failing_call}" 3; run_verify --database fleetdb
    check_eq E-76 "falla la pasada ${failing_call}: código 1" "${RC}" 1
    check_eq E-76 "falla la pasada ${failing_call}: se ejecutan las 2" "$(call_count)" 2
    check_contains E-76 "falla la pasada ${failing_call}: FAIL en stderr" "${ERR}" "FAIL"
    check_not_contains E-76 "falla la pasada ${failing_call}: sin PASS" "${OUT}" "PASS"
done

# ---- E-77 y CA-13: --compose con docker falso (ejecuta el comando "en el contenedor")
new_case; set_env FLEET_APP_PASSWORD "${P_APP}"; set_env POSTGRES_DB fleetdb; run_verify --compose
check_eq E-77 "código 0" "${RC}" 0
check_eq E-77 "2 llamadas a psql dentro del contenedor" "$(call_count)" 2
mapfile -d '' -t DOCKER_ARGS < "${ST}/docker.args"
check_eq E-77 "docker compose exec -T db" "${DOCKER_ARGS[*]:0:4}" "compose exec -T db"
check_eq E-77 "cwd de docker = raíz del repositorio" "$(cd "$(<"${ST}/docker.cwd")" && pwd)" "${REPO_ROOT}"
check_not_contains E-77 "ningún argumento de docker contiene credenciales" "${DOCKER_ARGS[*]}" "${P_APP}"
marker_pairs="$(printf '%s\n' "${DOCKER_ARGS[@]}" | grep -c '^@app$')"
check_eq E-77 "primera pasada con el marcador @app (dos veces: marcador y base), segunda con @app y template1" "${marker_pairs}" 3
check_contains E-77 "segunda pasada contra template1" "$(printf '%s ' "${DOCKER_ARGS[@]}")" "@app template1"
check_cmd E-77 "psql de la pasada 1 contra POSTGRES_DB del contenedor" has_pair 1 --dbname fleetdb
check_cmd E-77 "psql de la pasada 2 contra template1" has_pair 2 --dbname template1
check_cmd E-77 "psql como superusuario del contenedor" has_pair 1 --username postgres

# CA-13: si db no define POSTGRES_DB sale con 2 y sin consultar nada (I-24).
new_case; unset_env POSTGRES_DB; run_verify --compose
check_contains CA-13 "--compose sin POSTGRES_DB: mensaje" "${ERR}" "no define POSTGRES_DB"
check_eq CA-13 "--compose sin POSTGRES_DB: código 2 (CA-13, I-24)" "${RC}" 2
check_eq CA-13 "--compose sin POSTGRES_DB: sin consultas" "$(call_count)" 0

finish
