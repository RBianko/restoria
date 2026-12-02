---
type: profession
race: "Elf"
tier: 0
hero: "H002"
status: in game
doc_status: "Работает в игре"
obtain: "старт игры"
---

# Elf

Elf, базовый герой расы. Герой `H002`.

**Кратко:** 1 физ нюк (INT) · 2 маг нюк (STAT)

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
