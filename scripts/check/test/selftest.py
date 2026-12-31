#!/usr/bin/env python3
"""Offline self-test of check-credentials.sh, load-ramp.sh and gm-count.sh. No network, no workspace: a local HTTP server stands in for
DataWay and the Open API, a small script for owl. Run: python3 scripts/check/test/selftest.py

It covers the three ways to read data back (workspace API key; a key that only owl accepts, or owl's own login; by hand)
and shows that each check still fails when it should: wrong token, token of another workspace, broken key, a lost point.
A by-hand run must never print RESULT PASS and must not exit 0.
"""
import http.server
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import urllib.parse

REPO = pathlib.Path(__file__).resolve().parents[3]
MINE, OTHER = "tkn_mine", "tkn_other"   # tokens of two workspaces; the keys below read the first one
store = []                               # (token, run marker) of every accepted point
drop = {"n": 0}                          # lose this many points (accepted, never stored)
results = []


class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def answer(self, code, body):
        self.send_response(code)
        self.end_headers()
        self.wfile.write(json.dumps(body).encode())

    def do_POST(self):  # DataWay
        body = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode()
        tok = urllib.parse.parse_qs(urllib.parse.urlsplit(self.path).query).get("token", [""])[0]
        if tok not in (MINE, OTHER):
            return self.answer(403, {"error_code": "kodo.tokenNotFound"})
        m = re.search(r"run=([\w-]+)", body)
        if drop["n"]:
            drop["n"] -= 1
        else:
            store.append((tok, m[1] if m else ""))
        self.answer(200, {})

    def do_GET(self):  # Open API workspace/get, and the count for the fake owl
        u = urllib.parse.urlsplit(self.path)
        if u.path == "/count":
            run = urllib.parse.parse_qs(u.query)["run"][0]
            return self.answer(200, {"n": sum(1 for t, r in store if t == MINE and r == run)})
        key = self.headers.get("DF-API-KEY")
        if key == "workspacekey":
            return self.answer(200, {"content": {"name": "Test workspace", "token": MINE}})
        if key == "narrowkey":
            return self.answer(200, {"content": {"name": "Test workspace"}})
        self.answer(401, {"errorCode": "ft.InvalidAPIKey"})


OWL = """#!/usr/bin/env python3
import json, os, re, sys, urllib.request
if sys.argv[1:2] == ["--version"]: print("owl fake"); sys.exit()
if os.environ.get("OWL_TOKEN", "") not in os.environ["FAKE_OWL_KEYS"].split(","): sys.exit(1)
q = json.loads(sys.argv[sys.argv.index("-p") + 1])["query_text"]
n = json.load(urllib.request.urlopen(os.environ["FAKE_URL"] + "/count?run=" + re.search(r"run = '([^']+)'", q)[1]))["n"]
f = os.environ["FAKE_DIR"] + "/owl.json"
shape = os.environ.get("FAKE_SHAPE", "items")
data = {"items": {"items": [{"count(ping)": n, "time": 1}] if n else []}, "series": {"series": [{"values": [[0, n]]}] if n else []},
        "other": {"rows": [n]}}[shape]
json.dump({"data": data}, open(f, "w"))
print(json.dumps({"file": {"absolutePath": f}}))
"""


def check(name, ok, out):
    results.append(ok)
    print(("PASS " if ok else "FAIL ") + name + ("" if ok else "\n" + out[-2500:]))


srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
threading.Thread(target=srv.serve_forever, daemon=True).start()
URL = f"http://127.0.0.1:{srv.server_port}"
tmp = tempfile.mkdtemp(prefix="check-selftest-")
os.mkdir(tmp + "/bin")
pathlib.Path(tmp + "/bin/owl").write_text(OWL)
os.chmod(tmp + "/bin/owl", 0o755)


def run(script, args=(), key="", token=MINE, owl=True, owl_keys="", **env):
    e = {"PATH": (tmp + "/bin:" if owl else "") + os.path.dirname(sys.executable) + ":/usr/bin:/bin", "HOME": tmp,
         "ENV_FILE": "/dev/null", "DATAWAY_URL": URL, "TRUEWATCH_END_POINT": URL, "TRUEWATCH_WORKSPACE_TOKEN": token,
         "TRUEWATCH_API_KEY": key, "FAKE_URL": URL, "FAKE_DIR": tmp, "FAKE_OWL_KEYS": owl_keys,
         "CRED_SETTLE_SEC": "0", "RAMP_SETTLE_SEC": "0", "RAMP_INTERVAL_SEC": "0", **env}
    r = subprocess.run(["bash", str(REPO / "scripts/check" / script), *args], env=e, capture_output=True, text=True, timeout=120)
    return r.returncode, r.stdout + r.stderr


C, L = "check-credentials.sh", "load-ramp.sh"
try:
    n0 = len(store)
    code, out = run(C, key="workspacekey", owl_keys="workspacekey")
    check("workspace key: PASS through the Open API, nothing written", code == 0 and "RESULT PASS" in out and len(store) == n0, out)
    code, out = run(C, key="personalkey", owl_keys="personalkey")
    check("key that only owl accepts (Free Plan): PASS by write and read-back", code == 0 and "read back with your key" in out, out)
    code, out = run(C, key="narrowkey", owl_keys="narrowkey")
    check("key that cannot read the token: PASS by write and read-back", code == 0 and "role too narrow" in out, out)
    code, out = run(C, owl_keys="x,")   # an empty OWL_TOKEN is accepted: owl has its own login
    check("no key, owl logged in by itself: PASS by write and read-back", code == 0 and "RESULT PASS" in out, out)
    code, out = run(C, owl=False, LAB_NO_API_KEY="1")
    check("LAB_NO_API_KEY=1: BY-HAND with the query and the number, exit 3, no RESULT PASS",
          code == 3 and "RESULT BY-HAND" in out and "RESULT PASS" not in out and "run = 'cred-" in out and "console: 1" in out, out)
    code, out = run(C, owl_keys="x")
    check("no key and nothing said about it: FAIL that names the three ways", code == 1 and "LAB_NO_API_KEY=1" in out, out)
    code, out = run(C, key="broken", owl_keys="x", LAB_NO_API_KEY="1")
    check("a broken key: FAIL, also with LAB_NO_API_KEY=1", code == 1 and "neither by the Open API nor by owl" in out, out)
    code, out = run(C, token="tkn_wrong", owl=False, LAB_NO_API_KEY="1")
    check("a wrong token by hand: FAIL (DataWay refuses)", code == 1 and "DataWay refuses" in out, out)
    for k in ("personalkey", "workspacekey"):
        code, out = run(C, key=k, token=OTHER, owl_keys=k)
        check(f"token of another workspace ({k}): FAIL", code == 1 and "different workspaces" in out, out)

    code, out = run(L, ["3", "4"], key="personalkey", owl_keys="personalkey")
    check("load-ramp with a key: sent = found, RESULT PASS", code == 0 and "sent 3 = found 3" in out and "sent 4 = found 4" in out, out)
    code, out = run(L, ["3"], key="personalkey", owl_keys="personalkey", FAKE_SHAPE="series")
    check("load-ramp, owl answers in the older shape: RESULT PASS", code == 0 and "sent 3 = found 3" in out, out)
    n0 = len(store)
    code, out = run(L, ["3"], key="personalkey", owl_keys="personalkey", FAKE_SHAPE="other")
    check("load-ramp, owl answers in an unknown shape: FAIL before anything is sent, not a count of 0", code == 1 and len(store) == n0, out)
    drop["n"] = 1
    code, out = run(L, ["3"], key="personalkey", owl_keys="personalkey")
    check("load-ramp, one point lost: FAIL", code == 1 and "found 2" in out, out)
    n0 = len(store)
    code, out = run(L, ["3", "4"], owl=False, LAB_NO_API_KEY="1")
    check("load-ramp by hand: both steps sent, expected numbers printed, exit 3, no RESULT PASS",
          code == 3 and len(store) - n0 == 7 and "console: 3" in out and "console: 4" in out and "RESULT PASS" not in out
          and "PASS step" not in out, out)
    n0 = len(store)
    code, out = run(L, ["3"], owl_keys="x")
    check("load-ramp without any way to read back: FAIL, nothing sent", code == 1 and len(store) == n0, out)
    # A tag belongs to the kind of object that used it first (400 ft.TagScopeMismatch, 2026-12-31).
    tf = REPO / "terraform"
    dash = set(re.findall(r'"([^"]+)"', re.search(r"tag_names = \[(.*?)\]", (tf / "dashboard.tf").read_text(), re.S)[1]))
    mon = set(re.findall(r'"([^"]+)"', re.search(r"^  tags\s*=\s*\[(.*?)\]", (tf / "monitor.tf").read_text(), re.S | re.M)[1]))
    check("chapter 5: dashboard and monitors share no tag", bool(dash) and bool(mon) and not dash & mon, f"{dash} {mon}")
    # gm-count --self-test in a copy: green as shipped, red when gm.py cannot even be loaded.
    copy = pathlib.Path(tmp) / "gm" / "scripts"
    shutil.copytree(REPO / "scripts", copy)
    for name, extra, want, line in (("as shipped: PASS", "", 0, "RESULT PASS"),
                                    ("with a gm.py that crashes on load: FAIL", "\nraise RuntimeError('planted')\n", 1, "RESULT FAIL")):
        with open(copy / "gm.py", "a") as f:
            f.write(extra)
        r = subprocess.run(["bash", str(copy / "check/gm-count.sh"), "--self-test"], capture_output=True, text=True, timeout=60)
        check(f"gm-count --self-test {name}", r.returncode == want and line in r.stdout, r.stdout + r.stderr)
finally:
    srv.shutdown()
    shutil.rmtree(tmp)
bad = results.count(False)
print(f"RESULT {'PASS' if not bad else 'FAIL'} check selftest ({len(results)} checks, {bad} failing)")
sys.exit(1 if bad else 0)
