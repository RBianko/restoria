---
type: "equipment"
rawcode: "I03N"
level: 40
slot: "Left Hand"
set: "[[Frostbound Set]]"
stats:
  - "+6 Armor"
  - "+200 Health"
  - "+5 Strength"
vp: 170.0
gold: 3000
recipe:
  - "[[Frostbound Aegis Recipe]]"
  - "[[Frost Shard]]"
  - "[[Hardened steel]]"
  - "[[Improved wood]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Frostbound Aegis (40th level)** `I03N`

```
Left Hand
[Stats]
+6 Armor
+200 Health
+5 Strength
Set: Frostbound
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Frostbound Aegis Recipe]] | 1 |
| [[Frost Shard]] | 10 |
| [[Hardened steel]] | 3 |
| [[Improved wood]] | 1 |
| [[The Reinforcement Stone]] | 1 |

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

