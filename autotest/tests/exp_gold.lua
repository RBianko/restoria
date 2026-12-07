do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 900, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 300
	end

	-- Runs fn with the scripted Exp tags, XP grants and level-up effects counted.
	local function watched(fn)
		local seen = {tags = 0, grants = {}, effects = 0}
		local natives = {
			loc = CreateTextTagLocBJ, unit = CreateTextTagUnitBJ, effect = AddSpecialEffectTarget,
			grant = ExpGold.grant, random = Drops.random,
		}
		local function countTag(native)
			return function(text, ...)
				if tostring(text):find(" Exp", 1, true) then
					seen.tags = seen.tags + 1
				end
				return native(text, ...)
			end
		end
		CreateTextTagLocBJ = countTag(natives.loc)
		CreateTextTagUnitBJ = countTag(natives.unit)
		AddSpecialEffectTarget = function(model, ...)
			if model:find("LevelupCaster", 1, true) then
				seen.effects = seen.effects + 1
			end
			return natives.effect(model, ...)
		end
		ExpGold.grant = function(hero, xp)
			seen.grants[#seen.grants + 1] = {hero = hero, xp = xp}
			return natives.grant(hero, xp)
		end
		Drops.random = function() return 101 end
		local ok, err = pcall(fn, seen)
		CreateTextTagLocBJ, CreateTextTagUnitBJ, AddSpecialEffectTarget = natives.loc, natives.unit, natives.effect
		ExpGold.grant, Drops.random = natives.grant, natives.random
		if not ok then
			error(err, 0)
		end
		return seen
	end

	AT_Test("exp_kill_one_text", function()
		local x, y = spot()
		local hero = CreateUnit(P, FourCC("H001"), x, y, 0)
		local creep = CreateUnit(AGGRO, FourCC("n001"), x + 150, y, 180)
		PauseUnit(creep, true)
		local xp = GetHeroXP(hero)
		local seen = watched(function()
			UnitDamageTarget(hero, creep, 100000, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
			AT_Check(AT_WaitUntil(function() return not UnitAlive(creep) end, 2), "creep did not die")
			AT_Wait(1)
		end)
		local mine = nil
		for _, g in ipairs(seen.grants) do
			if g.hero == hero then
				AT_Check(mine == nil, "the killer was granted XP twice")
				mine = g.xp
			end
		end
		AT_Check(mine ~= nil and mine > 0, "no scripted XP for the killer")
		AT_Log("INFO kill xp: scripted " .. mine .. ", hero gained " .. (GetHeroXP(hero) - xp) .. ", grants " .. #seen.grants .. ", Exp tags " .. seen.tags)
		AT_Equal(GetHeroXP(hero) - xp, mine, "XP gained equals the scripted grant (no engine kill XP)")
		AT_Equal(seen.tags, #seen.grants, "one Exp tag per XP grant")
		RemoveUnit(hero)
	end)

	AT_Test("exp_reward_levels_hero", function()
		local x, y = spot()
		local hero = CreateUnit(P, FourCC("H001"), x, y - 200, 0)
		local levels = 0
		local t = CreateTrigger()
		TriggerRegisterUnitEvent(t, hero, EVENT_UNIT_HERO_LEVEL)
		TriggerAddAction(t, function() levels = levels + 1 end)
		local seen = watched(function()
			ExpGold.reward(hero, 500)
		end)
		DestroyTrigger(t)
		AT_Log("INFO reward 500 xp: level " .. GetHeroLevel(hero) .. ", level events " .. levels)
		AT_Equal(GetHeroXP(hero), 500, "reward XP")
		AT_Check(GetHeroLevel(hero) > 1 and levels >= 1, "level events " .. levels .. " for level " .. GetHeroLevel(hero))
		AT_Log("FACT add_hero_xp_multi_level_events = " .. levels .. " event(s) for levels 1 -> " .. GetHeroLevel(hero))
		AT_Equal(seen.effects, 1, "one level-up effect")
		AT_Equal(seen.tags, 1, "one Exp tag")
		seen = watched(function()
			ExpGold.reward(hero, 1)
		end)
		AT_Equal(seen.effects, 0, "no level-up effect without a level")
		AT_Equal(seen.tags, 1, "one Exp tag for a small reward")
		RemoveUnit(hero)
	end)
end
