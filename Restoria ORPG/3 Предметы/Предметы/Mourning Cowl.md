---
type: "equipment"
rawcode: "I513"
level: 50
slot: "Head"
set: "[[Mourning Weave Set]]"
stats:
  - "+14 Intelligence"
  - "+250 Mana"
  - "+5% Spell Power"
vp: 206.0
gold: 3500
recipe:
  - "[[Mourning Cowl Recipe]]"
  - "[[Grave Dust]]"
  - "[[Cloth]]"
  - "[[Improved wood]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Mourning Cowl (50th level)** `I513`

```
Head
[Stats]
+14 Intelligence
+250 Mana
+5% Spell Power
Set: Mourning Weave
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Mourning Cowl Recipe]] | 1 |
| [[Grave Dust]] | 12 |
| [[Cloth]] | 4 |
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

