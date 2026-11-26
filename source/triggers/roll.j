function Trig_rollActions takes nothing returns nothing
    call DisplayTextToForce(GetPlayersAll(), ( ( ( udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] + GetPlayerName(GetTriggerPlayer()) ) + "|r rolled |cffffcc00" ) + ( I2S(GetRandomInt(1, 100)) + " / 100.|r" ) ))
endfunction

function InitTrig_roll takes nothing returns nothing
    set gg_trg_roll=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(0), "-roll", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(1), "-roll", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(2), "-roll", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(3), "-roll", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(4), "-roll", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(5), "-roll", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(6), "-roll", true)
    call TriggerAddAction(gg_trg_roll, function Trig_rollActions)
endfunction
