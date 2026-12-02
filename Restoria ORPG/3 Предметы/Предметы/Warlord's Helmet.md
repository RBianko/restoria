---
type: "equipment"
rawcode: "I01E"
level: 15
slot: "Head"
set: "[[Warlord Set]]"
stats:
  - "+3 Armor"
  - "+3 Strength"
  - "+50 Health"
vp: 72.0
recipe:
  - "[[Steel]]"
  - "[[Cloth]]"
  - "[[Leather]]"
  - "[[Warrior helmet]]"
  - "[[Warlord's Helmet Recipe]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Warlord's Helmet (15th level)** `I01E`

```
Head
[Stats]
+3 Armor
+3 Strength
+50 Health
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Steel]] | 2 |
| [[Cloth]] | 1 |
| [[Leather]] | 1 |
| [[Warrior helmet]] | 1 |
| [[Warlord's Helmet Recipe]] | 1 |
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

