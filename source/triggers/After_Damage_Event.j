function Trig_After_Damage_EventConditions takes nothing returns boolean
    return ( ( PKG_DE_DamageEventAmount > 0.00 ) )
endfunction

function Trig_After_Damage_EventActions takes nothing returns nothing
    local integer ydl_localvar_step= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
 set ydl_localvar_step=ydl_localvar_step + 3
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
    call YDTRIGGER_SET_unit(YDLOC , GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step , 0xC303079D , PKG_DE_DamageEventTarget)
    call SaveStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52, I2S(R2I(PKG_DE_DamageEventAmount)))
    if ( ( PKG_DE_StringHash == udg_type_elemental ) ) then
        call CreateTextTagUnitBJ(LoadStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), 0.00, 11.00, 60.00, 60.00, 100.00, 0)
        call SetTextTagPos(bj_lastCreatedTextTag, GetUnitX(PKG_DE_DamageEventTarget) - 32.00, GetUnitY(PKG_DE_DamageEventTarget), GetRandomReal(- 32.00, 10.00))
        call SetTextTagVelocityBJ(GetLastCreatedTextTag(), GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
        call SetTextTagPermanent(GetLastCreatedTextTag(), false)
        call SetTextTagLifespan(GetLastCreatedTextTag(), 2.70)
        call SetTextTagFadepoint(GetLastCreatedTextTag(), 1.10)
    else
        if ( ( GetOwningPlayer(PKG_DE_DamageEventTarget) == Player(PLAYER_NEUTRAL_AGGRESSIVE) ) ) then
            call CreateTextTagUnitBJ(LoadStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), 0.00, udg_TextSize_dmg, 100.00, 30.00, 30.00, 0.00)
        else
            call CreateTextTagUnitBJ(LoadStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52), PKG_DE_DamageEventTarget, 0.00, udg_TextSize_dmg, 90.00, 90.00, 90.00, 0.00)
        endif
        call SetTextTagVelocityBJ(GetLastCreatedTextTag(), 100.00, 90.00)
        call SetTextTagPermanent(GetLastCreatedTextTag(), false)
        call SetTextTagLifespan(GetLastCreatedTextTag(), udg_Text_Duration)
        call SetTextTagFadepoint(GetLastCreatedTextTag(), 0.65)
    endif
    call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
endfunction

function InitTrig_After_Damage_Event takes nothing returns nothing
    set gg_trg_After_Damage_Event=CreateTrigger()
    call PK_DE_AfterDamageEvent(gg_trg_After_Damage_Event)
    call TriggerAddCondition(gg_trg_After_Damage_Event, Condition(function Trig_After_Damage_EventConditions))
    call TriggerAddAction(gg_trg_After_Damage_Event, function Trig_After_Damage_EventActions)
endfunction
