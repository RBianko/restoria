do
	local P = Player(0)

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 400, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 400
	end

	AT_Test("beginner_heroes_no_inner_fire", function()
		local x, y = spot()
		for i = 1, #Professions.baseList do
			local base = Professions.baseList[i]
			local hero = CreateUnit(P, base.id, x, y, 0)
			local a049, ainf = GetUnitAbilityLevel(hero, FourCC("A049")), GetUnitAbilityLevel(hero, FourCC("Ainf"))
			RemoveUnit(hero)
			AT_Equal(a049, 0, base.code .. " has A049 Inner Fire")
			AT_Equal(ainf, 0, base.code .. " has stock Inner Fire")
		end
	end)
end
