---
type: "equipment"
rawcode: "I03V"
level: 40
slot: "Gloves"
set: "[[Packleader's Set]]"
stats:
  - "+12 Agility"
  - "+8% Attack Speed"
  - "+150 Health"
vp: 173.0
gold: 3000
recipe:
  - "[[Packleader's Grips Recipe]]"
  - "[[Cronk's Fang]]"
  - "[[Frost Shard]]"
  - "[[Quality Leather]]"
status: "in_map"
---

%% generated:start %%
**Packleader's Grips (40th level)** `I03V`

```
Gloves
[Stats]
+12 Agility
+8% Attack Speed
+150 Health
Set: Packleader's
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Packleader's Grips Recipe]] | 1 |
| [[Cronk's Fang]] | 2 |
| [[Frost Shard]] | 8 |
| [[Quality Leather]] | 3 |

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

