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
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "Save/Load", "|cffffcc00-save <name>|r - save your hero under a name, up to 10 |cFF999999(binds all items to you)|r\n|cffffcc00-save|r - save again into the same slot\n|cffffcc00-load <name>|r - load a saved hero\n|cffffcc00-load|r - menu of your saved heroes\n|cffffcc00-saves|r - list your saves\n|cffffcc00-delete <name>|r - delete a save\n|cffffcc00-load autosave|r - your hero as saved automatically every 10 min and on level-up |cFF999999(binds all items to you)|r\n|cffffcc00-autosave off|r, |cffffcc00-autosave on|r - stop or resume the autosave for this game\n|cffffcc00-load <code>|r - load a hero from a code\n\n|cFF999999Names: letters a-z, digits and _ (up to 12). Save or Load as many times as you want|r", "ReplaceableTextures\\CommandButtons\\BTNSpellBookBLS.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "|cFF999999Your saves are read when the game starts; every -save also prints the code.|r\nSave files: |cffffcc00Warcraft III/CustomMapData/RestoriaORPG/<your name>/|r")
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
