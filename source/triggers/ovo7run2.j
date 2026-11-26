function Trig_ovo7run2Conditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) )
endfunction

function Trig_ovo7run2Actions takes nothing returns nothing
    if ( ( udg_Sovuh7runCount <= 3 ) ) then
        set udg_Sovuh7runCount=( udg_Sovuh7runCount + 1 )
        set udg_Sovuh7run[2]=1
        set udg_Rune7owner[2]=GetTriggerUnit()
        call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________047), "Abilities\\Spells\\Human\\Invisibility\\InvisibilityTarget.mdl")
        call DestroyEffect(bj_lastCreatedEffect)
        call DisableTrigger(GetTriggeringTrigger())
    else
        call ConditionalTriggerExecute(gg_trg_ovo7runSkills)
    endif
endfunction

function InitTrig_ovo7run2 takes nothing returns nothing
    set gg_trg_ovo7run2=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run2 , gg_rct________________047)
    call TriggerAddCondition(gg_trg_ovo7run2, Condition(function Trig_ovo7run2Conditions))
    call TriggerAddAction(gg_trg_ovo7run2, function Trig_ovo7run2Actions)
endfunction
