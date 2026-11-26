function Trig_timeConditions takes nothing returns boolean
    return ( ( SubStringBJ(GetEventPlayerChatString(), 2, 5) == "time" ) )
endfunction

function Trig_timeActions takes nothing returns nothing
    call DisplayTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), ( "You played: " + ( "|cffffcc00" + ( I2S(udg_TimeOfGame) + ( "|r minutes." ) ) ) ))
endfunction

function InitTrig_time takes nothing returns nothing
    set gg_trg_time=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_time, Player(0), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_time, Player(1), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_time, Player(2), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_time, Player(3), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_time, Player(4), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_time, Player(5), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_time, Player(6), "-", false)
    call TriggerAddCondition(gg_trg_time, Condition(function Trig_timeConditions))
    call TriggerAddAction(gg_trg_time, function Trig_timeActions)
endfunction
