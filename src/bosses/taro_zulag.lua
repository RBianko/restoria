do
	local function wave(fight)
		local boss = fight.def.unit
		local x, y = GetRectCenterX(gg_rct________________113), GetRectCenterY(gg_rct________________113)
		for _, addType in ipairs({"n010", "n00Z"}) do
			local add = fight:spawn(addType, x, y)
			IssuePointOrderById(add, 851990, GetUnitX(boss), GetUnitY(boss))
		end
	end

	Boss.define{
		id = "taro",
		lineHeight = 320.00,
		type = "n00N",
		level = 12,
		name = "|cFF5A8A10Taro'zulag|r",
		lines = {
			intro = "Another hunter? No. You are the prey.",
			death = "This... cannot be...",
			phases = {adds1 = "Ha! Let us play! Kill them!", adds2 = "Still standing? Attack!", adds3 = "Now the final fight! Destroy them!"},
		},
		home = "gg_rct_Rect_040",
		facing = 290.00,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		keepAddsOnDeath = true,
		phases = {
			-- The original 2900 was above the boss's 2515 max HP, so phase 1 never fired.
			{id = "adds1", atLife = 0.90, run = wave},
			{id = "adds2", atLife = 1750 / 2515, run = wave},
			{id = "adds3", atLife = 850 / 2515, run = wave},
		},
		onDeath = function()
			EnableTrigger(gg_trg_OpenGates)
		end,
	}
end
