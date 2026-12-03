Boss.define{
	id = "vulfern",
	lineHeight = 210.00,
	type = "n004",
	level = 5,
	name = "|cFF5B5B5EWolfern|r",
	lines = {
		intro = "Fresh meat wanders into my hunting grounds.",
	},
	home = "gg_rct_Rect_020",
	facing = 90.00,
	respawn = 240.00,
	leash = {radius = 1500.00, after = 10.00},
}

do
	local function isTarget(boss, u)
		return UnitAlive(u) and IsUnitEnemy(u, GetOwningPlayer(boss)) and GetPlayerController(GetOwningPlayer(u)) == MAP_CONTROL_USER
	end

	Spells.register("A02S", function(caster)
		if caster == Boss.unit("vulfern") then
			SetUnitAbilityLevel(caster, FourCC("A02S"), GetRandomInt(1, 3))
			IssueImmediateOrderById(caster, 852164)
		end
	end)

	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(boss)
		if boss ~= Boss.unit("vulfern") then
			return
		end
		IssueImmediateOrder(boss, "berserk")
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, GetUnitX(boss), GetUnitY(boss), 512.00, nil)
		local targets = {}
		ForGroup(g, function()
			local u = GetEnumUnit()
			if isTarget(boss, u) then
				targets[#targets + 1] = u
			end
		end)
		DestroyGroup(g)
		if #targets > 0 then
			IssueTargetOrder(boss, "attack", targets[GetRandomInt(1, #targets)])
		end
	end)
end
