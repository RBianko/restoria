---
type: "equipment"
rawcode: "I511"
level: 50
slot: "Breast"
set: "[[Gravewatch Bulwark Set]]"
stats:
  - "+6 Armor"
  - "+300 Health"
  - "+5 Health Regeneration"
vp: 205.0
gold: 3500
recipe:
  - "[[Bulwark Plate Recipe]]"
  - "[[Rotted Heartwood]]"
  - "[[Grave Dust]]"
  - "[[Hardened Steel]]"
status: "in_map"
---

%% generated:start %%
**Bulwark Plate (50th level)** `I511`

```
Breast
[Stats]
+6 Armor
+300 Health
+5 Health Regeneration
Set: Gravewatch Bulwark
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Bulwark Plate Recipe]] | 1 |
| [[Rotted Heartwood]] | 1 |
| [[Grave Dust]] | 14 |
| [[Hardened Steel]] | 4 |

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

