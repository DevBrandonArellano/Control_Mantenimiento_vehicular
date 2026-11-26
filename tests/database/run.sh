#!/usr/bin/env bash
# Ejecuta todas las pruebas de shell y estáticas de la base de datos (TASK-008) sin
# PostgreSQL ni Docker. Sale con código distinto de 0 si falla algún caso o si un archivo
# de pruebas termina sin resumen. Los casos "expected failure" (XFAIL, pendientes de un
# ISSUE) se informan pero no hacen fallar el runner.
#
# Uso: bash tests/database/run.sh [filtro]    (filtro: parte de la ruta del archivo)
set -uo pipefail

DB_TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
filter="${1:-}"
total_pass=0; total_fail=0; total_xfail=0; total_xpass=0; total_skip=0; broken=0

for test_file in "${DB_TESTS_DIR}"/*/test_*.sh; do
    [[ -z "${filter}" || "${test_file}" == *"${filter}"* ]] || continue
    printf '\n== %s\n' "${test_file#"${DB_TESTS_DIR}/"}"
    output="$(bash "${test_file}" 2>&1)"
    printf '%s\n' "${output}"
    summary="$(grep '^SUMMARY ' <<< "${output}" | tail -n 1)"
    if [[ -z "${summary}" ]]; then
        printf 'ERROR: %s terminó sin resumen\n' "${test_file}"
        broken=$((broken + 1))
        continue
    fi
    for field in pass fail xfail xpass skip; do
        value="$(grep -oE "(^| )${field}=[0-9]+" <<< "${summary}" | tr -d ' ' | cut -d= -f2)"
        declare -n total="total_${field}"
        total=$((total + value))
        unset -n total
    done
done

printf '\nRESUMEN TOTAL: aprobados=%d fallidos=%d esperados(XFAIL)=%d inesperadamente_ok(XPASS)=%d omitidos=%d archivos_rotos=%d\n' \
    "${total_pass}" "${total_fail}" "${total_xfail}" "${total_xpass}" "${total_skip}" "${broken}"
(( total_fail == 0 && broken == 0 ))
