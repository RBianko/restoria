SkillMarks = {}

do
	local SWEEP = 0.10

	-- Expired marks read as absent at once; sweep drops them and calls onExpire.
	function SkillMarks.newStore(now)
		local store = {}
		local byTarget = {}
		local all = {}

		local function live(mark, t)
			return mark.stacks > 0 and (mark.expires == nil or mark.expires > t)
		end

		local function slot(target, name, owner)
			local names = byTarget[target]
			local list = names and names[name]
			if list == nil then
				return nil, nil
			end
			for i = 1, #list do
				if owner == nil or list[i].owner == owner then
					return list[i], list
				end
			end
			return nil, list
		end

		local function drop(mark)
			mark.stacks = 0
			local names = byTarget[mark.target]
			local list = names and names[mark.name]
			if list == nil then
				return
			end
			for i = #list, 1, -1 do
				if list[i] == mark then
					table.remove(list, i)
				end
			end
			if #list == 0 then
				names[mark.name] = nil
			end
		end

		function store.add(target, name, opts)
			opts = opts or {}
			local t = now()
			local mark, list = slot(target, name, opts.owner)
			if mark ~= nil and not live(mark, t) then
				drop(mark)
				mark = nil
				list = nil
			end
			if mark == nil then
				mark = {target = target, name = name, owner = opts.owner, stacks = 0, data = opts.data or {}}
				local names = byTarget[target]
				if names == nil then
					names = {}
					byTarget[target] = names
				end
				list = names[name]
				if list == nil then
					list = {}
					names[name] = list
				end
				list[#list + 1] = mark
			end
			mark.stacks = mark.stacks + (opts.stacks or 1)
			if opts.max ~= nil and mark.stacks > opts.max then
				mark.stacks = opts.max
			end
			if opts.duration ~= nil then
				mark.expires = t + opts.duration
				if not mark.queued then
					mark.queued = true
					all[#all + 1] = mark
				end
			end
			if opts.onExpire ~= nil then
				mark.onExpire = opts.onExpire
			end
			return mark
		end

		-- owner nil: the oldest live mark of any owner.
		function store.get(target, name, owner)
			local names = byTarget[target]
			local list = names and names[name]
			if list == nil then
				return nil
			end
			local t = now()
			for i = 1, #list do
				local mark = list[i]
				if (owner == nil or mark.owner == owner) and live(mark, t) then
					return mark
				end
			end
			return nil
		end

		function store.stacks(target, name, owner)
			local mark = store.get(target, name, owner)
			return mark ~= nil and mark.stacks or 0
		end

		-- No onExpire.
		function store.consume(target, name, owner)
			local mark = store.get(target, name, owner)
			if mark == nil then
				return 0, nil
			end
			local stacks = mark.stacks
			drop(mark)
			return stacks, mark
		end

		function store.remove(target, name, owner)
			store.consume(target, name, owner)
		end

		function store.clear(target)
			local names = byTarget[target]
			if names == nil then
				return
			end
			byTarget[target] = nil
			for i = 1, #all do
				if all[i].target == target then
					all[i].stacks = 0
				end
			end
		end

		-- Returns how many marks still wait for their expiry.
		function store.sweep()
			local t = now()
			local expired, kept = {}, {}
			for i = 1, #all do
				local mark = all[i]
				if mark.stacks > 0 then
					if mark.expires <= t then
						expired[#expired + 1] = mark
					else
						kept[#kept + 1] = mark
					end
				end
			end
			all = kept
			for i = 1, #expired do
				local mark = expired[i]
				local stacks = mark.stacks
				drop(mark)
				if mark.onExpire ~= nil then
					mark.stacks = stacks
					SafeCall(mark.onExpire, mark)
					mark.stacks = 0
				end
			end
			return #all
		end

		return store
	end

	local store = nil
	local ticking = nil
	local ownerIds = {}
	local ownerCount = 0

	local function game()
		if store == nil then
			store = SkillMarks.newStore(Clock.now)
			OnUnitDeindex(function()
				store.clear(GetIndexedUnit())
				ownerIds[GetIndexedUnit()] = nil
			end)
		end
		return store
	end

	local function startSweep()
		if ticking ~= nil then
			return
		end
		ticking = CreateTimer()
		TimerStart(ticking, SWEEP, true, function()
			if store.sweep() == 0 then
				PauseTimer(ticking)
				DestroyTimer(ticking)
				ticking = nil
			end
		end)
	end

	-- One bar entry per mark name and owner; owners are numbered in the order they first mark someone.
	local function barKey(name, owner)
		if owner == nil then
			return "mark_" .. name
		end
		local id = ownerIds[owner]
		if id == nil then
			ownerCount = ownerCount + 1
			id = ownerCount
			ownerIds[owner] = id
		end
		return "mark_" .. name .. "_" .. id
	end

	local function showMark(target, name, mark)
		local show = mark.show
		BuffBar.show(target, barKey(name, mark.owner), {name = show.name, icon = show.icon, tip = show.tip, harmful = show.harmful,
			duration = mark.expires ~= nil and mark.expires - Clock.now() or nil, stacks = mark.stacks})
	end

	-- opts.show = {name, icon, tip, harmful} puts the mark on the buff bar of the hero carrying it.
	function SkillMarks.add(target, name, opts)
		local mark = game().add(target, name, opts)
		if mark.expires ~= nil then
			startSweep()
		end
		if opts ~= nil and opts.show ~= nil then
			mark.show = opts.show
		end
		if mark.show ~= nil then
			SafeCall(showMark, target, name, mark)
		end
		return mark
	end

	function SkillMarks.get(target, name, owner)
		return game().get(target, name, owner)
	end

	function SkillMarks.stacks(target, name, owner)
		return game().stacks(target, name, owner)
	end

	function SkillMarks.consume(target, name, owner)
		local stacks, mark = game().consume(target, name, owner)
		if mark ~= nil and mark.show ~= nil and game().get(target, name, mark.owner) == nil then
			SafeCall(BuffBar.hide, target, barKey(name, mark.owner))
		end
		return stacks, mark
	end

	function SkillMarks.remove(target, name, owner)
		SkillMarks.consume(target, name, owner)
	end

	function SkillMarks.clear(target)
		game().clear(target)
	end
end
