CastBar = {
	CELLS = 20,
	FLASH = 0.60,
	TAG_FOR_OWNER = false,
	MODEL = true,
	BAR = {
		path = "war3mapImported\\ProgressCastingBar.mdx",
		scale = 1.50,
		color = {255, 210, 0},
		-- Birth (1000-2000 ms) scales the fill from 0 to full; BlzSetSpecialEffectTime counts from the sequence start.
		time = function(fill)
			return fill * 1.00
		end,
	},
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
	local HALF_CELLS = 105.00
	local OVERHEAD_COLOR = "|cffff6a00"
	local LABEL_SIZE = 0.020
	local bg, track, fg, done, failed, border, text = nil, nil, nil, nil, nil, nil, nil
	local shown = {}
	local spot = nil
	local overheads = {}
	local overheadOf = {}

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
		SetTextTagPos(state.tag, GetUnitX(caster) - HALF_CELLS, GetUnitY(caster), 230.00)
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

	-- Text tags keep their screen size at any camera distance; the model and the gaps under the health bar scale with it.
	function CastBar.overheadPos(x, z, labelWidth, zoom)
		if not CastBar.MODEL then
			return x - HALF_CELLS, z - 100.00, x - labelWidth / 2, z - 138.00
		end
		zoom = zoom or 1.00
		return x - 16.00, z - 44.00 - 43.00 * zoom, x - labelWidth / 2, z - 44.00 - 106.00 * zoom
	end

	-- Local: each player's own camera distance, used only for visual properties.
	function CastBar.zoom()
		return GetCameraField(CAMERA_FIELD_TARGET_DISTANCE) / 1650.00
	end

	function CastBar.overheadText(label, left)
		return "|cffffdc78" .. CastBar.label(label, left) .. "|r"
	end

	local function groundZ(x, y)
		if spot == nil then
			spot = Location(x, y)
		else
			MoveLocation(spot, x, y)
		end
		return GetLocationZ(spot)
	end

	function CastBar.barEffect(x, y)
		local bar = CastBar.BAR
		local e = AddSpecialEffect(bar.path, x, y)
		if e ~= nil then
			BlzSetSpecialEffectScale(e, bar.scale)
			BlzSetSpecialEffectColor(e, bar.color[1], bar.color[2], bar.color[3])
			BlzSetSpecialEffectTimeScale(e, 0.00)
			BlzSetSpecialEffectTime(e, bar.time(0.00))
		end
		return e
	end

	-- Alpha, scale and height differ per player (vision, camera distance); the effect itself exists for everyone.
	function CastBar.drawBar(e, x, y, z, fill, seen, zoom)
		BlzSetSpecialEffectScale(e, CastBar.BAR.scale * (zoom or 1.00) ^ 0.56)
		BlzSetSpecialEffectPosition(e, x, y, groundZ(x, y) + z)
		BlzSetSpecialEffectTime(e, CastBar.BAR.time(fill))
		BlzSetSpecialEffectAlpha(e, seen and 255 or 0)
	end

	-- Hidden first: the model's Death sequence would otherwise flash a full bar.
	function CastBar.removeBar(e)
		BlzSetSpecialEffectAlpha(e, 0)
		DestroyEffect(e)
	end

	local function endOverhead(b)
		if b.gone then
			return
		end
		b.gone = true
		if overheadOf[b.unit] == b then
			overheadOf[b.unit] = nil
		end
		for i = #overheads, 1, -1 do
			if overheads[i] == b then
				table.remove(overheads, i)
			end
		end
		if b.tag ~= nil then
			DestroyTextTag(b.tag)
			b.tag = nil
		end
		if b.effect ~= nil then
			CastBar.removeBar(b.effect)
			b.effect = nil
		end
		if b.labelTag ~= nil then
			DestroyTextTag(b.labelTag)
			b.labelTag = nil
		end
	end

	local function drawOverhead(b, now)
		local u = b.unit
		local caption = CastBar.overheadText(b.label, b.deadline - now)
		local width = Boss.lineWidth(caption) * LABEL_SIZE / Boss.LINE_SIZE
		local zoom = CastBar.zoom()
		local bx, bz, lx, lz = CastBar.overheadPos(GetUnitX(u), b.height + GetUnitFlyHeight(u), width, zoom)
		local y = GetUnitY(u)
		local seen = IsUnitVisible(u, GetLocalPlayer())
		local fill = CastBar.fill(b.started, b.deadline, now)
		if b.effect ~= nil then
			CastBar.drawBar(b.effect, bx, y, bz, fill, seen, zoom)
		end
		if b.tag ~= nil then
			SetTextTagText(b.tag, CastBar.tagText(fill, OVERHEAD_COLOR), 0.018)
			SetTextTagPos(b.tag, bx, y, bz)
			SetTextTagVisibility(b.tag, seen)
		end
		if b.labelTag ~= nil then
			SetTextTagText(b.labelTag, caption, LABEL_SIZE)
			SetTextTagPos(b.labelTag, lx, y, lz)
			SetTextTagVisibility(b.labelTag, seen)
		end
	end

	local function permanentTag()
		local tag = CreateTextTag()
		if tag ~= nil then
			SetTextTagPermanent(tag, true)
		end
		return tag
	end

	function CastBar.overhead(unit, label, seconds, height)
		local old = overheadOf[unit]
		if old ~= nil then
			endOverhead(old)
		end
		local now = Clock.now()
		local b = {unit = unit, label = label, started = now, deadline = now + seconds, height = height or 300.00, cancel = endOverhead}
		if CastBar.MODEL then
			b.effect = CastBar.barEffect(GetUnitX(unit), GetUnitY(unit))
		else
			b.tag = permanentTag()
		end
		b.labelTag = permanentTag()
		overheadOf[unit] = b
		overheads[#overheads + 1] = b
		drawOverhead(b, now)
		Cast.wake()
		return b
	end

	function CastBar.tickOverhead(now)
		local list = {table.unpack(overheads)}
		for i = 1, #list do
			local b = list[i]
			if GetUnitTypeId(b.unit) == 0 or not UnitAlive(b.unit) or now >= b.deadline then
				endOverhead(b)
			else
				drawOverhead(b, now)
			end
		end
		return #overheads
	end

	function CastBar.overheadCount()
		return #overheads
	end

	function CastBar.overheadOf(unit)
		local b = overheadOf[unit]
		if b == nil then
			return nil
		end
		return {label = b.label, remaining = math.max(0.00, b.deadline - Clock.now()), tag = b.tag ~= nil, effect = b.effect ~= nil, labelTag = b.labelTag ~= nil, height = b.height}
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
