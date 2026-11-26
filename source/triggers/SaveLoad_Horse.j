function Trig_SaveLoad_HorseActions takes nothing returns nothing
    call SetUnitColor(gg_unit_h02J_0161, PLAYER_COLOR_RED)
    call SetUnitColor(gg_unit_h02J_0254, PLAYER_COLOR_BLUE)
    call SetUnitColor(gg_unit_h02J_0272, PLAYER_COLOR_CYAN)
    call SetUnitColor(gg_unit_h02J_0462, PLAYER_COLOR_PURPLE)
    call SetUnitColor(gg_unit_h02J_0750, PLAYER_COLOR_YELLOW)
    call SetUnitColor(gg_unit_h02J_0753, PLAYER_COLOR_ORANGE)
    call SetUnitColor(gg_unit_h02J_0759, PLAYER_COLOR_GREEN)
endfunction

function InitTrig_SaveLoad_Horse takes nothing returns nothing
    set gg_trg_SaveLoad_Horse=CreateTrigger()
    call TriggerAddAction(gg_trg_SaveLoad_Horse, function Trig_SaveLoad_HorseActions)
endfunction
