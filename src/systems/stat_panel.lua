StatPanel = {
	TICK = 1.00,
	-- Item abilities by base, kept equal to war3map.w3a by tests/stat_panel_abilities_test.py.
	LIFE_REGEN = {"Arel", "A02L", "A05L", "A05Q", "A065", "A06P", "A581", "A593", "A5I8", "A5IJ"},
	MANA_REGEN = {"AIrm", "A05N", "A069", "A077", "A3R2", "A5IM"},
	ATTACK_SPEED = {
		"AIsx", "A01U", "A03I", "A03U", "A060", "A061", "A06B", "A06E", "A06G", "A06U", "A597", "A5IB", "A5IC", "A5ID",
		"A5IP",
	},
}

do
	local R = StatPanelRules
	local open = {}
	local refreshes = {}
	local models = {}
	local pending = {}
	local owns = {}
	local kinds = nil

	local function kindOf(id)
		if kinds == nil then
			kinds = {}
			for kind, list in pairs({life = StatPanel.LIFE_REGEN, mana = StatPanel.MANA_REGEN, speed = StatPanel.ATTACK_SPEED}) do
				for i = 1, #list do
					kinds[FourCC(list[i])] = kind
				end
			end
		end
		return kinds[id]
	end

	-- Every copy counts: an ability two items give is listed twice.
	function StatPanel.itemBonuses(unit)
		local life, mana, speed = 0, 0, 0
		local i = 0
		while true do
			local ability = BlzGetUnitAbilityByIndex(unit, i)
			if ability == nil then
				break
			end
			local id = BlzGetAbilityId(ability)
			local kind = kindOf(id)
			local level = kind ~= nil and GetUnitAbilityLevel(unit, id) or 0
			if level > 0 then
				if kind == "life" then
					life = life + BlzGetAbilityIntegerLevelField(ability, ABILITY_ILF_HIT_POINTS_REGENERATED_PER_SECOND, level - 1)
				elseif kind == "mana" then
					mana = mana + BlzGetAbilityRealLevelField(ability, ABILITY_RLF_MANA_REGENERATION_BONUS_AS_FRACTION_OF_NORMAL, level - 1)
				else
					speed = speed + BlzGetAbilityRealLevelField(ability, ABILITY_RLF_ATTACK_SPEED_INCREASE_ISX1, level - 1)
				end
			end
			i = i + 1
		end
		return life, mana, speed
	end

	function StatPanel.blockChance(hero)
		local chance = HeroPassives.blockChance(hero)
		if SoulWarden.mode(hero) == "bear" then
			chance = math.max(chance, SoulWarden.blockChance(hero))
		end
		return chance / 100
	end

	local function alive(unit)
		return unit ~= nil and GetUnitTypeId(unit) ~= 0
	end

	function StatPanel.input(hero)
		if not alive(hero) then
			return nil
		end
		local lifeFlat, manaPercent, speed = StatPanel.itemBonuses(hero)
		local stats = {}
		for i = 1, #R.STATS do
			stats[R.STATS[i]] = Stats.get(hero, R.STATS[i])
		end
		return {
			str = GetHeroStr(hero, true),
			agi = GetHeroAgi(hero, true),
			int = GetHeroInt(hero, true),
			strBase = GetHeroStr(hero, false),
			agiBase = GetHeroAgi(hero, false),
			intBase = GetHeroInt(hero, false),
			primary = BlzGetUnitIntegerField(hero, UNIT_IF_PRIMARY_ATTRIBUTE),
			life = BlzGetUnitMaxHP(hero),
			mana = BlzGetUnitMaxMana(hero),
			lifeRegenRate = BlzGetUnitRealField(hero, UNIT_RF_HIT_POINTS_REGENERATION_RATE),
			manaRegenRate = BlzGetUnitRealField(hero, UNIT_RF_MANA_REGENERATION),
			lifeRegenFlat = lifeFlat,
			manaRegenPercent = manaPercent,
			damageBase = BlzGetUnitBaseDamage(hero, 0),
			damageDelta = UnitDeltas.total(hero, "baseDamage"),
			dice = BlzGetUnitDiceNumber(hero, 0),
			sides = BlzGetUnitDiceSides(hero, 0),
			attackBonus = Stats.attackBonus(hero),
			cooldown = BlzGetUnitAttackCooldown(hero, 0),
			baseCooldown = UnitDeltas.base(hero, "attackCooldown"),
			attackSpeed = speed,
			armor = BlzGetUnitArmor(hero),
			moveSpeed = GetUnitMoveSpeed(hero),
			defaultMoveSpeed = GetUnitDefaultMoveSpeed(hero),
			block = StatPanel.blockChance(hero),
			stats = stats,
			own = owns[hero],
		}
	end

	function StatPanel.own(hero)
		return owns[hero]
	end

	local function heroOf(p)
		return udg_HeroPlayer[GetPlayerId(p) + 1]
	end

	function StatPanel.refresh(p)
		local id = GetPlayerId(p)
		if not open[id] then
			return
		end
		local hero = heroOf(p)
		local model = R.model(StatPanel.input(hero))
		models[id] = model
		refreshes[id] = (refreshes[id] or 0) + 1
		StatPanelPanel.render(p, model)
	end

	-- Natives still count an item inside its own drop event, so changes are read a moment later.
	local function later(p)
		local id = GetPlayerId(p)
		if not open[id] or pending[id] then
			return
		end
		pending[id] = true
		local t = CreateTimer()
		TimerStart(t, 0.00, false, function()
			DestroyTimer(t)
			pending[id] = nil
			StatPanel.refresh(p)
		end)
	end

	local function changed(unit)
		local p = GetOwningPlayer(unit)
		if heroOf(p) == unit then
			later(p)
		end
	end

	function StatPanel.show(p)
		open[GetPlayerId(p)] = true
		StatPanel.refresh(p)
	end

	function StatPanel.hide(p)
		open[GetPlayerId(p)] = false
		StatPanelPanel.hide(p)
	end

	function StatPanel.toggle(p)
		if open[GetPlayerId(p)] then
			StatPanel.hide(p)
		else
			StatPanel.show(p)
		end
	end

	function StatPanel.isOpen(p)
		return open[GetPlayerId(p)] == true
	end

	function StatPanel.refreshes(p)
		return refreshes[GetPlayerId(p)] or 0
	end

	function StatPanel.model(p)
		return models[GetPlayerId(p)]
	end

	local function tick()
		for id = 0, bj_MAX_PLAYERS - 1 do
			if open[id] then
				StatPanel.refresh(Player(id))
			end
		end
	end

	local function indexed()
		local u = GetIndexedUnit()
		if IsUnitType(u, UNIT_TYPE_HERO) and GetPlayerController(GetOwningPlayer(u)) == MAP_CONTROL_USER then
			owns[u] = R.own({
				life = BlzGetUnitMaxHP(u),
				mana = BlzGetUnitMaxMana(u),
				armor = BlzGetUnitArmor(u),
				str = GetHeroStr(u, true),
				int = GetHeroInt(u, true),
			})
			later(GetOwningPlayer(u))
		end
	end

	function StatPanel.init()
		OnUnitIndex(indexed)
		OnUnitDeindex(function()
			owns[GetIndexedUnit()] = nil
		end)
		Items.onChanged(changed)
		Events.onUnit(EVENT_PLAYER_HERO_LEVEL, changed)
		Events.onPlayerChat("-stats", true, StatPanel.toggle)
		StatPanelPanel.init(StatPanel.toggle, StatPanel.hide)
		TimerStart(CreateTimer(), StatPanel.TICK, true, tick)
	end
end
