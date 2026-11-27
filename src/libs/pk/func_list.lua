--library AAAAxPKFuncList:
function PK_DistanceBetween(x1, y1, x2, y2)
	local x = x1 - x2
	local y = y1 - y2
	return SquareRoot((x * x) + (y * y))
end

--library AAAAxPKFuncList ends
