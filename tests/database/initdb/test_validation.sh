#!/usr/bin/env bash
# E-01 a E-28 (+ ISSUE-048): validación de entradas de 10-fleet-roles.sh con psql falso.
# Toda entrada inválida: código 1, mensaje en stderr y 0 llamadas a psql (sin cambios).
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

# ---- POSTGRES_DB y POSTGRES_USER (CA-4)
new_case; unset_env POSTGRES_DB; run_init
expect_rejected E-01 "POSTGRES_DB sin definir" "falta POSTGRES_DB"

new_case; set_env POSTGRES_DB ""; run_init
expect_rejected E-02 "POSTGRES_DB vacía" "falta POSTGRES_DB"

for reserved in postgres template0 template1; do
    for db_user in "" fleetadmin; do
        new_case; set_env POSTGRES_DB "${reserved}"
        [[ -n "${db_user}" ]] && set_env POSTGRES_USER "${db_user}"
        run_init
        expect_rejected E-03 "POSTGRES_DB=${reserved} (usuario '${db_user:-sin definir}')" "no puede ser ${reserved}"
    done
done

new_case; set_env POSTGRES_USER fleetadmin; set_env POSTGRES_DB fleetadmin; run_init
expect_rejected E-04 "POSTGRES_DB igual a POSTGRES_USER" "coincidir con POSTGRES_USER"

new_case; set_env POSTGRES_USER fleetadmin; run_init
expect_accepted E-05 "POSTGRES_USER=fleetadmin y base propia"
all_user=true
for ((n = 1; n <= $(call_count); n++)); do has_pair "${n}" --username fleetadmin || all_user=false; done
check_eq E-05 "todas las llamadas llevan --username fleetadmin" "${all_user}" true
check_eq E-05 "se hicieron 5 llamadas" "$(call_count)" 5

new_case; run_init
expect_accepted E-06 "POSTGRES_USER sin definir"
all_user=true
for ((n = 1; n <= $(call_count); n++)); do has_pair "${n}" --username postgres || all_user=false; done
check_eq E-06 "todas las llamadas llevan --username postgres" "${all_user}" true

# ---- Credencial de fleet_owner en claro (CA-3a)
new_case; set_env FLEET_OWNER_PASSWORD "${P_OWNER}"; run_init
expect_rejected E-10 "FLEET_OWNER_PASSWORD presente" "FLEET_OWNER_PASSWORD"
check_not_contains E-10 "el valor no sale por stderr" "${ERR}" "${P_OWNER}"
check_not_contains E-10 "el valor no sale por stdout" "${OUT}" "${P_OWNER}"

write_file "${WORK_DIR}/owner_plain" "${P_OWNER}\n"
new_case; set_env FLEET_OWNER_PASSWORD_FILE "${WORK_DIR}/owner_plain"; run_init
expect_rejected E-11 "FLEET_OWNER_PASSWORD_FILE existente" "FLEET_OWNER_PASSWORD_FILE"
new_case; set_env FLEET_OWNER_PASSWORD_FILE "${WORK_DIR}/no-existe"; run_init
expect_rejected E-11 "FLEET_OWNER_PASSWORD_FILE inexistente" "FLEET_OWNER_PASSWORD_FILE"

# ---- Verificador ausente o mal formado (CA-3b, c)
new_case; unset_env FLEET_OWNER_PASSWORD_SCRAM; run_init
expect_rejected E-12 "sin FLEET_OWNER_PASSWORD_SCRAM" "falta FLEET_OWNER_PASSWORD_SCRAM"
new_case; set_env FLEET_OWNER_PASSWORD_SCRAM ""; run_init
expect_rejected E-12 "FLEET_OWNER_PASSWORD_SCRAM vacía" "falta FLEET_OWNER_PASSWORD_SCRAM"

key_short="${KEY_A:1}"                       # 42 caracteres con "="
key_no_pad="${KEY_B%=}"                      # sin "="
key_long="${KEY_B%=}A="                      # 45 caracteres
md5_hash="md5$(printf '%032d' 7)"
declare -A BAD_VERIFIERS=(
    [clear-24]="$(random_text 24)"
    [lowercase-prefix]="$(tr 'A-Z' 'a-z' <<< "${SCRAM_PREFIX}")4096:${SALT}\$${KEY_A}:${KEY_B}"
    [scram-sha-1]="SCRAM-SHA-1\$4096:${SALT}\$${KEY_A}:${KEY_B}"
    [empty-iterations]="${SCRAM_PREFIX}:${SALT}\$${KEY_A}:${KEY_B}"
    [non-numeric-iterations]="$(make_verifier abcd "${SALT}" "${KEY_A}" "${KEY_B}")"
    [ten-digit-iterations]="$(make_verifier 4096000000 "${SALT}" "${KEY_A}" "${KEY_B}")"
    [no-colon-after-iterations]="${SCRAM_PREFIX}4096.${SALT}\$${KEY_A}:${KEY_B}"
    [salt-invalid-char]="$(make_verifier 4096 'ab!d' "${KEY_A}" "${KEY_B}")"
    [salt-3-chars]="$(make_verifier 4096 abc "${KEY_A}" "${KEY_B}")"
    [stored-key-42]="$(make_verifier 4096 "${SALT}" "${key_short}" "${KEY_B}")"
    [server-key-no-pad]="$(make_verifier 4096 "${SALT}" "${KEY_A}" "${key_no_pad}")"
    [server-key-45]="$(make_verifier 4096 "${SALT}" "${KEY_A}" "${key_long}")"
    [extra-field]="${V_OK}:$(random_text 8)"
    [leading-space]=" ${V_OK}"
    [trailing-space]="${V_OK} "
    [trailing-newline]="${V_OK}"$'\n'
    [two-concatenated]="${V_OK}${V_OK}"
    [md5-hash]="${md5_hash}"
)
for name in "${!BAD_VERIFIERS[@]}"; do
    bad="${BAD_VERIFIERS[${name}]}"
    new_case; set_env FLEET_OWNER_PASSWORD_SCRAM "${bad}"; run_init
    expect_rejected E-13 "verificador ${name}" "no tiene el formato"
    if (( ${#bad} >= 8 )) && [[ "${bad}" != *$'\n'* && "${bad}" != " "* ]]; then
        check_not_contains E-13 "verificador ${name}: el valor no sale en la salida" "${OUT}${ERR}" "${bad}"
    fi
done

new_case
set_env FLEET_OWNER_PASSWORD_SCRAM "${SCRAM_PREFIX}4096:\$${KEY_A}:${KEY_B}"; run_init
expect_rejected E-14 "sal vacía" "sal vacía"

# ---- Iteraciones (CA-3d)
for iterations in 0 4095; do
    new_case; set_env FLEET_OWNER_PASSWORD_SCRAM "$(make_verifier "${iterations}" "${SALT}" "${KEY_A}" "${KEY_B}")"; run_init
    expect_rejected E-15 "iteraciones ${iterations}" "al menos 4096"
done
for iterations in 4096 600000 04096 0009999; do
    new_case; set_env FLEET_OWNER_PASSWORD_SCRAM "$(make_verifier "${iterations}" "${SALT}" "${KEY_A}" "${KEY_B}")"; run_init
    expect_accepted E-15 "iteraciones ${iterations}"
    check_not_contains E-15 "iteraciones ${iterations}: sin error de octal" "${ERR}" "value too great"
done

# ---- Verificador por archivo (CA-3)
write_file "${WORK_DIR}/scram_lf" "${V_OK}\n"
new_case; unset_env FLEET_OWNER_PASSWORD_SCRAM; set_env FLEET_OWNER_PASSWORD_SCRAM_FILE "${WORK_DIR}/scram_lf"; run_init
expect_accepted E-16 "FLEET_OWNER_PASSWORD_SCRAM_FILE con LF final"
check_eq E-16 "01 recibe el verificador sin salto de línea" "$(call_env 1 FLEET_OWNER_PASSWORD_SCRAM)" "${V_OK}"
if cr_preserved_by_file_read; then
write_file "${WORK_DIR}/scram_crlf" "${V_OK}\r\n"
new_case; unset_env FLEET_OWNER_PASSWORD_SCRAM; set_env FLEET_OWNER_PASSWORD_SCRAM_FILE "${WORK_DIR}/scram_crlf"; run_init
expect_rejected E-16 "FLEET_OWNER_PASSWORD_SCRAM_FILE con CRLF" "no tiene el formato"
else
    skip E-16 "CRLF en _FILE: este bash descarta el CR al leer archivos (se prueba en Linux)"
fi

# ---- FLEET_APP_PASSWORD (CA-3e, f)
new_case; unset_env FLEET_APP_PASSWORD; run_init
expect_rejected E-20 "sin FLEET_APP_PASSWORD" "falta FLEET_APP_PASSWORD"

new_case; set_env FLEET_APP_PASSWORD "$(random_text 15)"; run_init
expect_rejected E-21 "FLEET_APP_PASSWORD de 15 caracteres" "al menos 16"
new_case; set_env FLEET_APP_PASSWORD "$(random_text 16)"; run_init
expect_accepted E-21 "FLEET_APP_PASSWORD de 16 caracteres"

fake_scram_like="${SCRAM_PREFIX}$(random_text 20)"
md5_like="md5$(printf '%032d' 3)"
for hash_like in "${fake_scram_like}" "${md5_like}"; do
    new_case; set_env FLEET_APP_PASSWORD "${hash_like}"; run_init
    expect_rejected E-22 "FLEET_APP_PASSWORD con forma de hash" "parece un hash"
    new_case; set_env FLEET_TEST_PASSWORD "${hash_like}"; run_init
    expect_rejected E-22 "FLEET_TEST_PASSWORD con forma de hash" "parece un hash"
done

# ---- FLEET_TEST_PASSWORD (CA-3g)
new_case; set_env FLEET_TEST_PASSWORD "$(random_text 15)"; run_init
expect_rejected E-23 "FLEET_TEST_PASSWORD de 15 caracteres (regresión ISSUE-047)" "al menos 16"

new_case; set_env FLEET_TEST_PASSWORD "${P_APP}"; run_init
expect_rejected E-24 "FLEET_TEST_PASSWORD igual a FLEET_APP_PASSWORD" "deben ser distintas"

# ---- Variable y _FILE a la vez, archivos ilegibles o vacíos (CA-3h)
write_file "${WORK_DIR}/any_file" "$(random_text 24)\n"
for var in FLEET_OWNER_PASSWORD_SCRAM FLEET_APP_PASSWORD FLEET_TEST_PASSWORD; do
    new_case; set_env "${var}" "${ENVV[${var}]:-${P_TEST}}"; set_env "${var}_FILE" "${WORK_DIR}/any_file"; run_init
    expect_rejected E-25 "${var} y ${var}_FILE a la vez" "a la vez"
    check_contains E-25 "${var}: nombra la variable y su _FILE" "${ERR}" "${var} y ${var}_FILE"

    new_case; unset_env "${var}"; set_env "${var}_FILE" "${WORK_DIR}/no-existe"; run_init
    expect_rejected E-26 "${var}_FILE inexistente" "no se puede leer"
done
write_file "${WORK_DIR}/no_read" "$(random_text 24)\n"
chmod 000 "${WORK_DIR}/no_read" 2>/dev/null
if [[ -r "${WORK_DIR}/no_read" ]]; then
    skip E-26 "archivo sin permiso de lectura (root o sistema de archivos sin permisos)"
else
    new_case; unset_env FLEET_APP_PASSWORD; set_env FLEET_APP_PASSWORD_FILE "${WORK_DIR}/no_read"; run_init
    expect_rejected E-26 "FLEET_APP_PASSWORD_FILE sin permiso de lectura" "no se puede leer"
fi

: > "${WORK_DIR}/empty"
new_case; unset_env FLEET_OWNER_PASSWORD_SCRAM; set_env FLEET_OWNER_PASSWORD_SCRAM_FILE "${WORK_DIR}/empty"; run_init
expect_rejected E-27 "FLEET_OWNER_PASSWORD_SCRAM_FILE vacío" "falta FLEET_OWNER_PASSWORD_SCRAM"
new_case; unset_env FLEET_APP_PASSWORD; set_env FLEET_APP_PASSWORD_FILE "${WORK_DIR}/empty"; run_init
expect_rejected E-27 "FLEET_APP_PASSWORD_FILE vacío" "falta FLEET_APP_PASSWORD"

write_file "${WORK_DIR}/app_lf" "${P_APP}\n"
new_case; unset_env FLEET_APP_PASSWORD; set_env FLEET_APP_PASSWORD_FILE "${WORK_DIR}/app_lf"; run_init
expect_accepted E-28 "FLEET_APP_PASSWORD_FILE con LF final"
check_eq E-28 "01 recibe la contraseña sin salto de línea" "$(call_env 1 FLEET_APP_PASSWORD)" "${P_APP}"

# ---- ISSUE-048 (MINOR, decidido pero sin implementar): deben fallar y hoy no fallan
PENDING="ISSUE-048"
write_file "${WORK_DIR}/test_empty" ""
new_case; set_env FLEET_TEST_PASSWORD_FILE "${WORK_DIR}/test_empty"; run_init
check_nonzero E-ISSUE048-a "FLEET_TEST_PASSWORD_FILE vacío debe rechazarse" "${RC}"
check_eq E-ISSUE048-a "FLEET_TEST_PASSWORD_FILE vacío: 0 llamadas a psql" "$(call_count)" 0

if cr_preserved_by_file_read; then
write_file "${WORK_DIR}/test_crlf" "${P_TEST}\r\n"
new_case; set_env FLEET_TEST_PASSWORD_FILE "${WORK_DIR}/test_crlf"; run_init
check_nonzero E-ISSUE048-b "FLEET_TEST_PASSWORD_FILE con CR final debe rechazarse" "${RC}"
check_eq E-ISSUE048-b "FLEET_TEST_PASSWORD_FILE con CR final: 0 llamadas a psql" "$(call_count)" 0

write_file "${WORK_DIR}/app_crlf" "${P_APP}\r\n"
new_case; unset_env FLEET_APP_PASSWORD; set_env FLEET_APP_PASSWORD_FILE "${WORK_DIR}/app_crlf"; run_init
check_nonzero E-ISSUE048-c "FLEET_APP_PASSWORD_FILE con CR final debe rechazarse" "${RC}"
check_eq E-ISSUE048-c "FLEET_APP_PASSWORD_FILE con CR final: 0 llamadas a psql" "$(call_count)" 0
else
    skip E-ISSUE048-b/c "CR final en _FILE: este bash descarta el CR al leer archivos (se prueba en Linux)"
fi
PENDING=""

finish
