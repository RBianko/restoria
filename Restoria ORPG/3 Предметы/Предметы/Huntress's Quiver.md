---
type: "equipment"
rawcode: "I024"
level: 15
slot: "Spine"
set: "[[Huntress Set]]"
stats:
  - "+5 Agility"
  - "+3 All Stats"
  - "+50 Health"
vp: 65.0
gold: 225
recipe:
  - "[[Huntress's Quiver Recipe]]"
  - "[[Leather]]"
  - "[[Thread]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Huntress's Quiver (15th level)** `I024`

```
Spine
[Stats]
+5 Agility
+3 All Stats
+50 Health
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Huntress's Quiver Recipe]] | 1 |
| [[Leather]] | 4 |
| [[Thread]] | 3 |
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

