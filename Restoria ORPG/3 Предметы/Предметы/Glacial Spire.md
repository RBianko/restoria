---
type: "equipment"
rawcode: "I03B"
level: 35
slot: "Weapons"
stats:
  - "+8% Spell Power"
  - "+10 Intelligence"
  - "+75 Mana"
vp: 150.0
gold: 2500
recipe:
  - "[[Glacial Spire Recipe]]"
  - "[[Starweave Scepter]]"
  - "[[Frost Shard]]"
  - "[[Improved wood]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Glacial Spire (35th level)** `I03B`

```
Weapons
[Stats]
+8% Spell Power
+10 Intelligence
+75 Mana
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Glacial Spire Recipe]] | 1 |
| [[Starweave Scepter]] | 1 |
| [[Frost Shard]] | 8 |
| [[Improved wood]] | 2 |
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

