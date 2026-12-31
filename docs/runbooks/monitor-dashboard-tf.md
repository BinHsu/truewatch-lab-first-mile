# Terraform — lab Monitor / Dashboard / N3 email (v0.2.0)

ADR: [`docs/ADR/0004-tf-json-closed-loop.md`](../ADR/0004-tf-json-closed-loop.md)  
Design: [`docs/design/monitor-dashboard-as-code.md`](../design/monitor-dashboard-as-code.md)

**Local state only** for this lab (`*.tfstate` gitignored). Forkers may add a remote `backend` block.

## Install Terraform

Need CLI `>= 1.0` on `PATH` (`terraform version`).

| Platform | Example |
|---|---|
| macOS (Homebrew) | Core formula may be absent (BSL). Use HashiCorp tap: `brew tap hashicorp/tap && brew install hashicorp/tap/terraform` |
| Other | [HashiCorp install docs](https://developer.hashicorp.com/terraform/install) or OpenTofu if you prefer a MPL client (same workflow; binary name may be `tofu`) |

## Agent `confirm` vs you running apply yourself

| Who | What “confirm” means |
|---|---|
| **Owner talking to a lab agent** | Type the word **`confirm`** so the agent may run a workspace write (`tf-with-env.sh apply`). This is a **repo safety gate**, not a Terraform flag. |
| **Forker / you in your own terminal** | No agent confirm. Run `plan` / `apply` yourself after prerequisites below. Terraform may still ask you to type `yes`, or use `-auto-approve`. |

## Forker reminder — always load `.env` first

Terraform does **not** read `.env` by itself. Either:

```bash
bash scripts/tf-with-env.sh plan    # preferred: sources .env, sets TF_VAR_* / token
bash scripts/tf-with-env.sh apply # workspace write (agent sessions need owner confirm first)
```

or manually:

```bash
set -a && source .env && set +a
# Prefer member UUID (acnt_…); TF_VAR name is still lab_alert_email
export TF_VAR_lab_alert_email="${LAB_ALERT_MEMBER_UUID:-$LAB_ALERT_EMAIL}"
export TRUEWATCH_ACCESS_TOKEN="${TRUEWATCH_ACCESS_TOKEN:-${OWL_TOKEN:-$OWL_API_KEY}}"
cd terraform && terraform plan
```

If you skip this, plan fails on missing `lab_alert_email` / access token.

## Prerequisites (before `apply`)

1. Terraform installed (see above)
2. Copy `.env.example` → `.env` and set at least:
   - **`LAB_ALERT_MEMBER_UUID`** (preferred — `acnt_…` from Members / `owl.member.list`)
   - or `LAB_ALERT_EMAIL` only if that mailbox is already a workspace member
   - `OWL_TOKEN` or `TRUEWATCH_ACCESS_TOKEN` (API Key **Secret**, write-capable for notify/monitor/dashboard)
3. Open API endpoint for the site — default in `variables.tf` is **id1**
   (`https://id1-openapi.truewatch.com`). Non-id1: set `TRUEWATCH_END_POINT` /
   `TF_VAR_truewatch_end_point` from the site table in
   [`owl-cli-credentials.md`](owl-cli-credentials.md) §2.
4. Optional: understand local state will appear under `terraform/` and must not be committed
5. Need `terraform` ≥ 1.0 on `PATH` (see Install above) before `tf-with-env.sh`

`terraform.tfvars.example` is optional file-based override; real `terraform.tfvars` stays gitignored.

## Plan (safe)

```bash
bash scripts/tf-with-env.sh init
bash scripts/tf-with-env.sh plan
```

Defaults: `enable_notify_chain=true`, `enable_dashboard=true`, **`enable_monitor=true`**.

**Notify tip:** `mailGroup` `to` must be a workspace **member UUID** (`acnt_…`). Set
`LAB_ALERT_MEMBER_UUID` in `.env` (see [`.env.example`](../../.env.example)). Bare external email
→ empty Console member list / no mail. Lab tips: [`docs/truewatch-tips.md`](../truewatch-tips.md).

Monitors are **four** `truewatch_monitor.lab["<path>"]` resources (dataway / datakit /
ddtrace / otel), each `simpleCheck` with alias **`Result`** and threshold **`>= 900`**.
A single checker with aliases `M1`–`M4` returned `ft.CheckObjectTargetAliasError` on id1
(`[VERIFIED]`). `json/monitor.checker.json` documents DQL per path only — HCL is authoritative.

## Apply (workspace write)

Needs owner **`confirm`** (agent) or intentional local apply. Non-interactive:

```bash
bash scripts/tf-with-env.sh apply -auto-approve -input=false
```

After apply: emit all four `EMIT_MODE`s (lab defaults **1/2/3/4** by path) so the
multi-series chart has data (monitors should stay quiet). Prefer
`bash scripts/emit-dashboard-demo.sh` for staggered x-axis. To **test email**, fault-inject
one path with `--value 900`, then wait for the 1m checker. Refine APM chart in console
if needed, re-export into `json/dashboard.json`, then `apply` again.

## Chapter 5 by hand (no API key for Terraform)

For a workspace where `tf-with-env.sh plan` is refused (401 or 403), such as a Free Plan workspace whose personal key the
Open API does not take. You build one of the four monitors, which is enough to see the loop.
The menu names are not yet proven on the Free Plan. If the free account or something on it does not work, ask us: open an [issue](https://github.com/BinHsu/truewatch-lab-first-mile/issues) or tell your TrueWatch contact what you tried and what you saw (never a key or token).

1. **Monitor** ([docs](https://docs.truewatch.com/monitoring/monitor/threshold-detection/)): a new threshold monitor named
   `[lab-first-mile] Fault ping (>=900) dataway`. Query, in DQL mode:
   ```
   M::`truewatch_lab_first_mile`:(last(`ping`)) { path = 'dataway' }
   ```
   Check every minute over the last 5 minutes; critical when the result is `>= 900`.
2. **Alert policy** ([docs](https://docs.truewatch.com/monitoring/alert-setting/)): a new policy that mails you on critical;
   choose it in the monitor.
3. **Dashboard:** a new one named `lab-first-mile` with one time series chart: measurement `truewatch_lab_first_mile`,
   field `ping`, average, by `path`.
4. **Fire it:** `EMIT_MODE=dataway python3 scripts/emit.py --value 900`. Expected within a few minutes: a critical event
   each minute for about 5 minutes, and one mail.
5. **Generated metric** ([docs](https://docs.truewatch.com/metrics/generate-metrics/)): from logs, source
   `truewatch_lab_first_mile`, count per minute by `path`, into measurement `tw_mile_logs`, field `log_count`. Emit with
   `--count 60 --interval 5 --also-log`, wait 5 minutes, and compare in Query Tools over the same closed 5 minutes:
   ```
   L::`truewatch_lab_first_mile`:(count(*))
   M::`tw_mile_logs`:(sum(`log_count`))
   ```
   Both numbers must be equal.
6. **Clean up:** delete the monitor, the policy, the dashboard and the generated-metric rule in the same places.

What you miss compared with Terraform: the plan before the change, the state file, and removal with one command. Read
`terraform/monitor.tf` next to your monitor: every field you filled in is there.

## Import (if local state was lost)

```bash
terraform import 'truewatch_notify_object.lab_email[0]' <notify_uuid>
terraform import 'truewatch_alert_policy.lab[0]' <altpl_uuid>
terraform import 'truewatch_dashboard.lab[0]' <dsbd_uuid>
terraform import 'truewatch_monitor.lab["dataway"]' <rul_uuid>
terraform import 'truewatch_monitor.lab["datakit"]' <rul_uuid>
terraform import 'truewatch_monitor.lab["ddtrace"]' <rul_uuid>
terraform import 'truewatch_monitor.lab["otel"]' <rul_uuid>
```

## JSON SSOT

| File | Role |
|---|---|
| `json/dashboard.json` | Dashboard B template (`template_info`) |
| `json/monitor.checker.json` | DQL reference per path; live checkers are in `monitor.tf` |

## Generated metrics: log -> metric -> monitor (chapter 5, last step)

A log count kept as a metric outlives the logs only if the metric's retention is longer, and it is
cheap to chart and alert on. Here you turn the lab's own logs into a metric, put a monitor on the
metric, and prove the metric holds exactly what the logs say.

**Why not Terraform here:** the pinned provider (`TrueWatchTech/truewatch` 0.1.1, the latest
release) has no resource for generated-metric rules, and `truewatch_monitor` has no `delaySeconds`.
So this step uses the Open API through [`scripts/gm.py`](../../scripts/gm.py) (standard library,
reads `.env` like the other checks, prints a `traceId` for every call, never the key).

### Rules (lab-measured on id1, 2026-12-04)

| Rule | What happens otherwise |
|---|---|
| Metric (measurement) and field names: **lowercase letters, digits, underscore** (`^[a-z0-9_]+$`). A dotted source name is split: `shop.checkout.orders` -> measurement `shop`, field `checkout_orders`. Do not create new mixed-case names such as `Replication_Lag_Seconds`. | A dot is refused (`ft.InvalidMetricsName`). Upper case is accepted by the platform but breaks our naming standard; `gm.py` and `gm-count.sh` refuse it. |
| **Tags keep the source's own names**: `BY <field> AS <tag>` puts the alias on the metric as the tag key, dots and case included. | — (a `BY` value that is missing becomes the literal tag value `<nil>`) |
| A rule name already used | HTTP 200 with `code=409` and nothing saved: check `code`, not `success` (`gm.py` does). |
| Rule `delaySeconds 60` (default here) writes each minute about 60 s late, so the **monitor needs `delaySeconds 120`** | `0` misses the newest minute on every run; `60` races the write and is complete only sometimes. |
| Monitor type `simpleCheck` or `loggingCheck` on an `M::` query | No difference measured; this lab uses `simpleCheck` like the four fault monitors. |
| **Retention:** the metric keeps the workspace's *metric* retention, not the log retention, and **nothing is backfilled**: data starts when the rule is created. | Charts over earlier windows are empty; that is not a fault. |

### Steps

1. Emit lab logs for the next quarter of an hour, in a second terminal (one log and one metric per
   shot, every 5 s):
   ```bash
   EMIT_MODE=dataway python3 scripts/emit.py --count 180 --interval 5 --also-log
   ```
   `emit.py` passes `--also-log` through to the DataWay emitter (dataway mode only).
2. Create the rule (default: `L::truewatch_lab_first_mile` counted per minute `BY path AS lab_path`,
   into `M::tw_mile_logs` field `log_count`). Note the `rul_…` it prints:
   ```bash
   python3 scripts/gm.py add-rule
   ```
3. Create the monitor on the metric (5-minute sum, `delaySeconds 120`). At 12 logs a minute a 5-minute
   window holds about 60, so `--threshold 30` fires while you emit and recovers after you stop:
   ```bash
   python3 scripts/gm.py add-monitor --threshold 30
   ```
   To get mail, attach the Terraform loop's alert policy to this monitor in the console.
4. Wait 10 minutes, then check the metric against the logs over a closed window:
   ```bash
   bash scripts/check/gm-count.sh rul_<rule uuid> 5
   ```
   PASS means `sum(log_count)` over five whole minutes equals the same DQL run as a log count over the
   same five minutes. The window ends at least `delaySeconds + 120` s ago and must start after the rule
   was created. `bash scripts/check/gm-count.sh --self-test` shows the check failing on a planted
   mismatch and on bad names, without touching your workspace.
5. In the console, Metrics -> `tw_mile_logs`: the tag key is `lab_path`; Events: the monitor fired.
6. Clean up (each prints the `get` result afterwards, which must be not found):
   ```bash
   python3 scripts/gm.py list
   python3 scripts/gm.py delete monitor rul_<monitor uuid>
   python3 scripts/gm.py delete rule rul_<rule uuid>
   ```
   Deleting the rule stops new points; points already written stay until retention removes them.
