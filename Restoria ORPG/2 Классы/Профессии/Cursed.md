---
type: profession
race: "High Elf"
tier: 1
parent: "[[High Elf]]"
hero: "H00L"
status: in game
doc_status: "В работе"
obtain: "10 ур., книга I00Y, ментор Ker'Sul (h01R)"
---

# Cursed

High Elf, 1 тир, из [[High Elf]]. Герой `H00L`.

**Кратко:** Death Scream · Scream of Terror · Obsession

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Death Scream (A01C) | урон всем врагам вокруг | 100 | 125 | 150 | 175 | 200 | КД 10 |
| Scream of Terror (A019) | −атака врагов на 3 с | −10% | −15% | −20% | −25% | −30%\* | КД 10, мана 10…25, 30\* |
| Obsession (A01A) | немота (не может кастовать) | 2 с | 2.5 с | 3 с | 3.5 с\* | 4 с\* | КД 12, мана 10/15/20/25\*/30\* |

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
