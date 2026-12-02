-- The legacy Q7 / Q9 marks sit on the King until Battle Plans is turned in.
QuestKit.giver{id = "king_alred", type = "h02A", x = -205.3, y = 5087.4, hideMark = function()
	local amatista = udg_Quest_Part[udg_Quest_Index[7]]
	return not Chain.legacyDone(9) or amatista == 1 or amatista == 2
end}
QuestKit.giver{id = "prince_noah", type = "h02B", x = -439.3, y = 4709.6}
QuestKit.giver{id = "erida", type = "h029", x = 86.3, y = 4601.3}

QuestKit.define{
	id = "bc_orders",
	plan = 12,
	giver = "king_alred",
	name = "Sealed Orders",
	tag = "|cFFFFCC00Part 1|r",
	objective = "Collect |cffffcc00Sealed Orders|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNScrollUber.blp",
	creep = "|cffffcc00Sealed Orders|r",
	collect = {item = "I585", count = 3, from = {"n00J", "n00K"}, chance = 25},
	pass = Chain.pass("noaru"),
	acceptAbove = true,
	minLevel = 25,
	level = 35,
	gold = 900,
	exp = 3000,
	onAccept = function()
		Chain.open("bandit_camps")
	end,
	startText = "|cffffcc00King Alred|r: The western road is lost to |cFF573D13Cospar|r and his bandits. His runners carry |cffffcc00Sealed Orders|r. Bring me three from his Bandits and Burgals and we will learn where he hides. My guards have opened the gate to the Bandit Camps.",
	endText = "|cffffcc00King Alred|r: These orders name the hill where |cFF573D13Cospar|r keeps his camp. Now we know where to strike.",
}

QuestKit.define{
	id = "bc_cospar",
	plan = 12,
	giver = "king_alred",
	name = "The Bandit Lord",
	tag = "|cFFC22700Raid|r",
	objective = "Kill |cFF573D13Cospar|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBanditLord.blp",
	creep = "|cFF573D13Cospar|r",
	kill = {"n000"},
	count = 1,
	pass = {quest = "bc_orders"},
	acceptAbove = true,
	minLevel = 25,
	level = 35,
	gold = 1200,
	exp = 5500,
	startText = "|cffffcc00King Alred|r: |cFF573D13Cospar|r leads his men himself. He plants powder charges at your feet and calls his crossbowmen from the hills. Go to his camp and end his rule of the road.",
	endText = "|cffffcc00King Alred|r: The Bandit Lord is dead and the road is safe again. Middlestone thanks you, heroes.",
}

QuestKit.define{
	id = "fv_road",
	plan = 15,
	giver = "king_alred",
	name = "The Frozen Road",
	tag = "|cFFFFCC00Part 1|r",
	objective = "Find the |cffffcc00Dark Wizard|r in Icy Hills",
	icon = "ReplaceableTextures\\CommandButtons\\BTNScrollUber.blp",
	visit = "frozen_valley",
	pass = Chain.pass("cospar"),
	acceptAbove = true,
	minLevel = 33,
	level = 45,
	gold = 500,
	exp = 3000,
	onAccept = function()
		Chain.open("frozen_valley")
	end,
	startText = "|cffffcc00King Alred|r: South of the Bandit Camps lies the Frozen Valley, where winter never ends. A |cffffcc00Dark Wizard|r in the town of Icy Hills watches it for me. The ice gate is open now. Go to him.",
	endText = "|cffffcc00Dark Wizard|r: The King sent you? Good. The valley needs heroes. Rest by the fire, then come back to me.",
}

QuestKit.define{
	id = "bc_draenei",
	plan = 12,
	giver = "prince_noah",
	name = "Hired Blades",
	tag = "|cFFFFCC00Part 1|r",
	objective = "Kill |cffffcc00Draenei|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNDranai.blp",
	creep = "|cffffcc00Draenei|r",
	kill = {"ndrd", "ndrf", "ndrw", "ndrs"},
	count = 5,
	zone = "bandit_camps",
	minLevel = 25,
	level = 35,
	gold = 600,
	exp = 1500,
	startText = "|cffffcc00Prince Noah|r: Exiled draenei guard the eastern road for |cFF573D13Cospar|r. He pays them with a relic he stole from their own people. Without these blades his camp is weaker. Kill five of them.",
	endText = "|cffffcc00Prince Noah|r: The draenei will think twice before taking his coin again. Well fought.",
}

QuestKit.define{
	id = "bc_wanted",
	plan = 12,
	giver = "prince_noah",
	name = "Wanted Road Bandits",
	tag = "|cFFFFCC00Part 2|r",
	objective = "Kill |cffffcc00Bandits|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBandit.blp",
	creep = "|cffffcc00Bandits|r",
	kill = {"n00J"},
	count = 6,
	perPlayer = true,
	zone = "bandit_camps",
	minLevel = 25,
	level = 35,
	gold = 700,
	exp = 2000,
	startText = "|cffffcc00Prince Noah|r: My father posted a bounty on the men who rob travellers by the camps. Every merchant on the road knows their faces. Hunt down the |cffffcc00Bandits|r and claim it.",
	endText = "|cffffcc00Prince Noah|r: The road is quieter already. Here is the bounty, as promised.",
}

QuestKit.define{
	id = "bc_road",
	plan = 13,
	giver = "prince_noah",
	name = "Road Bounty",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cffffcc00Bandits|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBandit.blp",
	creep = "|cffffcc00Bandits|r",
	kill = {"n00J"},
	count = 8,
	perPlayer = true,
	repeatable = true,
	zone = "bandit_camps",
	minLevel = 25,
	level = 35,
	gold = 700,
	exp = 2000,
	startText = "|cffffcc00Prince Noah|r: New faces join the bandits every week. The bounty stands for as long as they keep coming. Thin their ranks.",
	endText = "|cffffcc00Prince Noah|r: Good hunting. Come back when the road needs you again.",
}

QuestKit.define{
	id = "bc_goods",
	plan = 12,
	giver = "erida",
	name = "Recovered Goods",
	tag = "|cFFFFCC00Part 3|r",
	objective = "Collect |cffffcc00Stolen Goods|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNChestOfGold.blp",
	creep = "|cffffcc00Stolen Goods|r",
	collect = {item = "I586", count = 6, from = {"n00K"}, chance = 35},
	zone = "bandit_camps",
	minLevel = 25,
	level = 35,
	gold = 800,
	exp = 2500,
	startText = "|cffffcc00Erida|r: The Burgals raided a caravan bound for Middlestone. The merchant swears he will open a shop here if his wares come back. Take six |cffffcc00Stolen Goods|r from the |cffffcc00Burgals|r.",
	endText = "|cffffcc00Erida|r: Everything is here. The merchant will be glad, and so am I. Thank you.",
}

QuestKit.define{
	id = "bc_burgal",
	plan = 14,
	giver = "erida",
	name = "Burgal Bounty",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cffffcc00Burgals|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBandit.blp",
	creep = "|cffffcc00Burgals|r",
	kill = {"n00K"},
	count = 6,
	perPlayer = true,
	repeatable = true,
	zone = "bandit_camps",
	minLevel = 27,
	level = 35,
	gold = 750,
	exp = 2200,
	startText = "|cffffcc00Erida|r: The Burgals still prey on every cart that leaves the city. Drive them off the road again, and I will see that you are paid.",
	endText = "|cffffcc00Erida|r: The carts got through today. Come back when the Burgals return.",
}
