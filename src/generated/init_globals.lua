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

