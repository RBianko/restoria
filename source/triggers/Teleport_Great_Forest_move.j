function Trig_Teleport_Great_Forest_moveFunc002Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Great_Forest_moveFunc002Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t1))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Great_Forest_moveFunc003Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Great_Forest_moveFunc003Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t2))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Great_Forest_moveFunc004Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Great_Forest_moveFunc004Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t3))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Great_Forest_moveFunc005Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Great_Forest_moveFunc005Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t4))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Great_Forest_moveFunc006Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Great_Forest_moveFunc006Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1T2))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Great_Forest_moveActions takes nothing returns nothing
    call DialogDisplayBJ(false, udg_TeleportDT[1], GetTriggerPlayer())
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT1[1] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Great_Forest_moveFunc002Func001001002)), function Trig_Teleport_Great_Forest_moveFunc002Func001A)
        call DestroyGroup(bj_lastCreatedGroup)
    else
    endif
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT1[2] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Great_Forest_moveFunc003Func001001002)), function Trig_Teleport_Great_Forest_moveFunc003Func001A)
        call DestroyGroup(bj_lastCreatedGroup)
    else
    endif
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT1[3] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Great_Forest_moveFunc004Func001001002)), function Trig_Teleport_Great_Forest_moveFunc004Func001A)
        call DestroyGroup(bj_lastCreatedGroup)
    else
    endif
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT1[4] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Great_Forest_moveFunc005Func001001002)), function Trig_Teleport_Great_Forest_moveFunc005Func001A)
        call DestroyGroup(bj_lastCreatedGroup)
    else
    endif
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT1[5] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Great_Forest_moveFunc006Func001001002)), function Trig_Teleport_Great_Forest_moveFunc006Func001A)
        call DestroyGroup(bj_lastCreatedGroup)
    else
    endif
endfunction

function InitTrig_Teleport_Great_Forest_move takes nothing returns nothing
    set gg_trg_Teleport_Great_Forest_move=CreateTrigger()
    call TriggerRegisterDialogEvent(gg_trg_Teleport_Great_Forest_move, udg_TeleportDT[1])
    call TriggerAddAction(gg_trg_Teleport_Great_Forest_move, function Trig_Teleport_Great_Forest_moveActions)
endfunction
