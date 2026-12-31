# Changelog

## v0.4.3 — 2026-12-31 (chapter 5: events and emails)

- README, course table: the fault inject of chapter 5 brings one email, and a critical event each minute for about 5 minutes,
  not one event. The commands below the table and the runbook said so already. Nothing else changed since v0.4.2.

## v0.4.2 — 2026-12-31 (the middle-mile lab has a new name)

- The repository that continues the course is now called `truewatch-lab-middle-mile` (until today `truewatch-lab-flowports`).
  All links here use the new name; old links are redirected by GitHub. Nothing else changed since v0.4.1.

## v0.4.1 — 2026-12-31 (chapter commands, generated metric)

- README: "Chapter by chapter: the commands", the whole path of chapters 1-5 in order, with the teardown
- A Free Plan workspace is enough to start: `check-credentials` and `load-ramp` work with a personal API key or owl's own
  login (one point is written and read back), and with `LAB_NO_API_KEY=1` they print what to look for in the console and end
  in `RESULT BY-HAND` (exit 3), never in `RESULT PASS`; chapter 5 has a by-hand path
- Found by walking chapters 1-5 from a fresh clone on 2026-12-31, with owl 1.2.1 and 1.14.0: `load-ramp` read owl's present
  answer as 0 and failed for everybody (an answer it does not know is an error now); the chapter 5 monitors were refused
  because they shared tags with the dashboard; Colima on a network that inspects TLS needs the company certificate
- `scripts/check/test/selftest.py`: offline test of both checks, the failing cases included
- Prerequisites completed: which key on which plan, the workspace default token, Python 3, WSL 2 on Windows
- `.env.example`: the lines chapter 1 needs come first, `DK_DATAWAY` among them (every `docker compose`
  command stops without it, the teardown included)
- Chapter 4: remove the payload-test image before `verify-empty`
- Chapter 5, last step: a generated metric (log count -> metric -> monitor) with `scripts/gm.py` and
  `scripts/check/gm-count.sh`

## v0.4.0 — 2026-12-01 (course chapters 1-5 and their checks)

The lab becomes chapters 1-5 of a self-paced course; the middle-mile lab
([BinHsu/truewatch-lab-middle-mile](https://github.com/BinHsu/truewatch-lab-middle-mile)) continues it.
Readers bring their own workspace, API key and DataWay token. Earlier tags are unchanged.

- README: "Course: chapters 1-5" (tag, goal, checks, middle-mile day page per chapter); "What you
  need and where to find it" with the public doc page for each item
- `scripts/check/check-credentials.sh` (chapter 1): owl present; API key accepted (prints the
  workspace name only); DataWay token belongs to the same workspace; failures name the `.env` field
- `scripts/check/check-clean.sh`, `verify-empty.sh`: no container, volume, network or image of this
  lab's Compose project
- `scripts/check/load-ramp.sh`: emit `--count N` in small steps (default 5, 50; max 50) and
  reconcile sent = points found for the step's `run=` marker
- `emit_dataway.py` / `emit_datakit.py`: optional `LAB_RUN_ID` adds tag `run=<id>`; payload
  unchanged when unset
- The "frozen" handoff and the shared-workspace fallback note in the DataKit runbook are removed

## v0.3.0 — 2026-08-06 (OWL MCP + Tobylike MCP)

Dual MCP showcase (ADR-0004) plus CLI replay twin — wiring face, not new ingest/TF features:

- Cursor template: `.cursor/mcp.json.example` (OWL Bearer on id1 + Tobylike `Endpoint=id2`)
- Runbook: `docs/runbooks/owl-mcp-cursor.md` (intent→tool map for both clients)
- Smokes: `scripts/owl-readonly-smoke.sh` (CLI); `scripts/mcp-dual-smoke.py` (OWL + Tobylike HTTP)
- Tips: MCP uses `owl.data.simple_query` (not `owl.data.query`); Tobylike global host + SITE_KEY
- Design note: `docs/design/mcp-dual-verify.md`

Dashboard create remains **not** via MCP (CLI / Terraform / console).

## v0.2.0 — 2026-08-06 (TF+JSON closed loop + N3 email)

Monitor + Dashboard + email notify on site **id1**, verified end-to-end:

- Terraform closed loop: notify (`mailGroup`) → alert policy → four path monitors → dashboard
- Dashboard `is_public=1`; console compare docs (`by path`); demo emit stagger script
- Path default metric values **1/2/3/4** (`scripts/lab_path_values.py`)
- mailGroup binds workspace **member UUID** (`LAB_ALERT_MEMBER_UUID` / `acnt_…`) — tip sheet
- Fault inject `--value 900` → critical event → email `[VERIFIED]`
- `docs/truewatch-tips.md` + agent duty in `AGENTS.md` to append lab-verified gotchas

Local `terraform.tfstate` stays gitignored; forkers choose their own backend (ADR-0004).

## v0.1.1 — 2026-08-05 (Docs close-out)

Forker-facing close-out after v0.1.0:

- README: four-path ingest flow, live verify cmds, `--dry-run` for all modes
- Docs prefer **`EMIT_MODE`** (Compose/cloud-style); optional `--mode` remains in code
- DataWay skips DataKit by omitting `--profile datakit` (no `--no-deps` as “no DataKit”)
- ADR-0002 addenda for EMIT_MODE-first documentation

## v0.1.0 — 2026-08-05 (First-mile lab checkpoint)

Lab summary tag: all four ingest paths are shipped (v0.0.1–v0.0.4), plus portable
payload contracts.

- Ingest complete: DataWay LP, DataKit LP, DDTrace (StatsD + span), OTel (OTLP metric + span)
- Spaced repeats on `emit.py` (`--count` / `--interval`, default 5s)
- `tests/test_emit_payloads.py` — in-process LP/StatsD/OTLP shapes + DataWay token redact
- `scripts/run-emit-payload-tests.sh` — run those tests **inside** the emitter image (no host pip)
- CI: `security-checks.yml` runs the Docker payload suite
- Portable default: Git + Docker/Colima; pins stay in the image (ADR-0002)

## v0.0.4 — 2026-08-05 (OpenTelemetry → DataKit)

- `EMIT_MODE=otel`: OTLP protobuf **metric + span** (`/otel/v1/metrics`, `/otel/v1/traces`)
- Compose: enable `opentelemetry` (+ existing `dk,ddtrace,statsd`); `ENV_INPUT_OTEL_HTTP`
- Emitter pins `opentelemetry-proto==1.34.1`
- Runbook: `docs/runbooks/otel-emit.md` (OWL-first, then Console)
- `emit.py`: `--count` / `--interval` (default **5s**) for spaced repeats across all modes (ADR-0002)

## v0.0.3 — 2026-08-05 (DDTrace + StatsD)

- `EMIT_MODE=ddtrace`: DogStatsD metric + DDTrace `/v0.4/traces` span
- Compose: `ENV_DEFAULT_ENABLED_INPUTS=dk,ddtrace,statsd`; UDP `8125`
- Emitter image pins `msgpack` (`requirements-emitter.txt`)
- Runbook: `docs/runbooks/ddtrace-emit.md` (OWL-first, then Console)

## v0.0.2 — 2026-08-04 (DataKit)

- `scripts/emit_datakit.py`: POST line protocol to local DataKit `/v1/write/{metric|logging}`
- Compose: `datakit` service (profile `datakit`), image `pubrepo.truewatch.com/truewatch/datakit:2.7.1`
- Runbook: `docs/runbooks/datakit-emit.md`
- `.env.example`: `DATAKIT_URL` / `EMIT_MODE=datakit`

## v0.0.1 — 2026-08-04 (DataWay)

- Unified emitter: `scripts/emit.py` with `--mode` / `EMIT_MODE`
- DataWay path: `scripts/emit_dataway.py` (HTTP 200 verified on id1)
- Stubs (exit 2, `NOT-IMPLEMENTED`): `emit_datakit.py`, `emit_ddtrace.py`
- Docker: `docker/Dockerfile.emitter`, `docker-compose.yml` service `emit`
- Runbooks: OWL credentials, DataWay emit; ADR-0001 / ADR-0002
