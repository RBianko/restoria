---
type: "equipment"
rawcode: "I026"
level: 15
slot: "Gloves"
set: "[[Bandit Set]]"
stats:
  - "+5 Agility"
  - "+5% attack speed"
vp: 70.0
gold: 350
recipe:
  - "[[Bandit Gloves Recipe]]"
  - "[[Leather]]"
  - "[[Thread]]"
  - "[[The Reinforcement Stone]]"
  - "[[Rookie gloves]]"
status: "in_map"
---

%% generated:start %%
**Bandit's Gloves (15th level)** `I026`

```
Gloves
[Stats]
+5 Agility
+5% attack speed
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Bandit Gloves Recipe]] | 1 |
| [[Leather]] | 3 |
| [[Thread]] | 2 |
| [[The Reinforcement Stone]] | 1 |
| [[Rookie gloves]] | 1 |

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

