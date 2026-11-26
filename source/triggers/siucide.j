function Trig_siucideConditions takes nothing returns boolean
    return ( ( SubStringBJ(GetEventPlayerChatString(), 2, 8) == "suicide" ) )
endfunction

function Trig_siucideActions takes nothing returns nothing
    call KillUnit(udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())])
endfunction

function InitTrig_siucide takes nothing returns nothing
    set gg_trg_siucide=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(0), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(1), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(2), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(3), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(4), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(5), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(6), "-", false)
    call TriggerAddCondition(gg_trg_siucide, Condition(function Trig_siucideConditions))
    call TriggerAddAction(gg_trg_siucide, function Trig_siucideActions)
endfunction
