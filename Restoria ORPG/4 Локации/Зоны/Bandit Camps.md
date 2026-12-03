---
type: zone
levels: "25–35"
status: implemented
---
# Bandit Camps

Лагеря разбойников Cospar к югу от дороги из [[Middlestone]]. В карте стоят мобы, вышки и босс; {author="Claude" date="2026-12-03"~~квестов и дропа пока нет — ниже черновик от 2026-12-02~>квесты, награды и три сета 30 ур. сделаны 2026-12-03~~}. Телепорт из Middlestone: «Bandit Camps (30th level)», прибытие `TP_bandits` (−17 200, −5 140).

**Сюжет (черновик).** Дорога на юг перекрыта лагерями [[Cospar]]. Это не просто разбойники: часть — дезертиры и разорённые налогами крестьяне (в D&D Monster Manual сказано, что бандиты не всегда злые). Cospar держит их страхом и платит наёмникам-дренеям реликвией, украденной у них же. {author="Claude" date="2026-12-03"~~Все квесты даёт **Roadwarden Hask** — новый NPC у точки прибытия (база `hcth`, как Halvar).~>Квесты дают в [[Middlestone]]: King Alred — цепочку на босса, Prince Noah и Erida — на мобов. Roadwarden Hask не понадобился.~~}

## Что стоит в карте

- Bandit (`n00J`, 32 ур., 61 шт.) и Burgal (`n00K`, 33 ур., 31 шт.).
- 30 сторожевых вышек `o001`: неуязвимы (Avul + Aloc) и стреляют.
- Лагерь дренеев (`ndrd` `ndrf` `ndrw` `ndrs`, 29–32 ур., 14 шт. по расстановке; в черновике было 7) около (−9 000, −5 200).
- Скрытый переходный магазин Piligrim Dray (`n016`) — в этом дизайне не участвует.
- Цена уровня 30→31 ≈ 4 560 опыта, 33→34 ≈ 5 560; моб 32 ур. даёт ≈ 135 опыта.

## Мобы

```base
properties:
  level:
    displayName: "Ур."
  hp:
    displayName: "HP"
  armor:
    displayName: "Броня"
  damage:
    displayName: "Урон"
  count:
    displayName: "Кол-во"
filters:
  and:
    - file.inFolder("4 Локации/Мобы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Мобы
    order:
      - file.name
      - level
      - hp
      - armor
      - damage
      - count
```

## Боссы

```base
properties:
  title:
    displayName: "Имя в игре"
  level:
    displayName: "Ур."
  hp:
    displayName: "HP (1 игрок)"
  respawn:
    displayName: "Респаун, с"
filters:
  and:
    - file.inFolder("4 Локации/Боссы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Боссы
    order:
      - file.name
      - title
      - level
      - hp
      - respawn
```

## Квесты

```base
properties:
  number:
    displayName: "№"
  giver:
    displayName: "Даёт"
  count:
    displayName: "Цель"
  gold:
    displayName: "Золото"
  xp:
    displayName: "Опыт"
  status:
    displayName: "Статус"
filters:
  and:
    - file.inFolder("4 Локации/Квесты")
    - file.hasLink(this.file)
views:
  - type: table
    name: Квесты
    order:
      - number
      - file.name
      - giver
      - count
      - gold
      - xp
      - status
```

Номера — из плана (12 «Коспар», 13–14 «Бандиты [повтор]»); буквы a–d и 14a — добавленные квесты, как у The Deadly Way. Награды частей — 30–55 % уровня, рейд ≈ 1 уровень на 33.

## Открытые вопросы

- [ ] **Уровни крипов.** Все бандиты 32–33, а зона 25–35. При разнице больше 5 уровней опыт = 0 (`exp_gold.lua`), герой 25–26 ур. на них не качается. Разбить по глубине, как в FV: у входа 27–29, у Cospar 33?
- [x] **Roadwarden Hask** — новый NPC: кто ставит у точки прибытия?{author="Claude" date="2026-12-03">>Снято: квесты дают King Alred, Prince Noah и Erida в Middlestone.<<}
- [ ] **Дренеи** — лагерь ставился как наёмники Cospar? Если роль другая, переименовать 12a и сет Exile's.{author="Claude" date="2026-12-03">>Квест Hired Blades и сет Exile's сделаны с этими именами. Если роль другая — переименую.<<}
- [ ] **Магазин Middlestone** (Outfitter Bram): открыт сразу или после 12c (~1 ч кода)? 4 слота из 12 свободны.{author="Claude" date="2026-12-03">>Магазин не построен: рецепты сетов падают с Cospar (15 %). Нужен торговец — поставь NPC в World Editor, подключу товары.<<}
- [ ] **Вышки** `o001` неуязвимы, поэтому квеста «снести вышки» нет. Сделать уязвимыми?
- [ ] **Выбор в квесте** (идея из D&D): Burgal-перебежчик сдаёт тайный путь к Cospar — отпустить или сдать Hask. `QuestKit` ветвлений не умеет, ~2 ч кода.

{author="Claude" date="2026-12-03"~~Работа после ответов: объекты ~6 ч (13 предметов, 4 материала, 3 рецепта, 3 сета, 2 NPC); 8 строк `QuestKit`, дроп, сейв и автотесты ~3 ч.~>Сделано 2026-12-03: квесты 12a–12d и 14a, 9 частей сетов, 3 рецепта, Cospar's Seal, 3 сета, дроп с Cospar, сейв, автотесты. Не сделано: магазин Outfitter Bram и его 5 предметов (ждут ответа выше).~~}
