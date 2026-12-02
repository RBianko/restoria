---
type: "equipment"
rawcode: "I518"
level: 50
slot: "Shoes"
set: "[[Ghoulhide Set]]"
stats:
  - "+10 Movement Speed"
  - "+15 Agility"
  - "+150 Health"
vp: 205.0
gold: 3500
status: "in_map"
---

%% generated:start %%
**Ghoulhide Boots (50th level)** `I518`

```
Shoes
[Stats]
+10 Movement Speed
+15 Agility
+150 Health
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

