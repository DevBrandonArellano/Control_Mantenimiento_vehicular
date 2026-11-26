#!/usr/bin/env bash
# E-78 y E-79: comprobaciones estáticas de los SQL, los scripts y el README de src/database/.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"

README="${DATABASE_SRC_DIR}/README.md"

strip_sql_comments() { sed -E 's/--.*$//' "$1" | grep -v -E '^[[:space:]]*$'; }
statements() { # <archivo> -> una sentencia por línea (sin comentarios; \gset cierra sentencia)
    strip_sql_comments "$1" | sed -E 's/^[[:space:]]*\\gset/;/' | tr '\n' ' ' | tr ';' '\n' | sed -E 's/^[[:space:]]+|[[:space:]]+$//g' | grep -v '^$'
}
without_do_block() { # verify-roles.sql sin el bloque DO $verify$ ... $verify$;
    strip_sql_comments "$1" | awk '/^DO \$verify\$/{skip=1} !skip{print} /^\$verify\$;/{skip=0}'
}

# ---- E-78: verify-roles.sql solo lee y fija search_path primero
verify_clean="$(strip_sql_comments "${VERIFY_SQL}")"
after_stop="$(grep -A1 -E '^\\set ON_ERROR_STOP on' <<< "${verify_clean}" | sed -n 2p)"
check_eq E-78 "primera sentencia tras ON_ERROR_STOP es SET search_path" "${after_stop}" "SET search_path = pg_catalog, pg_temp;"

outside="$(without_do_block "${VERIFY_SQL}" | grep -v -E '^[[:space:]]*\\(if|else|endif|set)')"
bad_outside=""
while IFS= read -r statement; do
    [[ "${statement}" =~ ^(SET[[:space:]]|SELECT[[:space:]]+pg_catalog\.set_config\() ]] || bad_outside+="[${statement}] "
done < <(sed -E 's/^[[:space:]]*\\gset/;/' <<< "${outside}" | tr '\n' ' ' | tr ';' '\n' | sed -E 's/^[[:space:]]+|[[:space:]]+$//g' | grep -v '^$')
check_eq E-78 "fuera del DO solo hay SET, set_config y metacomandos" "${bad_outside}" ""

writes="$(grep -n -i -E '^[[:space:]]*(CREATE|ALTER|DROP|GRANT|REVOKE|INSERT|UPDATE|DELETE|COPY|TRUNCATE)[[:space:]]' <<< "${verify_clean}" || true)"
check_eq E-78 "sin sentencias de escritura en verify-roles.sql" "${writes}" ""
check_eq E-78 "sin pg_authid ni rolpassword" "$(grep -c -i -E 'pg_authid|rolpassword' <<< "${verify_clean}" || true)" 0
total_ops="$(grep -o '<@' <<< "${verify_clean}" | wc -l)"
qualified_ops="$(grep -o 'OPERATOR(pg_catalog\.<@)' <<< "${verify_clean}" | wc -l)"
check_eq E-78 "todo <@ está calificado como OPERATOR(pg_catalog.<@)" "${qualified_ops}" "${total_ops}"
check_cmd E-78 "hay al menos un <@ (la prueba no es vacía)" test "${total_ops}" -gt 0

first_directive() { strip_sql_comments "$1" | head -n 1; }
for sql in 01-roles.sql 02-test-role.sql; do
    check_eq E-78 "${sql} empieza incluyendo session-secrets.sql" "$(first_directive "${INITDB_SQL_DIR}/${sql}")" '\ir session-secrets.sql'
done
for sql in 03-app-database-acl.sql 04-schema-privileges.sql query-role-exists.sql; do
    check_eq E-78 "${sql} empieza incluyendo session-base.sql" "$(first_directive "${INITDB_SQL_DIR}/${sql}")" '\ir session-base.sql'
done
check_eq E-78 "session-secrets.sql incluye session-base.sql antes que nada" "$(first_directive "${INITDB_SQL_DIR}/session-secrets.sql")" '\ir session-base.sql'
base_clean="$(strip_sql_comments "${INITDB_SQL_DIR}/session-base.sql")"
check_eq E-78 "session-base.sql: ON_ERROR_STOP y luego search_path" \
    "$(sed -n 1,2p <<< "${base_clean}" | tr '\n' ' ')" '\set ON_ERROR_STOP on SET search_path = pg_catalog, pg_temp; '

# ---- E-79: sin secretos versionados y la Fase 3 fuera de initdb
literal_password="$(grep -rn -i -E "PASSWORD[[:space:]]+'" "${DATABASE_SRC_DIR}" || true)"
check_eq E-79 "ningún literal PASSWORD '...' en src/database" "${literal_password}" ""
verifier_literal="$(grep -rn -E 'SCRAM-SHA-256[$][0-9]+:[A-Za-z0-9+/=]{4,}' "${DATABASE_SRC_DIR}" || true)"
check_eq E-79 "ningún verificador SCRAM con valor en src/database" "${verifier_literal}" ""

initdb_statements="$(for f in "${INITDB_SQL_DIR}"/*.sql; do statements "${f}"; done)"
check_eq E-79 "sin GRANT ... DELETE en initdb" "$(grep -c -i -E '^GRANT[^;]*\bDELETE\b' <<< "${initdb_statements}" || true)" 0
check_eq E-79 "sin privilegios de columna en initdb" \
    "$(grep -c -i -E '^(GRANT|REVOKE)[[:space:]]+(SELECT|INSERT|UPDATE|REFERENCES)[[:space:]]*\(' <<< "${initdb_statements}" || true)" 0
check_eq E-79 "sin GRANT CREATE ON SCHEMA en initdb" "$(grep -c -i -E '^GRANT[[:space:]]+CREATE[[:space:]]+ON[[:space:]]+SCHEMA' <<< "${initdb_statements}" || true)" 0
check_eq E-79 "sin CREATE TABLE ni CREATE FUNCTION en initdb" \
    "$(grep -c -i -E 'CREATE[[:space:]]+(OR[[:space:]]+REPLACE[[:space:]]+)?(TABLE|FUNCTION)' <<< "${initdb_statements}" || true)" 0
check_cmd E-79 "las sentencias de initdb se extrajeron (la prueba no es vacía)" test "$(wc -l <<< "${initdb_statements}")" -gt 5

phase3_section="$(awk '/^## Qué queda para las migraciones de la Fase 3/{on=1; next} /^## /{on=0} on' "${README}")"
check_cmd E-79 "README tiene la sección de pendientes de la Fase 3" test -n "${phase3_section}"
for topic in 'DELETE' 'UPDATE' 'fleet_odometer_writer' 'CREATE ON SCHEMA public' 'BtreeGistExtension'; do
    check_contains E-79 "README Fase 3 menciona ${topic}" "${phase3_section}" "${topic}"
done
skip E-79 "secret-scan requiere Docker (se ejecuta con security_scan)"

finish
