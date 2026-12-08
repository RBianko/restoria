do
	local OPEN_X, OPEN_Y = 2800, -10000
	local TIERS = {
		{quality = "common", code = "I006", tint = {255, 255, 255}},
		{quality = "uncommon", code = "I000", tint = {110, 255, 110}},
		{quality = "rare", code = "I03N", tint = {90, 160, 255}},
		{quality = "legendary", code = "I598", tint = {255, 150, 40}},
	}

	AT_Test("item_tint_fields", function()
		for _, tier in ipairs(TIERS) do
			local it = CreateItem(FourCC(tier.code), OPEN_X, OPEN_Y)
			local r = BlzGetItemIntegerField(it, ITEM_IF_TINTING_COLOR_RED)
			local g = BlzGetItemIntegerField(it, ITEM_IF_TINTING_COLOR_GREEN)
			local b = BlzGetItemIntegerField(it, ITEM_IF_TINTING_COLOR_BLUE)
			local a = BlzGetItemIntegerField(it, ITEM_IF_TINTING_COLOR_ALPHA)
			RemoveItem(it)
			AT_Log("FACT item_tint " .. tier.code .. " " .. tier.quality .. " = " .. r .. "," .. g .. "," .. b .. " alpha " .. a)
			AT_Check(r ~= 0 or g ~= 0 or b ~= 0, "the engine reads no tint for " .. tier.code .. " (0,0,0)")
			AT_Equal(r .. "," .. g .. "," .. b, table.concat(tier.tint, ","), tier.code .. " " .. tier.quality .. " tint")
		end
	end)

	AT_Test("item_tint_tiers", function()
		FV_WithHero(5, function(hero)
			SetUnitX(hero, OPEN_X)
			SetUnitY(hero, OPEN_Y - 300)
			IssueImmediateOrder(hero, "stop")
			local items = {}
			local distance = GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)
			local ok, err = pcall(function()
				for i, tier in ipairs(TIERS) do
					local x = OPEN_X + (i - 2.5) * 110
					AT_Check(not IsTerrainPathable(x, OPEN_Y + 150, PATHING_TYPE_WALKABILITY), "item spot " .. i .. " not walkable")
					items[i] = CreateItem(FourCC(tier.code), x, OPEN_Y + 150)
				end
				ClearSelection()
				BossMeter.hide(Player(0))
				SetCameraPosition(OPEN_X, OPEN_Y + 150)
				SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, 900, 0)
				-- The zone title of the new spot fades out after 6.9 s.
				AT_Wait(7.0)
				ClearTextMessages()
				AT_Log("INFO SCREENSHOT item_tint_tiers")
				AT_Wait(0.6)
			end)
			SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, distance, 0)
			for _, it in pairs(items) do
				RemoveItem(it)
			end
			if not ok then
				error(err, 0)
			end
		end)
	end)
end
