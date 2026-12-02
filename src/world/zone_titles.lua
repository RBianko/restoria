ZoneTitles = {}

do
	local POLL = 0.5
	local DURATION = 3.0
	local FADE = 1.0
	local TICK = 0.05
	local trackers = {}
	local shows = {}
	local frame = nil
	local now = 0

	ZoneTitles.last = {}

	local function titleFrame()
		if frame == nil then
			frame = BlzCreateFrameByType("TEXT", "RestoriaZoneTitle", BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), "", 0)
			if frame ~= nil then
				BlzFrameSetSize(frame, 0.6, 0.06)
				BlzFrameSetAbsPoint(frame, FRAMEPOINT_CENTER, 0.4, 0.44)
				BlzFrameSetTextAlignment(frame, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
				BlzFrameSetFont(frame, "Fonts\\FRIZQT__.TTF", 0.028, 0)
				BlzFrameSetEnable(frame, false)
				BlzFrameSetVisible(frame, false)
			end
		end
		return frame
	end

	function ZoneTitles.show(p, zone)
		local id = GetPlayerId(p)
		local text = WorldZones.label(zone)
		ZoneTitles.last[id] = {id = zone.id, text = text, time = now}
		local f = titleFrame()
		if f == nil then
			DisplayTimedTextToPlayer(p, 0, 0, DURATION, text)
			return
		end
		local token = (shows[id] or 0) + 1
		shows[id] = token
		if GetLocalPlayer() == p then
			BlzFrameSetText(f, text)
			BlzFrameSetAlpha(f, 255)
			BlzFrameSetVisible(f, true)
		end
		local elapsed = 0
		local t = CreateTimer()
		TimerStart(t, TICK, true, function()
			elapsed = elapsed + TICK
			if shows[id] ~= token then
				DestroyTimer(t)
				return
			end
			local done = elapsed >= DURATION
			if GetLocalPlayer() == p then
				if done then
					BlzFrameSetVisible(f, false)
				elseif elapsed > DURATION - FADE then
					BlzFrameSetAlpha(f, math.floor(255 * (DURATION - elapsed) / FADE))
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
