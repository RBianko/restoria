function Trig_Teleport_IceHills_moveFunc002Func001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_Teleport_IceHills_moveFunc002Func001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1T2))
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_Teleport_IceHills_moveActions takes nothing returns nothing
    call DialogDisplayBJ(false, udg_TeleportDT[4], GetTriggerPlayer())
    if ( ( GetClickedButtonBJ() == udg_TeleportDbT4[1] ) ) then
        call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer() , Condition(function Trig_Teleport_IceHills_moveFunc002Func001001002)), function Trig_Teleport_IceHills_moveFunc002Func001A)
        call DestroyGroup(bj_lastCreatedGroup)
    else
    endif
endfunction

function InitTrig_Teleport_IceHills_move takes nothing returns nothing
    set gg_trg_Teleport_IceHills_move=CreateTrigger()
    call TriggerRegisterDialogEvent(gg_trg_Teleport_IceHills_move, udg_TeleportDT[4])
    call TriggerAddAction(gg_trg_Teleport_IceHills_move, function Trig_Teleport_IceHills_moveActions)
endfunction
