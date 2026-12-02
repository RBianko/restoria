---
type: profession
race: "High Elf"
tier: 1
parent: "[[High Elf]]"
hero: "H00E"
status: in game
doc_status: "Работает в игре"
obtain: "10 ур., книга I00Z, ментор Prophecy Arts (h01K)"
aliases:
  - "Acolyte"
---

# Enchantress

High Elf, 1 тир, из [[High Elf]]. Герой `H00E`.

**Кратко:** Magic of Light · Stream of Light · Magical Gift

## Скиллы

| Скилл | Что делает | Ур. 1 | Ур. 2 | Ур. 3 | Ур. 4 | Ур. 5 | КД / мана / прочее |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Magic of Light (A016) | мгновенное лечение | 100 | 125 | 150 | 175 | 200 | КД 6/5/5/4/4 |
| Stream of Light (A01O) | лечит 3 союзников цепью, +20% каждому следующему | 100 | 125 | 150 | 175 | 200\* | КД 10, мана 40…55, 60\* |
| Magical Gift (A01P) | реген маны союзнику 5 с | +6/с | +8/с | +10/с | +12/с\* | +14/с\* | КД 20, мана 30/40/50/60\*/70\* |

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
