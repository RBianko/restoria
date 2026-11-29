SkillBooks = {}

do
	local PET = FourCC("U002")
	local LEVEL_UP_EFFECT = "Abilities\\Spells\\Items\\AIam\\AIamTarget.mdl"
	local CANCEL = "TRIGSTR_5632"
	local MESSAGES = {profession = "TRIGSTR_5634", none = "TRIGSTR_5635"}
	-- The dialog lists every candidate plus Cancel; more than this would not fit, so such a profession fails at load.
	local MAX_CHOICES = 7

	-- A book of tier n raises one profession skill from level n - 1 to n.
	local BOOKS = {
		{item = "I02Y", tier = 2},
		{item = "I035", tier = 3},
		{item = "I037", tier = 4},
		{item = "I038", tier = 5},
	}

	local tierOf = {}
	for i = 1, #BOOKS do
		tierOf[FourCC(BOOKS[i].item)] = BOOKS[i].tier
	end

	for i = 1, #Professions.list do
		local profession = Professions.list[i]
		if #profession.skills > MAX_CHOICES then
			error("SkillBooks: " .. profession.id .. " has " .. #profession.skills .. " skills, a book dialog fits " .. MAX_CHOICES)
		end
	end

	function SkillBooks.tierOf(itemTypeId)
		return tierOf[itemTypeId]
	end

	function SkillBooks.candidates(profession, tier, levelOf, maxLevelOf)
		local list = {}
		for i = 1, #profession.skills do
			local skill = profession.skills[i]
			if levelOf(skill.id) == tier - 1 and tier <= maxLevelOf(skill.id) then
				list[#list + 1] = skill
			end
		end
		return list
	end

	-- The candidates in profession order, or nil and why the book is refunded ("profession" or "none").
	function SkillBooks.plan(profession, tier, levelOf, maxLevelOf)
		if profession == nil then
			return nil, "profession"
		end
		local list = SkillBooks.candidates(profession, tier, levelOf, maxLevelOf)
		if #list == 0 then
			return nil, "none"
		end
		return list
	end

	-- "charge" puts the used charge back on the book; "copy" creates a new book (the used one is gone).
	function SkillBooks.refundKind(consumed, stillExists)
		if consumed or not stillExists then
			return "copy"
		end
		return "charge"
	end

	function SkillBooks.maxLevel(hero, abilityId)
		local ability = BlzGetUnitAbility(hero, abilityId)
		if ability == nil then
			return 0
		end
		return BlzGetAbilityIntegerField(ability, ABILITY_IF_LEVELS)
	end

	local dialogs = {}
	local pending = {}

	local function refund(player, book)
		if SkillBooks.refundKind(book.consumed, GetItemTypeId(book.item) == book.typeId) == "charge" then
			SetItemCharges(book.item, GetItemCharges(book.item) + 1)
			return book.item
		end
		local hero = book.hero
		if GetUnitTypeId(hero) == 0 then
			hero = udg_HeroPlayer[GetConvertedPlayerId(player)]
		end
		if hero == nil or GetUnitTypeId(hero) == 0 then
			return nil
		end
		local copy = CreateItem(book.typeId, GetUnitX(hero), GetUnitY(hero))
		SetItemCharges(copy, 1)
		Items.bind(copy, book.owner)
		UnitAddItem(hero, copy)
		return copy
	end

	-- Inside the use event the used book still occupies its slot; the engine removes it after the handlers.
	local function refundAfterEvent(player, book)
		local timer = CreateTimer()
		TimerStart(timer, 0.00, false, function()
			DestroyTimer(timer)
			refund(player, book)
		end)
	end

	local function close(player)
		local state = pending[player]
		pending[player] = nil
		if state ~= nil then
			DialogDisplay(player, state.dialog, false)
		end
		return state
	end

	function SkillBooks.click(player, button)
		local state = close(player)
		if state == nil then
			return nil
		end
		local skill = nil
		for i = 1, #state.buttons do
			if state.buttons[i] == button then
				skill = state.skills[i]
			end
		end
		local hero = state.book.hero
		if skill == nil or GetUnitTypeId(hero) == 0 or GetUnitAbilityLevel(hero, skill.id) ~= state.tier - 1 then
			refund(player, state.book)
			return nil
		end
		SetUnitAbilityLevel(hero, skill.id, state.tier)
		DestroyEffect(AddSpecialEffectTarget(LEVEL_UP_EFFECT, hero, "origin"))
		DisplayTimedTextToPlayer(player, 0, 0, 10.00, "|cffffcc00" .. GetAbilityName(skill.id) .. "|r is now level " .. state.tier .. ".")
		return skill
	end

	function SkillBooks.pending(player)
		return pending[player]
	end

	local function dialogOf(player)
		local dialog = dialogs[player]
		if dialog == nil then
			dialog = DialogCreate()
			dialogs[player] = dialog
			local trigger = CreateTrigger()
			TriggerRegisterDialogEvent(trigger, dialog)
			TriggerAddAction(trigger, function()
				SkillBooks.click(player, GetClickedButton())
			end)
		end
		return dialog
	end

	local function show(player, book, tier, skills)
		local dialog = dialogOf(player)
		DialogClear(dialog)
		DialogSetMessage(dialog, "Select skill to upgrade - Level " .. tier)
		local state = {dialog = dialog, book = book, tier = tier, skills = skills, buttons = {}}
		for i = 1, #skills do
			state.buttons[i] = DialogAddButton(dialog, GetAbilityName(skills[i].id), 0)
		end
		state.cancel = DialogAddButton(dialog, CANCEL, 0)
		pending[player] = state
		DialogDisplay(player, dialog, true)
	end

	local function onUse(unit)
		local item = GetManipulatedItem()
		local tier = tierOf[GetItemTypeId(item)]
		if tier == nil then
			return
		end
		local player = GetOwningPlayer(unit)
		local previous = close(player)
		if previous ~= nil then
			refund(player, previous.book)
		end
		-- Charges are already reduced here: 0 means the engine removes the book after this event.
		local book = {
			item = item, typeId = GetItemTypeId(item), consumed = GetItemCharges(item) == 0, owner = Items.ownerOf(item), hero = unit,
		}
		local skills, reason = SkillBooks.plan(Professions.of(GetUnitTypeId(unit)), tier, function(id)
			return GetUnitAbilityLevel(unit, id)
		end, function(id)
			return SkillBooks.maxLevel(unit, id)
		end)
		if skills == nil then
			DisplayTimedTextToPlayer(player, 0, 0, 30.00, MESSAGES[reason])
			refundAfterEvent(player, book)
			return
		end
		show(player, book, tier, skills)
	end

	Events.onUnit(EVENT_PLAYER_UNIT_USE_ITEM, onUse)

	-- Object data still gates A049 and A02D on tech R000 at the hero's level.
	Events.onUnit(EVENT_PLAYER_HERO_LEVEL, function(hero)
		if GetUnitTypeId(hero) ~= PET then
			SetPlayerTechResearchedSwap(FourCC("R000"), GetUnitLevel(hero), GetOwningPlayer(hero))
		end
	end)
end
