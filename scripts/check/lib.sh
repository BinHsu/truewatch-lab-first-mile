#!/usr/bin/env bash
# Shared helpers for the week-1 checks. Each check prints one "PASS ..." / "FAIL ..." line per item,
# then a last line "RESULT PASS <check>" or "RESULT FAIL <check> (<n> failing checks)"; exit 0 only on PASS.
# Same interface as the middle-mile lab's scripts/mm/*.sh.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export PATH="$HOME/.local/bin:$PATH"
FAILS=0
pass() { echo "PASS $*"; }
fail() { echo "FAIL $*"; FAILS=$((FAILS + 1)); }
info() { echo "INFO $*"; }
result() {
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
