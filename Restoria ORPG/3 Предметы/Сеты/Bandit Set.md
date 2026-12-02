---
type: "set"
items:
  - "[[Bandit's Helmet]]"
  - "[[Bandit's axe]]"
  - "[[Bandit's Gloves]]"
pieces: 3
bonuses:
  - "2 items: +15 damage"
  - "3 items: +10 Strength"
status: "in_map"
---

%% generated:start %%
**The Bandit's Set**

### Бонусы

- 2 items: +15 damage
- 3 items: +10 Strength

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

