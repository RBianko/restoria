BuffBarPanel = {
	LAYOUT = {x = 0.05, y = 0.555, size = 0.024},
}

do
	local R = BuffBarRules
	local TOC = "war3mapImported\\RestoriaBuffBar.toc"
	local DEFAULT_ICON = "ReplaceableTextures\\CommandButtons\\BTNTemp.blp"
	local TOOLTIP_W = 0.20
	local parent = nil
	local templated = false
	local slots = {{}, {}}
	local described = {}
	local shown = false

	local function usable(s)
		if s == nil or s == "" or s:find("missing", 1, true) or s:find("Default string", 1, true) then
			return nil
		end
		return s
	end

	local appliers = nil

	-- The engine has no texts for buff ids, so a stock buff takes the name of an ability that applies it.
	local function applierName(id)
		if appliers == nil then
			appliers = {}
			for i = 1, #BuffRegistry.links do
				local link = BuffRegistry.links[i]
				for _, buff in ipairs(link.buffs) do
					local list = appliers[buff] or {}
					appliers[buff] = list
					table.insert(list, link[1]:find("%d") and #list + 1 or 1, link[1])
				end
			end
		end
		local list = appliers[id] or {}
		for i = 1, #list do
			local name = usable(GetObjectName(FourCC(list[i])))
			if name ~= nil then
				return name
			end
		end
		return nil
	end

	local function describe(e)
		local row = e.row
		if row == nil then
			return e.name or "", e.tip or "", e.icon or DEFAULT_ICON
		end
		local d = described[row.id]
		if d == nil then
			d = {
				name = row.name or applierName(row.id) or row.id,
				tip = row.tip or "",
				icon = usable(row.icon) or DEFAULT_ICON,
			}
			described[row.id] = d
		end
		return d.name, d.tip, d.icon
	end

	local function templatedSlot(n)
		local root = BlzCreateFrame("RestoriaBuffIcon", parent, 0, n)
		if root == nil then
			return nil
		end
		local s = {root = root}
		s.icon = BlzGetFrameByName("RestoriaBuffIconBackdrop", n)
		s.time = BlzGetFrameByName("RestoriaBuffIconText", n)
		s.stacks = BlzGetFrameByName("RestoriaBuffIconStacks", n)
		s.tip = BlzCreateFrame("RestoriaBuffTooltip", parent, 0, n)
		s.title = BlzGetFrameByName("RestoriaBuffTooltipTitle", n)
		s.kind = BlzGetFrameByName("RestoriaBuffTooltipType", n)
		s.value = BlzGetFrameByName("RestoriaBuffTooltipValue", n)
		if s.icon == nil or s.time == nil or s.stacks == nil or s.tip == nil or s.title == nil or s.kind == nil or s.value == nil then
			BlzFrameSetVisible(root, false)
			return nil
		end
		return s
	end

	local function plainText(name, owner, n)
		local f = BlzCreateFrameByType("TEXT", name, owner, "", n)
		BlzFrameSetEnable(f, false)
		return f
	end

	local function plainSlot(n)
		local root = BlzCreateFrameByType("FRAME", "RestoriaBuffIconPlain", parent, "", n)
		local s = {root = root}
		s.icon = BlzCreateFrameByType("BACKDROP", "RestoriaBuffIconPlainBackdrop", root, "", n)
		s.time = plainText("RestoriaBuffIconPlainText", root, n)
		s.stacks = plainText("RestoriaBuffIconPlainStacks", root, n)
		s.tip = BlzCreateFrameByType("BACKDROP", "RestoriaBuffTooltipPlain", parent, "", n)
		BlzFrameSetTexture(s.tip, "UI\\Widgets\\ToolTips\\Human\\human-tooltip-background.blp", 0, true)
		s.title = plainText("RestoriaBuffTooltipPlainTitle", s.tip, n)
		s.kind = plainText("RestoriaBuffTooltipPlainType", s.tip, n)
		s.value = plainText("RestoriaBuffTooltipPlainValue", s.tip, n)
		BlzFrameSetPoint(s.title, FRAMEPOINT_TOPLEFT, s.tip, FRAMEPOINT_TOPLEFT, 0.004, -0.0045)
		BlzFrameSetPoint(s.title, FRAMEPOINT_TOPRIGHT, s.tip, FRAMEPOINT_TOPRIGHT, -0.004, -0.0045)
		BlzFrameSetPoint(s.kind, FRAMEPOINT_TOPLEFT, s.tip, FRAMEPOINT_TOPLEFT, 0.004, -0.0045)
		BlzFrameSetPoint(s.kind, FRAMEPOINT_TOPRIGHT, s.tip, FRAMEPOINT_TOPRIGHT, -0.006, -0.0045)
		BlzFrameSetPoint(s.value, FRAMEPOINT_TOPLEFT, s.tip, FRAMEPOINT_TOPLEFT, 0.004, -0.0275)
		BlzFrameSetPoint(s.value, FRAMEPOINT_TOPRIGHT, s.tip, FRAMEPOINT_TOPRIGHT, -0.004, -0.0275)
		return s
	end

	local function border(s, n, a, ax, ay, b, bx, by)
		local f = BlzCreateFrameByType("BACKDROP", "RestoriaBuffIconBorder", s.root, "", n)
		BlzFrameSetTexture(f, "ReplaceableTextures\\TeamColor\\TeamColor00.blp", 0, true)
		BlzFrameSetPoint(f, FRAMEPOINT_TOPLEFT, s.root, a, ax, ay)
		BlzFrameSetPoint(f, FRAMEPOINT_BOTTOMRIGHT, s.root, b, bx, by)
		BlzFrameSetEnable(f, false)
	end

	local function layout(s, row, i, n)
		local L = BuffBarPanel.LAYOUT
		BlzFrameClearAllPoints(s.root)
		BlzFrameSetAbsPoint(s.root, FRAMEPOINT_TOPLEFT, L.x + (i - 1) * (L.size + 0.003), L.y - (row - 1) * (L.size + 0.013))
		BlzFrameSetSize(s.root, L.size, L.size)
		BlzFrameClearAllPoints(s.icon)
		BlzFrameSetAllPoints(s.icon, s.root)
		BlzFrameClearAllPoints(s.time)
		BlzFrameSetPoint(s.time, FRAMEPOINT_BOTTOMLEFT, s.root, FRAMEPOINT_BOTTOMLEFT, -0.002, -0.012)
		BlzFrameSetPoint(s.time, FRAMEPOINT_TOPRIGHT, s.root, FRAMEPOINT_BOTTOMRIGHT, 0.002, 0)
		BlzFrameSetTextAlignment(s.time, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
		BlzFrameSetEnable(s.time, false)
		BlzFrameClearAllPoints(s.stacks)
		BlzFrameSetPoint(s.stacks, FRAMEPOINT_BOTTOMLEFT, s.icon, FRAMEPOINT_BOTTOMLEFT, 0, 0.0020)
		BlzFrameSetPoint(s.stacks, FRAMEPOINT_TOPRIGHT, s.icon, FRAMEPOINT_TOPRIGHT, -0.0025, 0)
		BlzFrameSetTextAlignment(s.stacks, TEXT_JUSTIFY_BOTTOM, TEXT_JUSTIFY_RIGHT)
		BlzFrameSetEnable(s.stacks, false)
		BlzFrameClearAllPoints(s.tip)
		BlzFrameSetPoint(s.tip, FRAMEPOINT_TOPLEFT, s.icon, FRAMEPOINT_BOTTOMLEFT, 0, row == 1 and -(L.size + 0.028) or -0.015)
		BlzFrameSetLevel(s.tip, 5)
		BlzFrameSetSize(s.tip, TOOLTIP_W + 0.01, 0.05)
		BlzFrameSetTextAlignment(s.kind, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_RIGHT)
		BlzFrameSetTooltip(s.root, s.tip)
		if row == 2 then
			local t = 0.0012
			border(s, n, FRAMEPOINT_TOPLEFT, -t, t, FRAMEPOINT_TOPRIGHT, t, 0)
			border(s, n, FRAMEPOINT_BOTTOMLEFT, -t, 0, FRAMEPOINT_BOTTOMRIGHT, t, -t)
			border(s, n, FRAMEPOINT_TOPLEFT, -t, 0, FRAMEPOINT_BOTTOMLEFT, 0, 0)
			border(s, n, FRAMEPOINT_TOPRIGHT, 0, 0, FRAMEPOINT_BOTTOMRIGHT, t, 0)
		end
		BlzFrameSetVisible(s.root, false)
		s.cache = {}
	end

	local function create()
		local console = BlzGetFrameByName("ConsoleUIBackdrop", 0) or BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
		parent = BlzCreateFrameByType("FRAME", "RestoriaBuffBar", console, "", 0)
		if parent == nil then
			return
		end
		BlzFrameSetLevel(parent, 1)
		BlzFrameSetEnable(parent, false)
		templated = BlzLoadTOCFile(TOC) == true
		if not templated then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 20.00, "|cffff8000Buff bar:|r " .. TOC .. " did not load, plain frames are used.")
		end
		for row = 1, 2 do
			for i = 1, R.TUNING.MAX do
				local n = (row - 1) * R.TUNING.MAX + i
				local s = templated and templatedSlot(n) or nil
				if s == nil then
					templated = false
					s = plainSlot(n)
				end
				layout(s, row, i, n)
				slots[row][i] = s
			end
		end
		BlzFrameSetVisible(parent, false)
	end

	local function changed(s, key, value)
		if s.cache[key] == value then
			return false
		end
		s.cache[key] = value
		return true
	end

	local function fade(s, alpha)
		BlzFrameSetAlpha(s.icon, alpha)
		BlzFrameSetAlpha(s.time, alpha)
		BlzFrameSetAlpha(s.stacks, alpha)
	end

	-- Per tick only the flicker and the whole seconds left are compared; strings are built when they change.
	local function fill(s, e, now, harmful)
		local name, tip, icon = describe(e)
		local remaining = R.remaining(e, now)
		if changed(s, "icon", icon) then
			BlzFrameSetTexture(s.icon, icon, 0, true)
		end
		local secs = remaining ~= nil and remaining > 0 and math.ceil(remaining) or 0
		local newSecs = changed(s, "secs", secs)
		local newHarm = changed(s, "kind", harmful)
		if newSecs or newHarm then
			local short = R.shortSeconds(secs)
			BlzFrameSetText(s.time, short ~= "" and ((harmful and "|cffff5050" or "|cffffffff") .. short .. "|r") or "")
		end
		if newHarm then
			BlzFrameSetText(s.kind, harmful and "|cffff5050Debuff|r" or "|cff80ff80Buff|r")
		end
		if changed(s, "stacks", e.stacks) then
			BlzFrameSetText(s.stacks, e.stacks ~= nil and e.stacks > 1 and tostring(e.stacks) or "")
		end
		local alpha = R.alpha(remaining, now)
		if changed(s, "alpha", alpha) then
			fade(s, alpha)
		end
		if changed(s, "title", name) then
			BlzFrameSetText(s.title, name)
		end
		local newTip = changed(s, "tip", tip)
		if newSecs or newTip then
			local long = secs > 0 and R.longTime(secs) or nil
			local value = tip
			if long ~= nil then
				value = (tip ~= "" and (tip .. "|n|n") or "") .. "|cffffcc00Time left:|r " .. long
			end
			BlzFrameSetText(s.value, value)
			BlzFrameSetSize(s.value, TOOLTIP_W, 0.00)
			BlzFrameSetSize(s.tip, TOOLTIP_W + 0.01, BlzFrameGetHeight(s.value) + 0.031)
		end
	end

	function BuffBarPanel.render(rows, now, visible)
		if parent == nil then
			return
		end
		if visible ~= shown then
			shown = visible
			BlzFrameSetVisible(parent, visible)
		end
		if not visible then
			return
		end
		for row = 1, 2 do
			local list = row == 1 and rows.buffs or rows.debuffs
			for i = 1, R.TUNING.MAX do
				local s, e = slots[row][i], list[i]
				if e ~= nil then
					fill(s, e, now, row == 2)
				end
				if changed(s, "shown", e ~= nil) then
					BlzFrameSetVisible(s.root, e ~= nil)
					if e == nil then
						BlzFrameSetVisible(s.tip, false)
					end
				end
			end
		end
	end

	function BuffBarPanel.slot(row, i)
		return slots[row][i]
	end

	function BuffBarPanel.shown(row)
		local n = 0
		for i = 1, #slots[row] do
			if BlzFrameIsVisible(slots[row][i].root) then
				n = n + 1
			end
		end
		return n
	end

	function BuffBarPanel.isShown()
		return parent ~= nil and BlzFrameIsVisible(parent)
	end

	function BuffBarPanel.templated()
		return templated
	end

	function BuffBarPanel.showTooltip(row, i, on)
		BlzFrameSetVisible(slots[row][i].tip, on)
	end

	function BuffBarPanel.init()
		local t = CreateTimer()
		TimerStart(t, 0.00, false, function()
			DestroyTimer(t)
			create()
		end)
	end
end
