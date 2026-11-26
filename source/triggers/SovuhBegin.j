function Trig_SovuhBeginConditions takes nothing returns boolean
    return ( ( udg_BossPhase[2] == 0 ) )
endfunction

function Trig_SovuhBeginActions takes nothing returns nothing
    call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "SovuhBegin")
    set udg_BossPhase[2]=1
    call IssuePointOrderLoc(gg_unit_n008_0180, "patrol", GetRectCenter(gg_rct________________097))
    call EnableTrigger(gg_trg_SovuhSkillsTPLoop)
    call EnableTrigger(gg_trg_SovuhSkillsSovaLoop)
endfunction

function InitTrig_SovuhBegin takes nothing returns nothing
    set gg_trg_SovuhBegin=CreateTrigger()
    call TriggerAddCondition(gg_trg_SovuhBegin, Condition(function Trig_SovuhBeginConditions))
    call TriggerAddAction(gg_trg_SovuhBegin, function Trig_SovuhBeginActions)
endfunction
