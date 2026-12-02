---
type: "equipment"
rawcode: "I03W"
level: 37
slot: "Ring"
stats:
  - "+8% Spell Power"
  - "+12 Intelligence"
  - "+125 Mana"
effects:
  - "[Hush] Spell damage has a 10% chance to silence the target for 2 sec."
vp: 178.0
gold: 4000
unique: true
status: "in_map"
---

%% generated:start %%
**Seal of the Demoness (37th level)** `I03W`

```
Ring
Unique
[Stats]
+8% Spell Power
+12 Intelligence
+125 Mana
[Hush] Spell damage has a 10% chance to silence the target for 2 sec.
Cooldown: 8 sec.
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

Hush реализован в Lua (шанс 10 % на урон заклинанием, немота 2 с, внутренний КД 8 с). Уровень уникального = уровень босса (решение 2026-11-29).
