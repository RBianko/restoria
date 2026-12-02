---
type: "equipment"
rawcode: "I514"
level: 50
slot: "Breast"
set: "[[Mourning Weave Set]]"
stats:
  - "+15 Intelligence"
  - "+200 Health"
  - "+9% Heal Power"
vp: 210.0
gold: 3500
status: "in_map"
---

%% generated:start %%
**Mourning Robe (50th level)** `I514`

```
Breast
[Stats]
+15 Intelligence
+200 Health
+9% Heal Power
Set: Mourning Weave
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

