s__IntegerVector_table = __jarray(0)
s__IntegerVector_length = __jarray(0)
s__IntegerVector_Alloc___recycler = __jarray(0)

-- Run here any global vector types you want to be defined.
--textmacro instance: DEFINE_VECTOR("", "IntegerVector", "integer")
--Implemented from module Alloc:
function s__IntegerVector_allocate()
	local this = s__IntegerVector_Alloc___recycler[0]
	if s__IntegerVector_Alloc___recycler[this] == 0 then
		s__IntegerVector_Alloc___recycler[0] = this + 1
	else
		s__IntegerVector_Alloc___recycler[0] = s__IntegerVector_Alloc___recycler[this]
	end
	return this
end

function s__IntegerVector_deallocate(this)
	s__IntegerVector_Alloc___recycler[this] = s__IntegerVector_Alloc___recycler[0]
	s__IntegerVector_Alloc___recycler[0] = this
end

function s__IntegerVector_Alloc___onInit()
	s__IntegerVector_Alloc___recycler[0] = 1
end

function s__IntegerVector_seT(this, index, value)
	RemoveSavedInteger(Table__ht, s__IntegerVector_table[this], index)
	SaveInteger(Table__ht, s__IntegerVector_table[this], index, value)
end

function s__IntegerVector_get(this, index)
	return LoadInteger(Table__ht, s__IntegerVector_table[this], index)
end

function s__IntegerVector_assert_pos(this, pos, f)
	return (pos >= 0) and (pos < s__IntegerVector_length[this])
end

function s__IntegerVector_assert_range(this, pos, f)
	return (pos >= 0) and (pos <= s__IntegerVector_length[this])
end

function s__IntegerVector__getindex(this, index)
	return LoadInteger(Table__ht, s__IntegerVector_table[this], index)
end

function s__IntegerVector__setindex(this, index, value)
	s__IntegerVector_seT(this, index, value)
end

function s__IntegerVector_create()
	local this = s__IntegerVector_allocate()
	s__IntegerVector_table[this] = s__Table_create()
	s__IntegerVector_length[this] = 0
	return this
end

function s__IntegerVector_empty(this)
	return s__IntegerVector_length[this] == 0
end

function s__IntegerVector_size(this)
	return s__IntegerVector_length[this]
end

function s__IntegerVector__staticgetindex(vec)
	local this = s__IntegerVector_create()
	while true do
		if s__IntegerVector_length[this] >= s__IntegerVector_length[vec] then break end
		s__IntegerVector_seT(this, s__IntegerVector_length[this], LoadInteger(Table__ht, s__IntegerVector_table[vec], s__IntegerVector_length[this]))
		s__IntegerVector_length[this] = s__IntegerVector_length[this] + 1
	end
	return this
end

function s__IntegerVector_clear(this)
	s__IntegerVector_length[this] = 0
	FlushChildHashtable(Table__ht, s__IntegerVector_table[this])
end

function s__IntegerVector_destroy(this)
	s__IntegerVector_clear(this)
	s__Table_destroy(s__IntegerVector_table[this])
	s__IntegerVector_table[this] = 0
	s__IntegerVector_deallocate(this)
end

function s__IntegerVector_front(this)
	return LoadInteger(Table__ht, s__IntegerVector_table[this], 0)
end

function s__IntegerVector_back(this)
	return LoadInteger(Table__ht, s__IntegerVector_table[this], s__IntegerVector_length[this] - 1)
end

function s__IntegerVector_data(this)
	return s__IntegerVector_table[this]
end

function s__IntegerVector_push(this, value)
	s__IntegerVector_seT(this, s__IntegerVector_length[this], value)
	s__IntegerVector_length[this] = s__IntegerVector_length[this] + 1
	return this
end

function s__IntegerVector_pop(this)
	if s__IntegerVector_length[this] > 0 then
		s__IntegerVector_length[this] = s__IntegerVector_length[this] - 1
		RemoveSavedInteger(Table__ht, s__IntegerVector_table[this], s__IntegerVector_length[this])
		RemoveSavedReal(Table__ht, s__IntegerVector_table[this], 0)
	end
	return this
end

function s__IntegerVector_assign(this, count, value)
	if count > 0 then
		s__IntegerVector_clear(this)
		while true do
			if s__IntegerVector_length[this] >= count then break end
			s__IntegerVector_push(this, value)
		end
	end
	return this
end

function s__IntegerVector_insert(this, pos, count, value)
	local i = 0
	if s__IntegerVector_assert_range(this, pos, "insert") then
		if count > 0 then
			s__IntegerVector_length[this] = s__IntegerVector_length[this] + count
			i = s__IntegerVector_length[this] - 1
			while true do
				if i < (pos + count) then break end
				s__IntegerVector_seT(this, i, LoadInteger(Table__ht, s__IntegerVector_table[this], i - count))
				i = i - 1
			end
			i = 0
			while true do
				if i >= count then break end
				s__IntegerVector_seT(this, pos + i, value)
				i = i + 1
			end
		end
	end
	return this
end

function s__IntegerVector_erase(this, pos, count)
	if s__IntegerVector_assert_pos(this, pos, "erase") then
		if count > 0 then
			if (pos + count) > s__IntegerVector_length[this] then
				count = s__IntegerVector_length[this] - pos
			end
			pos = pos + count
			while true do
				if pos >= s__IntegerVector_length[this] then break end
				s__IntegerVector_seT(this, pos - count, LoadInteger(Table__ht, s__IntegerVector_table[this], pos))
				pos = pos + 1
			end
			while true do
				if count <= 0 then break end
				s__IntegerVector_pop(this)
				count = count - 1
			end
		end
	end
	return this
end

--end of: DEFINE_VECTOR("", "IntegerVector", "integer")
