---
type: "set"
items:
  - "[[Bulwark Tower Shield]]"
  - "[[Bulwark Plate]]"
  - "[[Bulwark Girdle]]"
pieces: 3
bonuses:
  - "2 items: +3 Armor, +200 Health"
  - "3 items: +12 Strength, +6 Health Regeneration, +100 Health"
status: "in_map"
---

%% generated:start %%
**The Gravewatch Bulwark Set**

### Бонусы

- 2 items: +3 Armor, +200 Health
- 3 items: +12 Strength, +6 Health Regeneration, +100 Health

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

