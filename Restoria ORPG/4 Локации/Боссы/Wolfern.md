---
type: "boss"
rawcode: "n004"
boss_id: "vulfern"
title: "Wolfern, Predator"
location: "[[Wolf Forest]]"
instance: false
respawn: 240.0
level: 5
hp: 3200
mana: 500
armor: 1.0
damage: "27–31"
cooldown: 1.2
abilities:
  - "ACct"
  - "A02O"
  - "A02P"
  - "A02S"
drops:
  - "[[Heart of Wulfern]]"
  - "[[Warrior helmet]]"
  - "[[Sage Ring]]"
  - "[[The Reinforcement Stone]]"
  - "[[Book Of Profession Cursed]]"
  - "[[Torn Cloth]]"
  - "[[Animal skin]]"
  - "[[Leather]]"
  - "[[Gold Coin]]"
  - "[[Book Of Profession Berserk]]"
  - "[[The Wolfern Trophy]]"
---

%% generated:start %%
Wolfern, Predator

Код: `src/bosses/` id `vulfern`, дом `gg_rct_Rect_020`. Респаун через 240 с. Сброс, если героев нет ближе 1500 в течение 10 с.

## Статы

| Стат | Значение |
|---|---|
| Уровень | 5 |
| HP | 3200 |
| Мана | 500 |
| Броня | 1.0 |
| Урон | 27–31 |
| Перезарядка атаки, с | 1.2 |
| Способности | ACct, A02O, A02P, A02S |

Пусто — поле не менялось в карте, значение стоковое (в репо его нет).

HP указан для одного игрока, в бою он растёт с числом игроков.

## Дроп

Режим: каждая строка роллится отдельно.

| Предмет | Шанс | Примечание |
|---|---|---|
| [[Heart of Wulfern]] | 15 % |  |
| [[Warrior helmet]] | 55 % |  |
| [[Sage Ring]] | 45 % |  |
| [[The Reinforcement Stone]] | 35 % |  |
| [[Book Of Profession Cursed]] | 2 % |  |
| [[Torn Cloth]] | 85 % |  |
| [[Animal skin]] | 85 % |  |
| [[Leather]] | 35 % |  |
| [[Gold Coin]] | 70 % |  |
| [[Gold Coin]] | 50 % |  |
| [[Book Of Profession Berserk]] | 100 % |  |
| [[The Wolfern Trophy]] | 100 % | пока квест 3 не начат |
%% generated:end %%

## Заметки

### Механики

Механика из старой карты: при каждой атаке по нему впадает в берсерк и переключается на случайного героя в 512. Иногда призывает духов-волков (A02S «Big wolf», уровень 1–3 случайно). С него 100 % падает книга профессии Berserk.

Подробности: `ai_docs/systems/bosses.md`.
