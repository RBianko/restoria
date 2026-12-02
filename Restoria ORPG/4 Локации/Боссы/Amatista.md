---
type: "boss"
rawcode: "n00E"
boss_id: "amatista"
title: "Amatista, Black Queen"
location: "[[Poisonous Lands]]"
instance: true
respawn: 240.0
level: 20
hp: 9200
mana: 1900
armor: 9.0
damage: "68–72"
cooldown: 2.0
abilities:
  - "A03Z"
  - "A02R"
drops:
  - "[[Scout's Staff]]"
  - "[[Robust leather boots]]"
  - "[[The Reinforcement Stone]]"
  - "[[Huntress's Quiver Recipe]]"
  - "[[Bandit Gloves Recipe]]"
  - "[[Warlord's Helmet Recipe]]"
  - "[[Sting of Amatistsa]]"
  - "[[Sword of the Wise Knight]]"
  - "[[Sage's Girdles Recipe]]"
  - "[[The Amatista Trophy]]"
---

%% generated:start %%
Amatista, Black Queen

Код: `src/bosses/` id `amatista`, дом `gg_rct________________064`. Респаун через 240 с.

## Статы

| Стат | Значение |
|---|---|
| Уровень | 20 |
| HP | 9200 |
| Мана | 1900 |
| Броня | 9.0 |
| Урон | 68–72 |
| Перезарядка атаки, с | 2.0 |
| Способности | A03Z, A02R |

Пусто — поле не менялось в карте, значение стоковое (в репо его нет).

HP указан для одного игрока, в бою он растёт с числом игроков.

## Дроп

Режим: каждая строка роллится отдельно.

| Предмет | Шанс | Примечание |
|---|---|---|
| [[Scout's Staff]] | 35 % |  |
| [[Robust leather boots]] | 35 % |  |
| [[The Reinforcement Stone]] | 45 % |  |
| [[Huntress's Quiver Recipe]] | 25 % |  |
| [[Bandit Gloves Recipe]] | 25 % |  |
| [[Warlord's Helmet Recipe]] | 25 % |  |
| [[Sting of Amatistsa]] | 20 % |  |
| [[Sword of the Wise Knight]] | 35 % |  |
| [[The Reinforcement Stone]] | 25 % |  |
| [[Sage's Girdles Recipe]] | 25 % |  |
| [[The Amatista Trophy]] | 100 % | пока квест 7 не начат |
%% generated:end %%

## Заметки

### Механики

Бой в арене. Каждые 10–15 с невидимкой идёт к одной из 4 точек и откладывает кокон (550 HP соло); через 9–13 с из него вылупляются 4 паука — кокон надо разбить. В центре арены опутывает сетью до 4 героев. Каждые 9 с — ядовитое облако под героем. С шансом 10 % метит цель: атаки по метке лечат её.

Подробности: `ai_docs/systems/bosses.md`.
