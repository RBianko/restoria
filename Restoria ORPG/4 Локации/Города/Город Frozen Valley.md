---
type: town
---
# Город Frozen Valley

Город в [[Frozen Valley]] (rect `Rect_083`). У телепорта стоит Dark Wizard — даёт квесты 15–19 и первый квест [[The Deadly Way]]. Телепорт: [[Middlestone]], [[The Deadly Way]].

## Магазины

```base
filters:
  and:
    - file.inFolder("3 Предметы/Магазины")
    - file.hasLink(this.file)
views:
  - type: table
    name: Магазины
    order:
      - file.name
```
