---
type: "equipment"
rawcode: "I01O"
level: 10
slot: "Gloves"
stats:
  - "+5 All Stats"
vp: 50.0
gold: 350
recipe:
  - "[[Elixir Mp]]"
  - "[[Cloth]]"
  - "[[Rookie gloves]]"
  - "[[Gloves of Clarity Recipe]]"
  - "[[Thread]]"
status: "in_map"
---

%% generated:start %%
**Gloves of Clarity (10th level)** `I01O`

```
Gloves
[Stats]
+5 All Stats
Restores 25 Mana
Cooldown: 60 sec.
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Elixir Mp]] | 5 |
| [[Cloth]] | 2 |
| [[Rookie gloves]] | 1 |
| [[Gloves of Clarity Recipe]] | 1 |
| [[Thread]] | 1 |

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

