DeadlyWayCreeps = {
	TYPES = {
		bonewalker = "n5C1",
		bonePile = "n5C2",
		risen = "n5C3",
		ghoul = "n5C4",
		acolyte = "n5C5",
		mendSpell = "A5C1",
		mendOrder = "unholyfrenzy",
		banshee = "n5C6",
		abomination = "n5C7",
	},
	TUNING = {
		riseDelay = 6.00,
		riseLife = 0.50,
		frenzyRadius = 600.00,
		frenzyMax = 3,
		frenzyDuration = 12.00,
		frenzyAttackSpeed = 0.20,
		frenzyDamage = 0.15,
		mendFirst = 3.00,
		mendEvery = 10.00,
		mendRadius = 600.00,
		mendBelow = 0.60,
		mendChannel = 2.50,
		mendHeal = 0.35,
		mendBreak = 0.12,
		wailFirst = 4.00,
		wailEvery = 12.00,
		wailPick = 700.00,
		wailRadius = 300.00,
		wailCast = 1.50,
		wailShare = 0.08,
		burstDelay = 2.00,
		burstRadius = 300.00,
		burstShare = 0.30,
		burstSlow = 0.30,
		burstSlowTime = 3.00,
		leash = 1200.00,
	},
}

do
	local T = DeadlyWayCreeps.TUNING
	local UNIT_ROLES = {"bonewalker", "bonePile", "risen", "ghoul", "acolyte", "banshee", "abomination"}
	local CHAIN = {"bonewalker", "bonePile", "risen"}
	local FRENZY = "dw_frenzy"
	local BILE = "dw_bile"
	local PET = "U002"
	local DUMMY = "h01T"

	local function isCode(v)
		return type(v) == "string" and #v == 4
	end

	function DeadlyWayCreeps.compile(types)
		assert(type(types) == "table", "DeadlyWayCreeps: types must be a table")
		local known = {mendSpell = true, mendOrder = true}
		for i = 1, #UNIT_ROLES do
			known[UNIT_ROLES[i]] = true
		end
		local keys = {}
		for key in pairs(types) do
			keys[#keys + 1] = tostring(key)
		end
		table.sort(keys)
		for i = 1, #keys do
			assert(known[keys[i]], "DeadlyWayCreeps: unknown key " .. keys[i])
		end
		local roles, seen = {}, {}
		for i = 1, #UNIT_ROLES do
			local role = UNIT_ROLES[i]
			local code = types[role]
			if code ~= nil then
				assert(isCode(code), "DeadlyWayCreeps: " .. role .. " must be a 4-character unit code")
				assert(seen[code] == nil, "DeadlyWayCreeps: " .. code .. " is both " .. tostring(seen[code]) .. " and " .. role)
				seen[code] = role
				roles[FourCC(code)] = role
			end
		end
		local chain = 0
		for i = 1, #CHAIN do
			if types[CHAIN[i]] ~= nil then
				chain = chain + 1
			end
		end
		assert(chain == 0 or chain == #CHAIN, "DeadlyWayCreeps: bonewalker, bonePile and risen go together")
		assert(types.mendSpell == nil or isCode(types.mendSpell), "DeadlyWayCreeps: mendSpell must be a 4-character ability code")
		assert(types.mendOrder == nil or (type(types.mendOrder) == "string" and types.mendOrder ~= ""), "DeadlyWayCreeps: mendOrder must be an order string")
		assert(types.acolyte ~= nil or (types.mendSpell == nil and types.mendOrder == nil), "DeadlyWayCreeps: mendSpell and mendOrder need an acolyte")
		return {
			types = types,
			roles = roles,
			mendSpell = FourCC(types.mendSpell or "ANcl"),
			mendOrder = types.mendOrder or "channel",
		}
	end

	-- What a chain link does on an event: "pile" (spawn a bone pile), "rise" (pile becomes the risen unit) or "end".
	function DeadlyWayCreeps.chainStep(link, event)
		if link == "bonewalker" and event == "died" then
			return "pile"
		elseif link == "bonePile" and (event == "timer" or event == "mended") then
			return "rise"
		elseif link == "bonePile" or link == "risen" then
			return event == "died" and "end" or nil
		end
		return nil
	end

	function DeadlyWayCreeps.frenzyDeltas(baseCooldown, baseDamage, stacks)
		if stacks <= 0 then
			return 0.00, 0
		end
		local cooldown = baseCooldown / (1.00 + T.frenzyAttackSpeed * stacks) - baseCooldown
		return cooldown, math.floor(baseDamage * T.frenzyDamage * stacks + 0.5)
	end

	function DeadlyWayCreeps.mendBroken(taken, maxLife)
		return taken >= T.mendBreak * maxLife
	end

	-- Candidates {unit, kind = "ally" or "pile", share, d, n}: the most wounded ally, else the nearest pile.
	function DeadlyWayCreeps.pickMend(candidates)
		local best, pile = nil, nil
		for i = 1, #candidates do
			local c = candidates[i]
			if c.kind == "ally" and c.share < T.mendBelow then
				if best == nil or c.share < best.share or (c.share == best.share and (c.d < best.d or (c.d == best.d and c.n < best.n))) then
					best = c
				end
			elseif c.kind == "pile" then
				if pile == nil or c.d < pile.d or (c.d == pile.d and c.n < pile.n) then
					pile = c
				end
			end
		end
		return best or pile
	end

	function DeadlyWayCreeps.wailDamage(maxLife, heroesHit)
		return maxLife * T.wailShare * heroesHit
	end

	-- candidates: heroes in pick range, sorted; random(lo, hi) like GetRandomInt.
	function DeadlyWayCreeps.pickWailTarget(attacked, candidates, random)
		if #candidates == 0 then
			return nil
		end
		for i = 1, #candidates do
			if candidates[i].unit == attacked then
				return attacked
			end
		end
		return candidates[random(1, #candidates)].unit
	end

	function DeadlyWayCreeps.burstDamage(maxLife)
		return maxLife * T.burstShare
	end

	local active = DeadlyWayCreeps.compile({})
	local registered = false
	local loops = {}
	local piles = {}
	local frenzyFx = {}
	local channels = {}
	local attacking = {}
	local slows = {}

	local function roleOf(u)
		return u ~= nil and active.roles[GetUnitTypeId(u)] or nil
	end

	local function isPlayerHero(u)
		return UnitAlive(u) and IsUnitType(u, UNIT_TYPE_HERO) and GetUnitTypeId(u) ~= FourCC(PET)
			and GetPlayerController(GetOwningPlayer(u)) == MAP_CONTROL_USER
	end

	local function heroesNear(x, y, radius, enemyOf)
		local owner = GetOwningPlayer(enemyOf)
		return Targets.near(x, y, radius, function(u)
			return isPlayerHero(u) and IsUnitEnemy(u, owner)
		end)
	end

	local function ring(x, y, radius, model)
		local points = BossGeo.ringPoints(x, y, radius, 60.00)
		local list = {}
		for i = 1, #points do
			local e = AddSpecialEffect(model, points[i].x, points[i].y)
			BlzSetSpecialEffectScale(e, 0.60)
			list[i] = e
		end
		return list
	end

	local function clearRing(list)
		for i = 1, #list do
			-- Missile models play an explosion as their death animation.
			BlzSetSpecialEffectAlpha(list[i], 0)
			DestroyEffect(list[i])
		end
	end

	local function after(seconds, fn)
		local t = CreateTimer()
		TimerStart(t, seconds, false, function()
			DestroyTimer(t)
			SafeCall(fn)
		end)
	end

	local function disarm(u)
		local t = loops[u]
		if t ~= nil then
			loops[u] = nil
			PauseTimer(t)
			DestroyTimer(t)
		end
	end

	-- A creep's ability loop runs while it lives, keeps its role and a hero is within leash range.
	local function arm(u, role, first, every, tick)
		if loops[u] ~= nil then
			return
		end
		local t = CreateTimer()
		loops[u] = t
		local function fire()
			if loops[u] ~= t then
				return
			end
			if not UnitAlive(u) or roleOf(u) ~= role or #heroesNear(GetUnitX(u), GetUnitY(u), T.leash, u) == 0 then
				disarm(u)
				return
			end
			SafeCall(tick, u)
			TimerStart(t, every, false, fire)
		end
		TimerStart(t, first, false, fire)
	end

	local function endPile(pile)
		local state = piles[pile]
		if state == nil then
			return nil
		end
		piles[pile] = nil
		PauseTimer(state.timer)
		DestroyTimer(state.timer)
		DestroyTextTag(state.tag)
		return state
	end

	local function rise(pile)
		local state = endPile(pile)
		if state == nil or not UnitAlive(pile) or active.types.risen == nil then
			return nil
		end
		local x, y = GetUnitX(pile), GetUnitY(pile)
		local risen = CreateUnit(GetOwningPlayer(pile), FourCC(active.types.risen), x, y, GetUnitFacing(pile))
		CreepRespawn.handOff(pile, risen)
		RemoveUnit(pile)
		SetWidgetLife(risen, math.max(1.00, BlzGetUnitMaxHP(risen) * T.riseLife))
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Undead\\RaiseSkeletonWarrior\\RaiseSkeleton.mdl", x, y))
		return risen
	end

	local function spawnPile(walker)
		local x, y = GetUnitX(walker), GetUnitY(walker)
		local pile = CreateUnit(GetOwningPlayer(walker), FourCC(active.types.bonePile), x, y, GetUnitFacing(walker))
		CreepRespawn.handOff(walker, pile)
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Undead\\RaiseSkeletonWarrior\\RaiseSkeleton.mdl", x, y))
		local tag = CreateTextTag()
		SetTextTagText(tag, "Reassembling...", 0.022)
		SetTextTagPosUnit(tag, pile, 80.00)
		SetTextTagColor(tag, 200, 220, 170, 255)
		SetTextTagPermanent(tag, true)
		SetTextTagVisibility(tag, true)
		local t = CreateTimer()
		piles[pile] = {timer = t, tag = tag}
		TimerStart(t, T.riseDelay, false, function()
			if DeadlyWayCreeps.chainStep("bonePile", "timer") == "rise" then
				rise(pile)
			end
		end)
		return pile
	end

	local function applyFrenzy(u, stacks)
		local cooldown, damage = DeadlyWayCreeps.frenzyDeltas(UnitDeltas.base(u, "attackCooldown"), UnitDeltas.base(u, "baseDamage"), stacks)
		UnitDeltas.set(u, FRENZY, "attackCooldown", cooldown)
		UnitDeltas.set(u, FRENZY, "baseDamage", damage)
		local fx = frenzyFx[u]
		if stacks > 0 and fx == nil then
			local model = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl"
			frenzyFx[u] = {AddSpecialEffectTarget(model, u, "hand,left"), AddSpecialEffectTarget(model, u, "hand,right")}
		elseif stacks == 0 and fx ~= nil then
			frenzyFx[u] = nil
			DestroyEffect(fx[1])
			DestroyEffect(fx[2])
		end
	end

	local function ghoulDied(dead)
		local list = Targets.near(GetUnitX(dead), GetUnitY(dead), T.frenzyRadius, function(u)
			return u ~= dead and UnitAlive(u) and roleOf(u) == "ghoul"
		end)
		for i = 1, #list do
			local mark = SkillMarks.add(list[i].unit, FRENZY, {max = T.frenzyMax, duration = T.frenzyDuration, onExpire = function(m)
				applyFrenzy(m.target, 0)
			end})
			applyFrenzy(list[i].unit, mark.stacks)
		end
	end

	local function endChannel(u)
		local c = channels[u]
		if c == nil then
			return nil
		end
		channels[u] = nil
		PauseTimer(c.timer)
		DestroyTimer(c.timer)
		DestroyLightning(c.beam)
		return c
	end

	local function beamEnds(a, b)
		return GetUnitX(a), GetUnitY(a), BlzGetUnitZ(a) + 60.00, GetUnitX(b), GetUnitY(b), BlzGetUnitZ(b) + 60.00
	end

	-- Added at runtime when the unit lacks it (stock Channel for tests); an object-data copy is used as it is.
	local function prepareMend(u)
		local id = active.mendSpell
		if GetUnitAbilityLevel(u, id) > 0 then
			return
		end
		UnitAddAbility(u, id)
		local ability = BlzGetUnitAbility(u, id)
		BlzSetAbilityRealLevelField(ability, ABILITY_RLF_FOLLOW_THROUGH_TIME, 0, T.mendChannel)
		BlzSetAbilityIntegerLevelField(ability, ABILITY_ILF_TARGET_TYPE, 0, 0)
		BlzSetAbilityIntegerLevelField(ability, ABILITY_ILF_OPTIONS, 0, 1)
		BlzSetAbilityRealLevelField(ability, ABILITY_RLF_COOLDOWN, 0, 0.00)
		BlzSetUnitAbilityManaCost(u, id, 0, 0)
		-- Channel reads its fields when the level changes.
		IncUnitAbilityLevel(u, id)
		DecUnitAbilityLevel(u, id)
	end

	local function mendTick(acolyte)
		if channels[acolyte] ~= nil then
			return
		end
		local owner = GetOwningPlayer(acolyte)
		local pileType = active.types.bonePile and FourCC(active.types.bonePile)
		local candidates = {}
		local near = Targets.near(GetUnitX(acolyte), GetUnitY(acolyte), T.mendRadius, function(u)
			return UnitAlive(u) and GetOwningPlayer(u) == owner and not IsUnitHidden(u) and not IsUnitType(u, UNIT_TYPE_STRUCTURE)
		end)
		for i = 1, #near do
			local e = near[i]
			local kind = GetUnitTypeId(e.unit) == pileType and "pile" or "ally"
			candidates[i] = {unit = e.unit, kind = kind, share = GetWidgetLife(e.unit) / BlzGetUnitMaxHP(e.unit), d = e.d, n = e.n}
		end
		local pick = DeadlyWayCreeps.pickMend(candidates)
		if pick == nil then
			return
		end
		prepareMend(acolyte)
		if not IssueImmediateOrder(acolyte, active.mendOrder) then
			return
		end
		local target = pick.unit
		local beam = AddLightningEx("HWPB", true, beamEnds(acolyte, target))
		SetLightningColor(beam, 0.30, 1.00, 0.30, 1.00)
		local c = {target = target, kind = pick.kind, taken = 0.00, started = Clock.now(), beam = beam, timer = CreateTimer()}
		channels[acolyte] = c
		TimerStart(c.timer, 0.10, true, function()
			if not UnitAlive(acolyte) or Clock.now() - c.started > T.mendChannel + 2.00 then
				endChannel(acolyte)
				return
			end
			MoveLightningEx(c.beam, true, beamEnds(acolyte, target))
		end)
	end

	local function mendFinished(acolyte)
		local c = channels[acolyte]
		if c == nil or GetSpellAbilityId() ~= active.mendSpell then
			return
		end
		endChannel(acolyte)
		if c.broken or not UnitAlive(c.target) then
			return
		end
		if c.kind == "pile" then
			if DeadlyWayCreeps.chainStep("bonePile", "mended") == "rise" then
				rise(c.target)
			end
		else
			Heal.apply(acolyte, c.target, T.mendHeal * BlzGetUnitMaxHP(c.target))
		end
	end

	-- The finish event may come after the end-cast event, so the channel is dropped a moment later.
	local function mendEnded(acolyte)
		local c = channels[acolyte]
		if c == nil or GetSpellAbilityId() ~= active.mendSpell then
			return
		end
		after(0.00, function()
			if channels[acolyte] == c then
				endChannel(acolyte)
			end
		end)
	end

	local function wailTick(banshee)
		local x, y = GetUnitX(banshee), GetUnitY(banshee)
		local target = DeadlyWayCreeps.pickWailTarget(attacking[banshee], heroesNear(x, y, T.wailPick, banshee), GetRandomInt)
		if target == nil then
			return
		end
		local tx, ty = GetUnitX(target), GetUnitY(target)
		local marks = ring(tx, ty, T.wailRadius, "Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdl")
		BlzPauseUnitEx(banshee, true)
		SetUnitAnimation(banshee, "spell")
		after(T.wailCast, function()
			clearRing(marks)
			BlzPauseUnitEx(banshee, false)
			if not UnitAlive(banshee) then
				return
			end
			ResetUnitAnimation(banshee)
			DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Undead\\Possession\\PossessionMissile.mdl", tx, ty))
			local hit = heroesNear(tx, ty, T.wailRadius, banshee)
			for i = 1, #hit do
				local h = hit[i].unit
				Damage.deal(banshee, h, DeadlyWayCreeps.wailDamage(BlzGetUnitMaxHP(h), #hit), Damage.ELEMENTAL)
			end
		end)
	end

	local function slow(hero)
		local state = slows[hero]
		if state == nil then
			state = {timer = CreateTimer(), fx = AddSpecialEffectTarget("Abilities\\Spells\\Undead\\Cripple\\CrippleTarget.mdl", hero, "chest")}
			slows[hero] = state
		end
		UnitDeltas.set(hero, BILE, "moveSpeed", -T.burstSlow * UnitDeltas.base(hero, "moveSpeed"))
		TimerStart(state.timer, T.burstSlowTime, false, function()
			slows[hero] = nil
			DestroyTimer(state.timer)
			DestroyEffect(state.fx)
			if GetUnitTypeId(hero) ~= 0 then
				UnitDeltas.set(hero, BILE, "moveSpeed", 0)
			end
		end)
	end

	local function abominationDied(corpse)
		local x, y = GetUnitX(corpse), GetUnitY(corpse)
		local owner = GetOwningPlayer(corpse)
		local marks = ring(x, y, T.burstRadius, "Abilities\\Weapons\\ChimaeraAcidMissile\\ChimaeraAcidMissile.mdl")
		after(T.burstDelay, function()
			clearRing(marks)
			DestroyEffect(AddSpecialEffect("Objects\\Spawnmodels\\Undead\\UndeadLargeDeathExplode\\UndeadLargeDeathExplode.mdl", x, y))
			local source = corpse
			if GetUnitTypeId(source) == 0 then
				source = CreateUnit(owner, FourCC(DUMMY), x, y, 0.00)
				UnitApplyTimedLife(source, FourCC("BTLF"), 1.00)
			end
			local hit = heroesNear(x, y, T.burstRadius, source)
			for i = 1, #hit do
				local h = hit[i].unit
				Damage.deal(source, h, DeadlyWayCreeps.burstDamage(BlzGetUnitMaxHP(h)), Damage.ELEMENTAL)
				if UnitAlive(h) then
					slow(h)
				end
			end
		end)
	end

	local function onDeath(dead)
		disarm(dead)
		attacking[dead] = nil
		endChannel(dead)
		if frenzyFx[dead] ~= nil or SkillMarks.stacks(dead, FRENZY) > 0 then
			SkillMarks.remove(dead, FRENZY)
			applyFrenzy(dead, 0)
		end
		local role = roleOf(dead)
		if role == nil then
			return
		end
		local step = DeadlyWayCreeps.chainStep(role, "died")
		if step == "pile" then
			spawnPile(dead)
		elseif step == "end" then
			endPile(dead)
		end
		if role == "ghoul" then
			ghoulDied(dead)
		elseif role == "abomination" then
			abominationDied(dead)
		end
	end

	local function aggro(u, other)
		local role = roleOf(u)
		if role == "acolyte" then
			arm(u, role, T.mendFirst, T.mendEvery, mendTick)
		elseif role == "banshee" then
			if other ~= nil and isPlayerHero(other) and IsUnitEnemy(other, GetOwningPlayer(u)) then
				attacking[u] = other
			end
			arm(u, role, T.wailFirst, T.wailEvery, wailTick)
		end
	end

	local function onAttacked(target)
		local attacker = GetAttacker()
		aggro(target, nil)
		aggro(attacker, target)
	end

	local function onDamaged(event)
		local u = event.target
		if event.source == nil or u == nil or not IsUnitEnemy(event.source, GetOwningPlayer(u)) then
			return
		end
		local c = channels[u]
		if c ~= nil and not c.broken and event.amount > 0 then
			c.taken = c.taken + event.amount
			if DeadlyWayCreeps.mendBroken(c.taken, BlzGetUnitMaxHP(u)) then
				c.broken = true
				endChannel(u)
				-- "stop" does not end a Channel cast; removing the ability does (it is re-added on the next try).
				after(0.00, function()
					if UnitAlive(u) and GetUnitCurrentOrder(u) == OrderId(active.mendOrder) then
						UnitRemoveAbility(u, active.mendSpell)
					end
				end)
			end
		end
		aggro(u, nil)
	end

	function DeadlyWayCreeps.install(types)
		local compiled = DeadlyWayCreeps.compile(types)
		if types.bonePile ~= nil then
			CreepRespawn.helper(types.bonePile)
			CreepRespawn.helper(types.risen)
		end
		active = compiled
	end

	function DeadlyWayCreeps.active()
		return active.types
	end

	function DeadlyWayCreeps.channeling(u)
		local c = channels[u]
		return c ~= nil and c.target or nil
	end

	function DeadlyWayCreeps.init()
		if not registered then
			registered = true
			Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)
			Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, onAttacked)
			Events.onUnit(EVENT_PLAYER_UNIT_SPELL_FINISH, mendFinished)
			Events.onUnit(EVENT_PLAYER_UNIT_SPELL_ENDCAST, mendEnded)
			Damage.onAfter(onDamaged)
			OnUnitDeindex(function()
				local u = GetIndexedUnit()
				local fx = frenzyFx[u]
				if fx ~= nil then
					frenzyFx[u] = nil
					DestroyEffect(fx[1])
					DestroyEffect(fx[2])
				end
				attacking[u] = nil
			end)
		end
		DeadlyWayCreeps.install(DeadlyWayCreeps.TYPES)
	end
end
