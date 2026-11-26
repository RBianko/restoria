function Trig_TaroAddsGoActions takes nothing returns nothing
    call CreateNUnitsAtLoc(1, 'n010', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________113), bj_UNIT_FACING)
    call IssuePointOrderByIdLoc(GetLastCreatedUnit(), 851990, GetUnitLoc(gg_unit_n00N_0152))
    call CreateNUnitsAtLoc(1, 'n00Z', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________113), bj_UNIT_FACING)
    call IssuePointOrderByIdLoc(GetLastCreatedUnit(), 851990, GetUnitLoc(gg_unit_n00N_0152))
endfunction

function InitTrig_TaroAddsGo takes nothing returns nothing
    set gg_trg_TaroAddsGo=CreateTrigger()
    call TriggerAddAction(gg_trg_TaroAddsGo, function Trig_TaroAddsGoActions)
endfunction
