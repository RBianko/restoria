---
type: "equipment"
rawcode: "I01L"
level: 10
slot: "Shoes"
stats:
  - "+5 Damage"
  - "+3 Armor"
  - "+8 Agility"
vp: 92.0
gold: 455
recipe:
  - "[[Thread]]"
  - "[[Cloth]]"
  - "[[Leather]]"
  - "[[Broken Boots]]"
  - "[[Robber's Boots Recipe]]"
status: "in_map"
---

%% generated:start %%
**Robber's Boots (10th level)** `I01L`

```
Shoes
[Stats]
+5 Damage
+3 Armor
+8 Agility
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Thread]] | 1 |
| [[Cloth]] | 1 |
| [[Leather]] | 3 |
| [[Broken Boots]] | 1 |
| [[Robber's Boots Recipe]] | 1 |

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

