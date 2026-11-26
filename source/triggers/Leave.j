function Trig_LeaveFunc003A takes nothing returns nothing
    call RemoveUnit(GetEnumUnit())
endfunction

function Trig_LeaveActions takes nothing returns nothing
    call DisplayTimedTextToForce(GetPlayersAll(), 60.00, ( ( udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] + ( GetPlayerName(GetTriggerPlayer()) + "|r" ) ) + " left the game. |cff999999(game complexity will be adjusted)|r" ))
    set udg_VKSetup[5]=( udg_VKSetup[5] - 1 )
    call ForGroupBJ((YDWEGetUnitsOfPlayerMatchingNull((GetTriggerPlayer()) , null)), function Trig_LeaveFunc003A) // INLINED!!
    call DestroyGroup(bj_lastCreatedGroup)
endfunction

function InitTrig_Leave takes nothing returns nothing
    set gg_trg_Leave=CreateTrigger()
    call TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(0))
    call TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(1))
    call TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(2))
    call TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(3))
    call TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(4))
    call TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(5))
    call TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(6))
    call TriggerAddAction(gg_trg_Leave, function Trig_LeaveActions)
endfunction
