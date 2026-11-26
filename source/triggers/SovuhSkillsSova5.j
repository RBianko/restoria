function Trig_SovuhSkillsSova5Conditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetEnteringUnit()) == 'n00L' ) )
endfunction

function Trig_SovuhSkillsSova5Actions takes nothing returns nothing
    call IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________096))
endfunction

function InitTrig_SovuhSkillsSova5 takes nothing returns nothing
    set gg_trg_SovuhSkillsSova5=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova5 , gg_rct________________095)
    call TriggerAddCondition(gg_trg_SovuhSkillsSova5, Condition(function Trig_SovuhSkillsSova5Conditions))
    call TriggerAddAction(gg_trg_SovuhSkillsSova5, function Trig_SovuhSkillsSova5Actions)
endfunction
