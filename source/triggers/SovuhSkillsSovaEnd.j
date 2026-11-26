function Trig_SovuhSkillsSovaEndConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetEnteringUnit()) == 'n00L' ) )
endfunction

function Trig_SovuhSkillsSovaEndActions takes nothing returns nothing
    call ConditionalTriggerExecute(gg_trg_SovuhSkillsSovaCreate)
endfunction

function InitTrig_SovuhSkillsSovaEnd takes nothing returns nothing
    set gg_trg_SovuhSkillsSovaEnd=CreateTrigger()
    call DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSovaEnd , gg_rct________________096)
    call TriggerAddCondition(gg_trg_SovuhSkillsSovaEnd, Condition(function Trig_SovuhSkillsSovaEndConditions))
    call TriggerAddAction(gg_trg_SovuhSkillsSovaEnd, function Trig_SovuhSkillsSovaEndActions)
endfunction
