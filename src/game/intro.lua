-- Trigger: Introduction Info
function Trig_Introduction_InfoActions()
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "Welcome to the |cFF63A98DRestoria ORPG|r Alfa\nCreated by |cffffcc00ORPGamer|r\n\nJoin Discord Community channel - |cffffcc00discord.gg/EEheePmYSa|r, thank you for playing!\nGood luck and Have fun")
	Difficulty.update()
end

function InitTrig_Introduction_Info()
	gg_trg_Introduction_Info = CreateTrigger()
	TriggerAddAction(gg_trg_Introduction_Info, Trig_Introduction_InfoActions)
end

-- Trigger: Info board content
function Trig_Info_board_contentActions()
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "Commands\n", "|cffffcc00-zoom 1000-2500|r - camera distance (-zm - for 2200 distance)\n|cffffcc00-roll|r - random 1-100 number\n|cffffcc00-clear|r - clear messages from the screen\n|cffffcc00-time|r - game time\n|cffffcc00-gameinfo|r - exp and gold gain information\n|cffffcc00-kick name/1-7/red-yellow|r - kick poll, you must all vote ''yes'' for kick", "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOff.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "|cFF999999Feel free yo use this commands:|r")
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "Save/Load", "|cffffcc00-savel|r - to save your progress |cFF999999(bound all items to hero)|r\n|cffffcc00-load <code>|r - load hero\n\n|cFF999999Save or Load as many time as you want|r", "ReplaceableTextures\\CommandButtons\\BTNSpellBookBLS.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "|cFF999999Very basic save/load system that we used to have at Warcraft 3.|r\nYou can find your saved codes at |cffffcc00Warcraft 3/RestoriaORPG/|r folder")
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "|cFF63A98DRestoria ORPG", "Leave your feedback!\n\n|cFF63A98DRestoria ORPG|r - Good luck, have fun\n\nCredits: cast bar model ProgressCastingBar by |cffffcc00raivor|r and |cffffcc00dhguardianes|r (Hive Workshop); buff bar frames from Buff Bot by |cffffcc00Antares|r (Hive Workshop)","ReplaceableTextures\\CommandButtons\\BTNTreeOfLife.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "Created by |cffffcc00ORPGamer|r\nJoin Discord Community channel - |cffffcc00discord.gg/EEheePmYSa|r")
	SetTimeOfDay(12.00)
	udg_VKSetup[1] = 3
	udg_VKSetup[4] = 1
end

function InitTrig_Info_board_content()
	gg_trg_Info_board_content = CreateTrigger()
	TriggerAddAction(gg_trg_Info_board_content, Trig_Info_board_contentActions)
end

-- Trigger: Hash
--TESH.scrollpos=0
--TESH.alwaysfold=0
function InitTrig_Hash()
	udg_Hash = InitHashtableBJ()
end
