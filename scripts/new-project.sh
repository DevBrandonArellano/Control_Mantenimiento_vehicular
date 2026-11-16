#!/usr/bin/env bash
# =============================================================================
# AI Factory — new-project.sh
# Crea un proyecto nuevo a partir de esta plantilla.
#
# Uso:  bash scripts/new-project.sh <carpeta-destino> ["Nombre del proyecto"] [--no-git]
#
# Copia la fábrica (agentes, skills, reglas, hooks, scripts, plantillas de docs y de
# gestión) con el estado en blanco: sin tareas, evidencia, informes, aprobaciones ni
# reglas de stack. Inicializa git con la rama main y un primer commit (salvo --no-git).
# No sobrescribe: si el destino ya contiene una fábrica, se detiene.
# =============================================================================
set -uo pipefail
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

DEST=""; NAME=""; GIT=1
for arg in "$@"; do
  case "$arg" in
    --no-git) GIT=0 ;;
    -h|--help) sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) if [ -z "$DEST" ]; then DEST="$arg"; elif [ -z "$NAME" ]; then NAME="$arg"; else die "Argumento inesperado: $arg"; fi ;;
  esac
done
[ -n "$DEST" ] || { sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }

mkdir -p "$DEST" || die "No se pudo crear $DEST"
DEST="$(cd "$DEST" && pwd)"
[ "$DEST" != "$SRC" ] || die "El destino no puede ser la propia plantilla"
case "$DEST/" in "$SRC"/*) die "El destino no puede estar dentro de la plantilla" ;; esac
for f in .claude CLAUDE.md factory.config.json scripts/state.sh project-management; do
  [ ! -e "$DEST/$f" ] || die "El destino ya contiene '$f'. No se sobrescribe un proyecto existente."
done
NAME="${NAME:-$(basename "$DEST")}"

# --- Copia de la fábrica -------------------------------------------------------------
mkdir -p "$DEST/.claude" "$DEST/scripts" "$DEST/docs" "$DEST/project-management" "$DEST/src" "$DEST/tests"
cp -R "$SRC/.claude/agents" "$SRC/.claude/skills" "$SRC/.claude/hooks" "$DEST/.claude/"
mkdir -p "$DEST/.claude/rules/stack"
cp "$SRC"/.claude/rules/*.md "$DEST/.claude/rules/"
: > "$DEST/.claude/rules/stack/.gitkeep"
cp "$SRC/.claude/settings.json" "$DEST/.claude/settings.json"
cp -R "$SRC/scripts/." "$DEST/scripts/"
cp "$SRC/CLAUDE.md" "$SRC/FACTORY_VERSION" "$DEST/"
# El proyecto no es la plantilla: desactiva el modo plantilla en su configuración.
sed 's/"template_mode":[[:space:]]*true/"template_mode": false/' "$SRC/factory.config.json" > "$DEST/factory.config.json"
for f in .gitignore .gitattributes; do [ -e "$DEST/$f" ] || cp "$SRC/$f" "$DEST/$f"; done

# --- Documentación: plantillas en blanco -----------------------------------------------
mkdir -p "$DEST/docs/api" "$DEST/docs/ux" "$DEST/docs/database" "$DEST/docs/templates"
for f in PROJECT.md ARCHITECTURE.md ROADMAP.md DECISIONS.md API.md AGENT_TEAMS.md FACTORY.md api/openapi.yaml templates/stack-rule.md; do
  cp "$SRC/docs/$f" "$DEST/docs/$f"
done
: > "$DEST/docs/ux/.gitkeep"; : > "$DEST/docs/database/.gitkeep"
: > "$DEST/src/.gitkeep";     : > "$DEST/tests/.gitkeep"

# --- Gestión: estado en blanco ------------------------------------------------------------
mkdir -p "$DEST/project-management/tasks" "$DEST/project-management/evidence" "$DEST/project-management/reports"
: > "$DEST/project-management/tasks/.gitkeep"; : > "$DEST/project-management/evidence/.gitkeep"; : > "$DEST/project-management/reports/.gitkeep"
# Cabeceras de las plantillas (todo lo anterior a la primera entrada real).
head_until() { awk -v stop="$2" '$0 ~ stop {exit} {print}' "$1"; }
head_until "$SRC/project-management/KNOWN_ISSUES.md" '^## ISSUE-'   > "$DEST/project-management/KNOWN_ISSUES.md"
head_until "$SRC/project-management/SESSION_LOG.md"  '^## SESSION ' > "$DEST/project-management/SESSION_LOG.md"
head_until "$SRC/project-management/CHANGELOG.md"    '^## \\['       > "$DEST/project-management/CHANGELOG.md"
printf '## [Unreleased]\n' >> "$DEST/project-management/CHANGELOG.md"
printf '# Approvals\n\n> Libro de aprobaciones del usuario. Solo lo escribe `scripts/approve.sh`, y cada ejecución pasa por el diálogo de permisos de Claude Code: aceptar ese diálogo es la aprobación. No se edita ni se borra.\n\n| Fecha | Sujeto | Motivo |\n|---|---|---|\n' > "$DEST/project-management/APPROVALS.md"
awk '
  /<!-- PRIORITY:START -->/  { print; skip=1; next }
  /<!-- PRIORITY:END -->/    { skip=0 }
  /<!-- GENERATED:START -->/ { print; skip=1; next }
  /<!-- GENERATED:END -->/   { skip=0 }
  !skip { print }' "$SRC/project-management/BACKLOG.md" > "$DEST/project-management/BACKLOG.md"

# --- README y nombre del proyecto ---------------------------------------------------------
if [ ! -e "$DEST/README.md" ]; then
  cat > "$DEST/README.md" <<EOF
# ${NAME}

_(Descripción del proyecto: la mantiene documentation-engineer a partir de \`docs/PROJECT.md\`.)_

## Cómo se trabaja en este repositorio
Este proyecto se desarrolla con la **AI Factory**: un equipo de 22 agentes de Claude Code con estado basado en evidencia. Abre Claude Code en esta carpeta y sigue \`docs/FACTORY.md\`.
EOF
fi
tmp="$(mktemp)"
awk -v n="$NAME" 'f==0 && /^_\(nombre del producto\)_$/ { print n; f=1; next } { print }' "$DEST/docs/PROJECT.md" > "$tmp" && mv "$tmp" "$DEST/docs/PROJECT.md"

# --- Git ----------------------------------------------------------------------------------
if [ $GIT -eq 1 ]; then
  if ! git -C "$DEST" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$DEST" init -q -b main || die "git init falló"
  fi
  git -C "$DEST" add -A >/dev/null 2>&1
  if git -C "$DEST" commit -q -m "chore: init AI Factory $(cat "$SRC/FACTORY_VERSION")" 2>/dev/null; then
    printf 'Repositorio git inicializado (rama %s) con el primer commit.\n' "$(git -C "$DEST" rev-parse --abbrev-ref HEAD)"
  else
    printf 'AVISO: no se pudo crear el primer commit (¿falta user.name / user.email en git?). Hazlo a mano:\n  git -C "%s" add -A && git -C "%s" commit -m "chore: init AI Factory"\n' "$DEST" "$DEST"
  fi
fi

# --- Estado inicial y verificación ----------------------------------------------------------
bash "$DEST/scripts/state.sh" render >/dev/null 2>&1 || printf 'AVISO: state.sh render falló en el destino.\n'
if [ $GIT -eq 1 ]; then
  git -C "$DEST" add -A >/dev/null 2>&1 && git -C "$DEST" commit -q -m "chore(pm): estado inicial" 2>/dev/null || true
fi
printf '\nProyecto "%s" creado en:\n  %s\n\n' "$NAME" "$DEST"
bash "$DEST/scripts/check-factory.sh" | tail -n 1
cat <<EOF

Siguientes pasos:
  1. Rellena docs/PROJECT.md (visión, alcance y la sección Stack).
  2. Abre Claude Code en esa carpeta:  cd "$DEST" && claude
     La sesión arranca como technical-lead y presenta el informe de continuidad.
  3. Pide:  /stack-setup      (reglas del stack + ADR-001 para tu aprobación)
  4. Describe lo que quieres construir. La guía completa está en docs/FACTORY.md.
EOF
