---
type: "set"
items:
  - "[[Huntress's Battle Bow]]"
  - "[[Huntress's Quiver]]"
  - "[[Huntress's enhanced arrows]]"
pieces: 3
bonuses:
  - "2 items: +15 Damage"
  - "3 items: +10 Agility"
status: "in_map"
---

%% generated:start %%
**The Huntress's Set**

### Бонусы

- 2 items: +15 Damage
- 3 items: +10 Agility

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

