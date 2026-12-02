---
type: "boss"
rawcode: "n008"
boss_id: "noaru"
title: "Noaru, Arcane Singer"
location: "[[Magic Grove]]"
instance: true
respawn: 240.0
level: 27
hp: 12000
mana: 2675
armor: 15.0
damage: "92+"
cooldown: 1.8
abilities:
  - "AInv"
  - "ACcl"
  - "Aenr"
  - "ACbh"
  - "Ambd"
drops:
  - "[[Bandit's Helmet]]"
  - "[[Cloak of the Sage]]"
  - "[[Warlord's Helmet]]"
  - "[[Huntress's Battle Bow]]"
  - "[[Huntress's Quiver]]"
  - "[[Ring of Sage's Wisdom]]"
  - "[[Bandit's Gloves]]"
  - "[[Bandit's axe]]"
  - "[[Cloak of Noaru]]"
  - "[[Amulet of Noaru]]"
---

%% generated:start %%
Noaru, Arcane Singer

Код: `src/bosses/` id `noaru`, дом `gg_rct_SovuhResp`. Респаун через 240 с.

## Статы

| Стат | Значение |
|---|---|
| Уровень | 27 |
| HP | 12000 |
| Мана | 2675 |
| Броня | 15.0 |
| Урон | 92+ |
| Перезарядка атаки, с | 1.8 |
| Способности | AInv, ACcl, Aenr, ACbh, Ambd |

Пусто — поле не менялось в карте, значение стоковое (в репо его нет).

HP указан для одного игрока, в бою он растёт с числом игроков.

## Дроп

Режим: каждая строка роллится отдельно.

| Предмет | Шанс | Примечание |
|---|---|---|
| [[Bandit's Helmet]] | 25 % |  |
| [[Cloak of the Sage]] | 25 % |  |
| [[Warlord's Helmet]] | 25 % |  |
| [[Huntress's Battle Bow]] | 25 % |  |
| [[Huntress's Quiver]] | 25 % |  |
| [[Ring of Sage's Wisdom]] | 25 % |  |
| [[Bandit's Gloves]] | 25 % |  |
| [[Bandit's axe]] | 25 % |  |
| [[Cloak of Noaru]] | 25 % |  |
| [[Amulet of Noaru]] | 20 % |  |
%% generated:end %%

## Заметки

### Механики

Бой в арене. Каждые 22 с телепортируется в угол, оставляя Sphere of the Spirit. Каждые 35 с выпускает птицу: долетела — лечит Noaru и зовёт адда, убита — Noaru теряет HP. На ~23 % HP — ультимейт: неуязвим в центре, Starfall и 5 аддов; кончается, когда адды убиты.

Подробности: `ai_docs/systems/bosses.md`.
