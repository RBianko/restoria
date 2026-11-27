-- WC3FORGE_PRESERVE_SCRIPT
-- Lua globals never fire "Value of Real Variable" events; route watched globals through _G metatable so assignments fire triggers like JASS.
do
	local watchers = {}
	local values = {}
	local function passes(op, v, limit)
		if op == EQUAL then return v == limit end
		if op == NOT_EQUAL then return v ~= limit end
		if op == LESS_THAN then return v < limit end
		if op == LESS_THAN_OR_EQUAL then return v <= limit end
		if op == GREATER_THAN then return v > limit end
		if op == GREATER_THAN_OR_EQUAL then return v >= limit end
		return false
	end
	local mt = getmetatable(_G) or {}
	local prevIndex, prevNewIndex = mt.__index, mt.__newindex
	mt.__index = function(t, k)
		if watchers[k] then return values[k] end
		if type(prevIndex) == "function" then return prevIndex(t, k) end
		if prevIndex then return prevIndex[k] end
	end
	mt.__newindex = function(t, k, v)
		local list = watchers[k]
		if not list then
			if prevNewIndex then prevNewIndex(t, k, v) else rawset(t, k, v) end
			return
		end
		values[k] = v
		for i = 1, #list do
			local w = list[i]
			if passes(w.op, v, w.limit) and IsTriggerEnabled(w.trig) and TriggerEvaluate(w.trig) then
				TriggerExecute(w.trig)
			end
		end
	end
	setmetatable(_G, mt)
	function TriggerRegisterVariableEvent(trig, name, op, limit)
		if not watchers[name] then
			values[name] = rawget(_G, name)
			rawset(_G, name, nil)
			watchers[name] = {}
		end
		local list = watchers[name]
		list[#list + 1] = {trig = trig, op = op, limit = limit}
	end
end
PRIMARY_ATTRIBUTE_DAMAGE = 0.5

function UnitPrimaryAttributeDamage(u)
	if not IsUnitType(u, UNIT_TYPE_HERO) then return 0.0 end
	local primary = BlzGetUnitIntegerField(u, UNIT_IF_PRIMARY_ATTRIBUTE)
	local value = 0
	if primary == 1 then value = GetHeroStr(u, true)
	elseif primary == 2 then value = GetHeroInt(u, true)
	elseif primary == 3 then value = GetHeroAgi(u, true) end
	return value * PRIMARY_ATTRIBUTE_DAMAGE
end

function UnitBonusAttackDamage(u)
	local bonus = 0
	local i = 0
	while true do
		local ability = BlzGetUnitAbilityByIndex(u, i)
		if ability == nil then break end
		local level = GetUnitAbilityLevel(u, BlzGetAbilityId(ability))
		if level > 0 then
			bonus = bonus + BlzGetAbilityIntegerLevelField(ability, ABILITY_ILF_ATTACK_BONUS, level - 1)
		end
		i = i + 1
	end
	return bonus
end

function UnitAverageAttackDamage(u)
	return BlzGetUnitBaseDamage(u, 0) + BlzGetUnitDiceNumber(u, 0) * (BlzGetUnitDiceSides(u, 0) + 1) / 2.0 + UnitPrimaryAttributeDamage(u) + UnitBonusAttackDamage(u)
end

function InitAtkDebugCommand()
	local trig = CreateTrigger()
	for i = 0, bj_MAX_PLAYERS - 1 do
		TriggerRegisterPlayerChatEvent(trig, Player(i), "-atk", true)
	end
	TriggerAddAction(trig, function()
		local p = GetTriggerPlayer()
		local g = CreateGroup()
		GroupEnumUnitsSelected(g, p, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			DisplayTimedTextToPlayer(p, 0, 0, 30, GetUnitName(u)
				.. ": base " .. BlzGetUnitBaseDamage(u, 0)
				.. " dice " .. BlzGetUnitDiceNumber(u, 0) .. "d" .. BlzGetUnitDiceSides(u, 0)
				.. " primary " .. R2S(UnitPrimaryAttributeDamage(u))
				.. " bonus " .. UnitBonusAttackDamage(u)
				.. " = ATK " .. R2S(UnitAverageAttackDamage(u))
				.. " | ARM " .. R2S(BlzGetUnitArmor(u)))
		end)
		DestroyGroup(g)
	end)
end
if not UnitAlive then
	function UnitAlive(u)
		return u ~= nil and GetUnitTypeId(u) ~= 0 and not IsUnitType(u, UNIT_TYPE_DEAD)
	end
end
-- triggers
-- constant
LIBRARY_AAAAxPKFuncList = true
-- constant
LIBRARY_AAAYDWEGetForceOfPlayerNull = true
yd_NullTempForce = nil
-- constant
LIBRARY_AAAYDWEGetInventoryIndexOfItemTypeBJNull = true
-- constant
LIBRARY_AAAYDWEGetItemOfTypeFromUnitBJNull = true
yd_NullTempItem = nil
-- constant
LIBRARY_AAAYDWEGetPlayersAlliesNull = true
-- constant
LIBRARY_AAAYDWEGetPlayersByMapControlNull = true
-- constant
LIBRARY_AAAYDWEGetPlayersMatchingNull = true
-- constant
LIBRARY_AAAYDWEGetUnitsInRangeOfLocMatchingNull = true
yd_NullTempGroup = nil
-- constant
LIBRARY_AAAYDWEGetUnitsInRectMatchingNull = true
-- constant
LIBRARY_AAAYDWEGetUnitsOfPlayerMatchingNull = true
-- constant
LIBRARY_AAAYDWEGetUnitsSelectedAllNull = true
-- constant
LIBRARY_AAAYDWEMultiboardSetItemStyleBJNull = true
-- constant
LIBRARY_AAAYDWEMultiboardSetItemValueBJNull = true
-- constant
LIBRARY_AAAYDWEMultiboardSetItemWidthBJNull = true
-- constant
LIBRARY_AAAYDWETriggerRegisterEnterRectSimpleNull = true
yd_NullTempRegion = nil
-- constant
LIBRARY_AAAYDWETriggerRegisterLeaveRectSimpleNull = true
-- constant
LIBRARY_AAxPKCSS = true
PK_CSS_AbilitiesList = __jarray(0)
PK_CSS_Power = __jarray(0)
PK_CSS_LastSetWasSuccessful = false
-- constant
LIBRARY_AAxPKDamageEngine = true
PK_DamageEventTrigger = nil
PK_AfterDamageEventTrigger = nil
AAxPKDamageEngine___DamageEventQueue = {}
AAxPKDamageEngine___DamageEventNumber = 0
AAxPKDamageEngine___AfterDamageEventQueue = {}
AAxPKDamageEngine___AfterDamageEventNumber = 0
PKG_DE_AntiRecursion = false
PKG_DE_StringHash = nil
PKG_DE_AfterDamageEvent = 0
PKG_DE_AMSAmount = __jarray(0.0)
PKG_DE_AOEDamageEvent = 0
PKG_DE_AOEString = ""
PKG_DE_ClearDamageEvent = nil
PKG_DE_DAMAGE_FACTOR_BRACERS = 0
PKG_DE_DAMAGE_FACTOR_ELUNES = 0
PKG_DE_DAMAGE_FACTOR_ETHEREAL = 0
PKG_DE_DamageBlockingAbility = 0
PKG_DE_DamageEvent = 0
PKG_DE_DamageEventAmount = 0
PKG_DE_DamageEventAOE = 0
PKG_DE_DamageEventAOEGroup = nil
PKG_DE_DamageEventLevel = 0
PKG_DE_DamageEventOverride = false
PKG_DE_DamageEventPrevAmt = 0
PKG_DE_DamageEventSource = nil
PKG_DE_DamageEventsWasted = 0
PKG_DE_DamageEventTarget = nil
PKG_DE_DamageEventTrigger = nil
PKG_DE_DamageEventType = 0
PKG_DE_DamageModifierEvent = 0
PKG_DE_DamageTypeBlocked = 0
PKG_DE_DamageTypeCriticalStrike = 0
PKG_DE_DamageTypeExplosive = 0
PKG_DE_DamageTypeHeal = 0
PKG_DE_DamageTypeReduced = 0
PKG_DE_DmgEvBracers = 0
PKG_DE_DmgEvMana = 0
PKG_DE_DmgEvManaMult = 0
PKG_DE_DmgEvMSlvl = 0
PKG_DE_DmgEvRecursionN = 0
PKG_DE_DmgEvRunning = false
PKG_DE_DmgEvStarted = false
PKG_DE_DmgEvTimer = nil
PKG_DE_DmgEvTrig = nil
PKG_DE_EnhancedDamageTarget = nil
PKG_DE_HideDamageFrom = __jarray(false)
PKG_DE_IsDamageSpell = false
PKG_DE_LastDamageHP = 0
PKG_DE_LastDmgPrevAmount = __jarray(0.0)
PKG_DE_LastDmgPrevType = __jarray(0)
PKG_DE_LastDmgSource = {}
PKG_DE_LastDmgTarget = {}
PKG_DE_LastDmgValue = __jarray(0.0)
PKG_DE_LastDmgWasSpell = __jarray(false)
PKG_DE_NextDamageOverride = false
PKG_DE_NextDamageType = 0
PKG_DE_SpellDamageAbility = 0
PKG_DE_UDex = 0
PKG_DE_UDexGen = 0
PKG_DE_UDexNext = __jarray(0)
PKG_DE_UDexPrev = __jarray(0)
PKG_DE_UDexRecycle = 0
PKG_DE_UDexUnits = {}
PKG_DE_UDexWasted = 0
PKG_DE_UMovNext = __jarray(0)
PKG_DE_UMovPrev = __jarray(0)
PKG_DE_UnitDamageRegistered = __jarray(false)
PKG_DE_UnitIndexerEnabled = false
PKG_DE_UnitIndexEvent = 0
PKG_DE_UnitIndexLock = __jarray(0)
PKG_DE_UnitMoving = __jarray(false)
PKG_DE_UnitMovingEvent = 0
PKG_DE_UnitMovingX = __jarray(0.0)
PKG_DE_UnitMovingY = __jarray(0.0)
-- constant
LIBRARY_AAxPKTestCommands = true
Ascii__Ints = __jarray(0)
Ascii__Chars = __jarray("")
-- constant
LIBRARY_Alloc = true
-- constant
LIBRARY_ItemRecipe = true
ItemRecipe_ItemTypes = __jarray(0)
ItemRecipe_ItemTypesAmount = 0
-- constant
LIBRARY_OrderIds = true
-- constant
ORDER_wandillusion = 852274
-- constant
ORDER_absorb = 852529
-- constant
ORDER_acidbomb = 852662
-- constant
ORDER_acolyteharvest = 852185
-- constant
ORDER_AImove = 851988
-- constant
ORDER_ambush = 852131
-- constant
ORDER_ancestralspirit = 852490
-- constant
ORDER_ancestralspirittarget = 852491
-- constant
ORDER_animatedead = 852217
-- constant
ORDER_antimagicshell = 852186
-- constant
ORDER_attack = 851983
-- constant
ORDER_attackground = 851984
-- constant
ORDER_attackonce = 851985
-- constant
ORDER_attributemodskill = 852576
-- constant
ORDER_auraunholy = 852215
-- constant
ORDER_auravampiric = 852216
-- constant
ORDER_autodispel = 852132
-- constant
ORDER_autodispeloff = 852134
-- constant
ORDER_autodispelon = 852133
-- constant
ORDER_autoentangle = 852505
-- constant
ORDER_autoentangleinstant = 852506
-- constant
ORDER_autoharvestgold = 852021
-- constant
ORDER_autoharvestlumber = 852022
-- constant
ORDER_avatar = 852086
-- constant
ORDER_avengerform = 852531
-- constant
ORDER_awaken = 852466
-- constant
ORDER_banish = 852486
-- constant
ORDER_barkskin = 852135
-- constant
ORDER_barkskinoff = 852137
-- constant
ORDER_barkskinon = 852136
-- constant
ORDER_battleroar = 852099
-- constant
ORDER_battlestations = 852099
-- constant
ORDER_bearform = 852138
-- constant
ORDER_berserk = 852100
-- constant
ORDER_blackarrow = 852577
-- constant
ORDER_blackarrowoff = 852579
-- constant
ORDER_blackarrowon = 852578
-- constant
ORDER_blight = 852187
-- constant
ORDER_blink = 852525
-- constant
ORDER_blizzard = 852089
-- constant
ORDER_bloodlust = 852101
-- constant
ORDER_bloodlustoff = 852103
-- constant
ORDER_bloodluston = 852102
-- constant
ORDER_board = 852043
-- constant
ORDER_breathoffire = 852580
-- constant
ORDER_breathoffrost = 852560
-- constant
ORDER_build = 851994
-- constant
ORDER_burrow = 852533
-- constant
ORDER_cannibalize = 852188
-- constant
ORDER_carrionscarabs = 852551
-- constant
ORDER_carrionscarabsinstant = 852554
-- constant
ORDER_carrionscarabsoff = 852553
-- constant
ORDER_carrionscarabson = 852552
-- constant
ORDER_carrionswarm = 852218
-- constant
ORDER_chainlightning = 852119
-- constant
ORDER_channel = 852600
-- constant
ORDER_charm = 852581
-- constant
ORDER_chemicalrage = 852663
-- constant
ORDER_cloudoffog = 852473
-- constant
ORDER_clusterrockets = 852652
-- constant
ORDER_coldarrows = 852244
-- constant
ORDER_coldarrowstarg = 852243
-- constant
ORDER_controlmagic = 852474
-- constant
ORDER_corporealform = 852493
-- constant
ORDER_corrosivebreath = 852140
-- constant
ORDER_coupleinstant = 852508
-- constant
ORDER_coupletarget = 852507
-- constant
ORDER_creepanimatedead = 852246
-- constant
ORDER_creepdevour = 852247
-- constant
ORDER_creepheal = 852248
-- constant
ORDER_creephealoff = 852250
-- constant
ORDER_creephealon = 852249
-- constant
ORDER_creepthunderbolt = 852252
-- constant
ORDER_creepthunderclap = 852253
-- constant
ORDER_cripple = 852189
-- constant
ORDER_curse = 852190
-- constant
ORDER_curseoff = 852192
-- constant
ORDER_curseon = 852191
-- constant
ORDER_cyclone = 852144
-- constant
ORDER_darkconversion = 852228
-- constant
ORDER_darkportal = 852229
-- constant
ORDER_darkritual = 852219
-- constant
ORDER_darksummoning = 852220
-- constant
ORDER_deathanddecay = 852221
-- constant
ORDER_deathcoil = 852222
-- constant
ORDER_deathpact = 852223
-- constant
ORDER_decouple = 852509
-- constant
ORDER_defend = 852055
-- constant
ORDER_detectaoe = 852015
-- constant
ORDER_detonate = 852145
-- constant
ORDER_devour = 852104
-- constant
ORDER_devourmagic = 852536
-- constant
ORDER_disassociate = 852240
-- constant
ORDER_disenchant = 852495
-- constant
ORDER_dismount = 852470
-- constant
ORDER_dispel = 852057
-- constant
ORDER_divineshield = 852090
-- constant
ORDER_doom = 852583
-- constant
ORDER_drain = 852487
-- constant
ORDER_dreadlordinferno = 852224
-- constant
ORDER_dropitem = 852001
-- constant
ORDER_drunkenhaze = 852585
-- constant
ORDER_earthquake = 852121
-- constant
ORDER_eattree = 852146
-- constant
ORDER_elementalfury = 852586
-- constant
ORDER_ensnare = 852106
-- constant
ORDER_ensnareoff = 852108
-- constant
ORDER_ensnareon = 852107
-- constant
ORDER_entangle = 852147
-- constant
ORDER_entangleinstant = 852148
-- constant
ORDER_entanglingroots = 852171
-- constant
ORDER_etherealform = 852496
-- constant
ORDER_evileye = 852105
-- constant
ORDER_faeriefire = 852149
-- constant
ORDER_faeriefireoff = 852151
-- constant
ORDER_faeriefireon = 852150
-- constant
ORDER_fanofknives = 852526
-- constant
ORDER_farsight = 852122
-- constant
ORDER_fingerofdeath = 852230
-- constant
ORDER_firebolt = 852231
-- constant
ORDER_flamestrike = 852488
-- constant
ORDER_flamingarrows = 852174
-- constant
ORDER_flamingarrowstarg = 852173
-- constant
ORDER_flamingattack = 852540
-- constant
ORDER_flamingattacktarg = 852539
-- constant
ORDER_flare = 852060
-- constant
ORDER_forceboard = 852044
-- constant
ORDER_forceofnature = 852176
-- constant
ORDER_forkedlightning = 852586
-- constant
ORDER_freezingbreath = 852195
-- constant
ORDER_frenzy = 852561
-- constant
ORDER_frenzyoff = 852563
-- constant
ORDER_frenzyon = 852562
-- constant
ORDER_frostarmor = 852225
-- constant
ORDER_frostarmoroff = 852459
-- constant
ORDER_frostarmoron = 852458
-- constant
ORDER_frostnova = 852226
-- constant
ORDER_getitem = 851981
-- constant
ORDER_gold2lumber = 852233
-- constant
ORDER_grabtree = 852511
-- constant
ORDER_harvest = 852018
-- constant
ORDER_heal = 852063
-- constant
ORDER_healingspray = 852664
-- constant
ORDER_healingward = 852109
-- constant
ORDER_healingwave = 852501
-- constant
ORDER_healoff = 852065
-- constant
ORDER_healon = 852064
-- constant
ORDER_hex = 852502
-- constant
ORDER_holdposition = 851993
-- constant
ORDER_holybolt = 852092
-- constant
ORDER_howlofterror = 852588
-- constant
ORDER_humanbuild = 851995
-- constant
ORDER_immolation = 852177
-- constant
ORDER_impale = 852555
-- constant
ORDER_incineratearrow = 852670
-- constant
ORDER_incineratearrowoff = 852672
-- constant
ORDER_incineratearrowon = 852671
-- constant
ORDER_inferno = 852232
-- constant
ORDER_innerfire = 852066
-- constant
ORDER_innerfireoff = 852068
-- constant
ORDER_innerfireon = 852067
-- constant
ORDER_instant = 852200
-- constant
ORDER_invisibility = 852069
-- constant
ORDER_lavamonster = 852667
-- constant
ORDER_lightningshield = 852110
-- constant
ORDER_load = 852046
-- constant
ORDER_loadarcher = 852142
-- constant
ORDER_loadcorpse = 852050
-- constant
ORDER_loadcorpseinstant = 852053
-- constant
ORDER_locustswarm = 852556
-- constant
ORDER_lumber2gold = 852234
-- constant
ORDER_magicdefense = 852478
-- constant
ORDER_magicleash = 852480
-- constant
ORDER_magicundefense = 852479
-- constant
ORDER_manaburn = 852179
-- constant
ORDER_manaflareoff = 852513
-- constant
ORDER_manaflareon = 852512
-- constant
ORDER_manashieldoff = 852590
-- constant
ORDER_manashieldon = 852589
-- constant
ORDER_massteleport = 852093
-- constant
ORDER_mechanicalcritter = 852564
-- constant
ORDER_metamorphosis = 852180
-- constant
ORDER_militia = 852072
-- constant
ORDER_militiaconvert = 852071
-- constant
ORDER_militiaoff = 852073
-- constant
ORDER_militiaunconvert = 852651
-- constant
ORDER_mindrot = 852565
-- constant
ORDER_mirrorimage = 852123
-- constant
ORDER_monsoon = 852591
-- constant
ORDER_mount = 852469
-- constant
ORDER_mounthippogryph = 852143
-- constant
ORDER_move = 851986
-- constant
ORDER_nagabuild = 852467
-- constant
ORDER_neutraldetectaoe = 852023
-- constant
ORDER_neutralinteract = 852566
-- constant
ORDER_neutralspell = 852630
-- constant
ORDER_nightelfbuild = 851997
-- constant
ORDER_orcbuild = 851996
-- constant
ORDER_parasite = 852601
-- constant
ORDER_parasiteoff = 852603
-- constant
ORDER_parasiteon = 852602
-- constant
ORDER_patrol = 851990
-- constant
ORDER_phaseshift = 852514
-- constant
ORDER_phaseshiftinstant = 852517
-- constant
ORDER_phaseshiftoff = 852516
-- constant
ORDER_phaseshifton = 852515
-- constant
ORDER_phoenixfire = 852481
-- constant
ORDER_phoenixmorph = 852482
-- constant
ORDER_poisonarrows = 852255
-- constant
ORDER_poisonarrowstarg = 852254
-- constant
ORDER_polymorph = 852074
-- constant
ORDER_possession = 852196
-- constant
ORDER_preservation = 852568
-- constant
ORDER_purge = 852111
-- constant
ORDER_rainofchaos = 852237
-- constant
ORDER_rainoffire = 852238
-- constant
ORDER_raisedead = 852197
-- constant
ORDER_raisedeadoff = 852199
-- constant
ORDER_raisedeadon = 852198
-- constant
ORDER_ravenform = 852155
-- constant
ORDER_recharge = 852157
-- constant
ORDER_rechargeoff = 852159
-- constant
ORDER_rechargeon = 852158
-- constant
ORDER_rejuvination = 852160
-- constant
ORDER_renew = 852161
-- constant
ORDER_renewoff = 852163
-- constant
ORDER_renewon = 852162
-- constant
ORDER_repair = 852024
-- constant
ORDER_repairoff = 852026
-- constant
ORDER_repairon = 852025
-- constant
ORDER_replenish = 852542
-- constant
ORDER_replenishlife = 852545
-- constant
ORDER_replenishlifeoff = 852547
-- constant
ORDER_replenishlifeon = 852546
-- constant
ORDER_replenishmana = 852548
-- constant
ORDER_replenishmanaoff = 852550
-- constant
ORDER_replenishmanaon = 852549
-- constant
ORDER_replenishoff = 852544
-- constant
ORDER_replenishon = 852543
-- constant
ORDER_request_hero = 852239
-- constant
ORDER_requestsacrifice = 852201
-- constant
ORDER_restoration = 852202
-- constant
ORDER_restorationoff = 852204
-- constant
ORDER_restorationon = 852203
-- constant
ORDER_resumebuild = 851999
-- constant
ORDER_resumeharvesting = 852017
-- constant
ORDER_resurrection = 852094
-- constant
ORDER_returnresources = 852020
-- constant
ORDER_revenge = 852241
-- constant
ORDER_revive = 852039
-- constant
ORDER_roar = 852164
-- constant
ORDER_robogoblin = 852656
-- constant
ORDER_root = 852165
-- constant
ORDER_sacrifice = 852205
-- constant
ORDER_sanctuary = 852569
-- constant
ORDER_scout = 852181
-- constant
ORDER_selfdestruct = 852040
-- constant
ORDER_selfdestructoff = 852042
-- constant
ORDER_selfdestructon = 852041
-- constant
ORDER_sentinel = 852182
-- constant
ORDER_setrally = 851980
-- constant
ORDER_shadowsight = 852570
-- constant
ORDER_shadowstrike = 852527
-- constant
ORDER_shockwave = 852125
-- constant
ORDER_silence = 852592
-- constant
ORDER_sleep = 852227
-- constant
ORDER_slow = 852075
-- constant
ORDER_slowoff = 852077
-- constant
ORDER_slowon = 852076
-- constant
ORDER_smart = 851971
-- constant
ORDER_soulburn = 852668
-- constant
ORDER_soulpreservation = 852242
-- constant
ORDER_spellshield = 852571
-- constant
ORDER_spellshieldaoe = 852572
-- constant
ORDER_spellsteal = 852483
-- constant
ORDER_spellstealoff = 852485
-- constant
ORDER_spellstealon = 852484
-- constant
ORDER_spies = 852235
-- constant
ORDER_spiritlink = 852499
-- constant
ORDER_spiritofvengeance = 852528
-- constant
ORDER_spirittroll = 852573
-- constant
ORDER_spiritwolf = 852126
-- constant
ORDER_stampede = 852593
-- constant
ORDER_standdown = 852113
-- constant
ORDER_starfall = 852183
-- constant
ORDER_stasistrap = 852114
-- constant
ORDER_steal = 852574
-- constant
ORDER_stomp = 852127
-- constant
ORDER_stoneform = 852206
-- constant
ORDER_stop = 851972
-- constant
ORDER_submerge = 852604
-- constant
ORDER_summonfactory = 852658
-- constant
ORDER_summongrizzly = 852594
-- constant
ORDER_summonphoenix = 852489
-- constant
ORDER_summonquillbeast = 852595
-- constant
ORDER_summonwareagle = 852596
-- constant
ORDER_tankdroppilot = 852079
-- constant
ORDER_tankloadpilot = 852080
-- constant
ORDER_tankpilot = 852081
-- constant
ORDER_taunt = 852520
-- constant
ORDER_thunderbolt = 852095
-- constant
ORDER_thunderclap = 852096
-- constant
ORDER_tornado = 852597
-- constant
ORDER_townbelloff = 852083
-- constant
ORDER_townbellon = 852082
-- constant
ORDER_tranquility = 852184
-- constant
ORDER_transmute = 852665
-- constant
ORDER_unavatar = 852087
-- constant
ORDER_unavengerform = 852532
-- constant
ORDER_unbearform = 852139
-- constant
ORDER_unburrow = 852534
-- constant
ORDER_uncoldarrows = 852245
-- constant
ORDER_uncorporealform = 852494
-- constant
ORDER_undeadbuild = 851998
-- constant
ORDER_undefend = 852056
-- constant
ORDER_undivineshield = 852091
-- constant
ORDER_unetherealform = 852497
-- constant
ORDER_unflamingarrows = 852175
-- constant
ORDER_unflamingattack = 852541
-- constant
ORDER_unholyfrenzy = 852209
-- constant
ORDER_unimmolation = 852178
-- constant
ORDER_unload = 852047
-- constant
ORDER_unloadall = 852048
-- constant
ORDER_unloadallcorpses = 852054
-- constant
ORDER_unloadallinstant = 852049
-- constant
ORDER_unpoisonarrows = 852256
-- constant
ORDER_unravenform = 852156
-- constant
ORDER_unrobogoblin = 852657
-- constant
ORDER_unroot = 852166
-- constant
ORDER_unstableconcoction = 852500
-- constant
ORDER_unstoneform = 852207
-- constant
ORDER_unsubmerge = 852605
-- constant
ORDER_unsummon = 852210
-- constant
ORDER_unwindwalk = 852130
-- constant
ORDER_vengeance = 852521
-- constant
ORDER_vengeanceinstant = 852524
-- constant
ORDER_vengeanceoff = 852523
-- constant
ORDER_vengeanceon = 852522
-- constant
ORDER_volcano = 852669
-- constant
ORDER_voodoo = 852503
-- constant
ORDER_ward = 852504
-- constant
ORDER_waterelemental = 852097
-- constant
ORDER_wateryminion = 852598
-- constant
ORDER_web = 852211
-- constant
ORDER_weboff = 852213
-- constant
ORDER_webon = 852212
-- constant
ORDER_whirlwind = 852128
-- constant
ORDER_windwalk = 852129
-- constant
ORDER_wispharvest = 852214
-- constant
ORDER_scrollofspeed = 852285
-- constant
ORDER_cancel = 851976
-- constant
ORDER_moveslot1 = 852002
-- constant
ORDER_moveslot2 = 852003
-- constant
ORDER_moveslot3 = 852004
-- constant
ORDER_moveslot4 = 852005
-- constant
ORDER_moveslot5 = 852006
-- constant
ORDER_moveslot6 = 852007
-- constant
ORDER_useslot1 = 852008
-- constant
ORDER_useslot2 = 852009
-- constant
ORDER_useslot3 = 852010
-- constant
ORDER_useslot4 = 852011
-- constant
ORDER_useslot5 = 852012
-- constant
ORDER_useslot6 = 852013
-- constant
ORDER_skillmenu = 852000
-- constant
ORDER_stunned = 851973
-- constant
ORDER_instant1 = 851991
-- constant
ORDER_instant2 = 851987
-- constant
ORDER_instant3 = 851975
-- constant
ORDER_instant4 = 852019
-- constant
LIBRARY_PlayerUtils = true
-- constant
PlayerUtils__AUTO_COLOR_UNITS = true
-- constant
PlayerUtils__ARRAY_LOOKUP = false
-- constant
PlayerUtils__HOOK_SAFETY = false
-- constant
FORCE_PLAYING = CreateForce()
PlayerUtils__Name = __jarray("")
PlayerUtils__Hex = __jarray("")
PlayerUtils__OriginalHex = __jarray("")
PlayerUtils__CurrentColor = {}
-- constant
LIBRARY_Table = true
Table__less = 0
Table__more = 8190
Table__ht = InitHashtable()
-- constant
Table__sizeK = 6
-- constant
Table__listK = 8
-- constant
LIBRARY_TimerUtils = true
-- constant
TimerUtils__USE_HASH_TABLE = true
-- constant
TimerUtils__USE_FLEXIBLE_OFFSET = false
-- constant
TimerUtils__OFFSET = 0x100000
TimerUtils__VOFFSET = TimerUtils__OFFSET
-- constant
TimerUtils__QUANTITY = 256
-- constant
TimerUtils__ARRAY_SIZE = 8190
TimerUtils__ht = nil
TimerUtils__tN = 0
-- constant
TimerUtils__HELD = 0x28829022
TimerUtils__didinit = false
-- constant
LIBRARY_UnitDex = true
-- constant
EVENT_UNIT_INDEX = 0
-- constant
EVENT_UNIT_DEINDEX = 1
UnitDex__IndexTrig = {}
UnitDex__Index = 0
UnitDex__E = -1
UnitDex__FilterEnter = nil
-- constant
LIBRARY_YDTriggerSaveLoadSystem = true
YDHT = nil
YDLOC = nil
-- constant
LIBRARY_ZZZxPKInit = true
PK_TestCommandsUnit = {}
PK_TestCommandsControl = __jarray(false)
PK_TestCommandsFog = {}
PK_TestCommandsFogState = __jarray(false)
Trg_PK_TestCommands = nil
-- constant
LIBRARY_AAAYDWEGetUnitsInRangeOfLocAllNull = true
-- constant
LIBRARY_AAAYDWEGetUnitsInRectAllNull = true
-- constant
LIBRARY_AAAYDWEGetUnitsOfPlayerAllNull = true
-- constant
LIBRARY_OrderType = true
-- constant
OrderType__OFFSET = 851900
-- constant
LIBRARY_RegisterNativeEvent = true
RegisterNativeEvent__triggers = {}
-- constant
LIBRARY_VectorT = true
-- constant
LIBRARY_RegisterPlayerUnitEvent = true
-- constant
RPUE_VERSION_NEW = false
-- constant
LIBRARY_Inventory = true
Inventory__pickup_enabled_p = true
Inventory__drop_enabled_p = true
Inventory__order_enabled_p = true
-- constant
LIBRARY_Bag = true
-- constant
LIBRARY_FullInventory = true
udg_ReviveHeroSeconds = {}
udg_DeathTimer = {}
udg_Hash = nil
udg_UDex = 0
udg_UDexRecycle = 0
udg_UDexNext = __jarray(0)
udg_UDexGen = 0
udg_UDexUnits = {}
udg_UDexPrev = __jarray(0)
udg_UnitIndexEvent = 0
udg_UnitIndexerEnabled = false
udg_UDexWasted = 0
udg_Spell_Hash = nil
udg_Spell_Unit = nil
udg_Spell_Loop = 0
udg_Spell_LoopItem = nil
udg_Spell_Item = nil
udg_Spell_TempInt = 0
udg_Spell_Itemlvl = 0
udg_Spell_Power = __jarray(0)
udg_AbilityTempNumber = 0
udg_Exp_player_group = nil
udg_HeroLevel = __jarray(0)
udg_AzusBuff = false
udg_Number_Total_Quest = 0
udg_New_Quest_Message = ""
udg_Complete_Quest_Message = ""
udg_End_Quest_Message = ""
udg_Quest_Index = __jarray(0)
udg_Quest_Number = 0
udg_Quest_Giver = {}
udg_Quest_Name = __jarray("")
udg_Quest_Description = __jarray("")
udg_Quest_Icon = __jarray("")
udg_Creep_Name = __jarray("")
udg_Type_Creeps = __jarray(0)
udg_Kills_Total = __jarray(0)
udg_Reward_Gold = __jarray(0)
udg_Reward_Lumber = __jarray(0)
udg_Reward_Exp = __jarray(0)
udg_Item_As_a_Reward = __jarray(false)
udg_Reward_Item1 = __jarray(0)
udg_Reward_Item2 = __jarray(0)
udg_Reward_Item3 = __jarray(0)
udg_Reward_Item4 = __jarray(0)
udg_Reward_Item5 = __jarray(0)
udg_Reward_Item6 = __jarray(0)
udg_Charges_Item1 = __jarray(0)
udg_Charges_Item2 = __jarray(0)
udg_Charges_Item3 = __jarray(0)
udg_Charges_Item4 = __jarray(0)
udg_Charges_Item5 = __jarray(0)
udg_Charges_Item6 = __jarray(0)
udg_Quest_Part = __jarray(0)
udg_Quest = {}
udg_Kills_Actual = __jarray(0)
udg_Kills_Message = ""
udg_PlayerNumber = 0
udg_ExpGain = 0
udg_TempUnit1 = nil
udg_TempPoint = {}
udg_Bounty = 0
udg_BountyExpGroup = nil
udg_ExpPoint = 0
udg_ExpPointR = 0
udg_ExpGainINT1 = 0
udg_TempInt = 0
udg_ExpGainINT2 = 0
udg_Quest_Reward_Lvl = __jarray(0)
udg_Quest_DescriptionR = __jarray("")
udg_Quest_DescriptionR_End = ""
udg_Items_Integer_1 = 0
udg_Items_Integer_2 = 0
udg_Items_Integer_3 = 0
udg_Items_Variable_1 = 0
udg_Items_Variable_2 = 0
udg_Items_Variable_3 = 0
udg_Quest_Dif = __jarray("")
udg_ORPGamer = nil
udg_Quest_Req = {}
udg_Sovuh7run = __jarray(0)
udg_Sovuh7runCount = 0
udg_Respmob_time = 0
udg_Respmob_time_level = 0
udg_Respmob_dont_spell = 0
udg_Respmob_chastota = 0
udg_Respmob_pleer_resp_int = 0
udg_Respmob_pleer_resp = {}
udg_Respmob_pleer_game_int = 0
udg_Respmob_pleer_game = {}
udg_Respmob_A = 0
udg_Respmob_pleer_game_group = nil
udg_Respmob_avto_unit_int = 0
udg_Respmob_baza_angle = __jarray(0.0)
udg_Respmob_baza_location = {}
udg_Respmob_baza_pleer = {}
udg_Respmob_baza_timelife = __jarray(0.0)
udg_Respmob_baza_timer_life = __jarray(0.0)
udg_Respmob_baza_type = __jarray(0)
udg_Respmob_baza_unit = {}
udg_Respmob_trigger_boolean = false
udg_Respmob_boolen_life = false
udg_Respmob_gametime = 0
udg_Alphabet = ""
udg_UPPER_CASE_COLOR = ""
udg_LOWER_CASE_COLOR = ""
udg_OTHER_CHARS_COLOR = ""
udg_SavePlayerName = false
udg_SaveHero = __jarray(0)
udg_HeroCount = 0
udg_SaveItem = __jarray(0)
udg_ItemCount = 0
udg_LOAD_VALID = false
udg_Compress = ""
udg_Base = 0
udg_SAVE_FAIL_REASON = ""
udg_PreloadName = ""
udg_Hero = nil
udg_SaveCount = 0
udg_Save = __jarray(0)
udg_HeroSpell = __jarray(0)
udg_TempItem1 = nil
udg_Code = ""
udg_LoadCount = 0
udg_Load = __jarray(0)
udg_TempItem = nil
udg_Item_bind = {}
udg_RandomNumber = 0
udg_SovuhCount = 0
udg_SovuhPoint = nil
udg_SovuhSE = nil
udg_RandomUnit = nil
udg_SovuhSova = nil
udg_Prof1req = {}
udg_Prof1quest = {}
udg_IB_FloatingTextLifeTime = 0
udg_IB_FloatingTextLifeTimeFade = 0
udg_IB_FloatingTextSpeed = 0
udg_MessageColor = ""
udg_IB_WarningMessage = ""
udg_PlayerColor = __jarray("")
udg_IB_Item = nil
udg_IB_PlayerOwned = nil
udg_IB_Key = 0
udg_IB_Hashtable = nil
udg_TempPlayerGroup = nil
udg_TempFloatingText = nil
udg_IB_IsOwned = false
udg_Pet = {}
udg_PetHero = {}
udg_TempForce = nil
udg_TempGroup = nil
udg_VKSetup = __jarray(0)
udg_DA_Casting_Unit = nil
udg_DA_Hero_Ability_Level = 0
udg_DA_Owner_of_Caster = nil
udg_DA_Targeted_Location = nil
udg_DA_Number_of_Charges = 0
udg_DA_Radius_Level_AoE = 0
udg_DA_Radius_AoE = 0
udg_DA_Base_Damage = 0
udg_DA_Damage_Group = nil
udg_DA_Loop_Distance = 0
udg_DA_Loop_Location = nil
udg_MagSurce = __jarray(0)
udg_Rune7owner = {}
udg_Recipe_Effect = ""
udg_Recipe_ItemType_1 = __jarray(0)
udg_Recipe_ItemAmount_1 = __jarray(0)
udg_Recipe_ItemType_2 = __jarray(0)
udg_Recipe_ItemAmount_2 = __jarray(0)
udg_Recipe_ItemMade = __jarray(0)
udg_Recipe_ItemType_3 = __jarray(0)
udg_Recipe_ItemAmount_3 = __jarray(0)
udg_Recipe_ItemAmount_4 = __jarray(0)
udg_Recipe_ItemAmount_5 = __jarray(0)
udg_Recipe_ItemAmount_6 = __jarray(0)
udg_Recipe_ItemType_4 = __jarray(0)
udg_Recipe_ItemType_5 = __jarray(0)
udg_Recipe_ItemType_6 = __jarray(0)
udg_SP_ItemType = 0
udg_SP_Value = 0
udg_LoopingInteger = 0
udg_SP_Key = 0
udg_SP_Hashtable = nil
udg_SP_Unit = nil
udg_SP_CurrentValue = 0
udg_SP_Player = nil
udg_UnitIndexLock = __jarray(0)
udg_TimeOfGame = 0
udg_TempUnit = nil
udg_ItemHeroClass = __jarray(0)
udg_ItemHero = __jarray(0)
udg_ItemHeroClassCount = 0
udg_str = ""
udg_DmgEvN = 0
udg_DmgEvStack = {}
udg_DmgEvLife = 0
udg_DmgTypPrev = 0
udg_UnitDamageRegistered = __jarray(false)
udg_DmgEvTimer = nil
udg_TimerGlobal = {}
udg_ID_Count = 0
udg_ID_Item1 = __jarray(0)
udg_ID_Item3 = __jarray(0)
udg_ID_Item2 = __jarray(0)
udg_ID_Item4 = __jarray(0)
udg_ID_Item5 = __jarray(0)
udg_ID_Chance1 = __jarray(0)
udg_ID_Chance3 = __jarray(0)
udg_ID_Chance5 = __jarray(0)
udg_ID_Chance4 = __jarray(0)
udg_ID_Chance2 = __jarray(0)
udg_ID_Mob = __jarray(0)
udg_ID_Place = nil
udg_ID_Random = 0
udg_IDB_Item1 = __jarray(0)
udg_IDB_Item6 = __jarray(0)
udg_IDB_Item2 = __jarray(0)
udg_IDB_Item3 = __jarray(0)
udg_IDB_Item4 = __jarray(0)
udg_IDB_Item5 = __jarray(0)
udg_IDB_Item7 = __jarray(0)
udg_IDB_Chance1 = __jarray(0)
udg_IDB_Chance7 = __jarray(0)
udg_IDB_Chance2 = __jarray(0)
udg_IDB_Chance3 = __jarray(0)
udg_IDB_Chance4 = __jarray(0)
udg_IDB_Chance5 = __jarray(0)
udg_IDB_Chance6 = __jarray(0)
udg_IDB_Place = nil
udg_IDB_Boss = __jarray(0)
udg_IDB_Count = 0
udg_SovuhPoin = nil
udg_IDB_Item9 = __jarray(0)
udg_IDB_Item8 = __jarray(0)
udg_IDB_Item10 = __jarray(0)
udg_IDB_Chance9 = __jarray(0)
udg_IDB_Chance8 = __jarray(0)
udg_IDB_Chance10 = __jarray(0)
udg_ItemLevel = 0
udg_VKCheck = false
udg_VKColors = __jarray("")
udg_VKAble = false
udg_VKPlayers = {}
udg_VKVotes = __jarray(0)
udg_VKVoted = __jarray(0)
udg_VKMultiboard = nil
udg_VKTime = nil
udg_VKTimeWindow = nil
udg_PetShow = __jarray(0)
udg_IDB_BossName = __jarray("")
udg_AmatistaLSUnit = nil
udg_AmatistaEffect = {}
udg_AmatistaEgg = nil
udg_AmatistaEggSpawn = nil
udg_AmatistaGoTo = nil
udg_AmatistaEggTimer = nil
udg_BarHash = nil
udg_NumberofTicks = 0
udg_CastingBarSize = 0
udg_BarOffset = 0
udg_PlayerColors = __jarray("")
udg_TempAbil = 0
udg_TempInteger = 0
udg_LoadingBarText = ""
udg_BeginCastTime = __jarray(0.0)
udg_Temp_Real = 0
udg_TempReal = 0
udg_EndCastTime = __jarray(0.0)
udg_TempString = ""
udg_TempBoolean = false
udg_TempPoint2 = nil
udg_CastingBar = {}
udg_CastingGroup = nil
udg_Q_Mark = {}
udg_BossPPL = __jarray(0)
udg_DummuUnit = nil
udg_AmatistaShakle = 0
udg_AmatistaShakleUnit = {}
udg_AmatistaShakleGroup = nil
udg_BossPhase = __jarray(0)
udg_DummuUnit1 = nil
udg_ProfItem = {}
udg_damage = 0
udg_GDD_Event = 0
udg_GDD_Damage = 0
udg_GDD_DamagedUnit = nil
udg_GDD_DamageSource = nil
udg_GDD__TriggerArray = {}
udg_GDD__Integers = __jarray(0)
udg_GDD__UnitArray = {}
udg_GDD__LeftMapGroup = nil
udg_SkillHunger = __jarray(0)
udg_Skill_padshii2 = {}
udg_Skill_padshii3unit = {}
udg_Skill_padshii3temp = 0
udg_Skill_padshii3hero = {}
udg_PlayersCount = 0
udg_DifficultyLife = 0
udg_TeleportDT = {}
udg_TeleportDbT1 = {}
udg_TeleportDbT2 = {}
udg_HeroExp = 0
udg_Item_Type = 0
udg_ItemHeroName = __jarray("")
udg_Channel = __jarray(false)
udg_SpellCalcSource = __jarray(0)
udg_SpellPower = 0
udg_SpellCalcResult = 0
udg_Quest_Giver_Unit = {}
udg_i = 0
udg_DPet = nil
udg_ISS_Hashtable = nil
udg_ISS_Param_Tooltip = 0
udg_ISS_Param_Buff_Array = __jarray(0)
udg_ISS_Param_Ability_Array = __jarray(0)
udg_ISS_Param_Ability_Number = 0
udg_ISS_Param_Item_Type_Array = __jarray(0)
udg_ISS_Param_Item_Type_Number = 0
udg_ISS_Trigger_Create_Set = nil
udg_No_Ability = 0
udg_ISS_Param_Index = 0
udg_DTA_Target = nil
udg_DTA_DmgDealer = nil
udg_DTA_TotalDamageDealt = 0
udg_DTA_Time = 0
udg_DTA_Interval = 0
udg_DTA_SpecialEffect = ""
udg_DTA_EffectAttachmentPoint = ""
udg_DTA_Attacktype = nil
udg_DTA_DamageType = nil
udg_DT_Integers = __jarray(0)
udg_DT_Targets = {}
udg_DT_Dealers = {}
udg_DT_Damage = __jarray(0.0)
udg_DT_DamagePerInterval = __jarray(0.0)
udg_DT_Attacktype = {}
udg_DT_DamageTypes = {}
udg_DT_IntervalReals = __jarray(0.0)
udg_DT_Effects = {}
udg_DT_ReachedInterval = __jarray(0.0)
udg_DT_ReachedDamage = __jarray(0.0)
udg_Sample_Point = nil
udg_Sample_Group = nil
udg_MapName = ""
udg_LocalFiles_WarningMessage = ""
udg_SaveShowCode = false
udg_SaveHeroName = false
udg_HeroXPConstant = 0
udg_HeroXPLevelFactor = 0
udg_HeroXPPrevLevelFactor = 0
udg_HeroXPRequired = 0
udg_SaveUnitMaxStat = 0
udg_SaveUnitType = __jarray(0)
udg_SaveUnitTypeMax = 0
udg_SaveItemType = __jarray(0)
udg_SaveItemTypeMax = 0
udg_SaveAbilityType = __jarray(0)
udg_SaveAbilityTypeMax = 0
udg_SaveLoadEvent = 0
udg_SaveValue = __jarray(0)
udg_SaveMaxValue = __jarray(0)
udg_SaveTempInt = 0
udg_SavePlayerHero = {}
udg_SaveLoadEvent_Code = ""
udg_SaveLoadEvent_Player = nil
udg_SaveTempUnit = nil
udg_SaveLoad_Slot = 0
udg_SaveTempString = ""
udg_SaveTempReal = 0
udg_HeroPlayer = {}
udg_SaveLoad_SaveToDisk = false
udg_SaveLoad_Directory = ""
udg_SaveLoad_Alphabet = ""
udg_SaveLoad_CheckName = false
udg_SaveLoad_Security = false
udg_SaveLoad_HyphenSpace = 0
udg_SaveLoad_SeperationChar = ""
udg_SaveLoad_Lower = ""
udg_SaveLoad_Number = ""
udg_SaveLoad_Upper = ""
udg_SaveLoad_MaxValue = 0
udg_SaveLoad_Hero = __jarray(0)
udg_SaveLoad_HeroCount = 0
udg_SaveLoad_Abilities = __jarray(0)
udg_SaveLoad_AbilityCount = 0
udg_SaveLoad_Item = __jarray(0)
udg_SaveLoad_ItemCount = 0
udg_SaveLoad_Full = ""
udg_SaveLoad_Error = ""
udg_SaveLoad_Base = 0
udg_SaveLoad_Char = __jarray("")
udg_Item = nil
udg_SaveLoad_Filename = ""
udg_SaveLoad_Valid = false
udg_AbilityLevel = 0
udg_Bag = 0
udg_TempPet = nil
udg_Slot = 0
udg_SaveLoad_SpotHero = {}
udg_SaveLoad_SpotPet = {}
udg_TeleportDbT3 = {}
udg_SkillsLevel_Index = __jarray(0)
udg_MultiboardPlayers = nil
udg_HeroItemLevel = __jarray(0)
udg_MultiboardIndex = 0
udg_RB_Resp_Timer = {}
udg_tempGroup = nil
udg_Text_Duration = 0
udg_TextSize_dmg = 0
udg_TextSize_spells = 0
udg_DeathEvent = 0
udg_DamageEvent = 0
udg_AfterDamageEvent = 0
udg_HEAL_THRESHOLD = 0
udg_HEAL_CHECK_INTERVAL = 0
udg_heal_timer = nil
udg_REGEN_STRENGTH_VALUE = 0
udg_REGEN_THRESHOLD = 0
udg_REGEN_EVENT_INTERVAL = 0
udg_heal_exitwhen = 0
udg_heal_count = 0
udg_heal_integer = 0
udg_heal_indices = __jarray(0)
udg_heal_target = nil
udg_heal_life = 0
udg_heal_diff = 0
udg_heal_lastLife = __jarray(0.0)
udg_heal_amount = 0
udg_heal_regen = __jarray(0.0)
udg_regen_buildup = __jarray(0.0)
udg_regen_timeleft = __jarray(0.0)
udg_HealEvent = 0
udg_heal_indexRef = __jarray(0)
udg_heal_inSys = __jarray(false)
udg_NextHealTarget = nil
udg_heal_check = false
udg_NextHealAmount = 0
udg_heal_source = nil
udg_NextHealSource = nil
udg_DamageEventTarget = nil
udg_DamageEventAmount = 0
udg_DamageBlockingAbility = 0
udg_SpellDamageAbility = 0
udg_DamageTypeExplosive = 0
udg_DamageTypeCriticalStrike = 0
udg_DamageTypeHeal = 0
udg_DamageTypeReduced = 0
udg_DamageTypeBlocked = 0
udg_DmgEvUnit = nil
udg_DmgEvRecursionN = 0
udg_DamageEventPrevAmt = 0
udg_LastDmgPrevAmount = __jarray(0.0)
udg_LastDmgValue = __jarray(0.0)
udg_DamageEventSource = nil
udg_LastDmgSource = {}
udg_LastDmgTarget = {}
udg_IsDamageSpell = false
udg_LastDmgWasSpell = __jarray(false)
udg_DamageEventType = 0
udg_LastDmgPrevType = __jarray(0)
udg_DoNotClearNext = false
udg_NextDamageOverride = false
udg_NextDamageType = 0
udg_LastDamageHP = 0
udg_DamageEventTrigger = nil
udg_DmgEvStarted = false
udg_DmgEvRunning = false
udg_DmgEvRecursionLevel = 0
udg_DamageEventOverride = false
udg_DamageModifierEvent = 0
udg_DmgEvPrevLife = 0
udg_DmgEvTrig = nil
udg_DamageEventsWasted = 0
udg_ClearDamageEvent = nil
udg_DEvAbility = 0
udg_DEvAbilityTemp = 0
udg_IsUnitAlive = __jarray(false)
udg_IsUnitReincarnating = __jarray(false)
udg_DEvRemoved = __jarray(false)
udg_CargoTransportUnit = {}
udg_DEvBlock = __jarray(false)
udg_CargoTransportGroup = {}
udg_CEvSpecial = __jarray(false)
udg_CEvPrev = __jarray(0)
udg_CEvNext = __jarray(0)
udg_CEvUnloadTimer = nil
udg_CEvBlock = __jarray(false)
udg_CargoEvent = 0
udg_DEvList = __jarray(0)
udg_UnitTypeEvent = 0
udg_DEvTimer = nil
udg_type_elemental = ""
udg_TeleportDbT4 = {}
udg_LevelUpSkills_list = __jarray(0)
udg_LevelUpSkills_temp = 0
udg_LevelUpSkills_dialog = nil
udg_LevelUpSkills_dialogBtn = {}
udg_LevelUpSkills_cancel = nil
udg_Proff_takeRect = {}
udg_Proff_count = 0
udg_Proff_unit = __jarray(0)
udg_Proff_newUnit = __jarray(0)
udg_Proff_reqItem = __jarray(0)
udg_Proff_skill1 = __jarray(0)
udg_Proff_skill3 = __jarray(0)
udg_Proff_skill2 = __jarray(0)
udg_type_physical = ""
gg_rct________________029 = nil
gg_rct_HeroSpawn1stVillage = nil
gg_rct_PickElf = nil
gg_rct_PickHightElf = nil
gg_rct_PickHuman = nil
gg_rct_PickOrc = nil
gg_rct_PlayMap = nil
gg_rct_RainInForest1 = nil
gg_rct_RainInForest2 = nil
gg_rct_WispSpawn = nil
gg_rct_DruEffect = nil
gg_rct_5lvlinst_enter = nil
gg_rct_Sovuh1 = nil
gg_rct_Sovuh2 = nil
gg_rct_SovuhIn = nil
gg_rct_SovuhEnter = nil
gg_rct_SovuhLeave = nil
gg_rct________________046 = nil
gg_rct________________047 = nil
gg_rct________________048 = nil
gg_rct________________049 = nil
gg_rct________________050 = nil
gg_rct________________051 = nil
gg_rct________________052 = nil
gg_rct________________053 = nil
gg_rct________________091 = nil
gg_rct________________092 = nil
gg_rct________________093 = nil
gg_rct________________094 = nil
gg_rct________________095 = nil
gg_rct________________096 = nil
gg_rct________________097 = nil
gg_rct________________100 = nil
gg_rct________________102 = nil
gg_rct________________103 = nil
gg_rct________________104 = nil
gg_rct________________105 = nil
gg_rct________________106 = nil
gg_rct________________107 = nil
gg_rct________________108 = nil
gg_rct________________109 = nil
gg_rct________________111 = nil
gg_rct________________110 = nil
gg_rct________________113 = nil
gg_rct________________114 = nil
gg_rct_Amatista_spawnEgg2 = nil
gg_rct_Amatista_spawnEgg3 = nil
gg_rct_Amatista_spawnEgg1 = nil
gg_rct_Amatista_spawnEgg4 = nil
gg_rct_Amatista_center = nil
gg_rct_AmatistaEntrase = nil
gg_rct_AmatistaEnter = nil
gg_rct_AmatistaArea = nil
gg_rct_Eidirsgul = nil
gg_rct_SovuhResp = nil
gg_rct________________064 = nil
gg_rct_SovuhArea = nil
gg_rct_TeleportT1 = nil
gg_rct_TeleportT1t2 = nil
gg_rct_TeleportT1t1 = nil
gg_rct_TeleportT1t3 = nil
gg_rct_TeleportT1t4 = nil
gg_rct_TeleportT1T2 = nil
gg_rct_TeleportT2 = nil
gg_rct_TeleportT2T1 = nil
gg_rct_Rect_007 = nil
gg_rct_LoadingAreaRed = nil
gg_rct_LoadingAreaRedPet = nil
gg_rct_Rect_010 = nil
gg_rct_LoadingAreaRed_Copy = nil
gg_rct_LoadingAreaRedPet_Copy = nil
gg_rct_Rect_010_Copy = nil
gg_rct_LoadingAreaRed_Copy_2 = nil
gg_rct_LoadingAreaRedPet_Copy_2 = nil
gg_rct_Rect_010_Copy_2 = nil
gg_rct_LoadingAreaRed_Copy_3 = nil
gg_rct_LoadingAreaRedPet_Copy_3 = nil
gg_rct_Rect_010_Copy_3 = nil
gg_rct_LoadingAreaRed_Copy_4 = nil
gg_rct_LoadingAreaRedPet_Copy_4 = nil
gg_rct_Rect_010_Copy_4 = nil
gg_rct_LoadingAreaRed_Copy_5 = nil
gg_rct_LoadingAreaRedPet_Copy_5 = nil
gg_rct_Rect_010_Copy_5 = nil
gg_rct_LoadingAreaRed_Copy_6 = nil
gg_rct_LoadingAreaRedPet_Copy_6 = nil
gg_rct_Rect_010_Copy_6 = nil
gg_rct________________098 = nil
gg_rct_Rect_013 = nil
gg_rct_Rect_020 = nil
gg_rct_Rect_039 = nil
gg_rct_Rect_040 = nil
gg_rct_TP_bandits = nil
gg_rct_Rect_057 = nil
gg_rct_Rect_058 = nil
gg_rct_Rect_059 = nil
gg_rct_Rect_060 = nil
gg_rct_Rect_061 = nil
gg_rct_Rect_062 = nil
gg_rct_Rect_063 = nil
gg_rct_Rect_074 = nil
gg_rct_TP_iceHills = nil
gg_rct_Rect_076 = nil
gg_rct_Rect_077 = nil
gg_rct_Rect_078 = nil
gg_rct_Rect_079 = nil
gg_rct_Rect_080 = nil
gg_rct_Rect_081 = nil
gg_rct_Rect_082 = nil
gg_rct_Rect_083 = nil
gg_trg_RainInForest = nil
gg_trg_PustoshWater = nil
gg_trg_NecromsSpell = nil
gg_trg_TeleporterAnimation = nil
gg_trg_PetsStayNear = nil
gg_trg_SaveLoad_Horse = nil
gg_trg_DundeonCircles = nil
gg_trg_Introduction_Info = nil
gg_trg_Info_board_content = nil
gg_trg_Hash = nil
gg_trg_Players_multiboard_init = nil
gg_trg_Players_multiboard_update = nil
gg_trg_ORPGamer = nil
gg_trg_Gold = nil
gg_trg_Heal = nil
gg_trg_ms = nil
gg_trg_fog = nil
gg_trg_foggy = nil
gg_trg_roll = nil
gg_trg_delete_item = nil
gg_trg_clear = nil
gg_trg_zoom = nil
gg_trg_time_loop = nil
gg_trg_time = nil
gg_trg_gameinfo = nil
gg_trg_siucide = nil
gg_trg_Difficulty_Init = nil
gg_trg_Difficulty_Loop = nil
gg_trg_Difficulty_Set = nil
gg_trg_Party = nil
gg_trg_Friendly_fire = nil
gg_trg_Leave = nil
gg_trg_MagTmiSkill1 = nil
gg_trg_Padshii_1_skill = nil
gg_trg_Padshii_2_skill_animation = nil
gg_trg_Padshii_2_skill_stance = nil
gg_trg_Padshii_2_skill_attack = nil
gg_trg_Padshii_3_skill_animation = nil
gg_trg_Padshii_3_skill_add = nil
gg_trg_Padshii_3_skill_add2 = nil
gg_trg_VolwebnicaSkill1 = nil
gg_trg_HElf0_Magic = nil
gg_trg_HElf0_Heal = nil
gg_trg_Shaman1_Lightning_Strike = nil
gg_trg_Instant_Target = nil
gg_trg_Point_Target = nil
gg_trg_Spawn_Souls = nil
gg_trg_Pick_Human = nil
gg_trg_Pick_Orc = nil
gg_trg_Pick_MageElf = nil
gg_trg_Pick_Elf = nil
gg_trg_Proff_1_Setup = nil
gg_trg_Proff_1_Get = nil
gg_trg_Proff1_Sham = nil
gg_trg_Proff1_DarkMag = nil
gg_trg_Proff1_Knight = nil
gg_trg_Proff1_Volshenica = nil
gg_trg_Proff1_Gonec = nil
gg_trg_Proff1_Archer = nil
gg_trg_Proff1_CURSED = nil
gg_trg_Proff1_BDruid = nil
gg_trg_Proff1_Mage = nil
gg_trg_Proff1_Druid = nil
gg_trg_Respawn = nil
gg_trg_PetToggleShow = nil
gg_trg_PetTPNear = nil
gg_trg_PetFollow = nil
gg_trg_PetAfraidAttack = nil
gg_trg_PetAfraidAttaced = nil
gg_trg_PetAfraidCast = nil
gg_trg_PetSyncHP = nil
gg_trg_PetPotions = nil
gg_trg_PetTPTown = nil
gg_trg_PetLevel = nil
gg_trg_PetHeroDead = nil
gg_trg_Setup_System = nil
gg_trg_Setup_Quests_QMarks = nil
gg_trg_Setup_Quests_1_to_10 = nil
gg_trg_Setup_Quests_11_to_20 = nil
gg_trg_Quest_1_wolf = nil
gg_trg_Quest_2_wolf = nil
gg_trg_Quest_3_wolf = nil
gg_trg_Quest_4_beorn = nil
gg_trg_Quest_4_beorn_Old = nil
gg_trg_Quest_4_beorn_add = nil
gg_trg_Quest_5_beorn = nil
gg_trg_Quest_5_beorn_Old = nil
gg_trg_Quest_5_beorn_action = nil
gg_trg_Quest_6_beorn = nil
gg_trg_Quest_6_beorn_Old = nil
gg_trg_Quest_7_Amatista = nil
gg_trg_Quest_7_Amatista_Old = nil
gg_trg_Quest_8_Poison = nil
gg_trg_Quest_8_Poison_Old = nil
gg_trg_Quest_9_Noaru_prt_1 = nil
gg_trg_Quest_9_Noaru_prt_1_Old = nil
gg_trg_Quest_9_Noaru_prt_2 = nil
gg_trg_Quest_9_Noaru_prt_3 = nil
gg_trg_Quest_10_Sovuhi_Energy = nil
gg_trg_Quest_10_Sovuhi_Energy_Old = nil
gg_trg_Quest_11_Sovuhi_Rage = nil
gg_trg_Quest_11_Sovuhi_Rage_Old = nil
gg_trg_Quest_onKill = nil
gg_trg_OpenGates = nil
gg_trg_SecretAdd = nil
gg_trg_Azus = nil
gg_trg_AzusBuff = nil
gg_trg_Vulfern = nil
gg_trg_Vulfern1 = nil
gg_trg_Bernaoz = nil
gg_trg_Bernaoz2 = nil
gg_trg_TaroZulagStart = nil
gg_trg_TaroZulagStart1 = nil
gg_trg_TaroZulagStart2 = nil
gg_trg_TaroZulagDead = nil
gg_trg_TaroAddsGo = nil
gg_trg_AmatistaInstEnter = nil
gg_trg_AmatistaInst_EVADE = nil
gg_trg_AmatistaInst_onLeave = nil
gg_trg_AmatistaInst_onDied = nil
gg_trg_AmatistaBegin = nil
gg_trg_AmatistaDead = nil
gg_trg_Amatista_LS_effect = nil
gg_trg_Amatista_LS_chance = nil
gg_trg_Amatista_LS_ended = nil
gg_trg_Amatista_egg_runTimer = nil
gg_trg_Amatista_egg_goToLoop = nil
gg_trg_Amatista_egg_cameToEggSpawn = nil
gg_trg_Amatista_egg_create = nil
gg_trg_Amatista_egg_spawnSpiders = nil
gg_trg_Amatista_egg_died = nil
gg_trg_Amatista_goToCenter = nil
gg_trg_AmatistaShakle = nil
gg_trg_AmatistaPoison = nil
gg_trg_SovuhInstEnter = nil
gg_trg_SovuhInstLeave = nil
gg_trg_SovuhEnter = nil
gg_trg_Sovuh_EVADE = nil
gg_trg_Sovuh_onLeave = nil
gg_trg_Sovuh_onDied = nil
gg_trg_SovuhBegin = nil
gg_trg_SovuhDead = nil
gg_trg_SovuhSkillsTPLoop = nil
gg_trg_SovuhSkillsTP = nil
gg_trg_SovuhSkillsSovaLoop = nil
gg_trg_SovuhSkillsSova1 = nil
gg_trg_SovuhSkillsSova2 = nil
gg_trg_SovuhSkillsSova3 = nil
gg_trg_SovuhSkillsSova4 = nil
gg_trg_SovuhSkillsSova5 = nil
gg_trg_SovuhSkillsSovaEnd = nil
gg_trg_SovuhSkillsSovaCreate = nil
gg_trg_SovuhSkillsSovaKill = nil
gg_trg_SovuhSkillsUltimate = nil
gg_trg_SovuhSkillsUltimate1 = nil
gg_trg_SovuhBomb = nil
gg_trg_EnterOvo = nil
gg_trg_ovo7run1 = nil
gg_trg_ovo7run2 = nil
gg_trg_ovo7run3 = nil
gg_trg_ovo7run4 = nil
gg_trg_ovo7run5 = nil
gg_trg_ovo7run6 = nil
gg_trg_ovo7run7 = nil
gg_trg_ovo7runSkills = nil
gg_trg_OvoSkills = nil
gg_trg_Inventory = nil
gg_trg_Inventory_Bags = nil
gg_trg_Inventory_Full_Inventory_Order = nil
gg_trg_Inventory_StackConfig = nil
gg_trg_Inventory_SplitConfig = nil
gg_trg_Trophy = nil
gg_trg_IDBSetup = nil
gg_trg_IDBInit = nil
gg_trg_IDSetup = nil
gg_trg_IDInit = nil
gg_trg_GoldCoin = nil
gg_trg_Set_Setup = nil
gg_trg_ISS_Initialization = nil
gg_trg_ISS_System = nil
gg_trg_CodeGen_Init = nil
gg_trg_CodeGen_Save = nil
gg_trg_CodeGen_Load = nil
gg_trg_Exp_Init = nil
gg_trg_Exp_onDie_Lisener = nil
gg_trg_Bound_Setup = nil
gg_trg_Bound_onPickup = nil
gg_trg_Bound_onShopBuy = nil
gg_trg_Item_Lvl = nil
gg_trg_Items_Classes = nil
gg_trg_Items_Hero_Classes = nil
gg_trg_Items_Hero_Classes_Get = nil
gg_trg_SP_Init = nil
gg_trg_onSpellPower = nil
gg_trg_onHealPower = nil
gg_trg_Respmob_start = nil
gg_trg_Respmob_start_resp_pleer = nil
gg_trg_Respmob_start_game_pleer = nil
gg_trg_Respmob_avtostart = nil
gg_trg_Respmob_units_life = nil
gg_trg_Respmob_dead = nil
gg_trg_Respmob_life = nil
gg_trg_Respmob_gametime = nil
gg_trg_Resb_RB_Lisener = nil
gg_trg_Resp_Wolfern = nil
gg_trg_Resp_Bernaoz = nil
gg_trg_Resp_Tarozulag = nil
gg_trg_Initialize_Recipes = nil
gg_trg_Recipe_Engine = nil
gg_trg_Teleport_Init = nil
gg_trg_Teleport_Great_Forest_dialog = nil
gg_trg_Teleport_Great_Forest_move = nil
gg_trg_Teleport_Middlestone_dialog = nil
gg_trg_Teleport_Middlestone_move = nil
gg_trg_Teleport_Loading_dialog = nil
gg_trg_Teleport_Loading_move = nil
gg_trg_Teleport_IceHills_dialog = nil
gg_trg_Teleport_IceHills_move = nil
gg_trg_Configuration = nil
gg_trg_Damage_Event = nil
gg_trg_After_Damage_Event = nil
gg_trg_Heal_Configuration = nil
gg_trg_Heal_Check_Loop = nil
gg_trg_Heal_Add_Unit = nil
gg_trg_Heal_Remove_Unit = nil
gg_trg_On_Heal = nil
gg_trg_Heal_Unit = nil
gg_trg_Heal_Adjust_On_Damage = nil
gg_trg_Heal_Adjust_After_Damage = nil
gg_trg_Update_Hero_Level_Req = nil
gg_trg_Level_up_spellbook_used = nil
gg_trg_Level_up_skill_selected = nil
gg_trg_OrderType = nil
gg_trg_OrderIds = nil
gg_trg_VectorT = nil
gg_trg_UnitDex = nil
gg_trg_Alloc = nil
gg_trg_RegisterNativeEvent = nil
gg_trg_RegisterPlayerUnitEvent = nil
gg_trg_TimerUtils = nil
gg_trg_Table = nil
gg_trg_PlayerUtils = nil
gg_trg_Unit_Indexer = nil
gg_trg_Unit_Event = nil
gg_trg_Damage_Engine = nil
gg_trg_QuickTable = nil
gg_trg_MemoryLeakHelper = nil
gg_trg_Unbezeichneter_Ausl__ser_001 = nil
gg_trg_Init_____________________u = nil
gg_trg_VKSetup = nil
gg_trg_VKRefresh = nil
gg_trg_VKCommands = nil
gg_trg_VKEndKick = nil
gg_unit_nech_0746 = nil
gg_unit_n00F_0106 = nil
gg_unit_n008_0180 = nil
gg_unit_h02I_0246 = nil
gg_unit_h01P_0028 = nil
gg_unit_n00I_0434 = nil
gg_unit_nfro_0524 = nil
gg_unit_h02B_0480 = nil
gg_unit_h005_0030 = nil
gg_unit_h02C_0245 = nil
gg_unit_h01M_0235 = nil
gg_unit_h01M_0234 = nil
gg_unit_h029_0757 = nil
gg_unit_h01M_0236 = nil
gg_unit_h01M_0233 = nil
gg_unit_ncp3_0325 = nil
gg_unit_n00N_0152 = nil
gg_unit_n00U_0525 = nil
gg_unit_h021_0253 = nil
gg_unit_h021_0252 = nil
gg_unit_h02J_0759 = nil
gg_unit_h02J_0753 = nil
gg_unit_h009_0164 = nil
gg_unit_h02J_0272 = nil
gg_unit_h02J_0254 = nil
gg_unit_h01Q_0026 = nil
gg_unit_h02J_0161 = nil
gg_unit_h02J_0462 = nil
gg_unit_h021_0324 = nil
gg_unit_h02D_0001 = nil
gg_unit_n00S_0777 = nil
gg_unit_n00Q_0775 = nil
gg_unit_n00R_0776 = nil
gg_unit_nina_0795 = nil
gg_unit_h02J_0750 = nil
gg_unit_ncp3_0437 = nil
gg_unit_nrac_0522 = nil
gg_unit_ndog_0521 = nil
gg_unit_n00E_0787 = nil
gg_unit_h02A_0101 = nil
gg_dest_B004_12312 = nil
gg_trg_Human0_Stunning_blow = nil
gg_trg_Elf0_Mana_Strike = nil
gg_trg_Elf0_Nature_Strike = nil
PK_CV = InitHashtable()
PK_Stable = InitHashtable()
PK_LocalPlayer = nil
l__library_init = nil
-- constant
si__User = 2
-- constant
s__User_NULL = 15
s__User_handle = {}
s__User_id = __jarray(0)
s__User_next = __jarray(0)
s__User_prev = __jarray(0)
s__User_originalName = __jarray("")
s__User_isPlaying = __jarray(false)
s__User_first = 0
s__User_last = 0
s__User_Local = nil
s__User_LocalId = 0
s__User_AmountPlaying = 0
s__User_Color = {}
s__User_ENUM_GROUP = CreateGroup()
s__User_PlayingPlayer = __jarray(0)
s__User_PlayingPlayerIndex = __jarray(0)
-- constant
si__Table__dex = 3
-- constant
si__Table__handles = 4
-- constant
si__Table__agents = 5
-- constant
si__Table__reals = 6
-- constant
si__Table__booleans = 7
-- constant
si__Table__strings = 8
-- constant
si__Table__integers = 9
-- constant
si__Table__players = 10
-- constant
si__Table__widgets = 11
-- constant
si__Table__destructables = 12
-- constant
si__Table__items = 13
-- constant
si__Table__units = 14
-- constant
si__Table__abilitys = 15
-- constant
si__Table__timers = 16
-- constant
si__Table__triggers = 17
-- constant
si__Table__triggerconditions = 18
-- constant
si__Table__triggeractions = 19
-- constant
si__Table__events = 20
-- constant
si__Table__forces = 21
-- constant
si__Table__groups = 22
-- constant
si__Table__locations = 23
-- constant
si__Table__rects = 24
-- constant
si__Table__boolexprs = 25
-- constant
si__Table__sounds = 26
-- constant
si__Table__effects = 27
-- constant
si__Table__unitpools = 28
-- constant
si__Table__itempools = 29
-- constant
si__Table__quests = 30
-- constant
si__Table__questitems = 31
-- constant
si__Table__defeatconditions = 32
-- constant
si__Table__timerdialogs = 33
-- constant
si__Table__leaderboards = 34
-- constant
si__Table__multiboards = 35
-- constant
si__Table__multiboarditems = 36
-- constant
si__Table__trackables = 37
-- constant
si__Table__dialogs = 38
-- constant
si__Table__buttons = 39
-- constant
si__Table__texttags = 40
-- constant
si__Table__lightnings = 41
-- constant
si__Table__images = 42
-- constant
si__Table__ubersplats = 43
-- constant
si__Table__regions = 44
-- constant
si__Table__fogstates = 45
-- constant
si__Table__fogmodifiers = 46
-- constant
si__Table__hashtables = 47
-- constant
si__Table = 48
-- constant
si__TableArray = 49
s__TableArray_tempTable = 0
s__TableArray_tempEnd = 0
-- constant
si__UnitDex = 50
s__UnitDex_Enabled = true
s__UnitDex_LastIndex = 0
s__UnitDex_Initialized = false
s__UnitDex_Group = CreateGroup()
s__UnitDex_Unit = {}
s__UnitDex_Count = 0
s__UnitDex_List = __jarray(0)
-- constant
s__UnitDex_DETECT_LEAVE_ABILITY = FourCC("A04T")
-- constant
s__UnitDex_ALLOW_DEBUGGING = true
s__UnitDex_Counter = 0
-- constant
si__OrderType = 51
-- constant
s__OrderType_INSTANT = 1
-- constant
s__OrderType_QUEUE = 2
-- constant
s__OrderType_UNIT_TARGET = 3
-- constant
s__OrderType_POINT_TARGET = 4
-- constant
s__OrderType_UNIT_POINT_TARGET = 5
s__OrderType_Data = __jarray(0)
-- constant
si__RegisterNativeEvent__NativeEvent = 52
s__RegisterNativeEvent__NativeEvent_table = 0
-- constant
si__IntegerVector = 53
s__IntegerVector_table = __jarray(0)
s__IntegerVector_length = __jarray(0)
s__IntegerVector_Alloc___recycler = __jarray(0)
-- constant
si__ItemSplit = 54
s__ItemSplit_table = 0
-- constant
si__ItemStack = 55
s__ItemStack_table = 0
-- constant
s__ItemStack_DEFAULT_STACK_LIMIT = 25
-- constant
si__ItemVector = 56
s__ItemVector_table = __jarray(0)
s__ItemVector_length = __jarray(0)
s__ItemVector_Alloc___recycler = __jarray(0)
-- constant
si__InventoryData = 57
si__InventoryData_F = 0
si__InventoryData_I = 0
si__InventoryData_V = __jarray(0)
s__InventoryData_item = __jarray(0)
s__InventoryData_inventory = __jarray(0)
s__InventoryData_table = 0
-- constant
si__InventoryVector = 58
s__InventoryVector_parent = __jarray(0)
-- constant
si__Inventory = 59
s__Inventory_inventory = __jarray(0)
s__Inventory_vectorPos = __jarray(0)
-- constant
s__Inventory_GROUP = CreateGroup()
-- constant
s__Inventory_Handler = CreateTrigger()
s__Inventory_Unit = nil
s__Inventory_InitialCharges = 0
s__Inventory_InitialItem = nil
s__Inventory_InitialItemId = 0
-- constant
si__UnitInventory = 60
-- constant
si__Bag = 61
-- constant
s__Bag_ABILITY_ID = FourCC("A04Y")
-- constant
s__Bag_Handler = CreateTrigger()
s__Bag_Unit = nil
-- constant
s__Bag_SLOT_OFFSET = 852002
-- constant
si__FullInventory = 62
-- constant
s__FullInventory_PICKUP_RANGE = 120.
s__FullInventory_whichUnit = {}
s__FullInventory_whichItem = {}
s__FullInventory_x = __jarray(0.0)
s__FullInventory_y = __jarray(0.0)
s__FullInventory_clock = {}
-- constant
s__FullInventory_Handler = CreateTrigger()
s__FullInventory_Unit = nil
-- constant
s__FullInventory_INTERVAL = 0.1
-- constant
s__FullInventory_GROUP = CreateGroup()
s__FullInventory_cancel_enabled_p = true
s__FullInventory_dirtyTrick = __jarray(false)
s__PK_CSS_MinMax = __jarray(0)
s__TimerUtils__data = __jarray(0)
s__TimerUtils__tT = {}
st__UnitDex_Remove = nil
st__InventoryData_isItemOwned = nil
st__InventoryData_getItemVector = nil
st__InventoryData_removeItem = nil
st__UnitInventory_getFreeSlot = nil
st__UnitInventory_getItemSlot = nil
st__UnitInventory_stackItem = nil
st__UnitInventory__set_drop_enabled = nil
st__Bag_getCurrentBag = nil
st__Bag_setCurrentBag = nil
st___prototype22 = {}
f__arg_unit1 = nil
f__arg_boolean1 = false
f__arg_item1 = nil
f__arg_integer1 = 0
f__arg_this = 0
f__result_boolean = false
f__result_integer = 0
-- native UnitAlive(id) returns boolean
-- native GetUnitGoldCost(unitid) returns integer
-- native GetUnitWoodCost(unitid) returns integer
-- native GetUnitBuildTime(unitid) returns integer
-- native GetUnitCountDone(unitid) returns integer
--Generated method caller for Bag.getCurrentBag
function sc__Bag_getCurrentBag(u)
	f__arg_unit1 = u
	TriggerEvaluate(st__Bag_getCurrentBag)
	return f__result_integer
end

--Generated method caller for Bag.setCurrentBag
function sc__Bag_setCurrentBag(u, whichBag)
	f__arg_unit1 = u
	f__arg_integer1 = whichBag
	TriggerEvaluate(st__Bag_setCurrentBag)
	return f__result_boolean
end

--Generated method caller for UnitInventory.getFreeSlot
function sc__UnitInventory_getFreeSlot(u)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == nil then
			return i
		end
		i = i + 1
	end
	return -1
end

--Generated method caller for UnitInventory.getItemSlot
function sc__UnitInventory_getItemSlot(u, it)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == it then
			return i
		end
		i = i + 1
	end
	return -1
end

--Generated method caller for UnitInventory.stackItem
function sc__UnitInventory_stackItem(u, it)
	f__arg_unit1 = u
	f__arg_item1 = it
	TriggerEvaluate(st__UnitInventory_stackItem)
	return f__result_boolean
end

--Generated method caller for UnitInventory._set_drop_enabled
function sc__UnitInventory__set_drop_enabled(flag)
	Inventory__drop_enabled_p = flag
end

--Generated method caller for InventoryData.isItemOwned
function sc__InventoryData_isItemOwned(it)
	f__arg_item1 = it
	TriggerEvaluate(st__InventoryData_isItemOwned)
	return f__result_boolean
end

--Generated method caller for InventoryData.getItemVector
function sc__InventoryData_getItemVector(it)
	f__arg_item1 = it
	TriggerEvaluate(st__InventoryData_getItemVector)
	return f__result_integer
end

--Generated method caller for InventoryData.removeItem
function sc__InventoryData_removeItem(this, it)
	f__arg_this = this
	f__arg_item1 = it
	TriggerEvaluate(st__InventoryData_removeItem)
	return f__result_boolean
end

--Generated allocator of InventoryData
function s__InventoryData__allocate()
	local this = si__InventoryData_F
	if this ~= 0 then
		si__InventoryData_F = si__InventoryData_V[this]
	else
		si__InventoryData_I = si__InventoryData_I + 1
		this = si__InventoryData_I
	end
	if this > 8190 then
		return 0
	end
	si__InventoryData_V[this] = -1
	return this
end

--Generated destructor of InventoryData
function s__InventoryData_deallocate(this)
	if this == nil then
		return
	elseif si__InventoryData_V[this] ~= -1 then
		return
	end
	si__InventoryData_V[this] = si__InventoryData_F
	si__InventoryData_F = this
end

--Generated method caller for UnitDex.Remove
function sc__UnitDex_Remove(u, runEvents)
	f__arg_unit1 = u
	f__arg_boolean1 = runEvents
	TriggerEvaluate(st__UnitDex_Remove)
	return f__result_boolean
end

function sc___prototype22_execute(i)
	TriggerExecute(st___prototype22[i])
end

function sc___prototype22_evaluate(i)
	TriggerEvaluate(st___prototype22[i])
end

--library AAAAxPKFuncList:
function PK_DistanceBetween(x1, y1, x2, y2)
	local x = x1 - x2
	local y = y1 - y2
	return SquareRoot((x * x) + (y * y))
end

--library AAAAxPKFuncList ends
--library AAAYDWEGetForceOfPlayerNull:
function YDWEGetForceOfPlayerNull(whichPlayer)
	local f = CreateForce()
	ForceAddPlayer(f, whichPlayer)
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

--library AAAYDWEGetForceOfPlayerNull ends
--library AAAYDWEGetInventoryIndexOfItemTypeBJNull:
function YDWEGetInventoryIndexOfItemTypeBJNull(whichUnit, itemId)
	local index = 0
	if itemId ~= 0 then
		while true do
			if GetItemTypeId(UnitItemInSlot(whichUnit, index)) == itemId then
				return index + 1
			end
			index = index + 1
			if index >= bj_MAX_INVENTORY then break end
		end
	end
	return 0
end

--library AAAYDWEGetInventoryIndexOfItemTypeBJNull ends
--library AAAYDWEGetItemOfTypeFromUnitBJNull:
function YDWEGetItemOfTypeFromUnitBJNull(whichUnit, itemId)
	local index = 0
	while true do
		yd_NullTempItem = UnitItemInSlot(whichUnit, index)
		if GetItemTypeId(yd_NullTempItem) == itemId then
			return yd_NullTempItem
		end
		index = index + 1
		if index >= bj_MAX_INVENTORY then break end
	end
	return nil
end

--library AAAYDWEGetItemOfTypeFromUnitBJNull ends
--library AAAYDWEGetPlayersAlliesNull:
function YDWEGetPlayersAlliesNull(whichPlayer)
	local f = CreateForce()
	ForceEnumAllies(f, whichPlayer, nil)
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

--library AAAYDWEGetPlayersAlliesNull ends
--library AAAYDWEGetPlayersByMapControlNull:
function YDWEGetPlayersByMapControlNull(whichControl)
	local f = CreateForce()
	local playerIndex = 0
	local indexPlayer = nil
	playerIndex = 0
	while true do
		indexPlayer = Player(playerIndex)
		if GetPlayerController(indexPlayer) == whichControl then
			ForceAddPlayer(f, indexPlayer)
		end
		playerIndex = playerIndex + 1
		if playerIndex == bj_MAX_PLAYER_SLOTS then break end
	end
	indexPlayer = nil
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

--library AAAYDWEGetPlayersByMapControlNull ends
--library AAAYDWEGetPlayersMatchingNull:
function YDWEGetPlayersMatchingNull(filter)
	local f = CreateForce()
	ForceEnumPlayers(f, filter)
	DestroyBoolExpr(filter)
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

--library AAAYDWEGetPlayersMatchingNull ends
--library AAAYDWEGetUnitsInRangeOfLocMatchingNull:
function YDWEGetUnitsInRangeOfLocMatchingNull(radius, whichLocation, filter)
	local g = CreateGroup()
	GroupEnumUnitsInRangeOfLoc(g, whichLocation, radius, filter)
	DestroyBoolExpr(filter)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

--library AAAYDWEGetUnitsInRangeOfLocMatchingNull ends
--library AAAYDWEGetUnitsInRectMatchingNull:
function YDWEGetUnitsInRectMatchingNull(r, filter)
	local g = CreateGroup()
	GroupEnumUnitsInRect(g, r, filter)
	DestroyBoolExpr(filter)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

--library AAAYDWEGetUnitsInRectMatchingNull ends
--library AAAYDWEGetUnitsOfPlayerMatchingNull:
function YDWEGetUnitsOfPlayerMatchingNull(whichPlayer, filter)
	local g = CreateGroup()
	GroupEnumUnitsOfPlayer(g, whichPlayer, filter)
	DestroyBoolExpr(filter)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

--library AAAYDWEGetUnitsOfPlayerMatchingNull ends
--library AAAYDWEGetUnitsSelectedAllNull:
function YDWEGetUnitsSelectedAllNull(whichPlayer)
	local g = CreateGroup()
	SyncSelections()
	GroupEnumUnitsSelected(g, whichPlayer, nil)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

--library AAAYDWEGetUnitsSelectedAllNull ends
--library AAAYDWEMultiboardSetItemStyleBJNull:
function YDWEMultiboardSetItemStyleBJNull(mb, col, row, showValue, showIcon)
	local curRow = 0
	local curCol = 0
	local numRows = MultiboardGetRowCount(mb)
	local numCols = MultiboardGetColumnCount(mb)
	local mbitem = nil
	-- Loop over rows, using 1-based index
	while true do
		curRow = curRow + 1
		if curRow > numRows then break end
		-- Apply setting to the requested row, or all rows (if row is 0)
		if (row == 0) or (row == curRow) then
			-- Loop over columns, using 1-based index
			curCol = 0
			while true do
				curCol = curCol + 1
				if curCol > numCols then break end
				-- Apply setting to the requested column, or all columns (if col is 0)
				if (col == 0) or (col == curCol) then
					mbitem = MultiboardGetItem(mb, curRow - 1, curCol - 1)
					MultiboardSetItemStyle(mbitem, showValue, showIcon)
					MultiboardReleaseItem(mbitem)
				end
			end
		end
	end
	mbitem = nil
end

--library AAAYDWEMultiboardSetItemStyleBJNull ends
--library AAAYDWEMultiboardSetItemValueBJNull:
function YDWEMultiboardSetItemValueBJNull(mb, col, row, val)
	local curRow = 0
	local curCol = 0
	local numRows = MultiboardGetRowCount(mb)
	local numCols = MultiboardGetColumnCount(mb)
	local mbitem = nil
	-- Loop over rows, using 1-based index
	while true do
		curRow = curRow + 1
		if curRow > numRows then break end
		-- Apply setting to the requested row, or all rows (if row is 0)
		if (row == 0) or (row == curRow) then
			-- Loop over columns, using 1-based index
			curCol = 0
			while true do
				curCol = curCol + 1
				if curCol > numCols then break end
				-- Apply setting to the requested column, or all columns (if col is 0)
				if (col == 0) or (col == curCol) then
					mbitem = MultiboardGetItem(mb, curRow - 1, curCol - 1)
					MultiboardSetItemValue(mbitem, val)
					MultiboardReleaseItem(mbitem)
				end
			end
		end
	end
	mbitem = nil
end

--library AAAYDWEMultiboardSetItemValueBJNull ends
--library AAAYDWEMultiboardSetItemWidthBJNull:
function YDWEMultiboardSetItemWidthBJNull(mb, col, row, width)
	local curRow = 0
	local curCol = 0
	local numRows = MultiboardGetRowCount(mb)
	local numCols = MultiboardGetColumnCount(mb)
	local mbitem = nil
	-- Loop over rows, using 1-based index
	while true do
		curRow = curRow + 1
		if curRow > numRows then break end
		-- Apply setting to the requested row, or all rows (if row is 0)
		if (row == 0) or (row == curRow) then
			-- Loop over columns, using 1-based index
			curCol = 0
			while true do
				curCol = curCol + 1
				if curCol > numCols then break end
				-- Apply setting to the requested column, or all columns (if col is 0)
				if (col == 0) or (col == curCol) then
					mbitem = MultiboardGetItem(mb, curRow - 1, curCol - 1)
					MultiboardSetItemWidth(mbitem, width / 100.0)
					MultiboardReleaseItem(mbitem)
				end
			end
		end
	end
	mbitem = nil
end

--library AAAYDWEMultiboardSetItemWidthBJNull ends
--library AAAYDWETriggerRegisterEnterRectSimpleNull:
function YDWETriggerRegisterEnterRectSimpleNull(trig, r)
	local rHid = GetHandleId(r)
	yd_NullTempRegion = LoadRegionHandle(PK_Stable, rHid, 1)
	if yd_NullTempRegion == nil then
		yd_NullTempRegion = CreateRegion()
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) - 32, GetRectMaxY(r) - 32)
		RegionAddRect(yd_NullTempRegion, r)
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) + 32, GetRectMaxY(r) + 32)
		SaveRegionHandle(PK_Stable, rHid, 1, yd_NullTempRegion)
	end
	return TriggerRegisterEnterRegion(trig, yd_NullTempRegion, nil)
end

--library AAAYDWETriggerRegisterEnterRectSimpleNull ends
--library AAAYDWETriggerRegisterLeaveRectSimpleNull:
function YDWETriggerRegisterLeaveRectSimpleNull(trig, r)
	local rHid = GetHandleId(r)
	yd_NullTempRegion = LoadRegionHandle(PK_Stable, rHid, 1)
	if yd_NullTempRegion == nil then
		yd_NullTempRegion = CreateRegion()
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) - 32, GetRectMaxY(r) - 32)
		RegionAddRect(yd_NullTempRegion, r)
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) + 32, GetRectMaxY(r) + 32)
		SaveRegionHandle(PK_Stable, rHid, 1, yd_NullTempRegion)
	end
	return TriggerRegisterLeaveRegion(trig, yd_NullTempRegion, nil)
end

--library AAAYDWETriggerRegisterLeaveRectSimpleNull ends
--library AAxPKCSS:
function PK_CSS_SetBonus(u, mode, amount, bonusType)
	local specifyMaxBonusMult = s__PK_CSS_MinMax[(bonusType * 4) + 2]
	local difference = 30 - specifyMaxBonusMult
	local i = specifyMaxBonusMult - 1
	local max = 0
	local min = 0
	local minBase = 0
	local maxState = 0.0
	local uHid = GetHandleId(u)
	local own = LoadInteger(PK_CV, uHid, 32 + bonusType)
	local currentAbility = 0
	local lessThanZero = false
	--prints("own " + I2S(own) + " amount " + I2S(amount), 10)
	-- Если юнита не существует
	PK_CSS_LastSetWasSuccessful = false
	if u == nil then
		return
	end
	-- Если значение 0 и при этом режим не "установить" то ничего не делать
	if (amount == 0) and (mode ~= 0) then
		return
	end
	-- Не существующий вид бонуса
	if (bonusType < 0) or (bonusType > 10) then
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, ("|cffff0000[CSS Error]|r Invalid bonus type (" .. I2S(bonusType)) .. ")")
		return
	end
	--
	if mode == 1 then
		amount = amount + own
	elseif mode == 2 then
		amount = -amount + own
	end
	-- Установка мин и макс значений конкретных статов
	--print("бонус тип " + I2S(bonusType))
	minBase = s__PK_CSS_MinMax[(bonusType * 4) + 0]
	min = -minBase
	max = s__PK_CSS_MinMax[(bonusType * 4) + 1] - 1
	--print("Min " + I2S(min))
	--print("Max " + I2S(max))
	-- Если значение больше или меньше чем текущий предел (множитель)
	if amount > max then
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((((((("|cffff0000[CSS Error]|r [Amount + Own > Max] Unit: " .. GetUnitName(u)) .. " Amount: ") .. I2S(amount)) .. " Own: ") .. I2S(own)) .. " Max: ") .. I2S(max)) .. " BonusType: ") .. I2S(bonusType))
		return
	elseif amount < min then
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((((((("|cffff0000[CSS Error]|r [Amount + Own < Min] Unit: " .. GetUnitName(u)) .. " Amount: ") .. I2S(amount)) .. " Own: ") .. I2S(own)) .. " Min: ") .. I2S(min)) .. " BonusType: ") .. I2S(bonusType))
		return
	end
	-- Проверка здоровья и маны чтобы не упали до 0 или ниже
	if bonusType == 8 then
		maxState = GetUnitState(u, UNIT_STATE_MAX_LIFE)
		if (maxState > 0) and ((amount + maxState) <= 0) then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((("|cffff0000[CSS Error]|r [Amount + Max Hp <= 0] " .. GetUnitName(u)) .. " Max Hp: ") .. R2S(maxState)) .. " Amount: ") .. R2S(amount))
			return
		end
	end
	if bonusType == 9 then
		maxState = GetUnitState(u, UNIT_STATE_MAX_MANA)
		if (maxState > 0) and ((amount + maxState) <= 0) then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((("|cffff0000[CSS Error]|r [Amount + Max Mp <= 0] " .. GetUnitName(u)) .. " Max Mp: ") .. R2S(maxState)) .. " Amount: ") .. R2S(amount))
			return
		end
	end
	-- Если итоговое значение юнита = 0 то просто удаляем запись из хеш-таблицы
	if amount == 0 then
		RemoveSavedInteger(PK_CV, uHid, 32 + bonusType)
	else
		SaveInteger(PK_CV, uHid, 32 + bonusType, amount)
	end
	lessThanZero = false
	-- Если значение меньше 0 то добавляем способность с отрицательным бонусом (последняя в списке)
	if amount < 0 then
		i = s__PK_CSS_MinMax[(bonusType * 4) + 3]
		amount = minBase + amount
		lessThanZero = true
	end
	--print("i перед циклом " + I2S(i))
	--print("amount " + I2S(amount))
	-- Добавляем и удаляем нужные для конкретного значения способности циклом
	while true do
		currentAbility = PK_CSS_AbilitiesList[(i + bonusType) + (bonusType * 30)]
		if amount >= PK_CSS_Power[i] then
			UnitAddAbility(u, currentAbility)
			UnitMakeAbilityPermanent(u, true, currentAbility)
			--print("Add: " + GetObjectName(currentAbility))
			amount = amount - PK_CSS_Power[i]
		else
			UnitRemoveAbility(u, currentAbility)
			--print("Remove: " + GetObjectName(currentAbility))
		end
		i = i - 1
		if i < 0 then break end
	end
	--
	currentAbility = PK_CSS_AbilitiesList[((30 * (bonusType + 1)) + bonusType) - difference]
	--print("ищу абилку отнятия в массиве " + I2S(((_PK_CSS_MaxBonusMult * (bonusType + 1)) + bonusType) - difference))
	--print("абилка отнятия " + GetObjectName(currentAbility))
	if lessThanZero then
		UnitAddAbility(u, currentAbility)
		UnitMakeAbilityPermanent(u, true, currentAbility)
		--print("Add: " + GetObjectName(currentAbility))
	else
		UnitRemoveAbility(u, currentAbility)
		--print("Remove: " + GetObjectName(currentAbility))
	end
	PK_CSS_LastSetWasSuccessful = true
end

function PK_CSS_ClearBonus(u, bonusType, removeAbilities)
	if u == nil then
		return
	end
	if (bonusType > 10) or (bonusType < 0) then
		return
	end
	if removeAbilities then
		PK_CSS_SetBonus(u, 0, 0, bonusType)
	else
		RemoveSavedInteger(PK_CV, GetHandleId(u), 32 + bonusType)
	end
end

function PK_CSS_ClearAll(u, removeAbilities)
	local i = 0
	while true do
		if i > 10 then break end
		PK_CSS_ClearBonus(u, i, removeAbilities)
		i = i + 1
	end
end

function PK_CSS_GetBonus(u, bonusType)
	if (bonusType > 10) or (bonusType < 0) then
		return 0
	end
	return LoadInteger(PK_CV, GetHandleId(u), 32 + bonusType)
end

function PK_CSS_GetBonusLimit(bonusType, limit)
	if (bonusType > 10) or (bonusType < 0) then
		return 0
	end
	if limit == 0 then
		return s__PK_CSS_MinMax[(bonusType * 4) + limit]
	else
		return s__PK_CSS_MinMax[(bonusType * 4) + limit] - 1
	end
end

--library AAxPKCSS ends
--library AAxPKDamageEngine:
--/////////////////////////////////////////
function PK_DE_SetEventDamage(dmg)
	PKG_DE_DamageEventAmount = dmg
end

function PK_DE_SetEventDamageType(dmgType)
	PKG_DE_StringHash = dmgType
	PKG_DE_NextDamageType = StringHash(PKG_DE_StringHash)
end

function PK_DE_DamageTarget(source, target, dmg, dmgType, aType, wType, antiRecursion)
	local damageType = nil
	local savedStringHash = ""
	local savedDamage = 0.0
	if PKG_DE_AntiRecursion then
		return
	end
	-- Сохраняем значения первого эвента.
	-- Это нужно чтобы после того как новый урон дойдет до конца, восстановить все данные старого урона и корректно завершить их расчеты
	savedStringHash = PKG_DE_StringHash
	savedDamage = PKG_DE_DamageEventAmount
	--print("какой тип сохранил " + savedStringHash)
	--
	PKG_DE_StringHash = dmgType
	PKG_DE_NextDamageType = StringHash(PKG_DE_StringHash)
	if aType == ATTACK_TYPE_NORMAL then
		damageType = DAMAGE_TYPE_MAGIC
	else
		damageType = DAMAGE_TYPE_NORMAL
	end
	-- Запрещаем рекурсию, больше урон не нанесется пока событие нового урона не дойдет до конца
	PKG_DE_AntiRecursion = antiRecursion
	UnitDamageTarget(source, target, dmg, false, false, aType, damageType, wType)
	-- Восстанавливаем значения первого эвента
	PKG_DE_StringHash = savedStringHash
	PKG_DE_NextDamageType = StringHash(PKG_DE_StringHash)
	--print("какой тип восстановил " + savedStringHash)
	PKG_DE_DamageEventAmount = savedDamage
	damageType = nil
end

--/////////////////////////////////////////
function ClearUnitIndex()
	if GetUnitUserData(PKG_DE_UDexUnits[PKG_DE_UDex]) == 0 then
		PKG_DE_UnitIndexLock[PKG_DE_UDex] = PKG_DE_UnitIndexLock[PKG_DE_UDex] - 1
		if PKG_DE_UnitIndexLock[PKG_DE_UDex] == 0 then
			PKG_DE_UDexNext[PKG_DE_UDexPrev[PKG_DE_UDex]] = PKG_DE_UDexNext[PKG_DE_UDex]
			PKG_DE_UDexPrev[PKG_DE_UDexNext[PKG_DE_UDex]] = PKG_DE_UDexPrev[PKG_DE_UDex]
			PKG_DE_UDexPrev[PKG_DE_UDex] = 0
			PKG_DE_UnitIndexEvent = 0.00
			PKG_DE_UnitIndexEvent = 2.00
			PKG_DE_UnitIndexEvent = 0.00
			PKG_DE_UDexUnits[PKG_DE_UDex] = nil
			PKG_DE_UDexNext[PKG_DE_UDex] = PKG_DE_UDexRecycle
			PKG_DE_UDexRecycle = PKG_DE_UDex
		end
	end
end

function IndexUnit()
	local pdex = PKG_DE_UDex
	local ndex = 0
	-- -
	-- You can customize the following block - if conditions are false the (Matching unit) won't be indexed.
	-- -
	if (PKG_DE_UnitIndexerEnabled == true) and (GetUnitUserData(GetFilterUnit()) == 0) then
		PKG_DE_UDexWasted = PKG_DE_UDexWasted + 1
		if PKG_DE_UDexWasted == 32 then
			PKG_DE_UDexWasted = 0
			PKG_DE_UDex = PKG_DE_UDexNext[0]
			while true do
				if PKG_DE_UDex == 0 then break end
				ndex = PKG_DE_UDexNext[PKG_DE_UDex]
				ClearUnitIndex()
				PKG_DE_UDex = ndex
			end
		end
		if PKG_DE_UDexRecycle == 0 then
			PKG_DE_UDex = PKG_DE_UDexGen + 1
			PKG_DE_UDexGen = PKG_DE_UDex
		else
			PKG_DE_UDex = PKG_DE_UDexRecycle
			PKG_DE_UDexRecycle = PKG_DE_UDexNext[PKG_DE_UDex]
		end
		PKG_DE_UDexUnits[PKG_DE_UDex] = GetFilterUnit()
		SetUnitUserData(PKG_DE_UDexUnits[PKG_DE_UDex], PKG_DE_UDex)
		PKG_DE_UDexPrev[PKG_DE_UDexNext[0]] = PKG_DE_UDex
		PKG_DE_UDexNext[PKG_DE_UDex] = PKG_DE_UDexNext[0]
		PKG_DE_UDexNext[0] = PKG_DE_UDex
		PKG_DE_UnitIndexLock[PKG_DE_UDex] = 1
		PKG_DE_UnitIndexEvent = 0.00
		PKG_DE_UnitIndexEvent = 1.00
		PKG_DE_UnitIndexEvent = 0.00
		PKG_DE_UDex = pdex
	end
	return false
end

-- Config
--===========================================================================
-- Damage Engine
--===========================================================================
-- Damage Engine lets you detect, amplify, block or nullify damage. It even
-- lets you detect if the damage was physical or from a spell. Just reference
-- DamageEventAmount/Source/Target or the boolean IsDamageSpell, to get the
-- necessary damage event data.
--
-- - Detect damage: use the event "DamageEvent Equal to 1.00"
-- - To change damage before it's dealt: use the event "DamageModifierEvent Equal to 1.00"
-- - Detect damage after it was applied, use the event "AfterDamageEvent Equal to 1.00"
-- - Detect spell damage: use the condition "IsDamageSpell Equal to True"
-- - Detect zero-damage: use the event "DamageEvent Equal to 2.00" (an AfterDamageEvent will not fire for this)
--
-- You can specify the DamageEventType before dealing triggered damage. To prevent an already-improbable error, I recommend running the trigger "ClearDamageEvent (Checking Conditions)" after dealing triggered damage from within a damage event:
-- - Set NextDamageType = DamageTypeWhatever
-- - Unit - Cause...
-- - Trigger - Run ClearDamageEvent (Checking Conditions)
--
-- You can modify the DamageEventAmount and the DamageEventType from a "DamageModifierEvent Equal to 1.00" trigger.
-- - If the amount is modified to negative, it will count as a heal.
-- - If the amount is set to 0, no damage will be dealt.
--
-- If you need to reference the original in-game damage, use the variable "DamageEventPrevAmt".
-- 
--===========================================================================
-- Programming note about "integer i" and "PKG_DE_DmgEvRecursionN": integer i
-- ranges from -1 upwards. "PKG_DE_DmgEvRecursionN" ranges from 0 upwards.
-- "integer i" is always 1 less than "PKG_DE_DmgEvRecursionN"
-- 
function DmgEvResetVars()
	local i = PKG_DE_DmgEvRecursionN - 2
	PKG_DE_DmgEvRecursionN = i + 1
	if i >= 0 then
		PKG_DE_DamageEventPrevAmt = PKG_DE_LastDmgPrevAmount[i]
		PKG_DE_DamageEventAmount = PKG_DE_LastDmgValue[i]
		PKG_DE_DamageEventSource = PKG_DE_LastDmgSource[i]
		PKG_DE_DamageEventTarget = PKG_DE_LastDmgTarget[i]
		PKG_DE_IsDamageSpell = PKG_DE_LastDmgWasSpell[i]
		PKG_DE_DamageEventType = PKG_DE_LastDmgPrevType[i]
	end
end

function CheckDamagedLifeEvent(clear)
	if clear then
		PKG_DE_NextDamageOverride = false
		PKG_DE_NextDamageType = 0
		PKG_DE_StringHash = nil
	end
	if PKG_DE_DmgEvTrig ~= nil then
		DestroyTrigger(PKG_DE_DmgEvTrig)
		PKG_DE_DmgEvTrig = nil
		if PKG_DE_IsDamageSpell then
			SetWidgetLife(PKG_DE_DamageEventTarget, RMaxBJ(PKG_DE_LastDamageHP, 0.41))
			if PKG_DE_LastDamageHP <= 0.405 then
				if PKG_DE_DamageEventType < 0 then
					SetUnitExploded(PKG_DE_DamageEventTarget, true)
				end
				--Kill the unit
				DisableTrigger(PKG_DE_DamageEventTrigger)
				UnitDamageTarget(PKG_DE_DamageEventSource, PKG_DE_DamageEventTarget, -999, false, false, nil, DAMAGE_TYPE_UNIVERSAL, nil)
				EnableTrigger(PKG_DE_DamageEventTrigger)
			end
		elseif GetUnitAbilityLevel(PKG_DE_DamageEventTarget, PKG_DE_DamageBlockingAbility) > 0 then
			UnitRemoveAbility(PKG_DE_DamageEventTarget, PKG_DE_DamageBlockingAbility)
			SetWidgetLife(PKG_DE_DamageEventTarget, PKG_DE_LastDamageHP)
		end
		if (PKG_DE_DamageEventAmount ~= 0.00) and not PKG_DE_HideDamageFrom[GetUnitUserData(PKG_DE_DamageEventSource)] then
			PKG_DE_AfterDamageEvent = 0.00
			PKG_DE_AfterDamageEvent = 1.00
			PKG_DE_AfterDamageEvent = 0.00
		end
		DmgEvResetVars()
	end
end

function DmgEvOnAOEEnd()
	if PKG_DE_DamageEventAOE > 1 then
		PKG_DE_AOEDamageEvent = 0.00
		PKG_DE_AOEDamageEvent = 1.00
		PKG_DE_AOEDamageEvent = 0.00
		PKG_DE_DamageEventAOE = 1
	end
	PKG_DE_DamageEventLevel = 1
	PKG_DE_EnhancedDamageTarget = nil
	GroupClear(PKG_DE_DamageEventAOEGroup)
end

function DmgEvOnExpire()
	PKG_DE_DmgEvStarted = false
	CheckDamagedLifeEvent(true)
	--Reset things so they don't perpetuate for AoE/Level target detection
	DmgEvOnAOEEnd()
	PKG_DE_DamageEventTarget = nil
	PKG_DE_DamageEventSource = nil
end

function PreCheckDamagedLifeEvent()
	CheckDamagedLifeEvent(true)
	return false
end

function OnUnitDamage()
	local override = PKG_DE_DamageEventOverride
	local i = 0
	local e = PKG_DE_DamageEventLevel
	local a = PKG_DE_DamageEventAOE
	local s = ""
	local prevAmount = 0.0
	local life = 0.0
	local prevLife = 0.0
	local u = nil
	local f = nil
	CheckDamagedLifeEvent(false)
	i = PKG_DE_DmgEvRecursionN - 1
	if i < 0 then
		--Added 25 July 2017 to detect AOE damage or multiple single-target damage
		u = PKG_DE_DamageEventTarget
		f = PKG_DE_DamageEventSource
	elseif i < 16 then
		PKG_DE_LastDmgPrevAmount[i] = PKG_DE_DamageEventPrevAmt
		PKG_DE_LastDmgValue[i] = PKG_DE_DamageEventAmount
		PKG_DE_LastDmgSource[i] = PKG_DE_DamageEventSource
		PKG_DE_LastDmgTarget[i] = PKG_DE_DamageEventTarget
		PKG_DE_LastDmgWasSpell[i] = PKG_DE_IsDamageSpell
		PKG_DE_LastDmgPrevType[i] = PKG_DE_DamageEventType
	else
		s = "WARNING: Recursion error when dealing damage! Make sure when you deal damage from within a DamageEvent trigger, do it like this:\n\n"
		s = s .. "Trigger - Turn off (This Trigger)\n"
		s = s .. "Unit - Cause...\n"
		s = s .. "Trigger - Turn on (This Trigger)"
		--Delete the next couple of lines to disable the in-game recursion crash warnings
		ClearTextMessages()
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0.00, 0.00, 999.00, s)
		return false
	end
	PKG_DE_DmgEvRecursionN = i + 2
	prevAmount = GetEventDamage()
	PKG_DE_DamageEventTarget = GetTriggerUnit()
	PKG_DE_DamageEventSource = GetEventDamageSource()
	PKG_DE_DamageEventAmount = prevAmount
	PKG_DE_DamageEventType = PKG_DE_NextDamageType
	PKG_DE_NextDamageType = 0
	PKG_DE_DamageEventOverride = PKG_DE_NextDamageOverride
	PKG_DE_NextDamageOverride = false
	if i < 0 then
		--Added 25 July 2017 to detect AOE damage or multiple single-target damage
		if PKG_DE_DamageEventType == 0 then
			if f == PKG_DE_DamageEventSource then
				--Source has damaged more than once
				if IsUnitInGroup(PKG_DE_DamageEventTarget, PKG_DE_DamageEventAOEGroup) then
					--Added 5 August 2017 to improve tracking of enhanced damage against, say, Pulverize
					PKG_DE_DamageEventLevel = PKG_DE_DamageEventLevel + 1
					PKG_DE_EnhancedDamageTarget = PKG_DE_DamageEventTarget
				else
					--Multiple targets hit by this source - flag as AOE
					PKG_DE_DamageEventAOE = PKG_DE_DamageEventAOE + 1
				end
			else
				--New damage source - unflag everything
				u = PKG_DE_DamageEventSource
				PKG_DE_DamageEventSource = f
				DmgEvOnAOEEnd()
				PKG_DE_DamageEventSource = u
			end
			GroupAddUnit(PKG_DE_DamageEventAOEGroup, PKG_DE_DamageEventTarget)
		end
		if not PKG_DE_DmgEvStarted then
			PKG_DE_DmgEvStarted = true
			TimerStart(PKG_DE_DmgEvTimer, 0.00, false, DmgEvOnExpire)
		end
	end
	if prevAmount == 0.00 then
		if not PKG_DE_HideDamageFrom[GetUnitUserData(PKG_DE_DamageEventSource)] then
			PKG_DE_DamageEventPrevAmt = 0.00
			PKG_DE_DamageEvent = 0.00
			PKG_DE_DamageEvent = 2.00
			PKG_DE_DamageEvent = 0.00
		end
		DmgEvResetVars()
	else
		u = PKG_DE_DamageEventTarget
		PKG_DE_IsDamageSpell = prevAmount < 0.00
		if PKG_DE_IsDamageSpell then
			prevAmount = -PKG_DE_DamageEventAmount
			life = 1.00
			if IsUnitType(u, UNIT_TYPE_ETHEREAL) and not IsUnitType(u, UNIT_TYPE_HERO) then
				life = life * PKG_DE_DAMAGE_FACTOR_ETHEREAL
			end
			if GetUnitAbilityLevel(u, FourCC("Aegr")) > 0 then
				life = life * PKG_DE_DAMAGE_FACTOR_ELUNES
			end
			if (PKG_DE_DmgEvBracers ~= 0) and IsUnitType(u, UNIT_TYPE_HERO) then
				--Inline of UnitHasItemOfTypeBJ without the potential handle ID leak.
				i = 6
				while true do
					i = i - 1
					if GetItemTypeId(UnitItemInSlot(u, i)) == PKG_DE_DmgEvBracers then
						life = life * PKG_DE_DAMAGE_FACTOR_BRACERS
						if true then break end
					end
					if i == 0 then break end
				end
			end
			PKG_DE_DamageEventAmount = prevAmount * life
		end
		PKG_DE_DamageEventPrevAmt = prevAmount
		PKG_DE_DamageModifierEvent = 0.00
		if not PKG_DE_DamageEventOverride then
			PKG_DE_DamageModifierEvent = 1.00
			if not PKG_DE_DamageEventOverride then
				PKG_DE_DamageModifierEvent = 2.00
				PKG_DE_DamageModifierEvent = 3.00
			end
		end
		PKG_DE_DamageEventOverride = override
		if PKG_DE_DamageEventAmount > 0.00 then
			PKG_DE_DamageModifierEvent = 4.00
		end
		PKG_DE_DamageModifierEvent = 0.00
		if not PKG_DE_HideDamageFrom[GetUnitUserData(PKG_DE_DamageEventSource)] then
			PKG_DE_DamageEvent = 0.00
			PKG_DE_DamageEvent = 1.00
			PKG_DE_DamageEvent = 0.00
		end
		CheckDamagedLifeEvent(true)
		--All events have run and the damage amount is finalized.
		life = GetWidgetLife(u)
		PKG_DE_DmgEvTrig = CreateTrigger()
		TriggerAddCondition(PKG_DE_DmgEvTrig, Filter(PreCheckDamagedLifeEvent))
		if not PKG_DE_IsDamageSpell then
			if PKG_DE_DamageEventAmount ~= prevAmount then
				life = (life + prevAmount) - PKG_DE_DamageEventAmount
				if GetUnitState(u, UNIT_STATE_MAX_LIFE) < life then
					PKG_DE_LastDamageHP = life - prevAmount
					UnitAddAbility(u, PKG_DE_DamageBlockingAbility)
				end
				SetWidgetLife(u, RMaxBJ(life, 0.42))
			end
			TriggerRegisterUnitStateEvent(PKG_DE_DmgEvTrig, u, UNIT_STATE_LIFE, LESS_THAN, RMaxBJ(0.41, life - (prevAmount / 2.00)))
		else
			PKG_DE_LastDamageHP = GetUnitState(u, UNIT_STATE_MAX_LIFE)
			prevLife = life
			if (life + (prevAmount * 0.75)) > PKG_DE_LastDamageHP then
				life = RMaxBJ(PKG_DE_LastDamageHP - (prevAmount / 2.00), 1.00)
				SetWidgetLife(u, life)
				life = (life + PKG_DE_LastDamageHP) / 2.00
			else
				life = life + (prevAmount * 0.50)
			end
			PKG_DE_LastDamageHP = prevLife - (prevAmount - (prevAmount - PKG_DE_DamageEventAmount))
			TriggerRegisterUnitStateEvent(PKG_DE_DmgEvTrig, u, UNIT_STATE_LIFE, GREATER_THAN, life)
		end
	end
	u = nil
	f = nil
	return false
end

function CreateDmgEvTrg()
	PKG_DE_DamageEventTrigger = CreateTrigger()
	TriggerAddCondition(PKG_DE_DamageEventTrigger, Filter(OnUnitDamage))
end

function SetupDmgEv()
	local i = PKG_DE_UDex
	local u = nil
	if PKG_DE_UnitIndexEvent == 1.00 then
		u = PKG_DE_UDexUnits[i]
		if GetUnitAbilityLevel(u, FourCC("Aloc")) == 0 then
			PKG_DE_UnitDamageRegistered[i] = true
			TriggerRegisterUnitEvent(PKG_DE_DamageEventTrigger, u, EVENT_UNIT_DAMAGED)
			UnitAddAbility(u, PKG_DE_SpellDamageAbility)
			UnitMakeAbilityPermanent(u, true, PKG_DE_SpellDamageAbility)
		end
		u = nil
	else
		PKG_DE_HideDamageFrom[i] = false
		if PKG_DE_UnitDamageRegistered[i] then
			PKG_DE_UnitDamageRegistered[i] = false
			PKG_DE_DamageEventsWasted = PKG_DE_DamageEventsWasted + 1
			if PKG_DE_DamageEventsWasted == 32 then
				PKG_DE_DamageEventsWasted = 0
				--Rebuild the mass EVENT_UNIT_DAMAGED trigger:
				DestroyTrigger(PKG_DE_DamageEventTrigger)
				CreateDmgEvTrg()
				i = PKG_DE_UDexNext[0]
				while true do
					if i == 0 then break end
					if PKG_DE_UnitDamageRegistered[i] then
						TriggerRegisterUnitEvent(PKG_DE_DamageEventTrigger, PKG_DE_UDexUnits[i], EVENT_UNIT_DAMAGED)
					end
					i = PKG_DE_UDexNext[i]
				end
			end
		end
	end
	return false
end

--//////////////////////
function PK_DamageEventTrigActions()
	local i = 0
	while true do
		if i >= AAxPKDamageEngine___DamageEventNumber then break end
		if ((AAxPKDamageEngine___DamageEventQueue[i] ~= nil) and IsTriggerEnabled(AAxPKDamageEngine___DamageEventQueue[i])) and TriggerEvaluate(AAxPKDamageEngine___DamageEventQueue[i]) then
			TriggerExecute(AAxPKDamageEngine___DamageEventQueue[i])
		end
		i = i + 1
	end
	PKG_DE_AntiRecursion = false
end

function PK_AfterDamageEventTrigActions()
	local i = 0
	while true do
		if i >= AAxPKDamageEngine___AfterDamageEventNumber then break end
		if ((AAxPKDamageEngine___AfterDamageEventQueue[i] ~= nil) and IsTriggerEnabled(AAxPKDamageEngine___AfterDamageEventQueue[i])) and TriggerEvaluate(AAxPKDamageEngine___AfterDamageEventQueue[i]) then
			TriggerExecute(AAxPKDamageEngine___AfterDamageEventQueue[i])
		end
		i = i + 1
	end
end

function InitTrig_Damage_Engine()
	local u = CreateUnit(Player(bj_PLAYER_NEUTRAL_EXTRA), FourCC("uloc"), 0, 0, 0)
	local i = bj_MAX_PLAYERS
	--Create this trigger with UnitIndexEvents in order add and remove units
	--as they are created or removed.
	local t = CreateTrigger()
	TriggerRegisterVariableEvent(t, "PKG_DE_UnitIndexEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(t, "PKG_DE_UnitIndexEvent", EQUAL, 2.00)
	TriggerAddCondition(t, Filter(SetupDmgEv))
	t = nil
	--Create trigger for storing all EVENT_UNIT_DAMAGED events.
	CreateDmgEvTrg()
	--Create GUI-friendly trigger for cleaning up after UnitDamageTarget.
	PKG_DE_ClearDamageEvent = CreateTrigger()
	TriggerAddCondition(PKG_DE_ClearDamageEvent, Filter(PreCheckDamagedLifeEvent))
	--Disable SpellDamageAbility for every player.
	while true do
		i = i - 1
		SetPlayerAbilityAvailable(Player(i), PKG_DE_SpellDamageAbility, false)
		if i == 0 then break end
	end
	--Preload abilities.
	UnitAddAbility(u, PKG_DE_DamageBlockingAbility)
	UnitAddAbility(u, PKG_DE_SpellDamageAbility)
	RemoveUnit(u)
	u = nil
end

function PK_DE_Config()
	-- -
	-- This trigger's conditions let you filter out units you don't want detection for.
	-- NOTE: By default, units with Locust will not pass the check.
	-- TIP: The unit is called UDexUnits[UDex] and its custom value is UDex
	-- -
	-- Copy the Cheat Death Ability from Object Editor into your map and set the following variable respectively:
	-- -
	PKG_DE_DamageBlockingAbility = FourCC("pa16")
	-- -
	-- Copy the Detect Spell Damage Ability from Object Editor into your map and set the following variable respectively:
	-- -
	PKG_DE_SpellDamageAbility = FourCC("pa17")
	-- -
	-- You can add extra classifications here if you want to differentiate between your triggered damage
	-- Use DamageTypeExplosive (or any negative value damage type) if you want a unit killed by that damage to explode
	-- -
	PKG_DE_DamageTypeExplosive = -1
	PKG_DE_DamageTypeCriticalStrike = 1
	PKG_DE_DamageTypeHeal = 2
	PKG_DE_DamageTypeReduced = 3
	PKG_DE_DamageTypeBlocked = 4
	-- -
	-- Leave the next Set statement disabled if you modified the Spell Damage Reduction item ability to 1.67 reduction
	-- Otherwise, if you removed that ability from Runed Bracers, you'll need to enable this line:
	-- -
	--set PKG_DE_DmgEvBracers = 'brac'
	-- -
	-- Set the damage multiplication factor (1.00 being unmodified, increasing in damage over 1.00 and at 0 damage with 0.00)
	-- NOTE. With the default values, Runed Bracers is reduces 33%, Elune's Grace reduces 20% and Ethereal increases 67%
	-- -
	PKG_DE_DAMAGE_FACTOR_BRACERS = 0.67
	PKG_DE_DAMAGE_FACTOR_ELUNES = 0.80
	PKG_DE_DAMAGE_FACTOR_ETHEREAL = 1.67
	-- -
	-- Added 25 July 2017 to allow detection of things like Bash or Pulverize or AOE spread
	-- -
	PKG_DE_DamageEventAOE = 1
	PKG_DE_DamageEventLevel = 1
	-- -
	-- Do not enable any of the following lines as they are simply variable declarations to make copying easier
	-- -
end

function PK_DE_DamageEvent(trg)
	local i = 0
	local b = nil
	local re = nil
	local t = nil
	local r = nil
	if trg == nil then
		b = nil
		re = nil
		t = nil
		r = nil
		return
	end
	--
	if AAxPKDamageEngine___DamageEventNumber == 0 then
		PK_DE_Config()
		InitTrig_Damage_Engine()
		PK_DamageEventTrigger = CreateTrigger()
		TriggerRegisterVariableEvent(PK_DamageEventTrigger, "PKG_DE_DamageModifierEvent", EQUAL, 1.00)
		TriggerAddAction(PK_DamageEventTrigger, PK_DamageEventTrigActions)
		--
		i = bj_MAX_PLAYER_SLOTS
		b = Filter(IndexUnit)
		re = CreateRegion()
		t = CreateTrigger()
		r = GetWorldBounds()
		RegionAddRect(re, r)
		TriggerRegisterEnterRegion(t, re, b)
		TriggerClearActions(t)
		TriggerAddAction(t, ClearUnitIndex)
		PKG_DE_UnitIndexerEnabled = true
		while true do
			i = i - 1
			GroupEnumUnitsOfPlayer(bj_lastCreatedGroup, Player(i), b)
			if i == 0 then break end
		end
		RemoveRect(r)
		re = nil
		r = nil
		t = nil
		b = nil
		PKG_DE_UnitIndexEvent = 3.00
		PKG_DE_UnitIndexEvent = 0.00
	end
	AAxPKDamageEngine___DamageEventQueue[AAxPKDamageEngine___DamageEventNumber] = trg
	AAxPKDamageEngine___DamageEventNumber = AAxPKDamageEngine___DamageEventNumber + 1
end

function PK_DE_AfterDamageEvent(trg)
	if trg == nil then
		return
	end
	--
	if AAxPKDamageEngine___AfterDamageEventNumber == 0 then
		PK_AfterDamageEventTrigger = CreateTrigger()
		TriggerRegisterVariableEvent(PK_AfterDamageEventTrigger, "PKG_DE_DamageEvent", EQUAL, 1.00)
		TriggerAddAction(PK_AfterDamageEventTrigger, PK_AfterDamageEventTrigActions)
	end
	AAxPKDamageEngine___AfterDamageEventQueue[AAxPKDamageEngine___AfterDamageEventNumber] = trg
	AAxPKDamageEngine___AfterDamageEventNumber = AAxPKDamageEngine___AfterDamageEventNumber + 1
end

--===========================================================================
--library AAxPKDamageEngine ends
--library AAxPKTestCommands:
function AAxPKTestCommands___Char2Ascii(s)
	local i = Ascii__Ints[R2I(StringHash(s) / 0x1F0748) + 0x3EA]
	if (i == 47) and (s == "\\") then
		i = 92
	elseif ((i >= 65) and (i <= 90)) and (s ~= Ascii__Chars[i]) then
		i = i + 32
	end
	return i
end

function AAxPKTestCommands___String2Id(s)
	local result = 0
	local i = 0
	while true do
		result = (result * 256) + AAxPKTestCommands___Char2Ascii(SubString(s, i, i + 1))
		i = i + 1
		if i == 4 then break end
	end
	return result
end

function Ascii__onInit()
	Ascii__Ints[931] = 8
	Ascii__Ints[1075] = 9
	Ascii__Ints[1586] = 10
	Ascii__Ints[1340] = 12
	Ascii__Ints[412] = 13
	Ascii__Ints[198] = 32
	Ascii__Ints[1979] = 33
	Ascii__Ints[1313] = 34
	Ascii__Ints[1003] = 35
	Ascii__Ints[1264] = 36
	Ascii__Ints[983] = 37
	Ascii__Ints[1277] = 38
	Ascii__Ints[306] = 39
	Ascii__Ints[904] = 40
	Ascii__Ints[934] = 41
	Ascii__Ints[917] = 42
	Ascii__Ints[1972] = 43
	Ascii__Ints[1380] = 44
	Ascii__Ints[1985] = 45
	Ascii__Ints[869] = 46
	Ascii__Ints[1906] = 47
	Ascii__Ints[883] = 48
	Ascii__Ints[1558] = 49
	Ascii__Ints[684] = 50
	Ascii__Ints[582] = 51
	Ascii__Ints[668] = 52
	Ascii__Ints[538] = 53
	Ascii__Ints[672] = 54
	Ascii__Ints[1173] = 55
	Ascii__Ints[71] = 56
	Ascii__Ints[277] = 57
	Ascii__Ints[89] = 58
	Ascii__Ints[1141] = 59
	Ascii__Ints[39] = 60
	Ascii__Ints[1171] = 61
	Ascii__Ints[51] = 62
	Ascii__Ints[305] = 0
	Ascii__Ints[0] = 64
	Ascii__Ints[222] = 65
	Ascii__Ints[178] = 66
	Ascii__Ints[236] = 67
	Ascii__Ints[184] = 68
	Ascii__Ints[1295] = 69
	Ascii__Ints[1390] = 70
	Ascii__Ints[1276] = 71
	Ascii__Ints[203] = 72
	Ascii__Ints[1314] = 73
	Ascii__Ints[209] = 74
	Ascii__Ints[1315] = 75
	Ascii__Ints[170] = 76
	Ascii__Ints[1357] = 77
	Ascii__Ints[1343] = 78
	Ascii__Ints[1397] = 79
	Ascii__Ints[1420] = 80
	Ascii__Ints[1419] = 81
	Ascii__Ints[1396] = 82
	Ascii__Ints[1374] = 83
	Ascii__Ints[1407] = 84
	Ascii__Ints[499] = 85
	Ascii__Ints[1465] = 86
	Ascii__Ints[736] = 87
	Ascii__Ints[289] = 88
	Ascii__Ints[986] = 89
	Ascii__Ints[38] = 90
	Ascii__Ints[1230] = 91
	Ascii__Ints[1636] = 93
	Ascii__Ints[1416] = 94
	Ascii__Ints[1917] = 95
	Ascii__Ints[217] = 96
	Ascii__Ints[833] = 123
	Ascii__Ints[1219] = 124
	Ascii__Ints[553] = 125
	Ascii__Ints[58] = 126
	Ascii__Chars[0] = "?"
	Ascii__Chars[8] = "\\b"
	Ascii__Chars[9] = "\t"
	Ascii__Chars[10] = "\n"
	Ascii__Chars[12] = "\\f"
	Ascii__Chars[13] = "\r"
	Ascii__Chars[32] = " "
	Ascii__Chars[33] = "!"
	Ascii__Chars[34] = "\"//"
	Ascii__Chars[35] = "#"
	Ascii__Chars[36] = "$"
	Ascii__Chars[37] = "%"
	Ascii__Chars[38] = "&"
	Ascii__Chars[39] = "'"
	Ascii__Chars[40] = "("
	Ascii__Chars[41] = ")"
	Ascii__Chars[42] = "*"
	Ascii__Chars[43] = "+"
	Ascii__Chars[44] = ","
	Ascii__Chars[45] = "-"
	Ascii__Chars[46] = "."
	Ascii__Chars[47] = "/"
	Ascii__Chars[48] = "0"
	Ascii__Chars[49] = "1"
	Ascii__Chars[50] = "2"
	Ascii__Chars[51] = "3"
	Ascii__Chars[52] = "4"
	Ascii__Chars[53] = "5"
	Ascii__Chars[54] = "6"
	Ascii__Chars[55] = "7"
	Ascii__Chars[56] = "8"
	Ascii__Chars[57] = "9"
	Ascii__Chars[58] = ":"
	Ascii__Chars[59] = ";"
	Ascii__Chars[60] = "<"
	Ascii__Chars[61] = "="
	Ascii__Chars[62] = ">"
	Ascii__Chars[63] = "?"
	Ascii__Chars[64] = "@"
	Ascii__Chars[65] = "A"
	Ascii__Chars[66] = "B"
	Ascii__Chars[67] = "C"
	Ascii__Chars[68] = "D"
	Ascii__Chars[69] = "E"
	Ascii__Chars[70] = "F"
	Ascii__Chars[71] = "G"
	Ascii__Chars[72] = "H"
	Ascii__Chars[73] = "I"
	Ascii__Chars[74] = "J"
	Ascii__Chars[75] = "K"
	Ascii__Chars[76] = "L"
	Ascii__Chars[77] = "M"
	Ascii__Chars[78] = "N"
	Ascii__Chars[79] = "O"
	Ascii__Chars[80] = "P"
	Ascii__Chars[81] = "Q"
	Ascii__Chars[82] = "R"
	Ascii__Chars[83] = "S"
	Ascii__Chars[84] = "T"
	Ascii__Chars[85] = "U"
	Ascii__Chars[86] = "V"
	Ascii__Chars[87] = "W"
	Ascii__Chars[88] = "X"
	Ascii__Chars[89] = "Y"
	Ascii__Chars[90] = "Z"
	Ascii__Chars[91] = "["
	Ascii__Chars[92] = "\\"
	Ascii__Chars[93] = "]"
	Ascii__Chars[94] = "^"
	Ascii__Chars[95] = "_"
	Ascii__Chars[96] = "`"
	Ascii__Chars[97] = "a"
	Ascii__Chars[98] = "b"
	Ascii__Chars[99] = "c"
	Ascii__Chars[100] = "d"
	Ascii__Chars[101] = "e"
	Ascii__Chars[102] = "f"
	Ascii__Chars[103] = "g"
	Ascii__Chars[104] = "h"
	Ascii__Chars[105] = "i"
	Ascii__Chars[106] = "j"
	Ascii__Chars[107] = "k"
	Ascii__Chars[108] = "l"
	Ascii__Chars[109] = "m"
	Ascii__Chars[110] = "n"
	Ascii__Chars[111] = "o"
	Ascii__Chars[112] = "p"
	Ascii__Chars[113] = "q"
	Ascii__Chars[114] = "r"
	Ascii__Chars[115] = "s"
	Ascii__Chars[116] = "t"
	Ascii__Chars[117] = "u"
	Ascii__Chars[118] = "v"
	Ascii__Chars[119] = "w"
	Ascii__Chars[120] = "x"
	Ascii__Chars[121] = "y"
	Ascii__Chars[122] = "z"
	Ascii__Chars[123] = "{"
	Ascii__Chars[124] = "|"
	Ascii__Chars[125] = "}"
	Ascii__Chars[126] = "~"
end

function PK_TestCommandsActivate()
	local s = GetEventPlayerChatString()
	local p = GetTriggerPlayer()
	local pid = GetPlayerId(p)
	local len = StringLength(s)
	local i = 0
	local lvl = 0
	local cameraX = 0.0
	local cameraY = 0.0
	if GetTriggerEventId() == EVENT_PLAYER_UNIT_SELECTED then
		PK_TestCommandsUnit[pid] = GetTriggerUnit()
	else
		if PK_LocalPlayer == p then
			cameraX = GetCameraTargetPositionX()
			cameraY = GetCameraTargetPositionY()
		end
		-- Control
		if s == "-c" then
			if not PK_TestCommandsControl[pid] then
				PK_TestCommandsControl[pid] = true
			else
				PK_TestCommandsControl[pid] = false
			end
			i = 0
			while true do
				if i > bj_MAX_PLAYERS then break end
				if i ~= GetPlayerId(p) then
					SetPlayerAlliance(Player(i), p, ALLIANCE_SHARED_CONTROL, PK_TestCommandsControl[pid])
				end
				i = i + 1
			end
			-- Owner
		elseif SubString(s, 0, 3) == "-ow" then
			i = IMaxBJ(S2I(SubString(s, 3, len)), 1)
			SetUnitOwner(PK_TestCommandsUnit[pid], Player(i - 1), true)
			-- Animation
		elseif SubString(s, 0, 3) == "-an" then
			SetUnitAnimationByIndex(PK_TestCommandsUnit[pid], S2I(SubString(s, 4, len)))
			-- Level
		elseif SubString(s, 0, 3) == "-ls" then
			i = S2I(SubString(s, 4, len))
			lvl = GetUnitLevel(PK_TestCommandsUnit[pid])
			if i > lvl then
				SetHeroLevel(PK_TestCommandsUnit[pid], i, true)
			elseif i < lvl then
				UnitStripHeroLevel(PK_TestCommandsUnit[pid], lvl - i)
			end
			-- Refresh Full/Only Skills
		elseif s == "-r" then
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_LIFE, 1000000000.00)
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_MANA, 1000000000.00)
			UnitResetCooldown(PK_TestCommandsUnit[pid])
		elseif s == "-rs" then
			UnitResetCooldown(PK_TestCommandsUnit[pid])
			-- HP/MP
		elseif SubString(s, 0, 3) == "-hp" then
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_LIFE, S2R(SubString(s, 4, len)))
		elseif SubString(s, 0, 3) == "-mp" then
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_MANA, S2R(SubString(s, 4, len)))
			-- Invunerable/Vunerable
		elseif s == "-invul" then
			SetUnitInvulnerable(PK_TestCommandsUnit[pid], true)
		elseif s == "-vul" then
			SetUnitInvulnerable(PK_TestCommandsUnit[pid], false)
			-- Pause/Unpause
		elseif s == "-p" then
			PauseUnit(PK_TestCommandsUnit[pid], true)
		elseif s == "-up" then
			PauseUnit(PK_TestCommandsUnit[pid], false)
			-- Gold/Lumber
		elseif SubString(s, 0, 2) == "-g" then
			SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, S2I(SubString(s, 3, len)))
		elseif ((SubString(s, 0, 2) == "-l") and (SubString(s, 0, 3) ~= "-ls")) and (SubString(s, 0, 5) ~= "-load") then
			SetPlayerState(p, PLAYER_STATE_RESOURCE_LUMBER, S2I(SubString(s, 3, len)))
			-- Str/Agi/Int
		elseif SubString(s, 0, 4) == "-str" then
			SetHeroStr(PK_TestCommandsUnit[pid], S2I(SubString(s, 5, len)), true)
		elseif SubString(s, 0, 4) == "-agi" then
			SetHeroAgi(PK_TestCommandsUnit[pid], S2I(SubString(s, 5, len)), true)
		elseif SubString(s, 0, 4) == "-int" then
			SetHeroInt(PK_TestCommandsUnit[pid], S2I(SubString(s, 5, len)), true)
			-- Blink
		elseif s == "-b" then
			if GetUnitAbilityLevel(PK_TestCommandsUnit[pid], FourCC("pa00")) < 1 then
				UnitAddAbility(PK_TestCommandsUnit[pid], FourCC("pa00"))
			else
				UnitRemoveAbility(PK_TestCommandsUnit[pid], FourCC("pa00"))
			end
		elseif s == "-fog" then
			if not PK_TestCommandsFogState[pid] then
				FogModifierStart(PK_TestCommandsFog[pid])
				PK_TestCommandsFogState[pid] = true
			else
				FogModifierStop(PK_TestCommandsFog[pid])
				PK_TestCommandsFogState[pid] = false
			end
		elseif s == "-ms" then
			DisplayTimedTextToPlayer(p, 0, 0, 5.00, (("|cff00ffff" .. GetUnitName(PK_TestCommandsUnit[pid])) .. "|r |cffffcc00Move speed: |r") .. I2S(R2I(GetUnitMoveSpeed(PK_TestCommandsUnit[pid]))))
		elseif (s == "-clear") and (s ~= "-с") then
			if PK_LocalPlayer == p then
				ClearTextMessages()
			end
		elseif s == "-k" then
			KillUnit(PK_TestCommandsUnit[pid])
		elseif SubString(s, 0, 4) == "-cam" then
			if (S2I(SubString(s, 5, 10)) > 5000) or (S2I(SubString(s, 5, 10)) < 10) then
			else
				if PK_LocalPlayer == p then
					SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, S2R(SubString(s, 5, 10)), 0)
				end
			end
		elseif SubString(s, 0, 8) == "-setname" then
			SetPlayerName(p, SubString(s, 9, len))
			DisplayTimedTextToPlayer(p, 0, 0, 10.00, ("|cffffcc00Your name has been changed to:|r " .. "|cff00ff00") .. GetPlayerName(p))
		elseif SubString(s, 0, 8) == "-getname" then
			DisplayTimedTextToPlayer(p, 0, 0, 10.00, ("|cffffcc00Your current name is:|r " .. "|cff00ff00") .. GetPlayerName(p))
			-- Create item
		elseif SubString(s, 0, 3) == "-ci" then
			CreateItem(AAxPKTestCommands___String2Id(SubString(s, 4, len)), cameraX, cameraY)
		elseif SubString(s, 0, 3) == "-cu" then
			CreateUnit(Player(pid), AAxPKTestCommands___String2Id(SubString(s, 4, len)), cameraX, cameraY, 0.)
		elseif SubString(s, 0, 3) == "-aa" then
			-- Add ability
			UnitAddAbility(PK_TestCommandsUnit[pid], AAxPKTestCommands___String2Id(SubString(s, 4, len)))
		elseif SubString(s, 0, 3) == "-ra" then
			-- Remove ability
			UnitRemoveAbility(PK_TestCommandsUnit[pid], AAxPKTestCommands___String2Id(SubString(s, 4, len)))
		elseif s == "-testlist 1" then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ffffTest commands list 1 :|r\n-c control of all units\n-ow # set unit owner\n-an # play unit animation by index\n-ls # set unit level\n-r refresh unit hp/mp/cooldowns\n-rs refresh unit cooldowns\n-hp # set unit health\n-mp # set unit mana\n-invul make unit invulnerable\n-vul make unit vulnerable\n-p pause unit\n-up unpause unit\n-g # set own gold\n-l # set own lumber")
		elseif s == "-testlist 2" then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ffffTest commands list 2 :|r\n-str # set hero str\n-agi # set hero agi\n-int # set hero int\n-b add test blink for unit\n-fog turn on/off own full vision on map\n-ms display unit move speed\n-clear clear all messages from screen\n-k kill unit\n-setname # change own name to\n-getname display own name\n-ci xxx create item by rawcode\n-aa xxx add skill by rawcode\n-ra xxx remove skill by rawcode\n-cu xxx create unit by rawcode")
		end
	end
	p = nil
end

--library AAxPKTestCommands ends
--library Alloc:
--library Alloc ends
--library ItemRecipe:
function GetItemAmount(u, i)
	-- function GetItemAmount takes unit, item type returns integer amount
	-- this function is used to get the amount of an item that a unit has
	-- example:
	-- Say a unit has 3 potions in it's inventory. One potion with 1 stack, and the other two potions with 2 stacks.
	-- so:
	--Potion 1:1
	--Potion 2:2
	--Potion 3:2
	-- 1+2+2=5
	-- it takes all that and adds it up to make 5. The unit has 5 potions.
	--(Note: Items with 0 stacks count as 1)
	local R = 0
	local I = 0
	local ic = 0
	local t = nil
	while true do
		if I > 5 then break end
		I = I + 1
		t = UnitItemInSlot(u, I - 1)
		if GetItemTypeId(t) == i then
			ic = GetItemCharges(t)
			if ic == 0 then
				R = R + 1
			else
				R = R + ic
			end
		end
	end
	t = nil
	return R
end

function RemoveItemAmount(u, i, a)
	-- function RemoveItemAmount takes unit, item type, amount removed returns nothing
	-- this will remove any amount of an item from a unit's inventory.
	-- if a unit has 5 potions and you remove 2, you will have 3 remaining.
	local I = 0
	local R = a
	local ic = 0
	local t = nil
	while true do
		if (I > 5) or (R < 1) then break end
		I = I + 1
		t = UnitItemInSlot(u, I - 1)
		if GetItemTypeId(t) == i then
			ic = GetItemCharges(t)
			if ic == 0 then
				R = R - 1
				RemoveItem(t)
			elseif ic < R then
				R = R - ic
				RemoveItem(t)
			else
				SetItemCharges(t, ic - R)
				if (ic - R) == 0 then
					RemoveItem(t)
				end
				R = 0
			end
		end
	end
	t = nil
end

function GetItemTypes(u)
	--This function will get all the item types a unit has in it's inventory and will return the amount (ItemTypesAmount)
	--It also saves the item type in a array that you can loop through (ItemTypes[])
	--If a unit has two of the same item the function will ignore the other item
	local I = 0
	local i = 0
	local t = nil
	local it = 0
	ItemRecipe_ItemTypesAmount = 0
	while true do
		if I > 5 then break end
		I = I + 1
		t = UnitItemInSlot(u, I - 1)
		it = GetItemTypeId(t)
		ItemRecipe_ItemTypes[I] = 0
		i = I
		while true do
			if i < 1 then break end
			i = i - 1
			if it == ItemRecipe_ItemTypes[i] then
				i = -1
			end
		end
		if i ~= -1 then
			ItemRecipe_ItemTypesAmount = ItemRecipe_ItemTypesAmount + 1
			ItemRecipe_ItemTypes[ItemRecipe_ItemTypesAmount] = it
		end
	end
	t = nil
end

function ItemRecipe__Pickup()
	local u = GetTriggerUnit()
	local i = 0
	local ii = 0
	local iii = 0
	local ig = 0
	local ti = 0
	GetItemTypes(u)
	while true do
		i = i + 1
		if udg_Recipe_ItemAmount_1[i] == 0 then break end
		ig = 1
		if udg_Recipe_ItemAmount_2[i] > 0 then
			ig = 2
			if udg_Recipe_ItemAmount_3[i] > 0 then
				ig = 3
				if udg_Recipe_ItemAmount_4[i] > 0 then
					ig = 4
					if udg_Recipe_ItemAmount_5[i] > 0 then
						ig = 5
						if udg_Recipe_ItemAmount_6[i] > 0 then
							ig = 6
						end
					end
				end
			end
		end
		iii = 0
		ii = 0
		if ItemRecipe_ItemTypesAmount >= ig then
			while true do
				ii = ii + 1
				if ii > ItemRecipe_ItemTypesAmount then break end
				ti = GetItemAmount(u, ItemRecipe_ItemTypes[ii])
				if (udg_Recipe_ItemType_1[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_1[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_2[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_2[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_3[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_3[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_4[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_4[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_5[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_5[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_6[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_6[i]) then
					iii = iii + 1
				end
			end
		end
		if iii >= ig then
			RemoveItemAmount(u, udg_Recipe_ItemType_1[i], udg_Recipe_ItemAmount_1[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_2[i], udg_Recipe_ItemAmount_2[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_3[i], udg_Recipe_ItemAmount_3[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_4[i], udg_Recipe_ItemAmount_4[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_5[i], udg_Recipe_ItemAmount_5[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_6[i], udg_Recipe_ItemAmount_6[i])
			udg_IB_Item = CreateItem(udg_Recipe_ItemMade[i], 0, 0)
			UnitAddItem(u, udg_IB_Item)
			DestroyEffect(AddSpecialEffectTarget(udg_Recipe_Effect, u, "origin"))
			udg_IB_Key = GetHandleId(udg_IB_Item)
			udg_IB_IsOwned = true
			udg_IB_PlayerOwned = GetOwningPlayer(GetTriggerUnit())
			SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
			SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
		end
	end
	u = nil
end

function ItemRecipe__init()
	local t = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(t, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	-- Don't even be like "OH YOU HAVE A BJ!!!! 1/5"
	-- This is a friendly bj that only gets fired once :p
	TriggerAddAction(t, ItemRecipe__Pickup)
	t = nil
end

--library ItemRecipe ends
--library OrderIds:
--library OrderIds ends
--library PlayerUtils:
-- similar to Player(#)
function s__User_fromIndex(i)
	return i
end

-- similar to GetLocalPlayer
function s__User_fromLocal()
	return s__User_LocalId
end

-- access active players array
function s__User_fromPlaying(index)
	return s__User_PlayingPlayer[index]
end

function s__User__staticgetindex(p)
	return GetPlayerId(p)
end

function s__User_toPlayer(this)
	return s__User_handle[this]
end

function s__User__get_name(this)
	return GetPlayerName(s__User_handle[this])
end

function s__User__set_name(this, newName)
	SetPlayerName(s__User_handle[this], newName)
end

function s__User__get_color(this)
	return GetPlayerColor(s__User_handle[this])
end

function s__User__get_hex(this)
	return PlayerUtils__OriginalHex[GetHandleId(GetPlayerColor(s__User_handle[this]))]
end

function s__User__set_color(this, c)
	SetPlayerColor(s__User_handle[this], c)
end

function s__User__get_defaultColor(this)
	return s__User_Color[this]
end

function s__User__get_nameColored(this)
	return (PlayerUtils__OriginalHex[GetHandleId(GetPlayerColor(s__User_handle[this]))] .. GetPlayerName(s__User_handle[this])) .. "|r"
end

function s__User_colorUnits(this, c)
	local u = nil
	GroupEnumUnitsOfPlayer(s__User_ENUM_GROUP, s__User_handle[this], nil)
	while true do
		u = FirstOfGroup(s__User_ENUM_GROUP)
		if u == nil then break end
		SetUnitColor(u, c)
		GroupRemoveUnit(s__User_ENUM_GROUP, u)
	end
end

function s__User_onLeave()
	local p = GetPlayerId(GetTriggerPlayer())
	local i = s__User_PlayingPlayerIndex[s__User_id[p]]
	-- clean up
	ForceRemovePlayer(FORCE_PLAYING, s__User_handle[p])
	-- recycle index
	s__User_AmountPlaying = s__User_AmountPlaying - 1
	s__User_PlayingPlayerIndex[i] = s__User_PlayingPlayerIndex[s__User_AmountPlaying]
	s__User_PlayingPlayer[i] = s__User_PlayingPlayer[s__User_AmountPlaying]
	if s__User_AmountPlaying == 1 then
		s__User_next[s__User_prev[p]] = s__User_NULL
		s__User_prev[s__User_next[p]] = s__User_NULL
	else
		s__User_next[s__User_prev[p]] = s__User_next[p]
		s__User_prev[s__User_next[p]] = s__User_prev[p]
	end
	s__User_last = s__User_PlayingPlayer[s__User_AmountPlaying]
	s__User_isPlaying[p] = false
	return false
end

--Implemented from module PlayerUtils__PlayerUtilsInit:
function s__User_PlayerUtils__PlayerUtilsInit___onInit()
	local t = CreateTrigger()
	local i = 0
	local p = 0
	s__User_Local = GetLocalPlayer()
	s__User_LocalId = GetPlayerId(s__User_Local)
	PlayerUtils__OriginalHex[0] = "|cffff0303"
	PlayerUtils__OriginalHex[1] = "|cff0042ff"
	PlayerUtils__OriginalHex[2] = "|cff1ce6b9"
	PlayerUtils__OriginalHex[3] = "|cff540081"
	PlayerUtils__OriginalHex[4] = "|cfffffc01"
	PlayerUtils__OriginalHex[5] = "|cfffe8a0e"
	PlayerUtils__OriginalHex[6] = "|cff20c000"
	PlayerUtils__OriginalHex[7] = "|cffe55bb0"
	PlayerUtils__OriginalHex[8] = "|cff959697"
	PlayerUtils__OriginalHex[9] = "|cff7ebff1"
	PlayerUtils__OriginalHex[10] = "|cff106246"
	PlayerUtils__OriginalHex[11] = "|cff4e2a04"
	s__User_first = s__User_NULL
	while true do
		if i == 12 then break end
		p = i
		s__User_handle[p] = Player(i)
		s__User_id[p] = i
		s__User_Color[i] = GetPlayerColor(s__User_handle[p])
		PlayerUtils__CurrentColor[i] = s__User_Color[i]
		if (GetPlayerController(s__User_handle[p]) == MAP_CONTROL_USER) and (GetPlayerSlotState(s__User_handle[p]) == PLAYER_SLOT_STATE_PLAYING) then
			s__User_PlayingPlayer[s__User_AmountPlaying] = p
			s__User_PlayingPlayerIndex[i] = s__User_AmountPlaying
			s__User_last = i
			if s__User_first == s__User_NULL then
				s__User_first = i
				s__User_next[i] = s__User_NULL
				s__User_prev[i] = s__User_NULL
			else
				s__User_prev[i] = s__User_id[s__User_PlayingPlayer[s__User_AmountPlaying - 1]]
				s__User_next[s__User_PlayingPlayer[s__User_AmountPlaying - 1]] = i
				s__User_next[i] = s__User_NULL
			end
			s__User_isPlaying[p] = true
			TriggerRegisterPlayerEvent(t, s__User_handle[p], EVENT_PLAYER_LEAVE)
			ForceAddPlayer(FORCE_PLAYING, s__User_handle[p])
			PlayerUtils__Hex[p] = PlayerUtils__OriginalHex[GetHandleId(s__User_Color[i])]
			s__User_AmountPlaying = s__User_AmountPlaying + 1
		end
		PlayerUtils__Name[p] = GetPlayerName(s__User_handle[p])
		s__User_originalName[p] = PlayerUtils__Name[p]
		i = i + 1
	end
	TriggerAddCondition(t, Filter(s__User_onLeave))
end

--===========================================================================
--library PlayerUtils ends
--library Table:
function s__Table__dex__get_size()
	return Table__sizeK
end

function s__Table__dex__get_list()
	return Table__listK
end

function s__Table__handles_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__handles_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

function s__Table__agents__setindex(this, key, value)
	SaveAgentHandle(Table__ht, this, key, value)
end

--Run these textmacros to include the entire hashtable API as wrappers.
--Don't be intimidated by the number of macros - Vexorian's map optimizer is
--supposed to kill functions which inline (all of these functions inline).
--textmacro instance: NEW_ARRAY_BASIC("Real", "Real", "real")
function s__Table__reals__getindex(this, key)
	return LoadReal(Table__ht, this, key)
end

function s__Table__reals__setindex(this, key, value)
	SaveReal(Table__ht, this, key, value)
end

function s__Table__reals_has(this, key)
	return HaveSavedReal(Table__ht, this, key)
end

function s__Table__reals_remove(this, key)
	RemoveSavedReal(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("Real", "Real", "real")
--textmacro instance: NEW_ARRAY_BASIC("Boolean", "Boolean", "boolean")
function s__Table__booleans__getindex(this, key)
	return LoadBoolean(Table__ht, this, key)
end

function s__Table__booleans__setindex(this, key, value)
	SaveBoolean(Table__ht, this, key, value)
end

function s__Table__booleans_has(this, key)
	return HaveSavedBoolean(Table__ht, this, key)
end

function s__Table__booleans_remove(this, key)
	RemoveSavedBoolean(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("Boolean", "Boolean", "boolean")
--textmacro instance: NEW_ARRAY_BASIC("String", "Str", "string")
function s__Table__strings__getindex(this, key)
	return LoadStr(Table__ht, this, key)
end

function s__Table__strings__setindex(this, key, value)
	SaveStr(Table__ht, this, key, value)
end

function s__Table__strings_has(this, key)
	return HaveSavedString(Table__ht, this, key)
end

function s__Table__strings_remove(this, key)
	RemoveSavedString(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("String", "Str", "string")
--New textmacro to allow table.integer[] syntax for compatibility with textmacros that might desire it.
--textmacro instance: NEW_ARRAY_BASIC("Integer", "Integer", "integer")
function s__Table__integers__getindex(this, key)
	return LoadInteger(Table__ht, this, key)
end

function s__Table__integers__setindex(this, key, value)
	SaveInteger(Table__ht, this, key, value)
end

function s__Table__integers_has(this, key)
	return HaveSavedInteger(Table__ht, this, key)
end

function s__Table__integers_remove(this, key)
	RemoveSavedInteger(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("Integer", "Integer", "integer")
--textmacro instance: NEW_ARRAY("Player", "player")
function s__Table__players__getindex(this, key)
	return LoadPlayerHandle(Table__ht, this, key)
end

function s__Table__players__setindex(this, key, value)
	SavePlayerHandle(Table__ht, this, key, value)
end

function s__Table__players_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__players_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Player", "player")
--textmacro instance: NEW_ARRAY("Widget", "widget")
function s__Table__widgets__getindex(this, key)
	return LoadWidgetHandle(Table__ht, this, key)
end

function s__Table__widgets__setindex(this, key, value)
	SaveWidgetHandle(Table__ht, this, key, value)
end

function s__Table__widgets_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__widgets_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Widget", "widget")
--textmacro instance: NEW_ARRAY("Destructable", "destructable")
function s__Table__destructables__getindex(this, key)
	return LoadDestructableHandle(Table__ht, this, key)
end

function s__Table__destructables__setindex(this, key, value)
	SaveDestructableHandle(Table__ht, this, key, value)
end

function s__Table__destructables_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__destructables_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Destructable", "destructable")
--textmacro instance: NEW_ARRAY("Item", "item")
function s__Table__items__getindex(this, key)
	return LoadItemHandle(Table__ht, this, key)
end

function s__Table__items__setindex(this, key, value)
	SaveItemHandle(Table__ht, this, key, value)
end

function s__Table__items_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__items_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Item", "item")
--textmacro instance: NEW_ARRAY("Unit", "unit")
function s__Table__units__getindex(this, key)
	return LoadUnitHandle(Table__ht, this, key)
end

function s__Table__units__setindex(this, key, value)
	SaveUnitHandle(Table__ht, this, key, value)
end

function s__Table__units_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__units_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Unit", "unit")
--textmacro instance: NEW_ARRAY("Ability", "ability")
function s__Table__abilitys__getindex(this, key)
	return LoadAbilityHandle(Table__ht, this, key)
end

function s__Table__abilitys__setindex(this, key, value)
	SaveAbilityHandle(Table__ht, this, key, value)
end

function s__Table__abilitys_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__abilitys_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Ability", "ability")
--textmacro instance: NEW_ARRAY("Timer", "timer")
function s__Table__timers__getindex(this, key)
	return LoadTimerHandle(Table__ht, this, key)
end

function s__Table__timers__setindex(this, key, value)
	SaveTimerHandle(Table__ht, this, key, value)
end

function s__Table__timers_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__timers_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Timer", "timer")
--textmacro instance: NEW_ARRAY("Trigger", "trigger")
function s__Table__triggers__getindex(this, key)
	return LoadTriggerHandle(Table__ht, this, key)
end

function s__Table__triggers__setindex(this, key, value)
	SaveTriggerHandle(Table__ht, this, key, value)
end

function s__Table__triggers_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__triggers_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Trigger", "trigger")
--textmacro instance: NEW_ARRAY("TriggerCondition", "triggercondition")
function s__Table__triggerconditions__getindex(this, key)
	return LoadTriggerConditionHandle(Table__ht, this, key)
end

function s__Table__triggerconditions__setindex(this, key, value)
	SaveTriggerConditionHandle(Table__ht, this, key, value)
end

function s__Table__triggerconditions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__triggerconditions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TriggerCondition", "triggercondition")
--textmacro instance: NEW_ARRAY("TriggerAction", "triggeraction")
function s__Table__triggeractions__getindex(this, key)
	return LoadTriggerActionHandle(Table__ht, this, key)
end

function s__Table__triggeractions__setindex(this, key, value)
	SaveTriggerActionHandle(Table__ht, this, key, value)
end

function s__Table__triggeractions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__triggeractions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TriggerAction", "triggeraction")
--textmacro instance: NEW_ARRAY("TriggerEvent", "event")
function s__Table__events__getindex(this, key)
	return LoadTriggerEventHandle(Table__ht, this, key)
end

function s__Table__events__setindex(this, key, value)
	SaveTriggerEventHandle(Table__ht, this, key, value)
end

function s__Table__events_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__events_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TriggerEvent", "event")
--textmacro instance: NEW_ARRAY("Force", "force")
function s__Table__forces__getindex(this, key)
	return LoadForceHandle(Table__ht, this, key)
end

function s__Table__forces__setindex(this, key, value)
	SaveForceHandle(Table__ht, this, key, value)
end

function s__Table__forces_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__forces_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Force", "force")
--textmacro instance: NEW_ARRAY("Group", "group")
function s__Table__groups__getindex(this, key)
	return LoadGroupHandle(Table__ht, this, key)
end

function s__Table__groups__setindex(this, key, value)
	SaveGroupHandle(Table__ht, this, key, value)
end

function s__Table__groups_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__groups_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Group", "group")
--textmacro instance: NEW_ARRAY("Location", "location")
function s__Table__locations__getindex(this, key)
	return LoadLocationHandle(Table__ht, this, key)
end

function s__Table__locations__setindex(this, key, value)
	SaveLocationHandle(Table__ht, this, key, value)
end

function s__Table__locations_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__locations_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Location", "location")
--textmacro instance: NEW_ARRAY("Rect", "rect")
function s__Table__rects__getindex(this, key)
	return LoadRectHandle(Table__ht, this, key)
end

function s__Table__rects__setindex(this, key, value)
	SaveRectHandle(Table__ht, this, key, value)
end

function s__Table__rects_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__rects_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Rect", "rect")
--textmacro instance: NEW_ARRAY("BooleanExpr", "boolexpr")
function s__Table__boolexprs__getindex(this, key)
	return LoadBooleanExprHandle(Table__ht, this, key)
end

function s__Table__boolexprs__setindex(this, key, value)
	SaveBooleanExprHandle(Table__ht, this, key, value)
end

function s__Table__boolexprs_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__boolexprs_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("BooleanExpr", "boolexpr")
--textmacro instance: NEW_ARRAY("Sound", "sound")
function s__Table__sounds__getindex(this, key)
	return LoadSoundHandle(Table__ht, this, key)
end

function s__Table__sounds__setindex(this, key, value)
	SaveSoundHandle(Table__ht, this, key, value)
end

function s__Table__sounds_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__sounds_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Sound", "sound")
--textmacro instance: NEW_ARRAY("Effect", "effect")
function s__Table__effects__getindex(this, key)
	return LoadEffectHandle(Table__ht, this, key)
end

function s__Table__effects__setindex(this, key, value)
	SaveEffectHandle(Table__ht, this, key, value)
end

function s__Table__effects_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__effects_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Effect", "effect")
--textmacro instance: NEW_ARRAY("UnitPool", "unitpool")
function s__Table__unitpools__getindex(this, key)
	return LoadUnitPoolHandle(Table__ht, this, key)
end

function s__Table__unitpools__setindex(this, key, value)
	SaveUnitPoolHandle(Table__ht, this, key, value)
end

function s__Table__unitpools_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__unitpools_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("UnitPool", "unitpool")
--textmacro instance: NEW_ARRAY("ItemPool", "itempool")
function s__Table__itempools__getindex(this, key)
	return LoadItemPoolHandle(Table__ht, this, key)
end

function s__Table__itempools__setindex(this, key, value)
	SaveItemPoolHandle(Table__ht, this, key, value)
end

function s__Table__itempools_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__itempools_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("ItemPool", "itempool")
--textmacro instance: NEW_ARRAY("Quest", "quest")
function s__Table__quests__getindex(this, key)
	return LoadQuestHandle(Table__ht, this, key)
end

function s__Table__quests__setindex(this, key, value)
	SaveQuestHandle(Table__ht, this, key, value)
end

function s__Table__quests_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__quests_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Quest", "quest")
--textmacro instance: NEW_ARRAY("QuestItem", "questitem")
function s__Table__questitems__getindex(this, key)
	return LoadQuestItemHandle(Table__ht, this, key)
end

function s__Table__questitems__setindex(this, key, value)
	SaveQuestItemHandle(Table__ht, this, key, value)
end

function s__Table__questitems_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__questitems_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("QuestItem", "questitem")
--textmacro instance: NEW_ARRAY("DefeatCondition", "defeatcondition")
function s__Table__defeatconditions__getindex(this, key)
	return LoadDefeatConditionHandle(Table__ht, this, key)
end

function s__Table__defeatconditions__setindex(this, key, value)
	SaveDefeatConditionHandle(Table__ht, this, key, value)
end

function s__Table__defeatconditions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__defeatconditions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("DefeatCondition", "defeatcondition")
--textmacro instance: NEW_ARRAY("TimerDialog", "timerdialog")
function s__Table__timerdialogs__getindex(this, key)
	return LoadTimerDialogHandle(Table__ht, this, key)
end

function s__Table__timerdialogs__setindex(this, key, value)
	SaveTimerDialogHandle(Table__ht, this, key, value)
end

function s__Table__timerdialogs_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__timerdialogs_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TimerDialog", "timerdialog")
--textmacro instance: NEW_ARRAY("Leaderboard", "leaderboard")
function s__Table__leaderboards__getindex(this, key)
	return LoadLeaderboardHandle(Table__ht, this, key)
end

function s__Table__leaderboards__setindex(this, key, value)
	SaveLeaderboardHandle(Table__ht, this, key, value)
end

function s__Table__leaderboards_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__leaderboards_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Leaderboard", "leaderboard")
--textmacro instance: NEW_ARRAY("Multiboard", "multiboard")
function s__Table__multiboards__getindex(this, key)
	return LoadMultiboardHandle(Table__ht, this, key)
end

function s__Table__multiboards__setindex(this, key, value)
	SaveMultiboardHandle(Table__ht, this, key, value)
end

function s__Table__multiboards_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__multiboards_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Multiboard", "multiboard")
--textmacro instance: NEW_ARRAY("MultiboardItem", "multiboarditem")
function s__Table__multiboarditems__getindex(this, key)
	return LoadMultiboardItemHandle(Table__ht, this, key)
end

function s__Table__multiboarditems__setindex(this, key, value)
	SaveMultiboardItemHandle(Table__ht, this, key, value)
end

function s__Table__multiboarditems_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__multiboarditems_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("MultiboardItem", "multiboarditem")
--textmacro instance: NEW_ARRAY("Trackable", "trackable")
function s__Table__trackables__getindex(this, key)
	return LoadTrackableHandle(Table__ht, this, key)
end

function s__Table__trackables__setindex(this, key, value)
	SaveTrackableHandle(Table__ht, this, key, value)
end

function s__Table__trackables_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__trackables_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Trackable", "trackable")
--textmacro instance: NEW_ARRAY("Dialog", "dialog")
function s__Table__dialogs__getindex(this, key)
	return LoadDialogHandle(Table__ht, this, key)
end

function s__Table__dialogs__setindex(this, key, value)
	SaveDialogHandle(Table__ht, this, key, value)
end

function s__Table__dialogs_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__dialogs_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Dialog", "dialog")
--textmacro instance: NEW_ARRAY("Button", "button")
function s__Table__buttons__getindex(this, key)
	return LoadButtonHandle(Table__ht, this, key)
end

function s__Table__buttons__setindex(this, key, value)
	SaveButtonHandle(Table__ht, this, key, value)
end

function s__Table__buttons_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__buttons_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Button", "button")
--textmacro instance: NEW_ARRAY("TextTag", "texttag")
function s__Table__texttags__getindex(this, key)
	return LoadTextTagHandle(Table__ht, this, key)
end

function s__Table__texttags__setindex(this, key, value)
	SaveTextTagHandle(Table__ht, this, key, value)
end

function s__Table__texttags_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__texttags_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TextTag", "texttag")
--textmacro instance: NEW_ARRAY("Lightning", "lightning")
function s__Table__lightnings__getindex(this, key)
	return LoadLightningHandle(Table__ht, this, key)
end

function s__Table__lightnings__setindex(this, key, value)
	SaveLightningHandle(Table__ht, this, key, value)
end

function s__Table__lightnings_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__lightnings_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Lightning", "lightning")
--textmacro instance: NEW_ARRAY("Image", "image")
function s__Table__images__getindex(this, key)
	return LoadImageHandle(Table__ht, this, key)
end

function s__Table__images__setindex(this, key, value)
	SaveImageHandle(Table__ht, this, key, value)
end

function s__Table__images_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__images_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Image", "image")
--textmacro instance: NEW_ARRAY("Ubersplat", "ubersplat")
function s__Table__ubersplats__getindex(this, key)
	return LoadUbersplatHandle(Table__ht, this, key)
end

function s__Table__ubersplats__setindex(this, key, value)
	SaveUbersplatHandle(Table__ht, this, key, value)
end

function s__Table__ubersplats_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__ubersplats_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Ubersplat", "ubersplat")
--textmacro instance: NEW_ARRAY("Region", "region")
function s__Table__regions__getindex(this, key)
	return LoadRegionHandle(Table__ht, this, key)
end

function s__Table__regions__setindex(this, key, value)
	SaveRegionHandle(Table__ht, this, key, value)
end

function s__Table__regions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__regions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Region", "region")
--textmacro instance: NEW_ARRAY("FogState", "fogstate")
function s__Table__fogstates__getindex(this, key)
	return LoadFogStateHandle(Table__ht, this, key)
end

function s__Table__fogstates__setindex(this, key, value)
	SaveFogStateHandle(Table__ht, this, key, value)
end

function s__Table__fogstates_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__fogstates_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("FogState", "fogstate")
--textmacro instance: NEW_ARRAY("FogModifier", "fogmodifier")
function s__Table__fogmodifiers__getindex(this, key)
	return LoadFogModifierHandle(Table__ht, this, key)
end

function s__Table__fogmodifiers__setindex(this, key, value)
	SaveFogModifierHandle(Table__ht, this, key, value)
end

function s__Table__fogmodifiers_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__fogmodifiers_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("FogModifier", "fogmodifier")
--textmacro instance: NEW_ARRAY("Hashtable", "hashtable")
function s__Table__hashtables__getindex(this, key)
	return LoadHashtableHandle(Table__ht, this, key)
end

function s__Table__hashtables__setindex(this, key, value)
	SaveHashtableHandle(Table__ht, this, key, value)
end

function s__Table__hashtables_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__hashtables_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Hashtable", "hashtable")
-- Implement modules for intuitive syntax (tb.handle; tb.unit; etc.)
--Implemented from module Table__realm:
function s__Table__get_real(this)
	return this
end

--Implemented from module Table__integerm:
function s__Table__get_integer(this)
	return this
end

--Implemented from module Table__booleanm:
function s__Table__get_boolean(this)
	return this
end

--Implemented from module Table__stringm:
function s__Table__get_string(this)
	return this
end

--Implemented from module Table__playerm:
function s__Table__get_player(this)
	return this
end

--Implemented from module Table__widgetm:
function s__Table__get_widget(this)
	return this
end

--Implemented from module Table__destructablem:
function s__Table__get_destructable(this)
	return this
end

--Implemented from module Table__itemm:
function s__Table__get_item(this)
	return this
end

--Implemented from module Table__unitm:
function s__Table__get_unit(this)
	return this
end

--Implemented from module Table__abilitym:
function s__Table__get_ability(this)
	return this
end

--Implemented from module Table__timerm:
function s__Table__get_timer(this)
	return this
end

--Implemented from module Table__triggerm:
function s__Table__get_trigger(this)
	return this
end

--Implemented from module Table__triggerconditionm:
function s__Table__get_triggercondition(this)
	return this
end

--Implemented from module Table__triggeractionm:
function s__Table__get_triggeraction(this)
	return this
end

--Implemented from module Table__eventm:
function s__Table__get_event(this)
	return this
end

--Implemented from module Table__forcem:
function s__Table__get_force(this)
	return this
end

--Implemented from module Table__groupm:
function s__Table__get_group(this)
	return this
end

--Implemented from module Table__locationm:
function s__Table__get_location(this)
	return this
end

--Implemented from module Table__rectm:
function s__Table__get_rect(this)
	return this
end

--Implemented from module Table__boolexprm:
function s__Table__get_boolexpr(this)
	return this
end

--Implemented from module Table__soundm:
function s__Table__get_sound(this)
	return this
end

--Implemented from module Table__effectm:
function s__Table__get_effect(this)
	return this
end

--Implemented from module Table__unitpoolm:
function s__Table__get_unitpool(this)
	return this
end

--Implemented from module Table__itempoolm:
function s__Table__get_itempool(this)
	return this
end

--Implemented from module Table__questm:
function s__Table__get_quest(this)
	return this
end

--Implemented from module Table__questitemm:
function s__Table__get_questitem(this)
	return this
end

--Implemented from module Table__defeatconditionm:
function s__Table__get_defeatcondition(this)
	return this
end

--Implemented from module Table__timerdialogm:
function s__Table__get_timerdialog(this)
	return this
end

--Implemented from module Table__leaderboardm:
function s__Table__get_leaderboard(this)
	return this
end

--Implemented from module Table__multiboardm:
function s__Table__get_multiboard(this)
	return this
end

--Implemented from module Table__multiboarditemm:
function s__Table__get_multiboarditem(this)
	return this
end

--Implemented from module Table__trackablem:
function s__Table__get_trackable(this)
	return this
end

--Implemented from module Table__dialogm:
function s__Table__get_dialog(this)
	return this
end

--Implemented from module Table__buttonm:
function s__Table__get_button(this)
	return this
end

--Implemented from module Table__texttagm:
function s__Table__get_texttag(this)
	return this
end

--Implemented from module Table__lightningm:
function s__Table__get_lightning(this)
	return this
end

--Implemented from module Table__imagem:
function s__Table__get_image(this)
	return this
end

--Implemented from module Table__ubersplatm:
function s__Table__get_ubersplat(this)
	return this
end

--Implemented from module Table__regionm:
function s__Table__get_region(this)
	return this
end

--Implemented from module Table__fogstatem:
function s__Table__get_fogstate(this)
	return this
end

--Implemented from module Table__fogmodifierm:
function s__Table__get_fogmodifier(this)
	return this
end

--Implemented from module Table__hashtablem:
function s__Table__get_hashtable(this)
	return this
end

function s__Table__get_handle(this)
	return this
end

function s__Table__get_agent(this)
	return this
end

--set this = tb[GetSpellAbilityId()]
function s__Table__getindex(this, key)
	return LoadInteger(Table__ht, this, key)
end

--set tb[389034] = 8192
function s__Table__setindex(this, key, tb)
	SaveInteger(Table__ht, this, key, tb)
end

--set b = tb.has(2493223)
function s__Table_has(this, key)
	return HaveSavedInteger(Table__ht, this, key)
end

--call tb.remove(294080)
function s__Table_remove(this, key)
	RemoveSavedInteger(Table__ht, this, key)
end

--Remove all data from a Table instance
function s__Table_flush(this)
	FlushChildHashtable(Table__ht, this)
end

--local Table tb = Table.create()
function s__Table_create()
	local this = LoadInteger(Table__ht, Table__listK, 0)
	if this == 0 then
		this = Table__more + 1
		Table__more = this
	else
		SaveInteger(Table__ht, Table__listK, 0, LoadInteger(Table__ht, Table__listK, this))
		RemoveSavedInteger(Table__ht, Table__listK, this)
	end
	return this
end

-- Removes all data from a Table instance and recycles its index.
--
--     call tb.destroy()
--
function s__Table_destroy(this)
	FlushChildHashtable(Table__ht, this)
	SaveInteger(Table__ht, Table__listK, this, LoadInteger(Table__ht, Table__listK, 0))
	SaveInteger(Table__ht, Table__listK, 0, this)
end

--ignored textmacro command: TABLE_BC_METHODS()
--ignored textmacro command: TABLE_BC_STRUCTS()
--Returns a new TableArray to do your bidding. Simply use:
--
--    local TableArray ta = TableArray[array_size]
--
function s__TableArray__staticgetindex(array_size)
	local tb = LoadInteger(Table__ht, Table__sizeK, array_size)
	local this = LoadInteger(Table__ht, tb, 0)
	if this == 0 then
		this = Table__less - array_size
		Table__less = this
	else
		SaveInteger(Table__ht, tb, 0, LoadInteger(Table__ht, tb, this))
		RemoveSavedInteger(Table__ht, tb, this)
	end
	SaveInteger(Table__ht, Table__sizeK, this, array_size)
	return this
end

--Returns the size of the TableArray
function s__TableArray__get_size(this)
	return LoadInteger(Table__ht, Table__sizeK, this)
end

--This magic method enables two-dimensional[array][syntax] for Tables,
--similar to the two-dimensional utility provided by hashtables them-
--selves.
--
--ta[integer a].unit[integer b] = unit u
--ta[integer a][integer c] = integer d
--
--Inline-friendly when not running in debug mode
--
function s__TableArray__getindex(this, key)
	return this + key
end

--Destroys a TableArray without flushing it; I assume you call .flush()
--if you want it flushed too. This is a public method so that you don't
--have to loop through all TableArray indices to flush them if you don't
--need to (ie. if you were flushing all child-keys as you used them).
--
function s__TableArray_destroy(this)
	local tb = LoadInteger(Table__ht, Table__sizeK, LoadInteger(Table__ht, Table__sizeK, this))
	if tb == 0 then
		--Create a Table to index recycled instances with their array size
		tb = s__Table_create()
		SaveInteger(Table__ht, Table__sizeK, LoadInteger(Table__ht, Table__sizeK, this), tb)
	end
	RemoveSavedInteger(Table__ht, Table__sizeK, this)
	SaveInteger(Table__ht, tb, this, LoadInteger(Table__ht, tb, 0))
	SaveInteger(Table__ht, tb, 0, this)
end

--Avoids hitting the op limit
function s__TableArray_clean()
	local tb = s__TableArray_tempTable
	local end_ = tb + 0x1000
	if end_ < s__TableArray_tempEnd then
		s__TableArray_tempTable = end_
		ForForce(bj_FORCE_PLAYER[0], s__TableArray_clean)
	else
		end_ = s__TableArray_tempEnd
	end
	while true do
		FlushChildHashtable(Table__ht, tb)
		tb = tb + 1
		if tb == end_ then break end
	end
end

--Flushes the TableArray and also destroys it. Doesn't get any more
--similar to the FlushParentHashtable native than this.
--
function s__TableArray_flush(this)
	s__TableArray_tempTable = this
	s__TableArray_tempEnd = this + LoadInteger(Table__ht, Table__sizeK, this)
	ForForce(bj_FORCE_PLAYER[0], s__TableArray_clean)
	s__TableArray_destroy(this)
end

--library Table ends
--library TimerUtils:
--*********************************************************************
--* TimerUtils (red+blue+orange flavors for 1.24b+) 2.0
--* ----------
--*
--*  To implement it , create a custom text trigger called TimerUtils
--* and paste the contents of this script there.
--*
--*  To copy from a map to another, copy the trigger holding this
--* library to your map.
--*
--* (requires vJass)   More scripts: htt://www.wc3c.net
--*
--* For your timer needs:
--*  * Attaching
--*  * Recycling (with double-free protection)
--*
--* set t=NewTimer()      : Get a timer (alternative to CreateTimer)
--* set t=NewTimerEx(x)   : Get a timer (alternative to CreateTimer), call
--*                            Initialize timer data as x, instead of 0.
--*
--* ReleaseTimer(t)       : Relese a timer (alt to DestroyTimer)
--* SetTimerData(t,2)     : Attach value 2 to timer
--* GetTimerData(t)       : Get the timer's value.
--*                         You can assume a timer's value is 0
--*                         after NewTimer.
--*
--* Multi-flavor:
--*    Set USE_HASH_TABLE to true if you don't want to complicate your life.
--*
--* If you like speed and giberish try learning about the other flavors.
--*
--********************************************************************
--================================================================
--==================================================================================================
--It is dependent on jasshelper's recent inlining optimization in order to perform correctly.
function SetTimerData(t, value)
	-- new blue
	SaveInteger(TimerUtils__ht, 0, GetHandleId(t), value)
end

function GetTimerData(t)
	-- new blue
	return LoadInteger(TimerUtils__ht, 0, GetHandleId(t))
end

--==========================================================================================
--==========================================================================================
-- I needed to decide between duplicating code ignoring the "Once and only once" rule
-- and using the ugly textmacros. I guess textmacros won.
--
function NewTimerEx(value)
	if TimerUtils__tN == 0 then
		if not TimerUtils__didinit then
			--This extra if shouldn't represent a major performance drawback
			--because QUANTITY rule is not supposed to be broken every day. 
			TriggerEvaluate(st___prototype22[1])
			TimerUtils__tN = TimerUtils__tN - 1
		else
			--If this happens then the QUANTITY rule has already been broken, try to fix the
			-- issue, else fail.
			s__TimerUtils__tT[0] = CreateTimer()
		end
	else
		TimerUtils__tN = TimerUtils__tN - 1
	end
	SaveInteger(TimerUtils__ht, 0, GetHandleId(s__TimerUtils__tT[TimerUtils__tN]), value)
	return s__TimerUtils__tT[TimerUtils__tN]
end

function NewTimer()
	return NewTimerEx(0)
end

--==========================================================================================
function ReleaseTimer(t)
	if t == nil then
		return
	end
	if TimerUtils__tN == TimerUtils__ARRAY_SIZE then
		--stack is full, the map already has much more troubles than the chance of bug
		DestroyTimer(t)
	else
		PauseTimer(t)
		if LoadInteger(TimerUtils__ht, 0, GetHandleId(t)) == TimerUtils__HELD then
			return
		end
		SaveInteger(TimerUtils__ht, 0, GetHandleId(t), TimerUtils__HELD)
		s__TimerUtils__tT[TimerUtils__tN] = t
		TimerUtils__tN = TimerUtils__tN + 1
	end
end

function TimerUtils__init()
	local i = 0
	local o = -1
	local oops = false
	if TimerUtils__didinit then
		return
	else
		TimerUtils__didinit = true
	end
	TimerUtils__ht = InitHashtable()
	while true do
		if i == TimerUtils__QUANTITY then break end
		s__TimerUtils__tT[i] = CreateTimer()
		SaveInteger(TimerUtils__ht, 0, GetHandleId(s__TimerUtils__tT[i]), TimerUtils__HELD)
		i = i + 1
	end
	TimerUtils__tN = TimerUtils__QUANTITY
end

--library TimerUtils ends
--library UnitDex:
function GetUnitId(whichUnit)
	return GetUnitUserData(whichUnit)
end

function GetUnitById(index)
	return s__UnitDex_Unit[index]
end

function GetIndexedUnit()
	return s__UnitDex_Unit[s__UnitDex_LastIndex]
end

function GetIndexedUnitId()
	return s__UnitDex_LastIndex
end

function IsUnitIndexed(u)
	return s__UnitDex_Unit[GetUnitUserData(u)] ~= nil
end

function UnitDexEnable(flag)
	s__UnitDex_Enabled = flag
end

function IsIndexingEnabled()
	return s__UnitDex_Enabled
end

function RegisterUnitIndexEvent(func, eventtype)
	return TriggerAddCondition(UnitDex__IndexTrig[eventtype], func)
end

function RemoveUnitIndexEvent(c, eventtype)
	TriggerRemoveCondition(UnitDex__IndexTrig[eventtype], c)
end

function TriggerRegisterUnitIndexEvent(t, eventtype)
	TriggerRegisterVariableEvent(t, "UnitDex__E", EQUAL, eventtype)
end

function OnUnitIndex(func)
	return TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_INDEX], Filter(func))
end

function OnUnitDeindex(func)
	return TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX], Filter(func))
end

function UnitDexRemove(u, runEvents)
	return sc__UnitDex_Remove(u, runEvents)
end

--Implemented from module UnitDex__UnitDexConfig:
-- The raw code of the leave detection ability.
-- Allow debug messages (debug mode must also be on)
-- Uncomment the lines below to define a filter for units being indexed
--Implemented from module UnitDex__UnitDexCore:
function s__UnitDex_Remove(u, runEvents)
	local i = 0
	if s__UnitDex_Unit[GetUnitUserData(u)] ~= nil then
		i = GetUnitUserData(u)
		s__UnitDex_List[i] = UnitDex__Index
		UnitDex__Index = i
		GroupRemoveUnit(s__UnitDex_Group, u)
		SetUnitUserData(u, 0)
		if runEvents then
			s__UnitDex_LastIndex = i
			UnitDex__E = EVENT_UNIT_DEINDEX
			TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX])
			UnitDex__E = -1
		end
		s__UnitDex_Unit[i] = nil
		s__UnitDex_Count = s__UnitDex_Count - 1
		return true
	end
	return false
end

function s__UnitDex_UnitDex__UnitDexCore___onGameStart()
	local i = 0
	local ENUM_GROUP = CreateGroup()
	-- Index preplaced units
	while true do
		GroupEnumUnitsOfPlayer(ENUM_GROUP, Player(i), UnitDex__FilterEnter)
		i = i + 1
		if i == bj_MAX_PLAYER_SLOTS then break end
	end
	DestroyGroup(ENUM_GROUP)
	ENUM_GROUP = nil
	-- run init triggers
	i = 1
	while true do
		if i > s__UnitDex_Counter then break end
		s__UnitDex_LastIndex = i
		TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_INDEX])
		UnitDex__E = EVENT_UNIT_INDEX
		UnitDex__E = -1
		i = i + 1
	end
	s__UnitDex_LastIndex = s__UnitDex_Counter
	s__UnitDex_Initialized = true
	UnitDex__FilterEnter = nil
	DestroyTimer(GetExpiredTimer())
end

function s__UnitDex_UnitDex__UnitDexCore___onEnter()
	local u = GetFilterUnit()
	local i = GetUnitUserData(u)
	local t = UnitDex__Index
	if (i == 0) and s__UnitDex_Enabled then
		-- If a filter was defined pass the unit through it.
		-- Handle debugging
		-- Add to group of indexed units
		GroupAddUnit(s__UnitDex_Group, u)
		-- Give unit the leave detection ability
		UnitAddAbility(u, s__UnitDex_DETECT_LEAVE_ABILITY)
		UnitMakeAbilityPermanent(u, true, s__UnitDex_DETECT_LEAVE_ABILITY)
		-- Allocate index
		if UnitDex__Index ~= 0 then
			UnitDex__Index = s__UnitDex_List[t]
		else
			s__UnitDex_Counter = s__UnitDex_Counter + 1
			t = s__UnitDex_Counter
		end
		s__UnitDex_List[t] = -1
		s__UnitDex_LastIndex = t
		s__UnitDex_Unit[t] = u
		s__UnitDex_Count = s__UnitDex_Count + 1
		-- Store the index
		SetUnitUserData(u, t)
		if s__UnitDex_Initialized then
			-- Execute custom events registered with RegisterUnitIndexEvent
			TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_INDEX])
			-- Handle TriggerRegisterUnitIndexEvent
			UnitDex__E = EVENT_UNIT_INDEX
			-- Reset so the event can occur again
			UnitDex__E = -1
		end
	end
	u = nil
	return false
end

function s__UnitDex_UnitDex__UnitDexCore___onLeave()
	local u = nil
	local i = 0
	-- Check if order is undefend.
	if s__UnitDex_Enabled and (GetIssuedOrderId() == 852056) then
		u = GetTriggerUnit()
		-- If unit was killed (not removed) then don't continue
		if GetUnitAbilityLevel(u, s__UnitDex_DETECT_LEAVE_ABILITY) ~= 0 then
			u = nil
			return false
		end
		i = GetUnitUserData(u)
		-- If unit has been indexed then deindex it
		if ((i > 0) and (i <= s__UnitDex_Counter)) and (u == s__UnitDex_Unit[i]) then
			-- Recycle the index
			s__UnitDex_List[i] = UnitDex__Index
			UnitDex__Index = i
			s__UnitDex_LastIndex = i
			-- Remove to group of indexed units
			GroupRemoveUnit(s__UnitDex_Group, u)
			-- Execute custom events without any associated triggers
			TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX])
			-- Handle TriggerRegisterUnitIndexEvent
			UnitDex__E = EVENT_UNIT_DEINDEX
			-- Remove entry
			SetUnitUserData(u, 0)
			s__UnitDex_Unit[i] = nil
			-- Decrement unit count
			s__UnitDex_Count = s__UnitDex_Count - 1
			-- Reset so the event can occur again
			UnitDex__E = -1
		end
		u = nil
	end
	return false
end

function s__UnitDex_UnitDex__UnitDexCore___onInit()
	local t = CreateTrigger()
	local i = 0
	local p = nil
	local u = nil
	local reg = CreateRegion()
	local world = GetWorldBounds()
	UnitDex__FilterEnter = Filter(s__UnitDex_UnitDex__UnitDexCore___onEnter)
	-- Begin to index units when they enter the map
	RegionAddRect(reg, world)
	TriggerRegisterEnterRegion(CreateTrigger(), reg, UnitDex__FilterEnter)
	RemoveRect(world)
	world = nil
	TriggerAddCondition(t, Filter(s__UnitDex_UnitDex__UnitDexCore___onLeave))
	UnitDex__IndexTrig[EVENT_UNIT_INDEX] = CreateTrigger()
	UnitDex__IndexTrig[EVENT_UNIT_DEINDEX] = CreateTrigger()
	while true do
		p = Player(i)
		-- Detect "undefend"
		TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_ORDER, nil)
		-- Hide the detect ability from players
		SetPlayerAbilityAvailable(p, s__UnitDex_DETECT_LEAVE_ABILITY, false)
		i = i + 1
		if i == bj_MAX_PLAYER_SLOTS then break end
	end
	TimerStart(CreateTimer(), 0, false, s__UnitDex_UnitDex__UnitDexCore___onGameStart)
end

--library UnitDex ends
--library YDTriggerSaveLoadSystem:
--#    define YDHashS2I(any)                                  YDTRIGGER_S2I(any)
--#    define YDHashH2I(any)                                  YDTRIGGER_H2I(any)
--#      define YDHashClear(handle, type, table, key)         YDTRIGGER_HC_##type##(CLEAR)(handle, I2S(table), #key)
--#      define YDHashHas(handle, type, table, key)           YDTRIGGER_HC_##type##(HAS)(handle, I2S(table), #key)
--#
--#      define YDTRIGGER_CLEAR(Type)                         FlushStored##Type
--#      define YDTRIGGER_HAS(Type)                           HaveStored##Type
--#
--#      define FlushStoredHandleDummy(gc, table, key)        FlushStoredInteger(gc, table, key)
--#      define HaveStoredHandleDummy(gc, table, key)         HaveStoredInteger(gc, table, key)
function YDTRIGGER_SET_timer(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTimerHandle(ht, table, key, h)
end

function YDTRIGGER_SET_trigger(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTriggerHandle(ht, table, key, h)
end

function YDTRIGGER_SET_unit(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveUnitHandle(ht, table, key, h)
end

function YDTRIGGER_SET_item(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveItemHandle(ht, table, key, h)
end

function YDTRIGGER_SET_group(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveGroupHandle(ht, table, key, h)
end

function YDTRIGGER_SET_player(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SavePlayerHandle(ht, table, key, h)
end

function YDTRIGGER_SET_location(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveLocationHandle(ht, table, key, h)
end

function YDTRIGGER_SET_destructable(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveDestructableHandle(ht, table, key, h)
end

function YDTRIGGER_SET_force(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveForceHandle(ht, table, key, h)
end

function YDTRIGGER_SET_rect(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveRectHandle(ht, table, key, h)
end

function YDTRIGGER_SET_region(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveRegionHandle(ht, table, key, h)
end

function YDTRIGGER_SET_sound(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveSoundHandle(ht, table, key, h)
end

function YDTRIGGER_SET_effect(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveEffectHandle(ht, table, key, h)
end

function YDTRIGGER_SET_unitpool(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveUnitPoolHandle(ht, table, key, h)
end

function YDTRIGGER_SET_itempool(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveItemPoolHandle(ht, table, key, h)
end

function YDTRIGGER_SET_quest(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveQuestHandle(ht, table, key, h)
end

function YDTRIGGER_SET_questitem(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveQuestItemHandle(ht, table, key, h)
end

function YDTRIGGER_SET_timerdialog(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTimerDialogHandle(ht, table, key, h)
end

function YDTRIGGER_SET_leaderboard(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveLeaderboardHandle(ht, table, key, h)
end

function YDTRIGGER_SET_multiboard(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveMultiboardHandle(ht, table, key, h)
end

function YDTRIGGER_SET_multiboarditem(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveMultiboardItemHandle(ht, table, key, h)
end

function YDTRIGGER_SET_trackable(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTrackableHandle(ht, table, key, h)
end

function YDTRIGGER_SET_dialog(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveDialogHandle(ht, table, key, h)
end

function YDTRIGGER_SET_button(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveButtonHandle(ht, table, key, h)
end

function YDTRIGGER_SET_texttag(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTextTagHandle(ht, table, key, h)
end

function YDTRIGGER_SET_lightning(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveLightningHandle(ht, table, key, h)
end

function YDTRIGGER_SET_image(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveImageHandle(ht, table, key, h)
end

function YDTRIGGER_SET_fogstate(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveFogStateHandle(ht, table, key, h)
end

function YDTRIGGER_SET_fogmodifier(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveFogModifierHandle(ht, table, key, h)
end

function YDTRIGGER_SET_hashtable(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveHashtableHandle(ht, table, key, h)
end

function YDTriggerSaveLoadSystem___Init()
	YDHT = InitHashtable()
	YDLOC = InitHashtable()
end

--library YDTriggerSaveLoadSystem ends
--library ZZZxPKInit:
function PK_AfterStart()
	local t = GetExpiredTimer()
	PK_LocalPlayer = GetLocalPlayer()
	PauseTimer(t)
	DestroyTimer(t)
	t = nil
end

function PK_MapInit()
	local t = CreateTimer()
	local i = 0
	local i2 = 0
	local u = nil
	local idx = __jarray(0) -- jass: integer array
	local trig = nil
	-- Установка мин и макс значений
	-- Первый индекс = бонусы
	-- Второй индекс 0 = мин 1 = макс 2 = Множитель. 3 = Сколько можно отнять (множитель).
	-- Armor
	s__PK_CSS_MinMax[(0 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(0 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(0 * 4) + 2] = 23
	s__PK_CSS_MinMax[(0 * 4) + 3] = 22
	-- Attack Speed
	s__PK_CSS_MinMax[(1 * 4) + 0] = 8192
	s__PK_CSS_MinMax[(1 * 4) + 1] = 8192
	s__PK_CSS_MinMax[(1 * 4) + 2] = 13
	s__PK_CSS_MinMax[(1 * 4) + 3] = 12
	-- Damage
	s__PK_CSS_MinMax[(2 * 4) + 0] = 1073741824
	s__PK_CSS_MinMax[(2 * 4) + 1] = 1073741824
	s__PK_CSS_MinMax[(2 * 4) + 2] = 30
	s__PK_CSS_MinMax[(2 * 4) + 3] = 29
	-- Agility
	s__PK_CSS_MinMax[(3 * 4) + 0] = 524288
	s__PK_CSS_MinMax[(3 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(3 * 4) + 2] = 23
	s__PK_CSS_MinMax[(3 * 4) + 3] = 18
	-- Intelligence
	s__PK_CSS_MinMax[(4 * 4) + 0] = 524288
	s__PK_CSS_MinMax[(4 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(4 * 4) + 2] = 23
	s__PK_CSS_MinMax[(4 * 4) + 3] = 18
	-- Strength
	s__PK_CSS_MinMax[(5 * 4) + 0] = 524288
	s__PK_CSS_MinMax[(5 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(5 * 4) + 2] = 23
	s__PK_CSS_MinMax[(5 * 4) + 3] = 18
	-- Health Regen
	s__PK_CSS_MinMax[(6 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(6 * 4) + 1] = 33554432
	s__PK_CSS_MinMax[(6 * 4) + 2] = 25
	s__PK_CSS_MinMax[(6 * 4) + 3] = 22
	-- Mana Regen
	s__PK_CSS_MinMax[(7 * 4) + 0] = 4194304
	s__PK_CSS_MinMax[(7 * 4) + 1] = 4194304
	s__PK_CSS_MinMax[(7 * 4) + 2] = 22
	s__PK_CSS_MinMax[(7 * 4) + 3] = 21
	-- Health Bonus
	s__PK_CSS_MinMax[(8 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(8 * 4) + 1] = 67108864
	s__PK_CSS_MinMax[(8 * 4) + 2] = 26
	s__PK_CSS_MinMax[(8 * 4) + 3] = 22
	-- Mana Bonus
	s__PK_CSS_MinMax[(9 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(9 * 4) + 1] = 67108864
	s__PK_CSS_MinMax[(9 * 4) + 2] = 26
	s__PK_CSS_MinMax[(9 * 4) + 3] = 22
	-- Sight Range
	s__PK_CSS_MinMax[(10 * 4) + 0] = 8192
	s__PK_CSS_MinMax[(10 * 4) + 1] = 8192
	s__PK_CSS_MinMax[(10 * 4) + 2] = 13
	s__PK_CSS_MinMax[(10 * 4) + 3] = 12
	i = 0
	while true do
		if i > 30 then break end
		if i < 10 then
			idx[i] = i
		elseif (i > 9) and (i < 35) then
			idx[i] = (97 - 48) + (i - 10)
		elseif (i > 34) and (i < 60) then
			idx[i] = (65 - 48) + (i - 35)
		end
		i = i + 1
	end
	i = 0
	while true do
		if i > 30 then break end
		if i < 27 then
			PK_CSS_AbilitiesList[(i + 8) + (30 * 8)] = FourCC("ZxE0") + idx[i]
			PK_CSS_AbilitiesList[(i + 9) + (30 * 9)] = FourCC("ZxD0") + idx[i]
		end
		if i < 26 then
			PK_CSS_AbilitiesList[(i + 6) + (30 * 6)] = FourCC("ZxJ0") + idx[i]
		end
		if i < 24 then
			PK_CSS_AbilitiesList[(i + 0) + (30 * 0)] = FourCC("ZxA0") + idx[i]
			PK_CSS_AbilitiesList[(i + 3) + (30 * 3)] = FourCC("ZxG0") + idx[i]
			PK_CSS_AbilitiesList[(i + 4) + (30 * 4)] = FourCC("ZxH0") + idx[i]
			PK_CSS_AbilitiesList[(i + 5) + (30 * 5)] = FourCC("ZxF0") + idx[i]
		end
		if i < 23 then
			PK_CSS_AbilitiesList[(i + 7) + (30 * 7)] = FourCC("ZxK0") + idx[i]
		end
		if i < 14 then
			--print("положил в массив " + I2S(i + 1 + (_PK_CSS_MaxBonusMult * 1)) + " абилку " + GetObjectName(_PK_CSS_AbilId_AttackSpeed + idx[i]))
			PK_CSS_AbilitiesList[(i + 1) + (30 * 1)] = FourCC("ZxI0") + idx[i]
			PK_CSS_AbilitiesList[(i + 10) + (30 * 10)] = FourCC("ZxC0") + idx[i]
		end
		-- (30) 1073741824 
		PK_CSS_AbilitiesList[(i + 2) + (30 * 2)] = FourCC("ZxB0") + idx[i]
		--print("В массиве под номером: " + I2S(i + (_PK_CSS_MaxBonusMult * 10) + 1) + " Абилка " + GetObjectName(PK_CSS_AbilitiesList[i + (_PK_CSS_MaxBonusMult * 10) + 1]) )
		i = i + 1
	end
	i = 0
	i2 = 1
	while true do
		if i > 30 then break end
		PK_CSS_Power[i] = i2
		i2 = i2 * 2
		i = i + 1
	end
	u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("hfoo"), 0, 0, 0.00)
	i = 0
	while true do
		if i > 30 then break end
		UnitAddAbility(u, FourCC("ZxE0") + idx[i])
		UnitAddAbility(u, FourCC("ZxD0") + idx[i])
		UnitAddAbility(u, FourCC("ZxJ0") + idx[i])
		UnitAddAbility(u, FourCC("ZxA0") + idx[i])
		UnitAddAbility(u, FourCC("ZxG0") + idx[i])
		UnitAddAbility(u, FourCC("ZxH0") + idx[i])
		UnitAddAbility(u, FourCC("ZxF0") + idx[i])
		UnitAddAbility(u, FourCC("ZxK0") + idx[i])
		UnitAddAbility(u, FourCC("ZxI0") + idx[i])
		UnitAddAbility(u, FourCC("ZxC0") + idx[i])
		UnitAddAbility(u, FourCC("ZxB0") + idx[i])
		i = i + 1
	end
	RemoveUnit(u)
	--print("SSSS")
	Trg_PK_TestCommands = CreateTrigger()
	i = 0
	while true do
		if i > bj_MAX_PLAYERS then break end
		if (GetPlayerController(Player(i)) == MAP_CONTROL_USER) and (GetPlayerSlotState(Player(i)) == PLAYER_SLOT_STATE_PLAYING) then
			TriggerRegisterPlayerUnitEvent(Trg_PK_TestCommands, Player(i), EVENT_PLAYER_UNIT_SELECTED, nil)
			TriggerRegisterPlayerChatEvent(Trg_PK_TestCommands, Player(i), "", false)
			PK_TestCommandsFog[i] = CreateFogModifierRect(Player(i), FOG_OF_WAR_VISIBLE, bj_mapInitialPlayableArea, true, false)
			FogModifierStart(PK_TestCommandsFog[i])
			PK_TestCommandsFogState[i] = true
			PK_TestCommandsUnit[i] = nil
			PK_TestCommandsControl[i] = false
		end
		i = i + 1
	end
	TriggerAddAction(Trg_PK_TestCommands, PK_TestCommandsActivate)
	DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ff00[Test commands activated]|r |cffffcc00Dont forget turn off before map release.|r\n|cffffcc00You can see list of commands by|r|cff00ff00 -testlist |r|cff00ffff1/2/3/etc|r")
	TimerStart(t, 0, false, PK_AfterStart)
	t = nil
	u = nil
end

--library ZZZxPKInit ends
--library AAAYDWEGetUnitsInRangeOfLocAllNull:
function YDWEGetUnitsInRangeOfLocAllNull(radius, whichLocation)
	return YDWEGetUnitsInRangeOfLocMatchingNull(radius, whichLocation, nil)
end

--library AAAYDWEGetUnitsInRangeOfLocAllNull ends
--library AAAYDWEGetUnitsInRectAllNull:
function YDWEGetUnitsInRectAllNull(r)
	return YDWEGetUnitsInRectMatchingNull(r, nil)
end

--library AAAYDWEGetUnitsInRectAllNull ends
--library AAAYDWEGetUnitsOfPlayerAllNull:
function YDWEGetUnitsOfPlayerAllNull(whichPlayer)
	return YDWEGetUnitsOfPlayerMatchingNull(whichPlayer, nil)
end

--library AAAYDWEGetUnitsOfPlayerAllNull ends
--library OrderType:
-- ========== API ==========
-- ========== END API ==========
-- used
-- not used
function s__OrderType__staticgetindex(orderId)
	return s__OrderType_Data[orderId - OrderType__OFFSET]
end

function s__OrderType_GetType(orderId)
	return s__OrderType_Data[orderId - OrderType__OFFSET]
end

function s__OrderType_onInit()
	if GetExpiredTimer() == nil then
		TimerStart(CreateTimer(), 0, false, s__OrderType_onInit)
		return
	end
	s__OrderType_Data[ORDER_berserk - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_defend - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_undefend - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_divineshield - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_undivineshield - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_windwalk - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unwindwalk - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_manashieldon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_manashieldoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_autodispel - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_autodispeloff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_immolation - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unimmolation - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_barkskinon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_barkskinoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_blackarrowon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_blackarrowoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_bloodluston - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_bloodlustoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_carrionscarabsinstant - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_carrionscarabson - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_carrionscarabsoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_creephealon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_creephealoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_ensnareon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_ensnareoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_faeriefireon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_faeriefireoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_flamingarrows - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unflamingarrows - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_flamingattack - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unflamingattack - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_frenzyon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_frenzyoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_frostarmoron - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_frostarmoroff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_healoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_healon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_incineratearrowoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_incineratearrowon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_innerfireon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_innerfireoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_instant - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_manaflareon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_manaflareoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_parasiteon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_parasiteoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_phaseshiftinstant - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_phaseshiftoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_phaseshifton - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_raisedeadon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_raisedeadoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_rechargeon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_rechargeoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_renewon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_renewoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_repairon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_repairoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_replenishlifeon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_replenishlifeoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_replenishon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_replenishoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_restorationon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_restorationoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_selfdestructon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_selfdestructoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_slowon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_slowoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_spellstealon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_spellstealoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_poisonarrows - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unpoisonarrows - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_vengeanceoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_vengeanceon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_webon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_weboff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_whirlwind - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot1 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot2 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot3 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot4 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot5 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot6 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot1 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot2 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot3 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot4 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot5 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot6 - OrderType__OFFSET] = s__OrderType_INSTANT
	-- ????
	s__OrderType_Data[ORDER_instant1 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_instant2 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_instant3 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_instant4 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_avatar - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unavatar - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_battleroar - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_bearform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unbearform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_etherealform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unetherealform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_metamorphosis - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_ravenform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unravenform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_roar - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_robogoblin - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unrobogoblin - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_stoneform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unstoneform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_stomp - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_thunderclap - OrderType__OFFSET] = s__OrderType_QUEUE
end

--library OrderType ends
--library RegisterNativeEvent:
-- 122 native events, unfortunatelly ids are not continuous
function s__RegisterNativeEvent__NativeEvent__staticgetindex(eventId)
	if eventId > 286 then
		return eventId - 174
	elseif eventId > 259 then
		return eventId - 165
	elseif eventId > 91 then
		return eventId - 164
	end
	return eventId
end

--Implemented from module RegisterNativeEvent__NativeEventInit:
function s__RegisterNativeEvent__NativeEvent_RegisterNativeEvent__NativeEventInit___onInit()
	s__RegisterNativeEvent__NativeEvent_table = s__TableArray__staticgetindex(122)
end

function RegisterNativeEvent__RegisterEvent(whichIndex, eventId)
	SaveInteger(Table__ht, s__RegisterNativeEvent__NativeEvent_table + s__RegisterNativeEvent__NativeEvent__staticgetindex(eventId), whichIndex, eventId)
end

function IsNativeEventRegistered(whichIndex, eventId)
	return HaveSavedInteger(Table__ht, s__RegisterNativeEvent__NativeEvent_table + s__RegisterNativeEvent__NativeEvent__staticgetindex(eventId), whichIndex)
end

function RegisterNativeEvent(whichIndex, eventId)
	if not IsNativeEventRegistered(whichIndex, eventId) then
		RegisterNativeEvent__RegisterEvent(whichIndex, eventId)
		if RegisterNativeEvent__triggers[eventId] == nil then
			RegisterNativeEvent__triggers[eventId] = CreateTrigger()
		end
		return true
	end
	return false
end

function GetNativeEventTrigger(eventId)
	return RegisterNativeEvent__triggers[eventId]
end

--library RegisterNativeEvent ends
--library VectorT:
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
--library VectorT ends
--library RegisterPlayerUnitEvent:
--textmacro instance: DEFINE_REGISTER_PLAYER_UNIT_EVENT("", "ForPlayer")
function RegisterPlayerUnitEvent(whichEvent, cb)
	local eventId = GetHandleId(whichEvent)
	local index = 0
	while true do
		if RegisterNativeEvent(index, eventId) then
			TriggerRegisterPlayerUnitEvent(RegisterNativeEvent__triggers[eventId], Player(index), whichEvent, nil)
		end
		index = index + 1
		if index == 16 then break end
	end
	TriggerAddCondition(RegisterNativeEvent__triggers[eventId], Condition(cb))
end

function RegisterPlayerUnitEventForPlayer(whichPlayer, whichEvent, cb)
	local eventId = GetHandleId(whichEvent)
	if RegisterNativeEvent(GetPlayerId(whichPlayer), eventId) then
		TriggerRegisterPlayerUnitEvent(RegisterNativeEvent__triggers[eventId], whichPlayer, whichEvent, nil)
	end
	TriggerAddCondition(RegisterNativeEvent__triggers[eventId], Condition(cb))
end

function GetPlayerUnitEventTrigger(whichEvent)
	return RegisterNativeEvent__triggers[GetHandleId(whichEvent)]
end

--end of: DEFINE_REGISTER_PLAYER_UNIT_EVENT("", "ForPlayer")
--library RegisterPlayerUnitEvent ends
--library Inventory:
--  --- API --- 
-- ==== End API ====      
-- _g suffix means global, not struct specific
-- _p suffix means private, to avoid name collision in case there is something (same) public
-- fast init, so stack/split modules work
function s__ItemSplit_SetSplitAmount(itemType, amount)
	SaveInteger(Table__ht, s__ItemSplit_table, itemType, amount)
end

function s__ItemSplit__staticgetindex(itemType)
	if HaveSavedInteger(Table__ht, s__ItemSplit_table, itemType) then
		return LoadInteger(Table__ht, s__ItemSplit_table, itemType)
	else
		return 1
	end
end

function s__ItemSplit_exists(itemType)
	return HaveSavedInteger(Table__ht, s__ItemSplit_table, itemType)
end

--Implemented from module Inventory__Init_T:
function s__ItemSplit_Inventory__Init_T___onInit()
	s__ItemSplit_table = s__Table_create()
end

--Implemented from module ItemSplitConfig:
function s__ItemSplit_ItemSplitConfig___onInit()
	-- Example for big healing potion:
	--call SetSplitAmount('pghe', 2)
end

function s__ItemStack_SetStackLimit(itemType, limit)
	SaveInteger(Table__ht, s__ItemStack_table, itemType, limit)
end

function s__ItemStack__staticgetindex(itemType)
	if HaveSavedInteger(Table__ht, s__ItemStack_table, itemType) then
		return LoadInteger(Table__ht, s__ItemStack_table, itemType)
	else
		return s__ItemStack_DEFAULT_STACK_LIMIT
	end
end

function s__ItemStack_exists(itemType)
	return HaveSavedInteger(Table__ht, s__ItemStack_table, itemType)
end

--Implemented from module Inventory__Init_T:
function s__ItemStack_Inventory__Init_T___onInit()
	s__ItemStack_table = s__Table_create()
end

--Implemented from module ItemStackConfig:
function s__ItemStack_ItemStackConfig___onInit()
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I018"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I017"), 3)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I020"), 5)
end

function s__ItemStack_isStackable(it)
	return (GetItemCharges(it) > 0) and (GetItemCharges(it) < s__ItemStack__staticgetindex(GetItemTypeId(it)))
end

-- return if item was fully stacked.
function s__ItemStack_stackItems(oldItem, newItem)
	local max = 0
	local charges_old = 0
	local charges_new = GetItemCharges(newItem)
	if ((not s__ItemStack_isStackable(oldItem) or (charges_new < 1)) or (GetItemTypeId(oldItem) ~= GetItemTypeId(newItem))) or (oldItem == nil) then
		return false
	end
	max = s__ItemStack__staticgetindex(GetItemTypeId(oldItem))
	charges_old = GetItemCharges(oldItem)
	if (charges_old + charges_new) > max then
		-- charges is too big, stack only partialy
		SetItemCharges(newItem, max - charges_old)
		SetItemCharges(oldItem, max)
		return false
	else
		-- items can completly stack, we can remove one
		SetItemCharges(oldItem, charges_old + charges_new)
		-- clean from inventory
		if sc__InventoryData_isItemOwned(newItem) then
			sc__InventoryData_removeItem(sc__InventoryData_getItemVector(newItem), newItem)
		end
		Inventory__drop_enabled_p = false
		RemoveItem(newItem)
		Inventory__drop_enabled_p = true
		return true
	end
end

--textmacro instance: DEFINE_VECTOR("", "ItemVector", "item")
--Implemented from module Alloc:
function s__ItemVector_allocate()
	local this = s__ItemVector_Alloc___recycler[0]
	if s__ItemVector_Alloc___recycler[this] == 0 then
		s__ItemVector_Alloc___recycler[0] = this + 1
	else
		s__ItemVector_Alloc___recycler[0] = s__ItemVector_Alloc___recycler[this]
	end
	return this
end

function s__ItemVector_deallocate(this)
	s__ItemVector_Alloc___recycler[this] = s__ItemVector_Alloc___recycler[0]
	s__ItemVector_Alloc___recycler[0] = this
end

function s__ItemVector_Alloc___onInit()
	s__ItemVector_Alloc___recycler[0] = 1
end

function s__ItemVector_seT(this, index, value)
	RemoveSavedHandle(Table__ht, s__ItemVector_table[this], index)
	SaveItemHandle(Table__ht, s__ItemVector_table[this], index, value)
end

function s__ItemVector_get(this, index)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], index)
end

function s__ItemVector_assert_pos(this, pos, f)
	return (pos >= 0) and (pos < s__ItemVector_length[this])
end

function s__ItemVector_assert_range(this, pos, f)
	return (pos >= 0) and (pos <= s__ItemVector_length[this])
end

function s__ItemVector__getindex(this, index)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], index)
end

function s__ItemVector__setindex(this, index, value)
	s__ItemVector_seT(this, index, value)
end

function s__ItemVector_create()
	local this = s__ItemVector_allocate()
	s__ItemVector_table[this] = s__Table_create()
	s__ItemVector_length[this] = 0
	return this
end

function s__ItemVector_empty(this)
	return s__ItemVector_length[this] == 0
end

function s__ItemVector_size(this)
	return s__ItemVector_length[this]
end

function s__ItemVector__staticgetindex(vec)
	local this = s__ItemVector_create()
	while true do
		if s__ItemVector_length[this] >= s__ItemVector_length[vec] then break end
		s__ItemVector_seT(this, s__ItemVector_length[this], LoadItemHandle(Table__ht, s__ItemVector_table[vec], s__ItemVector_length[this]))
		s__ItemVector_length[this] = s__ItemVector_length[this] + 1
	end
	return this
end

function s__ItemVector_clear(this)
	s__ItemVector_length[this] = 0
	FlushChildHashtable(Table__ht, s__ItemVector_table[this])
end

function s__ItemVector_destroy(this)
	s__ItemVector_clear(this)
	s__Table_destroy(s__ItemVector_table[this])
	s__ItemVector_table[this] = 0
	s__ItemVector_deallocate(this)
end

function s__ItemVector_front(this)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], 0)
end

function s__ItemVector_back(this)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], s__ItemVector_length[this] - 1)
end

function s__ItemVector_data(this)
	return s__ItemVector_table[this]
end

function s__ItemVector_push(this, value)
	s__ItemVector_seT(this, s__ItemVector_length[this], value)
	s__ItemVector_length[this] = s__ItemVector_length[this] + 1
	return this
end

function s__ItemVector_pop(this)
	if s__ItemVector_length[this] > 0 then
		s__ItemVector_length[this] = s__ItemVector_length[this] - 1
		RemoveSavedHandle(Table__ht, s__ItemVector_table[this], s__ItemVector_length[this])
		RemoveSavedReal(Table__ht, s__ItemVector_table[this], 0)
	end
	return this
end

function s__ItemVector_assign(this, count, value)
	if count > 0 then
		s__ItemVector_clear(this)
		while true do
			if s__ItemVector_length[this] >= count then break end
			s__ItemVector_push(this, value)
		end
	end
	return this
end

function s__ItemVector_insert(this, pos, count, value)
	local i = 0
	if s__ItemVector_assert_range(this, pos, "insert") then
		if count > 0 then
			s__ItemVector_length[this] = s__ItemVector_length[this] + count
			i = s__ItemVector_length[this] - 1
			while true do
				if i < (pos + count) then break end
				s__ItemVector_seT(this, i, LoadItemHandle(Table__ht, s__ItemVector_table[this], i - count))
				i = i - 1
			end
			i = 0
			while true do
				if i >= count then break end
				s__ItemVector_seT(this, pos + i, value)
				i = i + 1
			end
		end
	end
	return this
end

function s__ItemVector_erase(this, pos, count)
	if s__ItemVector_assert_pos(this, pos, "erase") then
		if count > 0 then
			if (pos + count) > s__ItemVector_length[this] then
				count = s__ItemVector_length[this] - pos
			end
			pos = pos + count
			while true do
				if pos >= s__ItemVector_length[this] then break end
				s__ItemVector_seT(this, pos - count, LoadItemHandle(Table__ht, s__ItemVector_table[this], pos))
				pos = pos + 1
			end
			while true do
				if count <= 0 then break end
				s__ItemVector_pop(this)
				count = count - 1
			end
		end
	end
	return this
end

--end of: DEFINE_VECTOR("", "ItemVector", "item")
--Implemented from module Inventory__Init_T:
function s__InventoryData_Inventory__Init_T___onInit()
	s__InventoryData_table = s__Table_create()
end

-- just the read the unit later, by it's id
function s__InventoryData__set_Inventory(this, i)
	s__InventoryData_inventory[this] = i
	if s__InventoryData_item[this] == 0 then
		s__InventoryData_item[this] = s__ItemVector_create()
	end
end

-- we create empty slots
function s__InventoryData_init(this, size)
	local max = s__ItemVector_length[s__InventoryData_item[this]]
	while true do
		if max > size then break end
		s__ItemVector_push(s__InventoryData_item[this], nil)
		max = max + 1
	end
end

function s__InventoryData_isItemOwned(it)
	return HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(it))
end

function s__InventoryData_hasItem(this, it)
	return LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(it)) == this
end

function s__InventoryData_getItemVector(it)
	return LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(it))
end

-- find item slot
function s__InventoryData_getItemSlot(this, it)
	if s__InventoryData_hasItem(this, it) then
		return LoadInteger(Table__ht, s__InventoryData_table, -GetHandleId(it))
	end
	return -1
end

-- find any free slot
function s__InventoryData_getFreeSlot(this)
	local max = s__ItemVector_length[s__InventoryData_item[this]] - 1
	local i = 0
	while true do
		if i > max then break end
		if LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i) == nil then
			return i
		end
		i = i + 1
	end
	return -1
end

-- find slot with same item type that is stackable
function s__InventoryData_getItemStackableSlot(this, it)
	local max = 0
	local i = 0
	local iType = 0
	if ((it == nil) or (GetItemTypeId(it) == 0)) or (GetItemCharges(it) < 1) then
		return -1
	end
	max = s__ItemVector_length[s__InventoryData_item[this]] - 1
	i = 0
	iType = GetItemTypeId(it)
	while true do
		if i > max then break end
		if ((iType == GetItemTypeId(LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i))) and s__ItemStack_isStackable(LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i))) and (it ~= LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i)) then
			return i
		end
		i = i + 1
	end
	return -1
end

-- stack item until it's used up
function s__InventoryData_stackItem(this, it)
	local slot = 0
	if (GetItemTypeId(it) == 0) or (GetItemCharges(it) < 1) then
		return false
	end
	while true do
		slot = s__InventoryData_getItemStackableSlot(this, it)
		if slot == -1 then break end
		s__ItemStack_stackItems(LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot), it)
		if GetItemTypeId(it) == 0 then
			return true
		end
	end
	return false
end

-- adds item at specific slot
function s__InventoryData_addItemAtSlot(this, it, slot)
	if (slot >= s__ItemVector_length[s__InventoryData_item[this]]) or (slot < 0) then
		return false
	end
	if LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot) ~= nil then
		sc__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot))
	end
	s__ItemVector_seT(s__InventoryData_item[this], slot, it)
	-- link data to item
	if it ~= nil then
		SaveInteger(Table__ht, s__InventoryData_table, GetHandleId(it), this)
		SaveInteger(Table__ht, s__InventoryData_table, -GetHandleId(it), slot)
		-- always hide added items
		SetItemVisible(it, false)
	end
	return true
end

-- adds item at empty slot
function s__InventoryData_addItem(this, it)
	local slot = s__InventoryData_getFreeSlot(this)
	if slot ~= -1 then
		return s__InventoryData_addItemAtSlot(this, it, slot)
	end
	return false
end

function s__InventoryData_removeItem(this, it)
	local handleId = 0
	local u = nil
	if (GetItemTypeId(it) == 0) or (it == nil) then
		return false
	end
	if s__InventoryData_hasItem(this, it) then
		handleId = GetHandleId(it)
		if not IsItemOwned(it) then
			-- only move items that are somewhere on map,
			-- else they will be dropped
			u = s__UnitDex_Unit[s__InventoryData_inventory[this]]
			SetItemVisible(it, true)
			SetItemPosition(it, GetUnitX(u), GetUnitY(u))
			u = nil
		end
		s__ItemVector_seT(s__InventoryData_item[this], LoadInteger(Table__ht, s__InventoryData_table, -handleId), nil)
		-- unlink data from item
		RemoveSavedInteger(Table__ht, s__InventoryData_table, handleId)
		RemoveSavedInteger(Table__ht, s__InventoryData_table, -handleId)
		return true
	end
	return false
end

function s__InventoryData_switchItems(this, slot1, slot2)
	local it1 = nil
	local it2 = nil
	if (((slot1 >= s__ItemVector_length[s__InventoryData_item[this]]) or (slot1 < 0)) or (slot2 >= s__ItemVector_length[s__InventoryData_item[this]])) or (slot2 < 0) then
		return false
	end
	it1 = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot1)
	it2 = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot2)
	s__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot1))
	s__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot2))
	s__InventoryData_addItemAtSlot(this, it2, slot1)
	s__InventoryData_addItemAtSlot(this, it1, slot2)
	it1 = nil
	it2 = nil
	return true
end

-- removes all items from an inventory
function s__InventoryData_flush(this)
	local i = s__ItemVector_length[s__InventoryData_item[this]] - 1
	while true do
		if i < 0 then break end
		s__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i))
		i = i - 1
	end
end

--textmacro instance: DEFINE_STRUCT_VECTOR("", "InventoryVector", "InventoryData")
function s__InventoryVector__getindex(this, index)
	return LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[this]], index)
end

function s__InventoryVector_front(this)
	return LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[this]], 0)
end

function s__InventoryVector_back(this)
	return s__IntegerVector_back(s__InventoryVector_parent[this])
end

function s__InventoryVector_create()
	local this = s__IntegerVector_create()
	s__InventoryVector_parent[this] = this
	return this
end

--end of: DEFINE_STRUCT_VECTOR("", "InventoryVector", "InventoryData")
function s__Inventory_register(bx)
	return TriggerAddCondition(s__Inventory_Handler, bx)
end

function s__Inventory_unregister(tc)
	TriggerRemoveCondition(s__Inventory_Handler, tc)
end

function s__Inventory_getInventoryAmount(this)
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		return s__IntegerVector_length[s__InventoryVector_parent[s__Inventory_inventory[this]]] - 1
	else
		return 0
	end
end

function s__Inventory_hasFreeSlot(this)
	local i = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = s__Inventory_getInventoryAmount(this)
		while true do
			if i < 0 then break end
			if s__InventoryData_getFreeSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i)) ~= -1 then
				return true
			end
			i = i - 1
		end
	end
	return false
end

-- if item is in any inventory
function s__Inventory_hasItem(this, it)
	local i = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = s__Inventory_getInventoryAmount(this)
		while true do
			if i < 0 then break end
			if s__InventoryData_hasItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) then
				return true
			end
			i = i - 1
		end
	end
	return false
end

-- has any inventory a stackable item
function s__Inventory_hasStackableItem(this, it)
	local i = 0
	if not IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) or (GetItemCharges(it) < 1) then
		return false
	end
	i = s__Inventory_getInventoryAmount(this)
	while true do
		if i < 0 then break end
		if s__InventoryData_getItemStackableSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) ~= -1 then
			return true
		end
		i = i - 1
	end
	return false
end

-- stack item with any other items in any inventory
function s__Inventory_stackItem(this, it)
	local i = 0
	local max = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = 0
		max = s__Inventory_getInventoryAmount(this)
		while true do
			if i > max then break end
			if s__InventoryData_stackItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) then
				return true
			else
				i = i + 1
			end
		end
	end
	return false
end

function s__Inventory_addItem(this, it)
	local max = 0
	local i = 0
	local slot = 0
	local u = s__UnitDex_Unit[this]
	s__Inventory_Unit = u
	s__Inventory_InitialItem = it
	s__Inventory_InitialItemId = GetItemTypeId(it)
	s__Inventory_InitialCharges = GetItemCharges(it)
	if s__Inventory_InitialCharges > 0 then
		-- try to stack with items in current inventory
		if sc__UnitInventory_stackItem(u, it) then
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
		-- try to stack with items in any inventory
		if s__Inventory_stackItem(this, it) then
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
	end
	-- item didn't stack -- try to find a free slot
	if UnitHasItem(u, it) then
		slot = sc__UnitInventory_getItemSlot(u, it)
		s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), it, slot)
		TriggerEvaluate(s__Inventory_Handler)
		u = nil
		return true
	else
		slot = sc__UnitInventory_getFreeSlot(u)
		if slot ~= -1 then
			if IsUnitInGroup(u, s__Inventory_GROUP) then
				s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), it, slot)
			end
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
	end
	-- find free slot in any inventory
	i = 0
	max = s__Inventory_getInventoryAmount(this)
	while true do
		if i > max then break end
		if s__InventoryData_addItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) then
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
		i = i + 1
	end
	if (GetItemTypeId(it) ~= 0) and (s__Inventory_InitialCharges ~= GetItemCharges(it)) then
		-- if this runs item was partialy added
		TriggerEvaluate(s__Inventory_Handler)
	else
		-- item was not added at all
	end
	u = nil
	return false
end

-- just adds a new inventory to the vector
-- "_p" because there is also such a public method to add x inventories
function s__Inventory_addInventory_p(this)
	local ID = s__InventoryData__allocate()
	s__InventoryData__set_Inventory(ID, this)
	s__IntegerVector_push(s__InventoryVector_parent[s__Inventory_inventory[this]], ID)
end

function s__Inventory_removeInventory(this, whichInventory)
	if (whichInventory < 1) or (whichInventory > s__Inventory_getInventoryAmount(this)) then
		return false
	end
	s__InventoryData_flush(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], whichInventory))
	s__ItemVector_destroy(s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], whichInventory)])
	s__IntegerVector_erase(s__InventoryVector_parent[s__Inventory_inventory[this]], whichInventory, 1)
	-- fix current inventory position
	if whichInventory == s__Inventory_vectorPos[this] then
		s__Inventory_vectorPos[this] = s__Inventory_vectorPos[this] - 1
	end
	return true
end

-- clears unit from all inventories
function s__Inventory_flush(this)
	local i = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = s__Inventory_getInventoryAmount(this)
		while true do
			if i < 0 then break end
			s__InventoryData_flush(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i))
			s__ItemVector_destroy(s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i)])
			i = i - 1
		end
		s__IntegerVector_destroy(s__InventoryVector_parent[s__Inventory_inventory[this]])
		GroupRemoveUnit(s__Inventory_GROUP, s__UnitDex_Unit[this])
		s__Inventory_vectorPos[this] = 0
		return true
	else
		return false
	end
end

function s__Inventory_apply(this)
	s__Inventory_inventory[this] = s__InventoryVector_create()
	-- immediatly create an inventory, so the
	-- current inventory can be applied
	s__Inventory_addInventory_p(this)
	s__Inventory_vectorPos[this] = 0
	GroupAddUnit(s__Inventory_GROUP, s__UnitDex_Unit[this])
end

function s__Inventory_setInventoryAmount(this, amount)
	local size = 0
	if GetUnitTypeId(s__UnitDex_Unit[this]) == 0 then
		return false
	end
	if amount < 1 then
		return s__Inventory_flush(this)
	end
	if not IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		s__Inventory_apply(this)
	end
	size = s__Inventory_getInventoryAmount(this)
	if size == amount then
		return true
	end
	if amount > size then
		-- add inventories
		while true do
			if size >= amount then break end
			s__Inventory_addInventory_p(this)
			size = size + 1
		end
	else
		-- amount < size
		-- remove inventories
		while true do
			if size <= amount then break end
			s__Inventory_removeInventory(this, size)
			size = size - 1
		end
	end
	return true
end

function s__Inventory_addInventory(this, amount)
	return s__Inventory_setInventoryAmount(this, s__Inventory_getInventoryAmount(this) + amount)
end

function s__Inventory__staticgetindex(u)
	return GetUnitUserData(u)
end

function s__Inventory_onDeindex()
	return s__Inventory_flush(s__UnitDex_LastIndex)
end

function s__Inventory_onInit()
	TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX], Filter(s__Inventory_onDeindex))
end

-- finds an other item than "it" in current inventory to stack with
function s__UnitInventory_getItemStackableSlot(u, it)
	local i = 0
	local max = 0
	local iType = 0
	local temp = nil
	if (GetItemTypeId(it) == 0) or (GetItemCharges(it) < 1) then
		return -1
	end
	max = UnitInventorySize(u)
	i = 0
	iType = GetItemTypeId(it)
	while true do
		if i >= max then break end
		temp = UnitItemInSlot(u, i)
		if ((GetItemTypeId(temp) == iType) and (it ~= temp)) and s__ItemStack_isStackable(temp) then
			temp = nil
			return i
		end
		i = i + 1
	end
	temp = nil
	return -1
end

function s__UnitInventory_getFreeSlot(u)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == nil then
			return i
		end
		i = i + 1
	end
	return -1
end

function s__UnitInventory_getItemSlot(u, it)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == it then
			return i
		end
		i = i + 1
	end
	return -1
end

-- tries to stack the item with current inventory until it's used up
function s__UnitInventory_stackItem(u, it)
	local slot = 0
	if (GetItemTypeId(it) == 0) or (GetItemCharges(it) < 1) then
		return false
	end
	while true do
		slot = s__UnitInventory_getItemStackableSlot(u, it)
		if slot == -1 then break end
		s__ItemStack_stackItems(UnitItemInSlot(u, slot), it)
		if GetItemTypeId(it) == 0 then
			return true
		end
	end
	return false
end

function s__UnitInventory_convertoToInventoryOrderId(orderId)
	return orderId - 852002
end

function s__UnitInventory__set_order_enabled(flag)
	Inventory__order_enabled_p = flag
end

-- just to save some redundancy -- used to clean next function
function s__UnitInventory_onOrder()
	local itemOrigin = nil
	local itemTarget = nil
	local slot = 0
	local charges = 0
	local stackCharges = 0
	local itemType = 0
	local slotTarget = 0
	local slotOrigin = 0
	local u = nil
	local this = 0
	local max = 0
	local i = 0
	if Inventory__order_enabled_p then
		itemOrigin = GetOrderTargetItem()
		itemType = GetItemTypeId(itemOrigin)
		slotTarget = GetIssuedOrderId() - 852002
		u = GetTriggerUnit()
		this = GetUnitUserData(u)
		if (slotTarget > -1) and (slotTarget < 6) then
			--  get slot of item that is moved.
			slotOrigin = 0
			while true do
				if UnitItemInSlot(u, slotOrigin) == itemOrigin then break end
				slotOrigin = slotOrigin + 1
			end
			charges = GetItemCharges(itemOrigin)
			-- potential split
			if slotOrigin == slotTarget then
				if charges > 1 then
					-- split
					-- we first abstractly try to split the item,
					-- so we can stack the split amount with other items
					-- without even creating a new item
					stackCharges = s__ItemSplit__staticgetindex(itemType)
					if GetItemCharges(itemOrigin) <= stackCharges then
						stackCharges = 1
					end
					SetItemCharges(itemOrigin, charges - stackCharges)
					-- try stack with current inventory
					while true do
						slot = s__UnitInventory_getItemStackableSlot(u, itemOrigin)
						if slot == -1 then break end
						itemTarget = UnitItemInSlot(u, slot)
						max = s__ItemStack__staticgetindex(GetItemTypeId(itemTarget))
						if max >= (GetItemCharges(itemTarget) + stackCharges) then
							SetItemCharges(itemTarget, GetItemCharges(itemTarget) + stackCharges)
							--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
							u = nil
							itemTarget = nil
							itemOrigin = nil
							return
							--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
						else
							stackCharges = stackCharges - (max - GetItemCharges(itemTarget))
							SetItemCharges(itemTarget, max)
						end
					end
					-- try stack with any inventory
					if IsUnitInGroup(u, s__Inventory_GROUP) then
						i = 0
						max = s__Inventory_getInventoryAmount(this)
						while true do
							if i > max then break end
							while true do
								slot = s__InventoryData_getItemStackableSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), itemOrigin)
								if slot == -1 then break end
								itemTarget = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i)]], slot)
								max = s__ItemStack__staticgetindex(GetItemTypeId(itemTarget))
								if max >= (GetItemCharges(itemTarget) + stackCharges) then
									SetItemCharges(itemTarget, GetItemCharges(itemTarget) + stackCharges)
									--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
									u = nil
									itemTarget = nil
									itemOrigin = nil
									return
									--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
								else
									stackCharges = stackCharges - (max - GetItemCharges(itemTarget))
									SetItemCharges(itemTarget, max)
								end
							end
							i = i + 1
						end
					end
					-- Item didn't stack, or did stack only partialy.
					-- We create the rest of the split and try to find a free slot
					itemTarget = CreateItem(itemType, GetUnitX(u), GetUnitY(u))
					SetItemCharges(itemTarget, stackCharges)
					-- in current incentory
					slot = s__UnitInventory_getFreeSlot(u)
					if slot ~= -1 then
						Inventory__pickup_enabled_p = false
						UnitAddItem(u, itemTarget)
						Inventory__pickup_enabled_p = true
						if IsUnitInGroup(u, s__Inventory_GROUP) then
							s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), itemTarget, slot)
						end
						--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
						u = nil
						itemTarget = nil
						itemOrigin = nil
						return
						--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
					end
					-- find free slot in any inventory
					if IsUnitInGroup(u, s__Inventory_GROUP) then
						i = 0
						max = s__Inventory_getInventoryAmount(this)
						while true do
							if i > max then break end
							if s__InventoryData_addItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), itemTarget) then
								--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
								u = nil
								itemTarget = nil
								itemOrigin = nil
								return
								--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
							end
							i = i + 1
						end
					end
					-- if this runs, the split was dropped at unit's position
				else
					-- not splitable, do nothing
				end
			else
				-- order was on other slot, try to strack
				if not s__ItemStack_stackItems(itemOrigin, UnitItemInSlot(u, slotTarget)) then
					if IsUnitInGroup(u, s__Inventory_GROUP) then
						Inventory__drop_enabled_p = false
						s__InventoryData_switchItems(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), slotOrigin, slotTarget)
						Inventory__drop_enabled_p = true
					end
				end
			end
		end
		--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
		u = nil
		itemTarget = nil
		itemOrigin = nil
		return
		--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
	end
end

function s__UnitInventory__set_pickUp_enabled(flag)
	Inventory__pickup_enabled_p = flag
end

function s__UnitInventory_onPickup()
	if Inventory__pickup_enabled_p then
		s__Inventory_addItem(GetUnitUserData(GetTriggerUnit()), GetManipulatedItem())
	end
end

function s__UnitInventory__set_drop_enabled(flag)
	Inventory__drop_enabled_p = flag
end

-- clean from inventory
function s__UnitInventory_onDrop()
	local it = nil
	if Inventory__drop_enabled_p then
		if IsUnitInGroup(GetTriggerUnit(), s__Inventory_GROUP) then
			it = GetManipulatedItem()
			if HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(it)) then
				s__InventoryData_removeItem(LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(it)), it)
			end
			it = nil
		end
	end
end

function s__UnitInventory_onInit()
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, s__UnitInventory_onOrder)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_PICKUP_ITEM, s__UnitInventory_onPickup)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DROP_ITEM, s__UnitInventory_onDrop)
end

--library Inventory ends
--library Bag:
--  --- API --- 
-- ==== End API ====
function s__Bag_register(bx)
	return TriggerAddCondition(s__Bag_Handler, bx)
end

function s__Bag_unregister(tc)
	TriggerRemoveCondition(s__Bag_Handler, tc)
end

function s__Bag_getBagAmount(u)
	return s__Inventory_getInventoryAmount(GetUnitUserData(u))
end

function s__Bag_setBagAmount(u, amount)
	local this = 0
	local size = s__Inventory_getInventoryAmount(GetUnitUserData(u))
	local i = 0
	local initCurrentBag = false
	if amount == size then
		return true
	end
	this = GetUnitUserData(u)
	initCurrentBag = false
	if amount < 1 then
		if size < 1 then
			return true
		end
		-- Remove all bags from unit
		if sc__Bag_getCurrentBag(u) ~= 0 then
			sc__Bag_setCurrentBag(u, 0)
			s__Bag_Unit = u
			TriggerEvaluate(s__Bag_Handler)
		end
		UnitRemoveAbility(u, s__Bag_ABILITY_ID)
		return s__Inventory_flush(GetUnitUserData(u))
	end
	if size > 0 then
		-- Remove some bags from unit
		if amount < size then
			if amount < sc__Bag_getCurrentBag(u) then
				sc__Bag_setCurrentBag(u, amount)
				s__Bag_Unit = u
				TriggerEvaluate(s__Bag_Handler)
			end
			while true do
				if amount >= size then break end
				s__Inventory_removeInventory(GetUnitUserData(u), size)
				size = size - 1
			end
		end
	else
		initCurrentBag = UnitAddAbility(u, s__Bag_ABILITY_ID)
	end
	s__Inventory_setInventoryAmount(GetUnitUserData(u), amount)
	while true do
		if size > amount then break end
		s__InventoryData_init(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], size), 5)
		size = size + 1
	end
	if initCurrentBag then
		-- apply current inventory to first bag
		size = UnitInventorySize(u)
		while true do
			if size < 0 then break end
			s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], 0), UnitItemInSlot(u, size), size)
			size = size - 1
		end
	end
	return true
end

function s__Bag_addBag(u, amount)
	s__Bag_setBagAmount(u, s__Inventory_getInventoryAmount(GetUnitUserData(u)) + amount)
end

function s__Bag_openInventory(u, vectorPos)
	local this = GetUnitUserData(u)
	local i = s__ItemVector_length[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], vectorPos)]] - 1
	local it = nil
	Inventory__pickup_enabled_p = false
	Inventory__order_enabled_p = false
	while true do
		if i < 0 then break end
		it = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], vectorPos)]], i)
		if it ~= nil then
			SetItemVisible(it, true)
			UnitAddItem(u, it)
			-- For safety, move item to wanted slot
			IssueTargetOrderById(u, s__Bag_SLOT_OFFSET + i, it)
		end
		it = nil
		i = i - 1
	end
	Inventory__pickup_enabled_p = true
	Inventory__order_enabled_p = true
	it = nil
end

function s__Bag_dropCurrentInventory(u)
	local i = UnitInventorySize(u)
	local it = nil
	Inventory__drop_enabled_p = false
	while true do
		if i < 0 then break end
		it = UnitItemInSlot(u, i)
		if it ~= nil then
			UnitRemoveItem(u, it)
			SetItemVisible(it, false)
		end
		i = i - 1
	end
	Inventory__drop_enabled_p = true
end

function s__Bag_getCurrentBag(u)
	if s__Inventory_getInventoryAmount(GetUnitUserData(u)) == 0 then
		return -1
	else
		return s__Inventory_vectorPos[GetUnitUserData(u)]
	end
end

function s__Bag_setCurrentBag(u, whichBag)
	if ((s__Inventory_getInventoryAmount(GetUnitUserData(u)) == 0) or not UnitAlive(u)) or (whichBag > s__Inventory_getInventoryAmount(GetUnitUserData(u))) then
		return false
	end
	if whichBag == s__Bag_getCurrentBag(u) then
		return true
	end
	s__Bag_dropCurrentInventory(u)
	s__Inventory_vectorPos[GetUnitUserData(u)] = whichBag
	s__Bag_openInventory(u, whichBag)
	return true
end

function s__Bag_onCast()
	local u = nil
	if GetSpellAbilityId() == s__Bag_ABILITY_ID then
		u = GetTriggerUnit()
		if s__Bag_getCurrentBag(u) == s__Inventory_getInventoryAmount(GetUnitUserData(u)) then
			-- open 1st bag
			s__Bag_setCurrentBag(u, 0)
		else
			-- open next bag
			s__Bag_setCurrentBag(u, s__Bag_getCurrentBag(u) + 1)
		end
		s__Bag_Unit = u
		TriggerEvaluate(s__Bag_Handler)
	end
	u = nil
end

function s__Bag_removeBag(u, whichBag)
	return s__Inventory_removeInventory(GetUnitUserData(u), whichBag)
end

function s__Bag_getItem(u, whichBag, whichSlot)
	return LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(u)]]], whichBag)]], whichSlot)
end

function s__Bag_removeItem(u, whichBag, it)
	return s__InventoryData_removeItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(u)]]], whichBag), it)
end

function s__Bag_setItem(u, it, whichBag, whichSlot)
	return s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(u)]]], whichBag), it, whichSlot)
end

function s__Bag_onInit()
	--call RegisterAnyPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CAST, function thistype.onCast)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CAST, s__Bag_onCast)
end

--library Bag ends
--library FullInventory:
--  API -- You can registder code that runs when a unit tries to add an item to a full inventory.
-- ==== End API ====      
-- set this to something close to the value inside your gameplay constants
-- ============================================================== //
function s__FullInventory_register(bx)
	return TriggerAddCondition(s__FullInventory_Handler, bx)
end

function s__FullInventory_unregister(tc)
	TriggerRemoveCondition(s__FullInventory_Handler, tc)
end

function s__FullInventory_destroy(this)
	if IsUnitInGroup(s__FullInventory_whichUnit[this], s__FullInventory_GROUP) then
		GroupRemoveUnit(s__FullInventory_GROUP, s__FullInventory_whichUnit[this])
		ReleaseTimer(s__FullInventory_clock[this])
		s__FullInventory_whichItem[this] = nil
		s__FullInventory_whichUnit[this] = nil
	end
end

-- check if item is still available to be picked up
function s__FullInventory_itemValidate(it)
	return ((GetItemTypeId(it) ~= 0) and IsItemVisible(it)) and not IsItemOwned(it)
end

-- callback perodicly checks distance from unit and item, and then adds to inventory
function s__FullInventory_callback()
	local this = LoadInteger(TimerUtils__ht, 0, GetHandleId(GetExpiredTimer()))
	if s__FullInventory_itemValidate(s__FullInventory_whichItem[this]) then
		if IsUnitInRangeXY(s__FullInventory_whichUnit[this], s__FullInventory_x[this], s__FullInventory_y[this], s__FullInventory_PICKUP_RANGE) then
			-- double check with the current x/y of the item, to ensure the item wasn't moved somewhere else, however
			if IsUnitInRangeXY(s__FullInventory_whichUnit[this], GetItemX(s__FullInventory_whichItem[this]), GetItemY(s__FullInventory_whichItem[this]), s__FullInventory_PICKUP_RANGE + 1) then
				s__Inventory_addItem(GetUnitUserData(s__FullInventory_whichUnit[this]), s__FullInventory_whichItem[this])
			end
			s__FullInventory_cancel_enabled_p = false
			IssueImmediateOrderById(s__FullInventory_whichUnit[this], ORDER_stop)
			s__FullInventory_cancel_enabled_p = true
			s__FullInventory_destroy(this)
		end
	else
		s__FullInventory_cancel_enabled_p = false
		IssueImmediateOrderById(s__FullInventory_whichUnit[this], ORDER_stop)
		s__FullInventory_cancel_enabled_p = true
		s__FullInventory_destroy(this)
	end
end

-- start periodic callback
function s__FullInventory_create(u, it)
	local this = GetUnitUserData(u)
	s__FullInventory_whichUnit[this] = u
	s__FullInventory_whichItem[this] = it
	s__FullInventory_x[this] = GetItemX(it)
	s__FullInventory_y[this] = GetItemY(it)
	s__FullInventory_cancel_enabled_p = false
	IssuePointOrderById(u, ORDER_move, s__FullInventory_x[this], s__FullInventory_y[this])
	s__FullInventory_cancel_enabled_p = true
	if not IsUnitInGroup(u, s__FullInventory_GROUP) then
		s__FullInventory_clock[this] = NewTimerEx(this)
		TimerStart(s__FullInventory_clock[this], s__FullInventory_INTERVAL, true, s__FullInventory_callback)
		GroupAddUnit(s__FullInventory_GROUP, u)
	end
	return this
end

-- kein patrol, no
function s__FullInventory_isMoveOrder(orderId)
	return (orderId == ORDER_smart) or (orderId == ORDER_move)
end

-- onTargetOrder actually
function s__FullInventory_onOrder()
	local u = GetTriggerUnit()
	local it = GetOrderTargetItem()
	if ((it ~= nil) and s__FullInventory_isMoveOrder(GetIssuedOrderId())) and (s__UnitInventory_getFreeSlot(u) == -1) then
		-- order was on item, and inventory is full
		if it ~= s__FullInventory_whichItem[GetUnitUserData(u)] then
			if IsUnitInGroup(u, s__Inventory_GROUP) then
				if s__Inventory_hasFreeSlot(GetUnitUserData(u)) or s__Inventory_hasStackableItem(GetUnitUserData(u), it) then
					-- start callback
					s__FullInventory_create(u, it)
				else
					s__FullInventory_Unit = u
					TriggerEvaluate(s__FullInventory_Handler)
				end
			elseif s__UnitInventory_getItemStackableSlot(u, it) ~= -1 then
				-- start callback
				s__FullInventory_create(u, it)
			else
				s__FullInventory_Unit = u
				TriggerEvaluate(s__FullInventory_Handler)
			end
		else
			-- targeted same item, do nothing
			-- actually we must order unit to move again,
			-- because by default it would stop, as it received a move order on an item with having ful inventory
			s__FullInventory_cancel_enabled_p = false
			IssuePointOrderById(u, ORDER_move, GetItemX(it), GetItemY(it))
			s__FullInventory_cancel_enabled_p = true
		end
	elseif IsUnitInGroup(u, s__FullInventory_GROUP) then
		-- targeted something different, stop callback
		s__FullInventory_destroy(GetUnitUserData(u))
	end
	u = nil
	it = nil
end

function s__FullInventory_onCancel()
	local u = GetTriggerUnit()
	local orderId = GetIssuedOrderId()
	local this = 0
	if (IsUnitInGroup(u, s__FullInventory_GROUP) and s__FullInventory_cancel_enabled_p) and (s__OrderType_Data[orderId - OrderType__OFFSET] ~= s__OrderType_INSTANT) then
		this = GetUnitUserData(u)
		if s__OrderType_Data[orderId - OrderType__OFFSET] == s__OrderType_QUEUE then
			s__FullInventory_dirtyTrick[this] = true
		elseif ((not s__FullInventory_dirtyTrick[this] or not (orderId == ORDER_move)) or not (GetOrderPointX() == s__FullInventory_x[this])) or (not (GetOrderPointY() == s__FullInventory_y[this]) and s__FullInventory_itemValidate(s__FullInventory_whichItem[this])) then
			s__FullInventory_dirtyTrick[this] = false
			s__FullInventory_destroy(this)
		end
	end
	u = nil
end

function s__FullInventory_onDeindex()
	if IsUnitInGroup(s__UnitDex_Unit[s__UnitDex_LastIndex], s__FullInventory_GROUP) then
		s__FullInventory_destroy(GetUnitUserData(s__UnitDex_Unit[s__UnitDex_LastIndex]))
	end
	return false
end

function s__FullInventory_onInit()
	--call RegisterAnyPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, function thistype.onCancel)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, s__FullInventory_onCancel)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_ORDER, s__FullInventory_onCancel)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DEATH, s__FullInventory_onCancel)
	TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX], Filter(s__FullInventory_onDeindex))
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, s__FullInventory_onOrder)
end

--library FullInventory ends
--===========================================================================
-- 
-- |cFF63A98DRestoria ORPG|r v0.9 Alfa
-- 
--   Warcraft III map script
--   Generated by the Warcraft III World Editor
--   Date: Tue Sep 09 02:19:00 2025
--   Map Author: ORPGamer
-- 
--===========================================================================
--***************************************************************************
--*
--*  Global Variables
--*
--***************************************************************************
function InitGlobals()
	local i = 0
	i = 0
	while true do
		if i > 7 then break end
		udg_ReviveHeroSeconds[i] = CreateTimer()
		i = i + 1
	end
	udg_UDex = 0
	udg_UDexRecycle = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_UDexNext[i] = 0
		i = i + 1
	end
	udg_UDexGen = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_UDexPrev[i] = 0
		i = i + 1
	end
	udg_UnitIndexEvent = 0
	udg_UnitIndexerEnabled = false
	udg_UDexWasted = 0
	udg_Spell_TempInt = 0
	udg_Spell_Itemlvl = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Spell_Power[i] = 0
		i = i + 1
	end
	udg_AbilityTempNumber = 0
	udg_Exp_player_group = CreateForce()
	i = 0
	while true do
		if i > 7 then break end
		udg_HeroLevel[i] = 0
		i = i + 1
	end
	udg_AzusBuff = false
	udg_Number_Total_Quest = 0
	udg_New_Quest_Message = ""
	udg_Complete_Quest_Message = ""
	udg_End_Quest_Message = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Index[i] = 0
		i = i + 1
	end
	udg_Quest_Number = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Name[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Description[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Icon[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Creep_Name[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Kills_Total[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Reward_Gold[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Reward_Lumber[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Reward_Exp[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Item_As_a_Reward[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item1[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item2[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item3[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item4[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item5[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item6[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Part[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Kills_Actual[i] = 0
		i = i + 1
	end
	udg_Kills_Message = ""
	udg_PlayerNumber = 0
	udg_ExpGain = 0
	udg_Bounty = 0
	udg_BountyExpGroup = CreateGroup()
	udg_ExpPoint = 0
	udg_ExpPointR = 0
	udg_ExpGainINT1 = 0
	udg_TempInt = 0
	udg_ExpGainINT2 = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Reward_Lvl[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_DescriptionR[i] = ""
		i = i + 1
	end
	udg_Quest_DescriptionR_End = ""
	udg_Items_Integer_1 = 0
	udg_Items_Integer_2 = 0
	udg_Items_Integer_3 = 0
	udg_Items_Variable_1 = 0
	udg_Items_Variable_2 = 0
	udg_Items_Variable_3 = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Dif[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 7 then break end
		udg_Sovuh7run[i] = 0
		i = i + 1
	end
	udg_Sovuh7runCount = 0
	udg_Respmob_time = 0
	udg_Respmob_time_level = 0
	udg_Respmob_chastota = 0
	udg_Respmob_pleer_resp_int = 0
	udg_Respmob_pleer_game_int = 0
	udg_Respmob_A = 0
	udg_Respmob_pleer_game_group = CreateForce()
	udg_Respmob_avto_unit_int = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Respmob_baza_angle[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Respmob_baza_timelife[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Respmob_baza_timer_life[i] = 0
		i = i + 1
	end
	udg_Respmob_trigger_boolean = false
	udg_Respmob_boolen_life = false
	udg_Respmob_gametime = 0
	udg_Alphabet = ""
	udg_UPPER_CASE_COLOR = ""
	udg_LOWER_CASE_COLOR = ""
	udg_OTHER_CHARS_COLOR = ""
	udg_SavePlayerName = false
	udg_HeroCount = 0
	udg_ItemCount = 0
	udg_LOAD_VALID = false
	udg_Compress = ""
	udg_Base = 0
	udg_SAVE_FAIL_REASON = ""
	udg_PreloadName = ""
	udg_SaveCount = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Save[i] = 0
		i = i + 1
	end
	udg_Code = ""
	udg_LoadCount = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Load[i] = 0
		i = i + 1
	end
	udg_RandomNumber = 0
	udg_SovuhCount = 0
	udg_IB_FloatingTextLifeTime = 0
	udg_IB_FloatingTextLifeTimeFade = 0
	udg_IB_FloatingTextSpeed = 0
	udg_MessageColor = ""
	udg_IB_WarningMessage = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_PlayerColor[i] = ""
		i = i + 1
	end
	udg_IB_Key = 0
	udg_TempPlayerGroup = CreateForce()
	udg_IB_IsOwned = false
	udg_TempForce = CreateForce()
	udg_TempGroup = CreateGroup()
	i = 0
	while true do
		if i > 1 then break end
		udg_VKSetup[i] = 0
		i = i + 1
	end
	udg_DA_Hero_Ability_Level = 0
	udg_DA_Number_of_Charges = 0
	udg_DA_Radius_Level_AoE = 0
	udg_DA_Radius_AoE = 0
	udg_DA_Base_Damage = 0
	udg_DA_Damage_Group = CreateGroup()
	udg_DA_Loop_Distance = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_MagSurce[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Rune7owner[i] = nil
		i = i + 1
	end
	udg_Recipe_Effect = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_1[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_2[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_3[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_4[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_5[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_6[i] = 0
		i = i + 1
	end
	udg_SP_Value = 0
	udg_SP_Key = 0
	udg_SP_CurrentValue = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_UnitIndexLock[i] = 0
		i = i + 1
	end
	udg_TimeOfGame = 0
	udg_ItemHeroClassCount = 0
	udg_str = ""
	udg_DmgEvN = 0
	udg_DmgEvLife = 0
	udg_DmgTypPrev = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_UnitDamageRegistered[i] = false
		i = i + 1
	end
	udg_DmgEvTimer = CreateTimer()
	i = 0
	while true do
		if i > 1 then break end
		udg_TimerGlobal[i] = CreateTimer()
		i = i + 1
	end
	udg_ID_Count = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance1[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance3[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance5[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance4[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance2[i] = 0
		i = i + 1
	end
	udg_ID_Random = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance1[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance7[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance2[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance3[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance4[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance5[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance6[i] = 0
		i = i + 1
	end
	udg_IDB_Count = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance9[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance8[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance10[i] = 0
		i = i + 1
	end
	udg_ItemLevel = 0
	udg_VKCheck = false
	i = 0
	while true do
		if i > 1 then break end
		udg_VKColors[i] = ""
		i = i + 1
	end
	udg_VKAble = false
	i = 0
	while true do
		if i > 1 then break end
		udg_VKVotes[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_VKVoted[i] = 0
		i = i + 1
	end
	udg_VKTime = CreateTimer()
	i = 0
	while true do
		if i > 1 then break end
		udg_PetShow[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_BossName[i] = ""
		i = i + 1
	end
	udg_AmatistaEggTimer = CreateTimer()
	udg_NumberofTicks = 0
	udg_CastingBarSize = 0
	udg_BarOffset = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_PlayerColors[i] = ""
		i = i + 1
	end
	udg_LoadingBarText = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_BeginCastTime[i] = 0
		i = i + 1
	end
	udg_Temp_Real = 0
	udg_TempReal = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_EndCastTime[i] = 0
		i = i + 1
	end
	udg_TempString = ""
	udg_TempBoolean = false
	udg_CastingGroup = CreateGroup()
	i = 0
	while true do
		if i > 1 then break end
		udg_BossPPL[i] = 0
		i = i + 1
	end
	udg_AmatistaShakle = 0
	udg_AmatistaShakleGroup = CreateGroup()
	i = 0
	while true do
		if i > 1 then break end
		udg_BossPhase[i] = 0
		i = i + 1
	end
	udg_damage = 0
	udg_GDD_Event = 0
	udg_GDD_Damage = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_GDD__Integers[i] = 0
		i = i + 1
	end
	udg_GDD__LeftMapGroup = CreateGroup()
	i = 0
	while true do
		if i > 1 then break end
		udg_SkillHunger[i] = 0
		i = i + 1
	end
	udg_Skill_padshii3temp = 0
	udg_PlayersCount = 0
	udg_DifficultyLife = 0
	i = 0
	while true do
		if i > 10 then break end
		udg_TeleportDT[i] = DialogCreate()
		i = i + 1
	end
	udg_HeroExp = 0
	i = 0
	while true do
		if i > 10 then break end
		udg_ItemHeroName[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 99 then break end
		udg_Channel[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 9 then break end
		udg_SpellCalcSource[i] = 0
		i = i + 1
	end
	udg_SpellPower = 0
	udg_SpellCalcResult = 0
	udg_i = 0
	udg_ISS_Param_Ability_Number = 0
	udg_ISS_Param_Item_Type_Number = 0
	udg_ISS_Param_Index = 0
	udg_DTA_TotalDamageDealt = 0
	udg_DTA_Time = 0
	udg_DTA_Interval = 0
	udg_DTA_SpecialEffect = ""
	udg_DTA_EffectAttachmentPoint = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_Integers[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_Damage[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_DamagePerInterval[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_IntervalReals[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_ReachedInterval[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_ReachedDamage[i] = 0
		i = i + 1
	end
	udg_Sample_Group = CreateGroup()
	udg_MapName = ""
	udg_LocalFiles_WarningMessage = ""
	udg_SaveShowCode = false
	udg_SaveHeroName = false
	udg_HeroXPConstant = 0
	udg_HeroXPLevelFactor = 0
	udg_HeroXPPrevLevelFactor = 0
	udg_HeroXPRequired = 0
	udg_SaveUnitMaxStat = 0
	udg_SaveUnitTypeMax = 0
	udg_SaveItemTypeMax = 0
	udg_SaveAbilityTypeMax = 0
	udg_SaveLoadEvent = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_SaveValue[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_SaveMaxValue[i] = 0
		i = i + 1
	end
	udg_SaveTempInt = 0
	udg_SaveLoadEvent_Code = ""
	udg_SaveLoad_Slot = 0
	udg_SaveTempString = ""
	udg_SaveTempReal = 0
	udg_SaveLoad_SaveToDisk = false
	udg_SaveLoad_Directory = ""
	udg_SaveLoad_Alphabet = ""
	udg_SaveLoad_CheckName = false
	udg_SaveLoad_Security = false
	udg_SaveLoad_HyphenSpace = 0
	udg_SaveLoad_SeperationChar = ""
	udg_SaveLoad_Lower = ""
	udg_SaveLoad_Number = ""
	udg_SaveLoad_Upper = ""
	udg_SaveLoad_MaxValue = 0
	udg_SaveLoad_HeroCount = 0
	udg_SaveLoad_AbilityCount = 0
	udg_SaveLoad_ItemCount = 0
	udg_SaveLoad_Full = ""
	udg_SaveLoad_Error = ""
	udg_SaveLoad_Base = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_SaveLoad_Char[i] = ""
		i = i + 1
	end
	udg_SaveLoad_Filename = ""
	udg_SaveLoad_Valid = false
	udg_AbilityLevel = 0
	udg_Bag = 0
	udg_Slot = 0
	i = 0
	while true do
		if i > 7 then break end
		udg_SaveLoad_SpotHero[i] = nil
		i = i + 1
	end
	i = 0
	while true do
		if i > 7 then break end
		udg_SaveLoad_SpotPet[i] = nil
		i = i + 1
	end
	i = 0
	while true do
		if i > 6 then break end
		udg_SkillsLevel_Index[i] = 0
		i = i + 1
	end
	udg_MultiboardPlayers = nil
	i = 0
	while true do
		if i > 7 then break end
		udg_HeroItemLevel[i] = 0
		i = i + 1
	end
	udg_MultiboardIndex = 0
	i = 0
	while true do
		if i > 5 then break end
		udg_RB_Resp_Timer[i] = CreateTimer()
		i = i + 1
	end
	udg_tempGroup = CreateGroup()
	udg_Text_Duration = 0
	udg_TextSize_dmg = 0
	udg_TextSize_spells = 0
	udg_DeathEvent = 0
	udg_DamageEvent = 0
	udg_AfterDamageEvent = 0
	udg_HEAL_THRESHOLD = 0
	udg_HEAL_CHECK_INTERVAL = 0
	udg_heal_timer = CreateTimer()
	udg_REGEN_STRENGTH_VALUE = 0
	udg_REGEN_THRESHOLD = 0
	udg_REGEN_EVENT_INTERVAL = 0
	udg_heal_exitwhen = 0
	udg_heal_count = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_indices[i] = 0
		i = i + 1
	end
	udg_heal_life = 0
	udg_heal_diff = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_lastLife[i] = 0
		i = i + 1
	end
	udg_heal_amount = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_regen[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_regen_buildup[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_regen_timeleft[i] = 0
		i = i + 1
	end
	udg_HealEvent = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_indexRef[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_inSys[i] = false
		i = i + 1
	end
	udg_heal_check = false
	udg_NextHealAmount = 0
	udg_DamageEventAmount = 0
	udg_DamageTypeExplosive = 0
	udg_DamageTypeCriticalStrike = 0
	udg_DamageTypeHeal = 0
	udg_DamageTypeReduced = 0
	udg_DamageTypeBlocked = 0
	udg_DmgEvRecursionN = 0
	udg_DamageEventPrevAmt = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_LastDmgPrevAmount[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_LastDmgValue[i] = 0
		i = i + 1
	end
	udg_IsDamageSpell = false
	i = 0
	while true do
		if i > 1 then break end
		udg_LastDmgWasSpell[i] = false
		i = i + 1
	end
	udg_DamageEventType = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_LastDmgPrevType[i] = 0
		i = i + 1
	end
	udg_DoNotClearNext = false
	udg_NextDamageOverride = false
	udg_NextDamageType = 0
	udg_LastDamageHP = 0
	udg_DmgEvStarted = false
	udg_DmgEvRunning = false
	udg_DmgEvRecursionLevel = 0
	udg_DamageEventOverride = false
	udg_DamageModifierEvent = 0
	udg_DmgEvPrevLife = 0
	udg_DamageEventsWasted = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_IsUnitAlive[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IsUnitReincarnating[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DEvRemoved[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DEvBlock[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_CargoTransportGroup[i] = CreateGroup()
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_CEvSpecial[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_CEvPrev[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_CEvNext[i] = 0
		i = i + 1
	end
	udg_CEvUnloadTimer = CreateTimer()
	i = 0
	while true do
		if i > 1 then break end
		udg_CEvBlock[i] = false
		i = i + 1
	end
	udg_CargoEvent = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_DEvList[i] = 0
		i = i + 1
	end
	udg_UnitTypeEvent = 0
	udg_DEvTimer = CreateTimer()
	udg_type_elemental = "elemental"
	udg_LevelUpSkills_dialog = DialogCreate()
	udg_Proff_count = 0
	udg_type_physical = "physical"
end

--***************************************************************************
--*
--*  Unit Item Tables
--*
--***************************************************************************
function Unit000025_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 70)
		RandomDistAddItem(-1, 30)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 1
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 2
		RandomDistReset()
		RandomDistAddItem(FourCC("I001"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000041_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I00S"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000155_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 1
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 75)
		RandomDistAddItem(-1, 25)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 2
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 3
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 4
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 25)
		RandomDistAddItem(-1, 75)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 5
		RandomDistReset()
		RandomDistAddItem(FourCC("I019"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000166_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 1
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 2
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 3
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000180_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("modt"), 1)
		RandomDistAddItem(-1, 99)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000499_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("kymn"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000513_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I002"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

--***************************************************************************
--*
--*  Destructable Objects
--*
--***************************************************************************
function CreateAllDestructables()
	local d = nil
	local t = nil
	local life = 0.0
	gg_dest_B004_12312 = CreateDestructable(FourCC("B004"), 2688.0, -6016.0, 270.000, 1.000, 0)
end

--***************************************************************************
--*
--*  Items
--*
--***************************************************************************
function CreateAllItems()
	local itemID = 0
	CreateItem(FourCC("I003"), 889.7, 5076.1)
	CreateItem(FourCC("I004"), -786.8, 1316.6)
	CreateItem(FourCC("I00E"), -10086.7, -7225.6)
	CreateItem(FourCC("I00H"), -1901.8, -6402.1)
	CreateItem(FourCC("I00L"), -10037.3, -7211.3)
	CreateItem(FourCC("I00U"), -3992.7, -4151.1)
	CreateItem(FourCC("I00V"), -2090.0, 1106.7)
	CreateItem(FourCC("I00W"), 1833.0, 641.8)
	CreateItem(FourCC("I00X"), -8644.0, -10546.1)
	CreateItem(FourCC("I00Y"), 3172.5, -15191.6)
	CreateItem(FourCC("I00Z"), -1839.2, 2351.5)
	CreateItem(FourCC("I020"), -5639.9, -13564.6)
	CreateItem(FourCC("I020"), 2454.3, 5126.8)
	CreateItem(FourCC("I020"), 2809.8, -7802.0)
	CreateItem(FourCC("I020"), 943.0, -10598.3)
	CreateItem(FourCC("I020"), -1312.4, -1565.2)
	CreateItem(FourCC("I020"), -4744.1, -5658.0)
	CreateItem(FourCC("I02D"), -9330.1, -7605.4)
	CreateItem(FourCC("gold"), 1048.2, 5074.1)
	CreateItem(FourCC("gold"), -3756.5, -12889.9)
	CreateItem(FourCC("gold"), -757.1, 1684.5)
	CreateItem(FourCC("oflg"), 21046.7, -9355.3)
end

--***************************************************************************
--*
--*  Unit Creation
--*
--***************************************************************************
--===========================================================================
function CreateBuildingsForPlayer0()
	local p = Player(0)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 480.0, 18400.0, 270.000)
end

--===========================================================================
function CreateBuildingsForPlayer1()
	local p = Player(1)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 800.0, 18400.0, 270.000)
end

--===========================================================================
function CreateBuildingsForPlayer2()
	local p = Player(2)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 1120.0, 18400.0, 270.000)
end

--===========================================================================
function CreateBuildingsForPlayer3()
	local p = Player(3)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 1440.0, 18400.0, 270.000)
end

--===========================================================================
function CreateBuildingsForPlayer4()
	local p = Player(4)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 1760.0, 18400.0, 270.000)
end

--===========================================================================
function CreateBuildingsForPlayer5()
	local p = Player(5)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 2080.0, 18400.0, 270.000)
end

--===========================================================================
function CreateBuildingsForPlayer6()
	local p = Player(6)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 2400.0, 18400.0, 270.000)
end

--===========================================================================
function CreateBuildingsForPlayer8()
	local p = Player(8)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("nwc2"), 22784.0, 14144.0, 270.000)
	u = CreateUnit(p, FourCC("nwc1"), 19008.0, 14272.0, 270.000)
	u = CreateUnit(p, FourCC("ncaw"), 23824.2, 17530.2, 215.784)
	IssueImmediateOrder(u, "unroot")
	IssueImmediateOrder(u, "root")
	u = CreateUnit(p, FourCC("hgtw"), 20160.0, 13632.0, 270.000)
	u = CreateUnit(p, FourCC("hctw"), 19712.0, 12096.0, 270.000)
	u = CreateUnit(p, FourCC("hctw"), 19648.0, 12608.0, 270.000)
	u = CreateUnit(p, FourCC("hgtw"), 20608.0, 13056.0, 270.000)
	u = CreateUnit(p, FourCC("obea"), 21952.0, 13568.0, 270.000)
	u = CreateUnit(p, FourCC("owtw"), 22592.0, 12992.0, 270.000)
	u = CreateUnit(p, FourCC("owtw"), 22016.0, 12864.0, 270.000)
	gg_unit_ncp3_0325 = CreateUnit(p, FourCC("ncp3"), -6592.0, -13504.0, 270.000)
	u = CreateUnit(p, FourCC("nbfl"), 22464.0, 13376.0, 270.000)
	u = CreateUnit(p, FourCC("owtw"), 21376.0, 13056.0, 270.000)
	u = CreateUnit(p, FourCC("ndfl"), 18496.0, 13760.0, 270.000)
	gg_unit_ncp3_0437 = CreateUnit(p, FourCC("ncp3"), -640.0, -15168.0, 270.000)
	u = CreateUnit(p, FourCC("oalt"), 96.0, -1888.0, 270.000)
	u = CreateUnit(p, FourCC("edob"), 1856.0, 384.0, 270.000)
end

--===========================================================================
function CreateUnitsForPlayer8()
	local p = Player(8)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	gg_unit_h02D_0001 = CreateUnit(p, FourCC("h02D"), 149.8, 4957.4, 213.650)
	u = CreateUnit(p, FourCC("H004"), 28253.9, 28646.8, 290.960)
	SetUnitState(u, UNIT_STATE_MANA, 35)
	SetUnitColor(u, ConvertPlayerColor(8))
	gg_unit_h01Q_0026 = CreateUnit(p, FourCC("h01Q"), -1499.3, -8976.2, 11.770)
	gg_unit_h01P_0028 = CreateUnit(p, FourCC("h01P"), -991.5, -9448.5, 77.650)
	gg_unit_h005_0030 = CreateUnit(p, FourCC("h005"), 14.5, 5204.3, 251.870)
	u = CreateUnit(p, FourCC("H000"), 23283.8, -26543.8, 275.980)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("h02E"), 809.4, 489.3, 248.970)
	u = CreateUnit(p, FourCC("H001"), 28053.0, 28496.6, 342.640)
	SetUnitState(u, UNIT_STATE_MANA, 60)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H002"), 28540.3, 28636.5, 239.150)
	SetUnitState(u, UNIT_STATE_MANA, 60)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H011"), 25353.9, -27089.3, 272.867)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("h01O"), -8856.7, -10327.2, 325.120)
	u = CreateUnit(p, FourCC("H00Q"), 28024.5, -26869.5, 265.024)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00C"), 28014.5, -26666.6, 272.521)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00L"), 29114.7, -26644.6, 270.386)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("opeo"), 25088.3, -26377.0, 273.241)
	u = CreateUnit(p, FourCC("H01A"), 26226.1, -27089.1, 273.898)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00G"), 26365.9, -26643.0, 272.575)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00Z"), 28167.2, -27097.5, 273.380)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00J"), 23910.9, -26668.9, 270.760)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00N"), 25349.3, -26871.3, 265.330)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00Y"), 25975.7, -27089.4, 283.730)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H012"), 28418.3, -27104.6, 276.188)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H003"), 23939.8, -26894.3, 271.080)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00A"), 23439.7, -26671.6, 281.460)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00M"), 23161.7, -26888.9, 267.853)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00O"), 23175.5, -27122.6, 266.518)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H014"), 23942.6, -27090.2, 270.190)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H010"), 23681.0, -27096.6, 271.692)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00U"), 26875.5, -26814.6, 268.080)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00B"), 25331.8, -26660.6, 278.596)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00F"), 24857.7, -26647.1, 265.726)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H018"), 26495.8, -27086.7, 276.818)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00P"), 23552.5, -26900.0, 272.450)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00H"), 26852.6, -26620.9, 268.269)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("nbee"), 26484.8, -26361.7, 268.076)
	u = CreateUnit(p, FourCC("nhef"), 28424.8, -26390.5, 265.007)
	u = CreateUnit(p, FourCC("H019"), 28669.3, -27096.7, 277.541)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00I"), 28794.2, -26648.0, 275.153)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00W"), 28801.1, -26863.9, 274.949)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00V"), 28418.6, -26860.4, 273.943)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00E"), 28412.3, -26627.6, 272.722)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00D"), 25998.6, -26621.6, 268.680)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("n00V"), 576.0, -9536.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H016"), 27009.4, -27096.9, 259.510)
	SetHeroLevel(u, 125, false)
	SetHeroStr(u, 58, true)
	SetHeroAgi(u, 39, true)
	SetHeroInt(u, 400, true)
	SetUnitState(u, UNIT_STATE_MANA, 675)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H001"), 23686.7, -26381.4, 266.875)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H01G"), 1309.8, 760.4, 140.990)
	SetUnitState(u, UNIT_STATE_MANA, 100095)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 1151.9, 867.3, 264.350)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("H01G"), 1008.5, 754.2, 45.244)
	SetUnitState(u, UNIT_STATE_MANA, 100095)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("H01G"), 1165.2, 1029.3, 267.364)
	SetUnitState(u, UNIT_STATE_MANA, 100095)
	SetUnitColor(u, ConvertPlayerColor(10))
	gg_unit_h02A_0101 = CreateUnit(p, FourCC("h02A"), -205.3, 5087.4, 266.790)
	u = CreateUnit(p, FourCC("h01H"), -1497.4, 1708.4, 171.410)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01H"), -1458.6, 1605.4, 182.615)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01H"), -1605.5, 1680.4, 359.265)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("H00K"), 28728.2, 28508.0, 202.760)
	SetUnitState(u, UNIT_STATE_MANA, 75)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("U004"), 28939.2, -27098.4, 270.490)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 75)
	SetUnitColor(u, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("h01H"), -1559.4, 1575.6, 0.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01J"), -1688.2, 1704.2, 5.385)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("h01J"), -1683.4, 1593.5, 15.090)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("h02F"), -1635.9, -6658.7, 34.560)
	u = CreateUnit(p, FourCC("H00X"), 25977.1, -26847.0, 288.970)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00T"), 26356.8, -26824.3, 279.940)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H017"), 26742.1, -27105.1, 266.865)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00S"), 24961.1, -26904.8, 269.551)
	SetHeroLevel(u, 35, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H015"), 24970.4, -27104.8, 264.701)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("hmpr"), 18556.3, 18477.1, 230.740)
	u = CreateUnit(p, FourCC("Hblm"), 18240.8, 18147.4, 81.535)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("hsor"), 18414.9, 18091.1, 93.019)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nmed"), 23377.8, 17509.3, 332.067)
	SetUnitState(u, UNIT_STATE_MANA, 35)
	u = CreateUnit(p, FourCC("Hpb1"), 23873.7, 17149.8, 150.107)
	SetUnitState(u, UNIT_STATE_MANA, 85)
	u = CreateUnit(p, FourCC("h01I"), -1430.1, 1746.9, 220.762)
	SetUnitColor(u, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("h01I"), -1359.4, 1656.9, 210.885)
	SetUnitColor(u, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("nvl2"), -1250.1, -599.7, 186.817)
	u = CreateUnit(p, FourCC("h01K"), -1753.9, 1409.5, 58.455)
	u = CreateUnit(p, FourCC("h01L"), -1288.6, 1427.2, 151.760)
	gg_unit_h01M_0233 = CreateUnit(p, FourCC("h01M"), 2219.5, 4479.9, 69.137)
	SetUnitColor(gg_unit_h01M_0233, ConvertPlayerColor(0))
	gg_unit_h01M_0234 = CreateUnit(p, FourCC("h01M"), 2455.5, 4865.6, 234.814)
	SetUnitColor(gg_unit_h01M_0234, ConvertPlayerColor(0))
	gg_unit_h01M_0235 = CreateUnit(p, FourCC("h01M"), 2522.8, 4615.3, 163.048)
	SetUnitColor(gg_unit_h01M_0235, ConvertPlayerColor(0))
	gg_unit_h01M_0236 = CreateUnit(p, FourCC("h01M"), 2173.0, 4833.9, 316.862)
	SetUnitColor(gg_unit_h01M_0236, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("h02G"), 626.2, 4797.6, 262.830)
	u = CreateUnit(p, FourCC("hrif"), -1.7, 3919.8, 238.462)
	u = CreateUnit(p, FourCC("hcth"), -100.0, 3770.0, 259.587)
	u = CreateUnit(p, FourCC("hcth"), -322.2, 3762.9, 269.780)
	gg_unit_h02C_0245 = CreateUnit(p, FourCC("h02C"), -447.8, 5212.1, 299.570)
	gg_unit_h02I_0246 = CreateUnit(p, FourCC("h02I"), 799.1, -6707.3, 206.433)
	u = CreateUnit(p, FourCC("uktg"), 2065.5, 5009.2, 307.720)
	gg_unit_h021_0252 = CreateUnit(p, FourCC("h021"), -861.6, 4387.3, 20.108)
	SetUnitColor(gg_unit_h021_0252, ConvertPlayerColor(2))
	gg_unit_h021_0253 = CreateUnit(p, FourCC("h021"), -1070.9, -7324.0, 177.460)
	SetUnitColor(gg_unit_h021_0253, ConvertPlayerColor(2))
	UnitAddItemToSlotById(gg_unit_h021_0253, FourCC("bzbe"), 0)
	UnitAddItemToSlotById(gg_unit_h021_0253, FourCC("sclp"), 1)
	u = CreateUnit(p, FourCC("hrif"), -448.8, 3926.0, 238.462)
	u = CreateUnit(p, FourCC("h006"), -1071.2, 5014.9, 358.550)
	u = CreateUnit(p, FourCC("H023"), 29194.2, -26856.3, 265.840)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 12312)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("emtg"), -20350.9, -10034.3, 17.909)
	u = CreateUnit(p, FourCC("npn5"), -17597.1, -8841.0, 226.170)
	u = CreateUnit(p, FourCC("nwzd"), -18466.5, -8899.8, 315.260)
	u = CreateUnit(p, FourCC("Efur"), -18009.2, -8544.3, 279.760)
	SetUnitState(u, UNIT_STATE_MANA, 90)
	u = CreateUnit(p, FourCC("enec"), -20646.3, -8794.1, 355.880)
	u = CreateUnit(p, FourCC("Hvwd"), -20596.6, -8557.3, 308.990)
	SetUnitState(u, UNIT_STATE_MANA, 75)
	u = CreateUnit(p, FourCC("Hmkg"), 19189.4, 13814.8, 221.626)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("Hpal"), 18091.2, 13691.8, 346.460)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SelectHeroSkill(u, FourCC("AHad"))
	u = CreateUnit(p, FourCC("hfoo"), 19195.3, 13545.5, 114.877)
	u = CreateUnit(p, FourCC("hfoo"), 19006.1, 13377.1, 50.616)
	u = CreateUnit(p, FourCC("hfoo"), 19445.4, 12693.6, 43.156)
	u = CreateUnit(p, FourCC("hmil"), 18205.1, 13282.0, 356.007)
	u = CreateUnit(p, FourCC("hrtt"), 18344.7, 13228.5, 96.108)
	u = CreateUnit(p, FourCC("hrtt"), 18516.2, 13151.0, 91.234)
	u = CreateUnit(p, FourCC("hpea"), 18622.5, 13183.2, 185.858)
	u = CreateUnit(p, FourCC("hpea"), 18440.8, 13276.6, 314.392)
	u = CreateUnit(p, FourCC("hmtm"), 18206.8, 14031.3, 349.595)
	u = CreateUnit(p, FourCC("hrif"), 19824.2, 12234.7, 20.776)
	u = CreateUnit(p, FourCC("hrif"), 19949.2, 12122.6, 45.141)
	u = CreateUnit(p, FourCC("hrif"), 19853.9, 12440.5, 350.016)
	u = CreateUnit(p, FourCC("Hamg"), 20086.5, 13153.7, 303.410)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SelectHeroSkill(u, FourCC("AHab"))
	u = CreateUnit(p, FourCC("hmpr"), 20276.3, 13123.2, 191.201)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("hmpr"), 20020.4, 13057.6, 28.774)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("hmpr"), 18113.6, 13541.4, 57.290)
	SetUnitState(u, UNIT_STATE_MANA, 200)
	u = CreateUnit(p, FourCC("Obla"), 22458.4, 14003.6, 303.562)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("otbk"), 23110.8, 13287.9, 164.952)
	u = CreateUnit(p, FourCC("opeo"), 21797.5, 13513.3, 24.085)
	u = CreateUnit(p, FourCC("opeo"), 22171.0, 13594.2, 169.667)
	u = CreateUnit(p, FourCC("eshd"), 17757.8, 18530.6, 353.740)
	u = CreateUnit(p, FourCC("ogru"), 22198.1, 12790.3, 175.832)
	u = CreateUnit(p, FourCC("ogru"), 21866.6, 13091.4, 234.446)
	u = CreateUnit(p, FourCC("ogru"), 21509.0, 13243.5, 255.415)
	u = CreateUnit(p, FourCC("Oshd"), 22456.9, 12943.9, 182.186)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("oshm"), 23170.3, 13610.4, 188.223)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ohwd"), 22163.7, 13252.3, 314.372)
	u = CreateUnit(p, FourCC("osp1"), 22303.1, 12938.0, 248.334)
	gg_unit_h021_0324 = CreateUnit(p, FourCC("h021"), -18748.1, -9299.1, 201.788)
	SetUnitColor(gg_unit_h021_0324, ConvertPlayerColor(2))
	UnitAddItemToSlotById(gg_unit_h021_0324, FourCC("bzbe"), 0)
	UnitAddItemToSlotById(gg_unit_h021_0324, FourCC("sclp"), 1)
	u = CreateUnit(p, FourCC("n00V"), -18272.0, -8832.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("Umal"), 23062.8, -26502.7, 264.660)
	SetUnitState(u, UNIT_STATE_MANA, 90)
	u = CreateUnit(p, FourCC("h02H"), -2076.3, 4438.3, 315.180)
	u = CreateUnit(p, FourCC("Ewrd"), 27900.5, -27093.2, 272.950)
	SetUnitState(u, UNIT_STATE_MANA, 75)
	u = CreateUnit(p, FourCC("odkt"), 24703.3, -27124.7, 272.672)
	u = CreateUnit(p, FourCC("nchw"), 24701.9, -26898.9, 278.610)
	u = CreateUnit(p, FourCC("even"), 27746.3, -26794.5, 269.198)
	u = CreateUnit(p, FourCC("espv"), 27642.0, -27028.1, 287.813)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("Ewar"), 1639.1, 601.6, 223.348)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("Edem"), 1223.1, -303.9, 76.880)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("Ekee"), 1859.7, -31.4, 165.240)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	gg_unit_h02B_0480 = CreateUnit(p, FourCC("h02B"), -439.3, 4709.6, 312.720)
	u = CreateUnit(p, FourCC("Harf"), 23407.2, -27099.6, 277.830)
	SetUnitState(u, UNIT_STATE_MANA, 85)
	gg_unit_ndog_0521 = CreateUnit(p, FourCC("ndog"), -1385.3, 227.0, 224.120)
	gg_unit_nrac_0522 = CreateUnit(p, FourCC("nrac"), -2149.9, 124.5, 266.360)
	gg_unit_nfro_0524 = CreateUnit(p, FourCC("nfro"), -1434.7, 4377.4, 290.240)
	u = CreateUnit(p, FourCC("nvil"), -1418.6, -1424.4, 62.198)
	u = CreateUnit(p, FourCC("nvlk"), -2026.3, 661.8, 132.154)
	u = CreateUnit(p, FourCC("nvlw"), -2399.6, -465.4, 323.380)
	u = CreateUnit(p, FourCC("nvk2"), -1941.7, 766.2, 319.931)
	u = CreateUnit(p, FourCC("nvlw"), -557.9, 2583.3, 342.640)
	u = CreateUnit(p, FourCC("h022"), 1401.8, -8938.5, 207.250)
	gg_unit_nech_0746 = CreateUnit(p, FourCC("nech"), 1574.9, 3043.0, 258.280)
	u = CreateUnit(p, FourCC("efon"), -1529.5, -7480.9, 231.434)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), -1804.2, -7940.0, 23.827)
	SetUnitColor(u, ConvertPlayerColor(10))
	gg_unit_h029_0757 = CreateUnit(p, FourCC("h029"), 86.3, 4601.3, 205.450)
end

--===========================================================================
function CreateNeutralHostileBuildings()
	local p = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("uzg1"), 23392.0, 8032.0, 270.000)
	u = CreateUnit(p, FourCC("uzg1"), 23840.0, 6816.0, 270.000)
	u = CreateUnit(p, FourCC("usap"), 24256.0, 7872.0, 270.000)
	u = CreateUnit(p, FourCC("o001"), -14208.0, -6912.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -11200.0, -6016.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -11328.0, -4096.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -10432.0, -4864.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -11200.0, -2752.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -12288.0, -1984.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -12480.0, -3264.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13504.0, -3968.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14656.0, -3520.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14912.0, -4480.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14016.0, -4864.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -15680.0, -4480.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -16832.0, -4352.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -16000.0, -5184.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14784.0, -6016.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -12864.0, -5760.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13312.0, -6848.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13696.0, -7872.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13760.0, -8000.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13312.0, -8384.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14656.0, -7680.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -16256.0, -6144.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -17664.0, -6272.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -18240.0, -5568.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -19392.0, -6144.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -19200.0, -4992.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -18944.0, -3712.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -18176.0, -3712.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -17792.0, -2944.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -16832.0, -2688.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -16128.0, -2048.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -15104.0, -2048.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13952.0, -1536.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
end

--===========================================================================
function CreateNeutralHostile()
	local p = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("n001"), -3349.0, -7274.7, 337.372)
	u = CreateUnit(p, FourCC("n001"), -3311.5, -7397.9, 351.890)
	u = CreateUnit(p, FourCC("n001"), -4220.4, -9680.2, 348.772)
	u = CreateUnit(p, FourCC("n001"), -3035.2, -8250.1, 132.104)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -3191.5, -8252.9, 2.050)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4669.1, -6792.6, 328.985)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n002"), -4506.4, -6712.8, 291.810)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n002"), -3958.1, -6200.1, 278.380)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -2843.0, -9601.2, 214.822)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n001"), -2726.0, -9674.6, 159.658)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n002"), -2813.4, -9845.7, 34.311)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n002"), -3987.5, -9534.5, 199.628)
	u = CreateUnit(p, FourCC("n002"), -3962.6, -9813.5, 324.810)
	u = CreateUnit(p, FourCC("n002"), -4694.8, -8457.6, 26.346)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4832.3, -8260.9, 317.416)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4883.1, -8561.9, 237.477)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4832.6, -7646.7, 14.060)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4079.0, -6079.5, 221.433)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -5084.8, -6193.6, 7.280)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4898.1, -6022.6, 307.682)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n00C"), -1681.9, -16400.2, 303.089)
	u = CreateUnit(p, FourCC("n004"), -2112.8, -13780.8, 76.950)
	IssueImmediateOrder(u, "")
	IssueImmediateOrder(u, "")
	IssueImmediateOrder(u, "")
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000025_DropItems)
	u = CreateUnit(p, FourCC("n001"), -3055.3, -11100.9, 58.328)
	u = CreateUnit(p, FourCC("n001"), -4777.2, -12054.2, 170.315)
	u = CreateUnit(p, FourCC("n00H"), -8015.7, -10091.9, 251.397)
	u = CreateUnit(p, FourCC("n001"), -2705.1, -6942.5, 276.830)
	u = CreateUnit(p, FourCC("ngst"), 2363.1, -19921.2, 244.587)
	u = CreateUnit(p, FourCC("n001"), -2957.5, -8969.4, 45.030)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n00J"), -18180.2, -2503.9, 244.959)
	u = CreateUnit(p, FourCC("n00J"), -18009.1, -2499.7, 164.141)
	gg_unit_n00F_0106 = CreateUnit(p, FourCC("n00F"), -4996.1, -11117.3, 82.288)
	u = CreateUnit(p, FourCC("n00C"), 981.2, -15510.3, 60.482)
	u = CreateUnit(p, FourCC("n00H"), -6112.5, -10149.7, 252.491)
	u = CreateUnit(p, FourCC("n009"), -7943.6, -7505.1, 264.440)
	u = CreateUnit(p, FourCC("n00D"), 364.7, -15333.8, 33.893)
	u = CreateUnit(p, FourCC("n00D"), -1615.3, -16158.4, 42.736)
	u = CreateUnit(p, FourCC("n00C"), 769.1, -14050.8, 209.867)
	u = CreateUnit(p, FourCC("n000"), -12596.3, -6105.3, 196.712)
	u = CreateUnit(p, FourCC("n00C"), -1438.1, -15999.0, 303.089)
	u = CreateUnit(p, FourCC("n00H"), -6816.2, -8640.9, 202.495)
	u = CreateUnit(p, FourCC("n009"), -2664.6, -16180.0, 174.073)
	u = CreateUnit(p, FourCC("n007"), -7774.8, -7662.1, 193.066)
	u = CreateUnit(p, FourCC("n003"), -6481.2, -15403.3, 246.396)
	u = CreateUnit(p, FourCC("n00C"), 1554.6, -14805.8, 159.548)
	u = CreateUnit(p, FourCC("n00D"), 597.1, -14144.6, 312.025)
	u = CreateUnit(p, FourCC("n00C"), 359.4, -15163.3, 188.465)
	u = CreateUnit(p, FourCC("n00C"), 869.0, -15728.8, 110.800)
	u = CreateUnit(p, FourCC("n00D"), 1400.4, -16109.9, 122.148)
	u = CreateUnit(p, FourCC("n00D"), -502.2, -17049.6, 64.536)
	u = CreateUnit(p, FourCC("n00C"), -767.2, -15352.3, 139.102)
	u = CreateUnit(p, FourCC("n00C"), -536.2, -15532.9, 235.543)
	u = CreateUnit(p, FourCC("n00C"), -64.1, -16381.6, 301.057)
	u = CreateUnit(p, FourCC("n00C"), -189.9, -16706.5, 49.594)
	u = CreateUnit(p, FourCC("n00C"), -425.4, -16749.7, 152.297)
	u = CreateUnit(p, FourCC("n00C"), -128.8, -16850.4, 303.089)
	u = CreateUnit(p, FourCC("n00D"), 2388.7, -15305.9, 55.782)
	u = CreateUnit(p, FourCC("n00C"), 2301.6, -15036.5, 111.965)
	u = CreateUnit(p, FourCC("n00C"), 2615.4, -15176.7, 325.491)
	u = CreateUnit(p, FourCC("n00C"), 3070.6, -13076.1, 189.355)
	u = CreateUnit(p, FourCC("n00C"), 1751.7, -13396.6, 172.194)
	u = CreateUnit(p, FourCC("n00C"), 1439.8, -14672.9, 218.261)
	u = CreateUnit(p, FourCC("n00C"), 1622.3, -13340.0, 174.205)
	u = CreateUnit(p, FourCC("n00C"), 1425.1, -13454.0, 331.413)
	u = CreateUnit(p, FourCC("n00C"), 2445.0, -13393.0, 338.763)
	u = CreateUnit(p, FourCC("n00D"), 3568.7, -13626.0, 172.275)
	u = CreateUnit(p, FourCC("n00G"), -9802.6, -9048.0, 47.660)
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000166_DropItems)
	u = CreateUnit(p, FourCC("n003"), -6673.9, -15455.0, 275.703)
	gg_unit_n00N_0152 = CreateUnit(p, FourCC("n00N"), 2755.7, -6603.3, 323.500)
	IssueImmediateOrder(gg_unit_n00N_0152, "bloodluston")
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, gg_unit_n00N_0152, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, gg_unit_n00N_0152, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000155_DropItems)
	u = CreateUnit(p, FourCC("n00C"), 3427.7, -13467.3, 352.364)
	u = CreateUnit(p, FourCC("n00J"), -17666.8, -3061.2, 276.732)
	u = CreateUnit(p, FourCC("n00C"), 487.8, -16714.3, 81.455)
	u = CreateUnit(p, FourCC("n003"), -7740.1, -13137.8, 10.855)
	u = CreateUnit(p, FourCC("ndrd"), -8921.1, -5298.8, 328.941)
	u = CreateUnit(p, FourCC("n009"), -3109.6, -14720.5, 334.181)
	u = CreateUnit(p, FourCC("n003"), -7822.2, -13347.9, 218.338)
	u = CreateUnit(p, FourCC("n003"), -8914.5, -13894.5, 100.759)
	u = CreateUnit(p, FourCC("n003"), -8686.4, -13984.3, 77.599)
	u = CreateUnit(p, FourCC("n006"), -7613.5, -13325.3, 146.947)
	u = CreateUnit(p, FourCC("n006"), -8909.8, -14087.8, 253.232)
	u = CreateUnit(p, FourCC("n006"), -9875.7, -15229.4, 143.475)
	u = CreateUnit(p, FourCC("n003"), -9629.9, -15122.2, 205.484)
	u = CreateUnit(p, FourCC("n003"), -9747.6, -15439.2, 243.366)
	u = CreateUnit(p, FourCC("n003"), -9119.8, -15652.6, 297.398)
	u = CreateUnit(p, FourCC("n003"), -7414.9, -15648.6, 261.285)
	u = CreateUnit(p, FourCC("n003"), -7422.1, -15804.8, 313.054)
	u = CreateUnit(p, FourCC("n006"), -7664.6, -15666.6, 139.959)
	u = CreateUnit(p, FourCC("n006"), -5498.5, -16940.4, 131.547)
	u = CreateUnit(p, FourCC("n003"), -5702.8, -16975.6, 107.616)
	u = CreateUnit(p, FourCC("n003"), -5125.7, -15660.6, 269.129)
	u = CreateUnit(p, FourCC("n003"), -6216.9, -16306.9, 333.885)
	gg_unit_n008_0180 = CreateUnit(p, FourCC("n008"), 20205.8, 638.6, 293.320)
	UnitAddItemToSlotById(gg_unit_n008_0180, FourCC("I013"), 0)
	UnitAddItemToSlotById(gg_unit_n008_0180, FourCC("I007"), 1)
	u = CreateUnit(p, FourCC("n00C"), -545.2, -15341.8, 235.543)
	u = CreateUnit(p, FourCC("n00C"), -936.9, -15311.9, 235.543)
	u = CreateUnit(p, FourCC("n00H"), -8074.6, -7626.6, 308.483)
	u = CreateUnit(p, FourCC("n009"), -2675.6, -16331.8, 175.424)
	u = CreateUnit(p, FourCC("n009"), -3954.7, -15927.9, 248.595)
	u = CreateUnit(p, FourCC("n009"), -4093.9, -15834.2, 96.243)
	u = CreateUnit(p, FourCC("n009"), -3177.5, -14855.5, 184.158)
	u = CreateUnit(p, FourCC("n00C"), -1087.6, -15487.8, 235.543)
	u = CreateUnit(p, FourCC("n009"), -4811.6, -14391.1, 93.980)
	u = CreateUnit(p, FourCC("n00H"), -8941.4, -8466.8, 70.545)
	u = CreateUnit(p, FourCC("n007"), -8945.6, -8248.0, 85.772)
	u = CreateUnit(p, FourCC("n007"), -9101.2, -8405.3, 326.701)
	u = CreateUnit(p, FourCC("n00J"), -17771.2, -3261.8, 147.408)
	u = CreateUnit(p, FourCC("n009"), -6621.9, -11778.1, 147.606)
	u = CreateUnit(p, FourCC("n009"), -6378.6, -11611.0, 200.012)
	u = CreateUnit(p, FourCC("n007"), -6571.8, -11508.4, 294.900)
	u = CreateUnit(p, FourCC("n007"), -6325.8, -9905.7, 275.755)
	u = CreateUnit(p, FourCC("n007"), -6735.8, -8828.2, 219.118)
	u = CreateUnit(p, FourCC("n002"), -2710.9, -5983.3, 303.592)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n002"), -2850.4, -6159.0, 329.910)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n00J"), -17811.4, -3141.3, 50.176)
	u = CreateUnit(p, FourCC("n00J"), -18659.1, -3356.4, 157.900)
	u = CreateUnit(p, FourCC("nane"), 1704.8, -20203.6, 305.697)
	u = CreateUnit(p, FourCC("n00J"), -18496.7, -3187.5, 11.151)
	u = CreateUnit(p, FourCC("n00J"), -18599.0, -3919.4, 249.408)
	u = CreateUnit(p, FourCC("ndrd"), -5362.7, -4387.7, 39.640)
	u = CreateUnit(p, FourCC("n001"), -1189.9, -10886.4, 58.328)
	u = CreateUnit(p, FourCC("n005"), -5097.6, -9474.3, 288.026)
	u = CreateUnit(p, FourCC("n005"), -3452.5, -11045.8, 128.302)
	u = CreateUnit(p, FourCC("n005"), -2050.4, -12430.2, 57.977)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -1718.3, -12239.8, 75.566)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -1530.6, -12390.2, 102.528)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -5173.3, -9708.1, 109.702)
	u = CreateUnit(p, FourCC("n001"), -3212.1, -11108.5, 352.496)
	u = CreateUnit(p, FourCC("n005"), -4405.7, -12006.1, 48.100)
	u = CreateUnit(p, FourCC("n007"), -7019.2, -8763.6, 14.425)
	u = CreateUnit(p, FourCC("n009"), -6428.3, -10169.3, 141.585)
	u = CreateUnit(p, FourCC("n00J"), -18856.6, -3927.8, 356.594)
	u = CreateUnit(p, FourCC("n005"), -5025.0, -6076.4, 288.026)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n00J"), -18427.6, -4768.9, 94.430)
	u = CreateUnit(p, FourCC("n00C"), -929.5, -15413.4, 106.790)
	u = CreateUnit(p, FourCC("n00J"), -19129.2, -4816.4, 92.090)
	u = CreateUnit(p, FourCC("n00J"), -19291.3, -4265.0, 45.320)
	u = CreateUnit(p, FourCC("n00J"), -19282.6, -4116.0, 92.442)
	u = CreateUnit(p, FourCC("n00J"), -18635.6, -4957.4, 175.765)
	u = CreateUnit(p, FourCC("n00J"), -18909.9, -5473.6, 34.927)
	u = CreateUnit(p, FourCC("n00J"), -20158.1, -6331.4, 247.914)
	u = CreateUnit(p, FourCC("n00J"), -20098.3, -6207.0, 39.409)
	u = CreateUnit(p, FourCC("n00J"), -19658.1, -6159.3, 288.543)
	u = CreateUnit(p, FourCC("n007"), -8068.5, -9935.5, 142.233)
	u = CreateUnit(p, FourCC("n00J"), -16980.2, -2718.0, 177.918)
	u = CreateUnit(p, FourCC("n00J"), -17074.8, -2482.6, 225.358)
	u = CreateUnit(p, FourCC("n00J"), -16227.4, -2508.4, 88.190)
	u = CreateUnit(p, FourCC("n00J"), -16020.6, -2522.5, 356.045)
	u = CreateUnit(p, FourCC("n00J"), -15393.5, -1878.8, 145.046)
	u = CreateUnit(p, FourCC("n00J"), -14986.3, -1926.5, 355.792)
	u = CreateUnit(p, FourCC("n00J"), -14852.3, -1540.3, 149.441)
	u = CreateUnit(p, FourCC("n00J"), -14800.4, -1343.0, 277.380)
	u = CreateUnit(p, FourCC("n00J"), -14668.1, -1459.0, 194.958)
	u = CreateUnit(p, FourCC("n00J"), -13776.8, -1423.8, 54.637)
	u = CreateUnit(p, FourCC("n00J"), -13004.9, -2013.5, 198.210)
	u = CreateUnit(p, FourCC("n00J"), -12783.7, -2005.5, 69.447)
	u = CreateUnit(p, FourCC("n00J"), -13369.6, -1717.0, 145.090)
	u = CreateUnit(p, FourCC("n00J"), -12277.9, -2746.1, 298.782)
	u = CreateUnit(p, FourCC("n00J"), -12400.0, -2588.0, 177.204)
	u = CreateUnit(p, FourCC("n00J"), -11316.8, -3425.2, 56.449)
	u = CreateUnit(p, FourCC("n00J"), -11111.9, -3284.8, 256.703)
	u = CreateUnit(p, FourCC("n00J"), -11021.3, -4001.0, 46.177)
	u = CreateUnit(p, FourCC("n00J"), -10833.6, -3919.6, 276.435)
	u = CreateUnit(p, FourCC("n00J"), -10907.2, -5021.9, 192.673)
	u = CreateUnit(p, FourCC("n00J"), -10679.7, -4997.2, 289.971)
	u = CreateUnit(p, FourCC("n00J"), -10980.8, -3835.6, 313.186)
	u = CreateUnit(p, FourCC("n00J"), -13008.9, -3443.9, 130.379)
	u = CreateUnit(p, FourCC("n00J"), -13131.8, -3298.9, 4.043)
	u = CreateUnit(p, FourCC("n00J"), -13831.8, -3714.7, 100.638)
	u = CreateUnit(p, FourCC("n00J"), -14008.9, -3684.5, 207.516)
	u = CreateUnit(p, FourCC("n00J"), -14042.6, -3480.6, 222.623)
	u = CreateUnit(p, FourCC("n00J"), -14767.0, -3792.3, 352.595)
	u = CreateUnit(p, FourCC("n00J"), -14840.9, -4097.5, 193.728)
	u = CreateUnit(p, FourCC("n00J"), -14953.6, -3910.8, 81.301)
	u = CreateUnit(p, FourCC("n00J"), -14147.7, -4683.6, 121.853)
	u = CreateUnit(p, FourCC("n00J"), -14191.4, -4849.5, 179.083)
	u = CreateUnit(p, FourCC("n00J"), -14493.8, -4724.9, 28.917)
	u = CreateUnit(p, FourCC("n00J"), -15878.5, -4208.3, 96.924)
	u = CreateUnit(p, FourCC("n00J"), -16121.0, -4089.7, 53.582)
	u = CreateUnit(p, FourCC("n00J"), -15749.9, -5742.3, 214.954)
	u = CreateUnit(p, FourCC("n00J"), -16797.2, -6407.4, 76.621)
	u = CreateUnit(p, FourCC("n00J"), -18828.5, -5832.8, 192.267)
	u = CreateUnit(p, FourCC("n00J"), -18888.4, -6579.7, 77.115)
	u = CreateUnit(p, FourCC("n00J"), -19062.2, -6593.7, 344.432)
	u = CreateUnit(p, FourCC("n00K"), -18550.6, -4854.7, 224.776)
	u = CreateUnit(p, FourCC("n00K"), -19026.5, -5355.5, 120.414)
	u = CreateUnit(p, FourCC("n00K"), -19157.8, -4223.2, 150.221)
	u = CreateUnit(p, FourCC("n00K"), -18735.7, -4021.2, 330.226)
	u = CreateUnit(p, FourCC("n00K"), -18704.7, -3131.4, 106.175)
	u = CreateUnit(p, FourCC("n00K"), -18101.7, -2691.0, 3.505)
	u = CreateUnit(p, FourCC("n00K"), -17201.2, -3196.0, 187.487)
	u = CreateUnit(p, FourCC("n00K"), -17178.2, -2602.2, 307.275)
	u = CreateUnit(p, FourCC("n00K"), -16201.4, -2263.9, 5.999)
	u = CreateUnit(p, FourCC("n00K"), -15255.6, -1950.7, 167.569)
	u = CreateUnit(p, FourCC("n00K"), -14691.8, -1640.4, 278.512)
	u = CreateUnit(p, FourCC("n00K"), -13668.7, -1606.0, 51.242)
	u = CreateUnit(p, FourCC("n00K"), -12718.5, -2163.6, 327.776)
	u = CreateUnit(p, FourCC("n00K"), -12515.4, -2844.8, 226.809)
	u = CreateUnit(p, FourCC("n00K"), -11315.9, -3228.8, 346.475)
	u = CreateUnit(p, FourCC("n00K"), -10754.3, -5128.6, 69.842)
	u = CreateUnit(p, FourCC("n00K"), -13864.0, -3529.3, 74.676)
	u = CreateUnit(p, FourCC("n00K"), -14404.8, -4866.6, 185.762)
	u = CreateUnit(p, FourCC("n00K"), -16000.4, -4288.1, 280.457)
	u = CreateUnit(p, FourCC("n00K"), -16565.4, -6303.9, 176.973)
	u = CreateUnit(p, FourCC("n00K"), -16660.4, -6525.4, 165.580)
	u = CreateUnit(p, FourCC("n00K"), -18702.4, -5602.8, 19.666)
	u = CreateUnit(p, FourCC("n00K"), -19101.4, -6436.8, 53.813)
	u = CreateUnit(p, FourCC("n00K"), -19903.1, -6444.0, 226.084)
	u = CreateUnit(p, FourCC("n00K"), -19985.4, -5896.1, 184.631)
	u = CreateUnit(p, FourCC("n00K"), -17003.6, -6740.2, 255.550)
	u = CreateUnit(p, FourCC("n00K"), -15675.3, -5875.4, 91.310)
	u = CreateUnit(p, FourCC("n00K"), -15479.2, -5766.8, 130.302)
	u = CreateUnit(p, FourCC("n00J"), -14633.2, -6251.0, 236.894)
	u = CreateUnit(p, FourCC("n00J"), -14493.0, -6499.0, 357.198)
	u = CreateUnit(p, FourCC("n00K"), -14723.3, -6472.8, 68.161)
	u = CreateUnit(p, FourCC("n00K"), -14896.3, -7612.7, 223.754)
	u = CreateUnit(p, FourCC("n00K"), -15004.2, -7475.2, 276.348)
	u = CreateUnit(p, FourCC("n00J"), -14640.7, -7394.1, 161.295)
	u = CreateUnit(p, FourCC("n00J"), -14781.4, -7203.4, 314.471)
	u = CreateUnit(p, FourCC("n00J"), -12680.3, -6328.9, 251.166)
	u = CreateUnit(p, FourCC("n00J"), -12326.0, -6137.5, 317.591)
	u = CreateUnit(p, FourCC("n00K"), -12321.0, -5923.5, 44.232)
	u = CreateUnit(p, FourCC("n00K"), -12606.7, -5870.4, 189.190)
	gg_unit_n00I_0434 = CreateUnit(p, FourCC("n00I"), -29447.0, 29309.2, 284.790)
	u = CreateUnit(p, FourCC("n006"), -6659.5, -15268.4, 139.959)
	u = CreateUnit(p, FourCC("n00J"), -10840.8, -6195.9, 192.673)
	u = CreateUnit(p, FourCC("n00J"), -10658.9, -6231.1, 289.971)
	u = CreateUnit(p, FourCC("n00K"), -10940.0, -6360.7, 69.842)
	u = CreateUnit(p, FourCC("ndrw"), -6326.6, -4616.7, 292.696)
	u = CreateUnit(p, FourCC("ndrw"), -6082.2, -4968.7, 224.809)
	u = CreateUnit(p, FourCC("ndrs"), -6213.8, -5836.9, 48.308)
	u = CreateUnit(p, FourCC("ndrf"), -6037.4, -5663.3, 206.681)
	u = CreateUnit(p, FourCC("n00C"), 1537.9, -15933.7, 139.102)
	u = CreateUnit(p, FourCC("ncnk"), 13368.3, 13357.5, 195.180)
	u = CreateUnit(p, FourCC("nfov"), -18042.2, -15799.0, 15.730)
	u = CreateUnit(p, FourCC("nsw3"), -17870.8, -12911.3, 23.250)
	u = CreateUnit(p, FourCC("ngh2"), -11900.0, -8566.9, 184.213)
	SetUnitState(u, UNIT_STATE_MANA, 400)
	u = CreateUnit(p, FourCC("ngh2"), -12183.4, -8659.5, 57.658)
	SetUnitState(u, UNIT_STATE_MANA, 400)
	u = CreateUnit(p, FourCC("ndqp"), -13374.8, -10997.4, 1.090)
	u = CreateUnit(p, FourCC("njgb"), 4708.7, 88.7, 237.593)
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000499_DropItems)
	u = CreateUnit(p, FourCC("n00H"), -440.0, -6092.2, 160.680)
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000041_DropItems)
	u = CreateUnit(p, FourCC("ndrf"), -6357.7, -5691.5, 324.161)
	u = CreateUnit(p, FourCC("ndrf"), -6164.7, -4677.7, 124.578)
	u = CreateUnit(p, FourCC("ndrf"), -7632.2, -4692.5, 281.204)
	u = CreateUnit(p, FourCC("ndrf"), -7927.6, -4911.6, 126.643)
	u = CreateUnit(p, FourCC("ndrw"), -7938.3, -4703.0, 36.289)
	u = CreateUnit(p, FourCC("ndrw"), -8941.3, -5470.0, 240.839)
	u = CreateUnit(p, FourCC("ndrw"), -9026.0, -5304.1, 291.641)
	u = CreateUnit(p, FourCC("njg1"), 3631.2, -2447.7, 337.741)
	u = CreateUnit(p, FourCC("njg1"), 3966.3, -2290.9, 341.817)
	u = CreateUnit(p, FourCC("njg1"), 3746.3, -2134.6, 104.417)
	u = CreateUnit(p, FourCC("njg1"), 2933.1, -3294.7, 51.187)
	u = CreateUnit(p, FourCC("njg1"), 3095.7, -3685.2, 27.038)
	u = CreateUnit(p, FourCC("njg1"), 2515.3, -3437.3, 139.706)
	u = CreateUnit(p, FourCC("njg1"), 954.7, -3679.1, 283.588)
	u = CreateUnit(p, FourCC("njg1"), 643.5, -3333.3, 328.870)
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000180_DropItems)
	u = CreateUnit(p, FourCC("n009"), -5189.5, -14546.3, 39.047)
	u = CreateUnit(p, FourCC("n005"), -1241.9, -10665.4, 128.302)
	u = CreateUnit(p, FourCC("n001"), -1484.9, -10754.2, 352.496)
	u = CreateUnit(p, FourCC("ngh2"), -11970.5, -10913.0, 132.785)
	u = CreateUnit(p, FourCC("ngh2"), -11756.1, -10875.5, 169.510)
	u = CreateUnit(p, FourCC("ngh2"), -11914.8, -9841.2, 241.553)
	u = CreateUnit(p, FourCC("ngh2"), -10768.2, -11835.4, 207.560)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -11863.0, -13447.9, 278.874)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -12026.0, -13324.3, 276.589)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -12191.0, -14695.3, 327.117)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -12396.6, -14774.9, 347.464)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -13713.6, -13054.9, 290.751)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -13669.5, -13308.7, 300.057)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -14022.4, -13091.6, 348.530)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -15191.9, -12640.6, 285.203)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -15160.5, -12371.7, 116.063)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -16975.8, -12179.1, 351.474)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -17072.0, -12009.8, 104.055)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -16708.5, -13594.5, 92.244)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -16539.5, -13676.4, 28.291)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -16729.1, -14899.9, 143.453)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -16374.5, -14990.5, 130.522)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -14288.7, -15701.0, 151.352)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -14406.7, -15465.5, 339.839)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -14349.2, -16994.2, 7.823)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -14002.5, -16889.7, 172.480)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -13980.9, -18104.2, 32.125)
	u = CreateUnit(p, FourCC("ngh2"), -14205.9, -18177.3, 116.975)
	u = CreateUnit(p, FourCC("ngh2"), -15557.0, -15917.9, 113.283)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -15706.5, -15747.1, 143.815)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -16012.0, -15930.8, 207.329)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ndmu"), -12260.5, -14863.9, 21.633)
	u = CreateUnit(p, FourCC("ndmu"), -12075.3, -13448.3, 61.602)
	u = CreateUnit(p, FourCC("ndmu"), -11738.8, -13264.7, 131.444)
	u = CreateUnit(p, FourCC("ndmu"), -13863.8, -13326.4, 34.872)
	u = CreateUnit(p, FourCC("ndmu"), -13645.5, -13155.7, 300.134)
	u = CreateUnit(p, FourCC("ndmu"), -14943.6, -12576.8, 176.863)
	u = CreateUnit(p, FourCC("ndmu"), -17224.8, -12176.2, 338.005)
	u = CreateUnit(p, FourCC("ndmu"), -16896.6, -11977.2, 283.961)
	u = CreateUnit(p, FourCC("ndmu"), -16699.9, -13772.9, 334.104)
	u = CreateUnit(p, FourCC("ndmu"), -16574.1, -13885.2, 24.951)
	u = CreateUnit(p, FourCC("ndmu"), -16515.6, -14904.6, 99.506)
	u = CreateUnit(p, FourCC("ndmu"), -16627.4, -15108.4, 103.626)
	u = CreateUnit(p, FourCC("ndmu"), -15736.1, -16016.0, 67.063)
	u = CreateUnit(p, FourCC("ndmu"), -14470.3, -15785.3, 45.232)
	u = CreateUnit(p, FourCC("ndmu"), -14155.4, -15485.2, 148.342)
	u = CreateUnit(p, FourCC("ndmu"), -14177.7, -16871.6, 349.277)
	u = CreateUnit(p, FourCC("ndmu"), -13908.1, -17083.2, 207.758)
	u = CreateUnit(p, FourCC("ndmu"), -10874.2, -11882.4, 357.319)
	u = CreateUnit(p, FourCC("ndmu"), -10896.9, -11733.5, 303.001)
	u = CreateUnit(p, FourCC("ndmu"), -12096.8, -9973.8, 345.805)
	u = CreateUnit(p, FourCC("ndmu"), -12194.4, -9658.9, 61.987)
	u = CreateUnit(p, FourCC("ndmu"), -11604.5, -10893.4, 129.950)
	u = CreateUnit(p, FourCC("ndmu"), -11889.9, -10771.4, 309.538)
	u = CreateUnit(p, FourCC("ndmu"), -11995.2, -8793.2, 118.601)
	u = CreateUnit(p, FourCC("n003"), -9209.1, -12780.9, 10.855)
	u = CreateUnit(p, FourCC("n006"), -9368.3, -12716.6, 146.947)
	u = CreateUnit(p, FourCC("n009"), -5042.1, -14583.0, 35.547)
	gg_unit_n00E_0787 = CreateUnit(p, FourCC("n00E"), 22610.6, 2090.6, 332.632)
	u = CreateUnit(p, FourCC("n006"), -9012.4, -12668.6, 146.947)
	u = CreateUnit(p, FourCC("n007"), -2914.1, -14588.3, 197.840)
	u = CreateUnit(p, FourCC("n007"), -3892.9, -15695.3, 105.890)
	u = CreateUnit(p, FourCC("n007"), -2785.2, -16408.7, 80.595)
	gg_unit_nina_0795 = CreateUnit(p, FourCC("nina"), -27775.8, 29283.8, 274.080)
end

--===========================================================================
function CreateNeutralPassiveBuildings()
	local p = Player(PLAYER_NEUTRAL_PASSIVE)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("emow"), -1760.0, -6496.0, 270.000)
	SetUnitState(u, UNIT_STATE_MANA, 10)
	u = CreateUnit(p, FourCC("n00M"), -1728.0, 3008.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("n016"), -9408.0, -3968.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(11))
	u = CreateUnit(p, FourCC("n018"), -1984.0, 2688.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("n00B"), -64.0, -8064.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("ncap"), -15160.5, 2969.0, 270.000)
	IssueImmediateOrder(u, "unroot")
	u = CreateUnit(p, FourCC("nfgo"), 19840.0, -11200.0, 270.000)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n00T"), -3904.0, -4096.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(11))
	gg_unit_n00U_0525 = CreateUnit(p, FourCC("n00U"), 1728.0, 3008.0, 270.000)
	SetUnitColor(gg_unit_n00U_0525, ConvertPlayerColor(11))
	u = CreateUnit(p, FourCC("ngob"), 19648.0, -5888.0, 270.000)
	u = CreateUnit(p, FourCC("nbsm"), 23552.0, -11840.0, 270.000)
	u = CreateUnit(p, FourCC("nshr"), 22272.0, -5504.0, 270.000)
	gg_unit_n00Q_0775 = CreateUnit(p, FourCC("n00Q"), -1216.0, 192.0, 270.000)
	SetUnitColor(gg_unit_n00Q_0775, ConvertPlayerColor(8))
	gg_unit_n00R_0776 = CreateUnit(p, FourCC("n00R"), -2240.0, 128.0, 270.000)
	SetUnitColor(gg_unit_n00R_0776, ConvertPlayerColor(8))
	gg_unit_n00S_0777 = CreateUnit(p, FourCC("n00S"), -1344.0, 4288.0, 270.000)
	SetUnitColor(gg_unit_n00S_0777, ConvertPlayerColor(11))
end

--===========================================================================
function CreateNeutralPassive()
	local p = Player(PLAYER_NEUTRAL_PASSIVE)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("h01R"), 3922.7, -12433.2, 239.290)
	u = CreateUnit(p, FourCC("ewsp"), -1808.5, -6371.6, 228.578)
	u = CreateUnit(p, FourCC("hrdh"), 1067.5, -6820.0, 182.852)
	u = CreateUnit(p, FourCC("ewsp"), -1878.1, -6605.5, 177.248)
	u = CreateUnit(p, FourCC("ewsp"), -1458.0, -6738.2, 114.404)
	u = CreateUnit(p, FourCC("h007"), -67.9, -1819.1, 156.406)
	gg_unit_h02J_0161 = CreateUnit(p, FourCC("h02J"), 23680.3, 28378.5, 221.529)
	SetUnitColor(gg_unit_h02J_0161, ConvertPlayerColor(0))
	gg_unit_h009_0164 = CreateUnit(p, FourCC("h009"), 21441.7, -365.4, 258.397)
	u = CreateUnit(p, FourCC("U000"), 12602.0, 21680.5, 273.210)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 12312)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("ucs3"), -15199.7, 2763.2, 80.543)
	u = CreateUnit(p, FourCC("Hamg"), -6473.2, -18069.0, 38.990)
	SetUnitState(u, UNIT_STATE_MANA, 95)
	u = CreateUnit(p, FourCC("h01N"), -1884.5, 4640.6, 79.852)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01N"), -1741.5, 4597.2, 94.406)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01N"), -1983.5, 4618.1, 72.594)
	SetUnitColor(u, ConvertPlayerColor(12))
	gg_unit_h02J_0254 = CreateUnit(p, FourCC("h02J"), 21522.5, 28178.0, 191.909)
	SetUnitColor(gg_unit_h02J_0254, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("ucs1"), -15550.6, 2979.5, 357.163)
	gg_unit_h02J_0272 = CreateUnit(p, FourCC("h02J"), 19386.9, 28208.3, 224.864)
	SetUnitColor(gg_unit_h02J_0272, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("ucs1"), -14890.1, 2976.9, 183.384)
	u = CreateUnit(p, FourCC("nmed"), -3600.7, -13085.0, 285.260)
	SetUnitState(u, UNIT_STATE_MANA, 35)
	u = CreateUnit(p, FourCC("h008"), -6602.8, -3393.3, 217.110)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_077), GetRectCenterY(gg_rct_Rect_077))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("h008"), -9754.3, 2184.1, 294.520)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_080), GetRectCenterY(gg_rct_Rect_080))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("h008"), -7945.3, 1316.2, 266.310)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_078), GetRectCenterY(gg_rct_Rect_078))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("h008"), -10690.5, 3365.4, 195.080)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_079), GetRectCenterY(gg_rct_Rect_079))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("h008"), -16868.4, 3812.8, 116.910)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_081), GetRectCenterY(gg_rct_Rect_081))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("h008"), -11160.3, 752.3, 167.610)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_082), GetRectCenterY(gg_rct_Rect_082))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("uloc"), -15386.3, 3210.4, 311.297)
	u = CreateUnit(p, FourCC("uloc"), -15052.9, 2933.2, 166.524)
	u = CreateUnit(p, FourCC("uloc"), -15265.2, 2986.4, 345.276)
	u = CreateUnit(p, FourCC("uloc"), -15135.9, 3190.6, 262.357)
	u = CreateUnit(p, FourCC("uloc"), -15209.8, 2778.4, 76.714)
	u = CreateUnit(p, FourCC("uloc"), -14974.6, 2826.4, 145.102)
	u = CreateUnit(p, FourCC("ucs2"), -15038.6, 2818.3, 131.529)
	u = CreateUnit(p, FourCC("osw1"), -180.3, -1990.0, 132.690)
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000513_DropItems)
	u = CreateUnit(p, FourCC("ucs2"), -15366.9, 2839.4, 31.194)
	u = CreateUnit(p, FourCC("ucs2"), -15367.0, 3033.2, 340.058)
	u = CreateUnit(p, FourCC("ucs2"), -14841.4, 3101.5, 203.426)
	u = CreateUnit(p, FourCC("ucs2"), -15027.3, 2663.3, 115.142)
	gg_unit_h02J_0462 = CreateUnit(p, FourCC("h02J"), 17304.3, 28387.9, 181.236)
	SetUnitColor(gg_unit_h02J_0462, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("ucsB"), -14977.0, 3086.3, 213.525)
	u = CreateUnit(p, FourCC("nvde"), 17662.1, -1086.3, 29.060)
	u = CreateUnit(p, FourCC("ucsB"), -14899.6, 2911.9, 169.683)
	u = CreateUnit(p, FourCC("H023"), 11845.7, 21606.3, 265.845)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 12312)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("ucsB"), -15345.2, 2739.9, 51.039)
	u = CreateUnit(p, FourCC("ucsB"), -15474.0, 3125.5, 331.758)
	u = CreateUnit(p, FourCC("ucs3"), -15043.2, 3144.6, 236.111)
	u = CreateUnit(p, FourCC("nlur"), 21178.9, -6056.5, 51.864)
	u = CreateUnit(p, FourCC("nbdo"), 20054.6, -5676.2, 206.976)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nbds"), 19365.2, -5603.2, 314.565)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nbdw"), 19661.1, -6326.2, 94.379)
	u = CreateUnit(p, FourCC("nbal"), 22543.7, -6267.6, 268.963)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nfgt"), 19571.9, -11087.0, 336.182)
	u = CreateUnit(p, FourCC("nech"), 1197.7, -6664.9, 348.640)
	u = CreateUnit(p, FourCC("nech"), 1264.4, -6712.0, 9.569)
	u = CreateUnit(p, FourCC("necr"), -102.5, -6870.3, 60.734)
	u = CreateUnit(p, FourCC("nfgt"), 20072.8, -11152.3, 191.467)
	u = CreateUnit(p, FourCC("npn5"), 21180.8, -5798.8, 270.770)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("npn6"), 21377.0, -6207.5, 140.717)
	u = CreateUnit(p, FourCC("npn4"), 20972.1, -6125.5, 19.655)
	u = CreateUnit(p, FourCC("nfgt"), 20061.9, -11383.7, 141.707)
	u = CreateUnit(p, FourCC("nfgt"), 19615.1, -11351.0, 34.747)
	u = CreateUnit(p, FourCC("nfgt"), 19840.2, -11475.2, 91.940)
	u = CreateUnit(p, FourCC("nfgt"), 19839.2, -10988.3, 267.774)
	u = CreateUnit(p, FourCC("nrac"), 1232.3, -5979.6, 62.657)
	u = CreateUnit(p, FourCC("ndog"), 710.7, -6619.8, 258.395)
	u = CreateUnit(p, FourCC("nlv2"), 20872.5, -6253.5, 33.167)
	u = CreateUnit(p, FourCC("nlv1"), 20994.1, -5987.8, 341.935)
	u = CreateUnit(p, FourCC("nlv3"), 20833.8, -6042.9, 358.879)
	u = CreateUnit(p, FourCC("ntor"), 21135.9, -5592.1, 89.596)
	u = CreateUnit(p, FourCC("ngst"), 21508.0, -6099.1, 171.334)
	u = CreateUnit(p, FourCC("ngrk"), 21274.6, -6309.9, 109.161)
	u = CreateUnit(p, FourCC("nfa2"), 22529.9, -10296.0, 183.312)
	u = CreateUnit(p, FourCC("nfa1"), 22817.6, -10581.0, 86.905)
	u = CreateUnit(p, FourCC("nfac"), 22468.9, -10631.4, 145.628)
	u = CreateUnit(p, FourCC("ncg3"), 22812.8, -10320.1, 69.590)
	u = CreateUnit(p, FourCC("ncg3"), 22968.9, -10390.5, 227.567)
	u = CreateUnit(p, FourCC("ncg3"), 22988.8, -10723.1, 129.159)
	u = CreateUnit(p, FourCC("ncg3"), 22654.4, -10690.7, 237.927)
	u = CreateUnit(p, FourCC("ncg3"), 22533.1, -10933.4, 274.568)
	u = CreateUnit(p, FourCC("ncg3"), 22278.8, -10591.9, 348.728)
	u = CreateUnit(p, FourCC("ncg3"), 22319.9, -10409.7, 279.402)
	u = CreateUnit(p, FourCC("ncg3"), 22147.8, -10416.1, 276.370)
	u = CreateUnit(p, FourCC("ncg3"), 22382.0, -10796.0, 189.223)
	u = CreateUnit(p, FourCC("ncg3"), 22480.6, -10057.0, 273.293)
	u = CreateUnit(p, FourCC("ngir"), 22626.5, -10483.2, 281.765)
	u = CreateUnit(p, FourCC("Nngs"), 23169.5, -7561.0, 270.022)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nmmu"), 23366.0, -7351.5, 218.530)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nmfs"), 22960.8, -7369.2, 313.636)
	u = CreateUnit(p, FourCC("nmrm"), 23366.9, -7752.5, 134.559)
	u = CreateUnit(p, FourCC("nmrr"), 22983.3, -7761.4, 53.846)
	u = CreateUnit(p, FourCC("nhdc"), 23676.9, -11722.2, 229.870)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nhdc"), 23433.5, -11739.8, 322.103)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nhdc"), 23479.0, -11982.4, 55.600)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nhdc"), 23704.4, -11969.0, 137.511)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nhhr"), 23830.3, -11839.4, 181.728)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nhhr"), 23308.5, -11863.3, 3.485)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nhhr"), 23556.0, -11584.5, 273.390)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nhhr"), 23584.4, -12137.2, 92.547)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ndtw"), 21238.0, -9230.7, 41.591)
	u = CreateUnit(p, FourCC("ndth"), 21239.6, -9548.4, 313.724)
	u = CreateUnit(p, FourCC("nfsh"), 20853.0, -9571.7, 235.345)
	u = CreateUnit(p, FourCC("nftk"), 20837.6, -9247.2, 134.515)
	u = CreateUnit(p, FourCC("ners"), 23503.8, -6259.7, 279.115)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nfgb"), 23777.1, -9125.0, 237.152)
	u = CreateUnit(p, FourCC("nfel"), 22653.8, -9030.4, 288.675)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ndqt"), 23509.7, -8949.7, 262.716)
	u = CreateUnit(p, FourCC("nbal"), 23216.6, -8935.8, 264.443)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nitw"), 21031.8, -9112.3, 87.080)
	u = CreateUnit(p, FourCC("nitp"), 21055.1, -9671.4, 286.879)
	u = CreateUnit(p, FourCC("ninf"), 19867.6, -7794.9, 93.376)
	u = CreateUnit(p, FourCC("Oshd"), 20220.2, -8102.6, 92.440)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("osp2"), 20263.3, -7761.6, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20213.9, -7755.6, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20165.6, -7748.0, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20258.6, -7816.5, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20207.7, -7812.2, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20154.7, -7804.8, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20256.9, -7865.3, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20206.0, -7858.2, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20147.5, -7859.6, 90.000)
	u = CreateUnit(p, FourCC("Ogld"), 19853.6, -8085.4, 85.582)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("efon"), 19577.2, -7693.1, 77.328)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("Naka"), 18914.3, -6904.9, 296.780)
	SetUnitState(u, UNIT_STATE_MANA, 95)
	u = CreateUnit(p, FourCC("efon"), 19512.2, -7652.9, 52.229)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 19332.2, -7723.9, 38.397)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 19527.4, -7813.6, 73.856)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 19419.3, -7666.1, 40.021)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 19442.0, -7839.3, 60.086)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("Efur"), 19483.5, -8105.2, 88.406)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nsts"), 23329.7, -6268.2, 265.432)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nerw"), 22916.4, -8937.4, 293.963)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("Nbbc"), 23131.1, -6267.7, 266.657)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ndrs"), 22954.6, -6283.6, 278.439)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("Eevi"), 22788.2, -6278.6, 260.637)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("nvl2"), -792.6, 1562.3, 229.750)
	u = CreateUnit(p, FourCC("n00V"), -256.0, 3200.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("uabc"), 11059.2, 21518.7, 267.816)
	u = CreateUnit(p, FourCC("uban"), 12517.0, 21373.7, 273.354)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	gg_unit_h02J_0750 = CreateUnit(p, FourCC("h02J"), 14561.4, 28333.6, 304.542)
	SetUnitColor(gg_unit_h02J_0750, ConvertPlayerColor(0))
	gg_unit_h02J_0753 = CreateUnit(p, FourCC("h02J"), 13149.1, 28186.9, 183.475)
	SetUnitColor(gg_unit_h02J_0753, ConvertPlayerColor(0))
	gg_unit_h02J_0759 = CreateUnit(p, FourCC("h02J"), 10685.0, 28402.2, 261.197)
	SetUnitColor(gg_unit_h02J_0759, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("uloc"), 10935.9, 21254.8, 289.843)
	u = CreateUnit(p, FourCC("ugar"), 10923.8, 21274.0, 290.702)
	u = CreateUnit(p, FourCC("ucs1"), 11078.0, 21352.8, 264.050)
	u = CreateUnit(p, FourCC("ucs1"), 11139.7, 21378.1, 255.997)
	u = CreateUnit(p, FourCC("uloc"), 10842.4, 21288.8, 301.664)
	u = CreateUnit(p, FourCC("uske"), 12705.1, 21388.4, 274.771)
	u = CreateUnit(p, FourCC("uskm"), 12705.9, 21527.9, 249.000)
	u = CreateUnit(p, FourCC("uloc"), 10997.9, 21303.6, 276.931)
	u = CreateUnit(p, FourCC("ucs3"), 11041.9, 21284.3, 269.335)
	u = CreateUnit(p, FourCC("ushd"), 11732.5, 21491.9, 279.287)
	u = CreateUnit(p, FourCC("ushd"), 11733.6, 21414.7, 281.025)
	u = CreateUnit(p, FourCC("nvdl"), 11936.6, 21533.4, 254.842)
	u = CreateUnit(p, FourCC("nvdg"), 11923.9, 21339.5, 247.838)
	u = CreateUnit(p, FourCC("uswb"), 12529.0, 21512.1, 270.331)
	SetUnitState(u, UNIT_STATE_MANA, 0)
end

--===========================================================================
function CreatePlayerBuildings()
	CreateBuildingsForPlayer0()
	CreateBuildingsForPlayer1()
	CreateBuildingsForPlayer2()
	CreateBuildingsForPlayer3()
	CreateBuildingsForPlayer4()
	CreateBuildingsForPlayer5()
	CreateBuildingsForPlayer6()
	CreateBuildingsForPlayer8()
end

--===========================================================================
function CreatePlayerUnits()
	CreateUnitsForPlayer8()
end

--===========================================================================
function CreateAllUnits()
	CreateNeutralHostileBuildings()
	CreateNeutralPassiveBuildings()
	CreatePlayerBuildings()
	CreateNeutralHostile()
	CreateNeutralPassive()
	CreateUnitsForPlayer8()
end

--***************************************************************************
--*
--*  Regions
--*
--***************************************************************************
function CreateRegions()
	local we = nil
	gg_rct________________029 = Rect(2272.0, 4640.0, 2368.0, 4736.0)
	gg_rct_HeroSpawn1stVillage = Rect(160.0, -9664.0, 352.0, -9504.0)
	gg_rct_PickElf = Rect(28416.0, 28480.0, 28512.0, 28576.0)
	gg_rct_PickHightElf = Rect(28576.0, 28384.0, 28672.0, 28480.0)
	gg_rct_PickHuman = Rect(28096.0, 28384.0, 28192.0, 28480.0)
	gg_rct_PickOrc = Rect(28256.0, 28480.0, 28352.0, 28576.0)
	gg_rct_PlayMap = Rect(-30368.0, -30112.0, 16832.0, 20160.0)
	gg_rct_RainInForest1 = Rect(-10208.0, -16448.0, 4352.0, -4640.0)
	gg_rct_RainInForest2 = Rect(-10016.0, -18368.0, 32.0, -16320.0)
	gg_rct_WispSpawn = Rect(28288.0, 28128.0, 28480.0, 28256.0)
	gg_rct_DruEffect = Rect(1088.0, -64.0, 1568.0, 480.0)
	gg_rct_5lvlinst_enter = Rect(2400.0, -6368.0, 2944.0, -6048.0)
	gg_rct_Sovuh1 = Rect(20992.0, -448.0, 21120.0, -320.0)
	gg_rct_Sovuh2 = Rect(19712.0, 160.0, 19840.0, 288.0)
	gg_rct_SovuhIn = Rect(21472.0, -1056.0, 21696.0, -896.0)
	gg_rct_SovuhEnter = Rect(-6720.0, -13632.0, -6464.0, -13344.0)
	gg_rct_SovuhLeave = Rect(19488.0, 192.0, 19584.0, 288.0)
	gg_rct________________046 = Rect(18912.0, -256.0, 19008.0, -160.0)
	gg_rct________________047 = Rect(18880.0, -448.0, 18944.0, -384.0)
	gg_rct________________048 = Rect(18688.0, -544.0, 18784.0, -448.0)
	gg_rct________________049 = Rect(18528.0, -448.0, 18624.0, -352.0)
	gg_rct________________050 = Rect(18496.0, -224.0, 18592.0, -160.0)
	gg_rct________________051 = Rect(18624.0, -96.0, 18720.0, 0.0)
	gg_rct________________052 = Rect(18816.0, -96.0, 18912.0, 0.0)
	gg_rct________________053 = Rect(18720.0, -288.0, 18784.0, -224.0)
	gg_rct________________091 = Rect(20480.0, 320.0, 20576.0, 416.0)
	gg_rct________________092 = Rect(20640.0, -32.0, 20736.0, 32.0)
	gg_rct________________093 = Rect(20416.0, -224.0, 20480.0, -192.0)
	gg_rct________________094 = Rect(20096.0, -96.0, 20160.0, -32.0)
	gg_rct________________095 = Rect(20096.0, 320.0, 20160.0, 352.0)
	gg_rct________________096 = Rect(20352.0, 64.0, 20416.0, 128.0)
	gg_rct________________097 = Rect(20800.0, -224.0, 20928.0, -96.0)
	gg_rct________________100 = Rect(-1408.0, 1376.0, -1216.0, 1568.0)
	gg_rct________________102 = Rect(-192.0, -1856.0, -32.0, -1696.0)
	gg_rct________________103 = Rect(544.0, 4576.0, 704.0, 4736.0)
	gg_rct________________104 = Rect(-1856.0, 1312.0, -1664.0, 1504.0)
	gg_rct________________105 = Rect(672.0, 352.0, 896.0, 544.0)
	gg_rct________________106 = Rect(-2080.0, 4288.0, -1920.0, 4448.0)
	gg_rct________________107 = Rect(3776.0, -12576.0, 3904.0, -12416.0)
	gg_rct________________108 = Rect(-8832.0, -10464.0, -8608.0, -10272.0)
	gg_rct________________109 = Rect(-1024.0, 4928.0, -864.0, 5088.0)
	gg_rct________________111 = Rect(-1696.0, -6720.0, -1504.0, -6528.0)
	gg_rct________________110 = Rect(-29056.0, 27840.0, -28800.0, 28096.0)
	gg_rct________________113 = Rect(3648.0, -6752.0, 3808.0, -6592.0)
	gg_rct________________114 = Rect(19488.0, 192.0, 19584.0, 288.0)
	gg_rct_Amatista_spawnEgg2 = Rect(23296.0, 1664.0, 23392.0, 1760.0)
	gg_rct_Amatista_spawnEgg3 = Rect(22432.0, 1824.0, 22528.0, 1920.0)
	gg_rct_Amatista_spawnEgg1 = Rect(23296.0, 2112.0, 23392.0, 2208.0)
	gg_rct_Amatista_spawnEgg4 = Rect(22464.0, 2304.0, 22560.0, 2400.0)
	gg_rct_Amatista_center = Rect(22880.0, 1952.0, 23008.0, 2080.0)
	gg_rct_AmatistaEntrase = Rect(23680.0, 1696.0, 23808.0, 1824.0)
	gg_rct_AmatistaEnter = Rect(-768.0, -15296.0, -480.0, -15104.0)
	gg_rct_AmatistaArea = Rect(21568.0, 992.0, 24384.0, 3136.0)
	gg_rct_Eidirsgul = Rect(-1472.0, -9024.0, -1344.0, -8896.0)
	gg_rct_SovuhResp = Rect(20192.0, 608.0, 20224.0, 640.0)
	gg_rct________________064 = Rect(22560.0, 2048.0, 22624.0, 2112.0)
	gg_rct_SovuhArea = Rect(19616.0, -448.0, 21120.0, 1216.0)
	gg_rct_TeleportT1 = Rect(-1280.0, -7392.0, -1088.0, -7296.0)
	gg_rct_TeleportT1t2 = Rect(-5152.0, -13376.0, -4928.0, -13184.0)
	gg_rct_TeleportT1t1 = Rect(-2144.0, -11456.0, -1888.0, -11232.0)
	gg_rct_TeleportT1t3 = Rect(2240.0, -14144.0, 2464.0, -13888.0)
	gg_rct_TeleportT1t4 = Rect(-8576.0, -16608.0, -8384.0, -16288.0)
	gg_rct_TeleportT1T2 = Rect(-352.0, 2880.0, -128.0, 3008.0)
	gg_rct_TeleportT2 = Rect(-832.0, 4352.0, -608.0, 4448.0)
	gg_rct_TeleportT2T1 = Rect(-992.0, -8448.0, -800.0, -8256.0)
	gg_rct_Rect_007 = Rect(-448.0, -640.0, -32.0, -288.0)
	gg_rct_LoadingAreaRed = Rect(23168.0, 28160.0, 23360.0, 28352.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet = Rect(23424.0, 28160.0, 23616.0, 28352.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010 = Rect(23264.0, 28608.0, 23584.0, 28704.0)
	we = AddWeatherEffect(gg_rct_Rect_010, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy = Rect(20992.0, 28192.0, 21184.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy = Rect(21248.0, 28192.0, 21440.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy = Rect(21088.0, 28640.0, 21408.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_2 = Rect(18816.0, 28192.0, 19008.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_2, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_2 = Rect(19072.0, 28192.0, 19264.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_2, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_2 = Rect(18912.0, 28640.0, 19232.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_2, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_3 = Rect(16768.0, 28192.0, 16960.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_3, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_3 = Rect(17024.0, 28192.0, 17216.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_3, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_3 = Rect(16864.0, 28640.0, 17184.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_3, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_4 = Rect(14592.0, 28192.0, 14784.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_4, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_4 = Rect(14848.0, 28192.0, 15040.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_4, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_4 = Rect(14688.0, 28640.0, 15008.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_4, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_5 = Rect(12544.0, 28192.0, 12736.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_5, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_5 = Rect(12800.0, 28192.0, 12992.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_5, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_5 = Rect(12640.0, 28640.0, 12960.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_5, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_6 = Rect(10240.0, 28192.0, 10432.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_6, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_6 = Rect(10496.0, 28192.0, 10688.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_6, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_6 = Rect(10336.0, 28640.0, 10656.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_6, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct________________098 = Rect(27360.0, -20800.0, 27968.0, -20256.0)
	gg_rct_Rect_013 = Rect(28704.0, -20512.0, 28896.0, -20320.0)
	gg_rct_Rect_020 = Rect(-2176.0, -13824.0, -2048.0, -13696.0)
	gg_rct_Rect_039 = Rect(-9856.0, -9152.0, -9728.0, -9024.0)
	gg_rct_Rect_040 = Rect(2624.0, -6592.0, 2816.0, -6464.0)
	gg_rct_TP_bandits = Rect(-17184.0, -5344.0, -17024.0, -5184.0)
	gg_rct_Rect_057 = Rect(2336.0, -9920.0, 2464.0, -9792.0)
	gg_rct_Rect_058 = Rect(-2496.0, -16320.0, -2368.0, -16192.0)
	gg_rct_Rect_059 = Rect(22144.0, 16576.0, 22304.0, 16704.0)
	gg_rct_Rect_060 = Rect(22208.0, 18976.0, 22368.0, 19136.0)
	gg_rct_Rect_061 = Rect(22016.0, 18752.0, 22176.0, 18912.0)
	gg_rct_Rect_062 = Rect(22176.0, 16384.0, 22336.0, 16544.0)
	gg_rct_Rect_063 = Rect(2496.0, -9952.0, 2688.0, -9760.0)
	gg_rct_Rect_074 = Rect(-2688.0, -16352.0, -2528.0, -16160.0)
	gg_rct_TP_iceHills = Rect(-19552.0, -10176.0, -19360.0, -10016.0)
	gg_rct_Rect_076 = Rect(-21792.0, -20320.0, -10336.0, -7520.0)
	we = AddWeatherEffect(gg_rct_Rect_076, FourCC("SNls"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_077 = Rect(-8096.0, 1024.0, -7872.0, 1248.0)
	gg_rct_Rect_078 = Rect(-6976.0, -3488.0, -6752.0, -3296.0)
	gg_rct_Rect_079 = Rect(-9824.0, 1824.0, -9600.0, 2048.0)
	gg_rct_Rect_080 = Rect(-10976.0, 3168.0, -10784.0, 3360.0)
	gg_rct_Rect_081 = Rect(-11424.0, 736.0, -11200.0, 960.0)
	gg_rct_Rect_082 = Rect(-17056.0, 3936.0, -16864.0, 4096.0)
	gg_rct_Rect_083 = Rect(-18944.0, -9472.0, -18816.0, -9344.0)
end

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

--***************************************************************************
--*
--*  Triggers
--*
--***************************************************************************
--===========================================================================
-- Trigger: RainInForest
--===========================================================================
function Trig_RainInForestActions()
	AddWeatherEffectSaveLast(gg_rct_RainInForest2, FourCC("RLlr"))
	EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
	AddWeatherEffectSaveLast(gg_rct_RainInForest1, FourCC("RLlr"))
	EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
	AddWeatherEffectSaveLast(gg_rct_DruEffect, FourCC("RAlr"))
	EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
	SetMapMusicRandomBJ("music")
end

--===========================================================================
function InitTrig_RainInForest()
	gg_trg_RainInForest = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_RainInForest, 1.00)
	TriggerAddAction(gg_trg_RainInForest, Trig_RainInForestActions)
end

--===========================================================================
-- Trigger: PustoshWater
--===========================================================================
function Trig_PustoshWaterActions()
	SetWaterBaseColorBJ(55.00, 85.00, 65.00, 0)
end

--===========================================================================
function InitTrig_PustoshWater()
	gg_trg_PustoshWater = CreateTrigger()
	TriggerAddAction(gg_trg_PustoshWater, Trig_PustoshWaterActions)
end

--===========================================================================
-- Trigger: NecromsSpell
--===========================================================================
function Trig_NecromsSpellFunc006001001002()
	return GetUnitTypeId(GetFilterUnit()) == FourCC("h01M")
end

function Trig_NecromsSpellActions()
	SetUnitAnimation(gg_unit_h01M_0235, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0234, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0236, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0233, "stand channel")
	TriggerSleepAction(GetRandomReal(0.10, 1))
	SetUnitAnimation(GroupPickRandomUnit(YDWEGetUnitsOfPlayerMatchingNull(Player(PLAYER_NEUTRAL_PASSIVE), Condition(Trig_NecromsSpellFunc006001001002))), "spell attack")
	AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________029), "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	TriggerSleepAction(0.80)
	SetUnitAnimation(gg_unit_h01M_0235, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0234, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0236, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0233, "stand channel")
end

--===========================================================================
function InitTrig_NecromsSpell()
	gg_trg_NecromsSpell = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_NecromsSpell, 2.10)
	TriggerAddAction(gg_trg_NecromsSpell, Trig_NecromsSpellActions)
end

--===========================================================================
-- Trigger: TeleporterAnimation
--===========================================================================
function Trig_TeleporterAnimationActions()
	SetUnitAnimation(gg_unit_h021_0252, "spell attack")
	SetUnitAnimation(gg_unit_h021_0253, "spell attack")
	SetUnitAnimation(gg_unit_h021_0324, "spell attack")
end

--===========================================================================
function InitTrig_TeleporterAnimation()
	gg_trg_TeleporterAnimation = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_TeleporterAnimation, 1.17)
	TriggerAddAction(gg_trg_TeleporterAnimation, Trig_TeleporterAnimationActions)
end

--===========================================================================
-- Trigger: PetsStayNear
--===========================================================================
function Trig_PetsStayNearActions()
	IssuePointOrderLoc(gg_unit_nech_0746, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_n00U_0525), 150.00, 100.00)))
	IssuePointOrderLoc(gg_unit_nfro_0524, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_n00S_0777), 150.00, 150.00)))
	IssuePointOrderLoc(gg_unit_ndog_0521, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_n00Q_0775), 150.00, 150.00)))
	IssuePointOrderLoc(gg_unit_nrac_0522, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_n00R_0776), 100.00, 150.00)))
	IssuePointOrderLoc(gg_unit_nrac_0522, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_h02I_0246), 100.00, 150.00)))
end

--===========================================================================
function InitTrig_PetsStayNear()
	gg_trg_PetsStayNear = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetsStayNear, 15.00)
	TriggerAddAction(gg_trg_PetsStayNear, Trig_PetsStayNearActions)
end

--===========================================================================
-- Trigger: SaveLoad Horse
--===========================================================================
function Trig_SaveLoad_HorseActions()
	SetUnitColor(gg_unit_h02J_0161, PLAYER_COLOR_RED)
	SetUnitColor(gg_unit_h02J_0254, PLAYER_COLOR_BLUE)
	SetUnitColor(gg_unit_h02J_0272, PLAYER_COLOR_CYAN)
	SetUnitColor(gg_unit_h02J_0462, PLAYER_COLOR_PURPLE)
	SetUnitColor(gg_unit_h02J_0750, PLAYER_COLOR_YELLOW)
	SetUnitColor(gg_unit_h02J_0753, PLAYER_COLOR_ORANGE)
	SetUnitColor(gg_unit_h02J_0759, PLAYER_COLOR_GREEN)
end

--===========================================================================
function InitTrig_SaveLoad_Horse()
	gg_trg_SaveLoad_Horse = CreateTrigger()
	TriggerAddAction(gg_trg_SaveLoad_Horse, Trig_SaveLoad_HorseActions)
end

--===========================================================================
-- Trigger: DundeonCircles
--===========================================================================
function Trig_DundeonCirclesActions()
	SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_GREEN)
	SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_GREEN)
end

--===========================================================================
function InitTrig_DundeonCircles()
	gg_trg_DundeonCircles = CreateTrigger()
	TriggerAddAction(gg_trg_DundeonCircles, Trig_DundeonCirclesActions)
end

--===========================================================================
-- Trigger: Introduction Info
--===========================================================================
function Trig_Introduction_InfoActions()
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "TRIGSTR_4412")
	udg_PlayersCount = 0
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			udg_PlayersCount = udg_PlayersCount + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Introduction_Info()
	gg_trg_Introduction_Info = CreateTrigger()
	TriggerAddAction(gg_trg_Introduction_Info, Trig_Introduction_InfoActions)
end

--===========================================================================
-- Trigger: Info board content
--===========================================================================
function Trig_Info_board_contentActions()
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "TRIGSTR_3214", "TRIGSTR_3215", "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOff.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4733")
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "TRIGSTR_4721", "TRIGSTR_4722", "ReplaceableTextures\\CommandButtons\\BTNSpellBookBLS.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4734")
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "TRIGSTR_4723", "TRIGSTR_4724", "ReplaceableTextures\\CommandButtons\\BTNTreeOfLife.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4735")
	SetTimeOfDay(12.00)
	udg_VKSetup[1] = 3
	udg_VKSetup[4] = 1
end

--===========================================================================
function InitTrig_Info_board_content()
	gg_trg_Info_board_content = CreateTrigger()
	TriggerAddAction(gg_trg_Info_board_content, Trig_Info_board_contentActions)
end

--===========================================================================
-- Trigger: Hash
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
function InitTrig_Hash()
	udg_Hash = InitHashtableBJ()
end

-- Trigger: Players multiboard init
--===========================================================================
function Trig_Players_multiboard_initActions()
	CreateMultiboardBJ(4, udg_PlayersCount, "TRIGSTR_4853")
	udg_MultiboardPlayers = GetLastCreatedMultiboard()
	udg_MultiboardIndex = 1
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			YDWEMultiboardSetItemWidthBJNull(GetLastCreatedMultiboard(), 1, udg_MultiboardIndex, 9.00)
			YDWEMultiboardSetItemWidthBJNull(GetLastCreatedMultiboard(), 2, udg_MultiboardIndex, 7.00)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 1, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 2, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 3, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 4, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 1, udg_MultiboardIndex, udg_PlayerColor[GetForLoopIndexA()] .. GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))
			udg_MultiboardIndex = udg_MultiboardIndex + 1
		else
			if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_LEFT then
				YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 1, udg_MultiboardIndex, "|cff999999" .. GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))
				udg_MultiboardIndex = udg_MultiboardIndex + 1
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	MultiboardDisplayBJ(true, GetLastCreatedMultiboard())
end

--===========================================================================
function InitTrig_Players_multiboard_init()
	gg_trg_Players_multiboard_init = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Players_multiboard_init, 1.00)
	TriggerAddAction(gg_trg_Players_multiboard_init, Trig_Players_multiboard_initActions)
end

--===========================================================================
-- Trigger: Players multiboard update
--===========================================================================
function Trig_Players_multiboard_updateActions()
	udg_MultiboardIndex = 1
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 2, udg_MultiboardIndex, GetHeroProperName(udg_HeroPlayer[GetForLoopIndexA()]))
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 3, udg_MultiboardIndex, "Lvl: |cffffcc00" .. I2S(GetUnitLevel(udg_HeroPlayer[GetForLoopIndexA()])))
			udg_HeroItemLevel[GetForLoopIndexA()] = 0
			bj_forLoopBIndex = 1
			bj_forLoopBIndexEnd = 6
			while true do
				if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
				udg_HeroItemLevel[GetForLoopIndexA()] = udg_HeroItemLevel[GetForLoopIndexA()] + R2I(GetItemLifeBJ(UnitItemInSlotBJ(udg_HeroPlayer[GetForLoopIndexA()], GetForLoopIndexB())))
				bj_forLoopBIndex = bj_forLoopBIndex + 1
			end
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 4, udg_MultiboardIndex, "GS: |cffffcc00" .. I2S(udg_HeroItemLevel[GetForLoopIndexA()]))
			udg_MultiboardIndex = udg_MultiboardIndex + 1
		else
			if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_LEFT then
				YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 1, udg_MultiboardIndex, "|cff999999" .. GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))
				udg_MultiboardIndex = udg_MultiboardIndex + 1
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Players_multiboard_update()
	gg_trg_Players_multiboard_update = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_Players_multiboard_update, 3.00)
	TriggerAddAction(gg_trg_Players_multiboard_update, Trig_Players_multiboard_updateActions)
end

--===========================================================================
-- Trigger: ORPGamer
--===========================================================================
function Trig_ORPGamerConditions()
	return GetPlayerName(GetTriggerPlayer()) == "ORPGamer"
end

function Trig_ORPGamerActions()
	udg_ORPGamer = GetTriggerPlayer()
	DisplayTextToForce(GetPlayersAll(), "TRIGSTR_3156")
	PK_TestCommandsActivate()
end

--===========================================================================
function InitTrig_ORPGamer()
	gg_trg_ORPGamer = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_ORPGamer, Player(0), "-aloha", true)
	TriggerAddCondition(gg_trg_ORPGamer, Condition(Trig_ORPGamerConditions))
	TriggerAddAction(gg_trg_ORPGamer, Trig_ORPGamerActions)
end

--===========================================================================
-- Trigger: Gold
--===========================================================================
function Trig_GoldConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_GoldActions()
	SetPlayerStateBJ(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD, 123123)
end

--===========================================================================
function InitTrig_Gold()
	gg_trg_Gold = CreateTrigger()
	DisableTrigger(gg_trg_Gold)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(0), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(1), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(2), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(3), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(4), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(5), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(6), "-gold", true)
	TriggerAddCondition(gg_trg_Gold, Condition(Trig_GoldConditions))
	TriggerAddAction(gg_trg_Gold, Trig_GoldActions)
end

--===========================================================================
-- Trigger: Heal
--===========================================================================
function Trig_HealConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_HealFunc002A()
	SetUnitLifeBJ(GetEnumUnit(), GetUnitStateSwap(UNIT_STATE_MAX_LIFE, GetEnumUnit()))
	SetUnitManaBJ(GetEnumUnit(), GetUnitStateSwap(UNIT_STATE_MAX_MANA, GetEnumUnit()))
end

function Trig_HealActions()
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil), Trig_HealFunc002A)
	DestroyGroup(bj_lastCreatedGroup)
end

--===========================================================================
function InitTrig_Heal()
	gg_trg_Heal = CreateTrigger()
	DisableTrigger(gg_trg_Heal)
	TriggerRegisterPlayerEventEndCinematic(gg_trg_Heal, Player(0))
	TriggerAddCondition(gg_trg_Heal, Condition(Trig_HealConditions))
	TriggerAddAction(gg_trg_Heal, Trig_HealActions)
end

--===========================================================================
-- Trigger: ms
--===========================================================================
function Trig_msConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_msFunc001A()
	SetUnitMoveSpeed(GetEnumUnit(), 522.00)
end

function Trig_msActions()
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil), Trig_msFunc001A)
	DestroyGroup(bj_lastCreatedGroup)
end

--===========================================================================
function InitTrig_ms()
	gg_trg_ms = CreateTrigger()
	DisableTrigger(gg_trg_ms)
	TriggerRegisterPlayerChatEvent(gg_trg_ms, Player(0), "-ms", true)
	TriggerAddCondition(gg_trg_ms, Condition(Trig_msConditions))
	TriggerAddAction(gg_trg_ms, Trig_msActions)
end

--===========================================================================
-- Trigger: fog
--===========================================================================
function Trig_fogConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_fogActions()
	FogMaskEnableOff()
	FogEnableOff()
end

--===========================================================================
function InitTrig_fog()
	gg_trg_fog = CreateTrigger()
	DisableTrigger(gg_trg_fog)
	TriggerRegisterPlayerChatEvent(gg_trg_fog, Player(0), "-fog", true)
	TriggerAddCondition(gg_trg_fog, Condition(Trig_fogConditions))
	TriggerAddAction(gg_trg_fog, Trig_fogActions)
end

--===========================================================================
-- Trigger: foggy
--===========================================================================
function Trig_foggyConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_foggyActions()
	FogEnableOn()
	FogMaskEnableOn()
end

--===========================================================================
function InitTrig_foggy()
	gg_trg_foggy = CreateTrigger()
	DisableTrigger(gg_trg_foggy)
	TriggerRegisterPlayerChatEvent(gg_trg_foggy, Player(0), "-foggy", true)
	TriggerAddCondition(gg_trg_foggy, Condition(Trig_foggyConditions))
	TriggerAddAction(gg_trg_foggy, Trig_foggyActions)
end

--===========================================================================
-- Trigger: roll
--===========================================================================
function Trig_rollActions()
	DisplayTextToForce(GetPlayersAll(), ((udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] .. GetPlayerName(GetTriggerPlayer())) .. "|r rolled |cffffcc00") .. (I2S(GetRandomInt(1, 100)) .. " / 100.|r"))
end

--===========================================================================
function InitTrig_roll()
	gg_trg_roll = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(0), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(1), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(2), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(3), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(4), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(5), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(6), "-roll", true)
	TriggerAddAction(gg_trg_roll, Trig_rollActions)
end

--===========================================================================
-- Trigger: delete item
--===========================================================================
function Trig_delete_itemFunc001Func002A()
	UnitRemoveItemFromSlotSwapped(S2I(SubStringBJ(GetEventPlayerChatString(), 3, 4)), GetEnumUnit())
	RemoveItem(GetLastRemovedItem())
end

function Trig_delete_itemActions()
	if SubStringBJ(GetEventPlayerChatString(), 2, 3) == "d" then
		ForGroupBJ(YDWEGetUnitsSelectedAllNull(GetTriggerPlayer()), Trig_delete_itemFunc001Func002A)
		DestroyGroup(bj_lastCreatedGroup)
	end
end

--===========================================================================
function InitTrig_delete_item()
	gg_trg_delete_item = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(6), "-", false)
	TriggerAddAction(gg_trg_delete_item, Trig_delete_itemActions)
end

--===========================================================================
-- Trigger: clear
--===========================================================================
function Trig_clearActions()
	ClearTextMessagesBJ(YDWEGetPlayersByMapControlNull(GetPlayerController(GetTriggerPlayer())))
end

--===========================================================================
function InitTrig_clear()
	gg_trg_clear = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(0), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(1), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(2), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(3), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(4), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(5), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(6), "-clear", true)
	TriggerAddAction(gg_trg_clear, Trig_clearActions)
end

--===========================================================================
-- Trigger: zoom
--===========================================================================
function Trig_zoomActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x13B436D5, 1000)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA8E3A26B, 2500)
	if SubStringBJ(GetEventPlayerChatString(), 2, 4) == "zm" then
		SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, 2200.00, 1.00)
		if udg_VKSetup[4] >= 1 then
			udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  2200")
			DestroyForce(udg_TempForce)
		end
	end
	if SubStringBJ(GetEventPlayerChatString(), 2, 6) == "zoom " then
		if (S2I(SubStringBJ(GetEventPlayerChatString(), 7, 11)) >= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x13B436D5)) and (S2I(SubStringBJ(GetEventPlayerChatString(), 7, 11)) <= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA8E3A26B)) then
			SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, S2R(SubStringBJ(GetEventPlayerChatString(), 7, 11)), 1.00)
			if udg_VKSetup[4] >= 1 then
				udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
				DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  " .. SubStringBJ(GetEventPlayerChatString(), 7, 11))
				DestroyForce(udg_TempForce)
			end
		else
			if S2I(SubStringBJ(GetEventPlayerChatString(), 7, 8)) == 1 then
				ResetToGameCameraForPlayer(GetTriggerPlayer(), 1.00)
				if udg_VKSetup[4] >= 1 then
					udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
					DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  default")
					DestroyForce(udg_TempForce)
				end
			else
				if udg_VKSetup[4] >= 1 then
					udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
					DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  not valid distance")
					DestroyForce(udg_TempForce)
				end
			end
		end
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_zoom()
	gg_trg_zoom = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(6), "-", false)
	TriggerAddAction(gg_trg_zoom, Trig_zoomActions)
end

--===========================================================================
-- Trigger: time loop
--===========================================================================
function Trig_time_loopActions()
	udg_TimeOfGame = udg_TimeOfGame + 1
end

--===========================================================================
function InitTrig_time_loop()
	gg_trg_time_loop = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_time_loop, 60.00)
	TriggerAddAction(gg_trg_time_loop, Trig_time_loopActions)
end

--===========================================================================
-- Trigger: time
--===========================================================================
function Trig_timeConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 5) == "time"
end

function Trig_timeActions()
	DisplayTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), "You played: " .. ("|cffffcc00" .. (I2S(udg_TimeOfGame) .. "|r minutes.")))
end

--===========================================================================
function InitTrig_time()
	gg_trg_time = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(6), "-", false)
	TriggerAddCondition(gg_trg_time, Condition(Trig_timeConditions))
	TriggerAddAction(gg_trg_time, Trig_timeActions)
end

--===========================================================================
-- Trigger: gameinfo
--===========================================================================
function Trig_gameinfoConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 9) == "gameinfo"
end

function Trig_gameinfoActions()
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4818")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4831")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4832")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4833")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4834")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4835")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4836")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4837")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4838")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4839")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4840")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4841")
end

--===========================================================================
function InitTrig_gameinfo()
	gg_trg_gameinfo = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(6), "-", false)
	TriggerAddCondition(gg_trg_gameinfo, Condition(Trig_gameinfoConditions))
	TriggerAddAction(gg_trg_gameinfo, Trig_gameinfoActions)
end

--===========================================================================
-- Trigger: siucide
--===========================================================================
function Trig_siucideConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 8) == "suicide"
end

function Trig_siucideActions()
	KillUnit(udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())])
end

--===========================================================================
function InitTrig_siucide()
	gg_trg_siucide = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(6), "-", false)
	TriggerAddCondition(gg_trg_siucide, Condition(Trig_siucideConditions))
	TriggerAddAction(gg_trg_siucide, Trig_siucideActions)
end

--===========================================================================
-- Trigger: Difficulty Init
--===========================================================================
function Trig_Difficulty_InitActions()
	UnitAddAbilityBJ(FourCC("A04F"), gg_unit_nina_0795)
	UnitAddAbilityBJ(FourCC("A04V"), gg_unit_nina_0795)
	ConditionalTriggerExecute(gg_trg_Difficulty_Set)
end

--===========================================================================
function InitTrig_Difficulty_Init()
	gg_trg_Difficulty_Init = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Difficulty_Init, 1.00)
	TriggerAddAction(gg_trg_Difficulty_Init, Trig_Difficulty_InitActions)
end

--===========================================================================
-- Trigger: Difficulty Loop
--===========================================================================
function Trig_Difficulty_LoopActions()
	ConditionalTriggerExecute(gg_trg_Difficulty_Set)
end

--===========================================================================
function InitTrig_Difficulty_Loop()
	gg_trg_Difficulty_Loop = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_Difficulty_Loop, 60.00)
	TriggerAddAction(gg_trg_Difficulty_Loop, Trig_Difficulty_LoopActions)
end

--===========================================================================
-- Trigger: Difficulty Set
--===========================================================================
function Trig_Difficulty_SetActions()
	udg_PlayersCount = 0
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			udg_PlayersCount = udg_PlayersCount + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	SetUnitAbilityLevelSwapped(FourCC("A04F"), gg_unit_nina_0795, udg_PlayersCount)
	SetUnitAbilityLevelSwapped(FourCC("A04V"), gg_unit_nina_0795, udg_PlayersCount)
end

--===========================================================================
function InitTrig_Difficulty_Set()
	gg_trg_Difficulty_Set = CreateTrigger()
	TriggerAddAction(gg_trg_Difficulty_Set, Trig_Difficulty_SetActions)
end

--===========================================================================
-- Trigger: Party
--===========================================================================
function Trig_PartyFunc001Func001A()
	if ((GetConvertedPlayerId(GetEnumPlayer()) ~= GetForLoopIndexA()) and (IsPlayerAlly(ConvertedPlayer(GetForLoopIndexA()), GetEnumPlayer()) == true)) and (DistanceBetweenPoints(GetUnitLoc(udg_HeroPlayer[GetForLoopIndexA()]), GetUnitLoc(udg_HeroPlayer[GetConvertedPlayerId(GetEnumPlayer())])) <= 2000.00) then
		SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_ADVANCED_CONTROL, true, GetEnumPlayer())
		SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_CONTROL, false, GetEnumPlayer())
	else
		SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_ADVANCED_CONTROL, false, GetEnumPlayer())
		SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_CONTROL, false, GetEnumPlayer())
	end
end

function Trig_PartyActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		ForForce(GetPlayersAll(), Trig_PartyFunc001Func001A)
		MultiboardDisplayBJ(true, udg_MultiboardPlayers)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Party()
	gg_trg_Party = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_Party, 3.00)
	TriggerAddAction(gg_trg_Party, Trig_PartyActions)
end

--===========================================================================
-- Trigger: Friendly fire
--===========================================================================
function Trig_Friendly_fireConditions()
	return IsPlayerAlly(GetOwningPlayer(GetAttacker()), GetOwningPlayer(GetAttackedUnitBJ())) == true
end

function Trig_Friendly_fireActions()
	IssueImmediateOrder(GetAttacker(), "stop")
end

--===========================================================================
function InitTrig_Friendly_fire()
	gg_trg_Friendly_fire = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Friendly_fire, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Friendly_fire, Condition(Trig_Friendly_fireConditions))
	TriggerAddAction(gg_trg_Friendly_fire, Trig_Friendly_fireActions)
end

--===========================================================================
-- Trigger: Leave
--===========================================================================
function Trig_LeaveFunc003A()
	RemoveUnit(GetEnumUnit())
end

function Trig_LeaveActions()
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, (udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] .. (GetPlayerName(GetTriggerPlayer()) .. "|r")) .. " left the game. |cff999999(game complexity will be adjusted)|r")
	udg_VKSetup[5] = udg_VKSetup[5] - 1
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil), Trig_LeaveFunc003A)
	DestroyGroup(bj_lastCreatedGroup)
end

--===========================================================================
function InitTrig_Leave()
	gg_trg_Leave = CreateTrigger()
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(0))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(1))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(2))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(3))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(4))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(5))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(6))
	TriggerAddAction(gg_trg_Leave, Trig_LeaveActions)
end

--===========================================================================
-- Trigger: MagTmiSkill1
--===========================================================================
function Trig_MagTmiSkill1Conditions()
	return GetSpellAbilityId() == FourCC("A01K")
end

function Trig_MagTmiSkill1Actions()
	SetUnitLifeBJ(GetSpellAbilityUnit(), GetUnitStateSwap(UNIT_STATE_LIFE, GetSpellAbilityUnit()) + (50.00 + (I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit())) * 25.00)))
end

--===========================================================================
function InitTrig_MagTmiSkill1()
	gg_trg_MagTmiSkill1 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_MagTmiSkill1, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_MagTmiSkill1, Condition(Trig_MagTmiSkill1Conditions))
	TriggerAddAction(gg_trg_MagTmiSkill1, Trig_MagTmiSkill1Actions)
end

--===========================================================================
-- Trigger: Padshii 1 skill
--===========================================================================
function Trig_Padshii_1_skillConditions()
	return GetSpellAbilityId() == FourCC("A04J")
end

function Trig_Padshii_1_skillActions()
	if GetUnitAbilityLevelSwapped(FourCC("A04N"), GetTriggerUnit()) >= 1 then
		SetUnitLifeBJ(GetSpellAbilityUnit(), GetUnitStateSwap(UNIT_STATE_LIFE, GetSpellAbilityUnit()) + (I2R(GetHeroStatBJ(bj_HEROSTAT_STR, GetSpellAbilityUnit(), true) * 1) + ((I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetTriggerUnit())) * 50.00) + 50.00)))
	else
		if GetUnitAbilityLevelSwapped(FourCC("A04M"), GetTriggerUnit()) >= 1 then
			UnitDamageTargetBJ(GetSpellAbilityUnit(), GetSpellTargetUnit(), I2R(GetHeroStatBJ(bj_HEROSTAT_AGI, GetSpellAbilityUnit(), true) * 1) + ((I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetTriggerUnit())) * 50.00) + 50.00), ATTACK_TYPE_MAGIC, DAMAGE_TYPE_NORMAL)
		end
	end
end

--===========================================================================
function InitTrig_Padshii_1_skill()
	gg_trg_Padshii_1_skill = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_1_skill, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Padshii_1_skill, Condition(Trig_Padshii_1_skillConditions))
	TriggerAddAction(gg_trg_Padshii_1_skill, Trig_Padshii_1_skillActions)
end

--===========================================================================
-- Trigger: Padshii 2 skill animation
--===========================================================================
function Trig_Padshii_2_skill_animationConditions()
	return (GetSpellAbilityId() == FourCC("A04M")) and (GetSpellAbilityId() == FourCC("A04N"))
end

function Trig_Padshii_2_skill_animationActions()
	SetUnitAnimation(GetTriggerUnit(), "stand channel")
end

--===========================================================================
function InitTrig_Padshii_2_skill_animation()
	gg_trg_Padshii_2_skill_animation = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_2_skill_animation, EVENT_PLAYER_UNIT_SPELL_CAST)
	TriggerAddCondition(gg_trg_Padshii_2_skill_animation, Condition(Trig_Padshii_2_skill_animationConditions))
	TriggerAddAction(gg_trg_Padshii_2_skill_animation, Trig_Padshii_2_skill_animationActions)
end

--===========================================================================
-- Trigger: Padshii 2 skill stance
--===========================================================================
function Trig_Padshii_2_skill_stanceConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("H000")
end

function Trig_Padshii_2_skill_stanceActions()
	ResetUnitAnimation(GetTriggerUnit())
	if GetSpellAbilityId() == FourCC("A04M") then
		DestroyEffect(udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
		UnitRemoveAbilityBJ(FourCC("A04M"), GetTriggerUnit())
		UnitAddAbilityBJ(FourCC("A04N"), GetTriggerUnit())
		udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = bj_lastCreatedEffect
	else
		if GetSpellAbilityId() == FourCC("A04N") then
			DestroyEffect(udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
			UnitRemoveAbilityBJ(FourCC("A04N"), GetTriggerUnit())
			UnitAddAbilityBJ(FourCC("A04M"), GetTriggerUnit())
			udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = bj_lastCreatedEffect
		end
	end
end

--===========================================================================
function InitTrig_Padshii_2_skill_stance()
	gg_trg_Padshii_2_skill_stance = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_2_skill_stance, EVENT_PLAYER_UNIT_SPELL_FINISH)
	TriggerAddCondition(gg_trg_Padshii_2_skill_stance, Condition(Trig_Padshii_2_skill_stanceConditions))
	TriggerAddAction(gg_trg_Padshii_2_skill_stance, Trig_Padshii_2_skill_stanceActions)
end

--===========================================================================
-- Trigger: Padshii 2 skill attack
--===========================================================================
function Trig_Padshii_2_skill_attackConditions()
	return (GetUnitTypeId(udg_GDD_DamageSource) == FourCC("H000")) and (udg_GDD_Damage > 0.00)
end

function Trig_Padshii_2_skill_attackActions()
	if GetUnitAbilityLevelSwapped(FourCC("A04M"), udg_GDD_DamageSource) >= 1 then
		SetUnitLifeBJ(udg_GDD_DamageSource, GetUnitStateSwap(UNIT_STATE_LIFE, udg_GDD_DamageSource) - (I2R(GetHeroStatBJ(bj_HEROSTAT_AGI, udg_GDD_DamageSource, true)) * 0.25))
		DisableTrigger(GetTriggeringTrigger())
		UnitDamageTargetBJ(udg_GDD_DamageSource, udg_GDD_DamagedUnit, udg_GDD_Damage * 0.50, ATTACK_TYPE_MELEE, DAMAGE_TYPE_NORMAL)
		EnableTrigger(GetTriggeringTrigger())
	else
		if GetUnitAbilityLevelSwapped(FourCC("A04N"), udg_GDD_DamageSource) >= 1 then
			SetUnitLifeBJ(udg_GDD_DamageSource, GetUnitStateSwap(UNIT_STATE_LIFE, udg_GDD_DamageSource) + (I2R(GetHeroStatBJ(bj_HEROSTAT_STR, udg_GDD_DamageSource, true)) * 0.25))
			SetUnitLifeBJ(udg_GDD_DamagedUnit, GetUnitStateSwap(UNIT_STATE_LIFE, udg_GDD_DamagedUnit) + (udg_GDD_Damage * 0.40))
		else
			DisplayTextToForce(GetPlayersAll(), "TRIGSTR_4319")
		end
	end
end

--===========================================================================
function InitTrig_Padshii_2_skill_attack()
	gg_trg_Padshii_2_skill_attack = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_Padshii_2_skill_attack, "udg_GDD_Event", EQUAL, 0)
	TriggerAddCondition(gg_trg_Padshii_2_skill_attack, Condition(Trig_Padshii_2_skill_attackConditions))
	TriggerAddAction(gg_trg_Padshii_2_skill_attack, Trig_Padshii_2_skill_attackActions)
end

--===========================================================================
-- Trigger: Padshii 3 skill animation
--===========================================================================
function Trig_Padshii_3_skill_animationConditions()
	return GetSpellAbilityId() == FourCC("A04U")
end

function Trig_Padshii_3_skill_animationActions()
	SetUnitAnimation(GetTriggerUnit(), "Victory")
end

--===========================================================================
function InitTrig_Padshii_3_skill_animation()
	gg_trg_Padshii_3_skill_animation = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_3_skill_animation, EVENT_PLAYER_UNIT_SPELL_CAST)
	TriggerAddCondition(gg_trg_Padshii_3_skill_animation, Condition(Trig_Padshii_3_skill_animationConditions))
	TriggerAddAction(gg_trg_Padshii_3_skill_animation, Trig_Padshii_3_skill_animationActions)
end

--===========================================================================
-- Trigger: Padshii 3 skill add
--===========================================================================
function Trig_Padshii_3_skill_addConditions()
	return (GetSpellAbilityId() == FourCC("A04U")) and (GetUnitAbilityLevelSwapped(FourCC("A04M"), GetTriggerUnit()) >= 1)
end

function Trig_Padshii_3_skill_addActions()
	UnitAddAbilityBJ(FourCC("A04Q"), GetTriggerUnit())
	UnitAddAbilityBJ(FourCC("A04O"), GetTriggerUnit())
	UnitAddAbilityBJ(FourCC("A04S"), GetSpellTargetUnit())
	TriggerSleepAction(4.00)
	UnitRemoveAbilityBJ(FourCC("A04Q"), GetTriggerUnit())
	UnitRemoveAbilityBJ(FourCC("A04O"), GetTriggerUnit())
	UnitRemoveAbilityBJ(FourCC("A04S"), GetSpellTargetUnit())
end

--===========================================================================
function InitTrig_Padshii_3_skill_add()
	gg_trg_Padshii_3_skill_add = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_3_skill_add, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Padshii_3_skill_add, Condition(Trig_Padshii_3_skill_addConditions))
	TriggerAddAction(gg_trg_Padshii_3_skill_add, Trig_Padshii_3_skill_addActions)
end

--===========================================================================
-- Trigger: Padshii 3 skill add2
--===========================================================================
function Trig_Padshii_3_skill_add2Conditions()
	return (GetSpellAbilityId() == FourCC("A04U")) and (GetUnitAbilityLevelSwapped(FourCC("A04N"), GetTriggerUnit()) >= 1)
end

function Trig_Padshii_3_skill_add2Actions()
	UnitAddAbilityBJ(FourCC("A04P"), GetTriggerUnit())
	UnitAddAbilityBJ(FourCC("A04C"), GetTriggerUnit())
	UnitAddAbilityBJ(FourCC("A04R"), GetSpellTargetUnit())
	TriggerSleepAction(4.00)
	UnitRemoveAbilityBJ(FourCC("A04P"), GetTriggerUnit())
	UnitRemoveAbilityBJ(FourCC("A04C"), GetTriggerUnit())
	UnitRemoveAbilityBJ(FourCC("A04R"), GetSpellTargetUnit())
end

--===========================================================================
function InitTrig_Padshii_3_skill_add2()
	gg_trg_Padshii_3_skill_add2 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_3_skill_add2, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Padshii_3_skill_add2, Condition(Trig_Padshii_3_skill_add2Conditions))
	TriggerAddAction(gg_trg_Padshii_3_skill_add2, Trig_Padshii_3_skill_add2Actions)
end

--===========================================================================
-- Trigger: VolwebnicaSkill1
--===========================================================================
function Trig_VolwebnicaSkill1Conditions()
	return GetSpellAbilityId() == FourCC("A016")
end

function Trig_VolwebnicaSkill1Actions()
	if GetPlayerController(GetOwningPlayer(GetSpellTargetUnit())) == GetPlayerController(Player(PLAYER_NEUTRAL_AGGRESSIVE)) then
		UnitDamageTargetBJ(GetSpellAbilityUnit(), GetSpellTargetUnit(), (25.00 * I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit()))) + 75.00, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_NORMAL)
	else
		SetUnitLifeBJ(GetSpellTargetUnit(), GetUnitStateSwap(UNIT_STATE_LIFE, GetSpellTargetUnit()) + (75.00 + (I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit())) * 25.00)))
	end
end

--===========================================================================
function InitTrig_VolwebnicaSkill1()
	gg_trg_VolwebnicaSkill1 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_VolwebnicaSkill1, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_VolwebnicaSkill1, Condition(Trig_VolwebnicaSkill1Conditions))
	TriggerAddAction(gg_trg_VolwebnicaSkill1, Trig_VolwebnicaSkill1Actions)
end

--===========================================================================
-- Trigger: HElf0 Magic
--===========================================================================
function Trig_HElf0_MagicConditions()
	return GetSpellAbilityId() == FourCC("A001")
end

function Trig_HElf0_MagicActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	-- //////////
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181, GetSpellTargetUnit())
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x57259F3B, I2R(GetHeroInt(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), true)))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9B34A336, LoadReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x7A49924C))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648, I2R(GetUnitAbilityLevel(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), GetSpellAbilityId())))
	-- //////////
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5, 10.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x57259F3B))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF, 1.00 + (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * 0.00))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1703458A, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1703458A) * (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9B34A336) + 1.00))
	-- //////////
	PK_DE_DamageTarget(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181), LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F), udg_type_elemental, ATTACK_TYPE_NORMAL, WEAPON_TYPE_WHOKNOWS, false)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_HElf0_Magic()
	gg_trg_HElf0_Magic = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_HElf0_Magic, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_HElf0_Magic, Condition(Trig_HElf0_MagicConditions))
	TriggerAddAction(gg_trg_HElf0_Magic, Trig_HElf0_MagicActions)
end

--===========================================================================
-- Trigger: HElf0 Heal
--===========================================================================
function Trig_HElf0_HealConditions()
	return GetSpellAbilityId() == FourCC("A000")
end

function Trig_HElf0_HealActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	-- //////////
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181, GetSpellTargetUnit())
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x57259F3B, I2R(GetHeroInt(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), true)))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9B34A336, LoadReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648, I2R(GetUnitAbilityLevel(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), GetSpellAbilityId())))
	-- //////////
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5, 10.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x57259F3B))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF, 1.00 + (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * 0.00))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1703458A, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1703458A) * (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9B34A336) + 1.00))
	-- //////////
	udg_NextHealAmount = LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F)
	udg_NextHealSource = LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)
	udg_NextHealTarget = LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181)
	ConditionalTriggerExecute(gg_trg_Heal_Unit)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_HElf0_Heal()
	gg_trg_HElf0_Heal = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_HElf0_Heal, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_HElf0_Heal, Condition(Trig_HElf0_HealConditions))
	TriggerAddAction(gg_trg_HElf0_Heal, Trig_HElf0_HealActions)
end

--===========================================================================
-- Trigger: Shaman1 Lightning Strike
--===========================================================================
function Trig_Shaman1_Lightning_StrikeConditions()
	return GetSpellAbilityId() == FourCC("A00T")
end

function Trig_Shaman1_Lightning_StrikeActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	-- //////////
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181, GetSpellTargetUnit())
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x57259F3B, I2R(GetHeroInt(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), true)))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9B34A336, LoadReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x7A49924C))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648, I2R(GetUnitAbilityLevel(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), GetSpellAbilityId())))
	-- //////////
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E, 50.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5, 50.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x57259F3B))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF, 0.50 + (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * 0.50))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1703458A, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1703458A) * (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9B34A336) + 1.00))
	-- //////////
	PK_DE_DamageTarget(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181), LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F), udg_type_elemental, ATTACK_TYPE_NORMAL, WEAPON_TYPE_WHOKNOWS, false)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Shaman1_Lightning_Strike()
	gg_trg_Shaman1_Lightning_Strike = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Shaman1_Lightning_Strike, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Shaman1_Lightning_Strike, Condition(Trig_Shaman1_Lightning_StrikeConditions))
	TriggerAddAction(gg_trg_Shaman1_Lightning_Strike, Trig_Shaman1_Lightning_StrikeActions)
end

--===========================================================================
-- Trigger: Spawn Souls
--===========================================================================
function Trig_Spawn_SoulsActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			CreateNUnitsAtLoc(1, FourCC("e000"), ConvertedPlayer(GetForLoopIndexA()), GetRectCenter(gg_rct_WispSpawn), bj_UNIT_FACING)
			SelectUnitForPlayerSingle(GetLastCreatedUnit(), ConvertedPlayer(GetForLoopIndexA()))
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Spawn_Souls()
	gg_trg_Spawn_Souls = CreateTrigger()
	TriggerAddAction(gg_trg_Spawn_Souls, Trig_Spawn_SoulsActions)
end

--===========================================================================
-- Trigger: Pick Human
--===========================================================================
function Trig_Pick_HumanConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_HumanActions()
	RemoveUnit(GetTriggerUnit())
	CreateNUnitsAtLoc(1, FourCC("H001"), GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetLastCreatedUnit()), 0)
	CreateNUnitsAtLoc(1, FourCC("U002"), GetOwningPlayer(GetTriggerUnit()), GetRectCenter(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] = 1
end

--===========================================================================
function InitTrig_Pick_Human()
	gg_trg_Pick_Human = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Human, gg_rct_PickHuman)
	TriggerAddCondition(gg_trg_Pick_Human, Condition(Trig_Pick_HumanConditions))
	TriggerAddAction(gg_trg_Pick_Human, Trig_Pick_HumanActions)
end

--===========================================================================
-- Trigger: Pick Orc
--===========================================================================
function Trig_Pick_OrcConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_OrcActions()
	RemoveUnit(GetTriggerUnit())
	CreateNUnitsAtLoc(1, FourCC("H004"), GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetLastCreatedUnit()), 0)
	CreateNUnitsAtLoc(1, FourCC("U002"), GetOwningPlayer(GetTriggerUnit()), GetRectCenter(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] = 1
end

--===========================================================================
function InitTrig_Pick_Orc()
	gg_trg_Pick_Orc = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Orc, gg_rct_PickOrc)
	TriggerAddCondition(gg_trg_Pick_Orc, Condition(Trig_Pick_OrcConditions))
	TriggerAddAction(gg_trg_Pick_Orc, Trig_Pick_OrcActions)
end

--===========================================================================
-- Trigger: Pick MageElf
--===========================================================================
function Trig_Pick_MageElfConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_MageElfActions()
	RemoveUnit(GetTriggerUnit())
	CreateNUnitsAtLoc(1, FourCC("H00K"), GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetLastCreatedUnit()), 0)
	CreateNUnitsAtLoc(1, FourCC("U002"), GetOwningPlayer(GetTriggerUnit()), GetRectCenter(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] = 1
end

--===========================================================================
function InitTrig_Pick_MageElf()
	gg_trg_Pick_MageElf = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_MageElf, gg_rct_PickHightElf)
	TriggerAddCondition(gg_trg_Pick_MageElf, Condition(Trig_Pick_MageElfConditions))
	TriggerAddAction(gg_trg_Pick_MageElf, Trig_Pick_MageElfActions)
end

--===========================================================================
-- Trigger: Pick Elf
--===========================================================================
function Trig_Pick_ElfConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_ElfActions()
	RemoveUnit(GetTriggerUnit())
	CreateNUnitsAtLoc(1, FourCC("H002"), GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetLastCreatedUnit()), 0)
	CreateNUnitsAtLoc(1, FourCC("U002"), GetOwningPlayer(GetTriggerUnit()), GetRectCenter(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] = 1
end

--===========================================================================
function InitTrig_Pick_Elf()
	gg_trg_Pick_Elf = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Elf, gg_rct_PickElf)
	TriggerAddCondition(gg_trg_Pick_Elf, Condition(Trig_Pick_ElfConditions))
	TriggerAddAction(gg_trg_Pick_Elf, Trig_Pick_ElfActions)
end

--===========================================================================
-- Trigger: Proff 1 Setup
--===========================================================================
function Trig_Proff_1_SetupActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, 0)
	-- --------------------
	-- Berserk
	udg_Proff_takeRect[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = gg_rct________________100
	udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("I001")
	udg_Proff_unit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("H004")
	udg_Proff_newUnit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("H00B")
	udg_Proff_skill1[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A012")
	udg_Proff_skill2[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A00V")
	udg_Proff_skill3[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A013")
	-- --------------------
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, 1)
	-- --------------------
	-- Shaman
	udg_Proff_takeRect[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = gg_rct________________102
	udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("I002")
	udg_Proff_unit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("H004")
	udg_Proff_newUnit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("H00F")
	udg_Proff_skill1[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A00T")
	udg_Proff_skill2[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A01R")
	udg_Proff_skill3[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A017")
	-- --------------------
	udg_Proff_count = 2
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Proff_1_Setup()
	gg_trg_Proff_1_Setup = CreateTrigger()
	TriggerAddAction(gg_trg_Proff_1_Setup, Trig_Proff_1_SetupActions)
end

--===========================================================================
-- Trigger: Proff 1 Get
--===========================================================================
function Trig_Proff_1_GetConditions()
	return GetHeroLevel(GetEnteringUnit()) >= 10
end

function Trig_Proff_1_GetActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, -1)
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = udg_Proff_count
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if PK_DistanceBetween(GetWidgetX(GetTriggerUnit()), GetWidgetY(GetTriggerUnit()), GetRectCenterX(udg_Proff_takeRect[bj_forLoopAIndex]), GetRectCenterY(udg_Proff_takeRect[bj_forLoopAIndex])) <= 150.00 then
			SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, bj_forLoopAIndex)
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	if LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) == -1 then
		DisplayTimedTextToPlayer(Player(0), 0, 0, 30, "TRIGSTR_5645")
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	if (GetUnitTypeId(GetEnteringUnit()) == udg_Proff_unit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)]) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)]) == true) then
	else
		DisplayTimedTextToPlayer(Player(0), 0, 0, 30, "TRIGSTR_5709")
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x571B6555, GetHeroXP(GetTriggerUnit()))
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)]))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 6
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		UnitRemoveItemFromSlotSwapped(bj_forLoopAIndex, GetEnteringUnit())
		YDTRIGGER_SET_item(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1769D332 + bj_forLoopAIndex, GetLastRemovedItem())
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	RemoveUnit(GetEnteringUnit())
	bj_lastCreatedUnit = CreateUnitAtLoc(GetOwningPlayer(GetTriggerUnit()), udg_Proff_newUnit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)], GetUnitLoc(GetTriggerUnit()), GetUnitFacing(GetTriggerUnit()))
	UnitAddAbility(GetLastCreatedUnit(), udg_Proff_skill1[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)])
	UnitAddAbility(GetLastCreatedUnit(), udg_Proff_skill2[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)])
	UnitAddAbility(GetLastCreatedUnit(), udg_Proff_skill3[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)])
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 6
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		UnitAddItem(GetLastCreatedUnit(), LoadItemHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1769D332 + bj_forLoopAIndex))
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	AddHeroXP(GetLastCreatedUnit(), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x571B6555), false)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Proff_1_Get()
	gg_trg_Proff_1_Get = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff_1_Get, gg_rct________________100)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff_1_Get, gg_rct________________102)
	TriggerAddCondition(gg_trg_Proff_1_Get, Condition(Trig_Proff_1_GetConditions))
	TriggerAddAction(gg_trg_Proff_1_Get, Trig_Proff_1_GetActions)
end

--===========================================================================
-- Trigger: Proff1 Sham
--===========================================================================
function Trig_Proff1_ShamConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I002")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H004"))
end

function Trig_Proff1_ShamActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I002")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00F"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Sham()
	gg_trg_Proff1_Sham = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Sham)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Sham, gg_rct________________102)
	TriggerAddCondition(gg_trg_Proff1_Sham, Condition(Trig_Proff1_ShamConditions))
	TriggerAddAction(gg_trg_Proff1_Sham, Trig_Proff1_ShamActions)
end

--===========================================================================
-- Trigger: Proff1 DarkMag
--===========================================================================
function Trig_Proff1_DarkMagConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I003")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H001"))
end

function Trig_Proff1_DarkMagActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I003")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00J"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_DarkMag()
	gg_trg_Proff1_DarkMag = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_DarkMag)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_DarkMag, gg_rct________________103)
	TriggerAddCondition(gg_trg_Proff1_DarkMag, Condition(Trig_Proff1_DarkMagConditions))
	TriggerAddAction(gg_trg_Proff1_DarkMag, Trig_Proff1_DarkMagActions)
end

--===========================================================================
-- Trigger: Proff1 Knight
--===========================================================================
function Trig_Proff1_KnightConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I004")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H001"))
end

function Trig_Proff1_KnightActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I004")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00A"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Knight()
	gg_trg_Proff1_Knight = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Knight)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Knight, gg_rct________________100)
	TriggerAddCondition(gg_trg_Proff1_Knight, Condition(Trig_Proff1_KnightConditions))
	TriggerAddAction(gg_trg_Proff1_Knight, Trig_Proff1_KnightActions)
end

--===========================================================================
-- Trigger: Proff1 Volshenica
--===========================================================================
function Trig_Proff1_VolshenicaConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00Z")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H00K"))
end

function Trig_Proff1_VolshenicaActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00Z")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00E"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Volshenica()
	gg_trg_Proff1_Volshenica = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Volshenica)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Volshenica, gg_rct________________104)
	TriggerAddCondition(gg_trg_Proff1_Volshenica, Condition(Trig_Proff1_VolshenicaConditions))
	TriggerAddAction(gg_trg_Proff1_Volshenica, Trig_Proff1_VolshenicaActions)
end

--===========================================================================
-- Trigger: Proff1 Gonec
--===========================================================================
function Trig_Proff1_GonecConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00W")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H00K"))
end

function Trig_Proff1_GonecActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00W")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00C"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Gonec()
	gg_trg_Proff1_Gonec = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Gonec)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Gonec, gg_rct________________105)
	TriggerAddCondition(gg_trg_Proff1_Gonec, Condition(Trig_Proff1_GonecConditions))
	TriggerAddAction(gg_trg_Proff1_Gonec, Trig_Proff1_GonecActions)
end

--===========================================================================
-- Trigger: Proff1 Archer
--===========================================================================
function Trig_Proff1_ArcherConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00U")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H00K"))
end

function Trig_Proff1_ArcherActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00U")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00I"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Archer()
	gg_trg_Proff1_Archer = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Archer)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Archer, gg_rct________________106)
	TriggerAddCondition(gg_trg_Proff1_Archer, Condition(Trig_Proff1_ArcherConditions))
	TriggerAddAction(gg_trg_Proff1_Archer, Trig_Proff1_ArcherActions)
end

--===========================================================================
-- Trigger: Proff1 CURSED
--===========================================================================
function Trig_Proff1_CURSEDConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00Y")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H00K"))
end

function Trig_Proff1_CURSEDActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00Y")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00L"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_CURSED()
	gg_trg_Proff1_CURSED = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_CURSED)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_CURSED, gg_rct________________107)
	TriggerAddCondition(gg_trg_Proff1_CURSED, Condition(Trig_Proff1_CURSEDConditions))
	TriggerAddAction(gg_trg_Proff1_CURSED, Trig_Proff1_CURSEDActions)
end

--===========================================================================
-- Trigger: Proff1 BDruid
--===========================================================================
function Trig_Proff1_BDruidConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00X")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H002"))
end

function Trig_Proff1_BDruidActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00X")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00D"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_BDruid()
	gg_trg_Proff1_BDruid = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_BDruid)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_BDruid, gg_rct________________108)
	TriggerAddCondition(gg_trg_Proff1_BDruid, Condition(Trig_Proff1_BDruidConditions))
	TriggerAddAction(gg_trg_Proff1_BDruid, Trig_Proff1_BDruidActions)
end

--===========================================================================
-- Trigger: Proff1 Mage
--===========================================================================
function Trig_Proff1_MageConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H002"))) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00V")) == true)
end

function Trig_Proff1_MageActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00V")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00H"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Mage()
	gg_trg_Proff1_Mage = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Mage)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Mage, gg_rct________________109)
	TriggerAddCondition(gg_trg_Proff1_Mage, Condition(Trig_Proff1_MageConditions))
	TriggerAddAction(gg_trg_Proff1_Mage, Trig_Proff1_MageActions)
end

--===========================================================================
-- Trigger: Proff1 Druid
--===========================================================================
function Trig_Proff1_DruidConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00S")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H002"))
end

function Trig_Proff1_DruidActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00S")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00G"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Druid()
	gg_trg_Proff1_Druid = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Druid)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Druid, gg_rct________________111)
	TriggerAddCondition(gg_trg_Proff1_Druid, Condition(Trig_Proff1_DruidConditions))
	TriggerAddAction(gg_trg_Proff1_Druid, Trig_Proff1_DruidActions)
end

--===========================================================================
-- Trigger: Respawn
--===========================================================================
function Trig_RespawnConditions()
	return GetDyingUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]
end

function Trig_RespawnActions()
	StartTimerBJ(udg_ReviveHeroSeconds[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], false, 10.00)
	CreateTimerDialogBJ(GetLastCreatedTimerBJ(), GetPlayerName(GetOwningPlayer(GetDyingUnit())))
	udg_DeathTimer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))] = GetLastCreatedTimerDialogBJ()
	TimerDialogDisplayForPlayerBJ(true, udg_DeathTimer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], GetOwningPlayer(GetDyingUnit()))
	TriggerSleepAction(10.00)
	DestroyTimerDialog(udg_DeathTimer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))])
	ReviveHeroLoc(GetDyingUnit(), GetRectCenter(gg_rct_HeroSpawn1stVillage), true)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetDyingUnit()), GetUnitLoc(GetDyingUnit()), 1.00)
	SelectUnitForPlayerSingle(GetDyingUnit(), GetOwningPlayer(GetDyingUnit()))
	AddSpecialEffectTargetUnitBJ("origin", GetDyingUnit(), "Abilities\\Spells\\Human\\Resurrect\\ResurrectCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Respawn()
	gg_trg_Respawn = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Respawn, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Respawn, Condition(Trig_RespawnConditions))
	TriggerAddAction(gg_trg_Respawn, Trig_RespawnActions)
end

--===========================================================================
-- Trigger: PetToggleShow
--
-- PetShow 
-- 0 - hidden
-- 1 - follow
-- 2 - cooldown
--===========================================================================
function Trig_PetToggleShowConditions()
	return (IsUnitAliveBJ(udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())]) == true) and (udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] ~= 2)
end

function Trig_PetToggleShowActions()
	if udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] == 0 then
		udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] = 2
		AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], GetUnitLoc(udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())]))
		AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		TriggerSleepAction(2)
		udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] = 1
	else
		if udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] == 1 then
			udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] = 2
			AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
			DestroyEffect(bj_lastCreatedEffect)
			SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], GetRandomLocInRect(gg_rct________________098))
			AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
			DestroyEffect(bj_lastCreatedEffect)
			TriggerSleepAction(2)
			udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] = 0
		end
	end
end

--===========================================================================
function InitTrig_PetToggleShow()
	gg_trg_PetToggleShow = CreateTrigger()
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(0))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(1))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(2))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(3))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(4))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(5))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(6))
	TriggerAddCondition(gg_trg_PetToggleShow, Condition(Trig_PetToggleShowConditions))
	TriggerAddAction(gg_trg_PetToggleShow, Trig_PetToggleShowActions)
end

--===========================================================================
-- Trigger: PetTPNear
--===========================================================================
function Trig_PetTPNearActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if (DistanceBetweenPoints(GetUnitLoc(udg_PetHero[GetForLoopIndexA()]), GetUnitLoc(udg_Pet[GetForLoopIndexA()])) >= 650.00) and (udg_PetShow[GetForLoopIndexA()] == 1) then
			AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetForLoopIndexA()]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
			SetUnitPositionLoc(udg_Pet[GetForLoopIndexA()], GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(udg_PetHero[GetForLoopIndexA()]), 150.00, 150.00)))
			AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetForLoopIndexA()], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_PetTPNear()
	gg_trg_PetTPNear = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetTPNear, 2)
	TriggerAddAction(gg_trg_PetTPNear, Trig_PetTPNearActions)
end

--===========================================================================
-- Trigger: PetFollow
--===========================================================================
function Trig_PetFollowActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if (DistanceBetweenPoints(GetUnitLoc(udg_PetHero[GetForLoopIndexA()]), GetUnitLoc(udg_Pet[GetForLoopIndexA()])) >= 300.00) and (udg_PetShow[GetForLoopIndexA()] == 1) then
			IssueTargetOrderById(udg_Pet[GetForLoopIndexA()], 851990, udg_PetHero[GetForLoopIndexA()])
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_PetFollow()
	gg_trg_PetFollow = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetFollow, 2.00)
	TriggerAddAction(gg_trg_PetFollow, Trig_PetFollowActions)
end

--===========================================================================
-- Trigger: PetAfraidAttack
--===========================================================================
function Trig_PetAfraidAttackConditions()
	return ((GetOwningPlayer(GetAttacker()) == Player(PLAYER_NEUTRAL_AGGRESSIVE)) and (GetOwningPlayer(GetAttackedUnitBJ()) == GetOwningPlayer(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))]))) and (udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))] == 1)
end

function Trig_PetAfraidAttackFunc001001001()
	return GetFilterPlayer() == GetOwningPlayer(GetAttackedUnitBJ())
end

function Trig_PetAfraidAttackActions()
	DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(Trig_PetAfraidAttackFunc001001001)), "TRIGSTR_4413")
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))] = 0
	AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))], GetRandomLocInRect(gg_rct________________098))
	AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_PetAfraidAttack()
	gg_trg_PetAfraidAttack = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttack, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_PetAfraidAttack, Condition(Trig_PetAfraidAttackConditions))
	TriggerAddAction(gg_trg_PetAfraidAttack, Trig_PetAfraidAttackActions)
end

--===========================================================================
-- Trigger: PetAfraidAttaced
--===========================================================================
function Trig_PetAfraidAttacedConditions()
	return ((GetOwningPlayer(GetAttackedUnitBJ()) == Player(PLAYER_NEUTRAL_AGGRESSIVE)) and (GetOwningPlayer(GetAttacker()) == GetOwningPlayer(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))]))) and (udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))] == 1)
end

function Trig_PetAfraidAttacedFunc001001001()
	return GetFilterPlayer() == GetOwningPlayer(GetAttacker())
end

function Trig_PetAfraidAttacedActions()
	DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(Trig_PetAfraidAttacedFunc001001001)), "TRIGSTR_4843")
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))] = 0
	AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))], GetRandomLocInRect(gg_rct________________098))
	AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_PetAfraidAttaced()
	gg_trg_PetAfraidAttaced = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttaced, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_PetAfraidAttaced, Condition(Trig_PetAfraidAttacedConditions))
	TriggerAddAction(gg_trg_PetAfraidAttaced, Trig_PetAfraidAttacedActions)
end

--===========================================================================
-- Trigger: PetAfraidCast
--===========================================================================
function Trig_PetAfraidCastConditions()
	return ((GetSpellAbilityUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))]) and (GetOwningPlayer(GetSpellTargetUnit()) == Player(PLAYER_NEUTRAL_AGGRESSIVE))) and (udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))] == 1)
end

function Trig_PetAfraidCastFunc001001001()
	return GetFilterPlayer() == GetOwningPlayer(GetSpellAbilityUnit())
end

function Trig_PetAfraidCastActions()
	DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(Trig_PetAfraidCastFunc001001001)), "TRIGSTR_4414")
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))] = 0
	AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))], GetRandomLocInRect(gg_rct________________098))
	AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_PetAfraidCast()
	gg_trg_PetAfraidCast = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidCast, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_PetAfraidCast, Condition(Trig_PetAfraidCastConditions))
	TriggerAddAction(gg_trg_PetAfraidCast, Trig_PetAfraidCastActions)
end

--===========================================================================
-- Trigger: PetSyncHP
--===========================================================================
function Trig_PetSyncHPActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if R2I(GetUnitLifePercent(udg_PetHero[GetForLoopIndexA()])) >= 5 then
			SetUnitLifePercentBJ(udg_Pet[GetForLoopIndexA()], GetUnitLifePercent(udg_PetHero[GetForLoopIndexA()]))
			SetUnitManaPercentBJ(udg_Pet[GetForLoopIndexA()], GetUnitManaPercent(udg_PetHero[GetForLoopIndexA()]))
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_PetSyncHP()
	gg_trg_PetSyncHP = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetSyncHP, 0.50)
	TriggerAddAction(gg_trg_PetSyncHP, Trig_PetSyncHPActions)
end

--===========================================================================
-- Trigger: PetPotions
--===========================================================================
function Trig_PetPotionsConditions()
	return GetTriggerUnit() == udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]
end

function Trig_PetPotionsActions()
	if GetItemTypeId(GetManipulatedItem()) == FourCC("I017") then
		SetUnitLifeBJ(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], GetUnitStateSwap(UNIT_STATE_LIFE, udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]) + 150.00)
		AddSpecialEffectTargetUnitBJ("chest", udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], "Abilities\\Spells\\Human\\Heal\\HealTarget.mdl")
	else
		if GetItemTypeId(GetManipulatedItem()) == FourCC("I018") then
			SetUnitManaBJ(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], GetUnitStateSwap(UNIT_STATE_MANA, udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]) + 50.00)
			AddSpecialEffectTargetUnitBJ("chest", udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], "Abilities\\Spells\\Items\\AIma\\AImaTarget.mdl")
		end
	end
end

--===========================================================================
function InitTrig_PetPotions()
	gg_trg_PetPotions = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetPotions, EVENT_PLAYER_UNIT_USE_ITEM)
	TriggerAddCondition(gg_trg_PetPotions, Condition(Trig_PetPotionsConditions))
	TriggerAddAction(gg_trg_PetPotions, Trig_PetPotionsActions)
end

--===========================================================================
-- Trigger: PetTPTown
--===========================================================================
function Trig_PetTPTownConditions()
	return GetSpellAbilityId() == FourCC("A04X")
end

function Trig_PetTPTownFunc001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_PetTPTownFunc001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT2T1))
	DestroyEffect(bj_lastCreatedEffect)
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_PetTPTownActions()
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetOwningPlayer(GetTriggerUnit()), Condition(Trig_PetTPTownFunc001001002)), Trig_PetTPTownFunc001A)
end

--===========================================================================
function InitTrig_PetTPTown()
	gg_trg_PetTPTown = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetTPTown, EVENT_PLAYER_UNIT_SPELL_CAST)
	TriggerAddCondition(gg_trg_PetTPTown, Condition(Trig_PetTPTownConditions))
	TriggerAddAction(gg_trg_PetTPTown, Trig_PetTPTownActions)
end

--===========================================================================
-- Trigger: PetLevel
--===========================================================================
function Trig_PetLevelConditions()
	return GetLevelingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))]
end

function Trig_PetLevelActions()
	SuspendHeroXPBJ(true, udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
	SetHeroLevelBJ(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))], GetHeroLevel(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))]) + 5, false)
	SuspendHeroXPBJ(false, udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
end

--===========================================================================
function InitTrig_PetLevel()
	gg_trg_PetLevel = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetLevel, EVENT_PLAYER_HERO_LEVEL)
	TriggerAddCondition(gg_trg_PetLevel, Condition(Trig_PetLevelConditions))
	TriggerAddAction(gg_trg_PetLevel, Trig_PetLevelActions)
end

--===========================================================================
-- Trigger: PetHeroDead
--===========================================================================
function Trig_PetHeroDeadConditions()
	return GetDyingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]
end

function Trig_PetHeroDeadActions()
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))] = 0
	AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], GetRandomLocInRect(gg_rct________________110))
	AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_PetHeroDead()
	gg_trg_PetHeroDead = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetHeroDead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_PetHeroDead, Condition(Trig_PetHeroDeadConditions))
	TriggerAddAction(gg_trg_PetHeroDead, Trig_PetHeroDeadActions)
end

--===========================================================================
-- Trigger: Setup System
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Setup_SystemActions()
	-- total number of existing quests using this system.
	udg_Number_Total_Quest = 11
	-- put here the message that is displayed to the player when he gets a new quest.
	udg_New_Quest_Message = "|cffffcc00New Quest|r"
	-- put here the message that is displayed to the player when he kill all the required monsters.
	udg_Complete_Quest_Message = "|cFF999999Come back for you reward.|r"
	-- put here the message that is displayed to the player when he complete the mission and get your reward.
	udg_End_Quest_Message = "|cff00ff00Quest completed!|r"
	udg_Quest_DescriptionR_End = "Come back for reward."
	-- don't mess
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_Number_Total_Quest
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_Quest_Index[GetForLoopIndexA()] = 100 * GetForLoopIndexA()
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	ConditionalTriggerExecute(gg_trg_Setup_Quests_1_to_10)
	ConditionalTriggerExecute(gg_trg_Setup_Quests_11_to_20)
	ConditionalTriggerExecute(gg_trg_Setup_Quests_QMarks)
end

--===========================================================================
function InitTrig_Setup_System()
	gg_trg_Setup_System = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Setup_System, 2.00)
	TriggerAddAction(gg_trg_Setup_System, Trig_Setup_SystemActions)
end

--===========================================================================
-- Trigger: Setup Quests QMarks
--===========================================================================
function Trig_Setup_Quests_QMarksActions()
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02I_0246, "war3mapImported\\QuestYellow0.mdx")
	udg_Q_Mark[udg_Quest_Index[1]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[4]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02A_0101, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[7]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02D_0001, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[8]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02C_0245, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[10]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h005_0030, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[11]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02B_0480, "war3mapImported\\QuestYellow0_Portrait.mdx")
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h029_0757, "war3mapImported\\QuestYellow0_Portrait.mdx")
end

--===========================================================================
function InitTrig_Setup_Quests_QMarks()
	gg_trg_Setup_Quests_QMarks = CreateTrigger()
	DisableTrigger(gg_trg_Setup_Quests_QMarks)
	TriggerAddAction(gg_trg_Setup_Quests_QMarks, Trig_Setup_Quests_QMarksActions)
end

--===========================================================================
-- Trigger: Setup Quests 1 to 10
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Setup_Quests_1_to_10Actions()
	-- ---------------------------------------------- Quest 1 --------------------------------------------------
	udg_Quest_Number = 1
	-- choose the item that represents the quest in NPC.
	-- insert here the quest name.
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02I_0246
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wolves"
	-- put here the description that will appear in the menu of quests.
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF4FAD00Part 1|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Forest wolves|r."
	-- put here the path of the icon that will be used in the quest within the f9 menu.
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
	-- insert here the name that will appear on the creep count.
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Forest wolves|r"
	-- Objective Options
	-- define the kind of creep who should be killed.
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n001")
	-- and here the amount.
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 5 + udg_PlayersCount
	-- Reward Options
	-- the amount of reward in gold
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 100
	-- the amount of reward in Lumber
	udg_Reward_Lumber[udg_Quest_Index[udg_Quest_Number]] = 0
	-- the amount of reward in Experience.
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 100
	-- Reward Items Options
	-- items will reward this quest?
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = false
	-- Choose a maximum of 6 items for the quest reward.
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	-- if the items they possess loads set here.
	-- if you have no loads, leave the value at 0.
	udg_Charges_Item1[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item2[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item3[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item4[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item5[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item6[udg_Quest_Index[udg_Quest_Number]] = 0
	-- ---------------------------------------------- Quest 2 --------------------------------------------------
	udg_Quest_Number = 2
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02I_0246
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wolves"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFFF9040Part 2|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Old wolves|r."
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Old wolves|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n005")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 2 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 150
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 150
	-- ---------------------------------------------- Quest 3 --------------------------------------------------
	udg_Quest_Number = 3
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02I_0246
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wolves"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Wolfern|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Wolfern|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n004")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 1
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 150
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 200
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00C")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00D")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I008")
	-- ---------------------------------------------- Quest 4 --------------------------------------------------
	udg_Quest_Number = 4
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h01Q_0026
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wild Forest"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF4FAD00Part 1|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Get |cFFC22700blood of|r |cffffcc00Beorn|r."
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Beorns|r |cFF999999(blood)|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n009")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 5 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 200
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 250
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00K")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00I")
	-- ---------------------------------------------- Quest 5 --------------------------------------------------
	udg_Quest_Number = 5
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h01Q_0026
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wild Forest"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFFF9040Part 2|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Enchant 3 |cffffcc00Evil beorns|r."
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Beorns|r |cFF999999(tried to enchant)|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = GetUnitTypeId(nil)
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 3
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 200
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 350
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00A")
	-- ---------------------------------------------- Quest 6 --------------------------------------------------
	udg_Quest_Number = 6
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h01Q_0026
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wild Forest"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5-10th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill: |cffffcc00Bernaoz|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Bernaoz|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n00G")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 1
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 250
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 500
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00K")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I015")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01L")
	udg_Reward_Item4[udg_Quest_Index[udg_RandomNumber]] = FourCC("I02C")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01P")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01P")
	-- ---------------------------------------------- Quest 7 --------------------------------------------------
	udg_Quest_Number = 7
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02A_0101
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 30
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Spider Queen"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (10th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cFF4D4464Amatista|r |Cff999999Black Queen|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNSpider.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cFF4D4464Amatista|r |Cff999999Black Queen|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n00E")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 1
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 550
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 1550
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00J")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00L")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01O")
	udg_Reward_Item4[udg_Quest_Index[udg_RandomNumber]] = FourCC("I00L")
	-- ---------------------------------------------- Quest 8 --------------------------------------------------
	udg_Quest_Number = 8
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02D_0001
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 30
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Spiders venom"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Recepies|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF999999Repeatable|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cFFffcc00Poisonous spiders|r, and get their venom."
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNCorrosiveBreath.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cFFffcc00Poisonous spiders|r |cFF999999(Venom Sacs)|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n00D")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 3 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 450
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 1200
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02E")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02F")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01M")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01N")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I020")
	-- ---------------------------------------------- Quest 9 --------------------------------------------------
	udg_Quest_Number = 9
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02A_0101
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 40
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Battle plans"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Set items|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Talk to Eydirsgul"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNScout.blp"
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 1100
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 5500
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02B")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02M")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I028")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I027")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02O")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I021")
	-- ---------------------------------------------- Quest 10 --------------------------------------------------
	udg_Quest_Number = 10
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02C_0245
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 35
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Mystery energy"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Recepies|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF999999Repeatable|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill: |cffffcc00Sowuh|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNOwlBear.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Sowuh|r |cFF999999(Blighted Core)|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n006")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 5 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 650
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 2500
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	-- Choose a maximum of 6 items for the quest reward.
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01S")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02R")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02T")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02V")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01T")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I025")
end

--===========================================================================
function InitTrig_Setup_Quests_1_to_10()
	gg_trg_Setup_Quests_1_to_10 = CreateTrigger()
	DisableTrigger(gg_trg_Setup_Quests_1_to_10)
	TriggerAddAction(gg_trg_Setup_Quests_1_to_10, Trig_Setup_Quests_1_to_10Actions)
end

--===========================================================================
-- Trigger: Setup Quests 11 to 20
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Setup_Quests_11_to_20Actions()
	-- ---------------------------------------------- Quest 11 --------------------------------------------------
	udg_Quest_Number = 11
	-- choose the item that represents the quest in NPC.
	-- insert here the quest name.
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h005_0030
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 35
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Mystery rage"
	-- put here the description that will appear in the menu of quests.
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Recepies|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF999999Repeatable|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill: |cFFffcc00Wild Owls|r"
	-- put here the path of the icon that will be used in the quest within the f9 menu.
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNOwlBear.blp"
	-- insert here the name that will appear on the creep count.
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cFFffcc00Wild Owls|r |cFF999999(Tainted Feathers)|r"
	-- Objective Options
	-- define the kind of creep who should be killed.
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n003")
	-- and here the amount.
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 8 + udg_PlayersCount
	-- Reward Options
	-- the amount of reward in gold
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 650
	-- the amount of reward in Lumber
	udg_Reward_Lumber[udg_Quest_Index[udg_Quest_Number]] = 0
	-- the amount of reward in Experience.
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 2500
	-- Reward Items Options
	-- items will reward this quest?
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	-- Choose a maximum of 6 items for the quest reward.
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I022")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01A")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02W")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02Q")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02X")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02S")
	-- if the items they possess loads set here.
	-- if you have no loads, leave the value at 0.
	udg_Charges_Item1[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item2[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item3[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item4[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item5[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item6[udg_Quest_Index[udg_Quest_Number]] = 0
end

--===========================================================================
function InitTrig_Setup_Quests_11_to_20()
	gg_trg_Setup_Quests_11_to_20 = CreateTrigger()
	DisableTrigger(gg_trg_Setup_Quests_11_to_20)
	TriggerAddAction(gg_trg_Setup_Quests_11_to_20, Trig_Setup_Quests_11_to_20Actions)
end

--===========================================================================
-- Trigger: Quest 1 wolf
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_1_wolfConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))
end

function Trig_Quest_1_wolfActions()
	udg_Quest_Number = udg_Quest_Index[1]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4872")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4873")
		end
	end
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4877")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
	end
	-- COMPLETE QUEST
end

--===========================================================================
function InitTrig_Quest_1_wolf()
	gg_trg_Quest_1_wolf = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_1_wolf, 150.00, gg_unit_h02I_0246)
	TriggerAddCondition(gg_trg_Quest_1_wolf, Condition(Trig_Quest_1_wolfConditions))
	TriggerAddAction(gg_trg_Quest_1_wolf, Trig_Quest_1_wolfActions)
end

--===========================================================================
-- Trigger: Quest 2 wolf
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_2_wolfConditions()
	return ((IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[1]]) == true)
end

function Trig_Quest_2_wolfActions()
	udg_Quest_Number = udg_Quest_Index[2]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4875")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4883")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4955")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_2_wolf()
	gg_trg_Quest_2_wolf = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_2_wolf, 150.00, gg_unit_h02I_0246)
	TriggerAddCondition(gg_trg_Quest_2_wolf, Condition(Trig_Quest_2_wolfConditions))
	TriggerAddAction(gg_trg_Quest_2_wolf, Trig_Quest_2_wolfActions)
end

--===========================================================================
-- Trigger: Quest 3 wolf
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_3_wolfConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[2]]) == true)
end

function Trig_Quest_3_wolfActions()
	udg_Quest_Number = udg_Quest_Index[3]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_2841")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4884")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4887")
		DestroyEffect(udg_Q_Mark[udg_Quest_Index[4]])
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[4]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[4]] = bj_lastCreatedEffect
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4956")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_3_wolf()
	gg_trg_Quest_3_wolf = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_3_wolf, 150.00, gg_unit_h02I_0246)
	TriggerAddCondition(gg_trg_Quest_3_wolf, Condition(Trig_Quest_3_wolfConditions))
	TriggerAddAction(gg_trg_Quest_3_wolf, Trig_Quest_3_wolfActions)
end

--===========================================================================
-- Trigger: Quest 4 beorn
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_4_beornConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (((IsQuestCompleted(udg_Quest[udg_Quest_Index[3]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02L")) == true)) or (udg_Quest_Part[udg_Quest_Index[4]] >= 1))
end

function Trig_Quest_4_beornActions()
	udg_Quest_Number = udg_Quest_Index[4]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4895")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02L")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4894")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		DisableTrigger(gg_trg_Quest_4_beorn_add)
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4957")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_4_beorn()
	gg_trg_Quest_4_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_4_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_4_beorn, Condition(Trig_Quest_4_beornConditions))
	TriggerAddAction(gg_trg_Quest_4_beorn, Trig_Quest_4_beornActions)
end

--===========================================================================
-- Trigger: Quest 4 beorn Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_4_beorn_OldFunc001Func002Func001Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[4]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[4] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[4]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[4]], GetEnumUnit(), true)
	end
end

function Trig_Quest_4_beorn_OldActions()
	if IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true then
		if ((udg_Quest_Part[udg_Quest_Index[4]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[4]])) and ((IsQuestCompleted(udg_Quest[udg_Quest_Index[3]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02L")) == true)) then
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02L")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			udg_Quest_Part[udg_Quest_Index[4]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[4]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[4]] .. "]")), udg_Quest_Description[udg_Quest_Index[4]], udg_Quest_Icon[udg_Quest_Index[4]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[4]])
			udg_Quest_Req[udg_Quest_Index[4]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[4]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[4]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[4]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4888")
			DestroyEffect(udg_Q_Mark[4])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[4]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[4] = bj_lastCreatedEffect
		else
			if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[4]] == 2) then
				DisableTrigger(GetTriggeringTrigger())
				DisableTrigger(gg_trg_Quest_4_beorn_add)
				udg_Quest_Part[udg_Quest_Index[4]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[4]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[4]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_4_beorn_OldFunc001Func002Func001Func008A)
				DestroyGroup(bj_lastCreatedGroup)
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 4
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_4_beorn_Old()
	gg_trg_Quest_4_beorn_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_4_beorn_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_4_beorn_Old, 150.00, gg_unit_h01Q_0026)
	TriggerAddAction(gg_trg_Quest_4_beorn_Old, Trig_Quest_4_beorn_OldActions)
end

--===========================================================================
-- Trigger: Quest 4 beorn add
--===========================================================================
function Trig_Quest_4_beorn_addConditions()
	return (udg_Quest_Part[udg_Quest_Index[4]] == 1) and (GetUnitTypeId(GetDyingUnit()) == udg_Type_Creeps[udg_Quest_Index[4]])
end

function Trig_Quest_4_beorn_addActions()
	AddSpecialEffectTargetUnitBJ("chest", GetDyingUnit(), "Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl")
	TriggerSleepAction(0.10)
	AddSpecialEffectTargetUnitBJ("chest", GetDyingUnit(), "Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl")
	TriggerSleepAction(0.10)
	AddSpecialEffectTargetUnitBJ("chest", GetDyingUnit(), "Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl")
	TriggerSleepAction(0.10)
end

--===========================================================================
function InitTrig_Quest_4_beorn_add()
	gg_trg_Quest_4_beorn_add = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_4_beorn_add, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Quest_4_beorn_add, Condition(Trig_Quest_4_beorn_addConditions))
	TriggerAddAction(gg_trg_Quest_4_beorn_add, Trig_Quest_4_beorn_addActions)
end

--===========================================================================
-- Trigger: Quest 5 beorn
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_5_beornConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[4]]) == true)
end

function Trig_Quest_5_beornActions()
	udg_Quest_Number = udg_Quest_Index[5]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4901")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			CreateItemLoc(FourCC("I011"), GetUnitLoc(GetTriggerUnit()))
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4898")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		DisableTrigger(gg_trg_Quest_5_beorn_action)
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4958")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_5_beorn()
	gg_trg_Quest_5_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_5_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_5_beorn, Condition(Trig_Quest_5_beornConditions))
	TriggerAddAction(gg_trg_Quest_5_beorn, Trig_Quest_5_beornActions)
end

--===========================================================================
-- Trigger: Quest 5 beorn Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_5_beorn_OldFunc002Func002Func002Func010A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[5]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[5] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[5]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[5]], GetEnumUnit(), true)
	end
end

function Trig_Quest_5_beorn_OldActions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[4]]) == true) then
		if (udg_Quest_Part[udg_Quest_Index[5]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[5]]) then
			CreateItemLoc(FourCC("I011"), GetUnitLoc(GetTriggerUnit()))
			udg_Quest_Part[udg_Quest_Index[5]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[5]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[5]] .. "]")), udg_Quest_Description[udg_Quest_Index[5]], udg_Quest_Icon[udg_Quest_Index[5]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[5]])
			udg_Quest_Req[udg_Quest_Index[5]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[5]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[5]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[5]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4897")
			DestroyEffect(udg_Q_Mark[4])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[5]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[5] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[5]] == 2 then
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[5]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[5]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[5]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				SetUnitAnimation(gg_unit_h01Q_0026, "spell")
				AddSpecialEffectLocBJ(GetRectCenter(gg_rct_Eidirsgul), "Abilities\\Spells\\Items\\ResourceItems\\ResourceEffectTarget.mdl")
				CreateItemLoc(FourCC("I02D"), GetRectCenter(gg_rct_Eidirsgul))
				ResetUnitAnimation(gg_unit_h01Q_0026)
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_5_beorn_OldFunc002Func002Func002Func010A)
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 5
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_5_beorn_Old()
	gg_trg_Quest_5_beorn_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_5_beorn_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_5_beorn_Old, 150.00, gg_unit_h01Q_0026)
	TriggerAddAction(gg_trg_Quest_5_beorn_Old, Trig_Quest_5_beorn_OldActions)
end

--===========================================================================
-- Trigger: Quest 5 beorn action
--===========================================================================
function Trig_Quest_5_beorn_actionConditions()
	return (GetSpellAbilityId() == FourCC("A02Q")) and (GetUnitTypeId(GetSpellTargetUnit()) == FourCC("n007"))
end

function Trig_Quest_5_beorn_actionActions()
	if udg_Quest_Part[udg_Quest_Index[5]] == 1 then
		udg_Kills_Actual[udg_Quest_Index[5]] = udg_Kills_Actual[udg_Quest_Index[5]] + 1
		udg_Kills_Message = "|cffffcc00Вы зачаровали|r " .. (I2S(udg_Kills_Actual[udg_Quest_Index[5]]) .. ("/" .. (I2S(udg_Kills_Total[udg_Quest_Index[5]]) .. (" " .. udg_Creep_Name[udg_Quest_Index[5]]))))
		DisplayTextToForce(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetSpellAbilityUnit())), udg_Kills_Message)
		TriggerSleepAction(2.00)
		if udg_Kills_Actual[udg_Quest_Index[5]] >= udg_Kills_Total[udg_Quest_Index[5]] then
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[5]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[5]], "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[udg_Quest_Index[5]] = bj_lastCreatedEffect
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetSpellAbilityUnit())), bj_QUESTMESSAGE_UPDATED, udg_Complete_Quest_Message)
			QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[5]], true)
			CreateQuestItemBJ(udg_Quest[udg_Quest_Index[5]], udg_Quest_DescriptionR_End)
			RemoveItem(GetItemOfTypeFromUnitBJ(GetSpellAbilityUnit(), FourCC("I011")))
			udg_Quest_Req[udg_Quest_Index[5]] = GetLastCreatedQuestItemBJ()
			udg_Quest_Part[udg_Quest_Index[5]] = 2
		end
		KillUnit(GetSpellTargetUnit())
	end
end

--===========================================================================
function InitTrig_Quest_5_beorn_action()
	gg_trg_Quest_5_beorn_action = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_5_beorn_action, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Quest_5_beorn_action, Condition(Trig_Quest_5_beorn_actionConditions))
	TriggerAddAction(gg_trg_Quest_5_beorn_action, Trig_Quest_5_beorn_actionActions)
end

--===========================================================================
-- Trigger: Quest 6 beorn
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_6_beornConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[5]]) == true)
end

function Trig_Quest_6_beornActions()
	udg_Quest_Number = udg_Quest_Index[6]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4908")
			SetUnitAnimation(gg_unit_h01Q_0026, "spell")
			AddSpecialEffectLocBJ(GetRectCenter(gg_rct_Eidirsgul), "Abilities\\Spells\\Items\\ResourceItems\\ResourceEffectTarget.mdl")
			CreateItemLoc(FourCC("I02D"), GetRectCenter(gg_rct_Eidirsgul))
			ResetUnitAnimation(gg_unit_h01Q_0026)
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4905")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		DestroyEffect(udg_Q_Mark[udg_Quest_Index[7]])
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[7]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[7]] = bj_lastCreatedEffect
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4909")
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4910")
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4959")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_6_beorn()
	gg_trg_Quest_6_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_6_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_6_beorn, Condition(Trig_Quest_6_beornConditions))
	TriggerAddAction(gg_trg_Quest_6_beorn, Trig_Quest_6_beornActions)
end

--===========================================================================
-- Trigger: Quest 6 beorn Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_6_beorn_OldFunc002Func002Func001Func012A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[6]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[6] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[6]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[6]], GetEnumUnit(), true)
	end
end

function Trig_Quest_6_beorn_OldActions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[5]]) == true) then
		if (udg_Quest_Part[udg_Quest_Index[6]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[6]]) then
			udg_Quest_Part[udg_Quest_Index[6]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[6]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[6]] .. "]")), udg_Quest_Description[udg_Quest_Index[6]], udg_Quest_Icon[udg_Quest_Index[6]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[6]])
			udg_Quest_Req[udg_Quest_Index[6]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[6]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[6]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[6]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4904")
			DestroyEffect(udg_Q_Mark[5])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[6]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[6] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[6]] == 2 then
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[6]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[6]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[6]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				SetUnitAnimation(gg_unit_h01Q_0026, "spell")
				ResetUnitAnimation(gg_unit_h01Q_0026)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4902")
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4903")
				DestroyEffect(udg_Q_Mark[6])
				if udg_Quest_Part[udg_Quest_Index[7]] == 0 then
					DestroyEffect(udg_Q_Mark[7])
					AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[7]], "war3mapImported\\QuestYellow0.mdx")
					udg_Q_Mark[7] = bj_lastCreatedEffect
				end
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_6_beorn_OldFunc002Func002Func001Func012A)
				DestroyGroup(bj_lastCreatedGroup)
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 6
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_6_beorn_Old()
	gg_trg_Quest_6_beorn_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_6_beorn_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_6_beorn_Old, 150.00, gg_unit_h01Q_0026)
	TriggerAddAction(gg_trg_Quest_6_beorn_Old, Trig_Quest_6_beorn_OldActions)
end

--===========================================================================
-- Trigger: Quest 7 Amatista
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_7_AmatistaConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (((IsQuestCompleted(udg_Quest[udg_Quest_Index[6]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02K")) == true)) or (udg_Quest_Part[udg_Quest_Index[7]] >= 1))
end

function Trig_Quest_7_AmatistaActions()
	udg_Quest_Number = udg_Quest_Index[7]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4916")
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02K")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[8]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[udg_Quest_Index[8]] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4913")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4917")
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[9]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[9]] = bj_lastCreatedEffect
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4960")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_7_Amatista()
	gg_trg_Quest_7_Amatista = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_7_Amatista, 150.00, gg_unit_h02A_0101)
	TriggerAddCondition(gg_trg_Quest_7_Amatista, Condition(Trig_Quest_7_AmatistaConditions))
	TriggerAddAction(gg_trg_Quest_7_Amatista, Trig_Quest_7_AmatistaActions)
end

--===========================================================================
-- Trigger: Quest 7 Amatista Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_7_Amatista_OldFunc001Func002Func001Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[7]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[7] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[7]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[7]], GetEnumUnit(), true)
	end
end

function Trig_Quest_7_Amatista_OldActions()
	if IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true then
		if ((udg_Quest_Part[udg_Quest_Index[7]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[7]])) and ((IsQuestCompleted(udg_Quest[udg_Quest_Index[6]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02K")) == true)) then
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02K")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			udg_Quest_Part[udg_Quest_Index[7]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[7]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[7]] .. "]")), udg_Quest_Description[udg_Quest_Index[7]], udg_Quest_Icon[udg_Quest_Index[7]])
			udg_Quest[udg_Quest_Index[7]] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[7]])
			udg_Quest_Req[udg_Quest_Index[7]] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[7]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[7]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4912")
			DestroyEffect(udg_Q_Mark[7])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[7]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[7] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[8])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[8] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[7]] == 2 then
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[7]] = 3
				DestroyEffect(udg_Q_Mark[7])
				QuestSetCompleted(udg_Quest[udg_Quest_Index[7]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[7]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4911")
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_7_Amatista_OldFunc001Func002Func001Func008A)
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 7
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_7_Amatista_Old()
	gg_trg_Quest_7_Amatista_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_7_Amatista_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_7_Amatista_Old, 150.00, gg_unit_h02A_0101)
	TriggerAddAction(gg_trg_Quest_7_Amatista_Old, Trig_Quest_7_Amatista_OldActions)
end

--===========================================================================
-- Trigger: Quest 8 Poison
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_8_PoisonConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (udg_Quest_Part[udg_Quest_Index[7]] >= 1)
end

function Trig_Quest_8_PoisonActions()
	udg_Quest_Number = udg_Quest_Index[8]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4923")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4920")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4924")
		-- STATIC
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4961")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
		-- REPEATABLE
		TriggerSleepAction(1.00)
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[8]] = bj_lastCreatedEffect
		udg_Quest_Part[udg_Quest_Index[8]] = 0
		udg_Kills_Actual[udg_Quest_Index[8]] = 0
	end
end

--===========================================================================
function InitTrig_Quest_8_Poison()
	gg_trg_Quest_8_Poison = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_8_Poison, 150.00, gg_unit_h02D_0001)
	TriggerAddCondition(gg_trg_Quest_8_Poison, Condition(Trig_Quest_8_PoisonConditions))
	TriggerAddAction(gg_trg_Quest_8_Poison, Trig_Quest_8_PoisonActions)
end

--===========================================================================
-- Trigger: Quest 8 Poison Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_8_Poison_OldFunc002Func002Func001Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[8]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[8] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[8]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[8]], GetEnumUnit(), true)
	end
end

function Trig_Quest_8_Poison_OldActions()
	if (udg_Quest_Part[udg_Quest_Index[7]] >= 1) and (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) then
		if (udg_Quest_Part[udg_Quest_Index[8]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[8]]) then
			udg_Quest_Part[udg_Quest_Index[8]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[8]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[8]] .. "]")), udg_Quest_Description[udg_Quest_Index[8]], udg_Quest_Icon[udg_Quest_Index[8]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[8]])
			udg_Quest_Req[udg_Quest_Index[8]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[8]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[8]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[8]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4919")
			DestroyEffect(udg_Q_Mark[8])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[8] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[8]] == 2 then
				udg_Quest_Part[udg_Quest_Index[8]] = 3
				DestroyEffect(udg_Q_Mark[8])
				QuestSetCompleted(udg_Quest[udg_Quest_Index[8]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[8]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4918")
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Index[8]], GetUnitLoc(GetTriggerUnit()))
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_8_Poison_OldFunc002Func002Func001Func008A)
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 8
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
				TriggerSleepAction(1.00)
				AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow0.mdx")
				udg_Q_Mark[8] = bj_lastCreatedEffect
				udg_Quest_Part[udg_Quest_Index[8]] = 0
				udg_Kills_Actual[udg_Quest_Index[8]] = 0
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_8_Poison_Old()
	gg_trg_Quest_8_Poison_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_8_Poison_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_8_Poison_Old, 150.00, gg_unit_h02D_0001)
	TriggerAddAction(gg_trg_Quest_8_Poison_Old, Trig_Quest_8_Poison_OldActions)
end

--===========================================================================
-- Trigger: Quest 9 Noaru prt 1
--===========================================================================
function Trig_Quest_9_Noaru_prt_1Conditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (((IsQuestCompleted(udg_Quest[udg_Quest_Index[7]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02J")) == true)) or (udg_Quest_Part[udg_Quest_Index[9]] >= 1))
end

function Trig_Quest_9_Noaru_prt_1Actions()
	udg_Quest_Number = udg_Quest_Index[9]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4933")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[7]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02J")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[udg_Quest_Index[91]] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[10]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[udg_Quest_Index[10]] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[11]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[udg_Quest_Index[11]] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4929")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 4 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4934")
		DisplayTimedTextToForce(GetPlayersAll(), 120.00, "TRIGSTR_4935")
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4962")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_9_Noaru_prt_1()
	gg_trg_Quest_9_Noaru_prt_1 = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_1, 150.00, gg_unit_h02A_0101)
	TriggerAddCondition(gg_trg_Quest_9_Noaru_prt_1, Condition(Trig_Quest_9_Noaru_prt_1Conditions))
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_1, Trig_Quest_9_Noaru_prt_1Actions)
end

--===========================================================================
-- Trigger: Quest 9 Noaru prt 1 Old
--===========================================================================
function Trig_Quest_9_Noaru_prt_1_OldFunc001Func002Func001Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[9]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[9] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[9]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 10
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			AddHeroXPSwapped(R2I(udg_Reward_Exp[udg_Quest_Index[9]] / 10), GetEnumUnit(), true)
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
	end
end

function Trig_Quest_9_Noaru_prt_1_OldActions()
	if IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true then
		if ((udg_Quest_Part[udg_Quest_Index[9]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= 35)) and ((IsQuestCompleted(udg_Quest[udg_Quest_Index[7]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02J")) == true)) then
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02J")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			udg_Quest_Part[udg_Quest_Index[9]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[9]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[9]] .. "]")), udg_Quest_Description[udg_Quest_Index[9]], udg_Quest_Icon[udg_Quest_Index[9]])
			udg_Quest[udg_Quest_Index[9]] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4927")
			udg_Quest_Req[udg_Quest_Index[9]] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[9]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[9]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4928")
			DestroyEffect(udg_Q_Mark[7])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[9]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[9] = bj_lastCreatedEffect
			AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[91] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[10])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[10] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[11])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[11] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[9]] == 4 then
				DisableTrigger(GetTriggeringTrigger())
				DestroyEffect(udg_Q_Mark[9])
				QuestSetCompleted(udg_Quest[udg_Quest_Index[9]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4925")
				DisplayTimedTextToForce(GetPlayersAll(), 120.00, "TRIGSTR_4926")
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_9_Noaru_prt_1_OldFunc001Func002Func001Func008A)
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 9
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_9_Noaru_prt_1_Old()
	gg_trg_Quest_9_Noaru_prt_1_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_9_Noaru_prt_1_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_1_Old, 150.00, gg_unit_h02A_0101)
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_1_Old, Trig_Quest_9_Noaru_prt_1_OldActions)
end

--===========================================================================
-- Trigger: Quest 9 Noaru prt 2
--===========================================================================
function Trig_Quest_9_Noaru_prt_2Actions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] == 1) then
		if GetHeroLevel(GetEnteringUnit()) <= 35 then
			DisableTrigger(GetTriggeringTrigger())
			udg_Quest_Part[udg_Quest_Index[9]] = 2
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[91]])
			AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h009_0164, "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[udg_Quest_Index[91]] = bj_lastCreatedEffect
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_3928")
			QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
			CreateQuestItemBJ(udg_Quest[udg_Quest_Index[9]], "TRIGSTR_3929")
			udg_Quest_Req[udg_Quest_Index[9]] = GetLastCreatedQuestItemBJ()
		end
	end
end

--===========================================================================
function InitTrig_Quest_9_Noaru_prt_2()
	gg_trg_Quest_9_Noaru_prt_2 = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_2, 150.00, gg_unit_h01Q_0026)
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_2, Trig_Quest_9_Noaru_prt_2Actions)
end

--===========================================================================
-- Trigger: Quest 9 Noaru prt 3
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_9_Noaru_prt_3Actions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] == 2) then
		if GetHeroLevel(GetEnteringUnit()) <= 35 then
			DisableTrigger(GetTriggeringTrigger())
			udg_Quest_Part[udg_Quest_Index[9]] = 3
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[91]])
			QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_3930")
			CreateQuestItemBJ(udg_Quest[udg_Quest_Index[9]], "TRIGSTR_3931")
			udg_Quest_Req[udg_Quest_Index[9]] = GetLastCreatedQuestItemBJ()
			udg_Type_Creeps[udg_Quest_Index[9]] = FourCC("n008")
			udg_Kills_Total[udg_Quest_Index[9]] = 1
		end
	end
end

--===========================================================================
function InitTrig_Quest_9_Noaru_prt_3()
	gg_trg_Quest_9_Noaru_prt_3 = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_3, 150.00, gg_unit_h009_0164)
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_3, Trig_Quest_9_Noaru_prt_3Actions)
end

--===========================================================================
-- Trigger: Quest 10 Sovuhi Energy
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_10_Sovuhi_EnergyConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (udg_Quest_Part[udg_Quest_Index[9]] >= 1)
end

function Trig_Quest_10_Sovuhi_EnergyActions()
	udg_Quest_Number = udg_Quest_Index[10]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4944")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4940")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4945")
		-- STATIC
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4963")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
		-- REPEATABLE
		TriggerSleepAction(1.00)
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[10]] = bj_lastCreatedEffect
		udg_Quest_Part[udg_Quest_Index[10]] = 0
		udg_Kills_Actual[udg_Quest_Index[10]] = 0
	end
end

--===========================================================================
function InitTrig_Quest_10_Sovuhi_Energy()
	gg_trg_Quest_10_Sovuhi_Energy = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_10_Sovuhi_Energy, 150.00, gg_unit_h02C_0245)
	TriggerAddCondition(gg_trg_Quest_10_Sovuhi_Energy, Condition(Trig_Quest_10_Sovuhi_EnergyConditions))
	TriggerAddAction(gg_trg_Quest_10_Sovuhi_Energy, Trig_Quest_10_Sovuhi_EnergyActions)
end

--===========================================================================
-- Trigger: Quest 10 Sovuhi Energy Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_10_Sovuhi_Energy_OldFunc002Func002Func002Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[10]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[10] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[10]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[10]], GetEnumUnit(), true)
	end
end

function Trig_Quest_10_Sovuhi_Energy_OldActions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] >= 1) then
		if (udg_Quest_Part[udg_Quest_Index[10]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[10]]) then
			DestroyEffect(udg_Q_Mark[10])
			udg_Quest_Part[udg_Quest_Index[10]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[10]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[10]] .. "]")), udg_Quest_Description[udg_Quest_Index[10]], udg_Quest_Icon[udg_Quest_Index[10]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[10]])
			udg_Quest_Req[udg_Quest_Index[10]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[10]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[10]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[10]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4937")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[10] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[10]] == 2 then
				DestroyEffect(udg_Q_Mark[10])
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[10]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[10]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[10]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4936")
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_10_Sovuhi_Energy_OldFunc002Func002Func002Func008A)
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 10
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
				TriggerSleepAction(1.00)
				AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
				udg_Q_Mark[8] = bj_lastCreatedEffect
				udg_Quest_Part[udg_Quest_Index[10]] = 0
				udg_Kills_Actual[udg_Quest_Index[10]] = 0
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_10_Sovuhi_Energy_Old()
	gg_trg_Quest_10_Sovuhi_Energy_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_10_Sovuhi_Energy_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_10_Sovuhi_Energy_Old, 150.00, gg_unit_h02C_0245)
	TriggerAddAction(gg_trg_Quest_10_Sovuhi_Energy_Old, Trig_Quest_10_Sovuhi_Energy_OldActions)
end

--===========================================================================
-- Trigger: Quest 11 Sovuhi Rage
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_11_Sovuhi_RageConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (udg_Quest_Part[udg_Quest_Index[9]] >= 1)
end

function Trig_Quest_11_Sovuhi_RageActions()
	udg_Quest_Number = udg_Quest_Index[11]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4950")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4946")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4951")
		-- STATIC
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4964")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
		-- REPEATABLE
		TriggerSleepAction(1.00)
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[11]] = bj_lastCreatedEffect
		udg_Quest_Part[udg_Quest_Index[11]] = 0
		udg_Kills_Actual[udg_Quest_Index[11]] = 0
	end
end

--===========================================================================
function InitTrig_Quest_11_Sovuhi_Rage()
	gg_trg_Quest_11_Sovuhi_Rage = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_11_Sovuhi_Rage, 150.00, gg_unit_h005_0030)
	TriggerAddCondition(gg_trg_Quest_11_Sovuhi_Rage, Condition(Trig_Quest_11_Sovuhi_RageConditions))
	TriggerAddAction(gg_trg_Quest_11_Sovuhi_Rage, Trig_Quest_11_Sovuhi_RageActions)
end

--===========================================================================
-- Trigger: Quest 11 Sovuhi Rage Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_11_Sovuhi_Rage_OldFunc002Func002Func002Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[11]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[11] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[11]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[11]], GetEnumUnit(), true)
	end
end

function Trig_Quest_11_Sovuhi_Rage_OldActions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] >= 1) then
		if (udg_Quest_Part[udg_Quest_Index[11]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[11]]) then
			DestroyEffect(udg_Q_Mark[11])
			udg_Quest_Part[udg_Quest_Index[11]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[11]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[11]] .. "]")), udg_Quest_Description[udg_Quest_Index[11]], udg_Quest_Icon[udg_Quest_Index[11]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[11]])
			udg_Quest_Req[udg_Quest_Index[11]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[11]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[11]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[11]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4939")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[11] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[11]] == 2 then
				DestroyEffect(udg_Q_Mark[11])
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[11]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[11]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[11]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4938")
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_11_Sovuhi_Rage_OldFunc002Func002Func002Func008A)
				if GetRandomInt(1, 100) <= 50 then
					CreateItemLoc(udg_Reward_Item1[udg_Quest_Index[11]], GetUnitLoc(GetTriggerUnit()))
				end
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 11
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
				TriggerSleepAction(1.00)
				AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
				udg_Q_Mark[11] = bj_lastCreatedEffect
				udg_Quest_Part[udg_Quest_Index[11]] = 0
				udg_Kills_Actual[udg_Quest_Index[11]] = 0
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_11_Sovuhi_Rage_Old()
	gg_trg_Quest_11_Sovuhi_Rage_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_11_Sovuhi_Rage_Old)
	TriggerAddAction(gg_trg_Quest_11_Sovuhi_Rage_Old, Trig_Quest_11_Sovuhi_Rage_OldActions)
end

--===========================================================================
-- Trigger: Quest onKill
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_onKillActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_Number_Total_Quest
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetUnitTypeId(GetTriggerUnit()) == udg_Type_Creeps[udg_Quest_Index[GetForLoopIndexA()]] then
			if (udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] >= 1) and (udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] < udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]]) then
				udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] = udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] + 1
				udg_Kills_Message = "|cffffcc00You killed|r " .. (I2S(udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]]) .. ("/" .. (I2S(udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]]) .. (" " .. udg_Creep_Name[udg_Quest_Index[GetForLoopIndexA()]]))))
				DisplayTextToForce(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetKillingUnitBJ())), udg_Kills_Message)
				if udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] == udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]] then
					DestroyEffect(udg_Q_Mark[udg_Quest_Index[GetForLoopIndexA()]])
					AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[GetForLoopIndexA()]], "war3mapImported\\QuestYellow1.mdx")
					udg_Q_Mark[udg_Quest_Index[GetForLoopIndexA()]] = bj_lastCreatedEffect
					QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetKillingUnitBJ())), bj_QUESTMESSAGE_UPDATED, udg_Complete_Quest_Message)
					QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[GetForLoopIndexA()]], true)
					CreateQuestItemBJ(udg_Quest[udg_Quest_Index[GetForLoopIndexA()]], udg_Quest_DescriptionR_End)
					udg_Quest_Req[udg_Quest_Index[GetForLoopIndexA()]] = GetLastCreatedQuestItemBJ()
					udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] = udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] + 1
				end
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Quest_onKill()
	gg_trg_Quest_onKill = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_onKill, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_Quest_onKill, Trig_Quest_onKillActions)
end

--===========================================================================
-- Trigger: OpenGates
--===========================================================================
function Trig_OpenGatesActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 6
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetItemTypeId(UnitItemInSlotBJ(GetEnteringUnit(), GetForLoopIndexA())) == FourCC("I019") then
			ModifyGateBJ(bj_GATEOPERATION_OPEN, gg_dest_B004_12312)
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_OpenGates()
	gg_trg_OpenGates = CreateTrigger()
	DisableTrigger(gg_trg_OpenGates)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_OpenGates, gg_rct_5lvlinst_enter)
	TriggerAddAction(gg_trg_OpenGates, Trig_OpenGatesActions)
end

--===========================================================================
-- Trigger: SecretAdd
--===========================================================================
function Trig_SecretAddActions()
	SetUnitInvulnerable(gg_unit_n00F_0106, true)
end

--===========================================================================
function InitTrig_SecretAdd()
	gg_trg_SecretAdd = CreateTrigger()
	TriggerAddAction(gg_trg_SecretAdd, Trig_SecretAddActions)
end

--===========================================================================
-- Trigger: Azus
--===========================================================================
function Trig_AzusConditions()
	return GetItemTypeId(GetManipulatedItem()) == FourCC("I00E")
end

function Trig_AzusActions()
	udg_AzusBuff = true
	DisplayTextToForce(GetPlayersAll(), "TRIGSTR_2628")
end

--===========================================================================
function InitTrig_Azus()
	gg_trg_Azus = CreateTrigger()
	TriggerRegisterUnitEvent(gg_trg_Azus, gg_unit_h01P_0028, EVENT_UNIT_PICKUP_ITEM)
	TriggerAddCondition(gg_trg_Azus, Condition(Trig_AzusConditions))
	TriggerAddAction(gg_trg_Azus, Trig_AzusActions)
end

--===========================================================================
-- Trigger: AzusBuff
--===========================================================================
function Trig_AzusBuffConditions()
	return GetItemTypeId(GetManipulatedItem()) == FourCC("I005")
end

function Trig_AzusBuffActions()
	if (udg_AzusBuff == true) and (RectContainsUnit(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_h01P_0028), 300.00, 300.00), GetManipulatingUnit()) == true) then
		IssueTargetOrder(gg_unit_h01P_0028, "innerfire", GetTriggerUnit())
	end
end

--===========================================================================
function InitTrig_AzusBuff()
	gg_trg_AzusBuff = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_AzusBuff, EVENT_PLAYER_UNIT_USE_ITEM)
	TriggerAddCondition(gg_trg_AzusBuff, Condition(Trig_AzusBuffConditions))
	TriggerAddAction(gg_trg_AzusBuff, Trig_AzusBuffActions)
end

--===========================================================================
-- Trigger: Vulfern
--===========================================================================
function Trig_VulfernConditions()
	return GetSpellAbilityId() == FourCC("A02S")
end

function Trig_VulfernActions()
	SetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit(), GetRandomInt(1, 3))
	IssueImmediateOrderById(GetSpellAbilityUnit(), 852164)
end

--===========================================================================
function InitTrig_Vulfern()
	gg_trg_Vulfern = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Vulfern, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Vulfern, Condition(Trig_VulfernConditions))
	TriggerAddAction(gg_trg_Vulfern, Trig_VulfernActions)
end

--===========================================================================
-- Trigger: Vulfern1
--===========================================================================
function Trig_Vulfern1Conditions()
	return GetUnitTypeId(GetAttackedUnitBJ()) == FourCC("n004")
end

function Trig_Vulfern1Actions()
	IssueImmediateOrder(GetAttackedUnitBJ(), "berserk")
	IssueTargetOrder(GetTriggerUnit(), "attack", GroupPickRandomUnit(YDWEGetUnitsInRangeOfLocMatchingNull(512 * 1.0, GetUnitLoc(GetTriggerUnit()), nil)))
end

--===========================================================================
function InitTrig_Vulfern1()
	gg_trg_Vulfern1 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Vulfern1, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Vulfern1, Condition(Trig_Vulfern1Conditions))
	TriggerAddAction(gg_trg_Vulfern1, Trig_Vulfern1Actions)
end

--===========================================================================
-- Trigger: Bernaoz
--===========================================================================
function Trig_BernaozConditions()
	return GetUnitTypeId(GetAttackedUnitBJ()) == FourCC("n00G")
end

function Trig_BernaozActions()
	IssueImmediateOrder(GetAttackedUnitBJ(), "berserk")
end

--===========================================================================
function InitTrig_Bernaoz()
	gg_trg_Bernaoz = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bernaoz, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Bernaoz, Condition(Trig_BernaozConditions))
	TriggerAddAction(gg_trg_Bernaoz, Trig_BernaozActions)
end

--===========================================================================
-- Trigger: Bernaoz2
--===========================================================================
function Trig_Bernaoz2Conditions()
	return GetSpellAbilityId() == FourCC("A03P")
end

function Trig_Bernaoz2Func003001()
	return TimerGetElapsed(udg_TimerGlobal[1]) == 0.00
end

function Trig_Bernaoz2Actions()
	UnitAddAbilityBJ(FourCC("A03Q"), GetSpellAbilityUnit())
	StartTimerBJ(udg_TimerGlobal[1], false, 9.00)
	while true do
		if TimerGetElapsed(udg_TimerGlobal[1]) == 0.00 then break end
		TriggerSleepAction(RMaxBJ(bj_WAIT_FOR_COND_MIN_INTERVAL, 1))
	end
	UnitRemoveAbilityBJ(FourCC("A03Q"), GetSpellAbilityUnit())
	DestroyTimer(udg_TimerGlobal[1])
end

--===========================================================================
function InitTrig_Bernaoz2()
	gg_trg_Bernaoz2 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bernaoz2, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Bernaoz2, Condition(Trig_Bernaoz2Conditions))
	TriggerAddAction(gg_trg_Bernaoz2, Trig_Bernaoz2Actions)
end

--===========================================================================
-- Trigger: TaroZulagStart
--===========================================================================
function Trig_TaroZulagStartActions()
	CreateTextTagUnitBJ("|cFF5A8A10Ахахахах!! Давайте поиграем!!! " .. "|cFFD70000УБИТЬ ИХ!", GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
	udg_TempFloatingText = GetLastCreatedTextTag()
	SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
	SetTextTagPermanent(udg_TempFloatingText, false)
	SetTextTagLifespan(udg_TempFloatingText, 5.00)
	SetTextTagFadepoint(udg_TempFloatingText, 4.00)
	DisableTrigger(GetTriggeringTrigger())
	ConditionalTriggerExecute(gg_trg_TaroAddsGo)
end

--===========================================================================
function InitTrig_TaroZulagStart()
	gg_trg_TaroZulagStart = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart, gg_unit_n00N_0152, LESS_THAN, 2900.00)
	TriggerAddAction(gg_trg_TaroZulagStart, Trig_TaroZulagStartActions)
end

--===========================================================================
-- Trigger: TaroZulagStart1
--===========================================================================
function Trig_TaroZulagStart1Actions()
	CreateTextTagUnitBJ("|cFF5A8A10Вы все еще здесь?! " .. "|cFFD70000В АТАКУ!", GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
	udg_TempFloatingText = GetLastCreatedTextTag()
	SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
	SetTextTagPermanent(udg_TempFloatingText, false)
	SetTextTagLifespan(udg_TempFloatingText, 5.00)
	SetTextTagFadepoint(udg_TempFloatingText, 4.00)
	DisableTrigger(GetTriggeringTrigger())
	ConditionalTriggerExecute(gg_trg_TaroAddsGo)
end

--===========================================================================
function InitTrig_TaroZulagStart1()
	gg_trg_TaroZulagStart1 = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart1, gg_unit_n00N_0152, LESS_THAN, 1750.00)
	TriggerAddAction(gg_trg_TaroZulagStart1, Trig_TaroZulagStart1Actions)
end

--===========================================================================
-- Trigger: TaroZulagStart2
--===========================================================================
function Trig_TaroZulagStart2Actions()
	CreateTextTagUnitBJ("|cFF5A8A10А теперь, решающий бой! " .. "|cFFD70000УНИЧТОЖИТЬ!", GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
	udg_TempFloatingText = GetLastCreatedTextTag()
	SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
	SetTextTagPermanent(udg_TempFloatingText, false)
	SetTextTagLifespan(udg_TempFloatingText, 5.00)
	SetTextTagFadepoint(udg_TempFloatingText, 4.00)
	DisableTrigger(GetTriggeringTrigger())
	ConditionalTriggerExecute(gg_trg_TaroAddsGo)
end

--===========================================================================
function InitTrig_TaroZulagStart2()
	gg_trg_TaroZulagStart2 = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart2, gg_unit_n00N_0152, LESS_THAN, 850.00)
	TriggerAddAction(gg_trg_TaroZulagStart2, Trig_TaroZulagStart2Actions)
end

--===========================================================================
-- Trigger: TaroZulagDead
--===========================================================================
function Trig_TaroZulagDeadConditions()
	return GetUnitTypeId(GetDyingUnit()) == FourCC("n00N")
end

function Trig_TaroZulagDeadActions()
	CreateTextTagUnitBJ("|cFF5A8A10Этого не может быть!.." .. "|cFFD70000 ", GetDyingUnit(), 0, 10, 100.00, 100, 100.00, 0)
	udg_TempFloatingText = GetLastCreatedTextTag()
	SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
	SetTextTagPermanent(udg_TempFloatingText, false)
	SetTextTagLifespan(udg_TempFloatingText, 5.00)
	SetTextTagFadepoint(udg_TempFloatingText, 4.00)
	EnableTrigger(gg_trg_OpenGates)
end

--===========================================================================
function InitTrig_TaroZulagDead()
	gg_trg_TaroZulagDead = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_TaroZulagDead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_TaroZulagDead, Condition(Trig_TaroZulagDeadConditions))
	TriggerAddAction(gg_trg_TaroZulagDead, Trig_TaroZulagDeadActions)
end

--===========================================================================
-- Trigger: TaroAddsGo
--===========================================================================
function Trig_TaroAddsGoActions()
	CreateNUnitsAtLoc(1, FourCC("n010"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________113), bj_UNIT_FACING)
	IssuePointOrderByIdLoc(GetLastCreatedUnit(), 851990, GetUnitLoc(gg_unit_n00N_0152))
	CreateNUnitsAtLoc(1, FourCC("n00Z"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________113), bj_UNIT_FACING)
	IssuePointOrderByIdLoc(GetLastCreatedUnit(), 851990, GetUnitLoc(gg_unit_n00N_0152))
end

--===========================================================================
function InitTrig_TaroAddsGo()
	gg_trg_TaroAddsGo = CreateTrigger()
	TriggerAddAction(gg_trg_TaroAddsGo, Trig_TaroAddsGoActions)
end

--===========================================================================
-- Trigger: AmatistaInstEnter
--===========================================================================
function Trig_AmatistaInstEnterConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetEnteringUnit()) ~= FourCC("U002"))
end

function Trig_AmatistaInstEnterActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct_AmatistaEntrase))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0)
	udg_BossPPL[1] = udg_BossPPL[1] + 1
	if udg_BossPPL[1] == 1 then
		SetUnitLifeBJ(gg_unit_n00E_0787, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n00E_0787))
		ConditionalTriggerExecute(gg_trg_AmatistaBegin)
	end
end

--===========================================================================
function InitTrig_AmatistaInstEnter()
	gg_trg_AmatistaInstEnter = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_AmatistaInstEnter, gg_rct_AmatistaEnter)
	TriggerAddCondition(gg_trg_AmatistaInstEnter, Condition(Trig_AmatistaInstEnterConditions))
	TriggerAddAction(gg_trg_AmatistaInstEnter, Trig_AmatistaInstEnterActions)
end

--===========================================================================
-- Trigger: AmatistaInst EVADE
--===========================================================================
function Trig_AmatistaInst_EVADEFunc003Func015A()
	if (GetUnitTypeId(GetEnumUnit()) == FourCC("n014")) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n015")) then
		RemoveUnit(GetEnumUnit())
	end
end

function Trig_AmatistaInst_EVADEActions()
	DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "AmatistaInst EVADE")
	udg_BossPPL[1] = udg_BossPPL[1] - 1
	if udg_BossPPL[1] == 0 then
		DisableTrigger(gg_trg_Amatista_egg_goToLoop)
		DisableTrigger(gg_trg_Amatista_egg_cameToEggSpawn)
		SetUnitPositionLoc(gg_unit_n00E_0787, GetRectCenter(gg_rct________________064))
		IssueImmediateOrder(gg_unit_n00E_0787, "stop")
		SetUnitLifeBJ(gg_unit_n00E_0787, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n00E_0787))
		udg_BossPhase[1] = 0
		KillUnit(udg_AmatistaEgg)
		udg_AmatistaGoTo = nil
		udg_AmatistaEgg = nil
		udg_AmatistaLSUnit = nil
		DestroyEffect(udg_AmatistaEffect[1])
		UnitRemoveBuffsBJ(bj_REMOVEBUFFS_ALL, gg_unit_n00E_0787)
		SetUnitInvulnerable(gg_unit_n00E_0787, false)
		ForGroupBJ(YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea, nil), Trig_AmatistaInst_EVADEFunc003Func015A)
	end
end

--===========================================================================
function InitTrig_AmatistaInst_EVADE()
	gg_trg_AmatistaInst_EVADE = CreateTrigger()
	TriggerAddAction(gg_trg_AmatistaInst_EVADE, Trig_AmatistaInst_EVADEActions)
end

--===========================================================================
-- Trigger: AmatistaInst onLeave
--===========================================================================
function Trig_AmatistaInst_onLeaveConditions()
	return ((IsUnitType(GetLeavingUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetLeavingUnit()) ~= FourCC("U002"))) and (GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER)
end

function Trig_AmatistaInst_onLeaveActions()
	TriggerExecute(gg_trg_AmatistaInst_EVADE)
end

--===========================================================================
function InitTrig_AmatistaInst_onLeave()
	gg_trg_AmatistaInst_onLeave = CreateTrigger()
	YDWETriggerRegisterLeaveRectSimpleNull(gg_trg_AmatistaInst_onLeave, gg_rct_AmatistaArea)
	TriggerAddCondition(gg_trg_AmatistaInst_onLeave, Condition(Trig_AmatistaInst_onLeaveConditions))
	TriggerAddAction(gg_trg_AmatistaInst_onLeave, Trig_AmatistaInst_onLeaveActions)
end

--===========================================================================
-- Trigger: AmatistaInst onDied
--===========================================================================
function Trig_AmatistaInst_onDiedConditions()
	return ((IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == true) and (RectContainsUnit(gg_rct_AmatistaArea, GetDyingUnit()) == true)) and (GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER)
end

function Trig_AmatistaInst_onDiedActions()
	TriggerExecute(gg_trg_AmatistaInst_EVADE)
end

--===========================================================================
function InitTrig_AmatistaInst_onDied()
	gg_trg_AmatistaInst_onDied = CreateTrigger()
	DisableTrigger(gg_trg_AmatistaInst_onDied)
	TriggerRegisterAnyUnitEventBJ(gg_trg_AmatistaInst_onDied, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_AmatistaInst_onDied, Condition(Trig_AmatistaInst_onDiedConditions))
	TriggerAddAction(gg_trg_AmatistaInst_onDied, Trig_AmatistaInst_onDiedActions)
end

--===========================================================================
-- Trigger: AmatistaBegin
--===========================================================================
function Trig_AmatistaBeginConditions()
	return udg_BossPhase[1] == 0
end

function Trig_AmatistaBeginActions()
	DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "AmatistaBegin")
	udg_BossPhase[1] = 1
	ConditionalTriggerExecute(gg_trg_Amatista_egg_runTimer)
	IssuePointOrderLoc(gg_unit_n00E_0787, "patrol", GetRectCenter(gg_rct_AmatistaEntrase))
end

--===========================================================================
function InitTrig_AmatistaBegin()
	gg_trg_AmatistaBegin = CreateTrigger()
	TriggerAddCondition(gg_trg_AmatistaBegin, Condition(Trig_AmatistaBeginConditions))
	TriggerAddAction(gg_trg_AmatistaBegin, Trig_AmatistaBeginActions)
end

--===========================================================================
-- Trigger: AmatistaDead
--===========================================================================
function Trig_AmatistaDeadFunc007A()
	if (GetUnitTypeId(GetEnumUnit()) == FourCC("n014")) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n015")) then
		KillUnit(GetEnumUnit())
	end
end

function Trig_AmatistaDeadActions()
	DisableTrigger(gg_trg_AmatistaInstEnter)
	DisableTrigger(gg_trg_AmatistaPoison)
	KillUnit(udg_AmatistaEgg)
	DestroyEffect(udg_AmatistaEffect[2])
	udg_BossPhase[1] = 4
	SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_RED)
	ForGroupBJ(YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea, nil), Trig_AmatistaDeadFunc007A)
end

--===========================================================================
function InitTrig_AmatistaDead()
	gg_trg_AmatistaDead = CreateTrigger()
	TriggerRegisterUnitEvent(gg_trg_AmatistaDead, gg_unit_n00E_0787, EVENT_UNIT_DEATH)
	TriggerAddAction(gg_trg_AmatistaDead, Trig_AmatistaDeadActions)
end

--===========================================================================
-- Trigger: Amatista_LS_effect
--===========================================================================
function Trig_Amatista_LS_effectConditions()
	return (GetUnitTypeId(GetAttacker()) == FourCC("n00E")) and (GetAttackedUnitBJ() == udg_AmatistaLSUnit)
end

function Trig_Amatista_LS_effectActions()
	SetUnitLifeBJ(GetAttacker(), GetUnitStateSwap(UNIT_STATE_LIFE, GetAttacker()) + 150.00)
	AddSpecialEffectTargetUnitBJ("chest", GetAttacker(), "Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Amatista_LS_effect()
	gg_trg_Amatista_LS_effect = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Amatista_LS_effect, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Amatista_LS_effect, Condition(Trig_Amatista_LS_effectConditions))
	TriggerAddAction(gg_trg_Amatista_LS_effect, Trig_Amatista_LS_effectActions)
end

--===========================================================================
-- Trigger: Amatista_LS_chance
--===========================================================================
function Trig_Amatista_LS_chanceConditions()
	return ((GetUnitTypeId(GetAttacker()) == FourCC("n00E")) and (GetAttackedUnitBJ() ~= udg_AmatistaLSUnit)) and (GetRandomInt(1, 100) <= 10)
end

function Trig_Amatista_LS_chanceActions()
	DisableTrigger(GetTriggeringTrigger())
	udg_AmatistaLSUnit = GetAttackedUnitBJ()
	AddSpecialEffectTargetUnitBJ("overhead", udg_AmatistaLSUnit, "Abilities\\Spells\\Other\\Parasite\\ParasiteTarget.mdl")
	udg_AmatistaEffect[1] = bj_lastCreatedEffect
	TriggerSleepAction(10.00)
	TriggerExecute(gg_trg_Amatista_LS_ended)
end

--===========================================================================
function InitTrig_Amatista_LS_chance()
	gg_trg_Amatista_LS_chance = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Amatista_LS_chance, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Amatista_LS_chance, Condition(Trig_Amatista_LS_chanceConditions))
	TriggerAddAction(gg_trg_Amatista_LS_chance, Trig_Amatista_LS_chanceActions)
end

--===========================================================================
-- Trigger: Amatista_LS_ended
--===========================================================================
function Trig_Amatista_LS_endedActions()
	EnableTrigger(gg_trg_Amatista_LS_chance)
	udg_AmatistaLSUnit = nil
	DestroyEffect(udg_AmatistaEffect[1])
end

--===========================================================================
function InitTrig_Amatista_LS_ended()
	gg_trg_Amatista_LS_ended = CreateTrigger()
	TriggerAddAction(gg_trg_Amatista_LS_ended, Trig_Amatista_LS_endedActions)
end

--===========================================================================
-- Trigger: Amatista_egg_runTimer
--===========================================================================
function Trig_Amatista_egg_runTimerConditions()
	return udg_BossPhase[1] == 1
end

function Trig_Amatista_egg_runTimerActions()
	TriggerSleepAction(GetRandomReal(10.00, 15.00))
	udg_BossPhase[1] = 2
	udg_RandomNumber = GetRandomInt(1, 4)
	if udg_RandomNumber == 1 then
		udg_AmatistaGoTo = gg_rct_Amatista_spawnEgg1
	end
	if udg_RandomNumber == 2 then
		udg_AmatistaGoTo = gg_rct_Amatista_spawnEgg2
	end
	if udg_RandomNumber == 3 then
		udg_AmatistaGoTo = gg_rct_Amatista_spawnEgg3
	end
	if udg_RandomNumber == 4 then
		udg_AmatistaGoTo = gg_rct_Amatista_spawnEgg4
	end
	UnitAddAbility(gg_unit_n00E_0787, FourCC("A040"))
	IssueImmediateOrder(gg_unit_n00E_0787, "windwalk")
	EnableTrigger(gg_trg_Amatista_egg_cameToEggSpawn)
	EnableTrigger(gg_trg_Amatista_egg_goToLoop)
end

--===========================================================================
function InitTrig_Amatista_egg_runTimer()
	gg_trg_Amatista_egg_runTimer = CreateTrigger()
	TriggerAddCondition(gg_trg_Amatista_egg_runTimer, Condition(Trig_Amatista_egg_runTimerConditions))
	TriggerAddAction(gg_trg_Amatista_egg_runTimer, Trig_Amatista_egg_runTimerActions)
end

--===========================================================================
-- Trigger: Amatista_egg_goToLoop
--===========================================================================
function Trig_Amatista_egg_goToLoopConditions()
	return udg_BossPhase[1] == 2
end

function Trig_Amatista_egg_goToLoopActions()
	IssuePointOrderLoc(gg_unit_n00E_0787, "move", GetRectCenter(udg_AmatistaGoTo))
end

--===========================================================================
function InitTrig_Amatista_egg_goToLoop()
	gg_trg_Amatista_egg_goToLoop = CreateTrigger()
	DisableTrigger(gg_trg_Amatista_egg_goToLoop)
	TriggerRegisterTimerEventPeriodic(gg_trg_Amatista_egg_goToLoop, 1.00)
	TriggerAddCondition(gg_trg_Amatista_egg_goToLoop, Condition(Trig_Amatista_egg_goToLoopConditions))
	TriggerAddAction(gg_trg_Amatista_egg_goToLoop, Trig_Amatista_egg_goToLoopActions)
end

--===========================================================================
-- Trigger: Amatista_egg_cameToEggSpawn
--===========================================================================
function Trig_Amatista_egg_cameToEggSpawnConditions()
	return (GetEnteringUnit() == gg_unit_n00E_0787) and (RectContainsLoc(udg_AmatistaGoTo, GetUnitLoc(GetTriggerUnit())) == true)
end

function Trig_Amatista_egg_cameToEggSpawnActions()
	UnitRemoveAbility(GetTriggerUnit(), FourCC("A040"))
	UnitRemoveBuffs(GetTriggerUnit(), true, false)
	DisableTrigger(GetTriggeringTrigger())
	DisableTrigger(gg_trg_Amatista_egg_goToLoop)
	IssueImmediateOrder(gg_unit_n00E_0787, "holdposition")
	SetUnitAnimation(GetEnteringUnit(), "spell")
	TriggerSleepAction(0.15)
	ConditionalTriggerExecute(gg_trg_Amatista_egg_create)
	TriggerSleepAction(0.15)
	EnableTrigger(gg_trg_Amatista_goToCenter)
	IssuePointOrderLoc(gg_unit_n00E_0787, "move", GetRectCenter(gg_rct_Amatista_center))
end

--===========================================================================
function InitTrig_Amatista_egg_cameToEggSpawn()
	gg_trg_Amatista_egg_cameToEggSpawn = CreateTrigger()
	DisableTrigger(gg_trg_Amatista_egg_cameToEggSpawn)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn, gg_rct_Amatista_spawnEgg2)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn, gg_rct_Amatista_spawnEgg3)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn, gg_rct_Amatista_spawnEgg1)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn, gg_rct_Amatista_spawnEgg4)
	TriggerAddCondition(gg_trg_Amatista_egg_cameToEggSpawn, Condition(Trig_Amatista_egg_cameToEggSpawnConditions))
	TriggerAddAction(gg_trg_Amatista_egg_cameToEggSpawn, Trig_Amatista_egg_cameToEggSpawnActions)
end

--===========================================================================
-- Trigger: Amatista_egg_create
--===========================================================================
function Trig_Amatista_egg_createConditions()
	return udg_BossPhase[1] == 2
end

function Trig_Amatista_egg_createActions()
	CreateNUnitsAtLoc(1, FourCC("e002"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(udg_AmatistaGoTo), bj_UNIT_FACING)
	udg_AmatistaEgg = GetLastCreatedUnit()
	udg_AmatistaEggSpawn = GetUnitLoc(udg_AmatistaEgg)
	SetUnitLifeBJ(udg_AmatistaEgg, 350.00 + (I2R(udg_BossPPL[1]) * 200.00))
	ConditionalTriggerExecute(gg_trg_Amatista_egg_spawnSpiders)
	AddSpecialEffectLocBJ(GetRectCenter(udg_AmatistaGoTo), "Abilities\\Spells\\Undead\\Web\\WebTarget.mdl")
	udg_AmatistaEffect[2] = bj_lastCreatedEffect
	EnableTrigger(gg_trg_Amatista_egg_died)
end

--===========================================================================
function InitTrig_Amatista_egg_create()
	gg_trg_Amatista_egg_create = CreateTrigger()
	TriggerAddCondition(gg_trg_Amatista_egg_create, Condition(Trig_Amatista_egg_createConditions))
	TriggerAddAction(gg_trg_Amatista_egg_create, Trig_Amatista_egg_createActions)
end

--===========================================================================
-- Trigger: Amatista_egg_spawnSpiders
--===========================================================================
function Trig_Amatista_egg_spawnSpidersActions()
	TriggerSleepAction(GetRandomReal(9.00, 13.00))
	if (IsUnitAliveBJ(udg_AmatistaEgg) == true) and (udg_BossPhase[1] >= 1) then
		AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
		CreateNUnitsAtLoc(1, FourCC("n014"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
		TriggerSleepAction(1.00)
		if (IsUnitAliveBJ(udg_AmatistaEgg) == true) and (udg_BossPhase[1] >= 1) then
			AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
			CreateNUnitsAtLoc(1, FourCC("n015"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
			TriggerSleepAction(1.00)
			if (IsUnitAliveBJ(udg_AmatistaEgg) == true) and (udg_BossPhase[1] >= 1) then
				AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
				CreateNUnitsAtLoc(1, FourCC("n014"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
				TriggerSleepAction(1.00)
				if (IsUnitAliveBJ(udg_AmatistaEgg) == true) and (udg_BossPhase[1] >= 1) then
					AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
					CreateNUnitsAtLoc(1, FourCC("n015"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
					KillUnit(udg_AmatistaEgg)
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_Amatista_egg_spawnSpiders()
	gg_trg_Amatista_egg_spawnSpiders = CreateTrigger()
	TriggerAddAction(gg_trg_Amatista_egg_spawnSpiders, Trig_Amatista_egg_spawnSpidersActions)
end

--===========================================================================
-- Trigger: Amatista_egg_died
--===========================================================================
function Trig_Amatista_egg_diedConditions()
	return GetDyingUnit() == udg_AmatistaEgg
end

function Trig_Amatista_egg_diedActions()
	udg_BossPhase[1] = 1
	DestroyEffect(udg_AmatistaEffect[2])
	udg_AmatistaEgg = nil
	udg_AmatistaEggSpawn = GetUnitLoc(nil)
	udg_AmatistaGoTo = nil
	IssueTargetOrder(gg_unit_n00E_0787, "attack", GetKillingUnitBJ())
	DisableTrigger(GetTriggeringTrigger())
	ConditionalTriggerExecute(gg_trg_Amatista_egg_runTimer)
end

--===========================================================================
function InitTrig_Amatista_egg_died()
	gg_trg_Amatista_egg_died = CreateTrigger()
	DisableTrigger(gg_trg_Amatista_egg_died)
	TriggerRegisterAnyUnitEventBJ(gg_trg_Amatista_egg_died, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Amatista_egg_died, Condition(Trig_Amatista_egg_diedConditions))
	TriggerAddAction(gg_trg_Amatista_egg_died, Trig_Amatista_egg_diedActions)
end

--===========================================================================
-- Trigger: Amatista_goToCenter
--===========================================================================
function Trig_Amatista_goToCenterConditions()
	return GetEnteringUnit() == gg_unit_n00E_0787
end

function Trig_Amatista_goToCenterFunc004002002()
	return IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true
end

function Trig_Amatista_goToCenterActions()
	DisableTrigger(GetTriggeringTrigger())
	UnitRemoveBuffBJ(FourCC("B01A"), gg_unit_n00E_0787)
	udg_AmatistaShakleGroup = YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea, Condition(Trig_Amatista_goToCenterFunc004002002))
	udg_AmatistaShakleUnit[1] = GroupPickRandomUnit(udg_AmatistaShakleGroup)
	GroupRemoveUnitSimple(udg_AmatistaShakleUnit[1], udg_AmatistaShakleGroup)
	IssueTargetOrder(gg_unit_n00E_0787, "ensnare", udg_AmatistaShakleUnit[1])
end

--===========================================================================
function InitTrig_Amatista_goToCenter()
	gg_trg_Amatista_goToCenter = CreateTrigger()
	DisableTrigger(gg_trg_Amatista_goToCenter)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_goToCenter, gg_rct_Amatista_center)
	TriggerAddCondition(gg_trg_Amatista_goToCenter, Condition(Trig_Amatista_goToCenterConditions))
	TriggerAddAction(gg_trg_Amatista_goToCenter, Trig_Amatista_goToCenterActions)
end

--===========================================================================
-- Trigger: AmatistaShakle
--===========================================================================
function Trig_AmatistaShakleConditions()
	return (GetSpellAbilityUnit() == gg_unit_n00E_0787) and (GetSpellAbilityId() == FourCC("A03Z"))
end

function Trig_AmatistaShakleActions()
	udg_AmatistaShakle = udg_BossPPL[1]
	bj_forLoopAIndex = 2
	bj_forLoopAIndexEnd = 4
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		CreateNUnitsAtLoc(1, FourCC("h01T"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetUnitLoc(GetSpellAbilityUnit()), bj_UNIT_FACING)
		udg_DummuUnit = GetLastCreatedUnit()
		UnitAddAbilityBJ(FourCC("A03Z"), udg_DummuUnit)
		udg_AmatistaShakleUnit[GetForLoopIndexA()] = GroupPickRandomUnit(udg_AmatistaShakleGroup)
		IssueTargetOrder(udg_DummuUnit, "ensnare", udg_AmatistaShakleUnit[GetForLoopIndexA()])
		GroupRemoveUnitSimple(udg_AmatistaShakleUnit[GetForLoopIndexA()], udg_AmatistaShakleGroup)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_AmatistaShakle()
	gg_trg_AmatistaShakle = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_AmatistaShakle, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_AmatistaShakle, Condition(Trig_AmatistaShakleConditions))
	TriggerAddAction(gg_trg_AmatistaShakle, Trig_AmatistaShakleActions)
end

--===========================================================================
-- Trigger: AmatistaPoison
--===========================================================================
function Trig_AmatistaPoisonConditions()
	return udg_BossPPL[1] >= 1
end

function Trig_AmatistaPoisonFunc001004001001002()
	return IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true
end

function Trig_AmatistaPoisonActions()
	CreateNUnitsAtLoc(1, FourCC("h01T"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetUnitLoc(GroupPickRandomUnit(YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea, Condition(Trig_AmatistaPoisonFunc001004001001002)))), bj_UNIT_FACING)
	udg_DummuUnit1 = GetLastCreatedUnit()
	AddSpecialEffectLocBJ(GetUnitLoc(udg_DummuUnit1), "Abilities\\Spells\\Items\\OrbVenom\\OrbVenomSpecialArt.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	AddSpecialEffectLocBJ(GetUnitLoc(udg_DummuUnit1), "Abilities\\Spells\\Other\\AcidBomb\\BottleImpact.mdl")
	udg_AmatistaEffect[3] = bj_lastCreatedEffect
	AddSpecialEffectLocBJ(GetUnitLoc(udg_DummuUnit1), "Abilities\\Spells\\Human\\slow\\slowtarget.mdl")
	udg_AmatistaEffect[4] = bj_lastCreatedEffect
	UnitAddAbilityBJ(FourCC("A042"), udg_DummuUnit1)
	IssueImmediateOrder(udg_DummuUnit1, "immolation")
	TriggerSleepAction(5.00)
	RemoveUnit(udg_DummuUnit1)
	DestroyEffect(udg_AmatistaEffect[3])
	DestroyEffect(udg_AmatistaEffect[4])
end

--===========================================================================
function InitTrig_AmatistaPoison()
	gg_trg_AmatistaPoison = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_AmatistaPoison, 9.00)
	TriggerAddCondition(gg_trg_AmatistaPoison, Condition(Trig_AmatistaPoisonConditions))
	TriggerAddAction(gg_trg_AmatistaPoison, Trig_AmatistaPoisonActions)
end

--===========================================================================
-- Trigger: SovuhInstEnter
--===========================================================================
function Trig_SovuhInstEnterConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetEnteringUnit()) ~= FourCC("U002"))
end

function Trig_SovuhInstEnterActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct_SovuhIn))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetEnteringUnit()), 0)
end

--===========================================================================
function InitTrig_SovuhInstEnter()
	gg_trg_SovuhInstEnter = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhInstEnter, gg_rct_SovuhEnter)
	TriggerAddCondition(gg_trg_SovuhInstEnter, Condition(Trig_SovuhInstEnterConditions))
	TriggerAddAction(gg_trg_SovuhInstEnter, Trig_SovuhInstEnterActions)
end

--===========================================================================
-- Trigger: SovuhInstLeave
--===========================================================================
function Trig_SovuhInstLeaveConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetEnteringUnit()) ~= FourCC("U002"))
end

function Trig_SovuhInstLeaveActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct_HeroSpawn1stVillage))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0)
end

--===========================================================================
function InitTrig_SovuhInstLeave()
	gg_trg_SovuhInstLeave = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhInstLeave, gg_rct_SovuhLeave)
	TriggerAddCondition(gg_trg_SovuhInstLeave, Condition(Trig_SovuhInstLeaveConditions))
	TriggerAddAction(gg_trg_SovuhInstLeave, Trig_SovuhInstLeaveActions)
end

--===========================================================================
-- Trigger: SovuhEnter
--===========================================================================
function Trig_SovuhEnterConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetEnteringUnit()) ~= FourCC("U002"))
end

function Trig_SovuhEnterActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct________________097))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0.20)
	udg_BossPPL[2] = udg_BossPPL[2] + 1
	if udg_BossPPL[2] == 1 then
		SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n008_0180))
		ConditionalTriggerExecute(gg_trg_SovuhBegin)
	end
end

--===========================================================================
function InitTrig_SovuhEnter()
	gg_trg_SovuhEnter = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhEnter, gg_rct_Sovuh1)
	TriggerAddCondition(gg_trg_SovuhEnter, Condition(Trig_SovuhEnterConditions))
	TriggerAddAction(gg_trg_SovuhEnter, Trig_SovuhEnterActions)
end

--===========================================================================
-- Trigger: Sovuh EVADE
--===========================================================================
function Trig_Sovuh_EVADEFunc003Func016A()
	if ((((GetUnitTypeId(GetEnumUnit()) == FourCC("n006")) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n003"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00W"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00Y"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00X")) then
		RemoveUnit(GetEnumUnit())
	end
end

function Trig_Sovuh_EVADEActions()
	DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "Sovuh EVADE")
	udg_BossPPL[2] = udg_BossPPL[2] - 1
	if udg_BossPPL[2] == 0 then
		SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n008_0180))
		SetUnitManaBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_MAX_MANA, gg_unit_n008_0180))
		SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct_SovuhResp))
		udg_BossPhase[2] = 0
		udg_SovuhCount = 0
		DisableTrigger(gg_trg_SovuhSkillsSovaLoop)
		DisableTrigger(gg_trg_SovuhSkillsTPLoop)
		DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
		EnableTrigger(gg_trg_SovuhSkillsUltimate)
		KillUnit(udg_SovuhSova)
		UnitRemoveBuffsBJ(bj_REMOVEBUFFS_ALL, gg_unit_n008_0180)
		SetUnitInvulnerable(gg_unit_n008_0180, false)
		IssueImmediateOrder(gg_unit_n008_0180, "stop")
		UnitRemoveAbilityBJ(FourCC("A02T"), gg_unit_n008_0180)
		ForGroupBJ(YDWEGetUnitsInRectMatchingNull(gg_rct_SovuhArea, nil), Trig_Sovuh_EVADEFunc003Func016A)
	end
end

--===========================================================================
function InitTrig_Sovuh_EVADE()
	gg_trg_Sovuh_EVADE = CreateTrigger()
	TriggerAddAction(gg_trg_Sovuh_EVADE, Trig_Sovuh_EVADEActions)
end

--===========================================================================
-- Trigger: Sovuh onLeave
--===========================================================================
function Trig_Sovuh_onLeaveConditions()
	return ((IsUnitType(GetLeavingUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetLeavingUnit()) ~= FourCC("U002"))) and (GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER)
end

function Trig_Sovuh_onLeaveActions()
	ConditionalTriggerExecute(gg_trg_Sovuh_EVADE)
end

--===========================================================================
function InitTrig_Sovuh_onLeave()
	gg_trg_Sovuh_onLeave = CreateTrigger()
	YDWETriggerRegisterLeaveRectSimpleNull(gg_trg_Sovuh_onLeave, gg_rct_SovuhArea)
	TriggerAddCondition(gg_trg_Sovuh_onLeave, Condition(Trig_Sovuh_onLeaveConditions))
	TriggerAddAction(gg_trg_Sovuh_onLeave, Trig_Sovuh_onLeaveActions)
end

--===========================================================================
-- Trigger: Sovuh onDied
--===========================================================================
function Trig_Sovuh_onDiedConditions()
	return ((IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == true) and (RectContainsUnit(gg_rct_SovuhArea, GetDyingUnit()) == true)) and (GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER)
end

function Trig_Sovuh_onDiedActions()
	ConditionalTriggerExecute(gg_trg_Sovuh_EVADE)
end

--===========================================================================
function InitTrig_Sovuh_onDied()
	gg_trg_Sovuh_onDied = CreateTrigger()
	DisableTrigger(gg_trg_Sovuh_onDied)
	TriggerRegisterAnyUnitEventBJ(gg_trg_Sovuh_onDied, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Sovuh_onDied, Condition(Trig_Sovuh_onDiedConditions))
	TriggerAddAction(gg_trg_Sovuh_onDied, Trig_Sovuh_onDiedActions)
end

--===========================================================================
-- Trigger: SovuhBegin
--===========================================================================
function Trig_SovuhBeginConditions()
	return udg_BossPhase[2] == 0
end

function Trig_SovuhBeginActions()
	DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "SovuhBegin")
	udg_BossPhase[2] = 1
	IssuePointOrderLoc(gg_unit_n008_0180, "patrol", GetRectCenter(gg_rct________________097))
	EnableTrigger(gg_trg_SovuhSkillsTPLoop)
	EnableTrigger(gg_trg_SovuhSkillsSovaLoop)
end

--===========================================================================
function InitTrig_SovuhBegin()
	gg_trg_SovuhBegin = CreateTrigger()
	TriggerAddCondition(gg_trg_SovuhBegin, Condition(Trig_SovuhBeginConditions))
	TriggerAddAction(gg_trg_SovuhBegin, Trig_SovuhBeginActions)
end

--===========================================================================
-- Trigger: SovuhDead
--===========================================================================
function Trig_SovuhDeadConditions()
	return GetUnitTypeId(GetDyingUnit()) == FourCC("n008")
end

function Trig_SovuhDeadFunc008A()
	if ((((GetUnitTypeId(GetEnumUnit()) == FourCC("n006")) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n003"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00W"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00Y"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00X")) then
		KillUnit(GetEnumUnit())
	end
end

function Trig_SovuhDeadActions()
	DisableTrigger(gg_trg_SovuhSkillsSovaLoop)
	DisableTrigger(gg_trg_SovuhEnter)
	DisableTrigger(gg_trg_SovuhInstEnter)
	DisableTrigger(gg_trg_SovuhSkillsTPLoop)
	udg_BossPhase[2] = 4
	KillUnit(udg_SovuhSova)
	SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_RED)
	ForGroupBJ(YDWEGetUnitsInRectMatchingNull(gg_rct_SovuhArea, nil), Trig_SovuhDeadFunc008A)
end

--===========================================================================
function InitTrig_SovuhDead()
	gg_trg_SovuhDead = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhDead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_SovuhDead, Condition(Trig_SovuhDeadConditions))
	TriggerAddAction(gg_trg_SovuhDead, Trig_SovuhDeadActions)
end

--===========================================================================
-- Trigger: SovuhSkillsTPLoop
--===========================================================================
function Trig_SovuhSkillsTPLoopActions()
	ConditionalTriggerExecute(gg_trg_SovuhSkillsTP)
end

--===========================================================================
function InitTrig_SovuhSkillsTPLoop()
	gg_trg_SovuhSkillsTPLoop = CreateTrigger()
	DisableTrigger(gg_trg_SovuhSkillsTPLoop)
	TriggerRegisterTimerEventPeriodic(gg_trg_SovuhSkillsTPLoop, 22.00)
	TriggerAddAction(gg_trg_SovuhSkillsTPLoop, Trig_SovuhSkillsTPLoopActions)
end

--===========================================================================
-- Trigger: SovuhSkillsTP
--===========================================================================
function Trig_SovuhSkillsTPConditions()
	return udg_BossPhase[2] == 1
end

function Trig_SovuhSkillsTPActions()
	udg_SovuhPoint = GetUnitLoc(gg_unit_n008_0180)
	SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________110))
	AddSpecialEffectLocBJ(udg_SovuhPoint, "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	TriggerSleepAction(0.50)
	CreateNUnitsAtLoc(1, FourCC("n00X"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_SovuhPoint, bj_UNIT_FACING)
	udg_RandomNumber = GetRandomInt(1, 5)
	TriggerSleepAction(1.00)
	if udg_RandomNumber == 1 then
		SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________091))
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________091), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
	else
		if udg_RandomNumber == 2 then
			SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________092))
			AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________092), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
			DestroyEffect(bj_lastCreatedEffect)
		else
			if udg_RandomNumber == 3 then
				SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________093))
				AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________093), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
				DestroyEffect(bj_lastCreatedEffect)
			else
				if udg_RandomNumber == 4 then
					SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________094))
					AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________094), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
					DestroyEffect(bj_lastCreatedEffect)
				else
					if udg_RandomNumber == 5 then
						SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________095))
						AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________095), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
						DestroyEffect(bj_lastCreatedEffect)
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_SovuhSkillsTP()
	gg_trg_SovuhSkillsTP = CreateTrigger()
	TriggerAddCondition(gg_trg_SovuhSkillsTP, Condition(Trig_SovuhSkillsTPConditions))
	TriggerAddAction(gg_trg_SovuhSkillsTP, Trig_SovuhSkillsTPActions)
end

--===========================================================================
-- Trigger: SovuhSkillsSovaLoop
--===========================================================================
function Trig_SovuhSkillsSovaLoopConditions()
	return udg_BossPhase[2] >= 1
end

function Trig_SovuhSkillsSovaLoopActions()
	CreateNUnitsAtLoc(1, FourCC("n00L"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRandomLocInRect(gg_rct________________096), bj_UNIT_FACING)
	udg_SovuhSova = GetLastCreatedUnit()
	SetUnitLifeBJ(udg_SovuhSova, 400.00 + (I2R(udg_BossPPL[2]) * 200.00))
	AddSpecialEffectTargetUnitBJ("origin", GetLastCreatedUnit(), "Abilities\\Spells\\NightElf\\Taunt\\TauntCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	IssuePointOrderByIdLoc(GetLastCreatedUnit(), 851986, GetRectCenter(gg_rct________________091))
end

--===========================================================================
function InitTrig_SovuhSkillsSovaLoop()
	gg_trg_SovuhSkillsSovaLoop = CreateTrigger()
	DisableTrigger(gg_trg_SovuhSkillsSovaLoop)
	TriggerRegisterTimerEventPeriodic(gg_trg_SovuhSkillsSovaLoop, 35.00)
	TriggerAddCondition(gg_trg_SovuhSkillsSovaLoop, Condition(Trig_SovuhSkillsSovaLoopConditions))
	TriggerAddAction(gg_trg_SovuhSkillsSovaLoop, Trig_SovuhSkillsSovaLoopActions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova1
--===========================================================================
function Trig_SovuhSkillsSova1Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova1Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________092))
	EnableTrigger(gg_trg_SovuhSkillsSovaEnd)
end

--===========================================================================
function InitTrig_SovuhSkillsSova1()
	gg_trg_SovuhSkillsSova1 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova1, gg_rct________________091)
	TriggerAddCondition(gg_trg_SovuhSkillsSova1, Condition(Trig_SovuhSkillsSova1Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova1, Trig_SovuhSkillsSova1Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova2
--===========================================================================
function Trig_SovuhSkillsSova2Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova2Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________093))
end

--===========================================================================
function InitTrig_SovuhSkillsSova2()
	gg_trg_SovuhSkillsSova2 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova2, gg_rct________________092)
	TriggerAddCondition(gg_trg_SovuhSkillsSova2, Condition(Trig_SovuhSkillsSova2Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova2, Trig_SovuhSkillsSova2Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova3
--===========================================================================
function Trig_SovuhSkillsSova3Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova3Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________094))
end

--===========================================================================
function InitTrig_SovuhSkillsSova3()
	gg_trg_SovuhSkillsSova3 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova3, gg_rct________________093)
	TriggerAddCondition(gg_trg_SovuhSkillsSova3, Condition(Trig_SovuhSkillsSova3Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova3, Trig_SovuhSkillsSova3Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova4
--===========================================================================
function Trig_SovuhSkillsSova4Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova4Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________095))
end

--===========================================================================
function InitTrig_SovuhSkillsSova4()
	gg_trg_SovuhSkillsSova4 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova4, gg_rct________________094)
	TriggerAddCondition(gg_trg_SovuhSkillsSova4, Condition(Trig_SovuhSkillsSova4Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova4, Trig_SovuhSkillsSova4Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova5
--===========================================================================
function Trig_SovuhSkillsSova5Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova5Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________096))
end

--===========================================================================
function InitTrig_SovuhSkillsSova5()
	gg_trg_SovuhSkillsSova5 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova5, gg_rct________________095)
	TriggerAddCondition(gg_trg_SovuhSkillsSova5, Condition(Trig_SovuhSkillsSova5Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova5, Trig_SovuhSkillsSova5Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSovaEnd
--===========================================================================
function Trig_SovuhSkillsSovaEndConditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSovaEndActions()
	ConditionalTriggerExecute(gg_trg_SovuhSkillsSovaCreate)
end

--===========================================================================
function InitTrig_SovuhSkillsSovaEnd()
	gg_trg_SovuhSkillsSovaEnd = CreateTrigger()
	DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSovaEnd, gg_rct________________096)
	TriggerAddCondition(gg_trg_SovuhSkillsSovaEnd, Condition(Trig_SovuhSkillsSovaEndConditions))
	TriggerAddAction(gg_trg_SovuhSkillsSovaEnd, Trig_SovuhSkillsSovaEndActions)
end

--===========================================================================
-- Trigger: SovuhSkillsSovaCreate
--===========================================================================
function Trig_SovuhSkillsSovaCreateConditions()
	return udg_BossPhase[2] >= 1
end

function Trig_SovuhSkillsSovaCreateActions()
	DisableTrigger(GetTriggeringTrigger())
	DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
	AddSpecialEffectTargetUnitBJ("chest", udg_SovuhSova, "Abilities\\Spells\\Orc\\Purge\\PurgeBuffTarget.mdl")
	RemoveUnit(udg_SovuhSova)
	AddSpecialEffectTargetUnitBJ("chest", gg_unit_n008_0180, "Abilities\\Spells\\Human\\Avatar\\AvatarCaster.mdl")
	SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_LIFE, gg_unit_n008_0180) + 500.00)
	udg_RandomNumber = GetRandomInt(1, 2)
	if udg_RandomNumber == 1 then
		CreateNUnitsAtLoc(1, FourCC("n00W"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
		AddSpecialEffectTargetUnitBJ("chest", GetLastCreatedUnit(), "Abilities\\Spells\\Demon\\DemonBoltImpact\\DemonBoltImpact.mdl")
	else
		CreateNUnitsAtLoc(1, FourCC("n00Y"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
		AddSpecialEffectTargetUnitBJ("chest", GetLastCreatedUnit(), "Abilities\\Spells\\Items\\AIlb\\AIlbSpecialArt.mdl")
	end
end

--===========================================================================
function InitTrig_SovuhSkillsSovaCreate()
	gg_trg_SovuhSkillsSovaCreate = CreateTrigger()
	TriggerAddCondition(gg_trg_SovuhSkillsSovaCreate, Condition(Trig_SovuhSkillsSovaCreateConditions))
	TriggerAddAction(gg_trg_SovuhSkillsSovaCreate, Trig_SovuhSkillsSovaCreateActions)
end

--===========================================================================
-- Trigger: SovuhSkillsSovaKill
--===========================================================================
function Trig_SovuhSkillsSovaKillConditions()
	return GetUnitTypeId(GetDyingUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSovaKillActions()
	SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_LIFE, gg_unit_n008_0180) - 150.00)
	AddSpecialEffectTargetUnitBJ("chest", gg_unit_n008_0180, "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
end

--===========================================================================
function InitTrig_SovuhSkillsSovaKill()
	gg_trg_SovuhSkillsSovaKill = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhSkillsSovaKill, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_SovuhSkillsSovaKill, Condition(Trig_SovuhSkillsSovaKillConditions))
	TriggerAddAction(gg_trg_SovuhSkillsSovaKill, Trig_SovuhSkillsSovaKillActions)
end

--===========================================================================
-- Trigger: SovuhSkillsUltimate
--===========================================================================
function Trig_SovuhSkillsUltimateActions()
	DisableTrigger(GetTriggeringTrigger())
	DisableTrigger(gg_trg_SovuhSkillsTPLoop)
	SetUnitPositionLocFacingBJ(gg_unit_n008_0180, GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
	AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________096), "Abilities\\Spells\\Human\\ThunderClap\\ThunderClapCaster.mdl")
	CreateNUnitsAtLoc(1, FourCC("h01T"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
	UnitAddAbilityBJ(FourCC("AHbn"), GetLastCreatedUnit())
	IssueTargetOrderById(GetLastCreatedUnit(), 852486, gg_unit_n008_0180)
	RemoveUnit(GetLastCreatedUnit())
	SetUnitInvulnerable(gg_unit_n008_0180, true)
	UnitAddAbilityBJ(FourCC("A02T"), gg_unit_n008_0180)
	IssueImmediateOrder(GetTriggerUnit(), "starfall")
	udg_SovuhCount = 0
	EnableTrigger(gg_trg_SovuhSkillsUltimate1)
	udg_RandomNumber = GetRandomInt(1, 2)
	if udg_PlayerNumber == 1 then
		if udg_BossPhase[2] >= 1 then
			CreateNUnitsAtLoc(1, FourCC("n006"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________091), bj_UNIT_FACING)
			TriggerSleepAction(5.00)
			if udg_BossPhase[2] >= 1 then
				CreateNUnitsAtLoc(1, FourCC("n003"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________092), bj_UNIT_FACING)
				TriggerSleepAction(5.00)
				if udg_BossPhase[2] >= 1 then
					CreateNUnitsAtLoc(1, FourCC("n006"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________093), bj_UNIT_FACING)
					TriggerSleepAction(5.00)
					if udg_BossPhase[2] >= 1 then
						CreateNUnitsAtLoc(1, FourCC("n00W"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________094), bj_UNIT_FACING)
						TriggerSleepAction(5.00)
						if udg_BossPhase[2] >= 1 then
							CreateNUnitsAtLoc(1, FourCC("n00Y"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________095), bj_UNIT_FACING)
						end
					end
				end
			end
		end
	else
		if udg_BossPhase[2] >= 1 then
			CreateNUnitsAtLoc(1, FourCC("n003"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________091), bj_UNIT_FACING)
			TriggerSleepAction(5.00)
			if udg_BossPhase[2] >= 1 then
				CreateNUnitsAtLoc(1, FourCC("n006"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________092), bj_UNIT_FACING)
				TriggerSleepAction(5.00)
				if udg_BossPhase[2] >= 1 then
					CreateNUnitsAtLoc(1, FourCC("n003"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________093), bj_UNIT_FACING)
					TriggerSleepAction(5.00)
					if udg_BossPhase[2] >= 1 then
						CreateNUnitsAtLoc(1, FourCC("n00Y"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________094), bj_UNIT_FACING)
						TriggerSleepAction(5.00)
						if udg_BossPhase[2] >= 1 then
							CreateNUnitsAtLoc(1, FourCC("n00W"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________095), bj_UNIT_FACING)
						end
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_SovuhSkillsUltimate()
	gg_trg_SovuhSkillsUltimate = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_SovuhSkillsUltimate, gg_unit_n008_0180, LESS_THAN, 1000.00)
	TriggerAddAction(gg_trg_SovuhSkillsUltimate, Trig_SovuhSkillsUltimateActions)
end

--===========================================================================
-- Trigger: SovuhSkillsUltimate1
--===========================================================================
function Trig_SovuhSkillsUltimate1Conditions()
	return ((GetUnitTypeId(GetDyingUnit()) == FourCC("n00Y")) or (GetUnitTypeId(GetDyingUnit()) == FourCC("n00W"))) or ((GetUnitTypeId(GetDyingUnit()) == FourCC("n006")) or (GetUnitTypeId(GetDyingUnit()) == FourCC("n003")))
end

function Trig_SovuhSkillsUltimate1Actions()
	udg_SovuhCount = udg_SovuhCount + 1
	if udg_SovuhCount == 5 then
		DisableTrigger(GetTriggeringTrigger())
		EnableTrigger(gg_trg_SovuhSkillsTPLoop)
		UnitRemoveBuffsBJ(bj_REMOVEBUFFS_ALL, gg_unit_n008_0180)
		SetUnitInvulnerable(gg_unit_n008_0180, false)
		IssueImmediateOrder(gg_unit_n008_0180, "stop")
		UnitRemoveAbilityBJ(FourCC("A02T"), gg_unit_n008_0180)
	end
end

--===========================================================================
function InitTrig_SovuhSkillsUltimate1()
	gg_trg_SovuhSkillsUltimate1 = CreateTrigger()
	DisableTrigger(gg_trg_SovuhSkillsUltimate1)
	TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhSkillsUltimate1, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_SovuhSkillsUltimate1, Condition(Trig_SovuhSkillsUltimate1Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsUltimate1, Trig_SovuhSkillsUltimate1Actions)
end

--===========================================================================
-- Trigger: SovuhBomb
--===========================================================================
function Trig_SovuhBombConditions()
	return GetUnitTypeId(GetDyingUnit()) == FourCC("n00X")
end

function Trig_SovuhBombActions()
	AddSpecialEffectLocBJ(GetUnitLoc(GetDyingUnit()), "Units\\NightElf\\Wisp\\WispExplode.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_SovuhBomb()
	gg_trg_SovuhBomb = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhBomb, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_SovuhBomb, Condition(Trig_SovuhBombConditions))
	TriggerAddAction(gg_trg_SovuhBomb, Trig_SovuhBombActions)
end

--===========================================================================
-- Trigger: EnterOvo
--===========================================================================
function Trig_EnterOvoConditions()
	return IsUnitAliveBJ(gg_unit_n008_0180) == false
end

function Trig_EnterOvoActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct________________114))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0.20)
end

--===========================================================================
function InitTrig_EnterOvo()
	gg_trg_EnterOvo = CreateTrigger()
	DisableTrigger(gg_trg_EnterOvo)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_EnterOvo, gg_rct_Sovuh2)
	TriggerAddCondition(gg_trg_EnterOvo, Condition(Trig_EnterOvoConditions))
	TriggerAddAction(gg_trg_EnterOvo, Trig_EnterOvoActions)
end

--===========================================================================
-- Trigger: ovo7run1
--
-- earth
--===========================================================================
function Trig_ovo7run1Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run1Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[1] = 1
		udg_Rune7owner[1] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________046), "Objects\\Spawnmodels\\NightElf\\EntBirthTarget\\EntBirthTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run1()
	gg_trg_ovo7run1 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run1, gg_rct________________046)
	TriggerAddCondition(gg_trg_ovo7run1, Condition(Trig_ovo7run1Conditions))
	TriggerAddAction(gg_trg_ovo7run1, Trig_ovo7run1Actions)
end

--===========================================================================
-- Trigger: ovo7run2
--
-- arcane
--===========================================================================
function Trig_ovo7run2Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run2Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[2] = 1
		udg_Rune7owner[2] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________047), "Abilities\\Spells\\Human\\Invisibility\\InvisibilityTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run2()
	gg_trg_ovo7run2 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run2, gg_rct________________047)
	TriggerAddCondition(gg_trg_ovo7run2, Condition(Trig_ovo7run2Conditions))
	TriggerAddAction(gg_trg_ovo7run2, Trig_ovo7run2Actions)
end

--===========================================================================
-- Trigger: ovo7run3
--
-- fire
--===========================================================================
function Trig_ovo7run3Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run3Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[3] = 1
		udg_Rune7owner[3] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________048), "Abilities\\Spells\\Other\\Doom\\DoomDeath.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run3()
	gg_trg_ovo7run3 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run3, gg_rct________________048)
	TriggerAddCondition(gg_trg_ovo7run3, Condition(Trig_ovo7run3Conditions))
	TriggerAddAction(gg_trg_ovo7run3, Trig_ovo7run3Actions)
end

--===========================================================================
-- Trigger: ovo7run4
--
-- life
--===========================================================================
function Trig_ovo7run4Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run4Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[4] = 1
		udg_Rune7owner[4] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________049), "Abilities\\Spells\\Human\\ManaFlare\\ManaFlareBoltImpact.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run4()
	gg_trg_ovo7run4 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run4, gg_rct________________049)
	TriggerAddCondition(gg_trg_ovo7run4, Condition(Trig_ovo7run4Conditions))
	TriggerAddAction(gg_trg_ovo7run4, Trig_ovo7run4Actions)
end

--===========================================================================
-- Trigger: ovo7run5
--
-- dark
--===========================================================================
function Trig_ovo7run5Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run5Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[5] = 1
		udg_Rune7owner[5] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________050), "Abilities\\Spells\\Other\\HowlOfTerror\\HowlCaster.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run5()
	gg_trg_ovo7run5 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run5, gg_rct________________050)
	TriggerAddCondition(gg_trg_ovo7run5, Condition(Trig_ovo7run5Conditions))
	TriggerAddAction(gg_trg_ovo7run5, Trig_ovo7run5Actions)
end

--===========================================================================
-- Trigger: ovo7run6
--
-- water
--===========================================================================
function Trig_ovo7run6Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run6Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[6] = 1
		udg_Rune7owner[6] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________051), "Objects\\Spawnmodels\\Naga\\NagaDeath\\NagaDeath.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run6()
	gg_trg_ovo7run6 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run6, gg_rct________________051)
	TriggerAddCondition(gg_trg_ovo7run6, Condition(Trig_ovo7run6Conditions))
	TriggerAddAction(gg_trg_ovo7run6, Trig_ovo7run6Actions)
end

--===========================================================================
-- Trigger: ovo7run7
--
-- wind
--===========================================================================
function Trig_ovo7run7Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run7Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[7] = 1
		udg_Rune7owner[7] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________052), "Abilities\\Spells\\Other\\Monsoon\\MonsoonBoltTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run7()
	gg_trg_ovo7run7 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run7, gg_rct________________052)
	TriggerAddCondition(gg_trg_ovo7run7, Condition(Trig_ovo7run7Conditions))
	TriggerAddAction(gg_trg_ovo7run7, Trig_ovo7run7Actions)
end

--===========================================================================
-- Trigger: ovo7runSkills
--===========================================================================
function Trig_ovo7runSkillsActions()
	DisableTrigger(gg_trg_ovo7run1)
	DisableTrigger(gg_trg_ovo7run2)
	DisableTrigger(gg_trg_ovo7run3)
	DisableTrigger(gg_trg_ovo7run4)
	DisableTrigger(gg_trg_ovo7run5)
	DisableTrigger(gg_trg_ovo7run6)
	DisableTrigger(gg_trg_ovo7run7)
	AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________053), "Abilities\\Spells\\Human\\MarkOfChaos\\MarkOfChaosTarget.mdl")
	TriggerSleepAction(0.10)
	SetUnitPositionLoc(gg_unit_n00I_0434, GetRectCenter(gg_rct________________053))
end

--===========================================================================
function InitTrig_ovo7runSkills()
	gg_trg_ovo7runSkills = CreateTrigger()
	TriggerAddAction(gg_trg_ovo7runSkills, Trig_ovo7runSkillsActions)
end

--===========================================================================
-- Trigger: OvoSkills
--===========================================================================
function Trig_OvoSkillsActions()
end

--===========================================================================
function InitTrig_OvoSkills()
	gg_trg_OvoSkills = CreateTrigger()
	TriggerAddAction(gg_trg_OvoSkills, Trig_OvoSkillsActions)
end

--===========================================================================
-- Trigger: Inventory
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: Inventory Bags
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: Inventory Full Inventory Order
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: Inventory StackConfig
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: Inventory SplitConfig
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: Trophy
--===========================================================================
function Trig_TrophyActions()
	if (GetUnitTypeId(GetDyingUnit()) == FourCC("n00G")) and (udg_Quest_Part[udg_Quest_Index[6]] == 0) then
		CreateItemLoc(FourCC("I02K"), GetUnitLoc(GetDyingUnit()))
	else
		if (GetUnitTypeId(GetDyingUnit()) == FourCC("n00E")) and (udg_Quest_Part[udg_Quest_Index[7]] == 0) then
			CreateItemLoc(FourCC("I02J"), GetUnitLoc(GetDyingUnit()))
		else
			if (GetUnitTypeId(GetDyingUnit()) == FourCC("n004")) and (udg_Quest_Part[udg_Quest_Index[3]] == 0) then
				CreateItemLoc(FourCC("I02L"), GetUnitLoc(GetDyingUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Trophy()
	gg_trg_Trophy = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Trophy, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_Trophy, Trig_TrophyActions)
end

--===========================================================================
-- Trigger: IDBSetup
--===========================================================================
function Trig_IDBSetupActions()
	udg_IDB_Count = 5
	-- 1
	udg_IDB_Boss[1] = FourCC("n004")
	udg_IDB_BossName[1] = "|cFF5B5B5EWolfern|r"
	udg_IDB_Item1[1] = FourCC("I02A")
	udg_IDB_Chance1[1] = 15
	udg_IDB_Item2[1] = FourCC("I00K")
	udg_IDB_Chance2[1] = 55
	udg_IDB_Item3[1] = FourCC("I02U")
	udg_IDB_Chance3[1] = 45
	udg_IDB_Item4[1] = FourCC("I020")
	udg_IDB_Chance4[1] = 35
	udg_IDB_Item5[1] = FourCC("I00Y")
	udg_IDB_Chance5[1] = 2
	udg_IDB_Item6[1] = FourCC("I01H")
	udg_IDB_Chance6[1] = 85
	udg_IDB_Item7[1] = FourCC("I01F")
	udg_IDB_Chance7[1] = 85
	udg_IDB_Item8[1] = FourCC("I01J")
	udg_IDB_Chance8[1] = 35
	-- 2
	udg_IDB_Boss[2] = FourCC("n00G")
	udg_IDB_BossName[2] = "|cFF4F4F2BBernaoz|r"
	udg_IDB_Item1[2] = FourCC("I012")
	udg_IDB_Chance1[2] = 25
	udg_IDB_Item2[2] = FourCC("I00B")
	udg_IDB_Chance2[2] = 45
	udg_IDB_Item3[2] = FourCC("I00L")
	udg_IDB_Chance3[2] = 45
	udg_IDB_Item4[2] = FourCC("I01M")
	udg_IDB_Chance4[2] = 65
	udg_IDB_Item5[2] = FourCC("I020")
	udg_IDB_Chance5[2] = 65
	udg_IDB_Item6[2] = FourCC("I00S")
	udg_IDB_Chance6[2] = 50
	udg_IDB_Item7[2] = FourCC("I004")
	udg_IDB_Chance7[2] = 50
	udg_IDB_Item8[2] = FourCC("I00W")
	udg_IDB_Chance8[2] = 50
	udg_IDB_Item9[2] = FourCC("I01J")
	udg_IDB_Chance9[2] = 85
	udg_IDB_Item10[2] = FourCC("I01K")
	udg_IDB_Chance10[2] = 35
	-- 3
	udg_IDB_Boss[3] = FourCC("n00N")
	udg_IDB_BossName[3] = "|cFF5A8A10Taro'zulag|r"
	udg_IDB_Item1[3] = FourCC("I01M")
	udg_IDB_Chance1[3] = 35
	udg_IDB_Item2[3] = FourCC("I01N")
	udg_IDB_Chance2[3] = 35
	udg_IDB_Item3[3] = FourCC("I02C")
	udg_IDB_Chance3[3] = 30
	udg_IDB_Item4[3] = FourCC("I01P")
	udg_IDB_Chance4[3] = 40
	udg_IDB_Item5[3] = FourCC("I01J")
	udg_IDB_Chance5[3] = 75
	udg_IDB_Item6[3] = FourCC("I01I")
	udg_IDB_Chance6[3] = 75
	udg_IDB_Item7[3] = FourCC("I00U")
	udg_IDB_Chance7[3] = 50
	udg_IDB_Item8[3] = FourCC("I00V")
	udg_IDB_Chance8[3] = 50
	udg_IDB_Item9[3] = FourCC("I003")
	udg_IDB_Chance9[3] = 50
	udg_IDB_Item10[3] = FourCC("I020")
	udg_IDB_Chance10[3] = 47
	-- 4
	udg_IDB_Boss[4] = FourCC("n00E")
	udg_IDB_BossName[4] = "|cFF4D4464Amatista|r"
	udg_IDB_Item1[4] = FourCC("I02G")
	udg_IDB_Chance1[4] = 35
	udg_IDB_Item2[4] = FourCC("I02H")
	udg_IDB_Chance2[4] = 35
	udg_IDB_Item3[4] = FourCC("I020")
	udg_IDB_Chance3[4] = 45
	udg_IDB_Item4[4] = FourCC("I025")
	udg_IDB_Chance4[4] = 25
	udg_IDB_Item5[4] = FourCC("I02Q")
	udg_IDB_Chance5[4] = 25
	udg_IDB_Item6[4] = FourCC("I022")
	udg_IDB_Chance6[4] = 25
	udg_IDB_Item7[4] = FourCC("I02P")
	udg_IDB_Chance7[4] = 20
	udg_IDB_Item8[4] = FourCC("I02I")
	udg_IDB_Chance8[4] = 35
	udg_IDB_Item9[4] = FourCC("I020")
	udg_IDB_Chance9[4] = 25
	udg_IDB_Item10[4] = FourCC("I02R")
	udg_IDB_Chance10[4] = 25
	-- 5
	udg_IDB_Boss[5] = FourCC("n008")
	udg_IDB_BossName[5] = "|cFFFF9040Noaru|r"
	udg_IDB_Item1[5] = FourCC("I027")
	udg_IDB_Chance1[5] = 25
	udg_IDB_Item2[5] = FourCC("I02M")
	udg_IDB_Chance2[5] = 25
	udg_IDB_Item3[5] = FourCC("I01E")
	udg_IDB_Chance3[5] = 25
	udg_IDB_Item4[5] = FourCC("I01Q")
	udg_IDB_Chance4[5] = 25
	udg_IDB_Item5[5] = FourCC("I024")
	udg_IDB_Chance5[5] = 25
	udg_IDB_Item6[5] = FourCC("I02O")
	udg_IDB_Chance6[5] = 25
	udg_IDB_Item7[5] = FourCC("I026")
	udg_IDB_Chance7[5] = 25
	udg_IDB_Item8[5] = FourCC("I028")
	udg_IDB_Chance8[5] = 25
	udg_IDB_Item9[5] = FourCC("I007")
	udg_IDB_Chance9[5] = 25
	udg_IDB_Item10[5] = FourCC("I013")
	udg_IDB_Chance10[5] = 20
end

--===========================================================================
function InitTrig_IDBSetup()
	gg_trg_IDBSetup = CreateTrigger()
	TriggerAddAction(gg_trg_IDBSetup, Trig_IDBSetupActions)
end

--===========================================================================
-- Trigger: IDBInit
--===========================================================================
function Trig_IDBInitActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_IDB_Count
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[GetForLoopIndexA()] then
			DisplayTimedTextToForce(GetPlayersAll(), 30.00, "TRIGSTR_3842")
			DisplayTimedTextToForce(GetPlayersAll(), 30.00, "|cffffcc00Congratulations!" .. (" You killed: " .. (udg_IDB_BossName[GetForLoopIndexA()] .. " |cffffcc00!|r")))
			DisplayTimedTextToForce(GetPlayersAll(), 30.00, "TRIGSTR_3888")
			DisplayTimedTextToForce(GetPlayersAll(), 30, "TRIGSTR_3764")
			udg_IDB_Place = GetUnitLoc(GetDyingUnit())
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance1[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item1[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance2[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item2[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance3[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item3[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance4[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item4[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance5[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item5[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance6[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item6[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance7[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item7[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance8[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item8[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance9[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item9[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance10[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item10[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			DisplayTimedTextToForce(GetPlayersAll(), 30.00, "TRIGSTR_3889")
			RemoveLocation(udg_IDB_Place)
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_IDBInit()
	gg_trg_IDBInit = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_IDBInit, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_IDBInit, Trig_IDBInitActions)
end

--===========================================================================
-- Trigger: IDSetup
--===========================================================================
function Trig_IDSetupActions()
	udg_ID_Count = 8
	-- 1
	udg_ID_Mob[1] = FourCC("n001")
	udg_ID_Item1[1] = FourCC("I01F")
	udg_ID_Chance1[1] = 5
	udg_ID_Item2[1] = FourCC("I00F")
	udg_ID_Chance2[1] = 5
	udg_ID_Item3[1] = FourCC("I00I")
	udg_ID_Chance3[2] = 5
	-- 2
	udg_ID_Mob[2] = FourCC("n002")
	udg_ID_Item1[2] = FourCC("I00C")
	udg_ID_Chance1[2] = 5
	udg_ID_Item2[2] = FourCC("I008")
	udg_ID_Chance2[2] = 5
	udg_ID_Item3[2] = FourCC("I00G")
	udg_ID_Chance3[2] = 5
	-- 3
	udg_ID_Mob[3] = FourCC("n005")
	udg_ID_Item1[3] = FourCC("I01F")
	udg_ID_Chance1[3] = 4
	udg_ID_Item2[3] = FourCC("I00A")
	udg_ID_Chance2[3] = 5
	udg_ID_Item3[3] = FourCC("I015")
	udg_ID_Chance3[3] = 5
	-- 4
	udg_ID_Mob[4] = FourCC("n009")
	udg_ID_Item1[4] = FourCC("I01F")
	udg_ID_Chance1[4] = 5
	udg_ID_Item2[4] = FourCC("I00H")
	udg_ID_Chance2[4] = 5
	udg_ID_Item3[4] = FourCC("I00D")
	udg_ID_Chance3[4] = 6
	-- 5
	udg_ID_Mob[5] = FourCC("n007")
	udg_ID_Item1[5] = FourCC("I01F")
	udg_ID_Chance1[5] = 10
	udg_ID_Item2[5] = FourCC("I00J")
	udg_ID_Chance2[5] = 5
	udg_ID_Item3[5] = FourCC("I02C")
	udg_ID_Chance3[5] = 5
	udg_ID_Item4[5] = FourCC("I01P")
	udg_ID_Chance4[5] = 5
	-- 6
	udg_ID_Mob[6] = FourCC("n00H")
	udg_ID_Item1[6] = FourCC("I01H")
	udg_ID_Chance1[6] = 5
	udg_ID_Item2[6] = FourCC("I018")
	udg_ID_Chance2[6] = 10
	udg_ID_Item3[6] = FourCC("I00B")
	udg_ID_Chance3[6] = 5
	udg_ID_Item4[6] = FourCC("I000")
	udg_ID_Chance4[6] = 5
	-- 7
	udg_ID_Mob[7] = FourCC("n00C")
	udg_ID_Item1[7] = FourCC("I02H")
	udg_ID_Chance1[7] = 5
	udg_ID_Item2[7] = FourCC("I01L")
	udg_ID_Chance2[7] = 5
	udg_ID_Item3[7] = FourCC("I00B")
	udg_ID_Chance3[7] = 5
	udg_ID_Item4[7] = FourCC("I000")
	udg_ID_Chance4[7] = 5
	-- 8
	udg_ID_Mob[8] = FourCC("n00D")
	udg_ID_Item1[8] = FourCC("I01O")
	udg_ID_Chance1[8] = 5
	udg_ID_Item2[8] = FourCC("I02G")
	udg_ID_Chance2[8] = 5
	udg_ID_Item3[8] = FourCC("I02E")
	udg_ID_Chance2[8] = 5
	udg_ID_Item4[8] = FourCC("I00L")
	udg_ID_Chance4[7] = 5
	-- 9
	udg_ID_Mob[9] = FourCC("n006")
	udg_ID_Item1[9] = FourCC("I02N")
	udg_ID_Chance1[9] = 5
	udg_ID_Item2[9] = FourCC("I024")
	udg_ID_Chance2[9] = 5
	udg_ID_Item3[9] = FourCC("I027")
	udg_ID_Chance2[9] = 5
	udg_ID_Item4[9] = FourCC("I01E")
	udg_ID_Chance4[9] = 5
	-- 10
	udg_ID_Mob[10] = FourCC("n003")
	udg_ID_Item1[10] = FourCC("I02O")
	udg_ID_Chance1[10] = 5
	udg_ID_Item2[10] = FourCC("I01Q")
	udg_ID_Chance2[10] = 5
	udg_ID_Item3[10] = FourCC("I021")
	udg_ID_Chance2[10] = 5
	udg_ID_Item4[10] = FourCC("I026")
	udg_ID_Chance4[10] = 5
end

--===========================================================================
function InitTrig_IDSetup()
	gg_trg_IDSetup = CreateTrigger()
	TriggerAddAction(gg_trg_IDSetup, Trig_IDSetupActions)
end

--===========================================================================
-- Trigger: IDInit
--===========================================================================
function Trig_IDInitActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_ID_Count
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetUnitTypeId(GetDyingUnit()) == udg_ID_Mob[GetForLoopIndexA()] then
			udg_ID_Place = GetUnitLoc(GetDyingUnit())
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_ID_Chance1[GetForLoopIndexA()] then
				AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
				DestroyEffect(bj_lastCreatedEffect)
				CreateItemLoc(udg_ID_Item1[GetForLoopIndexA()], udg_ID_Place)
				RemoveLocation(udg_ID_Place)
			else
				udg_ID_Random = GetRandomInt(1, 100)
				if udg_ID_Random <= udg_ID_Chance2[GetForLoopIndexA()] then
					AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
					DestroyEffect(bj_lastCreatedEffect)
					CreateItemLoc(udg_ID_Item2[GetForLoopIndexA()], udg_ID_Place)
					RemoveLocation(udg_ID_Place)
				else
					udg_ID_Random = GetRandomInt(1, 100)
					if udg_ID_Random <= udg_ID_Chance3[GetForLoopIndexA()] then
						AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
						DestroyEffect(bj_lastCreatedEffect)
						CreateItemLoc(udg_ID_Item3[GetForLoopIndexA()], udg_ID_Place)
						RemoveLocation(udg_ID_Place)
					else
						udg_ID_Random = GetRandomInt(1, 100)
						if udg_ID_Random <= udg_ID_Chance4[GetForLoopIndexA()] then
							AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
							DestroyEffect(bj_lastCreatedEffect)
							CreateItemLoc(udg_ID_Item4[GetForLoopIndexA()], udg_ID_Place)
							RemoveLocation(udg_ID_Place)
						else
							udg_ID_Random = GetRandomInt(1, 100)
							if udg_ID_Random <= udg_ID_Chance5[GetForLoopIndexA()] then
								AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
								DestroyEffect(bj_lastCreatedEffect)
								CreateItemLoc(udg_ID_Item5[GetForLoopIndexA()], udg_ID_Place)
								RemoveLocation(udg_ID_Place)
							end
						end
					end
				end
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_IDInit()
	gg_trg_IDInit = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_IDInit, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_IDInit, Trig_IDInitActions)
end

--===========================================================================
-- Trigger: GoldCoin
--===========================================================================
function Trig_GoldCoinConditions()
	return GetItemTypeId(GetManipulatedItem()) == FourCC("I029")
end

function Trig_GoldCoinActions()
	SetPlayerStateBJ(GetOwningPlayer(GetManipulatingUnit()), PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(GetOwningPlayer(GetManipulatingUnit()), PLAYER_STATE_RESOURCE_GOLD) + (GetRandomInt(10, 15) + (GetUnitLevel(GetManipulatingUnit()) * 2)))
end

--===========================================================================
function InitTrig_GoldCoin()
	gg_trg_GoldCoin = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_GoldCoin, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddCondition(gg_trg_GoldCoin, Condition(Trig_GoldCoinConditions))
	TriggerAddAction(gg_trg_GoldCoin, Trig_GoldCoinActions)
end

--===========================================================================
-- Trigger: Set Setup
--===========================================================================
function Trig_Set_SetupFunc001A()
	SetPlayerAbilityAvailableBJ(false, FourCC("A04Z"), GetEnumPlayer())
	SetPlayerAbilityAvailableBJ(false, FourCC("A02G"), GetEnumPlayer())
	SetPlayerAbilityAvailableBJ(false, FourCC("A054"), GetEnumPlayer())
	SetPlayerAbilityAvailableBJ(false, FourCC("A058"), GetEnumPlayer())
end

function Trig_Set_SetupActions()
	ForForce(GetPlayersAll(), Trig_Set_SetupFunc001A)
end

--===========================================================================
function InitTrig_Set_Setup()
	gg_trg_Set_Setup = CreateTrigger()
	TriggerAddAction(gg_trg_Set_Setup, Trig_Set_SetupActions)
end

--===========================================================================
-- Trigger: ISS Initialization
--===========================================================================
function Trig_ISS_InitializationActions()
	udg_No_Ability = FourCC("AUan")
	InitHashtableBJ()
	udg_ISS_Hashtable = bj_lastCreatedHashtable
	udg_No_Ability = 0
	-- BANDITS
	udg_ISS_Param_Tooltip = FourCC("A04Z")
	udg_ISS_Param_Buff_Array[0] = FourCC("B01I")
	udg_ISS_Param_Buff_Array[1] = FourCC("B01K")
	udg_ISS_Param_Buff_Array[2] = FourCC("B01J")
	udg_ISS_Param_Ability_Array[0] = udg_No_Ability
	udg_ISS_Param_Ability_Array[1] = FourCC("A02V")
	udg_ISS_Param_Ability_Array[2] = FourCC("A03L")
	udg_ISS_Param_Ability_Number = 2
	udg_ISS_Param_Item_Type_Array[0] = FourCC("I027")
	udg_ISS_Param_Item_Type_Array[1] = FourCC("I028")
	udg_ISS_Param_Item_Type_Array[2] = FourCC("I026")
	udg_ISS_Param_Item_Type_Number = 2
	TriggerExecute(udg_ISS_Trigger_Create_Set)
	-- SAGES
	udg_ISS_Param_Tooltip = FourCC("A02G")
	udg_ISS_Param_Buff_Array[0] = FourCC("B01L")
	udg_ISS_Param_Buff_Array[1] = FourCC("B01M")
	udg_ISS_Param_Buff_Array[2] = FourCC("B01N")
	udg_ISS_Param_Ability_Array[0] = udg_No_Ability
	udg_ISS_Param_Ability_Array[1] = FourCC("A00G")
	udg_ISS_Param_Ability_Array[2] = FourCC("A00L")
	udg_ISS_Param_Ability_Number = 2
	udg_ISS_Param_Item_Type_Array[0] = FourCC("I02M")
	udg_ISS_Param_Item_Type_Array[1] = FourCC("I02N")
	udg_ISS_Param_Item_Type_Array[2] = FourCC("I02O")
	udg_ISS_Param_Item_Type_Number = 2
	TriggerExecute(udg_ISS_Trigger_Create_Set)
	-- WARLORDS
	udg_ISS_Param_Tooltip = FourCC("A054")
	udg_ISS_Param_Buff_Array[0] = FourCC("B01H")
	udg_ISS_Param_Buff_Array[1] = FourCC("B01P")
	udg_ISS_Param_Buff_Array[2] = FourCC("B01O")
	udg_ISS_Param_Ability_Array[0] = udg_No_Ability
	udg_ISS_Param_Ability_Array[1] = FourCC("A00X")
	udg_ISS_Param_Ability_Array[2] = FourCC("A03R")
	udg_ISS_Param_Ability_Number = 2
	udg_ISS_Param_Item_Type_Array[0] = FourCC("I01E")
	udg_ISS_Param_Item_Type_Array[1] = FourCC("I02B")
	udg_ISS_Param_Item_Type_Array[2] = FourCC("I021")
	udg_ISS_Param_Item_Type_Number = 2
	TriggerExecute(udg_ISS_Trigger_Create_Set)
	-- HUNTRESS
	udg_ISS_Param_Tooltip = FourCC("A058")
	udg_ISS_Param_Buff_Array[0] = FourCC("B01Q")
	udg_ISS_Param_Buff_Array[1] = FourCC("B01R")
	udg_ISS_Param_Buff_Array[2] = FourCC("B01S")
	udg_ISS_Param_Ability_Array[0] = udg_No_Ability
	udg_ISS_Param_Ability_Array[1] = FourCC("A02V")
	udg_ISS_Param_Ability_Array[2] = FourCC("A05C")
	udg_ISS_Param_Ability_Number = 2
	udg_ISS_Param_Item_Type_Array[0] = FourCC("I01Q")
	udg_ISS_Param_Item_Type_Array[1] = FourCC("I024")
	udg_ISS_Param_Item_Type_Array[2] = FourCC("I01R")
	udg_ISS_Param_Item_Type_Number = 2
	TriggerExecute(udg_ISS_Trigger_Create_Set)
end

--===========================================================================
function InitTrig_ISS_Initialization()
	gg_trg_ISS_Initialization = CreateTrigger()
	TriggerAddAction(gg_trg_ISS_Initialization, Trig_ISS_InitializationActions)
end

--===========================================================================
-- Trigger: ISS System
--===========================================================================
--TESH.scrollpos=89
--TESH.alwaysfold=0
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  Wietlol's Item Set System 1.4 01/04/2015
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Description:
--      This system is made to create item sets.
--      You must configure the item sets that you want them to be and the system will do the rest.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  How to install:
--      1. Copy or create all variables that are used in this map into your map.
--      2. Copy all triggers from the Item Set System (ISS) category and paste it into your map.
--      3. Create and register some items and abilities.
--      4. Enjoy your Item Set System.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Feature list:
--      This system can make item sets... thats it :)
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Variable explaination:
--////////////////////////
--      Map Initialization:
--      - ISS_Trigger_Create_Set         - trigger
--          This is the function that saves item-types and abilities to an item set.
--          
--      - ISS_Hashtable                 - hashtable
--          This is the hashtable that is used to save the data of the item sets.
--          
--      - No_Ability                    - ability (integer in JASS)
--          This is a null-variable. It is used to set ability variables back to null/0
--      
--////////////////////////
--      Parameters:
--      - ISS_Param_Index               - integer
--          This is a unique code for each item set.
--          Under this integer, the data of the item set is saved.
--          
--      - ISS_Param_Ability_Array[]     - ability[] (integer array in JASS)
--          This is an array of the abilities that an item set gives to the unit.
--          
--      - ISS_Param_Ability_Number      - integer
--          This is the amount of abilities that an item set has.
--          
--      - ISS_Param_Buff_Array[]        - buff[] (integer array in JASS)
--          This is an array of the buffs for instant replacing of the buff.
--          It uses ISS_Param_Ability_Number as well for the amount.
--          
--      - ISS_Param_Item_Type_Array[]   - item-type[] (itemtype array in JASS)
--          This is an array of all the items that an item set has.
--          
--      - ISS_Param_Item_Type_Number    - integer
--          This is the amount of item-types that an item set has.
--          
--      - ISS_Param_Tooltip             - ability (integer in JASS)
--          This is the ability that makes the toolip buff for the unit.
--          
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Changelog:
--      1.4 - 01/04/2015 - Buff Configuration Version.
--          Fixed double-buff-bug by adding buff removal and buff configuration.
--          Now automatically creates index numbers.
--          Fixed a few leaks and optimized code a bit.
--          Added condition to triggers for people who want to use TriggerEvaluate() instead of TriggerExecute().
--          
--      1.3 - 03/02/2015 - Update on review of IcemanBo, Edo494 and Mythic.
--          Merged the Save_Set and Save_Ability triggers to one Create_Set trigger.
--          Function names are smaller.
--          Local variable leaks removed.
--          
--      1.2 - 28/01/2015 - Update of reworked system.
--          Now all code is inside one trigger.
--          Functions can be called using global variables.
--          
--      1.1 - First official release on the Hive.
--          
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Known bugs:
--      - None
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  This code is handling item sets on units.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--This function adds a stack of an item set.
function ISS_Add_Stack()
	local u = nil
	local unitId = 0
	local index = LoadInteger(udg_ISS_Hashtable, GetItemTypeId(GetManipulatedItem()), 0)
	local level = 0
	local abilityId = 0
	local buffId = 0
	local tooltip = 0
	--The item is not attached to an item set.
	if index == 0 then
		return false
	end
	u = GetManipulatingUnit()
	unitId = GetHandleId(u)
	level = LoadInteger(udg_ISS_Hashtable, unitId, index)
	abilityId = LoadInteger(udg_ISS_Hashtable, index, (level * 2) + 1)
	buffId = LoadInteger(udg_ISS_Hashtable, index, level * 2)
	tooltip = LoadInteger(udg_ISS_Hashtable, index, 0)
	SaveInteger(udg_ISS_Hashtable, unitId, index, level + 1)
	UnitRemoveAbility(u, buffId)
	--Increase the level of the tooltip
	if GetUnitAbilityLevel(u, tooltip) > 0 then
		SetUnitAbilityLevel(u, tooltip, level + 1)
	else
		UnitAddAbility(u, tooltip)
	end
	--Increase the level of the effect.
	if abilityId ~= 0 then
		if GetUnitAbilityLevel(u, abilityId) > 0 then
			IncUnitAbilityLevel(u, abilityId)
		else
			UnitAddAbility(u, abilityId)
		end
	end
	u = nil
	return false
end

--This function removes a stack of an item set.
function ISS_Remove_Stack()
	local u = nil
	local unitId = 0
	local index = LoadInteger(udg_ISS_Hashtable, GetItemTypeId(GetManipulatedItem()), 0)
	local level = 0
	local abilityId = 0
	local buffId = 0
	local tooltip = 0
	--The item is not attached to an item set.
	if index == 0 then
		return false
	end
	u = GetManipulatingUnit()
	unitId = GetHandleId(u)
	level = LoadInteger(udg_ISS_Hashtable, unitId, index) - 1
	abilityId = LoadInteger(udg_ISS_Hashtable, index, (level * 2) + 1)
	buffId = LoadInteger(udg_ISS_Hashtable, index, (level * 2) + 2)
	tooltip = LoadInteger(udg_ISS_Hashtable, index, 0)
	SaveInteger(udg_ISS_Hashtable, unitId, index, level)
	UnitRemoveAbility(u, buffId)
	--Decrease the level of the tooltip.
	if GetUnitAbilityLevel(u, tooltip) > 1 then
		SetUnitAbilityLevel(u, tooltip, level)
	else
		UnitRemoveAbility(u, tooltip)
	end
	--Decrease the level of the effect.
	if abilityId ~= 0 then
		if GetUnitAbilityLevel(u, abilityId) > 1 then
			DecUnitAbilityLevel(u, abilityId)
		else
			UnitRemoveAbility(u, abilityId)
		end
	end
	u = nil
	return false
end

--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  This code is the function that this system has.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--This function saves the item-types and abilities on an item set.
function ISS_Create_Set()
	--Requires:
	--  - ISS_Item_Type[]
	--  - ISS_Item_Type_Number
	--  - ISS_Ability[]
	--  - ISS_Ability_Number
	--  - ISS_Tooltip[]
	local i = 0
	local index = 0
	udg_ISS_Param_Index = udg_ISS_Param_Index + 1
	SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Index, 0, udg_ISS_Param_Tooltip)
	while true do
		if i > udg_ISS_Param_Item_Type_Number then break end
		SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Item_Type_Array[i], 0, udg_ISS_Param_Index)
		i = i + 1
	end
	i = 0
	while true do
		if i > (udg_ISS_Param_Ability_Number * 2) then break end
		SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Index, i + 1, udg_ISS_Param_Ability_Array[index])
		SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Index, i + 2, udg_ISS_Param_Buff_Array[index])
		i = i + 2
		index = index + 1
	end
	return false
end

--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  This code is the initialization of the system and it's functions.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--This is the initial function.
function InitTrig_ISS_System()
	local t1 = CreateTrigger()
	local t2 = CreateTrigger()
	local index = 0
	local p = nil
	udg_ISS_Param_Index = 0
	TriggerAddCondition(t1, Filter(ISS_Add_Stack))
	TriggerAddCondition(t2, Filter(ISS_Remove_Stack))
	while true do
		if index == bj_MAX_PLAYER_SLOTS then break end
		p = Player(index)
		TriggerRegisterPlayerUnitEvent(t1, p, EVENT_PLAYER_UNIT_PICKUP_ITEM, nil)
		TriggerRegisterPlayerUnitEvent(t2, p, EVENT_PLAYER_UNIT_DROP_ITEM, nil)
		index = index + 1
	end
	udg_ISS_Trigger_Create_Set = CreateTrigger()
	TriggerAddCondition(udg_ISS_Trigger_Create_Set, Filter(ISS_Create_Set))
	TriggerAddAction(udg_ISS_Trigger_Create_Set, ISS_Create_Set)
end

--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  End of the gg_trg_ISS_System trigger.
--
--/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////===========================================================================
-- Trigger: CodeGen Init
--===========================================================================
function Trig_CodeGen_InitActions()
	-- --------------------
	-- The below options are for saving load codes to the Warcraft III folder.
	-- You can modify the filename via the SaveLoad_Filename variable within the save trigger.
	-- --------------------
	udg_SaveLoad_SaveToDisk = true
	udg_SaveLoad_Directory = "RestoriaORPG"
	udg_SaveLoad_Filename = "ORPG"
	-- --------------------
	-- Some configurables
	-- --------------------
	udg_SaveLoad_Alphabet = "abcdefghkmnopqrstuvwxyzABCDEFGHJKLMNOPQRSTUVWXYZ0123456789"
	udg_SaveLoad_CheckName = true
	udg_SaveLoad_Security = true
	udg_SaveLoad_HyphenSpace = 4
	udg_SaveLoad_SeperationChar = "-"
	udg_SaveLoad_Lower = "|cffffcc00"
	udg_SaveLoad_Number = ""
	udg_SaveLoad_Upper = "|cffffcc00"
	-- --------------------
	-- Increase the value if you want to save bigger numbers
	-- Decrease it if you want to generate a smaller save code but only be able to save smaller values
	-- It's suggested to not increase it above 7
	-- --------------------
	udg_SaveLoad_MaxValue = 7
	-- --------------------
	-- Store all the heroes you want to be able to be saved below.
	-- --------------------
	udg_SaveLoad_Hero[0] = FourCC("H001")
	udg_SaveLoad_Hero[1] = FourCC("H004")
	udg_SaveLoad_Hero[2] = FourCC("H002")
	udg_SaveLoad_Hero[3] = FourCC("H00K")
	-- --------------------
	udg_SaveLoad_Hero[4] = FourCC("H00D")
	udg_SaveLoad_Hero[5] = FourCC("H00C")
	udg_SaveLoad_Hero[6] = FourCC("H00B")
	udg_SaveLoad_Hero[7] = FourCC("H00A")
	udg_SaveLoad_Hero[8] = FourCC("H00I")
	udg_SaveLoad_Hero[9] = FourCC("H00L")
	udg_SaveLoad_Hero[10] = FourCC("H00G")
	udg_SaveLoad_Hero[11] = FourCC("H00E")
	udg_SaveLoad_Hero[12] = FourCC("H00H")
	udg_SaveLoad_Hero[13] = FourCC("H00F")
	udg_SaveLoad_Hero[14] = FourCC("H00J")
	-- --------------------
	udg_SaveLoad_HeroCount = 14
	-- --------------------
	udg_SaveLoad_Abilities[0] = FourCC("A00V")
	udg_SaveLoad_Abilities[1] = FourCC("A012")
	udg_SaveLoad_Abilities[2] = FourCC("A013")
	udg_SaveLoad_Abilities[3] = FourCC("A00T")
	udg_SaveLoad_Abilities[4] = FourCC("A01R")
	udg_SaveLoad_Abilities[5] = FourCC("A017")
	udg_SaveLoad_AbilityCount = 5
	-- --------------------
	udg_SaveLoad_Item[0] = GetItemTypeId(nil)
	udg_SaveLoad_Item[1] = FourCC("I00B")
	udg_SaveLoad_Item[2] = FourCC("I007")
	udg_SaveLoad_Item[3] = FourCC("I00J")
	udg_SaveLoad_Item[4] = FourCC("I01L")
	udg_SaveLoad_Item[5] = FourCC("I02H")
	udg_SaveLoad_Item[6] = FourCC("I008")
	udg_SaveLoad_Item[7] = FourCC("I015")
	udg_SaveLoad_Item[8] = FourCC("I00K")
	udg_SaveLoad_Item[9] = FourCC("I027")
	udg_SaveLoad_Item[10] = FourCC("I02M")
	udg_SaveLoad_Item[11] = FourCC("I02N")
	udg_SaveLoad_Item[12] = FourCC("I01E")
	udg_SaveLoad_Item[13] = FourCC("I02B")
	udg_SaveLoad_Item[14] = FourCC("I02C")
	udg_SaveLoad_Item[15] = FourCC("I01P")
	udg_SaveLoad_Item[16] = FourCC("I02G")
	udg_SaveLoad_Item[17] = FourCC("I02I")
	udg_SaveLoad_Item[18] = FourCC("I000")
	udg_SaveLoad_Item[19] = FourCC("I00G")
	udg_SaveLoad_Item[20] = FourCC("I00H")
	udg_SaveLoad_Item[21] = FourCC("I006")
	udg_SaveLoad_Item[22] = FourCC("I009")
	udg_SaveLoad_Item[23] = FourCC("I00I")
	udg_SaveLoad_Item[24] = FourCC("I028")
	udg_SaveLoad_Item[25] = FourCC("I01Q")
	udg_SaveLoad_Item[26] = FourCC("I024")
	udg_SaveLoad_Item[27] = FourCC("I01R")
	udg_SaveLoad_Item[28] = FourCC("I021")
	udg_SaveLoad_Item[29] = FourCC("I01O")
	udg_SaveLoad_Item[30] = FourCC("I02A")
	udg_SaveLoad_Item[31] = FourCC("I012")
	udg_SaveLoad_Item[32] = FourCC("I00L")
	udg_SaveLoad_Item[33] = FourCC("I00D")
	udg_SaveLoad_Item[34] = FourCC("I00F")
	udg_SaveLoad_Item[35] = FourCC("I02U")
	udg_SaveLoad_Item[36] = FourCC("I00A")
	udg_SaveLoad_Item[37] = FourCC("I00C")
	udg_SaveLoad_Item[38] = FourCC("I013")
	udg_SaveLoad_Item[39] = FourCC("I026")
	udg_SaveLoad_Item[40] = FourCC("I014")
	udg_SaveLoad_Item[41] = FourCC("I02O")
	udg_SaveLoad_Item[42] = FourCC("I02P")
	udg_SaveLoad_Item[43] = FourCC("I00U")
	udg_SaveLoad_Item[44] = FourCC("I00W")
	udg_SaveLoad_Item[45] = FourCC("I001")
	udg_SaveLoad_Item[46] = FourCC("I00X")
	udg_SaveLoad_Item[47] = FourCC("I00Y")
	udg_SaveLoad_Item[48] = FourCC("I00S")
	udg_SaveLoad_Item[49] = FourCC("I00Z")
	udg_SaveLoad_Item[50] = FourCC("I004")
	udg_SaveLoad_Item[51] = FourCC("I00V")
	udg_SaveLoad_Item[52] = FourCC("I002")
	udg_SaveLoad_Item[53] = FourCC("I003")
	udg_SaveLoad_Item[54] = FourCC("I01N")
	udg_SaveLoad_Item[55] = FourCC("I02R")
	udg_SaveLoad_Item[56] = FourCC("I02V")
	udg_SaveLoad_Item[57] = FourCC("I02T")
	udg_SaveLoad_Item[58] = FourCC("I02E")
	udg_SaveLoad_Item[59] = FourCC("I020")
	udg_SaveLoad_Item[60] = FourCC("I01S")
	udg_SaveLoad_Item[61] = FourCC("I01T")
	udg_SaveLoad_Item[62] = FourCC("I025")
	udg_SaveLoad_Item[63] = FourCC("I01M")
	udg_SaveLoad_Item[64] = FourCC("I02F")
	udg_SaveLoad_Item[65] = FourCC("I01F")
	udg_SaveLoad_Item[66] = FourCC("I01I")
	udg_SaveLoad_Item[67] = FourCC("I01Y")
	udg_SaveLoad_Item[68] = FourCC("I01W")
	udg_SaveLoad_Item[69] = FourCC("I01G")
	udg_SaveLoad_Item[70] = FourCC("I01J")
	udg_SaveLoad_Item[71] = FourCC("I01X")
	udg_SaveLoad_Item[72] = FourCC("I023")
	udg_SaveLoad_Item[73] = FourCC("I01K")
	udg_SaveLoad_Item[74] = FourCC("I016")
	udg_SaveLoad_Item[75] = FourCC("I01H")
	udg_SaveLoad_Item[76] = FourCC("I01V")
	udg_SaveLoad_Item[77] = FourCC("I01U")
	udg_SaveLoad_Item[78] = FourCC("I02Q")
	udg_SaveLoad_Item[79] = FourCC("I02W")
	udg_SaveLoad_Item[80] = FourCC("I02X")
	udg_SaveLoad_Item[81] = FourCC("I022")
	udg_SaveLoad_Item[82] = FourCC("I01A")
	udg_SaveLoad_Item[83] = FourCC("I02S")
	udg_SaveLoad_ItemCount = 83
	-- --------------------
	udg_SaveLoad_SpotHero[1] = gg_rct_LoadingAreaRed
	udg_SaveLoad_SpotPet[1] = gg_rct_LoadingAreaRedPet
	udg_SaveLoad_SpotHero[2] = gg_rct_LoadingAreaRed_Copy
	udg_SaveLoad_SpotPet[2] = gg_rct_LoadingAreaRedPet_Copy
	udg_SaveLoad_SpotHero[3] = gg_rct_LoadingAreaRed_Copy_2
	udg_SaveLoad_SpotPet[3] = gg_rct_LoadingAreaRedPet_Copy_2
	udg_SaveLoad_SpotHero[4] = gg_rct_LoadingAreaRed_Copy_3
	udg_SaveLoad_SpotPet[4] = gg_rct_LoadingAreaRedPet_Copy_3
	udg_SaveLoad_SpotHero[5] = gg_rct_LoadingAreaRed_Copy_4
	udg_SaveLoad_SpotPet[5] = gg_rct_LoadingAreaRedPet_Copy_4
	udg_SaveLoad_SpotHero[6] = gg_rct_LoadingAreaRed_Copy_5
	udg_SaveLoad_SpotPet[6] = gg_rct_LoadingAreaRedPet_Copy_5
	udg_SaveLoad_SpotHero[7] = gg_rct_LoadingAreaRed_Copy_6
	udg_SaveLoad_SpotPet[7] = gg_rct_LoadingAreaRedPet_Copy_6
	-- --------------------
	udg_SaveLoad_Full = udg_SaveLoad_Alphabet
	udg_SaveLoad_Error = ""
	udg_SaveLoad_Base = StringLength(udg_SaveLoad_Alphabet)
	udg_SaveLoad_Char[0] = ""
	udg_Load[0] = 0
	udg_LoadCount = 0
	CodeGen_Init()
end

--===========================================================================
function InitTrig_CodeGen_Init()
	gg_trg_CodeGen_Init = CreateTrigger()
	TriggerAddAction(gg_trg_CodeGen_Init, Trig_CodeGen_InitActions)
end

--===========================================================================
-- Trigger: CodeGen Save
--===========================================================================
function Trig_CodeGen_SaveActions()
	-- --------------------
	-- Save players hero.
	-- --------------------
	udg_SaveCount = 0
	udg_Hero = udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())]
	udg_TempPet = udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]
	udg_Save[udg_SaveCount] = CodeGen_ConvertUnit(GetUnitTypeId(udg_Hero))
	-- --------------------
	-- Save heroes level.
	-- --------------------
	udg_SaveCount = udg_SaveCount + 1
	udg_Save[udg_SaveCount] = GetHeroLevel(udg_Hero)
	-- --------------------
	-- Save players gold.
	-- --------------------
	udg_SaveCount = udg_SaveCount + 1
	udg_Save[udg_SaveCount] = GetPlayerState(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD)
	-- --------------------
	-- Save heroes items.
	-- --------------------
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_SaveCount = udg_SaveCount + 1
		udg_Item = UnitItemInSlotBJ(udg_Hero, GetForLoopIndexA())
		udg_Save[udg_SaveCount] = CodeGen_ConvertItem(GetItemTypeId(udg_Item))
		-- BOUND
		udg_IB_Item = udg_Item
		udg_IB_Key = GetHandleId(udg_IB_Item)
		udg_IB_IsOwned = true
		udg_IB_PlayerOwned = GetTriggerPlayer()
		SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
		SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	-- --------------------
	-- Save backpack items.
	-- --------------------
	s__Bag_setCurrentBag(udg_TempPet, 0)
	udg_i = s__Bag_getCurrentBag(udg_TempPet)
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = 2
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		-- Loop for Bags
		udg_Bag = GetForLoopIndexA()
		bj_forLoopBIndex = 0
		bj_forLoopBIndexEnd = 6
		while true do
			if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
			-- Loop for Items in Bag
			udg_SaveCount = udg_SaveCount + 1
			udg_Slot = GetForLoopIndexB()
			udg_Item = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(udg_TempPet)]]], udg_Bag)]], udg_Slot)
			udg_Save[udg_SaveCount] = CodeGen_ConvertItem(GetItemTypeId(udg_Item))
			-- BOUND
			udg_IB_Item = udg_Item
			udg_IB_Key = GetHandleId(udg_IB_Item)
			udg_IB_IsOwned = true
			udg_IB_PlayerOwned = GetOwningPlayer(GetTriggerUnit())
			SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
			SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
			bj_forLoopBIndex = bj_forLoopBIndex + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	-- --------------------
	-- Set the filename for where the loadcode will be stored.
	-- --------------------
	udg_SaveLoad_Filename = GetPlayerName(GetTriggerPlayer()) .. (" " .. (" " .. ((GetUnitName(udg_Hero) .. (" (" .. (I2S(GetUnitLevel(udg_Hero)) .. ")"))) .. ".txt")))
	-- --------------------
	-- Show Code
	-- --------------------
	udg_Code = CodeGen_Compile()
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 60.00, udg_Code)
end

--===========================================================================
function InitTrig_CodeGen_Save()
	gg_trg_CodeGen_Save = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(0), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(1), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(2), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(3), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(4), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(5), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(6), "-save", true)
	TriggerAddAction(gg_trg_CodeGen_Save, Trig_CodeGen_SaveActions)
end

--===========================================================================
-- Trigger: CodeGen Load
--===========================================================================
function Trig_CodeGen_LoadConditions()
	return StringCase(SubStringBJ(GetEventPlayerChatString(), 1, 6), false) == "-load "
end

function Trig_CodeGen_LoadFunc010002()
	RemoveUnit(GetEnumUnit())
end

function Trig_CodeGen_LoadFunc011A()
	udg_IB_Item = GetEnumItem()
	udg_IB_Key = GetHandleId(udg_IB_Item)
	if HaveSavedBoolean(udg_IB_Hashtable, udg_IB_Key, 0) then
		udg_IB_PlayerOwned = LoadPlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1)
		if GetTriggerPlayer() == udg_IB_PlayerOwned then
			RemoveItem(GetEnumItem())
		end
	end
end

function Trig_CodeGen_LoadActions()
	-- --------------------
	-- Check if load is valid
	-- --------------------
	udg_Code = SubStringBJ(GetEventPlayerChatString(), 7, 999)
	CodeGen_Load(udg_Code)
	if udg_SaveLoad_Valid == false then
		DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 10.00, udg_SaveLoad_Error)
		return
	end
	-- --------------------
	udg_LoadCount = 0
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil), Trig_CodeGen_LoadFunc010002)
	EnumItemsInRectBJ(GetPlayableMapRect(), Trig_CodeGen_LoadFunc011A)
	-- --------------------
	-- We being with loading the hero first (because that's what we saved first).
	-- --------------------
	CreateNUnitsAtLoc(1, udg_SaveLoad_Hero[udg_Load[udg_LoadCount]], GetTriggerPlayer(), GetRectCenter(udg_SaveLoad_SpotHero[GetConvertedPlayerId(GetTriggerPlayer())]), bj_UNIT_FACING)
	udg_Hero = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetTriggerPlayer())
	udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())] = GetLastCreatedUnit()
	PanCameraToTimedLocForPlayer(GetTriggerPlayer(), GetUnitLoc(GetLastCreatedUnit()), 0.10)
	-- --------------------
	-- Load heroes level
	-- --------------------
	udg_LoadCount = udg_LoadCount + 1
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_Load[udg_LoadCount] - 1
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		SetHeroLevelBJ(udg_Hero, GetHeroLevel(udg_Hero) + 1, false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	-- Create pet
	CreateNUnitsAtLoc(1, FourCC("U002"), GetTriggerPlayer(), GetRectCenter(udg_SaveLoad_SpotPet[GetConvertedPlayerId(GetTriggerPlayer())]), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), GetHeroLevel(udg_Hero) + 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())] = GetLastCreatedUnit()
	udg_TempPet = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer()) - 1] = 1
	-- --------------------
	-- Load players gold
	-- --------------------
	udg_LoadCount = udg_LoadCount + 1
	SetPlayerStateBJ(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD, udg_Load[udg_LoadCount])
	-- --------------------
	-- Hero items
	-- --------------------
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 6
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_LoadCount = udg_LoadCount + 1
		CreateItemLoc(udg_SaveLoad_Item[udg_Load[udg_LoadCount]], GetRectCenter(udg_SaveLoad_SpotHero[GetConvertedPlayerId(GetTriggerPlayer())]))
		-- BOUND
		udg_IB_Item = GetLastCreatedItem()
		udg_IB_Key = GetHandleId(udg_IB_Item)
		udg_IB_IsOwned = true
		udg_IB_PlayerOwned = GetTriggerPlayer()
		SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
		SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	-- --------------------
	-- Load backpack
	-- --------------------
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 3
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		-- Loop for Bags
		udg_Bag = GetForLoopIndexA()
		bj_forLoopBIndex = 1
		bj_forLoopBIndexEnd = 7
		while true do
			if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
			udg_LoadCount = udg_LoadCount + 1
			CreateItemLoc(udg_SaveLoad_Item[udg_Load[udg_LoadCount]], GetRectCenter(udg_SaveLoad_SpotPet[GetConvertedPlayerId(GetTriggerPlayer())]))
			-- BOUND
			udg_IB_Item = GetLastCreatedItem()
			udg_IB_Key = GetHandleId(udg_IB_Item)
			udg_IB_IsOwned = true
			udg_IB_PlayerOwned = GetTriggerPlayer()
			SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
			SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
			bj_forLoopBIndex = bj_forLoopBIndex + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_CodeGen_Load()
	gg_trg_CodeGen_Load = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(0), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(1), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(2), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(3), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(4), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(5), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(6), "-load ", false)
	TriggerAddCondition(gg_trg_CodeGen_Load, Condition(Trig_CodeGen_LoadConditions))
	TriggerAddAction(gg_trg_CodeGen_Load, Trig_CodeGen_LoadActions)
end

--===========================================================================
-- Trigger: Exp Init
--===========================================================================
function Trig_Exp_InitActions()
	-- The rate of experience gain can depend on the number of players in the game
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if (GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetPlayerController(ConvertedPlayer(GetForLoopIndexA())) == MAP_CONTROL_USER) then
			udg_PlayerNumber = udg_PlayerNumber + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	udg_ExpGain = 0.93 + (0.07 * I2R(udg_PlayerNumber))
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "TRIGSTR_4729")
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "|cffffcc00Experience Rate - " .. (R2S(udg_ExpGain * 100.00) .. "%"))
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "TRIGSTR_4730")
end

--===========================================================================
function InitTrig_Exp_Init()
	gg_trg_Exp_Init = CreateTrigger()
	TriggerAddAction(gg_trg_Exp_Init, Trig_Exp_InitActions)
end

--===========================================================================
-- Trigger: Exp onDie Lisener
--===========================================================================
function Trig_Exp_onDie_LisenerConditions()
	return (((((((((((((((IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == false) and (GetOwningPlayer(GetDyingUnit()) == Player(PLAYER_NEUTRAL_AGGRESSIVE))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n00X"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n011"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n012"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n013"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n014"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n015"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("e002"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h024"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h027"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h028"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h026"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h025"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("uplg"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n00L"))
end

function Trig_Exp_onDie_LisenerFunc021002003()
	return (IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true) and ((IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and ((IsUnitAliveBJ(GetFilterUnit()) == true) and (IsUnitIllusionBJ(GetFilterUnit()) == false)))
end

function Trig_Exp_onDie_LisenerFunc027A()
	if GetUnitLevel(udg_TempUnit1) == GetUnitLevel(GetEnumUnit()) then
		udg_ExpPointR = udg_ExpPointR * 1.00
	else
		if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 1)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 1)) then
			udg_ExpPointR = udg_ExpPointR * 0.95
		else
			if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 2)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 2)) then
				udg_ExpPointR = udg_ExpPointR * 0.90
			else
				if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 3)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 3)) then
					udg_ExpPointR = udg_ExpPointR * 0.85
				else
					if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 4)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 4)) then
						udg_ExpPointR = udg_ExpPointR * 0.80
					else
						if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 5)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 5)) then
							udg_ExpPointR = udg_ExpPointR * 0.75
						else
							udg_ExpPointR = 0.00
						end
					end
				end
			end
		end
	end
	udg_TempInt = GetConvertedPlayerId(GetOwningPlayer(GetEnumUnit()))
	if GetUnitTypeId(GetEnumUnit()) ~= FourCC("U002") then
		udg_ExpGainINT2 = R2I(udg_ExpPointR)
		AdjustPlayerStateBJ(R2I(udg_Bounty), ConvertedPlayer(udg_TempInt), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_ExpGainINT2, GetEnumUnit(), true)
		if GetOwningPlayer(GetEnumUnit()) == GetLocalPlayer() then
			CreateTextTagLocBJ("|cFFFFC850+" .. (I2S(R2I(udg_Bounty)) .. " Gold"), udg_TempPoint[2], 0, 7.00, 100.00, 100.00, 100.00, 0)
			SetTextTagVelocityBJ(GetLastCreatedTextTag(), 80.00, 90)
			SetTextTagPermanent(GetLastCreatedTextTag(), false)
			SetTextTagLifespan(GetLastCreatedTextTag(), 3.00)
			SetTextTagFadepoint(GetLastCreatedTextTag(), 2.50)
			CreateTextTagLocBJ("|cFF660C6A+" .. (I2S(udg_ExpGainINT2) .. " Exp"), udg_TempPoint[2], 50.00, 8.00, 100.00, 100.00, 100.00, 0)
			SetTextTagVelocityBJ(GetLastCreatedTextTag(), 80.00, 90)
			SetTextTagPermanent(GetLastCreatedTextTag(), false)
			SetTextTagLifespan(GetLastCreatedTextTag(), 3.00)
			SetTextTagFadepoint(GetLastCreatedTextTag(), 2.50)
		end
	end
end

function Trig_Exp_onDie_LisenerActions()
	udg_TempUnit1 = GetDyingUnit()
	udg_TempPoint[2] = GetUnitLoc(udg_TempUnit1)
	-- Setting the gold gained by the kill.
	if (GetUnitLevel(udg_TempUnit1) > 0) and (GetUnitLevel(udg_TempUnit1) <= 10) then
		udg_Bounty = GetRandomReal(1.00, 2.00) + (I2R(GetUnitLevel(udg_TempUnit1)) / 2.00)
	else
		if (GetUnitLevel(udg_TempUnit1) > 10) and (GetUnitLevel(udg_TempUnit1) <= 20) then
			udg_Bounty = GetRandomReal(4.00, 5.00) + (I2R(GetUnitLevel(udg_TempUnit1)) / 1.80)
		else
			if (GetUnitLevel(udg_TempUnit1) > 20) and (GetUnitLevel(udg_TempUnit1) <= 30) then
				udg_Bounty = GetRandomReal(7.00, 9.00) + (I2R(GetUnitLevel(udg_TempUnit1)) / 1.60)
			else
				if (GetUnitLevel(udg_TempUnit1) > 30) and (GetUnitLevel(udg_TempUnit1) <= 40) then
					udg_Bounty = GetRandomReal(12.00, 15.00) + (I2R(GetUnitLevel(udg_TempUnit1)) / 1.40)
				else
					udg_Bounty = 0.00
					-- Aaaaand until you want
				end
			end
		end
	end
	udg_BountyExpGroup = YDWEGetUnitsInRangeOfLocMatchingNull(900.00, udg_TempPoint[2], Condition(Trig_Exp_onDie_LisenerFunc021002003))
	-- Setting the exp gained by the kill.
	udg_ExpPoint = GetRandomInt(R2I(GetUnitLevel(udg_TempUnit1) / 2), GetUnitLevel(udg_TempUnit1)) + ((R2I((R2I(GetUnitStateSwap(UNIT_STATE_MAX_LIFE, udg_TempUnit1)) + R2I(GetUnitStateSwap(UNIT_STATE_MAX_MANA, udg_TempUnit1))) / 15)) + (GetUnitLevel(udg_TempUnit1) * 2))
	udg_ExpPointR = I2R(udg_ExpPoint) * udg_ExpGain
	udg_ExpGainINT1 = R2I(udg_ExpPointR)
	-- Checks the level difference. If it's too big the hero don't get any exp points.
	ForGroupBJ(udg_BountyExpGroup, Trig_Exp_onDie_LisenerFunc027A)
	DestroyGroup(udg_BountyExpGroup)
	RemoveLocation(udg_TempPoint[2])
end

--===========================================================================
function InitTrig_Exp_onDie_Lisener()
	gg_trg_Exp_onDie_Lisener = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Exp_onDie_Lisener, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Exp_onDie_Lisener, Condition(Trig_Exp_onDie_LisenerConditions))
	TriggerAddAction(gg_trg_Exp_onDie_Lisener, Trig_Exp_onDie_LisenerActions)
end

--===========================================================================
-- Trigger: Bound Setup
--
-- Default melee game initialization for all players
--===========================================================================
function Trig_Bound_SetupActions()
	-- IB_FloatingTextLifeTime sets the duration of the Floating Text
	-- IB_FloatingTextLifeTimeFade sets the fading duration of the Floating Text, it is suggested this value should be half the IB_FloatingTextLifeTime value
	-- IB_FloatingTextSpeed sets the speed of the Floating Text
	-- IB_WarningMessage sets the message that would appear for the Floating Text, you should leave a space at end of the message
	-- ----------
	-- DATA CONFIGURABLES
	udg_IB_FloatingTextLifeTime = 3.00
	udg_IB_FloatingTextLifeTimeFade = 1.50
	udg_IB_FloatingTextSpeed = 32.00
	-- END OF DATA CONFIGURABLES
	-- ----------
	-- MISC CONFIGURABLES
	udg_MessageColor = "|cffffcc00"
	udg_IB_WarningMessage = "This item *bound* to: "
	-- END OF MISC CONFIGURABLES
	-- ----------
	udg_IB_Hashtable = InitHashtable()
	udg_PlayerColor[1] = "|CFFFF0303"
	udg_PlayerColor[2] = "|CFF0042FF"
	udg_PlayerColor[3] = "|CFF1CB619"
	udg_PlayerColor[4] = "|CFF540081"
	udg_PlayerColor[5] = "|CFFFFFF01"
	udg_PlayerColor[6] = "|CFFFE8A0E"
	udg_PlayerColor[7] = "|CFF20C000"
	udg_PlayerColor[8] = "|CFFE55BB0"
	udg_PlayerColor[9] = "|CFF959697"
	udg_PlayerColor[10] = "|CFF7EBFF1"
	udg_PlayerColor[11] = "|CFF106246"
	udg_PlayerColor[12] = "|CFF4E2A04"
end

--===========================================================================
function InitTrig_Bound_Setup()
	gg_trg_Bound_Setup = CreateTrigger()
	TriggerAddAction(gg_trg_Bound_Setup, Trig_Bound_SetupActions)
end

--===========================================================================
-- Trigger: Bound onPickup
--===========================================================================
function Trig_Bound_onPickupActions()
	udg_IB_Item = GetManipulatedItem()
	udg_IB_Key = GetHandleId(udg_IB_Item)
	if HaveSavedBoolean(udg_IB_Hashtable, udg_IB_Key, 0) then
		udg_IB_PlayerOwned = LoadPlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1)
		if GetTriggerPlayer() == udg_IB_PlayerOwned then
		else
			udg_TempPlayerGroup = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
			UnitRemoveItemSwapped(udg_IB_Item, GetTriggerUnit())
			CreateTextTagUnitBJ((udg_MessageColor .. udg_IB_WarningMessage) .. (udg_PlayerColor[GetConvertedPlayerId(udg_IB_PlayerOwned)] .. (GetPlayerName(udg_IB_PlayerOwned) .. "|r")), GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
			udg_TempFloatingText = GetLastCreatedTextTag()
			SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
			SetTextTagPermanent(udg_TempFloatingText, false)
			SetTextTagLifespan(udg_TempFloatingText, udg_IB_FloatingTextLifeTime)
			SetTextTagFadepoint(udg_TempFloatingText, udg_IB_FloatingTextLifeTimeFade)
			DestroyForce(udg_TempPlayerGroup)
		end
	end
end

--===========================================================================
function InitTrig_Bound_onPickup()
	gg_trg_Bound_onPickup = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bound_onPickup, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddAction(gg_trg_Bound_onPickup, Trig_Bound_onPickupActions)
end

--===========================================================================
-- Trigger: Bound onShopBuy
--===========================================================================
function Trig_Bound_onShopBuyActions()
	udg_IB_Item = GetSoldItem()
	udg_IB_Key = GetHandleId(udg_IB_Item)
	udg_IB_IsOwned = true
	udg_IB_PlayerOwned = GetOwningPlayer(GetBuyingUnit())
	SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
	SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
end

--===========================================================================
function InitTrig_Bound_onShopBuy()
	gg_trg_Bound_onShopBuy = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bound_onShopBuy, EVENT_PLAYER_UNIT_SELL_ITEM)
	TriggerAddAction(gg_trg_Bound_onShopBuy, Trig_Bound_onShopBuyActions)
end

--===========================================================================
-- Trigger: Item Lvl
--===========================================================================
function Trig_Item_LvlActions()
	udg_ItemLevel = R2I(GetItemLifeBJ(GetManipulatedItem()))
	if GetHeroLevel(GetTriggerUnit()) >= udg_ItemLevel then
	else
		udg_TempPlayerGroup = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
		UnitRemoveItemSwapped(GetManipulatedItem(), GetTriggerUnit())
		CreateTextTagUnitBJ((udg_MessageColor .. "Required Level: ") .. ("|cFFD70000" .. I2S(udg_ItemLevel)), GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
		udg_TempFloatingText = GetLastCreatedTextTag()
		SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
		SetTextTagPermanent(udg_TempFloatingText, false)
		SetTextTagLifespan(udg_TempFloatingText, udg_IB_FloatingTextLifeTime)
		SetTextTagFadepoint(udg_TempFloatingText, udg_IB_FloatingTextLifeTimeFade)
		DestroyForce(udg_TempPlayerGroup)
	end
end

--===========================================================================
function InitTrig_Item_Lvl()
	gg_trg_Item_Lvl = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Item_Lvl, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddAction(gg_trg_Item_Lvl, Trig_Item_LvlActions)
end

--===========================================================================
-- Trigger: Items Classes
--
-- 0 уровень предмета, постоянные - шлем
--  1 уровень предмета, постоянные - броня
--  2 уровень предмета, постоянные - сапоги
--  0 уровень предмета, имеющие заряды - плащ/крылья
--  1 уровень предмета, имеющие заряды - одноручное оружие (правая рука)
--  2 уровень предмета, имеющие заряды - щит (левая рука)
--  3 уровень предмета, имеющие заряды - двуручное оружие
--  0 уровень предмета, усиливающие - перчатки
--  1 уровень предмета, усиливающие - кольцо
--  2 уровень предмета, усиливающие - амулет
--  3 уровень предмета, усиливающие - пояс
--===========================================================================
function Trig_Items_ClassesConditions()
	return GetManipulatingUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetManipulatingUnit()))]
end

function Trig_Items_ClassesActions()
	udg_Items_Integer_1 = 0
	udg_Items_Integer_2 = 0
	udg_Items_Integer_3 = 0
	udg_Items_Variable_1 = 1
	udg_Items_Variable_2 = 1
	udg_Items_Variable_3 = 1
	if (GetItemLevel(GetManipulatedItem()) == 0) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_PERMANENT) then
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 6
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 0) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_PERMANENT) then
				udg_Items_Integer_1 = udg_Items_Integer_1 + 1
			end
			udg_Items_Variable_1 = udg_Items_Variable_1 + 1
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		if udg_Items_Integer_1 >= 2 then
			UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
			DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2774")
		end
	else
		if (GetItemLevel(GetManipulatedItem()) == 1) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_PERMANENT) then
			bj_forLoopAIndex = 1
			bj_forLoopAIndexEnd = 6
			while true do
				if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
				if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_PERMANENT) then
					udg_Items_Integer_1 = udg_Items_Integer_1 + 1
				end
				udg_Items_Variable_1 = udg_Items_Variable_1 + 1
				bj_forLoopAIndex = bj_forLoopAIndex + 1
			end
			if udg_Items_Integer_1 >= 2 then
				UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
				DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2773")
			end
		else
			if (GetItemLevel(GetManipulatedItem()) == 2) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_PERMANENT) then
				bj_forLoopAIndex = 1
				bj_forLoopAIndexEnd = 6
				while true do
					if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
					if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_PERMANENT) then
						udg_Items_Integer_1 = udg_Items_Integer_1 + 1
					end
					udg_Items_Variable_1 = udg_Items_Variable_1 + 1
					bj_forLoopAIndex = bj_forLoopAIndex + 1
				end
				if udg_Items_Integer_1 >= 2 then
					UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
					DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2772")
				end
			else
				if (GetItemLevel(GetManipulatedItem()) == 1) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED) then
					bj_forLoopAIndex = 1
					bj_forLoopAIndexEnd = 6
					while true do
						if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
						if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED) then
							udg_Items_Integer_1 = udg_Items_Integer_1 + 1
						end
						udg_Items_Variable_1 = udg_Items_Variable_1 + 1
						if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == 3) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == ITEM_TYPE_CHARGED) then
							udg_Items_Integer_2 = udg_Items_Integer_2 + 1
						end
						udg_Items_Variable_2 = udg_Items_Variable_2 + 1
						if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == ITEM_TYPE_CHARGED) then
							udg_Items_Integer_3 = udg_Items_Integer_3 + 1
						end
						udg_Items_Variable_3 = udg_Items_Variable_3 + 1
						bj_forLoopAIndex = bj_forLoopAIndex + 1
					end
					if udg_Items_Integer_1 >= 3 then
						UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
						DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2771")
					else
						if udg_Items_Integer_2 >= 1 then
							UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
							DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2770")
						else
							if (udg_Items_Integer_1 >= 2) and (udg_Items_Integer_3 >= 1) then
								UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
								DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2769")
							end
						end
					end
				else
					if (GetItemLevel(GetManipulatedItem()) == 3) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED) then
						bj_forLoopAIndex = 1
						bj_forLoopAIndexEnd = 6
						while true do
							if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
							if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 3) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED) then
								udg_Items_Integer_1 = udg_Items_Integer_1 + 1
							end
							udg_Items_Variable_1 = udg_Items_Variable_1 + 1
							if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == ITEM_TYPE_CHARGED) then
								udg_Items_Integer_2 = udg_Items_Integer_2 + 1
							end
							udg_Items_Variable_2 = udg_Items_Variable_2 + 1
							if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == ITEM_TYPE_CHARGED) then
								udg_Items_Integer_3 = udg_Items_Integer_3 + 1
							end
							udg_Items_Variable_3 = udg_Items_Variable_3 + 1
							bj_forLoopAIndex = bj_forLoopAIndex + 1
						end
						if udg_Items_Integer_1 >= 2 then
							UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
							DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2768")
						else
							if udg_Items_Integer_2 >= 1 then
								UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
								DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2767")
							else
								if udg_Items_Integer_3 >= 1 then
									UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
									DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2766")
								end
							end
						end
					else
						if (GetItemLevel(GetManipulatedItem()) == 2) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED) then
							bj_forLoopAIndex = 1
							bj_forLoopAIndexEnd = 6
							while true do
								if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
								if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED) then
									udg_Items_Integer_1 = udg_Items_Integer_1 + 1
								end
								udg_Items_Variable_1 = udg_Items_Variable_1 + 1
								if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == ITEM_TYPE_CHARGED) then
									udg_Items_Integer_2 = udg_Items_Integer_2 + 1
								end
								udg_Items_Variable_2 = udg_Items_Variable_2 + 1
								if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == 3) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == ITEM_TYPE_CHARGED) then
									udg_Items_Integer_3 = udg_Items_Integer_3 + 1
								end
								udg_Items_Variable_3 = udg_Items_Variable_3 + 1
								bj_forLoopAIndex = bj_forLoopAIndex + 1
							end
							if udg_Items_Integer_1 >= 2 then
								UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
								DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2765")
							else
								if udg_Items_Integer_2 >= 2 then
									UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
									DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2764")
								else
									if udg_Items_Integer_3 >= 1 then
										UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
										DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2763")
									end
								end
							end
						else
							if (GetItemLevel(GetManipulatedItem()) == 0) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP) then
								bj_forLoopAIndex = 1
								bj_forLoopAIndexEnd = 6
								while true do
									if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
									if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 0) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP) then
										udg_Items_Integer_1 = udg_Items_Integer_1 + 1
									end
									udg_Items_Variable_1 = udg_Items_Variable_1 + 1
									bj_forLoopAIndex = bj_forLoopAIndex + 1
								end
								if udg_Items_Integer_1 >= 2 then
									UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
									DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2762")
								end
							else
								if (GetItemLevel(GetManipulatedItem()) == 1) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP) then
									bj_forLoopAIndex = 1
									bj_forLoopAIndexEnd = 6
									while true do
										if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
										if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP) then
											udg_Items_Integer_1 = udg_Items_Integer_1 + 1
										end
										udg_Items_Variable_1 = udg_Items_Variable_1 + 1
										bj_forLoopAIndex = bj_forLoopAIndex + 1
									end
									if udg_Items_Integer_1 >= 3 then
										UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
										DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2761")
									end
								else
									if (GetItemLevel(GetManipulatedItem()) == 2) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP) then
										bj_forLoopAIndex = 1
										bj_forLoopAIndexEnd = 6
										while true do
											if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
											if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP) then
												udg_Items_Integer_1 = udg_Items_Integer_1 + 1
											end
											udg_Items_Variable_1 = udg_Items_Variable_1 + 1
											bj_forLoopAIndex = bj_forLoopAIndex + 1
										end
										if udg_Items_Integer_1 >= 2 then
											UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
											DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2760")
										end
									else
										if (GetItemLevel(GetManipulatedItem()) == 3) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP) then
											bj_forLoopAIndex = 1
											bj_forLoopAIndexEnd = 6
											while true do
												if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
												if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 3) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP) then
													udg_Items_Integer_1 = udg_Items_Integer_1 + 1
												end
												udg_Items_Variable_1 = udg_Items_Variable_1 + 1
												bj_forLoopAIndex = bj_forLoopAIndex + 1
											end
											if udg_Items_Integer_1 >= 2 then
												UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
												DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2759")
											end
										else
											if (GetItemLevel(GetManipulatedItem()) == 0) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED) then
												bj_forLoopAIndex = 1
												bj_forLoopAIndexEnd = 6
												while true do
													if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
													if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 0) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED) then
														udg_Items_Integer_1 = udg_Items_Integer_1 + 1
													end
													udg_Items_Variable_1 = udg_Items_Variable_1 + 1
													bj_forLoopAIndex = bj_forLoopAIndex + 1
												end
												if udg_Items_Integer_1 >= 2 then
													UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
													DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2758")
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_Items_Classes()
	gg_trg_Items_Classes = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Items_Classes, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddCondition(gg_trg_Items_Classes, Condition(Trig_Items_ClassesConditions))
	TriggerAddAction(gg_trg_Items_Classes, Trig_Items_ClassesActions)
end

--===========================================================================
-- Trigger: Items Hero Classes
--===========================================================================
function Trig_Items_Hero_ClassesActions()
	udg_ItemHeroClassCount = 1
	-- -------------------------
	-- Новичок
	udg_ItemHero[1] = FourCC("H00G")
	udg_ItemHeroName[1] = "Druid"
	udg_ItemHeroClass[1] = FourCC("I013")
	-- -------------------------
	-- -------------------------
	-- -------------------------
end

--===========================================================================
function InitTrig_Items_Hero_Classes()
	gg_trg_Items_Hero_Classes = CreateTrigger()
	TriggerAddAction(gg_trg_Items_Hero_Classes, Trig_Items_Hero_ClassesActions)
end

--===========================================================================
-- Trigger: Items Hero Classes Get
--===========================================================================
function Trig_Items_Hero_Classes_GetConditions()
	return GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002")
end

function Trig_Items_Hero_Classes_GetFunc002Func001Func001Func001001001()
	return GetFilterPlayer() == GetOwningPlayer(GetTriggerUnit())
end

function Trig_Items_Hero_Classes_GetActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_ItemHeroClassCount
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetItemTypeId(GetManipulatedItem()) == udg_ItemHeroClass[GetForLoopIndexA()] then
			if GetUnitTypeId(GetManipulatingUnit()) == udg_ItemHero[GetForLoopIndexA()] then
			else
				DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(Trig_Items_Hero_Classes_GetFunc002Func001Func001Func001001001)), "This item can only be equipped by " .. ("|cffffcc00" .. udg_ItemHeroName[1]))
				UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Items_Hero_Classes_Get()
	gg_trg_Items_Hero_Classes_Get = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Items_Hero_Classes_Get, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddCondition(gg_trg_Items_Hero_Classes_Get, Condition(Trig_Items_Hero_Classes_GetConditions))
	TriggerAddAction(gg_trg_Items_Hero_Classes_Get, Trig_Items_Hero_Classes_GetActions)
end

--===========================================================================
-- Trigger: SP_Init
--===========================================================================
function Trig_SP_InitActions()
	-- --------------------
	-- Spell Power
	SaveReal(YDHT, FourCC("I00H"), 0x7A49924C, 0.05)
	SaveReal(YDHT, FourCC("I000"), 0x7A49924C, 0.10)
	SaveReal(YDHT, FourCC("I031"), 0x7A49924C, 0.15)
	SaveReal(YDHT, FourCC("I02M"), 0x7A49924C, 0.20)
	-- --------------------
	-- --------------------
	-- Heal Power
	SaveReal(YDHT, FourCC("I00H"), 0x8AD50ED0, 0.05)
	SaveReal(YDHT, FourCC("I02G"), 0x8AD50ED0, 0.10)
	SaveReal(YDHT, FourCC("I00B"), 0x8AD50ED0, 0.10)
	-- --------------------
end

--===========================================================================
function InitTrig_SP_Init()
	gg_trg_SP_Init = CreateTrigger()
	TriggerAddAction(gg_trg_SP_Init, Trig_SP_InitActions)
end

--===========================================================================
-- Trigger: onSpellPower
--===========================================================================
function Trig_onSpellPowerConditions()
	return LoadReal(YDHT, GetItemTypeId(GetManipulatedItem()), 0x7A49924C) > 0.00
end

function Trig_onSpellPowerActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF, GetItemTypeId(GetManipulatedItem()))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D, LoadReal(YDHT, LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF), 0x7A49924C))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915, LoadReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x7A49924C))
	if (EVENT_PLAYER_UNIT_PICKUP_ITEM == GetTriggerEventId()) == true then
		SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x7A49924C, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D))
	else
		SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x7A49924C, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) - LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D))
	end
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_onSpellPower()
	gg_trg_onSpellPower = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_onSpellPower, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerRegisterAnyUnitEventBJ(gg_trg_onSpellPower, EVENT_PLAYER_UNIT_DROP_ITEM)
	TriggerAddCondition(gg_trg_onSpellPower, Condition(Trig_onSpellPowerConditions))
	TriggerAddAction(gg_trg_onSpellPower, Trig_onSpellPowerActions)
end

--===========================================================================
-- Trigger: onHealPower
--===========================================================================
function Trig_onHealPowerConditions()
	return LoadReal(YDHT, GetItemTypeId(GetManipulatedItem()), 0x8AD50ED0) > 0.00
end

function Trig_onHealPowerActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF, GetItemTypeId(GetManipulatedItem()))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D, LoadReal(YDHT, LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF), 0x8AD50ED0))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915, LoadReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0))
	if (EVENT_PLAYER_UNIT_PICKUP_ITEM == GetTriggerEventId()) == true then
		SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D))
	else
		SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) - LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D))
	end
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_onHealPower()
	gg_trg_onHealPower = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_onHealPower, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerRegisterAnyUnitEventBJ(gg_trg_onHealPower, EVENT_PLAYER_UNIT_DROP_ITEM)
	TriggerAddCondition(gg_trg_onHealPower, Condition(Trig_onHealPowerConditions))
	TriggerAddAction(gg_trg_onHealPower, Trig_onHealPowerActions)
end

--===========================================================================
-- Trigger: Respmob start
--===========================================================================
function Trig_Respmob_startActions()
	-- Время (в секундах), в течении которого воскрешается моб 0 уровня
	udg_Respmob_time = 25.00
	-- Время (в секундах), прибавляемое ко времени воскрешения моба за каждый его уровень
	udg_Respmob_time_level = 0.10
	-- Список игроков, мобы которых будут возрождаться
	ConditionalTriggerExecute(gg_trg_Respmob_start_resp_pleer)
	-- Список игроков, на глазах которых мобы не могут возрождаться
	ConditionalTriggerExecute(gg_trg_Respmob_start_game_pleer)
	-- Способность, которая не даёт юниту возможность возрождаться
	udg_Respmob_dont_spell = FourCC("ANcl")
	-- Нижеуказанное значение отвечает за частоту перепроверок информации о юнитах
	-- Высокое значение приводит к редкой проверке того, готов ли юнит к возрождению
	-- Но низкое значение требует больше внимания и чаще заставляет обдумывать иногда ненужные периоды
	-- Мы рекомендуем значения от 1.5 до 6.0 -))
	-- Если размер вашей карты большой и точность воскрешения юнита не так важна то используйте более высокое значение
	udg_Respmob_chastota = 5.00
	-- И некоторый код, логику которого знать не так важно ;-)
	ConditionalTriggerExecute(gg_trg_Respmob_avtostart)
	TriggerRegisterTimerEventPeriodic(gg_trg_Respmob_gametime, udg_Respmob_chastota)
	EnableTrigger(gg_trg_Respmob_dead)
end

--===========================================================================
function InitTrig_Respmob_start()
	gg_trg_Respmob_start = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start, Trig_Respmob_startActions)
end

--===========================================================================
-- Trigger: Respmob start resp pleer
--
-- Respmob_pleer_resp_int - количество игроков, юниты которых будут возрождаться
-- Дабы добавить нового игрока скопируйте одну команду из IF и замените игрока на нужного
--===========================================================================
function Trig_Respmob_start_resp_pleerActions()
	-- Добавляем в список нейтрально-враждебного
	if true then
		udg_Respmob_pleer_resp_int = udg_Respmob_pleer_resp_int + 1
		udg_Respmob_pleer_resp[udg_Respmob_pleer_resp_int] = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	end
end

--===========================================================================
function InitTrig_Respmob_start_resp_pleer()
	gg_trg_Respmob_start_resp_pleer = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start_resp_pleer, Trig_Respmob_start_resp_pleerActions)
end

--===========================================================================
-- Trigger: Respmob start game pleer
--
-- Respmob_pleer_game_int - количество игроков, юниты которых не должны видеть воскрешение юнитов
-- Дабы добавить нового игрока скопируйте одну команду из IF и замените игрока на нужного
--===========================================================================
function Trig_Respmob_start_game_pleerFunc001Func001A()
	if GetPlayerController(GetEnumPlayer()) == MAP_CONTROL_USER then
		udg_Respmob_pleer_game_int = udg_Respmob_pleer_game_int + 1
		udg_Respmob_pleer_game[udg_Respmob_pleer_game_int] = GetEnumPlayer()
	end
end

function Trig_Respmob_start_game_pleerActions()
	if true then
		ForForce(YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER), Trig_Respmob_start_game_pleerFunc001Func001A)
	end
end

--===========================================================================
function InitTrig_Respmob_start_game_pleer()
	gg_trg_Respmob_start_game_pleer = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start_game_pleer, Trig_Respmob_start_game_pleerActions)
end

--===========================================================================
-- Trigger: Respmob avtostart
--
-- Выберается каждый юнит из юнитов игроков, юниты которых способны на возрождение.
-- Если юнит не является владельцем способности, не позволяющей ему возрождаться - создаётся новый тип возрождаемого юнита а целочисленное значение выбранного юнита принимает роль индексации на его ячейку в системе.
--===========================================================================
function Trig_Respmob_avtostartFunc002Func001A()
	if ((((((((((((((((GetUnitTypeId(GetEnumUnit()) ~= FourCC("n004")) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00G"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00E"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n008"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00I"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00N"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00Y"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00W"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00X"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("e002"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n010"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00Z"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n011"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n012"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n013"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n014"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n015")) then
		udg_Respmob_avto_unit_int = udg_Respmob_avto_unit_int + 1
		SetUnitUserData(GetEnumUnit(), udg_Respmob_avto_unit_int)
		udg_Respmob_baza_angle[udg_Respmob_avto_unit_int] = GetUnitFacing(GetEnumUnit())
		udg_Respmob_baza_location[udg_Respmob_avto_unit_int] = GetUnitLoc(GetEnumUnit())
		udg_Respmob_baza_pleer[udg_Respmob_avto_unit_int] = GetOwningPlayer(GetEnumUnit())
		udg_Respmob_baza_timelife[udg_Respmob_avto_unit_int] = udg_Respmob_time + (I2R(GetUnitLevel(GetEnumUnit())) * udg_Respmob_time_level)
		udg_Respmob_baza_timer_life[udg_Respmob_avto_unit_int] = 0.00
		udg_Respmob_baza_type[udg_Respmob_avto_unit_int] = GetUnitTypeId(GetEnumUnit())
		udg_Respmob_baza_unit[udg_Respmob_avto_unit_int] = GetEnumUnit()
	end
end

function Trig_Respmob_avtostartActions()
	udg_Respmob_A = 1
	while true do
		if udg_Respmob_A > udg_Respmob_pleer_game_int then break end
		ForceAddPlayerSimple(udg_Respmob_pleer_game[udg_Respmob_A], udg_Respmob_pleer_game_group)
		udg_Respmob_A = udg_Respmob_A + 1
	end
	udg_Respmob_A = 1
	while true do
		if udg_Respmob_A > udg_Respmob_pleer_resp_int then break end
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(udg_Respmob_pleer_resp[udg_Respmob_A], nil), Trig_Respmob_avtostartFunc002Func001A)
		udg_Respmob_A = udg_Respmob_A + 1
	end
end

--===========================================================================
function InitTrig_Respmob_avtostart()
	gg_trg_Respmob_avtostart = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_avtostart, Trig_Respmob_avtostartActions)
end

--===========================================================================
-- Trigger: Respmob units life
--===========================================================================
function Trig_Respmob_units_lifeFunc002Func001Func002A()
	if IsLocationVisibleToPlayer(udg_Respmob_baza_location[udg_Respmob_A], GetEnumPlayer()) == true then
		udg_Respmob_boolen_life = false
	end
end

function Trig_Respmob_units_lifeActions()
	udg_Respmob_trigger_boolean = true
	udg_Respmob_A = 1
	while true do
		if udg_Respmob_A > udg_Respmob_avto_unit_int then break end
		if (udg_Respmob_baza_timer_life[udg_Respmob_A] > 0.00) and (udg_Respmob_gametime >= udg_Respmob_baza_timer_life[udg_Respmob_A]) then
			udg_Respmob_boolen_life = true
			ForForce(udg_Respmob_pleer_game_group, Trig_Respmob_units_lifeFunc002Func001Func002A)
			if udg_Respmob_boolen_life == true then
				ConditionalTriggerExecute(gg_trg_Respmob_life)
			end
			TriggerSleepAction(0.10)
		end
		udg_Respmob_A = udg_Respmob_A + 1
	end
	udg_Respmob_trigger_boolean = false
end

--===========================================================================
function InitTrig_Respmob_units_life()
	gg_trg_Respmob_units_life = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_units_life, Trig_Respmob_units_lifeActions)
end

--===========================================================================
-- Trigger: Respmob dead
--===========================================================================
function Trig_Respmob_deadConditions()
	return GetUnitUserData(GetDyingUnit()) > 0
end

function Trig_Respmob_deadActions()
	udg_Respmob_baza_timer_life[GetUnitUserData(GetDyingUnit())] = udg_Respmob_gametime + udg_Respmob_baza_timelife[GetUnitUserData(GetDyingUnit())]
end

--===========================================================================
function InitTrig_Respmob_dead()
	gg_trg_Respmob_dead = CreateTrigger()
	DisableTrigger(gg_trg_Respmob_dead)
	TriggerRegisterAnyUnitEventBJ(gg_trg_Respmob_dead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Respmob_dead, Condition(Trig_Respmob_deadConditions))
	TriggerAddAction(gg_trg_Respmob_dead, Trig_Respmob_deadActions)
end

--===========================================================================
-- Trigger: Respmob life
--===========================================================================
function Trig_Respmob_lifeActions()
	RemoveUnit(udg_Respmob_baza_unit[udg_Respmob_A])
	CreateNUnitsAtLoc(1, udg_Respmob_baza_type[udg_Respmob_A], udg_Respmob_baza_pleer[udg_Respmob_A], udg_Respmob_baza_location[udg_Respmob_A], udg_Respmob_baza_angle[udg_Respmob_A])
	udg_Respmob_baza_unit[udg_Respmob_A] = GetLastCreatedUnit()
	SetUnitUserData(GetLastCreatedUnit(), udg_Respmob_A)
	udg_Respmob_baza_timer_life[udg_Respmob_A] = 0.00
end

--===========================================================================
function InitTrig_Respmob_life()
	gg_trg_Respmob_life = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_life, Trig_Respmob_lifeActions)
end

--===========================================================================
-- Trigger: Respmob gametime
--===========================================================================
function Trig_Respmob_gametimeActions()
	udg_Respmob_gametime = udg_Respmob_gametime + udg_Respmob_chastota
	if udg_Respmob_trigger_boolean == false then
		ConditionalTriggerExecute(gg_trg_Respmob_units_life)
	end
end

--===========================================================================
function InitTrig_Respmob_gametime()
	gg_trg_Respmob_gametime = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_gametime, Trig_Respmob_gametimeActions)
end

--===========================================================================
-- Trigger: Resb RB Lisener
--===========================================================================
function Trig_Resb_RB_LisenerActions()
	if GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[1] then
		StartTimerBJ(CreateTimer(), false, 240.00)
		udg_RB_Resp_Timer[1] = GetLastCreatedTimerBJ()
	end
	if GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[2] then
		StartTimerBJ(CreateTimer(), false, 240.00)
		udg_RB_Resp_Timer[2] = GetLastCreatedTimerBJ()
	end
	if GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[3] then
		StartTimerBJ(CreateTimer(), false, 240.00)
		udg_RB_Resp_Timer[3] = GetLastCreatedTimerBJ()
	end
end

--===========================================================================
function InitTrig_Resb_RB_Lisener()
	gg_trg_Resb_RB_Lisener = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Resb_RB_Lisener, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_Resb_RB_Lisener, Trig_Resb_RB_LisenerActions)
end

--===========================================================================
-- Trigger: Resp Wolfern
--===========================================================================
function Trig_Resp_WolfernActions()
	DisplayTimedTextToForce(GetPlayersAll(), 30.00, "|cffffcc00BOSS Respawned:" .. (" " .. (udg_IDB_BossName[1] .. " |cffffcc00!|r")))
	CreateNUnitsAtLoc(1, udg_IDB_Boss[1], Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct_Rect_020), 90.00)
end

--===========================================================================
function InitTrig_Resp_Wolfern()
	gg_trg_Resp_Wolfern = CreateTrigger()
	TriggerRegisterTimerExpireEvent(gg_trg_Resp_Wolfern, udg_RB_Resp_Timer[1])
	TriggerAddAction(gg_trg_Resp_Wolfern, Trig_Resp_WolfernActions)
end

--===========================================================================
-- Trigger: Resp Bernaoz
--===========================================================================
function Trig_Resp_BernaozActions()
	DisplayTimedTextToForce(GetPlayersAll(), 30.00, "|cffffcc00BOSS Respawned:" .. (" " .. (udg_IDB_BossName[2] .. " |cffffcc00!|r")))
	CreateNUnitsAtLoc(1, udg_IDB_Boss[2], Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct_Rect_039), 45.00)
end

--===========================================================================
function InitTrig_Resp_Bernaoz()
	gg_trg_Resp_Bernaoz = CreateTrigger()
	TriggerRegisterTimerExpireEvent(gg_trg_Resp_Bernaoz, udg_RB_Resp_Timer[2])
	TriggerAddAction(gg_trg_Resp_Bernaoz, Trig_Resp_BernaozActions)
end

--===========================================================================
-- Trigger: Resp Tarozulag
--===========================================================================
function Trig_Resp_TarozulagActions()
	DisplayTimedTextToForce(GetPlayersAll(), 30.00, "|cffffcc00BOSS Respawned:" .. (" " .. (udg_IDB_BossName[3] .. " |cffffcc00!|r")))
	CreateNUnitsAtLoc(1, udg_IDB_Boss[3], Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct_Rect_040), 290.00)
end

--===========================================================================
function InitTrig_Resp_Tarozulag()
	gg_trg_Resp_Tarozulag = CreateTrigger()
	TriggerRegisterTimerExpireEvent(gg_trg_Resp_Tarozulag, udg_RB_Resp_Timer[3])
	TriggerAddAction(gg_trg_Resp_Tarozulag, Trig_Resp_TarozulagActions)
end

--===========================================================================
-- Trigger: Initialize Recipes
--
-- Recipe_ItemType is the item requirement to make the Recipe_ItemMade
-- For every new recipe you must increase the number in the brackets [ ] by 1
-- So if you were to add a new recipe to this right now you would do
-- Set RecipeItemType_1 [2] = YourItem
-- As you add more needed item requirements you must use the next variable
-- From RecipeItemType_1 to RecipeItemType_2 to RecipeItemType_3 ...
-- Hope you understand, have fun making recipes :p
-- ~maddeem
--===========================================================================
function Trig_Initialize_RecipesActions()
	-- ------------------------
	-- РЕЦЕПТЫ
	-- ------------------------
	udg_Recipe_Effect = "Abilities\\Spells\\Human\\Polymorph\\PolyMorphDoneGround.mdl"
	-- ------------------------
	-- Кожа
	-- ------------------------
	udg_Recipe_ItemType_1[1] = FourCC("I01F")
	udg_Recipe_ItemAmount_1[1] = 3
	udg_Recipe_ItemType_2[1] = FourCC("I01B")
	udg_Recipe_ItemAmount_2[1] = 1
	udg_Recipe_ItemMade[1] = FourCC("I01J")
	-- ------------------------
	-- Ткань
	-- ------------------------
	udg_Recipe_ItemType_1[2] = FourCC("I01H")
	udg_Recipe_ItemAmount_1[2] = 2
	udg_Recipe_ItemType_2[2] = FourCC("I01Z")
	udg_Recipe_ItemAmount_2[2] = 1
	udg_Recipe_ItemType_3[2] = FourCC("I016")
	udg_Recipe_ItemAmount_3[2] = 1
	udg_Recipe_ItemMade[2] = FourCC("I01I")
	-- ------------------------
	-- Сталь
	-- ------------------------
	udg_Recipe_ItemType_1[3] = FourCC("I01G")
	udg_Recipe_ItemAmount_1[3] = 2
	udg_Recipe_ItemType_2[3] = FourCC("I01C")
	udg_Recipe_ItemAmount_2[3] = 1
	udg_Recipe_ItemMade[3] = FourCC("I01K")
	-- ------------------------
	-- Шлем полководца
	-- ------------------------
	udg_Recipe_ItemType_1[4] = FourCC("I01K")
	udg_Recipe_ItemAmount_1[4] = 2
	udg_Recipe_ItemType_2[4] = FourCC("I01I")
	udg_Recipe_ItemAmount_2[4] = 1
	udg_Recipe_ItemType_3[4] = FourCC("I01J")
	udg_Recipe_ItemAmount_3[4] = 1
	udg_Recipe_ItemType_4[4] = FourCC("I00K")
	udg_Recipe_ItemAmount_4[4] = 1
	udg_Recipe_ItemType_5[4] = FourCC("I022")
	udg_Recipe_ItemAmount_5[4] = 1
	udg_Recipe_ItemType_6[4] = FourCC("I020")
	udg_Recipe_ItemAmount_6[4] = 1
	udg_Recipe_ItemMade[4] = FourCC("I01E")
	-- ------------------------
	-- Ботинки разбойника
	-- ------------------------
	udg_Recipe_ItemType_1[5] = FourCC("I016")
	udg_Recipe_ItemAmount_1[5] = 1
	udg_Recipe_ItemType_2[5] = FourCC("I01I")
	udg_Recipe_ItemAmount_2[5] = 1
	udg_Recipe_ItemType_3[5] = FourCC("I01J")
	udg_Recipe_ItemAmount_3[5] = 3
	udg_Recipe_ItemType_4[5] = FourCC("I008")
	udg_Recipe_ItemAmount_4[5] = 1
	udg_Recipe_ItemType_5[5] = FourCC("I01M")
	udg_Recipe_ItemAmount_5[5] = 1
	udg_Recipe_ItemMade[5] = FourCC("I01L")
	-- ------------------------
	-- Перчатки ясности
	-- ------------------------
	udg_Recipe_ItemType_1[6] = FourCC("I018")
	udg_Recipe_ItemAmount_1[6] = 5
	udg_Recipe_ItemType_2[6] = FourCC("I01I")
	udg_Recipe_ItemAmount_2[6] = 2
	udg_Recipe_ItemType_3[6] = FourCC("I00F")
	udg_Recipe_ItemAmount_3[6] = 1
	udg_Recipe_ItemType_4[6] = FourCC("I01N")
	udg_Recipe_ItemAmount_4[6] = 1
	udg_Recipe_ItemType_5[6] = FourCC("I016")
	udg_Recipe_ItemAmount_5[6] = 1
	udg_Recipe_ItemMade[6] = FourCC("I01O")
	-- ------------------------
	-- Лук охотницы
	-- ------------------------
	udg_Recipe_ItemType_1[7] = FourCC("I01V")
	udg_Recipe_ItemAmount_1[7] = 5
	udg_Recipe_ItemType_2[7] = FourCC("I020")
	udg_Recipe_ItemAmount_2[7] = 2
	udg_Recipe_ItemType_3[7] = FourCC("I01T")
	udg_Recipe_ItemAmount_3[7] = 1
	udg_Recipe_ItemType_4[7] = FourCC("I00I")
	udg_Recipe_ItemAmount_4[7] = 1
	udg_Recipe_ItemMade[7] = FourCC("I01Q")
	-- ------------------------
	-- Усиленные стрелы охотницы
	-- ------------------------
	udg_Recipe_ItemType_1[8] = FourCC("I01S")
	udg_Recipe_ItemAmount_1[8] = 1
	udg_Recipe_ItemType_2[8] = FourCC("I01P")
	udg_Recipe_ItemAmount_2[8] = 2
	udg_Recipe_ItemType_3[8] = FourCC("I020")
	udg_Recipe_ItemAmount_3[8] = 1
	udg_Recipe_ItemType_4[8] = FourCC("I01U")
	udg_Recipe_ItemAmount_4[8] = 6
	udg_Recipe_ItemType_5[8] = FourCC("I023")
	udg_Recipe_ItemAmount_5[8] = 1
	udg_Recipe_ItemMade[8] = FourCC("I01R")
	-- ------------------------
	-- Металлический щит
	-- ------------------------
	udg_Recipe_ItemType_1[9] = FourCC("I01A")
	udg_Recipe_ItemAmount_1[9] = 1
	udg_Recipe_ItemType_2[9] = FourCC("I01K")
	udg_Recipe_ItemAmount_2[9] = 3
	udg_Recipe_ItemType_3[9] = FourCC("I01V")
	udg_Recipe_ItemAmount_3[9] = 3
	udg_Recipe_ItemType_4[9] = FourCC("I020")
	udg_Recipe_ItemAmount_4[9] = 1
	udg_Recipe_ItemType_5[9] = FourCC("I009")
	udg_Recipe_ItemAmount_5[9] = 1
	udg_Recipe_ItemMade[9] = FourCC("I021")
	-- ------------------------
	-- Колчан охотницы
	-- ------------------------
	udg_Recipe_ItemType_1[10] = FourCC("I025")
	udg_Recipe_ItemAmount_1[10] = 1
	udg_Recipe_ItemType_2[10] = FourCC("I01J")
	udg_Recipe_ItemAmount_2[10] = 4
	udg_Recipe_ItemType_3[10] = FourCC("I016")
	udg_Recipe_ItemAmount_3[10] = 3
	udg_Recipe_ItemType_4[10] = FourCC("I020")
	udg_Recipe_ItemAmount_4[10] = 1
	udg_Recipe_ItemMade[10] = FourCC("I024")
	-- ------------------------
	-- Обработанная древесина
	-- ------------------------
	udg_Recipe_ItemType_1[11] = FourCC("I01U")
	udg_Recipe_ItemAmount_1[11] = 3
	udg_Recipe_ItemType_2[11] = FourCC("I01D")
	udg_Recipe_ItemAmount_2[11] = 1
	udg_Recipe_ItemMade[11] = FourCC("I01V")
	-- ------------------------
	-- Стан полководца
	-- ------------------------
	udg_Recipe_ItemType_1[12] = FourCC("I02S")
	udg_Recipe_ItemAmount_1[12] = 1
	udg_Recipe_ItemType_2[12] = FourCC("I01K")
	udg_Recipe_ItemAmount_2[12] = 5
	udg_Recipe_ItemType_3[12] = FourCC("I01I")
	udg_Recipe_ItemAmount_3[12] = 2
	udg_Recipe_ItemType_4[12] = FourCC("I020")
	udg_Recipe_ItemAmount_4[12] = 2
	udg_Recipe_ItemType_5[12] = FourCC("I023")
	udg_Recipe_ItemAmount_5[12] = 2
	udg_Recipe_ItemMade[12] = FourCC("I02B")
	-- ------------------------
	-- Мантия мудреца
	-- ------------------------
	udg_Recipe_ItemType_1[13] = FourCC("I02V")
	udg_Recipe_ItemAmount_1[13] = 1
	udg_Recipe_ItemType_2[13] = FourCC("I016")
	udg_Recipe_ItemAmount_2[13] = 5
	udg_Recipe_ItemType_3[13] = FourCC("I01I")
	udg_Recipe_ItemAmount_3[13] = 5
	udg_Recipe_ItemType_4[13] = FourCC("I020")
	udg_Recipe_ItemAmount_4[13] = 2
	udg_Recipe_ItemType_5[13] = FourCC("I00B")
	udg_Recipe_ItemAmount_5[13] = 1
	udg_Recipe_ItemMade[13] = FourCC("I02M")
	-- ------------------------
	-- Перстень мудреца
	-- ------------------------
	udg_Recipe_ItemType_1[14] = FourCC("I02T")
	udg_Recipe_ItemAmount_1[14] = 1
	udg_Recipe_ItemType_2[14] = FourCC("I023")
	udg_Recipe_ItemAmount_2[14] = 2
	udg_Recipe_ItemType_3[14] = FourCC("I01K")
	udg_Recipe_ItemAmount_3[14] = 3
	udg_Recipe_ItemType_4[14] = FourCC("I020")
	udg_Recipe_ItemAmount_4[14] = 1
	udg_Recipe_ItemType_5[14] = FourCC("I02U")
	udg_Recipe_ItemAmount_5[14] = 1
	udg_Recipe_ItemMade[14] = FourCC("I02O")
	-- ------------------------
	-- Поножи мудреца
	-- ------------------------
	udg_Recipe_ItemType_1[15] = FourCC("I02R")
	udg_Recipe_ItemAmount_1[15] = 1
	udg_Recipe_ItemType_2[15] = FourCC("I016")
	udg_Recipe_ItemAmount_2[15] = 3
	udg_Recipe_ItemType_3[15] = FourCC("I01I")
	udg_Recipe_ItemAmount_3[15] = 4
	udg_Recipe_ItemType_4[15] = FourCC("I020")
	udg_Recipe_ItemAmount_4[15] = 1
	udg_Recipe_ItemType_5[15] = FourCC("I008")
	udg_Recipe_ItemAmount_5[15] = 1
	udg_Recipe_ItemMade[15] = FourCC("I02N")
	-- ------------------------
	-- Шлем бандита
	-- ------------------------
	udg_Recipe_ItemType_1[16] = FourCC("I02W")
	udg_Recipe_ItemAmount_1[16] = 1
	udg_Recipe_ItemType_2[16] = FourCC("I01J")
	udg_Recipe_ItemAmount_2[16] = 4
	udg_Recipe_ItemType_3[16] = FourCC("I01I")
	udg_Recipe_ItemAmount_3[16] = 2
	udg_Recipe_ItemType_4[16] = FourCC("I020")
	udg_Recipe_ItemAmount_4[16] = 2
	udg_Recipe_ItemType_5[16] = FourCC("I00K")
	udg_Recipe_ItemAmount_5[16] = 1
	udg_Recipe_ItemType_6[16] = FourCC("I01K")
	udg_Recipe_ItemAmount_6[16] = 2
	udg_Recipe_ItemMade[16] = FourCC("I027")
	-- ------------------------
	-- Секира бандита
	-- ------------------------
	udg_Recipe_ItemType_1[17] = FourCC("I02X")
	udg_Recipe_ItemAmount_1[17] = 1
	udg_Recipe_ItemType_2[17] = FourCC("I023")
	udg_Recipe_ItemAmount_2[17] = 3
	udg_Recipe_ItemType_3[17] = FourCC("I01V")
	udg_Recipe_ItemAmount_3[17] = 1
	udg_Recipe_ItemType_4[17] = FourCC("I020")
	udg_Recipe_ItemAmount_4[17] = 1
	udg_Recipe_ItemType_5[17] = FourCC("I006")
	udg_Recipe_ItemAmount_5[17] = 1
	udg_Recipe_ItemType_6[17] = FourCC("I01K")
	udg_Recipe_ItemAmount_6[17] = 3
	udg_Recipe_ItemMade[17] = FourCC("I028")
	-- ------------------------
	-- Перчатки бандита
	-- ------------------------
	udg_Recipe_ItemType_1[18] = FourCC("I02Q")
	udg_Recipe_ItemAmount_1[18] = 1
	udg_Recipe_ItemType_2[18] = FourCC("I01J")
	udg_Recipe_ItemAmount_2[18] = 3
	udg_Recipe_ItemType_3[18] = FourCC("I016")
	udg_Recipe_ItemAmount_3[18] = 2
	udg_Recipe_ItemType_4[18] = FourCC("I020")
	udg_Recipe_ItemAmount_4[18] = 1
	udg_Recipe_ItemType_5[18] = FourCC("I00F")
	udg_Recipe_ItemAmount_5[18] = 1
	udg_Recipe_ItemMade[18] = FourCC("I026")
	-- ------------------------
end

--===========================================================================
function InitTrig_Initialize_Recipes()
	gg_trg_Initialize_Recipes = CreateTrigger()
	TriggerAddAction(gg_trg_Initialize_Recipes, Trig_Initialize_RecipesActions)
end

--===========================================================================
-- Trigger: Recipe Engine
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
--This system takes multiple items and combines them to make 1 item
--It is advised that you do not touch ANYTHING below as it could cause SERIOUS instability with your map. 
--You can remove this green text though.
--But you may use a few functions within the system to your pleasing >:D
-- Trigger: Teleport Init
--===========================================================================
function Trig_Teleport_InitActions()
	DialogClear(udg_TeleportDT[1])
	DialogClear(udg_TeleportDT[2])
	DialogClear(udg_TeleportDT[3])
	DialogClear(udg_TeleportDT[4])
	DialogSetMessage(udg_TeleportDT[1], "TRIGSTR_4390")
	DialogSetMessage(udg_TeleportDT[2], "TRIGSTR_4403")
	DialogSetMessage(udg_TeleportDT[3], "TRIGSTR_4775")
	DialogSetMessage(udg_TeleportDT[4], "TRIGSTR_5499")
	-- The Great Forst
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4391")
	udg_TeleportDbT1[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4392")
	udg_TeleportDbT1[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4395")
	udg_TeleportDbT1[3] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4394")
	udg_TeleportDbT1[4] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4396")
	udg_TeleportDbT1[5] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4393")
	udg_TeleportDbT1[9] = GetLastCreatedButtonBJ()
	-- Middlestone
	DialogAddButtonBJ(udg_TeleportDT[2], "TRIGSTR_4404")
	udg_TeleportDbT2[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[2], "TRIGSTR_5446")
	udg_TeleportDbT2[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[2], "TRIGSTR_5498")
	udg_TeleportDbT2[3] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[2], "TRIGSTR_4405")
	udg_TeleportDbT2[9] = GetLastCreatedButtonBJ()
	-- Load Zone
	DialogAddButtonBJ(udg_TeleportDT[3], "TRIGSTR_4776")
	udg_TeleportDbT3[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[3], "TRIGSTR_4778")
	udg_TeleportDbT3[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[3], "TRIGSTR_4777")
	udg_TeleportDbT2[9] = GetLastCreatedButtonBJ()
	-- Ice Hills
	DialogAddButtonBJ(udg_TeleportDT[4], "TRIGSTR_5500")
	udg_TeleportDbT4[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[4], "TRIGSTR_5503")
	udg_TeleportDbT4[9] = GetLastCreatedButtonBJ()
end

--===========================================================================
function InitTrig_Teleport_Init()
	gg_trg_Teleport_Init = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Teleport_Init, 0.00)
	TriggerAddAction(gg_trg_Teleport_Init, Trig_Teleport_InitActions)
end

--===========================================================================
-- Trigger: Teleport Great Forest dialog
--===========================================================================
function Trig_Teleport_Great_Forest_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Great_Forest_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[1], GetOwningPlayer(GetEnteringUnit()))
end

--===========================================================================
function InitTrig_Teleport_Great_Forest_dialog()
	gg_trg_Teleport_Great_Forest_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Great_Forest_dialog, gg_rct_TeleportT1)
	TriggerAddCondition(gg_trg_Teleport_Great_Forest_dialog, Condition(Trig_Teleport_Great_Forest_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Great_Forest_dialog, Trig_Teleport_Great_Forest_dialogActions)
end

--===========================================================================
-- Trigger: Teleport Great Forest move
--===========================================================================
function Trig_Teleport_Great_Forest_moveFunc002Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc002Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t1))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveFunc003Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc003Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t2))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveFunc004Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc004Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t3))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveFunc005Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc005Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t4))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveFunc006Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc006Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1T2))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveActions()
	DialogDisplayBJ(false, udg_TeleportDT[1], GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_TeleportDbT1[1] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc002Func001001002)), Trig_Teleport_Great_Forest_moveFunc002Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT1[2] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc003Func001001002)), Trig_Teleport_Great_Forest_moveFunc003Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT1[3] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc004Func001001002)), Trig_Teleport_Great_Forest_moveFunc004Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT1[4] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc005Func001001002)), Trig_Teleport_Great_Forest_moveFunc005Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT1[5] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc006Func001001002)), Trig_Teleport_Great_Forest_moveFunc006Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
end

--===========================================================================
function InitTrig_Teleport_Great_Forest_move()
	gg_trg_Teleport_Great_Forest_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Great_Forest_move, udg_TeleportDT[1])
	TriggerAddAction(gg_trg_Teleport_Great_Forest_move, Trig_Teleport_Great_Forest_moveActions)
end

--===========================================================================
-- Trigger: Teleport Middlestone dialog
--===========================================================================
function Trig_Teleport_Middlestone_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Middlestone_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[2], GetOwningPlayer(GetEnteringUnit()))
end

--===========================================================================
function InitTrig_Teleport_Middlestone_dialog()
	gg_trg_Teleport_Middlestone_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Middlestone_dialog, gg_rct_TeleportT2)
	TriggerAddCondition(gg_trg_Teleport_Middlestone_dialog, Condition(Trig_Teleport_Middlestone_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Middlestone_dialog, Trig_Teleport_Middlestone_dialogActions)
end

--===========================================================================
-- Trigger: Teleport Middlestone move
--===========================================================================
function Trig_Teleport_Middlestone_moveFunc002Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Middlestone_moveFunc002Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TP_bandits))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Middlestone_moveFunc003Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Middlestone_moveFunc003Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT2T1))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Middlestone_moveFunc004Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Middlestone_moveFunc004Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TP_iceHills))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Middlestone_moveActions()
	DialogDisplayBJ(false, udg_TeleportDT[2], GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_TeleportDbT2[1] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Middlestone_moveFunc002Func001001002)), Trig_Teleport_Middlestone_moveFunc002Func001A)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT2[2] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Middlestone_moveFunc003Func001001002)), Trig_Teleport_Middlestone_moveFunc003Func001A)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT2[3] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Middlestone_moveFunc004Func001001002)), Trig_Teleport_Middlestone_moveFunc004Func001A)
	end
end

--===========================================================================
function InitTrig_Teleport_Middlestone_move()
	gg_trg_Teleport_Middlestone_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Middlestone_move, udg_TeleportDT[2])
	TriggerAddAction(gg_trg_Teleport_Middlestone_move, Trig_Teleport_Middlestone_moveActions)
end

--===========================================================================
-- Trigger: Teleport Loading dialog
--===========================================================================
function Trig_Teleport_Loading_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Loading_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[3], GetOwningPlayer(GetEnteringUnit()))
end

--===========================================================================
function InitTrig_Teleport_Loading_dialog()
	gg_trg_Teleport_Loading_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_2)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_4)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_3)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_5)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_6)
	TriggerAddCondition(gg_trg_Teleport_Loading_dialog, Condition(Trig_Teleport_Loading_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Loading_dialog, Trig_Teleport_Loading_dialogActions)
end

--===========================================================================
-- Trigger: Teleport Loading move
--===========================================================================
function Trig_Teleport_Loading_moveFunc002Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Loading_moveFunc002Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT2T1))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Loading_moveFunc003Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Loading_moveFunc003Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1T2))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Loading_moveActions()
	DialogDisplayBJ(false, udg_TeleportDT[3], GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_TeleportDbT3[1] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Loading_moveFunc002Func001001002)), Trig_Teleport_Loading_moveFunc002Func001A)
		DestroyGroup(bj_lastCreatedGroup)
		SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT3[2] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Loading_moveFunc003Func001001002)), Trig_Teleport_Loading_moveFunc003Func001A)
		DestroyGroup(bj_lastCreatedGroup)
		SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	end
end

--===========================================================================
function InitTrig_Teleport_Loading_move()
	gg_trg_Teleport_Loading_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Loading_move, udg_TeleportDT[3])
	TriggerAddAction(gg_trg_Teleport_Loading_move, Trig_Teleport_Loading_moveActions)
end

--===========================================================================
-- Trigger: Teleport IceHills dialog
--===========================================================================
function Trig_Teleport_IceHills_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_IceHills_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[4], GetOwningPlayer(GetEnteringUnit()))
end

--===========================================================================
function InitTrig_Teleport_IceHills_dialog()
	gg_trg_Teleport_IceHills_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_IceHills_dialog, gg_rct_Rect_083)
	TriggerAddCondition(gg_trg_Teleport_IceHills_dialog, Condition(Trig_Teleport_IceHills_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_IceHills_dialog, Trig_Teleport_IceHills_dialogActions)
end

--===========================================================================
-- Trigger: Teleport IceHills move
--===========================================================================
function Trig_Teleport_IceHills_moveFunc002Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_IceHills_moveFunc002Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1T2))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_IceHills_moveActions()
	DialogDisplayBJ(false, udg_TeleportDT[4], GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_TeleportDbT4[1] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_IceHills_moveFunc002Func001001002)), Trig_Teleport_IceHills_moveFunc002Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
end

--===========================================================================
function InitTrig_Teleport_IceHills_move()
	gg_trg_Teleport_IceHills_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_IceHills_move, udg_TeleportDT[4])
	TriggerAddAction(gg_trg_Teleport_IceHills_move, Trig_Teleport_IceHills_moveActions)
end

--===========================================================================
-- Trigger: Configuration
--
-- made by Freakazoid and adapted by Juliano
--===========================================================================
function Trig_ConfigurationActions()
	-- Configure the duration and size of the floating texts
	udg_Text_Duration = 2.00
	udg_TextSize_dmg = 7.50
	udg_TextSize_spells = 10.00
	-- -
	-- These are strings to make the floating texts use the matching players colors
	-- Neutral Hostile will be using white
	udg_PlayerColors[1] = "|c00FF0303"
	udg_PlayerColors[2] = "|c000042FF"
	udg_PlayerColors[3] = "|c001CE6B9"
	udg_PlayerColors[4] = "|c00540081"
	udg_PlayerColors[5] = "|c00FFFC01"
	udg_PlayerColors[6] = "|c00fEBA0E"
	udg_PlayerColors[7] = "|c0020C000"
	udg_PlayerColors[8] = "|c00E55BB0"
	udg_PlayerColors[9] = "|c00959697"
	udg_PlayerColors[10] = "|c007EBFF1"
	udg_PlayerColors[11] = "|c00106246"
	udg_PlayerColors[12] = "|c004E2A04"
end

--===========================================================================
function InitTrig_Configuration()
	gg_trg_Configuration = CreateTrigger()
	TriggerAddAction(gg_trg_Configuration, Trig_ConfigurationActions)
end

--===========================================================================
-- Trigger: Damage Event
--===========================================================================
function Trig_Damage_EventActions()
	PKG_DE_DamageEventAmount = PKG_DE_DamageEventAmount * 1.0
end

--===========================================================================
function InitTrig_Damage_Event()
	gg_trg_Damage_Event = CreateTrigger()
	PK_DE_DamageEvent(gg_trg_Damage_Event)
	TriggerAddAction(gg_trg_Damage_Event, Trig_Damage_EventActions)
end

--===========================================================================
-- Trigger: After Damage Event
--===========================================================================
function Trig_After_Damage_EventConditions()
	return PKG_DE_DamageEventAmount > 0.00
end

function Trig_After_Damage_EventActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, PKG_DE_DamageEventTarget)
	SaveStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52, I2S(R2I(PKG_DE_DamageEventAmount)))
	if PKG_DE_StringHash == udg_type_elemental then
		CreateTextTagUnitBJ(LoadStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), 0.00, 11.00, 60.00, 60.00, 100.00, 0)
		SetTextTagPos(bj_lastCreatedTextTag, GetUnitX(PKG_DE_DamageEventTarget) - 32.00, GetUnitY(PKG_DE_DamageEventTarget), GetRandomReal(-32.00, 10.00))
		SetTextTagVelocityBJ(GetLastCreatedTextTag(), GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
		SetTextTagPermanent(GetLastCreatedTextTag(), false)
		SetTextTagLifespan(GetLastCreatedTextTag(), 2.70)
		SetTextTagFadepoint(GetLastCreatedTextTag(), 1.10)
	else
		if GetOwningPlayer(PKG_DE_DamageEventTarget) == Player(PLAYER_NEUTRAL_AGGRESSIVE) then
			CreateTextTagUnitBJ(LoadStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), 0.00, udg_TextSize_dmg, 100.00, 30.00, 30.00, 0.00)
		else
			CreateTextTagUnitBJ(LoadStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52), PKG_DE_DamageEventTarget, 0.00, udg_TextSize_dmg, 90.00, 90.00, 90.00, 0.00)
		end
		SetTextTagVelocityBJ(GetLastCreatedTextTag(), 100.00, 90.00)
		SetTextTagPermanent(GetLastCreatedTextTag(), false)
		SetTextTagLifespan(GetLastCreatedTextTag(), udg_Text_Duration)
		SetTextTagFadepoint(GetLastCreatedTextTag(), 0.65)
	end
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_After_Damage_Event()
	gg_trg_After_Damage_Event = CreateTrigger()
	PK_DE_AfterDamageEvent(gg_trg_After_Damage_Event)
	TriggerAddCondition(gg_trg_After_Damage_Event, Condition(Trig_After_Damage_EventConditions))
	TriggerAddAction(gg_trg_After_Damage_Event, Trig_After_Damage_EventActions)
end

--===========================================================================
-- Trigger: Heal Configuration
--
-- - A unit's maximum regeneration should never exceed HEAL_THRESHOLD/HEAL_CHECK_INTERVAL
-- - To allow for higher regen, you'll need to increase HEAL_THRESHOLD or decrease HEAL_CHECK_INTERVAL
-- - If a unit exceeds REGEN_THRESHOLD regen per REGEN_EVENT_INTERVAL seconds, the event HealEvent Equal to 0.50 will fire every REGEN_EVENT_INTERVAL seconds until the regen slows.
-- - The system will try to ignore hero strength-based regeneration. Adjust the REGEN_STRENGTH_VALUE to the amount in your gameplay constants. WC3 default is 0.05.
-- - HERO_BASE_REGEN is the max base regen of a hero. Undead heros regen the fastest while on blight at 2.00HP/sec.
--===========================================================================
function Trig_Heal_ConfigurationActions()
	-- Configurable
	udg_HEAL_THRESHOLD = 5.00
	udg_HEAL_CHECK_INTERVAL = 0.05
	-- With these current values, a unit with 100 HP regen/sec. could constantly fire off the heal event.
	--  
	StartTimerBJ(udg_heal_timer, true, udg_HEAL_CHECK_INTERVAL)
	--  
	udg_REGEN_STRENGTH_VALUE = 0.05
	udg_REGEN_THRESHOLD = 5.00
	udg_REGEN_EVENT_INTERVAL = 1.00
end

--===========================================================================
function InitTrig_Heal_Configuration()
	gg_trg_Heal_Configuration = CreateTrigger()
	TriggerAddAction(gg_trg_Heal_Configuration, Trig_Heal_ConfigurationActions)
end

--===========================================================================
-- Trigger: Heal Check Loop
--
-- This trigger automatically runs events when units are healed. It cannot detect the source of the healing on its own.
--===========================================================================
function Trig_Heal_Check_LoopActions()
	udg_heal_exitwhen = udg_heal_count - 1
	udg_heal_integer = 0
	while true do
		if udg_heal_integer > udg_heal_exitwhen then break end
		udg_heal_integer = udg_heal_indices[udg_heal_integer]
		--  
		udg_heal_target = udg_UDexUnits[udg_heal_integer]
		udg_heal_life = GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target)
		udg_heal_diff = udg_heal_life - udg_heal_lastLife[udg_heal_integer]
		udg_heal_lastLife[udg_heal_integer] = udg_heal_life
		--  
		udg_heal_amount = udg_heal_diff - RMaxBJ(0.00, udg_heal_regen[udg_heal_integer])
		if udg_heal_amount >= udg_HEAL_THRESHOLD then
			udg_HealEvent = 1.00
			udg_HealEvent = 0.00
		else
			udg_heal_regen[udg_heal_integer] = (udg_heal_regen[udg_heal_integer] + udg_heal_diff) * 0.50
			-- The next section was added in version 1.1.0.0 to introduce regeneration events.
			udg_regen_buildup[udg_heal_integer] = udg_regen_buildup[udg_heal_integer] + udg_heal_diff
			udg_regen_timeleft[udg_heal_integer] = udg_regen_timeleft[udg_heal_integer] - udg_HEAL_CHECK_INTERVAL
			if udg_regen_timeleft[udg_heal_integer] <= 0.00 then
				-- Reset the regen event clock
				udg_regen_timeleft[udg_heal_integer] = udg_REGEN_EVENT_INTERVAL
				-- Analyze the amount regenerated in the past REGEN_CHECK_INTERVAL
				udg_heal_amount = udg_regen_buildup[udg_heal_integer]
				udg_regen_buildup[udg_heal_integer] = 0.00
				if IsUnitType(udg_heal_target, UNIT_TYPE_HERO) == true then
					-- Don't spam the event due to regeneration caused by hero attributes
					udg_heal_diff = udg_heal_amount - (I2R(GetHeroStatBJ(bj_HEROSTAT_STR, udg_heal_target, true)) * udg_REGEN_STRENGTH_VALUE)
				else
					udg_heal_diff = udg_heal_amount
				end
				if udg_heal_diff >= udg_REGEN_THRESHOLD then
					udg_HealEvent = 0.50
					udg_HealEvent = 0.00
				end
			end
		end
		--  
		udg_heal_integer = udg_heal_indexRef[udg_heal_integer]
		udg_heal_integer = udg_heal_integer + 1
	end
end

--===========================================================================
function InitTrig_Heal_Check_Loop()
	gg_trg_Heal_Check_Loop = CreateTrigger()
	DisableTrigger(gg_trg_Heal_Check_Loop)
	TriggerRegisterTimerExpireEvent(gg_trg_Heal_Check_Loop, udg_heal_timer)
	TriggerAddAction(gg_trg_Heal_Check_Loop, Trig_Heal_Check_LoopActions)
end

--===========================================================================
-- Trigger: Heal Add Unit
--
-- Add a unit to the system when it's created or is ressurrected/finishes reincarnating.
-- I have disallowed mechanical units, structures and locust units from being registered, though you can enable any of those if you want.
--===========================================================================
function Trig_Heal_Add_UnitConditions()
	return (((udg_heal_inSys[udg_UDex] == false) and (IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_MECHANICAL) == false)) and (IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_MECHANICAL) == false)) and (GetUnitDefaultMoveSpeed(udg_UDexUnits[udg_UDex]) ~= 0.00)
end

function Trig_Heal_Add_UnitActions()
	if GetUnitAbilityLevel(udg_UDexUnits[udg_UDex], FourCC("Aloc")) > 0 then
		return
	end
	udg_heal_inSys[udg_UDex] = true
	udg_heal_indices[udg_heal_count] = udg_UDex
	udg_heal_indexRef[udg_UDex] = udg_heal_count
	udg_heal_lastLife[udg_UDex] = GetUnitStateSwap(UNIT_STATE_LIFE, udg_UDexUnits[udg_UDex])
	udg_regen_timeleft[udg_UDex] = udg_REGEN_EVENT_INTERVAL
	udg_heal_count = udg_heal_count + 1
	if udg_heal_count == 1 then
		EnableTrigger(gg_trg_Heal_Check_Loop)
	end
end

--===========================================================================
function InitTrig_Heal_Add_Unit()
	gg_trg_Heal_Add_Unit = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_Heal_Add_Unit, "udg_UnitIndexEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(gg_trg_Heal_Add_Unit, "udg_DeathEvent", EQUAL, 2.00)
	TriggerAddCondition(gg_trg_Heal_Add_Unit, Condition(Trig_Heal_Add_UnitConditions))
	TriggerAddAction(gg_trg_Heal_Add_Unit, Trig_Heal_Add_UnitActions)
end

--===========================================================================
-- Trigger: Heal Remove Unit
--
-- Remove a unit when it starts reincarnating, dies or is removed from the game
--===========================================================================
function Trig_Heal_Remove_UnitConditions()
	return udg_heal_inSys[udg_UDex] == true
end

function Trig_Heal_Remove_UnitActions()
	udg_heal_inSys[udg_UDex] = false
	udg_heal_count = udg_heal_count - 1
	udg_heal_indices[udg_heal_indexRef[udg_UDex]] = udg_heal_indices[udg_heal_count]
	udg_heal_indexRef[udg_heal_indices[udg_heal_count]] = udg_heal_indexRef[udg_UDex]
	if udg_heal_count == 0 then
		DisableTrigger(gg_trg_Heal_Check_Loop)
	end
end

--===========================================================================
function InitTrig_Heal_Remove_Unit()
	gg_trg_Heal_Remove_Unit = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_DeathEvent", EQUAL, 0.50)
	TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_DeathEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_DeathEvent", EQUAL, 3.00)
	TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_UnitIndexEvent", EQUAL, 2.00)
	TriggerAddCondition(gg_trg_Heal_Remove_Unit, Condition(Trig_Heal_Remove_UnitConditions))
	TriggerAddAction(gg_trg_Heal_Remove_Unit, Trig_Heal_Remove_UnitActions)
end

--===========================================================================
-- Trigger: On Heal
--===========================================================================
function Trig_On_HealActions()
	CreateTextTagUnitBJ("+" .. I2S(R2I(udg_heal_amount + 0.50)), udg_heal_target, 0.00, 11.00, 5.00, 100.00, 10.00, 0)
	SetTextTagPos(bj_lastCreatedTextTag, GetUnitX(udg_heal_target) - 32.00, GetUnitY(udg_heal_target), GetRandomReal(-32.00, 10.00))
	SetTextTagVelocityBJ(GetLastCreatedTextTag(), GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
	SetTextTagPermanent(GetLastCreatedTextTag(), false)
	SetTextTagLifespan(GetLastCreatedTextTag(), 2.70)
	SetTextTagFadepoint(GetLastCreatedTextTag(), 1.10)
end

--===========================================================================
function InitTrig_On_Heal()
	gg_trg_On_Heal = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_On_Heal, "udg_HealEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(gg_trg_On_Heal, "udg_HealEvent", EQUAL, 0.50)
	TriggerAddAction(gg_trg_On_Heal, Trig_On_HealActions)
end

--===========================================================================
-- Trigger: Heal Unit
--
-- Run this trigger, ignoring conditions, to trigger a heal. There are 3 variables to consider when healing a unit:
-- NextHealTarget = the unit being healed
-- NextHealSource = optional source of healing
-- NextHealAmount = how much the unit is to be healed
-- Alternatively, if you simply want to check if a unit has a pending heal that needs its event to fire, simply set NextHealTarget to the unit you want to check, set the heal_check boolean variable to True, then run this trigger.
--===========================================================================
function Trig_Heal_UnitActions()
	local id = udg_heal_integer
	local amount = udg_heal_amount
	local source = nil
	udg_heal_target = udg_NextHealTarget
	udg_heal_integer = GetUnitUserData(udg_heal_target)
	udg_heal_life = GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target)
	if udg_heal_check == true then
		udg_heal_check = false
		udg_heal_amount = (udg_heal_life - ((udg_heal_regen[udg_heal_integer] * TimerGetElapsed(udg_heal_timer)) / udg_HEAL_CHECK_INTERVAL)) - udg_heal_lastLife[udg_heal_integer]
		-- A potential heal still has to exceed HEAL_THRESHOLD
		udg_heal_diff = udg_HEAL_THRESHOLD
	else
		SetUnitLifeBJ(udg_heal_target, GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target) + udg_NextHealAmount)
		udg_heal_amount = GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target) - udg_heal_life
		-- If the heal ended up being less than 1.00, ignore the event
		udg_heal_diff = 1.00
	end
	-- Don't run the event if there was little to nothing to heal
	if udg_heal_amount >= udg_heal_diff then
		-- Don't let the event for this heal run more than once
		udg_heal_lastLife[udg_heal_integer] = udg_heal_lastLife[udg_heal_integer] + udg_heal_amount
		-- Set the source, if one was assigned
		source = udg_heal_source
		udg_heal_source = udg_NextHealSource
		-- Fire the event
		udg_HealEvent = 0.00
		udg_HealEvent = 1.00
		udg_HealEvent = 0.00
		-- Reset the source, if a previous one was assigned
		udg_heal_source = source
		source = nil
	end
	-- Reset variables to their previous states
	udg_heal_amount = amount
	udg_heal_integer = id
	udg_heal_target = udg_UDexUnits[udg_heal_integer]
	udg_NextHealAmount = 0.00
	udg_NextHealSource = nil
	udg_NextHealTarget = nil
end

--===========================================================================
function InitTrig_Heal_Unit()
	gg_trg_Heal_Unit = CreateTrigger()
	TriggerAddAction(gg_trg_Heal_Unit, Trig_Heal_UnitActions)
end

--===========================================================================
-- Trigger: Heal Adjust On Damage
--
-- When a unit takes damage, check if it has any unnaccounted-for pending heals.
--===========================================================================
function Trig_Heal_Adjust_On_DamageActions()
	udg_NextHealTarget = udg_DamageEventTarget
	udg_heal_check = true
	TriggerExecute(gg_trg_Heal_Unit)
end

--===========================================================================
function InitTrig_Heal_Adjust_On_Damage()
	gg_trg_Heal_Adjust_On_Damage = CreateTrigger()
	DisableTrigger(gg_trg_Heal_Adjust_On_Damage)
	TriggerRegisterVariableEvent(gg_trg_Heal_Adjust_On_Damage, "udg_DamageEvent", EQUAL, 1.00)
	TriggerAddAction(gg_trg_Heal_Adjust_On_Damage, Trig_Heal_Adjust_On_DamageActions)
end

--===========================================================================
-- Trigger: Heal Adjust After Damage
--
-- When the damage has been dealt, update the unit's life in the system so that if it is healed between now and its next heal the event will fire properly.
--===========================================================================
function Trig_Heal_Adjust_After_DamageActions()
	if udg_DamageEventAmount > 0.00 then
		udg_TempInteger = GetUnitUserData(udg_DamageEventTarget)
		udg_heal_lastLife[udg_TempInteger] = GetUnitStateSwap(UNIT_STATE_LIFE, udg_DamageEventTarget) - (udg_heal_regen[udg_TempInteger] * (TimerGetElapsed(udg_heal_timer) / udg_HEAL_CHECK_INTERVAL))
	else
		udg_NextHealTarget = udg_DamageEventTarget
		udg_heal_check = true
		TriggerExecute(gg_trg_Heal_Unit)
	end
end

--===========================================================================
function InitTrig_Heal_Adjust_After_Damage()
	gg_trg_Heal_Adjust_After_Damage = CreateTrigger()
	DisableTrigger(gg_trg_Heal_Adjust_After_Damage)
	TriggerRegisterVariableEvent(gg_trg_Heal_Adjust_After_Damage, "udg_AfterDamageEvent", EQUAL, 1.00)
	TriggerAddAction(gg_trg_Heal_Adjust_After_Damage, Trig_Heal_Adjust_After_DamageActions)
end

--===========================================================================
-- Trigger: Update Hero Level Req
--===========================================================================
function Trig_Update_Hero_Level_ReqConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))
end

function Trig_Update_Hero_Level_ReqActions()
	SetPlayerTechResearchedSwap(FourCC("R000"), GetUnitLevel(GetTriggerUnit()), GetOwningPlayer(GetTriggerUnit()))
end

--===========================================================================
function InitTrig_Update_Hero_Level_Req()
	gg_trg_Update_Hero_Level_Req = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Update_Hero_Level_Req, EVENT_PLAYER_HERO_LEVEL)
	TriggerAddCondition(gg_trg_Update_Hero_Level_Req, Condition(Trig_Update_Hero_Level_ReqConditions))
	TriggerAddAction(gg_trg_Update_Hero_Level_Req, Trig_Update_Hero_Level_ReqActions)
end

--===========================================================================
-- Trigger: Level up spellbook used
--===========================================================================
function Trig_Level_up_spellbook_usedConditions()
	return ((IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and ((GetItemTypeId(GetManipulatedItem()) == FourCC("I02Y")) or (GetItemTypeId(GetManipulatedItem()) == FourCC("I035")))
end

function Trig_Level_up_spellbook_usedActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	if ((((((((((GetUnitTypeId(GetTriggerUnit()) == FourCC("H00J")) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00F"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00H"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00E"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00G"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00L"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00I"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00A"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00B"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00D"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00C")) then
	else
		DisplayTimedTextToPlayer(GetOwningPlayer(GetTriggerUnit()), 0, 0, 30, "TRIGSTR_5634")
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32, 1)
	if GetItemTypeId(GetManipulatedItem()) == FourCC("I035") then
		SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32, 2)
	end
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, 0)
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = udg_SaveLoad_AbilityCount
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9, udg_SaveLoad_Abilities[bj_forLoopAIndex])
		if GetUnitAbilityLevel(GetTriggerUnit(), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9)) == LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32) then
			SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x8022AA29 + LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9))
			SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) + 1)
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	if LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) == 0 then
		DisplayTimedTextToPlayer(GetOwningPlayer(GetTriggerUnit()), 0, 0, 30, "TRIGSTR_5635")
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	DialogClear(udg_LevelUpSkills_dialog)
	DialogSetMessage(udg_LevelUpSkills_dialog, "Select skill to upgrade - Level " .. I2S(LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32) + 1))
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) - 1
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		DialogAddButtonBJ(udg_LevelUpSkills_dialog, GetAbilityName(LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x8022AA29 + GetForLoopIndexA())))
		udg_LevelUpSkills_dialogBtn[bj_forLoopAIndex] = GetLastCreatedButtonBJ()
		udg_LevelUpSkills_list[bj_forLoopAIndex] = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x8022AA29 + bj_forLoopAIndex)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	DialogAddButtonBJ(udg_LevelUpSkills_dialog, "TRIGSTR_5632")
	udg_LevelUpSkills_cancel = GetLastCreatedButtonBJ()
	DialogDisplayBJ(true, udg_LevelUpSkills_dialog, GetOwningPlayer(GetManipulatingUnit()))
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Level_up_spellbook_used()
	gg_trg_Level_up_spellbook_used = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Level_up_spellbook_used, EVENT_PLAYER_UNIT_USE_ITEM)
	TriggerAddCondition(gg_trg_Level_up_spellbook_used, Condition(Trig_Level_up_spellbook_usedConditions))
	TriggerAddAction(gg_trg_Level_up_spellbook_used, Trig_Level_up_spellbook_usedActions)
end

--===========================================================================
-- Trigger: Level up skill selected
--===========================================================================
function Trig_Level_up_skill_selectedFunc006001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Level_up_skill_selectedFunc006A()
	IncUnitAbilityLevel(GetEnumUnit(), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7), 0xA9CA4AD9))
	DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Items\\AIam\\AIamTarget.mdl", GetEnumUnit(), "origin"))
end

function Trig_Level_up_skill_selectedActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	DialogDisplayBJ(false, udg_LevelUpSkills_dialog, GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_LevelUpSkills_cancel then
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	YDTRIGGER_SET_button(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xED8CDF92, GetClickedButtonBJ())
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9, FourCC("A02S"))
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if LoadButtonHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xED8CDF92) == udg_LevelUpSkills_dialogBtn[bj_forLoopAIndex] then
			SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9, udg_LevelUpSkills_list[bj_forLoopAIndex])
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Level_up_skill_selectedFunc006001002)), Trig_Level_up_skill_selectedFunc006A)
	DestroyGroup(bj_lastCreatedGroup)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Level_up_skill_selected()
	gg_trg_Level_up_skill_selected = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Level_up_skill_selected, udg_LevelUpSkills_dialog)
	TriggerAddAction(gg_trg_Level_up_skill_selected, Trig_Level_up_skill_selectedActions)
end

--===========================================================================
-- Trigger: OrderType
--===========================================================================
--TESH.scrollpos=25
--TESH.alwaysfold=0
-- Trigger: OrderIds
--===========================================================================
--TESH.scrollpos=160
--TESH.alwaysfold=0
-- Trigger: VectorT
--===========================================================================
--TESH.scrollpos=206
--TESH.alwaysfold=0
-- Trigger: UnitDex
--===========================================================================
--TESH.scrollpos=149
--TESH.alwaysfold=0
-- Trigger: Alloc
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: RegisterNativeEvent
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: RegisterPlayerUnitEvent
--===========================================================================
--TESH.scrollpos=8
--TESH.alwaysfold=0
-- Trigger: TimerUtils
--===========================================================================
--TESH.scrollpos=15
--TESH.alwaysfold=0
-- Trigger: Table
--===========================================================================
--TESH.scrollpos=9
--TESH.alwaysfold=0
-- Trigger: PlayerUtils
--===========================================================================
-- Trigger: Unit Event
--===========================================================================
function Trig_Unit_EventActions()
	--  
	-- Functionality credits go to Nestharus (for vJass UnitEvent) and grim001 (for AutoEvents)
	--  
	if udg_DEvAbility == 0 then
		--  
		-- Copy Death Event Ability from Object Editor, then set DEvAbility to it as follows
		--  
		udg_DEvAbility = FourCC("A002")
		--  
		ExecuteFunc("InitDeathEvent")
	end
	if udg_UnitIndexEvent == 1.00 then
		UnitAddAbilityBJ(udg_DEvAbility, udg_UDexUnits[udg_UDex])
		UnitMakeAbilityPermanent(udg_UDexUnits[udg_UDex], true, udg_DEvAbility)
		UnitAddAbilityBJ(udg_DEvAbilityTemp, udg_UDexUnits[udg_UDex])
		udg_DEvBlock[udg_UDex] = true
		udg_IsUnitAlive[udg_UDex] = true
		ExecuteFunc("DEvCheckDeathProxy")
	else
		udg_IsUnitAlive[udg_UDex] = false
		udg_IsUnitReincarnating[udg_UDex] = false
		udg_DEvRemoved[udg_UDex] = false
		if udg_CargoTransportUnit[udg_UDex] ~= nil then
			ExecuteFunc("CEvFireUnload")
		end
		if udg_CargoTransportGroup[udg_UDex] ~= nil then
			DestroyGroup(udg_CargoTransportGroup[udg_UDex])
			udg_CargoTransportGroup[udg_UDex] = nil
		end
	end
end

function CEvFireUnload()
	GroupRemoveUnitSimple(udg_UDexUnits[udg_UDex], udg_CargoTransportGroup[GetUnitUserData(udg_CargoTransportUnit[udg_UDex])])
	if udg_CEvSpecial[udg_UDex] == true then
		udg_CEvSpecial[udg_UDex] = false
		udg_CEvNext[udg_CEvPrev[udg_UDex]] = udg_CEvNext[udg_UDex]
		udg_CEvPrev[udg_CEvNext[udg_UDex]] = udg_CEvPrev[udg_UDex]
		udg_CEvPrev[udg_UDex] = 0
		if udg_CEvNext[0] == 0 then
			PauseTimerBJ(true, udg_CEvUnloadTimer)
		end
	end
	udg_CEvBlock[udg_UDex] = true
	udg_CargoEvent = 0.00
	udg_CargoEvent = 2.00
	udg_CargoEvent = 0.00
	udg_CEvBlock[udg_UDex] = false
	if (not IsUnitLoaded(udg_UDexUnits[udg_UDex]) or IsUnitType(udg_CargoTransportUnit[udg_UDex], UNIT_TYPE_DEAD)) or (GetUnitTypeId(udg_CargoTransportUnit[udg_UDex]) == 0) then
		udg_CargoTransportUnit[udg_UDex] = nil
	end
end

function DEvOnDeath()
	local pdex = udg_UDex
	udg_UDex = GetUnitUserData(GetTriggerUnit())
	if udg_UDex ~= 0 then
		udg_IsUnitAlive[udg_UDex] = false
		udg_DeathEvent = 0.00
		udg_DeathEvent = 1.00
		udg_DeathEvent = 0.00
		if udg_CargoTransportUnit[udg_UDex] ~= nil then
			CEvFireUnload()
		end
	end
	udg_UDex = pdex
	return false
end

function DEvCheckDeath()
	udg_UDex = udg_DEvList[0]
	udg_DEvList[0] = 0
	while true do
		if udg_UDex == 0 then break end
		if udg_DEvBlock[udg_UDex] == true then
			udg_DEvBlock[udg_UDex] = false
		else
			if udg_IsUnitAlive[udg_UDex] == true then
				udg_IsUnitAlive[udg_UDex] = false
				udg_IsUnitReincarnating[udg_UDex] = true
				udg_DeathEvent = 0.50
				udg_DeathEvent = 0.00
			end
		end
		udg_UDex = udg_DEvList[udg_UDex]
	end
end

function DEvCheckDeathProxy()
	if udg_DEvList[0] == 0 then
		TimerStart(udg_DEvTimer, 0, false, DEvCheckDeath)
	end
	udg_DEvList[udg_UDex] = udg_DEvList[0]
	udg_DEvList[0] = udg_UDex
end

function DEvOnOrder()
	local pdex = udg_UDex
	udg_UDex = GetUnitUserData(GetFilterUnit())
	if udg_UDex ~= 0 then
		if GetUnitAbilityLevelSwapped(udg_DEvAbility, udg_UDexUnits[udg_UDex]) == 0 then
			if udg_DEvRemoved[udg_UDex] == false then
				udg_DEvRemoved[udg_UDex] = true
				udg_DeathEvent = 0.00
				udg_DeathEvent = 3.00
				udg_DeathEvent = 0.00
			end
		else
			if udg_IsUnitAlive[udg_UDex] == false then
				udg_IsUnitAlive[udg_UDex] = true
				udg_DeathEvent = 0.00
				udg_DeathEvent = 2.00
				udg_DeathEvent = 0.00
				udg_IsUnitReincarnating[udg_UDex] = false
			else
				if IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_DEAD) then
					if udg_DEvBlock[udg_UDex] == true then
						udg_IsUnitAlive[udg_UDex] = false
						udg_DeathEvent = 0.00
						udg_DeathEvent = 1.00
						udg_DeathEvent = 0.00
					else
						if (udg_CEvSpecial[udg_UDex] == true) and (IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_HERO) == true) then
						else
							DEvCheckDeathProxy()
						end
					end
				else
					if GetUnitAbilityLevelSwapped(udg_DEvAbilityTemp, udg_UDexUnits[udg_UDex]) == 0 then
						UnitAddAbilityBJ(udg_DEvAbilityTemp, udg_UDexUnits[udg_UDex])
						udg_UnitTypeEvent = 0.00
						udg_UnitTypeEvent = 1.00
						udg_UnitTypeEvent = 0.00
					end
				end
			end
		end
		if (((udg_CargoTransportUnit[udg_UDex] ~= nil) and not udg_CEvBlock[udg_UDex]) and not IsUnitLoaded(udg_UDexUnits[udg_UDex])) or IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_DEAD) then
			CEvFireUnload()
		end
	end
	udg_UDex = pdex
	return false
end

function CEvUnloadChecker()
	udg_UDex = udg_CEvNext[0]
	while true do
		if udg_UDex == 0 then break end
		if IsUnitLoadedBJ(udg_UDexUnits[udg_UDex]) == false then
			CEvFireUnload()
		end
		udg_UDex = udg_CEvNext[udg_UDex]
	end
end

function CEvStartChecker()
	if udg_CEvNext[0] == 0 then
		TimerStart(udg_CEvUnloadTimer, 0.03125, true, CEvUnloadChecker)
	end
	udg_CEvSpecial[udg_UDex] = true
	udg_CEvPrev[udg_CEvNext[0]] = udg_UDex
	udg_CEvNext[udg_UDex] = udg_CEvNext[0]
	udg_CEvNext[0] = udg_UDex
end

function CEvOnLoad()
	local pdex = udg_UDex
	local l__udg_TempInteger = 0
	udg_UDex = GetUnitUserData(GetTriggerUnit())
	if udg_UDex ~= 0 then
		if udg_CargoTransportUnit[udg_UDex] ~= nil then
			CEvFireUnload()
		end
		if udg_IsUnitAlive[udg_UDex] == false then
			CEvStartChecker()
		end
		udg_CargoTransportUnit[udg_UDex] = GetTransportUnitBJ()
		l__udg_TempInteger = GetUnitUserData(udg_CargoTransportUnit[udg_UDex])
		if udg_CargoTransportGroup[l__udg_TempInteger] == nil then
			udg_CargoTransportGroup[l__udg_TempInteger] = CreateGroup()
		end
		GroupAddUnitSimple(udg_UDexUnits[udg_UDex], udg_CargoTransportGroup[l__udg_TempInteger])
		udg_CargoEvent = 0.00
		udg_CargoEvent = 1.00
		udg_CargoEvent = 0.00
	end
	udg_UDex = pdex
	return false
end

function CEvOnPause()
	local pdex = udg_UDex
	udg_UDex = GetUnitUserData(GetFilterUnit())
	if ((IsUnitPausedBJ(udg_UDexUnits[udg_UDex]) == true) and (udg_CargoTransportUnit[udg_UDex] ~= nil)) and (udg_CEvSpecial[udg_UDex] == false) then
		CEvStartChecker()
	end
	udg_UDex = pdex
	return false
end

function InitDeathEvent()
	local i = 15
	local p = nil
	local d = CreateTrigger()
	local l = CreateTrigger()
	local t = GetTriggeringTrigger()
	local o = Filter(DEvOnOrder)
	local u = Filter(CEvOnPause)
	TriggerAddCondition(d, Filter(DEvOnDeath))
	TriggerAddCondition(l, Filter(CEvOnLoad))
	while true do
		p = Player(i)
		SetPlayerAbilityAvailable(p, udg_DEvAbility, false)
		SetPlayerAbilityAvailable(p, udg_DEvAbilityTemp, false)
		TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_ORDER, o)
		TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, u)
		TriggerRegisterPlayerUnitEvent(d, p, EVENT_PLAYER_UNIT_DEATH, nil)
		TriggerRegisterPlayerUnitEvent(l, p, EVENT_PLAYER_UNIT_LOADED, nil)
		if i == 0 then break end
		i = i - 1
	end
	d = nil
	l = nil
	o = nil
	p = nil
	t = nil
	u = nil
	DestroyGroup(udg_CargoTransportGroup[0])
	udg_CargoTransportGroup[0] = nil
end

--===========================================================================
function InitTrig_Unit_Event()
	gg_trg_Unit_Event = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_Unit_Event, "udg_UnitIndexEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(gg_trg_Unit_Event, "udg_UnitIndexEvent", EQUAL, 2.00)
	TriggerAddAction(gg_trg_Unit_Event, Trig_Unit_EventActions)
end

--===========================================================================
-- Trigger: VKSetup
--===========================================================================
function Trig_VKSetupActions()
	-- PASTE PLUGINS ON ME!
	-- Set False to turn off the Votekick System
	udg_VKCheck = true
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Votekick Session Time
	-- The duration allowing players to kick the "victim"
	-- Standard: 45
	udg_VKSetup[0] = 60
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Votekick Text Time
	-- The time the text should display on the screen
	-- Standard: 15
	udg_VKSetup[1] = 15
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Votekick All / Allies / Enemies
	-- Allows you kick players depending on force
	-- 0 : You can kick everyone
	-- 1 : You can kick allies only
	-- 2 or greater : You can kick enemies only
	-- Standard: 0
	udg_VKSetup[2] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Show Timer Window
	-- Show the countdown of the "Votekick Session Time"
	-- 0 : Don't show Timer Window
	-- 1 or greater : Show Timer Window
	-- Standard: 1
	udg_VKSetup[3] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Show Messages
	-- This can enable / disable all text displayed by the system
	-- 0 : Disable Messages
	-- 1 or greater : Enable Messages
	-- Standard: 1
	udg_VKSetup[4] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Kick Requirements
	-- "Yes Votes" has to be higher then or equal to "No Votes" + "Kick Requirements" to preform the kick
	-- Example 1 : Kick Requirements = 1 | Yes = 2 | No = 1 | Kick = YES
	-- Example 2 : Kick Requirements = 2 | Yes = 2 | No = 1 | Kick = NO
	-- Example 3 : Kick Requirements = 1 | Yes = 2 | No = 2 | Kick = NO
	-- Example 4 : Kick Requirements = 5 | Yes = 4 | No = 0 | Kick = NO
	-- Standard: 1
	udg_VKSetup[5] = 6
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Secret Voting / Multiboard
	-- 0 : Multiboard will not be displayed; Amount of votes will not be revealed before the end of the votekick session
	-- 1 or greater : Multiboard will be displayed; Amount of votes will be revealed trough the votekick session
	-- Standard: 1
	udg_VKSetup[6] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Force Kick
	-- The Player #Number that can force / instant kick other players, without checking the conditions
	-- Example 1 : Force Kick = 1 | Player 1 can preform Force Kick
	-- Example 2 : Force Kick = 11 | Player 11 can preform Force Kick
	-- Example 3 : Force Kick = 0 | Nobody can preform Force Kick
	-- Standard: 0
	udg_VKSetup[7] = 0
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Abort / Stop / Cancel
	-- The Player #Number that can use the -stop / -abort / -cancel commands to abort the current votekick session
	-- Example 1 : Abort / Stop / Cancel = 1 | Player 1 can preform votekick Aborts
	-- Example 2 : Abort / Stop / Cancel = 11 | Player 11 can preform votekick Aborts
	-- Example 3 : Abort / Stop / Cancel = 0 | Nobody can preform votekick Aborts
	-- Standard: 1 (Player #1)
	udg_VKSetup[8] = 0
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Anonymous Voting
	-- 0 : The votes will only be revealed to players that can read your text message
	-- 1 or greater : The votes will be revealed to everyone
	-- Standard: 1
	udg_VKSetup[9] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Playing Players
	-- The number of players starting from 1 to chosen number that can be kicked
	-- Example 1 : You got all 12 slots in use | Player 6 & 12 is computers | You don't want to kick those computers | Set Playing Players = 11 and Unkickable Players = 6
	-- Max Limit: 12
	-- Standard: 8 (8 Players)
	udg_VKSetup[10] = 7
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Unkickable Players
	-- Allow you to make player # 1-9 unkickable
	-- Example 1 : You got all 12 slots in use | Player 6 & 12 is computers | You don't want to kick those computers | Set Playing Players = 11 and Unkickable Players = 6
	-- Max Length: 9
	-- Standard: 1458 (Player #1, Player #4, Player #5 and Player #8)
	udg_VKSetup[11] = 89
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Kicked Players Units
	-- 0 : Keep all units owned by kicked players
	-- 1 or greater : Remove all units owned by kicked players
	-- Standard: 1
	udg_VKSetup[12] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Other Commands
	-- This displays a message that the entered command was invaild
	-- 0 : Does not display the error message
	-- 1 or greater : Display the error message
	-- NOTE: If you have other commands starting on "-" set this to "0"
	-- Standard: 1
	udg_VKSetup[13] = 0
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Player Votes
	-- The amount of votes every player can use during each votekick session
	-- Standard: 1
	udg_VKSetup[14] = 1
	-- Colors
	-- Every player got 10 custom strings you can use to kick them
	-- From 10-19 is for player 1 (Red) | From 20-29 is for player 2 (Blue)...
	-- All strings are allowed for use, not just colors
	udg_VKColors[10] = "red"
	udg_VKColors[20] = "blue"
	udg_VKColors[21] = "aqua"
	udg_VKColors[30] = "teal"
	udg_VKColors[40] = "purple"
	udg_VKColors[41] = "violet"
	udg_VKColors[50] = "yellow"
	udg_VKColors[60] = "orange"
	udg_VKColors[70] = "green"
	udg_VKColors[71] = "lime"
	udg_VKColors[80] = "pink"
	udg_VKColors[90] = "gray"
	udg_VKColors[91] = "grey"
	udg_VKColors[100] = "light blue"
	udg_VKColors[101] = "lightblue"
	udg_VKColors[102] = "lb"
	udg_VKColors[110] = "dark green"
	udg_VKColors[111] = "darkgreen"
	udg_VKColors[112] = "dg"
	udg_VKColors[120] = "brown"
end

--===========================================================================
function InitTrig_VKSetup()
	gg_trg_VKSetup = CreateTrigger()
	TriggerAddAction(gg_trg_VKSetup, Trig_VKSetupActions)
end

--===========================================================================
-- Trigger: VKRefresh
--===========================================================================
function Trig_VKRefreshActions()
	udg_VKSetup[5] = 0
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			udg_VKSetup[5] = udg_VKSetup[5] + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_VKRefresh()
	gg_trg_VKRefresh = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_VKRefresh, 60.00)
	TriggerAddAction(gg_trg_VKRefresh, Trig_VKRefreshActions)
end

--===========================================================================
-- Trigger: VKCommands
--===========================================================================
function Trig_VKCommandsActions()
	-- PASTE PLUGINS ON ME!
	if (udg_VKCheck == true) and (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "kick ") then
		bj_forLoopBIndex = GetConvertedPlayerId(GetTriggerPlayer()) * 10
		bj_forLoopBIndexEnd = (GetConvertedPlayerId(GetTriggerPlayer()) * 10) + 9
		while true do
			if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
			if ((SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetConvertedPlayerId(GetTriggerPlayer()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(GetTriggerPlayer()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()]) then
				if udg_VKSetup[4] >= 1 then
					udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
					DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3865")
					DestroyForce(udg_TempForce)
				end
				return
			else
				bj_forLoopAIndex = 1
				bj_forLoopAIndexEnd = udg_VKSetup[10]
				while true do
					if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
					if udg_VKSetup[7] == GetConvertedPlayerId(GetTriggerPlayer()) then
						bj_forLoopBIndex = GetForLoopIndexA() * 10
						bj_forLoopBIndexEnd = (GetForLoopIndexA() * 10) + 9
						while true do
							if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
							if (GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (((SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(ConvertedPlayer(GetForLoopIndexA()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetForLoopIndexA()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()])) then
								CustomDefeatBJ(ConvertedPlayer(GetForLoopIndexA()), "TRIGSTR_3861")
								if udg_VKSetup[4] >= 1 then
									udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
									DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The player|r " .. (GetPlayerName(ConvertedPlayer(GetForLoopIndexA())) .. " |cffffff00has been kicked.|r"))
									DestroyForce(udg_TempForce)
								end
								return
							else
								if GetForLoopIndexA() == udg_VKSetup[10] then
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3860")
										DestroyForce(udg_TempForce)
									end
									return
								end
							end
							bj_forLoopBIndex = bj_forLoopBIndex + 1
						end
					else
						if udg_VKSetup[2] == 0 then
							udg_VKAble = true
						else
							if udg_VKSetup[2] == 1 then
								udg_VKAble = IsPlayerAlly(GetTriggerPlayer(), ConvertedPlayer(GetForLoopIndexA()))
							else
								udg_VKAble = IsPlayerEnemy(GetTriggerPlayer(), ConvertedPlayer(GetForLoopIndexA()))
							end
						end
						bj_forLoopBIndex = GetForLoopIndexA() * 10
						bj_forLoopBIndexEnd = (GetForLoopIndexA() * 10) + 9
						while true do
							if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
							if (((((((((((udg_VKAble == true) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 1, 1)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 2, 2)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 3, 3)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 4, 4)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 5, 5)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 6, 6)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 7, 7)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 8, 8)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 9, 9)))) and (GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING)) and (((SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetForLoopIndexA())) or (SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))) or (SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()])) then
								udg_VKCheck = false
								udg_VKPlayers[0] = GetTriggerPlayer()
								udg_VKPlayers[1] = ConvertedPlayer(GetForLoopIndexA())
								udg_VKVotes[0] = udg_VKSetup[14]
								udg_VKVotes[1] = 0
								udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] = udg_VKSetup[14]
								udg_VKVoted[GetForLoopIndexA()] = udg_VKSetup[14] + 1
								if udg_VKSetup[6] >= 1 then
									CreateMultiboardBJ(1, 2, "Kick player: " .. GetPlayerName(udg_VKPlayers[1]))
									udg_VKMultiboard = GetLastCreatedMultiboard()
									-- Row 1
									YDWEMultiboardSetItemStyleBJNull(udg_VKMultiboard, 1, 1, true, false)
									YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard, 1, 1, "TRIGSTR_3863")
									-- Row 2
									YDWEMultiboardSetItemStyleBJNull(udg_VKMultiboard, 1, 2, true, false)
									YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard, 1, 2, "TRIGSTR_3864")
								end
								StartTimerBJ(udg_VKTime, false, I2R(udg_VKSetup[0]))
								udg_VKTime = GetLastCreatedTimerBJ()
								if udg_VKSetup[3] >= 1 then
									CreateTimerDialogBJ(udg_VKTime, "Kick " .. (GetPlayerName(udg_VKPlayers[1]) .. ":"))
									udg_VKTimeWindow = GetLastCreatedTimerDialogBJ()
								end
								if udg_VKSetup[4] >= 1 then
									udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
									DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Player|r " .. (GetPlayerName(GetTriggerPlayer()) .. (" |cffffff00has started a kick session on player|r " .. (GetPlayerName(udg_VKPlayers[1]) .. "."))))
									DestroyForce(udg_TempForce)
								end
								return
							else
								if GetForLoopIndexA() == udg_VKSetup[10] then
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3862")
										DestroyForce(udg_TempForce)
									end
									return
								end
							end
							bj_forLoopBIndex = bj_forLoopBIndex + 1
						end
					end
					bj_forLoopAIndex = bj_forLoopAIndex + 1
				end
			end
			bj_forLoopBIndex = bj_forLoopBIndex + 1
		end
	else
		if (GetPlayerName(GetTriggerPlayer()) == "ORPGamer") and (((SubStringBJ(GetEventPlayerChatString(), 2, 5) == "stop") or (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "abort")) or (SubStringBJ(GetEventPlayerChatString(), 2, 7) == "cancel")) then
			PauseTimerBJ(true, udg_VKTime)
			if udg_VKSetup[3] >= 1 then
				DestroyTimerDialog(udg_VKTimeWindow)
			end
			if udg_VKSetup[6] >= 1 then
				DestroyMultiboard(udg_VKMultiboard)
			end
			udg_VKCheck = true
			if udg_VKSetup[4] >= 1 then
				udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
				DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3873")
				DestroyForce(udg_TempForce)
			end
			return
		else
			if ((SubStringBJ(GetEventPlayerChatString(), 2, 5) == "stop") or (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "abort")) or (SubStringBJ(GetEventPlayerChatString(), 2, 7) == "cancel") then
				if GetTriggerPlayer() == ConvertedPlayer(udg_VKSetup[8]) then
					if udg_VKSetup[4] >= 1 then
						udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
						DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3867")
						DestroyForce(udg_TempForce)
					end
				else
					if udg_VKSetup[4] >= 1 then
						udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
						DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3866")
						DestroyForce(udg_TempForce)
					end
				end
				return
			else
				if ((udg_VKCheck == false) and (SubStringBJ(GetEventPlayerChatString(), 2, 4) == "yes")) and (udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] < udg_VKSetup[14]) then
					udg_VKVotes[0] = udg_VKVotes[0] + 1
					udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] = udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] + 1
					if udg_VKSetup[6] >= 1 then
						CreateMultiboardBJ(1, 1, "|cff00ff00Yes|r: " .. I2S(udg_VKVotes[0]))
					end
					if udg_VKSetup[4] >= 1 then
						if udg_VKSetup[9] >= 1 then
							udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
							DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Player|r " .. (GetPlayerName(GetTriggerPlayer()) .. " |cffffff00has voted:|r |cff00ff00Yes|r"))
							DestroyForce(udg_TempForce)
						else
							udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
							DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3872")
							DestroyForce(udg_TempForce)
						end
					end
					return
				else
					if ((udg_VKCheck == false) and (SubStringBJ(GetEventPlayerChatString(), 2, 3) == "no")) and (udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] < udg_VKSetup[14]) then
						udg_VKVotes[1] = udg_VKVotes[1] + 1
						udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] = udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] + 1
						if udg_VKSetup[6] >= 1 then
							CreateMultiboardBJ(1, 2, "|cffff0000No|r: " .. I2S(udg_VKVotes[1]))
						end
						if udg_VKSetup[4] >= 1 then
							if udg_VKSetup[9] >= 1 then
								udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
								DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Player|r " .. (GetPlayerName(GetTriggerPlayer()) .. " |cffffff00has voted:|r |cffff0000No|r"))
								DestroyForce(udg_TempForce)
							else
								udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
								DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3871")
								DestroyForce(udg_TempForce)
							end
						end
						return
					else
						if (SubStringBJ(GetEventPlayerChatString(), 2, 4) == "yes") or (SubStringBJ(GetEventPlayerChatString(), 2, 3) == "no") then
							if udg_VKCheck == false then
								if udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] == udg_VKSetup[14] then
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3869")
										DestroyForce(udg_TempForce)
									end
								else
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3868")
										DestroyForce(udg_TempForce)
									end
								end
							else
								if udg_VKSetup[4] >= 1 then
									udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
									DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3870")
									DestroyForce(udg_TempForce)
								end
							end
							return
						end
					end
				end
			end
		end
	end
	if ((udg_VKSetup[4] >= 1) and (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "kick ")) and (udg_VKCheck == false) then
		udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
		DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3875")
		DestroyForce(udg_TempForce)
	else
		if (udg_VKSetup[4] >= 1) and (udg_VKSetup[13] >= 1) then
			udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3874")
			DestroyForce(udg_TempForce)
		end
	end
end

--===========================================================================
function InitTrig_VKCommands()
	gg_trg_VKCommands = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(6), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(7), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(8), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(9), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(10), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(11), "-", false)
	TriggerAddAction(gg_trg_VKCommands, Trig_VKCommandsActions)
end

--===========================================================================
-- Trigger: VKEndKick
--===========================================================================
function Trig_VKEndKickFunc004Func004Func002002()
	RemoveUnit(GetEnumUnit())
end

function Trig_VKEndKickActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 12
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_VKVoted[GetForLoopIndexA()] = 0
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	if udg_VKSetup[3] >= 1 then
		DestroyTimerDialog(udg_VKTimeWindow)
	end
	if udg_VKSetup[6] >= 1 then
		DestroyMultiboard(udg_VKMultiboard)
	end
	if udg_VKVotes[0] == (udg_VKSetup[5] - 1) then
		CustomDefeatBJ(udg_VKPlayers[1], "TRIGSTR_3876")
		if udg_VKSetup[12] >= 1 then
			udg_TempGroup = YDWEGetUnitsOfPlayerMatchingNull(udg_VKPlayers[1], nil)
			ForGroupBJ(udg_TempGroup, Trig_VKEndKickFunc004Func004Func002002)
			DestroyGroup(udg_TempGroup)
		end
		if udg_VKSetup[4] >= 1 then
			udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The player|r " .. (GetPlayerName(udg_VKPlayers[1]) .. " |cffffff00has been kicked.|r"))
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cff00ff00Yes|r: " .. ((I2S(udg_VKVotes[0]) .. " | ") .. ("|cffff0000No|r: " .. (I2S(udg_VKVotes[1]) .. (" + " .. I2S(udg_VKSetup[5]))))))
			DestroyForce(udg_TempForce)
		end
	else
		if udg_VKSetup[4] >= 1 then
			udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The player|r " .. (GetPlayerName(udg_VKPlayers[1]) .. " |cffffff00was not kicked.|r"))
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cff00ff00Yes|r: " .. ((I2S(udg_VKVotes[0]) .. " | ") .. ("|cffff0000No|r: " .. (I2S(udg_VKVotes[1]) .. (" + " .. I2S(udg_VKSetup[5]))))))
			DestroyForce(udg_TempForce)
		end
	end
	udg_VKCheck = true
end

--===========================================================================
function InitTrig_VKEndKick()
	gg_trg_VKEndKick = CreateTrigger()
	TriggerRegisterTimerExpireEvent(gg_trg_VKEndKick, udg_VKTime)
	TriggerAddAction(gg_trg_VKEndKick, Trig_VKEndKickActions)
end

--===========================================================================
-- Trigger: Human0 Stunning blow
--===========================================================================
function Trig_Human0_Stunning_blowConditions()
	return GetSpellAbilityId() == FourCC("A005")
end

function Trig_Human0_Stunning_blowActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	-- //////////
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181, GetSpellTargetUnit())
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x15534168, BlzGetUnitArmor(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648, I2R(GetUnitAbilityLevel(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), GetSpellAbilityId())))
	-- //////////
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x15534168))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF, 10.00 + (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * 0.00))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E))
	-- //////////
	PK_DE_DamageTarget(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181), LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F), udg_type_physical, ATTACK_TYPE_MELEE, WEAPON_TYPE_WHOKNOWS, false)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Human0_Stunning_blow()
	gg_trg_Human0_Stunning_blow = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Human0_Stunning_blow, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Human0_Stunning_blow, Condition(Trig_Human0_Stunning_blowConditions))
	TriggerAddAction(gg_trg_Human0_Stunning_blow, Trig_Human0_Stunning_blowActions)
end

--===========================================================================
-- Trigger: Elf0 Mana Strike
--===========================================================================
function Trig_Elf0_Mana_StrikeConditions()
	return GetSpellAbilityId() == FourCC("A01S")
end

function Trig_Elf0_Mana_StrikeActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	-- //////////
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181, GetSpellTargetUnit())
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x2D9B99E2, UnitAverageAttackDamage(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648, I2R(GetUnitAbilityLevel(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), GetSpellAbilityId())))
	-- //////////
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x2D9B99E2))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF, 1.75 + (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * 0.25))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E))
	-- //////////
	PK_DE_DamageTarget(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181), LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F), udg_type_physical, ATTACK_TYPE_MELEE, WEAPON_TYPE_WHOKNOWS, false)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Elf0_Mana_Strike()
	gg_trg_Elf0_Mana_Strike = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Elf0_Mana_Strike, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Elf0_Mana_Strike, Condition(Trig_Elf0_Mana_StrikeConditions))
	TriggerAddAction(gg_trg_Elf0_Mana_Strike, Trig_Elf0_Mana_StrikeActions)
end

--===========================================================================
-- Trigger: Elf0 Nature Strike
--===========================================================================
function Trig_Elf0_Nature_StrikeConditions()
	return GetSpellAbilityId() == FourCC("A003")
end

function Trig_Elf0_Nature_StrikeFunc021T()
	PK_DE_DamageTarget(LoadUnitHandle(YDLOC, GetHandleId(GetExpiredTimer()), 0xC303079D), LoadUnitHandle(YDLOC, GetHandleId(GetExpiredTimer()), 0x312C4181), LoadReal(YDLOC, GetHandleId(GetExpiredTimer()), 0x9DF2862F), udg_type_elemental, ATTACK_TYPE_NORMAL, WEAPON_TYPE_WHOKNOWS, false)
end

function Trig_Elf0_Nature_StrikeActions()
	local ydl_timer = nil
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	-- //////////
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181, GetSpellTargetUnit())
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x2D297D87, I2R(GetHeroStr(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), true)))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9ABDB814, I2R(GetHeroAgi(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), true)))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x57259F3B, I2R(GetHeroInt(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), true)))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9B34A336, LoadReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x7A49924C))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648, I2R(GetUnitAbilityLevel(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), GetSpellAbilityId())))
	-- //////////
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x2D297D87) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9ABDB814)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x2D297D87))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF, 1.00 + (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * 0.00))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1703458A, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1703458A) * (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9B34A336) + 1.00))
	-- //////////
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF415B620, PK_DistanceBetween(GetWidgetX(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181)), GetWidgetY(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181)), GetWidgetX(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181)), GetWidgetY(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181))))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xFB6E8B46, 800.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x6B54C545, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF415B620) / LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xFB6E8B46))
	ydl_timer = CreateTimer()
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(ydl_timer), 0x312C4181, LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181))
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(ydl_timer), 0xC303079D, LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D))
	SaveReal(YDLOC, GetHandleId(ydl_timer), 0x9DF2862F, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F))
	TimerStart(ydl_timer, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x6B54C545), false, Trig_Elf0_Nature_StrikeFunc021T)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
	ydl_timer = nil
end

--===========================================================================
function InitTrig_Elf0_Nature_Strike()
	gg_trg_Elf0_Nature_Strike = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Elf0_Nature_Strike, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Elf0_Nature_Strike, Condition(Trig_Elf0_Nature_StrikeConditions))
	TriggerAddAction(gg_trg_Elf0_Nature_Strike, Trig_Elf0_Nature_StrikeActions)
end

--===========================================================================
function InitCustomTriggers()
	InitTrig_RainInForest()
	InitTrig_PustoshWater()
	InitTrig_NecromsSpell()
	InitTrig_TeleporterAnimation()
	InitTrig_PetsStayNear()
	InitTrig_SaveLoad_Horse()
	InitTrig_DundeonCircles()
	InitTrig_Introduction_Info()
	InitTrig_Info_board_content()
	udg_Hash = InitHashtableBJ()
	InitTrig_Players_multiboard_init()
	InitTrig_Players_multiboard_update()
	InitTrig_ORPGamer()
	InitTrig_Gold()
	InitTrig_Heal()
	InitTrig_ms()
	InitTrig_fog()
	InitTrig_foggy()
	InitTrig_roll()
	InitTrig_delete_item()
	InitTrig_clear()
	InitTrig_zoom()
	InitTrig_time_loop()
	InitTrig_time()
	InitTrig_gameinfo()
	InitTrig_siucide()
	InitTrig_Difficulty_Init()
	InitTrig_Difficulty_Loop()
	InitTrig_Difficulty_Set()
	InitTrig_Party()
	InitTrig_Friendly_fire()
	InitTrig_Leave()
	InitTrig_MagTmiSkill1()
	InitTrig_Padshii_1_skill()
	InitTrig_Padshii_2_skill_animation()
	InitTrig_Padshii_2_skill_stance()
	InitTrig_Padshii_2_skill_attack()
	InitTrig_Padshii_3_skill_animation()
	InitTrig_Padshii_3_skill_add()
	InitTrig_Padshii_3_skill_add2()
	InitTrig_VolwebnicaSkill1()
	InitTrig_HElf0_Magic()
	InitTrig_HElf0_Heal()
	InitTrig_Shaman1_Lightning_Strike()
	InitTrig_Spawn_Souls()
	InitTrig_Pick_Human()
	InitTrig_Pick_Orc()
	InitTrig_Pick_MageElf()
	InitTrig_Pick_Elf()
	InitTrig_Proff_1_Setup()
	InitTrig_Proff_1_Get()
	InitTrig_Proff1_Sham()
	InitTrig_Proff1_DarkMag()
	InitTrig_Proff1_Knight()
	InitTrig_Proff1_Volshenica()
	InitTrig_Proff1_Gonec()
	InitTrig_Proff1_Archer()
	InitTrig_Proff1_CURSED()
	InitTrig_Proff1_BDruid()
	InitTrig_Proff1_Mage()
	InitTrig_Proff1_Druid()
	InitTrig_Respawn()
	InitTrig_PetToggleShow()
	InitTrig_PetTPNear()
	InitTrig_PetFollow()
	InitTrig_PetAfraidAttack()
	InitTrig_PetAfraidAttaced()
	InitTrig_PetAfraidCast()
	InitTrig_PetSyncHP()
	InitTrig_PetPotions()
	InitTrig_PetTPTown()
	InitTrig_PetLevel()
	InitTrig_PetHeroDead()
	InitTrig_Setup_System()
	InitTrig_Setup_Quests_QMarks()
	InitTrig_Setup_Quests_1_to_10()
	InitTrig_Setup_Quests_11_to_20()
	InitTrig_Quest_1_wolf()
	InitTrig_Quest_2_wolf()
	InitTrig_Quest_3_wolf()
	InitTrig_Quest_4_beorn()
	InitTrig_Quest_4_beorn_Old()
	InitTrig_Quest_4_beorn_add()
	InitTrig_Quest_5_beorn()
	InitTrig_Quest_5_beorn_Old()
	InitTrig_Quest_5_beorn_action()
	InitTrig_Quest_6_beorn()
	InitTrig_Quest_6_beorn_Old()
	InitTrig_Quest_7_Amatista()
	InitTrig_Quest_7_Amatista_Old()
	InitTrig_Quest_8_Poison()
	InitTrig_Quest_8_Poison_Old()
	InitTrig_Quest_9_Noaru_prt_1()
	InitTrig_Quest_9_Noaru_prt_1_Old()
	InitTrig_Quest_9_Noaru_prt_2()
	InitTrig_Quest_9_Noaru_prt_3()
	InitTrig_Quest_10_Sovuhi_Energy()
	InitTrig_Quest_10_Sovuhi_Energy_Old()
	InitTrig_Quest_11_Sovuhi_Rage()
	InitTrig_Quest_11_Sovuhi_Rage_Old()
	InitTrig_Quest_onKill()
	InitTrig_OpenGates()
	InitTrig_SecretAdd()
	InitTrig_Azus()
	InitTrig_AzusBuff()
	InitTrig_Vulfern()
	InitTrig_Vulfern1()
	InitTrig_Bernaoz()
	InitTrig_Bernaoz2()
	InitTrig_TaroZulagStart()
	InitTrig_TaroZulagStart1()
	InitTrig_TaroZulagStart2()
	InitTrig_TaroZulagDead()
	InitTrig_TaroAddsGo()
	InitTrig_AmatistaInstEnter()
	InitTrig_AmatistaInst_EVADE()
	InitTrig_AmatistaInst_onLeave()
	InitTrig_AmatistaInst_onDied()
	InitTrig_AmatistaBegin()
	InitTrig_AmatistaDead()
	InitTrig_Amatista_LS_effect()
	InitTrig_Amatista_LS_chance()
	InitTrig_Amatista_LS_ended()
	InitTrig_Amatista_egg_runTimer()
	InitTrig_Amatista_egg_goToLoop()
	InitTrig_Amatista_egg_cameToEggSpawn()
	InitTrig_Amatista_egg_create()
	InitTrig_Amatista_egg_spawnSpiders()
	InitTrig_Amatista_egg_died()
	InitTrig_Amatista_goToCenter()
	InitTrig_AmatistaShakle()
	InitTrig_AmatistaPoison()
	InitTrig_SovuhInstEnter()
	InitTrig_SovuhInstLeave()
	InitTrig_SovuhEnter()
	InitTrig_Sovuh_EVADE()
	InitTrig_Sovuh_onLeave()
	InitTrig_Sovuh_onDied()
	InitTrig_SovuhBegin()
	InitTrig_SovuhDead()
	InitTrig_SovuhSkillsTPLoop()
	InitTrig_SovuhSkillsTP()
	InitTrig_SovuhSkillsSovaLoop()
	InitTrig_SovuhSkillsSova1()
	InitTrig_SovuhSkillsSova2()
	InitTrig_SovuhSkillsSova3()
	InitTrig_SovuhSkillsSova4()
	InitTrig_SovuhSkillsSova5()
	InitTrig_SovuhSkillsSovaEnd()
	InitTrig_SovuhSkillsSovaCreate()
	InitTrig_SovuhSkillsSovaKill()
	InitTrig_SovuhSkillsUltimate()
	InitTrig_SovuhSkillsUltimate1()
	InitTrig_SovuhBomb()
	InitTrig_EnterOvo()
	InitTrig_ovo7run1()
	InitTrig_ovo7run2()
	InitTrig_ovo7run3()
	InitTrig_ovo7run4()
	InitTrig_ovo7run5()
	InitTrig_ovo7run6()
	InitTrig_ovo7run7()
	InitTrig_ovo7runSkills()
	InitTrig_OvoSkills()
	--Function not found: call InitTrig_Inventory()
	--Function not found: call InitTrig_Inventory_Bags()
	--Function not found: call InitTrig_Inventory_Full_Inventory_Order()
	--Function not found: call InitTrig_Inventory_StackConfig()
	--Function not found: call InitTrig_Inventory_SplitConfig()
	InitTrig_Trophy()
	InitTrig_IDBSetup()
	InitTrig_IDBInit()
	InitTrig_IDSetup()
	InitTrig_IDInit()
	InitTrig_GoldCoin()
	InitTrig_Set_Setup()
	InitTrig_ISS_Initialization()
	InitTrig_ISS_System()
	InitTrig_CodeGen_Init()
	InitTrig_CodeGen_Save()
	InitTrig_CodeGen_Load()
	InitTrig_Exp_Init()
	InitTrig_Exp_onDie_Lisener()
	InitTrig_Bound_Setup()
	InitTrig_Bound_onPickup()
	InitTrig_Bound_onShopBuy()
	InitTrig_Item_Lvl()
	InitTrig_Items_Classes()
	InitTrig_Items_Hero_Classes()
	InitTrig_Items_Hero_Classes_Get()
	InitTrig_SP_Init()
	InitTrig_onSpellPower()
	InitTrig_onHealPower()
	InitTrig_Respmob_start()
	InitTrig_Respmob_start_resp_pleer()
	InitTrig_Respmob_start_game_pleer()
	InitTrig_Respmob_avtostart()
	InitTrig_Respmob_units_life()
	InitTrig_Respmob_dead()
	InitTrig_Respmob_life()
	InitTrig_Respmob_gametime()
	InitTrig_Resb_RB_Lisener()
	InitTrig_Resp_Wolfern()
	InitTrig_Resp_Bernaoz()
	InitTrig_Resp_Tarozulag()
	InitTrig_Initialize_Recipes()
	--Function not found: call InitTrig_Recipe_Engine()
	InitTrig_Teleport_Init()
	InitTrig_Teleport_Great_Forest_dialog()
	InitTrig_Teleport_Great_Forest_move()
	InitTrig_Teleport_Middlestone_dialog()
	InitTrig_Teleport_Middlestone_move()
	InitTrig_Teleport_Loading_dialog()
	InitTrig_Teleport_Loading_move()
	InitTrig_Teleport_IceHills_dialog()
	InitTrig_Teleport_IceHills_move()
	InitTrig_Configuration()
	InitTrig_Damage_Event()
	InitTrig_After_Damage_Event()
	InitTrig_Heal_Configuration()
	InitTrig_Heal_Check_Loop()
	InitTrig_Heal_Add_Unit()
	InitTrig_Heal_Remove_Unit()
	InitTrig_On_Heal()
	InitTrig_Heal_Unit()
	InitTrig_Heal_Adjust_On_Damage()
	InitTrig_Heal_Adjust_After_Damage()
	InitTrig_Update_Hero_Level_Req()
	InitTrig_Level_up_spellbook_used()
	InitTrig_Level_up_skill_selected()
	--Function not found: call InitTrig_OrderType()
	--Function not found: call InitTrig_OrderIds()
	--Function not found: call InitTrig_VectorT()
	--Function not found: call InitTrig_UnitDex()
	--Function not found: call InitTrig_Alloc()
	--Function not found: call InitTrig_RegisterNativeEvent()
	--Function not found: call InitTrig_RegisterPlayerUnitEvent()
	--Function not found: call InitTrig_TimerUtils()
	--Function not found: call InitTrig_Table()
	--Function not found: call InitTrig_PlayerUtils()
	InitTrig_Unit_Event()
	InitTrig_VKSetup()
	InitTrig_VKRefresh()
	InitTrig_VKCommands()
	InitTrig_VKEndKick()
	InitTrig_Human0_Stunning_blow()
	InitTrig_Elf0_Mana_Strike()
	InitTrig_Elf0_Nature_Strike()
end

--===========================================================================
function RunInitializationTriggers()
	ConditionalTriggerExecute(gg_trg_PustoshWater)
	ConditionalTriggerExecute(gg_trg_SaveLoad_Horse)
	ConditionalTriggerExecute(gg_trg_DundeonCircles)
	ConditionalTriggerExecute(gg_trg_Introduction_Info)
	ConditionalTriggerExecute(gg_trg_Info_board_content)
	ConditionalTriggerExecute(gg_trg_Spawn_Souls)
	ConditionalTriggerExecute(gg_trg_Proff_1_Setup)
	ConditionalTriggerExecute(gg_trg_SecretAdd)
	ConditionalTriggerExecute(gg_trg_IDBSetup)
	ConditionalTriggerExecute(gg_trg_IDSetup)
	ConditionalTriggerExecute(gg_trg_Set_Setup)
	ConditionalTriggerExecute(gg_trg_ISS_Initialization)
	ConditionalTriggerExecute(gg_trg_CodeGen_Init)
	ConditionalTriggerExecute(gg_trg_Exp_Init)
	ConditionalTriggerExecute(gg_trg_Bound_Setup)
	ConditionalTriggerExecute(gg_trg_Items_Hero_Classes)
	ConditionalTriggerExecute(gg_trg_SP_Init)
	ConditionalTriggerExecute(gg_trg_Respmob_start)
	ConditionalTriggerExecute(gg_trg_Initialize_Recipes)
	ConditionalTriggerExecute(gg_trg_Recipe_Engine)
	ConditionalTriggerExecute(gg_trg_Configuration)
	ConditionalTriggerExecute(gg_trg_Heal_Configuration)
	ConditionalTriggerExecute(gg_trg_VKSetup)
end

--***************************************************************************
--*
--*  Players
--*
--***************************************************************************
function InitCustomPlayerSlots()
	-- Player 0
	SetPlayerStartLocation(Player(0), 0)
	ForcePlayerStartLocation(Player(0), 0)
	SetPlayerColor(Player(0), ConvertPlayerColor(0))
	SetPlayerRacePreference(Player(0), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(0), false)
	SetPlayerController(Player(0), MAP_CONTROL_USER)
	-- Player 1
	SetPlayerStartLocation(Player(1), 1)
	ForcePlayerStartLocation(Player(1), 1)
	SetPlayerColor(Player(1), ConvertPlayerColor(1))
	SetPlayerRacePreference(Player(1), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(1), false)
	SetPlayerController(Player(1), MAP_CONTROL_USER)
	-- Player 2
	SetPlayerStartLocation(Player(2), 2)
	ForcePlayerStartLocation(Player(2), 2)
	SetPlayerColor(Player(2), ConvertPlayerColor(2))
	SetPlayerRacePreference(Player(2), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(2), false)
	SetPlayerController(Player(2), MAP_CONTROL_USER)
	-- Player 3
	SetPlayerStartLocation(Player(3), 3)
	ForcePlayerStartLocation(Player(3), 3)
	SetPlayerColor(Player(3), ConvertPlayerColor(3))
	SetPlayerRacePreference(Player(3), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(3), false)
	SetPlayerController(Player(3), MAP_CONTROL_USER)
	-- Player 4
	SetPlayerStartLocation(Player(4), 4)
	ForcePlayerStartLocation(Player(4), 4)
	SetPlayerColor(Player(4), ConvertPlayerColor(4))
	SetPlayerRacePreference(Player(4), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(4), false)
	SetPlayerController(Player(4), MAP_CONTROL_USER)
	-- Player 5
	SetPlayerStartLocation(Player(5), 5)
	ForcePlayerStartLocation(Player(5), 5)
	SetPlayerColor(Player(5), ConvertPlayerColor(5))
	SetPlayerRacePreference(Player(5), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(5), false)
	SetPlayerController(Player(5), MAP_CONTROL_USER)
	-- Player 6
	SetPlayerStartLocation(Player(6), 6)
	ForcePlayerStartLocation(Player(6), 6)
	SetPlayerColor(Player(6), ConvertPlayerColor(6))
	SetPlayerRacePreference(Player(6), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(6), false)
	SetPlayerController(Player(6), MAP_CONTROL_USER)
	-- Player 8
	SetPlayerStartLocation(Player(8), 7)
	ForcePlayerStartLocation(Player(8), 7)
	SetPlayerColor(Player(8), ConvertPlayerColor(8))
	SetPlayerRacePreference(Player(8), RACE_PREF_NIGHTELF)
	SetPlayerRaceSelectable(Player(8), false)
	SetPlayerController(Player(8), MAP_CONTROL_NEUTRAL)
	-- Player 9
	SetPlayerStartLocation(Player(9), 8)
	ForcePlayerStartLocation(Player(9), 8)
	SetPlayerColor(Player(9), ConvertPlayerColor(9))
	SetPlayerRacePreference(Player(9), RACE_PREF_UNDEAD)
	SetPlayerRaceSelectable(Player(9), false)
	SetPlayerController(Player(9), MAP_CONTROL_COMPUTER)
end

function InitCustomTeams()
	-- Force: TRIGSTR_047
	SetPlayerTeam(Player(0), 0)
	SetPlayerState(Player(0), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(1), 0)
	SetPlayerState(Player(1), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(2), 0)
	SetPlayerState(Player(2), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(3), 0)
	SetPlayerState(Player(3), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(4), 0)
	SetPlayerState(Player(4), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(5), 0)
	SetPlayerState(Player(5), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(6), 0)
	SetPlayerState(Player(6), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(8), 0)
	SetPlayerState(Player(8), PLAYER_STATE_ALLIED_VICTORY, 1)
	--   Allied
	SetPlayerAllianceStateAllyBJ(Player(0), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(6), true)
	--   Shared Vision
	SetPlayerAllianceStateVisionBJ(Player(0), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(6), true)
	-- Force: TRIGSTR_1665
	SetPlayerTeam(Player(9), 1)
end

function InitAllyPriorities()
	SetStartLocPrioCount(0, 6)
	SetStartLocPrio(0, 0, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 1, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 2, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 3, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(1, 6)
	SetStartLocPrio(1, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 1, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 2, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 3, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(2, 6)
	SetStartLocPrio(2, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 2, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 3, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(3, 6)
	SetStartLocPrio(3, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 2, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 3, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(4, 6)
	SetStartLocPrio(4, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 2, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 3, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(5, 6)
	SetStartLocPrio(5, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 2, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 3, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 4, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(6, 6)
	SetStartLocPrio(6, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 2, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 3, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 4, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 5, 5, MAP_LOC_PRIO_HIGH)
end

--***************************************************************************
--*
--*  Main Initialization
--*
--***************************************************************************
--===========================================================================
function main()
	SetCameraBounds(-29952.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), -30208.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM), 29952.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), 29696.0 - GetCameraMargin(CAMERA_MARGIN_TOP), -29952.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), 29696.0 - GetCameraMargin(CAMERA_MARGIN_TOP), 29952.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), -30208.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM))
	SetDayNightModels("Environment\\DNC\\DNCLordaeron\\DNCLordaeronTerrain\\DNCLordaeronTerrain.mdl", "Environment\\DNC\\DNCLordaeron\\DNCLordaeronUnit\\DNCLordaeronUnit.mdl")
	SetTerrainFogEx(0, 1550.0, 4250.0, 0.600, 0.824, 0.882, 0.824)
	SetWaterBaseColor(255, 255, 255, 255)
	NewSoundEnvironment("Default")
	SetAmbientDaySound("VillageDay")
	SetAmbientNightSound("VillageNight")
	SetMapMusic("Music", true, 0)
	CreateRegions()
	CreateAllDestructables()
	CreateAllItems()
	CreateAllUnits()
	InitBlizzard()
	ExecuteFunc("jasshelper__initstructs2429794140")
	ExecuteFunc("Ascii__onInit")
	ExecuteFunc("ItemRecipe__init")
	ExecuteFunc("TimerUtils__init")
	ExecuteFunc("YDTriggerSaveLoadSystem___Init")
	ExecuteFunc("PK_MapInit")
	InitGlobals()
	InitAtkDebugCommand()
	InitCustomTriggers()
	RunInitializationTriggers()
end

--***************************************************************************
--*
--*  Map Configuration
--*
--***************************************************************************
function config()
	SetMapName("TRIGSTR_000")
	SetMapDescription("TRIGSTR_4980")
	SetPlayers(9)
	SetTeams(9)
	SetGamePlacement(MAP_PLACEMENT_TEAMS_TOGETHER)
	DefineStartLocation(0, 28352.0, 28288.0)
	DefineStartLocation(1, 28352.0, 28288.0)
	DefineStartLocation(2, 28352.0, 28288.0)
	DefineStartLocation(3, 28352.0, 28288.0)
	DefineStartLocation(4, 28352.0, 28288.0)
	DefineStartLocation(5, 28352.0, 28288.0)
	DefineStartLocation(6, 28352.0, 28288.0)
	DefineStartLocation(7, 28352.0, 28288.0)
	DefineStartLocation(8, 28352.0, 28288.0)
	-- Player setup
	InitCustomPlayerSlots()
	InitCustomTeams()
	InitAllyPriorities()
end

-- Rect
-- Constants
-- Abilities
-- Buffs
-- Максимальный множитель бонуса (увеличение на 1, умножит текущий макс бонус на 2)
-- Короч 24 это предел чтобы ничего не багнулось, при этом для некоторых статов лимиты еще ниже
--
--
--Struct method generated initializers/callers:
--Functions for BigArrays:
function sa__Bag_getCurrentBag()
	f__result_integer = s__Bag_getCurrentBag(f__arg_unit1)
	return true
end

function sa__Bag_setCurrentBag()
	f__result_boolean = s__Bag_setCurrentBag(f__arg_unit1, f__arg_integer1)
	return true
end

function sa__UnitInventory_getFreeSlot()
	f__result_integer = s__UnitInventory_getFreeSlot(f__arg_unit1)
	return true
end

function sa__UnitInventory_getItemSlot()
	f__result_integer = s__UnitInventory_getItemSlot(f__arg_unit1, f__arg_item1)
	return true
end

function sa__UnitInventory_stackItem()
	f__result_boolean = s__UnitInventory_stackItem(f__arg_unit1, f__arg_item1)
	return true
end

function sa__UnitInventory__set_drop_enabled()
	local flag = f__arg_boolean1
	Inventory__drop_enabled_p = flag
	return true
end

function sa__InventoryData_isItemOwned()
	f__result_boolean = HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(f__arg_item1))
	return true
end

function sa__InventoryData_getItemVector()
	f__result_integer = LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(f__arg_item1))
	return true
end

function sa__InventoryData_removeItem()
	f__result_boolean = s__InventoryData_removeItem(f__arg_this, f__arg_item1)
	return true
end

function sa__UnitDex_Remove()
	f__result_boolean = s__UnitDex_Remove(f__arg_unit1, f__arg_boolean1)
	return true
end

function sa___prototype22_TimerUtils__init()
	local i = 0
	local o = -1
	local oops = false
	if TimerUtils__didinit then
		return true
	else
		TimerUtils__didinit = true
	end
	TimerUtils__ht = InitHashtable()
	while true do
		if i == TimerUtils__QUANTITY then break end
		s__TimerUtils__tT[i] = CreateTimer()
		SaveInteger(TimerUtils__ht, 0, GetHandleId(s__TimerUtils__tT[i]), TimerUtils__HELD)
		i = i + 1
	end
	TimerUtils__tN = TimerUtils__QUANTITY
	return true
end

function jasshelper__initstructs2429794140()
	st__Bag_getCurrentBag = CreateTrigger()
	TriggerAddCondition(st__Bag_getCurrentBag, Condition(sa__Bag_getCurrentBag))
	st__Bag_setCurrentBag = CreateTrigger()
	TriggerAddCondition(st__Bag_setCurrentBag, Condition(sa__Bag_setCurrentBag))
	st__UnitInventory_getFreeSlot = CreateTrigger()
	TriggerAddCondition(st__UnitInventory_getFreeSlot, Condition(sa__UnitInventory_getFreeSlot))
	st__UnitInventory_getItemSlot = CreateTrigger()
	TriggerAddCondition(st__UnitInventory_getItemSlot, Condition(sa__UnitInventory_getItemSlot))
	st__UnitInventory_stackItem = CreateTrigger()
	TriggerAddCondition(st__UnitInventory_stackItem, Condition(sa__UnitInventory_stackItem))
	st__UnitInventory__set_drop_enabled = CreateTrigger()
	TriggerAddCondition(st__UnitInventory__set_drop_enabled, Condition(sa__UnitInventory__set_drop_enabled))
	st__InventoryData_isItemOwned = CreateTrigger()
	TriggerAddCondition(st__InventoryData_isItemOwned, Condition(sa__InventoryData_isItemOwned))
	st__InventoryData_getItemVector = CreateTrigger()
	TriggerAddCondition(st__InventoryData_getItemVector, Condition(sa__InventoryData_getItemVector))
	st__InventoryData_removeItem = CreateTrigger()
	TriggerAddCondition(st__InventoryData_removeItem, Condition(sa__InventoryData_removeItem))
	st__UnitDex_Remove = CreateTrigger()
	TriggerAddCondition(st__UnitDex_Remove, Condition(sa__UnitDex_Remove))
	st___prototype22[1] = CreateTrigger()
	TriggerAddAction(st___prototype22[1], sa___prototype22_TimerUtils__init)
	TriggerAddCondition(st___prototype22[1], Condition(sa___prototype22_TimerUtils__init))
	ExecuteFunc("s__User_PlayerUtils__PlayerUtilsInit___onInit")
	ExecuteFunc("s__UnitDex_UnitDex__UnitDexCore___onInit")
	ExecuteFunc("s__RegisterNativeEvent__NativeEvent_RegisterNativeEvent__NativeEventInit___onInit")
	ExecuteFunc("s__IntegerVector_Alloc___onInit")
	ExecuteFunc("s__ItemSplit_Inventory__Init_T___onInit")
	ExecuteFunc("s__ItemSplit_ItemSplitConfig___onInit")
	ExecuteFunc("s__ItemStack_Inventory__Init_T___onInit")
	ExecuteFunc("s__ItemStack_ItemStackConfig___onInit")
	ExecuteFunc("s__ItemVector_Alloc___onInit")
	ExecuteFunc("s__InventoryData_Inventory__Init_T___onInit")
	ExecuteFunc("s__OrderType_onInit")
	ExecuteFunc("s__Inventory_onInit")
	ExecuteFunc("s__UnitInventory_onInit")
	ExecuteFunc("s__Bag_onInit")
	ExecuteFunc("s__FullInventory_onInit")
end

