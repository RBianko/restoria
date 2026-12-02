CastBar = {
	CELLS = 20,
	FLASH = 0.60,
	TAG_FOR_OWNER = false,
}

do
	local FILL = "ui\\feedback\\xpbar\\human-bigbar-fill.blp"
	local BORDER = "ui\\feedback\\xpbar\\human-xpbar-border.blp"
	local PLATE = "replaceabletextures\\teamcolor\\teamcolor00"
	local X, Y = 0.40, 0.19
	-- Border at its native 11.9:1; the fill's own black padding sits under the border bands.
	local BW, BH = 0.220, 0.0185
	local FW, FH = 0.2172, 0.0149
	local EMPTY_COLOR = "|cff8c8c8c"
	local CELL = "l"
	local bg, track, fg, done, failed, border, text = nil, nil, nil, nil, nil, nil, nil
	local shown = {}

	function CastBar.fill(started, deadline, now)
		local total = deadline - started
		if total <= 0 then
			return 1.00
		end
		return math.max(0.00, math.min(1.00, (now - started) / total))
	end

	function CastBar.cells(fill, count)
		return math.max(0, math.min(count, math.floor(fill * count + 0.5)))
	end

	function CastBar.tagText(fill, color, count)
		count = count or CastBar.CELLS
		local filled = CastBar.cells(fill, count)
		return color .. string.rep(CELL, filled) .. "|r" .. EMPTY_COLOR .. string.rep(CELL, count - filled) .. "|r"
	end

	function CastBar.label(label, left)
		return string.format("%s  %.1f", label, math.max(0.00, left))
	end

	local function bar(parent, name, texture, color, w, h)
		local f = BlzCreateFrameByType("SIMPLESTATUSBAR", name, parent, "", 0)
		if f ~= nil then
			BlzFrameSetTexture(f, texture, 0, false)
			BlzFrameSetVertexColor(f, color)
			BlzFrameClearAllPoints(f)
			BlzFrameSetAbsPoint(f, FRAMEPOINT_CENTER, X, Y)
			BlzFrameSetSize(f, w, h)
			BlzFrameSetMinMaxValue(f, 0, 100)
			BlzFrameSetValue(f, 0)
			BlzFrameSetVisible(f, false)
		end
		return f
	end

	local function create()
		local ui = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
		-- The border's corners outside the bevel are opaque black: a slightly larger black plate makes them its edge.
		bg = bar(BlzGetFrameByName("ConsoleUI", 0), "RestoriaCastBarBack", PLATE, BlzConvertColor(255, 0, 0, 0), BW + 0.0024, BH + 0.0024)
		if bg == nil then
			return
		end
		BlzFrameSetValue(bg, 100)
		-- Each layer is a child of the one below: later siblings drew under earlier ones on screen.
		track = bar(bg, "RestoriaCastBarTrack", FILL, BlzConvertColor(255, 50, 50, 50), FW, FH)
		BlzFrameSetValue(track, 100)
		fg = bar(track, "RestoriaCastBar", FILL, BlzConvertColor(255, 255, 210, 0), FW, FH)
		done = bar(track, "RestoriaCastBarDone", FILL, BlzConvertColor(255, 70, 230, 70), FW, FH)
		failed = bar(track, "RestoriaCastBarFailed", FILL, BlzConvertColor(255, 235, 45, 45), FW, FH)
		BlzFrameSetValue(done, 100)
		border = BlzCreateFrameByType("BACKDROP", "RestoriaCastBarBorder", ui, "", 0)
		if border ~= nil then
			BlzFrameSetTexture(border, BORDER, 0, true)
			BlzFrameClearAllPoints(border)
			BlzFrameSetAbsPoint(border, FRAMEPOINT_CENTER, X, Y)
			BlzFrameSetSize(border, BW, BH)
			BlzFrameSetEnable(border, false)
			BlzFrameSetVisible(border, false)
		end
		text = BlzCreateFrameByType("TEXT", "RestoriaCastBarText", ui, "", 0)
		if text ~= nil then
			BlzFrameSetSize(text, 0.30, 0.02)
			BlzFrameClearAllPoints(text)
			BlzFrameSetAbsPoint(text, FRAMEPOINT_CENTER, X, Y + 0.020)
			BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
			BlzFrameSetFont(text, "Fonts\\FRIZQT__.TTF", 0.011, 0)
			BlzFrameSetEnable(text, false)
			BlzFrameSetVisible(text, false)
		end
	end

	local function show(frame, visible)
		if frame ~= nil then
			BlzFrameSetVisible(frame, visible)
		end
	end

	-- Frames exist for every player; only visibility, value and text change inside local blocks.
	local function screen(owner, visible, value, mode, caption)
		if GetLocalPlayer() ~= owner or bg == nil then
			return
		end
		local active = ({casting = fg, done = done, failed = failed})[mode or "casting"]
		if value ~= nil and active ~= done then
			BlzFrameSetValue(active, value)
		end
		show(bg, visible)
		show(track, visible)
		show(fg, visible and active == fg)
		show(done, visible and active == done)
		show(failed, visible and active == failed)
		show(border, visible)
		if text ~= nil then
			if caption ~= nil then
				BlzFrameSetText(text, caption)
			end
			BlzFrameSetVisible(text, visible)
		end
	end

	local function colorOf(owner)
		return PlayerUtils__OriginalHex[GetPlayerId(owner)] or "|cffffcc00"
	end

	local function placeTag(state)
		local caster = state.caster
		SetTextTagPos(state.tag, GetUnitX(caster) - 105.00, GetUnitY(caster), 230.00)
		local viewer = GetLocalPlayer()
		SetTextTagVisibility(state.tag, (CastBar.TAG_FOR_OWNER or viewer ~= state.owner) and IsUnitVisible(caster, viewer))
	end

	function CastBar.start(state)
		state.owner = GetOwningPlayer(state.caster)
		local id = GetPlayerId(state.owner)
		shown[id] = (shown[id] or 0) + 1
		state.barToken = shown[id]
		state.tag = CreateTextTag()
		if state.tag ~= nil then
			SetTextTagPermanent(state.tag, true)
			SetTextTagText(state.tag, CastBar.tagText(0, colorOf(state.owner)), 0.018)
			placeTag(state)
		end
		state.fill = 0
		screen(state.owner, true, 0, "casting", CastBar.label(state.label, state.deadline - state.started))
	end

	function CastBar.update(state, now)
		local fill = CastBar.fill(state.started, state.deadline, now)
		if state.tag ~= nil then
			SetTextTagText(state.tag, CastBar.tagText(fill, colorOf(state.owner)), 0.018)
			placeTag(state)
		end
		state.fill = fill
		screen(state.owner, true, fill * 100, "casting", CastBar.label(state.label, state.deadline - now))
	end

	function CastBar.stop(state, reason)
		if state.tag ~= nil then
			DestroyTextTag(state.tag)
			state.tag = nil
		end
		if state.owner == nil then
			return
		end
		local finished = reason == "done"
		screen(state.owner, true, (state.fill or 0) * 100, finished and "done" or "failed", finished and state.label or "Interrupted")
		local id = GetPlayerId(state.owner)
		local token = state.barToken
		local timer = CreateTimer()
		TimerStart(timer, CastBar.FLASH, false, function()
			DestroyTimer(timer)
			if shown[id] == token then
				screen(state.owner, false)
			end
		end)
	end

	function CastBar.frames()
		return bg, fg, text, done, failed, border, track
	end

	function CastBar.init()
		local timer = CreateTimer()
		TimerStart(timer, 0.00, false, function()
			DestroyTimer(timer)
			create()
		end)
	end
end
