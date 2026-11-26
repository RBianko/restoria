//TESH.scrollpos=0
//TESH.alwaysfold=0
/*****************************************************************************
*
*    RegisterNativeEvent v1.0.0.0
*       by Bannar aka Spinnaker
*
*    Storage of trigger handles for native events.
*
******************************************************************************
*    
*    Optional requirements:
*
*       Table by Bribe
*          hiveworkshop.com/forums/jass-resources-412/snippet-new-table-188084/
*
******************************************************************************
*
*    Important:
*
*       Avoid using TriggerSleepAction within functions registered
*       Destroy native event trigger on your own responsibility
*
******************************************************************************
*    
*    Functions:
*
*       function IsNativeEventRegistered takes integer whichIndex, integer eventId returns boolean
*          whether index whichIndex has already been attached to event with id eventId
*
*       function RegisterNativeEvent takes integer whichIndex, integer eventId returns boolean
*          attaches index whichIndex to eventId if it hasn't been attached already and creates new trigger handle if needed
*
*       function GetNativeEventTrigger takes integer eventId returns trigger
*          retrieves trigger handle for event with id eventId
*
*****************************************************************************/
library RegisterNativeEvent uses optional Table

    globals
        private trigger array triggers
    endglobals

    private module NativeEventInit
        private static method onInit takes nothing returns nothing
            static if LIBRARY_Table then
                set table = TableArray[122]
            endif
        endmethod
    endmodule

    private struct NativeEvent extends array
        static if LIBRARY_Table then
            static TableArray table
        else
            static hashtable table = InitHashtable()
        endif

        // 122 native events, unfortunatelly ids are not continuous
        static method operator[] takes integer eventId returns integer
            if ( eventId > 286 ) then
                return eventId - 174
            elseif ( eventId > 259 ) then
                return eventId - 165
            elseif ( eventId > 91 ) then
                return eventId - 164
            endif
            return eventId
        endmethod

        implement NativeEventInit
    endstruct

    private function RegisterEvent takes integer whichIndex, integer eventId returns nothing
        static if LIBRARY_Table then
            set NativeEvent.table[NativeEvent[eventId]].integer[whichIndex] = eventId
        else
            call SaveInteger(NativeEvent.table, NativeEvent[eventId], whichIndex, eventId)
        endif
    endfunction

    function IsNativeEventRegistered takes integer whichIndex, integer eventId returns boolean
        static if LIBRARY_Table then
            return NativeEvent.table[NativeEvent[eventId]].has(whichIndex)
        else
            return HaveSavedInteger(NativeEvent.table, NativeEvent[eventId], whichIndex)
        endif
    endfunction

    function RegisterNativeEvent takes integer whichIndex, integer eventId returns boolean
        if not IsNativeEventRegistered(whichIndex, eventId) then
            call RegisterEvent(whichIndex, eventId)
            if ( triggers[eventId] == null ) then
                set triggers[eventId] = CreateTrigger()
            endif
            return true
        endif
        return false
    endfunction

    function GetNativeEventTrigger takes integer eventId returns trigger
        return triggers[eventId]
    endfunction

endlibrary