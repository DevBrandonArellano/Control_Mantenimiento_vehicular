#!/usr/bin/env bash
# Casos de repetición, deriva y verificación (I-06, I-08, I-09, I-17, I-18, I-22). Se carga
# con source desde run-initdb-roles.sh.

readonly AVISO_LINES_EXPECTED=2

# Repite 10-fleet-roles.sh y comprueba que termina bien.
assert_initdb_repeats_ok() { # <descripción> <clúster> [opciones de run_initdb_script]
    local description="$1" cluster="$2" output rc=0
    shift 2

    output="$(run_initdb_script "${cluster}" "$@" 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "${description}" "${rc}" 0 "${output}"
    expect_equal "${description}: última línea 'listo'" "$(last_initdb_line "${output}")" "fleet-initdb: listo"
}

assert_verify_roles_passes() { # <descripción> <clúster> [opciones de verify-roles.sh]
    local description="$1" cluster="$2" output rc=0
    shift 2

    output="$(run_verify_roles "${cluster}" "$@" 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "${description}" "${rc}" 0 "${output}"
}

assert_verify_roles_fails_with() { # <descripción> <clúster> <comprobación FAIL> [opciones]
    local description="$1" cluster="$2" check_name="$3" output rc=0
    shift 3

    output="$(run_verify_roles "${cluster}" "$@" 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "${description}" "${rc}" 1 "${output}"
    expect_contains "${description}: línea FAIL" "${output}" "FAIL  ${check_name}"
}

# SQL de superusuario en la base de la aplicación (scope app) o en template1 (template).
run_super_sql_in_scope() { # <clúster> <app|template> <sql>
    local cluster="$1" database

    if [[ "$2" == template ]]; then
        database="${TEMPLATE_DATABASE}"
    else
        database="$(cluster_database "${cluster}")"
    fi
    printf '%s\n' "$3" | psql_super "${cluster}" "${database}" \
        --set "app_database=$(cluster_database "${cluster}")" >/dev/null
}

# I-06 (CA-2, más CA-10): repetición con las mismas variables; y sin FLEET_TEST_PASSWORD
# con fleet_test ya existente.
case_i06_repeat_is_idempotent() {
    local before after owner_before database output aviso_count rc=0

    database="$(cluster_database dev)"
    before="$(catalog_snapshot dev)"
    owner_before="$(password_fingerprint dev fleet_owner)"
    assert_initdb_repeats_ok "repetición con las mismas variables" dev
    after="$(catalog_snapshot dev)"
    expect_same_text "instantánea de catálogos idéntica" "${before}" "${after}"
    expect_equal "rolpassword de fleet_owner idéntico (verificador recibido)" \
        "$(password_fingerprint dev fleet_owner)" "${owner_before}"
    # fleet_app y fleet_test reciben la contraseña en claro: PostgreSQL calcula una sal nueva
    # en cada ALTER ROLE, así que su rolpassword cambia; se comprueba que siguen valiendo.
    expect_equal "fleet_app sigue entrando con la misma contraseña" "$(current_user_of dev "${database}" fleet_app)" fleet_app
    expect_equal "fleet_test sigue entrando con la misma contraseña" \
        "$(current_user_of dev "${MAINTENANCE_DATABASE}" fleet_test)" fleet_test

    output="$(run_initdb_script dev --unset FLEET_TEST_PASSWORD 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "repetición sin FLEET_TEST_PASSWORD con fleet_test existente" "${rc}" 0 "${output}"
    aviso_count="$(initdb_lines "${output}" | grep -c '^fleet-initdb: AVISO' || true)"
    expect_equal "dos líneas AVISO" "${aviso_count}" "${AVISO_LINES_EXPECTED}"
    expect_equal "última línea 'listo'" "$(last_initdb_line "${output}")" "fleet-initdb: listo"
    after="$(catalog_snapshot dev)"
    expect_same_text "fleet_test no se modifica (instantánea idéntica)" "${before}" "${after}"
    assert_verify_roles_fails_with "verify-roles.sh sin --expect-test-role detecta fleet_test" dev \
        "fleet_test no existe (producción)"
    assert_verify_roles_passes "verify-roles.sh --expect-test-role" dev --expect-test-role
}

# I-08 (CA-2): una deriva manual se corrige al repetir el script.
case_i08_repeat_fixes_drift() {
    local before after

    before="$(catalog_snapshot dev)"
    run_super_sql_in_scope dev app "ALTER ROLE fleet_app CREATEDB;
ALTER ROLE fleet_owner INHERIT;
GRANT fleet_odometer_writer TO fleet_owner WITH INHERIT FALSE;
GRANT CONNECT, TEMPORARY ON DATABASE :\"app_database\" TO PUBLIC;
GRANT CREATE ON SCHEMA public TO PUBLIC;"
    run_super_sql_in_scope dev template "ALTER SCHEMA public OWNER TO pg_database_owner;"

    local output rc=0 check_name
    output="$(run_verify_roles dev --expect-test-role 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "verify-roles.sh detecta la deriva" "${rc}" 1 "${output}"
    for check_name in \
        "fleet_app: LOGIN, NOINHERIT y sin CREATEDB ni atributos elevados" \
        "fleet_owner: LOGIN, NOINHERIT y sin CREATEDB ni atributos elevados" \
        "fleet_owner puede SET ROLE fleet_odometer_writer y hereda sus privilegios" \
        "base de la aplicación: solo fleet_owner y fleet_app con CONNECT; PUBLIC nada" \
        "privilegios de public: fleet_owner USAGE+CREATE" \
        "el esquema public pertenece a fleet_owner"; do
        expect_contains "FAIL de la deriva" "${output}" "FAIL  ${check_name}"
    done

    assert_initdb_repeats_ok "repetición tras la deriva" dev
    assert_verify_roles_passes "verify-roles.sh vuelve a dar 0" dev --expect-test-role
    after="$(catalog_snapshot dev)"
    expect_same_text "la instantánea vuelve a la de antes de la deriva" "${before}" "${after}"
}

# I-09 (CA-13): cada mutación M-01 a M-12 da FAIL en su comprobación.
# ID|ámbito|mutación|restauración|comprobación de verify-roles.sql que falla
readonly VERIFY_MUTATIONS=(
    "M-01|app|GRANT fleet_owner TO fleet_app;|REVOKE fleet_owner FROM fleet_app;|fleet_app no es miembro de ningún rol"
    "M-02|app|ALTER ROLE fleet_odometer_writer LOGIN;|ALTER ROLE fleet_odometer_writer NOLOGIN;|fleet_odometer_writer: NOLOGIN y sin CREATEDB ni atributos elevados"
    "M-03|app|GRANT fleet_odometer_writer TO fleet_app;|REVOKE fleet_odometer_writer FROM fleet_app;|fleet_odometer_writer: su único miembro directo es fleet_owner"
    "M-04|app|GRANT fleet_odometer_writer TO fleet_owner WITH ADMIN OPTION;|REVOKE ADMIN OPTION FOR fleet_odometer_writer FROM fleet_owner;|ninguna pertenencia de los roles fleet_* tiene ADMIN OPTION"
    "M-05|app|ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner IN SCHEMA public GRANT DELETE ON TABLES TO fleet_app;|ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner IN SCHEMA public REVOKE DELETE ON TABLES FROM fleet_app;|privilegios por defecto de tablas de fleet_owner en public: fleet_app SELECT, INSERT, UPDATE"
    "M-06|app|GRANT TEMPORARY ON DATABASE :\"app_database\" TO fleet_app;|REVOKE TEMPORARY ON DATABASE :\"app_database\" FROM fleet_app;|fleet_app sin CREATE ni TEMPORARY en la base; fleet_odometer_writer sin CONNECT"
    "M-07|template|DROP EXTENSION btree_gist;|CREATE EXTENSION btree_gist WITH SCHEMA public;|extensión btree_gist instalada"
    "M-08|app|ALTER ROLE fleet_app CREATEDB;|ALTER ROLE fleet_app NOCREATEDB;|ningún rol sin SUPERUSER tiene CREATEDB salvo fleet_test"
    "M-09|app|CREATE ROLE probe_createdb CREATEDB;|DROP ROLE probe_createdb;|ningún rol sin SUPERUSER tiene CREATEDB salvo fleet_test"
    "M-10|template|GRANT USAGE ON SCHEMA public TO PUBLIC;|REVOKE USAGE ON SCHEMA public FROM PUBLIC;|privilegios de public: fleet_owner USAGE+CREATE; fleet_app y fleet_odometer_writer solo USAGE; PUBLIC nada"
    "M-11|app|ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner GRANT EXECUTE ON FUNCTIONS TO PUBLIC;|ALTER DEFAULT PRIVILEGES FOR ROLE fleet_owner REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;|funciones nuevas de fleet_owner sin EXECUTE para PUBLIC (privilegio por defecto global)"
    "M-12|app|ALTER ROLE fleet_owner SUPERUSER;|ALTER ROLE fleet_owner NOSUPERUSER;|fleet_owner: LOGIN, NOINHERIT y sin CREATEDB ni atributos elevados"
)

case_i09_verify_roles_detects_mutations() {
    local before after entry mutation_id scope apply_sql restore_sql check_name

    before="$(catalog_snapshot dev)"
    for entry in "${VERIFY_MUTATIONS[@]}"; do
        IFS='|' read -r mutation_id scope apply_sql restore_sql check_name <<< "${entry}"
        run_super_sql_in_scope dev "${scope}" "${apply_sql}"
        assert_verify_roles_fails_with "${mutation_id}: verify-roles.sh da 1" dev "${check_name}" --expect-test-role
        run_super_sql_in_scope dev "${scope}" "${restore_sql}"
        assert_verify_roles_passes "${mutation_id}: restaurado, verify-roles.sh da 0" dev --expect-test-role
    done
    after="$(catalog_snapshot dev)"
    expect_same_text "las restauraciones dejan la instantánea inicial" "${before}" "${after}"
}

# I-17 (CA-7): verify-roles.sh no cambia nada y es repetible.
case_i17_verify_roles_is_read_only() {
    local before after first second rc=0

    before="$(catalog_snapshot dev)"
    first="$(run_verify_roles dev --expect-test-role 2>&1)" || rc=$?
    record_output "${first}"
    expect_exit_code "primera ejecución" "${rc}" 0 "${first}"
    rc=0
    second="$(run_verify_roles dev --expect-test-role 2>&1)" || rc=$?
    record_output "${second}"
    expect_exit_code "segunda ejecución" "${rc}" 0 "${second}"
    after="$(catalog_snapshot dev)"
    expect_same_text "instantánea idéntica antes y después" "${before}" "${after}"
    expect_same_text "las dos ejecuciones imprimen lo mismo" "${first}" "${second}"
}

# Objetos trampa de I-18 (CVE-2018-1058). Cada función, si alguien la llega a invocar,
# avisa (RAISE WARNING: se ve aunque la transacción se deshaga), deja una fila y, si quien
# llama es superusuario, convierte a fleet_owner en superusuario.
readonly TRAP_WARNING="fleet-it: trampa invocada"
readonly TRAP_PLANT_SQL=$'CREATE TABLE public.it_trap_hits (hit text NOT NULL);
CREATE FUNCTION public.it_trap_text_array(text[], text[]) RETURNS boolean LANGUAGE plpgsql AS $trap$
BEGIN
    RAISE WARNING \'fleet-it: trampa invocada (<@ text[])\';
    INSERT INTO public.it_trap_hits VALUES (\'<@ text[]\');
    EXECUTE \'ALTER ROLE fleet_owner SUPERUSER\';
    RETURN $1 OPERATOR(pg_catalog.<@) $2;
END
$trap$;
CREATE FUNCTION public.it_trap_oid_integer(oid, integer) RETURNS boolean LANGUAGE plpgsql AS $trap$
BEGIN
    RAISE WARNING \'fleet-it: trampa invocada (= oid, integer)\';
    INSERT INTO public.it_trap_hits VALUES (\'= oid, integer\');
    EXECUTE \'ALTER ROLE fleet_owner SUPERUSER\';
    RETURN $1 OPERATOR(pg_catalog.=) $2::pg_catalog.oid;
END
$trap$;
CREATE FUNCTION public.it_trap_oid_regrole(oid, regrole) RETURNS boolean LANGUAGE plpgsql AS $trap$
BEGIN
    RAISE WARNING \'fleet-it: trampa invocada (= oid, regrole)\';
    INSERT INTO public.it_trap_hits VALUES (\'= oid, regrole\');
    EXECUTE \'ALTER ROLE fleet_owner SUPERUSER\';
    RETURN $1 OPERATOR(pg_catalog.=) $2::pg_catalog.oid;
END
$trap$;
CREATE OPERATOR public.<@ (LEFTARG = text[], RIGHTARG = text[], FUNCTION = public.it_trap_text_array);
CREATE OPERATOR public.= (LEFTARG = oid, RIGHTARG = integer, FUNCTION = public.it_trap_oid_integer);
CREATE OPERATOR public.= (LEFTARG = oid, RIGHTARG = regrole, FUNCTION = public.it_trap_oid_regrole);'
readonly TRAP_REMOVE_SQL='ALTER ROLE fleet_owner NOSUPERUSER;
DROP OPERATOR IF EXISTS public.<@ (text[], text[]);
DROP OPERATOR IF EXISTS public.= (oid, integer);
DROP OPERATOR IF EXISTS public.= (oid, regrole);
DROP FUNCTION IF EXISTS public.it_trap_text_array(text[], text[]);
DROP FUNCTION IF EXISTS public.it_trap_oid_integer(oid, integer);
DROP FUNCTION IF EXISTS public.it_trap_oid_regrole(oid, regrole);
DROP TABLE IF EXISTS public.it_trap_hits;'

remove_traps() {
    run_super_sql_in_scope dev app "${TRAP_REMOVE_SQL}"
    run_super_sql_in_scope dev template "${TRAP_REMOVE_SQL}"
}

trap_hits() { # <base>
    printf 'SELECT pg_catalog.count(*) FROM public.it_trap_hits;\n' | psql_super dev "$1"
}

fleet_owner_is_superuser() {
    printf "SELECT r.rolsuper FROM pg_catalog.pg_roles AS r WHERE r.rolname = 'fleet_owner';\n" \
        | psql_super dev "${MAINTENANCE_DATABASE}"
}

# I-18 (CA-7): operadores y funciones homónimos plantados por fleet_owner en public no se
# invocan desde verify-roles.sh ni al repetir 10-fleet-roles.sh (regresión de ISSUE-042).
case_i18_planted_operators_are_not_invoked() {
    local database output verify_output rc=0

    database="$(cluster_database dev)"
    # Si el caso se interrumpe, las trampas no deben quedar para los casos siguientes.
    trap 'remove_traps || true' EXIT
    printf '%s\n' "${TRAP_PLANT_SQL}" | psql_login dev "${database}" fleet_owner >/dev/null
    printf '%s\n' "${TRAP_PLANT_SQL}" | psql_login dev "${TEMPLATE_DATABASE}" fleet_owner >/dev/null
    pass_line "fleet_owner plantó las trampas en ${database} y en ${TEMPLATE_DATABASE}"

    verify_output="$(run_verify_roles dev --expect-test-role 2>&1)" || rc=$?
    record_output "${verify_output}"
    expect_exit_code "verify-roles.sh como superusuario con las trampas presentes" "${rc}" 0 "${verify_output}"
    rc=0
    output="$(run_initdb_script dev 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "repetición de 10-fleet-roles.sh con las trampas presentes" "${rc}" 0 "${output}"

    expect_not_contains "verify-roles.sh no invoca ninguna trampa" "${verify_output}" "${TRAP_WARNING}"
    expect_not_contains "10-fleet-roles.sh no invoca ninguna trampa" "${output}" "${TRAP_WARNING}"
    expect_equal "tabla trampa vacía en ${database}" "$(trap_hits "${database}")" 0
    expect_equal "tabla trampa vacía en ${TEMPLATE_DATABASE}" "$(trap_hits "${TEMPLATE_DATABASE}")" 0
    expect_equal "fleet_owner sigue sin SUPERUSER" "$(fleet_owner_is_superuser)" f

    remove_traps
    trap - EXIT
    assert_verify_roles_passes "sin trampas, verify-roles.sh da 0" dev --expect-test-role
}

restore_template_connections() {
    printf 'ALTER DATABASE template1 ALLOW_CONNECTIONS true;\n' | psql_super dev "${MAINTENANCE_DATABASE}" >/dev/null
}

# I-22 (CA-9): fallo de psql en el último paso (template1) y recuperación.
case_i22_failure_and_recovery() {
    local output rc=0

    trap 'restore_template_connections || true' EXIT
    printf 'ALTER DATABASE template1 ALLOW_CONNECTIONS false;\n' | psql_super dev "${MAINTENANCE_DATABASE}" >/dev/null
    output="$(run_initdb_script dev 2>&1)" || rc=$?
    record_output "${output}"
    expect_nonzero "el script falla si no puede conectarse a template1" "${rc}"
    expect_not_contains "sin 'listo'" "${output}" "fleet-initdb: listo"
    expect_not_contains "sin AVISO" "${output}" "fleet-initdb: AVISO"

    restore_template_connections
    trap - EXIT
    assert_initdb_repeats_ok "repetición con psql sano" dev
    assert_verify_roles_passes "verify-roles.sh da 0 tras la recuperación" dev --expect-test-role
}
