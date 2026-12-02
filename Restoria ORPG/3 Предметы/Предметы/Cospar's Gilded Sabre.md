---
type: "equipment"
level: 35
slot: "Weapons"
stats:
  - "+30 Attack"
  - "+12 Strength"
  - "+3% attack speed"
effects:
  - "[Parry] 10% chance to avoid an attack."
vp: 168.0
unique: true
status: "draft"
---

Черновик Bandit Camps (2026-12-02), в карте ещё нет.

```
Weapons
Unique
+30 Attack
+12 Strength
+3% attack speed
[Parry] 10% chance to avoid an attack.
```

Уникальный, один на героя. Бюджет уникальных: 6·ур − 42 = 168 на 35 ур., окно 151–185. Parry — стоковое Evasion, без Lua; отсылка к Parry у Bandit Captain из D&D. STR-воин, которого нет в сетах.

### Откуда

```base
filters:
  and:
    - or:
        - file.inFolder("4 Локации/Мобы")
        - file.inFolder("4 Локации/Боссы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Падает с
    order:
      - file.name
      - level
```

```base
filters:
  and:
    - file.inFolder("3 Предметы/Магазины")
    - file.hasLink(this.file)
views:
  - type: table
    name: Продаётся
    order:
      - file.name
      - location
```

```base
filters:
  and:
    - file.inFolder("4 Локации/Квесты")
    - file.hasLink(this.file)
views:
  - type: table
    name: Награда за квест
    order:
      - file.name
      - location
```

```base
filters:
  and:
    - file.inFolder("3 Предметы/Предметы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Используется в рецептах
    order:
      - file.name
      - level
```

## Заметки
