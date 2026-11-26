function Trig_ovo7run3Conditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) )
endfunction

function Trig_ovo7run3Actions takes nothing returns nothing
    if ( ( udg_Sovuh7runCount <= 3 ) ) then
        set udg_Sovuh7runCount=( udg_Sovuh7runCount + 1 )
        set udg_Sovuh7run[3]=1
        set udg_Rune7owner[3]=GetTriggerUnit()
        call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________048), "Abilities\\Spells\\Other\\Doom\\DoomDeath.mdl")
        call DestroyEffect(bj_lastCreatedEffect)
        call DisableTrigger(GetTriggeringTrigger())
    else
        call ConditionalTriggerExecute(gg_trg_ovo7runSkills)
    endif
endfunction

function InitTrig_ovo7run3 takes nothing returns nothing
    set gg_trg_ovo7run3=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run3 , gg_rct________________048)
    call TriggerAddCondition(gg_trg_ovo7run3, Condition(function Trig_ovo7run3Conditions))
    call TriggerAddAction(gg_trg_ovo7run3, function Trig_ovo7run3Actions)
endfunction
