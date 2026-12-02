---
type: "boss"
rawcode: "n00N"
boss_id: "taro"
title: "Taro'zulag, The Forest Hunter"
instance: false
respawn: 240.0
level: 12
hp: 6000
mana: 700
damage: "66+"
range: 250
abilities:
  - "ACct"
  - "ACbl"
  - "SCae"
  - "ACat"
  - "ACen"
drops:
  - "[[Outlaw Boots Recipe]]"
  - "[[Gloves of Clarity Recipe]]"
  - "[[Forest Hunter's Axe]]"
  - "[[Huntress Arrows]]"
  - "[[Leather]]"
  - "[[Cloth]]"
  - "[[Book Of Profession Archer]]"
  - "[[Book Of Profession Mage]]"
  - "[[Book Of Profession Warlock]]"
  - "[[The Reinforcement Stone]]"
  - "[[Gold Coin]]"
  - "[[The key to the East Gate]]"
---

%% generated:start %%
Taro'zulag, The Forest Hunter

Код: `src/bosses/` id `taro`, дом `gg_rct_Rect_040`. Респаун через 240 с. Сброс, если героев нет ближе 1500 в течение 10 с.

## Статы

| Стат | Значение |
|---|---|
| Уровень | 12 |
| HP | 6000 |
| Мана | 700 |
| Урон | 66+ |
| Дальность атаки | 250 |
| Способности | ACct, ACbl, SCae, ACat, ACen |

Пусто — поле не менялось в карте, значение стоковое (в репо его нет).

HP указан для одного игрока, в бою он растёт с числом игроков.

## Дроп

Режим: каждая строка роллится отдельно.

| Предмет | Шанс | Примечание |
|---|---|---|
| [[Outlaw Boots Recipe]] | 35 % |  |
| [[Gloves of Clarity Recipe]] | 35 % |  |
| [[Forest Hunter's Axe]] | 30 % |  |
| [[Huntress Arrows]] | 40 % |  |
| [[Leather]] | 75 % |  |
| [[Cloth]] | 75 % |  |
| [[Book Of Profession Archer]] | 50 % |  |
| [[Book Of Profession Mage]] | 50 % |  |
| [[Book Of Profession Warlock]] | 50 % |  |
| [[The Reinforcement Stone]] | 47 % |  |
| [[Gold Coin]] | 50 % |  |
| [[Gold Coin]] | 75 % |  |
| [[Gold Coin]] | 50 % |  |
| [[Gold Coin]] | 50 % |  |
| [[Gold Coin]] | 25 % |  |
| [[The key to the East Gate]] | 100 % |  |
%% generated:end %%

## Заметки

### Механики

Три волны аддов: на 90 %, на 1750 и 850 HP — по Troll Berserk и Troll Shaman. Смерть открывает Восточные ворота; ключ I019 падает всегда. Адды после смерти остаются до респауна.

Подробности: `ai_docs/systems/bosses.md`.
