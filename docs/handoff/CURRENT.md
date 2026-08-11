# Handoff — current state

> **This file is the single source of truth for project status.** If any other document disagrees
> with it, this one wins and the drift should be fixed. See `AGENTS.md` §3.
>
> **Update this BEFORE starting a long or risky operation, not after.** State what you are about to
> do, the exact command, and where the next worker resumes if you never come back. Commit it. Then
> do the thing. Then update with the result. A post-hoc-only handoff is worthless precisely when it
> is needed. See `AGENTS.md` §4.

**Last updated:** 2026-08-11 — **the lab is FROZEN at this commit.** Last release is **v0.3.0**
(https://github.com/BinHsu/truewatch-lab-first-mile/releases/tag/v0.3.0, tag commit `3d6c4d0`).
Everything below it is complete, reviewed and pushed; the docs second-pass (`969bc63`), the forker
third-pass and a final correctness pass all landed together on 2026-08-11.

**There is no v0.4.0 and no roadmap — this is deliberate, not an unfinished state.** Owner decided
on 2026-08-11 to stop here. Blockers: none. Nothing is half-done, and the working tree is clean.

**Ongoing TrueWatch tooling work has moved to `TrueWatchTech/truewatch-ai-toolkit`** (staged in a
private working copy first). Do not restart feature work here to avoid the move. What still belongs
in this repo: corrections that would otherwise leave a forker following instructions that are wrong.

---

## 1. Read these first

1. `docs/handoff/CURRENT.md` (this file)
2. `CHANGELOG.md` (v0.3.0)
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

None for v0.3.0.

## 8. AWAITING DECISION — owner only

None. The lab is frozen; there is no pending decision and no next tag planned.

## 9. Exact next safe action

**None — the lab is frozen and the working tree is clean.** Verify that and stop:

```bash
git status -sb                     # expect: clean, in sync with origin/main
git log origin/main..HEAD          # expect: empty
```

If you arrived here to build something, build it in
`TrueWatchTech/truewatch-ai-toolkit`, not here.

Reopen this repo only to fix something a forker would otherwise follow into a wrong result — a dead
site in a table, a command that no longer works. Such a fix is a doc correction, not a new version:
make it, update `docs/truewatch-tips.md` if it is a TrueWatch gotcha, and leave the tag alone.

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
