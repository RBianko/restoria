---
type: "equipment"
rawcode: "I03S"
level: 40
slot: "Neck"
set: "[[Askara's Set]]"
stats:
  - "+6% Spell Power"
  - "+10 Intelligence"
  - "+100 Mana"
  - "+2 Mana Regeneration"
vp: 170.0
gold: 3000
recipe:
  - "[[Askara's Pendant Recipe]]"
  - "[[Askara's Silent Veil]]"
  - "[[Frost Shard]]"
  - "[[Cloth]]"
  - "[[Hardened steel]]"
status: "in_map"
---

%% generated:start %%
**Askara's Pendant (40th level)** `I03S`

```
Neck
[Stats]
+6% Spell Power
+10 Intelligence
+100 Mana
+2 Mana Regeneration
Set: Askara's
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Askara's Pendant Recipe]] | 1 |
| [[Askara's Silent Veil]] | 1 |
| [[Frost Shard]] | 8 |
| [[Cloth]] | 4 |
| [[Hardened steel]] | 2 |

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

