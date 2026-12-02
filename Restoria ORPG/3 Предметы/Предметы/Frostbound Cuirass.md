---
type: "equipment"
rawcode: "I03O"
level: 40
slot: "Breast"
set: "[[Frostbound Set]]"
stats:
  - "+5 Armor"
  - "+250 Health"
  - "+4 Health Regeneration"
vp: 170.0
gold: 3000
recipe:
  - "[[Frostbound Cuirass Recipe]]"
  - "[[Balar's Frozen Heart]]"
  - "[[Frost Shard]]"
  - "[[Hardened Steel]]"
status: "in_map"
---

%% generated:start %%
**Frostbound Cuirass (40th level)** `I03O`

```
Breast
[Stats]
+5 Armor
+250 Health
+4 Health Regeneration
Set: Frostbound
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Frostbound Cuirass Recipe]] | 1 |
| [[Balar's Frozen Heart]] | 1 |
| [[Frost Shard]] | 10 |
| [[Hardened Steel]] | 3 |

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

