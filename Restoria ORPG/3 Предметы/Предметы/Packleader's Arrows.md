---
type: "equipment"
rawcode: "I03U"
level: 40
slot: "Right hand"
set: "[[Packleader's Set]]"
stats:
  - "+25 Damage"
  - "+8 Agility"
  - "+6% Attack Speed"
vp: 167.0
gold: 3000
recipe:
  - "[[Packleader's Arrows Recipe]]"
  - "[[Frost Shard]]"
  - "[[Improved wood]]"
  - "[[Quality Leather]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Packleader's Arrows (40th level)** `I03U`

```
Right hand
[Stats]
+25 Damage
+8 Agility
+6% Attack Speed
Set: Packleader's
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Packleader's Arrows Recipe]] | 1 |
| [[Frost Shard]] | 10 |
| [[Improved wood]] | 2 |
| [[Quality Leather]] | 2 |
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

