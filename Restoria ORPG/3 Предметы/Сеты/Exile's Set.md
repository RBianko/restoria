---
type: "set"
role: "клерик/маг"
items:
  - "[[Exile's Prayer Orb]]"
  - "[[Exile's Vestments]]"
  - "[[Exile's Prayer Beads]]"
pieces: 3
bonuses:
  - "2 items: +4% Heal power, +60 MP (64 VP)"
  - "3 items: +3% Spell power, +3% Heal power (60 VP)"
status: "draft"
---

Черновик Bandit Camps (2026-12-02), в карте ещё нет. Бонус тира — 65 VP (окно 58.5–71.5), уровень 30.

Изгнанники-дренеи, у которых Cospar украл святыню.

### Бонусы

- 2 items: +4% Heal power, +60 MP (64 VP)
- 3 items: +3% Spell power, +3% Heal power (60 VP)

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
