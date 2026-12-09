do
	local P = Player(0)
	local CARRIER = FourCC("Amls")
	local SENTINEL = "RSL?"
	local PREFIX = "RSLP"
	local received = {}
	local sent = {}

	local function now()
		return Clock.fine()
	end

	local function dir()
		return AT_SaveRoot .. "\\probe"
	end

	local function payloadOf(n, tag)
		local parts = {"RSL1|name=" .. tag .. "|seq=1|played=0|code="}
		local alphabet = "abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789-"
		local len = #parts[1]
		local i = 0
		while len < n do
			i = i + 1
			local k = (i * 7) % #alphabet + 1
			parts[#parts + 1] = alphabet:sub(k, k)
			len = len + 1
		end
		return table.concat(parts)
	end

	local function writeLua(path, payload, userTag)
		local open = userTag or "//!beginusercode"
		local close = userTag and "//! endusercode" or "//!endusercode"
		PreloadGenClear()
		PreloadGenStart()
		Preload('")\nendfunction\n' .. open .. "\nlocal p={} local i=function(s) p[#p+1]=s end--[[")
		for k = 1, #payload, 200 do
			Preload("]]i([[" .. payload:sub(k, k + 199) .. "]])--[[")
		end
		Preload("]]BlzSetAbilityTooltip(" .. I2S(CARRIER) .. ",table.concat(p),0)\n" .. close .. "\nfunction a takes nothing returns nothing\n// probe\n//")
		PreloadGenEnd(path)
	end

	local function writeJassName(path, payload)
		PreloadGenClear()
		PreloadGenStart()
		Preload('")\ncall SetPlayerName(Player(12), "' .. payload .. '")\n//')
		PreloadGenEnd(path)
	end

	local function read(path)
		local original = BlzGetAbilityTooltip(CARRIER, 0)
		BlzSetAbilityTooltip(CARRIER, SENTINEL, 0)
		Preloader(path)
		local got = BlzGetAbilityTooltip(CARRIER, 0)
		BlzSetAbilityTooltip(CARRIER, original, 0)
		AT_Equal(BlzGetAbilityTooltip(CARRIER, 0), original, "carrier tooltip restored")
		if got == SENTINEL then
			return nil
		end
		return got
	end

	local function readJassName(path)
		local carrier = Player(12)
		local original = GetPlayerName(carrier)
		SetPlayerName(carrier, SENTINEL)
		Preloader(path)
		local got = GetPlayerName(carrier)
		SetPlayerName(carrier, original)
		if got == SENTINEL then
			return nil
		end
		return got
	end

	local function describe(got, expected, old)
		if got == nil then
			return "nothing"
		elseif got == expected then
			return "new"
		elseif old ~= nil and got == old then
			return "old"
		end
		return "other(" .. #got .. ")"
	end

	local originalMain = main
	function main()
		originalMain()
		now()
		local t = CreateTrigger()
		BlzTriggerRegisterPlayerSyncEvent(t, P, PREFIX, false)
		TriggerAddAction(t, function()
			local data = BlzGetTriggerSyncData()
			received[#received + 1] = {data = data, at = now(), from = GetPlayerId(GetTriggerPlayer())}
		end)
		if GetLocalPlayer() == P then
			sent.main = BlzSendSyncData(PREFIX, "main")
		end
		local t0 = CreateTimer()
		TimerStart(t0, 0.0, false, function()
			if GetLocalPlayer() == P then
				sent.t0 = BlzSendSyncData(PREFIX, "t0")
			end
			sent.t0at = now()
		end)
		local t5 = CreateTimer()
		TimerStart(t5, 0.5, false, function()
			if GetLocalPlayer() == P then
				sent.t05 = BlzSendSyncData(PREFIX, "t05")
			end
			sent.t05at = now()
		end)
		writeLua(dir() .. "\\early.txt", payloadOf(120, "early"))
	end

	local function findReceived(data)
		for i = 1, #received do
			if received[i].data == data then
				return received[i]
			end
		end
		return nil
	end

	AT_Test("probe_e1_lua_file_read", function()
		local payload = payloadOf(450, "dru")
		writeLua(dir() .. "\\sub\\a.txt", payload)
		writeLua(dir() .. "\\b.txt", payloadOf(300, "bee"))
		local got = read(dir() .. "\\sub\\a.txt")
		AT_Log("FACT e1_lua_user_code = " .. (got == nil and "nothing" or (got == payload and "payload intact" or "len " .. #got)))
		local spaced = payloadOf(210, "spc")
		writeLua(dir() .. "\\spaced.txt", spaced, "//! beginusercode")
		local gotSpaced = read(dir() .. "\\spaced.txt")
		AT_Log("FACT e1_spaced_tag = " .. describe(gotSpaced, spaced))
		writeLua(dir() .. "\\empty.txt", "")
		local gotEmpty = read(dir() .. "\\empty.txt")
		AT_Log("FACT e1_empty_payload = " .. (gotEmpty == nil and "nothing" or "'" .. gotEmpty .. "' len " .. #gotEmpty))
		AT_Log("FACT e1_missing_file = " .. tostring(read(dir() .. "\\never_written.txt")))
		local jass = payloadOf(200, "jas")
		writeJassName(dir() .. "\\name.txt", jass)
		AT_Log("FACT e1_setplayername_carrier = " .. describe(readJassName(dir() .. "\\name.txt"), jass))
		AT_Equal(got, payload, "450-char payload read back")
		AT_Equal(gotEmpty, "", "empty payload reads as empty string")
	end)

	AT_Test("probe_e2_cache", function()
		local first = payloadOf(450, "dru")
		local second = payloadOf(380, "two")
		writeLua(dir() .. "\\sub\\a.txt", second)
		AT_Log("FACT e2_reread_after_rewrite = " .. describe(read(dir() .. "\\sub\\a.txt"), second, first))
		AT_Wait(1.0)
		AT_Log("FACT e2_reread_after_rewrite_1s = " .. describe(read(dir() .. "\\sub\\a.txt"), second, first))
		AT_Log("FACT e2_written_earlier_read_now = " .. describe(read(dir() .. "\\b.txt"), payloadOf(300, "bee")))
		AT_Log("FACT e2_written_in_main_read_now = " .. describe(read(dir() .. "\\early.txt"), payloadOf(120, "early")))
		local c = payloadOf(150, "cee")
		AT_Equal(read(dir() .. "\\c.txt"), nil, "c.txt missing at first")
		writeLua(dir() .. "\\c.txt", c)
		AT_Log("FACT e2_missing_then_written = " .. describe(read(dir() .. "\\c.txt"), c))
		writeLua(dir() .. "\\d.txt", payloadOf(100, "dd1"))
		local d2 = payloadOf(110, "dd2")
		writeLua(dir() .. "\\d.txt", d2)
		AT_Log("FACT e2_written_twice_then_read = " .. describe(read(dir() .. "\\d.txt"), d2, payloadOf(100, "dd1")))
	end)

	AT_Test("probe_e3_e4_sync", function()
		AT_Log("FACT e3_sent main=" .. tostring(sent.main) .. " t0=" .. tostring(sent.t0) .. "@" .. tostring(sent.t0at) .. " t05=" .. tostring(sent.t05) .. "@" .. tostring(sent.t05at))
		for _, tag in ipairs({"main", "t0", "t05"}) do
			local r = findReceived(tag)
			AT_Log("FACT e3_received_" .. tag .. " = " .. (r and string.format("at %.3f from %d", r.at, r.from) or "never"))
		end
		local start = now()
		sent.now = BlzSendSyncData(PREFIX, "now")
		AT_WaitUntil(function() return findReceived("now") ~= nil end, 5, 0.01)
		local r = findReceived("now")
		AT_Log("FACT e3_delay_single_player = " .. (r and string.format("%.3f s", r.at - start) or "never"))
		local cases = {{"n254", 254}, {"n255", 255}, {"n256", 256}, {"n300", 300}, {"n600", 600}}
		for _, case in ipairs(cases) do
			local data = case[1] .. string.rep("x", case[2] - #case[1])
			case.data, case.ok = data, BlzSendSyncData(PREFIX, data)
		end
		local special = "a|b=c-d_e\nf\rg~h"
		local okSpecial = BlzSendSyncData(PREFIX, special)
		local long = string.rep("p", 251)
		local okLongPrefix = BlzSendSyncData(long, "z")
		AT_Wait(1.0)
		for _, case in ipairs(cases) do
			local got = nil
			for i = 1, #received do
				if received[i].data:sub(1, #case[1]) == case[1] then
					got = received[i].data
				end
			end
			AT_Log("FACT e4_send_" .. case[2] .. " = returned " .. tostring(case.ok) .. ", received " .. (got and #got .. " bytes" .. (got == case.data and " intact" or " cut") or "nothing"))
		end
		local gotSpecial = findReceived(special)
		AT_Log("FACT e4_special_chars = returned " .. tostring(okSpecial) .. ", " .. (gotSpecial and "intact" or "not intact"))
		AT_Log("FACT e4_prefix_251 = returned " .. tostring(okLongPrefix))
		AT_Check(r ~= nil, "single-player sync event fired")
	end)

	AT_Test("probe_e6_dialog_12", function()
		local d = DialogCreate()
		DialogSetMessage(d, "Your saved heroes")
		local labels = {
			"dru - Druid 45 (12 h 30 min)", "tank - Defender 55 (40 h)", "alt - Archer 10 (1 h)", "mage_long_nm - Sorcerer 60 (100 h)",
			"heal - Paladin 60 (80 h 5 min)", "wl - Warlock 30 (3 h)", "kn - Knight 25 (2 h)", "bard - Bard 10 (15 min)",
			"bers - Berserk 40 (9 h)", "s10 - Soul Warden 50 (20 h)", "New hero", "Cancel",
		}
		for i = 1, #labels do
			DialogAddButton(d, labels[i], 0)
		end
		DialogDisplay(P, d, true)
		AT_Log("INFO SCREENSHOT save_menu_12")
		AT_Wait(6.0)
		DialogDisplay(P, d, false)
		DialogDestroy(d)
	end)
end
