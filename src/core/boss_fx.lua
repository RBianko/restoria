BossFx = {
	-- Ground circles as one tinted AoE-cursor image when true; false falls back to a ring of special effects.
	USE_IMAGES = true,
	IMAGE = "ReplaceableTextures\\Selection\\SpellAreaOfEffect.blp",
	IMAGE_TYPE = 2,
	-- The texture's ring sits at about 82 % of its half width (measured on screen), so the image is drawn larger to match the hit radius.
	IMAGE_SCALE = 1.22,
	RING_SPACING = 60.00,
	MOVE_EVERY = 0.10,
	STYLES = {
		red = {model = "Abilities\\Weapons\\RedDragonBreath\\RedDragonMissile.mdl", scale = 0.60, color = {255, 50, 50}},
		flash = {model = "Abilities\\Weapons\\FireBallMissile\\FireBallMissile.mdl", scale = 0.70, color = {255, 210, 40}},
		purple = {model = "Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdl", scale = 0.60, color = {170, 60, 255}},
		white = {model = "Abilities\\Weapons\\FrostWyrmMissile\\FrostWyrmMissile.mdl", scale = 0.60, color = {200, 230, 255}},
	},
}

-- Elemental damage a hero really loses per point dealt; Boss.hit divides by it so a share lands as written (fact_elemental_landed_on_hero).
Boss.LANDED = 1.00
Boss.RANGE = 1400.00

do
	local Fight = Boss.Fight
	local live = {mark = 0, lightning = 0, tag = 0, hold = 0, modifier = 0, shield = 0, slow = 0, castbar = 0}
	local holds = {}
	local holdList = {}
	local slows = {}
	local modifiers = {}
	local shields = {}
	local scratch = nil
	local spot = nil

	local function removeFrom(list, obj)
		for i = #list, 1, -1 do
			if list[i] == obj then
				table.remove(list, i)
				return
			end
		end
	end

	-- Everything a fight creates here is released on remove() or, at the latest, when the fight ends.
	local function own(fight, kind, obj, release)
		if fight.owned == nil then
			fight.owned = {}
			fight:onEnd(function()
				local list = {table.unpack(fight.owned)}
				for i = #list, 1, -1 do
					list[i]:remove()
				end
			end)
		end
		fight.owned[#fight.owned + 1] = obj
		live[kind] = live[kind] + 1
		function obj:remove()
			if self.gone then
				return
			end
			self.gone = true
			live[kind] = live[kind] - 1
			removeFrom(fight.owned, self)
			release(self)
		end
		return obj
	end

	local function expire(fight, obj, seconds)
		if seconds then
			fight:after(seconds, function()
				obj:remove()
			end)
		end
		return obj
	end

	local function percent(x)
		return math.floor(math.abs(x) * 100 + 0.5)
	end

	-- What a hero sees on the buff bar for each kind; opts.show on a call replaces name, icon and tip.
	local BAR = {
		hold = function()
			return {name = "Stunned", icon = "ReplaceableTextures\\CommandButtons\\BTNStun.blp", harmful = true, tip = "Cannot move, attack or cast."}
		end,
		slow = function(list)
			return {name = "Slowed", icon = "ReplaceableTextures\\CommandButtons\\BTNSlow.blp", harmful = true,
				tip = "Movement speed reduced by " .. percent(1.00 - BossGeo.product(list, "keep")) .. "%."}
		end,
		modifier = function(list)
			local taken = BossGeo.product(list, "taken")
			if taken >= 1.00 then
				return {name = "Vulnerable", icon = "ReplaceableTextures\\CommandButtons\\BTNCripple.blp", harmful = true,
					tip = "Takes " .. percent(taken - 1.00) .. "% more damage."}
			end
			return {name = "Protected", icon = "ReplaceableTextures\\CommandButtons\\BTNDefend.blp", harmful = false,
				tip = "Takes " .. percent(1.00 - taken) .. "% less damage."}
		end,
		shield = function(list)
			local left = 0
			for i = 1, #list do
				left = left + list[i].left
			end
			return {name = "Shield", icon = "ReplaceableTextures\\CommandButtons\\BTNNeutralManaShield.blp", harmful = false,
				tip = "Absorbs " .. math.floor(left + 0.5) .. " more damage."}
		end,
	}

	local function tellNow(kind, unit, list)
		if BuffBar == nil or not IsUnitType(unit, UNIT_TYPE_HERO) then
			return
		end
		local key = "boss_" .. kind
		if list == nil or #list == 0 then
			BuffBar.hide(unit, key)
			return
		end
		local info = BAR[kind](list)
		local last = 0
		for i = 1, #list do
			local o = list[i]
			if o.show ~= nil then
				info.name, info.icon, info.tip = o.show.name or info.name, o.show.icon or info.icon, o.show.tip or info.tip
			end
			last = (last ~= nil and o.ends ~= nil) and math.max(last, o.ends) or nil
		end
		info.duration = last ~= nil and math.max(last - Boss.now(), 0.01) or nil
		info.stacks = #list > 1 and #list or nil
		BuffBar.show(unit, key, info)
	end

	-- The bar is told after the effect and its expiry are set up, and its errors never reach the fight.
	local function tell(kind, unit, list)
		SafeCall(tellNow, kind, unit, list)
	end

	local function ends(seconds)
		return seconds ~= nil and Boss.now() + seconds or nil
	end

	function BossFx.live(kind)
		return live[kind]
	end

	function BossFx.point(x, y)
		return {x = x, y = y, isPoint = true}
	end

	local function groundZ(x, y)
		if spot == nil then
			spot = Location(x, y)
		else
			MoveLocation(spot, x, y)
		end
		return GetLocationZ(spot)
	end
	BossFx.groundZ = groundZ

	local function styleOf(style)
		return BossFx.STYLES[style] or BossFx.STYLES.red
	end

	local function effectsAt(points, style)
		local s = styleOf(style)
		local list = {}
		for i = 1, #points do
			local e = AddSpecialEffect(s.model, points[i].x, points[i].y)
			BlzSetSpecialEffectScale(e, s.scale)
			list[i] = e
		end
		return list
	end

	local function mark(fight, effects, image, seconds)
		local m = own(fight, "mark", {effects = effects, image = image}, function(o)
			for i = 1, #o.effects do
				-- Missile models play an explosion as their death animation.
				BlzSetSpecialEffectAlpha(o.effects[i], 0)
				DestroyEffect(o.effects[i])
			end
			if o.image then
				ShowImage(o.image, false)
				DestroyImage(o.image)
			end
		end)
		return expire(fight, m, seconds)
	end

	local function circleImage(x, y, radius, style)
		local c = styleOf(style).color
		local half = radius * BossFx.IMAGE_SCALE
		local img = CreateImage(BossFx.IMAGE, half * 2, half * 2, 0, x - half, y - half, 0, 0, 0, 0, BossFx.IMAGE_TYPE)
		SetImageRenderAlways(img, true)
		SetImageConstantHeight(img, false, 0)
		SetImageColor(img, c[1], c[2], c[3], 255)
		ShowImage(img, true)
		return img
	end

	function BossFx.circle(fight, x, y, radius, seconds, style)
		if BossFx.USE_IMAGES then
			return mark(fight, {}, circleImage(x, y, radius, style), seconds)
		end
		return mark(fight, effectsAt(BossGeo.ringPoints(x, y, radius, BossFx.RING_SPACING), style), nil, seconds)
	end

	function BossFx.line(fight, ax, ay, bx, by, seconds, style, count)
		count = count or math.max(2, math.ceil(BossGeo.dist(ax, ay, bx, by) / BossFx.RING_SPACING) + 1)
		return mark(fight, effectsAt(BossGeo.linePoints(ax, ay, bx, by, count), style), nil, seconds)
	end

	function BossFx.cone(fight, x, y, facing, angle, length, seconds, style, rays, perRay)
		return mark(fight, effectsAt(BossGeo.conePoints(x, y, facing, angle, length, rays or 5, perRay or 3), style), nil, seconds)
	end
	-- Spreads the effects of a BossFx.line mark evenly over a new segment.
	function BossFx.moveLine(m, ax, ay, bx, by)
		if m.gone then
			return
		end
		local points = BossGeo.linePoints(ax, ay, bx, by, #m.effects)
		for i = 1, #m.effects do
			local p = points[i]
			BlzSetSpecialEffectPosition(m.effects[i], p.x, p.y, groundZ(p.x, p.y))
		end
	end


	local function coords(p)
		if type(p) == "table" and p.isPoint then
			return p.x, p.y, groundZ(p.x, p.y) + 40.00
		end
		return GetUnitX(p), GetUnitY(p), BlzGetUnitZ(p) + 60.00
	end

	local function moveBeams(fight)
		for i = 1, #fight.beams do
			local beam = fight.beams[i]
			local ax, ay, az = coords(beam.a)
			local bx, by, bz = coords(beam.b)
			MoveLightningEx(beam.bolt, true, ax, ay, az, bx, by, bz)
		end
	end

	-- a and b are units or BossFx.point(x, y); the beam follows moving units.
	function Fight:lightning(code, a, b)
		local ax, ay, az = coords(a)
		local bx, by, bz = coords(b)
		local bolt = AddLightningEx(code, true, ax, ay, az, bx, by, bz)
		if self.beams == nil then
			self.beams = {}
			self:every(BossFx.MOVE_EVERY, function()
				moveBeams(self)
			end)
		end
		local beam = own(self, "lightning", {bolt = bolt, a = a, b = b}, function(o)
			removeFrom(self.beams, o)
			DestroyLightning(o.bolt)
		end)
		self.beams[#self.beams + 1] = beam
		return beam
	end

	-- text is a string or a function returning one, re-read every `every` seconds.
	function Fight:textTag(unit, text, every, seconds, size)
		local tag = CreateTextTag()
		local function refresh()
			SetTextTagText(tag, type(text) == "function" and text() or text, size or 0.024)
			SetTextTagPosUnit(tag, unit, 120.00)
		end
		refresh()
		SetTextTagPermanent(tag, true)
		SetTextTagVisibility(tag, true)
		local t = every and self:every(every, refresh)
		local obj = own(self, "tag", {tag = tag}, function(o)
			self:cancel(t)
			DestroyTextTag(o.tag)
		end)
		return expire(self, obj, seconds)
	end

	function Fight:castBar(label, seconds)
		local def = self.def
		local bar = CastBar.overhead(def.unit, label, seconds, def.lineHeight or Boss.LINE_HEIGHT)
		local obj = own(self, "castbar", {bar = bar}, function(o)
			o.bar:cancel()
		end)
		return expire(self, obj, seconds)
	end

	-- Pauses are counted per unit, so overlapping holds from several mechanics release in any order.
	function Fight:pause(unit, seconds, show)
		local n = holds[unit] or 0
		holds[unit] = n + 1
		if n == 0 then
			BlzPauseUnitEx(unit, true)
		end
		local list = holdList[unit] or {}
		holdList[unit] = list
		local obj = own(self, "hold", {unit = unit, ends = ends(seconds), show = show}, function(o)
			removeFrom(list, o)
			if #list == 0 and holdList[o.unit] == list then
				holdList[o.unit] = nil
			end
			local left = holds[o.unit] - 1
			if left > 0 then
				holds[o.unit] = left
			else
				holds[o.unit] = nil
				BlzPauseUnitEx(o.unit, false)
			end
			tell("hold", o.unit, list)
		end)
		list[#list + 1] = obj
		expire(self, obj, seconds)
		tell("hold", unit, list)
		return obj
	end

	function BossFx.paused(unit)
		return holds[unit] ~= nil
	end
	-- Slows on one unit multiply and are one UnitDeltas source, so a live (already slowed) speed is never written back.
	local function applySlow(u, list)
		UnitDeltas.set(u, "boss slow", "moveSpeed", UnitDeltas.base(u, "moveSpeed") * (BossGeo.product(list, "keep") - 1.00))
	end

	function Fight:slow(opts)
		local u = opts.unit
		local s = slows[u]
		if s == nil then
			s = {list = {}}
			slows[u] = s
		end
		local obj = {unit = u, keep = 1.00 - opts.by, ends = ends(opts.seconds), show = opts.show}
		s.list[#s.list + 1] = obj
		applySlow(u, s.list)
		own(self, "slow", obj, function(o)
			removeFrom(s.list, o)
			if #s.list == 0 then
				slows[u] = nil
			end
			applySlow(u, s.list)
			tell("slow", u, s.list)
		end)
		expire(self, obj, opts.seconds)
		tell("slow", u, s.list)
		return obj
	end

	function BossFx.slowed(unit)
		return slows[unit] ~= nil
	end

	local function attach(registry, kind, fight, unit, obj, seconds)
		local list = registry[unit] or {}
		registry[unit] = list
		list[#list + 1] = obj
		obj.ends = ends(seconds)
		own(fight, kind, obj, function(o)
			removeFrom(list, o)
			if #list == 0 and registry[unit] == list then
				registry[unit] = nil
			end
			tell(kind, unit, list)
		end)
		expire(fight, obj, seconds)
		tell(kind, unit, list)
		return obj
	end

	-- opts: unit, taken (damage taken multiplier), seconds, show.
	function Fight:modifier(opts)
		return attach(modifiers, "modifier", self, opts.unit, {unit = opts.unit, taken = opts.taken or 1.00, show = opts.show}, opts.seconds)
	end

	-- opts: unit, amount (absorbed before life), seconds, onBreak (run on a 0 s fight timer when the pool is empty), show.
	function Fight:shield(opts)
		return attach(shields, "shield", self, opts.unit, {unit = opts.unit, amount = opts.amount, left = opts.amount, onBreak = opts.onBreak, fight = self, show = opts.show}, opts.seconds)
	end

	function BossFx.taken(unit)
		local list = modifiers[unit]
		return list and BossGeo.product(list, "taken") or 1.00
	end

	function BossFx.shieldLeft(unit)
		local left = 0
		for _, s in ipairs(shields[unit] or {}) do
			left = left + s.left
		end
		return left
	end

	function BossFx.onBeforeDamage(event)
		local u = event.target
		local list = modifiers[u]
		if list then
			event.amount = event.amount * BossGeo.product(list, "taken")
		end
		local pools = shields[u]
		if pools == nil or event.amount <= 0 then
			return
		end
		local copy = {table.unpack(pools)}
		for i = 1, #copy do
			local s = copy[i]
			event.amount, s.left = BossGeo.absorb(event.amount, s.left)
			if s.left <= 0 then
				s:remove()
				if s.onBreak then
					s.fight:after(0.00, s.onBreak)
				end
			end
			if event.amount <= 0 then
				break
			end
		end
		if shields[u] ~= nil then
			tell("shield", u, shields[u])
		end
	end

	Damage.onBefore(BossFx.onBeforeDamage)

	function Boss.heroesIn(x, y, radius, ignored)
		if scratch == nil then
			scratch = CreateGroup()
		end
		local found = {}
		GroupEnumUnitsInRange(scratch, x, y, radius, nil)
		ForGroup(scratch, function()
			local u = GetEnumUnit()
			if u ~= ignored and Boss.isPlayerHero(u) then
				found[#found + 1] = u
			end
		end)
		GroupClear(scratch)
		return found
	end

	-- opts: count, avoidTarget, strict, farthest, range, x, y (default: around the boss).
	function Boss.pickHeroes(fight, opts)
		opts = opts or {}
		local boss = fight.def.unit
		local x, y = opts.x or GetUnitX(boss), opts.y or GetUnitY(boss)
		local heroes = Boss.heroesIn(x, y, opts.range or Boss.RANGE)
		local candidates = {}
		for i = 1, #heroes do
			local u = heroes[i]
			candidates[i] = {unit = u, dist = BossGeo.dist(x, y, GetUnitX(u), GetUnitY(u))}
		end
		local avoid = nil
		if opts.avoidTarget then
			avoid = fight.target
		end
		return BossGeo.pick(candidates, {count = opts.count or 1, avoid = avoid, strict = opts.strict, farthest = opts.farthest}, GetRandomInt)
	end

	local function strike(fight, heroes, amountOf, what, source)
		source = source or fight.def.unit
		local hit = {}
		for i = 1, #heroes do
			local u = heroes[i]
			if UnitAlive(u) then
				Damage.deal(source, u, amountOf(u) / Boss.LANDED, Damage.ELEMENTAL)
				hit[#hit + 1] = u
			end
		end
		if what and #hit > 0 then
			fight:emit(what .. "_hit", {count = #hit, heroes = hit, source = source})
		end
		return hit
	end

	-- share of each hero's max HP as elemental damage; what = nil emits nothing.
	function Boss.hit(fight, heroes, share, what, source)
		return strike(fight, heroes, function(u)
			return share * BlzGetUnitMaxHP(u)
		end, what, source)
	end

	function Boss.hitFlat(fight, heroes, amount, what, source)
		return strike(fight, heroes, function()
			return amount
		end, what, source)
	end
end
