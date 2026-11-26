function Trig_OvoSkillsActions takes nothing returns nothing
endfunction

function InitTrig_OvoSkills takes nothing returns nothing
    set gg_trg_OvoSkills=CreateTrigger()
    call TriggerAddAction(gg_trg_OvoSkills, function Trig_OvoSkillsActions)
endfunction
