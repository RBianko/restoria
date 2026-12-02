---
type: "set"
items:
  - "[[Askara's Shroud]]"
  - "[[Askara's Hushwand]]"
  - "[[Askara's Pendant]]"
pieces: 3
bonuses:
  - "2 items: +5% Spell Power, +100 Mana"
  - "3 items: +4% Spell Power, +4% Heal Power"
status: "in_map"
---

%% generated:start %%
**The Askara's Set**

### Бонусы

- 2 items: +5% Spell Power, +100 Mana
- 3 items: +4% Spell Power, +4% Heal Power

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

