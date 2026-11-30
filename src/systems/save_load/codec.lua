-- Save code codec; pure Lua so it can be tested outside the game.
SaveCodec = {}

do
	local ALPHABET = "abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	local RADIX = #ALPHABET
	-- Digits in the lower half end a number, digits in the upper half continue it.
	local HALF = RADIX // 2
	local GROUP = 4
	local MAX_CODE_LENGTH = 400
	local MASK32 = 0xFFFFFFFF
	local CHECK_DIGITS = 6

	local digitOf = {}
	for i = 1, RADIX do
		digitOf[ALPHABET:sub(i, i)] = i - 1
	end

	local function fnv1a(text, seed)
		local hash = seed or 0x811C9DC5
		for i = 1, #text do
			hash = ((hash ~ text:byte(i)) * 0x01000193) & MASK32
		end
		return hash
	end

	local function keystream(seed, count)
		local stream = {}
		local state = seed
		for i = 1, count do
			state = (state * 1103515245 + 12345) & MASK32
			stream[i] = (state >> 16) % RADIX
		end
		return stream
	end

	local function pushNumber(digits, value)
		local chunk = {}
		repeat
			chunk[#chunk + 1] = value % HALF
			value = value // HALF
		until value == 0
		for i = #chunk, 2, -1 do
			digits[#digits + 1] = chunk[i] + HALF
		end
		digits[#digits + 1] = chunk[1]
	end

	local function digitsToText(digits)
		local chars = {}
		for i = 1, #digits do
			chars[i] = ALPHABET:sub(digits[i] + 1, digits[i] + 1)
		end
		return table.concat(chars)
	end

	local CHECK_RANGE = HALF ^ CHECK_DIGITS // 1 | 0
	local WRAP = 4294967296 % CHECK_RANGE | 0

	-- WC3 Lua integers are 32-bit, so a masked hash can come out negative: (hash + 2^32) mod range, in integers only
	-- (the float version failed in game for some hashes and left -save without a code).
	local function checksumOf(digits, owner)
		local hash = fnv1a(digitsToText(digits), fnv1a(owner))
		if hash < 0 then
			return (hash % CHECK_RANGE + WRAP) % CHECK_RANGE
		end
		return hash % CHECK_RANGE
	end

	function SaveCodec.encode(values, owner)
		local digits = {}
		for i = 1, #values do
			local v = values[i]
			assert(math.type(v) == "integer" and v >= 0, "save values must be non-negative integers")
			pushNumber(digits, v)
		end
		local check = math.tointeger(checksumOf(digits, owner))
		for _ = 1, CHECK_DIGITS do
			digits[#digits + 1] = check % HALF
			check = check // HALF
		end
		local stream = keystream(fnv1a(owner, 0x2545F491), #digits)
		for i = 1, #digits do
			digits[i] = (digits[i] + stream[i]) % RADIX
		end
		local text = digitsToText(digits)
		local grouped = {}
		for i = 1, #text, GROUP do
			grouped[#grouped + 1] = text:sub(i, i + GROUP - 1)
		end
		return table.concat(grouped, "-")
	end

	function SaveCodec.decode(code, owner)
		local text = code:gsub("[%s%-]", "")
		if #text == 0 then
			return nil, "empty code"
		end
		if #text > MAX_CODE_LENGTH then
			return nil, "code too long"
		end
		local digits = {}
		for i = 1, #text do
			local d = digitOf[text:sub(i, i)]
			if d == nil then
				return nil, "invalid character '" .. text:sub(i, i) .. "'"
			end
			digits[i] = d
		end
		if #digits <= CHECK_DIGITS then
			return nil, "code too short"
		end
		local stream = keystream(fnv1a(owner, 0x2545F491), #digits)
		for i = 1, #digits do
			digits[i] = (digits[i] - stream[i]) % RADIX
		end
		local check = 0
		for i = #digits, #digits - CHECK_DIGITS + 1, -1 do
			if digits[i] >= HALF then
				return nil, "invalid code"
			end
			check = check * HALF + digits[i]
			digits[i] = nil
		end
		if check ~= math.tointeger(checksumOf(digits, owner)) then
			return nil, "invalid code or wrong player name"
		end
		local values = {}
		local value = 0
		local limit = (math.maxinteger - HALF) // HALF
		for i = 1, #digits do
			local d = digits[i]
			if value > limit then
				return nil, "invalid code"
			end
			if d >= HALF then
				value = value * HALF + (d - HALF)
			else
				values[#values + 1] = value * HALF + d
				value = 0
			end
		end
		if digits[#digits] >= HALF then
			return nil, "invalid code"
		end
		return values
	end
end
