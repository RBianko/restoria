---
type: zone
levels: "45–55"
status: implemented
---
# The Deadly Way

Земли нежити, город [[Gravewatch]]. Мобы: Bonewalker (после смерти оставляет Bone Pile, который поднимается Risen Bonewalker), Plague Ghoul, Necrotic Acolyte (лечит нежить), Wailing Banshee, Plague Abomination. Босс — [[Grif]], павшее Древо Вечности. Квест 20a выдаёт Dark Wizard во Frozen Valley, остальные — Warden Halvar и Sister Maelin в Gravewatch.

По дизайну (`ai_docs/design/location_45.md`) зона — остров к югу от Frozen Valley, но владелец переставил мобов и Grif к северу от Bandit Camps (Grif стоит в (−15 195, 2 916)). Где зона на самом деле — сверить с картой.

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
