---
type: "equipment"
rawcode: "I592"
level: 30
slot: "Shoes"
set: "[[Highwayman's Set]]"
stats:
  - "+5 Movement Speed"
  - "+10 Agility"
  - "+150 Health"
vp: 135.0
gold: 2200
recipe:
  - "[[Highwayman's Softsteps Recipe]]"
  - "[[Cospar's Seal]]"
  - "[[Leather]]"
status: "in_map"
---

%% generated:start %%
**Highwayman's Softsteps (30th level)** `I592`

```
Shoes
[Stats]
+5 Movement Speed
+10 Agility
+150 Health
Set: Highwayman's
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Highwayman's Softsteps Recipe]] | 1 |
| [[Cospar's Seal]] | 1 |
| [[Leather]] | 4 |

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

