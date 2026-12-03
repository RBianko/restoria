---
type: "equipment"
rawcode: "I591"
level: 30
slot: "Neck"
set: "[[Exile's Set]]"
stats:
  - "+5% Spell Power"
  - "+10 Intelligence"
  - "+100 Mana"
vp: 130.0
gold: 2200
recipe:
  - "[[Exile's Prayer Beads Recipe]]"
  - "[[Cospar's Seal]]"
  - "[[Cloth]]"
status: "in_map"
---

%% generated:start %%
**Exile's Prayer Beads (30th level)** `I591`

```
Neck
[Stats]
+5% Spell Power
+10 Intelligence
+100 Mana
Set: Exile's
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Exile's Prayer Beads Recipe]] | 1 |
| [[Cospar's Seal]] | 1 |
| [[Cloth]] | 3 |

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

