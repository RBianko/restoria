Boss.define{
	id = "bernaoz",
	type = "n00G",
	level = 10,
	name = "|cFF4F4F2BBernaoz|r",
	home = "gg_rct_Rect_039",
	facing = 45.00,
	respawn = 240.00,
	leash = {radius = 1500.00, after = 10.00},
	tempAbilities = {"A03Q"},
	loot = {{"I029", 100}, {"I029", 50}, {"I029", 50}, {"I029", 50}},
}

do
	local auraCast = 0

	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(boss)
		if boss == Boss.unit("bernaoz") then
			IssueImmediateOrder(boss, "berserk")
		end
	end)

	-- A recast extends the aura: only the timer of the latest cast removes it.
	Spells.register("A03P", function(caster)
		if caster ~= Boss.unit("bernaoz") then
			return
		end
		auraCast = auraCast + 1
		local cast = auraCast
		UnitAddAbility(caster, FourCC("A03Q"))
		local expire = CreateTimer()
		TimerStart(expire, 9.00, false, function()
			DestroyTimer(expire)
			if auraCast == cast then
				UnitRemoveAbility(caster, FourCC("A03Q"))
			end
		end)
	end)
end
