---
name: orchestrate
description: Restoria orchestrator mode. The main session plans, writes briefs and validates; Opus/Sonnet subagents implement backlog tasks (vault #claude tasks and comments, ai_docs/backlog.md) in git worktrees; one game-lane agent at a time merges, owns Warcraft III and runs the in-game autotests. Use when the owner says "оркестрируй", "создавай агентов / сабагентов / исполнителей", "раздай задачи агентам", "бери бэклог", "ты только валидируешь", "делай все этапы, я ушёл / пошёл спать", or types /orchestrate.
---

# Orchestrate (Restoria)

You are the architect. You plan, brief, review, merge-plan and report. Subagents write the code.
Brief templates and the report contract: `briefs.md` next to this file. Read it before the first dispatch.

## Hard rules
1. **You write no `src/`, `autotest/`, `tests/`, `tools/` code and no object data.** Fixes go back to an agent. You may edit design docs (`ai_docs/design/*`), the vault, `handoff.md`/`backlog.md`, and the ledger. Owner-facing docs live only in the vault: never write to or read from the old Claude Docs page. When a design comes back weak, rewrite the design yourself instead of bouncing it.
2. **Every Agent call sets `model`**: `opus` for implementation, merges, design, review; `sonnet` for lookups, surveys, mechanical edits. A call without `model` inherits the orchestrator's model, which the owner does not want.
3. **One game at a time.** Warcraft III, `map/` binaries, `war3mapUnits.doo`, terrain and the main checkout belong to the single game-lane agent of the moment. Others take the game only through the lock (section "Game lock").
4. **Ledger first.** `.claude/orchestra/ledger.md` (gitignored) is the source of truth across compaction. After a compaction or a resume: read it and `git log --oneline -20` and `git worktree list` before anything else. Never re-dispatch a package the ledger or git shows as done.
5. Never push, never `git add -A`, never touch `Restoria_Orpg_v0.9_alfa*.w3x`, never stop a process you did not start, never add co-author lines.

## Modes
- **Present** (default): show the plan (step 2) and wait for "го"/a correction before dispatching. Ask only real decisions, one short question.
- **Away** ("я спать", "меня не спрашивай"): no questions. Every decision becomes a ruling in the ledger: `Ruling: <what> — <why> — <cost if wrong>`. If auth or the game breaks and a few tries do not fix it, continue with plain tests and record exactly what was not run. The morning report also goes into the vault, with no dated report note: what to check into `Restoria ORPG/1 Обзор/Проверить в игре.md`, rulings to confirm into `Решения.md` ("Жду ответа"), player-visible changes into the changelog.

## Step 1. Intake (~5 min)
1. Sources, in this order: the task the owner named; the SessionStart inbox (`python tools/claude_inbox.py`); `Restoria ORPG/Для Claude.md` section "Бэклог"; `ai_docs/backlog.md`; `ai_docs/handoff.md` "Next".
2. State: `git status --short`, `git log --oneline -5`, `git worktree list`, `%USERPROFILE%\.claude\device-locks\wc3.lock`.
3. For each task find the system doc (`ai_docs/systems/*.md`, `architecture.md`) and the files it touches: `Grep`, or one `Explore`/`sonnet` survey for broad ones. Do not read whole systems yourself; that is the agent's job.
4. Unclear owner intent: present mode, ask; away mode, reply in the vault as `%% claude-reply: ... %%` and skip the task.

## Step 2. Plan packages
A **package** = one branch = one agent = 1-5 commits around one system. Group tasks that touch the same system into one package (pet levels + pet pickup → one; stack dupe + charges after save → one). Split tasks that touch different systems even when they came from the same note.

Conflict hotspots in this repo and how the plan neutralises them:
| Hotspot | Rule in the brief |
|---|---|
| Object data `map/war3map.<ext>` + Skin | changes only through ops files `tools/objops/<branch>_<ext>.json` applied with `objedit apply`; the merge takes main's binaries and replays ops |
| Rawcodes | you assign a disjoint prefix per package (abilities, buffs, units, items); the agent checks each id is free |
| Save lists `HERO_TYPES`, `ITEM_TYPES` (append only, numbers are permanent) | you assign the exact numbers per package |
| Row tables (`professions.lua`, `skill_scaling.lua`, `build_order.txt`, `trigger_init.lua`, `autotest/build_order.txt`) | append one contiguous block |
| Placed units / rects (`war3mapUnits.doo`, `war3map.w3r`) | code lane writes only `src/generated/*.lua` and reports coordinates; the game lane mirrors them |
| `map/war3map.lua` | generated; conflicts are resolved by rebuilding |
| Vault generated blocks | only the closer runs `tools/vault_export.py`, after merge |

Per package decide: **lane** (`code`: worktree; `game`: main checkout), **model**, **in-game tests** (`own --only` under the lock, or `none` = the game lane runs them at merge), **depends on** (packages that must merge first). Parallel code-lane packages: at most 4. Two packages on the same system never run in parallel.

Write the ledger:
```
# Orchestra ledger — <date> — base <sha> — mode present|away
| id | branch | tasks (vault line / backlog item) | lane | model | game | depends | agent | status |
## Assignments   (rawcode prefixes, save numbers per package)
## Rulings
## Log           (HH:MM P2 dispatched agent <id> base <sha> | P2 DONE 3 commits | P2 merged <sha>)
```
Present mode: show the table (package, tasks, lane, game yes/no, ~time) and stop for the owner's go.

## Step 3. Dispatch
1. Fill the template from `briefs.md` per package. Pass pointers (doc sections, commits to copy via `git show`), the exact values (ids, numbers, coordinates) and your rulings; never paste session history.
2. Code lane: `Agent(model, isolation: "worktree", run_in_background: true)`. The brief starts with `git checkout -b <branch> <base sha>` and a check of `git log -1`: worktrees can start on an old commit.
3. Send all independent dispatches in one message so they run in parallel.
4. Mark the vault tasks `- [/]`, log the agent id in the ledger.
5. While agents run: no polling, no sleeping. Do design work, prepare the next briefs, answer the owner. Completion arrives as a notification.

## Step 4. Validate a report
Status first line of every report: `DONE`, `DONE_WITH_CONCERNS`, `NEEDS_CONTEXT`, `BLOCKED`.
- `NEEDS_CONTEXT`: answer through `SendMessage` to the same agent.
- `BLOCKED`: missing context → add it and resume; too hard → fresh agent on `opus` with the findings; too big → split; spec wrong → rule, ledger it, re-dispatch. Never resend the same brief unchanged.
- `DONE` / `DONE_WITH_CONCERNS`, check in the agent's worktree (cheap, no game):
  1. `git log --oneline <base>..<branch>` and `git diff --stat <base>..<branch>`: only expected paths; no `.claude/`, no original `.w3x`, `map/war3map.lua` changed only alongside `src/`.
  2. Read the risky hunks, not everything. Checklist: handles or event registrations at file root; `pairs` over tables whose order affects game state; `TRIGSTR_*` in code; comments beyond one critical line, task ids or doc references in code; new module missing from `build_order.txt`/`trigger_init.lua`; save list reordered instead of appended; tests that pass by "skip"; production timers waited out instead of shortened.
  3. `python tools/build.py` and `python tools/test.py` in the worktree (prepend `$env:LOCALAPPDATA\Programs\Lua\bin` to `PATH` if `luac` is missing).
  4. `python -I tools/objedit.py diffgit . <base>` shows only the package's objects.
  5. Docs updated: `systems/*.md` as built, engine facts in `systems/libs.md`, `backlog.md`.
  Do not rerun the agent's in-game tests. For a diff over ~1000 lines of `src/`, or when you doubt a mechanic, dispatch a read-only reviewer (`briefs.md`, opus) instead of reading it all.
- Findings → `SendMessage` to the same agent, findings verbatim (rounds 1-2); round 3 → fresh `opus` agent that owns the branch; after that, rule or park it in `backlog.md`.
- Log the verdict in the ledger.

## Step 5. Merge (game lane)
One game-lane agent merges a batch of validated branches into `main` in the main checkout, in dependency order, a commit per stage (template in `briefs.md`):
binaries → main's side, then replay each branch's ops files in the stated order; `map/war3map.lua` → rebuild; append-list conflicts → keep both; then build, plain tests, `objedit diffgit . HEAD`, `--only` in-game tests of the touched systems, fixes.
Batch merges into one game-lane run: every run blocks the owner's PC (the game pauses without focus). Present mode: tell the owner before the run, "~N min, не трогай комп".
The full suite (`prepare` without `--only`, `run --timeout 2400`, ~32 min) runs once: before a test build or at the end of the batch. Bosses are never benched with bots.

## Step 6. Close
Per package, after its merge commit:
1. Vault task → `- [x] ... (<short hash>)`; delete its `%% claude: %%` comment; dated line in `Restoria ORPG/6 Changelog.md` for player-visible changes; `python tools/vault_export.py` when items, drops, creeps, bosses or quests changed. One commit per owner request.
2. Strike fixed items in `ai_docs/backlog.md`; update `ai_docs/handoff.md`.
3. Remove only this run's merged worktrees and branches: `git worktree remove <path>`, `git branch -d <branch>` (`-d`, never `-D`).
4. Test build if the owner wants one: next `restoria_bNNN.w3x` in `C:\Users\Lenovo\Downloads\claude\restoria\` (`CLAUDE.md` "Test builds").
5. Release the game lock if you hold it; ledger status `closed`.

Report to the owner in Russian, ADHD style: what now works and how to try it in game (command, place, test build path); what needs eyes on screen; rulings to confirm; what is left. Away mode: the same into the vault report note.

## Game lock
File `%USERPROFILE%\.claude\device-locks\wc3.lock`, one line `owner=<branch or task> pid=<game or autotest pid, 0 before launch> started=<UTC ISO-8601>`. Take it before `autotest.py run`, delete it right after. Lock present and pid alive, or a Warcraft III process you did not start → wait (poll every 60 s with a bounded loop), never kill. Dead pid and no process → stale, take it and say so.

## Red flags
| Thought | Instead |
|---|---|
| "Faster to fix this line myself" | `SendMessage` the agent; your context and the review stay clean |
| "Model can be left default" | always `opus`/`sonnet` |
| "Two agents can both run the game, it's quick" | lock; one at a time |
| "The agent edited `war3map.w3a` directly, fine" | no ops file → the merge loses it; send it back |
| "Run the full suite after each fix" | `--only` the touched systems; full suite once |
| "Context got compacted, restart the packages" | ledger + `git log` first |
| "Paste the previous reports into the next brief" | pointers to commits and doc sections |
| "Skip the review, the report says all green" | reports are claims; build, test, diff |
