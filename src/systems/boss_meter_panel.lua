BossMeterPanel = {
	MAX_ROWS = 8,
}

do
	local PLATE = "replaceabletextures\\teamcolor\\teamcolor00"
	local FILL = "ui\\feedback\\xpbar\\human-bigbar-fill.blp"
	local RIGHT, TOP = 0.79, 0.40
	local W = 0.22
	local L = RIGHT - W
	local ROW = 0.0135
	local HEAD = TOP - 0.021
	local COLUMNS = {
		{key = "name", x = 0.006, w = 0.074, label = "Player", left = true},
		{key = "damage", x = 0.080, w = 0.042, label = "Damage"},
		{key = "share", x = 0.122, w = 0.030, label = "%"},
		{key = "dps", x = 0.152, w = 0.032, label = "DPS"},
		{key = "heal", x = 0.184, w = 0.030, label = "Heal"},
	}
	local root, plate, border, line, title, close = nil, nil, nil, nil, nil, nil
	local heads = {}
	local rows = {}

	local function place(f, x, y, w, h)
		BlzFrameClearAllPoints(f)
		BlzFrameSetAbsPoint(f, FRAMEPOINT_TOPLEFT, x, y)
		BlzFrameSetSize(f, w, h)
	end

	local function text(name, x, y, w, left)
		local f = BlzCreateFrameByType("TEXT", name, root, "", 0)
		place(f, x, y, w, ROW)
		BlzFrameSetTextAlignment(f, TEXT_JUSTIFY_MIDDLE, left and TEXT_JUSTIFY_LEFT or TEXT_JUSTIFY_RIGHT)
		BlzFrameSetEnable(f, false)
		return f
	end

	local function bar(name, parent, texture, color, x, y, w, h)
		local f = BlzCreateFrameByType("SIMPLESTATUSBAR", name, parent, "", 0)
		BlzFrameSetTexture(f, texture, 0, false)
		BlzFrameSetVertexColor(f, color)
		place(f, x, y, w, h)
		BlzFrameSetMinMaxValue(f, 0, 100)
		BlzFrameSetValue(f, 100)
		return f
	end

	local function height(n)
		return TOP - HEAD + ROW * (n + 1) + 0.006
	end

	local function rowY(i)
		return HEAD - ROW * i - 0.002
	end

	local function onClose()
		local p = GetTriggerPlayer()
		if GetLocalPlayer() == p then
			BlzFrameSetEnable(close, false)
			BlzFrameSetEnable(close, true)
		end
		BossMeter.hide(p)
	end

	local function create()
		local ui = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
		root = BlzCreateFrameByType("FRAME", "RestoriaBossMeter", ui, "", 0)
		if root == nil then
			return
		end
		place(root, L, TOP, W, height(BossMeterPanel.MAX_ROWS))
		plate = BlzCreateFrameByType("SIMPLESTATUSBAR", "RestoriaBossMeterPlate", BlzGetFrameByName("ConsoleUI", 0), "", 0)
		BlzFrameSetTexture(plate, PLATE, 0, false)
		BlzFrameSetVertexColor(plate, BlzConvertColor(255, 0, 0, 0))
		BlzFrameClearAllPoints(plate)
		BlzFrameSetAbsPoint(plate, FRAMEPOINT_TOPRIGHT, RIGHT, TOP)
		BlzFrameSetSize(plate, W, height(1))
		BlzFrameSetMinMaxValue(plate, 0, 100)
		BlzFrameSetValue(plate, 100)
		BlzFrameSetAlpha(plate, 210)
		border = PanelBorder.create(root, 1)
		PanelBorder.place(border, L, TOP, W, height(1))
		line = bar("RestoriaBossMeterLine", plate, FILL, BlzConvertColor(255, 150, 120, 40), L + 0.004, HEAD - ROW, W - 0.008, 0.0012)
		title = text("RestoriaBossMeterTitle", L + 0.006, TOP - 0.005, W - 0.026, true)
		for i, c in ipairs(COLUMNS) do
			heads[i] = text("RestoriaBossMeterHead" .. i, L + c.x, HEAD, c.w, c.left)
			BlzFrameSetText(heads[i], "|cff999999" .. c.label .. "|r")
		end
		for i = 1, BossMeterPanel.MAX_ROWS do
			local r = {}
			r.bar = bar("RestoriaBossMeterShare" .. i, plate, FILL, BlzConvertColor(255, 80, 80, 80), L + 0.004, rowY(i) - 0.001, W - 0.008, ROW - 0.002)
			for _, c in ipairs(COLUMNS) do
				r[c.key] = text("RestoriaBossMeter" .. c.key .. i, L + c.x, rowY(i), c.w, c.left)
			end
			rows[i] = r
		end
		close = BlzCreateFrameByType("BUTTON", "RestoriaBossMeterClose", root, "", 0)
		place(close, RIGHT - 0.017, TOP - 0.004, 0.013, 0.013)
		local icon = BlzCreateFrameByType("BACKDROP", "RestoriaBossMeterCloseIcon", close, "", 0)
		BlzFrameSetAllPoints(icon, close)
		BlzFrameSetTexture(icon, "ReplaceableTextures\\CommandButtons\\BTNCancel.blp", 0, true)
		local t = CreateTrigger()
		BlzTriggerRegisterFrameEvent(t, close, FRAMEEVENT_CONTROL_CLICK)
		TriggerAddAction(t, onClose)
		BlzFrameSetVisible(root, false)
		BlzFrameSetVisible(plate, false)
	end

	local function ready()
		if root == nil then
			create()
		end
		return root ~= nil
	end

	local function showRow(r, visible)
		BlzFrameSetVisible(r.bar, visible)
		for _, c in ipairs(COLUMNS) do
			BlzFrameSetVisible(r[c.key], visible)
		end
	end

	function BossMeterPanel.render(p, summary)
		if not ready() or GetLocalPlayer() ~= p then
			return
		end
		local n = math.min(#summary.rows, BossMeterPanel.MAX_ROWS)
		BlzFrameSetText(title, "|cffffcc00" .. summary.name .. "|r  |cffbbbbbb" .. BossMeter.clock(summary.seconds) .. "|r")
		for i = 1, BossMeterPanel.MAX_ROWS do
			local r, s = rows[i], summary.rows[i]
			if i <= n then
				BlzFrameSetText(r.name, "|cffffffff" .. (s.name or ("Player " .. (s.id + 1))) .. "|r")
				BlzFrameSetText(r.damage, BossMeter.short(s.damage))
				BlzFrameSetText(r.share, BossMeter.percent(s.share))
				BlzFrameSetText(r.dps, BossMeter.short(s.dps))
				BlzFrameSetText(r.heal, s.heal > 0 and BossMeter.short(s.heal) or "|cff777777-|r")
				local cr, cg, cb = BossMeter.tint(s.color)
				BlzFrameSetVertexColor(r.bar, BlzConvertColor(255, cr, cg, cb))
				BlzFrameSetValue(r.bar, math.max(s.share * 100, 3))
			end
			showRow(r, i <= n)
		end
		BlzFrameSetSize(plate, W, height(n))
		PanelBorder.place(border, L, TOP, W, height(n))
		BlzFrameSetVisible(plate, true)
		BlzFrameSetVisible(root, true)
	end

	function BossMeterPanel.hide(p)
		if root ~= nil and GetLocalPlayer() == p then
			BlzFrameSetVisible(root, false)
			BlzFrameSetVisible(plate, false)
		end
	end

	function BossMeterPanel.isShown()
		return root ~= nil and BlzFrameIsVisible(root) and BlzFrameIsVisible(plate)
	end

	function BossMeterPanel.rowsShown()
		local n = 0
		for i = 1, #rows do
			if BlzFrameIsVisible(rows[i].name) then
				n = n + 1
			end
		end
		return n
	end

	function BossMeterPanel.frames()
		return root, plate, title, close, rows, border
	end

	function BossMeterPanel.init()
		local timer = CreateTimer()
		TimerStart(timer, 0.00, false, function()
			DestroyTimer(timer)
			ready()
		end)
	end
end
