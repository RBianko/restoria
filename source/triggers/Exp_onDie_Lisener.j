function Trig_Exp_onDie_LisenerConditions takes nothing returns boolean
    return ( ( IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == false ) and ( GetOwningPlayer(GetDyingUnit()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) ) and ( GetUnitTypeId(GetDyingUnit()) != 'n00X' ) and ( GetUnitTypeId(GetDyingUnit()) != 'n011' ) and ( GetUnitTypeId(GetDyingUnit()) != 'n012' ) and ( GetUnitTypeId(GetDyingUnit()) != 'n013' ) and ( GetUnitTypeId(GetDyingUnit()) != 'n014' ) and ( GetUnitTypeId(GetDyingUnit()) != 'n015' ) and ( GetUnitTypeId(GetDyingUnit()) != 'e002' ) and ( GetUnitTypeId(GetDyingUnit()) != 'h024' ) and ( GetUnitTypeId(GetDyingUnit()) != 'h027' ) and ( GetUnitTypeId(GetDyingUnit()) != 'h028' ) and ( GetUnitTypeId(GetDyingUnit()) != 'h026' ) and ( GetUnitTypeId(GetDyingUnit()) != 'h025' ) and ( GetUnitTypeId(GetDyingUnit()) != 'uplg' ) and ( GetUnitTypeId(GetDyingUnit()) != 'n00L' ) )
endfunction

function Trig_Exp_onDie_LisenerFunc021002003 takes nothing returns boolean
    return ( ( ( IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true ) and ( ( IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true ) and ( ( IsUnitAliveBJ(GetFilterUnit()) == true ) and ( IsUnitIllusionBJ(GetFilterUnit()) == false ) ) ) ) )
endfunction

function Trig_Exp_onDie_LisenerFunc027A takes nothing returns nothing
    if ( ( GetUnitLevel(udg_TempUnit1) == GetUnitLevel(GetEnumUnit()) ) ) then
        set udg_ExpPointR=( udg_ExpPointR * 1.00 )
    else
        if ( ( ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) + 1 ) ) or ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) - 1 ) ) ) ) then
            set udg_ExpPointR=( udg_ExpPointR * 0.95 )
        else
            if ( ( ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) + 2 ) ) or ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) - 2 ) ) ) ) then
                set udg_ExpPointR=( udg_ExpPointR * 0.90 )
            else
                if ( ( ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) + 3 ) ) or ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) - 3 ) ) ) ) then
                    set udg_ExpPointR=( udg_ExpPointR * 0.85 )
                else
                    if ( ( ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) + 4 ) ) or ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) - 4 ) ) ) ) then
                        set udg_ExpPointR=( udg_ExpPointR * 0.80 )
                    else
                        if ( ( ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) + 5 ) ) or ( GetUnitLevel(udg_TempUnit1) == ( GetUnitLevel(GetEnumUnit()) - 5 ) ) ) ) then
                            set udg_ExpPointR=( udg_ExpPointR * 0.75 )
                        else
                            set udg_ExpPointR=0.00
                        endif
                    endif
                endif
            endif
        endif
    endif
    set udg_TempInt=GetConvertedPlayerId(GetOwningPlayer(GetEnumUnit()))
    if ( ( GetUnitTypeId(GetEnumUnit()) != 'U002' ) ) then
        set udg_ExpGainINT2=R2I(udg_ExpPointR)
        call AdjustPlayerStateBJ(R2I(udg_Bounty), ConvertedPlayer(udg_TempInt), PLAYER_STATE_RESOURCE_GOLD)
        call AddHeroXPSwapped(udg_ExpGainINT2, GetEnumUnit(), true)
        if GetOwningPlayer(GetEnumUnit()) == GetLocalPlayer() then
        call CreateTextTagLocBJ(( "|cFFFFC850+" + ( I2S(R2I(udg_Bounty)) + ( " Gold" ) ) ), udg_TempPoint[2], 0, 7.00, 100.00, 100.00, 100.00, 0)
        call SetTextTagVelocityBJ(GetLastCreatedTextTag(), 80.00, 90)
        call SetTextTagPermanent(GetLastCreatedTextTag(), false)
        call SetTextTagLifespan(GetLastCreatedTextTag(), 3.00)
        call SetTextTagFadepoint(GetLastCreatedTextTag(), 2.50)
        call CreateTextTagLocBJ(( "|cFF660C6A+" + ( I2S(udg_ExpGainINT2) + ( " Exp" ) ) ), udg_TempPoint[2], 50.00, 8.00, 100.00, 100.00, 100.00, 0)
        call SetTextTagVelocityBJ(GetLastCreatedTextTag(), 80.00, 90)
        call SetTextTagPermanent(GetLastCreatedTextTag(), false)
        call SetTextTagLifespan(GetLastCreatedTextTag(), 3.00)
        call SetTextTagFadepoint(GetLastCreatedTextTag(), 2.50)
        endif
    else
    endif
endfunction

function Trig_Exp_onDie_LisenerActions takes nothing returns nothing
    set udg_TempUnit1=GetDyingUnit()
    set udg_TempPoint[2]=GetUnitLoc(udg_TempUnit1)
    // Setting the gold gained by the kill.
    if ( ( ( GetUnitLevel(udg_TempUnit1) > 0 ) and ( GetUnitLevel(udg_TempUnit1) <= 10 ) ) ) then
        set udg_Bounty=( GetRandomReal(1.00, 2.00) + ( I2R(GetUnitLevel(udg_TempUnit1)) / 2.00 ) )
    else
        if ( ( ( GetUnitLevel(udg_TempUnit1) > 10 ) and ( GetUnitLevel(udg_TempUnit1) <= 20 ) ) ) then
            set udg_Bounty=( GetRandomReal(4.00, 5.00) + ( I2R(GetUnitLevel(udg_TempUnit1)) / 1.80 ) )
        else
            if ( ( ( GetUnitLevel(udg_TempUnit1) > 20 ) and ( GetUnitLevel(udg_TempUnit1) <= 30 ) ) ) then
                set udg_Bounty=( GetRandomReal(7.00, 9.00) + ( I2R(GetUnitLevel(udg_TempUnit1)) / 1.60 ) )
            else
                if ( ( ( GetUnitLevel(udg_TempUnit1) > 30 ) and ( GetUnitLevel(udg_TempUnit1) <= 40 ) ) ) then
                    set udg_Bounty=( GetRandomReal(12.00, 15.00) + ( I2R(GetUnitLevel(udg_TempUnit1)) / 1.40 ) )
                else
                    set udg_Bounty=0.00
                    // Aaaaand until you want
                endif
            endif
        endif
    endif
    set udg_BountyExpGroup=YDWEGetUnitsInRangeOfLocMatchingNull(900.00 , udg_TempPoint[2] , Condition(function Trig_Exp_onDie_LisenerFunc021002003))
    // Setting the exp gained by the kill.
    set udg_ExpPoint=( GetRandomInt(( GetUnitLevel(udg_TempUnit1) / 2 ), GetUnitLevel(udg_TempUnit1)) + ( ( ( R2I(GetUnitStateSwap(UNIT_STATE_MAX_LIFE, udg_TempUnit1)) + R2I(GetUnitStateSwap(UNIT_STATE_MAX_MANA, udg_TempUnit1)) ) / 15 ) + ( GetUnitLevel(udg_TempUnit1) * 2 ) ) )
    set udg_ExpPointR=( I2R(udg_ExpPoint) * udg_ExpGain )
    set udg_ExpGainINT1=R2I(udg_ExpPointR)
    // Checks the level difference. If it's too big the hero don't get any exp points.
    call ForGroupBJ(udg_BountyExpGroup, function Trig_Exp_onDie_LisenerFunc027A)
    call DestroyGroup(udg_BountyExpGroup)
    call RemoveLocation(udg_TempPoint[2])
endfunction

function InitTrig_Exp_onDie_Lisener takes nothing returns nothing
    set gg_trg_Exp_onDie_Lisener=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Exp_onDie_Lisener, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_Exp_onDie_Lisener, Condition(function Trig_Exp_onDie_LisenerConditions))
    call TriggerAddAction(gg_trg_Exp_onDie_Lisener, function Trig_Exp_onDie_LisenerActions)
endfunction
