---
type: "set"
items:
  - "[[Exile's Prayer Orb]]"
  - "[[Exile's Vestments]]"
  - "[[Exile's Prayer Beads]]"
pieces: 3
bonuses:
  - "2 items: +4% Heal Power, +60 Mana"
  - "3 items: +3% Spell Power, +3% Heal Power"
status: "in_map"
---

%% generated:start %%
**Exile's Set**

### Бонусы

- 2 items: +4% Heal Power, +60 Mana
- 3 items: +3% Spell Power, +3% Heal Power

```base
filters:
  and:
    - file.inFolder("3 Предметы/Предметы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Предметы сета
    order:
      - file.name
      - level
      - slot
      - stats
      - vp
```
%% generated:end %%

## Заметки

