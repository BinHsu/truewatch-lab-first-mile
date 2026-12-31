#!/usr/bin/env bash
# Step the emit count up and reconcile at every step: points sent = points found in the workspace for that step's run marker.
#   scripts/check/load-ramp.sh [counts...]     default 5 50 (each count <= 50); EMIT_MODE=dataway (default) or datakit
# Each step tags its points run=<marker> (LAB_RUN_ID), waits for ingest, then counts them with an owl DQL query.
# Needs check-credentials first (an API key, or owl's own login, reads the rows back). With LAB_NO_API_KEY=1 it prints the
# query and the expected number for the console and ends RESULT BY-HAND (exit 3), never RESULT PASS.
# datakit mode needs the DataKit container up.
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
export_owl_key

# Probe: the read-back path must work before anything is written, or the reader has said that there is none.
READ=owl
if owl_reads; then pass "read-back query works (0 points for an unused marker)"
elif [ "${LAB_NO_API_KEY:-}" = 1 ] && [ -z "$(api_key)" ]; then READ=hand; info "no API key (LAB_NO_API_KEY=1): this script sends, you count in the console"
else fail "read-back query does not work: run scripts/check/check-credentials.sh first, nothing was emitted"; result "load-ramp"; fi

TAG=$(date -u +%Y%m%d%H%M%S)-$$
printf '%-6s %6s %6s %6s  %s\n' step count sent found verdict
for i in "${!COUNTS[@]}"; do
  n=${COUNTS[$i]}; run="ramp-s$((i + 1))-$TAG"
  start=$(python3 -c 'import time; print(int(time.time()*1000) - 5000)')
  sent=$(cd "$ROOT" && LAB_RUN_ID="$run" EMIT_MODE="$MODE" python3 scripts/emit.py --count "$n" --interval "$INTERVAL" 2>&1 \
         | grep -c '^metric_post=OK' || true)
  if [ "$READ" = hand ]; then
    if [ "$sent" = "$n" ]; then
      by_hand "step s$((i + 1)): sent $sent. Expected in the console: $n"
      echo "        Shortcut > Query Tools (Alt+Q / Option+Q), time range last 15 minutes, DQL, Run:"
      echo "        $(dql_run "$run")"
    else fail "step s$((i + 1)) run $run: asked $n, sent $sent"; fi
    continue
  fi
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
