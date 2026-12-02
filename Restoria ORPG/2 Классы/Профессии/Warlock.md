---
type: profession
race: "Human"
tier: 1
parent: "[[Human]]"
hero: "H00J"
status: in game
doc_status: "Работает в игре"
obtain: "10 ур., книга I003, ментор Dark Arts (h02G)"
---

# Warlock

Human, 1 тир, из [[Human]]. Герой `H00J`.

**Кратко:** Curse · Magic of Darkness · Deception of Death

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Curse (A01I) | урон + замедление 3 с | 100, 30% | 125, 30% | 150, 30% | 175, 40% | 200, 40% | КД 7/7/7/7/6 |
| Magic of Darkness (A01J) | урон + оглушение 2 с | 100 | 150 | 200 | 250 | 300\* | КД 12, мана 25…40, 45\* |
| Deception of Death (A01K) | урон + лечение себя | 150 / +75 | 200 / +100 | 250 / +125 | 300\* / +150\* | 350\* / +175\* | КД 12, мана 40/55/70/85\*/100\* |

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
