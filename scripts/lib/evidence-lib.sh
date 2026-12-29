#!/usr/bin/env bash
# =============================================================================
# AI Factory — cálculo de evidencia (fuente única de "qué pasó de verdad")
# Requiere common.sh cargado y tasks_preload ejecutado.
#
# Estados de un criterio:
#   PASS · FAIL · PENDING (no ejecutado) · STALE (el código cambió después)
#   NOT_CONFIGURED (sin comando en factory.config.json) · EXEMPT (exención aprobada)
#   N/A (no aplica a este tipo de tarea)
# Estados de un informe de agente:
#   APROBADO · CAMBIOS (veredicto distinto o hallazgos BLOCKER/MAJOR) · STALE · MISSING
# =============================================================================

RUNNABLE_CRITERIA="build test_unit test_integration lint security_scan"
ALL_CRITERIA="implementation build test_unit test_integration lint security_scan documentation"

is_runnable_criterion() { case " $RUNNABLE_CRITERIA " in *" $1 "*) return 0 ;; esac; return 1; }

task_kind() { tf "$1" kind; REPLY="${REPLY:-code}"; }                    # → REPLY
task_uses_branch() { tf "$1" kind; case "${REPLY:-code}" in code|docs) return 0 ;; esac; return 1; }

# --- Datos de git por tarea (calculados una vez) -----------------------------------
declare -gA _GIT=()
_git_compute() {
  local t="$1" br main head="" ht=0 dirty=0 files="" count=0 wd
  tf "$t" branch; br="$REPLY"; main_branch; main="$REPLY"
  if [ -n "$br" ]; then
    head="$(git -C "$FACTORY_ROOT" rev-parse --verify --quiet "$br" 2>/dev/null || true)"
    if [ -n "$head" ]; then
      ht="$(git -C "$FACTORY_ROOT" log -1 --format=%ct "$head" 2>/dev/null || printf '0')"
      files="$(git -C "$FACTORY_ROOT" diff --name-only "${main}...${br}" 2>/dev/null || true)"
      count="$(git -C "$FACTORY_ROOT" log --format=%s "${main}..${br}" 2>/dev/null | grep -c "^${t}:" || true)"
    fi
  fi
  task_workdir "$t"; wd="$REPLY"
  if [ "$wd" != "$FACTORY_ROOT" ] && [ -n "$(git -C "$wd" status --porcelain 2>/dev/null)" ]; then dirty=1; fi
  _GIT["$t|head"]="$head"; _GIT["$t|time"]="${ht:-0}"; _GIT["$t|dirty"]="$dirty"
  _GIT["$t|files"]="$files"; _GIT["$t|count"]="${count:-0}"; _GIT["$t|ok"]=1
}
# Precarga solo tareas con rama viva y sin integrar (las demás no se consultan).
git_preload() {
  local t
  for t in "${ALL_TASKS[@]}"; do
    task_uses_branch "$t" || continue
    tf "$t" branch;     [ -n "$REPLY" ] || continue
    tf "$t" integrated; [ -z "$REPLY" ] || continue
    _git_compute "$t"
  done
}
git_invalidate() { local k; for k in "${!_GIT[@]}"; do [[ "$k" == "$1|"* ]] && unset "_GIT[$k]"; done; }
gitf() {   # gitf <TASK> <head|time|dirty|files|count>  → REPLY
  [ -n "${_GIT["$1|ok"]+x}" ] || _git_compute "$1"
  REPLY="${_GIT["$1|$2"]-}"
}

exempted() { has_approval "$1:exempt:$2" || has_approval "*:exempt:$2"; }

# --- Evidencia de comandos ------------------------------------------------------------
# ev_read <archivo.json>  → EV_status EV_commit EV_dirty EV_date (bash puro; el formato lo escribimos nosotros)
ev_read() {
  EV_status=""; EV_commit=""; EV_dirty=""; EV_date=""
  [ -f "$1" ] || return 1
  local line k v
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    [[ "$line" =~ ^[[:space:]]*\"([a-z_]+)\":[[:space:]]*(.*)$ ]] || continue
    k="${BASH_REMATCH[1]}"; v="${BASH_REMATCH[2]}"; v="${v%,}"; v="${v#\"}"; v="${v%\"}"
    case "$k" in status) EV_status="$v" ;; commit) EV_commit="$v" ;; dirty) EV_dirty="$v" ;; date) EV_date="$v" ;; esac
  done < "$1"
}

# --- Informes de agentes (capturados por el hook capture-report.sh) -------------------
latest_report() {   # latest_report <TASK> <agente>  → REPLY (ruta o vacío)
  local d="${REPORTS_DIR}/$1" f last=""
  if [ -d "$d" ]; then for f in "$d"/*-"$2".md; do [ -f "$f" ] && last="$f"; done; fi
  REPLY="$last"
}

# report_read <archivo>  → RPT_verdict RPT_blocking RPT_nodoc  (tolera **negritas** y `código`)
report_read() {
  RPT_verdict=""; RPT_blocking=0; RPT_nodoc=0
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"; line="${line//\*/}"; line="${line//\`/}"
    if [ -z "$RPT_verdict" ] && [[ "$line" =~ ^[[:space:]]*Veredicto:[[:space:]]*([A-Z_]+) ]]; then RPT_verdict="${BASH_REMATCH[1]}"; fi
    if [[ "$line" =~ ^[[:space:]]*-[[:space:]]*\[(BLOCKER|MAJOR)\] ]]; then RPT_blocking=$((RPT_blocking + 1)); fi
    if [[ "$line" =~ ^[[:space:]]*Impacto[[:space:]]documental:[[:space:]]*NINGUNO ]]; then RPT_nodoc=1; fi
  done < "$1"
}

# report_status <TASK> <agente>  → REPLY; deja RPT_nodoc del informe leído
report_status() {
  local task="$1" agent="$2" f b ep
  RPT_nodoc=0
  latest_report "$task" "$agent"; f="$REPLY"
  [ -n "$f" ] || { REPLY="MISSING"; return 0; }
  # Los informes de revisión caducan si el código cambió después de emitirse.
  cfg stale_sensitive_reports
  if in_list "$agent" "$REPLY" && task_uses_branch "$task"; then
    b="${f##*/}"; ep="${b%%-*}"
    gitf "$task" time
    if [[ "$ep" =~ ^[0-9]+$ ]] && [ "$ep" -lt "${REPLY:-0}" ]; then REPLY="STALE"; return 0; fi
  fi
  report_read "$f"
  if [ "$RPT_verdict" = "APROBADO" ] && [ "$RPT_blocking" -eq 0 ]; then REPLY="APROBADO"; else REPLY="CAMBIOS"; fi
}

# --- Criterios ----------------------------------------------------------------------
crit_status() {   # crit_status <TASK> <criterio>  → REPLY
  local task="$1" crit="$2" head files
  case "$crit" in
    implementation)
      task_uses_branch "$task" || { REPLY="N/A"; return 0; }
      gitf "$task" head;  [ -n "$REPLY" ] || { REPLY="PENDING"; return 0; }
      gitf "$task" dirty; [ "$REPLY" != "1" ] || { REPLY="PENDING"; return 0; }
      gitf "$task" files; files="$REPLY"
      gitf "$task" count
      if [ "${REPLY:-0}" -ge 1 ] && [ -n "$files" ]; then REPLY="PASS"; else REPLY="PENDING"; fi ;;
    documentation)
      gitf "$task" files; files="$REPLY"
      if [[ $'\n'"$files" == *$'\n'docs/* || $'\n'"$files"$'\n' == *$'\n'README.md$'\n'* ]]; then REPLY="PASS"; return 0; fi
      report_status "$task" documentation-engineer
      if [ "$REPLY" = "APROBADO" ]; then REPLY="PASS"; return 0; fi
      tf "$task" risk
      if [ "$REPLY" = "R1" ]; then
        report_status "$task" code-reviewer
        if [ "$REPLY" = "APROBADO" ] && [ "$RPT_nodoc" -eq 1 ]; then REPLY="PASS"; return 0; fi
      fi
      REPLY="PENDING" ;;
    *)
      is_runnable_criterion "$crit" || { REPLY="N/A"; return 0; }
      # Una exención aprobada por el usuario vale también con el comando configurado
      # (p. ej. un equipo sin Docker); la evidencia real puede registrarse después.
      if exempted "$task" "$crit"; then REPLY="EXEMPT"; return 0; fi
      cfg "commands.${crit}"
      if [ -z "$REPLY" ]; then REPLY="NOT_CONFIGURED"; return 0; fi
      ev_read "${EVIDENCE_DIR}/${task}/${crit}.json" || { REPLY="PENDING"; return 0; }
      if [ "$EV_status" != "PASS" ] && [ "$EV_status" != "FAIL" ]; then REPLY="PENDING"; return 0; fi
      if task_uses_branch "$task"; then
        gitf "$task" head; head="$REPLY"
        gitf "$task" dirty
        if [ "$EV_commit" != "$head" ] || [ "$EV_dirty" = "true" ] || [ "$REPLY" = "1" ]; then REPLY="STALE"; return 0; fi
      fi
      REPLY="$EV_status" ;;
  esac
}

crit_ok() { case "$1" in PASS|EXEMPT|N/A) return 0 ;; esac; return 1; }

# required_criteria <TASK>  → array REQ_CRIT
required_criteria() {
  local risk kind
  tf "$1" risk; risk="$REPLY"; task_kind "$1"; kind="$REPLY"
  cfg "risk_policy.${risk}.${kind}.criteria"
  REQ_CRIT=()
  local c; while IFS= read -r c; do [ -n "$c" ] && REQ_CRIT+=("$c"); done <<< "$REPLY"
}

# required_reports <TASK>  → array REQ_REPORTS (política de riesgo + specialists, sin el dueño, sin repetidos)
required_reports() {
  local risk kind owner list a seen=$'\n'
  tf "$1" risk; risk="$REPLY"; task_kind "$1"; kind="$REPLY"; tf "$1" owner; owner="$REPLY"
  cfg "risk_policy.${risk}.${kind}.reports"; list="$REPLY"
  tf "$1" specialists; list+=$'\n'"${REPLY//,/$'\n'}"
  REQ_REPORTS=()
  while IFS= read -r a; do
    trim_r "$a"; a="$REPLY"
    [ -n "$a" ] && [ "$a" != "$owner" ] || continue
    [[ "$seen" == *$'\n'"$a"$'\n'* ]] && continue
    seen+="$a"$'\n'; REQ_REPORTS+=("$a")
  done <<< "$list"
}

open_blocking_issues() {   # → REPLY (líneas)
  local f="${PM_DIR}/KNOWN_ISSUES.md" line out=""
  REPLY=""
  [ -f "$f" ] || return 0
  while IFS= read -r line; do
    if [[ "$line" =~ ^##\ ISSUE-[0-9]+\ \[(BLOCKER|MAJOR)\]\ \[OPEN\] ]] && [[ "$line" == *"($1)"* ]]; then out+="${line#\#\# }"$'\n'; fi
  done < "$f"
  REPLY="${out%$'\n'}"
}

# gate_implemented <TASK>  → imprime una línea por requisito; código 0 si todo pasa
gate_implemented() {
  local task="$1" ok=0 c kind owner crits=()
  task_kind "$task"; kind="$REPLY"; tf "$task" owner; owner="$REPLY"
  case "$kind" in
    code) crits=(implementation build test_unit) ;;
    docs) crits=(implementation) ;;
  esac
  for c in "${crits[@]}"; do
    crit_status "$task" "$c"
    printf 'criterio %-22s %s\n' "$c" "$REPLY"
    crit_ok "$REPLY" || ok=1
  done
  if [ "$kind" = "analysis" ]; then
    latest_report "$task" "$owner"
    if [ -n "$REPLY" ]; then printf 'informe  %-22s PRESENTE\n' "$owner"
    else printf 'informe  %-22s MISSING (el dueño aún no entregó su informe)\n' "$owner"; ok=1; fi
  fi
  return $ok
}

# gate_verified <TASK>
gate_verified() {
  local task="$1" ok=0 c a risk
  tf "$task" risk; risk="$REPLY"
  required_criteria "$task"
  for c in "${REQ_CRIT[@]}"; do
    crit_status "$task" "$c"
    printf 'criterio %-22s %s\n' "$c" "$REPLY"
    crit_ok "$REPLY" || ok=1
  done
  required_reports "$task"
  for a in "${REQ_REPORTS[@]}"; do
    report_status "$task" "$a"
    printf 'informe  %-22s %s\n' "$a" "$REPLY"
    [ "$REPLY" = "APROBADO" ] || ok=1
  done
  if [ ${#REQ_REPORTS[@]} -eq 0 ]; then
    printf 'informe  %-22s FALTA: asigna al menos un especialista distinto del dueño (campo specialists)\n' "(independiente)"
    ok=1
  fi
  open_blocking_issues "$task"
  if [ -n "$REPLY" ]; then printf 'issues BLOCKER/MAJOR abiertos:\n%s\n' "$REPLY"; ok=1; fi
  if [ "$risk" = "R3" ]; then
    if has_approval "${task}:verify"; then printf 'aprobación del usuario        PASS\n'
    else printf 'aprobación del usuario        PENDING → bash scripts/approve.sh %s:verify "<motivo>"\n' "$task"; ok=1; fi
  fi
  return $ok
}

# --- TEST_REPORT.md ---------------------------------------------------------------------
write_test_report() {
  local out="${PM_DIR}/TEST_REPORT.md" tmp t st c any integrated
  tmp="$(mktemp)"
  {
    printf '# Test Report\n\n'
    printf '> Generado por los scripts de la fábrica el %(%Y-%m-%d %H:%M)T. No editar a mano.\n' -1
    printf '> Fuente: `project-management/evidence/`. Estados: PASS · FAIL · PENDING · STALE · NOT_CONFIGURED · EXEMPT · N/A\n\n'
    printf '## Comandos configurados\n\n| Criterio | Comando |\n|---|---|\n'
    for c in $RUNNABLE_CRITERIA; do
      cfg "commands.${c}"
      printf '| %s | %s |\n' "$c" "${REPLY:-_(no configurado)_}"
    done
    printf '\n## Tareas activas y verificadas sin integrar\n\n'
    printf '| Tarea | Estado | Riesgo | Implementación | Build | Unitarias | Integración | Lint | Seguridad | Documentación |\n'
    printf '|---|---|---|---|---|---|---|---|---|---|\n'
    any=0
    for t in "${ALL_TASKS[@]}"; do
      tf "$t" status; st="$REPLY"; tf "$t" integrated; integrated="$REPLY"
      case "$st" in
        IN_PROGRESS|IMPLEMENTED|IN_REVIEW|BLOCKED) ;;
        VERIFIED) [ -z "$integrated" ] && task_uses_branch "$t" || continue ;;
        *) continue ;;
      esac
      any=1
      tf "$t" risk
      printf '| %s | %s | %s |' "$t" "$st" "$REPLY"
      for c in $ALL_CRITERIA; do crit_status "$t" "$c"; printf ' %s |' "$REPLY"; done
      printf '\n'
    done
    [ "$any" -eq 1 ] || printf '| — | — | — | — | — | — | — | — | — | — |\n'
    printf '\n## Última ejecución registrada por tarea\n\n'
    any=0
    for t in "${ALL_TASKS[@]}"; do
      [ -d "${EVIDENCE_DIR}/${t}" ] || continue
      for c in $RUNNABLE_CRITERIA; do
        ev_read "${EVIDENCE_DIR}/${t}/${c}.json" || continue
        any=1
        printf -- '- %s · %s · %s · commit `%s` · %s\n' "$t" "$c" "$EV_status" "${EV_commit:0:8}" "$EV_date"
      done
    done
    [ "$any" -eq 1 ] || printf '_Sin ejecuciones registradas._\n'
  } > "$tmp"
  mv "$tmp" "$out"
}
