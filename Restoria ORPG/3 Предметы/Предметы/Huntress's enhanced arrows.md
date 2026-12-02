---
type: "equipment"
rawcode: "I01R"
level: 20
slot: "Right hand"
set: "[[Huntress Set]]"
stats:
  - "+5 Damage"
  - "+3 Agility"
  - "+3 Intelligence"
  - "+5% Attack Speed"
vp: 89.0
gold: 225
recipe:
  - "[[Enhanced Huntress Arrows Recipe]]"
  - "[[Huntress Arrows]]"
  - "[[The Reinforcement Stone]]"
  - "[[Wood]]"
  - "[[Sharpening Stone]]"
status: "in_map"
---

%% generated:start %%
**Huntress's enhanced arrows (20th level)** `I01R`

```
Right hand
[Stats]
+5 Damage
+3 Agility
+3 Intelligence
+5% Attack Speed
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Enhanced Huntress Arrows Recipe]] | 1 |
| [[Huntress Arrows]] | 2 |
| [[The Reinforcement Stone]] | 1 |
| [[Wood]] | 6 |
| [[Sharpening Stone]] | 1 |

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

