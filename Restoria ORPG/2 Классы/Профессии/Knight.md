---
type: profession
race: "Human"
tier: 1
parent: "[[Human]]"
hero: "H00A"
status: in game
doc_status: "В работе"
obtain: "10 ур., книга I004, ментор Combat Arts (h01L)"
---

# Knight

Human, 1 тир, из [[Human]]. Герой `H00A`.

**Кратко:** Shield Strike · Steel Armor · Call of Courage

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Shield Strike (A009) | урон + оглушение | 50, 0.5 с | 75, 1 с | 100, 1.5 с | 125, 2 с | 150, 2.5 с | КД 12 |
| Steel Armor (A008) | +броня героя, пассив | +5 | +7 | +9 | +12 | +15\* |  |
| Call of Courage (A00Q) | +броня союзникам на 7 с | +5 | +7 | +10 | +13\* | +16\* | КД 15, мана 30/40/50/60\*/70\* |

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
