#!/usr/bin/env bash
# Credenciales de prueba y clústeres postgres:18 que comparten los casos (TASK-008,
# §Escenarios de prueba, "Datos de prueba"). Se carga con source desde run-initdb-roles.sh.
#
# Clústeres (se crean la primera vez que un caso los pide y viven hasta el final):
#   reference  imagen limpia, sin initdb de la flota: calcula verificadores SCRAM y es la
#              referencia de "imagen limpia" de I-16 e I-21.
#   dev        ENV_DEV (fleetdb, con FLEET_TEST_PASSWORD) y registro máximo del servidor con
#              pg_stat_statements (I-19); la mayoría de los casos.
#   prod       ENV_OK (sin rol de pruebas): I-02; I-24 reutiliza su volumen.
#   md5        ENV_DEV con password_encryption=md5 en el servidor: I-04.
#   mixedcase  ENV_OK con POSTGRES_DB=Fleet-App: I-21.
#   noexec     ENV_DEV con 10-fleet-roles.sh sin bit de ejecución (la imagen lo carga con
#              source): I-23.

readonly APP_DATABASE_DEFAULT="fleetdb"
readonly MIXED_CASE_DATABASE="Fleet-App"
readonly NO_DATABASE="-"
# CA-8 / I-19: registro de todas las sentencias y errores, y pg_stat_statements con
# sentencias de utilidad.
readonly DEV_SERVER_COMMAND=(postgres
    -c log_statement=all
    -c log_min_duration_statement=0
    -c log_min_error_statement=error
    -c shared_preload_libraries=pg_stat_statements
    -c pg_stat_statements.track_utility=on)
readonly MD5_SERVER_COMMAND=(postgres -c password_encryption=md5)
readonly FLEET_ROLES=(fleet_owner fleet_app fleet_test)

# --------------------------------------------------------------------- credenciales

compute_scram_verifier() { # <contraseña>
    local verifier

    verifier="$(FLEET_IT_SCRAM_SOURCE="$1" docker_cli exec -i --env FLEET_IT_SCRAM_SOURCE \
        "$(container_name reference)" psql --no-psqlrc --quiet --no-align --tuples-only \
        --set ON_ERROR_STOP=1 --username "${SUPERUSER}" --dbname "${MAINTENANCE_DATABASE}" \
        < "${SCRAM_VERIFIER_SQL}")"
    if [[ ! "${verifier}" =~ ^SCRAM-SHA-256[$][0-9]+:[A-Za-z0-9+/=]+[$][A-Za-z0-9+/=]+:[A-Za-z0-9+/=]+$ ]]; then
        printf 'compute_scram_verifier: el contenedor de referencia no devolvió un verificador.\n' >&2
        return 1
    fi
    printf '%s' "${verifier}"
}

# P_OWNER, V_OK, P_APP y P_TEST de los datos de prueba, con sus centinelas.
generate_base_credentials() {
    local owner_password verifier app_password test_password

    owner_password="$(random_token SENTINEL-OWNER-)"
    add_sentinel P_OWNER "${owner_password}"
    verifier="$(compute_scram_verifier "${owner_password}")"
    add_verifier_sentinels V_OK "${verifier}"
    app_password="$(random_token SENTINEL-APP-)"
    add_sentinel P_APP "${app_password}"
    test_password="$(random_token SENTINEL-TEST-)"
    add_sentinel P_TEST "${test_password}"

    state_set base.password.fleet_owner "${owner_password}"
    state_set base.verifier.fleet_owner "${verifier}"
    state_set base.password.fleet_app "${app_password}"
    state_set base.password.fleet_test "${test_password}"
}

# Archivo NOMBRE=VALOR (0600) con el entorno del servicio db.
write_cluster_env() { # <archivo> <perfil ok|dev> <base o "-"> [NOMBRE=VALOR extra...]
    local file="$1" profile="$2" database="$3"
    shift 3
    local pairs=("POSTGRES_PASSWORD=$(random_token SUPERUSER-)")

    if [[ "${database}" != "${NO_DATABASE}" ]]; then
        pairs+=("POSTGRES_DB=${database}")
    fi
    pairs+=("FLEET_OWNER_PASSWORD_SCRAM=$(state_get base.verifier.fleet_owner)"
            "FLEET_APP_PASSWORD=$(state_get base.password.fleet_app)")
    if [[ "${profile}" == dev ]]; then
        pairs+=("FLEET_TEST_PASSWORD=$(state_get base.password.fleet_test)")
    fi
    write_env_file "${file}" "${pairs[@]}" "$@"
}

# ------------------------------------------------------------------------ clústeres

start_reference_cluster() {
    local env_file="${SECRETS_DIR}/reference.env"
    local rc=0

    write_env_file "${env_file}" "POSTGRES_PASSWORD=$(random_token SUPERUSER-)"
    start_container --name reference --env "${env_file}" --initdb none
    wait_for_server reference || rc=$?
    if (( rc != WAIT_READY )); then
        printf 'initdb-roles: ERROR: el contenedor de referencia no arrancó (espera: %s).\n' "${rc}" >&2
        return 1
    fi
}

# Crea un clúster de la flota, espera a que termine initdb y deja sus credenciales vigentes
# en el estado (<clúster>.password.<rol>, <clúster>.verifier.fleet_owner).
start_fleet_cluster() { # <clúster> <perfil ok|dev> <base> <exec|noexec> [comando del servidor...]
    local cluster="$1" profile="$2" database="$3" initdb_mode="$4"
    shift 4
    local env_file="${SECRETS_DIR}/${cluster}.env"
    local role rc=0

    write_cluster_env "${env_file}" "${profile}" "${database}"
    state_set "${cluster}.database" "${database}"
    for role in "${FLEET_ROLES[@]}"; do
        state_set "${cluster}.password.${role}" "$(state_get "base.password.${role}")"
    done
    state_set "${cluster}.verifier.fleet_owner" "$(state_get base.verifier.fleet_owner)"

    start_container --name "${cluster}" --env "${env_file}" --initdb "${initdb_mode}" -- "$@"
    wait_for_server "${cluster}" || rc=$?
    if (( rc != WAIT_READY )); then
        printf '    el clúster %s no quedó listo (espera: %s). Final del log:\n' "${cluster}" "${rc}" >&2
        server_log "${cluster}" | tail -n 20 | redact >&2
        return 1
    fi
}

start_cluster_by_name() { # <clúster>
    case "$1" in
        dev) start_fleet_cluster dev dev "${APP_DATABASE_DEFAULT}" exec "${DEV_SERVER_COMMAND[@]}" ;;
        prod) start_fleet_cluster prod ok "${APP_DATABASE_DEFAULT}" exec ;;
        md5) start_fleet_cluster md5 dev "${APP_DATABASE_DEFAULT}" exec "${MD5_SERVER_COMMAND[@]}" ;;
        mixedcase) start_fleet_cluster mixedcase ok "${MIXED_CASE_DATABASE}" exec ;;
        noexec) start_fleet_cluster noexec dev "${APP_DATABASE_DEFAULT}" noexec ;;
        *) printf 'start_cluster_by_name: clúster desconocido: %s\n' "$1" >&2; return 2 ;;
    esac
}

cluster_status() { # <clúster>: ready | failed | removed | (vacío si no se ha creado)
    if state_has "cluster.$1.status"; then state_get "cluster.$1.status"; fi
}

ensure_cluster() { # <clúster>
    local cluster="$1"

    [[ -z "$(cluster_status "${cluster}")" ]] || return 0
    printf '  (preparando el clúster %s)\n' "${cluster}"
    run_isolated start_cluster_by_name "${cluster}"
    if (( ISOLATED_RC == 0 )); then
        state_set "cluster.${cluster}.status" ready
    else
        state_set "cluster.${cluster}.status" failed
    fi
}
