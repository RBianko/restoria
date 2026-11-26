function Trig_SovuhSkillsSova1Conditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetEnteringUnit()) == 'n00L' ) )
endfunction

function Trig_SovuhSkillsSova1Actions takes nothing returns nothing
    call IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________092))
    call EnableTrigger(gg_trg_SovuhSkillsSovaEnd)
endfunction

function InitTrig_SovuhSkillsSova1 takes nothing returns nothing
    set gg_trg_SovuhSkillsSova1=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova1 , gg_rct________________091)
    call TriggerAddCondition(gg_trg_SovuhSkillsSova1, Condition(function Trig_SovuhSkillsSova1Conditions))
    call TriggerAddAction(gg_trg_SovuhSkillsSova1, function Trig_SovuhSkillsSova1Actions)
endfunction
