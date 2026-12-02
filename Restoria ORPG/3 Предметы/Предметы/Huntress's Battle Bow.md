---
type: "equipment"
rawcode: "I01Q"
level: 20
slot: "Left Hand"
set: "[[Huntress Set]]"
stats:
  - "+20 Attack"
  - "+6 Agility"
vp: 84.0
recipe:
  - "[[Treated wood]]"
  - "[[The Reinforcement Stone]]"
  - "[[Huntress Battle Bow Recipe]]"
  - "[[Wooden bow]]"
status: "in_map"
---

%% generated:start %%
**Huntress's Battle Bow (20th level)** `I01Q`

```
Left Hand
[Stats]
+20 Attack
+6 Agility
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Treated wood]] | 5 |
| [[The Reinforcement Stone]] | 2 |
| [[Huntress Battle Bow Recipe]] | 1 |
| [[Wooden bow]] | 1 |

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

