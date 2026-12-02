---
type: profession
race: "High Elf"
tier: 1
parent: "[[High Elf]]"
hero: "H00I"
status: in game
doc_status: "В работе"
obtain: "10 ур., книга I00U, ментор Archery (h02H)"
---

# Archer

High Elf, 1 тир, из [[High Elf]]. Герой `H00I`.

**Кратко:** Arrow Fan · Archery · Spiked Net

## Скиллы

| Скилл             | Что делает                 | Ур. 1  | Ур. 2  | Ур. 3  | Ур. 4  | Ур. 5  | КД / мана / прочее             |
| ----------------- | -------------------------- | ------ | ------ | ------ | ------ | ------ | ------------------------------ |
| Arrow Fan (A01N)  | стрелы × урон              | 3 × 30 | 4 × 35 | 5 × 40 | 6 × 45 | 7 × 50 | КД 7/7/7/7/6                   |
| Archery (A01L)    | +урон атаки, пассив        | +20%   | +25%   | +30%   | +35%   | +40%\* |                                |
| Spiked Net (A01F) | сеть 1.5 с, урон в секунду | 50     | 75     | 100    | 125\*  | 150\*  | КД 15, мана 15/20/25/30\*/35\* |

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
