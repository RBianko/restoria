function Trig_Level_up_spellbook_usedConditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetTriggerUnit()) != 'U002' ) and ( ( GetItemTypeId(GetManipulatedItem()) == 'I02Y' ) or ( GetItemTypeId(GetManipulatedItem()) == 'I035' ) ) )
endfunction

function Trig_Level_up_spellbook_usedActions takes nothing returns nothing
    local integer ydl_localvar_step= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
 set ydl_localvar_step=ydl_localvar_step + 3
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
    if ( ( ( GetUnitTypeId(GetTriggerUnit()) == 'H00J' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00F' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00H' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00E' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00G' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00L' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00I' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00A' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00B' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00D' ) or ( GetUnitTypeId(GetTriggerUnit()) == 'H00C' ) ) ) then
    else
        call DisplayTimedTextToPlayer(GetOwningPlayer(GetTriggerUnit()), 0, 0, 30, "TRIGSTR_5634")
        call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
        return
    endif
    call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32, 1)
    if ( ( GetItemTypeId(GetManipulatedItem()) == 'I035' ) ) then
        call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32, 2)
    else
    endif
    call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, 0)
    set bj_forLoopAIndex=0
    set bj_forLoopAIndexEnd=udg_SaveLoad_AbilityCount
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9, udg_SaveLoad_Abilities[bj_forLoopAIndex])
        if ( ( GetUnitAbilityLevel(GetTriggerUnit(), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9)) == LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32) ) ) then
            call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x8022AA29 + ( LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) ), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9))
            call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, ( ( LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) ) + ( 1 ) ))
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    if ( ( LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) == 0 ) ) then
        call DisplayTimedTextToPlayer(GetOwningPlayer(GetTriggerUnit()), 0, 0, 30, "TRIGSTR_5635")
        call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
        return
    else
    endif
    call DialogClear(udg_LevelUpSkills_dialog)
    call DialogSetMessage(udg_LevelUpSkills_dialog, ( "Select skill to upgrade - Level " + I2S(( ( LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32) ) + ( 1 ) )) ))
    set bj_forLoopAIndex=0
    set bj_forLoopAIndexEnd=( ( LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) ) - ( 1 ) )
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        call DialogAddButtonBJ(udg_LevelUpSkills_dialog, GetAbilityName(LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x8022AA29 + ( GetForLoopIndexA() ))))
        set udg_LevelUpSkills_dialogBtn[bj_forLoopAIndex]=GetLastCreatedButtonBJ()
        set udg_LevelUpSkills_list[bj_forLoopAIndex]=LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x8022AA29 + ( bj_forLoopAIndex ))
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    call DialogAddButtonBJ(udg_LevelUpSkills_dialog, "TRIGSTR_5632")
    set udg_LevelUpSkills_cancel=GetLastCreatedButtonBJ()
    call DialogDisplayBJ(true, udg_LevelUpSkills_dialog, GetOwningPlayer(GetManipulatingUnit()))
    call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
endfunction

function InitTrig_Level_up_spellbook_used takes nothing returns nothing
    set gg_trg_Level_up_spellbook_used=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Level_up_spellbook_used, EVENT_PLAYER_UNIT_USE_ITEM)
    call TriggerAddCondition(gg_trg_Level_up_spellbook_used, Condition(function Trig_Level_up_spellbook_usedConditions))
    call TriggerAddAction(gg_trg_Level_up_spellbook_used, function Trig_Level_up_spellbook_usedActions)
endfunction
