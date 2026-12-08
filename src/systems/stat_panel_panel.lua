StatPanelPanel = {
	LAYOUT = {
		x = 0.012,
		y = 0.435,
		width = 0.16,
		gap = 0.014,
		row = 0.0135,
		button = {x = 0.567, y = 0.157, size = 0.022},
	},
	GRID = {{1, 2}, {3, 4}},
}

do
	local R = StatPanelRules
	local PLATE = "replaceabletextures\\teamcolor\\teamcolor00"
	local FILL = "ui\\feedback\\xpbar\\human-bigbar-fill.blp"
	local root, plate, border, close, button = nil, nil, nil, nil, nil
	local blocks = {}
	local handlers = {}

	local function place(f, x, y, w, h)
		BlzFrameClearAllPoints(f)
		BlzFrameSetAbsPoint(f, FRAMEPOINT_TOPLEFT, x, y)
		BlzFrameSetSize(f, w, h)
	end

	local function text(name, x, y, w, left)
		local f = BlzCreateFrameByType("TEXT", name, root, "", 0)
		place(f, x, y, w, StatPanelPanel.LAYOUT.row)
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

	local function iconButton(name, parent, icon, x, y, size, onClick)
		local f = BlzCreateFrameByType("BUTTON", name, parent, "", 0)
		place(f, x, y, size, size)
		local art = BlzCreateFrameByType("BACKDROP", name .. "Icon", f, "", 0)
		BlzFrameSetAllPoints(art, f)
		BlzFrameSetTexture(art, icon, 0, true)
		local t = CreateTrigger()
		BlzTriggerRegisterFrameEvent(t, f, FRAMEEVENT_CONTROL_CLICK)
		TriggerAddAction(t, function()
			local p = GetTriggerPlayer()
			if GetLocalPlayer() == p then
				BlzFrameSetEnable(f, false)
				BlzFrameSetEnable(f, true)
			end
			onClick(p)
		end)
		return f
	end

	local function create()
		local L = StatPanelPanel.LAYOUT
		local ui = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
		root = BlzCreateFrameByType("FRAME", "RestoriaStatPanel", ui, "", 0)
		if root == nil then
			return
		end
		local width = 0.010 + 2 * L.width + L.gap
		local y = L.y - 0.005
		for r, line in ipairs(StatPanelPanel.GRID) do
			local n = 0
			for c, index in ipairs(line) do
				local def = R.BLOCKS[index]
				local x = L.x + 0.005 + (c - 1) * (L.width + L.gap)
				local b = {title = text("RestoriaStatPanelTitle" .. index, x, y, L.width, true), x = x, y = y, labels = {}, values = {}}
				BlzFrameSetText(b.title, "|cffffcc00" .. def.title .. "|r")
				for i, row in ipairs(def.rows) do
					local ry = y - L.row - 0.003 - (i - 1) * L.row
					b.labels[i] = text("RestoriaStatPanelLabel" .. index .. "_" .. i, x, ry, L.width, true)
					b.values[i] = text("RestoriaStatPanelValue" .. index .. "_" .. i, x, ry, L.width, false)
					BlzFrameSetText(b.labels[i], "|cffbbbbbb" .. row.label .. "|r")
					BlzFrameSetText(b.values[i], R.DASH)
				end
				n = math.max(n, #def.rows)
				blocks[index] = b
			end
			y = y - L.row - 0.003 - n * L.row - 0.006
		end
		local height = L.y - y - 0.002
		place(root, L.x, L.y, width, height)
		plate = BlzCreateFrameByType("SIMPLESTATUSBAR", "RestoriaStatPanelPlate", BlzGetFrameByName("ConsoleUI", 0), "", 0)
		BlzFrameSetTexture(plate, PLATE, 0, false)
		BlzFrameSetVertexColor(plate, BlzConvertColor(255, 0, 0, 0))
		place(plate, L.x, L.y, width, height)
		BlzFrameSetMinMaxValue(plate, 0, 100)
		BlzFrameSetValue(plate, 100)
		BlzFrameSetAlpha(plate, 235)
		border = PanelBorder.create(root, 0)
		PanelBorder.place(border, L.x, L.y, width, height)
		for index, b in ipairs(blocks) do
			b.line = bar("RestoriaStatPanelLine" .. index, plate, FILL, BlzConvertColor(255, 150, 120, 40), b.x, b.y - L.row - 0.0005, L.width, 0.0012)
		end
		close = iconButton("RestoriaStatPanelClose", root, "ReplaceableTextures\\CommandButtons\\BTNCancel.blp", L.x + width - 0.017, L.y - 0.004, 0.013, function(p)
			handlers.close(p)
		end)
		local B = L.button
		button = iconButton("RestoriaStatPanelButton", ui, "ReplaceableTextures\\CommandButtons\\BTNStatUp.blp", B.x, B.y, B.size, function(p)
			handlers.toggle(p)
		end)
		BlzFrameSetVisible(root, false)
		BlzFrameSetVisible(plate, false)
	end

	local function ready()
		if root == nil then
			create()
		end
		return root ~= nil
	end

	function StatPanelPanel.render(p, model)
		if not ready() or GetLocalPlayer() ~= p then
			return
		end
		for index, b in ipairs(blocks) do
			local rows = model.blocks[index].rows
			for i = 1, #rows do
				BlzFrameSetText(b.values[i], R.colored(rows[i]))
			end
		end
		BlzFrameSetVisible(plate, true)
		BlzFrameSetVisible(root, true)
	end

	function StatPanelPanel.hide(p)
		if root ~= nil and GetLocalPlayer() == p then
			BlzFrameSetVisible(root, false)
			BlzFrameSetVisible(plate, false)
		end
	end

	function StatPanelPanel.isShown()
		return root ~= nil and BlzFrameIsVisible(root) and BlzFrameIsVisible(plate)
	end

	function StatPanelPanel.text(key)
		for index, b in ipairs(blocks) do
			local rows = R.BLOCKS[index].rows
			for i = 1, #rows do
				if rows[i].key == key then
					return BlzFrameGetText(b.values[i])
				end
			end
		end
		return nil
	end

	function StatPanelPanel.frames()
		return root, plate, close, button, border
	end

	function StatPanelPanel.init(toggle, closeHandler)
		handlers.toggle, handlers.close = toggle, closeHandler
		local timer = CreateTimer()
		TimerStart(timer, 0.00, false, function()
			DestroyTimer(timer)
			ready()
		end)
	end
end
