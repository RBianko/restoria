function Trig_Proff1_ArcherConditions takes nothing returns boolean
    return ( ( GetHeroLevel(GetEnteringUnit()) >= 10 ) and ( UnitHasItemOfTypeBJ(GetEnteringUnit(), 'I00U') == true ) and ( GetUnitTypeId(GetEnteringUnit()) == 'H00K' ) )
endfunction

function Trig_Proff1_ArcherActions takes nothing returns nothing
    set udg_HeroExp=GetHeroXP(GetTriggerUnit())
    call RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), 'I00U'))
    call UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
    call RemoveUnit(GetEnteringUnit())
    call CreateNUnitsAtLocFacingLocBJ(1, 'H00I', GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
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

function InitTrig_Proff1_Archer takes nothing returns nothing
    set gg_trg_Proff1_Archer=CreateTrigger()
    call DisableTrigger(gg_trg_Proff1_Archer)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Archer , gg_rct________________106)
    call TriggerAddCondition(gg_trg_Proff1_Archer, Condition(function Trig_Proff1_ArcherConditions))
    call TriggerAddAction(gg_trg_Proff1_Archer, function Trig_Proff1_ArcherActions)
endfunction
