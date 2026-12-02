CastBar = {
	CELLS = 20,
	FLASH = 0.60,
	TAG_FOR_OWNER = false,
}

do
	local CASTING = "replaceabletextures\\teamcolor\\teamcolor04"
	local DONE = "replaceabletextures\\teamcolor\\teamcolor06"
	local FAILED = "replaceabletextures\\teamcolor\\teamcolor00"
	local BACK = "replaceabletextures\\teamcolor\\teamcolor08"
	local EMPTY_COLOR = "|cff404040"
	local CELL = "l"
	local bg, fg, text = nil, nil, nil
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

	local function create()
		local console = BlzGetFrameByName("ConsoleUI", 0)
		bg = BlzCreateFrameByType("SIMPLESTATUSBAR", "RestoriaCastBarBack", console, "", 0)
		fg = BlzCreateFrameByType("SIMPLESTATUSBAR", "RestoriaCastBar", console, "", 0)
		text = BlzCreateFrameByType("TEXT", "RestoriaCastBarText", BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0), "", 0)
		if bg ~= nil then
			BlzFrameSetTexture(bg, BACK, 0, false)
			BlzFrameSetVertexColor(bg, BlzConvertColor(210, 60, 60, 60))
			BlzFrameSetSize(bg, 0.20, 0.014)
			BlzFrameSetAbsPoint(bg, FRAMEPOINT_CENTER, 0.40, 0.19)
			BlzFrameSetMinMaxValue(bg, 0, 100)
			BlzFrameSetValue(bg, 100)
			BlzFrameSetVisible(bg, false)
		end
		if fg ~= nil then
			BlzFrameSetTexture(fg, CASTING, 0, false)
			BlzFrameSetSize(fg, 0.20, 0.014)
			BlzFrameSetAbsPoint(fg, FRAMEPOINT_CENTER, 0.40, 0.19)
			BlzFrameSetMinMaxValue(fg, 0, 100)
			BlzFrameSetValue(fg, 0)
			BlzFrameSetVisible(fg, false)
		end
		if text ~= nil then
			BlzFrameSetSize(text, 0.30, 0.02)
			BlzFrameSetAbsPoint(text, FRAMEPOINT_CENTER, 0.40, 0.208)
			BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
			BlzFrameSetFont(text, "Fonts\\FRIZQT__.TTF", 0.011, 0)
			BlzFrameSetEnable(text, false)
			BlzFrameSetVisible(text, false)
		end
	end

	-- Frames exist for every player; only visibility, value, text and texture change inside local blocks.
	local function screen(owner, visible, value, texture, caption)
		if GetLocalPlayer() ~= owner then
			return
		end
		if bg ~= nil then
			BlzFrameSetVisible(bg, visible)
		end
		if fg ~= nil then
			if texture ~= nil then
				BlzFrameSetTexture(fg, texture, 0, false)
			end
			if value ~= nil then
				BlzFrameSetValue(fg, value)
			end
			BlzFrameSetVisible(fg, visible)
		end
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
		SetTextTagPos(state.tag, GetUnitX(caster) - 40.00, GetUnitY(caster), 230.00)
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
		screen(state.owner, true, 0, CASTING, CastBar.label(state.label, state.deadline - state.started))
	end

	function CastBar.update(state, now)
		local fill = CastBar.fill(state.started, state.deadline, now)
		if state.tag ~= nil then
			SetTextTagText(state.tag, CastBar.tagText(fill, colorOf(state.owner)), 0.018)
			placeTag(state)
		end
		screen(state.owner, true, fill * 100, nil, CastBar.label(state.label, state.deadline - now))
	end

	function CastBar.stop(state, reason)
		if state.tag ~= nil then
			DestroyTextTag(state.tag)
			state.tag = nil
		end
		if state.owner == nil then
			return
		end
		local done = reason == "done"
		screen(state.owner, true, done and 100 or nil, done and DONE or FAILED, done and state.label or "Interrupted")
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
		return bg, fg, text
	end

	function CastBar.init()
		local timer = CreateTimer()
		TimerStart(timer, 0.00, false, function()
			DestroyTimer(timer)
			create()
		end)
	end
end
