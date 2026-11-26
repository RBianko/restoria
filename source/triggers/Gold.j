function Trig_GoldConditions takes nothing returns boolean
    return ( ( GetTriggerPlayer() == udg_ORPGamer ) )
endfunction

function Trig_GoldActions takes nothing returns nothing
    call SetPlayerStateBJ(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD, 123123)
endfunction

function InitTrig_Gold takes nothing returns nothing
    set gg_trg_Gold=CreateTrigger()
    call DisableTrigger(gg_trg_Gold)
    call TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(0), "-gold", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(1), "-gold", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(2), "-gold", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(3), "-gold", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(4), "-gold", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(5), "-gold", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(6), "-gold", true)
    call TriggerAddCondition(gg_trg_Gold, Condition(function Trig_GoldConditions))
    call TriggerAddAction(gg_trg_Gold, function Trig_GoldActions)
endfunction
