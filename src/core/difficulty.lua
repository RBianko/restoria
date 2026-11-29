Difficulty = {
	MAX_PLAYERS = 7,
	CHECK_EVERY = 60.00,
	TABLE = {
		hostileDamage = {0.70, 0.85, 1.00, 1.00, 1.10, 1.15, 1.20},
		bossHp = {1.00, 1.50, 2.00, 2.50, 3.00, 3.50, 4.00},
		creepHp = {1.00, 1.00, 1.10, 1.20, 1.30, 1.40, 1.50},
	},
}

do
	local current = nil
	local creeps = {}

	local function clamp(n)
		return math.max(1, math.min(Difficulty.MAX_PLAYERS, math.floor(n or 1)))
	end

	function Difficulty.factor(name, n)
		return Difficulty.TABLE[name][clamp(n)]
	end

	function Difficulty.players()
		local count = 0
		for i = 0, bj_MAX_PLAYERS - 1 do
			local p = Player(i)
			if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(p) == MAP_CONTROL_USER then
				count = count + 1
			end
		end
		return count
	end

	function Difficulty.current()
		if current == nil then
			current = clamp(Difficulty.players())
		end
		return current
	end

	-- Hostile = owned by a non-user player that is an enemy of the user who owns the target.
	function Difficulty.hostileScale(sourceOwner, targetOwner, n)
		if GetPlayerController(targetOwner) ~= MAP_CONTROL_USER or GetPlayerController(sourceOwner) == MAP_CONTROL_USER then
			return 1.00
		end
		if not IsPlayerEnemy(sourceOwner, targetOwner) then
			return 1.00
		end
		return Difficulty.factor("hostileDamage", n)
	end

	function Difficulty.onBeforeDamage(event)
		if event.source == nil or event.target == nil then
			return
		end
		local scale = Difficulty.hostileScale(GetOwningPlayer(event.source), GetOwningPlayer(event.target), Difficulty.current())
		if scale ~= 1.00 then
			event.amount = event.amount * scale
		end
	end

	function Difficulty.creepMaxHp(base, n)
		return math.floor(base * Difficulty.factor("creepHp", n) + 0.5)
	end

	-- Keeps the life proportion; the base is the unit's max HP when it was first registered.
	local function rescale(u, creep, n)
		local hp = Difficulty.creepMaxHp(creep.base, n)
		if hp == creep.hp or not UnitAlive(u) then
			return
		end
		local ratio = GetWidgetLife(u) / BlzGetUnitMaxHP(u)
		BlzSetUnitMaxHP(u, hp)
		SetWidgetLife(u, math.max(1.00, ratio * hp))
		creep.hp = hp
	end

	function Difficulty.addCreep(u)
		local base = BlzGetUnitMaxHP(u)
		local creep = {base = base, hp = base}
		creeps[u] = creep
		rescale(u, creep, Difficulty.current())
	end

	function Difficulty.removeCreep(u)
		creeps[u] = nil
	end

	function Difficulty.creepBase(u)
		return creeps[u] and creeps[u].base
	end

	-- Sets the player count and rescales living registered creeps; tests pass n to simulate other counts.
	function Difficulty.update(n)
		current = clamp(n or Difficulty.players())
		udg_PlayersCount = current
		for u, creep in pairs(creeps) do
			rescale(u, creep, current)
		end
	end

	function Difficulty.init()
		Difficulty.update()
		Damage.onBefore(Difficulty.onBeforeDamage)
		local t = CreateTrigger()
		for i = 0, bj_MAX_PLAYERS - 1 do
			TriggerRegisterPlayerEvent(t, Player(i), EVENT_PLAYER_LEAVE)
		end
		-- The leaving slot may still read as playing during the event.
		local later = CreateTimer()
		TriggerAddAction(t, function()
			TimerStart(later, 1.00, false, function()
				Difficulty.update()
			end)
		end)
		TimerStart(CreateTimer(), Difficulty.CHECK_EVERY, true, function()
			Difficulty.update()
		end)
	end
end
