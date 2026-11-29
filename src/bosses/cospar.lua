do
	local function callBandits(fight)
		local boss = fight.def.unit
		local x, y, facing = GetUnitX(boss), GetUnitY(boss), GetUnitFacing(boss)
		for i, addType in ipairs({"n00J", "n00K"}) do
			local side = i == 1 and 90.00 or -90.00
			local angle = math.rad(facing + side)
			local add = fight:spawn(addType, x + 150.00 * math.cos(angle), y + 150.00 * math.sin(angle), facing)
			IssuePointOrderById(add, 851983, x, y)
		end
	end

	Boss.define{
		id = "cospar",
		type = "n000",
		level = 35,
		name = "|cff573d13Cospar|r",
		home = "gg_rct_CosparHome",
		facing = 196.71,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		phases = {
			{id = "adds", atLife = 0.50, run = callBandits},
		},
	}
end
