---
type: "equipment"
rawcode: "I021"
level: 20
slot: "Left Hand"
set: "[[Warlord Set]]"
stats:
  - "+4 Armor"
  - "+3 Strength"
  - "+50 Health"
vp: 87.0
gold: 550
recipe:
  - "[[Warlord's Shield Recipe]]"
  - "[[Steel]]"
  - "[[Treated wood]]"
  - "[[The Reinforcement Stone]]"
  - "[[Wooden Shield]]"
status: "in_map"
---

%% generated:start %%
**Warlord's Shield (20th level)** `I021`

```
Left Hand
[Stats]
+4 Armor
+3 Strength
+50 Health
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Warlord's Shield Recipe]] | 1 |
| [[Steel]] | 3 |
| [[Treated wood]] | 3 |
| [[The Reinforcement Stone]] | 1 |
| [[Wooden Shield]] | 1 |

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

