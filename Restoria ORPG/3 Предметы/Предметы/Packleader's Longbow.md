---
type: "equipment"
rawcode: "I03T"
level: 40
slot: "Left Hand"
set: "[[Packleader's Set]]"
stats:
  - "+30 Attack"
  - "+10 Agility"
  - "+4% attack speed"
vp: 170.0
gold: 3000
status: "in_map"
---

%% generated:start %%
**Packleader's Longbow (40th level)** `I03T`

```
Left Hand
[Stats]
+30 Attack
+10 Agility
+4% attack speed
Set: Packleader's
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

