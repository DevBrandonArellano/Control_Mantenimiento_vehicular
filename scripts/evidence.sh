#!/usr/bin/env bash
# =============================================================================
# AI Factory — evidence.sh
# Ejecuta los comandos del stack y guarda evidencia verificable por tarea.
# Único escritor de project-management/evidence/ (junto con state.sh, de TEST_REPORT.md).
#
# Uso:
#   bash scripts/evidence.sh run <TASK-ID> <criterio>   criterio: build|test_unit|test_integration|lint|security_scan|all
#   bash scripts/evidence.sh implementation <TASK-ID>   registra commits y archivos de la rama
#   bash scripts/evidence.sh status <TASK-ID>           estado de cada criterio e informe
#   bash scripts/evidence.sh report                     regenera TEST_REPORT.md
# Cualquier agente puede ejecutarlo: el resultado lo decide el comando, no el agente.
# La evidencia se ata al commit: haz commit ANTES de ejecutar; si no, queda STALE.
# =============================================================================
set -uo pipefail
_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${_here}/lib/common.sh"
# shellcheck source=lib/evidence-lib.sh
source "${_here}/lib/evidence-lib.sh"
tasks_preload
git_preload

usage() { sed -n '2,14p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }

write_evidence_json() {
  local task="$1" crit="$2" status="$3" code="$4" cmd="$5" commit="$6" dirty="$7" wd="$8" e_cmd e_wd
  json_escape "$cmd"; e_cmd="$REPLY"; json_escape "$wd"; e_wd="$REPLY"
  mkdir -p "${EVIDENCE_DIR}/${task}"
  printf '{\n  "task": "%s",\n  "criterion": "%s",\n  "status": "%s",\n  "exit_code": %s,\n  "command": "%s",\n  "commit": "%s",\n  "dirty": %s,\n  "workdir": "%s",\n  "date": "%(%Y-%m-%d %H:%M)T"\n}\n' \
    "$task" "$crit" "$status" "$code" "$e_cmd" "$commit" "$dirty" "$e_wd" -1 \
    > "${EVIDENCE_DIR}/${task}/${crit}.json"
}

run_criterion() {
  local task="$1" crit="$2" cmd wd commit dirty code status log
  is_runnable_criterion "$crit" || die "Criterio desconocido: $crit"
  cfg "commands.${crit}"; cmd="$REPLY"
  task_workdir "$task"; wd="$REPLY"
  gitf "$task" head; commit="$REPLY"
  gitf "$task" dirty; if [ "$REPLY" = "1" ]; then dirty=true; else dirty=false; fi
  mkdir -p "${EVIDENCE_DIR}/${task}"
  log="${EVIDENCE_DIR}/${task}/${crit}.log"
  if [ -z "$cmd" ]; then
    printf 'Comando "%s" no configurado en factory.config.json\n' "$crit" > "$log"
    write_evidence_json "$task" "$crit" "NOT_CONFIGURED" 0 "" "$commit" "$dirty" "$wd"
    printf '%-18s NOT_CONFIGURED\n' "$crit"
    return 0
  fi
  printf '# %s — %s\n# cwd: %s\n# commit: %s (dirty=%s)\n# fecha: %(%Y-%m-%d %H:%M)T\n# comando: %s\n\n' \
    "$task" "$crit" "$wd" "${commit:-n/a}" "$dirty" -1 "$cmd" > "$log"
  ( cd "$wd" && bash -c "$cmd" ) >> "$log" 2>&1
  code=$?
  if [ "$code" -eq 0 ]; then status=PASS; else status=FAIL; fi
  printf '\n# exit_code: %s\n' "$code" >> "$log"
  write_evidence_json "$task" "$crit" "$status" "$code" "$cmd" "$commit" "$dirty" "$wd"
  if [ "$dirty" = true ]; then
    printf '%-18s %s  (AVISO: hay cambios sin commit; esta evidencia queda STALE. Haz commit y repite.)\n' "$crit" "$status"
  else
    printf '%-18s %s\n' "$crit" "$status"
  fi
  if [ "$status" = FAIL ]; then printf '  últimas líneas de %s:\n' "$log"; tail -n 15 "$log" | sed 's/^/    /'; fi
  return 0
}

record_implementation() {
  local task="$1" br main head files commits
  tf "$task" branch; br="$REPLY"; main_branch; main="$REPLY"
  [ -n "$br" ] || die "$task no tiene rama (¿se inició con state.sh start?)"
  mkdir -p "${EVIDENCE_DIR}/${task}"
  gitf "$task" files; files="$REPLY"; gitf "$task" head; head="$REPLY"
  commits="$(git -C "$FACTORY_ROOT" log --format='%h %s' "${main}..${br}" 2>/dev/null)"
  {
    printf '# %s — implementación\n# rama: %s  head: %s\n# fecha: %(%Y-%m-%d %H:%M)T\n\n## Commits\n%s\n\n## Archivos cambiados\n%s\n\n## Diffstat\n' \
      "$task" "$br" "$head" -1 "${commits:-(ninguno)}" "${files:-(ninguno)}"
    git -C "$FACTORY_ROOT" diff --stat "${main}...${br}" 2>/dev/null
  } > "${EVIDENCE_DIR}/${task}/implementation.log"
  crit_status "$task" implementation
  printf 'implementation     %s\n' "$REPLY"
}

show_status() {
  local task="$1" c a st risk
  require_task "$task"
  tf "$task" status; st="$REPLY"; tf "$task" risk; risk="$REPLY"; task_kind "$task"
  printf '== %s (%s, %s, kind=%s) ==\n' "$task" "$st" "$risk" "$REPLY"
  for c in $ALL_CRITERIA; do crit_status "$task" "$c"; printf 'criterio %-22s %s\n' "$c" "$REPLY"; done
  required_reports "$task"
  for a in "${REQ_REPORTS[@]}"; do report_status "$task" "$a"; printf 'informe  %-22s %s\n' "$a" "$REPLY"; done
}

cmd="${1:-}"; shift || true
case "$cmd" in
  run)
    [ $# -ge 2 ] || usage
    require_task "$1"
    if [ "$2" = "all" ]; then
      for c in $RUNNABLE_CRITERIA; do run_criterion "$1" "$c"; done
    else
      run_criterion "$1" "$2"
    fi
    write_test_report ;;
  implementation) [ $# -ge 1 ] || usage; require_task "$1"; record_implementation "$1"; write_test_report ;;
  status)         [ $# -ge 1 ] || usage; show_status "$1" ;;
  report)         write_test_report; printf 'TEST_REPORT.md regenerado.\n' ;;
  *) usage ;;
esac
