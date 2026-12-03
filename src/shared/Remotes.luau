--[[
	Remotes.luau — remote name constants + createRemotes() (runtime-shared).
	This is the ONLY module allowed to touch ReplicatedStorage / RemoteEvent /
	RemoteFunction.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Validation = require(script.Parent.engine.Validation)

local ClientToServerEvents = {
	"SelectFaction",
	"SelectDifficulty",
	"EnterBuilding",
	"StartWave",
	"SkipWave",
	"PlaceUnit",
	"UpgradeUnit",
	"SellUnit",
	"SetTargetMode",
	"ToggleSpeed",
	"RestartGame",
	"SummonUnit",
	"SelectMode",
	"SelectMap",
}

local ClientToServerFunctions = {
	"GetGameState",
}

local ServerToClientEvents = {
	"PhaseChanged",
	"WaveChanged",
	"EconomyChanged",
	"LivesChanged",
	"UnitPlaced",
	"UnitUpgraded",
	"UnitSold",
	"TargetModeChanged",
	"UnitFired",
	"GameResult",
	"SpeedChanged",
	"UnitUnlocked",
	"SummonResult",
	"VoteUpdated",
}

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
