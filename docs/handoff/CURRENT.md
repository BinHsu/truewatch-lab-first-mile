# Handoff — current state

> **This file is the single source of truth for project status.** If any other document disagrees
> with it, this one wins and the drift should be fixed. See `AGENTS.md` §3.
>
> **Update this BEFORE starting a long or risky operation, not after.** State what you are about to
> do, the exact command, and where the next worker resumes if you never come back. Commit it. Then
> do the thing. Then update with the result. A post-hoc-only handoff is worthless precisely when it
> is needed. See `AGENTS.md` §4.

**Last updated:** 2026-12-01 — **v0.4.0 is built locally (not pushed, not tagged).** Last
published release is **v0.3.0** (https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.3.0,
tag commit `3d6c4d0`).

v0.4.0 turns the lab into chapters 1-5 of a self-paced course (README "Course"): a credentials
check for chapter 1, and the three standard checks (`check-clean`, `load-ramp`, `verify-empty`)
with the same `PASS`/`FAIL`/`RESULT` form as the middle-mile lab
([BinHsu/truewatch-lab-flowports](https://github.com/BinHsu/truewatch-lab-flowports)). The two
repositories link to each other. Changes ship as new tags; earlier tags stay as they are.

---

## 1. Read these first

1. `docs/handoff/CURRENT.md` (this file)
2. `CHANGELOG.md` (v0.4.0)
3. `docs/runbooks/owl-mcp-cursor.md`
4. `docs/truewatch-tips.md`
5. `README.md`

## 2. Last completed milestone

**v0.3.0 — OWL MCP + Tobylike MCP + CLI twin** (tag cut with this release).

| Tag / commit | Content |
|---|---|
| `v0.0.1`–`v0.1.1` | See GitHub releases |
| `v0.2.0` | Notify + policy + 4 monitors + dashboard; path values; N3 email |
| `v0.3.0` (`3d6c4d0`) | OWL + Tobylike MCP dual smoke; CLI/HTTP twins; runbook + tips |

## 3. Repository state

- Branch: `main`
- Remote: `https://github.com/BinHsu/truewatch-lab-first-mile.git`
- Hooks: `core.hooksPath=.githooks`
- Local `.cursor/mcp.json` / `.env` / tfstate stay gitignored

## 4. Environment / system state

- Site **id1**; Tobylike SITE_KEY **`id2`**

## 5. Commands already run / next

v0.3.0 pushed + tagged. Live TF UUIDs from v0.2.0 (may drift if replaced):

| Resource | UUID |
|---|---|
| notify | `notify_dee7b11f14bd4650ae45f75c71d743d4` |
| alert policy | `altpl_49144e885cbc43f3860680176b31c170` |
| dashboard | `dsbd_d6a2a584ba69436aa4d376ebcfd17676` |
| monitors | see `terraform output` |

## 6. Test results

**Path A — CLI** `[VERIFIED]` `2026-08-06T08:07:30Z` — four paths 1/2/3/4; 4 monitors.

**Path B1 — OWL MCP** `[VERIFIED]` — `owl-registry` 1.0.0; `owl.monitor.list`; `owl.data.simple_query`.

**Path B2 — Tobylike MCP** `[VERIFIED]` `2026-08-06T08:13:31Z` —
`us1-toby-ai` + `Endpoint=id2`; `list_checkers`; `query_metric_data` last=1/count=7.

## 7. Current blockers, in priority order

None for the code. `load-ramp` reconciliation has not yet run against a live workspace (see §9).

## 8. AWAITING DECISION — owner only

- Push `main` and cut tag `v0.4.0`.

## 9. Exact next safe action

With working credentials in `.env`:

```bash
bash scripts/check/check-credentials.sh   # expect RESULT PASS and your workspace name
bash scripts/check/load-ramp.sh 5 50      # expect sent = found for both steps
```

Then push and tag `v0.4.0` once the owner approves.

## 10. Things that will bite you

- Never commit `.env`, `.cursor/mcp.json`, `*.tfstate`, `terraform.tfvars`.
- Tobylike: **`Endpoint=id2`**, global `us1-toby-ai` host. The legacy SITE_KEY `ap2` means the site
  **ap1** — that mapping increments the digit and now collides with a real site code.
- OWL MCP metrics: **`owl.data.simple_query`**, not `owl.data.query`.
- Dashboard create is **not** via MCP.
- **`me1` no longer exists** (auth host 503 behind live DNS, 2026-08-11). **`ap2` does exist** and is
  in the site table. Anything still listing me1 is stale.
- `scripts/mcp-dual-smoke.py` prints `OK transport+auth; N data checks SKIPPED` when the workspace
  has nothing recent to query. **A skip is not a pass.** Use `--require-data` after an emit to make
  skips fail.
- Tips SSOT: [`docs/truewatch-tips.md`](../truewatch-tips.md).
