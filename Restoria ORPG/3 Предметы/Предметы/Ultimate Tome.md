---
type: "book"
rawcode: "I2U1"
gold: 2000
status: "in_map"
---

%% generated:start %%
**Ultimate Tome** `I2U1`

```
Use at hero level 50 to unlock your tier-2 ultimate, at 55 and 60 to raise it. Kept when it cannot be used yet.
Only tier-2 profession classes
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
%% generated:end %%

## Заметки

