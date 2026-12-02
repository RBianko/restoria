---
type: profession
race: "High Elf"
tier: 1
parent: "[[High Elf]]"
hero: "H00C"
status: in game
doc_status: "В работе"
obtain: "10 ур., книга I00W, ментор Sentinels (h02E)"
---

# Bard

High Elf, 1 тир, из [[High Elf]]. Герой `H00C`.

**Кратко:** Hiking Aura · Cleansing Intelligence · Wind Walk (стоковый, потом копия на 5 ур.)

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Hiking Aura (A015) | аура +скорость бега, пассив | +6% | +8% | +10% | +12% | +14%\* |  |
| Cleansing Intelligence (A00S) | снимает все вредные эффекты с цели | КД 12 | КД 10 | КД 8 | КД 6\* | КД 4\* | мана 30/15, дальше стоковая |
| Wind Walk (A05T) | невидимость: +скорость / удар из инвиза / длительность | +10% / 40 / 20 с | +40% / 70 / 35 с | +70% / 100 / 50 с | +100%\* / 130\* / 65 с\* | +130%\* / 160\* / 80 с\* | КД 5, мана 75; скорость в игре не выше 522 |

## Следующий тир

```base
filters:
  and:
    - file.inFolder("2 Классы/Профессии")
    - parent == this
views:
  - type: table
    name: Следующий тир
    order:
      - file.name
      - tier
      - status
```

## Заметки
