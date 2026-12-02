---
type: "equipment"
rawcode: "I028"
level: 20
slot: "Weapons"
set: "[[Bandit Set]]"
stats:
  - "+20 Damage"
  - "+8 Strength"
vp: 92.0
gold: 625
recipe:
  - "[[Bandit's Axe Recipe]]"
  - "[[Sharpening Stone]]"
  - "[[Treated wood]]"
  - "[[The Reinforcement Stone]]"
  - "[[Simple axe]]"
  - "[[Steel]]"
status: "in_map"
---

%% generated:start %%
**Bandit's axe (20th level)** `I028`

```
Weapons
[Stats]
+20 Damage
+8 Strength
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Bandit's Axe Recipe]] | 1 |
| [[Sharpening Stone]] | 3 |
| [[Treated wood]] | 1 |
| [[The Reinforcement Stone]] | 1 |
| [[Simple axe]] | 1 |
| [[Steel]] | 3 |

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
%% generated:end %%

## Заметки

