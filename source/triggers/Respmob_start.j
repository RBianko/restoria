function Trig_Respmob_startActions takes nothing returns nothing
    // Время (в секундах), в течении которого воскрешается моб 0 уровня
    set udg_Respmob_time=25.00
    // Время (в секундах), прибавляемое ко времени воскрешения моба за каждый его уровень
    set udg_Respmob_time_level=0.10
    // Список игроков, мобы которых будут возрождаться
    call ConditionalTriggerExecute(gg_trg_Respmob_start_resp_pleer)
    // Список игроков, на глазах которых мобы не могут возрождаться
    call ConditionalTriggerExecute(gg_trg_Respmob_start_game_pleer)
    // Способность, которая не даёт юниту возможность возрождаться
    set udg_Respmob_dont_spell='ANcl'
    // Нижеуказанное значение отвечает за частоту перепроверок информации о юнитах
    // Высокое значение приводит к редкой проверке того, готов ли юнит к возрождению
    // Но низкое значение требует больше внимания и чаще заставляет обдумывать иногда ненужные периоды
    // Мы рекомендуем значения от 1.5 до 6.0 -))
    // Если размер вашей карты большой и точность воскрешения юнита не так важна то используйте более высокое значение
    set udg_Respmob_chastota=5.00
    // И некоторый код, логику которого знать не так важно ;-)
    call ConditionalTriggerExecute(gg_trg_Respmob_avtostart)
    call TriggerRegisterTimerEventPeriodic(gg_trg_Respmob_gametime, udg_Respmob_chastota)
    call EnableTrigger(gg_trg_Respmob_dead)
endfunction

function InitTrig_Respmob_start takes nothing returns nothing
    set gg_trg_Respmob_start=CreateTrigger()
    call TriggerAddAction(gg_trg_Respmob_start, function Trig_Respmob_startActions)
endfunction
