---
type: "set"
items:
  - "[[Frostbound Aegis]]"
  - "[[Frostbound Cuirass]]"
  - "[[Frostbound Girdle]]"
pieces: 3
bonuses:
  - "2 items: +3 Armor, +150 Health"
  - "3 items: +10 Strength, +8 Health Regeneration"
status: "in_map"
---

%% generated:start %%
**The Frostbound Set**

### Бонусы

- 2 items: +3 Armor, +150 Health
- 3 items: +10 Strength, +8 Health Regeneration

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

