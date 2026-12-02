---
type: "set"
items:
  - "[[Mourning Cowl]]"
  - "[[Mourning Robe]]"
  - "[[Mourning Sigil]]"
pieces: 3
bonuses:
  - "2 items: +5% Spell power, +5% Heal power"
  - "3 items: +15 Intelligence, +3 MP/s"
status: "in_map"
---

%% generated:start %%
**The Mourning Weave Set**

### Бонусы

- 2 items: +5% Spell power, +5% Heal power
- 3 items: +15 Intelligence, +3 MP/s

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

