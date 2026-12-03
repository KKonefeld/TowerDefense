--[[
	AudioController.luau — Rzeczpospolita SoundService mixer & tactical SFX.
	Configures SoundGroups (Music, CombatSFX, UI), plays directional 3D /
	2D SFX for musket volleys, cannon thunder, pike thrusts, builds, upgrades,
	waves, and provides a toggleable Mute control for the HUD.
]]

local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local RemoteClient = require(script.Parent.Parent.RemoteClient)

local AudioController = {}

local muted = false
local groups: { [string]: SoundGroup } = {}

-- Pre-approved Creator Store / built-in Roblox SFX IDs (with safe pcall fallback).
local SFX_IDS = {
	musket = "rbxassetid://160212768",
	cannon = "rbxassetid://138186576",
	crossbow = "rbxassetid://12222200",
	melee = "rbxassetid://12222216",
	place = "rbxassetid://12221967",
	upgrade = "rbxassetid://12222253",
	sell = "rbxassetid://12221976",
	wave = "rbxassetid://1837849285",
	victory = "rbxassetid://1837879082",
	defeat = "rbxassetid://1838626745",
}

local function ensureGroup(name: string, volume: number): SoundGroup
	local existing = SoundService:FindFirstChild(name)
	if existing ~= nil and existing:IsA("SoundGroup") then
		existing.Volume = volume
		return existing
	end
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Volume = volume
	group.Parent = SoundService
	return group
end

local function play2D(id: string, groupName: string, volume: number, pitch: number?)
	if muted then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = pitch or 1
	sound.SoundGroup = groups[groupName]
	sound.Parent = SoundService
	pcall(function()
		sound:Play()
	end)
	Debris:AddItem(sound, 4)
end

local function play3D(id: string, worldPos: Vector3, groupName: string, volume: number, pitch: number?)
	if muted then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "SFXAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = worldPos
	anchor.Parent = Workspace

	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = pitch or 1
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = 140
	sound.SoundGroup = groups[groupName]
	sound.Parent = anchor
	pcall(function()
		sound:Play()
	end)
	Debris:AddItem(anchor, 3.5)
end

function AudioController.isMuted(): boolean
	return muted
end

function AudioController.setMuted(value: boolean)
	muted = value
	SoundService.RespectFilteringEnabled = true
	for _, group in pairs(groups) do
		group.Volume = if muted then 0 else (group.Name == "Music" and 0.35 or 0.7)
	end
end

function AudioController.start()
	groups.Music = ensureGroup("Music", 0.35)
	groups.CombatSFX = ensureGroup("CombatSFX", 0.7)
	groups.UI = ensureGroup("UI", 0.65)

	RemoteClient.onUnitFired(function(payload)
		if payload == nil or payload.phase ~= "fire" then
			return
		end
		local origin = payload.origin
		local pos = type(origin) == "table" and Vector3.new(origin.x, origin.y + 1.5, origin.z) or Vector3.new(0, 2, 0)
		local uid = payload.unitId
		local jitter = 0.94 + math.random() * 0.12
		if uid == "cannoneer" then
			play3D(SFX_IDS.cannon, pos, "CombatSFX", 0.6, jitter)
		elseif uid == "musketeer" or uid == "hajduk" or uid == "lisowczyk" then
			play3D(SFX_IDS.musket, pos, "CombatSFX", 0.45, jitter)
		elseif uid == "arbalestier" then
			play3D(SFX_IDS.crossbow, pos, "CombatSFX", 0.4, jitter)
		else
			play3D(SFX_IDS.melee, pos, "CombatSFX", 0.38, jitter)
		end
	end)

	RemoteClient.onUnitPlaced(function()
		play2D(SFX_IDS.place, "UI", 0.45, 1.05)
	end)

	RemoteClient.onUnitUpgraded(function()
		play2D(SFX_IDS.upgrade, "UI", 0.5, 1.1)
	end)

	RemoteClient.onUnitSold(function()
		play2D(SFX_IDS.sell, "UI", 0.45, 0.95)
	end)

	RemoteClient.onWaveChanged(function(payload)
		if payload ~= nil and (payload.waveNumber or 0) > 0 then
			play2D(SFX_IDS.wave, "CombatSFX", 0.5, 1)
		end
	end)

	RemoteClient.onGameResult(function(payload)
		if payload ~= nil and payload.result == "Victory" then
			play2D(SFX_IDS.victory, "UI", 0.65, 1)
		elseif payload ~= nil and payload.result == "Defeat" then
			play2D(SFX_IDS.defeat, "UI", 0.65, 1)
		end
	end)
end

return AudioController
