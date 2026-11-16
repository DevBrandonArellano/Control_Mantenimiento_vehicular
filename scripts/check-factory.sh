#!/usr/bin/env bash
# =============================================================================
# AI Factory — check-factory.sh
# Valida la integridad de la propia fábrica (no el estado del proyecto: eso es
# `state.sh check`). No modifica nada. Código de salida 1 si hay errores.
#
# Uso:  bash scripts/check-factory.sh
# =============================================================================
set -uo pipefail
_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${_here}/lib/common.sh"

errors=0; warnings=0; checks=0
ok()   { checks=$((checks + 1)); }
err()  { printf '  ERROR  %s\n' "$*"; errors=$((errors + 1)); }
wrn()  { printf '  AVISO  %s\n' "$*"; warnings=$((warnings + 1)); }
need() { if [ -e "${FACTORY_ROOT}/$1" ]; then ok; else err "falta $1"; fi; }
section() { printf '\n== %s ==\n' "$*"; }

AGENTS=(project-manager software-architect technical-lead backend-developer frontend-developer database-engineer devops-engineer
        requirements-analyst ux-ui-designer api-architect qa-automation code-reviewer security-engineer performance-engineer
        test-analyst documentation-engineer refactoring-specialist integration-engineer release-manager data-engineer
        accessibility-specialist reliability-engineer)
SKILLS=(session-start session-close project-audit feature-development code-review testing release stack-setup)
RULES=(coding-standards testing-policy security-policy documentation-policy)
HOOKS=(session-start session-close validate-changes guard-paths capture-report)
SCRIPTS=(state evidence approve check-factory new-project)
AGENT_SECTIONS=("## Misión" "## Responsabilidades" "## Entradas" "## Entregables" "## Rutas que puede modificar" "## Lo que NO hace" "## Reglas que lee" "## Informe final" "## Cuándo escalar")
STACK_SECTIONS=("## 1. Estándares de programación" "## 2. Estructura de directorios" "## 3. Patrones arquitectónicos" "## 4. Frameworks de testing" "## 5. Convenciones de nomenclatura" "## 6. Herramientas de análisis estático")

# fmv <archivo> <clave> → REPLY (frontmatter, sin subproceso)
fmv() {
  local line n=0 infm=0; REPLY=""
  while IFS= read -r line; do
    line="${line%$'\r'}"; n=$((n + 1))
    if [ $n -eq 1 ] && [ "$line" = "---" ]; then infm=1; continue; fi
    [ $infm -eq 1 ] || return 0
    [ "$line" = "---" ] && return 0
    if [[ "$line" == "$2:"* ]]; then trim_r "${line#"$2:"}"; REPLY="${REPLY#\"}"; REPLY="${REPLY%\"}"; return 0; fi
  done < "$1"
}
has_line() { local line; while IFS= read -r line; do line="${line%$'\r'}"; [[ "$line" == "$2"* ]] && return 0; done < "$1"; return 1; }

section "Entorno"
if json_tool; then ok; printf '  JSON: %s\n' "$REPLY"; else err "hace falta node o python en el PATH"; fi
command -v git >/dev/null 2>&1 && ok || err "git no está en el PATH"
[ "${BASH_VERSINFO[0]}" -ge 4 ] && ok || err "se necesita bash 4.2 o superior (hay ${BASH_VERSION})"
in_git_repo && ok || wrn "la carpeta no es un repositorio git (state.sh start lo necesita)"

section "Archivos base"
for f in CLAUDE.md FACTORY_VERSION factory.config.json .gitignore .gitattributes .claude/settings.json \
         docs/PROJECT.md docs/ARCHITECTURE.md docs/ROADMAP.md docs/DECISIONS.md docs/API.md docs/api/openapi.yaml \
         docs/AGENT_TEAMS.md docs/templates/stack-rule.md \
         project-management/BACKLOG.md project-management/CHANGELOG.md project-management/KNOWN_ISSUES.md \
         project-management/SESSION_LOG.md project-management/APPROVALS.md project-management/tasks; do need "$f"; done
grep -q '<!-- PRIORITY:START -->' "${PM_DIR}/BACKLOG.md" 2>/dev/null && grep -q '<!-- GENERATED:START -->' "${PM_DIR}/BACKLOG.md" 2>/dev/null && ok || err "BACKLOG.md perdió sus marcadores PRIORITY/GENERATED"
grep -q '^## \[Unreleased\]' "${PM_DIR}/CHANGELOG.md" 2>/dev/null && ok || err "CHANGELOG.md no tiene la sección [Unreleased]"
n=0; while IFS= read -r line; do n=$((n + 1)); done < "${FACTORY_ROOT}/CLAUDE.md"
[ $n -le 200 ] && ok || wrn "CLAUDE.md tiene $n líneas (recomendado: menos de 200)"

section "Configuración (JSON)"
if json_tool; then
  for f in factory.config.json .claude/settings.json; do
    v="$(json_get '@keys' < "${FACTORY_ROOT}/$f")"
    [ -n "$v" ] && ok || err "$f no es JSON válido o está vacío"
  done
  SET_AGENT=""; SET_BYPASS=""; SET_TEAMS=""
  json_fields "$(cat "${FACTORY_ROOT}/.claude/settings.json")" SET_AGENT=agent SET_BYPASS=permissions.disableBypassPermissionsMode SET_TEAMS=env.CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS
  cfg lead_agent; LEAD="$REPLY"
  [ "$SET_AGENT" = "$LEAD" ] && ok || err "settings.json → agent ('$SET_AGENT') no coincide con factory.config.json → lead_agent ('$LEAD')"
  [ "$SET_BYPASS" = "disable" ] && ok || wrn "settings.json no desactiva el modo bypassPermissions (las aprobaciones dependen del diálogo de permisos)"
  if [ "$SET_TEAMS" = "1" ]; then has_approval AGENT_TEAMS && ok || err "Agent Teams está activo sin aprobación registrada (approve.sh AGENT_TEAMS)"; else ok; fi
  for h in "${HOOKS[@]}"; do
    grep -q "hooks/${h}.sh" "${FACTORY_ROOT}/.claude/settings.json" && ok || err "settings.json no registra el hook ${h}.sh"
  done
  CFG_AGENTS="$(json_get 'agents.@keys' < "$CONFIG_FILE")"
  for a in "${AGENTS[@]}"; do in_list "$a" "$CFG_AGENTS" && ok || err "factory.config.json → agents no define '$a'"; done
  while IFS= read -r a; do
    [ -n "$a" ] || continue
    [ -f "${FACTORY_ROOT}/.claude/agents/${a}.md" ] && ok || err "factory.config.json define el agente '$a' pero no existe .claude/agents/${a}.md"
  done <<< "$CFG_AGENTS"
  for r in R1 R2 R3; do for k in code docs analysis; do
    cfg "risk_policy.${r}.${k}.reports"
    while IFS= read -r a; do
      [ -n "$a" ] || continue
      [ -f "${FACTORY_ROOT}/.claude/agents/${a}.md" ] && ok || err "risk_policy.${r}.${k}.reports nombra un agente inexistente: $a"
    done <<< "$REPLY"
  done; done
  cfg template_mode; TEMPLATE="$REPLY"
  if [ "$TEMPLATE" = "true" ]; then
    printf '  (modo plantilla: los comandos del stack se configuran en cada proyecto con /stack-setup)\n'
    n=0; for f in "${TASKS_DIR}"/TASK-*.md; do [ -f "$f" ] && n=$((n + 1)); done
    [ $n -eq 0 ] && ok || err "la plantilla contiene $n tareas: la plantilla debe estar en blanco"
  else
    for c in build test_unit test_integration lint security_scan; do
      cfg "commands.${c}"
      [ -n "$REPLY" ] && ok || wrn "comando '${c}' sin configurar (ese criterio queda NOT_CONFIGURED)"
    done
  fi
fi

section "Agentes (22)"
count=0
for f in "${FACTORY_ROOT}/.claude/agents"/*.md; do [ -f "$f" ] && count=$((count + 1)); done
[ $count -eq ${#AGENTS[@]} ] && ok || err "hay $count archivos en .claude/agents; se esperaban ${#AGENTS[@]}"
for a in "${AGENTS[@]}"; do
  f="${FACTORY_ROOT}/.claude/agents/${a}.md"
  [ -f "$f" ] || { err "falta el agente $a"; continue; }
  fmv "$f" name;        [ "$REPLY" = "$a" ] && ok || err "$a: 'name' del frontmatter es '$REPLY'"
  fmv "$f" description; [ -n "$REPLY" ] && ok || err "$a: falta 'description'"
  fmv "$f" model;       case "$REPLY" in opus|sonnet|haiku|fable|inherit) ok ;; *) err "$a: 'model' debe ser un alias (opus, sonnet, haiku, fable, inherit), no '$REPLY'" ;; esac
  fmv "$f" tools; TOOLS="$REPLY"
  [ -n "$TOOLS" ] && ok || err "$a: falta 'tools' (heredaría todas las herramientas)"
  for s in "${AGENT_SECTIONS[@]}"; do has_line "$f" "$s" && ok || err "$a: falta la sección '$s'"; done
  if [ "$a" = "$LEAD" ]; then
    for other in "${AGENTS[@]}"; do
      [ "$other" = "$a" ] && continue
      [[ "$TOOLS" == *"$other"* ]] && ok || err "technical-lead no puede lanzar a '$other' (falta en Agent(...))"
    done
  else
    [[ "$TOOLS" != *Agent* ]] && ok || err "$a: no debe tener la herramienta Agent (solo technical-lead lanza agentes)"
    if json_tool; then
      W="$(json_get "agents.${a}.write" < "$CONFIG_FILE")"; K="$(json_get "agents.${a}.ask" < "$CONFIG_FILE")"
      if [ -z "$W" ] && [ -z "$K" ]; then
        [[ ", ${TOOLS}," != *", Edit,"* && ", ${TOOLS}," != *", Write,"* ]] && ok || err "$a es de solo lectura en factory.config.json pero tiene Edit/Write en 'tools'"
      fi
    fi
  fi
done

section "Skills (8)"
for s in "${SKILLS[@]}"; do
  f="${FACTORY_ROOT}/.claude/skills/${s}/SKILL.md"
  [ -f "$f" ] || { err "falta el skill $s"; continue; }
  fmv "$f" name;        [ "$REPLY" = "$s" ] && ok || err "skill $s: 'name' es '$REPLY'"
  fmv "$f" description; [ -n "$REPLY" ] && ok || err "skill $s: falta 'description'"
done

section "Reglas"
for r in "${RULES[@]}"; do need ".claude/rules/${r}.md"; done
# Cada principio general vive en un solo archivo.
check_principle() {   # check_principle <texto del encabezado> <archivo esperado>
  local r hits=""
  for r in "${RULES[@]}"; do
    grep -qiE "^#+ .*$1" "${FACTORY_ROOT}/.claude/rules/${r}.md" 2>/dev/null && hits+="${r} "
  done
  if [ "$hits" = "$2 " ]; then ok; else err "el principio '$1' debe estar solo en ${2}.md (encontrado en: ${hits:-ninguno})"; fi
}
check_principle "Clean Code" coding-standards
check_principle "SOLID" coding-standards
check_principle "DRY y KISS" coding-standards
check_principle "Separation of Concerns" coding-standards
check_principle "Manejo de errores" coding-standards
check_principle "Seguridad por diseño" security-policy
check_principle "Testing automatizado" testing-policy
check_principle "Documentación técnica" documentation-policy
stack_count=0
for f in "${FACTORY_ROOT}/.claude/rules/stack"/*.md; do
  [ -f "$f" ] || continue
  stack_count=$((stack_count + 1)); b="${f##*/}"
  for s in "${STACK_SECTIONS[@]}"; do has_line "$f" "$s" && ok || err "regla de stack ${b}: falta la sección '$s'"; done
  has_line "$f" "paths:" && ok || wrn "regla de stack ${b}: sin 'paths:' en el frontmatter (se cargará siempre, no solo en su área)"
done
if has_approval "ADR-001"; then
  [ $stack_count -gt 0 ] && ok || err "ADR-001 está aprobado pero no hay reglas en .claude/rules/stack/"
else
  [ $stack_count -eq 0 ] && ok || wrn "hay reglas de stack sin ADR-001 aprobado"
  printf '  (stack sin definir: ejecuta /stack-setup cuando docs/PROJECT.md tenga la sección Stack)\n'
fi

section "Hooks y scripts"
for h in "${HOOKS[@]}"; do
  f="${FACTORY_ROOT}/.claude/hooks/${h}.sh"
  [ -f "$f" ] || { err "falta el hook ${h}.sh"; continue; }
  bash -n "$f" 2>/dev/null && ok || err "hook ${h}.sh tiene errores de sintaxis"
  grep -q $'\r' "$f" && err "hook ${h}.sh tiene finales de línea CRLF (debe ser LF)" || ok
done
for s in "${SCRIPTS[@]}" lib/common lib/evidence-lib; do
  f="${FACTORY_ROOT}/scripts/${s}.sh"
  [ -f "$f" ] || { err "falta scripts/${s}.sh"; continue; }
  bash -n "$f" 2>/dev/null && ok || err "scripts/${s}.sh tiene errores de sintaxis"
  grep -q $'\r' "$f" && err "scripts/${s}.sh tiene finales de línea CRLF (debe ser LF)" || ok
done

printf '\nRESULTADO: %d comprobaciones correctas · %d errores · %d avisos\n' "$checks" "$errors" "$warnings"
[ $errors -eq 0 ]
