#!/usr/bin/env bash
# =============================================================================
# AI Factory — session-start.sh  (hook SessionStart)
# Regenera el estado desde la evidencia y entrega a Claude el contexto de
# continuidad: estado, tareas incompletas, trabajo sin validar, backlog y git.
# Lo que imprime por stdout entra en el contexto de la sesión.
# =============================================================================
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

if ! command -v node >/dev/null 2>&1 && ! command -v python3 >/dev/null 2>&1 && ! command -v python >/dev/null 2>&1 && ! command -v py >/dev/null 2>&1; then
  printf '# AI Factory — AVISO CRÍTICO\nNo hay node ni python en el PATH. Los hooks de la fábrica bloquearán las ediciones hasta que instales uno de los dos.\n'
  exit 0
fi

if ! bash "${ROOT}/scripts/state.sh" context 2>&1; then
  printf '\n(AVISO: scripts/state.sh context falló; revisa la salida anterior.)\n'
fi
exit 0
