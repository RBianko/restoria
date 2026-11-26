function Trig_ovo7run6Conditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) )
endfunction

function Trig_ovo7run6Actions takes nothing returns nothing
    if ( ( udg_Sovuh7runCount <= 3 ) ) then
        set udg_Sovuh7runCount=( udg_Sovuh7runCount + 1 )
        set udg_Sovuh7run[6]=1
        set udg_Rune7owner[6]=GetTriggerUnit()
        call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________051), "Objects\\Spawnmodels\\Naga\\NagaDeath\\NagaDeath.mdl")
        call DestroyEffect(bj_lastCreatedEffect)
        call DisableTrigger(GetTriggeringTrigger())
    else
        call ConditionalTriggerExecute(gg_trg_ovo7runSkills)
    endif
endfunction

function InitTrig_ovo7run6 takes nothing returns nothing
    set gg_trg_ovo7run6=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run6 , gg_rct________________051)
    call TriggerAddCondition(gg_trg_ovo7run6, Condition(function Trig_ovo7run6Conditions))
    call TriggerAddAction(gg_trg_ovo7run6, function Trig_ovo7run6Actions)
endfunction
