---
type: "equipment"
rawcode: "I515"
level: 50
slot: "Neck"
set: "[[Mourning Weave Set]]"
stats:
  - "+8% Spell Power"
  - "+5% Heal Power"
  - "+2 Mana Regeneration"
  - "+10 Intelligence"
vp: 200.0
gold: 3500
recipe:
  - "[[Mourning Sigil Recipe]]"
  - "[[Ectoplasm]]"
  - "[[Grave Dust]]"
  - "[[Cloth]]"
  - "[[Improved wood]]"
status: "in_map"
---

%% generated:start %%
**Mourning Sigil (50th level)** `I515`

```
Neck
[Stats]
+8% Spell Power
+5% Heal Power
+2 Mana Regeneration
+10 Intelligence
Set: Mourning Weave
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Mourning Sigil Recipe]] | 1 |
| [[Ectoplasm]] | 4 |
| [[Grave Dust]] | 12 |
| [[Cloth]] | 5 |
| [[Improved wood]] | 2 |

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

