function Trig_ovo7run7Conditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) )
endfunction

function Trig_ovo7run7Actions takes nothing returns nothing
    if ( ( udg_Sovuh7runCount <= 3 ) ) then
        set udg_Sovuh7runCount=( udg_Sovuh7runCount + 1 )
        set udg_Sovuh7run[7]=1
        set udg_Rune7owner[7]=GetTriggerUnit()
        call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________052), "Abilities\\Spells\\Other\\Monsoon\\MonsoonBoltTarget.mdl")
        call DestroyEffect(bj_lastCreatedEffect)
        call DisableTrigger(GetTriggeringTrigger())
    else
        call ConditionalTriggerExecute(gg_trg_ovo7runSkills)
    endif
endfunction

function InitTrig_ovo7run7 takes nothing returns nothing
    set gg_trg_ovo7run7=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run7 , gg_rct________________052)
    call TriggerAddCondition(gg_trg_ovo7run7, Condition(function Trig_ovo7run7Conditions))
    call TriggerAddAction(gg_trg_ovo7run7, function Trig_ovo7run7Actions)
endfunction
