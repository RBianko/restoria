---
type: "equipment"
rawcode: "I02I"
level: 15
slot: "Weapons"
stats:
  - "+15 damage"
  - "+5 Strength"
  - "+3 Intelligence"
vp: 77.0
gold: 625
status: "in_map"
---

%% generated:start %%
**Sword of the Wise Knight (15th level)** `I02I`

```
Weapons
[Stats]
+15 damage
+5 Strength
+3 Intelligence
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

