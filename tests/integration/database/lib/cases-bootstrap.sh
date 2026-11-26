#!/usr/bin/env bash
# Casos de arranque: un volumen vacío inicializado por la imagen postgres:18 real
# (I-01, I-02, I-10, I-21, I-23, I-24). Se carga con source desde run-initdb-roles.sh.

# rolname|LOGIN|INHERIT|SUPERUSER|CREATEDB|CREATEROLE|REPLICATION|BYPASSRLS (CA-1, CA-10).
readonly PROD_ROLE_ATTRIBUTES=$'fleet_app|t|f|f|f|f|f|f\nfleet_odometer_writer|f|f|f|f|f|f|f\nfleet_owner|t|f|f|f|f|f|f'
readonly DEV_ROLE_ATTRIBUTES="${PROD_ROLE_ATTRIBUTES}"$'\nfleet_test|t|f|f|t|f|f|f'
# rol|miembro|admin|inherit|set (CA-5, CA-10).
readonly PROD_MEMBERSHIPS='fleet_odometer_writer|fleet_owner|f|t|t'
readonly DEV_MEMBERSHIPS=$'fleet_app|fleet_test|f|f|t\nfleet_odometer_writer|fleet_owner|f|t|t\nfleet_owner|fleet_test|f|f|t'
# Mensaje de la imagen al arrancar sobre un volumen ya inicializado.
readonly IMAGE_SKIPS_INIT_MESSAGE="Skipping initialization"

fleet_role_attributes() { # <clúster>
    psql_super "$1" "${MAINTENANCE_DATABASE}" <<'SQL'
SELECT pg_catalog.concat_ws('|', r.rolname, r.rolcanlogin, r.rolinherit, r.rolsuper,
           r.rolcreatedb, r.rolcreaterole, r.rolreplication, r.rolbypassrls)
  FROM pg_catalog.pg_roles AS r
 WHERE r.rolname OPERATOR(pg_catalog.~~) 'fleet\_%'
 ORDER BY r.rolname;
SQL
}

fleet_memberships() { # <clúster>
    psql_super "$1" "${MAINTENANCE_DATABASE}" <<'SQL'
SELECT s.line FROM (
    SELECT pg_catalog.concat_ws('|', m.roleid::pg_catalog.regrole, m.member::pg_catalog.regrole,
               m.admin_option, m.inherit_option, m.set_option) AS line
      FROM pg_catalog.pg_auth_members AS m
     WHERE m.roleid::pg_catalog.regrole::text OPERATOR(pg_catalog.~~) 'fleet\_%'
        OR m.member::pg_catalog.regrole::text OPERATOR(pg_catalog.~~) 'fleet\_%') AS s
 ORDER BY s.line COLLATE "C";
SQL
}

writer_has_no_password() { # <clúster>
    psql_super "$1" "${MAINTENANCE_DATABASE}" <<'SQL'
SELECT a.rolpassword IS NULL FROM pg_catalog.pg_authid AS a WHERE a.rolname = 'fleet_odometer_writer';
SQL
}

# Log de initdb correcto: termina en "listo", sin AVISO, y la imagen ejecutó el script del
# modo esperado ("running" con bit de ejecución, "sourcing" sin él).
assert_initdb_log_ok() { # <clúster> <running|sourcing>
    local log

    log="$(server_log "$1")"
    record_output "${log}"
    expect_equal "la última línea de fleet-initdb es 'listo'" "$(last_initdb_line "${log}")" "fleet-initdb: listo"
    expect_not_contains "initdb sin AVISO" "${log}" "fleet-initdb: AVISO"
    expect_contains "la imagen hizo '$2' de 10-fleet-roles.sh" "${log}" "$2 ${INITDB_SCRIPT}"
}

# Estado de un clúster ENV_DEV recién inicializado (I-01 y I-23).
assert_dev_cluster_initialized() { # <clúster> <running|sourcing>
    local cluster="$1" output rc=0

    assert_initdb_log_ok "${cluster}" "$2"
    expect_equal "atributos de los roles fleet_*" "$(fleet_role_attributes "${cluster}")" "${DEV_ROLE_ATTRIBUTES}"
    expect_equal "fleet_odometer_writer sin contraseña" "$(writer_has_no_password "${cluster}")" "t"
    expect_equal "pertenencias de los roles fleet_* (y ninguna otra)" "$(fleet_memberships "${cluster}")" "${DEV_MEMBERSHIPS}"
    output="$(run_verify_roles "${cluster}" --expect-test-role 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "verify-roles.sh --compose --expect-test-role" "${rc}" 0 "${output}"
    expect_contains "verify-roles.sh imprime PASS" "${output}" "verify-roles: PASS"
}

# I-01 (CA-1, CA-5, CA-10, CA-11): volumen vacío y ENV_DEV.
case_i01_initdb_dev() {
    assert_dev_cluster_initialized dev running
}

# I-02 (CA-1, CA-10, CA-13): volumen vacío y ENV_OK (producción).
case_i02_initdb_production() {
    local output rc=0

    assert_initdb_log_ok prod running
    expect_equal "atributos: fleet_test no existe" "$(fleet_role_attributes prod)" "${PROD_ROLE_ATTRIBUTES}"
    expect_equal "pertenencias: solo fleet_odometer_writer <- fleet_owner" "$(fleet_memberships prod)" "${PROD_MEMBERSHIPS}"
    output="$(run_verify_roles prod 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "verify-roles.sh --compose" "${rc}" 0 "${output}"
    rc=0
    output="$(run_verify_roles prod --expect-test-role 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "verify-roles.sh --compose --expect-test-role (falta fleet_test)" "${rc}" 1 "${output}"
    expect_contains "la línea FAIL nombra el rol de pruebas" "${output}" "FAIL  fleet_test: existe"
}

# Un initdb que debe abortar: el contenedor termina con error, el log lo dice sin
# credenciales y, al reiniciar sobre el mismo volumen, verify-roles.sh no da 0.
assert_initdb_aborts() { # <contenedor corto> <archivo de entorno> <fragmento esperado> <exec|noexec>
    local short="$1" env_file="$2" expected="$3" initdb_mode="$4"
    local log output rc=0

    start_container --name "${short}" --env "${env_file}" --initdb "${initdb_mode}"
    wait_for_server "${short}" || rc=$?
    expect_exit_code "initdb aborta y el contenedor termina" "${rc}" "${WAIT_EXITED}"
    expect_nonzero "código de salida del contenedor" "$(container_exit_code "${short}")"
    log="$(server_log "${short}")"
    record_output "${log}"
    expect_contains "el log contiene el error de fleet-initdb" "${log}" "fleet-initdb: ERROR: ${expected}"
    expect_not_contains "sin 'listo'" "${log}" "fleet-initdb: listo"
    expect_no_sentinels "el log no contiene ninguna credencial" "${log}"
}

# Anotación de I-10: qué pasa al reiniciar sobre el volumen de un initdb fallido.
report_restart_after_failed_initdb() { # <contenedor corto>
    local short="$1" output rc=0 verify_rc=0

    docker_cli start "$(container_name "${short}")" >/dev/null
    wait_for_server "${short}" || rc=$?
    if (( rc != WAIT_READY )); then
        note "${short}: al reiniciar sobre el mismo volumen el contenedor no queda listo (espera: ${rc})."
        return 0
    fi
    output="$(run_verify_roles "${short}" --expect-test-role 2>&1)" || verify_rc=$?
    record_output "${output}"
    note "${short}: al reiniciar, PostgreSQL arranca sin repetir initdb y sin roles fleet_*; verify-roles.sh da ${verify_rc} (riesgo escalado en el informe)."
    expect_nonzero "verify-roles.sh detecta el estado incompleto tras el reinicio" "${verify_rc}"
}

# I-10 (CA-3, CA-4, CA-8): POSTGRES_DB sin definir, y FLEET_OWNER_PASSWORD presente.
case_i10_initdb_rejects_invalid_environment() {
    local env_file="${SECRETS_DIR}/i10-no-database.env"

    # Sin POSTGRES_DB la imagen pone POSTGRES_DB=POSTGRES_USER=postgres, que se rechaza.
    write_cluster_env "${env_file}" dev "${NO_DATABASE}"
    assert_initdb_aborts i10-no-database "${env_file}" "POSTGRES_DB no puede ser postgres" exec
    report_restart_after_failed_initdb i10-no-database

    env_file="${SECRETS_DIR}/i10-owner-plain.env"
    write_cluster_env "${env_file}" dev "${APP_DATABASE_DEFAULT}" \
        "FLEET_OWNER_PASSWORD=$(state_get base.password.fleet_owner)"
    assert_initdb_aborts i10-owner-plain "${env_file}" "FLEET_OWNER_PASSWORD no debe llegar al contenedor db" exec
    report_restart_after_failed_initdb i10-owner-plain
}

# I-21 (CA-11, CA-4): POSTGRES_DB con mayúsculas y guion.
case_i21_mixed_case_database() {
    local output rc=0

    assert_initdb_log_ok mixedcase running
    output="$(psql_super mixedcase "${MAINTENANCE_DATABASE}" --set "app_database=${MIXED_CASE_DATABASE}" <<'SQL'
SELECT pg_catalog.string_agg(pg_catalog.concat_ws(':', a.grantee::pg_catalog.regrole, a.privilege_type),
                             ',' ORDER BY pg_catalog.concat_ws(':', a.grantee::pg_catalog.regrole, a.privilege_type) COLLATE "C")
  FROM pg_catalog.pg_database AS d
 CROSS JOIN LATERAL pg_catalog.aclexplode(d.datacl) AS a
 WHERE d.datname = :'app_database'
   AND a.grantee OPERATOR(pg_catalog.<>) d.datdba;
SQL
)"
    expect_equal "datacl de \"${MIXED_CASE_DATABASE}\": solo CONNECT de fleet_app y fleet_owner" \
        "${output}" "fleet_app:CONNECT,fleet_owner:CONNECT"
    expect_equal "datacl de postgres igual que en una imagen limpia" "$(postgres_datacl mixedcase)" "$(postgres_datacl reference)"
    output="$(run_verify_roles mixedcase 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "verify-roles.sh --compose con POSTGRES_DB=${MIXED_CASE_DATABASE}" "${rc}" 0 "${output}"
}

# I-23 (CA-12): 10-fleet-roles.sh sin bit de ejecución (la imagen lo carga con source).
case_i23_initdb_sourced() {
    local env_file="${SECRETS_DIR}/i23-reserved.env"

    assert_dev_cluster_initialized noexec sourcing

    write_cluster_env "${env_file}" dev "${MAINTENANCE_DATABASE}"
    assert_initdb_aborts i23-reserved "${env_file}" "POSTGRES_DB no puede ser postgres" noexec
    expect_contains "la imagen cargó el script con source" "$(server_log i23-reserved)" "sourcing ${INITDB_SCRIPT}"
}

# I-24 (CA-13): db recreado sin POSTGRES_DB sobre un volumen ya inicializado.
case_i24_verify_roles_without_database() {
    local env_file="${SECRETS_DIR}/i24.env" output rc=0

    docker_cli rm -f "$(container_name prod)" >/dev/null
    state_set cluster.prod.status removed
    write_cluster_env "${env_file}" ok "${NO_DATABASE}"
    start_container --name i24 --env "${env_file}" --initdb exec --data prod-data
    wait_for_server i24 || rc=$?
    expect_exit_code "el contenedor recreado arranca sobre el volumen existente" "${rc}" "${WAIT_READY}"
    expect_contains "la imagen no repite initdb" "$(server_log i24)" "${IMAGE_SKIPS_INIT_MESSAGE}"
    rc=0
    output="$(run_verify_roles i24 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "verify-roles.sh --compose sin POSTGRES_DB en db" "${rc}" 2 "${output}"
    expect_contains "mensaje que nombra la variable" "${output}" "no define POSTGRES_DB"
    expect_not_contains "no consulta nada (tampoco la pasada de template1)" "${output}" "verify-roles: base ${TEMPLATE_DATABASE}"
}
