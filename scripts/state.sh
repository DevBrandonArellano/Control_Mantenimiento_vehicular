#!/usr/bin/env bash
# =============================================================================
# AI Factory — state.sh
# ÚNICO que cambia el estado de las tareas y regenera las vistas
# (PROJECT_STATE.md, tablero de BACKLOG.md y TEST_REPORT.md). Exige evidencia.
#
# Mutaciones (solo technical-lead; el hook guard-paths.sh lo hace cumplir):
#   new "<título>" --kind code|docs|analysis --risk R1|R2|R3 --owner <agente>
#       [--milestone MILESTONE-NN] [--depends TASK-A,TASK-B] [--specialists a,b] [--risks "<texto>"]
#   start <TASK>                     PLANNED → IN_PROGRESS (crea rama y worktree)
#   set <TASK> <ESTADO> [--reason "<texto>"]
#   block <TASK> --reason "<motivo>" --unblock "<qué lo desbloquea>"
#   unblock <TASK>
#   risk <TASK> R1|R2|R3 [--reason "<texto>"]   (bajar exige aprobación)
#   assign <TASK> <agente>           cambia el dueño (solo en PLANNED)
#   specialists <TASK> <a,b,...>     fija los especialistas adicionales
#   depends <TASK> <TASK-A,TASK-B>   fija las dependencias (solo en PLANNED)
#   issue "<título>" --severity BLOCKER|MAJOR|MINOR [--task TASK-NNN]
#   issue-close <ISSUE> --resolution "<texto>"
#   integrate <TASK>                 merge a main (pide tu aprobación)
# Consultas (cualquiera):
#   render · check · context · show <TASK> · list [ESTADO] · gate <TASK>
# =============================================================================
set -uo pipefail
_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${_here}/lib/common.sh"
# shellcheck source=lib/evidence-lib.sh
source "${_here}/lib/evidence-lib.sh"
tasks_preload
git_preload

usage() { sed -n '2,23p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }

BACKLOG_FILE="${PM_DIR}/BACKLOG.md"
STATE_FILE="${PM_DIR}/PROJECT_STATE.md"
ISSUES_FILE="${PM_DIR}/KNOWN_ISSUES.md"
SESSION_LOG_FILE="${PM_DIR}/SESSION_LOG.md"
CHANGELOG_FILE="${PM_DIR}/CHANGELOG.md"

# --- Helpers ------------------------------------------------------------------
valid_state() { case " $FACTORY_STATES " in *" $1 "*) return 0 ;; esac; return 1; }
valid_agent() { [ -f "${FACTORY_ROOT}/.claude/agents/$1.md" ]; }
is_active()   { case "$1" in IN_PROGRESS|IMPLEMENTED|IN_REVIEW) return 0 ;; esac; return 1; }

next_task_id() {   # → REPLY
  local max=0 t n
  for t in "${ALL_TASKS[@]}"; do n="${t#TASK-}"; n=$((10#$n)); [ "$n" -gt "$max" ] && max=$n; done
  printf -v REPLY 'TASK-%03d' $((max + 1))
}
next_issue_id() {  # → REPLY
  local max=0 line n
  if [ -f "$ISSUES_FILE" ]; then
    while IFS= read -r line; do
      if [[ "$line" =~ ^##\ ISSUE-([0-9]+) ]]; then n=$((10#${BASH_REMATCH[1]})); [ "$n" -gt "$max" ] && max=$n; fi
    done < "$ISSUES_FILE"
  fi
  printf -v REPLY 'ISSUE-%03d' $((max + 1))
}

slugify() {   # → REPLY
  local s="$1"
  if command -v iconv >/dev/null 2>&1; then s="$(printf '%s' "$s" | iconv -f utf-8 -t ascii//TRANSLIT 2>/dev/null || printf '%s' "$1")"; fi
  s="${s,,}"; s="${s//[^a-z0-9]/-}"
  while [[ "$s" == *--* ]]; do s="${s//--/-}"; done
  s="${s#-}"; s="${s:0:40}"; s="${s%-}"
  REPLY="${s:-task}"
}

append_history() {   # append_history <TASK> <de> <a> <motivo>
  printf '| %(%Y-%m-%d %H:%M)T | %s → %s | %s |\n' -1 "$2" "$3" "${4:--}" >> "${TASKS_DIR}/$1.md"
  printf -v REPLY '%(%Y-%m-%d)T' -1
  task_set "$1" updated "$REPLY"
}

set_status() {   # set_status <TASK> <nuevo> <motivo>
  local old; tf "$1" status; old="$REPLY"
  task_set "$1" status "$2"
  if [ "$2" = "VERIFIED" ]; then printf -v REPLY '%(%Y-%m-%d %H:%M:%S)T' -1; task_set "$1" verified_at "$REPLY"; fi
  append_history "$1" "$old" "$2" "$3"
}

require_git() { in_git_repo || die "La carpeta no es un repositorio git. Ejecuta: git init -b main && git add -A && git commit -m \"chore: init\""; }

# ORDERED: tareas por prioridad (sección PRIORITY de BACKLOG.md; el resto, por ID).
ORDERED=()
build_ordered() {
  ORDERED=()
  local seen=" " t line inside=0
  if [ -f "$BACKLOG_FILE" ]; then
    while IFS= read -r line; do
      case "$line" in *'<!-- PRIORITY:START -->'*) inside=1; continue ;; *'<!-- PRIORITY:END -->'*) inside=0 ;; esac
      [ $inside -eq 1 ] || continue
      [[ "$line" =~ (TASK-[0-9]+) ]] || continue
      t="${BASH_REMATCH[1]}"
      task_exists "$t" || continue
      case "$seen" in *" $t "*) continue ;; esac
      seen+="$t "; ORDERED+=("$t")
    done < "$BACKLOG_FILE"
  fi
  for t in "${ALL_TASKS[@]}"; do
    case "$seen" in *" $t "*) continue ;; esac
    ORDERED+=("$t")
  done
}

add_to_priority() {
  local tmp
  [ -f "$BACKLOG_FILE" ] || return 0
  grep -q '<!-- PRIORITY:END -->' "$BACKLOG_FILE" || return 0
  tmp="$(mktemp)"
  awk -v t="- $1" '/<!-- PRIORITY:END -->/{print t} {print}' "$BACKLOG_FILE" > "$tmp" && mv "$tmp" "$BACKLOG_FILE"
}

# --- Mutaciones ---------------------------------------------------------------------
cmd_new() {
  local title="${1:-}" kind="" risk="" owner="" milestone="" depends="" specialists="" risks="" d s lead id f
  shift || true
  [ -n "$title" ] || die "Falta el título"
  cfg template_mode
  [ "$REPLY" != "true" ] || die "Esta carpeta es la plantilla de la fábrica: aquí no se crean tareas. Crea un proyecto con: bash scripts/new-project.sh <carpeta> \"Nombre\""
  while [ $# -gt 0 ]; do
    case "$1" in
      --kind) kind="${2:-}"; shift 2 ;;
      --risk) risk="${2:-}"; shift 2 ;;
      --owner) owner="${2:-}"; shift 2 ;;
      --milestone) milestone="${2:-}"; shift 2 ;;
      --depends) depends="${2:-}"; shift 2 ;;
      --specialists) specialists="${2:-}"; shift 2 ;;
      --risks) risks="${2:-}"; shift 2 ;;
      *) die "Opción desconocida: $1" ;;
    esac
  done
  case "$kind" in code|docs|analysis) ;; *) die "--kind debe ser code, docs o analysis" ;; esac
  case "$risk" in R1|R2|R3) ;; *) die "--risk debe ser R1, R2 o R3" ;; esac
  [ -n "$owner" ] || die "Falta --owner"
  valid_agent "$owner" || die "Agente desconocido: $owner"
  cfg lead_agent; lead="$REPLY"
  [ "$owner" != "$lead" ] || die "technical-lead no es dueño de tareas: asigna un agente"
  depends="${depends// /}"; specialists="${specialists// /}"
  for d in ${depends//,/ }; do task_exists "$d" || die "Dependencia inexistente: $d"; done
  for s in ${specialists//,/ }; do valid_agent "$s" || die "Especialista desconocido: $s"; done
  title="${title//$'\n'/ }"; risks="${risks//$'\n'/ }"
  mkdir -p "$TASKS_DIR"
  next_task_id; id="$REPLY"; f="${TASKS_DIR}/${id}.md"
  local d8; printf -v d8 '%(%Y-%m-%d)T' -1
  cat > "$f" <<EOF
---
id: ${id}
title: ${title}
kind: ${kind}
status: PLANNED
risk: ${risk}
milestone: ${milestone}
owner: ${owner}
specialists: ${specialists}
depends_on: ${depends}
branch:
worktree:
integrated:
verified_at:
blocked_from:
blocked_reason:
risks: ${risks}
created: ${d8}
updated: ${d8}
---

# ${id}: ${title}

## Objetivo
_(technical-lead: una frase con el resultado esperado)_

## Justificación del riesgo
_(technical-lead: qué disparador de la tabla de riesgos aplica)_

## Requisitos
_(requirements-analyst o technical-lead: requisitos funcionales, reglas de negocio y ambigüedades pendientes)_

## Criterios de aceptación
_(test-analyst o technical-lead: escenarios Dado/Cuando/Entonces y casos límite)_

## Contrato
_(si cambia la API: referencia a docs/api/openapi.yaml y a la tarea de api-architect)_

## Hallazgos
_(technical-lead: ISSUE-NNN abiertos por esta tarea)_

## Historial de estados
| Fecha | Transición | Motivo |
|---|---|---|
EOF
  tasks_preload
  append_history "$id" "—" "PLANNED" "creada"
  add_to_priority "$id"
  printf '%s creada: %s\n' "$id" "$f"
  do_render
}

cmd_start() {
  local t="$1" st kind d dst main slug br wt deps
  require_task "$t"
  tf "$t" status; st="$REPLY"; task_kind "$t"; kind="$REPLY"
  [ "$st" = "PLANNED" ] || die "$t está en $st; solo se inicia desde PLANNED"
  tf "$t" depends_on; deps="${REPLY//,/ }"
  for d in $deps; do
    tf "$d" status; dst="$REPLY"
    [ "$dst" = "VERIFIED" ] || die "Dependencia $d está en ${dst:-?} (debe estar VERIFIED)"
    if task_uses_branch "$d"; then
      tf "$d" integrated
      [ -n "$REPLY" ] || die "Dependencia $d está verificada pero no integrada en main"
    fi
  done
  if [ "$kind" = "code" ] && ! has_approval "ADR-001"; then
    die "No hay stack aprobado (ADR-001). Ejecuta el skill stack-setup y aprueba el ADR antes de iniciar tareas de código."
  fi
  if task_uses_branch "$t"; then
    require_git
    main_branch; main="$REPLY"
    git -C "$FACTORY_ROOT" rev-parse --verify --quiet "$main" >/dev/null || die "No existe la rama $main (haz el primer commit)"
    tf "$t" title; slugify "$REPLY"; slug="$REPLY"
    br="task/${t}-${slug}"
    worktrees_dir; wt="${REPLY}/${t}"
    if [ ! -d "${FACTORY_ROOT}/${wt}" ]; then
      git -C "$FACTORY_ROOT" worktree add -b "$br" "${FACTORY_ROOT}/${wt}" "$main" >/dev/null 2>&1 \
        || git -C "$FACTORY_ROOT" worktree add "${FACTORY_ROOT}/${wt}" "$br" >/dev/null 2>&1 \
        || die "No se pudo crear el worktree ${wt}"
    fi
    task_set "$t" branch "$br"
    task_set "$t" worktree "$wt"
    _git_compute "$t"
    printf 'Rama: %s\nWorktree: %s/%s\n' "$br" "$FACTORY_ROOT" "$wt"
  fi
  set_status "$t" IN_PROGRESS "iniciada"
  printf '%s → IN_PROGRESS\n' "$t"
  do_render
}

cmd_set() {
  local t="$1" to="$2" reason="" from
  shift 2
  while [ $# -gt 0 ]; do case "$1" in --reason) reason="${2:-}"; shift 2 ;; *) die "Opción desconocida: $1" ;; esac; done
  require_task "$t"; valid_state "$to" || die "Estado inválido: $to"
  tf "$t" status; from="$REPLY"
  case "${from}>${to}" in
    "IN_PROGRESS>IMPLEMENTED"|"IMPLEMENTED>IN_REVIEW")
      gate_implemented "$t" || die "$t no cumple la evidencia mínima de implementación (ver arriba)" ;;
    "IN_REVIEW>VERIFIED")
      gate_verified "$t" || die "$t no cumple la evidencia para VERIFIED (ver arriba)" ;;
    "IN_REVIEW>IN_PROGRESS"|"IMPLEMENTED>IN_PROGRESS")
      [ -n "$reason" ] || die "Indica --reason con los hallazgos a corregir" ;;
    *">BLOCKED") die "Usa: state.sh block $t --reason ... --unblock ..." ;;
    "PLANNED>IN_PROGRESS") die "Usa: state.sh start $t" ;;
    *) die "Transición no permitida: ${from} → ${to}" ;;
  esac
  set_status "$t" "$to" "${reason:-evidencia comprobada por state.sh}"
  printf '%s: %s → %s\n' "$t" "$from" "$to"
  do_render
}

cmd_block() {
  local t="$1" reason="" unblock="" from; shift
  while [ $# -gt 0 ]; do
    case "$1" in --reason) reason="${2:-}"; shift 2 ;; --unblock) unblock="${2:-}"; shift 2 ;; *) die "Opción desconocida: $1" ;; esac
  done
  require_task "$t"; [ -n "$reason" ] && [ -n "$unblock" ] || die "Indica --reason y --unblock"
  tf "$t" status; from="$REPLY"
  [ "$from" != "BLOCKED" ] || die "$t ya está BLOCKED"
  [ "$from" != "VERIFIED" ] || die "$t está VERIFIED; abre una tarea nueva en su lugar"
  reason="${reason//$'\n'/ }"; unblock="${unblock//$'\n'/ }"
  task_set "$t" blocked_from "$from"
  task_set "$t" blocked_reason "${reason} · se desbloquea cuando: ${unblock}"
  set_status "$t" BLOCKED "${reason} · se desbloquea cuando: ${unblock}"
  printf '%s: %s → BLOCKED\n' "$t" "$from"
  do_render
}

cmd_unblock() {
  local t="$1" prev
  require_task "$t"
  tf "$t" status; [ "$REPLY" = "BLOCKED" ] || die "$t no está BLOCKED"
  tf "$t" blocked_from; prev="${REPLY:-PLANNED}"
  task_set "$t" blocked_from ""
  task_set "$t" blocked_reason ""
  set_status "$t" "$prev" "bloqueo resuelto"
  printf '%s: BLOCKED → %s\n' "$t" "$prev"
  do_render
}

cmd_risk() {
  local t="$1" to="$2" reason="" from; shift 2
  while [ $# -gt 0 ]; do case "$1" in --reason) reason="${2:-}"; shift 2 ;; *) die "Opción desconocida: $1" ;; esac; done
  require_task "$t"; case "$to" in R1|R2|R3) ;; *) die "Riesgo inválido: $to" ;; esac
  tf "$t" risk; from="$REPLY"
  [ "$from" != "$to" ] || die "$t ya es $to"
  if [ "${to#R}" -lt "${from#R}" ] && ! has_approval "${t}:risk-downgrade"; then
    die "Bajar el riesgo exige tu aprobación: bash scripts/approve.sh ${t}:risk-downgrade \"<motivo>\""
  fi
  task_set "$t" risk "$to"
  append_history "$t" "riesgo ${from}" "riesgo ${to}" "${reason:--}"
  printf '%s: riesgo %s → %s\n' "$t" "$from" "$to"
  do_render
}

cmd_assign() {
  local t="$1" to="$2" old
  require_task "$t"
  valid_agent "$to" || die "Agente desconocido: $to"
  cfg lead_agent; [ "$to" != "$REPLY" ] || die "technical-lead no es dueño de tareas"
  tf "$t" status; [ "$REPLY" = "PLANNED" ] || die "El dueño solo cambia en PLANNED; si ya empezó, bloquea esta tarea y crea otra"
  tf "$t" owner; old="$REPLY"
  task_set "$t" owner "$to"
  append_history "$t" "dueño ${old}" "dueño ${to}" "reasignada"
  printf '%s asignada a %s\n' "$t" "$to"
  do_render
}

cmd_specialists() {
  local t="$1" list="${2:-}" s old
  require_task "$t"
  list="${list// /}"
  for s in ${list//,/ }; do valid_agent "$s" || die "Especialista desconocido: $s"; done
  tf "$t" status; [ "$REPLY" != "VERIFIED" ] || die "$t ya está VERIFIED"
  tf "$t" specialists; old="$REPLY"
  task_set "$t" specialists "$list"
  append_history "$t" "especialistas [${old}]" "especialistas [${list}]" "-"
  printf '%s: especialistas = %s\n' "$t" "${list:-(ninguno)}"
  do_render
}

cmd_depends() {
  local t="$1" list="${2:-}" d old
  require_task "$t"
  list="${list// /}"
  for d in ${list//,/ }; do
    task_exists "$d" || die "Dependencia inexistente: $d"
    [ "$d" != "$t" ] || die "Una tarea no puede depender de sí misma"
  done
  tf "$t" status; [ "$REPLY" = "PLANNED" ] || die "Las dependencias solo cambian en PLANNED"
  tf "$t" depends_on; old="$REPLY"
  task_set "$t" depends_on "$list"
  append_history "$t" "depende de [${old}]" "depende de [${list}]" "-"
  printf '%s: depends_on = %s\n' "$t" "${list:-(ninguna)}"
  do_render
}

cmd_issue() {
  local title="${1:-}" sev="" task="" id d8; shift || true
  [ -n "$title" ] || die "Falta el título"
  while [ $# -gt 0 ]; do
    case "$1" in --severity) sev="${2:-}"; shift 2 ;; --task) task="${2:-}"; shift 2 ;; *) die "Opción desconocida: $1" ;; esac
  done
  case "$sev" in BLOCKER|MAJOR|MINOR) ;; *) die "--severity debe ser BLOCKER, MAJOR o MINOR" ;; esac
  [ -z "$task" ] || require_task "$task"
  title="${title//$'\n'/ }"
  next_issue_id; id="$REPLY"; printf -v d8 '%(%Y-%m-%d)T' -1
  {
    printf '\n## %s [%s] [OPEN] %s%s\n' "$id" "$sev" "$title" "${task:+ ($task)}"
    printf -- '- Detectado: %s\n- Origen: %s\n- Resolución: _(pendiente)_\n' "$d8" "${task:-general}"
  } >> "$ISSUES_FILE"
  printf '%s registrado\n' "$id"
  do_render
}

cmd_issue_close() {
  local id="$1" res="" tmp d8; shift
  while [ $# -gt 0 ]; do case "$1" in --resolution) res="${2:-}"; shift 2 ;; *) die "Opción desconocida: $1" ;; esac; done
  [ -n "$res" ] || die "Indica --resolution"
  grep -qE "^## ${id} \[[A-Z]+\] \[OPEN\]" "$ISSUES_FILE" || die "${id} no existe o ya está cerrado"
  printf -v d8 '%(%Y-%m-%d)T' -1
  tmp="$(mktemp)"
  awk -v id="$id" -v res="${res//$'\n'/ }" -v d="$d8" '
    $0 ~ "^## " id " " { sub(/\[OPEN\]/, "[CLOSED]"); inside=1; print; next }
    /^## / { inside=0 }
    inside && /^- Resolución:/ { print "- Resolución: " res " (" d ")"; next }
    { print }' "$ISSUES_FILE" > "$tmp" && mv "$tmp" "$ISSUES_FILE"
  printf '%s cerrado\n' "$id"
  do_render
}

cmd_integrate() {
  local t="$1" br wt main title c out cmdline tmp d8 owner
  require_task "$t"; require_git
  tf "$t" status; [ "$REPLY" = "VERIFIED" ] || die "$t no está VERIFIED"
  tf "$t" integrated; [ -z "$REPLY" ] || die "$t ya fue integrada"
  task_uses_branch "$t" || die "$t es de tipo analysis: no tiene rama que integrar"
  # Revalidar justo antes del merge (la evidencia puede haber caducado).
  if ! gate_verified "$t" >/dev/null; then
    set_status "$t" IMPLEMENTED "evidencia caducada al integrar"
    do_render
    die "$t ya no cumple la evidencia; vuelve a IMPLEMENTED (bash scripts/state.sh gate $t)"
  fi
  tf "$t" branch; br="$REPLY"; tf "$t" worktree; wt="$REPLY"; tf "$t" title; title="$REPLY"; tf "$t" owner; owner="$REPLY"
  main_branch; main="$REPLY"
  [ "$(git -C "$FACTORY_ROOT" rev-parse --abbrev-ref HEAD)" = "$main" ] || die "El checkout principal debe estar en $main"
  if ! git -C "$FACTORY_ROOT" merge --no-ff "$br" -m "${t}: merge ${title}" >/dev/null 2>&1; then
    git -C "$FACTORY_ROOT" merge --abort >/dev/null 2>&1 || true
    set_status "$t" IN_PROGRESS "conflicto de merge con ${main}: lo resuelve el dueño en su worktree (git merge ${main})"
    do_render
    die "Conflicto de merge. $t vuelve a IN_PROGRESS para su dueño (${owner})."
  fi
  printf -v d8 '%(%Y-%m-%d)T' -1
  task_set "$t" integrated "$d8"
  append_history "$t" "VERIFIED" "VERIFIED (integrada en ${main})" "merge aprobado por el usuario"
  if [ -f "$CHANGELOG_FILE" ] && grep -q '^## \[Unreleased\]' "$CHANGELOG_FILE"; then
    tmp="$(mktemp)"
    awk -v e="- ${t}: ${title}" '{print} /^## \[Unreleased\]/ && !d {print e; d=1}' "$CHANGELOG_FILE" > "$tmp" && mv "$tmp" "$CHANGELOG_FILE"
  fi
  [ -z "$wt" ] || git -C "$FACTORY_ROOT" worktree remove "${FACTORY_ROOT}/${wt}" >/dev/null 2>&1 || warn "No se pudo eliminar el worktree ${wt} (bórralo con: git worktree remove --force ${wt})"
  git -C "$FACTORY_ROOT" branch -d "$br" >/dev/null 2>&1 || warn "No se pudo borrar la rama ${br}"
  task_set "$t" worktree ""
  git_invalidate "$t"
  printf '%s integrada en %s.\n' "$t" "$main"
  for c in build test_unit; do
    cfg "commands.${c}"; cmdline="$REPLY"
    [ -n "$cmdline" ] || continue
    if out="$(cd "$FACTORY_ROOT" && bash -c "$cmdline" 2>&1)"; then
      printf 'post-merge %-10s PASS\n' "$c"
    else
      printf 'post-merge %-10s FAIL — registra un issue BLOCKER y una tarea de corrección\n%s\n' "$c" "$(printf '%s' "$out" | tail -n 20)"
    fi
  done
  do_render
}

# --- Reconciliación: la evidencia manda ----------------------------------------------
reconcile() {
  local t st c stale
  for t in "${ALL_TASKS[@]}"; do
    tf "$t" status; st="$REPLY"
    case "$st" in IN_REVIEW|VERIFIED) ;; *) continue ;; esac
    task_uses_branch "$t" || continue
    tf "$t" integrated; [ -z "$REPLY" ] || continue
    if [ "$st" = "IN_REVIEW" ]; then
      if ! gate_implemented "$t" >/dev/null; then
        set_status "$t" IMPLEMENTED "reconciliación: la evidencia ya no corresponde al código actual"
      fi
    elif ! gate_verified "$t" >/dev/null; then
      set_status "$t" IMPLEMENTED "reconciliación: hubo cambios después de la verificación"
    fi
  done
}

# --- Vistas -----------------------------------------------------------------------
current_milestone() {   # → REPLY
  local line m t has pending
  REPLY="None"
  [ -f "$ROADMAP_FILE" ] || return 0
  while IFS= read -r line; do
    [[ "$line" =~ ^##\ (MILESTONE-[0-9]+) ]] || continue
    m="${BASH_REMATCH[1]}"; has=0; pending=0
    for t in "${ALL_TASKS[@]}"; do
      tf "$t" milestone; [ "$REPLY" = "$m" ] || continue
      has=1
      tf "$t" status; [ "$REPLY" = "VERIFIED" ] || pending=1
    done
    if [ $pending -eq 1 ] || [ $has -eq 0 ]; then REPLY="$m"; return 0; fi
  done < "$ROADMAP_FILE"
  REPLY="None"
}

last_completed() {   # → REPLY
  local t best="" bestd="" d
  for t in "${ALL_TASKS[@]}"; do
    tf "$t" status; [ "$REPLY" = "VERIFIED" ] || continue
    tf "$t" verified_at; d="$REPLY"
    if [ -z "$best" ] || [[ ! "$d" < "$bestd" ]]; then best="$t"; bestd="$d"; fi
  done
  REPLY="${best:-None}"
}

session_next_actions() {   # → REPLY (bloque Next Actions de la última entrada de SESSION_LOG.md)
  local line buf="" inside=0 fence=0
  REPLY=""
  [ -f "$SESSION_LOG_FILE" ] || return 0
  while IFS= read -r line; do
    line="${line%$'\r'}"
    case "$line" in '> '*|'>') continue ;; esac            # la cabecera con el formato de ejemplo
    if [[ "$line" =~ ^###\ Next\ Actions ]]; then buf=""; inside=1; continue; fi
    if [[ "$line" == \#* ]]; then inside=0; continue; fi
    if [ $inside -eq 1 ] && [[ "$line" =~ ^[0-9]+\. ]]; then buf+="$line"$'\n'; fi
  done < "$SESSION_LOG_FILE"
  REPLY="$buf"
}

derived_next_actions() {   # imprime
  local t st n=1 first=""
  for t in "${ORDERED[@]}"; do
    tf "$t" status; st="$REPLY"
    case "$st" in
      IN_PROGRESS) printf '%d. Completar la implementación de %s y registrar evidencia.\n' $n "$t" ;;
      IMPLEMENTED) printf '%d. Pasar %s a IN_REVIEW y lanzar la revisión independiente.\n' $n "$t" ;;
      IN_REVIEW)   printf '%d. Resolver hallazgos de %s y verificarla (state.sh gate %s).\n' $n "$t" "$t" ;;
      BLOCKED)     printf '%d. Desbloquear %s.\n' $n "$t" ;;
      VERIFIED)    tf "$t" integrated; if [ -z "$REPLY" ] && task_uses_branch "$t"; then printf '%d. Integrar %s en main (state.sh integrate %s).\n' $n "$t" "$t"; else continue; fi ;;
      PLANNED)     [ -n "$first" ] || first="$t"; continue ;;
      *) continue ;;
    esac
    n=$((n + 1)); [ $n -le 5 ] || break
  done
  if [ $n -eq 1 ]; then
    if [ -n "$first" ]; then printf '1. Iniciar %s (primera tarea PLANNED por prioridad).\n' "$first"
    else printf '1. Definir tareas en el backlog.\n'; fi
  fi
}

label_validation() {   # → REPLY
  case "$1" in
    implementation) REPLY='Implementation' ;; build) REPLY='Build' ;; test_unit) REPLY='Unit tests' ;;
    test_integration) REPLY='Integration tests' ;; lint) REPLY='Lint' ;; security_scan) REPLY='Security scan' ;;
    documentation) REPLY='Documentation' ;; *) REPLY="$1" ;;
  esac
}

render_state() {
  local tmp t st status ms title any line obj c a
  local -a active=() blocked=()
  for t in "${ORDERED[@]}"; do
    tf "$t" status
    if is_active "$REPLY"; then active+=("$t"); elif [ "$REPLY" = "BLOCKED" ]; then blocked+=("$t"); fi
  done
  if [ ${#active[@]} -gt 0 ]; then status=IN_PROGRESS
  elif [ ${#blocked[@]} -gt 0 ]; then status=BLOCKED
  else status=IDLE; fi
  current_milestone; ms="$REPLY"
  tmp="$(mktemp)"
  {
    printf '# Project State\n\n'
    printf '> Generado por `scripts/state.sh render`. No editar a mano: cualquier cambio se sobrescribe.\n\n'
    printf '## Current Status\n%s\n\n' "$status"
    printf '## Current Milestone\n%s\n\n' "$ms"
    printf '## Active Task\n'
    if [ ${#active[@]} -gt 0 ]; then
      for t in "${active[@]}"; do tf "$t" status; printf '%s (%s)\n' "$t" "$REPLY"; done
    else printf 'None\n'; fi
    last_completed
    printf '\n## Last Completed Task\n%s\n\n' "$REPLY"
    printf '## Current Objective\n'
    if [ ${#active[@]} -gt 0 ]; then
      obj="$(awk '/^## Objetivo/{f=1;next} /^## /{f=0} f && NF && !/^_\(/' "${TASKS_DIR}/${active[0]}.md" | head -n 3)"
      tf "${active[0]}" title
      printf '%s\n' "${obj:-$REPLY}"
    else printf 'None\n'; fi
    printf '\n## Completed\n'
    any=0
    for t in "${ORDERED[@]}"; do
      tf "$t" status; [ "$REPLY" = "VERIFIED" ] || continue
      tf "$t" milestone; [ "$ms" = "None" ] || [ "$REPLY" = "$ms" ] || continue
      tf "$t" title; printf -- '- [x] %s (%s)\n' "$REPLY" "$t"; any=1
    done
    [ $any -eq 1 ] || printf -- '- None\n'
    printf '\n## In Progress\n'
    if [ ${#active[@]} -gt 0 ]; then
      for t in "${active[@]}"; do tf "$t" title; title="$REPLY"; tf "$t" status; printf -- '- [ ] %s (%s · %s)\n' "$title" "$t" "$REPLY"; done
    else printf -- '- None\n'; fi
    printf '\n## Blocked\n'
    if [ ${#blocked[@]} -gt 0 ]; then
      for t in "${blocked[@]}"; do tf "$t" blocked_reason; printf -- '- %s: %s\n' "$t" "$REPLY"; done
    else printf -- '- None\n'; fi
    printf '\n## Known Risks\n'
    any=0
    for t in "${active[@]}" "${blocked[@]}"; do
      tf "$t" risks
      if [ -n "$REPLY" ]; then printf -- '- %s: %s\n' "$t" "$REPLY"; any=1; fi
    done
    if [ -f "$ISSUES_FILE" ]; then
      while IFS= read -r line; do
        if [[ "$line" =~ ^##\ ISSUE-[0-9]+\ \[(BLOCKER|MAJOR)\]\ \[OPEN\] ]]; then printf -- '- %s\n' "${line#\#\# }"; any=1; fi
      done < "$ISSUES_FILE"
    fi
    [ $any -eq 1 ] || printf -- '- None\n'
    printf '\n## Last Validation\n'
    if [ ${#active[@]} -gt 0 ]; then
      for t in "${active[@]}"; do
        printf '_%s_\n' "$t"
        required_criteria "$t"
        for c in "${REQ_CRIT[@]}"; do
          crit_status "$t" "$c"; st="$REPLY"; label_validation "$c"
          printf -- '- %s: %s\n' "$REPLY" "$st"
        done
        required_reports "$t"
        for a in "${REQ_REPORTS[@]}"; do
          report_status "$t" "$a"; st="$REPLY"; [ "$st" = "MISSING" ] && st="PENDING"
          printf -- '- Review %s: %s\n' "$a" "$st"
        done
      done
    else printf -- '- None\n'; fi
    printf '\n## Next Actions\n'
    session_next_actions
    if [ -n "$REPLY" ]; then printf '%s' "$REPLY"; else derived_next_actions; fi
    printf '\n## Last Updated\n%(%Y-%m-%d)T\n' -1
  } > "$tmp"
  mv "$tmp" "$STATE_FILE"
}

render_backlog() {
  [ -f "$BACKLOG_FILE" ] || return 0
  grep -q '<!-- GENERATED:START -->' "$BACKLOG_FILE" || return 0
  local gen tmp t n=1 title kind st risk owner ms
  gen="$(mktemp)"; tmp="$(mktemp)"
  {
    printf '| Prioridad | Tarea | Título | Tipo | Estado | Riesgo | Dueño | Hito | Depende de |\n'
    printf '|---|---|---|---|---|---|---|---|---|\n'
    for t in "${ORDERED[@]}"; do
      tf "$t" title; title="$REPLY"; task_kind "$t"; kind="$REPLY"; tf "$t" status; st="$REPLY"
      tf "$t" integrated; [ -n "$REPLY" ] && st="${st} ✓ integrada"
      tf "$t" risk; risk="$REPLY"; tf "$t" owner; owner="$REPLY"; tf "$t" milestone; ms="$REPLY"; tf "$t" depends_on
      printf '| %d | %s | %s | %s | %s | %s | %s | %s | %s |\n' "$n" "$t" "$title" "$kind" "$st" "$risk" "$owner" "$ms" "$REPLY"
      n=$((n + 1))
    done
    printf '\n_Actualizado: %(%Y-%m-%d %H:%M)T_\n' -1
  } > "$gen"
  awk -v g="$gen" '
    /<!-- GENERATED:START -->/ { print; while ((getline l < g) > 0) print l; skip=1; next }
    /<!-- GENERATED:END -->/ { skip=0 }
    !skip { print }' "$BACKLOG_FILE" > "$tmp" && mv "$tmp" "$BACKLOG_FILE"
  rm -f "$gen"
}

do_render() {
  reconcile
  build_ordered
  render_state
  render_backlog
  write_test_report
}

cmd_render() { do_render; printf 'PROJECT_STATE.md, BACKLOG.md y TEST_REPORT.md regenerados.\n'; }

# --- Consultas --------------------------------------------------------------------
cmd_show() {
  require_task "$1"
  cat "${TASKS_DIR}/$1.md"
  printf '\n--- Evidencia ---\n'
  cmd_gate "$1"
}

cmd_list() {
  local filter="${1:-}" t st risk kind owner
  build_ordered
  for t in "${ORDERED[@]}"; do
    tf "$t" status; st="$REPLY"
    [ -z "$filter" ] || [ "$st" = "$filter" ] || continue
    tf "$t" risk; risk="$REPLY"; task_kind "$t"; kind="$REPLY"; tf "$t" owner; owner="$REPLY"; tf "$t" title
    printf '%-9s %-12s %-3s %-9s %-24s %s\n' "$t" "$st" "$risk" "$kind" "$owner" "$REPLY"
  done
}

cmd_gate() {
  require_task "$1"
  local st a=0 b=0; tf "$1" status; st="$REPLY"
  printf '== Requisitos para IMPLEMENTED ==\n'; gate_implemented "$1" || a=1
  printf '\n== Requisitos para VERIFIED ==\n'; gate_verified "$1" || b=1
  printf '\nEstado actual: %s · evidencia de implementación: %s · evidencia de verificación: %s\n' "$st" \
    "$([ $a -eq 0 ] && printf completa || printf pendiente)" "$([ $b -eq 0 ] && printf completa || printf pendiente)"
}

# check: auditoría de coherencia entre lo declarado y lo real. No modifica nada.
cmd_check() {
  local problems=0 t st wt br d id line wtd dup=""
  say() { printf -- '- %s\n' "$*"; problems=$((problems + 1)); }
  printf '# Auditoría de estado (%(%Y-%m-%d %H:%M)T)\n\n' -1
  json_tool || say "No hay node ni python: los hooks no pueden leer JSON y bloquearán las ediciones."
  in_git_repo || say "La carpeta no es un repositorio git."
  for t in "${ALL_TASKS[@]}"; do
    tf "$t" status; st="$REPLY"
    valid_state "$st" || say "$t tiene un estado inválido: '$st'"
    tf "$t" id; [ "$REPLY" = "$t" ] || say "$t: el campo id no coincide con el nombre del archivo"
    tf "$t" depends_on
    for d in ${REPLY//,/ }; do task_exists "$d" || say "$t depende de $d, que no existe"; done
    task_uses_branch "$t" || continue
    if is_active "$st"; then
      tf "$t" worktree; wt="$REPLY"; tf "$t" branch; br="$REPLY"
      [ -n "$wt" ] && [ -d "${FACTORY_ROOT}/${wt}" ] || say "$t ($st) no tiene worktree"
      gitf "$t" head; [ -n "$br" ] && [ -n "$REPLY" ] || say "$t ($st) no tiene rama"
      gitf "$t" dirty; [ "$REPLY" != "1" ] || say "$t tiene cambios sin commit en su worktree"
    fi
    if [ "$st" = "IMPLEMENTED" ] && ! gate_implemented "$t" >/dev/null; then say "$t está IMPLEMENTED pero su evidencia no es válida para el código actual (state.sh gate $t)"; fi
    if [ "$st" = "VERIFIED" ]; then tf "$t" integrated; [ -n "$REPLY" ] || say "$t está VERIFIED pero no integrada en main"; fi
  done
  worktrees_dir; wtd="$REPLY"
  if [ -d "${FACTORY_ROOT}/${wtd}" ]; then
    for d in "${FACTORY_ROOT}/${wtd}"/*/; do
      [ -d "$d" ] || continue
      d="${d%/}"; id="${d##*/}"
      task_exists "$id" || { say "Worktree huérfano: ${wtd}/${id}"; continue; }
      tf "$id" status
      case "$REPLY" in IN_PROGRESS|IMPLEMENTED|IN_REVIEW|BLOCKED|VERIFIED) ;; *) say "Worktree de $id existe pero la tarea está en $REPLY" ;; esac
    done
  fi
  if [ -f "$DECISIONS_FILE" ]; then
    local cur="" seen=" "
    while IFS= read -r line; do
      line="${line%$'\r'}"
      case "$line" in '> '*|'>') continue ;; esac
      if [[ "$line" =~ ^##\ (ADR-[0-9]+) ]]; then
        cur="${BASH_REMATCH[1]}"
        case "$seen" in *" $cur "*) say "ADR duplicado: $cur" ;; esac
        seen+="$cur "
      elif [ -n "$cur" ] && [[ "$line" =~ ^-\ Estado:[[:space:]]*ACCEPTED ]]; then
        has_approval "$cur" || say "$cur figura ACCEPTED sin aprobación registrada en APPROVALS.md"
      fi
    done < "$DECISIONS_FILE"
  fi
  if [ -d "${REPORTS_DIR}/_untagged" ]; then
    for d in "${REPORTS_DIR}/_untagged"/*.md; do
      [ -f "$d" ] && { say "Hay informes de agentes sin TASK-ID en project-management/reports/_untagged/"; break; }
    done
  fi
  if in_git_repo && [ -n "$(git -C "$FACTORY_ROOT" status --porcelain 2>/dev/null)" ]; then
    printf -- '- (info) Hay cambios sin commit en el checkout principal.\n'
  fi
  [ $problems -eq 0 ] && printf 'Sin incoherencias.\n'
  return 0
}

# context: todo lo que necesita el inicio de sesión, en un solo proceso.
cmd_context() {
  local t st any line n
  do_render
  printf '# AI Factory — contexto de continuidad (%(%Y-%m-%d %H:%M)T)\n\n' -1
  printf 'Generado por scripts/state.sh desde tareas, evidencia y git; no desde afirmaciones de agentes.\n\n'
  cfg template_mode
  if [ "$REPLY" = "true" ]; then
    printf '## MODO PLANTILLA\nEsta carpeta es la plantilla de la AI Factory, no un proyecto: aquí no se crean tareas ni se desarrolla producto.\nPara trabajar en un producto: bash scripts/new-project.sh <carpeta> "Nombre". Los cambios a la fábrica son archivos protegidos (requieren aprobación) y se validan con bash scripts/check-factory.sh.\n\n'
  fi
  n=0; while IFS= read -r line; do n=$((n + 1)); [ $n -ge 5 ] && printf '%s\n' "$line"; done < "$STATE_FILE"
  printf '\n'
  cmd_check | { IFS= read -r _; IFS= read -r _; printf '## Incoherencias y trabajo sin validar\n'; cat; }
  printf '\n## Tareas incompletas\n'
  any=0
  for t in "${ORDERED[@]}"; do
    tf "$t" status; st="$REPLY"
    if is_active "$st" || [ "$st" = "BLOCKED" ]; then
      tf "$t" owner; line="$REPLY"; tf "$t" title
      printf -- '- %s · %s · %s · %s\n' "$t" "$st" "$line" "$REPLY"; any=1
    fi
  done
  [ $any -eq 1 ] || printf 'Ninguna.\n'
  printf '\n## Próximas tareas del backlog (PLANNED, por prioridad)\n'
  n=0
  for t in "${ORDERED[@]}"; do
    tf "$t" status; [ "$REPLY" = "PLANNED" ] || continue
    tf "$t" risk; st="$REPLY"; tf "$t" owner; line="$REPLY"; tf "$t" title
    printf -- '- %s · %s · %s · %s\n' "$t" "$st" "$line" "$REPLY"
    n=$((n + 1)); [ $n -lt 5 ] || break
  done
  [ $n -gt 0 ] || printf 'Ninguna.\n'
  printf '\n## Git\n'
  if in_git_repo; then
    printf 'Rama actual: %s\n' "$(git -C "$FACTORY_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null)"
    printf 'Cambios sin commit (checkout principal):\n'
    git -C "$FACTORY_ROOT" status --short 2>/dev/null | head -n 20
    printf 'Últimos 10 commits:\n'
    git -C "$FACTORY_ROOT" log --oneline -n 10 2>/dev/null || printf '(sin commits)\n'
    printf 'Worktrees:\n'
    git -C "$FACTORY_ROOT" worktree list 2>/dev/null
  else
    printf 'La carpeta no es un repositorio git todavía (state.sh start lo necesita).\n'
  fi
  if ! has_approval "ADR-001"; then
    printf '\n## Stack\nNo hay stack aprobado (ADR-001). Las tareas de código no pueden iniciarse hasta ejecutar el skill stack-setup y aprobarlo.\n'
  fi
}

# --- Despacho -----------------------------------------------------------------------
sub="${1:-}"; shift || true
build_ordered
case "$sub" in
  new) cmd_new "$@" ;;
  start) [ $# -ge 1 ] || usage; cmd_start "$1" ;;
  set) [ $# -ge 2 ] || usage; cmd_set "$@" ;;
  block) [ $# -ge 1 ] || usage; cmd_block "$@" ;;
  unblock) [ $# -ge 1 ] || usage; cmd_unblock "$1" ;;
  risk) [ $# -ge 2 ] || usage; cmd_risk "$@" ;;
  assign) [ $# -ge 2 ] || usage; cmd_assign "$1" "$2" ;;
  specialists) [ $# -ge 1 ] || usage; cmd_specialists "$1" "${2:-}" ;;
  depends) [ $# -ge 1 ] || usage; cmd_depends "$1" "${2:-}" ;;
  issue) cmd_issue "$@" ;;
  issue-close) [ $# -ge 1 ] || usage; cmd_issue_close "$@" ;;
  integrate) [ $# -ge 1 ] || usage; cmd_integrate "$1" ;;
  render) cmd_render ;;
  check) cmd_check ;;
  context) cmd_context ;;
  show) [ $# -ge 1 ] || usage; cmd_show "$1" ;;
  list) cmd_list "${1:-}" ;;
  gate) [ $# -ge 1 ] || usage; cmd_gate "$1" ;;
  *) usage ;;
esac
