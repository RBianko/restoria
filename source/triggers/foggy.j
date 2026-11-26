function Trig_foggyConditions takes nothing returns boolean
    return ( ( GetTriggerPlayer() == udg_ORPGamer ) )
endfunction

function Trig_foggyActions takes nothing returns nothing
    call FogEnableOn()
    call FogMaskEnableOn()
endfunction

function InitTrig_foggy takes nothing returns nothing
    set gg_trg_foggy=CreateTrigger()
    call DisableTrigger(gg_trg_foggy)
    call TriggerRegisterPlayerChatEvent(gg_trg_foggy, Player(0), "-foggy", true)
    call TriggerAddCondition(gg_trg_foggy, Condition(function Trig_foggyConditions))
    call TriggerAddAction(gg_trg_foggy, function Trig_foggyActions)
endfunction
