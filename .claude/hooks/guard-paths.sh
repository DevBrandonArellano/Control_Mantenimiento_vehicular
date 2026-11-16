#!/usr/bin/env bash
# =============================================================================
# AI Factory — guard-paths.sh  (hook PreToolUse: Edit|Write|MultiEdit|NotebookEdit|Bash|PowerShell)
#
# Hace cumplir, para cada agente, la matriz de permisos de factory.config.json:
#   - Rutas que puede modificar (write), que requieren tu aprobación (ask) o vetadas (deny).
#   - Archivos generados (nadie los edita a mano) y archivos protegidos (.claude/, scripts/...).
#   - Código solo dentro del worktree de la tarea; gestión solo en el checkout principal.
#   - Campos protegidos de las tareas (status, risk, owner...) solo vía state.sh.
#   - Un ADR solo pasa a ACCEPTED vía approve.sh.
#   - Comandos solo-technical-lead y comandos que exigen tu aprobación.
#
# Salidas: exit 0 (permitir) · exit 2 + stderr (bloquear) · JSON "ask" (pedirte permiso).
# Si no puede leer la entrada o la configuración, BLOQUEA (falla cerrado).
#
# Límite conocido: sobre Bash/PowerShell el control es por patrones de texto. Detiene
# los errores y atajos habituales de un agente, no a alguien decidido a saltárselo.
# La garantía fuerte está en las herramientas Edit/Write y en que el estado se
# recalcula siempre desde git y la evidencia.
# =============================================================================
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FACTORY_NO_PRELOAD=1
# shellcheck source=../../scripts/lib/common.sh
source "${ROOT}/scripts/lib/common.sh"

block() { printf 'BLOQUEADO por guard-paths: %s\n' "$*" >&2; exit 2; }
ask() {
  json_escape "$*"
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$REPLY"
  exit 0
}

json_tool || block "hace falta node o python para leer la entrada del hook. Instala uno de los dos."
[ -f "$CONFIG_FILE" ] || block "falta factory.config.json"

INPUT="$(cat)"
AGENT=""; TOOL=""; FILE_PATH=""; NB_PATH=""; COMMAND=""; OLD=""; NEW=""; CONTENT=""
json_fields "$INPUT" \
  AGENT=agent_type TOOL=tool_name FILE_PATH=tool_input.file_path NB_PATH=tool_input.notebook_path \
  COMMAND=tool_input.command OLD=tool_input.old_string NEW=tool_input.new_string CONTENT=tool_input.content
[ -n "$TOOL" ] || block "entrada del hook ilegible"

# El hilo principal puede no traer agent_type: se trata como technical-lead.
# Se piden a la vez la configuración general y los permisos del agente (una sola lectura).
if [ -n "$AGENT" ]; then
  cfg_preload "agents.${AGENT}.write" "agents.${AGENT}.ask" "agents.${AGENT}.deny"
else
  cfg_preload "agents.technical-lead.write" "agents.technical-lead.ask" "agents.technical-lead.deny"
fi
[ "$_CFG_LOADED" -eq 1 ] || block "no se pudo leer factory.config.json"
cfg lead_agent; LEAD="${REPLY:-technical-lead}"
[ -n "$AGENT" ] || AGENT="$LEAD"
IS_SUB=1; [ "$AGENT" = "$LEAD" ] && IS_SUB=0
cfg "agents.${AGENT}.write"; expand_globs "$REPLY"; A_WRITE="$REPLY"
cfg "agents.${AGENT}.ask";   expand_globs "$REPLY"; A_ASK="$REPLY"
cfg "agents.${AGENT}.deny";  expand_globs "$REPLY"; A_DENY="$REPLY"
cfg generated; C_GENERATED="$REPLY"
cfg main_only; C_MAIN_ONLY="$REPLY"
cfg protected; C_PROTECTED="$REPLY"
cfg approval_required_commands; C_APPROVAL="$REPLY"
cfg lead_only_commands; C_LEAD_ONLY="$REPLY"
worktrees_dir; WORKTREES="$REPLY"

# ----------------------------------------------------------------------------
# Herramientas de edición de archivos
# ----------------------------------------------------------------------------
if [ "$TOOL" != "Bash" ] && [ "$TOOL" != "PowerShell" ]; then
  TARGET="${FILE_PATH:-$NB_PATH}"
  [ -n "$TARGET" ] || exit 0
  rel_to_root "$TARGET" || exit 0        # fuera del proyecto: no es asunto de la fábrica
  REL="$REPLY"
  [ -n "$REL" ] || exit 0
  norm_path "$TARGET"; ABS="$REPLY"

  IN_WT=0; INNER="$REL"; WT_TASK=""
  shopt -s nocasematch
  if [[ "$REL" == "${WORKTREES}/"*/* ]]; then
    IN_WT=1; rest="${REL:$(( ${#WORKTREES} + 1 ))}"; WT_TASK="${rest%%/*}"; INNER="${rest#*/}"
  fi
  [[ "$INNER" == .git || "$INNER" == .git/* ]] && block "no se edita .git a mano"
  shopt -u nocasematch

  if path_matches "$INNER" "$C_GENERATED"; then
    block "$INNER lo generan los scripts de la fábrica (state.sh / evidence.sh / approve.sh / capture-report.sh). No se edita a mano."
  fi
  if [ $IN_WT -eq 1 ] && path_matches "$INNER" "$C_MAIN_ONLY"; then
    block "$INNER se edita solo en el checkout principal (${ROOT}/${INNER}), nunca dentro de ${WORKTREES}/${WT_TASK}."
  fi
  IS_PROTECTED=0; path_matches "$INNER" "$C_PROTECTED" && IS_PROTECTED=1
  IS_MAIN_ONLY=0; path_matches "$INNER" "$C_MAIN_ONLY" && IS_MAIN_ONLY=1
  # Regla 4: en el checkout principal solo se editan la gestión (main_only) y los archivos
  # protegidos de la fábrica. Código, pruebas y documentación de producto van en el worktree.
  if [ $IN_WT -eq 0 ] && [ $IS_MAIN_ONLY -eq 0 ] && [ $IS_PROTECTED -eq 0 ]; then
    cfg template_mode
    if [ "$REPLY" = "true" ]; then
      # En la plantilla no hay producto: sus archivos son parte de la fábrica (protegidos).
      IS_PROTECTED=1
    else
      block "$INNER es un entregable del producto: se edita dentro del worktree de su tarea (${ROOT}/${WORKTREES}/TASK-NNN/${INNER}), no en el checkout principal."
    fi
  fi
  if [ -n "$A_DENY" ] && path_matches "$INNER" "$A_DENY"; then
    block "$AGENT no puede modificar $INNER (factory.config.json → agents.${AGENT}.deny)."
  fi
  IN_ASK=0; [ -n "$A_ASK" ] && path_matches "$INNER" "$A_ASK" && IN_ASK=1
  if [ $IN_ASK -eq 1 ]; then
    # Dentro de un worktree el cambio es una propuesta: tu aprobación llega al integrar la rama.
    [ $IN_WT -eq 1 ] || ask "$AGENT quiere modificar $INNER, que requiere tu aprobación."
  elif [ $IS_PROTECTED -eq 1 ]; then
    if [ $IS_SUB -eq 0 ] && [ $IN_WT -eq 0 ]; then
      ask "Cambio en un archivo protegido de la fábrica ($INNER). Requiere tu aprobación."
    fi
    block "$INNER es un archivo protegido de la fábrica; $AGENT no puede modificarlo."
  elif [ -z "$A_WRITE" ] || ! path_matches "$INNER" "$A_WRITE"; then
    block "$INNER está fuera de las rutas de $AGENT (factory.config.json → agents.${AGENT}.write). Si pertenece a otro agente, devuélvelo como hallazgo en tu informe."
  fi

  # --- Reglas de contenido ----------------------------------------------------------
  # fm_val <texto> <clave> → REPLY (valor de "clave: valor" al inicio de línea); FM_HAS=1 si aparece
  fm_val() {
    local line; REPLY=""; FM_HAS=0
    while IFS= read -r line; do
      line="${line%$'\r'}"
      if [[ "$line" == "$2:"* ]]; then
        FM_HAS=1; trim_r "${line#"$2:"}"; return 0
      fi
    done <<< "$1"
  }
  shopt -s nocasematch
  IS_TASK=0;  [[ "$INNER" == project-management/tasks/* ]] && IS_TASK=1
  IS_ADR=0;   [[ "$INNER" == docs/DECISIONS.md || "$INNER" == docs/decisions/* ]] && IS_ADR=1
  shopt -u nocasematch

  if { [ $IS_TASK -eq 1 ] || [ $IS_ADR -eq 1 ]; } && [ "$TOOL" != "Edit" ] && [ "$TOOL" != "Write" ]; then
    block "las tareas y los ADR se modifican solo con Edit o Write (no con $TOOL), para poder validar el cambio."
  fi

  if [ $IS_TASK -eq 1 ]; then
    if [ ! -f "$ABS" ]; then
      block "las tareas se crean con: bash scripts/state.sh new \"<título>\" --kind ... --risk ... --owner ..."
    fi
    [ "$TOOL" = "Write" ] && CURRENT="$(cat "$ABS")"
    for key in id kind status risk owner specialists depends_on branch worktree integrated verified_at blocked_from blocked_reason created; do
      if [ "$TOOL" = "Write" ]; then
        fm_val "$CURRENT" "$key"; old_v="$REPLY"
        fm_val "$CONTENT" "$key"; new_v="$REPLY"
        [ "$old_v" = "$new_v" ] || block "el campo '$key' de la tarea solo lo cambia scripts/state.sh"
      else
        fm_val "$OLD" "$key"; old_v="$REPLY"; old_has=$FM_HAS
        fm_val "$NEW" "$key"; new_v="$REPLY"; new_has=$FM_HAS
        if [ $old_has -ne $new_has ] || [ "$old_v" != "$new_v" ]; then
          block "el campo '$key' de la tarea solo lo cambia scripts/state.sh"
        fi
      fi
    done
    if [ "$TOOL" = "Write" ]; then
      hist_old="${CURRENT#*## Historial de estados}"; hist_new="${CONTENT#*## Historial de estados}"
      [ "${hist_old//$'\r'/}" = "${hist_new//$'\r'/}" ] || block "el historial de estados de la tarea solo lo escribe state.sh"
    else
      HIST_RE='(^|'$'\n'')\| [0-9]{4}-[0-9]{2}-[0-9]{2} '
      if [[ "$OLD" =~ $HIST_RE || "$NEW" =~ $HIST_RE || "$OLD" == *"## Historial de estados"* || "$NEW" == *"## Historial de estados"* ]]; then
        block "el historial de estados de la tarea solo lo escribe state.sh"
      fi
    fi
  fi

  if [ $IS_ADR -eq 1 ]; then
    count_accepted() {   # → REPLY
      local line n=0
      while IFS= read -r line; do [[ "$line" =~ Estado:[[:space:]]*\**[[:space:]]*ACCEPTED ]] && n=$((n + 1)); done <<< "$1"
      REPLY=$n
    }
    if [ "$TOOL" = "Write" ]; then
      if [ -f "$ABS" ]; then count_accepted "$(cat "$ABS")"; else REPLY=0; fi
      before=$REPLY; count_accepted "$CONTENT"; after=$REPLY
    else
      count_accepted "$OLD"; before=$REPLY; count_accepted "$NEW"; after=$REPLY
    fi
    [ "$after" -le "$before" ] || block "un ADR solo pasa a ACCEPTED con tu aprobación: bash scripts/approve.sh ADR-NNN \"<motivo>\""
  fi
  exit 0
fi

# ----------------------------------------------------------------------------
# Bash y PowerShell (mismas reglas: cualquiera de los dos puede escribir archivos)
# ----------------------------------------------------------------------------
CMD="${COMMAND//\\//}"      # normaliza separadores (PowerShell usa \)
[ -n "$CMD" ] || exit 0

# NORM: "git -C <ruta> push" → "git push", para que los patrones no se esquiven con -C.
NORM="$CMD"
while [[ "$NORM" =~ git[[:space:]]+-C[[:space:]]+(\"[^\"]*\"|\'[^\']*\'|[^[:space:]]+)[[:space:]]+ ]]; do
  NORM="${NORM/"${BASH_REMATCH[0]}"/git }"
done
# SAN: NORM sin redirecciones inofensivas, para no confundir "2>/dev/null" con escribir un archivo.
SAN="$NORM"
for pat in '2>&1' '1>&2' '>&2' '2> /dev/null' '2>/dev/null' '&>/dev/null' '> /dev/null' '>/dev/null' '2>$null' '*>$null' '>$null'; do
  SAN="${SAN//"$pat"/}"
done

contains_any() {   # contains_any <texto> <lista>  → REPLY (el patrón encontrado, como palabra completa)
  local p
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if [[ "$1" == *"$p "* || "$1" == *"$p" || "$1" == *"$p;"* || "$1" == *"$p\""* ]]; then REPLY="$p"; return 0; fi
  done <<< "$2"
  return 1
}
re_match() { shopt -s nocasematch; local rc=1; [[ "$1" =~ $2 ]] && rc=0; shopt -u nocasematch; return $rc; }

if [[ "$NORM" == *"scripts/approve.sh"* ]]; then
  [ $IS_SUB -eq 0 ] || block "solo el hilo principal (technical-lead) puede registrar aprobaciones, y siempre con tu confirmación."
  ask "APROBACIÓN DEL USUARIO — aceptar este diálogo registra tu aprobación: ${CMD}"
fi

WRITE_RE='(>|(^|[;&|[:space:]])(tee|rm|mv|cp|truncate|dd)[[:space:]]|sed[[:space:]]+-i|perl[[:space:]]+-i|Set-Content|Add-Content|Out-File|Remove-Item|Move-Item|Copy-Item|Clear-Content|New-Item)'

if [ $IS_SUB -eq 1 ]; then
  if contains_any "$NORM" "$C_LEAD_ONLY"; then
    block "'$REPLY' solo lo ejecuta technical-lead (Regla 1: un solo responsable de integración)."
  fi
  if re_match "$NORM" 'scripts/state\.sh["'\'']?[[:space:]]+(new|start|set|block|unblock|risk|assign|specialists|depends|issue|issue-close|integrate)([[:space:]]|$)'; then
    block "solo technical-lead cambia estados. Solicítalo en tu informe (campo 'Estado solicitado')."
  fi
  if [ -z "$A_WRITE" ]; then
    if re_match "$NORM" '(^|[;&|[:space:]])git[[:space:]]+(commit|add|checkout|switch|reset|stash|apply|rm|mv|restore|cherry-pick|revert|merge|rebase)([[:space:]]|$)' \
       || re_match "$SAN" "$WRITE_RE"; then
      block "$AGENT es un agente de revisión de solo lectura (Regla 3): entrega hallazgos, no modifica archivos. (Si era un falso positivo por un '>' dentro de una expresión, reescribe el comando sin él.)"
    fi
  fi
fi

if re_match "$SAN" '(PROJECT_STATE\.md|TEST_REPORT\.md|APPROVALS\.md|project-management/(evidence|reports))' \
   && re_match "$SAN" "$WRITE_RE" \
   && ! re_match "$SAN" '^[[:space:]]*bash[[:space:]]+"?[^[:space:]"]*scripts/(state|evidence|approve)\.sh'; then
  block "los archivos generados y la evidencia solo los escriben los scripts de la fábrica."
fi

if contains_any "$NORM" "$C_APPROVAL"; then
  ask "El comando contiene '$REPLY', que requiere tu aprobación: ${CMD}"
fi
exit 0
