---
type: "equipment"
level: 30
slot: "Spine"
stats:
  - "+10 Agility"
  - "+150 HP"
  - "+3 Armor"
vp: 130.0
gold: 2400
status: "draft"
---

Черновик Bandit Camps (2026-12-02), в карте ещё нет.

```
Spine
[Stats]
+10 Agility
+150 HP
+3 Armor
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
