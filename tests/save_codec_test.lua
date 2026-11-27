dofile(arg[1] .. "/src/systems/save_load/codec.lua")

local function same(a, b)
	if #a ~= #b then return false end
	for i = 1, #a do
		if a[i] ~= b[i] then return false end
	end
	return true
end

local typical = {1, 3, 27, 18450, 125000, 12, 1, 0, 45, 3, 0, 0, 0}
for _ = 1, 21 do typical[#typical + 1] = 0 end
local code = SaveCodec.encode(typical, "Player")
print("typical code (" .. #code .. " chars): " .. code)
assert(same(SaveCodec.decode(code, "Player"), typical), "round trip")

assert(SaveCodec.decode(code, "Other") == nil, "bound to player name")
local upper = code:upper()
assert(upper == code or SaveCodec.decode(upper, "Player") == nil, "case sensitive")
assert(same(SaveCodec.decode(code:gsub("-", ""), "Player"), typical), "hyphens optional")
assert(same(SaveCodec.decode("  " .. code .. " ", "Player"), typical), "spaces ignored")

local flipped = 0
for i = 1, #code do
	if code:sub(i, i) ~= "-" then
		local replacement = code:sub(i, i) == "a" and "b" or "a"
		local tampered = code:sub(1, i - 1) .. replacement .. code:sub(i + 1)
		if SaveCodec.decode(tampered, "Player") == nil then
			flipped = flipped + 1
		end
	end
end
local positions = #code:gsub("-", "")
assert(flipped == positions, "every single-character change is rejected: " .. flipped .. "/" .. positions)

for _, bad in ipairs({"", "-", "0000", "aaaa", "llll-OOOO", string.rep("z", 500), "abc!"}) do
	local values, err = SaveCodec.decode(bad, "Player")
	assert(values == nil and type(err) == "string", "rejects " .. bad)
end

math.randomseed(7)
local alphabet = "abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789-"
local accepted = 0
for _ = 1, 20000 do
	local n = math.random(1, 80)
	local chars = {}
	for j = 1, n do
		local k = math.random(1, #alphabet)
		chars[j] = alphabet:sub(k, k)
	end
	if SaveCodec.decode(table.concat(chars), "Player") then
		accepted = accepted + 1
	end
end
assert(accepted <= 2, "random strings almost never pass: " .. accepted)

for _ = 1, 2000 do
	local values = {}
	for j = 1, math.random(1, 60) do
		values[j] = math.random(0, 1) == 0 and math.random(0, 30) or math.random(0, 4000000000)
	end
	assert(same(SaveCodec.decode(SaveCodec.encode(values, "P#1"), "P#1"), values), "random round trip")
end

print("SAVE_CODEC_OK")
