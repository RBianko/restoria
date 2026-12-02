---
type: zone
levels: "6–10"
status: implemented
---
# Deep Forest

Лес беорнов и их шаманов, вожак — [[Bernaoz]]. Квесты 4–6 даёт Eydirsgul (Nature's Guardian). Телепорт из [[The Great Forest]]: «Deep Forest (10th level)».

Рядом, у Восточных ворот, стоит [[Taro'zulag]] (12 ур.): его смерть открывает ворота, ключ I019 падает с него. Зона в коде не задана — уточнить, к какой локации он относится.

## Мобы

```base
properties:
  level:
    displayName: "Ур."
  hp:
    displayName: "HP"
  armor:
    displayName: "Броня"
  damage:
    displayName: "Урон"
  count:
    displayName: "Кол-во"
filters:
  and:
    - file.inFolder("4 Локации/Мобы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Мобы
    order:
      - file.name
      - level
      - hp
      - armor
      - damage
      - count
```

## Боссы

```base
properties:
  title:
    displayName: "Имя в игре"
  level:
    displayName: "Ур."
  hp:
    displayName: "HP (1 игрок)"
  respawn:
    displayName: "Респаун, с"
filters:
  and:
    - file.inFolder("4 Локации/Боссы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Боссы
    order:
      - file.name
      - title
      - level
      - hp
      - respawn
```

## Квесты

```base
properties:
  number:
    displayName: "№"
  giver:
    displayName: "Даёт"
  count:
    displayName: "Цель"
  gold:
    displayName: "Золото"
  xp:
    displayName: "Опыт"
  status:
    displayName: "Статус"
filters:
  and:
    - file.inFolder("4 Локации/Квесты")
    - file.hasLink(this.file)
views:
  - type: table
    name: Квесты
    order:
      - number
      - file.name
      - giver
      - count
      - gold
      - xp
      - status
```
