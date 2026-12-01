#!/usr/bin/env bash
# Step the emit count up and reconcile at every step: points sent = points found in the workspace for that step's run marker.
#   scripts/check/load-ramp.sh [counts...]     default 5 50 (each count <= 50); EMIT_MODE=dataway (default) or datakit
# Each step tags its points run=<marker> (LAB_RUN_ID), waits for ingest, then counts them with an owl DQL query.
# Needs check-credentials to pass first (the API key is what reads the rows back). datakit mode needs the DataKit container up.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
load_env
COUNTS=("$@"); [ ${#COUNTS[@]} -gt 0 ] || COUNTS=(5 50)
MODE="${EMIT_MODE:-dataway}"
INTERVAL="${RAMP_INTERVAL_SEC:-1}"
SETTLE="${RAMP_SETTLE_SEC:-180}"
case "$MODE" in dataway|datakit) ;; *) fail "EMIT_MODE=$MODE: load-ramp reconciles line-protocol modes only (dataway, datakit)"; result "load-ramp" ;; esac
for c in "${COUNTS[@]}"; do
  case "$c" in ''|*[!0-9]*) fail "count '$c' is not a number"; result "load-ramp" ;; esac
  [ "$c" -ge 1 ] && [ "$c" -le 50 ] || { fail "count $c outside 1..50 (this lab keeps writes small)"; result "load-ramp"; }
done
command -v owl >/dev/null 2>&1 || { fail "owl CLI not on PATH: run scripts/check/check-credentials.sh"; result "load-ramp"; }
export OWL_TOKEN="${OWL_API_KEY:-${OWL_TOKEN:-${TRUEWATCH_API_KEY:-}}}"

# count_run <run> <start_ms>: number of ping points tagged run=<run> since start_ms, or "ERR <reason>".
count_run() {
  local now out
  now=$(python3 -c 'import time; print(int(time.time()*1000))')
  out=$(owl exec owl.data.query -f json -p "$(python3 -c 'import json,sys; print(json.dumps({"dql_namespace":"M","start_time":int(sys.argv[1]),"end_time":int(sys.argv[2]),"query_text":sys.argv[3]}))' \
        "$1" "$now" "M::\`truewatch_lab_first_mile\`:(count(\`ping\`)) { run = '$2' }")" 2>/dev/null) || { echo "ERR owl exec failed"; return; }
  python3 -I -c '
import json, pathlib, sys
try:
    d = json.loads(sys.argv[1])
    data = json.loads(pathlib.Path(d["file"]["absolutePath"]).read_text()).get("data")
except Exception as e:
    print("ERR unreadable owl output (%s)" % type(e).__name__); raise SystemExit
total = 0
def walk(o):
    global total
    if isinstance(o, dict):
        if isinstance(o.get("values"), list):
            for row in o["values"]:
                if isinstance(row, list) and len(row) > 1 and isinstance(row[-1], (int, float)):
                    total += row[-1]
        for v in o.values():
            if v is not o.get("values"): walk(v)
    elif isinstance(o, list):
        for v in o: walk(v)
walk(data)
print(int(total))' "$out"
}

# Probe: the read-back path must work before anything is written.
probe=$(count_run "$(python3 -c 'import time; print(int(time.time()*1000) - 60000)')" "probe-none")
case "$probe" in
  ERR*) fail "read-back query does not work ($probe): fix credentials first, nothing was emitted"; result "load-ramp" ;;
  0) pass "read-back query works (0 points for an unused marker)" ;;
  *) fail "read-back query returned $probe points for an unused marker"; result "load-ramp" ;;
esac

TAG=$(date -u +%Y%m%d%H%M%S)
printf '%-6s %6s %6s %6s  %s\n' step count sent found verdict
for i in "${!COUNTS[@]}"; do
  n=${COUNTS[$i]}; run="ramp-s$((i + 1))-$TAG"
  start=$(python3 -c 'import time; print(int(time.time()*1000) - 5000)')
  sent=$(cd "$ROOT" && LAB_RUN_ID="$run" EMIT_MODE="$MODE" python3 scripts/emit.py --count "$n" --interval "$INTERVAL" 2>&1 \
         | grep -c '^metric_post=OK' || true)
  found=0; waited=0
  while [ "$waited" -le "$SETTLE" ]; do
    found=$(count_run "$start" "$run")
    case "$found" in ERR*) break ;; esac
    [ "$found" -ge "$sent" ] && break
    sleep 10; waited=$((waited + 10))
  done
  if [ "$sent" = "$n" ] && [ "$found" = "$n" ]; then v=PASS; pass "step s$((i + 1)) run $run: sent $sent = found $found"
  else v=FAIL; fail "step s$((i + 1)) run $run: asked $n, sent $sent, found $found after ${waited}s"; fi
  printf '%-6s %6s %6s %6s  %s\n' "s$((i + 1))" "$n" "$sent" "$found" "$v"
done
result "load-ramp ${COUNTS[*]} ($MODE)"
