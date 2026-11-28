# Handoff: status and next steps

Last updated 2026-11-28, Windows session (roadmap block 9; the roadmap is complete). Read this first, then `CLAUDE.md` and `architecture.md`.

## Where things stand
- Branch `lua-convert` holds all the work; `main` still has the untouched original map plus the extracted `map/` folder. Merge `lua-convert` into `main` once a test build passes in game.
- The map runs on Lua. Its logic lives in `src/` (96 modules), built into `map/war3map.lua` by `tools/build.py`.
- Every item of the first bug pass is fixed; see `backlog.md` ("Fixed during the refactor") for the list and the two open owner decisions.
- None of the fixes after test build 5 have been verified in game yet. The macOS machine had no Warcraft III install, so all in-game testing was done by the owner on Windows from packaged `.w3x` files.
- `DEV_MODE = true` in `src/core/config.lua`: PK test commands (`-g 5000`, `-ls 10`, `-r`, `-ci`, `-cu`, `-invul`, `-k`, `-testlist 1`…) and `-atk` are on for every player. Set it to `false` for public releases.

## What was done, in order
1. YDWE map extracted, triggers converted to Lua with wc3-forge, converter output hand-fixed (shadowed `main`/`config`, Lua keyword identifiers, `FourCC` on 1-char rawcodes, string array defaults, `w3i` rebuilt from the original so `TRIGSTR_*` color codes survive).
2. Lua runtime gaps patched in `src/core/`: variable events (`TriggerRegisterVariableEvent` never fires for Lua globals), pcall-guarded callbacks that print `Lua error:` to chat, Condition/Filter cache, safe `StartTimerBJ`, library handles created in `main` instead of at script root.
3. Single file split into `src/` along the original GUI folders, proven equivalent with `tools/compare_scripts.py`; lint and line-mapping tools added.
4. Five subsystem docs written under `ai_docs/systems/`, then the backlog fixed: test commands gated, boss respawn, custom value ownership, group/location leaks, instance boss resets, Bernaoz aura, Nature Strike and Stunning Strike/Mana Strike formulas, Quest 5, repeatable quest log, `-d`/`-clear`, dead `Unit Event` and `Quest * Old` code removed, save/load rewritten with tests.

## In-game autotests (2026-11-28)
Run by the agent on the Windows machine (see "In-game autotests" in `CLAUDE.md`). 13 tests cover the checklist below except the visual items (loading screen colors, floating numbers, `-atk` vs hero panel) and multiplayer. Last run: 13/13 pass, no Lua errors. They found and fixed three Lua-only bugs: `StringHash(nil)` on every damage spell, save codes never loading (32-bit integers), pet not following after `-load`.

## Verify in game (test build 7)
Build a fresh `.w3x` (see "Test builds" in `CLAUDE.md`) and check, roughly in this order:
1. Map loads; loading screen text is colored; no red `Lua error:` lines in chat. Map any error line back with `python3 tools/where.py <message>`.
2. Save/load: `-g 5000`, `-ls 10`, equip items and put some in the pet's bags, `-save`, then `-load <code>`: same hero, level, XP, gold, items with charges. A code with one character changed, an empty `-load `, and another player's code must all print `Load failed`.
3. Floating damage numbers on every creep; Stunning Strike (human Q) deals 10 × armor; elf Mana Strike / Nature Strike scale with level as their tooltips say. Compare `-atk` (selected unit) with the hero panel: `ARM` should match the total armor (verified: `BlzGetUnitArmor` includes bonus armor). `ATK` should match the hero panel's average (fixed in block 1; `BlzGetUnitBaseDamage` already includes the primary attribute bonus).
4. Bosses: kill Vulfern / Bernaoz / Taro'zulag, wait 240 s for the respawn; Taro'zulag's phase taunts and adds work again after the respawn. Bernaoz keeps the vampiric aura 9 s after casting.
5. Instance bosses: enter Amatista or Noaru, leave or die inside; the boss resets home at full HP; nothing resets after the boss is dead; no `EVADE`/`Begin` debug text.
6. Hero death does not spawn extra creeps nearby (custom value is now UnitDex's alone).
7. Multiplayer with a second player if possible: no desync during `-ci`/`-cu`, boss fights, save/load.

## Windows machine setup
1. `git clone git@github.com:RBianko/restoria.git`, `git checkout lua-convert`. `.gitattributes` keeps map binaries byte-exact and code files LF; do not enable `core.autocrlf` conversions for this repo.
2. Python 3 and Lua 5.3+ on PATH (`scoop install lua`; `tools/build.py` and `tools/test.py` also find `lua54`/`luac54`). Check with `python tools/build.py --check` and `python tools/test.py`.
3. wc3-forge: install the Windows release from https://github.com/StephenSHorton/wc3-forge/releases and register its MCP server: `claude mcp add wc3-forge --scope user -- "C:\Program Files\wc3-forge\wc3-forge.exe" --mcp` (adjust the path). Keep the editor running with `map/` opened via Open Map Folder while the agent works.
4. Test builds go to a folder of your choice instead of `~/Downloads/claude/restoria/` (that path is the macOS convention); copy the `.w3x` into `Documents\Warcraft III\Maps\`.
5. With the game on the same machine, the agent can drive tests itself: launch `"<WC3>\_retail_\x86_64\Warcraft III.exe" -launch -loadfile "<path>.w3x"` and have test code write results with `PreloadGenClear/PreloadGenStart/Preload/PreloadGenEnd` into `Documents\Warcraft III\CustomMapData\`, then read that file. https://github.com/BenqsXd/wc3-mcp (Windows only) is an alternative MCP that can drive the World Editor and the game.

### Current Windows machine (set up 2026-11-28)
- Lua 5.4.6 in `%LOCALAPPDATA%\Programs\Lua\bin` (on the user PATH), extracted from the DEVCOM `Lua-5.4.6-win64.msi` with `msiexec /a`; `winget` could not reach its source here.
- wc3-forge v1.0.7 portable zip in `%LOCALAPPDATA%\Programs\wc3-forge\wc3-forge.exe`.
- Warcraft III: `C:\Games\Warcraft III\_retail_\x86_64\Warcraft III.exe`; documents folder is `%USERPROFILE%\OneDrive\Документы\Warcraft III` (Maps, CustomMapData).

## Rules that are easy to break
- Edit `src/`, never `map/war3map.lua`; build after every change.
- Never save the map from World Editor (empty triggers would wipe the script) and never let wc3-forge rewrite `map/war3map.w3i` (it strips color codes). World Editor is fine for looking at terrain and objects.
- After `map_save_as`, re-open the `map/` folder in wc3-forge, otherwise later edits go into the `.w3x`.
- No handles at script root; no `pairs` over tables whose order affects game state.

## Plan
`ai_docs/roadmap.md` is the agreed plan (core systems rewrite before new content), one block per session. Start the next session there.
- Block 0 (Foundation) done: new code follows `style.md` and uses `Events`, `Spells`, `Damage`, `Heal`, `Stats` from `src/core/`; engine facts are in `systems/libs.md` ("Lua runtime facts").
- Block 1 (Damage) done: `core/damage.lua` replaced the PK damage engine (`Damage.deal/onBefore/onAfter`, `Damage.init()` from `main`), attack damage helpers live in `core/stats.lua`, the 5 damage spells are `Spells.register` handlers, the printer is a `Damage.onAfter` handler. Mana Strike damage dropped (attack damage overcount fixed). Last `--fast` run: 27/27 pass, no Lua errors. Next: block 2 (spell power and heal power), which needs 4a (item dispatcher) first.
- Block 4 (Inventory, pickup pipeline, equipment, incl. 4a) done: `systems/items.lua` is the only pickup/drop owner (validate bound → level → slots → hero class, then craft and gold coin, then set stacks and spell/heal power, then `Items.onChanged`), binding is `Items.bind/ownerOf`, equipment rules are data tables, bag switches are suppressed (`Items.whileSwitchingBags`). Fixed: charge duplication on partial stacking. Last `--fast` run: 36/36 pass, no Lua errors. Next: block 2 (recompute spell/heal power from `Items.onChanged`), then 5 (craft) and 6 (sets).
- Block 2 (Spell power and heal power) done: `Stats.define` rows in `systems/item_stats.lua`, `Stats.get` recomputes from the hero's 6 slots (the `Items` dispatcher calls `Stats.refresh` before `onChanged`, skipping the item being dropped, which is still in its slot during the drop event), cache per unit cleared on deindex, pets read 0; `SpellPower_OnItem` and all YDHT spell/heal rows are gone. Found: profession swap drops items the new level 1 hero cannot hold (`backlog.md`, block 7). Last `--fast` run: 43/43 pass, no Lua errors. Next: block 3 (heals) or 5 (craft).
- Block 6 (Item sets) done: `ItemSets` (`systems/item_sets.lua`) data rows replace Wietlol ISS; tiers are recomputed from distinct set item types on the hero's slots by the `Items` dispatcher after `Stats.refresh` (cumulative tiers, shared A02V held while any set grants it, pets and duplicates do not count); `Items.refresh(unit)` re-notifies after the profession swap. New engine fact in `libs.md`: `UnitRemoveAbility` strips an item's copy of the same ability. wc3-forge recipe for new sets in `systems/game_systems.md`. Open owner question: Huntress 2 pc bonus A02V is the same ability I01Q (a Huntress piece) carries, so with I01Q among the pieces the bonus does not stack (+15, not +30), as before. Next: block 3 (heals) or 5 (craft).
- Block 10 (Leak cleanup) done: pet, pick, hero respawn, creep respawn, quests, Vulfern/Bernaoz/Taro'zulag/Amatista/Noaru, teleport and vote kick use coordinates, local groups/forces and destroyed effects; helpers `TeleportPlayerHeroes` (`systems/teleport.lua`) and `QuestPlayerForce` / `QuestMessageAllies` / `DisplayTextToAllies` (`quests/setup.lua`). Behaviour bugs found but left open are in `backlog.md`. Ovo is untouched. Next: block 3 (heals) or 5 (craft).
- Block 3 (Heals) done: `Heal.apply` (`core/heal.lua`) applies the source's heal power, caps at max life, prints a green `+N` of the healed amount and returns it; High Elf A000, A016, A01K (now `Spells.register`), pet potion, Amatista life steal and Noaru +500 use it; the Bribe heal printer, `udg_NextHeal*`, `gg_trg_Heal_Unit` and `YDHT` are gone. Only scripted heals print (owner). A016/A01K now get heal power. Last `--fast` run: 71/71 pass, no Lua errors. Next: block 5 (craft, pet's open bag counts) or 7 (professions).
- Block 5 (Craft) done: `Craft` (`systems/craft.lua`) replaces `libs/item_recipe.lua` and the `udg_Recipe_*` fill trigger; `RECIPES` rows (same 18 recipes) are validated at load and probed with `CreateItem` at init; the pure `Craft.match` matcher counts charges over the hero's slots plus the pet's open bag (owner decision), the result goes to the hero bound to its owner (at its feet when the hero is full), and `Craft.run` rescans after every craft, so chained recipes never use stale data. Pet pickups now craft into the hero. Last `--fast` run: 77/77 pass, no Lua errors. Next: block 7 (professions).
- Block 7 (Professions, incl. slice 9a) done: `Professions` (`heroes/professions.lua`) data rows replace `Proff 1 Setup/Get` and the 10 legacy triggers; Berserk, Shaman, Warlock and Enchantress work through one flow (base → level → book, then a swap that keeps level, XP, item slots, charges, bindings, pet and stats); skill level requirements (old `R000`) are enforced from the table; A01K deals its tooltip damage, A016 only heals; Padshii code and preplaced unit deleted. Save v2 format agreed (`systems/game_systems.md`). **wc3-forge here corrupts object data on save** (no metadata; see `backlog.md`): Padshii object data and the `R000` fields are still in the map; do not save object edits with this build. Next: block 8 (skill books) on top of `Professions.of` / `skills`.
- Block 8 (Skill books) done: `SkillBooks` (`systems/skill_books.lua`) replaces the shared YDWE dialog: per-player dialog and state, candidates from the hero's profession skills (level `tier - 1`, under the ability's level count), only the book user's hero levels up, refunds on Cancel / no candidate / non-profession hero, no A02S fallback. `Professions.skillLevels(hero)` and `SkillBooks.maxLevel` are the hooks for save v2. Tooltip text fixes ("Grows every 5 levels") wait in `backlog.md`, "Object data edits pending", until wc3-forge can write object data and strings safely. Next: block 9 (save/load v2).
- Block 9 (Save/load v2) done: format 2 saves the skill levels of `Professions.savedSkills` (profession skills with book levels, learned base-hero skills from the new `BASE_SKILLS` table); load validates them before touching the player's units, restores profession skills with `grantSkills` + `SetUnitAbilityLevel` and base skills with `SelectHeroSkill` (unspent points kept); v1 codes still load with default skills. Last `--only` run (save, professions, skill books, stats, items, sets load): 37/37 pass, no Lua errors. **Every roadmap block is done.**
- Professions v2 (follow-up, owner decision 2026-11-28): a profession is taught by its mentor unit (`mentor` = the preplaced unit's type, `TriggerRegisterUnitInRange`, `MENTOR_RANGE` 300) instead of a trigger rect; `Professions.init` verifies every row against object data and the placed mentors and fails loudly; autotests are generated per row (`autotest/profession_cases.lua`), so a new row gets swap, rejection and unlock tests for free ("How to add a profession" in `systems/heroes.md`). Last `--only` run (all profession, skill book, save/load tests, `stats_profession_swap`, `sets_profession_swap`): 27/27 pass, no Lua errors.
- Boss block B1 (`boss_framework.md`) done: `core/boss.lua` (`Boss.define`, fight state with generation counter, fight-owned units/effects/timers/coroutine waits cleaned up on reset and death, leash, once-only phases from `Damage.onAfter`, respawn, `Boss.onEvent`) replaces `boss_arena.lua` and the `Resb`/`Resp` respawn triggers. Vulfern and Bernaoz are `Boss.define` entries whose reactions only apply to the boss unit itself, and reset home at full HP when no hero is within 1500 for 10 s; Taro'zulag respawns through the module and keeps its legacy phases until B2. Boss autotests moved to `autotest/tests/bosses.lua` with `BT_*` helpers. Last `--only` run (all boss tests incl. `boss_respawn_240s`, Amatista/Noaru, boss heals): 22/22 pass, no Lua errors. Next: B2 (Taro'zulag).
- In this PowerShell session Lua was not on PATH; prepend `$env:LOCALAPPDATA\Programs\Lua\bin` if `build.py` says `luac not found`. `autotest.py run` defaults to `--timeout 900`.

## Next steps (roadmap complete)
1. Full autotest suite: `python tools/autotest.py prepare` (no `--only`, ~8 min), package, `python -u tools/autotest.py run`; fix what fails.
2. Test build per "Test builds" in `CLAUDE.md`; owner plays the "Verify in game" list, plus save/load of a profession hero with book-leveled skills and of a base hero with learned skills, and a pre-block-9 (v1) code.
3. Merge `lua-convert` into `main` once the test build passes.
4. Afterwards: object data edits waiting in `backlog.md` (needs a wc3-forge build that writes object data safely), then new content as data rows.

## Next steps (older list, superseded by the roadmap where they overlap)
1. Run the checks above, fix what breaks, merge `lua-convert` into `main`.
2. ~~Owner decisions: heal printer, Padshii / MagTmi / Volwebnica~~ (decided, see the roadmap's owner decisions log).
3. Clean the remaining minor leaks listed in the "Suspicious code" sections of `systems/*.md`, system by system, replacing YDLOC hashtable "locals" with plain Lua locals as each system is touched.
4. Before a public release: `DEV_MODE = false`, test in multiplayer.

## macOS notes
- wc3-forge is built from source at `~/DEV/wc3-forge`; rebuild with `GOTOOLCHAIN=go1.26.0 wails build` (Go 1.27 breaks Wails v2.12 binding generation).
- Warcraft III was not installed on the Mac, so the agent could not run the map there.
