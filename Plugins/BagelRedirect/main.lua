local NPC_NAME = "Bagel"
local npcReady = false

local function utf(text)
	local len = #text
	return string.char(math.floor(len / 256), len % 256) .. text
end

local function sendConnect(player)
	local client = player:GetClientHandle()
	if client == nil then
		return
	end
	client:SendPluginMessage("BungeeCord", utf("Connect") .. utf("bagel"))
	player:SendMessage("Redirecting to wss://bagelsmp.com")
end

local function ensureNpc(world, x, y, z)
	if npcReady then
		return true
	end
	local ok, id = pcall(function()
		return world:SpawnMob(x, y, z, mtVillager)
	end)
	if not ok then
		LOG("BagelRedirect: villager spawn error: " .. tostring(id))
		return false
	end
	if id == nil or id < 0 then
		LOG("BagelRedirect: villager spawn failed")
		return false
	end
	world:DoWithEntityByID(id, function(entity)
		entity:SetCustomName(NPC_NAME)
		entity:SetCustomNameAlwaysVisible(true)
	end)
	npcReady = true
	LOG("BagelRedirect: villager spawned at " .. tostring(id))
	return true
end

function Initialize(plugin)
	plugin:SetName("BagelRedirect")
	plugin:SetVersion(1)
	cPluginManager:AddHook(cPluginManager.HOOK_PLAYER_SPAWNED, OnPlayerSpawned)
	cPluginManager:AddHook(cPluginManager.HOOK_PLAYER_RIGHT_CLICKING_ENTITY, OnPlayerRightClickingEntity)
	cPluginManager:AddHook(cPluginManager.HOOK_CHAT, OnChat)
	cPluginManager:AddHook(cPluginManager.HOOK_TICK, OnTick)
	cPluginManager:BindCommand("/bagel", "", HandleBagel, " - redirect to bagelsmp")
	LOG("BagelRedirect loaded")
	return true
end

function OnPlayerSpawned(player)
	local world = player:GetWorld()
	if world ~= nil then
		ensureNpc(world, player:GetPosX() + 2, player:GetPosY(), player:GetPosZ())
	end
	player:SendMessage("Right-click the villager Bagel, or type /bagel")
end

function OnTick()
	if npcReady then
		return
	end
	local world = cRoot:Get():GetWorld("world")
	if world == nil then
		return
	end
	ensureNpc(world, world:GetSpawnX() + 2.5, world:GetSpawnY(), world:GetSpawnZ() + 0.5)
end

function OnPlayerRightClickingEntity(player, entity)
	if entity:IsMob() and entity:GetCustomName() == NPC_NAME then
		sendConnect(player)
		return true
	end
	return false
end

function OnChat(player, message)
	if message == "/bagel" or message == "bagel" then
		sendConnect(player)
		return true
	end
	return false
end

function HandleBagel(split, player)
	sendConnect(player)
	return true
end
