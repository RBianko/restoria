---
type: profession
race: "Elf"
tier: 1
parent: "[[Elf]]"
hero: "H00H"
status: in game
doc_status: "В работе"
obtain: "10 ур., книга I00V, ментор Magical Arts (h006)"
---

# Mage

Elf, 1 тир, из [[Elf]]. Герой `H00H`.

**Кратко:** Fire Magic · Ice Magic · Regeneration of Magic

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Fire Magic (A01M) | урон за 3 с | 150 | 180 | 210 | 240 | 270 | КД 8 |
| Ice Magic (A01G) | урон + замедление 10% 1.5 с | 100 | 125 | 150 | 175 | 200 | КД 8 |
| Regeneration of Magic (A018) | +реген маны, пассив | +0.05/с | +0.1/с | +0.15/с | +0.2/с\* | +0.25/с\* | почти ноль — пересмотреть |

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
