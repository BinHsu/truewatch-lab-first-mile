# truewatch-lab-first-mile

Public **PDSA lab**: prove a synthetic **first-mile** loop into TrueWatch —

**emit → DataKit and/or DataWay → Metrics / APM (Explorer or OWL) → optional alert/dashboard.**

Checkpoint tags: **[v0.1.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.1.0)** (paths + UT/CI),
**[v0.1.1](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.1.1)** (forker docs),
**[v0.2.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.2.0)** (TF closed loop + N3 email),
**[v0.3.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.3.0)** (OWL + Tobylike MCP),
**[v0.4.0](https://github.com/BinHsu/truewatch-lab-first-mile/tree/v0.4.0)** (course chapters 1-5 and their checks),
**[v0.4.1](https://github.com/BinHsu/truewatch-lab-first-mile/tree/v0.4.1)** (chapter commands, generated metric),
**[v0.4.2](https://github.com/BinHsu/truewatch-lab-first-mile/tree/v0.4.2)** (links to the middle-mile lab under its new name),
**[v0.4.3](https://github.com/BinHsu/truewatch-lab-first-mile/tree/v0.4.3)** (chapter 5: how many events and emails to expect).

**Status and next action live only in [`docs/handoff/CURRENT.md`](docs/handoff/CURRENT.md)** — not here.

---

## Course: chapters 1-5

This lab is **chapters 1-5** of a self-paced course for new colleagues, customers and anyone curious.
The course continues in the middle-mile lab, **[BinHsu/truewatch-lab-middle-mile](https://github.com/BinHsu/truewatch-lab-middle-mile)**.
A chapter is one self-paced unit; if you follow the course as a new hire, take one per working day.
Everything uses public documentation: you bring **your own** TrueWatch workspace, API key and DataWay
token, and this lab only organises the steps. If something does not work, please tell us: open an [issue](https://github.com/BinHsu/truewatch-lab-first-mile/issues) with what you did
and what you saw.

| Chapter | Tag | Goal | Checks | Day page (middle-mile) |
|---|---|---|---|---|
| 1 | [v0.0.1](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.1) | DataWay: write one metric (and a log) over HTTP straight to your workspace and find it again | `check-credentials`, `check-clean`, `load-ramp` (`EMIT_MODE=dataway`), `verify-empty` | [Day 1](https://github.com/BinHsu/truewatch-lab-middle-mile/blob/main/docs/days/day01.md) |
| 2 | [v0.0.2](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.2) | DataKit in front: the same line protocol through a local DataKit, which forwards | `check-clean`, `load-ramp` (`EMIT_MODE=datakit`), `verify-empty` | [Day 2](https://github.com/BinHsu/truewatch-lab-middle-mile/blob/main/docs/days/day02.md) |
| 3 | [v0.0.3](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.3) | A DDTrace span and a DogStatsD metric through DataKit | `check-clean`, `verify-empty`; find the span in APM by hand | [Day 3](https://github.com/BinHsu/truewatch-lab-middle-mile/blob/main/docs/days/day03.md) |
| 4 | [v0.0.4](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.0.4), [v0.1.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.1.0), [v0.1.1](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.1.1) | OpenTelemetry (OTLP metric + span) through DataKit; test what you send | `check-clean`, `scripts/run-emit-payload-tests.sh` (no skips), `verify-empty` | [Day 4](https://github.com/BinHsu/truewatch-lab-middle-mile/blob/main/docs/days/day04.md) |
| 5 | [v0.2.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.2.0), [v0.3.0](https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.3.0) | Monitor, alert policy, email and dashboard as Terraform; then read-only queries over MCP; then a generated metric (log count -> metric -> monitor, [runbook](docs/runbooks/monitor-dashboard-tf.md#generated-metrics-log---metric---monitor-chapter-5-last-step)) | `check-clean`; fault inject brings one email, and a critical event each minute for about 5 minutes; `gm-count` (metric total = log count); `terraform destroy`, `gm.py delete`, then `verify-empty` | [Day 5](https://github.com/BinHsu/truewatch-lab-middle-mile/blob/main/docs/days/day05.md) |

A tag shows the lab as it was when that chapter shipped; it is there to look back at. **Work on `main`**
in every chapter: the check scripts arrived in v0.4.0 and do not exist in the earlier tags.

### What you need and where to find it

| Item | `.env` variable | Where in the console | Public doc |
|---|---|---|---|
| A **TrueWatch workspace**, you as Owner or Administrator. The free one is enough to start: [sign up](https://auth.truewatch.com/businessRegister). A Commercial Plan workspace works too and has fewer limits. If something on the free account does not work, please tell us: open an [issue](https://github.com/BinHsu/truewatch-lab-first-mile/issues) with what you did and what you saw (never a key or token). | — (its **site** picks every host below) | Manage → Workspace Settings → Basic Information → Site | [Workspace settings](https://docs.truewatch.com/management/settings/) |
| **API key.** Free Plan: your **personal API key**. Commercial Plan: a workspace API key with the role Administrator (the Secret, not the Key ID; not a Client Token) | `TRUEWATCH_API_KEY`, same value in `OWL_TOKEN` and `OWL_API_KEY` | Free: your avatar (top right) → Personal API Key. Commercial: Management → API Key Management → Create Key | [owl and the Free Plan](https://docs.truewatch.com/owl/), [API Key management](https://docs.truewatch.com/management/api-key/) |
| **OpenAPI host** for your site | `TRUEWATCH_END_POINT` (optional; derived from `DATAWAY_URL` when empty) | — | [Open API: hosts per site](https://docs.truewatch.com/open-api/) |
| **DataWay token** (the workspace **default** token, starts with `tkn_`) | `TRUEWATCH_WORKSPACE_TOKEN` (and inside `DK_DATAWAY`) | Manage → Workspace Settings → Token → Manage Token / View Token | [Workspace token](https://docs.truewatch.com/management/token/) |
| **DataWay URL** | `DATAWAY_URL`, `DK_DATAWAY` | Integrations → DataKit (the install command contains it) | [Getting started](https://docs.truewatch.com/getting-started/), [DataKit install](https://docs.truewatch.com/datakit/datakit-install/) |
| **owl CLI** | — (on `PATH`) | — | [Install owl](https://docs.truewatch.com/owl/install-owl/) |
| **git**, **Python 3**, **Docker with Compose v2** (Docker Desktop, or Colima with the `docker` and `docker-compose` packages) | — | — | On a Mac, `xcode-select --install` brings git and Python 3. On Windows, work inside WSL 2: every script is bash |
| **Terraform** (chapter 5 only) | — | — | [Install Terraform](https://developer.hashicorp.com/terraform/install) |

Step by step, with the gotchas: [`docs/runbooks/owl-cli-credentials.md`](docs/runbooks/owl-cli-credentials.md)
(OWL API key ≠ Workspace Token ≠ RUM Client Token ≠ member `acnt_…`).

```bash
git clone https://github.com/BinHsu/truewatch-lab-first-mile.git
cd truewatch-lab-first-mile
git config core.hooksPath .githooks
cp .env.example .env   # then uncomment and fill the first eight lines (never commit .env)
```

Now install owl ([runbook §6](docs/runbooks/owl-cli-credentials.md#6-install-owl-cli-and-verify-forker-checklist),
steps A to C; it reads the values you just put into `.env`), then:

```bash
bash scripts/check/check-credentials.sh   # RESULT PASS check-credentials
```

`check-credentials` asks the Open API whether your key and your DataWay token belong to the same workspace (it prints the
**workspace name** only, never a key, token or id). Where the Open API does not take your key, it writes one point with the
token and reads it back with owl: found means same workspace. A wrong item fails with the `.env` field named.

**No key at all?** Set `LAB_NO_API_KEY=1` in `.env`; you do not need owl then. The checks send the points and print the query
and the number you should see in the console (Shortcut → Query Tools, `Alt+Q` or `Option+Q`). They end in
`RESULT BY-HAND`, never in `RESULT PASS`: the comparison is yours.

### What the Free Plan covers

| Chapters | On the Free Plan |
|---|---|
| 1-4 | everything. owl works with a personal API key on the Free Plan ([docs](https://docs.truewatch.com/owl/)), so the checks should read back by themselves; without a key you compare by hand |
| 5 | Terraform, `gm.py` and MCP need a key that the Open API accepts. Try `bash scripts/tf-with-env.sh plan` with your personal key. If it answers 401 or 403, build the same objects in the console: [chapter 5 by hand](docs/runbooks/monitor-dashboard-tf.md#chapter-5-by-hand-no-api-key-for-terraform) |
| 6-12, 14-17, 19, 20 | no workspace needed |
| 13, 18 | the DataWay token is enough to send; the monitor of chapter 18 as in chapter 5 |

The Free Plan keeps data for 7 days and stops taking data when a daily quota is used up (1 million logs, 8,000 traces,
3,000 time series: [table](https://docs.truewatch.com/plans/trail/)). Look at a chapter's data in the same week. Upgrading to
the Commercial Plan cannot be undone, and the data of the free period is no longer accessible afterwards.

### Chapter by chapter: the commands

Run them from the repository root, in this order. A chapter is done when every check ends in `RESULT PASS`
(or in `RESULT BY-HAND` and you saw the expected number) and you can tick the list on its day page (table above). In each new terminal first load your settings:

```bash
set -a && source .env && set +a
```

**Chapter 1, DataWay**

```bash
bash scripts/check/check-credentials.sh
bash scripts/check/check-clean.sh
EMIT_MODE=dataway python3 scripts/emit.py --dry-run      # read what would be sent
EMIT_MODE=dataway python3 scripts/emit.py --also-log     # metric_post=OK, logging_post=OK
EMIT_MODE=dataway bash scripts/check/load-ramp.sh        # sent = found, twice
```

Then find the point in the console: Metrics, measurement `truewatch_lab_first_mile`, tag `path=dataway`
([runbook](docs/runbooks/dataway-emit.md)). Finish with the teardown below.

**Before chapter 2, on a company laptop:** if `docker` says `certificate signed by unknown authority`, your company's network
inspects TLS and the Docker VM does not know its certificate. Docker Desktop takes it from the Mac by itself; Colima needs
it once per VM (put a word from your company certificate's name, as Keychain Access shows it, in place of `Gateway CA`):

```bash
security find-certificate -a -p -c "Gateway CA" /Library/Keychains/System.keychain \
  | colima ssh -- sudo tee /usr/local/share/ca-certificates/company-ca.crt >/dev/null
colima ssh -- sudo update-ca-certificates && colima ssh -- sudo systemctl restart docker
```

If names do not resolve inside the VM (`lookup ... i/o timeout`), let it ask your Mac:
`colima ssh -- sudo sh -c 'echo "nameserver 192.168.5.2" > /etc/resolv.conf'`.

**Chapter 2, DataKit in front** ([runbook](docs/runbooks/datakit-emit.md))

```bash
bash scripts/check/check-clean.sh
docker compose --profile datakit up -d --wait datakit    # first time: pulls the DataKit image
EMIT_MODE=datakit python3 scripts/emit.py
EMIT_MODE=datakit bash scripts/check/load-ramp.sh
```

**Chapter 3, DDTrace and StatsD** ([runbook](docs/runbooks/ddtrace-emit.md))

```bash
bash scripts/check/check-clean.sh
docker compose --profile datakit up -d --wait datakit
docker compose build emit
docker compose run --rm -e EMIT_MODE=ddtrace emit        # statsd_send=OK, traces_post=OK
```

Find the span in the console: APM, Traces, service `lab-emitter`, resource `lab.ddtrace.ping`.

**Chapter 4, OpenTelemetry, and testing what you send** ([runbook](docs/runbooks/otel-emit.md))

```bash
bash scripts/check/check-clean.sh
docker compose --profile datakit up -d --wait datakit
docker compose build emit
docker compose run --rm -e EMIT_MODE=otel emit           # metrics_post=OK, traces_post=OK
bash scripts/run-emit-payload-tests.sh                   # OK, and no "skipped"
docker image rm truewatch-lab-first-mile-emit:payload-test   # the test image; the teardown does not know it
```

**Chapter 5, monitor, alert and dashboard as code** ([runbook](docs/runbooks/monitor-dashboard-tf.md)).
First put your member UUID (`acnt_…`, console: Management → Members) into `.env` as `LAB_ALERT_MEMBER_UUID`; outside
site id1 also set `TRUEWATCH_END_POINT`.

```bash
bash scripts/check/check-clean.sh
bash scripts/tf-with-env.sh init
bash scripts/tf-with-env.sh plan
bash scripts/tf-with-env.sh apply                        # answer yes
EMIT_MODE=dataway python3 scripts/emit.py --value 900    # a critical event each minute for about 5 minutes; one email
```

The emit command keeps the last value for 5 minutes: do not emit anything else in dataway mode until the event is there.
A second `plan` always lists small updates (`update_at`, `permission_set`); that is the provider, not you.

Then the [generated metric](docs/runbooks/monitor-dashboard-tf.md#generated-metrics-log---metric---monitor-chapter-5-last-step),
and remove it all: its own clean-up step, `bash scripts/tf-with-env.sh destroy`, and
`bash scripts/tf-with-env.sh state list` prints nothing.

**Teardown, at the end of every chapter**

```bash
docker compose --profile datakit down --volumes --rmi all
bash scripts/check/verify-empty.sh                       # RESULT PASS verify-empty
```

`--rmi all` also removes the pinned DataKit image, which other projects of yours may share.

### The four checks

Same form as the middle-mile lab: one `PASS …` / `FAIL …` line per item, then
`RESULT PASS <check>` or `RESULT FAIL <check> (<n> failing checks)`; exit 0 only on `RESULT PASS`.

| Script | When | What passes |
|---|---|---|
| `scripts/check/check-credentials.sh` | Chapter 1, before any emit | API key and DataWay token belong to the same workspace |
| `scripts/check/check-clean.sh` | Before a chapter | Docker answers; no container, volume, network or image of this lab's Compose project is left |
| `scripts/check/load-ramp.sh [counts…]` | After the chapter's emit works | For each step (default `5 50`, at most 50 each), points sent = points found in your workspace under that step's `run=` marker |
| `scripts/check/verify-empty.sh` | After teardown | Same inventory as `check-clean`, all empty |
| `scripts/check/gm-count.sh <rule_uuid> [minutes]` | Chapter 5, 10 minutes after the generated-metric rule | Metric total over a closed window = the rule's own DQL as a log count; metric and field names lowercase + underscore. `--self-test` runs offline |

**First emit minimum:** `TRUEWATCH_WORKSPACE_TOKEN` + `DATAWAY_URL` for host Python; any `docker compose`
command, the teardown included, also needs `DK_DATAWAY`. `check-credentials` and `load-ramp` read back with owl and a key,
or by hand with `LAB_NO_API_KEY=1`.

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
