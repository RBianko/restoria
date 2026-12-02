---
type: "equipment"
rawcode: "I504"
level: 45
slot: "Weapons"
stats:
  - "+9% Spell Power"
  - "+12 Intelligence"
  - "+125 Mana"
vp: 188.0
gold: 3200
recipe:
  - "[[Rotwood Staff Recipe]]"
  - "[[Starweave Scepter]]"
  - "[[Grave Dust]]"
  - "[[Improved wood]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Rotwood Staff (45th level)** `I504`

```
Weapons
[Stats]
+9% Spell Power
+12 Intelligence
+125 Mana
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Rotwood Staff Recipe]] | 1 |
| [[Starweave Scepter]] | 1 |
| [[Grave Dust]] | 12 |
| [[Improved wood]] | 3 |
| [[The Reinforcement Stone]] | 1 |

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

