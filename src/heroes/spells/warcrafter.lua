Warcrafter = {
	BANNER_TIME = 12.00,
	BANNER_RANGE = 450.00,
	CLOUD_TIME = 6.00,
	CLOUD_RANGE = 250.00,
	CLOUD_HEIGHT = 350.00,
	LINK_RANGE = 600.00,
	LINK_MAX = 5,
	DRUMS_RANGE = 900.00,
	DRUMS_TIME = 12.00,
}

do
	local BANNER_AURA = FourCC("A2W4")
	local CLOUD_AURA = FourCC("A2W5")
	local CLOUD_BUFF = FourCC("B2W2")
	local BANNER_BONUS = {0.10, 0.12, 0.14, 0.16, 0.18}
	local LINK_TIME = {6.00, 8.00, 10.00, 12.00, 14.00}
	local LINK_REDUCTION = {0.00, 0.10, 0.12, 0.14, 0.16}
	local ZAP_EFFECT = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"
	local DRUMS_DUMMY = "A2W7"
	local DRUMS = "war_drums"
	local DRUMS_DAMAGE = {0.10, 0.12, 0.14}
	local LINK_EFFECT = "Abilities\\Spells\\Orc\\SpiritLink\\SpiritLinkTarget.mdl"
	local links = {}

	function Warcrafter.bannerBonus(level)
		return BANNER_BONUS[level]
	end

	function Warcrafter.linkTime(level)
		return LINK_TIME[level]
	end

	function Warcrafter.linkReduction(level)
		return LINK_REDUCTION[level]
	end

	-- available[i]: life another member can give (above 1 HP); what they cannot take stays on the target.
	function Warcrafter.split(amount, available)
		local share = amount / (#available + 1)
		local kept, taken = amount, {}
		for i = 1, #available do
			taken[i] = math.max(0.00, math.min(share, available[i]))
			kept = kept - taken[i]
		end
		return kept, taken
	end

	local function warBanner(caster, _, level, x, y)
		local zone = Zones.start({
			owner = caster, x = x, y = y, radius = Warcrafter.BANNER_RANGE, duration = Warcrafter.BANNER_TIME,
			tag = "war_banner", ward = "n2W1", data = {bonus = BANNER_BONUS[level]},
		})
		if zone.ward ~= nil then
			SetUnitAbilityLevel(zone.ward, BANNER_AURA, level)
		end
	end

	local function onBeforeBanner(event)
		local source = event.source
		if source == nil or event.amount <= 0 or IsUnitType(source, UNIT_TYPE_STRUCTURE) then
			return
		end
		local zone = Zones.covering(source, "war_banner", true)
		if zone ~= nil then
			event.amount = event.amount * (1.00 + zone.data.bonus)
		end
	end

	local function zap(caster, zone, amount)
		local list = Zones.units(zone, Targets.enemiesOf(caster))
		if #list == 0 or GetUnitTypeId(caster) == 0 then
			return
		end
		local pick = list[GetRandomInt(1, #list)].unit
		local bolt = AddLightningEx("CLPB", true, zone.x, zone.y, Warcrafter.CLOUD_HEIGHT, GetUnitX(pick), GetUnitY(pick), 60.00)
		local t = CreateTimer()
		TimerStart(t, 0.25, false, function()
			DestroyLightning(bolt)
			DestroyTimer(t)
		end)
		DestroyEffect(AddSpecialEffectTarget(ZAP_EFFECT, pick, "origin"))
		Damage.deal(caster, pick, amount, Damage.ELEMENTAL, Damage.NO_CRIT)
	end

	local function thunderCloud(caster, _, level, x, y)
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2W2"), level)
		local zone = Zones.start({
			owner = caster, x = x, y = y, radius = Warcrafter.CLOUD_RANGE, duration = Warcrafter.CLOUD_TIME, interval = 1.00,
			tag = "thunder_cloud", ward = "n2W2",
			onTick = function(z)
				zap(caster, z, amount)
			end,
			-- An aura buff outlives its removed ward by up to 2 s; the slow must end with the cloud.
			onEnd = function(z)
				local list = Targets.near(z.x, z.y, z.radius + 200.00, Targets.enemiesOf(caster))
				for i = 1, #list do
					UnitRemoveAbility(list[i].unit, CLOUD_BUFF)
				end
			end,
		})
		if zone.ward ~= nil then
			SetUnitAbilityLevel(zone.ward, CLOUD_AURA, level)
		end
	end

	function Warcrafter.linkOf(unit)
		local link = links[unit]
		if link == nil or link.ended then
			return nil
		end
		return link
	end

	local function endLink(link)
		if link.ended then
			return
		end
		link.ended = true
		for i = 1, #link.members do
			if links[link.members[i]] == link then
				links[link.members[i]] = nil
			end
		end
		for i = 1, #link.effects do
			DestroyEffect(link.effects[i])
		end
	end

	local function spiritLink(caster, _, level)
		local owner = GetOwningPlayer(caster)
		local candidates = {}
		for i = 1, 7 do
			local hero = udg_HeroPlayer[i]
			if hero ~= nil and hero ~= caster and UnitAlive(hero) and not IsUnitEnemy(hero, owner) then
				local dx, dy = GetUnitX(hero) - GetUnitX(caster), GetUnitY(hero) - GetUnitY(caster)
				local d = dx * dx + dy * dy
				if d <= Warcrafter.LINK_RANGE * Warcrafter.LINK_RANGE then
					candidates[#candidates + 1] = {unit = hero, d = d, n = #candidates}
				end
			end
		end
		Targets.sort(candidates)
		local link = {members = {caster}, reduction = LINK_REDUCTION[level], effects = {}}
		for i = 1, math.min(#candidates, Warcrafter.LINK_MAX - 1) do
			link.members[#link.members + 1] = candidates[i].unit
		end
		for i = 1, #link.members do
			local member = link.members[i]
			local old = links[member]
			if old ~= nil and old ~= link then
				for j = #old.members, 1, -1 do
					if old.members[j] == member then
						table.remove(old.members, j)
					end
				end
			end
			links[member] = link
			link.effects[#link.effects + 1] = AddSpecialEffectTarget(LINK_EFFECT, member, "chest")
		end
		local t = CreateTimer()
		TimerStart(t, LINK_TIME[level], false, function()
			DestroyTimer(t)
			endLink(link)
		end)
	end

	-- Registered after Difficulty, so the shares move the damage as it lands; a life change is never damage again.
	local function onBeforeLink(event)
		local target, source = event.target, event.source
		if target == nil or event.amount <= 0 then
			return
		end
		local link = Warcrafter.linkOf(target)
		if link == nil or (source ~= nil and not IsUnitEnemy(source, GetOwningPlayer(target))) then
			return
		end
		local others, available = {}, {}
		for i = 1, #link.members do
			local member = link.members[i]
			if member ~= target and UnitAlive(member) then
				others[#others + 1] = member
				available[#available + 1] = GetWidgetLife(member) - 1.00
			end
		end
		local kept, taken = Warcrafter.split(event.amount * (1.00 - link.reduction), available)
		for i = 1, #others do
			if taken[i] > 0 then
				SetWidgetLife(others[i], GetWidgetLife(others[i]) - taken[i])
			end
		end
		event.amount = kept
	end

	function Warcrafter.drumsDamage(level)
		return DRUMS_DAMAGE[level]
	end

	local function warDrums(caster, _, level)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), Warcrafter.DRUMS_RANGE, Targets.alliesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			DummyCast.target(caster, DRUMS_DUMMY, level, "bloodlust", u)
			local mark = SkillMarks.add(u, DRUMS, {owner = caster, max = 1, duration = Warcrafter.DRUMS_TIME})
			mark.data.bonus = DRUMS_DAMAGE[level]
		end
	end

	local function onBeforeDrums(event)
		local source = event.source
		if source == nil or event.amount <= 0 then
			return
		end
		local mark = SkillMarks.get(source, DRUMS)
		if mark ~= nil then
			event.amount = event.amount * (1.00 + mark.data.bonus)
		end
	end

	Spells.register("A2W1", warBanner)
	Spells.register("A2W6", warDrums)
	Damage.onBefore(onBeforeDrums)
	Spells.register("A2W2", thunderCloud)
	Spells.register("A2W3", spiritLink)
	Damage.onBefore(onBeforeBanner)

	function Warcrafter.init()
		Damage.onBefore(onBeforeLink)
		OnUnitDeindex(function()
			links[GetIndexedUnit()] = nil
		end)
	end
end
