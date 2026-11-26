function Trig_Proff1_BDruidConditions takes nothing returns boolean
    return ( ( GetHeroLevel(GetEnteringUnit()) >= 10 ) and ( UnitHasItemOfTypeBJ(GetEnteringUnit(), 'I00X') == true ) and ( GetUnitTypeId(GetEnteringUnit()) == 'H002' ) )
endfunction

function Trig_Proff1_BDruidActions takes nothing returns nothing
    set udg_HeroExp=GetHeroXP(GetTriggerUnit())
    call RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), 'I00X'))
    call UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
    call RemoveUnit(GetEnteringUnit())
    call CreateNUnitsAtLocFacingLocBJ(1, 'H00D', GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
    set udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]=GetLastCreatedUnit()
    set udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]=GetLastCreatedUnit()
    call SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=100
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        call AddHeroXPSwapped(( udg_HeroExp / 100 ), GetLastCreatedUnit(), false)
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    call AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
endfunction

function InitTrig_Proff1_BDruid takes nothing returns nothing
    set gg_trg_Proff1_BDruid=CreateTrigger()
    call DisableTrigger(gg_trg_Proff1_BDruid)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_BDruid , gg_rct________________108)
    call TriggerAddCondition(gg_trg_Proff1_BDruid, Condition(function Trig_Proff1_BDruidConditions))
    call TriggerAddAction(gg_trg_Proff1_BDruid, function Trig_Proff1_BDruidActions)
endfunction
