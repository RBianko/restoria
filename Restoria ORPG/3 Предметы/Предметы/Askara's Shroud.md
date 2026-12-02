---
type: "equipment"
rawcode: "I03Q"
level: 40
slot: "Breast"
set: "[[Askara's Set]]"
stats:
  - "+12 Intelligence"
  - "+200 Mana"
  - "+150 Health"
vp: 173.0
gold: 3000
status: "in_map"
---

%% generated:start %%
**Askara's Shroud (40th level)** `I03Q`

```
Breast
[Stats]
+12 Intelligence
+200 Mana
+150 Health
Set: Askara's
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

