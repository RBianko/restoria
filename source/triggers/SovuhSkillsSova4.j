function Trig_SovuhSkillsSova4Conditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetEnteringUnit()) == 'n00L' ) )
endfunction

function Trig_SovuhSkillsSova4Actions takes nothing returns nothing
    call IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________095))
endfunction

function InitTrig_SovuhSkillsSova4 takes nothing returns nothing
    set gg_trg_SovuhSkillsSova4=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova4 , gg_rct________________094)
    call TriggerAddCondition(gg_trg_SovuhSkillsSova4, Condition(function Trig_SovuhSkillsSova4Conditions))
    call TriggerAddAction(gg_trg_SovuhSkillsSova4, function Trig_SovuhSkillsSova4Actions)
endfunction
