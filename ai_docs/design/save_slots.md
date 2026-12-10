# Codeless save slots (`-save <name>`, `-load <name>`, hero menu): research and design

Date 2026-12-09. Owner request (FEATURES): today a player must open the save folder and copy a code; modern maps do
`-save dru` / `-load dru`, at best a menu of saved heroes read from the player's files. Scope: research of how
current Warcraft III ORPGs do codeless save/load, the state of our system, a design ready for an implementer, the engine
facts to verify first, open questions. Nothing in `src/`, `map/`, `tests/`, `tools/`, `autotest/` was changed.

---

## 1. Research

### 1.1 Sources

Hive Workshop answers 403 to this agent (direct and archived copies), so Hive threads are cited from search snippets
("snippet"); the code was read from the libraries' GitHub sources, the jassdoc pages, and files that published maps
wrote on this Mac.

| # | Source | What it gives |
|---|---|---|
| S1 | jassdoc [`Preload`](https://lep.duckdns.org/jassbot/doc/Preload), [`Preloader`](https://lep.duckdns.org/jassbot/doc/Preloader), [`PreloadGenEnd`](https://lep.duckdns.org/jassbot/doc/PreloadGenEnd) (repo [lep/jassdoc](https://github.com/lep/jassdoc)) | the file natives, path rules, Lua-mode behaviour, caching bug |
| S2 | jassdoc [`BlzSendSyncData`](https://lep.duckdns.org/jassbot/doc/BlzSendSyncData), [`BlzTriggerRegisterPlayerSyncEvent`](https://lep.duckdns.org/jassbot/doc/BlzTriggerRegisterPlayerSyncEvent) | sync natives and limits |
| S3 | TriggerHappy, [FileIO](https://www.hiveworkshop.com/threads/fileio.307568/) and [Codeless Save and Load (Multiplayer) v3.0.1](https://www.hiveworkshop.com/threads/codeless-save-and-load-multiplayer-v3-0-1.278664/) (snippets) | the original technique; "written after 1.30 removed the Allow Local Files requirement for reading"; reports "you can only load once per slot" on 1.32 |
| S4 | TriggerHappy's TypeScript port in w3ts: [`system/file.ts`](https://github.com/cipherxof/w3ts/blob/master/system/file.ts), [`system/sync.ts`](https://github.com/cipherxof/w3ts/blob/master/system/sync.ts) | Lua-mode file format (`//! beginusercode`), 259-char Preload limit, `.txt`/`.pld` only, chunked sync at 244 chars |
| S5 | Trokkin, [[Lua] FileIO (Lua-optimized)](https://www.hiveworkshop.com/threads/fileio-lua-optimized.347049) as adapted in [MagiLogNLoad `src/FileIO.lua`](https://github.com/ModdieMads/MagiLogNLoad/blob/HEAD/src/FileIO.lua) | the Lua file format this design uses (no global overrides, sentinel read) |
| S6 | WCSharp [`SaveSystem.cs`](https://github.com/Orden4/WCSharp/blob/HEAD/WCSharp.SaveLoad/SaveSystem.cs), [`SyncSystem.cs`](https://github.com/Orden4/WCSharp/blob/HEAD/WCSharp.Sync/SyncSystem.cs) | a maintained C#→Lua save system: per-player folder, numbered slots, hash with name + salt, 240-char sync packets |
| S7 | Curse of Time (Lua ORPG) [`persistence/save_load.lua`](https://github.com/toeneeoh/curse-of-time/blob/HEAD/cotlua/src/gameplay/persistence/save_load.lua), [`paths.lua`](https://github.com/toeneeoh/curse-of-time/blob/HEAD/cotlua/src/gameplay/persistence/paths.lua), [`profile.lua`](https://github.com/toeneeoh/curse-of-time/blob/HEAD/cotlua/src/gameplay/persistence/profile.lua) | the full ORPG flow: read profile + N slot files at map start, sync, `-load` opens a dialog |
| S8 | HerlySQR's Lua port of TriggerHappy's codeless system: [`SaveFile.lua`](https://github.com/HerlySQR/Digimon-World/blob/HEAD/scripts/My%20custom%20scripts/Save%20Load/Codeless%20Save%20and%20Load/SaveFile.lua) | `<Map>\<PlayerName>\SaveSlot_<n>.pld`, first line of a slot = its menu title |
| S9 | Tomotz, [`SyncStream.lua`](https://github.com/Tomotz/Wc3Utils/blob/HEAD/lua/MyLibs/SyncStream.lua) (from Trokkin's [SyncStream](https://www.hiveworkshop.com/threads/syncstream.349055/)) | 255-byte payload, NUL is the only bad byte, pacing (1 packet × 8 ticks/s unnoticeable; 32 × 32 "desync safe" with lag spikes) |
| S10 | [Codeless save/load requires client restart between games](https://www.hiveworkshop.com/threads/codeless-save-load-requires-client-restart-between-games.346690/) (snippet) | the 1.33 Preloader cache bug seen by a w3ts user |
| S11 | Files in `~/Library/Application Support/Blizzard/Warcraft III/CustomMapData/` on this Mac (written by Reforged 2.x, May 2026) | two published ORPGs' codeless files, FileIO's probe file, our own saves and autotest output |

### 1.2 The technique

There is no file API. Two natives write and execute "preload" scripts, and Blizzard has left this open on purpose
(S1: double quotes in `Preload` are "not escaped ... a feature", to allow injected code):

- **Write**: `PreloadGenClear()`, `PreloadGenStart()`, `Preload(s)` per line, `PreloadGenEnd(path)`. The file is a JASS
  function: `function PreloadFiles takes nothing returns nothing`, `call PreloadStart()`, one
  `call Preload( "<s>" )` per call, `call PreloadEnd( <t> )`, `endfunction`. `s` is written raw: backslashes are
  escaped, `"`, CR and LF are not, NUL ends the string; max 259 chars per `Preload` string (S1, S4).
  `PreloadGenEnd` overwrites the file; subfolders are allowed and created (`Folder\\file.txt`); relative paths
  (`..`), UNC paths and drive letters write nothing (S1). w3ts says only `.txt` and `.pld` are allowed (S4). Files
  cannot be deleted, only emptied (S4).
- **Read**: `Preloader(path)` executes the file (S1). Data cannot be returned directly: the script runs in a
  restricted context (common.j only, no map globals, no blizzard.j), so it must leave the data in game state the map
  can read: an ability tooltip or icon (`BlzSetAbilityTooltip` / `BlzSetAbilityIcon`), a player name
  (`SetPlayerName(Player(10), ...)`), or tech max values for integers (S1). The map reads it back with
  `BlzGetAbilityTooltip` / `GetPlayerName` and restores the carrier.
- **Injection**: a `Preload` string that starts with `")` closes the call; the text after a newline is code; a
  trailing `//` comments out the `" )` the native appends. Seen live (S11): TriggerHappy's FileIO probe
  `FileTester.pld` and Twilight's Eve Evo slots contain
  `call Preload( "" )` / `call BlzSetAbilityTooltip(1097690227, "<code>", 0)` / `//" )` (`1097690227` = `'Amls'`).
- **Lua maps**: in Lua mode the game converts the preload file with Jass2Lua before running it, and text between
  `//! beginusercode` and `//! endusercode` passes through as raw Lua (S1, S4). So a Lua map can write a file whose
  payload is collected by Lua code inside the file. Two published variants:
  - w3ts / WCSharp (S4, S6) redefine `Preload` / `PreloadEnd` inside the file to concatenate the data lines and
    finally set the tooltip/icon.
  - Trokkin (S5) closes `PreloadFiles` early and turns every data line into a Lua call wrapped in long-string comments:
    `Preload("]]i([[" .. chunk .. "]])--[[")`, so no globals are redefined. **This design uses Trokkin's form.**
- **Allow Local Files**: needed before 1.30 for reading; not needed since 1.30 (S3, S1). Our autotest has written files
  on this Mac without any setting, and published maps read theirs (S11).
- **Location** (S1): Windows `Documents\Warcraft III\CustomMapData\` (on the owner's PC that is under OneDrive:
  `%USERPROFILE%\OneDrive\Документы\Warcraft III`, `ai_docs/handoff.md`), macOS
  `~/Library/Application Support/Blizzard/Warcraft III/CustomMapData/`.
- **Caching** (S1, S3, S10): from 1.33.0 the game caches a preload file the first time it is read and does not read it
  from disk again; a fix between 1.35 and 1.36.1 clears the cache on map restart / reload, so **within one game a file
  is read from disk at most once**, and a file written during the game cannot be re-read with new content if it was read
  before. Whether a second `Preloader` on the same path re-runs the cached script or does nothing is not documented
  (experiment E2). Design rule: read every file once at map start, keep the result in memory, never re-read.
- **Size**: a 1-level tooltip held ~2 KB in old JASS FileIO (snippet); Lua variants concatenate into one string with no
  stated limit (S6: "infinite storage"). Writing 1.5 MB froze the game 1-3 s (snippet). Our files are < 1 KB.

### 1.3 Multiplayer: the file is on one machine only

`Preloader` and the carrier read must run only for the file's owner (inside `if GetLocalPlayer() == p`), and the
result must be sent to everyone before any game state depends on it:

- `BlzSendSyncData(prefix, data)` (1.31+) sends from the local player to all; `BlzTriggerRegisterPlayerSyncEvent(t, p,
  prefix, false)` fires on every client with `BlzGetTriggerSyncData()` / `GetTriggerPlayer()` (S2). Prefix and data
  are each limited to about 255 bytes (S2, S9); NUL is the only byte that does not survive (S9). Splitting UTF-8 text
  at the byte limit cuts characters: join before display (S2 bug note, 2.0.4). Libraries send 240-254 chars per packet
  with a short header (S4: 244 + 5-10 char header; S6: 240; S9: 254 + 1 char).
- Delivery is asynchronous (the event fires a few network turns later, a fraction of a second on Battle.net; S3
  snippet "data may not be set immediately"). Big payloads are paced over timers (S9: 1 packet per 1/8 s is unnoticeable;
  up to 32 packets × 32 ticks/s still safe but laggy). Our whole per-player payload is a few packets.
- Desync rules for the local part (S1, S6, S7, and the map's own `save_load.lua` write): only file natives, the carrier
  tooltip and `BlzSendSyncData` run locally; no handle creation (`CreateGroup`, dialogs, frames), no random numbers, no
  game-state change; the values read locally are never used outside the local block except through the sync event.
- Seen in practice (S7): Curse of Time reads `profile.pld` and `slot1..N.pld` for each player at map start, syncs them
  chunked with a coroutine per player, and `-load` opens a dialog of the synced slots. It disables save/load in single
  player (anti-cheat choice, not a technical limit).

### 1.4 Integrity

All of these systems trust the map's own checksum, never the file: WCSharp hashes the data with two map constants, the
player name and a salt (S6); TriggerHappy's system checks a hash of the code and the player name (S3); Curse of Time
stores a checksum of each slot's code in the profile file and refuses a slot whose code does not match ("corrupt", S7).
A file can always be copied or rolled back by its owner (keep an old copy); no map prevents that, they only make
editing the contents pointless. Binding to `GetPlayerName` means the BattleTag (`Name#1234`) on Battle.net (S11: a
published map's folder is named by the BattleTag) and the local profile name in LAN / single player (S11: our own
single-player saves are under the name `Игрок`), so online and offline saves do not mix.

### 1.5 Slot layout and UI in published maps

| Map / library | Layout | Menu |
|---|---|---|
| TriggerHappy Codeless (S3, S8) | `<Map>\<PlayerName>\SaveSlot_<1..10>.pld`; line 1 = title ("Unit (Proper name)"), line 2 = code | dialog of slot titles |
| Curse of Time (S7) | `<Map>\<PlayerName>\profile.pld` (slot checksums, play time) + `slot<1..N>.pld` | dialog; all slots read and synced at start |
| WCSharp (S6) | `<Folder>\<PlayerName>-save-<slot>.pld` | map's own |
| Twilight's Eve Evo (S11) | `Twilight's Eve Evo\Codeless\<BattleTag>\<name>.txt` (player-named slots, as the owner describes) + `LastSave.txt`; also human-readable per-hero backups `<BattleTag>\<Hero>\[Level N].txt` with the code as a `-l <code>` line | `-load <name>` |
| TBR (S11) | `TBR Saves\v1.39\<name>.txt` + `_lastsave.txt`; carrier `SetPlayerName(Player(10), "-load <code>")`; `//` comment lines with a readable hero summary (class, level, stats, items) | `-load <name>` |

Named slots need either a guess at file names (no directory listing exists) or names kept in memory: a map can only
read files whose paths it can compute. Player-named files therefore work for `-load <name>` but cannot be listed in a
menu unless an index or fixed slot files exist.

### 1.6 Known failures

- Read once per game (1.2 caching); a slot written this game must be updated in memory, not re-read.
- Name changes: a different BattleTag, LAN name or single-player name sees a different folder, and the code is bound
  to the name anyway. The map's `-setname` (DEV test command, `libs/pk/test_commands.lua`) changes `GetPlayerName`
  mid-game.
- A player who leaves during the sync never completes it: every waiting step needs a timeout.
- Replays and reconnects: sync data travels as player actions, so a replay or a reconnecting client should receive the
  recorded data, and the local file read in a replay must not matter. Not documented (E8).
- Observers have no slot data and must not be registered.
- Hive reports of desyncs with modified codeless systems and many players (snippet,
  [thread](https://www.hiveworkshop.com/threads/players-desync-when-more-than-3-join.359664)) came from local
  state changes, not from the technique.

---

## 2. Our system today

### 2.1 Code

- `src/systems/save_load/codec.lua` (`SaveCodec`): a list of non-negative integers → code over a 56-char alphabet
  (`a-z A-Z 2-9` without `l I O 0 1`), variable-length numbers, 6 check digits = 32-bit FNV-1a of the payload seeded
  with `fnv1a(playerName)`, then an LCG keystream seeded from the player name; groups of 4 joined by `-`; decode ignores
  spaces and `-`, rejects > 400 chars, foreign chars, bad checksum ("invalid code or wrong player name").
- `src/systems/save_load/save_load.lua` (`SaveLoad`, `InitSaveLoad`): format 2 = `2, hero number, level, XP, gold,
  skill count n, n levels, 6 hero slots, 3 × 7 pet bag slots` (slot = `0` or `item number, charges`); v1 codes still
  load. `-save` (exact) binds the saved items, prints `Your save code: <code>` for 60 s to the player, and for the local
  player writes `CustomMapData\RestoriaORPG\<name>  <Hero> (<level>).txt` with one `Preload(code)` line. `-load <code>`
  decodes with the player's name, validates (`SaveLoad.parse`), removes the player's units and bound items, recreates
  hero, skills, pet, gold, items. Players 1-7 only; `-load` can be repeated at any time.
- A code is ~60-150 chars (`RestoriaORPG/Игрок  Druid (10).txt` holds a 55-char code; a full inventory adds ~3
  digits per item).
- Tests: `tests/save_codec_test.lua`, `tests/save_load_test.lua` (stubs `Preload*`, checks the path),
  `tests/save_items_test.py`; autotests `autotest/tests/save_load.lua` and friends drive `-save` / `-load <code>`
  through `AT_Chat` and capture codes by wrapping `SaveCodec.encode` (`autotest/harness.lua`).
- File writing works on this setup: the harness writes `restoria_autotest.txt` with the same natives, and
  `tools/autotest.py` reads it from `CustomMapData` (lines up to 200 chars, `"` replaced). Nothing in the map reads a
  file yet.

### 2.2 What a player does today

1. Type `-save`. The code shows in chat for 60 s; a file `RestoriaORPG\<name>  <Hero> (<level>).txt` appears (a new
   file per hero and level: this Mac already has ~50).
2. Next game: open `Documents\Warcraft III\CustomMapData\RestoriaORPG` (macOS:
   `~/Library/Application Support/Blizzard/Warcraft III/CustomMapData/RestoriaORPG`), find the newest file for the hero,
   open it in a text editor, copy the text inside `call Preload( "..." )`.
3. In game type `-load ` and paste the code (or type it by hand from a screenshot).

---

## 3. Design

### 3.1 Principles

- The code and codec stay exactly as they are: the slot file stores the same code string. Old codes keep loading
  through `-load <code>`; nothing about the code format changes, so no `FORMAT_VERSION` bump.
- Read every slot file once, at map start, for every player; sync the contents to everyone; from then on all slot
  logic runs on synced in-memory tables, identical on all clients. `-save` updates the table on all clients (the code is
  computed from synced game state) and writes the file only on the owner's machine. Nothing is re-read.
- Fixed numbered slot files, names stored inside them: listing is possible (read slot 1..N), names never touch file
  paths (no case-insensitive file system clashes, no illegal characters).

### 3.2 Commands

| Command | Behaviour |
|---|---|
| `-save <name>` | Save the current hero into the slot called `<name>`. If no slot has that name, use the first empty slot; if all are used, refuse: `All 10 slots are used: -delete <name> or save over one.` If the slot exists, overwrite it (explicit name = intent) and say `Saved over 'dru'`. The hero is now bound to that slot. |
| `-save` | Bound slot of this hero (loaded from it or saved to it this game) → save there. Otherwise default name = the hero's class (`GetUnitName`, lowercased, reduced to the name charset, cut to 12; empty → `hero`): free → use it; taken by another slot → refuse `Slot 'druid' holds another hero: -save druid to overwrite it or -save <new name>.` |
| `-load <name>` | Load that slot (validated as today). Unknown name: `No save called 'x'. Your saves: a, b, c.` |
| `-load <code>` | Unchanged (old codes, codes from chat). An argument longer than 12 chars or containing `-` is a code. The loaded hero is bound to no slot. |
| `-load` | Open the saves menu (3.6). No saves: `You have no saves yet: -save <name>.` |
| `-saves` | Chat list, newest first: `dru - Druid 45, 12 h 30 min`, damaged slots as `x - damaged save`. |
| `-delete <name>` | First call: `Type -delete dru again within 15 s to delete Druid 45.` Second call: slot emptied (file rewritten empty, old content to the backup file), unbound. |

Rules:
- Name: 1-12 chars from `a-z 0-9 _`, input case-insensitive (stored lowercase). Anything else:
  `Save names use letters a-z, digits and _ (up to 12).` Names exclude `-` so `-load <arg>` is unambiguous (a code is
  at least ~40 chars).
- Slots: 10 per player name (`MAX_SLOTS`, see E6 / Q1).
- Every `-save` still prints the code (one line, 60 s) so a player can keep it outside the game and old habits keep
  working (Q3).
- Until the player's slots have arrived (3.5): `-save` prints the code but does not write a slot
  (`Your saves are still loading; the code above is your save.`), `-load <name>` / `-load` / `-saves` say
  `Your saves are still loading.` If the sync timed out: `Saves could not be read this game; -save still gives a code.`
- `-load` keeps today's rule (allowed any time, replaces the player's units). Restricting it is a separate backlog item.

### 3.3 Files

```
CustomMapData\RestoriaORPG\<player>\slot01.txt .. slot10.txt
CustomMapData\RestoriaORPG\<player>\backup\slot01.txt ..      previous content of an overwritten or deleted slot
```

- `<player>` = `GetPlayerName(p)` captured once at init (so `-setname` cannot move the folder mid-game), with
  `< > : " / \ | ? *` and control chars replaced by `_`. Cyrillic and `#` in the folder already work on macOS (S11).
- `.txt` (not `.pld`): a player can still open the file and copy the code.
- The legacy `RestoriaORPG\<name>  <Hero> (<level>).txt` files are no longer written (Q4); they stay readable by hand.
- The map never reads `backup\`; it is a manual safety net (`-load <code>` from it).

**Payload** (one line, ASCII, version-tagged, unknown keys ignored):

```
RSL1|name=dru|seq=17|played=45120|code=dnEg-p6M2-UXTi-wTcD-ULfn-jwrE-dF99-QSaf-9xHE-Lvyb-DkEc-4
```

- `RSL1` = slot file format 1; bump on an incompatible header change, keep reading older ones.
- `name` = slot name; `seq` = the player's save counter (max over his slots + 1 at each save; sorts "newest first");
  `played` = seconds of game time played with this hero across sessions (cosmetic); `code` = the unchanged save code.
- Hero class and level for the menu come from decoding the code (needs the player name, available), so the header
  cannot lie about them. `name`, `seq`, `played` are outside the checksum: editing them only changes labels.
- Allowed chars: `A-Z a-z 0-9 - _ | =`. This excludes `]]`, `"`, `\`, CR, LF and NUL, so no escaping is needed. A
  payload over 600 chars is refused on both write and read.

**File text** (Trokkin form, S5): the module calls `PreloadGenClear`, `PreloadGenStart`, then `Preload` with

1. `")` + `\nendfunction\n//!beginusercode\nlocal p={} local i=function(s) p[#p+1]=s end--[[`
2. one `]]i([[<chunk>]])--[[` per 200 chars of payload
3. `]]BlzSetAbilityTooltip(<CARRIER>,table.concat(p),0)\n//!endusercode\nfunction a takes nothing returns nothing\n// Restoria save 'dru': Druid level 45\n// Manual load: -load <code>\n//`

and `PreloadGenEnd(path)`. The file on disk:

```
function PreloadFiles takes nothing returns nothing

	call PreloadStart()
	call Preload( "")
endfunction
//!beginusercode
local p={} local i=function(s) p[#p+1]=s end--[[" )
	call Preload( "]]i([[RSL1|name=dru|seq=17|played=45120|code=dnEg-p6M2-...]])--[[" )
	call Preload( "]]BlzSetAbilityTooltip(1097690227,table.concat(p),0)
//!endusercode
function a takes nothing returns nothing
// Restoria save 'dru': Druid level 45
// Manual load: -load dnEg-p6M2-...
//" )
	call PreloadEnd( 0.0 )

endfunction
```

The `--[[ ... ]]` comments swallow the `" )` / `call Preload( "` text the native adds around each string; the JASS
outside the user-code block stays valid. An empty slot is a file whose payload is empty (the tooltip becomes `""`).
`CARRIER` = `'Amls'` (stock Aerial Shackles, unused by the map; TriggerHappy's and Twilight's Eve's choice).

**Read** (local only): set the carrier tooltip to a sentinel (`"RSL?"`), `Preloader(path)`, read the tooltip, restore
the original tooltip saved at init. Sentinel → no file; `""` → empty slot; else the payload.

### 3.4 Load flow

```
map start (0.5 s timer, E3)                     every client
  for p in players 1-7, user, playing:
     if GetLocalPlayer() == p:                 owner's client only
        for n = 1..10: payload[n] = FileIO.read(path(p, n))     (file natives + tooltip only)
        SlotSync.send(serialize(payloads))     (BlzSendSyncData, paced)
on sync event (prefix "RSL", every client, same order)
  reassemble chunks per player → when complete:
     slots[p] = parse(table)                   pure Lua, deterministic
     each slot: SaveCodec.decode(code, ownerName[p]) + SaveLoad.parse → label "Druid 45" or "damaged"
     state[p] = "ready"; if Q2: open the menu for p if he has slots and no hero yet
timeout 20 s after start: state[p] = "failed" for players whose data did not arrive
-load <name> / menu click (synced chat / dialog events)
  code = slots[p][slot].code → existing SaveLoad load path (validate, remove units, create hero) → bind hero to slot
-save [name] (synced chat event)
  code = SaveLoad.codeFor(p) (existing logic) → choose slot (3.2) → update slots[p] on every client
  if GetLocalPlayer() == p: write backup (old payload, if any) and the slot file
```

- Sync message: `<index><total>` as two 2-digit decimals + up to 240 payload chars (prefix `RSL`, ≤ 255 bytes). One
  stream per player; an empty table is one message `0101` with no data, so every player always completes. Pacing: up
  to 4 packets per 0.1 s per sender (a full table of 10 slots × ~200 chars is ~9 packets, < 0.3 s).
- The table string is the slot payloads joined by `\n` in slot order (empty string for an empty slot).
- Single player: same flow; `BlzSendSyncData` is expected to work offline (E4; the autotest proves it).
- Multiplayer: the read and send are the only local steps; everything that changes game state (hero creation, dialogs,
  bound slot, tables) runs in synced events on all clients. Local block contents: `Preloader`, carrier
  `BlzGet/SetAbilityTooltip`, string building, `BlzSendSyncData`, `PreloadGen*`. No handles, no randomness, no
  `pairs`. The local tooltip value never leaves the local block except through the sync.
- Failure messages: `Load failed: slot 'dru': invalid code or wrong player name` (file copied from another name or
  edited), the existing `invalid skill levels` / `code from another map version`; a damaged slot stays listed, is never
  deleted automatically.

### 3.5 Timing

- Read + sync starts 0.5 s after the game starts (sync before the game has started may be dropped, E3); results are
  usually there within a second. Players are walking their soul to a pick circle then, so nothing waits.
- Per player the state goes `loading` → `ready` | `failed` (20 s timeout or the player left).

### 3.6 UI

**v1 (recommended): stock dialog**, same pattern as `skill_books.lua` (one dialog per player created in
`InitSaveSlots`, filled and shown in synced events, `DialogDisplay(p, d, true)`):

```
        Your saved heroes
  [ dru - Druid 45 (12 h 30 min) ]
  [ tank - Defender 55 (40 h) ]
  [ alt - Archer 10 (1 h) ]
  [ New hero ]                      (only in the start menu, Q2)
  [ Cancel ]
```

Newest first (`seq`), damaged slots left out of the menu (shown in `-saves`). Button text is synced data, so labels
are identical everywhere. 10 slots + 2 buttons must fit on screen (E6); otherwise a `More...` page button.
Effort ~2 h on top of the core.

**v2 (optional): custom frame window** like the stat panel / boss meter (`PanelBorder`, fdf template): a list of rows
with the hero class icon, name, level, play time, `Load` and `Delete` buttons, opened by `-load` or a small button.
Frames created for all players at init, shown/updated inside `GetLocalPlayer()`, clicks via
`BlzTriggerRegisterFrameEvent` (synced). Effort: an afternoon plus captures. Worth it only after v1 works in
multiplayer.

### 3.7 Security

| Threat | Today | With slots |
|---|---|---|
| Edit hero/items in the code | Checksum bound to name; forging needs the map's algorithm (extractable from the map) | Same: the file holds the same code |
| Use another player's code/file | Fails (name-seeded checksum and keystream) | Same; a copied file shows as damaged |
| Roll back / duplicate by keeping an old code | Possible (old codes stay valid; load removes bound items) | Same (old file copies, `backup\`); nothing new |
| Edit labels (`name`, `seq`, `played`) | n/a | Possible, cosmetic only |
| Hacked client sends forged sync data | n/a | Equivalent to typing a forged code: same validation |
| Huge or malformed file | n/a | Payload > 600 chars or bad chars refused locally and on receipt; table limited to 10 slots |

The design neither weakens nor strengthens the code. A stronger key (a map salt in the checksum) would invalidate every
existing code, which the request forbids.

### 3.8 Module plan

New (in `src/build_order.txt` right before `systems/save_load/save_load.lua`, except `save_slots.lua` right after):

| File | Contents | Engine |
|---|---|---|
| `src/systems/save_load/slot_format.lua` (`SlotFormat`) | `normalizeName`, `isCodeArgument`, `encodePayload` / `decodePayload`, `fileStrings(payload, summary)` (the `Preload` strings of 3.3), `serializeTable` / `parseTable`, `chunk(text)` / `Reassembler` (index/total header), `chooseSaveSlot(slots, name, bound, defaultName)` → `{slot, overwrite}` or error key, `sorted(slots)`, `formatPlayed(seconds)` | pure Lua |
| `src/systems/save_load/file_io.lua` (`FileIO`) | `FileIO.write(path, strings)`, `FileIO.read(path)` (carrier + sentinel), carrier tooltip captured in `InitFileIO` | local-only natives |
| `src/systems/save_load/slot_sync.lua` (`SlotSync`) | sync trigger registered for players 1-7 in init; `SlotSync.send(p, text)` (local, paced by a timer created in init); `SlotSync.onComplete(fn(p, text))` | sync natives |
| `src/systems/save_load/save_slots.lua` (`SaveSlots`, `InitSaveSlots`) | per-player state (`loading/ready/failed`, slots, bound slot, played seconds, owner name), boot read, commands `-save`, `-load`, `-saves`, `-delete`, the menu dialog, the backup write | game |

Changes:
- `save_load.lua`: split `save(p)` into `SaveLoad.codeFor(p)` (returns code, hero, level or nil + message; binds items
  as today) and the chat output; expose `SaveLoad.loadCode(p, code)` (today's `load`, returns ok/err); remove its chat
  triggers and the legacy `PreloadGen*` write. `SaveLoad.ITEM_TYPES` and the codec untouched.
- `src/main/trigger_init.lua`: `InitSaveSlots()` after `InitSaveLoad()` (handles and triggers created there, never at
  file root).
- Hero class label: `GetObjectName(heroTypeId)` on the decoded hero type (same on all clients).

Plain-Lua tests (`tests/save_slots_test.lua`, `python3 tools/test.py`):
- names: case folding, charset, length 0/1/12/13, Cyrillic refused; `isCodeArgument` for names, short/long codes,
  codes with dashes.
- payload: round trip; unknown keys ignored; `RSL2` refused; > 600 chars, `]`, `"`, newline refused.
- file format: build the file text exactly as the game writes it (`call Preload( "<s>" )` lines in the wrapper), cut
  the user-code block, run it with `load()` and a stub `BlzSetAbilityTooltip`: the stub receives the payload (1, 200,
  201, 600 chars).
- chunking: 0, 1, 240, 241, 2400 chars → packets ≤ 255 bytes, reassembly in order, duplicate/foreign packets ignored.
- slot choice: named new / named existing (overwrite) / full / default free / default taken by another / bound slot;
  `seq` ordering; delete.
- `tests/save_load_test.lua`: follow the split (no path check, `codeFor` / `loadCode`).

Autotests (`autotest/tests/save_slots.lua`; the harness sets `SaveSlots.ROOT = "RestoriaORPG_autotest\\<run nonce>"`
before `main`, `tools/autotest.py prepare` writes the nonce and `run` deletes that folder afterwards):
- `slots_file_round_trip`: `FileIO.write` then `FileIO.read` of a fresh path in the same game returns the payload
  (first read of that path, so the cache does not interfere).
- `slots_boot_sync`: write three slot files (one damaged) into a fresh folder, run the boot read for P on it, wait for
  the sync: table, labels, `-saves` lines; `-load` opens the dialog with 2 slot buttons + Cancel.
- `slots_save_named_then_load`: `-save t1`, change the hero (level, items), `-load t1` restores it; file content
  matches the table.
- `slots_default_name_guard`, `slots_full`, `slots_delete_confirm`, `slots_overwrite_writes_backup`.
- `slots_old_codes_load`: the v1 and v2 literal codes of `save_load_test.lua` through `-load <code>`.
- Existing `save_load` autotests switch from `-save` + code capture to `-save <name>` / `-load <name>` where they test
  the round trip, keep one `-load <code>` path.

Docs: `ai_docs/systems/game_systems.md` Save / Load (commands, files, sync), `ai_docs/systems/libs.md` (engine facts
from E1-E8), `ai_docs/architecture.md` (modules), `ai_docs/tools.md` (autotest save folder), `ai_docs/backlog.md`
(multiplayer check open), vault `6 Changelog.md` (player-visible) and the vault's commands page if it lists `-save`.

Estimate: core + v1 dialog + tests ~1 day; multiplayer verification needs two clients (~1 h with a second machine or
account).

### 3.9 Engine assumptions to verify first (in order)

Each is a throwaway autotest or a dev build; everything except E5 and E8 runs in the single-player autotest on this Mac.

| # | Experiment | Proves |
|---|---|---|
| E1 | Write `RSL_probe\a.txt` in Trokkin form with a 450-char payload, then `Preloader` it once and read `'Amls'` tooltip | Lua-mode user code runs in a preload file on 2.x / macOS; subfolders are created; payload survives intact; `.txt` is readable |
| E2 | Rewrite `a.txt` with a new payload, `Preloader` it again; also `Preloader` a path never read whose file was written earlier this game | Read-once caching: second read gives old / new / nothing; a file written this game but never read yet is read fresh (the autotest strategy relies on this) |
| E3 | Call `BlzSendSyncData` at 0.0 s (inside `main` timer 0) and at 0.5 s; log whether each event fires and its game time | Earliest safe sync time; event delay in single player |
| E4 | Send 255- and 256-byte data; log return values and received length | Real payload limit; return value on overflow |
| E5 | Two clients (LAN or Battle.net custom game): both have 3 slots; check both tables arrive on both, `-load <name>` and the menu on each, then 10 min of play, `-save`, no desync | Multiplayer sync and the local-block discipline |
| E6 | Dialog with 12 buttons (10 slots + New hero + Cancel) at 16:9 and 4:3 | Menu fits without paging |
| E7 | Single player logged in vs offline: `GetPlayerName` value; Windows OneDrive `Документы` path gets the folder | Folder naming per mode; Windows location |
| E8 | Watch a replay of E5 and reconnect a client during E5 if possible | Recorded sync data recreates the heroes; local reads during a replay do no harm |

**Results** (2026-12-10, one single-player autotest run on macOS, Reforged 2.x, throwaway probes `probe_e*`):

| # | Result | Path taken |
|---|---|---|
| E1 | Passed. The Trokkin-form file under a new subfolder (`<root>\probe\sub\a.txt`, `.txt`) read back a 450-char payload intact; `//! beginusercode` with a space works too; the `SetPlayerName(Player(12), ...)` JASS carrier also works. A file whose payload is empty reads like a missing file: `BlzSetAbilityTooltip(id, "", 0)` leaves the sentinel in place. | Lua user code and `'Amls'`; an empty slot and a missing file both mean "empty". |
| E2 | Read-once caching confirmed: a path read once and then rewritten reads the old content again (also 1 s later). A file written earlier in the game (or in `main`) and never read reads fresh; a path read while missing and written afterwards reads the new content; a file written twice before its first read gives the second. | Tests write their fixtures in game into fresh paths (`SaveSlots.reload` on a new root); no Python fixtures needed. |
| E3 | `BlzSendSyncData` called inside `main` returns true and its event fires at game time 0.0; sent from a 0.0 s timer it arrives at 0.5 s, from 0.5 s at 0.6 s; later sends take ~0.28 s in single player. Nothing was dropped. | Boot read at 0.5 s as designed. |
| E4 | Data up to 255 bytes arrives intact; longer data is cut to 255 bytes and `BlzSendSyncData` still returns true. `\n`, `\r`, `|`, `=`, `-`, `_`, `~` survive. A 251-char prefix is accepted. | Packets of 4 + 240 chars; the module never sends more. |
| E6 | 10 slot buttons + New hero + Cancel fit in a 1249 x 845 pt window (1.48:1, between 4:3 and 16:9), a 12-char name with "Sorcerer 60 (100 h)" fits the button width (capture `save_menu_12.png`). G11c (2026-12-10): `soul_warden1 - Soul Warden 87 (100 h 33 min)` wrapped out of the button, so labels over 32 chars drop the play time (`save_menu_start.png`). Not tried at exactly 4:3 or 16:9 (the dialog is laid out in the 4:3 centre frame, so its height does not change with the width). A shown dialog pauses a single-player game: game timers stop until it closes. | 10 slots, no paging. |

E5, E7 and E8 need two clients, Windows or replays: owner checks in `backlog.md`. E7 also covers the codec: the game
stores a negative-hash code's check digits through an engine float quirk (`systems/libs.md` "Files and sync"), so a
code made on macOS (`hwsa-...-xTgK-ZUbw`, "Tester", Berserk 17) must load on Windows under the same name, or mixed-OS
games can desync on `-load`.

If E1 fails (user code not executed), fall back to the TBR carrier: `SetPlayerName(Player(PLAYER_NEUTRAL_AGGRESSIVE),
payload)` injected as plain JASS lines (no user code needed), read with `GetPlayerName` and restored; payload ≤ 259
chars per line, so one line per slot. If E2 shows that a written file is never readable in the same game, the
autotests write fixtures from `tools/autotest.py prepare` instead (Python knows the format and the folder).

### 3.10 Open questions (recommended default first)

1. Slots per player: **10** (fits a dialog, E6); 8 if the dialog does not fit.
2. Open the saves menu automatically at game start when the player has saves (with `New hero`): **yes** (reversed in round 2, 3.12: a hint line instead).
3. Keep printing the code in chat on every `-save`: **yes**, one line.
4. Keep writing the old per-save files `RestoriaORPG\<name>  <Hero> (<level>).txt`: **no** (the slot file shows the code;
   overwritten slots go to `backup\`).
5. Slot names in Cyrillic: **no** (ASCII `a-z 0-9 _`; avoids byte-length and case issues in chat).
6. Autosave to the bound slot (every 10 min and on level-up): **not in v1**, a follow-up once multiplayer is verified.
   (Round 2, 3.12: built as one separate `autosave` slot instead of the bound slot.)
7. Saves in single player: **allowed**, as today (Curse of Time disables them against cheating; our codes already load
   in single player).
8. `-load` at any time (today's behaviour): **unchanged** here; restricting it stays a separate backlog item.

All eight were ruled to the recommended default (2026-12-10).

### 3.11 As built (2026-12-10, branch `feat/save-slots`)

Section 3 with UI v1 (stock dialog); v2 (frame window) not built. Differences from the text above:
- The binding is per player, not per hero unit: a profession change replaces the hero unit but keeps the slot; `-load
  <code>` and deleting the bound slot unbind.
- `-save <bad name>` is refused before anything happens (no code printed): a typo should not cost a code line.
- `-load` with no argument opens the menu, so `-load ` no longer prints "Load failed" (the `save_load` autotest in
  `gameplay.lua` now checks the menu).
- An empty slot file reads like a missing file (E1), so "empty" needs no separate marker.
- The four modules sit right after `save_load.lua` in `src/build_order.txt` (one block: `slot_format`, `file_io`,
  `slot_sync`, `save_slots`); nothing in them runs at file root.
- A loaded slot prints "Loaded 'dru'."; `-save` to a new slot prints "Saved as 'dru'. Load it with -load dru".
- `slots_old_codes_load` loads a real code written by the old `-save` in game (name `Игрок`, Elf 50) instead of the
  `save_load_test.lua` literals: the game and 64-bit plain Lua disagree on the check digits of some payloads, so those
  literals load only in plain Lua (`backlog.md`, "Save codec"). The codec stays untouched.
- In game on macOS (2026-12-10): the `slots_*` tests, every `save_load*` test and the five other tests that `-save`
  (`bs_cospar_drop_row`, `bu_orb_step_not_on_pet`, `ir2_set_tiers`, `sets_load_restores`, `stats_load_restores`):
  30/30, no Lua errors.
- Review round 1: the default slot name comes from a fixed ASCII table by hero rawcode (`GetObjectName` is localized
  when `unam` is missing, which made `-save` choose different slots per client); `H00P` got `unam` `TRIGSTR_8823` ("Paladin" in `war3map.wts`); names and
  commands are lowered ASCII-only; the read timeout is armed before the local read and each read is `pcall`ed;
  `-delete #N` frees an unnamed damaged slot and backs up its original text; `-save` / `-delete` close the menu and a
  click finds its slot by name; a leaving player is failed at once; players outside the slots are told so; the
  manual-load comment is split so no Preload string exceeds 200 chars; quest "Save/Load" text updated.
- Docs: `systems/game_systems.md` "Save / Load", engine facts in `systems/libs.md` "Files and sync", the autotest save
  folder in `tools.md`, the open multiplayer checks in `backlog.md`.

### 3.12 As built, round 2 (2026-12-10, branch `feat/save-slots-2`)

- **Plain-JASS slot files** (the 3.9 fallback, now the only form written): a hand-broken Lua user-code block crashed its
  owner's game inside `Preloader` at every start. `SlotFormat.fileStrings` cuts the payload into 150-char pieces and
  injects each as `call SetPlayerName(Player(12 + k), "<piece>")` inside `PreloadFiles` (carriers `Player(12)` ..
  `Player(15)`, 4 x 150 = `PAYLOAD_MAX`); then `endfunction` and an uncalled `function a` that holds the summary and the
  manual-load lines as plain `Preload` calls. E1 proved the `Player(12)` carrier with a 200-char payload; the other three
  carriers differ only in the player number. `FileIO.read` sets the four names and the `'Amls'` tooltip to the sentinel,
  runs `Preloader`, and `SlotFormat.payloadFromCarriers` joins the names up to the first untouched one, else takes the
  tooltip (an old Lua-form file), else "missing". Old files keep loading and are rewritten in the JASS form by the next
  save to that slot.
- Outcomes handled per slot, the other slots loading either way: the engine skips the file (no carrier set) → missing;
  `Preloader` raises into the map → `pcall`, carriers restored, damaged; foreign characters or a code that does not
  decode → damaged; a gap in the carriers (a later line failed) → truncated payload → damaged. The probe
  `slots_broken_file_probe` (G13, 2026-12-10, macOS) showed that most broken JASS crashes the engine itself: a garbage
  line, a missing `endfunction` and a call to an unknown native each crash the game inside `Preloader`; an unclosed
  quote reads a longer, damaged payload. The fallback is in: a read guard file `reading.txt` (`systems/game_systems.md`
  "Crash guard"): the slot number is written before each local read and only the skipped ones stay after the boot; at
  the next start a slot named there is skipped and shown as damaged until `-delete #N` or a write to it. Proven across a
  real crash by `slots_crash_guard_probe` (two runs). A hand-broken guard file itself would still crash every start.
- **No start menu** (owner, round 2): the menu opens only on `-load`. When a player's slots arrive with at least one
  loadable slot he gets one chat line, `You have N saved heroes: type -load` (`1 saved hero` for one). The `New hero`
  button (start menu only) is gone; Q2 of 3.10 is reversed. `slots_start_hint` replaces `slots_start_menu`;
  `slots_menu_screenshot` opens the menu with `-load` (capture `save_menu_load`).
- **Autosave** (owner, round 2): one separate slot per player named `autosave` (`autosave.txt`, the eleventh line of
  the synced slot table), never one of the ten manual slots and never written over one. Every 10 min
  (`SaveSlots.AUTOSAVE_PERIOD`, one synced periodic timer) and 1 s after the hero's level-up the current hero is written
  there, computed in synced context like `-save` with only the file write local (round-2 review: it binds nothing and
  saves only items already bound to the player, `SaveSlots.AUTOSAVE_BINDS = false`, owner question open); one
  grey "Autosaved." line. (Owner 2026-12-10: the autosave binds like `-save`, `AUTOSAVE_BINDS = true`, the first
  autosave of a game says so in a longer line; `-autosave off` / `on` stops or resumes it per player for the game,
  `-autosave` prints the state; the choice is not stored.) `SaveSlots.AUTOSAVE = false` switches it off (the autotest harness does, `slots_autosave`
  turns it on for itself). `-save autosave` is refused; `-load autosave` and a menu line (after the manual slots) load
  it without binding the hero to it; `-saves` marks it "(automatic)"; `-delete autosave` empties it with a backup. The
  game's first autosave copies the autosave read at start to `backup\autosave.txt` (a new hero would otherwise wipe the
  previous hero's autosave); later ones overwrite without a copy.
  Load-driven level-ups never autosave (a flag while `SaveLoad.loadCode` runs). Tests: `tests/save_slots_flow_test.lua`
  (timer, level-up coalescing, quiet load, switch, `-autosave` toggle, refusals, delete, reboot), `slots_autosave_data`,
  `slots_autosave`, `slots_autosave_toggle`.
