OrderType__OFFSET = 851900
s__OrderType_INSTANT = 1
s__OrderType_QUEUE = 2
s__OrderType_UNIT_TARGET = 3
s__OrderType_POINT_TARGET = 4
s__OrderType_UNIT_POINT_TARGET = 5
s__OrderType_Data = __jarray(0)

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
