#!/usr/bin/env bash
# Prepara PostgreSQL para la aplicación: roles, pertenencias, extensiones, propietario
# del esquema public y privilegios por defecto (.claude/rules/stack/database.md §1, Roles).
#
# Cuándo se ejecuta:
#   - Lo ejecuta la imagen oficial postgres:18 la primera vez que arranca con el volumen
#     de datos vacío (este directorio se monta en /docker-entrypoint-initdb.d/).
#   - Se puede repetir sin error (idempotente) dentro del contenedor db, p. ej. tras rotar
#     una contraseña:  docker compose exec db /docker-entrypoint-initdb.d/10-fleet-roles.sh
#     (el contenedor debe recibir las mismas variables que en el arranque inicial).
#
# Variables de entorno (las contraseñas nunca se escriben en el repositorio):
#   POSTGRES_USER            superusuario de la imagen (por defecto postgres)
#   POSTGRES_DB              base de la aplicación (por defecto, igual que POSTGRES_USER)
#   FLEET_OWNER_PASSWORD     obligatoria; contraseña de fleet_owner (solo migraciones)
#   FLEET_APP_PASSWORD       obligatoria; contraseña de fleet_app (backend, worker, scheduler)
#   FLEET_TEST_PASSWORD      opcional; SOLO en desarrollo y pruebas (compose.override.yaml):
#                            si está definida se crea fleet_test con CREATEDB. En producción
#                            no se define y el rol no existe.
#   Cada una admite la variante <VARIABLE>_FILE con la ruta de un secreto de Docker, como
#   POSTGRES_PASSWORD_FILE en la imagen oficial. Definir las dos variantes es un error.
#
# Qué NO hace (queda para las migraciones de Django de la Fase 3, con RunSQL y reverse_sql):
#   - DELETE de fleet_app en las tablas no protegidas y retirada de UPDATE en las de solo
#     inserción (docs/database/integrity.md §5.1).
#   - REVOKE del UPDATE de tabla y GRANT UPDATE (<columnas>) de fleet_app en vehicles_vehicle
#     y vehicles_odometer_reading (docs/database/README.md §9.5).
#   - Privilegios de columna de fleet_odometer_writer: SELECT (id) y UPDATE
#     (current_odometer_km) en vehicles_vehicle; SELECT (id, vehicle_id, reading_km,
#     voided_at) en vehicles_odometer_reading (más is_confirmed si P5 crea la confirmación).
#   - GRANT/REVOKE CREATE temporal en public a fleet_odometer_writer para el ALTER FUNCTION
#     ... OWNER de vehicles_odometer_reading_apply_km_fn, y su REVOKE EXECUTE FROM PUBLIC.
#   - BtreeGistExtension() en la primera migración que use una restricción de exclusión.
# Esas tablas aún no existen; concederlo aquí no es posible y ampliaría privilegios a ciegas.

# La imagen oficial "sourcea" los *.sh sin bit de ejecución: en ese caso se relanza en un
# proceso propio para no alterar las opciones ni las variables del entrypoint.
if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
    bash "${BASH_SOURCE[0]}" "$@"
    return $?
fi

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly SCRIPT_DIR
readonly SQL_DIR="${SCRIPT_DIR}/sql"
readonly TEMPLATE_DATABASE="template1"
readonly TEST_ROLE="fleet_test"
# Longitud mínima de las contraseñas de los roles con LOGIN (ensure-env.sh genera más largas).
readonly MIN_PASSWORD_LENGTH=16

log() {
    printf 'fleet-initdb: %s\n' "$1"
}

die() {
    printf 'fleet-initdb: ERROR: %s\n' "$1" >&2
    exit 1
}

# Devuelve en stdout el valor de VAR o el contenido del archivo de VAR_FILE.
read_secret() {
    local var_name="$1"
    local file_var_name="${var_name}_FILE"
    local value="${!var_name:-}"
    local file_path="${!file_var_name:-}"

    if [[ -n "${value}" && -n "${file_path}" ]]; then
        die "${var_name} y ${file_var_name} están definidas a la vez; usa solo una."
    fi
    if [[ -n "${file_path}" ]]; then
        [[ -r "${file_path}" ]] || die "${file_var_name} apunta a un archivo que no se puede leer."
        value="$(<"${file_path}")"
    fi
    printf '%s' "${value}"
}

require_password() {
    local var_name="$1"
    local value="$2"

    [[ -n "${value}" ]] || die "falta ${var_name} (o ${var_name}_FILE)."
    if (( ${#value} < MIN_PASSWORD_LENGTH )); then
        die "${var_name} debe tener al menos ${MIN_PASSWORD_LENGTH} caracteres."
    fi
}

# psql como superusuario por el socket local del contenedor (como hace docker-entrypoint.sh:
# durante la inicialización el servidor temporal no escucha por TCP).
run_psql() {
    PGHOST='' PGHOSTADDR='' psql \
        --no-psqlrc \
        --no-password \
        --quiet \
        --set ON_ERROR_STOP=1 \
        --username "${POSTGRES_USER}" \
        "$@"
}

role_exists() {
    local role_name="$1"
    local found

    found="$(run_psql --dbname "${APP_DATABASE}" --tuples-only --no-align \
        --set role_name="${role_name}" \
        <<'SQL'
SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = :'role_name';
SQL
)"
    [[ "${found}" == "1" ]]
}

apply_roles() {
    local owner_password="$1"
    local app_password="$2"

    log "roles fleet_owner, fleet_app y fleet_odometer_writer"
    FLEET_OWNER_PASSWORD="${owner_password}" FLEET_APP_PASSWORD="${app_password}" \
        run_psql --dbname "${APP_DATABASE}" --single-transaction \
        --file "${SQL_DIR}/01-roles.sql"
}

apply_test_role() {
    local test_password="$1"

    if [[ -n "${test_password}" ]]; then
        require_password FLEET_TEST_PASSWORD "${test_password}"
        log "rol de pruebas ${TEST_ROLE} (solo desarrollo y pruebas)"
        FLEET_TEST_PASSWORD="${test_password}" \
            run_psql --dbname "${APP_DATABASE}" --single-transaction \
            --file "${SQL_DIR}/02-test-role.sql"
        return
    fi
    if role_exists "${TEST_ROLE}"; then
        # No se borra automáticamente: eliminar un rol es una operación manual y aprobada.
        log "AVISO: ${TEST_ROLE} existe pero FLEET_TEST_PASSWORD no está definida; no se modifica."
        log "AVISO: en producción ${TEST_ROLE} no debe existir (scripts/verify-roles.sh lo detecta)."
    fi
}

apply_app_database_acl() {
    log "privilegios sobre la base ${APP_DATABASE}"
    run_psql --dbname "${APP_DATABASE}" --single-transaction \
        --set app_database="${APP_DATABASE}" \
        --file "${SQL_DIR}/03-app-database-acl.sql"
}

apply_schema_privileges() {
    local database_name="$1"

    log "extensiones, esquema public y privilegios por defecto en ${database_name}"
    run_psql --dbname "${database_name}" --single-transaction \
        --file "${SQL_DIR}/04-schema-privileges.sql"
}

main() {
    : "${POSTGRES_USER:=postgres}"
    APP_DATABASE="${POSTGRES_DB:-${POSTGRES_USER}}"
    readonly APP_DATABASE

    [[ "${APP_DATABASE}" != "${TEMPLATE_DATABASE}" && "${APP_DATABASE}" != "template0" ]] \
        || die "POSTGRES_DB no puede ser una base plantilla."

    local owner_password app_password test_password
    owner_password="$(read_secret FLEET_OWNER_PASSWORD)"
    app_password="$(read_secret FLEET_APP_PASSWORD)"
    test_password="$(read_secret FLEET_TEST_PASSWORD)"

    require_password FLEET_OWNER_PASSWORD "${owner_password}"
    require_password FLEET_APP_PASSWORD "${app_password}"
    if [[ "${owner_password}" == "${app_password}" ]]; then
        die "FLEET_OWNER_PASSWORD y FLEET_APP_PASSWORD deben ser distintas."
    fi

    apply_roles "${owner_password}" "${app_password}"
    apply_test_role "${test_password}"
    apply_app_database_acl
    # template1: las bases test_* que crea el rol de pruebas se copian de ella y heredan
    # propietario del esquema, extensión y privilegios por defecto.
    apply_schema_privileges "${APP_DATABASE}"
    apply_schema_privileges "${TEMPLATE_DATABASE}"
    log "listo"
}

main "$@"
