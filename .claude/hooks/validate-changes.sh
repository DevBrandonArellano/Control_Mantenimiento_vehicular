#!/usr/bin/env bash
# =============================================================================
# AI Factory — validate-changes.sh  (hooks PostToolUse:Edit|Write y Stop)
#
# PostToolUse: avisa a Claude si edita dentro del worktree de una tarea que no
#              está IN_PROGRESS (los cambios deben asociarse a una tarea activa).
# Stop:        te avisa (una vez por situación) si quedan cambios sin commit en
#              worktrees o en el checkout principal.
# Nunca bloquea.
# =============================================================================
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FACTORY_NO_PRELOAD=1
# shellcheck source=../../scripts/lib/common.sh
source "${ROOT}/scripts/lib/common.sh"

json_tool || exit 0
INPUT="$(cat)"
EVENT=""; FILE_PATH=""; STOP_ACTIVE=""; SESSION=""
json_fields "$INPUT" EVENT=hook_event_name FILE_PATH=tool_input.file_path STOP_ACTIVE=stop_hook_active SESSION=session_id
WT=".worktrees"     # valor por defecto; evita leer la configuración en cada edición
[ -d "${ROOT}/${WT}" ] || exit 0     # sin worktrees no hay nada que avisar

post_context() {
  json_escape "$1"
  printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$REPLY"
}

if [ "$EVENT" = "PostToolUse" ]; then
  [ -n "$FILE_PATH" ] || exit 0
  rel_to_root "$FILE_PATH" || exit 0
  REL="$REPLY"
  if [[ "$REL" == "${WT}/"*/* ]]; then
    rest="${REL#"${WT}/"}"; task="${rest%%/*}"
    if task_exists "$task"; then
      st="$(fm_get "${TASKS_DIR}/${task}.md" status)"
      if [ "$st" != "IN_PROGRESS" ]; then
        post_context "AVISO AI Factory: editaste ${REL} pero ${task} está en ${st}, no en IN_PROGRESS. Si es una corrección, technical-lead debe devolverla antes a IN_PROGRESS (state.sh set ${task} IN_PROGRESS --reason ...); la evidencia anterior queda caducada."
      fi
    else
      post_context "AVISO AI Factory: ${REL} está en un worktree sin tarea registrada (${task})."
    fi
  fi
  exit 0
fi

if [ "$EVENT" = "Stop" ]; then
  [ "$STOP_ACTIVE" = "true" ] && exit 0
  in_git_repo || exit 0
  msg=""
  for d in "${ROOT}/${WT}"/*/; do
    [ -d "$d" ] || continue
    d="${d%/}"
    if [ -n "$(git -C "$d" status --porcelain 2>/dev/null)" ]; then msg+="${d##*/}: cambios sin commit en su worktree; "; fi
  done
  if [ -n "$(git -C "$ROOT" status --porcelain 2>/dev/null)" ]; then msg+="checkout principal: cambios de gestión sin commit; "; fi
  if [ -n "$msg" ]; then
    msg="AI Factory: ${msg}usa /session-close antes de cerrar la sesión."
    marker="${TMPDIR:-/tmp}/aifactory-stop-${SESSION//[^A-Za-z0-9]/_}"
    last=""; [ -f "$marker" ] && IFS= read -r last < "$marker"
    if [ "$last" != "$msg" ]; then
      printf '%s\n' "$msg" > "$marker" 2>/dev/null || true
      json_escape "$msg"
      printf '{"systemMessage":"%s"}\n' "$REPLY"
    fi
  fi
  exit 0
fi
exit 0
