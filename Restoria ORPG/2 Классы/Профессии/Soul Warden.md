---
type: profession
race: "Elf"
tier: 1
parent: "[[Elf]]"
hero: "H00D"
status: in game
doc_status: "В работе"
obtain: "10 ур., книга I00X, ментор Wrath (h01O)"
aliases:
  - "Battle Druid"
---

# Soul Warden

Elf, 1 тир, из [[Elf]]. Герой `H00D`.

В доке называлась **Battle Druid**; в карте переименована (герой `H00D`).

**Кратко:** Druid Armour · Battle Fury · Spirit of Struggle

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Druid Armour (A01B) | 25% шанс снизить удар, пассив | −7 | −9 | −11 | −13 | −15 |  |
| Battle Fury (A01D) | удар по земле: урон + оглушение 1 с | 100 | 125 | 150 | 175 | 200\* | КД 18, мана 10…25, 30\* |
| Spirit of Struggle (A01E) | +сила, пассив | +10 | +15 | +20 | +25\* | +30\* |  |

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
