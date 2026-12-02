---
type: "equipment"
rawcode: "I03E"
level: 35
slot: "Ring"
stats:
  - "+8 All Stats"
  - "+150 Health"
  - "+5 Health Regeneration"
vp: 150.0
gold: 2500
recipe:
  - "[[Signet of the Frozen Heart Recipe]]"
  - "[[Frost Shard]]"
  - "[[Hardened steel]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Signet of the Frozen Heart (35th level)** `I03E`

```
Ring
[Stats]
+8 All Stats
+150 Health
+5 Health Regeneration
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Signet of the Frozen Heart Recipe]] | 1 |
| [[Frost Shard]] | 10 |
| [[Hardened steel]] | 2 |
| [[The Reinforcement Stone]] | 2 |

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

