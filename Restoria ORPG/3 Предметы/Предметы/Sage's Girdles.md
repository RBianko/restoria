---
type: "equipment"
rawcode: "I02N"
level: 15
slot: "Shoes"
set: "[[Sage Set]]"
stats:
  - "+3 All Stats"
  - "+5 Intelligence"
  - "+50 Mana"
vp: 70.0
gold: 250
recipe:
  - "[[Sage's Girdles Recipe]]"
  - "[[Thread]]"
  - "[[Cloth]]"
  - "[[The Reinforcement Stone]]"
  - "[[Broken boots]]"
status: "in_map"
---

%% generated:start %%
**Sage's Girdles (15th level)** `I02N`

```
Shoes
[Stats]
+3 All Stats
+5 Intelligence
+50 Mana
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Sage's Girdles Recipe]] | 1 |
| [[Thread]] | 3 |
| [[Cloth]] | 4 |
| [[The Reinforcement Stone]] | 1 |
| [[Broken boots]] | 1 |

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

