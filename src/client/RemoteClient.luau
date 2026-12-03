--[[
	RemoteClient.luau — the ONLY client module allowed to call :FireServer / :InvokeServer.
	Supports both node-based placement AND freeform { x, y, z } placement,
	TargetMode cycling, War Council Lobby selection, Summon Gate, and combat VFX events.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local SharedTypes = require(Shared:WaitForChild("Types"))

local Names = Remotes.Names

type Phase = SharedTypes.Phase

export type GameState = {
	phase: Phase?,
	manpower: number?,
	lives: number?,
	waveNumber: number?,
	totalWaves: number?,
	isEndless: boolean?,
	difficulty: string?,
	factionId: string?,
	mode: string?,
	mapId: string?,
	unlockedUnits: { string }?,
	units: { { id: string, unitId: string, nodeId: string?, position: SharedTypes.Vec3?, ownerId: string?, level: number, targetMode: string? } }?,
	speed: number?,
}

local RemoteClient = {}

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local resolvedCache: { [string]: Instance } = {}

local function resolve(name: string): Instance
	local resolved = resolvedCache[name]
	if resolved == nil then
		resolved = remotesFolder:WaitForChild(name)
		resolvedCache[name] = resolved
	end
	return resolved
end

-- ---------- Client → Server: RemoteEvents ----------

function RemoteClient.SelectFaction(factionId: string)
	resolve(Names.SelectFaction):FireServer({ factionId = factionId })
end

function RemoteClient.SelectDifficulty(difficulty: string)
	resolve(Names.SelectDifficulty):FireServer({ difficulty = difficulty })
end

function RemoteClient.EnterBuilding()
	resolve(Names.EnterBuilding):FireServer({})
end

function RemoteClient.StartWave()
	resolve(Names.StartWave):FireServer({})
end

function RemoteClient.SkipWave()
	resolve(Names.SkipWave):FireServer({})
end

function RemoteClient.PlaceUnit(unitId: string, nodeIdOrPos: string | SharedTypes.Vec3)
	if type(nodeIdOrPos) == "table" then
		resolve(Names.PlaceUnit):FireServer({
			unitId = unitId,
			position = { x = nodeIdOrPos.x, y = nodeIdOrPos.y, z = nodeIdOrPos.z },
		})
	else
		resolve(Names.PlaceUnit):FireServer({ unitId = unitId, nodeId = nodeIdOrPos })
	end
end

function RemoteClient.UpgradeUnit(unitInstanceId: string)
	resolve(Names.UpgradeUnit):FireServer({ unitInstanceId = unitInstanceId })
end

function RemoteClient.SellUnit(unitInstanceId: string)
	resolve(Names.SellUnit):FireServer({ unitInstanceId = unitInstanceId })
end

function RemoteClient.SetTargetMode(unitInstanceId: string, targetMode: string)
	resolve(Names.SetTargetMode):FireServer({ unitInstanceId = unitInstanceId, targetMode = targetMode })
end

function RemoteClient.ToggleSpeed(multiplier: number)
	resolve(Names.ToggleSpeed):FireServer({ multiplier = multiplier })
end

function RemoteClient.RestartGame()
	resolve(Names.RestartGame):FireServer({})
end

function RemoteClient.SummonUnit()
	resolve(Names.SummonUnit):FireServer({})
end

function RemoteClient.SelectMode(modeId: string)
	resolve(Names.SelectMode):FireServer({ modeId = modeId })
end

function RemoteClient.SelectMap(mapId: string)
	resolve(Names.SelectMap):FireServer({ mapId = mapId })
end

-- ---------- Client → Server: RemoteFunction ----------

function RemoteClient.GetGameState(): GameState?
	local ok, result = pcall(function()
		return resolve(Names.GetGameState):InvokeServer({})
	end)
	if ok and type(result) == "table" then
		return result
	end
	return nil
end

-- ---------- Server → Client: broadcast subscriptions ----------

function RemoteClient.onEvent(eventName: string, callback: (payload: any) -> ())
	return resolve(eventName).OnClientEvent:Connect(callback)
end

function RemoteClient.onPhaseChanged(callback: (payload: { phase: string }) -> ())
	return RemoteClient.onEvent(Names.PhaseChanged, callback)
end

function RemoteClient.onWaveChanged(callback: (payload: { waveNumber: number, totalWaves: number, isEndless: boolean }) -> ())
	return RemoteClient.onEvent(Names.WaveChanged, callback)
end

function RemoteClient.onEconomyChanged(callback: (payload: { manpower: number }) -> ())
	return RemoteClient.onEvent(Names.EconomyChanged, callback)
end

function RemoteClient.onLivesChanged(callback: (payload: { lives: number }) -> ())
	return RemoteClient.onEvent(Names.LivesChanged, callback)
end

function RemoteClient.onUnitPlaced(callback: (payload: any) -> ())
	return RemoteClient.onEvent(Names.UnitPlaced, callback)
end

function RemoteClient.onUnitUpgraded(callback: (payload: { unitInstanceId: string, level: number }) -> ())
	return RemoteClient.onEvent(Names.UnitUpgraded, callback)
end

function RemoteClient.onUnitSold(callback: (payload: { unitInstanceId: string, nodeId: string? }) -> ())
	return RemoteClient.onEvent(Names.UnitSold, callback)
end

function RemoteClient.onTargetModeChanged(callback: (payload: { unitInstanceId: string, targetMode: string }) -> ())
	return RemoteClient.onEvent(Names.TargetModeChanged, callback)
end

function RemoteClient.onUnitFired(callback: (payload: any) -> ())
	return RemoteClient.onEvent(Names.UnitFired, callback)
end

function RemoteClient.onGameResult(callback: (payload: { result: string }) -> ())
	return RemoteClient.onEvent(Names.GameResult, callback)
end

function RemoteClient.onSpeedChanged(callback: (payload: { multiplier: number }) -> ())
	return RemoteClient.onEvent(Names.SpeedChanged, callback)
end

function RemoteClient.onVoteUpdated(callback: (payload: { kind: string, target: number?, votes: number, required: number }) -> ())
	return RemoteClient.onEvent(Names.VoteUpdated, callback)
end

function RemoteClient.onUnitUnlocked(callback: (payload: { unitId: string }) -> ())
	return RemoteClient.onEvent(Names.UnitUnlocked, callback)
end

function RemoteClient.onSummonResult(callback: (payload: { unitId: string, isDuplicate: boolean, refund: number }) -> ())
	return RemoteClient.onEvent(Names.SummonResult, callback)
end

function RemoteClient.GetRemoteNames(): { string }
	local names: { string } = {}
	for _, name in ipairs(Remotes.ClientToServerEvents) do
		table.insert(names, name)
	end
	for _, name in ipairs(Remotes.ClientToServerFunctions) do
		table.insert(names, name)
	end
	for _, name in ipairs(Remotes.ServerToClientEvents) do
		table.insert(names, name)
	end
	return names
end

return RemoteClient
