#!/usr/bin/env bash
# Casos de privilegios ejercitados con sentencias reales, no solo con catálogos
# (I-11, I-12, I-13, I-14, I-15, I-16, I-20). Se carga con source desde run-initdb-roles.sh.
# Lo que verify-roles.sql ya comprueba en catálogo no se repite aquí (ISSUE-047): estos
# casos lo confirman ejecutando la operación con el rol real y esperando 42501 o éxito.

readonly INSUFFICIENT_PRIVILEGE="42501"
readonly TEST_DATABASE="test_ci"
readonly NEW_DATABASE="it_i20_new"
readonly REVOKE_WARNING="no privileges could be revoked"
readonly CONNECT_DENIED_MESSAGE="permission denied for database"
readonly PROBE_LOGIN_ROLE="probe_login"

# Ejecuta SQL como <rol> y espera 42501.
assert_denied() { # <descripción> <clúster> <base> <rol> <sql>
    local output rc=0

    output="$(printf '%s\n' "$5" | psql_login "$2" "$3" "$4" 2>&1)" || rc=$?
    expect_sqlstate "$1" "${rc}" "${output}" "${INSUFFICIENT_PRIVILEGE}"
}

# I-11 (CA-5): SET ROLE.
case_i11_set_role() {
    local database target

    database="$(cluster_database dev)"
    for target in fleet_owner fleet_odometer_writer; do
        assert_denied "fleet_app: SET ROLE ${target}" dev "${database}" fleet_app "SET ROLE ${target};"
    done
    expect_equal "fleet_owner: SET ROLE fleet_odometer_writer funciona" \
        "$(printf 'SET ROLE fleet_odometer_writer;\nSELECT current_user;\n' | psql_login dev "${database}" fleet_owner)" \
        fleet_odometer_writer
}

# I-12 (CA-5): migración del tipo 3 simulada como fleet_owner, en una transacción que se
# deshace (regresión de ISSUE-044).
readonly TYPE3_MIGRATION_SQL=$'BEGIN;
CREATE TABLE public.it_i12_reading (id bigint PRIMARY KEY);
CREATE FUNCTION public.it_i12_apply_fn() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $fn$ BEGIN PERFORM 1 FROM public.it_i12_reading; RETURN NULL; END $fn$;
GRANT CREATE ON SCHEMA public TO fleet_odometer_writer;
ALTER FUNCTION public.it_i12_apply_fn() OWNER TO fleet_odometer_writer;
REVOKE CREATE ON SCHEMA public FROM fleet_odometer_writer;
REVOKE EXECUTE ON FUNCTION public.it_i12_apply_fn() FROM PUBLIC;
SELECT pg_catalog.concat(\'owner=\', p.proowner::pg_catalog.regrole)
  FROM pg_catalog.pg_proc AS p
 WHERE p.oid OPERATOR(pg_catalog.=) \'public.it_i12_apply_fn()\'::pg_catalog.regprocedure;
SELECT pg_catalog.concat(\'app_execute=\',
           pg_catalog.has_function_privilege(\'fleet_app\', \'public.it_i12_apply_fn()\', \'EXECUTE\'));
SELECT pg_catalog.concat(\'writer_create=\',
           pg_catalog.has_schema_privilege(\'fleet_odometer_writer\', \'public\', \'CREATE\'));
CREATE OR REPLACE FUNCTION public.it_i12_apply_fn() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
    SET search_path = pg_catalog, public, pg_temp
    AS $fn$ BEGIN RETURN NULL; END $fn$;
SELECT \'replaced=ok\';
DROP FUNCTION public.it_i12_apply_fn();
SELECT \'dropped=ok\';
ROLLBACK;'
readonly TYPE3_MIGRATION_EXPECTED=$'owner=fleet_odometer_writer\napp_execute=f\nwriter_create=f\nreplaced=ok\ndropped=ok'

case_i12_type3_migration_as_owner() {
    local database output rc=0

    database="$(cluster_database dev)"
    output="$(printf '%s\n' "${TYPE3_MIGRATION_SQL}" | psql_login dev "${database}" fleet_owner 2>&1)" || rc=$?
    expect_exit_code "la migración simulada termina sin error" "${rc}" 0 "${output}"
    expect_not_contains "REVOKE EXECUTE sin el aviso '${REVOKE_WARNING}'" "${output}" "${REVOKE_WARNING}"
    expect_not_contains "ningún WARNING" "${output}" "WARNING"
    expect_equal "dueño, EXECUTE, CREATE retirado, CREATE OR REPLACE y DROP" "${output}" "${TYPE3_MIGRATION_EXPECTED}"
}

drop_database_if_exists() { # <clúster> <base>
    printf 'DROP DATABASE IF EXISTS %s WITH (FORCE);\n' "$2" | psql_super "$1" "${MAINTENANCE_DATABASE}" >/dev/null
}

# I-13 (CA-10, CA-11): fleet_test crea test_ci desde template1 y solo con SET ROLE
# fleet_owner crea objetos en ella.
case_i13_test_role_creates_test_database() {
    local output rc=0

    drop_database_if_exists dev "${TEST_DATABASE}"
    trap "drop_database_if_exists dev ${TEST_DATABASE} || true" EXIT
    printf 'CREATE DATABASE %s;\n' "${TEST_DATABASE}" | psql_login dev "${MAINTENANCE_DATABASE}" fleet_test
    pass_line "fleet_test crea ${TEST_DATABASE} (CREATEDB)"
    assert_denied "fleet_test sin SET ROLE no crea tablas en public" dev "${TEST_DATABASE}" fleet_test \
        "CREATE TABLE public.t (id bigint);"
    output="$(psql_login dev "${TEST_DATABASE}" fleet_test <<'SQL'
SET ROLE fleet_owner;
CREATE TABLE public.t (id bigserial PRIMARY KEY, note text);
SELECT pg_catalog.concat_ws('|', t.tableowner,
           pg_catalog.has_table_privilege('fleet_app', 'public.t', 'SELECT'),
           pg_catalog.has_table_privilege('fleet_app', 'public.t', 'INSERT'),
           pg_catalog.has_table_privilege('fleet_app', 'public.t', 'UPDATE'))
  FROM pg_catalog.pg_tables AS t
 WHERE t.schemaname OPERATOR(pg_catalog.=) 'public' AND t.tablename OPERATOR(pg_catalog.=) 't';
SQL
)"
    expect_equal "con SET ROLE fleet_owner: dueño fleet_owner y fleet_app con SELECT, INSERT, UPDATE" \
        "${output}" "fleet_owner|t|t|t"
    output="$(run_verify_sql dev "${TEST_DATABASE}" template on 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "verify-roles.sql scope=template sobre ${TEST_DATABASE}" "${rc}" 0 "${output}"
    printf 'DROP DATABASE %s;\n' "${TEST_DATABASE}" | psql_login dev "${MAINTENANCE_DATABASE}" fleet_test
    pass_line "fleet_test borra ${TEST_DATABASE}"
    trap - EXIT
}

# I-14 (CA-6): un rol sin privilegios no se conecta; fleet_app no crea objetos.
case_i14_least_privilege_on_database_and_schema() {
    local database checked_database output rc=0

    database="$(cluster_database dev)"
    trap "printf 'DROP ROLE IF EXISTS ${PROBE_LOGIN_ROLE};\n' | psql_super dev ${MAINTENANCE_DATABASE} >/dev/null || true" EXIT
    printf 'CREATE ROLE %s LOGIN;\n' "${PROBE_LOGIN_ROLE}" | psql_super dev "${MAINTENANCE_DATABASE}"
    output="$(printf 'SELECT 1;\n' | psql_socket dev "${database}" "${PROBE_LOGIN_ROLE}" 2>&1)" || rc=$?
    expect_nonzero "${PROBE_LOGIN_ROLE} no puede conectarse a ${database}" "${rc}"
    expect_contains "${PROBE_LOGIN_ROLE}: falta CONNECT (42501)" "${output}" "${CONNECT_DENIED_MESSAGE}"
    for checked_database in "${database}" "${TEMPLATE_DATABASE}"; do
        expect_equal "${PROBE_LOGIN_ROLE} sin USAGE en public de ${checked_database}" \
            "$(printf "SELECT pg_catalog.has_schema_privilege('%s', 'public', 'USAGE');\n" "${PROBE_LOGIN_ROLE}" \
                | psql_super dev "${checked_database}")" f
    done
    printf 'DROP ROLE %s;\n' "${PROBE_LOGIN_ROLE}" | psql_super dev "${MAINTENANCE_DATABASE}"
    trap - EXIT

    assert_denied "fleet_app: CREATE TEMP TABLE" dev "${database}" fleet_app "CREATE TEMP TABLE it_tmp (id integer);"
    assert_denied "fleet_app: CREATE TABLE public.x" dev "${database}" fleet_app "CREATE TABLE public.it_x (id integer);"
    assert_denied "fleet_app: CREATE SCHEMA" dev "${database}" fleet_app "CREATE SCHEMA it_s;"
}

# I-15 (CA-6): privilegios por defecto sobre objetos nuevos de fleet_owner en la base de la
# aplicación, comprobados en catálogo y con sentencias reales de fleet_app.
readonly I15_OBJECTS_SQL='CREATE TABLE public.it_i15_item (id bigserial PRIMARY KEY, note text);
CREATE FUNCTION public.it_i15_fn() RETURNS integer LANGUAGE sql AS $fn$ SELECT 1 $fn$;'
readonly I15_DROP_SQL='DROP TABLE IF EXISTS public.it_i15_item;
DROP FUNCTION IF EXISTS public.it_i15_fn();'
# SELECT|INSERT|UPDATE|DELETE|TRUNCATE|REFERENCES|TRIGGER|MAINTAIN (tabla),
# USAGE|SELECT|UPDATE (secuencia), EXECUTE de fleet_app y de PUBLIC (función).
readonly I15_EXPECTED_PRIVILEGES='t|t|t|f|f|f|f|f|t|t|f|f|f'

drop_i15_objects() {
    printf '%s\n' "${I15_DROP_SQL}" | psql_super dev "$(cluster_database dev)" >/dev/null
}

case_i15_default_privileges_on_new_objects() {
    local database output rc=0

    database="$(cluster_database dev)"
    trap 'drop_i15_objects || true' EXIT
    printf '%s\n' "${I15_OBJECTS_SQL}" | psql_login dev "${database}" fleet_owner
    output="$(psql_super dev "${database}" <<'SQL'
SELECT pg_catalog.concat_ws('|',
           pg_catalog.has_table_privilege('fleet_app', 'public.it_i15_item', 'SELECT'),
           pg_catalog.has_table_privilege('fleet_app', 'public.it_i15_item', 'INSERT'),
           pg_catalog.has_table_privilege('fleet_app', 'public.it_i15_item', 'UPDATE'),
           pg_catalog.has_table_privilege('fleet_app', 'public.it_i15_item', 'DELETE'),
           pg_catalog.has_table_privilege('fleet_app', 'public.it_i15_item', 'TRUNCATE'),
           pg_catalog.has_table_privilege('fleet_app', 'public.it_i15_item', 'REFERENCES'),
           pg_catalog.has_table_privilege('fleet_app', 'public.it_i15_item', 'TRIGGER'),
           pg_catalog.has_table_privilege('fleet_app', 'public.it_i15_item', 'MAINTAIN'),
           pg_catalog.has_sequence_privilege('fleet_app', 'public.it_i15_item_id_seq', 'USAGE'),
           pg_catalog.has_sequence_privilege('fleet_app', 'public.it_i15_item_id_seq', 'SELECT'),
           pg_catalog.has_sequence_privilege('fleet_app', 'public.it_i15_item_id_seq', 'UPDATE'),
           pg_catalog.has_function_privilege('fleet_app', 'public.it_i15_fn()', 'EXECUTE'),
           EXISTS (SELECT FROM pg_catalog.pg_proc AS p
                    CROSS JOIN LATERAL pg_catalog.aclexplode(
                        COALESCE(p.proacl, pg_catalog.acldefault('f', p.proowner))) AS a
                    WHERE p.oid OPERATOR(pg_catalog.=) 'public.it_i15_fn()'::pg_catalog.regprocedure
                      AND a.grantee OPERATOR(pg_catalog.=) 0::pg_catalog.oid
                      AND a.privilege_type OPERATOR(pg_catalog.=) 'EXECUTE'));
SQL
)"
    expect_equal "privilegios de fleet_app y PUBLIC sobre la tabla, la secuencia y la función" \
        "${output}" "${I15_EXPECTED_PRIVILEGES}"
    output="$(psql_login dev "${database}" fleet_app <<'SQL'
INSERT INTO public.it_i15_item (note) VALUES ('alta');
UPDATE public.it_i15_item SET note = 'cambio';
SELECT pg_catalog.count(*) FROM public.it_i15_item;
SQL
)" || rc=$?
    expect_exit_code "fleet_app inserta (usa la secuencia), actualiza y lee" "${rc}" 0 "${output}"
    expect_equal "fleet_app ve la fila insertada" "${output}" 1
    assert_denied "fleet_app: DELETE" dev "${database}" fleet_app "DELETE FROM public.it_i15_item;"
    assert_denied "fleet_app: TRUNCATE" dev "${database}" fleet_app "TRUNCATE public.it_i15_item;"
    drop_i15_objects
    trap - EXIT
}

# I-16 (CA-6, CA-4): la base postgres conserva el CONNECT de PUBLIC.
case_i16_maintenance_database_untouched() {
    expect_equal "datacl de postgres igual que en una imagen limpia" "$(postgres_datacl dev)" "$(postgres_datacl reference)"
    expect_equal "PUBLIC conserva CONNECT en postgres" \
        "$(printf "SELECT pg_catalog.has_database_privilege('public', 'postgres', 'CONNECT');\n" \
            | psql_super dev "${MAINTENANCE_DATABASE}")" t
    expect_equal "fleet_test se conecta a postgres" \
        "$(printf 'SELECT pg_catalog.current_database();\n' | psql_login dev "${MAINTENANCE_DATABASE}" fleet_test)" \
        "${MAINTENANCE_DATABASE}"
}

template_owner_default_acl() { # <base>
    psql_super dev "$1" <<'SQL'
SELECT pg_catalog.string_agg(s.entry, ',' ORDER BY s.entry COLLATE "C")
  FROM (SELECT pg_catalog.concat_ws(':', COALESCE(n.nspname::text, '*'), d.defaclobjtype,
                   d.defaclacl::text) AS entry
          FROM pg_catalog.pg_default_acl AS d
          LEFT JOIN pg_catalog.pg_namespace AS n ON n.oid OPERATOR(pg_catalog.=) d.defaclnamespace
         WHERE d.defaclrole OPERATOR(pg_catalog.=) 'fleet_owner'::pg_catalog.regrole::pg_catalog.oid) AS s;
SQL
}

# I-20 (CA-11): una base nueva hereda de template1 el dueño de public, btree_gist y los
# privilegios por defecto de fleet_owner.
case_i20_new_database_inherits_template() {
    local output defaults rc=0

    drop_database_if_exists dev "${NEW_DATABASE}"
    trap "drop_database_if_exists dev ${NEW_DATABASE} || true" EXIT
    printf 'CREATE DATABASE %s;\n' "${NEW_DATABASE}" | psql_super dev "${MAINTENANCE_DATABASE}"
    output="$(psql_super dev "${NEW_DATABASE}" <<'SQL'
SELECT pg_catalog.concat_ws('|', n.nspowner::pg_catalog.regrole,
           EXISTS (SELECT FROM pg_catalog.pg_extension AS e
                    WHERE e.extname OPERATOR(pg_catalog.=) 'btree_gist'))
  FROM pg_catalog.pg_namespace AS n
 WHERE n.nspname OPERATOR(pg_catalog.=) 'public';
SQL
)"
    expect_equal "public de fleet_owner y btree_gist presente" "${output}" "fleet_owner|t"
    defaults="$(template_owner_default_acl "${NEW_DATABASE}")"
    expect_equal "privilegios por defecto de fleet_owner iguales a los de template1" \
        "${defaults}" "$(template_owner_default_acl "${TEMPLATE_DATABASE}")"
    expect_contains "incluyen las tablas de public" "${defaults}" "public:r:"
    expect_contains "incluyen las secuencias de public" "${defaults}" "public:S:"
    expect_contains "incluyen las funciones (global)" "${defaults}" "*:f:"
    output="$(run_verify_sql dev "${NEW_DATABASE}" template on 2>&1)" || rc=$?
    record_output "${output}"
    expect_exit_code "verify-roles.sql scope=template sobre ${NEW_DATABASE}" "${rc}" 0 "${output}"
    drop_database_if_exists dev "${NEW_DATABASE}"
    trap - EXIT
}
