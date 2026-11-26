function Trig_ovo7run4Conditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) )
endfunction

function Trig_ovo7run4Actions takes nothing returns nothing
    if ( ( udg_Sovuh7runCount <= 3 ) ) then
        set udg_Sovuh7runCount=( udg_Sovuh7runCount + 1 )
        set udg_Sovuh7run[4]=1
        set udg_Rune7owner[4]=GetTriggerUnit()
        call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________049), "Abilities\\Spells\\Human\\ManaFlare\\ManaFlareBoltImpact.mdl")
        call DestroyEffect(bj_lastCreatedEffect)
        call DisableTrigger(GetTriggeringTrigger())
    else
        call ConditionalTriggerExecute(gg_trg_ovo7runSkills)
    endif
endfunction

function InitTrig_ovo7run4 takes nothing returns nothing
    set gg_trg_ovo7run4=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run4 , gg_rct________________049)
    call TriggerAddCondition(gg_trg_ovo7run4, Condition(function Trig_ovo7run4Conditions))
    call TriggerAddAction(gg_trg_ovo7run4, function Trig_ovo7run4Actions)
endfunction
