# Item names (2026-12-03)

Review of every item name in `map/war3map.w3t` (owner request: drop the leading "The" left by the machine translation,
one capitalization rule). The rules, WoW style, are in `tools/item_style.py` (`title_case`, `name_problems`, `name_lint`)
and checked by `tests/item_rules_test.py`:

- No leading article ("The", "A", "An") in an item name or a set buff name.
- Title Case: every word capitalized except `a, an, the, and, or, of, in, on, to, for, with, from, by, at` inside the
  name; the first word, the last word and the word after a colon always capitalized; possessives keep their form
  (`Askara's Pendant`); both parts of a hyphenated word capitalized (`Hoarfrost-Bound`). The tags `(Resource)` and
  `[Recipe]` and the level suffix `(Nth level)` are not part of the checked name.
- A recipe (`iwbr` item, the scroll `craft.lua` consumes) is named `[Recipe] <result name>`: the result's name with its
  level suffix and without the `(Resource)` tag, e.g. `[Recipe] Warlord's Shield (20th level)`, `[Recipe] Hardened Steel`.
  This is the pattern most recipes already used. The vault names the note `<result> Recipe`.
- `utip` equals `unam` for every item; equipment and other name colors stay as they were.
- Recipes get one color, light blue `|cff66ccff`, over `[Recipe] <result name>` with the level suffix uncolored (40
  recipes, `tools/objops/feat-item-names-recipes_w3t.json`); before, only the `[Recipe]` tag was colored, by the main stat
  of the result (red Strength, green Agility, blue Intelligence; yellow for resources and non-set upgrades).
- Tooltips (`ides`, `utub`) that repeat a renamed name carry the new one (recipe ingredient lists).

Ops: `tools/objops/feat-item-names_w3t.json` (items: `unam`, `utip`, `ides`, `utub`) and
`tools/objops/feat-item-names_w3h.json` (set buff `ftip`). `python3 -I tools/item_style.py names [w3h]` prints the ops for
any name that breaks the rules; the one-off fixes below that no rule derives (typos, translation) are only in the ops file.
Nothing in the code looks an item up by its name (no `GetItemName` comparison), and names are not saved.

## Renamed

| Rawcode | Old name | New name | Note |
|---|---|---|---|
| `I001` | Book Of Profession: Berserk | Book of Profession: Berserk | Title Case |
| `I002` | Book Of Profession: Shaman | Book of Profession: Shaman | Title Case |
| `I003` | Book Of Profession: Warlock | Book of Profession: Warlock | Title Case |
| `I004` | Book Of Profession: Knight | Book of Profession: Knight | Title Case |
| `I005` | The Stone of Life | Stone of Life | leading article |
| `I006` | Simple axe (5th level) | Simple Axe (5th level) | Title Case |
| `I008` | Broken boots (5th level) | Broken Boots (5th level) | Title Case |
| `I00A` | The Lost Ring (5th level) | Lost Ring (5th level) | leading article |
| `I00C` | The Stolen Ring (5th level) | Stolen Ring (5th level) | leading article |
| `I00E` | The Talisman of the Forest | Talisman of the Forest | leading article; trailing space removed |
| `I00F` | Rookie gloves | Rookie Gloves (5th level) | Title Case; level suffix added (recipes I01N and I02Q already called it Rookie Gloves (5th level)) |
| `I00G` | Iron sword (5th level) | Iron Sword (5th level) | Title Case |
| `I00I` | Wooden bow (5th level) | Wooden Bow (5th level) | Title Case |
| `I00J` | Leather cape (10th level) | Leather Cape (10th level) | Title Case |
| `I00K` | Warrior helmet (5th level) | Warrior Helmet (5th level) | Title Case |
| `I00Q` | A shard of ice | Ice Shard | leading article; matches Fire Shard / Earth Shard |
| `I00S` | Book Of Profession: Druid | Book of Profession: Druid | Title Case |
| `I00U` | Book Of Profession: Archer | Book of Profession: Archer | Title Case |
| `I00V` | Book Of Profession: Mage | Book of Profession: Mage | Title Case |
| `I00W` | Book Of Profession: Bard | Book of Profession: Bard | Title Case |
| `I00X` | Book Of Profession: Combat Druid | Book of Profession: Combat Druid | Title Case |
| `I00Y` | Book Of Profession: Cursed | Book of Profession: Cursed | Title Case |
| `I00Z` | Book Of Profession: Enchantress | Book of Profession: Enchantress | Title Case |
| `I011` | The Wand of Healing Quest | Wand of Healing Quest | leading article ("Quest" is a colored tag) |
| `I012` | Paw of Bernaos (10th level) | Paw of Bernaoz (10th level) | typo: the boss is Bernaoz |
| `I017` | Elixir of Hp | Elixir of Health | elixir family: Elixir of Health / Elixir of Mana + tier |
| `I018` | Elixir Mp | Elixir of Mana | elixir family |
| `I019` | The key to the East Gate | Key to the East Gate | leading article, Title Case |
| `I01D` | [Recipe] Treated wood | [Recipe] Treated Wood | Title Case |
| `I01F` | (Resource) Animal skin | (Resource) Animal Skin | Title Case |
| `I01G` | (Resource) Iron ore | (Resource) Iron Ore | Title Case |
| `I01L` | Robber's boots (10th level) | Robber's Boots (10th level) | Title Case |
| `I01M` | [Recipe] Outlaw Boots (10th level) | [Recipe] Robber's Boots (10th level) | recipe pattern; "Outlaw Boots" did not match the result |
| `I01N` | [Recipe] Gloves of Clarity | [Recipe] Gloves of Clarity (10th level) | recipe pattern: level suffix of the result |
| `I01R` | Huntress's enhanced arrows (20th level) | Huntress's Enhanced Arrows (20th level) | Title Case |
| `I01S` | [Recipe] Enhanced Huntress Arrows (20th level) | [Recipe] Huntress's Enhanced Arrows (20th level) | recipe pattern |
| `I01T` | [Recipe] Huntress Battle Bow (20th level) | [Recipe] Huntress's Battle Bow (20th level) | recipe pattern |
| `I01V` | (Resource) Treated wood | (Resource) Treated Wood | Title Case |
| `I01W` | (Resource) Improved wood | (Resource) Improved Wood | Title Case |
| `I01Y` | (Resource) Hardened steel | (Resource) Hardened Steel | Title Case |
| `I020` | The Reinforcement Stone | Reinforcement Stone | leading article; trailing space removed; `utip` had no color, now equals the name |
| `I025` | [Recipe] Huntress's Quiver (15th level) | (same) | only `utip` ("Huntress' Quiver", no level) now equals the name |
| `I028` | Bandit's axe (20th level) | Bandit's Axe (20th level) | Title Case |
| `I029` | Gold Coin | Gold Coin | trailing space removed |
| `I02A` | Heart of Wulfern (5th level) | Heart of Wolfern (5th level) | typo: the boss is Wolfern |
| `I02B` | Warlord's State (20th level) | Warlord's Breastplate (20th level) | machine translation: "State" for a chest piece (its recipe said "Stan"); confirmed by the owner |
| `I02D` | The ancient rune of Eydirsgula | Ancient Rune of Eydirsgul | leading article, Title Case; Russian genitive calque: the NPC is Eydirsgul |
| `I02E` | Spider venom | Spider Venom | Title Case; trailing space removed |
| `I02F` | [Recipe] Poison Arrows (15th level) | (same) | only `utip` ("Poison arrows", no level) now equals the name |
| `I02H` | Robust leather boots (15th level) | Robust Leather Boots (15th level) | Title Case |
| `I02J` | The Amatista Trophy | Amatista Trophy | leading article |
| `I02K` | The Bernaoz Trophy | Bernaoz Trophy | leading article |
| `I02L` | The Wolfern Trophy | Wolfern Trophy | leading article |
| `I02P` | Sting of Amatistsa (15th level) | Sting of Amatista (15th level) | typo: the boss is Amatista |
| `I02Q` | [Recipe] Bandit Gloves (15th level) | [Recipe] Bandit's Gloves (15th level) | recipe pattern |
| `I02S` | [Recipe] Warlord's Stan (20th level) | [Recipe] Warlord's Breastplate (20th level) | recipe pattern (result renamed) |
| `I02T` | [Recipe] Wisdom Ring (20th level) | [Recipe] Ring of Sage's Wisdom (20th level) | recipe pattern; `utub` was a copy of the Huntress arrows recipe, now equals `ides` |
| `I02V` | [Recipe] Sage's Mantle (20th level) | [Recipe] Cloak of the Sage (20th level) | recipe pattern; "Sage's Mantle" did not match the result |
| `I02W` | [Recipe] Bandit Helmet (20th level) | [Recipe] Bandit's Helmet (20th level) | recipe pattern |
| `I046` | [Recipe] Hardened steel | [Recipe] Hardened Steel | Title Case |
| `I048` | [Recipe] Improved wood | [Recipe] Improved Wood | Title Case |
| `I566` | Elixir of Hp II | Elixir of Health II | elixir family |
| `I567` | Elixir of Mp II | Elixir of Mana II | elixir family |
| `I568` | Elixir of Hp III | Elixir of Health III | elixir family |
| `I569` | Elixir of Mp III | Elixir of Mana III | elixir family |
| `I56A` | Elixir of Hp IV | Elixir of Health IV | elixir family |
| `I56B` | Elixir of Mp IV | Elixir of Mana IV | elixir family |
| `I580` | The Noaru Trophy | Noaru Trophy | leading article |
| `I581` | The Cospar Trophy | Cospar Trophy | leading article |
| `I582` | The Askara Trophy | Askara Trophy | leading article |
| `I583` | The Cronk Trophy | Cronk Trophy | leading article |
| `I584` | The Balar Trophy | Balar Trophy | leading article |

Set buffs (`w3h` `ftip`, the buff title shown while a set bonus is active): "The Warlord's Set" -> "Warlord's Set", and the
same for Bandit's, Sage's, Huntress's, Frostbound, Askara's, Packleader's, Gravewatch Bulwark, Mourning Weave and
Ghoulhide (30 buffs `B01H`-`B021`, `B5I0`-`B5I8`). The set names in `src/systems/item_sets.lua` (vault set notes) and the
`Set: ...` lines of item tooltips are unchanged.

Tooltip text fixes on the way: `Sharpening stone` -> `Sharpening Stone`, `Strengthening Stone` -> `Reinforcement Stone`
(the ingredient is `I020` Reinforcement Stone); ingredient names in recipe compositions follow the renames above.

2026-12-09 (owner: "reinforcement stone -> enchancement stone, добавить тиры"): `I020` Reinforcement Stone ->
Enhancement Stone (green `4FAD00` kept), plus `I5E2` Greater Enhancement Stone (blue `0070dd`, the rare color) and `I5E3`
Superior Enhancement Stone (orange `ff8000`, the next step of the quality ladder; the stones are not equipment, so the
quality rule does not apply to them). Names and tooltips of `I020` and the 25 recipe scrolls that list a stone were
edited in `war3map.wts` (`objedit set --wts`); the two new items come from `tools/objops/feat-drops-stones_w3t.json`.

## Kept as is

| Rawcode | Name | Reason |
|---|---|---|
| `I00M` `I00R` `I00T` | Magia | proper name of the test staff (hidden from the vault) |
| `I03Y` | Frostrage, Axe of Balar | name with an epithet, reads right |
| `I522` | Rootrender, Grif's Splinter | name with an epithet, reads right |
| `I02Y` `I035` `I037` `I038` | Level 2..5 Spellbook (Nth level) | already Title Case; renamed 2026-12-10 to Level 2..5 Spellbook I (Nth level), tier-2 `I2B1`-`I2B4` to Level 2..5 Spellbook II (`game_systems.md` "Skill books") |
| `I01P` | Huntress Arrows (10th level) | lower tier of Huntress's Enhanced Arrows, attributive form reads right |
| `I02F` | [Recipe] Poison Arrows (15th level) | recipe of an item that does not exist in the map (no craft row), name kept |
| set tooltip abilities `A04Z` `A02G` `A054` `A058` `A06V` `A06W` `A06X` `A5IR` `A5IS` `A5IT` | "The ... Set" (`anam`) | hidden spellbooks, the name is never shown in game |

No leading "The" was kept: no item has an article that belongs to a proper title.

## Owner's decisions (2026-12-03)

The names the first pass left doubtful. Ops: `tools/objops/fix-owner-answers-items_w3t.json` (`unam`, `utip` of the item
and its recipe; `ides`, `utub` of the recipes that list it as an ingredient).

| Rawcode | Old name | New name | Also changed |
|---|---|---|---|
| `I02N` | Sage's Girdles (15th level) | Sage's Sandals (15th level) | recipe `I02R` |
| `I000` | Unusual Ball (10th level) | Unusual Orb (10th level) | no recipe |
| `I02O` | Ring of Sage's Wisdom (20th level) | Sage's Ring of Wisdom (20th level) | recipe `I02T` |
| `I00K` | Warrior Helmet (5th level) | Warrior's Helmet (5th level) | ingredient in recipes `I022`, `I02W` |
| `I02B` | Warlord's Breastplate (20th level) | (kept) | confirmed by the owner |
