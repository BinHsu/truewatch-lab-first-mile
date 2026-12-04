#!/usr/bin/env python3
"""Chapter 5, generated metrics: a log count becomes a metric, and a monitor watches the metric.

The pinned Terraform provider (TrueWatchTech/truewatch 0.1.1, the latest release) has no resource
for generated-metric rules, and its truewatch_monitor has no delaySeconds, so this step uses the
Open API directly. Standard library only; reads <repo>/.env (override with ENV_FILE=path).

  python3 scripts/gm.py add-rule    [--metric tw_mile_logs] [--field log_count] [--dql "<DQL with BY>"]
  python3 scripts/gm.py add-monitor --threshold N [--metric ...] [--field ...] [--delay 120]
  python3 scripts/gm.py get    rule|monitor <rul_uuid>
  python3 scripts/gm.py delete rule|monitor <rul_uuid>
  python3 scripts/gm.py list                       rules and monitors whose name starts with tw_mile_ / tw-mile-
  python3 scripts/gm.py count   <rule_uuid> [--minutes 5] [--plant N]   metric total vs log count, closed window

Every call prints the platform traceId. Never prints the API key.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# Platform rule (measured): letters, digits, underscore; a dot returns ft.InvalidMetricsName, upper case is accepted.
# Team standard (2026-12-04) is stricter: metric names we create are lowercase + underscore only.
# Tags (BY ... AS <tag>) keep the source's own names, dots and case included.
NAME_RE = re.compile(r"^[a-z0-9_]+$")
RULE_DELAYS = (0, 60, 120, 180, 300, 600, 900, 1200, 1800)  # the only values the rule accepts
DEFAULT_DQL = "L::`truewatch_lab_first_mile`:(count(*)) BY `path` AS `lab_path`"


def load_env() -> None:
    env_file = os.environ.get("ENV_FILE", str(ROOT / ".env"))
    if env_file == "/dev/null" or not Path(env_file).is_file():
        return
    for line in Path(env_file).read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, _, v = line.partition("=")
        os.environ.setdefault(k.strip().removeprefix("export ").strip(), v.strip().strip("'\""))


def api_key() -> str:
    return os.environ.get("OWL_API_KEY") or os.environ.get("OWL_TOKEN") or os.environ.get("TRUEWATCH_API_KEY") or ""


def endpoint() -> str:
    ep = os.environ.get("TRUEWATCH_END_POINT", "").rstrip("/")
    if ep:
        return ep
    m = re.match(r"^https?://([a-z0-9]+)-openway\.", os.environ.get("DATAWAY_URL", ""))
    return f"https://{m.group(1)}-openapi.truewatch.com" if m else ""


def call(method: str, path: str, body: dict | None = None) -> dict:
    key, ep = api_key(), endpoint()
    if not key or not ep:
        sys.exit("FAIL API key or Open API endpoint missing: run scripts/check/check-credentials.sh")
    req = urllib.request.Request(
        ep + path,
        data=None if body is None else json.dumps(body).encode(),
        method=method,
        headers={"DF-API-KEY": key, "Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            out = json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        try:
            out = json.loads(e.read() or b"{}")
        except ValueError:
            out = {}
        out.setdefault("code", e.code)
    print(f"INFO traceId={out.get('traceId', '?')} {method} {path} code={out.get('code')} {out.get('errorCode', '')}",
          file=sys.stderr)
    return out


def ok(out: dict) -> bool:
    # A duplicate name answers HTTP 200 with success=true but code=409 and saves nothing: check code.
    return out.get("code") == 200 and out.get("success") is True


def name_problem(n: str) -> str:
    """Empty when n meets the team standard, else why not."""
    if NAME_RE.match(n or ""):
        return ""
    if "." in (n or ""):
        return f"'{n}': a dot is rejected by the platform (ft.InvalidMetricsName); split it, e.g. shop.checkout.orders -> measurement shop, field checkout_orders"
    return f"'{n}': metric and field names are lowercase letters, digits and underscore only (team standard)"


def check_names(*names: str) -> None:
    for n in names:
        why = name_problem(n)
        if why:
            sys.exit(f"FAIL name {why}")


def add_rule(a) -> int:
    check_names(a.metric, a.field)
    if a.delay not in RULE_DELAYS:
        sys.exit(f"FAIL --delay {a.delay}: the rule accepts only {RULE_DELAYS}")
    body = {
        "jsonScript": {
            "type": "logToMetric",
            "query": {"q": a.dql, "qtype": "dql", "qmode": "customQuery"},
            "metricInfo": {"every": "1m", "metric": a.metric, "metricField": a.field,
                           "unit": "custom/[\"custom\",\"count\"]", "desc": "first-mile chapter 5",
                           "delaySeconds": a.delay},
        },
        "extend": {},
        "skipRepeatNameCheck": False,
    }
    out = call("POST", "/api/v1/aggs_to_metric/add", body)
    if not ok(out):
        print(f"FAIL rule not created: code={out.get('code')} {out.get('errorCode', '')} {out.get('message', '')}")
        return 1
    print(f"PASS rule {out['content']['uuid']} writes M::{a.metric} field {a.field} (enabled, from now on, no backfill)")
    return 0


def add_monitor(a) -> int:
    check_names(a.metric, a.field)
    if a.delay < 120:
        print(f"INFO --delay {a.delay}: below 120 the newest minute is missing (0) or racing (60); see the runbook")
    dql = f"M::`{a.metric}`:(sum(`{a.field}`))"
    body = {
        "type": "trigger", "status": 0, "tags": ["tw-mile", "first-mile"], "alertPolicyUUIDs": [],
        "extend": {"isNeedCreateIssue": False, "issueLevelUUID": "", "needRecoverIssue": False},
        "jsonScript": {
            "type": "simpleCheck",
            "title": f"{a.title} = {{{{Result}}}}",
            "message": f"Generated metric {a.metric}.{a.field} summed over 5 minutes = {{{{Result}}}}",
            "every": "1m", "interval": 300, "delaySeconds": a.delay, "recoverNeedPeriodCount": 2,
            "disableCheckEndTime": False, "groupBy": [], "channels": [], "atAccounts": [], "atNoDataAccounts": [],
            "targets": [{"alias": "Result", "dql": dql, "qtype": "dql"}],
            "checkerOpt": {"infoEvent": False, "rules": [{"conditionLogic": "and", "status": "critical", "matchTimes": 1,
                           "conditions": [{"alias": "Result", "operator": ">=", "operands": [str(a.threshold)]}]}]},
        },
    }
    out = call("POST", "/api/v1/checker/add", body)
    if not ok(out):
        print(f"FAIL monitor not created: code={out.get('code')} {out.get('errorCode', '')} {out.get('message', '')}")
        return 1
    print(f"PASS monitor {out['content']['uuid']} '{a.title}' on {dql} >= {a.threshold}, delaySeconds {a.delay}")
    return 0


def kind_path(kind: str) -> str:
    return {"rule": "/api/v1/aggs_to_metric", "monitor": "/api/v1/checker"}[kind]


def get(a) -> int:
    out = call("GET", f"{kind_path(a.kind)}/{a.uuid}/get")
    print(json.dumps({"code": out.get("code"), "errorCode": out.get("errorCode"),
                      "jsonScript": (out.get("content") or {}).get("jsonScript")}, ensure_ascii=False, indent=1))
    return 0 if ok(out) else 1


def delete(a) -> int:
    out = call("POST", f"{kind_path(a.kind)}/delete", {"ruleUUIDs": [a.uuid]})
    gone = call("GET", f"{kind_path(a.kind)}/{a.uuid}/get")
    if ok(out) and not ok(gone):
        print(f"PASS {a.kind} {a.uuid} deleted (get now {gone.get('code')} {gone.get('errorCode', '')})")
        return 0
    print(f"FAIL {a.kind} {a.uuid}: delete code={out.get('code')}, get afterwards code={gone.get('code')}")
    return 1


def list_mine(_a) -> int:
    rules = call("GET", "/api/v1/aggs_to_metric/list?scriptType=logToMetric&search=tw_mile_&pageSize=100")
    rc = rules.get("content") or []
    for r in rc.get("data", []) if isinstance(rc, dict) else rc:
        if isinstance(r, dict):
            mi = (r.get("jsonScript") or {}).get("metricInfo", {})
            print(f"rule    {r.get('uuid')} M::{mi.get('metric')}.{mi.get('metricField')}")
    mons = call("GET", "/api/v1/checker/list?search=tw-mile-&pageSize=100")
    mc = mons.get("content") or []
    for m in mc.get("data", []) if isinstance(mc, dict) else mc:
        print(f"monitor {m.get('uuid')} {(m.get('jsonScript') or {}).get('title')}")
    return 0


# ---- count check: metric total over a closed window = the rule's own DQL as a log count ----

def owl_query(ns: str, start_ms: int, end_ms: int, dql: str) -> tuple[float | None, str, str]:
    """Run one DQL through owl.data.query; return (sum of the aggregate column, traceId, note)."""
    os.environ["OWL_TOKEN"] = api_key()
    params = json.dumps({"dql_namespace": ns, "start_time": start_ms, "end_time": end_ms, "query_text": dql})
    p = subprocess.run(["owl", "exec", "owl.data.query", "-f", "json", "-p", params],
                       capture_output=True, text=True, timeout=120)
    try:
        d = json.loads(p.stdout)
        data = json.loads(Path(d["file"]["absolutePath"]).read_text())
    except Exception as e:  # noqa: BLE001
        return None, "?", f"unreadable owl output ({type(e).__name__})"
    trace = (data.get("meta") or {}).get("trace_id", "?")
    body = data.get("data") or {}
    if body.get("partial") or body.get("sampling_required") or body.get("sample") not in (None, 1):
        return None, trace, f"result is partial or sampled (sample={body.get('sample')}): not comparable"
    total = 0.0
    for row in body.get("items") or []:
        nums = [v for k, v in row.items() if k != "time" and isinstance(v, (int, float))]
        if len(nums) != 1:
            return None, trace, f"expected one numeric column per row, got {row}"
        total += nums[0]
    return total, trace, ""


def strip_by(dql: str) -> str:
    return re.split(r"\s+BY\s+", dql, maxsplit=1, flags=re.IGNORECASE)[0]


def compare(metric_total: float | None, log_total: float | None) -> tuple[bool, str]:
    if metric_total is None or log_total is None:
        return False, "a query failed"
    if log_total == 0:
        return False, f"log count is 0 over the window (metric {metric_total:g}): nothing to compare, emit logs first"
    if metric_total == log_total:
        return True, f"metric total {metric_total:g} = log count {log_total:g}"
    return False, f"metric total {metric_total:g} != log count {log_total:g}"


def count(a) -> int:
    out = call("GET", f"/api/v1/aggs_to_metric/{a.uuid}/get")
    if not ok(out):
        print(f"FAIL rule {a.uuid} not readable (code {out.get('code')})")
        return 1
    js = out["content"]["jsonScript"]
    mi, q = js["metricInfo"], js["query"]["q"]
    if mi.get("every") != "1m":
        print(f"FAIL rule every={mi.get('every')}: this check assumes 1m points")
        return 1
    # Closed window: whole minutes, ending at least delaySeconds + 120 s ago so every minute is written.
    end = (int(time.time()) - int(mi.get("delaySeconds", 0)) - 120) // 60 * 60
    start = end - 60 * a.minutes
    created = int(out["content"].get("createAt") or 0)
    if start < created + 60:
        print(f"FAIL window starts {start - created}s after the rule was created: no backfill, wait {created + 60 - start}s")
        return 1
    bad = [name_problem(n) for n in (mi["metric"], mi["metricField"]) if name_problem(n)]
    for why in bad:
        print(f"FAIL name {why}")
    m_dql = f"M::`{mi['metric']}`:(sum(`{mi['metricField']}`))"
    l_dql = strip_by(q)
    m_total, m_trace, m_note = owl_query("M", start * 1000, end * 1000, m_dql)
    l_total, l_trace, l_note = owl_query("L", start * 1000, end * 1000, l_dql)
    window = f"[{time.strftime('%H:%M', time.localtime(start))}, {time.strftime('%H:%M', time.localtime(end))})"
    print(f"INFO window {window} local; metric {m_dql} traceId={m_trace}; log {l_dql} traceId={l_trace}")
    for note in (m_note, l_note):
        if note:
            print(f"INFO {note}")
    if a.plant and m_total is not None:
        m_total += a.plant
        print(f"INFO planted mismatch: metric total offset by {a.plant}")
    good, why = compare(m_total, l_total)
    print(f"{'PASS' if good else 'FAIL'} {window} {why}")
    return 0 if good and not bad else 1


def main() -> int:
    load_env()
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("add-rule")
    r.add_argument("--metric", default="tw_mile_logs")
    r.add_argument("--field", default="log_count")
    r.add_argument("--dql", default=DEFAULT_DQL)
    r.add_argument("--delay", type=int, default=60)
    r.set_defaults(fn=add_rule)
    m = sub.add_parser("add-monitor")
    m.add_argument("--metric", default="tw_mile_logs")
    m.add_argument("--field", default="log_count")
    m.add_argument("--threshold", type=int, required=True)
    m.add_argument("--delay", type=int, default=120)
    m.add_argument("--title", default="tw-mile-gm log count (5m)")
    m.set_defaults(fn=add_monitor)
    for name, fn in (("get", get), ("delete", delete)):
        p = sub.add_parser(name)
        p.add_argument("kind", choices=("rule", "monitor"))
        p.add_argument("uuid")
        p.set_defaults(fn=fn)
    sub.add_parser("list").set_defaults(fn=list_mine)
    c = sub.add_parser("count")
    c.add_argument("uuid")
    c.add_argument("--minutes", type=int, default=5)
    c.add_argument("--plant", type=float, default=0)
    c.set_defaults(fn=count)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    sys.exit(main())
