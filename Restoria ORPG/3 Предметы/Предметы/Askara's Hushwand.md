---
type: "equipment"
rawcode: "I03R"
level: 40
slot: "Weapons"
set: "[[Askara's Set]]"
stats:
  - "+10% Spell Power"
  - "+10 Intelligence"
  - "+2 Mana Regeneration"
vp: 170.0
gold: 3000
recipe:
  - "[[Askara's Hushwand Recipe]]"
  - "[[Frost Shard]]"
  - "[[Improved wood]]"
  - "[[Cloth]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Askara's Hushwand (40th level)** `I03R`

```
Weapons
[Stats]
+10% Spell Power
+10 Intelligence
+2 Mana Regeneration
Set: Askara's
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Askara's Hushwand Recipe]] | 1 |
| [[Frost Shard]] | 10 |
| [[Improved wood]] | 2 |
| [[Cloth]] | 3 |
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

