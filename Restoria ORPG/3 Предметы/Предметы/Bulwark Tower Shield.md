---
type: "equipment"
rawcode: "I510"
level: 50
slot: "Left Hand"
set: "[[Gravewatch Bulwark Set]]"
stats:
  - "+7 Armor"
  - "+250 Health"
  - "+7 Strength"
vp: 208.0
gold: 3500
recipe:
  - "[[Bulwark Tower Shield Recipe]]"
  - "[[Grave Dust]]"
  - "[[Hardened steel]]"
  - "[[Improved wood]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Bulwark Tower Shield (50th level)** `I510`

```
Left Hand
[Stats]
+7 Armor
+250 Health
+7 Strength
Set: Gravewatch Bulwark
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Bulwark Tower Shield Recipe]] | 1 |
| [[Grave Dust]] | 14 |
| [[Hardened steel]] | 4 |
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

