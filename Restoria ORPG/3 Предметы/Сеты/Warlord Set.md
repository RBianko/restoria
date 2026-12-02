---
type: "set"
items:
  - "[[Warlord's Helmet]]"
  - "[[Warlord's Breastplate]]"
  - "[[Warlord's Shield]]"
pieces: 3
bonuses:
  - "2 items: +3 Armor"
  - "3 items: +150 Health"
status: "in_map"
---

%% generated:start %%
**Warlord's Set**

### Бонусы

- 2 items: +3 Armor
- 3 items: +150 Health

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

