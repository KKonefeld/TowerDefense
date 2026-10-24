--[[
	Remotes.luau — remote name constants + createRemotes() (runtime-shared).
	This is the ONLY module allowed to touch ReplicatedStorage / RemoteEvent /
	RemoteFunction. The SERVER calls createRemotes() once at boot (server
	authority); it builds a `Remotes` folder in ReplicatedStorage with one
	RemoteEvent per action and one RemoteFunction for GetGameState.
	Clients never create remotes — they resolve them by name:
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local remotes = ReplicatedStorage:WaitForChild("Remotes")
		local placeUnit = remotes:WaitForChild("PlaceUnit")
	Names are single-sourced in engine/Validation (pure) so headless tests,
	RemoteHandlers and this module share the same contract strings.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Validation = require(script.Parent.engine.Validation)

-- Client → Server (RemoteEvents) and the one RemoteFunction.
local ClientToServerEvents = {
	"SelectFaction",
	"SelectDifficulty",
	"EnterBuilding",
	"StartWave",
	"PlaceUnit",
	"UpgradeUnit",
	"SellUnit",
	"ToggleSpeed",
	"RestartGame",
}

local ClientToServerFunctions = {
	"GetGameState",
}

-- Server → Client broadcasts (RemoteEvents).
local ServerToClientEvents = {
	"PhaseChanged",
	"WaveChanged",
	"EconomyChanged",
	"LivesChanged",
	"UnitPlaced",
	"UnitUpgraded",
	"UnitSold",
	"GameResult",
	"SpeedChanged",
}

-- Builds (or fully replaces) the ReplicatedStorage/Remotes folder.
function createRemotes()
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage

	for _, name in ipairs(ClientToServerEvents) do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in ipairs(ClientToServerFunctions) do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in ipairs(ServerToClientEvents) do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	return folder
end

-- Flat name map for RemoteHandlers / RemoteClient ergonomics.
local Names = {}
for _, name in ipairs(Validation.RemoteNames) do
	Names[name] = name
end
for _, name in ipairs(ServerToClientEvents) do
	Names[name] = name
end

return {
	Names = Names,
	ClientToServerEvents = ClientToServerEvents,
	ClientToServerFunctions = ClientToServerFunctions,
	ServerToClientEvents = ServerToClientEvents,
	createRemotes = createRemotes,
}
