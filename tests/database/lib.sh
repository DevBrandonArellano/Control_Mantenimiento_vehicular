#!/usr/bin/env bash
# Utilidades de las pruebas de shell y estáticas de TASK-008 (initdb de PostgreSQL).
# Se carga con `source` desde cada tests/database/*/test_*.sh. Sin PostgreSQL ni Docker:
# psql y docker son dobles que se ponen primero en el PATH y registran cada llamada.
#
# Datos de prueba: contraseñas y verificadores se generan en cada ejecución (centinelas);
# no hay ningún secreto literal en el repositorio (CA-8, E-79).

TESTS_DB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${TESTS_DB_DIR}/../.." && pwd)"
INIT_SCRIPT="${REPO_ROOT}/src/database/initdb/10-fleet-roles.sh"
VERIFY_SCRIPT="${REPO_ROOT}/src/database/scripts/verify-roles.sh"
VERIFY_SQL="${REPO_ROOT}/src/database/scripts/verify-roles.sql"
INITDB_SQL_DIR="${REPO_ROOT}/src/database/initdb/sql"
DATABASE_SRC_DIR="${REPO_ROOT}/src/database"

WORK_DIR="$(mktemp -d)"
FAKE_BIN="${WORK_DIR}/bin"
mkdir -p "${FAKE_BIN}"
trap 'rm -rf "${WORK_DIR}"' EXIT

N_PASS=0; N_FAIL=0; N_XFAIL=0; N_XPASS=0; N_SKIP=0
PENDING=""            # ISSUE-NNN: los fallos se cuentan como "esperados" (XFAIL)
SENTINEL_HITS=()      # salidas donde apareció un centinela (E-40)
SENTINEL_RUNS=0

# ---------------------------------------------------------------- registro de resultados
record() { # <ok|bad> <id> <descripción> [detalle]
    local status="$1" id="$2" description="$3" detail="${4:-}"
    if [[ -n "${PENDING}" ]]; then
        if [[ "${status}" == ok ]]; then
            N_XPASS=$((N_XPASS + 1))
            printf 'XPASS %s [%s]: %s (el código ya cumple: quitar PENDING)\n' "${id}" "${PENDING}" "${description}"
        else
            N_XFAIL=$((N_XFAIL + 1))
            printf 'XFAIL %s [%s]: %s\n' "${id}" "${PENDING}" "${description}"
        fi
    elif [[ "${status}" == ok ]]; then
        N_PASS=$((N_PASS + 1)); printf 'ok    %s: %s\n' "${id}" "${description}"
    else
        N_FAIL=$((N_FAIL + 1)); printf 'FAIL  %s: %s%s\n' "${id}" "${description}" "${detail:+  -> ${detail}}"
    fi
}

skip() { N_SKIP=$((N_SKIP + 1)); printf 'skip  %s: %s\n' "$1" "$2"; }

check_eq() { # id desc actual expected
    if [[ "$3" == "$4" ]]; then record ok "$1" "$2"; else record bad "$1" "$2" "obtenido '$3', esperado '$4'"; fi
}
check_contains() { # id desc texto aguja
    if [[ "$3" == *"$4"* ]]; then record ok "$1" "$2"; else record bad "$1" "$2" "no contiene '$4'"; fi
}
check_not_contains() { # id desc texto aguja
    if [[ "$3" != *"$4"* ]]; then record ok "$1" "$2"; else record bad "$1" "$2" "contiene '$4'"; fi
}
check_nonzero() { # id desc código
    if [[ "$3" != 0 ]]; then record ok "$1" "$2"; else record bad "$1" "$2" "el código fue 0"; fi
}
check_cmd() { # id desc comando...
    local id="$1" description="$2"; shift 2
    if "$@"; then record ok "${id}" "${description}"; else record bad "${id}" "${description}" "falló: $*"; fi
}

finish() { # imprime el resumen que lee run.sh
    if (( SENTINEL_RUNS > 0 )); then
        if (( ${#SENTINEL_HITS[@]} == 0 )); then
            record ok E-40 "ningún centinela en stdout/stderr en ${SENTINEL_RUNS} ejecuciones"
        else
            record bad E-40 "centinela en la salida" "${SENTINEL_HITS[*]}"
        fi
    fi
    printf 'SUMMARY pass=%d fail=%d xfail=%d xpass=%d skip=%d\n' \
        "${N_PASS}" "${N_FAIL}" "${N_XFAIL}" "${N_XPASS}" "${N_SKIP}"
    (( N_FAIL == 0 ))
}

# ------------------------------------------------------------------- datos sintéticos
random_text() { # <longitud> alfanumérico aleatorio
    head -c 256 /dev/urandom | base64 -w0 | tr -d '+/=' | head -c "$1"
}
random_b64() { # <bytes> base64 estándar, con relleno
    head -c "$1" /dev/urandom | base64 -w0
}
SCRAM_PREFIX='SCRAM-SHA-''256$'   # partido a propósito: no es un literal buscable
make_verifier() { # iteraciones sal storedkey serverkey
    printf '%s%s:%s$%s:%s' "${SCRAM_PREFIX}" "$1" "$2" "$3" "$4"
}
SALT="$(random_b64 16)"            # 24 caracteres con "=="
KEY_A="$(random_b64 32)"           # 43 caracteres base64 + "="
KEY_B="$(random_b64 32)"
V_OK="$(make_verifier 4096 "${SALT}" "${KEY_A}" "${KEY_B}")"
P_APP="SENTINEL-APP-$(random_text 12)"
P_TEST="SENTINEL-TEST-$(random_text 12)"
P_OWNER="SENTINEL-OWNER-$(random_text 12)"
SENTINELS=("${V_OK}" "${P_APP}" "${P_TEST}" "${P_OWNER}")

# -------------------------------------------------------------- dobles de psql y docker
cat > "${FAKE_BIN}/psql" <<'FAKE'
#!/usr/bin/env bash
# psql falso: registra argumentos y entorno por llamada. Configuración en $FAKE_STATE:
#   exit.<N>   código de salida de la llamada N (por defecto 0)
#   query_out  salida de query-role-exists.sql (por defecto f)
state="${FAKE_STATE:?}"
mkdir -p "${state}/calls"
n=$(( $(cat "${state}/count" 2>/dev/null || echo 0) + 1 ))
echo "${n}" > "${state}/count"
printf '%s\0' "$@" > "${state}/calls/${n}.args"
for v in PGHOST PGHOSTADDR FLEET_OWNER_PASSWORD_SCRAM FLEET_APP_PASSWORD FLEET_TEST_PASSWORD; do
    printf '%s=%s\n' "${v}" "${!v-<unset>}"
done > "${state}/calls/${n}.env"
code=0
[[ -f "${state}/exit.${n}" ]] && code="$(cat "${state}/exit.${n}")"
if [[ "${code}" == 0 ]]; then
    for arg in "$@"; do
        if [[ "${arg}" == *query-role-exists.sql ]]; then
            if [[ -f "${state}/query_out" ]]; then cat "${state}/query_out"; else echo f; fi
        fi
    done
fi
exit "${code}"
FAKE
cat > "${FAKE_BIN}/docker" <<'FAKE'
#!/usr/bin/env bash
# docker falso: registra argumentos y directorio; "compose exec -T db <cmd>" ejecuta <cmd>
# en local (con el psql falso), como si fuera el contenedor.
state="${FAKE_STATE:?}"
mkdir -p "${state}"
printf '%s\0' "$@" >> "${state}/docker.args"
pwd > "${state}/docker.cwd"
[[ "$1 $2 $3 $4" == "compose exec -T db" ]] || exit 64
shift 4
exec "$@"
FAKE
chmod +x "${FAKE_BIN}/psql" "${FAKE_BIN}/docker"

# -------------------------------------------------------------------- casos y ejecución
declare -A ENVV=()
ST=""; RC=0; OUT=""; ERR=""

new_case() { # entorno ENV_OK por defecto
    ST="$(mktemp -d "${WORK_DIR}/case.XXXXXX")"
    ENVV=()
    ENVV[POSTGRES_DB]=fleetdb
    ENVV[FLEET_OWNER_PASSWORD_SCRAM]="${V_OK}"
    ENVV[FLEET_APP_PASSWORD]="${P_APP}"
}
set_env() { ENVV["$1"]="$2"; }
unset_env() { unset "ENVV[$1]"; }
use_dev_env() { set_env FLEET_TEST_PASSWORD "${P_TEST}"; }
fake_exit() { printf '%s' "$2" > "${ST}/exit.$1"; }      # llamada N, código
fake_query() { printf '%s\n' "$1" > "${ST}/query_out"; }  # salida de la consulta

# run_clean <comando...>: ejecuta con solo el entorno de ENVV (más PATH y estado del doble);
# fija RC, OUT y ERR.
run_clean() {
    local env_args=("PATH=${FAKE_BIN}:${PATH}" "FAKE_STATE=${ST}") passthrough key
    for passthrough in SYSTEMROOT TEMP TMP MSYSTEM; do
        [[ -n "${!passthrough:-}" ]] && env_args+=("${passthrough}=${!passthrough}")
    done
    for key in "${!ENVV[@]}"; do env_args+=("${key}=${ENVV[${key}]}"); done
    env -i "${env_args[@]}" "$@" > "${ST}/out" 2> "${ST}/err"
    RC=$?
    OUT="$(<"${ST}/out")"; ERR="$(<"${ST}/err")"
}

run_init() {
    run_clean bash "${INIT_SCRIPT}"
    scan_sentinels "${BASH_LINENO[0]}"
}

scan_sentinels() { # <línea del llamador>
    local sentinel
    SENTINEL_RUNS=$((SENTINEL_RUNS + 1))
    for sentinel in "${SENTINELS[@]}"; do
        if [[ "${OUT}${ERR}" == *"${sentinel}"* ]]; then SENTINEL_HITS+=("línea $1"); fi
    done
}

# ------------------------------------------------------------- lectura de las llamadas
call_count() { cat "${ST}/count" 2>/dev/null || echo 0; }
load_args() { # <N> -> CARGS
    CARGS=()
    [[ -f "${ST}/calls/$1.args" ]] && mapfile -d '' -t CARGS < "${ST}/calls/$1.args"
    return 0
}
has_arg() { # <N> <arg>
    local a; load_args "$1"
    for a in "${CARGS[@]}"; do [[ "${a}" == "$2" ]] && return 0; done
    return 1
}
has_pair() { # <N> <arg> <valor siguiente>
    local i; load_args "$1"
    for ((i = 0; i + 1 < ${#CARGS[@]}; i++)); do
        [[ "${CARGS[i]}" == "$2" && "${CARGS[i + 1]}" == "$3" ]] && return 0
    done
    return 1
}
call_file() { # <N> -> nombre del archivo SQL de --file
    local i; load_args "$1"
    for ((i = 0; i + 1 < ${#CARGS[@]}; i++)); do
        [[ "${CARGS[i]}" == --file ]] && { basename "${CARGS[i + 1]}"; return; }
    done
}
call_env() { # <N> <VAR> -> valor registrado
    grep -m1 "^$2=" "${ST}/calls/$1.env" | cut -d= -f2-
}
args_text() { # <N> -> todos los argumentos unidos
    load_args "$1"; printf '%s ' "${CARGS[@]}"
}
no_sentinel_in_args() { # revisa todas las llamadas
    local n sentinel total; total="$(call_count)"
    for ((n = 1; n <= total; n++)); do
        for sentinel in "${SENTINELS[@]}"; do
            [[ "$(args_text "${n}")" == *"${sentinel}"* ]] && return 1
        done
    done
    return 0
}

# En algunos bash (p. ej. MSYS/Git Bash en Windows) `$(<archivo)` descarta el CR de un final
# CRLF; en Linux (la imagen postgres:18) lo conserva. Las pruebas que dependen de eso solo
# tienen sentido donde el CR se conserva.
cr_preserved_by_file_read() {
    local probe="${WORK_DIR}/cr_probe" value
    printf 'a\r\n' > "${probe}"
    value="$(<"${probe}")"
    [[ "${value}" == $'a\r' ]]
}
