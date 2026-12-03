---
type: "equipment"
rawcode: "I02O"
level: 20
slot: "Ring"
set: "[[Sage Set]]"
stats:
  - "+8 Intelligence"
  - "+100 Mana"
  - "+1 Mana Regeneration"
vp: 87.0
recipe:
  - "[[Sage's Ring of Wisdom Recipe]]"
  - "[[Sharpening Stone]]"
  - "[[Steel]]"
  - "[[Reinforcement Stone]]"
  - "[[Sage Ring]]"
status: "in_map"
---

%% generated:start %%
**Sage's Ring of Wisdom (20th level)** `I02O`

```
Ring
[Stats]
+8 Intelligence
+100 Mana
+1 Mana Regeneration
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Sage's Ring of Wisdom Recipe]] | 1 |
| [[Sharpening Stone]] | 2 |
| [[Steel]] | 3 |
| [[Reinforcement Stone]] | 1 |
| [[Sage Ring]] | 1 |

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

