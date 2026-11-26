function Trig_Teleport_Loading_moveFunc002Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Loading_moveFunc002Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT2T1))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Loading_moveFunc003Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Loading_moveFunc003Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1T2))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Loading_moveActions takes nothing returns nothing
    call DialogDisplayBJ(false, udg_TeleportDT[3], GetTriggerPlayer())
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT3[1] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Loading_moveFunc002Func001001002)), function Trig_Teleport_Loading_moveFunc002Func001A)
        call DestroyGroup(bj_lastCreatedGroup)
        call SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
    else
    endif
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT3[2] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Loading_moveFunc003Func001001002)), function Trig_Teleport_Loading_moveFunc003Func001A)
        call DestroyGroup(bj_lastCreatedGroup)
        call SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
    else
    endif
endfunction

function InitTrig_Teleport_Loading_move takes nothing returns nothing
    set gg_trg_Teleport_Loading_move=CreateTrigger()
    call TriggerRegisterDialogEvent(gg_trg_Teleport_Loading_move, udg_TeleportDT[3])
    call TriggerAddAction(gg_trg_Teleport_Loading_move, function Trig_Teleport_Loading_moveActions)
endfunction
