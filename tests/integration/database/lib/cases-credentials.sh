#!/usr/bin/env bash
# Casos de credenciales: inicio de sesión, almacenamiento SCRAM, rotación y ausencia de
# secretos en logs (I-03, I-04, I-05, I-07, I-19). Se carga con source desde
# run-initdb-roles.sh.

readonly SCRAM_PREFIX='SCRAM-SHA-256$'
readonly DEFAULT_SCRAM_ITERATIONS=4096
# I-05: un texto que empieza como un verificador pero que PostgreSQL no reconoce como tal.
# Se lanza 01-roles.sql directamente, así que no pasa por la validación del shell. Se
# compone al ejecutar para que el repositorio no contenga nada con forma de verificador
# (CA-8, E-79).
readonly UNRECOGNIZED_VERIFIER_MARK='no-valido'
readonly UNRECOGNIZED_VERIFIER="${SCRAM_PREFIX}${DEFAULT_SCRAM_ITERATIONS}:${UNRECOGNIZED_VERIFIER_MARK}"
readonly UNRECOGNIZED_VERIFIER_MESSAGE='no es un verificador SCRAM-SHA-256 que PostgreSQL acepte'
readonly PASSWORD_REJECTED_MESSAGE='password authentication failed for user'
readonly NOLOGIN_MESSAGE='is not permitted to log in'
readonly STATEMENT_LOG_MARK='statement: '

assert_login_fails() { # <descripción> <clúster> <base> <rol> <contraseña>
    local output rc=0

    output="$(current_user_of "$2" "$3" "$4" "$5" 2>&1)" || rc=$?
    expect_nonzero "$1" "${rc}"
    expect_contains "$1: el servidor rechaza la contraseña" "${output}" "${PASSWORD_REJECTED_MESSAGE}"
}

# I-03 (CA-1, CA-14): inicio de sesión por TCP con SCRAM y verificador guardado tal cual.
case_i03_tcp_logins() {
    local database output rc=0

    database="$(cluster_database dev)"
    expect_equal "fleet_owner entra por TCP con P_OWNER" "$(current_user_of dev "${database}" fleet_owner)" fleet_owner
    assert_login_fails "fleet_owner con una contraseña incorrecta no entra" dev "${database}" fleet_owner \
        "$(random_token WRONG-)"
    expect_equal "fleet_app entra por TCP con P_APP" "$(current_user_of dev "${database}" fleet_app)" fleet_app
    # fleet_test no tiene CONNECT en la base de la aplicación (CA-6): entra en postgres.
    expect_equal "fleet_test entra por TCP con P_TEST (en postgres)" \
        "$(current_user_of dev "${MAINTENANCE_DATABASE}" fleet_test)" fleet_test
    output="$(printf 'SELECT 1;\n' | psql_socket dev "${database}" fleet_odometer_writer 2>&1)" || rc=$?
    expect_nonzero "fleet_odometer_writer no puede iniciar sesión" "${rc}"
    expect_contains "fleet_odometer_writer: NOLOGIN" "${output}" "${NOLOGIN_MESSAGE}"
    expect_equal "rolpassword de fleet_owner es exactamente V_OK" \
        "$(password_fingerprint dev fleet_owner)" "$(sha256_hex "$(state_get dev.verifier.fleet_owner)")"
    expect_equal "rolpassword de fleet_app es SCRAM-SHA-256" "$(password_prefix dev fleet_app)" "${SCRAM_PREFIX}"
}

# I-04 (CA-14): servidor con password_encryption=md5.
case_i04_scram_with_md5_server() {
    assert_initdb_log_ok md5 running
    expect_equal "el servidor usa password_encryption=md5" \
        "$(printf 'SHOW password_encryption;\n' | psql_super md5 "${MAINTENANCE_DATABASE}")" md5
    expect_equal "fleet_app se guarda como SCRAM-SHA-256" "$(password_prefix md5 fleet_app)" "${SCRAM_PREFIX}"
    expect_equal "fleet_test se guarda como SCRAM-SHA-256" "$(password_prefix md5 fleet_test)" "${SCRAM_PREFIX}"
    expect_equal "rolpassword de fleet_owner es exactamente V_OK" \
        "$(password_fingerprint md5 fleet_owner)" "$(sha256_hex "$(state_get md5.verifier.fleet_owner)")"
}

# I-05 (CA-14, CA-8): 01-roles.sql directo con un texto que PostgreSQL no reconoce.
case_i05_unrecognized_verifier_rolls_back() {
    local database env_file new_app_password owner_before app_before output log rc=0

    database="$(cluster_database dev)"
    owner_before="$(password_fingerprint dev fleet_owner)"
    app_before="$(password_fingerprint dev fleet_app)"
    new_app_password="$(random_token SENTINEL-APP-I05-)"
    add_sentinel P_APP_I05 "${new_app_password}"
    env_file="${SECRETS_DIR}/i05.env"
    write_env_file "${env_file}" "FLEET_OWNER_PASSWORD_SCRAM=${UNRECOGNIZED_VERIFIER}" \
        "FLEET_APP_PASSWORD=${new_app_password}"

    # Mismas opciones de psql que run_psql/apply_roles de 10-fleet-roles.sh.
    output="$(docker_with_env "${env_file}" exec "$(container_name dev)" \
        env PGHOST= PGHOSTADDR= psql --no-psqlrc --no-password --quiet --set ON_ERROR_STOP=1 \
        --username "${SUPERUSER}" --dbname "${database}" --single-transaction \
        --file "${CONTAINER_INITDB_DIR}/sql/01-roles.sql" 2>&1)" || rc=$?
    record_output "${output}"
    expect_nonzero "psql falla" "${rc}"
    expect_contains "mensaje propio de 01-roles.sql" "${output}" "${UNRECOGNIZED_VERIFIER_MESSAGE}"
    expect_equal "rolpassword de fleet_owner no cambia" "$(password_fingerprint dev fleet_owner)" "${owner_before}"
    expect_equal "rolpassword de fleet_app no cambia (la transacción se deshizo)" \
        "$(password_fingerprint dev fleet_app)" "${app_before}"
    expect_equal "fleet_app sigue entrando con su contraseña vigente" \
        "$(current_user_of dev "${database}" fleet_app)" fleet_app
    log="$(server_log dev)"
    expect_not_contains "el texto no aparece en el log del servidor" "${log}" "${UNRECOGNIZED_VERIFIER_MARK}"
}

# I-07 (CA-2): rotación de P_APP y de V_OK (desde una P_OWNER nueva).
case_i07_credential_rotation() {
    local database before after env_file output rc=0
    local old_owner_password old_app_password new_owner_password new_verifier new_app_password

    database="$(cluster_database dev)"
    old_owner_password="$(state_get dev.password.fleet_owner)"
    old_app_password="$(state_get dev.password.fleet_app)"
    before="$(catalog_snapshot dev)"

    new_owner_password="$(random_token SENTINEL-OWNER-ROTATED-)"
    add_sentinel P_OWNER_ROTATED "${new_owner_password}"
    new_verifier="$(compute_scram_verifier "${new_owner_password}")"
    add_verifier_sentinels V_OK_ROTATED "${new_verifier}"
    new_app_password="$(random_token SENTINEL-APP-ROTATED-)"
    add_sentinel P_APP_ROTATED "${new_app_password}"
    env_file="${SECRETS_DIR}/i07.env"
    write_env_file "${env_file}" "FLEET_OWNER_PASSWORD_SCRAM=${new_verifier}" \
        "FLEET_APP_PASSWORD=${new_app_password}"

    output="$(run_initdb_script dev --env "${env_file}" 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "repetición con credenciales nuevas" "${rc}" 0 "${output}"
    expect_equal "última línea 'listo'" "$(last_initdb_line "${output}")" "fleet-initdb: listo"
    state_set dev.password.fleet_owner "${new_owner_password}"
    state_set dev.verifier.fleet_owner "${new_verifier}"
    state_set dev.password.fleet_app "${new_app_password}"

    assert_login_fails "fleet_owner ya no entra con la contraseña antigua" dev "${database}" fleet_owner \
        "${old_owner_password}"
    expect_equal "fleet_owner entra con la contraseña nueva" "$(current_user_of dev "${database}" fleet_owner)" fleet_owner
    assert_login_fails "fleet_app ya no entra con la contraseña antigua" dev "${database}" fleet_app \
        "${old_app_password}"
    expect_equal "fleet_app entra con la contraseña nueva" "$(current_user_of dev "${database}" fleet_app)" fleet_app
    expect_equal "fleet_test conserva su credencial" \
        "$(current_user_of dev "${MAINTENANCE_DATABASE}" fleet_test)" fleet_test
    expect_equal "rolpassword de fleet_owner es el verificador nuevo" \
        "$(password_fingerprint dev fleet_owner)" "$(sha256_hex "${new_verifier}")"
    after="$(catalog_snapshot dev)"
    expect_same_text "el resto de la instantánea no cambia" "${before}" "${after}"
}

# I-19 (CA-8): con registro máximo y pg_stat_statements, ningún centinela en el log del
# servidor, en pg_stat_statements ni en nada de lo que han impreso los scripts.
case_i19_no_secrets_in_logs() {
    local output log statements rc=0

    output="$(run_initdb_script dev 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "repetición con ENV_DEV" "${rc}" 0 "${output}"
    printf 'CREATE EXTENSION IF NOT EXISTS pg_stat_statements;\n' | psql_super dev "${MAINTENANCE_DATABASE}"
    statements="$(printf 'SELECT s.query FROM public.pg_stat_statements AS s;\n' \
        | psql_super dev "${MAINTENANCE_DATABASE}")"
    log="$(server_log dev)"

    expect_contains "el servidor registra sentencias (log_statement=all activo)" "${log}" "${STATEMENT_LOG_MARK}"
    if [[ -z "${statements}" ]]; then
        fail_case "pg_stat_statements tiene datos" "la vista está vacía: la comprobación no tendría sentido"
    fi
    pass_line "pg_stat_statements tiene datos"
    expect_no_sentinels "ningún centinela en el log del servidor" "${log}"
    expect_no_sentinels "ningún centinela en pg_stat_statements" "${statements}"
    expect_no_sentinels "ningún centinela en la salida de los scripts y de los contenedores" "$(cat "${OUTPUTS_FILE}")"
}
