---
type: profession
race: "Orc"
tier: 1
parent: "[[Orc]]"
hero: "H00F"
status: in game
doc_status: "Работает в игре"
obtain: "10 ур., книга I002, ментор Spirits (h007)"
---

# Shaman

Orc, 1 тир, из [[Orc]]. Герой `H00F`.

**Кратко:** Lightning Strike · Combat Balance · Inspiration

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Lightning Strike (A00T) | маг. урон от INT | 1×INT+100 | 1.5×INT+150 | 2×INT+200 | 2.5×INT+250\* | 3×INT+300\* | КД 7, мана 20/25/30/35\*/40\* |
| Combat Balance (A01R) | реген HP союзному герою 10 с | 10/с | 15/с | 20/с | 25/с\* | 30/с\* | КД 15, мана 20/25/30/35\*/40\* |
| Inspiration (A017) | +урон цели на 30 с | +25% | +30% | +35% | +40%\* | +45%\* | КД 8, мана 15/20/25/30\*/35\* |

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
