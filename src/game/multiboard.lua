PlayerBoardView = {
	POLL = 1.00,
	BUILD_AT = 1.00,
}

do
	local board = nil
	local slotIds = {}
	local items = {}
	local shown = {}
	local shownWidths = {}
	local shownTitle = nil
	local painted = nil
	local held = false
	local deferTimer = nil
	local deferred = false
	local cover = nil

	local function stateOf(p)
		local state = GetPlayerSlotState(p)
		if state == PLAYER_SLOT_STATE_PLAYING then
			return "playing"
		elseif state == PLAYER_SLOT_STATE_LEFT then
			return "left"
		end
		return "empty"
	end

	local function heroOf(id)
		local hero = udg_HeroPlayer[id]
		if hero == nil or GetUnitTypeId(hero) == 0 then
			return nil
		end
		local typeId = GetUnitTypeId(hero)
		local items = {}
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil then
				items[slot + 1] = GetItemTypeId(it)
			end
		end
		return {
			name = GetUnitName(hero),
			typeId = typeId,
			icon = BlzGetAbilityIcon(typeId),
			level = GetHeroLevel(hero),
			items = items,
		}
	end

	function PlayerBoardView.snapshot()
		local out = {}
		for i = 1, #slotIds do
			local id = slotIds[i]
			local p = Player(id - 1)
			local left = GetPlayerSlotState(p) == PLAYER_SLOT_STATE_LEFT
			out[i] = {
				id = id,
				name = GetPlayerName(p),
				color = udg_PlayerColor[id],
				left = left,
				hero = (not left) and heroOf(id) or nil,
			}
		end
		return out
	end

	local function releaseItems()
		for r = 1, #items do
			for c = 1, #items[r] do
				MultiboardReleaseItem(items[r][c])
			end
		end
		items = {}
	end

	local function ensureRows(n)
		if #items == n then
			return
		end
		releaseItems()
		MultiboardSetRowCount(board, n)
		for r = 1, n do
			items[r] = {}
			for c = 1, PlayerBoard.COLUMNS do
				items[r][c] = MultiboardGetItem(board, r - 1, c - 1)
			end
		end
		shown = {}
		shownWidths = {}
	end

	-- Multiboard items are fetched once per row count, so the text diff below never creates handles and may differ per client.
	function PlayerBoardView.paint(model)
		if board == nil then
			return
		end
		ensureRows(#model.rows)
		if shownTitle ~= model.title then
			MultiboardSetTitleText(board, model.title)
			shownTitle = model.title
		end
		for r = 1, #model.rows do
			shown[r] = shown[r] or {}
			for c = 1, PlayerBoard.COLUMNS do
				local it = items[r][c]
				local want = model.rows[r].cells[c]
				local was = shown[r][c]
				if was == nil or was.text ~= want.text then
					MultiboardSetItemValue(it, want.text)
				end
				if was == nil or was.icon ~= want.icon then
					MultiboardSetItemStyle(it, true, want.icon ~= nil)
					if want.icon ~= nil then
						MultiboardSetItemIcon(it, want.icon)
					end
				end
				shown[r][c] = {text = want.text, icon = want.icon}
			end
		end
		for c = 1, PlayerBoard.COLUMNS do
			if shownWidths[c] ~= model.widths[c] then
				for r = 1, #items do
					MultiboardSetItemWidth(items[r][c], model.widths[c])
				end
				shownWidths[c] = model.widths[c]
			end
		end
		painted = model
	end

	function PlayerBoardView.refresh()
		if board == nil or held then
			return
		end
		local model = PlayerBoard.build(PlayerBoardView.snapshot())
		for i = 1, #model.rows do
			udg_HeroItemLevel[model.rows[i].id] = model.rows[i].gs or 0
		end
		PlayerBoardView.paint(model)
	end

	-- Drop events still see the dropped item in its slot, so event refreshes wait for a 0 s timer.
	function PlayerBoardView.refreshSoon()
		if board == nil or deferred then
			return
		end
		deferred = true
		TimerStart(deferTimer, 0.00, false, function()
			deferred = false
			PlayerBoardView.refresh()
		end)
	end

	function PlayerBoardView.hold(on)
		held = on == true
		if not held then
			PlayerBoardView.refresh()
		end
	end

	function PlayerBoardView.board()
		return board
	end

	-- The engine shows one multiboard at a time; while another board covers this one, show() leaves it alone.
	function PlayerBoardView.show()
		if board ~= nil and cover == nil then
			MultiboardDisplay(board, true)
		end
	end

	function PlayerBoardView.cover(other)
		cover = other
	end

	function PlayerBoardView.uncover()
		cover = nil
		PlayerBoardView.show()
	end

	function PlayerBoardView.covered()
		return cover
	end

	function PlayerBoardView.slots()
		return slotIds
	end

	function PlayerBoardView.painted()
		return painted
	end

	function PlayerBoardView.build()
		local players = {}
		for id = 1, 7 do
			local p = Player(id - 1)
			players[id] = {id = id, user = GetPlayerController(p) == MAP_CONTROL_USER, state = stateOf(p)}
		end
		slotIds = PlayerBoard.slots(players)
		board = CreateMultiboard()
		MultiboardSetColumnCount(board, PlayerBoard.COLUMNS)
		udg_MultiboardPlayers = board
		PlayerBoardView.refresh()
		PlayerBoardView.show()
		TimerStart(CreateTimer(), PlayerBoardView.POLL, true, PlayerBoardView.refresh)
	end

	function PlayerBoardView.init()
		deferTimer = CreateTimer()
		Events.onUnit(EVENT_PLAYER_HERO_LEVEL, PlayerBoardView.refreshSoon)
		Items.onChanged(PlayerBoardView.refreshSoon)
		local leave = CreateTrigger()
		for id = 0, 6 do
			TriggerRegisterPlayerEventLeave(leave, Player(id))
		end
		TriggerAddAction(leave, PlayerBoardView.refreshSoon)
		TimerStart(CreateTimer(), PlayerBoardView.BUILD_AT, false, PlayerBoardView.build)
	end
end
