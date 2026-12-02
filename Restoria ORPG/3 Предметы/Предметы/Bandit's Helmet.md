---
type: "equipment"
rawcode: "I027"
level: 20
slot: "Head"
set: "[[Bandit Set]]"
stats:
  - "+8 Strength"
  - "+3 Agility"
  - "+150 Health"
vp: 89.0
recipe:
  - "[[Bandit Helmet Recipe]]"
  - "[[Leather]]"
  - "[[Cloth]]"
  - "[[The Reinforcement Stone]]"
  - "[[Warrior helmet]]"
  - "[[Steel]]"
status: "in_map"
---

%% generated:start %%
**Bandit's Helmet (20th level)** `I027`

```
Head
[Stats]
+8 Strength
+3 Agility
+150 Health
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Bandit Helmet Recipe]] | 1 |
| [[Leather]] | 4 |
| [[Cloth]] | 2 |
| [[The Reinforcement Stone]] | 2 |
| [[Warrior helmet]] | 1 |
| [[Steel]] | 2 |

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

