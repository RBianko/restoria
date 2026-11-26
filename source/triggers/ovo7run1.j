function Trig_ovo7run1Conditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) )
endfunction

function Trig_ovo7run1Actions takes nothing returns nothing
    if ( ( udg_Sovuh7runCount <= 3 ) ) then
        set udg_Sovuh7runCount=( udg_Sovuh7runCount + 1 )
        set udg_Sovuh7run[1]=1
        set udg_Rune7owner[1]=GetTriggerUnit()
        call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________046), "Objects\\Spawnmodels\\NightElf\\EntBirthTarget\\EntBirthTarget.mdl")
        call DestroyEffect(bj_lastCreatedEffect)
        call DisableTrigger(GetTriggeringTrigger())
    else
        call ConditionalTriggerExecute(gg_trg_ovo7runSkills)
    endif
endfunction

function InitTrig_ovo7run1 takes nothing returns nothing
    set gg_trg_ovo7run1=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run1 , gg_rct________________046)
    call TriggerAddCondition(gg_trg_ovo7run1, Condition(function Trig_ovo7run1Conditions))
    call TriggerAddAction(gg_trg_ovo7run1, function Trig_ovo7run1Actions)
endfunction
