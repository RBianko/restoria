function Trig_fogConditions takes nothing returns boolean
    return ( ( GetTriggerPlayer() == udg_ORPGamer ) )
endfunction

function Trig_fogActions takes nothing returns nothing
    call FogMaskEnableOff()
    call FogEnableOff()
endfunction

function InitTrig_fog takes nothing returns nothing
    set gg_trg_fog=CreateTrigger()
    call DisableTrigger(gg_trg_fog)
    call TriggerRegisterPlayerChatEvent(gg_trg_fog, Player(0), "-fog", true)
    call TriggerAddCondition(gg_trg_fog, Condition(function Trig_fogConditions))
    call TriggerAddAction(gg_trg_fog, function Trig_fogActions)
endfunction
