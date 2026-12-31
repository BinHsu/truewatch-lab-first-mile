#!/usr/bin/env bash
# Shared helpers for the week-1 checks. Each check prints one "PASS ..." / "FAIL ..." line per item,
# then a last line "RESULT PASS <check>" or "RESULT FAIL <check> (<n> failing checks)"; exit 0 only on PASS.
# Same interface as the middle-mile lab's scripts/mm/*.sh.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export PATH="$HOME/.local/bin:$PATH"
FAILS=0
HAND=0
pass() { echo "PASS $*"; }
fail() { echo "FAIL $*"; FAILS=$((FAILS + 1)); }
info() { echo "INFO $*"; }
# by_hand: the script cannot see the result, the reader has to look. Never counted as a pass.
by_hand() { echo "BY-HAND $*"; HAND=$((HAND + 1)); }
result() {
  if [ "$FAILS" = 0 ] && [ "$HAND" -gt 0 ]; then echo "RESULT BY-HAND $1 ($HAND to read back by hand; not a PASS)"; exit 3; fi
  if [ "$FAILS" = 0 ]; then echo "RESULT PASS $1"; exit 0; else echo "RESULT FAIL $1 ($FAILS failing checks)"; exit 1; fi
}

# load_env: source ENV_FILE (default <repo>/.env) if it exists. ENV_FILE=/dev/null skips it.
load_env() {
  ENV_FILE="${ENV_FILE:-$ROOT/.env}"
  if [ -f "$ENV_FILE" ] || [ "$ENV_FILE" = /dev/null ]; then
    set -a; # shellcheck disable=SC1090
    . "$ENV_FILE"; set +a
  fi
}

# api_key: the Open API key the lab uses. OWL_API_KEY wins over OWL_TOKEN (owl's own rule), then TRUEWATCH_API_KEY.
api_key() { printf '%s' "${OWL_API_KEY:-${OWL_TOKEN:-${TRUEWATCH_API_KEY:-}}}"; }

# openapi_endpoint: TRUEWATCH_END_POINT, else derived from the site prefix of DATAWAY_URL (<site>-openway.* -> <site>-openapi.truewatch.com).
openapi_endpoint() {
  if [ -n "${TRUEWATCH_END_POINT:-}" ]; then printf '%s' "${TRUEWATCH_END_POINT%/}"; return; fi
  local host site
  host=$(printf '%s' "${DATAWAY_URL:-}" | sed -E 's#^https?://([^/?]+).*#\1#')
  site=$(printf '%s' "$host" | sed -nE 's#^([a-z0-9]+)-openway\..*#\1#p')
  [ -n "$site" ] && printf 'https://%s-openapi.truewatch.com' "$site"
}

# compose project name as Compose resolves it (directory name unless COMPOSE_PROJECT_NAME is set).
project_name() {
  DK_DATAWAY="${DK_DATAWAY:-unset}" docker compose -f "$ROOT/docker-compose.yml" --profile datakit config 2>/dev/null \
    | sed -n 's/^name: //p' | head -1
}

need_docker() {
  docker info >/dev/null 2>&1 || { echo "FAIL docker daemon not reachable (start Docker Desktop or colima, or set DOCKER_CONTEXT)"; FAILS=$((FAILS + 1)); return 1; }
}

# inventory: everything of this lab that must not exist on a clean machine. Scoped to the Compose project only.
inventory() {
  local p n img
  p=$(project_name)
  [ -n "$p" ] || { fail "could not resolve the Compose project name from docker-compose.yml"; return; }
  n=$(docker ps -a --filter "label=com.docker.compose.project=$p" --format '{{.Names}}')
  if [ -n "$n" ]; then fail "containers of project $p left: $(echo $n)"; else pass "no container of project $p"; fi
  n=$(docker volume ls -q --filter "label=com.docker.compose.project=$p")
  if [ -n "$n" ]; then fail "volumes of project $p left: $(echo $n)"; else pass "no volume of project $p"; fi
  n=$(docker network ls --format '{{.Name}}' --filter "label=com.docker.compose.project=$p")
  if [ -n "$n" ]; then fail "networks of project $p left: $(echo $n)"; else pass "no network of project $p"; fi
  n=$(docker images --format '{{.Repository}}:{{.Tag}}' | grep "^$p-" || true)
  if [ -n "$n" ]; then fail "images built by project $p left: $(echo $n)"; else pass "no image built by project $p ($p-*)"; fi
  for img in $(DK_DATAWAY=unset docker compose -f "$ROOT/docker-compose.yml" --profile datakit config --images 2>/dev/null | grep -v "^$p-"); do
    if docker image inspect "$img" >/dev/null 2>&1; then fail "pinned image $img still pulled"; else pass "no pinned image $img"; fi
  done
}

# ---- reading rows back. Three ways, in this order: owl with an API key from .env (workspace key, or the personal key of a
# Free Plan member), owl with its own login (owl login --dpop), and by hand in the console when LAB_NO_API_KEY=1.
export_owl_key() { local k; k=$(api_key); if [ -n "$k" ]; then export OWL_TOKEN="$k"; fi; }

# dql_run <run>: the query that counts the points of one run marker
dql_run() { printf "M::\`truewatch_lab_first_mile\`:(count(\`ping\`)) { run = '%s' }" "$1"; }

# count_run <run> <start_ms>: number of ping points tagged run=<run> since start_ms, or "ERR <reason>".
count_run() {
  local now out
  now=$(python3 -c 'import time; print(int(time.time()*1000))')
  out=$(owl exec owl.data.query -f json -p "$(python3 -c 'import json,sys; print(json.dumps({"dql_namespace":"M","start_time":int(sys.argv[1]),"end_time":int(sys.argv[2]),"query_text":sys.argv[3]}))' \
        "$1" "$now" "$(dql_run "$2")")" 2>/dev/null) || { echo "ERR owl exec failed"; return; }
  python3 -I -c '
import json, pathlib, sys
try:
    d = json.loads(sys.argv[1])
    data = json.loads(pathlib.Path(d["file"]["absolutePath"]).read_text()).get("data")
except Exception as e:
    print("ERR unreadable owl output (%s)" % type(e).__name__); raise SystemExit
# Two shapes, both seen live: {"items": [{"count(ping)": 5, "time": ...}]} (2026-12-31) and series with "values" rows (2026-12-01).
# Anything else is an error, never a 0: a 0 from an unread answer looked like lost points.
total, known = 0, False
def walk(o):
    global total, known
    if isinstance(o, dict):
        if isinstance(o.get("items"), list):
            known = True
            for it in o["items"]:
                n = [v for k, v in it.items() if k.startswith("count(") and isinstance(v, (int, float))]
                if len(n) != 1:
                    print("ERR owl row without one count column"); raise SystemExit
                total += n[0]
            return
        if isinstance(o.get("series"), list):
            known = True
        if isinstance(o.get("values"), list):
            known = True
            for row in o["values"]:
                if isinstance(row, list) and len(row) > 1 and isinstance(row[-1], (int, float)):
                    total += row[-1]
        for v in o.values():
            if v is not o.get("values"): walk(v)
    elif isinstance(o, list):
        for v in o: walk(v)
walk(data)
print(int(total) if known else "ERR owl answer has a shape this script does not know")' "$out"
}

# owl_reads: the read-back path works (a query for a marker nobody used answers 0)
owl_reads() {
  command -v owl >/dev/null 2>&1 || return 1
  [ "$(count_run "$(python3 -c 'import time; print(int(time.time()*1000) - 60000)')" "probe-none")" = 0 ]
}
