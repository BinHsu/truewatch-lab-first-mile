#!/usr/bin/env bash
# Chapter 1: are the reader's own credentials in place and do they belong together?
#   scripts/check/check-credentials.sh            reads <repo>/.env (override with ENV_FILE=path)
# Checks: owl CLI installed; API key set and accepted (prints the workspace NAME only);
# DataWay token set and belongs to the same workspace as the API key; DataWay URL set.
# Never prints a key, a token or a workspace id: tokens are compared inside Python, not echoed.
set -uo pipefail
source "$(dirname "$0")/lib.sh"
load_env

if command -v owl >/dev/null 2>&1; then
  pass "owl CLI installed ($(owl --version 2>/dev/null | head -1))"
else
  fail "owl CLI not on PATH (install: https://docs.truewatch.com/owl/install-owl/)"
fi

KEY=$(api_key)
EP=$(openapi_endpoint)
TOKEN="${TRUEWATCH_WORKSPACE_TOKEN:-}"
if [ -z "$TOKEN" ] && [ -n "${DK_DATAWAY:-}" ]; then
  TOKEN=$(printf '%s' "$DK_DATAWAY" | sed -nE 's#.*[?&]token=([^&]+).*#\1#p')
fi

if [ -z "$KEY" ]; then
  fail "TRUEWATCH_API_KEY is empty (also read as OWL_TOKEN / OWL_API_KEY): create one under Management > API Key Management"
fi
if [ -n "${OWL_API_KEY:-}" ] && [ -n "${OWL_TOKEN:-}" ] && [ "$OWL_API_KEY" != "$OWL_TOKEN" ]; then
  fail "OWL_API_KEY and OWL_TOKEN hold different values (OWL_API_KEY wins in owl); put the same key in both"
fi
if [ -z "$EP" ]; then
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
    print(f"FAIL TRUEWATCH_API_KEY rejected by {ep} (HTTP {code}, {d.get('errorCode') or 'no errorCode'}); "
          "check the key is the Secret (not the Key ID, not a Client Token) and the site matches")
    raise SystemExit(0)
print(f"PASS TRUEWATCH_API_KEY accepted by {ep}: workspace \"{c['name']}\"")
if not tok:
    raise SystemExit(0)
wtok = c.get("token")
if not wtok:
    print("FAIL TRUEWATCH_WORKSPACE_TOKEN cannot be compared: this API key cannot read the workspace token (role too narrow)")
elif wtok == tok:
    print(f"PASS TRUEWATCH_WORKSPACE_TOKEN belongs to the same workspace \"{c['name']}\"")
else:
    print(f"FAIL TRUEWATCH_WORKSPACE_TOKEN is not the token of workspace \"{c['name']}\" (wrong value or another workspace)")
PY
)
  echo "$OUT"
  FAILS=$((FAILS + $(printf '%s\n' "$OUT" | grep -c '^FAIL' || true)))
fi
result "check-credentials"
