---
type: town
---
# Gravewatch

Аванпост в [[The Deadly Way]]: Warden Halvar и Sister Maelin (квесты 20–22), Gravewatch Quartermaster и Spellbooks Vendor. Герои, умершие в зоне, воскресают здесь. Телепорт: [[Middlestone]], [[Frozen Valley]].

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
