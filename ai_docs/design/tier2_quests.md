# Tier-2 transition quests (design, 2026-11-30)

Status: in code (`src/quests/tier2_transition.lua`, `Tier2Quests`), plain tests green, in-game autotests written but not
run yet. Written while the owner was away; decisions taken without him are marked **[decision]** and repeated in "Open
questions". Source: owner doc tab "Классы", column "Квест перехода" (every one of the 14 professions has an entry there,
so every quest below follows the owner's objective; nothing was invented on top of it).

## 1. Flow

1. **Level 40**: the hero levels up to 40 (the tier-2 `minLevel`) and its owner reads "You can become <tier 2>. Return to
   <tier-1 mentor>." once per tier-2 row (existing `Professions` level notice; a Knight gets three lines: Defender,
   Fallen, Paladin).
2. **Tier-1 mentor**: walking up to it prints "To become <tier 2>, find <tier-2 mentor>." per row and pings that mentor on
   the minimap. Guidance only; nothing is stored.
3. **Tier-2 mentor, first visit**: base, level and book checks pass, the quest gate refuses and **starts the quest**: the
   mentor's start line, "New Quest: <name>", one line per objective, a personal F9 entry (title `<name> [Transition]`,
   one item per objective with a live `x/N` counter), then the existing "<tier 2>: <mentor> has a task for you first.".
4. **The quest**: kill objectives count while the quest is open (see "Kill credit"); collect objectives are handed in at
   the mentor. Each counted kill prints `<quest>: Kill <label> (x/N)`; the last one adds "Return to your mentor.".
5. **Tier-2 mentor again**: collect objectives that the hero (6 slots, then the pet's open bag, as `Craft`/`QuestKit`
   count them) fully covers are handed in (items removed, charges taken in slot order); if every objective is done the
   mentor says the end line, "Quest completed!", the gate opens and `Professions.swap` makes the tier-2 hero on the same
   visit. Otherwise the open objectives are listed again.

The reward is the profession itself; no gold, XP or item. **[decision]**

## 2. The 14 quests

Unit and item ids are the ones on the map today. Kill counts are per player (personal quest), not `+ players`.

| Profession (from) | Quest | Objectives | Owner's column | Why it fits |
|---|---|---|---|---|
| Fallen (Knight) | Into the Frost | kill 20 `n019` Frost Wraith or `n01A` Frostbound Guardian (Frozen Valley south, 21 placed) | убить 20 frost wrath/frostbound guardian | the bruiser who uses HP as a resource walks among the strongest frozen dead |
| Defender (Knight) | Shield Against the Silence | kill `ndqp` Askara (boss, L37) | убить Азкара | the tank's exam is a boss fight; Askara's silence punishes casters, the tank holds her |
| Paladin (Knight) | Light in the Valley | kill 10 `ngh2` Cold Ghost and 15 `ndmu` Fallen Guardian (both at once, either order) | убить 10 cold ghost 15 fallen guardian | the battle healer lays restless souls to rest |
| Overlord (Warlock) | The Seers' Secrets | kill 5 `ndrs` Draenei Seer (2 placed, the rest after respawns) | убить 5 draenei seer | a dark caster takes the seers' knowledge |
| Warcrafter (Shaman) | The Runebound Pact | bring 1 `I033` Runebound Amulet (L25 shop item, 1750 gold) | купить runebound amulet и отдать его | a support seals pacts with runes; a gold sink instead of a fight |
| The Seer (Shaman) | Visions of the Draenei | kill 35 draenei of any type (`ndrf`, `ndrw`, `ndrs`, `ndrd` placed: 14; `ndrp`, `ndrm`, `ndrh` also count) | убить 35 дренеев (любых) | the storm caster takes the draenei's foresight |
| Rider (Berserk) | Run with the Pack | kill `nsw3` Cronk (boss, L41) | убить cronk | the pack-leader fantasy of the mounted AoE fighter |
| Soul Warden (Battle Druid) | Spirits of the Road | kill 30 bandits: `n00J` Bandit or `n00K` Burgal (Bandit Camps, 100 placed) | убить 30 бандитов (любых) | the initiator gathers the spirits of robbed travellers |
| Keeper (Druid) | Shards of Winter | bring 10 `I03I` Frost Shard (Frozen Valley creeps drop them at 10-16 %, bosses 3 each) | 10 Frost Shard | the HoT healer makes winter bloom |
| Sorcerer (Mage) | Wild Energy | kill 50 `n006` Sowuh or `n003` Wild Owls (8 + 15 placed, respawn; owner 2026-11-30: every owl of the grove counts) | убить 50 совухов | the burst caster masters wild energy |
| Herald (Bard) | The Dawnlight Chalice | bring 1 `I032` Dawnlight Chalice (L25 shop item, 1750 gold) | купить и отдать Dawnlight chalice | the stealth duelist carries the first light |
| Prophet (Enchantress) | The Bandit Lord | kill `n000` Cospar (boss) | убить Cospar | the healer sees a tyrant's end (and keeps the party alive through it) |
| Sniper (Archer) | Marksman's Mark | kill 20 `n00K` Burgal (34 placed) | убить 20 бандитов Burgal | target practice for the ranged DPS |
| Damned (Cursed) | Cold Company | kill 25 `ngh2` Cold Ghost (17 placed) | 25 cold ghosts | the curse-caster binds the cold of the dead |

Dialogue (start and end lines, the mentor's unit name as the speaker) is in the rows of `tier2_transition.lua`; rules
as in `systems/quests_and_world.md` "Text conventions" (2-4 plain sentences, at most 280 characters, no dashes; the plain
test checks length and dashes).

## 3. Rules

- **Kill credit** **[decision]**: a death counts for the killer's owner and for every player whose hero
  (`udg_HeroPlayer`) is alive within 1500 of the dying unit, so a party doing a boss or a camp together all progress.
  Hidden units never count. One death counts once per quest: for the first unfinished objective listing its type.
  Every open quest of a player counts it (a Knight may run the Defender, Fallen and Paladin quests at once).
- **Several quests at once** **[decision]**: allowed. A player may start the quest of each tier-2 mentor he qualifies
  for; the first one he finishes and turns in decides his profession (the swap). The others stay in memory and are
  simply never used.
- **No quest items** **[decision]**: no new item types; collect objectives use existing items, kill objectives use
  counters. So nothing new to save and no `I2Q*` objects.
- **Persistence** **[decision]**: like every other quest in the map, progress is **not saved**. It lives for the game
  session, keyed by player (not by hero), so a `-save`/`-load` in the same game keeps it; a new game starts every
  transition quest over (a level-40 tier-1 hero loaded in a new game must do its quest again before the swap). The save
  code is unchanged.
- **Gate**: every tier-2 (or higher) row of `Professions` gets the gate once, at load, by profession id
  (`Tier2Quests.install`); rows from other branches are gated without being edited. A row with its own `questDone`
  keeps it; a row without a quest in the table is always refused (no swap without a quest).
- **Bypass** (tests and dev only): `Tier2Quests.complete(player, id)`; the autotest harness calls it through
  `AT_Tier2QuestDone(hero, profession)` from the shared mentor walk; with `DEV_MODE` the chat command `-t2q` finishes the
  player's open transition quests.

## 4. Time estimate at level 40 (unmeasured)

Boss quests (Defender, Rider, Prophet): 5-10 min including the walk. Small kill counts on placed creeps (Fallen,
Paladin, Damned, Sniper, Soul Warden): 10-15 min. Shop quests (Warcrafter, Herald): a walk and 1750 gold. Respawn-bound
quests are the long ones: creeps respawn 25 s + 0.1 s per level after death and only while no player sees the spot, so
Overlord (2 Seers placed for 5), The Seer (14 draenei for 35) and Sorcerer (8 Sowuh for 50) need several respawn cycles;
Keeper's 10 Frost Shards need roughly 70 Frozen Valley kills from scratch (fewer with shards already farmed).

## 5. Open questions for the owner

1. Sorcerer 50 Sowuh (8 placed), Seer 35 draenei (14 placed), Overlord 5 Draenei Seers (2 placed): keep the numbers
   (several respawn cycles, maybe 20-30 min) or lower them (proposal: 25 / 25 / 3)?
2. Keeper 10 Frost Shards: they are also a crafting material; keep, or make the quest drop its own shards (QuestKit
   `collect.from` style) so it does not eat a player's craft stock?
3. Kill credit range 1500 for the whole party: fine, or only the killer's owner?
4. Several transition quests open at once (a Knight can work on Defender, Fallen and Paladin together): fine, or one at a
   time with a "change your mind" option at the mentor?
5. Reward = the profession only. Add gold/XP?
6. Flavour additions the engine could carry later (not built, owner's objectives were kept as they are): a visit to an
   NPC (Rider: the Combat Arts mentor; Prophet: the Priestess of the Moon), a profession condition such as "kill with the
   profession's own skill" or "no party death during the boss fight".
7. Progress is not saved across games; should a finished but not yet turned-in quest survive a new game (would need one
   save bit per player)?
