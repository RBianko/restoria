---
type: "equipment"
rawcode: "I521"
level: 55
slot: "Ring"
stats:
  - "+10 All Stats"
  - "+300 Health"
  - "+8 Health Regeneration"
effects:
  - "[Barkskin] Falling below 35% HP grants +8 armor and restores 15% of max HP over 6 sec."
vp: 230.0
gold: 5000
unique: true
status: "in_map"
---

%% generated:start %%
**Ring of the Withered Grove (55th level)** `I521`

```
Ring
Unique
[Stats]
+10 All Stats
+300 Health
+8 Health Regeneration
[Barkskin] Falling below 35% HP grants +8 armor and restores 15% of max HP over 6 sec.
Cooldown: 60 sec.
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

