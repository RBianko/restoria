---
type: "equipment"
rawcode: "I02M"
level: 20
slot: "Breast"
set: "[[Sage Set]]"
stats:
  - "+100 Health"
  - "+100 Mana"
  - "+2% Spell Power"
vp: 90.0
gold: 820
recipe:
  - "[[Cloak of the Sage Recipe]]"
  - "[[Thread]]"
  - "[[Cloth]]"
  - "[[Reinforcement Stone]]"
  - "[[Apprentice Shirt]]"
status: "in_map"
---

%% generated:start %%
**Cloak of the Sage (20th level)** `I02M`

```
Breast
[Stats]
+100 Health
+100 Mana
+2% Spell Power
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Cloak of the Sage Recipe]] | 1 |
| [[Thread]] | 5 |
| [[Cloth]] | 5 |
| [[Reinforcement Stone]] | 2 |
| [[Apprentice Shirt]] | 1 |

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

