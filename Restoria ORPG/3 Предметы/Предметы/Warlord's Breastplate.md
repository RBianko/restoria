---
type: "equipment"
rawcode: "I02B"
level: 20
slot: "Breast"
set: "[[Warlord Set]]"
stats:
  - "+4 Armor"
  - "+100 Health"
vp: 90.0
gold: 820
recipe:
  - "[[Warlord's Breastplate Recipe]]"
  - "[[Steel]]"
  - "[[Cloth]]"
  - "[[Reinforcement Stone]]"
  - "[[Sharpening Stone]]"
status: "in_map"
---

%% generated:start %%
**Warlord's Breastplate (20th level)** `I02B`

```
Breast
[Stats]
+4 Armor
+100 Health
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Warlord's Breastplate Recipe]] | 1 |
| [[Steel]] | 5 |
| [[Cloth]] | 2 |
| [[Reinforcement Stone]] | 2 |
| [[Sharpening Stone]] | 2 |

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

