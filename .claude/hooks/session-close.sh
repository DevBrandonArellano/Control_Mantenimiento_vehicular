#!/usr/bin/env bash
# =============================================================================
# AI Factory — session-close.sh  (hook SessionEnd)
# Al cerrar la sesión regenera PROJECT_STATE.md, el tablero de BACKLOG.md y
# TEST_REPORT.md desde la evidencia. La parte narrativa (SESSION_LOG.md y
# Next Actions) la escribe project-manager con el skill session-close ANTES de salir.
# No puede bloquear el cierre.
# =============================================================================
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
bash "${ROOT}/scripts/state.sh" render >/dev/null 2>&1 || true
exit 0
