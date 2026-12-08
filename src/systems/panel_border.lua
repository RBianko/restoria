PanelBorder = {
	OUTSET = 0.002,
}

do
	local TOC = "war3mapImported\\RestoriaPanelBorder.toc"
	local loaded = nil

	function PanelBorder.create(parent, n)
		if loaded == nil then
			loaded = BlzLoadTOCFile(TOC) == true
			if not loaded then
				DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 20.00, "|cffff8000Panels:|r " .. TOC .. " did not load, panels have no border.")
			end
		end
		if not loaded then
			return nil
		end
		local f = BlzCreateFrame("RestoriaPanelBorder", parent, 0, n)
		if f ~= nil then
			BlzFrameSetEnable(f, false)
		end
		return f
	end

	function PanelBorder.place(f, x, y, w, h)
		if f == nil then
			return
		end
		local o = PanelBorder.OUTSET
		BlzFrameClearAllPoints(f)
		BlzFrameSetAbsPoint(f, FRAMEPOINT_TOPLEFT, x - o, y + o)
		BlzFrameSetSize(f, w + 2 * o, h + 2 * o)
	end
end
