---
type: town
---
# Middlestone

Город-хаб второго яруса. Телепорт «Middlestone»: [[Bandit Camps]], [[The Great Forest]], [[Frozen Valley]], [[The Deadly Way]].

Черновик: новый магазин предметов 25–35 ур. Outfitter Bram (см. «3 Предметы/Магазины»).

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
