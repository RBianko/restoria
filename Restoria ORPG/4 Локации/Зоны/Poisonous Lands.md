---
type: zone
levels: "10–15"
status: implemented
---
# Poisonous Lands

Земли пауков. Босс [[Amatista]] живёт в отдельной арене: вход через портал у круга, после её смерти круг краснеет и портал закрыт до респауна. Квест 7 даёт King, квест 8 (повтор) — Priestess. Телепорт из [[The Great Forest]]: «Poisonous Lands (15th level)».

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
