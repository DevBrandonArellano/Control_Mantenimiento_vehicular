#!/usr/bin/env bash
# =============================================================================
# AI Factory — capture-report.sh  (hooks SubagentStop y PostToolUse:SubagentHandback)
#
# Guarda el informe final REAL de cada subagente en
#   project-management/reports/<TASK-ID>/<epoch>-<agente>.md
# para que la evidencia de revisión no dependa de lo que el orquestador transcriba.
# Si el informe no trae "TASK-ID: TASK-NNN", va a reports/_untagged/ (no cuenta como evidencia).
# Nunca bloquea: siempre sale con 0.
# =============================================================================
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FACTORY_NO_PRELOAD=1
# shellcheck source=../../scripts/lib/common.sh
source "${ROOT}/scripts/lib/common.sh"

json_tool || exit 0
INPUT="$(cat)"
EVENT=""; AGENT=""; AGENT_ID=""; MSG=""; HANDBACK=""
json_fields "$INPUT" EVENT=hook_event_name AGENT=agent_type AGENT_ID=agent_id MSG=last_assistant_message HANDBACK=tool_input.message
[ -n "$AGENT" ] || exit 0

TEXT="$MSG"
[ "$EVENT" = "PostToolUse" ] && TEXT="$HANDBACK"
[ -n "$TEXT" ] || exit 0

TASK=""
CLEAN="${TEXT//\*/}"; CLEAN="${CLEAN//\`/}"
if [[ "$CLEAN" =~ TASK-ID:[[:space:]]*(TASK-[0-9]+) ]]; then TASK="${BASH_REMATCH[1]}"; fi
[ -n "$TASK" ] && [ ! -f "${TASKS_DIR}/${TASK}.md" ] && TASK=""

DIR="${REPORTS_DIR}/${TASK:-_untagged}"
mkdir -p "$DIR"
SAFE_AGENT="${AGENT//[^A-Za-z0-9._-]/_}"
printf -v STAMP '%(%s)T' -1
FILE="${DIR}/${STAMP}-${SAFE_AGENT}.md"
{
  printf '<!-- capturado por capture-report.sh · %(%Y-%m-%d %H:%M:%S)T · evento=%s · agent_id=%s -->\n' -1 "$EVENT" "$AGENT_ID"
  printf '%s\n' "$TEXT"
} > "$FILE"
exit 0
