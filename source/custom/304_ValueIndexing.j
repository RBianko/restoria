//TESH.scrollpos=10
//TESH.alwaysfold=0
library ValueIndexing initializer Init
//===========================================================================
// Information: 
//==============
//  This is a library that allows you to get unique hashvalues for any number you like.
//  This also gives the option to be directly added to the struct, so you will have this syntax:
//  set Data['some'] = anyValue
// 
//  But you could also do it with table, right?
//  Well that's correct, but in many cases this is faster;
//  It is proven that LoadInteger is much faster than SaveInteger.
//  When you apply new data to a normal table, SaveInteger is used.
//  This system only uses SaveInteger if it hasn't created a hash yet.
//
//  But the bad thing is that you should remove the hashvalues after a while, since
//  there is a limit of 8191 unique hashnumbers. Also this is not available as a struct,
//  just as a module.
//===========================================================================
// FAQ:
// ====
//
//  1. We have a maximum of 8190 possible hashes. And there's no clearHash function.
//     Won't this break after a while?
//
//      Answer: No, it won't. If the number of hahes reach a critical point, all hashes
//              that have been in the game for longer than HASH_DECAY_TIME seconds will
//              be removed then.
//
//===========================================================================

    globals
        private constant real HASH_DECAY_TIME = 500.
        private constant integer CLEAR_HASH_COUNT = 8190
    endglobals
    
    globals
        private hashtable HashTable = InitHashtable()
        
        private integer HashNumber = 0
        private integer array HashData
        private integer array HashHash
        private integer array HashPlace
        private real array CreationTime
        
        private integer TempHashNumber = 0
        private integer array TempHashHash
        private integer array TempHashPlace
        private integer array TempHashData
        private real array TempCreationTime
        
        private integer LastHashedValue = 0
        private integer LastIndex = 0
        private real GameTime = 0.
        private timer GameTimeTimer = CreateTimer()
        private constant real GAMETIME_TIMER_INTERVAL = 30.
        private constant integer key = 0
    endglobals
    
    private function GetElapsedGameTime takes nothing returns real
        return GameTime + TimerGetElapsed(GameTimeTimer)
    endfunction
    
    private function UpdateGameTime takes nothing returns nothing
        set GameTime = GameTime + GAMETIME_TIMER_INTERVAL
    endfunction
    
    // Well, the method to do this that I use in my automatic memory leak destroyer
    // is much more efficient, but I think that's not iportant in this library,
    // because old Hashes are destroyed very rarely.
    private function DestroyHashes takes nothing returns nothing
        local real gt = GetElapsedGameTime
        local Index ind
        
        // Well, due to the nature of this system, the looking of the code sucks.
        loop
            exitwhen HashNumber == 0
            if gt - CreationTime[HashNumber] > HASH_DECAY_TIME then
                set ind = HashHash[HashNumber]
                call ind.destroy()
                call RemoveSavedInteger(HashTable,key,HashData[HashNumber])
            else
                set TempHashNumber = TempHashNumber + 1
                set TempHashData[TempHashNumber] = HashData[HashNumber]
                set TempHashHash[TempHashNumber] = HashHash[HashNumber]
                set TempHashPlace[TempHashNumber] = HashPlace[HashNumber]
                set TempCreationTime[TempHashNumber] = CreationTime[HashNumber]
            endif
            set HashData[HashNumber] = 0
            set HashHash[HashNumber] = 0
            set HashPlace[HashNumber] = 0
            set CreationTime[HashNumber] = 0.
            set HashNumber = HashNumber - 1
        endloop
        
        loop
            exitwhen TempHashNumber == 0
            set HashNumber = HashNumber + 1
            set HashData[HashNumber] = TempHashData[TempHashNumber]
            set HashHash[HashNumber] = TempHashHash[TempHashNumber]
            set HashPlace[HashNumber] = TempHashPlace[TempHashNumber]
            set TempHashData[TempHashNumber] = 0
            set TempHashNumber = TempHashNumber - 1
        endloop
        
    endfunction
    
    struct Index
        static method GetHash takes integer value returns integer
            local integer int = LoadInteger(HashTable,key,value)
            
            if int == 0 then
                set int = Index.create()
                call SaveInteger(HashTable,key,value,int)
                
                set HashNumber = HashNumber + 1
                set HashPlace[int] = HashNumber
                set HashData[HashNumber] = value
                set HashHash[HashNumber] = int
                set CreationTime[HashNumber] = GetElapsedGameTime()
                
                if HashNumber >= CLEAR_HASH_COUNT then
                    call DestroyHashes()
                endif
            endif
            
            set LastHashedValue = value
            set LastIndex = int
            
            return int
        endmethod
    endstruct
    
    function ProtectHash takes integer value returns nothing
        
        if value == LastHashedValue then
            set CreationTime[HashPlace[LastIndex]] = 999999999.
        else
            set CreationTime[HashPlace[Index.GetHash(value)]] = 999999999.
        endif
        
    endfunction
    
    function GetValueIndex takes integer value returns integer
        return Index.GetHash(value)
    endfunction
    
    private function Init takes nothing returns nothing
        call TimerStart(GameTimeTimer,GAMETIME_TIMER_INTERVAL,true,function UpdateGameTime)
    endfunction
    
module ValueIndexing
    static integer array Data
    
    static method operator []= takes integer i, integer equals returns nothing
        set .Data[Index.GetHash(i)] = equals
    endmethod
    
    static method operator [] takes integer i returns thistype
        return .Data[Index.GetHash(i)]
    endmethod
endmodule

endlibrary