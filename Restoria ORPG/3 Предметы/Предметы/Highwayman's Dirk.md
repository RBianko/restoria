---
type: "equipment"
rawcode: "I589"
level: 30
slot: "Weapons"
set: "[[Highwayman's Set]]"
stats:
  - "+20 Damage"
  - "+8 Agility"
  - "+4% Attack Speed"
vp: 132.0
gold: 2200
status: "in_map"
---

%% generated:start %%
**Highwayman's Dirk (30th level)** `I589`

```
Weapons
[Stats]
+20 Damage
+8 Agility
+4% Attack Speed
Set: Highwayman's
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

