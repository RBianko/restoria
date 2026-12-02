---
type: "set"
role: "танк"
items:
  - "[[Roadwarden Bulwark]]"
  - "[[Roadwarden Hauberk]]"
  - "[[Roadwarden Helm]]"
pieces: 3
bonuses:
  - "2 items: +2 Armor, +100 HP (60 VP)"
  - "3 items: +8 Strength, +6 HP/s (62 VP)"
status: "draft"
---

Черновик Bandit Camps (2026-12-02), в карте ещё нет. Бонус тира — 65 VP (окно 58.5–71.5), уровень 30.

Дорожная стража против разбойников.

### Бонусы

- 2 items: +2 Armor, +100 HP (60 VP)
- 3 items: +8 Strength, +6 HP/s (62 VP)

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
