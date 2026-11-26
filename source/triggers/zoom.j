function Trig_zoomActions takes nothing returns nothing
    local integer ydl_localvar_step= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
 set ydl_localvar_step=ydl_localvar_step + 3
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
    call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x13B436D5, 1000)
    call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA8E3A26B, 2500)
    if ( ( SubStringBJ(GetEventPlayerChatString(), 2, 4) == "zm" ) ) then
        call SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, 2200.00, 1.00)
        if ( ( udg_VKSetup[4] >= 1 ) ) then
            set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
            call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00Camera distance:|r  2200" ))
            call DestroyForce(udg_TempForce)
        else
        endif
    else
    endif
    if ( ( SubStringBJ(GetEventPlayerChatString(), 2, 6) == "zoom " ) ) then
        if ( ( S2I(SubStringBJ(GetEventPlayerChatString(), 7, 11)) >= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x13B436D5) ) and ( S2I(SubStringBJ(GetEventPlayerChatString(), 7, 11)) <= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA8E3A26B) ) ) then
            call SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, S2R(SubStringBJ(GetEventPlayerChatString(), 7, 11)), 1.00)
            if ( ( udg_VKSetup[4] >= 1 ) ) then
                set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00Camera distance:|r  " + SubStringBJ(GetEventPlayerChatString(), 7, 11) ))
                call DestroyForce(udg_TempForce)
            else
            endif
        else
            if ( ( S2I(SubStringBJ(GetEventPlayerChatString(), 7, 8)) == 1 ) ) then
                call ResetToGameCameraForPlayer(GetTriggerPlayer(), 1.00)
                if ( ( udg_VKSetup[4] >= 1 ) ) then
                    set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                    call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00Camera distance:|r  default" ))
                    call DestroyForce(udg_TempForce)
                else
                endif
            else
                if ( ( udg_VKSetup[4] >= 1 ) ) then
                    set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                    call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00Camera distance:|r  not valid distance" ))
                    call DestroyForce(udg_TempForce)
                else
                endif
            endif
        endif
        call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
        return
    else
    endif
    call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
endfunction

function InitTrig_zoom takes nothing returns nothing
    set gg_trg_zoom=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(0), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(1), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(2), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(3), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(4), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(5), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(6), "-", false)
    call TriggerAddAction(gg_trg_zoom, function Trig_zoomActions)
endfunction
