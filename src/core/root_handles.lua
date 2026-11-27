-- Handles created at script root can desync or be garbage-collected in Lua mode, so libraries create them here, first thing in main.
function CreateLibraryHandles()
	PK_CreateHandles()
	PlayerUtils__CreateHandles()
	Table__CreateHandles()
	UnitDex__CreateHandles()
	Inventory__CreateHandles()
	Bag__CreateHandles()
	FullInventory__CreateHandles()
end
