---
type: "equipment"
rawcode: "I517"
level: 50
slot: "Gloves"
set: "[[Ghoulhide Set]]"
stats:
  - "+12 Agility"
  - "+9% attack speed"
  - "+20 Attack"
vp: 198.0
gold: 3500
recipe:
  - "[[Ghoulfang Grips Recipe]]"
  - "[[Ghoul Claw]]"
  - "[[Grave Dust]]"
  - "[[Quality Leather]]"
status: "in_map"
---

%% generated:start %%
**Ghoulfang Grips (50th level)** `I517`

```
Gloves
[Stats]
+12 Agility
+9% attack speed
+20 Attack
Set: Ghoulhide
```

### Рецепт

| Компонент | Шт. |
|---|---|
| [[Ghoulfang Grips Recipe]] | 1 |
| [[Ghoul Claw]] | 4 |
| [[Grave Dust]] | 12 |
| [[Quality Leather]] | 4 |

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

