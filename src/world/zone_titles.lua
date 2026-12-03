ZoneTitles = {
	SCALE = 1.7,
	SHADOW = 0.0012,
	FADE_IN = 0.4,
	HOLD = 5.0,
	FADE_OUT = 1.5,
}

do
	local POLL = 0.5
	local TICK = 0.05
	local trackers = {}
	local shows = {}
	local frames = nil
	local now = 0

	ZoneTitles.last = {}

	local function textFrame(name, ui, anchor, offset)
		local f = BlzCreateFrameByType("TEXT", name, ui, "", 0)
		if f ~= nil then
			-- BlzFrameSetFont does not change the size of a TEXT frame; scale does, and an anchor keeps the scaled frame in place.
			BlzFrameSetScale(f, ZoneTitles.SCALE)
			BlzFrameClearAllPoints(f)
			BlzFrameSetPoint(f, FRAMEPOINT_CENTER, anchor, FRAMEPOINT_CENTER, offset, -offset)
			BlzFrameSetSize(f, 0.8 / ZoneTitles.SCALE, 0.08 / ZoneTitles.SCALE)
			BlzFrameSetTextAlignment(f, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
			BlzFrameSetEnable(f, false)
			BlzFrameSetVisible(f, false)
		end
		return f
	end

	local function titleFrames()
		if frames == nil then
			frames = {}
			local ui = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
			local anchor = BlzCreateFrameByType("FRAME", "RestoriaZoneTitleAnchor", ui, "", 0)
			if anchor ~= nil then
				BlzFrameSetSize(anchor, 0.001, 0.001)
				BlzFrameSetAbsPoint(anchor, FRAMEPOINT_CENTER, 0.4, 0.45)
				frames.shadow = textFrame("RestoriaZoneTitleShadow", ui, anchor, ZoneTitles.SHADOW)
				frames.text = textFrame("RestoriaZoneTitle", ui, anchor, 0)
			end
		end
		return frames.text and frames.shadow and frames
	end

	local function setAlpha(fs, alpha)
		BlzFrameSetAlpha(fs.text, alpha)
		BlzFrameSetAlpha(fs.shadow, alpha)
	end

	function ZoneTitles.show(p, zone)
		local id = GetPlayerId(p)
		local text = WorldZones.label(zone)
		ZoneTitles.last[id] = {id = zone.id, text = text, time = now}
		local fs = titleFrames()
		if fs == nil then
			DisplayTimedTextToPlayer(p, 0, 0, ZoneTitles.HOLD, text)
			return
		end
		local token = (shows[id] or 0) + 1
		shows[id] = token
		if GetLocalPlayer() == p then
			BlzFrameSetText(fs.text, text)
			BlzFrameSetText(fs.shadow, "|cff000000" .. zone.name .. "|r")
			setAlpha(fs, 0)
			BlzFrameSetVisible(fs.shadow, true)
			BlzFrameSetVisible(fs.text, true)
		end
		local fadeIn, fadeOut = ZoneTitles.FADE_IN, ZoneTitles.FADE_OUT
		local total = ZoneTitles.HOLD + fadeOut
		local elapsed = 0
		local t = CreateTimer()
		TimerStart(t, TICK, true, function()
			elapsed = elapsed + TICK
			if shows[id] ~= token then
				DestroyTimer(t)
				return
			end
			local done = elapsed >= total
			if GetLocalPlayer() == p then
				if done then
					BlzFrameSetVisible(fs.text, false)
					BlzFrameSetVisible(fs.shadow, false)
				elseif elapsed < fadeIn then
					setAlpha(fs, math.floor(255 * elapsed / fadeIn))
				elseif elapsed > ZoneTitles.HOLD then
					setAlpha(fs, math.floor(255 * (total - elapsed) / fadeOut))
				else
					setAlpha(fs, 255)
				end
			end
			if done then
				DestroyTimer(t)
			end
		end)
	end

	function ZoneTitles.poll()
		now = now + POLL
		for i = 1, 7 do
			local h = udg_HeroPlayer[i]
			if h ~= nil and UnitAlive(h) then
				local p = GetOwningPlayer(h)
				local zone = WorldZones.at(GetUnitX(h), GetUnitY(h))
				local tracker = trackers[i]
				if tracker == nil then
					tracker = WorldZones.tracker()
					trackers[i] = tracker
				end
				local id = WorldZones.step(tracker, zone and zone.id, now)
				if id ~= nil then
					ZoneTitles.show(p, WorldZones.get(id))
				end
			end
		end
	end

	function ZoneTitles.forget(index)
		trackers[index] = nil
	end

	function ZoneTitles.init()
		TimerStart(CreateTimer(), POLL, true, ZoneTitles.poll)
	end
end
