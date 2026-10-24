--[[
	RemoteClient.luau — the ONLY client module allowed to call
	:FireServer / :InvokeServer. Typed wrappers for every remote in the
	Phase 0 contract (.rcs/plans/td-engine-v1.md §5) plus onEvent-style
	subscription helpers for every server broadcast.

	Remote names are not duplicated here: they come from shared
	Remotes.luau (single-sourced from engine/Validation). The server owns
	creation of ReplicatedStorage/Remotes; this module only resolves
	instances with WaitForChild and never creates or destroys them.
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
	difficulty: string?,
	factionId: string?,
	units: { { id: string, unitId: string, nodeId: string, level: number } }?,
	speed: number?,
}

export type UnitEntry = {
	id: string,
	unitId: string,
	nodeId: string,
	level: number,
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

function RemoteClient.PlaceUnit(unitId: string, nodeId: string)
	resolve(Names.PlaceUnit):FireServer({ unitId = unitId, nodeId = nodeId })
end

function RemoteClient.UpgradeUnit(unitInstanceId: string)
	resolve(Names.UpgradeUnit):FireServer({ unitInstanceId = unitInstanceId })
end

function RemoteClient.SellUnit(unitInstanceId: string)
	resolve(Names.SellUnit):FireServer({ unitInstanceId = unitInstanceId })
end

function RemoteClient.ToggleSpeed(multiplier: number)
	resolve(Names.ToggleSpeed):FireServer({ multiplier = multiplier })
end

function RemoteClient.RestartGame()
	resolve(Names.RestartGame):FireServer({})
end

-- ---------- Client → Server: RemoteFunction ----------

-- Returns the plain-table snapshot or nil if the invoke fails / is not ready.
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

function RemoteClient.onUnitPlaced(callback: (payload: { unitInstanceId: string, unitId: string, nodeId: string, level: number }) -> ())
	return RemoteClient.onEvent(Names.UnitPlaced, callback)
end

function RemoteClient.onUnitUpgraded(callback: (payload: { unitInstanceId: string, level: number }) -> ())
	return RemoteClient.onEvent(Names.UnitUpgraded, callback)
end

function RemoteClient.onUnitSold(callback: (payload: { unitInstanceId: string, nodeId: string }) -> ())
	return RemoteClient.onEvent(Names.UnitSold, callback)
end

function RemoteClient.onGameResult(callback: (payload: { result: string }) -> ())
	return RemoteClient.onEvent(Names.GameResult, callback)
end

function RemoteClient.onSpeedChanged(callback: (payload: { multiplier: number }) -> ())
	return RemoteClient.onEvent(Names.SpeedChanged, callback)
end

-- Every remote name in the contract (used by init for boot verification).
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
