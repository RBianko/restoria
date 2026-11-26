function Trig_SovuhSkillsSova3Conditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetEnteringUnit()) == 'n00L' ) )
endfunction

function Trig_SovuhSkillsSova3Actions takes nothing returns nothing
    call IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________094))
endfunction

function InitTrig_SovuhSkillsSova3 takes nothing returns nothing
    set gg_trg_SovuhSkillsSova3=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova3 , gg_rct________________093)
    call TriggerAddCondition(gg_trg_SovuhSkillsSova3, Condition(function Trig_SovuhSkillsSova3Conditions))
    call TriggerAddAction(gg_trg_SovuhSkillsSova3, function Trig_SovuhSkillsSova3Actions)
endfunction
