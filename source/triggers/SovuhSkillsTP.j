function Trig_SovuhSkillsTPConditions takes nothing returns boolean
    return ( ( udg_BossPhase[2] == 1 ) )
endfunction

function Trig_SovuhSkillsTPActions takes nothing returns nothing
    set udg_SovuhPoint=GetUnitLoc(gg_unit_n008_0180)
    call SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________110))
    call AddSpecialEffectLocBJ(udg_SovuhPoint, "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call TriggerSleepAction(0.50)
    call CreateNUnitsAtLoc(1, 'n00X', Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_SovuhPoint, bj_UNIT_FACING)
    set udg_RandomNumber=GetRandomInt(1, 5)
    call TriggerSleepAction(1.00)
    if ( ( udg_RandomNumber == 1 ) ) then
        call SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________091))
        call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________091), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
        call DestroyEffect(bj_lastCreatedEffect)
    else
        if ( ( udg_RandomNumber == 2 ) ) then
            call SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________092))
            call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________092), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
            call DestroyEffect(bj_lastCreatedEffect)
        else
            if ( ( udg_RandomNumber == 3 ) ) then
                call SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________093))
                call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________093), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
                call DestroyEffect(bj_lastCreatedEffect)
            else
                if ( ( udg_RandomNumber == 4 ) ) then
                    call SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________094))
                    call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________094), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
                    call DestroyEffect(bj_lastCreatedEffect)
                else
                    if ( ( udg_RandomNumber == 5 ) ) then
                        call SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________095))
                        call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________095), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
                        call DestroyEffect(bj_lastCreatedEffect)
                    else
                    endif
                endif
            endif
        endif
    endif
endfunction

function InitTrig_SovuhSkillsTP takes nothing returns nothing
    set gg_trg_SovuhSkillsTP=CreateTrigger()
    call TriggerAddCondition(gg_trg_SovuhSkillsTP, Condition(function Trig_SovuhSkillsTPConditions))
    call TriggerAddAction(gg_trg_SovuhSkillsTP, function Trig_SovuhSkillsTPActions)
endfunction
