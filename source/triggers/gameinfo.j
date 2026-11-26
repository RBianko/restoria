function Trig_gameinfoConditions takes nothing returns boolean
    return ( ( SubStringBJ(GetEventPlayerChatString(), 2, 9) == "gameinfo" ) )
endfunction

function Trig_gameinfoActions takes nothing returns nothing
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4818")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4831")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4832")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4833")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4834")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4835")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4836")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4837")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4838")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4839")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4840")
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4841")
endfunction

function InitTrig_gameinfo takes nothing returns nothing
    set gg_trg_gameinfo=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(0), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(1), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(2), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(3), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(4), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(5), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(6), "-", false)
    call TriggerAddCondition(gg_trg_gameinfo, Condition(function Trig_gameinfoConditions))
    call TriggerAddAction(gg_trg_gameinfo, function Trig_gameinfoActions)
endfunction
