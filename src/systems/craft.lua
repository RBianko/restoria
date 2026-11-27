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
