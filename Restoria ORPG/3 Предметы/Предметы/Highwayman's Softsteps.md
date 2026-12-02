---
type: "equipment"
level: 30
slot: "Shoes"
set: "[[Highwayman's Set]]"
stats:
  - "+5 Move Speed"
  - "+10 Agility"
  - "+150 HP"
vp: 135.0
recipe:
  - "[[Highwayman's Softsteps Recipe]]"
  - "[[Cospar's Seal]]"
  - "[[Black Powder]]"
  - "[[Leather]]"
status: "draft"
---

Черновик Bandit Camps (2026-12-02), в карте ещё нет.

```
Shoes
[Stats]
+5 Move Speed
+10 Agility
+150 HP
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Highwayman's Softsteps Recipe]] | 1 |
| [[Cospar's Seal]] | 1 |
| [[Black Powder]] | 6 |
| [[Leather]] | 4 |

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

## Заметки
