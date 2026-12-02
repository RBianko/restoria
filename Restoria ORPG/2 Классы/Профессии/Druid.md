---
type: profession
race: "Elf"
tier: 1
parent: "[[Elf]]"
hero: "H00G"
status: in game
doc_status: "В работе"
obtain: "10 ур., книга I00S, ментор Nature (h02F)"
---

# Druid

Elf, 1 тир, из [[Elf]]. Герой `H00G`.

**Кратко:** Regeneration · Storm Magic · Magic of the Forest

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Regeneration (A00R) | лечение за 7 с | 150 | 180 | 220 | 260 | 300\* | КД 15/15/14/12/10\*, мана 30/40/50/65/80\* |
| Storm Magic (A01H) | урон + оглушение | 150, 1 с | 200, 1 с | 250, 1.5 с | 300, 1.5 с | 350, 1.5 с | КД 7; оглушение по решению 2026-11-29 |
| Magic of the Forest (A00W) | урон в секунду 5 с | 20 | 30 | 40 | 50\* | 60\* | КД 15, мана 45/55/65/75\*/85\* |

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
