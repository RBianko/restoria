---
type: "set"
items:
  - "[[Packleader's Longbow]]"
  - "[[Packleader's Arrows]]"
  - "[[Packleader's Grips]]"
pieces: 3
bonuses:
  - "2 items: +15 Attack, +10 Agility"
  - "3 items: +8 Agility, +5% attack speed"
status: "in_map"
---

%% generated:start %%
**The Packleader's Set**

### Бонусы

- 2 items: +15 Attack, +10 Agility
- 3 items: +8 Agility, +5% attack speed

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

