function Trig_Proff_1_GetConditions takes nothing returns boolean
    return ( ( GetHeroLevel(GetEnteringUnit()) >= 10 ) )
endfunction

function Trig_Proff_1_GetActions takes nothing returns nothing
    local integer ydl_localvar_step= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
 set ydl_localvar_step=ydl_localvar_step + 3
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
    call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, - 1)
    set bj_forLoopAIndex=0
    set bj_forLoopAIndexEnd=udg_Proff_count
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( PK_DistanceBetween(GetWidgetX(GetTriggerUnit()) , GetWidgetY(GetTriggerUnit()) , GetRectCenterX(udg_Proff_takeRect[bj_forLoopAIndex]) , GetRectCenterY(udg_Proff_takeRect[bj_forLoopAIndex])) <= 150.00 ) ) then
            call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, bj_forLoopAIndex)
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    if ( ( LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) == - 1 ) ) then
        call DisplayTimedTextToPlayer(Player(0), 0, 0, 30, "TRIGSTR_5645")
        call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
        return
    else
    endif
    if ( ( GetUnitTypeId(GetEnteringUnit()) == udg_Proff_unit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] ) and ( UnitHasItemOfTypeBJ(GetEnteringUnit(), udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)]) == true ) ) then
    else
        call DisplayTimedTextToPlayer(Player(0), 0, 0, 30, "TRIGSTR_5709")
        call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
        return
    endif
    call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x571B6555, GetHeroXP(GetTriggerUnit()))
    call RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)]))
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=6
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        call UnitRemoveItemFromSlotSwapped(bj_forLoopAIndex, GetEnteringUnit())
        call YDTRIGGER_SET_item(YDLOC , GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step , 0x1769D332 + ( bj_forLoopAIndex ) , GetLastRemovedItem())
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    call RemoveUnit(GetEnteringUnit())
    set bj_lastCreatedUnit=CreateUnitAtLoc(GetOwningPlayer(GetTriggerUnit()), udg_Proff_newUnit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)], GetUnitLoc(GetTriggerUnit()), GetUnitFacing(GetTriggerUnit()))
    call UnitAddAbility(GetLastCreatedUnit(), udg_Proff_skill1[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)])
    call UnitAddAbility(GetLastCreatedUnit(), udg_Proff_skill2[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)])
    call UnitAddAbility(GetLastCreatedUnit(), udg_Proff_skill3[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)])
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=6
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        call UnitAddItem(GetLastCreatedUnit(), LoadItemHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1769D332 + ( bj_forLoopAIndex )))
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    set udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]=GetLastCreatedUnit()
    set udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]=GetLastCreatedUnit()
    call AddHeroXP(GetLastCreatedUnit(), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x571B6555), false)
    call SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
    call AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
endfunction

function InitTrig_Proff_1_Get takes nothing returns nothing
    set gg_trg_Proff_1_Get=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff_1_Get , gg_rct________________100)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff_1_Get , gg_rct________________102)
    call TriggerAddCondition(gg_trg_Proff_1_Get, Condition(function Trig_Proff_1_GetConditions))
    call TriggerAddAction(gg_trg_Proff_1_Get, function Trig_Proff_1_GetActions)
endfunction
