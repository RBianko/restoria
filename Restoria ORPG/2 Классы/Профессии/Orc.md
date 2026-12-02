---
type: profession
race: "Orc"
tier: 0
hero: "H004"
status: in game
doc_status: "Работает в игре"
obtain: "старт игры"
---

# Orc

Orc, базовый герой расы. Герой `H004`.

**Кратко:** 1 баф (+АС) · 2 дебаф (-армор)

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
