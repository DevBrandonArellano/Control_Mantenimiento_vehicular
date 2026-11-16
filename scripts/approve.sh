#!/usr/bin/env bash
# =============================================================================
# AI Factory — approve.sh
# Registra una aprobación TUYA en project-management/APPROVALS.md (libro de
# solo-añadir). El hook guard-paths.sh obliga a que cada ejecución pase por el
# diálogo de permisos de Claude Code: aceptar ese diálogo ES la aprobación.
# Los subagentes no pueden ejecutarlo.
#
# Uso:  bash scripts/approve.sh <SUJETO> "<motivo>"
# Sujetos válidos:
#   ADR-NNN                     acepta un ADR (lo pasa de PROPOSED a ACCEPTED)
#   TASK-NNN:verify             autoriza VERIFIED de una tarea R3
#   TASK-NNN:risk-downgrade     autoriza bajar el nivel de riesgo
#   TASK-NNN:exempt:<criterio>  exime un criterio de evidencia en una tarea
#   *:exempt:<criterio>         exime un criterio en todo el proyecto
#   AGENT_TEAMS                 autoriza activar Agent Teams
#   CHANGE:<slug>               otra decisión de §10 (dependencia, alcance, migración destructiva...)
# =============================================================================
set -uo pipefail
# shellcheck source=lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

subject="${1:-}"; note="${2:-}"
[ -n "$subject" ] && [ -n "$note" ] || { sed -n '2,19p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }

case "$subject" in
  ADR-[0-9][0-9][0-9]) ;;
  TASK-[0-9][0-9][0-9]:verify|TASK-[0-9][0-9][0-9]:risk-downgrade) ;;
  TASK-[0-9][0-9][0-9]:exempt:*|'*:exempt:'*)
    crit="${subject##*:}"
    case " build test_unit test_integration lint security_scan " in *" $crit "*) ;; *) die "Criterio no eximible: $crit" ;; esac ;;
  AGENT_TEAMS|CHANGE:*) ;;
  *) die "Sujeto inválido: $subject" ;;
esac

case "$subject" in TASK-*) require_task "${subject%%:*}" ;; esac

if has_approval "$subject"; then printf '%s ya estaba aprobado.\n' "$subject"; exit 0; fi

# Para un ADR: debe existir y estar PROPOSED.
if [ "${subject#ADR-}" != "$subject" ]; then
  adr_file="$DECISIONS_FILE"
  [ -f "${FACTORY_ROOT}/docs/decisions/${subject}.md" ] && adr_file="${FACTORY_ROOT}/docs/decisions/${subject}.md"
  grep -qE "^## ${subject}[: ]" "$adr_file" || die "${subject} no existe en $(basename "$adr_file")"
  tmp="$(mktemp)"
  awk -v id="$subject" -v d="$(today)" '
    $0 ~ "^## " id "[: ]" { f=1; print; next }
    /^## / { f=0 }
    f && /^- Estado:/ { if ($0 ~ /PROPOSED/) { print "- Estado: ACCEPTED (" d ")"; changed=1; next } }
    { print }
    END { if (!changed) exit 3 }' "$adr_file" > "$tmp"
  rc=$?
  if [ $rc -eq 3 ]; then rm -f "$tmp"; die "${subject} no está en estado PROPOSED"; fi
  mv "$tmp" "$adr_file"
fi

if [ ! -f "$APPROVALS_FILE" ]; then
  printf '# Approvals\n\n> Libro de aprobaciones del usuario. Solo lo escribe `scripts/approve.sh`.\n\n| Fecha | Sujeto | Motivo |\n|---|---|---|\n' > "$APPROVALS_FILE"
fi
clean_note="${note//|/\/}"
printf '| %s | %s | %s |\n' "$(now)" "$subject" "$clean_note" >> "$APPROVALS_FILE"
printf 'Aprobado: %s\n' "$subject"
