---
type: "material"
rawcode: "I01Y"
gold: 290
recipe:
  - "[[Hardened Steel Recipe]]"
  - "[[Steel]]"
  - "[[Sharpening Stone]]"
status: "in_map"
---

%% generated:start %%
**(Resource) Hardened Steel** `I01Y`

```
Used to create items.
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Hardened Steel Recipe]] | 1 |
| [[Steel]] | 3 |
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

