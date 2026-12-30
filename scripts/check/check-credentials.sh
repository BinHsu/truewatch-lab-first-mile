#!/usr/bin/env bash
# Chapter 1: are the reader's own credentials in place and do they belong together?
#   scripts/check/check-credentials.sh            reads <repo>/.env (override with ENV_FILE=path)
# With a workspace API key: the key is accepted (prints the workspace NAME only) and the DataWay token is that workspace's.
# Without one that the Open API accepts (Free Plan: only a personal API key exists, or owl's own login): one point is written
# with the DataWay token and read back with owl. Found = both belong to the same workspace.
# With LAB_NO_API_KEY=1: the point is written, you look for it in the console; the result is BY-HAND (exit 3), not PASS.
# Never prints a key, a token or a workspace id: tokens are compared inside Python, not echoed.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
load_env

OWL=0
if command -v owl >/dev/null 2>&1; then
  OWL=1; pass "owl CLI installed ($(owl --version 2>/dev/null | head -1))"
elif [ "${LAB_NO_API_KEY:-}" = 1 ]; then info "owl CLI not on PATH: not needed with LAB_NO_API_KEY=1"
else fail "owl CLI not on PATH (install: https://docs.truewatch.com/owl/install-owl/)"
fi

KEY=$(api_key)
EP=$(openapi_endpoint)
TOKEN="${TRUEWATCH_WORKSPACE_TOKEN:-}"
if [ -z "$TOKEN" ] && [ -n "${DK_DATAWAY:-}" ]; then
  TOKEN=$(printf '%s' "$DK_DATAWAY" | sed -nE 's#.*[?&]token=([^&]+).*#\1#p')
fi

if [ -n "${OWL_API_KEY:-}" ] && [ -n "${OWL_TOKEN:-}" ] && [ "$OWL_API_KEY" != "$OWL_TOKEN" ]; then
  fail "OWL_API_KEY and OWL_TOKEN hold different values (OWL_API_KEY wins in owl); put the same key in both"
fi
if [ -n "$KEY" ] && [ -z "$EP" ]; then
  fail "TRUEWATCH_END_POINT is empty and DATAWAY_URL gives no site to derive it from"
fi
if [ -z "${DATAWAY_URL:-}" ] && [ -z "${DK_DATAWAY:-}" ]; then
  fail "DATAWAY_URL is empty (https://<site>-openway.truewatch.com for your site)"
else
  pass "DataWay URL set ($(printf '%s' "${DATAWAY_URL:-${DK_DATAWAY%%\?*}}" | sed -E 's#\?.*##'))"
fi
if [ -z "$TOKEN" ]; then
  fail "TRUEWATCH_WORKSPACE_TOKEN is empty (Management > Workspace Settings > Token)"
fi

SAME=0   # 1 = token and key compared through the Open API
WHY="no API key in .env"
if [ -n "$KEY" ] && [ -n "$EP" ]; then
  OUT=$(LAB_KEY="$KEY" LAB_EP="$EP" LAB_TOKEN="$TOKEN" python3 -I - <<'PY'
import json, os, urllib.error, urllib.request
ep, key, tok = os.environ["LAB_EP"], os.environ["LAB_KEY"], os.environ["LAB_TOKEN"]
url = ep + "/api/v1/workspace/get"
req = urllib.request.Request(url, headers={"DF-API-KEY": key, "User-Agent": "truewatch-lab-first-mile/check-credentials"})
try:
    with urllib.request.urlopen(req, timeout=20) as r:
        code, body = r.status, r.read()
except urllib.error.HTTPError as e:
    code, body = e.code, e.read()
except Exception as e:  # DNS, TLS, timeout
    print(f"FAIL TRUEWATCH_END_POINT {ep} not reachable ({type(e).__name__})")
    raise SystemExit(0)
try:
    d = json.loads(body or b"{}")
except ValueError:
    d = {}
c = d.get("content") or {}
if code != 200 or not c.get("name"):
    print(f"NOKEY the Open API at {ep} does not accept the key (HTTP {code}, {d.get('errorCode') or 'no errorCode'})")
    raise SystemExit(0)
print(f"PASS TRUEWATCH_API_KEY accepted by {ep}: workspace \"{c['name']}\"")
if not tok:
    raise SystemExit(0)
wtok = c.get("token")
if not wtok:
    print("NOKEY this API key cannot read the workspace token (role too narrow)")
elif wtok == tok:
    print(f"PASS TRUEWATCH_WORKSPACE_TOKEN belongs to the same workspace \"{c['name']}\"")
    print("SAME")
else:
    print(f"NOKEY TRUEWATCH_WORKSPACE_TOKEN is not the default token of workspace \"{c['name']}\"")
PY
)
  printf '%s\n' "$OUT" | grep -E '^(PASS|FAIL)' || true
  FAILS=$((FAILS + $(printf '%s\n' "$OUT" | grep -c '^FAIL' || true)))
  WHY=$(printf '%s\n' "$OUT" | sed -n 's/^NOKEY //p' | head -1)
  if printf '%s\n' "$OUT" | grep -q '^SAME$'; then SAME=1; fi
fi

if [ "$SAME" = 0 ] && [ "$FAILS" = 0 ]; then
  # Second way: write one point with the token, read it back.
  export_owl_key
  [ -z "$WHY" ] || info "$WHY; trying a write and a read-back instead"
  if [ "$OWL" = 1 ] && owl_reads; then READ=owl
  elif [ -z "$KEY" ] && [ "${LAB_NO_API_KEY:-}" = 1 ]; then READ=hand
  elif [ -n "$KEY" ]; then
    fail "TRUEWATCH_API_KEY is accepted neither by the Open API nor by owl: take the Secret (not the Key ID, not a Client Token) and check the site in OWL_REGISTRY_ENDPOINT"
    result "check-credentials"
  else
    fail "nothing can read your data back: put an API key in TRUEWATCH_API_KEY (Free Plan: avatar > Personal API Key), or log owl in with owl login --dpop, or set LAB_NO_API_KEY=1 to read back by hand"
    result "check-credentials"
  fi
  run="cred-$(date -u +%Y%m%d%H%M%S)-$$"; start=$(python3 -c 'import time; print(int(time.time()*1000) - 5000)')
  if (cd "$ROOT" && LAB_RUN_ID="$run" EMIT_MODE=dataway python3 scripts/emit.py --count 1 2>&1) | grep -q '^metric_post=OK'; then
    pass "DataWay accepts a write with TRUEWATCH_WORKSPACE_TOKEN"
  else
    fail "DataWay refuses a write with TRUEWATCH_WORKSPACE_TOKEN (wrong token, or DATAWAY_URL of another site)"; result "check-credentials"
  fi
  if [ "$READ" = hand ]; then
    by_hand "is this your workspace? Expected in the console: 1"
    echo "        Shortcut > Query Tools (Alt+Q / Option+Q), time range last 15 minutes, DQL, Run:"
    echo "        $(dql_run "$run")"
  else
    found=0; waited=0
    while [ "$waited" -le "${CRED_SETTLE_SEC:-120}" ]; do
      found=$(count_run "$start" "$run"); [ "$found" = 1 ] && break; sleep 5; waited=$((waited + 5))
    done
    if [ "$found" = 1 ]; then pass "the point written with the token was read back with your key: same workspace"
    else fail "the point written with TRUEWATCH_WORKSPACE_TOKEN is not in the workspace your key reads (found $found after ${waited}s): token and key belong to different workspaces"; fi
  fi
fi
result "check-credentials"
