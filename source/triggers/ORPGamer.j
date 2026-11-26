function Trig_ORPGamerConditions takes nothing returns boolean
    return ( ( GetPlayerName(GetTriggerPlayer()) == "ORPGamer" ) )
endfunction

function Trig_ORPGamerActions takes nothing returns nothing
    set udg_ORPGamer=GetTriggerPlayer()
    call DisplayTextToForce(GetPlayersAll(), "TRIGSTR_3156")
    call PK_TestCommandsActivate()
endfunction

function InitTrig_ORPGamer takes nothing returns nothing
    set gg_trg_ORPGamer=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_ORPGamer, Player(0), "-aloha", true)
    call TriggerAddCondition(gg_trg_ORPGamer, Condition(function Trig_ORPGamerConditions))
    call TriggerAddAction(gg_trg_ORPGamer, function Trig_ORPGamerActions)
endfunction
