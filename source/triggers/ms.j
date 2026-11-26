function Trig_msConditions takes nothing returns boolean
    return ( ( GetTriggerPlayer() == udg_ORPGamer ) )
endfunction

function Trig_msFunc001A takes nothing returns nothing
    call SetUnitMoveSpeed(GetEnumUnit(), 522.00)
endfunction

function Trig_msActions takes nothing returns nothing
    call ForGroupBJ((YDWEGetUnitsOfPlayerMatchingNull((GetTriggerPlayer()) , null)), function Trig_msFunc001A) // INLINED!!
    call DestroyGroup(bj_lastCreatedGroup)
endfunction

function InitTrig_ms takes nothing returns nothing
    set gg_trg_ms=CreateTrigger()
    call DisableTrigger(gg_trg_ms)
    call TriggerRegisterPlayerChatEvent(gg_trg_ms, Player(0), "-ms", true)
    call TriggerAddCondition(gg_trg_ms, Condition(function Trig_msConditions))
    call TriggerAddAction(gg_trg_ms, function Trig_msActions)
endfunction
