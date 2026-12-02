---
type: "set"
role: "ловкач"
items:
  - "[[Highwayman's Dirk]]"
  - "[[Highwayman's Gloves]]"
  - "[[Highwayman's Softsteps]]"
pieces: 3
bonuses:
  - "2 items: +10 Attack, +8 Agility (62 VP)"
  - "3 items: +4% attack speed, +3 Move Speed (70 VP)"
status: "draft"
---

Черновик Bandit Camps (2026-12-02), в карте ещё нет. Бонус тира — 65 VP (окно 58.5–71.5), уровень 30.

Образы из D&D: Dagger of Venom, Gloves of Thievery, Boots of Elvenkind (тихий шаг → MS).

### Бонусы

- 2 items: +10 Attack, +8 Agility (62 VP)
- 3 items: +4% attack speed, +3 Move Speed (70 VP)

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

## Заметки
