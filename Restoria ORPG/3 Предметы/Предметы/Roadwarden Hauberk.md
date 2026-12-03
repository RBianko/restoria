---
type: "equipment"
rawcode: "I58D"
level: 30
slot: "Breast"
set: "[[Roadwarden Set]]"
stats:
  - "+4 Armor"
  - "+200 Health"
  - "+2 Health Regeneration"
vp: 130.0
gold: 2200
status: "in_map"
---

%% generated:start %%
**Roadwarden Hauberk (30th level)** `I58D`

```
Breast
[Stats]
+4 Armor
+200 Health
+2 Health Regeneration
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

