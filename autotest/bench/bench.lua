-- Balance bench, appended only to `tools/autotest.py prepare --bench` builds. Rows go to the result file as BENCH,... lines.
Bench = {}
AT_Players = AT_Players or nil

-- `prepare --bench --players N`: Difficulty and boss HP see N playing users from map init on.
if AT_Players then
	Difficulty.players = function()
		return AT_Players
	end
end

-- `prepare --bench --boss-hp X --hostile-damage Y`: what-if Difficulty factors for the benched player count.
AT_BossHp = AT_BossHp or nil
AT_HostileDamage = AT_HostileDamage or nil
if AT_BossHp then
	Difficulty.TABLE.bossHp[AT_Players or 1] = AT_BossHp
end
if AT_HostileDamage then
	Difficulty.TABLE.hostileDamage[AT_Players or 1] = AT_HostileDamage
end

do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local TICK = 0.10
	local TTK_TIMEOUT = 120
	local TTD_TIMEOUT = 60
	local HEAL_TIME = 60
	local BOSS_TIMEOUT = 420
	local OFFENSE = {enemy = true, self = true, buff = true, heal = true}
	local DEFENSE = {self = true, buff = true, heal = true}
	local HEALING = {heal = true, buff = true}

	local heroes = {}
	local skillTotals = {}
	local skillKeys = {}
	local errors = {}
	local loggedLoadouts = {}
	local sleepers = {}
	local ticker = nil
	local pads = nil
	local orderAttack = nil

	local function fmt(x)
		return string.format("%.1f", x)
	end

	local function int(x)
		return tostring(math.floor(x + 0.5))
	end

	local function log(...)
		local parts = {...}
		for i = 1, #parts do
			parts[i] = tostring(parts[i])
		end
		AT_Log("BENCH," .. table.concat(parts, ","), true)
	end

	local function header(kind, columns)
		AT_Log("BENCHHEAD," .. kind .. "," .. columns, true)
	end

	local function fail(message)
		errors[#errors + 1] = message
		AT_Log("BENCHERR " .. message)
	end

	-- One 0.05 s timer resumes every waiting fight, instead of a timer per wait.
	local function sleep(seconds)
		sleepers[#sleepers + 1] = {co = coroutine.running(), at = AT_Now() + seconds}
		coroutine.yield()
	end

	local function wakeSleepers()
		local now = AT_Now()
		local due, kept = {}, {}
		for i = 1, #sleepers do
			if sleepers[i].at <= now + 0.001 then
				due[#due + 1] = sleepers[i].co
			else
				kept[#kept + 1] = sleepers[i]
			end
		end
		sleepers = kept
		for i = 1, #due do
			local ok, err = coroutine.resume(due[i])
			if not ok then
				fail("coroutine: " .. tostring(err))
			end
		end
	end

	local function startTicker()
		if ticker ~= nil then
			return
		end
		ticker = CreateTimer()
		TimerStart(ticker, 0.05, true, wakeSleepers)
		TimerStart(CreateTimer(), 5.0, true, AT_Flush)
	end

	-- Spell/heal power and item sets count only for udg_HeroPlayer, so a bench hero stands in for the player's hero meanwhile.
	local function asHero(u, fn)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = u
		local ok, result = pcall(fn)
		udg_HeroPlayer[1] = previous
		if not ok then
			error(result, 0)
		end
		return result
	end

	local originalStatsGet = Stats.get
	Stats.get = function(unit, stat)
		if heroes[unit] == nil then
			return originalStatsGet(unit, stat)
		end
		return asHero(unit, function()
			return originalStatsGet(unit, stat)
		end)
	end

	-- No ability id reaches damage or heal events: they go to the hero's last cast (set on SPELL_CAST, before the effect).
	local function sourceSkill(rec, fallback)
		return rec.lastCast or fallback
	end

	local originalHeal = Heal.apply
	Heal.apply = function(source, target, amount, opts)
		local healed, crit = originalHeal(source, target, amount, opts)
		local rec = heroes[source]
		if rec ~= nil and healed > 0 then
			local key = sourceSkill(rec, "heal")
			rec.healed[key] = (rec.healed[key] or 0) + healed
		end
		return healed, crit
	end

	local function total(rec, s)
		local key = rec.code .. ":" .. s.code
		local t = skillTotals[key]
		if t == nil then
			t = {eligible = false, casts = 0, rejects = 0}
			skillTotals[key] = t
			skillKeys[#skillKeys + 1] = key
		end
		return t
	end

	Damage.onAfter(function(event)
		local target = event.target
		local amount = math.min(event.amount, GetWidgetLife(target))
		if amount <= 0 then
			return
		end
		local victim = heroes[target]
		if victim ~= nil then
			victim.taken = victim.taken + amount
		end
		local rec = heroes[event.source]
		if rec == nil or IsUnitAlly(target, P) then
			return
		end
		if target ~= rec.enemy then
			rec.elsewhere = rec.elsewhere + amount
		elseif event.isAttack then
			rec.auto = rec.auto + amount
		else
			local key = sourceSkill(rec, "spell")
			rec.spell[key] = (rec.spell[key] or 0) + amount
		end
	end)

	Events.onUnit(EVENT_PLAYER_UNIT_SPELL_EFFECT, function(u)
		local rec = heroes[u]
		if rec == nil then
			return
		end
		local s = rec.byId[GetSpellAbilityId()]
		if s == nil then
			return
		end
		rec.casts[s.code] = (rec.casts[s.code] or 0) + 1
		rec.mana = rec.mana + BlzGetUnitAbilityManaCost(u, s.id, s.level - 1)
		total(rec, s).casts = total(rec, s).casts + 1
	end)

	Events.onUnit(EVENT_PLAYER_UNIT_SPELL_CAST, function(u)
		local rec = heroes[u]
		local s = rec and rec.byId[GetSpellAbilityId()]
		if s ~= nil then
			rec.lastCast = s.code
		end
	end)

	local function learnSkills(u, level)
		local list, learned = Professions.savedSkills(GetUnitTypeId(u))
		if learned then
			local changed = true
			while changed do
				changed = false
				for i = 1, #list do
					local before = GetUnitAbilityLevel(u, list[i].id)
					SelectHeroSkill(u, list[i].id)
					if GetUnitAbilityLevel(u, list[i].id) > before then
						changed = true
					end
				end
			end
		else
			Professions.grantSkills(u)
			local wanted = BenchData.professionSkillLevel(level)
			for i = 1, #list do
				SetUnitAbilityLevel(u, list[i].id, math.min(wanted, SkillBooks.maxLevel(u, list[i].id)))
			end
		end
		local skills, fillers = {}, {}
		for i = 1, #list do
			local data = BenchSkills[list[i].code] or {kind = "unknown"}
			local row = SkillScaling.row(list[i].code)
			-- Scripted heals on a buff base (Inner Fire HoTs) go to the wounded ally, not to the caster.
			local kind = row and row.kind == "heal" and data.kind == "buff" and "heal" or data.kind
			local entry = {
				code = list[i].code, id = list[i].id, kind = kind, level = GetUnitAbilityLevel(u, list[i].id),
				orderId = data.order and OrderId(data.order) or 0,
			}
			-- A filler is ready again the moment it lands, so it goes last or nothing else would ever be cast.
			if row ~= nil and row.filler then
				fillers[#fillers + 1] = entry
			else
				skills[#skills + 1] = entry
			end
		end
		for i = 1, #fillers do
			skills[#skills + 1] = fillers[i]
		end
		return skills
	end

	local function equip(u, codes)
		local rejected = {}
		asHero(u, function()
			for i = 1, #codes do
				local item = UnitAddItemById(u, FourCC(codes[i]))
				if item == nil or not UnitHasItem(u, item) then
					rejected[#rejected + 1] = codes[i]
					if item ~= nil then
						RemoveItem(item)
					end
				end
			end
		end)
		return rejected
	end

	local function skillLevels(rec)
		local parts = {}
		for i = 1, #rec.skills do
			parts[i] = rec.skills[i].code .. ":" .. rec.skills[i].level
		end
		return table.concat(parts, " ")
	end

	local function logLoadout(rec, tier)
		local key = rec.role .. ":" .. rec.level
		if loggedLoadouts[key] then
			return
		end
		loggedLoadouts[key] = true
		local u = rec.unit
		log("loadout", rec.role, rec.level, rec.code, tier, table.concat(rec.items, " "),
			#rec.rejected > 0 and table.concat(rec.rejected, " ") or "-",
			string.format("%.2f", Stats.get(u, "spellPower")), string.format("%.2f", Stats.get(u, "healPower")),
			int(GetUnitState(u, UNIT_STATE_MAX_LIFE)), int(GetUnitState(u, UNIT_STATE_MAX_MANA)), fmt(BlzGetUnitArmor(u)),
			fmt(Stats.attackDamage(u)), fmt(BlzGetUnitAttackCooldown(u, 0)),
			GetHeroStr(u, true), GetHeroAgi(u, true), GetHeroInt(u, true), skillLevels(rec))
		for i = 1, #rec.skills do
			if rec.skills[i].kind == "unknown" then
				fail(rec.code .. " skill " .. rec.skills[i].code .. " has no order data")
			end
		end
	end

	function Bench.makeHero(roleId, level, x, y, facing)
		local role = BenchData.ROLES[roleId]
		local code = level >= 10 and role.profession or role.base
		local u = CreateUnit(P, FourCC(code), x, y, facing or 0)
		SetHeroLevel(u, level, false)
		SuspendHeroXP(u, true)
		local rec = {
			unit = u, role = roleId, code = code, level = level, casts = {}, mana = 0, auto = 0, spell = {}, elsewhere = 0,
			taken = 0, healed = {}, busyUntil = 0, casting = {}, byId = {},
		}
		heroes[u] = rec
		rec.skills = learnSkills(u, level)
		for i = 1, #rec.skills do
			local s = rec.skills[i]
			rec.byId[s.id] = s
			if s.orderId ~= 0 then
				rec.casting[s.orderId] = true
			end
		end
		local tier = BenchData.itemTier(level)
		rec.items = BenchData.LOADOUTS[role.items][tier]
		rec.rejected = equip(u, rec.items)
		SetUnitState(u, UNIT_STATE_LIFE, GetUnitState(u, UNIT_STATE_MAX_LIFE))
		SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MAX_MANA))
		logLoadout(rec, tier)
		return rec
	end

	local function removeHero(rec)
		for i = 1, #rec.skills do
			local s = rec.skills[i]
			if s.rejects then
				local t = total(rec, s)
				t.rejects = t.rejects + s.rejects
			end
		end
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(rec.unit, slot)
			if item ~= nil then
				RemoveItem(item)
			end
		end
		heroes[rec.unit] = nil
		RemoveUnit(rec.unit)
	end

	local function spawnCreep(code, x, y, facing)
		local c = CreateUnit(AGGRO, FourCC(code), x, y, facing)
		local hp = Difficulty.creepMaxHp(BlzGetUnitMaxHP(c), Difficulty.current())
		BlzSetUnitMaxHP(c, hp)
		SetWidgetLife(c, hp)
		UnitAddSleepPerm(c, false)
		UnitWakeUp(c)
		SetUnitAcquireRange(c, 500)
		return c
	end

	local function distance(a, b)
		local dx, dy = GetUnitX(a) - GetUnitX(b), GetUnitY(a) - GetUnitY(b)
		return math.sqrt(dx * dx + dy * dy)
	end

	local function attackable(u)
		return u ~= nil and UnitAlive(u) and not IsUnitHidden(u) and not BlzIsUnitInvulnerable(u)
	end

	local function ready(u, s)
		return BlzGetUnitAbilityCooldownRemaining(u, s.id) <= 0
			and GetUnitState(u, UNIT_STATE_MANA) >= BlzGetUnitAbilityManaCost(u, s.id, s.level - 1)
	end

	local function castTarget(rec, s, target, opts)
		local u = rec.unit
		if s.kind == "enemy" then
			if attackable(target) then
				return target
			end
		elseif s.kind == "self" then
			if target == nil or (attackable(target) and distance(u, target) <= 500) then
				return u
			end
		elseif s.kind == "heal" then
			return opts.healTarget and opts.healTarget(rec)
		elseif s.kind == "buff" then
			return s.buffOn or u
		end
		return nil
	end

	local function issue(u, s, on)
		if s.orderId == 0 then
			return false
		end
		if s.kind == "self" then
			return IssueImmediateOrderById(u, s.orderId)
		end
		return IssueTargetOrderById(u, s.orderId, on)
	end

	-- Cast every allowed skill that is off cooldown with mana, otherwise keep attacking the target.
	local function rotate(rec, target, opts)
		local u = rec.unit
		if not UnitAlive(u) then
			return
		end
		local now = AT_Now()
		local current = GetUnitCurrentOrder(u)
		if rec.casting[current] or now < rec.busyUntil then
			return
		end
		if opts.kinds ~= nil then
			for i = 1, #rec.skills do
				local s = rec.skills[i]
				if s.level > 0 and opts.kinds[s.kind] then
					local on = castTarget(rec, s, target, opts)
					if on ~= nil then
						total(rec, s).eligible = true
						if now >= (s.retryAt or 0) and ready(u, s) then
							if issue(u, s, on) then
								rec.busyUntil = now + 0.3
								return
							end
							s.rejects = (s.rejects or 0) + 1
							s.retryAt = now + 1.0
							if s.kind == "buff" and s.buffOn == nil then
								s.buffOn = opts.ally
							end
						end
					end
				end
			end
		end
		if attackable(target) and (current ~= orderAttack or rec.attacking ~= target) then
			IssueTargetOrderById(u, orderAttack, target)
			rec.attacking = target
		end
	end

	local function selfHeal(rec)
		local u = rec.unit
		if GetWidgetLife(u) < 0.5 * GetUnitState(u, UNIT_STATE_MAX_LIFE) then
			return u
		end
		return nil
	end

	local function activeSkills(rec)
		local list = {}
		for i = 1, #rec.skills do
			local s = rec.skills[i]
			if s.level > 0 and s.kind ~= "passive" then
				list[#list + 1] = s
			end
		end
		return list
	end

	local function sum(values)
		local n = 0
		for _, v in pairs(values) do
			n = n + v
		end
		return n
	end

	-- code:damage/casts per active skill, in skill order.
	local function skillSummary(rec, amounts)
		local parts = {}
		local list = activeSkills(rec)
		for i = 1, #list do
			local code = list[i].code
			parts[#parts + 1] = code .. ":" .. int(amounts[code] or 0) .. "/" .. (rec.casts[code] or 0)
		end
		return #parts > 0 and table.concat(parts, ";") or "-"
	end

	-- "" when usable, else w (not walkable), t (trees) or u (units near).
	local function padProblem(x, y)
		for dx = -400, 400, 100 do
			for dy = -400, 400, 100 do
				if IsTerrainPathable(x + dx, y + dy, PATHING_TYPE_WALKABILITY) then
					return "w"
				end
			end
		end
		local trees = 0
		local r = Rect(x - 500, y - 500, x + 500, y + 500)
		EnumDestructablesInRect(r, nil, function()
			trees = trees + 1
		end)
		RemoveRect(r)
		if trees > 0 then
			return "t"
		end
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, x, y, 1600, nil)
		local units = BlzGroupGetSize(g)
		DestroyGroup(g)
		return units == 0 and "" or "u"
	end

	local function padUsable(x, y)
		return padProblem(x, y) == ""
	end

	-- Whole-map pad survey, one row of letters per 2000 of y (P usable), to pick BenchData.AREAS.
	AT_Test("bench_map", function()
		for y = 28000, -28000, -2000 do
			local row = {}
			for x = -28000, 28000, 2000 do
				local problem = padProblem(x, y)
				row[#row + 1] = problem == "" and "P" or problem
			end
			AT_Log("MAP " .. y .. " " .. table.concat(row), true)
		end
		AT_Flush()
	end)

	function Bench.pads()
		if pads ~= nil then
			return pads
		end
		pads = {}
		for _, area in ipairs(BenchData.AREAS) do
			for y = area.minY, area.maxY, BenchData.PAD_SPACING do
				for x = area.minX, area.maxX, BenchData.PAD_SPACING do
					if #pads < BenchData.MAX_PADS and padUsable(x, y) then
						pads[#pads + 1] = {id = #pads + 1, x = x, y = y, rect = Rect(x - 900, y - 900, x + 900, y + 900)}
					end
				end
			end
		end
		header("pad", "id,x,y")
		for _, pad in ipairs(pads) do
			log("pad", pad.id, pad.x, pad.y)
		end
		return pads
	end

	local function cleanPad(pad)
		local found = {}
		local g = CreateGroup()
		GroupEnumUnitsInRect(g, pad.rect, nil)
		ForGroup(g, function()
			found[#found + 1] = GetEnumUnit()
		end)
		DestroyGroup(g)
		for i = 1, #found do
			if heroes[found[i]] ~= nil then
				removeHero(heroes[found[i]])
			else
				RemoveUnit(found[i])
			end
		end
		local items = {}
		EnumItemsInRect(pad.rect, nil, function()
			items[#items + 1] = GetEnumItem()
		end)
		for i = 1, #items do
			RemoveItem(items[i])
		end
	end

	local function ttk(pad, roleId, zone, mode)
		local rec = Bench.makeHero(roleId, zone.level, pad.x - 100, pad.y, 0)
		-- A ranged hero opens from its attack range, as a player would.
		local reach = math.max(200, math.min(BlzGetUnitWeaponRealField(rec.unit, UNIT_WEAPON_RF_ATTACK_RANGE, 0), 700) - 50)
		local creep = spawnCreep(zone.creep, pad.x - 100 + reach, pad.y, 180)
		rec.enemy = creep
		local creepMax = GetUnitState(creep, UNIT_STATE_MAX_LIFE)
		local heroMax = GetUnitState(rec.unit, UNIT_STATE_MAX_LIFE)
		local opts = {kinds = mode == "skills" and OFFENSE or nil, healTarget = selfHeal}
		local start = AT_Now()
		local outcome = "timeout"
		while AT_Now() - start < TTK_TIMEOUT do
			rotate(rec, creep, opts)
			sleep(TICK)
			if not UnitAlive(creep) then
				outcome = "kill"
				break
			elseif not UnitAlive(rec.unit) then
				outcome = "death"
				break
			end
		end
		local t = AT_Now() - start
		local creepLeft = UnitAlive(creep) and GetWidgetLife(creep) or 0
		local skillDamage = sum(rec.spell)
		local heroLeft = UnitAlive(rec.unit) and GetWidgetLife(rec.unit) or 0
		log("ttk", roleId, zone.level, rec.code, zone.creep, mode, outcome, fmt(t), int(creepMax), int(rec.auto), int(skillDamage),
			int(creepMax - creepLeft - rec.auto - skillDamage), int(rec.mana), int(100 * (heroMax - heroLeft) / heroMax),
			skillSummary(rec, rec.spell), int(reach))
		removeHero(rec)
		RemoveUnit(creep)
	end

	local function ttd(pad, roleId, zone, count, defensive)
		local rec = Bench.makeHero(roleId, zone.level, pad.x, pad.y, 0)
		local u = rec.unit
		UnitAddAbility(u, FourCC("Abun"))
		IssueImmediateOrder(u, "holdposition")
		local creeps = {}
		for i = 1, count do
			local a = (i - 1) * 2 * math.pi / count
			creeps[i] = spawnCreep(zone.creep, pad.x + 170 * math.cos(a), pad.y + 170 * math.sin(a), a * bj_RADTODEG + 180)
			IssueTargetOrderById(creeps[i], orderAttack, u)
		end
		local maxLife = GetUnitState(u, UNIT_STATE_MAX_LIFE)
		local opts = {kinds = DEFENSE, healTarget = selfHeal}
		local start = AT_Now()
		local outcome = "alive"
		while AT_Now() - start < TTD_TIMEOUT do
			if defensive then
				rotate(rec, nil, opts)
			end
			for i = 1, count do
				if UnitAlive(creeps[i]) and GetUnitCurrentOrder(creeps[i]) ~= orderAttack then
					IssueTargetOrderById(creeps[i], orderAttack, u)
				end
			end
			sleep(TICK)
			if not UnitAlive(u) then
				outcome = "death"
				break
			end
		end
		local t = AT_Now() - start
		local left = UnitAlive(u) and GetWidgetLife(u) or 0
		log("ttd", roleId, zone.level, rec.code, zone.creep, count, defensive and "skills" or "none", outcome, fmt(t),
			int(maxLife - left), int(maxLife), fmt(BlzGetUnitArmor(u)), fmt(rec.taken / t), skillSummary(rec, {}))
		removeHero(rec)
		for i = 1, count do
			RemoveUnit(creeps[i])
		end
	end

	local function heal(pad, roleId, zone)
		local healer = Bench.makeHero(roleId, zone.level, pad.x - 200, pad.y, 0)
		local patient = Bench.makeHero("knight", zone.level, pad.x + 200, pad.y, 180)
		local p = patient.unit
		UnitAddAbility(p, FourCC("Abun"))
		local maxLife = GetUnitState(p, UNIT_STATE_MAX_LIFE)
		local low, high = 0.3 * maxLife, 0.7 * maxLife
		SetWidgetLife(p, low)
		sleep(3)
		local regen = (GetWidgetLife(p) - low) / 3
		SetWidgetLife(p, low)
		local removed = 0
		local opts = {kinds = HEALING, ally = p, healTarget = function()
			if UnitAlive(p) and GetWidgetLife(p) < maxLife - 1 then
				return p
			end
			return nil
		end}
		local start = AT_Now()
		while AT_Now() - start < HEAL_TIME do
			rotate(healer, nil, opts)
			sleep(TICK)
			local life = GetWidgetLife(p)
			if life > high then
				removed = removed + life - low
				SetWidgetLife(p, low)
			end
		end
		local t = AT_Now() - start
		local inflow = GetWidgetLife(p) - low + removed
		log("heal", roleId, zone.level, healer.code, patient.code, fmt(t), fmt(inflow / t - regen), int(sum(healer.healed)), fmt(regen),
			int(healer.mana), int(GetUnitState(healer.unit, UNIT_STATE_MANA)), int(GetUnitState(healer.unit, UNIT_STATE_MAX_MANA)),
			skillSummary(healer, healer.healed))
		removeHero(healer)
		removeHero(patient)
	end

	local function clearAround(def)
		local doomed = {}
		local function collect(g)
			ForGroup(g, function()
				local u = GetEnumUnit()
				if u ~= def.unit and GetOwningPlayer(u) == AGGRO then
					doomed[#doomed + 1] = u
				end
			end)
		end
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, GetUnitX(def.unit), GetUnitY(def.unit), 1800, nil)
		collect(g)
		if def.arenaRect then
			GroupEnumUnitsInRect(g, def.arenaRect, nil)
			collect(g)
		end
		DestroyGroup(g)
		for i = 1, #doomed do
			RemoveUnit(doomed[i])
		end
		return #doomed
	end

	local function bossTarget(bossUnit, near)
		if attackable(bossUnit) then
			return bossUnit
		end
		local best, bestDistance = nil, 1200
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, GetUnitX(near), GetUnitY(near), 1200, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetOwningPlayer(u) == AGGRO and attackable(u) and distance(u, near) < bestDistance then
				best, bestDistance = u, distance(u, near)
			end
		end)
		DestroyGroup(g)
		return best
	end

	local function lifePct(u)
		if not UnitAlive(u) then
			return 0
		end
		return math.floor(100 * GetWidgetLife(u) / GetUnitState(u, UNIT_STATE_MAX_LIFE) + 0.5)
	end

	-- Party slots are tank, dps, healer; a shorter party fills them from the left (a solo hero is the "tank").
	local function boss(pad, id, roles)
		local def = Boss.get(id)
		if def.state == Boss.DEAD then
			Boss.respawn(id)
		end
		local bossUnit = def.unit
		local level = GetUnitLevel(bossUnit)
		local size = #roles
		local partyName = table.concat(roles, "+")
		local party = {}
		for i = 1, size do
			party[i] = Bench.makeHero(roles[i], level, pad.x - 400 + 200 * i, pad.y, 0)
		end
		local tank, dps, healer = party[1], party[2], party[3]
		local regen = {}
		for i = 1, size do
			SetWidgetLife(party[i].unit, 0.5 * GetUnitState(party[i].unit, UNIT_STATE_MAX_LIFE))
		end
		sleep(3)
		for i = 1, size do
			local u = party[i].unit
			regen[i] = (GetWidgetLife(u) - 0.5 * GetUnitState(u, UNIT_STATE_MAX_LIFE)) / 3
			SetUnitState(u, UNIT_STATE_LIFE, GetUnitState(u, UNIT_STATE_MAX_LIFE))
			SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MAX_MANA))
			party[i].enemy = bossUnit
		end
		local cleared = clearAround(def)
		local x, y = GetUnitX(bossUnit), GetUnitY(bossUnit)
		local spots = {{120, 0}, {250, 150}, {300, -150}}
		if def.arenaRect then
			x, y = GetRectCenterX(def.arenaRect), GetRectCenterY(def.arenaRect)
			spots = {{0, 0}, {100, 100}, {-300, 0}}
		end
		for i = 1, size do
			SetUnitPosition(party[i].unit, x + spots[i][1], y + spots[i][2])
		end
		local bossMax = GetUnitState(bossUnit, UNIT_STATE_MAX_LIFE)
		local diedAt = {}
		local lowest = function()
			local best, bestFraction = nil, 0.92
			for i = 1, size do
				local u = party[i].unit
				if UnitAlive(u) then
					local fraction = GetWidgetLife(u) / GetUnitState(u, UNIT_STATE_MAX_LIFE)
					if fraction < bestFraction then
						best, bestFraction = u, fraction
					end
				end
			end
			return best
		end
		local tankOpts = {kinds = OFFENSE, healTarget = selfHeal}
		local healerOpts = {kinds = OFFENSE, healTarget = lowest, ally = tank.unit}
		local start = AT_Now()
		local nextSample = 0
		local started = false
		local outcome = "timeout"
		while AT_Now() - start < BOSS_TIMEOUT do
			local t = AT_Now() - start
			local target = bossTarget(bossUnit, tank.unit)
			local focus = BenchData.FOCUS[id] and BenchData.FOCUS[id](def)
			local dpsTarget = attackable(focus) and focus or target
			rotate(tank, size == 1 and dpsTarget or target, tankOpts)
			if dps and t >= 2 then
				rotate(dps, dpsTarget, tankOpts)
			end
			if healer then
				rotate(healer, dpsTarget, healerOpts)
			end
			if t >= nextSample then
				log("bossseries", id, partyName, fmt(t), lifePct(tank.unit), dps and lifePct(dps.unit) or "-", healer and lifePct(healer.unit) or "-",
					lifePct(bossUnit), healer and OrderId2String(GetUnitCurrentOrder(healer.unit)) or "-",
					healer and int(distance(healer.unit, bossUnit)) or "-")
				nextSample = nextSample + 10
			end
			sleep(TICK)
			local dead = 0
			for i = 1, size do
				if diedAt[i] == nil and not UnitAlive(party[i].unit) then
					diedAt[i] = AT_Now() - start
				end
				if diedAt[i] then
					dead = dead + 1
				end
			end
			if def.state == Boss.ACTIVE then
				started = true
			end
			if def.state == Boss.DEAD then
				outcome = "kill"
				break
			elseif started and def.state == Boss.IDLE then
				outcome = "reset"
				break
			elseif dead == size then
				outcome = "wipe"
				break
			end
		end
		local t = AT_Now() - start
		local bossLeft = UnitAlive(bossUnit) and GetWidgetLife(bossUnit) or 0
		local toBoss, taken, inflow, regenTotal, dealt = {0, 0, 0}, 0, 0, 0, 0
		for i = 1, size do
			local m = party[i]
			toBoss[i] = m.auto + sum(m.spell)
			dealt = dealt + toBoss[i]
			taken = taken + m.taken
			local left = UnitAlive(m.unit) and GetWidgetLife(m.unit) or 0
			inflow = inflow + left - GetUnitState(m.unit, UNIT_STATE_MAX_LIFE) + m.taken
			regenTotal = regenTotal + regen[i] * (diedAt[i] or t)
		end
		local deaths = {}
		local names = {"tank", "dps", "healer"}
		for i = 1, size do
			if diedAt[i] then
				deaths[#deaths + 1] = names[i] .. "@" .. fmt(diedAt[i])
			end
		end
		log("boss", id, level, outcome, fmt(t), int(100 * bossLeft / bossMax), int(bossMax), int(toBoss[1]), int(toBoss[2]), int(toBoss[3]),
			fmt(dealt / t), int(tank.taken), fmt(tank.taken / t), int(taken),
			fmt((inflow - regenTotal) / t), healer and int(sum(healer.healed)) or 0, #deaths > 0 and table.concat(deaths, " ") or "-", cleared,
			Boss.playingUsers(), partyName)
		log("bosscasts", id, partyName, "tank " .. skillSummary(tank, tank.spell), "dps " .. (dps and skillSummary(dps, dps.spell) or "-"),
			"healer " .. (healer and skillSummary(healer, healer.healed) or "-"))
		for i = 1, size do
			removeHero(party[i])
		end
		if def.state == Boss.ACTIVE then
			Boss.reset(id)
		end
	end

	local function bossSeries(pad, id, parties)
		for i = 1, #parties do
			boss(pad, id, parties[i])
			cleanPad(pad)
			sleep(1)
		end
	end

	local function runJobs(jobs, timeout)
		startTicker()
		local list = Bench.pads()
		AT_Check(#list >= 9, "only " .. #list .. " bench pads found")
		local nextJob, running = 1, 0
		for i = 1, #list do
			local pad = list[i]
			running = running + 1
			local co = coroutine.create(function()
				while nextJob <= #jobs do
					local job = jobs[nextJob]
					nextJob = nextJob + 1
					local ok, err = pcall(job, pad)
					if not ok then
						fail("job on pad " .. pad.id .. ": " .. tostring(err))
					end
					cleanPad(pad)
					sleep(0.2)
				end
				running = running - 1
			end)
			local ok, err = coroutine.resume(co)
			if not ok then
				fail("worker " .. pad.id .. ": " .. tostring(err))
				running = running - 1
			end
		end
		local finished = AT_WaitUntil(function()
			return running == 0
		end, timeout, 1.0)
		AT_Flush()
		return finished
	end

	local function resetTotals()
		skillTotals, skillKeys, errors = {}, {}, {}
	end

	local function checkCasts()
		header("skill", "key,eligible,casts,rejected_orders")
		local missing = {}
		for i = 1, #skillKeys do
			local key = skillKeys[i]
			local t = skillTotals[key]
			log("skill", key, tostring(t.eligible), t.casts, t.rejects)
			if t.eligible and t.casts == 0 and not BenchData.KNOWN_UNCASTABLE[key:sub(-4)] then
				missing[#missing + 1] = key
			end
		end
		AT_Flush()
		AT_Check(#errors == 0, #errors .. " bench error(s), first: " .. tostring(errors[1]))
		AT_Check(#missing == 0, "skills never cast: " .. table.concat(missing, " "))
	end

	local function job(fn, ...)
		local args = {...}
		return function(pad)
			fn(pad, table.unpack(args))
		end
	end

	AT_Test("bench_pads", function()
		orderAttack = OrderId("attack")
		resetTotals()
		header("loadout", "role,level,hero,item_tier,items,rejected,spell_power,heal_power,max_hp,max_mana,armor,attack,attack_cd,str,agi,int,skill_levels")
		header("ttk", "role,level,hero,creep,mode,outcome,time,creep_hp,auto_dmg,skill_dmg,other_dmg,mana_spent,hero_hp_lost_pct,skills(dmg/casts),start_distance")
		header("ttd", "role,level,hero,creep,creeps,defense,outcome,time,hp_lost,max_hp,armor,incoming_dps,skills(-/casts)")
		header("heal", "role,level,hero,patient,time,hps,scripted_heal,patient_regen,mana_spent,mana_left,max_mana,skills(scripted/casts)")
		local jobs = {}
		for _, zone in ipairs(BenchData.ZONES) do
			for _, roleId in ipairs(BenchData.HEAL_ROLES) do
				jobs[#jobs + 1] = job(heal, roleId, zone)
			end
		end
		for _, zone in ipairs(BenchData.ZONES) do
			for _, roleId in ipairs(BenchData.TTD_ROLES) do
				jobs[#jobs + 1] = job(ttd, roleId, zone, 1, false)
				jobs[#jobs + 1] = job(ttd, roleId, zone, 3, false)
			end
			jobs[#jobs + 1] = job(ttd, "knight", zone, 1, true)
			jobs[#jobs + 1] = job(ttd, "knight", zone, 3, true)
		end
		for _, zone in ipairs(BenchData.ZONES) do
			for _, roleId in ipairs(BenchData.TTK_ROLES) do
				jobs[#jobs + 1] = job(ttk, roleId, zone, "skills")
				jobs[#jobs + 1] = job(ttk, roleId, zone, "auto")
			end
		end
		AT_Check(runJobs(jobs, 1800), "pad jobs did not finish")
		checkCasts()
	end)

	AT_Test("bench_bosses", function()
		orderAttack = OrderId("attack")
		resetTotals()
		header("boss", "boss,level,outcome,time,boss_hp_left_pct,boss_max_hp,tank_dmg,dps_dmg,healer_dmg,party_dps,tank_taken,tank_incoming_dps,party_taken,heal_hps,scripted_heal,deaths,cleared_units,players,party")
		header("bossseries", "boss,party,t,tank_pct,dps_pct,healer_pct,boss_pct,healer_order,healer_distance")
		header("bosscasts", "boss,party,tank,dps,healer")
		local parties = BenchData.PARTIES[Difficulty.current()]
		AT_Check(parties ~= nil, "no bench party for " .. Difficulty.current() .. " players")
		local jobs = {}
		for _, id in ipairs(BenchData.BOSSES) do
			jobs[#jobs + 1] = job(bossSeries, id, parties)
		end
		AT_Check(runJobs(jobs, (BOSS_TIMEOUT + 30) * #parties + 120), "boss fights did not finish")
		checkCasts()
	end)
end
