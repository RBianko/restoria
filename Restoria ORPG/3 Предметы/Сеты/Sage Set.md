---
type: "set"
items:
  - "[[Cloak of the Sage]]"
  - "[[Sage's Girdles]]"
  - "[[Ring of Sage's Wisdom]]"
pieces: 3
bonuses:
  - "2 items: +5 Intelligence, +2% Spell Power"
  - "3 items: +100 Mana"
status: "in_map"
---

%% generated:start %%
**The Sage's Set**

### Бонусы

- 2 items: +5 Intelligence, +2% Spell Power
- 3 items: +100 Mana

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

