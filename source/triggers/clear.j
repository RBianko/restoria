function Trig_clearActions takes nothing returns nothing
    call ClearTextMessagesBJ(YDWEGetPlayersByMapControlNull(GetPlayerController(GetTriggerPlayer())))
endfunction

function InitTrig_clear takes nothing returns nothing
    set gg_trg_clear=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(0), "-clear", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(1), "-clear", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(2), "-clear", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(3), "-clear", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(4), "-clear", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(5), "-clear", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(6), "-clear", true)
    call TriggerAddAction(gg_trg_clear, function Trig_clearActions)
endfunction
