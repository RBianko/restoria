---
type: "equipment"
rawcode: "I03D"
level: 35
slot: "Shoes"
stats:
  - "+10 Movement Speed"
  - "+5 Agility"
  - "+100 Health"
vp: 150.0
gold: 2500
recipe:
  - "[[Hoarfrost Treads Recipe]]"
  - "[[Windstrider Boots]]"
  - "[[Frost Shard]]"
  - "[[Quality Leather]]"
  - "[[The Reinforcement Stone]]"
status: "in_map"
---

%% generated:start %%
**Hoarfrost Treads (35th level)** `I03D`

```
Shoes
[Stats]
+10 Movement Speed
+5 Agility
+100 Health
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Hoarfrost Treads Recipe]] | 1 |
| [[Windstrider Boots]] | 1 |
| [[Frost Shard]] | 8 |
| [[Quality Leather]] | 2 |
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

