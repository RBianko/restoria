BossShares = {}

do
	-- Boss max HP when these mechanics were tuned in absolute HP; each share keeps old number / old max HP.
	local OLD = {noaru = 4325, amatista = 3150, cronk = 5000}
	BossShares.OLD_MAX_HP = OLD

	-- Old per-hero terms (bird 400 + 200, egg 350 + 200 per hero) are taken at one hero: the boss max HP already scales with players.
	BossShares.noaru = {birdLife = 600 / OLD.noaru, birdHeal = 500 / OLD.noaru, birdKill = 150 / OLD.noaru}
	BossShares.amatista = {eggLife = 550 / OLD.amatista, markHeal = 150 / OLD.amatista}
	BossShares.cronk = {wolfLife = 1800 / OLD.cronk}

	function BossShares.amount(fraction, maxLife)
		return math.floor(fraction * maxLife + 0.5)
	end

	function BossShares.of(id, key)
		return BossShares.amount(BossShares[id][key], BlzGetUnitMaxHP(Boss.get(id).unit))
	end
end
