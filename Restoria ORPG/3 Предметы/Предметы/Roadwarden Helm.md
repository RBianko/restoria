---
type: "equipment"
rawcode: "I590"
level: 30
slot: "Head"
set: "[[Roadwarden Set]]"
stats:
  - "+10 Strength"
  - "+150 Health"
  - "+3 Armor"
vp: 130.0
gold: 2200
recipe:
  - "[[Roadwarden Helm Recipe]]"
  - "[[Cospar's Seal]]"
  - "[[Steel]]"
status: "in_map"
---

%% generated:start %%
**Roadwarden Helm (30th level)** `I590`

```
Head
[Stats]
+10 Strength
+150 Health
+3 Armor
Set: Roadwarden
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Roadwarden Helm Recipe]] | 1 |
| [[Cospar's Seal]] | 1 |
| [[Steel]] | 4 |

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

