function Trig_HealConditions takes nothing returns boolean
    return ( ( GetTriggerPlayer() == udg_ORPGamer ) )
endfunction

function Trig_HealFunc002A takes nothing returns nothing
    call SetUnitLifeBJ(GetEnumUnit(), GetUnitStateSwap(UNIT_STATE_MAX_LIFE, GetEnumUnit()))
    call SetUnitManaBJ(GetEnumUnit(), GetUnitStateSwap(UNIT_STATE_MAX_MANA, GetEnumUnit()))
endfunction

function Trig_HealActions takes nothing returns nothing
    call ForGroupBJ((YDWEGetUnitsOfPlayerMatchingNull((GetTriggerPlayer()) , null)), function Trig_HealFunc002A) // INLINED!!
    call DestroyGroup(bj_lastCreatedGroup)
endfunction

function InitTrig_Heal takes nothing returns nothing
    set gg_trg_Heal=CreateTrigger()
    call DisableTrigger(gg_trg_Heal)
    call TriggerRegisterPlayerEventEndCinematic(gg_trg_Heal, Player(0))
    call TriggerAddCondition(gg_trg_Heal, Condition(function Trig_HealConditions))
    call TriggerAddAction(gg_trg_Heal, function Trig_HealActions)
endfunction
