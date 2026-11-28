do
	-- The preplaced boss drops I019 from its generated drop table, which is destroyed after its first death.
	local respawned = {}

	local function say(boss, text)
		local tag = CreateTextTagUnitBJ(text, boss, 0, 10, 100.00, 100, 100.00, 0)
		SetTextTagVelocityBJ(tag, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 5.00)
		SetTextTagFadepoint(tag, 4.00)
	end

	local function wave(text)
		return function(fight)
			local boss = fight.def.unit
			say(boss, text)
			local x, y = GetRectCenterX(gg_rct________________113), GetRectCenterY(gg_rct________________113)
			for _, addType in ipairs({"n010", "n00Z"}) do
				local add = fight:spawn(addType, x, y)
				IssuePointOrderById(add, 851990, GetUnitX(boss), GetUnitY(boss))
			end
		end
	end

	Boss.define{
		id = "taro",
		type = "n00N",
		name = "|cFF5A8A10Taro'zulag|r",
		home = "gg_rct_Rect_040",
		facing = 290.00,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		keepAddsOnDeath = true,
		phases = {
			-- The original 2900 was above the boss's 2515 max HP, so phase 1 never fired.
			{id = "adds1", atLife = 0.90, run = wave("|cFF5A8A10Ахахахах!! Давайте поиграем!!! |cFFD70000УБИТЬ ИХ!")},
			{id = "adds2", atHP = 1750.00, run = wave("|cFF5A8A10Вы все еще здесь?! |cFFD70000В АТАКУ!")},
			{id = "adds3", atHP = 850.00, run = wave("|cFF5A8A10А теперь, решающий бой! |cFFD70000УНИЧТОЖИТЬ!")},
		},
		onDeath = function()
			local boss = Boss.unit("taro")
			if respawned[boss] then
				respawned[boss] = nil
				UnitDropItem(boss, FourCC("I019"))
			end
			say(boss, "|cFF5A8A10Этого не может быть!..|cFFD70000 ")
			EnableTrigger(gg_trg_OpenGates)
		end,
		onRespawn = function(_, boss)
			respawned[boss] = true
		end,
	}
end
