---
type: profession
race: "Orc"
tier: 1
parent: "[[Orc]]"
hero: "H00B"
status: in game
doc_status: "Работает в игре"
obtain: "10 ур., книга I001, ментор Combat Arts (h01L)"
---

# Berserk

Orc, 1 тир, из [[Orc]]. Герой `H00B`.

**Кратко:** Rage of the Berserker · Rage Strike · Weakening Scream

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Rage of the Berserker (A013) | +скорость атаки на 10 с (+10% бега, +10% входящего урона) | +20% | +30% | +40% | +50%\* | +60%\* | КД 15 |
| Rage Strike (A012) | 20% шанс доп. урона, пассив | +50 | +75 | +100 | +125\* | +150\* |  |
| Weakening Scream (A00V) | −броня врагам на 5 с | −5 | −7 | −10 | −13\* | −16\* | КД 15, мана 10/15/20/25\*/30\* |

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
