function Trig_Padshii_2_skill_stanceConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetTriggerUnit()) == 'H000' ) )
endfunction

function Trig_Padshii_2_skill_stanceActions takes nothing returns nothing
    call ResetUnitAnimation(GetTriggerUnit())
    if ( ( GetSpellAbilityId() == 'A04M' ) ) then
        call DestroyEffect(udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
        call UnitRemoveAbilityBJ('A04M', GetTriggerUnit())
        call UnitAddAbilityBJ('A04N', GetTriggerUnit())
        set udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]=bj_lastCreatedEffect
    else
        if ( ( GetSpellAbilityId() == 'A04N' ) ) then
            call DestroyEffect(udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
            call UnitRemoveAbilityBJ('A04N', GetTriggerUnit())
            call UnitAddAbilityBJ('A04M', GetTriggerUnit())
            set udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]=bj_lastCreatedEffect
        else
        endif
    endif
endfunction

function InitTrig_Padshii_2_skill_stance takes nothing returns nothing
    set gg_trg_Padshii_2_skill_stance=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_2_skill_stance, EVENT_PLAYER_UNIT_SPELL_FINISH)
    call TriggerAddCondition(gg_trg_Padshii_2_skill_stance, Condition(function Trig_Padshii_2_skill_stanceConditions))
    call TriggerAddAction(gg_trg_Padshii_2_skill_stance, function Trig_Padshii_2_skill_stanceActions)
endfunction
