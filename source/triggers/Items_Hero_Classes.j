function Trig_Items_Hero_ClassesActions takes nothing returns nothing
    set udg_ItemHeroClassCount=1
    // -------------------------
    // Новичок
    set udg_ItemHero[1]='H00G'
    set udg_ItemHeroName[1]="Druid"
    set udg_ItemHeroClass[1]='I013'
    // -------------------------
    // -------------------------
    // -------------------------
endfunction

function InitTrig_Items_Hero_Classes takes nothing returns nothing
    set gg_trg_Items_Hero_Classes=CreateTrigger()
    call TriggerAddAction(gg_trg_Items_Hero_Classes, function Trig_Items_Hero_ClassesActions)
endfunction
