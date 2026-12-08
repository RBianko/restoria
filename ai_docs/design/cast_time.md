# Cast time for magic skills (WoW / Lineage 2 style): research and design

Date 2026-12-03. Owner request: magic skills get a cast time with a visible cast bar; the spell fires at the end;
moving (and stun / silence / death) interrupts it. Scope: research of open work, inventory of the map's hero skills,
design, per-skill numbers, refactor plan. Nothing in the repo was changed.

---

## 1. Research

### 1.1 Candidates (open, reusable work)

Hive pages answer 403 to scripts; they were read through web.archive.org copies. "Unverified" = the page itself could
not be read, only a search snippet.

| # | Resource | Author | Lang | Reuse terms stated | What it does | MP safety | Deps | Runs in 2.0 Lua as is | Verdict |
|---|---|---|---|---|---|---|---|---|---|
| 1 | [JCast advanced casting system](https://www.hiveworkshop.com/threads/jcast-advanced-casting-system.170995/) (also on [TheHelper](https://www.thehelper.net/goto/post?id=1201016)) | "profet" (snippet, unverified) | vJASS | none seen (unverified) | Replaces the whole WC3 cast: variable cast / channel time, buffs and items change it, damage pushback, one-call interrupt, optional cast bar (snippets) | unknown | unknown | No (vJASS, page unreadable) | **Reuse idea**: its feature list is our API checklist (time modifiers, pushback, `interrupt()`, bar) |
| 2 | [Casting-Channeling Bar v1.6.0](https://www.hiveworkshop.com/threads/casting-channeling-bar-v1-6-0.204524/) | maddeem | GUI + custom script | Hive "Approved", "recommended"; no license | Text-tag bar (a row of `l` characters in the caster's player colour) over the caster from "begins channeling"; follows the caster; hidden for players without vision of the caster; cast times typed per ability/level into a hashtable; reversed fill for channels. Display only: it mirrors the object's cast time, it does not create casts | Safe (text tags, vision check) | a unit indexer (Bribe's) | No (GUI), logic is ~40 lines | **Reuse idea**: the overhead bar for allies as a text tag |
| 3 | [CastBarSystem v1.12](https://www.hiveworkshop.com/resources/castbarsystem.47533/) | Flux | vJASS | not seen (403, no archive) | Create / modify cast bars; `CastBarShow` and `CastBarShowText` "work in local blocks and can be used with GetLocalPlayer()" (snippet) | per-player by design (snippet) | unverified | No | **Skip**: the bar part we need is ~60 lines of Lua (row 5-6) |
| 4 | [ProgressBars v2.0.1](https://www.hiveworkshop.com/threads/progressbars-v2-0-1.245414/) | TriggerHappy | vJASS | Hive "Approved", "recommended"; credits JesusHipster (model), Vexorian | World-space bar over a unit: a dummy unit with a bar model whose animation speed sets the fill; recycles dummies; `targetUnit`, `zOffset`, `color`, `setPercentage` | Safe (units) | TimerUtils, optional BoundSentinel, imported bar model + dummy unit type | No (vJASS) | **Reuse idea** only if the owner wants a pretty overhead bar later (needs an imported model) |
| 5 | [UI: Creating a Bar](https://www.hiveworkshop.com/threads/ui-creating-a-bar.316254/) | Tasyen | JASS + Lua | tutorial | `SIMPLESTATUSBAR` fills a texture left to right by value vs min/max (`BlzFrameSetValue`, `BlzFrameSetMinMaxValue`); colour via team-colour textures or a white texture + `BlzFrameSetVertexColor` (crashed in 1.31.1, fine in 1.32); per player: create the frame for everyone, then show/update it inside `GetLocalPlayer()` (reply #6) | Safe when created for all and only shown/updated locally | none (fdf variant needs a toc import) | Yes | **Reuse code** (pattern) |
| 6 | [The Big UI-Frame Tutorial](https://www.hiveworkshop.com/threads/the-big-ui-frame-tutorial.335296/) | Tasyen | Lua examples | tutorial | "Bar without FDF": `BlzCreateFrameByType("SIMPLESTATUSBAR", "", BlzGetFrameByName("ConsoleUI", 0), "", 0)` + `BlzFrameSetTexture(bar, "replaceabletextures\\teamcolor\\teamcolor0N", 0, false)`; "ModelBar without FDF": `STATUSBAR` + `BlzFrameSetModel(bar, "ui/feedback/progressbar/timerbar.mdx", 0)`; two stacked SIMPLESTATUSBARs as fore/background. Desync rules: `BlzGetFrameByName` / `BlzFrameGetParent` / `BlzGetOriginFrame` allocate a handle the first time, so calling them first inside a `GetLocalPlayer` block desyncs; `BlzFrameGetValue` / `BlzFrameIsVisible` are local | Rules given | none | Yes | **Reuse code**: our bar is example "Bar without FDF" |
| 7 | [GUI Spell System v1.8.0.0](https://www.hiveworkshop.com/threads/gui-spell-system-v1-8-0-0.273415/) | Bribe | GUI | Hive "director's cut" | Unified spell events incl. end-cast, a "completed" flag that tells a finished channel from a cancelled one | n/a | GUI vars | No | **Skip** (we have `Spells`/`Events`); idea already in the map (Prophet/Sniper end-cast rule) |
| 8 | [SpellEvent](https://www.hiveworkshop.com/threads/spellevent.301895/) | AGD | vJASS | credits Bribe, Nestharus, Anitarf | Spell instances with onStart / periodic / onEnd, events cast / channel / effect / endcast / finish | n/a | vJASS | No | **Skip** |
| 9 | SpellFramework ([thread 325448](https://www.hiveworkshop.com/threads/325448)) | unverified | vJASS | unverified | Five spell event types, two-phase handlers; "event cancelling ... crashes the game" in Reforged (snippet) | n/a | n/a | No | **Skip** |
| 10 | [Progress bar dummy test map](https://www.hiveworkshop.com/resources/progress-bar-dummy-test-map.88287) | unverified | GUI | unverified | Overhead effect whose time scale matches the cast time | n/a | imported model | No | **Skip**: `BlzSetSpecialEffectTimeScale` reportedly does nothing on unit-attached effects ([thread](https://www.hiveworkshop.com/threads/blzplayspecialeffectwithtimescale.325040/), snippet) |
| 11 | [Struggling with math involved with Cast Bar (Lua)](https://www.hiveworkshop.com/threads/struggling-with-math-involved-with-cast-bar-lua.326133/) | Uncle (moderator) and others, 2020 | Lua | forum | Overhead "GenericBar" unit model with 100 animations, `SetUnitAnimationByIndex(bar, percent)` on a timer | Safe | imported model + unit | Partly | **Skip** (model import; text tag is enough for v1) |

No open Lua cast-time system for Reforged was found (Hive, GitHub searches). The useful reuse is Tasyen's frame
pattern (code) and JCast's / maddeem's ideas.

### 1.2 Engine facts

From the web (link per fact):
1. Event order of a cast: begins channeling (`SPELL_CHANNEL`) → *Casting Time* (`acas`) → begins casting
   (`SPELL_CAST`) → cast point → starts the effect (`SPELL_EFFECT`) → *Follow Through Time* (Channel `Ncl1`) → finishes
   casting (`SPELL_FINISH`) → backswing → stops casting (`SPELL_ENDCAST`). "Begins channeling" fires before the cast
   time, "begins casting" after it. Channel's follow-through is the time between effect and finish (Maker's addition).
   Source: [Casting Events Guide](https://www.hiveworkshop.com/threads/casting-events-guide.228472/) (Starquizer, 2013,
   approved tutorial). Exceptions: for Blizzard / Rain of Fire the casting time is the wave interval, for Flame Strike
   the delay before the pillar.
2. Interrupts (same guide): `stop` cancels at any time between channeling and finish. Stun between channeling and
   effect: the caster re-casts after the stun if no other order came and mana suffices; stun after the effect: the
   spell is disrupted and the mana is lost. Entangle / silence: disrupt; before the effect no mana is spent.
   Move / attack / another spell issued *before the effect* is queued until the spell finishes (guide's claim;
   **unverified**, contradicts the usual cast-point cancel, needs our probe P1).
3. Mana and cooldown are taken at the effect; a `stop` / `move` issued from inside the begins-channeling or
   begins-casting event prevents effect, mana and cooldown, except for an instant Channel-based spell, where effect and
   mana still happen (reply #6, Wareditor, 2016, same thread). Cancelling a spell in its cast point spends no mana and
   no cooldown (Liquipedia, via search snippet; **unverified**, page 403).
4. `acas` per level is ignored: custom abilities use the level-1 casting time for every level, "barring edge cases like
   Blizzard and Flame Strike" ([Blizzard bug report, 2024-01-15](https://us.forums.blizzard.com/en/warcraft3/t/casting-time-is-ignored-after-level-1/31687),
   no reply). Same report for Mass Teleport's casting delay
   ([2025-07-23](https://us.forums.blizzard.com/en/warcraft3/t/mass-teleport-casting-delay-issue/36707)).
5. `BlzSetAbilityRealLevelField(..., ABILITY_RLF_CASTING_TIME, ...)` "does not work for channel"; "one could simulate
   casting time by using `ABILITY_RLF_FOLLOW_THROUGH_TIME`, which works" (Lt_Hawkeye, 2022-03, in
   [List of non-working object data constants](https://www.hiveworkshop.com/threads/list-of-non-working-object-data-constants.317769/)).
   Setting the cast time from the cast trigger is too late for that cast, and it reportedly does not work before the
   ability is learned ([thread 353465](https://www.hiveworkshop.com/threads/set-casting-time-of-ability-not-working.353465/),
   snippet, **unverified**). Level index is 0-based ([jassbot doc](https://lep.duckdns.org/jassbot/doc/BlzSetAbilityRealLevelField)).
6. A channelled spell stops when the caster gets a new order ([classic.battle.net spell basics](https://classic.battle.net/war3/basics/spellbasics.shtml), Earthquake example).
7. Per-player UI: create frames for every player (synchronously, outside local blocks), store the handles, and only
   show / set value / set text inside `if GetLocalPlayer() == p`; frame getters are asynchronous; first
   `BlzGetFrameByName` inside a local block desyncs (Tasyen, row 6). Frame work should start at elapsed time 0 s, not
   map init (row 6, "GUI and Frames").
8. `SIMPLESTATUSBAR` needs no fdf/toc when made with `BlzCreateFrameByType` (row 6); default range 0-100 (row 5).
9. Pushback: no native mechanism; JCast scripts it (row 1). Nothing native can lengthen a running `acas` (no source
   says otherwise; **unverified**).

Already verified in this map (`ai_docs/systems/libs.md`, "Lua runtime facts"):
- Channel `ANcl` with a follow-through: `GetUnitCurrentOrder` stays the channel order whether the cast runs out or is
  broken; `SPELL_ENDCAST` comes at the end of the follow-through or at the interruption; with `Ncl5` 0 a move order
  ends it; with `Ncl5` 1 script `stop` / `move` are refused. Resurrection (A2P3, 3 s) and Deadeye (A2N5, 1.5 s) already
  fire only when end-cast comes after at least the full time minus slack (`Prophet.completed`, `Sniper.aimed`).
- Channel order strings must be real unused ones; `Ncl6 = channel` is refused.
- Ending a creep's channel from a damage event: `stop` did not work, `UnitRemoveAbility` on a 0 s timer did.
- `TEXT` frames by type render in 2.0 (zone titles, `BlzCreateFrameByType("TEXT", ...)`); do not scale them.
- Text tags: at most 100 at once; nil from `CreateTextTag` tolerated.
- `A000` Weak healing and `A001` Magical strike (Elfie) already have a native `acas` 1.0 s in object data (only skills
  with a cast time today).

---

## 2. Map today

Object data read with `tools/objedit.py get` (`acas` / `acdn` / `amcs` / base; "-" = field absent = stock default).
No hero skill except A000/A001 has `acas`. Implementation: **S** = stock ability + `Spells.register` script on effect
(stock damage field 0), **C** = `ANcl` copy + script, **O** = object data only, **P** = passive scripted elsewhere,
**ET** = end-cast timing rule, **Ch** = `Channel.track`, **D** = `DummyCast` for a side effect.

### Base heroes (levels 1-10)
| Code | Skill | Hero | Base | Kind | Impl | acas | CD | Role |
|---|---|---|---|---|---|---|---|---|
| A005 | Stunning strike | Man | AHtb | physical | S | - | 8 | melee opener |
| A006 | Reinforced armour | Man | AHad | passive | O | - | - | |
| A02Z | Weakening Scream | Orc | Acht | debuff | O | - | 8 | |
| A02U | Speed warrior | Orc | Absk | buff | O | - | 15 | |
| A000 | Weak healing | Elfie | AHhb | heal | S | **1.0** | 8 | only heal |
| A001 | Magical strike | Elfie | ANab | magic nuke | S | **1.0** | 8 | only nuke |
| A01S | Mana Strike | Elf | AOcl | physical | S | - | 8 | |
| A003 | Nature Strike | Elf | AHtb | magic nuke (STR+AGI+INT) | S (delay by distance) | - | 8 | |

### Tier 1 professions
| Code | Skill | Profession | Base | Kind | Impl | CD | Mana L1 | Role |
|---|---|---|---|---|---|---|---|---|
| A012 / A00V / A013 | Rage Strike / Weakening Scream / Rage | Berserk | AOcr / Aroa / Absk | passive / debuff / buff | O | - / 15 / 15 | | melee |
| A00T | Lightning Strike | Shaman | AOcl | magic nuke | S | 7 | 20 | main nuke |
| A01R | Combat Balance | Shaman | Ainf | HoT | S | 15 | 20 | sustain |
| A017 | Inspiration | Shaman | Acri | debuff | O | 16 | 15 | |
| A01I | Curse | Warlock | ANab | DoT | S | 8 | 20 | filler DoT |
| A01J | Magic of Darkness | Warlock | AHtb | magic nuke + stun | S | 12 | 25 | main nuke |
| A01K | Deception of Death | Warlock | ACdc | drain nuke + self-heal | S | 12 | 40 | emergency |
| A016 | Magic of Light | Enchantress | AHhb | direct heal | S | 5 (stock) | 15 | main heal |
| A01O | Stream of Light | Enchantress | AOhw | chain heal | S | 10 | 40 | group heal |
| A01P | Magical Gift | Enchantress | ANmr | buff | O | 20 | 30 | |
| A009 / A008 / A00Q | Shield Strike / Steel Armor / Call of Courage | Knight | AHtb / AHad / Aroa | physical / passive / buff | S / P / P | 10 / - / 15 | | melee |
| A01B / A01D / A01E | Druid Armour / Battle Fury / Spirit of Struggle | Battle Druid | Ansk / AOws / Aamk | passive / physical AoE / passive | P / S / P | - / 15 / - | | melee |
| A00R | Regeneration | Druid | Ainf | HoT | S | 12 | 30 | heal |
| A01H | Storm Magic | Druid | AHtb | magic nuke + stun | S | 9 (stock) | 25 | nuke |
| A00W | Magic of the Forest | Druid | ANab | DoT 5 s | S | 15 | 45 | DoT |
| A01M | Fire Magic | Mage | AEsh | magic burst over 3 s | S | 8 (stock) | 25 | main nuke (x2.2) |
| A01G | Ice Magic | Mage | ANab | magic nuke + slow | S | 8 | 20 | main nuke (x2.2) |
| A018 | Regeneration of Magic | Mage | AHab | aura | O | - | | |
| A01N / A01L / A01F | Arrow Fan / Archery / Spiked Net | Archer | AEfk / ACac / AEer | physical | S / O / S | 7 / - / 12 | | ranged physical |
| A01C | Death Scream | Cursed | AEfk | magic PBAoE | S | 10 | 20 | AoE |
| A019 / A01A | Scream of Terror / Obsession | Cursed | ANht / ANso | debuff | O | 10 / - | | |
| A015 / A00S / A05T | Hiking Aura / Cleansing Intelligence / Wind Walk | Bard | AOae / AIlp / AOwk | aura / mana / backstab | O / O / S | - / 12..4 / 8 | | melee |

### Tier 2 professions (Q W E R + ult D)
| Profession | Skills (base, impl, CD) | Ult (base, impl, CD L1) | Caster? |
|---|---|---|---|
| Rider | A013 K; A2R1 Momentum (passive); A2R2 Trample (AOws, S, 10); A2R3 Cleave (O) | A2R4 Whirlwind (ANcl, C, 90) | melee |
| Sorcerer | **A2S1 Flamestrike** (AHfs, S, 0.8 s landing delay, 10); A2S2 Elemental Burst (AHtc PBAoE, S, 14); A2S3 Frost Nova (AUfn, S, 9); A2S4 Arcane Aura (P) | **A2S5 Meteor** (ANcl point, C, 1.5 s fall, 90) | caster |
| Prophet | **A016** K; A2P1 Sanctuary (ANcl zone, C, 20); A2P2 Wellspring (Ainf buff, S, 25); A2P4 Holy Nova (ANcl PBAoE, C, 9) | **A2P3 Resurrection** (ANcl 3 s follow-through, ET, 150) | healer |
| Defender | A2D1 Bulwark (P); A2D5 Shield Slam (ANcl, C+D, 10); A2D3 Shield Charge (ANcl + Dash, 12); A2D4 Retribution (P) | A2D6 Shield Wall (Absk, 90) | melee |
| Fallen | A2F1 Dark Strike (ANcl, C, 8); A2F2 Wrath Stance (AEim); A2F3 Blood Pact (Absk); A2F4 Soul Harvest (P) | A2F5 Deathless Rage (ANcl, 120) | melee |
| Paladin | A00Q K; A2L1 Holy Shock (ANcl, C, 6); A2L2 Seal (ANcl DoT/HoT, C, 12); A2L3 Brand (P) | A2L4 Divine Aegis (ANcl, 120) | melee hybrid |
| Overlord | A01I K Curse (DoT); A2O1 Soul Siphon (ANdr, Ch 4 s, 12); A2O2 Hex of Decay (AEsh DoT 12 s, S, 10); A2O3 Dread Radiance (P) | **A2O4 Plague Nova** (ANcl PBAoE DoT, C, 90) | caster |
| Warcrafter | A01R K HoT; A2W1 War Banner (ANcl zone, 25); A2W2 Thunder Cloud (ANcl zone, 16); A2W3 Spirit Link (ANcl, 40) | A2W6 War Drums (ANcl buff + D, 90) | support |
| The Seer | **A2E1 Chain Lightning** (ANcl, C, 8); A2E2 Earthsplitter (AUim line stun, S, 12); A2E3 Storm Shield (Alsh, S, 15); A2E4 Storm Totem (ANcl ward, 30) | **A2E5 Maelstrom** (ANcl zone, C, 90) | caster |
| Soul Warden (Wrath) | A2U4 (P); A2U1 Spirit Leap (ANcl + Dash, 14); A2U2 Maul (ANcl, 7); A2U3 Spirit Form (Absk, 45) | A2U5 Spirit Beast (ANcl, 120) | melee |
| Keeper | A2K1 Lifebloom (Ainf HoT, 4); A2K5 Insect Swarm (ANcl zone + D silence, 12); **A2K3 Thornbind** (AEer nuke + root, S, 10); A2K4 Barkskin (ANcl, 18) | **A2K2 Grove Guardian** (ANcl summon + heal, C, 90) | healer |
| Herald | A2H1 Ambush (AOwk); A2H2 War Song (aura); A2H3 (P); A2H4 Rallying Verse (ANcl, 18) | A2H6 Final Crescendo (Absk, 90) | melee |
| Sniper | A01L K; A2N1 Piercing Shot (AUcs line, 9); A2N2 Fall Back (ANcl + Dash, 12); A2N3 Hawk (ANcl summon, 50) | **A2N5 Deadeye** (ANcl 1.5 s aim, ET, 60) | ranged physical |
| Damned | A019 K; A2M1 Doom Brand (ANcl debuff, 12); A2M2 Drain Spirit (ANcl tether, mobile, 14); A2M3 Wail (ANcl PBAoE fear, 22) | A2M4 Requiem (ANcl debuff, 90) | support |

Code paths that matter for cast time:
- `src/core/spells.lua`: one `EVENT_PLAYER_UNIT_SPELL_EFFECT` listener, `handler(caster, target, level, x, y)`.
- `src/heroes/spells/profession_skills.lua`: the 18 tier-1 rows dispatched by `shape` from `SkillScaling.ROWS`.
- Other `SPELL_EFFECT` listeners that assume "the spell went off at effect": `prophet.lua` `onSpell` (Wellspring
  refunds the next spell's mana), `pet.lua` `PetAfraidCast`, `q04_06_beorn.lua`.
- End-cast duplicates to fold into one module: `Prophet.completed` + `Sniper.aimed` (`SPELL_ENDCAST`).
- No custom fdf/toc in `map/`; one frame in the code (`world/zone_titles.lua`, `TEXT` by type, local visibility).

---

## 3. Design

### 3.1 Mechanic (recommended defaults)
- **Flow**: the player orders the skill → the hero walks into range as usual → the cast starts (bar appears, hero
  plays the spell/channel animation, faces the target) → after `castTime` the effect fires (the existing handler
  runs with the level, target and point taken at the start) → bar flashes green and hides.
- **Interrupts** (bar turns red with "Interrupted", 0.6 s): any new order (move, attack, stop `S`, another spell, hold
  is not an order change), stun, silence, hex, sleep (anything that ends a Channel natively), death, the hero being
  displaced more than 50 units (knockback, dash, boss `SetUnitX/Y`), a unit target that dies, turns hidden or invisible
  to the caster or goes beyond cast range + 300.
- **Damage**: no interrupt and **no pushback** in v1 (packs of creeps hit casters constantly in a 3-player ORPG; WoW
  removed pushback too). The core keeps a `pushback` hook, off.
- **Mana and cooldown on interrupt: nothing spent** (WoW). The engine takes them when the channel starts; the core
  gives the mana back (amount read at the start) and ends the cooldown (`BlzEndUnitAbilityCooldown`). Since
  2026-12-08 the mana goes back at the start and is charged only when the cast lands; a caster below the cost fails
  (5.3).
- **Turning**: no turning during the cast (channel); point spells land at the point chosen at the start; unit-target
  spells hit the target where it is at the end.
- **Instant casts**: everything not in the skill table below stays instant. Procs: `Cast.grantInstant(unit,
  {codes, charges = 1, duration})` makes the next matching cast instant (consumed at the start). v1 ships the hook and
  one proc (open question 4).
- **Global cooldown**: none. WC3 kits are cooldown-driven; the cast time already gates casters.
- **Bosses and creeps**: keep separate. Boss windups stay in the boss framework (`BossFx` telegraphs, `fight:say`);
  creep channels (Deadly Way Unholy Mending) stay as they are. The cast-bar module exposes
  `CastBar.overhead(unit, label, seconds)` so a boss windup can show the same overhead bar later (one line per boss);
  "kickable" boss casts are a separate design block. Built 2026-12-03 (`fight:castBar`, `bosses.md`).

### 3.2 Implementation approach

Three options from the research:

| Option | How | Pros | Cons |
|---|---|---|---|
| A. Native `acas` + events | Set Casting Time on the existing stock objects; script only draws the bar from `SPELL_CHANNEL` to `SPELL_EFFECT`, red on `SPELL_ENDCAST` without effect | Stock visuals (stun, slow, missiles) stay; engine spends nothing on interrupt; the owner can edit it in World Editor | Level-1 time for every level (fact 4); runtime setter unreliable (fact 5) so no procs / haste; no pushback; move during cast may be queued, not interrupting (fact 2, unverified); stun re-casts after the stun |
| **B. Scripted cast on a Channel hold (recommended)** | The skill object is an `ANcl` copy (most tier-2 caster skills already are) with follow-through `Ncl1` = cast time + 1 s and `Ncl5` 0. On effect, `Cast` starts its own deadline timer; at the deadline it marks the cast done, issues `stop` (end-cast is then ignored) and runs the handler. An end-cast before the deadline = interrupted → refund | Uses engine behaviour already proven in this map (Resurrection, Deadeye); the script owns the time, so per-level times, procs, haste and pushback are possible; one code path; interrupts come from the engine (orders, stun, silence) | Mana / CD paid at the start, so refunds are scripted (exploit risk, see Wellspring); stock-based tier-1 skills must be rebased to `ANcl` and their stun / slow / root / missile redone with `DummyCast` / effects |
| C. Order interception (JCast-style) | Catch the skill's order, cancel it, run a scripted cast with the hero paused, re-issue the real order at the end | Keeps every stock ability | Re-issued orders re-check range and may walk; recursion guards; pausing kills animations; hardest to test |

**Choice: B.** One `Cast` core on top of `Spells`; the Channel hold gives the WoW behaviour (stand still, any order
breaks it) with facts already confirmed here. A stays a possible shortcut for tier-1 stock skills only if probe P1
shows that a move order during `acas` interrupts without spending mana (then those skills could keep their stock
visuals; per-level times would still be impossible).

### 3.3 `Cast` core API (sketch, `src/core/cast.lua` + `src/core/cast_bar.lua`)

```lua
-- Spells.register gains an options table; nothing else changes for instant skills.
Spells.register("A2E1", chainLightning, {castTime = 1.5})
Spells.register("A00T", handler, {castTime = {1.5, 1.5, 1.5, 1.5, 1.5}, label = "Lightning Strike"})

-- SkillScaling rows carry it, profession_skills.lua passes it through:
{code = "A00T", kind = "damage", shape = "nuke", ..., castTime = 1.5}

Cast.begin(caster, abilityId, level, target, x, y, handler, opts) -- called by Spells on SPELL_EFFECT when castTime > 0
Cast.active(unit)            -- state {code, level, target, x, y, started, deadline, mana} or nil
Cast.interrupt(unit, reason) -- script interrupt (stop order, refund)
Cast.grantInstant(unit, {codes = {"A2S1"}, charges = 1, duration = 8})
Cast.on(fn)                  -- fn(event, state, reason): "start", "finish", "interrupt"; autotests and Wellspring listen
Spells.onCast(fn)            -- "a spell went off": EFFECT for instant skills, Cast finish for cast-time skills
Cast.TIME_SCALE = 1.00       -- autotests only; production values pinned by a data test
```

Pure parts (plain-Lua tested like `Channel.step`): `Cast.timeFor(def, level, mods)` (instant charge, haste factor, the caster's Casting Speed stat since 2026-12-07),
`Cast.step(state, facts) -> "tick" | "done" | reason` (alive, order still the channel, displaced, target lost, range),
`Cast.refund(reason) -> mana?, cooldown?` (interrupts refund both, death refunds the cooldown only).

Runtime:
1. `SPELL_EFFECT` of a cast skill → `Cast.begin`: read the mana cost of the level (`BlzGetUnitAbilityManaCost`), the
   time (`timeFor`), start one shared 0.05 s tick (bar + `step`) and a one-shot deadline timer; `Cast.on("start")`.
   Time 0 (instant charge): handler now, `stop` on a 0 s timer.
2. Deadline → `state.done = true` → `IssueImmediateOrder(caster, "stop")` (end-cast arrives and is ignored) → handler in
   `SafeCall` → `"finish"`. Stopping before the handler means a Lua error in a handler never leaves the hero holding.
3. `SPELL_ENDCAST` of the skill with `done == false`, or `step` returning a reason → `"interrupt"`, refund, bar red.
   Reason `cancel` (order), `died`, `moved`, `lost`, `range`.
4. Unit deindex clears the state; `Ncl1` = cast time + 1 s caps the hold if the script ever fails.

Fixing the effect-time listeners: Wellspring's refund and `PetAfraidCast` move to `Spells.onCast`, so an interrupted
cast cannot collect a Wellspring refund and then a full refund (double refund). Prophet Resurrection and Sniper
Deadeye become `castTime = 3.0` / `1.5` skills (their `completed` / `aimed` rules and `SPELL_ENDCAST` listeners go).

### 3.4 Cast bar UI
- **Own bar (screen)**: created once at elapsed 0 s for all players: background `SIMPLESTATUSBAR` (value 100,
  `teamcolor27`-dark or `ui\feedback\xpbar\human-bigbar-fill` with `BlzFrameSetVertexColor` grey), foreground
  `SIMPLESTATUSBAR` (yellow `teamcolor04` while casting, green `06` on finish, red `00` on interrupt), a `TEXT` frame on
  `ORIGIN_FRAME_GAME_UI` with "Chain Lightning  0.7"; centre (0.4, 0.19), 0.20 x 0.014, above the command card, all
  hidden by default (`BlzFrameSetEnable(false)` so it takes no clicks). Handles stored in locals.
- **Per player**: the tick loops over active casts and only inside `if GetLocalPlayer() == GetOwningPlayer(caster)`
  calls `BlzFrameSetVisible / SetValue / SetText / SetTexture`. Nothing else runs in the local block; no frame getter
  is ever called there; no game logic reads `BlzFrameGetValue`. One hero per player, so one bar per client is enough.
- **Allies see** (as planned; replaced by the bar model, 5.1): a text tag over the caster (maddeem's idea): 20 `|` characters, the filled part in the player's
  colour, label above, moved with the caster every tick; `SetTextTagVisibility(tag, IsUnitVisible(caster,
  GetLocalPlayer()))`; destroyed at the end. Max 7 at once (limit 100).
- **Multiplayer safety**: the cast state (start, deadline, target, refund) is game state driven by synced events and
  timers; only frame visibility / value / text and text-tag visibility are local. Same pattern as `ZoneTitles`.
- **Overhead bar model** (2026-12-03, branch `feat/cast-bar-model`): the owner asked for a real bar instead of the
  `l` cells; boss windups and other players' hero casts both draw it, the cells are gone. See 5.1 "Overhead bar model".

### 3.5 Autotests (no eyes needed)
- `cast_time_data`: every cast skill is an `ANcl` copy with `Ncl5` 0 and `Ncl1` >= cast time + 0.5, and its production
  cast times (pins the table below; `Cast.TIME_SCALE` 1).
- `cast_completes_<shape>` (nuke A00T, heal A016, chain A01O, point A2S1, ult A2S5): no damage / heal before the
  deadline, the formula amount after it, events `start` → `finish`.
- `cast_interrupt_move` / `_stop` / `_stun` (enemy dummy `A2S6` `creepthunderbolt`) / `_silence` (`A2K6`) /
  `_death` / `_displaced` (`SetUnitX`) / `_target_died`: no effect, mana equals the value before the cast,
  `BlzGetUnitAbilityCooldownRemaining` 0 (death: cooldown 0 only), reason as expected.
- `cast_instant_charge`: effect at once, charge consumed, next cast normal.
- `cast_wellspring_no_double_refund`.
- `cast_bar_local` (single player, so local reads are fine): bar visible and rising during the cast, hidden after,
  red after an interrupt; text tag exists during the cast and is gone after.
- Existing Resurrection / Deadeye / balance tests keep passing after the port (they now wait the cast time).
- Plain Lua `tests/cast_test.lua`: `timeFor`, `step`, `refund`, the bar's fill math.

---

## 4. Skill table

### 4.1 Rules
- **Cast time**: direct nukes and direct heals of INT casters / healers (single target, chain, or a ground-targeted
  AoE payload): 1.0-2.0 s; caster ultimates that are one big payload: 2.0 s; Resurrection keeps its 3.0 s.
- **Instant**: DoT / HoT, buffs, debuffs, auras, zones / wards / summons, PBAoE "around me", hard control (stun line,
  nova), channels (Soul Siphon), mobility, emergency buttons (Deception of Death, Barkskin, Spirit Link, Divine Aegis,
  Shield Wall), and every skill of the melee / physical professions (Knight line, Berserk line, Battle Druid / Wrath,
  Archer / Sniper except Deadeye's existing aim, Bard / Herald, Paladin).
- **Compensation** (**not applied**: the owner kept every number, section 7) (the caster loses auto-attack time and risks interrupts; the cooldown still runs during the cast,
  so the rotation period is unchanged): budget per cast = share x hero DPS x CD; one cast second costs about
  0.6 x hero DPS. With share 0.35: `m = 1 + 1.7 x castTime / CD`, cap 1.40 for damage, 1.30 for heals; ultimates
  `m = 1 + 0.10 x castTime`. Both `flat` and `k` are multiplied (flat to 5, k to 0.05); mana and cooldown unchanged.
  Tier-2 rows with a single L1 number keep the tier-2 curve for L2-L5.

### 4.2 Table (19 skills: 17 new cast times + 2 existing channels moved onto `Cast`)
The cast times apply; the columns "m", "New L1" and "New L5" are **not applied** (owner, section 7): damage, heals, mana
and cooldowns stay as they were. Meteor keeps its 1.5 s fall.

| Code | Skill | Profession | Cast (all levels) | CD | m | New L1 | New L5 (L3 for ults) | Object change |
|---|---|---|---|---|---|---|---|---|
| A000 | Weak healing | Elfie (base) | 1.0 | 8 | 1.00 (already 1.0 s) | INT + 10 lvl | same | `acas` → 0, rebase to `ANcl` |
| A001 | Magical strike | Elfie (base) | 1.0 | 8 | 1.00 (already 1.0 s) | INT + 10 lvl | same | same |
| A003 | Nature Strike | Elf (base) | 1.0 | 8 | 1.20 | (STR+AGI+INT) x (0.95 + 0.25 lvl) | x 2.20 | rebase `ANcl`, missile as effect |
| A00T | Lightning Strike | Shaman | 1.5 | 7 | 1.36 | 75 + 1.55 INT | 185 + 2.05 | rebase, lightning effect |
| A01J | Magic of Darkness | Warlock | 2.0 | 12 | 1.28 | 75 + 1.65 | 185 + 2.05 | rebase, stun via `DummyCast` (ACtb 0 dmg, 1..1.5 s) |
| A016 | Magic of Light | Enchantress, Prophet K | 1.5 | 5 | 1.30 (cap) | 60 + 1.25 heal | 145 + 1.65 | rebase, Holy Light effect |
| A01O | Stream of Light | Enchantress | 2.0 | 10 | 1.30 (cap) | 110 + 2.55 | 295 + 3.20 | rebase, bounce lightning |
| A01H | Storm Magic | Druid | 1.5 | 9 | 1.28 | 60 + 1.30 | 155 + 1.75 | rebase, stun via `DummyCast` |
| A01G | Ice Magic | Mage | 1.5 | 8 | 1.32 | 120 + 2.65 | 310 + 3.35 | rebase, slow via `DummyCast` (ACsw `A2N4`-like) |
| A01M | Fire Magic | Mage | 2.0 | 8 | 1.40 (cap) | 145 + 3.10 | 370 + 4.00 | rebase, fire missile + `B00K` look via effect |
| A2S1 | Flamestrike | Sorcerer | 1.5 | 10 | 1.25 | 175 + 1.5; burn 100 + 0.8 | curve | rebase `ANcl` point, keep 0.8 s pillar telegraph |
| A2E1 | Chain Lightning | The Seer | 1.5 | 8 | 1.32 | 290 + 2.45 | curve | already `ANcl`: `Ncl1` only; totem copy fires at finish |
| A2K3 | Thornbind | Keeper | 1.5 | 10 | 1.25 | 245 + 2.05 | curve | rebase `ANcl`, root 2 s via `DummyCast` |
| A2S5 | Meteor (ult) | Sorcerer | 2.0 | 90/80/70 | 1.20 | 540 + 4.3 | 685 + 4.55 | `Ncl1`; fall 1.5 → 1.0 s |
| A2E5 | Maelstrom (ult) | The Seer | 2.0 | 90 | 1.20 | 55 + 0.50 | 65 + 0.60 | `Ncl1` |
| A2O4 | Plague Nova (ult) | Overlord | 2.0 | 90/80/70 | 1.20 | 480 + 3.6 | 625 + 3.85 | `Ncl1` |
| A2K2 | Grove Guardian (ult) | Keeper | 2.0 | 90/80/70 | 1.20 (landing heal) | heal 180 + 1.8 | same | `Ncl1`; treant unchanged |
| A2P3 | Resurrection (ult) | Prophet | 3.0 (as now) | 150/120/90 | 1.00 | unchanged | | port to `Cast`, drop `Prophet.completed` |
| A2N5 | Deadeye (ult) | Sniper | 1.5 (as now) | 60/50/40 | 1.00 | unchanged | | port to `Cast`, drop `Sniper.aimed` (physical profession, the aim already exists) |

Effect on kits: Mage and Sorcerer become true hard casters (both nukes cast); Shaman, Warlock, Druid, Enchantress get
one or two cast spells next to instant DoT / HoT / emergency buttons; Seer and Keeper get one cast nuke each; Overlord,
Warcrafter and Damned stay mobile (DoT / support) except the Overlord ult. Melee professions are unaffected.

Tooltips: add "Cast time |cffffcc001.5|r s." before the cooldown line (`aub1`, every level), via an ops file.

---

## 5. Refactor plan (each step mergeable alone)

| # | Step | Size | Files | Check in game |
|---|---|---|---|---|
| 0 | **Done 2026-12-03** (`autotest/tests/cast_facts.lua`, results in 5.1). **Probes** (`autotest/tests/engine_facts.lua`, logged as `FACT`): P1 A001 (`acas` 1.0): a move order 0.3 s into the cast cancels or queues? mana / CD spent? P2 `ANcl` follow-through: `stop` from a timer ends it and fires end-cast; stun (`A2S6`), silence (`A2K6`), death each end it; P3 `BlzEndUnitAbilityCooldown` on an `ANcl` right after its effect; P4 `ABILITY_RLF_FOLLOW_THROUGH_TIME` set per unit before the order takes effect; P5 `SIMPLESTATUSBAR` by type renders and `SetVertexColor` does not crash in 2.0 (screen capture); P6 potion use during a channel breaks it or not | ~2 h + one run | `engine_facts.lua`, `libs.md` | the probes themselves |
| 1 | **Done 2026-12-03** (changes in 5.1). **Core**: `cast.lua` (state, deadline, refund, procs, events), `cast_bar.lua` (screen bar + text tag, local visibility), `Spells.register(code, fn, opts)`, `Spells.onCast`; Wellspring + `PetAfraidCast` on `onCast`; plain tests; autotests on a fixture `ANcl` copy | ~1 day | `src/core/cast.lua`, `src/core/cast_bar.lua`, `src/core/spells.lua`, `src/heroes/spells/prophet.lua`, `src/heroes/pet.lua`, `src/build_order.txt`, `src/main/trigger_init.lua`, `tests/cast_test.lua`, `autotest/tests/cast.lua`, `ai_docs/systems/heroes.md` (Skill helpers), `libs.md` | bar position at 16:9 and 4:3, only the owner sees it, overhead tag for others, refund visible |
| 2 | **Done 2026-12-03**: both are `castTime` skills; `Prophet.completed`, `Sniper.aimed` and their end-cast listeners are gone; the aim line follows `Cast.on`. **Port the two existing timed channels** (Resurrection, Deadeye) onto `Cast` | ~2 h | `prophet.lua`, `sniper.lua`, their autotests | bar on both, same outcomes |
| 3 | **Done 2026-12-03** (5.2). **Tier-2 `ANcl` casters**: A2E1 + ults A2S5 / A2E5 / A2O4 / A2K2: `Ncl1`, `castTime` in rows, numbers, tooltips; Meteor fall 1.0 s | ~0.5 day | `skill_scaling.lua`, `seer.lua`, `sorcerer.lua`, `overlord.lua`, `keeper.lua`, `tools/objops/cast_time_w3a.json`, tests | totem copy at finish, ult feel |
| 4 | **Done 2026-12-03** (5.2). **Tier-2 rebases**: A2S1 (AHfs → `ANcl` point, own pillar effect), A2K3 (AEer → `ANcl`, root via a `DummyCast` `AEer`/creep copy) | ~0.5 day | `objedit rebase` ops, `sorcerer.lua`, `keeper.lua` | Fire attunement and Thermal Shock still work, root lands |
| 5 | **Done 2026-12-03** (branch `feat/cast-t1`): the ten skills of 4.2 rows A000-A01M cast 1.0 / 1.5 / 2.0 s with no compensation (owner: numbers, mana, cooldowns unchanged); rebased in place onto `ANcl` by an ops file (every value the old base gave by default written out, unique orders), stuns / slow / burn / missiles from `DummyCast` of 0-damage copies of the old abilities (A3E1-A3E5, made before the rebase, so no new buffs), lightning and target art by script; see `heroes.md` "Profession skill formulas". **Tier-1 casters, profession by profession** (Mage A01M/A01G; Warlock A01J; Shaman A00T; Druid A01H; Enchantress A016/A01O; base A000/A001/A003): `objedit rebase` to `ANcl` (ids kept, save v2 safe), lost stock effects back via `DummyCast` / effects, `castTime` + numbers in rows | ~1.5 days (≈2 h per profession) | `skill_scaling.lua`, `profession_skills.lua`, `high_elf.lua`, `elf.lua`, ops files, `balance` autotests | stuns / slows still land, visuals acceptable, `balance_skill_*` pass with new numbers |
| 6 | **Docs and vault**: `heroes.md` tables, `tier2_skills.md`, `vault_export.py`, changelog line | ~2 h | `ai_docs/`, `Restoria ORPG/` | owner review |

Total ≈ 4-5 working days. Full in-game suite before merging steps 1, 3 and 5.

Risks:
- Rebasing a stock skill to `ANcl` drops its stock behaviour (stun, slow, root, missile, buff icon); every one must be
  listed and redone (the `balance_skill_*` tests catch numbers, not visuals).
- Refund exploits: anything that grants mana or resets cooldowns at effect time must listen to `Spells.onCast`.
- `ANcl` art: every copy sets `acat`/`atat`/`aeat` (Death Pact spiral otherwise, `libs.md`); animation names `aani`
  "spell,channel" may be missing on some hero models (fallback "spell").
- Native `acas` 1.0 on A000/A001 must go to 0 when they move to `Cast`, or both delays add up.
- A player who spams the button during a cast: the new order interrupts and restarts (refunded); fine, but the bar
  must reset cleanly (test).
- Lag: deadlines are synced timers; only visuals are local, so no desync risk beyond the frame rules in 3.4.

### 5.1 Steps 0-2 as built (2026-12-03)

Probe results (`fact_cast_*`, `libs.md` "Lua runtime facts"):
- P1 native `acas` (A001, 1.0 s): `move` or `stop` during the casting time ends the cast at once with no effect, no mana
  and no cooldown (not queued, unlike the guide's claim in 1.2 fact 2). A stun ends it too, but the hero re-casts by
  itself after the stun and then pays. So option A is usable for cancel-by-move; it still has level-1-only times
  (fact 4, not re-probed) and the auto re-cast after a stun.
- P2 `ANcl` hold (Ncl5 0): end-cast at once for `stop` from a timer, `holdposition`, `move`, stun, silence, death,
  potion use (`UnitUseItem`), disabling the ability. The hold goes on for displacement (`SetUnitX`), the unit
  target's death and the same order while its cooldown runs: `Cast` checks those itself. Order id during the hold is
  the channel's, 0 after.
- P3 `BlzEndUnitAbilityCooldown` and a mana refund stick both inside `SPELL_EFFECT` and later in the hold. Mana and
  cooldown are taken before the `SPELL_EFFECT` handlers (0.5 s after the order on H001: the cast point).
- P4 `ABILITY_RLF_FOLLOW_THROUGH_TIME` is per unit and is read when the channel starts: set inside `SPELL_CHANNEL`
  it changes the same cast.
- Stun after the effect: the engine re-casts by itself when the stun ends once `Cast` has refunded mana and cooldown;
  `Cast` issues `stop` on a 0 s timer when the interrupted caster's order is `stunned`, which drops that re-cast.
- P6 using a potion ends the hold, so a potion during a cast interrupts it (refunded; since 5.3 nothing was spent).
- `SIMPLESTATUSBAR` by type under `ConsoleUI` works without fdf/toc (values read back); its look is unverified.

What changed against 3.3-3.5:
- No object `Ncl1` per skill: `Cast` sets the hold of the unit's level to cast time + 1 s at `SPELL_CHANNEL` (P4), so
  per-level times, `TIME_SCALE` and haste need no object edits; the data test pins `Ncl5` 0 instead of `Ncl1`.
- One shared 0.05 s tick checks the deadline (no one-shot deadline timer); an end-cast within one tick of the
  deadline counts as done.
- The bar starts at `SPELL_EFFECT`, after the hero's cast point; the hero's cast point adds to the felt cast time (each
  hero's is its model's stock unit's since 2026-12-03, 0 to 0.7 s, `design/hero_attack_data.md`).
- No bar over a casting hero (owner 2026-12-03): the caster's owner has the screen bar, nobody else gets one. Until
  then other players saw a bar over the hero (text cells, then the bar model below). `CastBar.overhead` for boss windups: built 2026-12-03 (branch `feat/boss-cast-bar`): cells
  plus a label line under the boss's health bar, visible to everyone who sees the boss, on the `Cast` tick; wired into
  nine boss windups (`bosses.md`, mechanics toolkit).
- Overhead bar model (2026-12-03, branch `feat/cast-bar-model`): a boss windup bar and the bar over another
  player's casting hero are one special effect each; the boss label tag stays, the text cells and `CastBar.MODEL` are
  gone (stage 2). Boss bars are red (owner 2026-12-03); the hero bar was removed the same day. Hero bar, as it was: `heroScale` 1.1, above the hero's health bar (fly height + 77 + 72 k: measured from
  captures, the health bar sits a fixed number of pixels over a world point about 77 up on `H001`), no label. Model: `war3mapImported\
  ProgressCastingBar.mdx`, derived by `tools/make_bar_model.py` from the owner's pick, Hive Workshop thread 227064
  "ProgressCastingBar" (model by raivor, idea by dhguardianes, uploaded 2012-12-15; credited in the quest log entry
  "Restoria ORPG"): a billboarded helper, a fill quad (`human-healthbar-fill.blp`) scaled 0 → 1 from its left edge
  over `Birth` (1000-2000 ms) and a black plate (`white.blp`, black geoset colour) behind it; no import of textures.
  The derived copy draws the fill on priority plane 1 (the original sometimes drew its plate over the fill) and
  turns off depth test and write so trees and the boss model never hide it. `CastBar.BAR` is the one place to swap the
  model: `path`, `scale`, tint `color` (`BlzSetSpecialEffectColor` 255, 210, 0, the screen bar's yellow) and
  `time(fill)` (fill → animation seconds; the effect is frozen with time scale 0 and its time set every 0.05 s tick).
  Placement: 16 left of the unit, centre `lineHeight - 44 - 43 k`, label centred under the bar (its width x k) at
  `lineHeight - 44 - 106 k`, model scale
  `1.5 k^0.56`, k = local camera distance / 1650 (health bars shrink about as `distance^-0.44`, text tags keep their
  size). Per player only alpha (0 without vision), scale and position differ; `AddSpecialEffect` / `DestroyEffect`
  run for everyone. Removal sets alpha 0 before `DestroyEffect`, so the `Death` sequence shows nothing. Stock survey
  (CASC listing): `ui\feedback\progressbar\timerbar.mdx`, `buildprogressbar\buildprogressbar.mdx`,
  `xpbar\xpbarconsole.mdx`, `hpbarconsole*.mdx` are bar models (1 s `Stand`, fill bone scaled in X) but built for UI
  frames: 0.1-0.18 units wide, lying flat in the XY plane, not billboarded, fill tint baked in (blue / purple / gold);
  not tried in game once the owner's model was chosen.
- `Spells.onCast` fires for every `SPELL_EFFECT` (registered or not, items too) of instant spells, and at the finish of
  cast skills. Wellspring and `PetAfraidCast` listen there; `q04_06_beorn` (quest item use) stays on the effect.
- Interrupt reasons: `cancel`, `died`, `moved`, `lost`, `range`, `script` (and `removed` on deindex, no refund);
  `mana` since 5.3.

### 5.2 Steps 3-4 as built (2026-12-03, branch `feat/cast-t2`)
- Cast times: A2E1 Chain Lightning, A2S1 Flamestrike, A2K3 Thornbind 1.5 s; ults A2S5 Meteor, A2E5 Maelstrom, A2O4
  Plague Nova, A2K2 Grove Guardian 2.0 s. The rows in `SkillScaling.ROWS` carry `castTime`; each spell file registers
  with `{castTime = SkillScaling.row(code).castTime}`. No numbers changed (section 7), no object `Ncl1` (5.1).
- Rebases (`objedit rebase`, then `tools/objops/feat-cast-t2_w3a.json`): A2S1 `AHfs` → `ANcl` point target (Ncl2 2,
  Ncl3 3 = visible + area cursor from `aare` 225, order `flamestrike`, range 800, cooldown 10 set explicitly since the
  old values were the stock `AHfs` ones, icon `BTNWallOfFire`, button (0, 2), art cleared); A2K3 `AEer` → `ANcl` unit
  target (Ncl2 1, Ncl3 1, order `entanglingroots`, targets `enemies,ground,neutral,organic`, level-5 mana 75 set
  explicitly (World Editor had pruned it as the stock value), icon `BTNEntanglingRoots`, button (2, 2)).
- Lost stock behaviour and how it came back: Flamestrike's stock delay marker, pillar and embers are script effects
  (`FlameStrikeTarget` for the 0.8 s telegraph, `FlameStrike1` pillar, `FlameStrikeEmbers` for the 3 s burn); its stock
  buff `BHfs` and sound are gone (the burn is a script mark). Thornbind's 2 s root is a `DummyCast` of `A3D1` (`AEer`
  copy, 1 level, Eer1 0, 2 s units and heroes, range 1500, buff `BEer`); the root effect falls back to a one-shot
  model if the dummy cast fails.
- Thermal Shock: Flamestrike now lands cast point + 1.5 s + 0.8 s after the order, longer than Frost Nova's 3 s chill.
  First built with a cast-start snapshot (`Sorcerer.chilledSince`); replaced the same day (owner: "make the duration
  longer, no workarounds") by a 4.5 s chill mark and the plain rule "the mark is on the target when Flamestrike lands":
  Frost Nova effect → Flamestrike ordered at once (no global cooldown, its own cooldown) → Sorcerer cast point 0.3 s →
  cast 1.5 s (+ one 0.05 s tick) → 0.8 s delay = 2.65 s, + 1.5 s slack = 4.15 s, rounded up to 4.5 s. The stock Frost
  Nova slow (`adur` 3 s) is a separate buff and stays 3 s. The burn mark (3 s, the burn's length) is unchanged: Frost
  Nova is instant and needs only its 0.3 s cast point after the landing. Flamestrike's tooltip names the 4.5 s.
- Totem copy of Chain Lightning and Fire attunement happen in the handler, so at the finish. No other listener used
  these spells' effect.
- Tests: `tests/cast_tier2_test.lua`; in game `autotest/tests/cast_tier2.lua` (per skill `cast_t2_<code>_completes` /
  `_interrupt_move`, totem copy, Thermal Shock at long range inside the mark and none after it expires, roots, rebased object data, `cast_t2_data` pins the
  production times and the tooltip line); the existing balance tests wait the cast time.

### 5.3 Mana on success and the bar's draw rate (2026-12-08, branch `feat/cast-mana-fps`)
Owner: "increase the cast bar FPS"; "mana is taken right at the start of a cast: is it given back on a cancel? take it
only on a successful cast, and if the caster runs short during the cast (burned), fail the cast".

Mana, as built (`Cast.begin`, `Cast.step`, `Cast.settle`):
- The engine takes the cost and starts the cooldown before the `SPELL_EFFECT` handlers (P2/P3). `Cast.begin` reads the
  cost once (`BlzGetUnitAbilityManaCost` of the level, `state.mana`) and, for a cast with a cast time and a cost above
  0, adds it straight back in the same handler (`state.owed`): no script runs between the two, so the mana bar never
  drops and nothing can spend the given-back mana before the cast is tracked.
- Every 0.05 s tick, and an end-cast at the deadline, compare the caster's mana with the cost: below it (minus
  `MANA_SLACK` 0.01, float error only) the cast fails with reason `mana` (stop the hold, cooldown back, red bar
  "Not enough mana"). The check runs before the deadline check, so a cast whose mana ran out on its last tick fails.
- At the finish the cost is subtracted (clamped at 0; `state.charged`) before the handler and `Spells.onCast`, so a
  Wellspring refund comes after the charge. Mana regenerated during the cast stays with the caster.
- Cost 0 (bosses, free skills) and a cast made instant by `grantInstant` skip all of it; the engine's charge stands.
- No `Cast` skill channels after its cast: Maelstrom's bolts, Grove Guardian's heals and Fire Magic's burn run after
  the finish and cost nothing more (Resurrection's 3 s and Deadeye's aim are the cast itself). A `Cast` skill pays its
  cost once, when the cast lands.

| End | Mana | Cooldown |
|---|---|---|
| `done` (cast landed) | cost charged | runs |
| `cancel`, `moved`, `lost`, `range`, `script` | never left | back |
| `mana` (below the cost) | never left (what the burn took stays taken) | back |
| `died` | never left | back |
| `removed` (deindex) | never left | not touched |

Ways around it that were checked: a caster with exactly the cost who spends mana during the cast (an instant skill
or an item) either breaks the hold by the order (P2, P6: `cancel`) or drops below the cost and fails on the next
tick; a second cast skill ordered during the first cancels the first. Neither charges twice nor lets a cast land
unpaid.

Bar draw rate: the screen bar has its own periodic timer, `CastBar.FRAME` 1/60 s, running only while a screen bar
fills; it sets the fill every frame and the text when the 0.1 s countdown changes. The fill is timed on
`Clock.fine()`: on `Clock.now()` (1/16 s steps) the value changed only 16 times a second in game (G10, 2026-12-08). The `Cast` rules keep the 0.05 s
tick (deadlines, end-cast within one tick counts as done, the Thermal Shock arithmetic in 5.2), so no cast time
moved; boss overhead bars stay on that tick.

Tests: `tests/cast_test.lua` (step with cost and mana, settle per reason, the flow: given back at the start, charged
at the finish, burned, short on the deadline tick, end-cast at the deadline, exact cost, cost 0, regeneration kept,
instant charge; 30 bar draws per 0.5 s); in game `cast_bar_draw_rate`, `cast_mana_charged_at_finish`,
`cast_mana_burned_fails`, `cast_mana_burn_ability` (Noaru's `A3K4` from a dummy), `cast_mana_exact_cost`,
`cast_interrupt_*` (mana at the interrupt, death included), `cast_t1_interrupt_*` and `cast_t2_*_interrupt_move`
(mana unchanged during the cast), `cast_t2_*_completes` (charged at the finish).

---

## 6. Open questions for the owner (with my default)

1. **Which skills**: the 17 in 4.2 (direct nukes / heals of casters + caster ults), DoT / HoT / buffs / control
   instant? Default: yes; Hex of Decay (Overlord's big 12 s DoT) stays instant.
2. **Damage pushback** (WoW classic: each hit adds 0.5 s)? Default: off; the hook exists.
3. **Compensation**: +25..40 % damage / +30 % heal for cast-time skills (formula 4.1), cooldown and mana unchanged?
   Default: yes.
4. **"Next cast instant" procs**: which one first? Default: Sorcerer, Frost Nova makes the next Flamestrike instant
   within 6 s (fits the Thermal Shock combo); others later.
5. **Allies see your cast** as a small text-tag bar over your hero? Default: yes, for every player who sees the hero.
6. **Beginner heroes** (Elfie, Elf) cast 1.0 s like now (Elfie already has a native 1 s cast)? Default: yes, moved onto
   the new bar.

---

## 7. Owner answers (2026-12-03)
1. Skill list and cast times of table 4.2: yes.
2. Damage pushback: no.
3. Compensation: no ("keep it as it is"). No damage, heal, mana or cooldown number changes; the rows only gain
   `castTime`; Meteor keeps its 1.5 s fall; tooltips only gain the "Cast time" line.
4. "Next cast instant" procs: none. `Cast.grantInstant` stays in the core, unused.
5. Allies see the overhead bar: yes.
6. Beginner heroes cast 1.0 s: yes.
