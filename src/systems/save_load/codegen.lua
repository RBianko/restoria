--***************************************************************************
--*
--*  Custom Script Code
--*
--***************************************************************************
--TESH.scrollpos=90
--TESH.alwaysfold=0
function CodeGen_SaveToDisk(loadcode, filename)
	PreloadGenClear()
	PreloadGenStart()
	Preload(loadcode)
	PreloadGenEnd(filename)
	ClearSelection()
end

function CodeGen_Init()
	local i = 1
	local b = udg_SaveLoad_Base
	local m = udg_SaveLoad_MaxValue
	while true do
		if i >= udg_SaveLoad_MaxValue then break end
		udg_SaveLoad_Char[i] = SubString(udg_SaveLoad_Alphabet, i, i + 1)
		i = i + 1
	end
	udg_SaveLoad_Alphabet = SubString(udg_SaveLoad_Alphabet, 0, 1) .. SubString(udg_SaveLoad_Alphabet, m + 1, b)
	udg_SaveLoad_Base = b - m
end

function CodeGen_ConvertItem(id)
	local i = 1
	while true do
		if i > udg_SaveLoad_ItemCount then break end
		if id == udg_SaveLoad_Item[i] then
			return i
		end
		i = i + 1
	end
	return 0
end

function CodeGen_ConvertUnit(id)
	local i = 1
	while true do
		if i > udg_SaveLoad_HeroCount then break end
		if id == udg_SaveLoad_Hero[i] then
			return i
		end
		i = i + 1
	end
	return 0
end

function CodeGen_Encode(i)
	local b = 0
	local s = ""
	if i <= udg_SaveLoad_Base then
		return SubString(udg_SaveLoad_Alphabet, i, i + 1)
	end
	while true do
		if i <= 0 then break end
		b = i - ((R2I(i / udg_SaveLoad_Base)) * udg_SaveLoad_Base)
		s = SubString(udg_SaveLoad_Alphabet, b, b + 1) .. s
		i = R2I(i / udg_SaveLoad_Base)
	end
	return s
end

function CodeGen_StrPos(s)
	local i = 0
	while true do
		if i > udg_SaveLoad_Base then break end
		if s == SubString(udg_SaveLoad_Alphabet, i, i + 1) then
			return i
		end
		i = i + 1
	end
	return -1
end

function CodeGen_Decode(s)
	local a = 0
	while true do
		if StringLength(s) == 1 then break end
		a = (a * udg_SaveLoad_Base) + (udg_SaveLoad_Base * CodeGen_StrPos(SubString(s, 0, 1)))
		s = SubString(s, 1, 99)
	end
	return a + CodeGen_StrPos(s)
end

function CodeGen_StringChecksum(in_)
	local i = 0
	local l = StringLength(in_)
	local t = 0
	local o = 0
	while true do
		if i >= l then break end
		t = CodeGen_Decode(SubString(in_, i, i + 1))
		o = o + t
		i = i + 1
	end
	return o
end

function CodeGen_Color(char)
	local i = 0
	local l = StringLength(udg_SaveLoad_Full)
	local x = ""
	while true do
		if i >= l then break end
		x = SubString(udg_SaveLoad_Full, i, i + 1)
		if char == x then
			if (x == "0") or (S2I(x) > 0) then
				return (udg_SaveLoad_Number .. char) .. "|r"
			elseif StringCase(x, false) == x then
				return (udg_SaveLoad_Lower .. char) .. "|r"
			elseif StringCase(x, true) == x then
				return (udg_SaveLoad_Upper .. char) .. "|r"
			end
		end
		i = i + 1
	end
	return char
end

function CodeGen_Format(s)
	local i = 0
	local x = StringLength(s)
	local j = 1
	local s2 = ""
	while true do
		if i >= x then break end
		s2 = s2 .. CodeGen_Color(SubString(s, i, i + 1))
		if (j >= udg_SaveLoad_HyphenSpace) and (i ~= (x - 1)) then
			j = 0
			s2 = s2 .. udg_SaveLoad_SeperationChar
		end
		j = j + 1
		i = i + 1
	end
	return s2
end

function CodeGen_Strip(s)
	local i = 0
	local x = StringLength(s)
	local out = ""
	local a = ""
	while true do
		if i >= x then break end
		a = SubString(s, i, i + 1)
		if a ~= udg_SaveLoad_SeperationChar then
			out = out .. a
		end
		i = i + 1
	end
	return out
end

-- yeeahh descriptive variables
function CodeGen_Load(s)
	local str = CodeGen_Strip(s)
	local tmp = ""
	local c = ""
	local x = 0
	local i = 1
	local l = 0
	local j = 1
	local f = 0
	local b = true
	udg_SaveLoad_Valid = false
	if udg_SaveLoad_Security then
		while true do
			if i > 3 then break end
			if CodeGen_Decode(SubString(str, 0, i)) == CodeGen_StringChecksum(SubString(str, i, 999)) then
				udg_SaveLoad_Valid = true
				str = SubString(str, i, 999)
				i = 4
			end
			i = i + 1
		end
	end
	if not udg_SaveLoad_Valid then
		udg_SaveLoad_Error = "Invalid Code"
		return
	end
	i = 0
	l = StringLength(str)
	if udg_SaveLoad_CheckName then
		c = CodeGen_Encode(CodeGen_StringChecksum(GetPlayerName(GetTriggerPlayer())))
		i = StringLength(c)
		if c ~= SubString(str, l - i, i) then
			udg_SaveLoad_Valid = false
			udg_SaveLoad_Error = "Wrong username"
			return
		end
		l = l - i
	end
	i = 0
	while true do
		if i >= l then break end
		tmp = SubString(str, i, i + 1)
		b = true
		f = 0
		j = 1
		while true do
			if f >= udg_SaveLoad_MaxValue then break end
			if tmp == udg_SaveLoad_Char[f] then
				j = f + 2
				udg_Load[x] = CodeGen_Decode(SubString(str, i + 1, i + j))
				b = false
				f = udg_SaveLoad_MaxValue
			end
			f = f + 1
		end
		if b then
			udg_Load[x] = CodeGen_Decode(tmp)
		end
		i = i + j
		x = x + 1
	end
	udg_SaveLoad_Valid = true
end

function CodeGen_Compile()
	local i = 0
	local j = 0
	local out = ""
	local ln = ""
	local x = ""
	while true do
		if i > udg_SaveCount then break end
		x = CodeGen_Encode(udg_Save[i])
		j = StringLength(x)
		if j > 1 then
			out = out .. udg_SaveLoad_Char[j - 1]
		end
		out = out .. x
		i = i + 1
	end
	if udg_SaveLoad_CheckName then
		out = out .. CodeGen_Encode(CodeGen_StringChecksum(GetPlayerName(GetTriggerPlayer())))
	end
	if udg_SaveLoad_Security then
		out = CodeGen_Encode(CodeGen_StringChecksum(out)) .. out
	end
	if udg_SaveLoad_SaveToDisk and (GetLocalPlayer() == GetTriggerPlayer()) then
		CodeGen_SaveToDisk(out, (udg_SaveLoad_Directory .. "\\") .. udg_SaveLoad_Filename)
	end
	return CodeGen_Format(out)
end

