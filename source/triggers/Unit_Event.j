function Trig_Unit_EventActions takes nothing returns nothing
    //  
    // Functionality credits go to Nestharus (for vJass UnitEvent) and grim001 (for AutoEvents)
    //  
    if udg_DEvAbility == 0 then
    //  
    // Copy Death Event Ability from Object Editor, then set DEvAbility to it as follows
    //  
    set udg_DEvAbility='A002'
    //  
        call ExecuteFunc("InitDeathEvent")
    endif
    if ( ( udg_UnitIndexEvent == 1.00 ) ) then
        call UnitAddAbilityBJ(udg_DEvAbility, udg_UDexUnits[udg_UDex])
        call UnitMakeAbilityPermanent(udg_UDexUnits[udg_UDex], true, udg_DEvAbility)
        call UnitAddAbilityBJ(udg_DEvAbilityTemp, udg_UDexUnits[udg_UDex])
        set udg_DEvBlock[udg_UDex]=true
        set udg_IsUnitAlive[udg_UDex]=true
        call ExecuteFunc("DEvCheckDeathProxy")
    else
        set udg_IsUnitAlive[udg_UDex]=false
        set udg_IsUnitReincarnating[udg_UDex]=false
        set udg_DEvRemoved[udg_UDex]=false
        if ( ( udg_CargoTransportUnit[udg_UDex] != null ) ) then
            call ExecuteFunc("CEvFireUnload")
        else
        endif
        if udg_CargoTransportGroup[udg_UDex] != null then
            call DestroyGroup(udg_CargoTransportGroup[udg_UDex])
            set udg_CargoTransportGroup[udg_UDex]=null
        endif
    endif
    endfunction
     
    function CEvFireUnload takes nothing returns nothing
    call GroupRemoveUnitSimple(udg_UDexUnits[udg_UDex], udg_CargoTransportGroup[GetUnitUserData(udg_CargoTransportUnit[udg_UDex])])
    if ( ( udg_CEvSpecial[udg_UDex] == true ) ) then
        set udg_CEvSpecial[udg_UDex]=false
        set udg_CEvNext[udg_CEvPrev[udg_UDex]]=udg_CEvNext[udg_UDex]
        set udg_CEvPrev[udg_CEvNext[udg_UDex]]=udg_CEvPrev[udg_UDex]
        set udg_CEvPrev[udg_UDex]=0
        if ( ( udg_CEvNext[0] == 0 ) ) then
            call PauseTimerBJ(true, udg_CEvUnloadTimer)
        else
        endif
    else
    endif
    set udg_CEvBlock[udg_UDex]=true
    set udg_CargoEvent=0.00
    set udg_CargoEvent=2.00
    set udg_CargoEvent=0.00
    set udg_CEvBlock[udg_UDex]=false
        if not IsUnitLoaded(udg_UDexUnits[udg_UDex]) or IsUnitType(udg_CargoTransportUnit[udg_UDex], UNIT_TYPE_DEAD) or GetUnitTypeId(udg_CargoTransportUnit[udg_UDex]) == 0 then
    set udg_CargoTransportUnit[udg_UDex]=null
        endif
    endfunction
     
    function DEvOnDeath takes nothing returns boolean
        local integer pdex= udg_UDex
    set udg_UDex=GetUnitUserData(GetTriggerUnit())
    if ( ( udg_UDex != 0 ) ) then
        set udg_IsUnitAlive[udg_UDex]=false
        set udg_DeathEvent=0.00
        set udg_DeathEvent=1.00
        set udg_DeathEvent=0.00
        if ( ( udg_CargoTransportUnit[udg_UDex] != null ) ) then
            call CEvFireUnload()
        else
        endif
    else
    endif
        set udg_UDex=pdex
        return false
    endfunction
     
    function DEvCheckDeath takes nothing returns nothing
    set udg_UDex=udg_DEvList[0]
    set udg_DEvList[0]=0
        loop
            exitwhen udg_UDex == 0
    if ( ( udg_DEvBlock[udg_UDex] == true ) ) then
        set udg_DEvBlock[udg_UDex]=false
    else
        if ( ( udg_IsUnitAlive[udg_UDex] == true ) ) then
            set udg_IsUnitAlive[udg_UDex]=false
            set udg_IsUnitReincarnating[udg_UDex]=true
            set udg_DeathEvent=0.50
            set udg_DeathEvent=0.00
        else
        endif
    endif
    set udg_UDex=udg_DEvList[udg_UDex]
        endloop
    endfunction
     
    function DEvCheckDeathProxy takes nothing returns nothing
    if ( ( udg_DEvList[0] == 0 ) ) then
        call TimerStart(udg_DEvTimer, 0, false, function DEvCheckDeath)
    else
    endif
    set udg_DEvList[udg_UDex]=udg_DEvList[0]
    set udg_DEvList[0]=udg_UDex
    endfunction
     
    function DEvOnOrder takes nothing returns boolean
        local integer pdex= udg_UDex
    set udg_UDex=GetUnitUserData(GetFilterUnit())
    if ( ( udg_UDex != 0 ) ) then
        if ( ( GetUnitAbilityLevelSwapped(udg_DEvAbility, udg_UDexUnits[udg_UDex]) == 0 ) ) then
            if ( ( udg_DEvRemoved[udg_UDex] == false ) ) then
                set udg_DEvRemoved[udg_UDex]=true
                set udg_DeathEvent=0.00
                set udg_DeathEvent=3.00
                set udg_DeathEvent=0.00
            else
            endif
        else
            if ( ( udg_IsUnitAlive[udg_UDex] == false ) ) then
                set udg_IsUnitAlive[udg_UDex]=true
                set udg_DeathEvent=0.00
                set udg_DeathEvent=2.00
                set udg_DeathEvent=0.00
                set udg_IsUnitReincarnating[udg_UDex]=false
            else
                if IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_DEAD) then
                if ( ( udg_DEvBlock[udg_UDex] == true ) ) then
                    set udg_IsUnitAlive[udg_UDex]=false
                    set udg_DeathEvent=0.00
                    set udg_DeathEvent=1.00
                    set udg_DeathEvent=0.00
                else
                    if ( ( udg_CEvSpecial[udg_UDex] == true ) and ( IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_HERO) == true ) ) then
                    else
                        call DEvCheckDeathProxy()
                    endif
                endif
                else
                if ( ( GetUnitAbilityLevelSwapped(udg_DEvAbilityTemp, udg_UDexUnits[udg_UDex]) == 0 ) ) then
                    call UnitAddAbilityBJ(udg_DEvAbilityTemp, udg_UDexUnits[udg_UDex])
                    set udg_UnitTypeEvent=0.00
                    set udg_UnitTypeEvent=1.00
                    set udg_UnitTypeEvent=0.00
                else
                endif
                endif
            endif
        endif
        if udg_CargoTransportUnit[udg_UDex] != null and not udg_CEvBlock[udg_UDex] and not IsUnitLoaded(udg_UDexUnits[udg_UDex]) or IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_DEAD) then
            call CEvFireUnload()
        endif
    else
    endif
        set udg_UDex=pdex
        return false
    endfunction
     
    function CEvUnloadChecker takes nothing returns nothing
    set udg_UDex=udg_CEvNext[0]
        loop
            exitwhen udg_UDex == 0
    if ( ( IsUnitLoadedBJ(udg_UDexUnits[udg_UDex]) == false ) ) then
        call CEvFireUnload()
    else
    endif
    set udg_UDex=udg_CEvNext[udg_UDex]
        endloop
    endfunction
     
    function CEvStartChecker takes nothing returns nothing
    if ( ( udg_CEvNext[0] == 0 ) ) then
        call TimerStart(udg_CEvUnloadTimer, 0.03125, true, function CEvUnloadChecker)
    else
    endif
    set udg_CEvSpecial[udg_UDex]=true
    set udg_CEvPrev[udg_CEvNext[0]]=udg_UDex
    set udg_CEvNext[udg_UDex]=udg_CEvNext[0]
    set udg_CEvNext[0]=udg_UDex
    endfunction
     
    function CEvOnLoad takes nothing returns boolean
        local integer pdex= udg_UDex
        local integer l__udg_TempInteger
    set udg_UDex=GetUnitUserData(GetTriggerUnit())
    if ( ( udg_UDex != 0 ) ) then
        if ( ( udg_CargoTransportUnit[udg_UDex] != null ) ) then
            call CEvFireUnload()
        else
        endif
        if ( ( udg_IsUnitAlive[udg_UDex] == false ) ) then
            call CEvStartChecker()
        else
        endif
        set udg_CargoTransportUnit[udg_UDex]=GetTransportUnitBJ()
        set l__udg_TempInteger=GetUnitUserData(udg_CargoTransportUnit[udg_UDex])
        if udg_CargoTransportGroup[l__udg_TempInteger] == null then
            set udg_CargoTransportGroup[l__udg_TempInteger]=CreateGroup()
        endif
        call GroupAddUnitSimple(udg_UDexUnits[udg_UDex], udg_CargoTransportGroup[l__udg_TempInteger])
        set udg_CargoEvent=0.00
        set udg_CargoEvent=1.00
        set udg_CargoEvent=0.00
    else
    endif
        set udg_UDex=pdex
        return false
    endfunction
     
    function CEvOnPause takes nothing returns boolean
        local integer pdex= udg_UDex
    set udg_UDex=GetUnitUserData(GetFilterUnit())
    if ( ( IsUnitPausedBJ(udg_UDexUnits[udg_UDex]) == true ) and ( udg_CargoTransportUnit[udg_UDex] != null ) and ( udg_CEvSpecial[udg_UDex] == false ) ) then
        call CEvStartChecker()
    else
    endif
        set udg_UDex=pdex
        return false
    endfunction
     
    function InitDeathEvent takes nothing returns nothing
        local integer i= 15
        local player p
        local trigger d= CreateTrigger()
        local trigger l= CreateTrigger()
        local trigger t= GetTriggeringTrigger()
        local boolexpr o= Filter(function DEvOnOrder)
        local boolexpr u= Filter(function CEvOnPause)
        call TriggerAddCondition(d, Filter(function DEvOnDeath))
        call TriggerAddCondition(l, Filter(function CEvOnLoad))
        loop
            set p=Player(i)
            call SetPlayerAbilityAvailable(p, udg_DEvAbility, false)
            call SetPlayerAbilityAvailable(p, udg_DEvAbilityTemp, false)
            call TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_ORDER, o)
            call TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, u)
            call TriggerRegisterPlayerUnitEvent(d, p, EVENT_PLAYER_UNIT_DEATH, null)
            call TriggerRegisterPlayerUnitEvent(l, p, EVENT_PLAYER_UNIT_LOADED, null)
            exitwhen i == 0
            set i=i - 1
        endloop
        set d=null
        set l=null
        set o=null
        set p=null
        set t=null
        set u=null
        call DestroyGroup(udg_CargoTransportGroup[0])
        set udg_CargoTransportGroup[0]=null
endfunction

function InitTrig_Unit_Event takes nothing returns nothing
    set gg_trg_Unit_Event=CreateTrigger()
    call TriggerRegisterVariableEvent(gg_trg_Unit_Event, "udg_UnitIndexEvent", EQUAL, 1.00)
    call TriggerRegisterVariableEvent(gg_trg_Unit_Event, "udg_UnitIndexEvent", EQUAL, 2.00)
    call TriggerAddAction(gg_trg_Unit_Event, function Trig_Unit_EventActions)
endfunction
