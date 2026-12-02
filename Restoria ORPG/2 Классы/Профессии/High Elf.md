---
type: profession
race: "High Elf"
tier: 0
hero: "H00K"
status: in game
doc_status: "Работает в игре"
obtain: "старт игры"
---

# High Elf

High Elf, базовый герой расы. Герой `H00K`.

**Кратко:** 1 нюк (ИНТ) · 2 хил (ИНТ)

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
