---
type: "equipment"
rawcode: "I512"
level: 50
slot: "Belt"
set: "[[Gravewatch Bulwark Set]]"
stats:
  - "+15 Strength"
  - "+350 Health"
  - "+3 Armor"
vp: 210.0
gold: 3500
status: "in_map"
---

%% generated:start %%
**Bulwark Girdle (50th level)** `I512`

```
Belt
[Stats]
+15 Strength
+350 Health
+3 Armor
Set: Gravewatch Bulwark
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

