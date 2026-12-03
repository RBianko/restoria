---
type: "equipment"
rawcode: "I588"
level: 30
slot: "Left Hand"
set: "[[Roadwarden Set]]"
stats:
  - "+5 Armor"
  - "+150 Health"
  - "+3 Strength"
vp: 132.0
gold: 2200
status: "in_map"
---

%% generated:start %%
**Roadwarden Bulwark (30th level)** `I588`

```
Left Hand
[Stats]
+5 Armor
+150 Health
+3 Strength
Set: Roadwarden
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

