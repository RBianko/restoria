---
type: "set"
items:
  - "[[Highwayman's Dirk]]"
  - "[[Highwayman's Gloves]]"
  - "[[Highwayman's Softsteps]]"
pieces: 3
bonuses:
  - "2 items: +10 Damage, +8 Agility"
  - "3 items: +4% Attack Speed, +3 Movement Speed"
status: "in_map"
---

%% generated:start %%
**Highwayman's Set**

### Бонусы

- 2 items: +10 Damage, +8 Agility
- 3 items: +4% Attack Speed, +3 Movement Speed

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

