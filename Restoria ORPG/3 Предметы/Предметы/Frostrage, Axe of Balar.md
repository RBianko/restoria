---
type: "equipment"
rawcode: "I03Y"
level: 45
slot: "Weapons"
stats:
  - "+40 Damage"
  - "+15 Strength"
  - "+5% Attack Speed"
effects:
  - "[Frostbite] Attacks slow the target's movement and attack speed."
vp: 230.0
gold: 4000
unique: true
status: "in_map"
---

%% generated:start %%
**Frostrage, Axe of Balar (45th level)** `I03Y`

```
Weapons
Unique
[Stats]
+40 Damage
+15 Strength
+5% Attack Speed
[Frostbite] Attacks slow the target's movement and attack speed.
```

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

Frostbite — стоковая Orb of Frost (3 с / 1.5 с на героев), не стакается с другими орбами.
