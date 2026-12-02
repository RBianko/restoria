---
type: "material"
rawcode: "I01V"
gold: 275
recipe:
  - "[[Wood]]"
  - "[[Treated Wood Recipe]]"
status: "in_map"
---

%% generated:start %%
**(Resource) Treated Wood** `I01V`

```
Used to create items.
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Wood]] | 3 |
| [[Treated Wood Recipe]] | 1 |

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

