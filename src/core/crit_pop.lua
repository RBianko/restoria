CritPop = {
	CURVE = {start = 0.60, peak = 1.35, peakAt = 0.10, settleAt = 0.20, fadeAt = 0.90, endAt = 1.30},
	TICK = 0.02,
	OFFSET = 30.00,
	COLORS = {
		creep = {normal = {100.00, 30.00, 30.00}, crit = {100.00, 20.00, 20.00}},
		unit = {normal = {90.00, 90.00, 90.00}, crit = {100.00, 100.00, 100.00}},
		magic = {normal = {60.00, 60.00, 100.00}, crit = {45.00, 60.00, 100.00}},
		heal = {normal = {5.00, 100.00, 10.00}, crit = {30.00, 100.00, 30.00}},
	},
}

do
	local C = CritPop.CURVE
	local live = {}
	local timer = nil
	local running = false

	function CritPop.scale(t)
		if t <= 0 then
			return C.start
		elseif t < C.peakAt then
			local u = 1.00 - t / C.peakAt
			return C.start + (C.peak - C.start) * (1.00 - u * u)
		elseif t < C.settleAt then
			return C.peak + (1.00 - C.peak) * (t - C.peakAt) / (C.settleAt - C.peakAt)
		end
		return 1.00
	end

	function CritPop.alpha(t)
		if t <= C.fadeAt then
			return 1.00
		elseif t >= C.endAt then
			return 0.00
		end
		return 1.00 - (t - C.fadeAt) / (C.endAt - C.fadeAt)
	end

	function CritPop.color(source, crit)
		local c = CritPop.COLORS[source][crit and "crit" or "normal"]
		return c[1], c[2], c[3]
	end

	function CritPop.liveCount()
		return #live
	end

	function CritPop.running()
		return running
	end

	local function tick()
		local now = Clock.fine()
		for i = #live, 1, -1 do
			local p = live[i]
			local age = now - p.born
			SetTextTagText(p.tag, p.text, p.height * CritPop.scale(age))
			if p.moving and age >= C.peakAt then
				p.moving = false
				SetTextTagVelocity(p.tag, 0.00, 0.00)
			end
			if age >= C.settleAt then
				live[i] = live[#live]
				live[#live] = nil
			end
		end
		if #live == 0 then
			running = false
			PauseTimer(timer)
		end
	end

	-- A crit number: grows past its size, settles, holds still and fades; it lives shorter than a floating number.
	function CritPop.show(text, target, size, source)
		local r, g, b = CritPop.color(source, true)
		local tag = CreateTextTagUnitBJ(text, target, 0.00, size * C.start, r, g, b, 0.00)
		local dx = GetRandomReal(-CritPop.OFFSET, CritPop.OFFSET)
		SetTextTagVelocityBJ(tag, math.abs(dx) / C.peakAt, dx < 0 and 180.00 or 0.00)
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, C.endAt)
		SetTextTagFadepoint(tag, C.fadeAt)
		if tag == nil then
			return nil
		end
		live[#live + 1] = {tag = tag, text = text, height = TextTagSize2Height(size), born = Clock.fine(), moving = true}
		if not running then
			if timer == nil then
				timer = CreateTimer()
			end
			running = true
			TimerStart(timer, CritPop.TICK, true, tick)
		end
		return tag
	end
end
