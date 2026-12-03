---
type: "set"
items:
  - "[[Roadwarden Bulwark]]"
  - "[[Roadwarden Hauberk]]"
  - "[[Roadwarden Helm]]"
pieces: 3
bonuses:
  - "2 items: +2 Armor, +100 Health"
  - "3 items: +8 Strength, +6 Health Regeneration"
status: "in_map"
---

%% generated:start %%
**Roadwarden Set**

### Бонусы

- 2 items: +2 Armor, +100 Health
- 3 items: +8 Strength, +6 Health Regeneration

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

