function Trig_Level_up_skill_selectedFunc006001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Level_up_skill_selectedFunc006A takes nothing returns nothing
    call IncUnitAbilityLevel(GetEnumUnit(), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7), 0xA9CA4AD9))
    call DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Items\\AIam\\AIamTarget.mdl", GetEnumUnit(), "origin"))
endfunction

function Trig_Level_up_skill_selectedActions takes nothing returns nothing
    local integer ydl_localvar_step= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
 set ydl_localvar_step=ydl_localvar_step + 3
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
    call DialogDisplayBJ(false, udg_LevelUpSkills_dialog, GetTriggerPlayer())
    if ( ( GetClickedButtonBJ() == udg_LevelUpSkills_cancel ) ) then
        call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
        return
    else
    endif
    call YDTRIGGER_SET_button(YDLOC , GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step , 0xED8CDF92 , GetClickedButtonBJ())
    call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9, 'A02S')
    set bj_forLoopAIndex=0
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( LoadButtonHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xED8CDF92) == udg_LevelUpSkills_dialogBtn[bj_forLoopAIndex] ) ) then
            call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9, udg_LevelUpSkills_list[bj_forLoopAIndex])
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Level_up_skill_selectedFunc006001002)), function Trig_Level_up_skill_selectedFunc006A)
    call DestroyGroup(bj_lastCreatedGroup)
    call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
endfunction

function InitTrig_Level_up_skill_selected takes nothing returns nothing
    set gg_trg_Level_up_skill_selected=CreateTrigger()
    call TriggerRegisterDialogEvent(gg_trg_Level_up_skill_selected, udg_LevelUpSkills_dialog)
    call TriggerAddAction(gg_trg_Level_up_skill_selected, function Trig_Level_up_skill_selectedActions)
endfunction
