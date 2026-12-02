---
type: "equipment"
level: 30
slot: "Belt"
stats:
  - "+10 Strength"
  - "+250 HP"
  - "+3 HP/s"
vp: 130.0
gold: 2400
status: "draft"
---

Черновик Bandit Camps (2026-12-02), в карте ещё нет.

```
Belt
[Stats]
+10 Strength
+250 HP
+3 HP/s
```

Товар магазина [[Outfitter Bram]]; закрывает слот, которого нет в сетах 30 ур.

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
