#!/usr/bin/env bash
# Pruebas de regresión de database-engineer para las correcciones de la revisión de TASK-008
# (ISSUE-048, ISSUE-050, ISSUE-051, ISSUE-052, ISSUE-053), con psql y docker falsos.
# Cada caso falla con el código anterior a la corrección. Integrado desde
# src/database/tests/ (database-engineer) en la suite de tests/database/.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"

# expect_rejected <id> <descripción> <texto esperado en stderr>
expect_rejected() {
    check_eq "$1" "$2: código 1" "${RC}" 1
    check_contains "$1" "$2: mensaje" "${ERR}" "$3"
    check_eq "$1" "$2: 0 llamadas a psql" "$(call_count)" 0
}
expect_accepted() { # <id> <descripción>
    check_eq "$1" "$2: código 0" "${RC}" 0
    check_contains "$1" "$2: termina en listo" "${OUT}" "fleet-initdb: listo"
}
write_file() { printf '%b' "$2" > "$1"; }   # <ruta> <contenido con escapes>

# ---- ISSUE-052 (E-13): el verificador por variable no admite saltos de línea finales
# Los finales se construyen con printf: el bash de MSYS descarta un $'\r' al final de un
# valor dentro de una asignación compuesta de array.
for ending in '\n' '\n\n' '\r\n' '\r'; do
    value="${V_OK}$(printf "${ending}x")"; value="${value%x}"
    check_cmd ISSUE-052 "el caso ${ending} lleva de verdad el final" test "${value}" != "${V_OK}"
    new_case; set_env FLEET_OWNER_PASSWORD_SCRAM "${value}"; run_init
    expect_rejected ISSUE-052 "FLEET_OWNER_PASSWORD_SCRAM con final ${ending}" "no tiene el formato"
done

# ---- ISSUE-053: las contraseñas por variable no admiten saltos de línea finales
for var in FLEET_APP_PASSWORD FLEET_TEST_PASSWORD; do
    value="${P_APP}"; [[ "${var}" == FLEET_TEST_PASSWORD ]] && value="${P_TEST}"
    new_case; set_env "${var}" "${value}"$'\n'; run_init
    expect_rejected ISSUE-053 "${var} con \\n final" "${var} contiene saltos de línea"
done

# ---- ISSUE-053: de un _FILE solo se descarta un \n final
write_file "${WORK_DIR}/scram_lf_lf" "${V_OK}\n\n"
new_case; unset_env FLEET_OWNER_PASSWORD_SCRAM; set_env FLEET_OWNER_PASSWORD_SCRAM_FILE "${WORK_DIR}/scram_lf_lf"; run_init
expect_rejected ISSUE-053 "FLEET_OWNER_PASSWORD_SCRAM_FILE con dos \\n finales" "no tiene el formato"

write_file "${WORK_DIR}/app_lf_lf" "${P_APP}\n\n"
new_case; unset_env FLEET_APP_PASSWORD; set_env FLEET_APP_PASSWORD_FILE "${WORK_DIR}/app_lf_lf"; run_init
expect_rejected ISSUE-053 "FLEET_APP_PASSWORD_FILE con dos \\n finales" "FLEET_APP_PASSWORD_FILE contiene saltos de línea"

write_file "${WORK_DIR}/app_no_eol" "${P_APP}"
new_case; unset_env FLEET_APP_PASSWORD; set_env FLEET_APP_PASSWORD_FILE "${WORK_DIR}/app_no_eol"; run_init
expect_accepted ISSUE-053 "FLEET_APP_PASSWORD_FILE sin salto final"
check_eq ISSUE-053 "01 recibe la contraseña del archivo sin salto final" "$(call_env 1 FLEET_APP_PASSWORD)" "${P_APP}"

# E-28 (segunda parte): FLEET_TEST_PASSWORD_FILE con un \n final se acepta y 02 lo recibe sin él.
write_file "${WORK_DIR}/test_lf" "${P_TEST}\n"
new_case; set_env FLEET_TEST_PASSWORD_FILE "${WORK_DIR}/test_lf"; run_init
expect_accepted E-28 "FLEET_TEST_PASSWORD_FILE con LF final"
check_eq E-28 "la llamada 2 es 02-test-role.sql" "$(call_file 2)" 02-test-role.sql
check_eq E-28 "02 recibe la contraseña sin salto de línea" "$(call_env 2 FLEET_TEST_PASSWORD)" "${P_TEST}"

# ---- ISSUE-048a (E-29): FLEET_TEST_PASSWORD_FILE con un archivo vacío es error, no ausencia
write_file "${WORK_DIR}/test_empty" ""
write_file "${WORK_DIR}/test_only_lf" "\n"
for file_name in test_empty test_only_lf; do
    new_case; set_env FLEET_TEST_PASSWORD_FILE "${WORK_DIR}/${file_name}"; run_init
    expect_rejected E-29 "FLEET_TEST_PASSWORD_FILE -> ${file_name}" "FLEET_TEST_PASSWORD_FILE apunta a un archivo vacío"
done
new_case; set_env FLEET_TEST_PASSWORD_FILE ""; run_init
expect_accepted E-29 "FLEET_TEST_PASSWORD_FILE vacía (la variable) equivale a sin rol de pruebas"
check_eq E-29 "variable vacía: 5 llamadas" "$(call_count)" 5
check_eq E-29 "variable vacía: la llamada 2 es la consulta de existencia" "$(call_file 2)" query-role-exists.sql

# ---- ISSUE-048b (E-30, E-16): un \r final en un _FILE es error
declare -A CR_ENDINGS=([crlf]='\r\n' [cr]='\r')
for ending in "${!CR_ENDINGS[@]}"; do
    write_file "${WORK_DIR}/app_${ending}" "${P_APP}${CR_ENDINGS[${ending}]}"
    write_file "${WORK_DIR}/test_${ending}" "${P_TEST}${CR_ENDINGS[${ending}]}"
    write_file "${WORK_DIR}/scram_${ending}" "${V_OK}${CR_ENDINGS[${ending}]}"
    if ! has_cr "${WORK_DIR}/app_${ending}"; then
        skip E-30 "el sistema de archivos no conserva el CR (${ending})"
        continue
    fi
    new_case; unset_env FLEET_APP_PASSWORD; set_env FLEET_APP_PASSWORD_FILE "${WORK_DIR}/app_${ending}"; run_init
    expect_rejected E-30 "FLEET_APP_PASSWORD_FILE con final ${ending}" "FLEET_APP_PASSWORD_FILE termina en un retorno de carro"
    new_case; set_env FLEET_TEST_PASSWORD_FILE "${WORK_DIR}/test_${ending}"; run_init
    expect_rejected E-30 "FLEET_TEST_PASSWORD_FILE con final ${ending}" "FLEET_TEST_PASSWORD_FILE termina en un retorno de carro"
    new_case; unset_env FLEET_OWNER_PASSWORD_SCRAM; set_env FLEET_OWNER_PASSWORD_SCRAM_FILE "${WORK_DIR}/scram_${ending}"; run_init
    expect_rejected E-16 "FLEET_OWNER_PASSWORD_SCRAM_FILE con final ${ending}" "no tiene el formato"
done

finish
