#!/usr/bin/env bash
# =============================================================================
# AI Factory — librería común para scripts/ y .claude/hooks/
# Se carga con:  source "<raíz>/scripts/lib/common.sh"
#
# Rendimiento: en Git Bash (Windows) cada subproceso cuesta ~30 ms y cada
# arranque de node/python ~100-160 ms. Por eso:
#   - la configuración se lee UNA vez (cfg_preload) a un array en memoria;
#   - el frontmatter de todas las tareas se lee con UN awk (tasks_preload);
#   - los accesos en bucles devuelven el valor en $REPLY, sin $(...).
# Convención: las funciones "→ REPLY" dejan el resultado en la variable REPLY.
# =============================================================================

_factory_lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FACTORY_ROOT="$(cd "${_factory_lib_dir}/../.." && pwd)"
PM_DIR="${FACTORY_ROOT}/project-management"
TASKS_DIR="${PM_DIR}/tasks"
EVIDENCE_DIR="${PM_DIR}/evidence"
REPORTS_DIR="${PM_DIR}/reports"
CONFIG_FILE="${FACTORY_ROOT}/factory.config.json"
APPROVALS_FILE="${PM_DIR}/APPROVALS.md"
DECISIONS_FILE="${FACTORY_ROOT}/docs/DECISIONS.md"
ROADMAP_FILE="${FACTORY_ROOT}/docs/ROADMAP.md"

FACTORY_STATES="PLANNED IN_PROGRESS IMPLEMENTED IN_REVIEW VERIFIED BLOCKED"

# --- Utilidades generales (sin subprocesos) --------------------------------------
die()   { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
warn()  { printf 'AVISO: %s\n' "$*" >&2; }
today() { printf '%(%Y-%m-%d)T' -1; }
now()   { printf '%(%Y-%m-%d %H:%M)T' -1; }
epoch() { printf '%(%s)T' -1; }
trim_r() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; s="${s%"${s##*[![:space:]]}"}"; REPLY="$s"; }

# norm_path <ruta>  → REPLY: POSIX, absoluta si lo era, sin "." ni ".." ni "//".
# Convierte "D:\a\b" y "D:/a/b" en "/d/a/b". Resolver ".." es obligatorio: sin ello
# "src/backend/../../.claude/x" pasaría por una ruta de backend.
norm_path() {
  local p="$1" lead="" seg joined=""
  local -a segs=() out=()
  p="${p//\\//}"
  if [[ "$p" =~ ^([A-Za-z]):(/.*)?$ ]]; then p="/${BASH_REMATCH[1],,}${BASH_REMATCH[2]}"; fi
  [[ "$p" == /* ]] && lead="/"
  IFS='/' read -r -a segs <<< "$p"      # read no expande comodines
  for seg in "${segs[@]}"; do
    case "$seg" in
      ''|.) ;;
      ..) [ ${#out[@]} -gt 0 ] && out=("${out[@]:0:${#out[@]}-1}") ;;
      *) out+=("$seg") ;;
    esac
  done
  for seg in "${out[@]}"; do joined+="/${seg}"; done
  REPLY="${lead}${joined#/}"
}

# rel_to_root <ruta absoluta>  → REPLY: ruta relativa a la raíz. Devuelve 1 si está fuera.
rel_to_root() {
  local abs root
  norm_path "$1"; abs="$REPLY"
  norm_path "$FACTORY_ROOT"; root="$REPLY"
  if [ "${abs,,}" = "${root,,}" ]; then REPLY=""; return 0; fi
  local prefix="${abs:0:$(( ${#root} + 1 ))}"
  if [ "${prefix,,}" = "${root,,}/" ]; then REPLY="${abs:$(( ${#root} + 1 ))}"; return 0; fi
  REPLY=""; return 1
}

# --- JSON (node o python; sin jq) -------------------------------------------------
_JSON_TOOL=""
json_tool() {   # → REPLY
  if [ -z "$_JSON_TOOL" ]; then
    local c
    for c in node python3 python py; do
      if command -v "$c" >/dev/null 2>&1; then
        if [ "$c" = node ] || "$c" -c "import json" >/dev/null 2>&1; then _JSON_TOOL="$c"; break; fi
      fi
    done
  fi
  REPLY="$_JSON_TOOL"
  [ -n "$_JSON_TOOL" ]
}

# json_multi <ruta1> <ruta2> ...   (JSON por stdin, UTF-8)
# Imprime cada valor seguido de un byte NUL, en UNA invocación del intérprete.
#   a.b.c        valor (listas: un elemento por línea; ausente: vacío)
#   a.@keys      claves del objeto a, una por línea
#   a.@entries   para un objeto de listas: "clave<TAB>elemento" por línea
json_multi() {
  json_tool || die "Hace falta node o python para leer JSON."
  if [ "$_JSON_TOOL" = node ]; then
    node -e '
      const chunks=[];process.stdin.on("data",d=>chunks.push(d)).on("end",()=>{
        let root; try{root=JSON.parse(Buffer.concat(chunks).toString("utf8")||"{}")}catch(e){root={}}
        const isObj=v=>v&&typeof v==="object"&&!Array.isArray(v);
        const str=x=>typeof x==="string"?x:JSON.stringify(x);
        const out=[];
        for(const path of process.argv.slice(1)){
          const parts=path.split("."); const last=parts[parts.length-1];
          const special=(last==="@keys"||last==="@entries");
          let v=root;
          for(const k of (special?parts.slice(0,-1):parts)){v=isObj(v)?v[k]:undefined}
          if(last==="@keys")v=isObj(v)?Object.keys(v):undefined;
          else if(last==="@entries"){
            if(isObj(v)){const l=[];for(const [k,val] of Object.entries(v)){for(const it of (Array.isArray(val)?val:[val]))l.push(k+"\t"+str(it))}v=l}
            else v=undefined;
          }
          if(v===undefined||v===null)v="";
          else if(Array.isArray(v))v=v.map(str).join("\n");
          else if(typeof v==="object")v=JSON.stringify(v);
          out.push(String(v));
        }
        process.stdout.write(Buffer.from(out.join("\0")+"\0","utf8"));
      })' "$@"
  else
    "$_JSON_TOOL" -c '
import json,sys
try: root=json.loads(sys.stdin.buffer.read().decode("utf-8","replace") or "{}")
except Exception: root={}
def s(x): return x if isinstance(x,str) else json.dumps(x,ensure_ascii=False)
out=[]
for path in sys.argv[1:]:
    parts=path.split("."); last=parts[-1]; special=last in ("@keys","@entries")
    v=root
    for k in (parts[:-1] if special else parts):
        v = v.get(k) if isinstance(v,dict) else None
    if last=="@keys": v = list(v.keys()) if isinstance(v,dict) else None
    elif last=="@entries":
        if isinstance(v,dict):
            l=[]
            for k,val in v.items():
                for it in (val if isinstance(val,list) else [val]): l.append(k+"\t"+s(it))
            v=l
        else: v=None
    if v is None: v=""
    elif isinstance(v,bool): v="true" if v else "false"
    elif isinstance(v,list): v="\n".join(s(x) for x in v)
    elif isinstance(v,dict): v=json.dumps(v,ensure_ascii=False)
    out.append(str(v))
sys.stdout.buffer.write(("\0".join(out)+"\0").encode("utf-8"))' "$@"
  fi
}

# json_get <ruta>   (JSON por stdin) → imprime el valor
json_get() { local v=""; IFS= read -r -d '' v < <(json_multi "$1"); printf '%s' "$v"; }

# json_fields <json> VAR=ruta ...  → asigna variables (una sola invocación)
json_fields() {
  local json="$1"; shift
  local spec paths=() vars=() val i=0
  for spec in "$@"; do vars+=("${spec%%=*}"); paths+=("${spec#*=}"); done
  while IFS= read -r -d '' val; do
    [ $i -lt ${#vars[@]} ] && printf -v "${vars[$i]}" '%s' "$val"
    i=$((i + 1))
  done < <(printf '%s' "$json" | json_multi "${paths[@]}")
  while [ $i -lt ${#vars[@]} ]; do printf -v "${vars[$i]}" '%s' ""; i=$((i + 1)); done
}

json_escape() {   # → REPLY
  local s="$1"
  s="${s//\\/\\\\}"; s="${s//\"/\\\"}"
  s="${s//$'\n'/\\n}"; s="${s//$'\r'/\\r}"; s="${s//$'\t'/\\t}"
  REPLY="$s"
}

# --- Configuración (cargada una vez) ------------------------------------------------
declare -gA _CFG=()
_CFG_LOADED=0
# cfg_preload [claves extra...]   → rellena _CFG con todo lo que usan scripts y hooks.
cfg_preload() {
  [ -f "$CONFIG_FILE" ] || return 0
  json_tool || return 0
  local keys=(main_branch worktrees_dir lead_agent template_mode generated main_only protected
              approval_required_commands lead_only_commands stale_sensitive_reports paths.@entries)
  local c r k
  for c in build test_unit test_integration lint security_scan; do keys+=("commands.$c"); done
  for r in R1 R2 R3; do for k in code docs analysis; do
    keys+=("risk_policy.$r.$k.criteria" "risk_policy.$r.$k.reports")
  done; done
  keys+=("$@")
  local i=0 v
  while IFS= read -r -d '' v; do
    [ $i -lt ${#keys[@]} ] && _CFG["${keys[$i]}"]="$v"
    i=$((i + 1))
  done < <(json_multi "${keys[@]}" < "$CONFIG_FILE")
  # paths.@entries → paths.<área> y paths.@keys
  local area glob areas=""
  while IFS=$'\t' read -r area glob; do
    [ -n "$area" ] || continue
    if [ -z "${_CFG["paths.$area"]+x}" ]; then _CFG["paths.$area"]="$glob"; areas="${areas}${area}"$'\n'
    else _CFG["paths.$area"]+=$'\n'"$glob"; fi
  done <<< "${_CFG[paths.@entries]-}"
  _CFG["paths.@keys"]="${areas%$'\n'}"
  _CFG_LOADED=1
}

# cfg <clave>  → REPLY (sin subproceso si está precargada)
cfg() {
  if [ -n "${_CFG[$1]+x}" ]; then REPLY="${_CFG[$1]}"; return 0; fi
  [ -f "$CONFIG_FILE" ] || die "Falta factory.config.json"
  REPLY="$(json_get "$1" < "$CONFIG_FILE")"
  _CFG["$1"]="$REPLY"
}
cfg_get() { cfg "$1"; printf '%s' "$REPLY"; }       # versión para $(...) en usos no críticos

main_branch()   { cfg main_branch;   REPLY="${REPLY:-main}"; }
worktrees_dir() { cfg worktrees_dir; REPLY="${REPLY:-.worktrees}"; }

# in_list <elemento> <lista separada por saltos de línea>
in_list() { [[ $'\n'"$2"$'\n' == *$'\n'"$1"$'\n'* ]]; }

# expand_globs <lista>  → REPLY: la lista con cada "@área" sustituida por sus globs
expand_globs() {
  local g out=""
  while IFS= read -r g; do
    [ -n "$g" ] || continue
    if [ "${g:0:1}" = "@" ]; then cfg "paths.${g:1}"; [ -n "$REPLY" ] && out+="$REPLY"$'\n'
    else out+="$g"$'\n'; fi
  done <<< "$1"
  REPLY="${out%$'\n'}"
}

# path_matches <ruta relativa> <lista de globs>   (sin distinguir mayúsculas: Windows)
path_matches() {
  local p="$1" g rc=1
  shopt -s nocasematch
  while IFS= read -r g; do
    [ -n "$g" ] || continue
    # shellcheck disable=SC2053
    if [[ "$p" == $g ]]; then rc=0; break; fi
  done <<< "$2"
  shopt -u nocasematch
  return $rc
}

# all_area_globs → REPLY: unión de los globs de todas las áreas (código de producto)
all_area_globs() {
  local a out=""
  cfg paths.@keys
  for a in $REPLY; do cfg "paths.$a"; [ -n "$REPLY" ] && out+="$REPLY"$'\n'; done
  REPLY="${out%$'\n'}"
}

# --- Tareas: caché del frontmatter ---------------------------------------------------
declare -gA _FM=()
ALL_TASKS=()
tasks_preload() {
  _FM=(); ALL_TASKS=()
  local files=() f b
  for f in "$TASKS_DIR"/TASK-*.md; do
    [ -f "$f" ] || continue
    files+=("$f"); b="${f##*/}"; ALL_TASKS+=("${b%.md}")
  done
  [ ${#files[@]} -gt 0 ] || return 0
  local file key val
  while IFS=$'\t' read -r file key val; do
    b="${file##*/}"; _FM["${b%.md}|${key}"]="$val"
  done < <(awk '
    FNR==1 { infm=0; print FILENAME "\t__loaded__\t1" }
    FNR==1 && $0 ~ /^---[ \t\r]*$/ { infm=1; next }
    infm && $0 ~ /^---[ \t\r]*$/ { infm=0; nextfile }
    infm { i=index($0,":"); if (i>0) { k=substr($0,1,i-1); v=substr($0,i+1); sub(/^[ \t]+/,"",v); sub(/[ \t\r]+$/,"",v); print FILENAME "\t" k "\t" v } }
  ' "${files[@]}")
}

task_file()   { REPLY="${TASKS_DIR}/$1.md"; }
task_exists() { [ -f "${TASKS_DIR}/$1.md" ]; }
require_task() { task_exists "$1" || die "No existe la tarea $1"; }

# tf <TASK> <clave>  → REPLY (desde la caché; requiere tasks_preload)
tf() { REPLY="${_FM["$1|$2"]-}"; }

# fm_get <archivo> <clave>  → imprime (lee el archivo; para hooks que no precargan)
fm_get() {
  awk -v k="$2" '
    NR==1 && $0 ~ /^---[ \t\r]*$/ {infm=1; next}
    infm && $0 ~ /^---[ \t\r]*$/ {exit}
    infm { i=index($0,":"); if (i>0 && substr($0,1,i-1)==k) { v=substr($0,i+1); sub(/^[ \t]+/,"",v); sub(/[ \t\r]+$/,"",v); print v; exit } }
  ' "$1"
}

# task_set <TASK> <clave> <valor>   (escribe el archivo y actualiza la caché)
task_set() {
  local f="${TASKS_DIR}/$1.md" k="$2" v="$3" tmp
  tmp="$(mktemp)"
  awk -v k="$k" -v v="$v" '
    NR==1 && $0 ~ /^---[ \t\r]*$/ {infm=1; print; next}
    infm && $0 ~ /^---[ \t\r]*$/ { if (!done) print k ": " v; infm=0; print; next }
    infm { i=index($0,":"); if (i>0 && substr($0,1,i-1)==k) { print k ": " v; done=1; next } }
    { print }
  ' "$f" > "$tmp" && mv "$tmp" "$f"
  _FM["$1|$k"]="$v"
}

# task_workdir <TASK>  → REPLY: worktree si existe; si no, la raíz
task_workdir() {
  tf "$1" worktree
  if [ -n "$REPLY" ] && [ -d "${FACTORY_ROOT}/${REPLY}" ]; then REPLY="${FACTORY_ROOT}/${REPLY}"
  else REPLY="$FACTORY_ROOT"; fi
}

# --- Aprobaciones -------------------------------------------------------------------
# has_approval <sujeto>   p. ej. ADR-001 · TASK-012:verify · *:exempt:test_integration
has_approval() {
  [ -f "$APPROVALS_FILE" ] || return 1
  local line
  while IFS= read -r line; do
    [[ "$line" == *"| $1 |"* ]] && return 0
  done < "$APPROVALS_FILE"
  return 1
}

# --- Git ------------------------------------------------------------------------------
in_git_repo() { git -C "$FACTORY_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; }

# Los hooks definen FACTORY_NO_PRELOAD=1 y llaman a cfg_preload con sus claves extra.
[ "${FACTORY_NO_PRELOAD:-0}" = "1" ] || cfg_preload
