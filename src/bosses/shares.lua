BossShares = {}

do
	-- Boss max HP when these mechanics were tuned in absolute HP; each share keeps old number / old max HP.
	local OLD = {noaru = 4325, amatista = 3150, cronk = 5000}
	BossShares.OLD_MAX_HP = OLD

	-- One-player boss max HP now (Boss.baseHp of the boss level): add HP keeps its old number for one player and only grows with players.
	local BASE = {noaru = 12000, amatista = 9200, cronk = 17600, cospar = 15200}
	BossShares.BASE_MAX_HP = BASE

	-- Old per-hero terms (bird 400 + 200, egg 350 + 200 per hero) are taken at one hero: the boss max HP already scales with players.
	BossShares.noaru = {birdLife = 600 / BASE.noaru, birdHeal = 500 / OLD.noaru, birdKill = 150 / OLD.noaru}
	BossShares.amatista = {eggLife = 550 / BASE.amatista, markHeal = 150 / OLD.amatista}
	BossShares.cronk = {wolfLife = 1800 / BASE.cronk}
	BossShares.cospar = {assassinLife = 600 / BASE.cospar, chargeBoss = 0.03}
	BossShares.askara = {tormentHeal = 0.02}
	BossShares.grif = {bindHeal = 0.004, failHeal = 0.03}

	function BossShares.amount(fraction, maxLife)
		return math.floor(fraction * maxLife + 0.5)
	end

	function BossShares.of(id, key)
		return BossShares.amount(BossShares[id][key], BlzGetUnitMaxHP(Boss.get(id).unit))
	end
end
