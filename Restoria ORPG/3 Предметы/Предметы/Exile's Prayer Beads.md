---
type: "equipment"
level: 30
slot: "Neck"
set: "[[Exile's Set]]"
stats:
  - "+5% Spell power"
  - "+10 Intelligence"
  - "+100 MP"
vp: 130.0
recipe:
  - "[[Exile's Prayer Beads Recipe]]"
  - "[[Cospar's Seal]]"
  - "[[Black Powder]]"
  - "[[Cloth]]"
status: "draft"
---

Черновик Bandit Camps (2026-12-02), в карте ещё нет.

```
Neck
[Stats]
+5% Spell power
+10 Intelligence
+100 MP
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Exile's Prayer Beads Recipe]] | 1 |
| [[Cospar's Seal]] | 1 |
| [[Black Powder]] | 6 |
| [[Cloth]] | 3 |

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
