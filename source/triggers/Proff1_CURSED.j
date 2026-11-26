function Trig_Proff1_CURSEDConditions takes nothing returns boolean
    return ( ( GetHeroLevel(GetEnteringUnit()) >= 10 ) and ( UnitHasItemOfTypeBJ(GetEnteringUnit(), 'I00Y') == true ) and ( GetUnitTypeId(GetEnteringUnit()) == 'H00K' ) )
endfunction

function Trig_Proff1_CURSEDActions takes nothing returns nothing
    set udg_HeroExp=GetHeroXP(GetTriggerUnit())
    call RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), 'I00Y'))
    call UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
    call UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
    call RemoveUnit(GetEnteringUnit())
    call CreateNUnitsAtLocFacingLocBJ(1, 'H00L', GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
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

function InitTrig_Proff1_CURSED takes nothing returns nothing
    set gg_trg_Proff1_CURSED=CreateTrigger()
    call DisableTrigger(gg_trg_Proff1_CURSED)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_CURSED , gg_rct________________107)
    call TriggerAddCondition(gg_trg_Proff1_CURSED, Condition(function Trig_Proff1_CURSEDConditions))
    call TriggerAddAction(gg_trg_Proff1_CURSED, function Trig_Proff1_CURSEDActions)
endfunction
