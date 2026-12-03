---
type: "equipment"
rawcode: "I58A"
level: 30
slot: "Left Hand"
set: "[[Exile's Set]]"
stats:
  - "+3% Spell Power"
  - "+3% Heal Power"
  - "+8 Intelligence"
  - "+100 Mana"
vp: 132.0
gold: 2200
status: "in_map"
---

%% generated:start %%
**Exile's Prayer Orb (30th level)** `I58A`

```
Left Hand
[Stats]
+3% Spell Power
+3% Heal Power
+8 Intelligence
+100 Mana
Set: Exile's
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

