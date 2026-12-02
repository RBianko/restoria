---
type: "equipment"
rawcode: "I516"
level: 50
slot: "Breast"
set: "[[Ghoulhide Set]]"
stats:
  - "+15 Agility"
  - "+250 HP"
  - "+7% attack speed"
vp: 205.0
gold: 3500
status: "in_map"
---

%% generated:start %%
**Ghoulhide Jerkin (50th level)** `I516`

```
Breast
[Stats]
+15 Agility
+250 HP
+7% attack speed
Set: Ghoulhide
```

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

