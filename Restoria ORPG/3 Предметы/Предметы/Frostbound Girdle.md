---
type: "equipment"
rawcode: "I03P"
level: 40
slot: "Belt"
set: "[[Frostbound Set]]"
stats:
  - "+12 Strength"
  - "+300 Health"
  - "+2 Armor"
vp: 168.0
gold: 3000
status: "in_map"
---

%% generated:start %%
**Frostbound Girdle (40th level)** `I03P`

```
Belt
[Stats]
+12 Strength
+300 Health
+2 Armor
Set: Frostbound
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

