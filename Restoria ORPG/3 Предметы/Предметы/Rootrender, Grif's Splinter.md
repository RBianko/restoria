---
type: "equipment"
rawcode: "I522"
level: 55
slot: "Two-Handed"
stats:
  - "+80 Attack"
  - "+25 Strength"
  - "+10% attack speed"
effects:
  - "[Splinter] Every 5th attack deals 60 + 1.0 x STR physical damage to enemies within 250 of the target and roots them for 1 sec. Bosses are not rooted."
vp: 440.0
gold: 5000
unique: true
status: "in_map"
---

%% generated:start %%
**Rootrender, Grif's Splinter (55th level)** `I522`

```
Two-Handed
Unique
[Stats]
+80 Attack
+25 Strength
+10% attack speed
[Splinter] Every 5th attack deals 60 + 1.0 x STR physical damage to enemies within 250 of the target and roots them for 1 sec. Bosses are not rooted.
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

