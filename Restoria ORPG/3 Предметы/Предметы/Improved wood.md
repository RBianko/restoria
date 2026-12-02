---
type: "material"
rawcode: "I01W"
gold: 250
recipe:
  - "[[Improved wood Recipe]]"
  - "[[Treated wood]]"
  - "[[Sharpening Stone]]"
status: "in_map"
---

%% generated:start %%
**(Resource) Improved wood** `I01W`

```
Used to create items.
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Improved wood Recipe]] | 1 |
| [[Treated wood]] | 3 |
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

