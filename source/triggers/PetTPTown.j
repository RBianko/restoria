function Trig_PetTPTownConditions takes nothing returns boolean
    return ( ( GetSpellAbilityId() == 'A04X' ) )
endfunction

function Trig_PetTPTownFunc001001002 takes nothing returns boolean
    return ( ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetFilterUnit()) != 'U002' ) ) )
endfunction

function Trig_PetTPTownFunc001A takes nothing returns nothing
    call SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT2T1))
    call DestroyEffect(bj_lastCreatedEffect)
    call AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
endfunction

function Trig_PetTPTownActions takes nothing returns nothing
    call ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetOwningPlayer(GetTriggerUnit()) , Condition(function Trig_PetTPTownFunc001001002)), function Trig_PetTPTownFunc001A)
endfunction

function InitTrig_PetTPTown takes nothing returns nothing
    set gg_trg_PetTPTown=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_PetTPTown, EVENT_PLAYER_UNIT_SPELL_CAST)
    call TriggerAddCondition(gg_trg_PetTPTown, Condition(function Trig_PetTPTownConditions))
    call TriggerAddAction(gg_trg_PetTPTown, function Trig_PetTPTownActions)
endfunction
