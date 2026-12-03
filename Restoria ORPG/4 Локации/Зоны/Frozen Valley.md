---
type: zone
levels: "35–45"
status: implemented
---
# Frozen Valley

Ледяная долина с городом [[Город Frozen Valley]]. Мобы растут по глубине: Cold Ghost и The Fallen Guardian у города, Frost Wraith и Frostbound Guardian ближе к [[Balar]]. Три босса: [[Askara]], [[Cronk]], [[Balar]]. {author="Claude" date="2026-12-03"~~Все квесты 15–19 даёт Dark Wizard у телепорта города. Телепорт из [[Middlestone]]: «Frozen Valley (35-45 level)».~>Квесты на боссов цепочкой даёт Dark Wizard у телепорта города, квесты на мобов — Spirit Warden и Watch Keeper. Телепорт из [[Middlestone]]: «Town: Icy Hills», открывается квестом The Frozen Road. Из города есть телепорт «Frozen Fields (40th level)» на юг долины.~~}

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
