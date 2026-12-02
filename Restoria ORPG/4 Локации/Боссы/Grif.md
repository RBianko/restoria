---
type: "boss"
rawcode: "n5G0"
boss_id: "grif"
title: "Grif, the Fallen Tree"
location: "[[The Deadly Way]]"
instance: false
respawn: 240.0
level: 55
hp: 23200
mana: 0
armor: 26.0
damage: "297–313"
cooldown: 1.6
range: 700
drops:
  - "[[Rotted Heartwood]]"
  - "[[Grave Dust]]"
  - "[[Bulwark Girdle]]"
  - "[[Mourning Robe]]"
  - "[[Ghoulhide Boots]]"
  - "[[Heartwood of Grif]]"
  - "[[Ring of the Withered Grove]]"
  - "[[Rootrender, Grif's Splinter]]"
  - "[[Gold Coin]]"
  - "[[Ultimate Tome]]"
---

%% generated:start %%
Grif, the Fallen Tree

Код: `src/bosses/` id `grif`, дом `gg_rct_GrifHome`. Респаун через 240 с. Сброс, если героев нет ближе 1500 в течение 10 с.

## Статы

| Стат | Значение |
|---|---|
| Уровень | 55 |
| HP | 23200 |
| Мана | 0 |
| Броня | 26.0 |
| Урон | 297–313 |
| Перезарядка атаки, с | 1.6 |
| Дальность атаки | 700 |

Пусто — поле не менялось в карте, значение стоковое (в репо его нет).

HP указан для одного игрока, в бою он растёт с числом игроков.

## Дроп

Режим: каждая строка роллится отдельно.

| Предмет | Шанс | Примечание |
|---|---|---|
| [[Rotted Heartwood]] | 100 % |  |
| [[Rotted Heartwood]] | 100 % |  |
| [[Grave Dust]] | 100 % |  |
| [[Grave Dust]] | 100 % |  |
| [[Grave Dust]] | 100 % |  |
| [[Grave Dust]] | 100 % |  |
| [[Grave Dust]] | 100 % |  |
| [[Bulwark Girdle]] | 20 % |  |
| [[Mourning Robe]] | 20 % |  |
| [[Ghoulhide Boots]] | 20 % |  |
| [[Heartwood of Grif]] | 10 % |  |
| [[Ring of the Withered Grove]] | 10 % |  |
| [[Rootrender, Grif's Splinter]] | 8 % |  |
| [[Gold Coin]] | 100 % |  |
| [[Gold Coin]] | 100 % |  |
| [[Gold Coin]] | 50 % |  |
| [[Ultimate Tome]] | 25 % |  |
%% generated:end %%

## Заметки

### Механики

Павшее Древо Вечности. Стойки: укоренён (стреляет на 700) и вырван (ходит, бьёт вблизи). Фазы: 100 % — корни и бурелом; 60 % — вырывается и идёт на цель; 25 % — возвращается домой, укореняется, лужи гнили больше не исчезают, бурелом чаще. Сделано, 12 автотестов прошли 2026-11-30.

| Способность | Что видят игроки | Что делать | Если не сделали |
|---|---|---|---|
| Корни (фирменная) | Красная строка в чате «Grif's roots reach for …», корни на героях (не на танке), через 1.5 с луч и замедление | Убежать дальше 1000 от Grif — корень рвётся | Через 8 с: 30 % HP, рут 2 с, Grif лечится; пока держит — тянет 3 % HP в секунду |
| Бурелом | Красный круг 200 под каждым героем, в фазе 3 ещё по одному рядом | Выйти из круга за 2 с | 25 % HP и оглушение 1 с |
| Лужи гнили | Зелёные кольца 250 с облаком | Не стоять в луже | 8 % HP в секунду |

Подробности и цифры: `ai_docs/systems/bosses.md`, дизайн — `ai_docs/design/boss_mechanics.md`, `location_45.md`.
