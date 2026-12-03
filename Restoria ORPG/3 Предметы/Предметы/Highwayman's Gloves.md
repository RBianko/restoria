---
type: "equipment"
rawcode: "I58C"
level: 30
slot: "Gloves"
set: "[[Highwayman's Set]]"
stats:
  - "+10 Agility"
  - "+6% Attack Speed"
  - "+100 Health"
vp: 130.0
gold: 2200
status: "in_map"
---

%% generated:start %%
**Highwayman's Gloves (30th level)** `I58C`

```
Gloves
[Stats]
+10 Agility
+6% Attack Speed
+100 Health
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

