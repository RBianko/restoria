---
type: profession
race: "Human"
tier: 0
hero: "H001"
status: in game
doc_status: "Работает в игре"
obtain: "старт игры"
---

# Human

Human, базовый герой расы. Герой `H001`.

**Кратко:** 1 нюк (STR) + стан · 2 пассив (+АРМ)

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
