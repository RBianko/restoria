---
type: town
---
# The Great Forest

Стартовый город. Телепорт «Great Forest»: [[Wolf Forest]], [[Deep Forest]], [[Poisonous Lands]], [[Magic Grove]], [[Middlestone]].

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
