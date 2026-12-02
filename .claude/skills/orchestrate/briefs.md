# Brief templates

Fill every `<...>`. Delete lines that do not apply. Exact values (ids, numbers, coordinates, save positions) go into the brief; reasons and history do not.

## Shared rules block (paste into every implementing brief)
```
Rules:
- Edit `src/`, never `map/war3map.lua` by hand (`python tools/build.py` regenerates it; commit it with the change). New module → `src/build_order.txt`; new trigger `InitTrig_*` → `src/main/trigger_init.lua`. No handles or event registrations at file root.
- Object data only through `python -I tools/objedit.py`, every change recorded in ops files `tools/objops/<branch>_<ext>.json` (one per binary) and applied with `objedit apply`; commit the ops files and the binaries. Each op must work on top of main's objects plus your earlier ops.
- Strings the code shows are literals, never `TRIGSTR_*`. Everything in the repo in English. Comments: almost none, one short line, only critical business logic, no task ids or doc references.
- Build `python tools/build.py`; plain tests `python tools/test.py` (prepend `$env:LOCALAPPDATA\Programs\Lua\bin` to PATH if `luac` is missing). PowerShell 5.1: no `&&`.
- `git add` explicit paths only, never `-A`; `.claude/` stays untracked. No co-author or attribution lines. Never push. Never touch `Restoria_Orpg_v0.9_alfa*.w3x`. Stop only processes you started, by PID.
- Keep docs current: `ai_docs/systems/<area>.md` as built, new engine facts into `ai_docs/systems/libs.md`, open points into `ai_docs/backlog.md`.
- Do not spawn subagents.
```

## Game lock block (paste when the agent may run the game)
```
The game is shared. Before `python -u tools/autotest.py run`, take `%USERPROFILE%\.claude\device-locks\wc3.lock` (folder via `New-Item -ItemType Directory -Force`; one line `owner=<branch> pid=<pid> started=<UTC ISO-8601>`). If it exists and its pid is alive, or a Warcraft III process you did not start is running, wait: poll every 60 s. A lock whose pid is dead and has no process is stale: take it. Never kill a game you did not start. Delete the lock right after your run, also on failure.
Tests: `python tools/autotest.py prepare --only <tests>` then `python -u tools/autotest.py run` (in the background, read its output when done). Pick `--only` by the systems you touched and list the selection in the report. Never wait out a production timer: shorten it for the test (`BT_ShortTimers`, `BT_TimedRespawn`, `def.tuning`) and pin the production value with a data check. Cross life thresholds with damage, not `SetWidgetLife`. Every fixed in-game bug gets a test.
```

## Report contract (paste into every brief)
```
Final report, in Russian, at most 15 lines, first line exactly one of: DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED.
Then: branch and commits (short sha + subject); ops files in apply order; rawcodes and save numbers actually used; new or moved units/rects with coordinates; tests: plain (counts), in-game (`--only` selection and counts, or "not run"); engine assumptions NOT verified in game (per skill/mechanic: base ability, order string, what could fail); decisions you made where the spec was vague; what needs eyes on screen; anything unfinished.
NEEDS_CONTEXT / BLOCKED: say exactly what is missing or what failed and what you tried. Bad work is worse than no work: stop and report rather than guess on an architectural question.
```

## 1. Code lane implementer (worktree)
```
You implement a package of the Warcraft III ORPG map Restoria (Lua logic in `src/`). You are in a git worktree of C:\DEV\restoria.
FIRST: `git checkout -b <branch> <base sha>` and confirm `git log -1 --oneline` shows <base sha> (worktrees can start on an old commit).
Do not touch the main checkout C:\DEV\restoria or other worktrees. <Owner is asleep: never ask, decide and note decisions. | The owner is available through me; for a real decision return NEEDS_CONTEXT.>
Game: <You may run your own `--only` in-game tests under the game lock below. | You have NO game: do not launch Warcraft III; write the in-game tests carefully, the game-lane agent runs them at merge.>

Tasks (owner's words, then my reading):
1. <vault line / backlog item> — <what "done" means, observable in game>
2. ...

Read first: `CLAUDE.md`, `ai_docs/architecture.md`, `ai_docs/systems/<area>.md` <sections>, `ai_docs/systems/libs.md` (engine facts), `ai_docs/tools.md` (<objedit / autotest sections>). Pattern to copy: `git show <sha>` (<what it shows>).

Assignments (exact, do not change): rawcodes <A2x*, B2x*, n2x*, Ixxx>, check each is free; save list <ITEM_TYPES 166-170 in this order: ...>; coordinates <...>.
Shared files also edited by parallel packages: <list>; append your rows as one contiguous block.
Tests: pure rules in `tests/<name>_test.lua`; in-game in `autotest/tests/<name>.lua` (listed in `autotest/build_order.txt`); one test per mechanic and per fixed bug.
One commit per task, build + plain tests green before each.

<Shared rules block>
<Game lock block, if game allowed>
<Report contract>
```

## 2. Game lane: merge and verify (main checkout)
```
You are the GAME-LANE agent for C:\DEV\restoria (branch `main`, HEAD <sha>, clean tree apart from untracked `.claude/`; last full suite <N/N>). You alone own the main checkout, the game and the binary files in `map/` for this task. Other agents work in worktrees under `.claude/worktrees/`: do not touch them except to merge the branches named below.
Read first: `CLAUDE.md`, `ai_docs/handoff.md` (top), `ai_docs/tools.md` (objedit `apply`, `diffgit`, World Editor round trip), `ai_docs/systems/libs.md`.

Merge rule: binary conflicts in `map/war3map.<ext>` / Skin → take main's side, then replay the branch's ops files in the stated order with `python -I tools/objedit.py apply map/war3map.<ext> <ops> --write`; `map/war3map.lua` → any side, rebuild; append-list conflicts (rows, build orders, save lists) → keep both, save numbers as assigned. After each stage: build, plain tests, `objedit diffgit . HEAD` shows only the stage's objects, `map/war3map.w3i` untouched, commit.

Stage 1: `<branch>` (head <sha>) — <one line what it is>
- Ops order: <files>
- Save numbers: <...>
- Units/rects to mirror into `war3mapUnits.doo` / `w3r`: <id (x, y, facing)> (scripted patch of x, y, angle only, checked with `units_diff.py`)
- In game `--only`: <tests>
- Unverified assumptions from the branch, check first: <list from its report>
Stage 2: ...

End: <full suite `prepare` + `run --timeout 2400` | no full suite, `--only` only>. A mechanic the engine cannot do as designed gets the closest working version, recorded in the design doc and `systems/*.md`.
Update `handoff.md`, `backlog.md`, `systems/*.md`.

<Shared rules block>
<Game lock block>
<Report contract, plus: in-game counts per stage, every fix with its cause>
```

## 3. Design agent (writes only design text)
```
You are a game-design agent for Restoria, a Warcraft III ORPG for 3-7 players, balanced for 3. You DESIGN ONLY: write `ai_docs/design/<file>.md` <or return the tables in your report for the Claude Docs page>; do not edit `src/`, `map/`, `autotest/`, `tests/`, `tools/`; do not run the game.
Goal: <...>. Constraints: <level band, zone, existing systems to reuse (`Boss.define`, `QuestKit`, `Drops`, skill helpers), engine facts in `ai_docs/systems/libs.md`>.
Good design here: clear role, counterplay, telegraphs for boss damage, no pure stat sticks, no stock Warcraft spells as the whole mechanic. Numbers follow `SkillScaling` / item VP rules in <doc>.
Report (Russian, short): the design file path, the tables, open questions for the owner.
```

## 4. Reviewer (read-only, for big or doubtful diffs)
```
Read-only review of branch `<branch>` in worktree <path>, range <base>..<head>. Do not edit, commit, run the game, or spawn agents.
Inputs: the brief <path or pasted>, the agent's report <pasted>, `git diff <base>..<head>`.
Check: spec compliance (missing / extra / misunderstood per task); rules in CLAUDE.md (handles at root, `pairs` over order-sensitive tables, `TRIGSTR_*`, comments, ops files for every object change, save lists appended); test quality (passes by skip, waits out production timers, `SetWidgetLife` across thresholds); engine assumptions against `ai_docs/systems/libs.md`. Treat the report as unverified claims.
Output, no preamble: `Spec: OK | Issues`, then findings tiered Critical / Important / Minor, each with file:line, then `Verdict: Approved | Needs fixes`.
```

## 5. Survey (read-only, sonnet)
```
Read-only survey in C:\DEV\restoria (Warcraft III Lua map). Do not edit files, run the game or commit. Scratch scripts only under <scratchpad>, run with `python -I`.
Question: <...>. Thoroughness: <medium | very thorough>.
Return: file:line pointers and a short answer, no file dumps.
```
