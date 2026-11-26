#!/usr/bin/env bash
# E-41, E-42, E-50 a E-54, E-60 a E-66, E-70, E-71: orden, opciones, secretos y fallos de
# las llamadas a psql de 10-fleet-roles.sh (psql falso).
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"

COMMON_OPTIONS=(--no-psqlrc --no-password --quiet)

all_calls_have() { # <opción>...: cada llamada lleva todas las opciones y ON_ERROR_STOP=1
    local n option total; total="$(call_count)"
    for ((n = 1; n <= total; n++)); do
        for option in "$@"; do has_arg "${n}" "${option}" || return 1; done
        has_pair "${n}" --set ON_ERROR_STOP=1 || return 1
    done
}
all_calls_env_equal() { # <VAR> <valor>
    local n total; total="$(call_count)"
    for ((n = 1; n <= total; n++)); do [[ "$(call_env "${n}" "$1")" == "$2" ]] || return 1; done
}
files_in_order() { # nombres esperados por llamada
    local n=1 expected
    for expected in "$@"; do
        [[ "$(call_file "${n}")" == "${expected}" ]] || return 1
        n=$((n + 1))
    done
}
expect_no_listo() { # <id> <descripción>
    check_not_contains "$1" "$2: sin listo" "${OUT}" "fleet-initdb: listo"
    check_not_contains "$1" "$2: sin AVISO" "${OUT}" "AVISO"
}

# ---- E-50: secuencia completa sin FLEET_TEST_PASSWORD
new_case; fake_query f; run_init
check_eq E-50 "código 0" "${RC}" 0
check_eq E-50 "exactamente 5 llamadas" "$(call_count)" 5
check_cmd E-50 "orden 01 -> consulta -> 03 -> 04 -> 04" files_in_order \
    01-roles.sql query-role-exists.sql 03-app-database-acl.sql 04-schema-privileges.sql 04-schema-privileges.sql
for n in 1 2 3 4; do check_cmd E-50 "llamada ${n} contra fleetdb" has_pair "${n}" --dbname fleetdb; done
check_cmd E-50 "llamada 5 contra template1" has_pair 5 --dbname template1
check_cmd E-50 "01 con --single-transaction" has_arg 1 --single-transaction
check_cmd E-50 "consulta con --tuples-only" has_arg 2 --tuples-only
check_cmd E-50 "consulta con --no-align" has_arg 2 --no-align
check_cmd E-50 "consulta con role_name=fleet_test" has_pair 2 --set role_name=fleet_test
check_cmd E-50 "03 con app_database=fleetdb" has_pair 3 --set app_database=fleetdb
for n in 1 3 4 5; do check_cmd E-50 "llamada ${n} con --single-transaction" has_arg "${n}" --single-transaction; done
check_eq E-50 "última línea listo" "${OUT##*$'\n'}" "fleet-initdb: listo"
check_not_contains E-50 "sin AVISO" "${OUT}${ERR}" "AVISO"

# ---- E-51: PGHOST/PGHOSTADDR vaciados y opciones comunes
new_case; set_env PGHOST db.example.invalid; set_env PGHOSTADDR 192.0.2.1; run_init
check_eq E-51 "código 0" "${RC}" 0
check_cmd E-51 "PGHOST vacío en todas las llamadas" all_calls_env_equal PGHOST ""
check_cmd E-51 "PGHOSTADDR vacío en todas las llamadas" all_calls_env_equal PGHOSTADDR ""
check_cmd E-51 "--no-psqlrc --no-password --quiet y ON_ERROR_STOP=1 en todas" all_calls_have "${COMMON_OPTIONS[@]}"

# ---- E-52: con FLEET_TEST_PASSWORD
new_case; use_dev_env; run_init
check_eq E-52 "código 0" "${RC}" 0
check_eq E-52 "5 llamadas" "$(call_count)" 5
check_cmd E-52 "orden 01 -> 02 -> 03 -> 04 -> 04" files_in_order \
    01-roles.sql 02-test-role.sql 03-app-database-acl.sql 04-schema-privileges.sql 04-schema-privileges.sql
check_cmd E-52 "02 con --single-transaction" has_arg 2 --single-transaction
check_cmd E-52 "05 en template1" has_pair 5 --dbname template1
check_not_contains E-52 "no se consulta la existencia de fleet_test" "$(for n in 1 2 3 4 5; do call_file "${n}"; done)" query-role-exists

# ---- E-53: nombre de base con espacios y metacaracteres
new_case; set_env POSTGRES_DB 'fleet db;x'; run_init
check_eq E-53 "código 0" "${RC}" 0
check_cmd E-53 "--dbname recibe el valor entero" has_pair 1 --dbname 'fleet db;x'
check_cmd E-53 "app_database recibe el valor entero" has_pair 3 --set 'app_database=fleet db;x'

# ---- E-54: FLEET_TEST_PASSWORD vacía se comporta como no definida
new_case; set_env FLEET_TEST_PASSWORD ""; run_init
check_eq E-54 "código 0" "${RC}" 0
check_eq E-54 "5 llamadas" "$(call_count)" 5
check_eq E-54 "la llamada 2 es la consulta, no 02" "$(call_file 2)" query-role-exists.sql

# ---- E-41: secretos solo por entorno (ENV_DEV)
new_case; use_dev_env; run_init
check_cmd E-41 "ningún centinela en los argumentos de psql" no_sentinel_in_args
check_eq E-41 "01 recibe el verificador por entorno" "$(call_env 1 FLEET_OWNER_PASSWORD_SCRAM)" "${V_OK}"
check_eq E-41 "01 recibe FLEET_APP_PASSWORD por entorno" "$(call_env 1 FLEET_APP_PASSWORD)" "${P_APP}"
check_eq E-41 "02 recibe FLEET_TEST_PASSWORD por entorno" "$(call_env 2 FLEET_TEST_PASSWORD)" "${P_TEST}"

# ---- E-42: con _FILE, solo el proceso que usa cada secreto lo recibe
write_file() { printf '%s\n' "$2" > "$1"; }
write_file "${WORK_DIR}/f_scram" "${V_OK}"
write_file "${WORK_DIR}/f_app" "${P_APP}"
write_file "${WORK_DIR}/f_test" "${P_TEST}"
new_case
unset_env FLEET_OWNER_PASSWORD_SCRAM; unset_env FLEET_APP_PASSWORD
set_env FLEET_OWNER_PASSWORD_SCRAM_FILE "${WORK_DIR}/f_scram"
set_env FLEET_APP_PASSWORD_FILE "${WORK_DIR}/f_app"
set_env FLEET_TEST_PASSWORD_FILE "${WORK_DIR}/f_test"
run_init
check_eq E-42 "código 0" "${RC}" 0
check_cmd E-42 "ningún centinela en argumentos" no_sentinel_in_args
check_eq E-42 "01 recibe el verificador" "$(call_env 1 FLEET_OWNER_PASSWORD_SCRAM)" "${V_OK}"
check_eq E-42 "01 recibe FLEET_APP_PASSWORD" "$(call_env 1 FLEET_APP_PASSWORD)" "${P_APP}"
check_eq E-42 "02 recibe FLEET_TEST_PASSWORD" "$(call_env 2 FLEET_TEST_PASSWORD)" "${P_TEST}"
for n in 2 3 4 5; do
    check_eq E-42 "llamada ${n} sin verificador ni contraseña de app" \
        "$(call_env "${n}" FLEET_OWNER_PASSWORD_SCRAM)$(call_env "${n}" FLEET_APP_PASSWORD)" "<unset><unset>"
done
for n in 1 3 4 5; do
    check_eq E-42 "llamada ${n} sin FLEET_TEST_PASSWORD" "$(call_env "${n}" FLEET_TEST_PASSWORD)" "<unset>"
done

# ---- E-60 a E-63: fallos de psql (CA-9)
new_case; fake_exit 1 3; run_init
check_nonzero E-60 "psql falla en 01" "${RC}"
check_eq E-60 "una sola llamada" "$(call_count)" 1
expect_no_listo E-60 "psql falla en 01"

new_case; fake_exit 2 3; fake_query t; run_init
check_nonzero E-61 "psql falla en la consulta" "${RC}"
check_eq E-61 "sin llamadas a 03 ni 04" "$(call_count)" 2
expect_no_listo E-61 "psql falla en la consulta (regresión ISSUE-047)"

for unexpected in "" x true "t f"; do
    new_case; fake_query "${unexpected}"; run_init
    check_eq E-62 "consulta devuelve '${unexpected}': código 1" "${RC}" 1
    check_contains E-62 "consulta devuelve '${unexpected}': mensaje" "${ERR}" "respuesta inesperada"
    check_eq E-62 "consulta devuelve '${unexpected}': sin llamadas a 03 ni 04" "$(call_count)" 2
done

new_case; use_dev_env; fake_exit 2 5; run_init
check_nonzero E-63 "psql falla en 02" "${RC}"
check_eq E-63 "falla en 02: ninguna llamada posterior" "$(call_count)" 2
expect_no_listo E-63 "falla en 02"
for failing_call in 3 4; do
    new_case; fake_exit "${failing_call}" 5; run_init
    check_nonzero E-63 "psql falla en la llamada ${failing_call}" "${RC}"
    check_eq E-63 "falla en la llamada ${failing_call}: ninguna posterior (ni template1)" "$(call_count)" "${failing_call}"
    expect_no_listo E-63 "falla en la llamada ${failing_call}"
done
new_case; fake_exit 5 5; run_init
check_nonzero E-63 "psql falla en 04 sobre template1" "${RC}"
check_eq E-63 "se hicieron las 5 llamadas" "$(call_count)" 5
expect_no_listo E-63 "psql falla en template1"

# ---- E-65 y E-66: fleet_test preexistente sin variable
new_case; fake_query t; run_init
check_eq E-65 "código 0" "${RC}" 0
check_eq E-65 "dos líneas AVISO" "$(grep -c 'AVISO' <<< "${OUT}")" 2
check_contains E-65 "AVISO nombra fleet_test" "${OUT}" "fleet_test existe"
check_contains E-65 "AVISO: no debe existir en producción" "${OUT}" "no debe existir"
check_eq E-65 "5 llamadas (03 y 04 se aplican)" "$(call_count)" 5
check_eq E-65 "no se aplica 02" "$(for n in 1 2 3 4 5; do call_file "${n}"; done | grep -c 02-test-role)" 0
check_contains E-65 "termina en listo" "${OUT}" "fleet-initdb: listo"
new_case; fake_query f; run_init
check_not_contains E-66 "consulta f: sin AVISO" "${OUT}" "AVISO"

# ---- E-70 y E-71: carga con source (CA-12)
cat > "${WORK_DIR}/caller_fail.sh" <<CALLER
set -Eeuo pipefail
source "${INIT_SCRIPT}"
echo LINEA-SIGUIENTE
CALLER
new_case; unset_env POSTGRES_DB; run_clean bash "${WORK_DIR}/caller_fail.sh"
check_nonzero E-70 "el llamador con set -e termina con error" "${RC}"
check_not_contains E-70 "no ejecuta la línea siguiente" "${OUT}" "LINEA-SIGUIENTE"
check_contains E-70 "el error del script llega a stderr" "${ERR}" "falta POSTGRES_DB"

cat > "${WORK_DIR}/caller_ok.sh" <<CALLER
set -Eeuo pipefail
SCRIPT_DIR=caller-script-dir; SQL_DIR=caller-sql-dir; APP_DATABASE=caller-app-db
options_before="\$(set +o)"
names_before="\$(compgen -v | sort)"
source "${INIT_SCRIPT}"
status=\$?
options_after="\$(set +o)"
names_after="\$(compgen -v | sort)"
echo "STATUS=\${status}"
[[ "\${options_before}" == "\${options_after}" ]] && echo OPCIONES-IGUALES || echo OPCIONES-DISTINTAS
echo "NUEVAS=\$(comm -13 <(printf '%s\n' "\${names_before}") <(printf '%s\n' "\${names_after}") | grep -v -E '^(status|options_after|names_before|names_after|_|BASH_.*)\$' | tr '\n' ' ')"
echo "VARS=\${SCRIPT_DIR},\${SQL_DIR},\${APP_DATABASE}"
echo LINEA-SIGUIENTE
CALLER
new_case; run_clean bash "${WORK_DIR}/caller_ok.sh"
check_contains E-71 "source devuelve 0" "${OUT}" "STATUS=0"
check_contains E-71 "la línea siguiente se ejecuta" "${OUT}" "LINEA-SIGUIENTE"
check_contains E-71 "set -o idéntico antes y después" "${OUT}" "OPCIONES-IGUALES"
check_eq E-71 "sin variables nuevas" "$(grep "^NUEVAS=" <<< "${OUT}")" "NUEVAS="
check_contains E-71 "variables del llamador intactas" "${OUT}" "VARS=caller-script-dir,caller-sql-dir,caller-app-db"
check_eq E-71 "el script relanzado hizo sus 5 llamadas" "$(call_count)" 5

finish
