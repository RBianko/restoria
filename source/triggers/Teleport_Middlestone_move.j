function Trig_Teleport_Middlestone_moveFunc002Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Middlestone_moveFunc002Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TP_bandits))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Middlestone_moveFunc003Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Middlestone_moveFunc003Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT2T1))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Middlestone_moveFunc004Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_Middlestone_moveFunc004Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TP_iceHills))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_Middlestone_moveActions takes nothing returns nothing
    call DialogDisplayBJ(false, udg_TeleportDT[2], GetTriggerPlayer())
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT2[1] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Middlestone_moveFunc002Func001001002)), function Trig_Teleport_Middlestone_moveFunc002Func001A)
    else
    endif
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT2[2] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Middlestone_moveFunc003Func001001002)), function Trig_Teleport_Middlestone_moveFunc003Func001A)
    else
    endif
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT2[3] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_Middlestone_moveFunc004Func001001002)), function Trig_Teleport_Middlestone_moveFunc004Func001A)
    else
    endif
endfunction

function InitTrig_Teleport_Middlestone_move takes nothing returns nothing
    set gg_trg_Teleport_Middlestone_move=CreateTrigger()
    call TriggerRegisterDialogEvent(gg_trg_Teleport_Middlestone_move, udg_TeleportDT[2])
    call TriggerAddAction(gg_trg_Teleport_Middlestone_move, function Trig_Teleport_Middlestone_moveActions)
endfunction
