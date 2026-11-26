function Trig_Update_Hero_Level_ReqConditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetTriggerUnit()) != 'U002' ) )
endfunction

function Trig_Update_Hero_Level_ReqActions takes nothing returns nothing
    call SetPlayerTechResearchedSwap('R000', GetUnitLevel(GetTriggerUnit()), GetOwningPlayer(GetTriggerUnit()))
endfunction

function InitTrig_Update_Hero_Level_Req takes nothing returns nothing
    set gg_trg_Update_Hero_Level_Req=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Update_Hero_Level_Req, EVENT_PLAYER_HERO_LEVEL)
    call TriggerAddCondition(gg_trg_Update_Hero_Level_Req, Condition(function Trig_Update_Hero_Level_ReqConditions))
    call TriggerAddAction(gg_trg_Update_Hero_Level_Req, function Trig_Update_Hero_Level_ReqActions)
endfunction
