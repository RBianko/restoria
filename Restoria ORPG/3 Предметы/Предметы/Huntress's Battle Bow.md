---
type: "equipment"
rawcode: "I01Q"
level: 20
slot: "Left Hand"
set: "[[Huntress Set]]"
stats:
  - "+20 Damage"
  - "+6 Agility"
vp: 84.0
recipe:
  - "[[Treated Wood]]"
  - "[[Reinforcement Stone]]"
  - "[[Huntress's Battle Bow Recipe]]"
  - "[[Wooden Bow]]"
status: "in_map"
---

%% generated:start %%
**Huntress's Battle Bow (20th level)** `I01Q`

```
Left Hand
[Stats]
+20 Damage
+6 Agility
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Treated Wood]] | 5 |
| [[Reinforcement Stone]] | 2 |
| [[Huntress's Battle Bow Recipe]] | 1 |
| [[Wooden Bow]] | 1 |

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

