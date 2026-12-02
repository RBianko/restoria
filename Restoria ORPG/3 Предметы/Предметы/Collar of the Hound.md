---
type: "equipment"
rawcode: "I03X"
level: 41
slot: "Neck"
stats:
  - "+15 Agility"
  - "+250 Health"
  - "+4 Armor"
effects:
  - "[Call of the Pack] Summons 2 frost wolves for 30 sec."
vp: 195.0
gold: 4000
unique: true
status: "in_map"
---

%% generated:start %%
**Collar of the Hound (41st level)** `I03X`

```
Neck
Unique
[Stats]
+15 Agility
+250 Health
+4 Armor
[Call of the Pack] Summons 2 frost wolves for 30 sec.
Cooldown: 90 sec.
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

Call of the Pack — стоковая Feral Spirit: 2 морозных волка на 30 с (~1000 HP, урон 45), КД 90 с.
