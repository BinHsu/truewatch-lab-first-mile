# Runbook — DataKit emit (ADR-0001 path 1, release v0.0.2)

Send one synthetic metric to TrueWatch **through local DataKit** (HTTP
`:9529` → DataWay). Companion to
[`dataway-emit.md`](dataway-emit.md) (direct DataWay) and
[`owl-cli-credentials.md`](owl-cli-credentials.md) §5 (`DK_DATAWAY`).

**Never paste** `TRUEWATCH_WORKSPACE_TOKEN` or full `DK_DATAWAY` into chat/git.

Official references:
- Docker deploy: https://docs.truewatch.com/datakit/datakit-docker-deploy/
- HTTP write API: https://docs.truewatch.com/datakit/apis/

---

## Prerequisites

1. Local `.env` with `DK_DATAWAY` = `${DATAWAY_URL}?token=${TRUEWATCH_WORKSPACE_TOKEN}`
   (credentials runbook §5). Site for this lab: **id1**.
2. **Docker Compose** (preferred). This lab host may lack Docker — Compose files
   are still the forker contract; host DataKit install is an optional fallback
   ([host install](https://docs.truewatch.com/datakit/datakit-install/)).
3. Python 3 on `PATH` for host emit (stdlib only), or the Compose `emit` image.

---

## Steps (Compose)

### 1. Load env / confirm DK_DATAWAY shape

```bash
cd /path/to/truewatch-lab-first-mile
set -a && source .env && set +a
# Expect host only + token query; do not echo the token
python3 - <<'PY'
import os, urllib.parse
u = os.environ.get("DK_DATAWAY") or ""
p = urllib.parse.urlsplit(u)
print(f"dk_dataway_host={p.scheme}://{p.netloc}")
print("dk_dataway_token=set" if "token=" in (p.query or "") else "MISSING token in DK_DATAWAY")
PY
```

#### 1a. Which workspace this lab reports to — and the demo-joint fallback

**Measured 2026-08-26.** `DK_DATAWAY` currently resolves to:

| | |
|---|---|
| host | `https://id1-openway.truewatch.com` |
| workspace | **`Bin workspace`** (`wksp_86efa08ae4f34892b…`) — the operator's **personal** space |
| identity check | that workspace's own DataWay token matches the one in `DK_DATAWAY` (compared by SHA-256 prefix, never printed) |

So anything this lab emits lands in a personal workspace, not a shared one. That is fine for
emit smoke tests; it is the wrong target when the point is a **shared** reproduction.

**Fallback target: the demo joint** — `id1-TrueWatch-JointDemo`
(`wksp_ab0ecfadd0c0424b9014a9fe4b51b241`, `customer: TW`, i.e. our own space, same `id1` region,
free to write/delete).

🔴 **It needs its own DataWay token — the two are different.** Measured: the two tokens'
SHA-256 prefixes differ (`1eefdfa0…` vs `4b55748d…`). Reusing this lab's token will not write
there. Get the right one (no secret belongs in this file):

```bash
# 1. workspace API key lives in ~/.config/truewatch/servers.json, entry id1-TrueWatch-JointDemo
# 2. that key -> the workspace's DataWay token, in content.token:
curl -sS -H "DF-API-KEY: <that key>"   https://id1-openapi.truewatch.com/api/v1/workspace/get | jq -r .content.token
```

⚠️ **Set the host as well, not only the token.** Measured the same day, same machine, same
minute: `id1-openway.truewatch.com` answered `/v1/ping` with **200** but rejected
`POST /v1/write/logging` with **403 `error code: 1010`** (Cloudflare-style interception, plain
text, not DataWay's JSON error shape); `id1-openway.guance.com` answered **200** for both.
They are two brand domains on the same backend.

🔴 **So `/v1/ping` is not a probe for writes** — a health check passing says nothing about the
write path, and the interception is intermittent. Prepare both domains and retry on the other
when a write returns 403 with a plain-text `1010`; do not go looking for a token problem.

⚠️ This section is a note only: it does not change `.env`, `docker-compose.yml`, or any default.
The lab was deliberately frozen (`bb4f926 Freeze the lab`), so switching target stays a
deliberate act by whoever needs it.

### 2. Start DataKit (profile `datakit`)

```bash
docker compose --profile datakit --env-file .env up -d datakit
docker compose --profile datakit --env-file .env ps
# Optional: docker compose --profile datakit --env-file .env exec datakit datakit monitor
```

Wait until healthy (`/v1/ping` on 9529). Image pin:
`pubrepo.truewatch.com/truewatch/datakit:2.7.1`.

Lab compose is **write-API oriented**: `ENV_DEFAULT_ENABLED_INPUTS=dk` only — no
privileged rootfs mounts. It is not a full host-metrics DataKit. Enabling `dk`
means TrueWatch will also receive DataKit **self-metrics** (measurement `dk`);
see [Extra measurement: `dk`](#extra-measurement-dk-datakit-self-metrics) below.

### 3. Dry-run emit (no POST)

Host Python (DataKit published on localhost:9529):

```bash
DATAKIT_URL=http://127.0.0.1:9529 EMIT_MODE=datakit python3 scripts/emit.py --dry-run
```

Compose (emitter reaches service name `datakit`):

```bash
docker compose --env-file .env run --rm -e EMIT_MODE=datakit emit --dry-run
```

Expect `emit_mode=datakit`, `metric_url=…/v1/write/metric`, measurement
`truewatch_lab_first_mile`, tag `path=datakit`, and `dry_run=1`.

### 4. Live emit

```bash
# Host:
DATAKIT_URL=http://127.0.0.1:9529 EMIT_MODE=datakit python3 scripts/emit.py
DATAKIT_URL=http://127.0.0.1:9529 EMIT_MODE=datakit python3 scripts/emit.py --also-log
# Compose:
docker compose --env-file .env run --rm -e EMIT_MODE=datakit emit
# Distinct Metrics points: --count 2 (5s default interval via emit.py)
```

Expect `metric_http_status` in 2xx and `metric_post=OK`.

Local DataKit write URLs do **not** carry the workspace token; DataKit uses
`ENV_DATAWAY` / `DK_DATAWAY` for the upstream hop.

### 5. See it in the console (Group B)

1. TrueWatch console → Metrics / Explorer (or Metric Analysis).
2. Measurement **`truewatch_lab_first_mile`**, tag **`path=datakit`**, field **`ping`**
   (lab default **`2.0`** via `lab_path_values.py`, not a large integer).
3. Widen time range 15–30 minutes if empty.
4. Still empty → check DataKit logs, `DK_DATAWAY` site match, and step 4 HTTP status.

**Comparing with `dataway`:** same measurement + field. In Metric Analysis use
**`by path`** (or filter `path=datakit` alone). Empty **`by Label`** + Avg merges both
paths into one series. Four-path console map:
[`README.md`](../../README.md#compare-all-four-in-the-web-console).

You will often also see a second measurement named **`dk`**. That is **not** the lab
emit — see the next section.

Optional OWL check (after Open API key is in `.env`):

```bash
set -a && source .env && set +a
export PATH="$HOME/.local/bin:$PATH"
# Discover measurements (expect truewatch_lab_first_mile and usually dk)
owl exec owl.metric.list mode=source
# Confirm lab points (adjust start_time/end_time to 13-digit ms covering the emit)
owl exec owl.data.query dql_namespace=M \
  start_time=<ms> end_time=<ms> \
  query_text="M::truewatch_lab_first_mile:(last(ping), count(ping)) { path = 'datakit' } [6h]"
```

`[VERIFIED]` 2026-08-04 on id1: two `path=datakit` points after live emit (then-current
value `ping=1`; lab default is now **2** via `scripts/lab_path_values.py`).
Compose emit; measurement `dk` present while the container was running.

---

## Extra measurement: `dk` (DataKit self-metrics)

| | Lab emit | DataKit self-metrics |
|---|---|---|
| Measurement | `truewatch_lab_first_mile` | **`dk`** |
| Who writes it | `scripts/emit_datakit.py` → `:9529/v1/write/…` | DataKit built-in **`dk` input** |
| Why it appears | You ran emit | Compose sets `ENV_DEFAULT_ENABLED_INPUTS=dk` |
| Typical fields | `ping` (float, default **`2.0`**) | Many `datakit_*` fields (CPU, mem, HTTP API, DataWay client, …) |
| Distinguishing tags on lab points | `path=datakit`, `service=lab-emitter` | N/A for lab series |

**Do not confuse** tag `__input_source=dk.http_api` on the lab series with
measurement `dk`. That tag only means the point entered TrueWatch **through
DataKit’s HTTP write API**; the measurement name is still
`truewatch_lab_first_mile`.

**Contrast with DataWay path:** direct `EMIT_MODE=dataway` does **not** create
measurement `dk`, because no DataKit process is running.

**Why keep `dk` enabled in this lab:** useful when triage-ing “local 2xx but
nothing upstream” (DataWay dial / HTTP API counters). To silence self-metrics,
set `ENV_DEFAULT_ENABLED_INPUTS` to empty (or remove `dk`) in
`docker-compose.yml` and recreate the container — then only your writes (and any
other inputs you enable) remain.

Example self-metric field names (non-exhaustive; discover live with
`owl exec owl.metric.list mode=field source=dk`):
`datakit_cpu_usage`, `datakit_golang_mem_usage`, `datakit_http_api_total`,
`datakit_dataway_*`. Large integers in the Metrics UI are often these fields,
not `ping`.

---

## What gets sent

### Lab emitter (what this runbook proves)

| Field | Value |
|---|---|
| Measurement | `truewatch_lab_first_mile` |
| Tags | `path=datakit`, `service=lab-emitter`, `env=lab` (DataKit may add `host`, `lab`, `__input_source`, …) |
| Field | `ping=<float>` (default **`2.0`** for datakit; see `scripts/lab_path_values.py`) |
| Local endpoint | `${DATAKIT_URL}/v1/write/metric` (default host `http://127.0.0.1:9529`) |
| Upstream | DataKit → `ENV_DATAWAY` (`DK_DATAWAY`) |

Synthetic demo data only.

### Side effect while DataKit is up

| Field | Value |
|---|---|
| Measurement | `dk` |
| Source | Built-in input enabled by `ENV_DEFAULT_ENABLED_INPUTS=dk` |
| Purpose | DataKit process / pipeline health — **not** the lab `ping` series |

---

## Env vars

| Var | Role |
|---|---|
| `DK_DATAWAY` | Required for Compose `datakit` → maps to `ENV_DATAWAY` |
| `DATAKIT_URL` | Emitter target; host default `http://127.0.0.1:9529`; Compose default `http://datakit:9529` |
| `EMIT_MODE` | Set to `datakit` (preferred; same as Compose `-e EMIT_MODE=…`) |

---

## Failure triage

| Symptom | Likely cause |
|---|---|
| `Cannot reach DataKit` | Container not up, wrong `DATAKIT_URL`, or port 9529 not published |
| Compose: `DK_DATAWAY` unset | Fill `.env` per credentials §5; use `--profile datakit` |
| Local 2xx but nothing in Explorer | Bad/mismatched `DK_DATAWAY` site/token; check DataKit monitor/logs |
| Console shows large numbers (e.g. tens of thousands) but no `ping=1` | Likely viewing measurement **`dk`** / a `datakit_*` field — switch to `truewatch_lab_first_mile` + field `ping` + tag `path=datakit` |
| Healthcheck failing | Image pull / start_period; `docker compose … logs datakit` |
| Still `NOT-IMPLEMENTED` | Old checkout — need `scripts/emit_datakit.py` from v0.0.2+ |
| DataKit DEBUG logs show full DataWay URL | Token may appear in `/var/log/datakit/log` or `docker compose logs` — redact before sharing; logs live in the container writable layer unless you mount a volume |

---

## Related

- Direct DataWay (no DataKit): [`dataway-emit.md`](dataway-emit.md)
- Credentials: [`owl-cli-credentials.md`](owl-cli-credentials.md) §5
- Status: [`../handoff/CURRENT.md`](../handoff/CURRENT.md)
