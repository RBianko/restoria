-- Trigger: Configuration
--
-- made by Freakazoid and adapted by Juliano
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

function InitTrig_Configuration()
	gg_trg_Configuration = CreateTrigger()
	TriggerAddAction(gg_trg_Configuration, Trig_ConfigurationActions)
end

local function defenseTag(text, target, height)
	local tag = CreateTextTagUnitBJ(text, target, height, 10.00, 100.00, 100.00, 100.00, 0.00)
	SetTextTagVelocityBJ(tag, 100.00, GetRandomReal(70.00, 110.00))
	SetTextTagPermanent(tag, false)
	SetTextTagLifespan(tag, udg_Text_Duration)
	SetTextTagFadepoint(tag, 0.65)
end

Damage.onAfter(function(event)
	if event.blocked ~= nil then
		-- Starts above the reduced number of the same hit; both rise at the same speed.
		defenseTag("Block", event.target, 50.00)
	end
	if event.amount <= 0 then
		return
	end
	local target = event.target
	local text = I2S(R2I(event.amount))
	if event.kind == Damage.ELEMENTAL then
		local tag
		if event.crit then
			tag = CreateTextTagUnitBJ(text, target, 0.00, 15.00, 100.00, 75.00, 0.00, 0)
			SetTextTagVelocityBJ(tag, 90.00, GetRandomReal(75.00, 105.00))
		else
			tag = CreateTextTagUnitBJ(text, target, 0.00, 11.00, 60.00, 60.00, 100.00, 0)
			SetTextTagPos(tag, GetUnitX(target) - 32.00, GetUnitY(target), GetRandomReal(-32.00, 10.00))
			SetTextTagVelocityBJ(tag, GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
		end
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.70)
		SetTextTagFadepoint(tag, 1.10)
		return
	end
	local tag
	if event.crit then
		tag = CreateTextTagUnitBJ(text, target, 0.00, udg_TextSize_dmg * 1.60, 100.00, 75.00, 0.00, 0.00)
	elseif GetOwningPlayer(target) == Player(PLAYER_NEUTRAL_AGGRESSIVE) then
		tag = CreateTextTagUnitBJ(text, target, 0.00, udg_TextSize_dmg, 100.00, 30.00, 30.00, 0.00)
	else
		tag = CreateTextTagUnitBJ(text, target, 0.00, udg_TextSize_dmg, 90.00, 90.00, 90.00, 0.00)
	end
	SetTextTagVelocityBJ(tag, 100.00, 90.00)
	SetTextTagPermanent(tag, false)
	SetTextTagLifespan(tag, udg_Text_Duration)
	SetTextTagFadepoint(tag, 0.65)
end)

Damage.onAvoided(function(event)
	defenseTag(event.avoided == "dodge" and "Dodge" or "Parry", event.target, 0.00)
end)
