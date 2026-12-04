# truewatch-lab-first-mile

Public **PDSA lab**: prove a synthetic **first-mile** loop into TrueWatch —

**emit → DataKit and/or DataWay → Metrics / APM (Explorer or OWL) → optional alert/dashboard.**

Checkpoint tags: **[v0.1.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.1.0)** (paths + UT/CI),
**[v0.1.1](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.1.1)** (forker docs),
**[v0.2.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.2.0)** (TF closed loop + N3 email),
**[v0.3.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.3.0)** (OWL + Tobylike MCP),
**v0.4.0** (course chapters 1-5 and their checks).

**Status and next action live only in [`docs/handoff/CURRENT.md`](docs/handoff/CURRENT.md)** — not here.

---

## Course: chapters 1-5

This lab is **chapters 1-5** of a self-paced course for new colleagues, customers and anyone curious.
The course continues in the middle-mile lab, **[BinHsu/truewatch-lab-flowports](https://github.com/BinHsu/truewatch-lab-flowports)**.
A chapter is one self-paced unit; if you follow the course as a new hire, take one per working day.
Everything uses public documentation: you bring **your own** TrueWatch workspace, API key and DataWay
token, and this lab only organises the steps.

| Chapter | Tag | Goal | Checks | Day page (middle-mile) |
|---|---|---|---|---|
| 1 | [v0.0.1](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.1) | DataWay: write one metric (and a log) over HTTP straight to your workspace and find it again | `check-credentials`, `check-clean`, `load-ramp` (`EMIT_MODE=dataway`), `verify-empty` | [Day 1](https://github.com/BinHsu/truewatch-lab-flowports/blob/main/docs/days/day01.md) |
| 2 | [v0.0.2](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.2) | DataKit in front: the same line protocol through a local DataKit, which forwards | `check-clean`, `load-ramp` (`EMIT_MODE=datakit`), `verify-empty` | [Day 2](https://github.com/BinHsu/truewatch-lab-flowports/blob/main/docs/days/day02.md) |
| 3 | [v0.0.3](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.3) | A DDTrace span and a DogStatsD metric through DataKit | `check-clean`, `verify-empty`; find the span in APM by hand | [Day 3](https://github.com/BinHsu/truewatch-lab-flowports/blob/main/docs/days/day03.md) |
| 4 | [v0.0.4](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.4), [v0.1.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.1.0), [v0.1.1](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.1.1) | OpenTelemetry (OTLP metric + span) through DataKit; test what you send | `check-clean`, `scripts/run-emit-payload-tests.sh` (no skips), `verify-empty` | [Day 4](https://github.com/BinHsu/truewatch-lab-flowports/blob/main/docs/days/day04.md) |
| 5 | [v0.2.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.2.0), [v0.3.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.3.0) | Monitor, alert policy, email and dashboard as Terraform; then read-only queries over MCP; then a generated metric (log count -> metric -> monitor, [runbook](docs/runbooks/monitor-dashboard-tf.md#generated-metrics-log---metric---monitor-chapter-5-last-step)) | `check-clean`; fault inject fires one event; `gm-count` (metric total = log count); `terraform destroy`, `gm.py delete`, then `verify-empty` | [Day 5](https://github.com/BinHsu/truewatch-lab-flowports/blob/main/docs/days/day05.md) |

A tag shows the lab as it was when that chapter shipped. The check scripts arrived in v0.4.0: run
them from `main` whichever chapter you are on.

### What you need and where to find it

| Item | `.env` variable | Where in the console | Public doc |
|---|---|---|---|
| A TrueWatch workspace and its **site** | — (the site picks every host below) | Manage → Workspace Settings → Basic Information → Site | [Workspace settings](https://docs.truewatch.com/management/settings/) |
| **API Key** (the Secret, not the Key ID; not a Client Token) | `TRUEWATCH_API_KEY`, same value in `OWL_TOKEN` and `OWL_API_KEY` | Management → API Key Management → Create Key | [API Key management](https://docs.truewatch.com/management/api-key/) |
| **OpenAPI host** for your site | `TRUEWATCH_END_POINT` (optional; derived from `DATAWAY_URL` when empty) | — | [Open API: hosts per site](https://docs.truewatch.com/open-api/) |
| **DataWay token** (workspace token) | `TRUEWATCH_WORKSPACE_TOKEN` (and inside `DK_DATAWAY`) | Manage → Workspace Settings → Token | [Workspace settings](https://docs.truewatch.com/management/settings/) |
| **DataWay URL** | `DATAWAY_URL`, `DK_DATAWAY` | Integrations → DataKit (the install command contains it) | [Getting started](https://docs.truewatch.com/getting-started/), [DataKit install](https://docs.truewatch.com/datakit/datakit-install/) |
| **owl CLI** | — (on `PATH`) | — | [Install owl](https://docs.truewatch.com/owl/install-owl/) |
| Git + **Docker** (or Colima) | — | — | keeps the host pip-clean ([ADR-0002](docs/ADR/0002-release-tags-and-emit-mode.md)) |

Step by step, with the gotchas: [`docs/runbooks/owl-cli-credentials.md`](docs/runbooks/owl-cli-credentials.md)
(OWL API key ≠ Workspace Token ≠ RUM Client Token ≠ member `acnt_…`).

```bash
git clone https://github.com/BinHsu/truewatch-lab-first-mile.git
cd truewatch-lab-first-mile
git config core.hooksPath .githooks
cp .env.example .env   # then fill your own credentials (never commit .env)
bash scripts/check/check-credentials.sh
```

`check-credentials` passes when owl is installed, your API key is accepted (it prints the
**workspace name** only, never a key, token or id), and your DataWay token belongs to that same
workspace. A missing or wrong item fails with the `.env` field named.

### The four checks

Same form as the middle-mile lab: one `PASS …` / `FAIL …` line per item, then
`RESULT PASS <check>` or `RESULT FAIL <check> (<n> failing checks)`; exit 0 only on `RESULT PASS`.

| Script | When | What passes |
|---|---|---|
| `scripts/check/check-credentials.sh` | Chapter 1, before any emit | owl present; API key accepted; DataWay token from the same workspace |
| `scripts/check/check-clean.sh` | Before a chapter | Docker answers; no container, volume, network or image of this lab's Compose project is left |
| `scripts/check/load-ramp.sh [counts…]` | After the chapter's emit works | For each step (default `5 50`, at most 50 each), points sent = points found in your workspace under that step's `run=` marker |
| `scripts/check/verify-empty.sh` | After teardown | Same inventory as `check-clean`, all empty |
| `scripts/check/gm-count.sh <rule_uuid> [minutes]` | Chapter 5, 10 minutes after the generated-metric rule | Metric total over a closed window = the rule's own DQL as a log count; metric and field names lowercase + underscore. `--self-test` runs offline |

Teardown before `verify-empty` (`--rmi all` also removes the pinned DataKit image, which other
projects of yours may share):

```bash
docker compose --profile datakit down --volumes --rmi all
bash scripts/check/verify-empty.sh
```

**First emit minimum:** `TRUEWATCH_WORKSPACE_TOKEN` + `DATAWAY_URL` in `.env`
(credentials §5). OWL / MCP / `LAB_ALERT_*` are optional until you need them; `load-ramp` needs the
API key because it reads the rows back.

---

## Four ingest paths (the lab’s core)

One emitter entrypoint: `scripts/emit.py`. Prefer **`EMIT_MODE`** (env) — same shape as
Compose / cloud. Optional `--mode` still overrides if you pass it.
Modes are **not** four ways to send the same LP `ping` — wire formats differ.

```text
                    ┌─────────────────────────────────────────┐
  lab emitter       │  EMIT_MODE = dataway | datakit |        │
  (Compose `emit`   │               ddtrace | otel            │
   or host python)  └────────────┬────────────────────────────┘
                                 │
         ┌───────────────────────┼───────────────────────┐
         │                       │                       │
         ▼                       ▼                       ▼
   ┌───────────┐          ┌────────────┐          ┌────────────┐
   │ DataWay   │          │  DataKit   │          │  DataKit   │
   │ openway   │          │  :9529     │          │  + inputs  │
   │ /v1/write │          │  /v1/write │          │  ddtrace / │
   │  (LP)     │          │  (LP)      │          │  statsd /  │
   └─────┬─────┘          └─────┬──────┘          │  otel      │
         │                      │                 └──────┬─────┘
         │                      │                        │
         └──────────────────────┴────────────────────────┘
                                 │
                                 ▼
                        TrueWatch workspace
                     Metrics (M)  ·  APM (T)
```

| Mode | Tag | What leaves the emitter | Typical hop | You prove |
|---|---|---|---|---|
| `dataway` | [v0.0.1](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.1) | Line protocol metric (+ optional log) | **Direct** HTTPS → DataWay | `path=dataway` in Metrics |
| `datakit` | [v0.0.2](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.2) | Same LP shape | Local DataKit `:9529` → DataWay | `path=datakit` in Metrics |
| `ddtrace` | [v0.0.3](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.3) | **StatsD metric + DDTrace span** | DataKit `statsd` + `ddtrace` | Metrics + APM `trace_id` |
| `otel` | [v0.0.4](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.4) | **OTLP metric + OTLP span** (protobuf) | DataKit `opentelemetry` | Metrics + APM (`lab.otel.ping`) |

Decisions: [ADR-0001](docs/ADR/0001-three-ingest-paths.md), [ADR-0002](docs/ADR/0002-release-tags-and-emit-mode.md), [ADR-0003](docs/ADR/0003-otel-trace-path.md).

### Compare all four in the web console

After emitting each mode (lab defaults **1 / 2 / 3 / 4** by path — see
`scripts/lab_path_values.py`), open TrueWatch → **Metrics** →
**Explorer** or **Metric Analysis**. The four paths do **not** share one metric name:

| Path | Measurement | Field | Default value | Distinguish with |
|---|---|---|---|---|
| `dataway` | `truewatch_lab_first_mile` | `ping` | **1** | tag **`path=dataway`** |
| `datakit` | `truewatch_lab_first_mile` | `ping` | **2** | tag **`path=datakit`** |
| `ddtrace` | `truewatch` | `lab_first_mile_ping` | **3** | tag **`path=ddtrace`** |
| `otel` | `otel_service` | `truewatch_lab_first_mile.ping` | **4** | tag **`path=otel`** |

**`dataway` and `datakit` share one measurement.** In Metric Analysis, if you query
`truewatch_lab_first_mile` → `ping` with **Avg** and leave **`by Label` empty**, both
paths collapse into **one** series (looks like a single failure). Set **`by path`**, or
filter `path=dataway` / `path=datakit` separately. That is intentional (same semantic
metric + tags), not four differently named metrics.

**Stagger for the board:** same-second emits still stack on the x-axis. Prefer:

```bash
set -a && source .env && set +a
bash scripts/emit-dashboard-demo.sh          # uses path defaults + ~8s between paths
# bash scripts/emit-dashboard-demo.sh --interval 10
```

Fault inject stays **`--value 900`** (monitor `>=900`). Override any default with
`--value` when needed.

Ignore measurement **`dk`** (DataKit self-metrics). APM spans for `ddtrace` / `otel`:
service **`lab-emitter`** (`lab.ddtrace.ping` / `lab.otel.ping`).

Per-path console steps: runbooks linked under [Quick commands](#quick-commands).

### Suggested fork order

1. Credentials → `.env` — **§5 ingest first** (Workspace Token + DataWay)
2. **`dataway`** (no DataKit container) — fastest smoke  
   Host fallback (no Docker): `EMIT_MODE=dataway python3 scripts/emit.py` after `source .env`
3. Start DataKit profile → **`datakit`**
4. Same DataKit → **`ddtrace`**, then **`otel`** (dual metric+span)
5. Verify: OWL DQL **preferred** when `owl` is installed; **Console alone** is enough to prove emit
6. Optional later: TF closed loop, MCP dual smoke (their runbooks)

---

## Quick commands

```bash
# Portable contract tests (Docker; no host pip)
bash scripts/run-emit-payload-tests.sh

# Load credentials (never commit .env)
set -a && source .env && set +a

# No Docker? DataWay on host Python is enough for the first smoke:
#   EMIT_MODE=dataway python3 scripts/emit.py

# Mode selection: set EMIT_MODE (compose/K8s-style). Optional CLI --mode still works
# but docs prefer the env form.
#
# --dry-run: print assembled URL/payloads only (no POST / no UDP). All four modes:
#   docker compose --env-file .env run --rm -e EMIT_MODE=dataway emit --dry-run
#   docker compose --env-file .env run --rm -e EMIT_MODE=datakit emit --dry-run
#   docker compose --env-file .env run --rm -e EMIT_MODE=ddtrace emit --dry-run
#   docker compose --env-file .env run --rm -e EMIT_MODE=otel emit --dry-run

# Live verify — DataWay only (do NOT use --profile datakit → no DataKit container)
EMIT_MODE=dataway python3 scripts/emit.py
docker compose --env-file .env run --rm -e EMIT_MODE=dataway emit

# Live verify — DataKit / DDTrace / OTel (explicitly enable the datakit profile)
docker compose --profile datakit --env-file .env up -d datakit
docker compose --env-file .env build emit
docker compose --env-file .env run --rm -e EMIT_MODE=datakit emit
docker compose --env-file .env run --rm -e EMIT_MODE=ddtrace emit
docker compose --env-file .env run --rm -e EMIT_MODE=otel emit

# Console-friendly: two metric points ≥5s apart (any mode; example otel)
docker compose --env-file .env run --rm -e EMIT_MODE=otel emit --count 2
```

Per-path steps (OWL verify, Console, gotchas):

| Path | Runbook |
|---|---|
| Credentials | [`docs/runbooks/owl-cli-credentials.md`](docs/runbooks/owl-cli-credentials.md) |
| DataWay | [`docs/runbooks/dataway-emit.md`](docs/runbooks/dataway-emit.md) |
| DataKit | [`docs/runbooks/datakit-emit.md`](docs/runbooks/datakit-emit.md) |
| DDTrace | [`docs/runbooks/ddtrace-emit.md`](docs/runbooks/ddtrace-emit.md) |
| OTel | [`docs/runbooks/otel-emit.md`](docs/runbooks/otel-emit.md) |
| MCP (OWL + Tobylike) | [`docs/runbooks/owl-mcp-cursor.md`](docs/runbooks/owl-mcp-cursor.md) |
| TF closed loop (monitors / dashboard / N3) | [`docs/runbooks/monitor-dashboard-tf.md`](docs/runbooks/monitor-dashboard-tf.md) |

Glossary (Metrics / APM / RUM / `trace_id`): [`docs/observability-glossary.md`](docs/observability-glossary.md)  
OWL / MCP rules: [`docs/truewatch-owl.md`](docs/truewatch-owl.md)  
TrueWatch tips (mailGroup id, `is_public`, `by path`, MCP gotchas, …): [`docs/truewatch-tips.md`](docs/truewatch-tips.md)  
Release history: [`CHANGELOG.md`](CHANGELOG.md). Next action: [`docs/handoff/CURRENT.md`](docs/handoff/CURRENT.md).

---

## Security harness

Inherited from [`BinHsu/aegis-template`](https://github.com/BinHsu/aegis-template): Rule → Execution → Verification.  
See [`docs/SECURITY_PRACTICES.md`](docs/SECURITY_PRACTICES.md), `SECURITY.md`, `AGENTS.md`, `.githooks/`, `.github/workflows/security-checks.yml`.

## License / visibility

Public learning lab. **Synthetic data only** — no customer payloads, no real secrets in git.
