---
type: "equipment"
rawcode: "I520"
level: 55
slot: "Left Hand"
stats:
  - "+10% Heal Power"
  - "+15 Intelligence"
  - "+250 Health"
effects:
  - "[Living Sap] Your scripted heals also restore 25% of the healed amount over 5 sec."
vp: 235.0
gold: 5000
unique: true
status: "in_map"
---

%% generated:start %%
**Heartwood of Grif (55th level)** `I520`

```
Left Hand
Unique
[Stats]
+10% Heal Power
+15 Intelligence
+250 Health
[Living Sap] Your scripted heals also restore 25% of the healed amount over 5 sec.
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

