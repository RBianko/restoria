---
type: "equipment"
rawcode: "I032"
level: 25
slot: "Neck"
stats:
  - "+8 Intelligence"
  - "+75 Mana"
  - "+1 Mana Regeneration"
  - "+100 Health"
vp: 107.0
gold: 1650
status: "in_map"
---

%% generated:start %%
**Dawnlight Chalice (25th level)** `I032`

```
Neck
[Stats]
+8 Intelligence
+75 Mana
+1 Mana Regeneration
+100 Health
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

