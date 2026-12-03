--[[
	DevService.luau — Studio-only developer toolbar backend (server).
	Strictly gated by RunService:IsStudio() so live published servers never
	expose teleport, map-switch, manpower, or unlock dev actions.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DevService = {}

local configs
local services
local devRemote: RemoteEvent? = nil

local function getCharacterTarget(targetKind: string, mapCfg)
	if targetKind == "showcase" then
		local stand = Workspace:FindFirstChild("UnitShowcaseStand")
		local basePos = Vector3.new(-1400, 0, -1400)
		if stand ~= nil and stand:IsA("Model") then
			basePos = stand:GetBoundingBox().Position
		end
		return basePos + Vector3.new(0, -4.5, 28), basePos + Vector3.new(0, -4.5, -4)
	end

	if mapCfg == nil then
		return Vector3.new(0, 5, 28), Vector3.new(0, 0, 0)
	end

	local mapLoader = services.mapLoader
	local waypoints = mapCfg.waypoints or {}
	if targetKind == "spawn" and waypoints[1] ~= nil then
		local wp = waypoints[1]
		local gy = (mapLoader and mapLoader.getGroundY and mapLoader.getGroundY(wp.x, wp.z, wp.y)) or (wp.y or 0)
		local nextWp = waypoints[2]
		local look = nextWp and Vector3.new(nextWp.x, gy + 4.5, nextWp.z) or Vector3.new(wp.x, gy + 4.5, wp.z + 10)
		return Vector3.new(wp.x, gy + 4.5, wp.z), look
	elseif targetKind == "base" and waypoints[#waypoints] ~= nil then
		local wp = waypoints[#waypoints]
		local gy = (mapLoader and mapLoader.getGroundY and mapLoader.getGroundY(wp.x, wp.z, wp.y)) or (wp.y or 0)
		local prevWp = waypoints[math.max(1, #waypoints - 1)]
		local look = prevWp and Vector3.new(prevWp.x, gy + 4.5, prevWp.z) or Vector3.new(wp.x, gy + 4.5, wp.z - 10)
		return Vector3.new(wp.x, gy + 4.5, wp.z), look
	end

	local center = (mapCfg.camera and mapCfg.camera.lookAt) or { x = 0, y = 0, z = 0 }
	local gy = (mapLoader and mapLoader.getGroundY and mapLoader.getGroundY(center.x, center.z, center.y)) or (center.y or 0)
	return Vector3.new(center.x, gy + 4.5, center.z + 24), Vector3.new(center.x, gy + 4.5, center.z)
end

local function pivotCharacter(player: Player, pos: Vector3, lookAt: Vector3)
	if player.Character ~= nil then
		pcall(function()
			player.Character:PivotTo(CFrame.lookAt(pos, lookAt))
		end)
	end
end

function DevService.init(cfgs, deps)
	configs = cfgs
	services = deps

	if not RunService:IsStudio() then
		return
	end

	local existing = ReplicatedStorage:FindFirstChild("DevRemote")
	if existing ~= nil then
		existing:Destroy()
	end

	local remote = Instance.new("RemoteEvent")
	remote.Name = "DevRemote"
	remote.Parent = ReplicatedStorage
	devRemote = remote

	remote.OnServerEvent:Connect(function(player, payload)
		if not RunService:IsStudio() or type(payload) ~= "table" then
			return
		end
		local action = payload.action

		if action == "teleport" then
			local target = tostring(payload.target or "mapCenter")
			local mapCfg = services.mapLoader.getMapConfig()
			local pos, lookAt = getCharacterTarget(target, mapCfg)
			pivotCharacter(player, pos, lookAt)
			remote:FireClient(player, {
				event = "teleported",
				target = target,
				pos = { x = pos.X, y = pos.Y, z = pos.Z },
				lookAt = { x = lookAt.X, y = lookAt.Y, z = lookAt.Z },
			})
		elseif action == "switchMap" then
			local mapId = tostring(payload.mapId or "")
			local mapCfg = configs.maps[mapId]
			if mapCfg == nil then
				return
			end

			for _, unit in ipairs(services.unitService.getSnapshot()) do
				services.remotes.UnitSold:FireAllClients({
					unitInstanceId = unit.id,
					nodeId = unit.nodeId,
				})
			end
			services.enemyService.clearAll()
			services.unitService.clearAll()
			if services.waveRunner.restart ~= nil then
				services.waveRunner.restart()
			end

			services.mapLoader.selectMap(mapId)
			if services.waveRunner.setCurrentMap ~= nil then
				services.waveRunner.setCurrentMap(mapId)
			end
			if services.playerData.setMap ~= nil then
				services.playerData.setMap(player, mapId)
			end
			services.gameLoop.applyMap(mapId)

			local ledger = services.playerData.getLedger(player)
			if ledger ~= nil then
				if ledger.factionId == nil then
					services.playerData.setFaction(player, "plc")
				end
				if ledger.difficulty == nil then
					ledger.difficulty = configs.balance.defaultDifficultyId
				end
				if not ledger.joined then
					ledger.joined = true
					ledger.manpower = configs.balance.startingManpower
					if services.economyService.broadcastManpower ~= nil then
						services.economyService.broadcastManpower(ledger)
					end
				end
			end

			if services.gameLoop.getPhase() == "Lobby" then
				services.gameLoop.enterBuilding(player)
			elseif services.gameLoop.getPhase() == "Defending" then
				services.gameLoop.setPhase("Intermission")
				services.gameLoop.setPhase("Building")
			elseif services.gameLoop.getPhase() == "Intermission" then
				services.gameLoop.setPhase("Building")
			end

			services.remotes.WaveChanged:FireAllClients({
				waveNumber = 0,
				totalWaves = services.waveRunner.getTotalWaves(),
				isEndless = false,
			})

			local pos, lookAt = getCharacterTarget("mapCenter", mapCfg)
			pivotCharacter(player, pos, lookAt)
			remote:FireClient(player, {
				event = "mapSwitched",
				mapId = mapId,
				phase = services.gameLoop.getPhase(),
				totalWaves = services.waveRunner.getTotalWaves(),
				pos = { x = pos.X, y = pos.Y, z = pos.Z },
				lookAt = { x = lookAt.X, y = lookAt.Y, z = lookAt.Z },
			})
		elseif action == "grantManpower" then
			local amount = math.clamp(math.floor(tonumber(payload.amount) or 1000), 1, 50000)
			local ledger = services.playerData.getLedger(player)
			if ledger ~= nil then
				if not ledger.joined then
					ledger.joined = true
				end
				services.economyService.earn(player, amount)
			end
		elseif action == "unlockAll" then
			for unitId, _ in pairs(configs.units) do
				if services.playerData.unlockUnit ~= nil then
					services.playerData.unlockUnit(player, unitId)
				end
				services.remotes.UnitUnlocked:FireClient(player, { unitId = unitId })
			end
		elseif action == "nextWave" then
			local ledger = services.playerData.getLedger(player)
			local diff = (ledger and ledger.difficulty) or configs.balance.defaultDifficultyId
			local curPhase = services.gameLoop.getPhase()
			if curPhase == "Lobby" then
				if ledger ~= nil and ledger.factionId == nil then
					services.playerData.setFaction(player, "plc")
				end
				if ledger ~= nil and not ledger.joined then
					ledger.joined = true
					ledger.manpower = configs.balance.startingManpower
					if services.economyService.broadcastManpower ~= nil then
						services.economyService.broadcastManpower(ledger)
					end
				end
				services.gameLoop.enterBuilding(player)
				services.gameLoop.startWave(diff)
			elseif curPhase == "Building" then
				services.gameLoop.startWave(diff)
			elseif curPhase == "Defending" or curPhase == "Intermission" then
				services.gameLoop.skipWave(diff)
			end
		end
	end)
end

return DevService
