---
type: "equipment"
rawcode: "I506"
level: 45
slot: "Shoes"
stats:
  - "+10 Movement Speed"
  - "+10 Intelligence"
  - "+150 Mana"
vp: 200.0
gold: 3200
recipe:
  - "[[Shroudstep Boots Recipe]]"
  - "[[Windstrider Boots]]"
  - "[[Grave Dust]]"
  - "[[Quality Leather]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Shroudstep Boots (45th level)** `I506`

```
Shoes
[Stats]
+10 Movement Speed
+10 Intelligence
+150 Mana
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Shroudstep Boots Recipe]] | 1 |
| [[Windstrider Boots]] | 1 |
| [[Grave Dust]] | 12 |
| [[Quality Leather]] | 3 |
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

