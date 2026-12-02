---
type: "equipment"
rawcode: "I501"
level: 45
slot: "Two-Handed"
stats:
  - "+60 Attack"
  - "+20 Strength"
  - "+8% attack speed"
vp: 340.0
gold: 5600
recipe:
  - "[[Ossuary Greataxe Recipe]]"
  - "[[Glacierbreaker Maul]]"
  - "[[Grave Dust]]"
  - "[[Hardened steel]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Ossuary Greataxe (45th level)** `I501`

```
Two-Handed
[Stats]
+60 Attack
+20 Strength
+8% attack speed
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Ossuary Greataxe Recipe]] | 1 |
| [[Glacierbreaker Maul]] | 1 |
| [[Grave Dust]] | 14 |
| [[Hardened steel]] | 4 |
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

