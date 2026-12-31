#!/usr/bin/env bash
# Chapter 5, generated metrics: does the metric hold exactly what the logs say?
#   scripts/check/gm-count.sh <rule_uuid> [minutes]    default 5 whole minutes; reads <repo>/.env (ENV_FILE=path)
#   scripts/check/gm-count.sh --self-test              offline: the comparison must FAIL on a planted mismatch
# PASS when sum(<field>) of the rule's metric over a closed window equals the rule's own DQL run as a
# log count over the same window. The window ends at least delaySeconds + 120 s ago, so every minute in it
# has been written, and must start after the rule was created (generated metrics are not backfilled).
# Also FAILs when the rule's measurement or field is not ^[a-z0-9_]+$ (this lab's naming rule; tags are exempt).
# GM_PLANT=N offsets the metric total by N before comparing (live negative test: must FAIL).
set -uo pipefail
source "$(dirname "$0")/lib.sh"

if [ "${1:-}" = "--self-test" ]; then
  out=$(python3 -I - "$ROOT/scripts" <<'PY'
import sys
sys.path.insert(0, sys.argv[1])
from gm import compare, strip_by, name_problem
cases = [((120.0, 120.0), True), ((121.0, 120.0), False), ((0.0, 0.0), False), ((None, 5.0), False)]
for (m, l), want in cases:
    got, why = compare(m, l)
    print(("ok " if got == want else "BAD ") + f"compare({m}, {l}) -> {got}: {why}")
for n, want in (("tw_mile_logs", True), ("log_count", True), ("shop", True), ("checkout_orders", True),
                ("Replication_Lag_Seconds", False), ("tw_mile.logs", False), ("Log_Count", False), ("", False)):
    got = name_problem(n) == ""
    print(("ok " if got == want else "BAD ") + f"name {n!r} -> {'accepted' if got else 'rejected'}")
q = "L::`truewatch_lab_first_mile`:(count(*)) BY `path` AS `lab_path`"
s = strip_by(q)
print(("ok " if s == "L::`truewatch_lab_first_mile`:(count(*))" else "BAD ") + f"strip_by -> {s}")
PY
); rc=$?
  echo "$out" | sed 's/^/INFO /'
  # A crash prints no BAD line, so the exit code is looked at first.
  if [ "$rc" != 0 ]; then fail "self-test: the cases did not run to the end (python exit $rc)"
  elif echo "$out" | grep -q '^BAD'; then fail "self-test: a BAD case above (the comparison or the name lint is broken)"
  else pass "self-test: equal totals pass; a planted +1, an empty window, a failed query and non-lowercase or dotted names all fail"; fi
  result "gm-count --self-test"
fi

load_env
RULE="${1:-}"; MIN="${2:-5}"
[ -n "$RULE" ] || { fail "usage: gm-count.sh <rule_uuid> [minutes] (the uuid gm.py add-rule printed)"; result "gm-count"; }
case "$MIN" in ''|*[!0-9]*) fail "minutes '$MIN' is not a number"; result "gm-count" ;; esac
[ "$MIN" -ge 1 ] && [ "$MIN" -le 60 ] || { fail "minutes $MIN outside 1..60 (keep the read small)"; result "gm-count"; }
command -v owl >/dev/null 2>&1 || { fail "owl CLI not on PATH: run scripts/check/check-credentials.sh"; result "gm-count"; }

line=$(python3 "$ROOT/scripts/gm.py" count "$RULE" --minutes "$MIN" --plant "${GM_PLANT:-0}" 2>&1)
echo "$line" | grep '^INFO' || true
verdicts=$(echo "$line" | grep -E '^(PASS|FAIL) ' || true)
[ -n "$verdicts" ] || fail "no verdict from gm.py count (credentials? rule uuid?)"
while IFS= read -r v; do
  case "$v" in PASS*) pass "${v#PASS }" ;; FAIL*) fail "${v#FAIL }" ;; esac
done <<< "$verdicts"
result "gm-count $RULE ${MIN}m"
