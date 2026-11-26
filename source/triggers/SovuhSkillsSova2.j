function Trig_SovuhSkillsSova2Conditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetEnteringUnit()) == 'n00L' ) )
endfunction

function Trig_SovuhSkillsSova2Actions takes nothing returns nothing
    call IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________093))
endfunction

function InitTrig_SovuhSkillsSova2 takes nothing returns nothing
    set gg_trg_SovuhSkillsSova2=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova2 , gg_rct________________092)
    call TriggerAddCondition(gg_trg_SovuhSkillsSova2, Condition(function Trig_SovuhSkillsSova2Conditions))
    call TriggerAddAction(gg_trg_SovuhSkillsSova2, function Trig_SovuhSkillsSova2Actions)
endfunction
