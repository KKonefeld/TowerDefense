--[[
	FlagWaveController.luau — drives Blender-rigged SK_PLCBanner1605 bone chains
	(Pole -> Flag1 -> Flag2 -> Flag3 -> Flag4) with a smooth, continuous
	breeze wave matching the Blender PLCBannerWave loop (2.0 s period).
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local FlagWaveController = {}

local BONE_SPECS = {
	{ name = "Flag1", amp = 0.11, lag = 0.0 },
	{ name = "Flag2", amp = 0.16, lag = 0.85 },
	{ name = "Flag3", amp = 0.22, lag = 1.75 },
	{ name = "Flag4", amp = 0.27, lag = 2.65 },
}

local WAVE_SPEED = math.pi -- 2.0 second full cycle (matches 60 frames @ 30 FPS)

type BannerEntry = {
	model: Model,
	phaseOffset: number,
	bones: { { bone: Bone, upAxis: Vector3, rollAxis: Vector3, amp: number, lag: number } },
}

local tracked: { [Model]: BannerEntry } = {}
local bannerCounter = 0
local connRender: RBXScriptConnection? = nil
local connTagAdded: RBXScriptConnection? = nil
local connTagRemoved: RBXScriptConnection? = nil
local connWsAdded: RBXScriptConnection? = nil

local function registerBanner(model: Model)
	if tracked[model] ~= nil then
		return
	end
	if not model:IsDescendantOf(Workspace) then
		return
	end
	local root = model:FindFirstChild("RootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end

	local poleUpWorld = root.CFrame.UpVector
	local poleLookWorld = root.CFrame.LookVector
	local boneList = {}

	for _, spec in ipairs(BONE_SPECS) do
		local bone = root:FindFirstChild(spec.name, true)
		if bone ~= nil and bone:IsA("Bone") then
			-- Derive local rotation axes once from rest WorldCFrame so breeze always flexes horizontally
			local upAxis = bone.WorldCFrame:VectorToObjectSpace(poleUpWorld).Unit
			local rollAxis = bone.WorldCFrame:VectorToObjectSpace(poleLookWorld).Unit
			table.insert(boneList, {
				bone = bone,
				upAxis = upAxis,
				rollAxis = rollAxis,
				amp = spec.amp,
				lag = spec.lag,
			})
		end
	end

	if #boneList == 0 then
		return
	end

	bannerCounter += 1
	tracked[model] = {
		model = model,
		phaseOffset = bannerCounter * 1.15,
		bones = boneList,
	}
end

local function scanWorkspace()
	for _, tagged in ipairs(CollectionService:GetTagged("AnimatedPLCBanner")) do
		if tagged:IsA("Model") then
			registerBanner(tagged)
		end
	end
	local mapFolder = Workspace:FindFirstChild("Map")
	if mapFolder ~= nil then
		for _, desc in ipairs(mapFolder:GetDescendants()) do
			if desc:IsA("Model") and desc:FindFirstChild("RootPart") then
				if desc.RootPart:FindFirstChild("Flag1", true) ~= nil then
					registerBanner(desc)
				end
			end
		end
	end
end

function FlagWaveController.start()
	if connRender ~= nil then
		return
	end

	scanWorkspace()

	connTagAdded = CollectionService:GetInstanceAddedSignal("AnimatedPLCBanner"):Connect(function(inst)
		if inst:IsA("Model") then
			registerBanner(inst)
		end
	end)

	connTagRemoved = CollectionService:GetInstanceRemovedSignal("AnimatedPLCBanner"):Connect(function(inst)
		if inst:IsA("Model") then
			tracked[inst] = nil
		end
	end)

	connWsAdded = Workspace.ChildAdded:Connect(function(child)
		if child.Name == "Map" then
			task.defer(scanWorkspace)
		end
	end)

	local elapsed = 0
	connRender = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		for model, entry in pairs(tracked) do
			if model.Parent == nil then
				tracked[model] = nil
			else
				local basePhase = elapsed * WAVE_SPEED + entry.phaseOffset
				for _, b in ipairs(entry.bones) do
					local swing = b.amp * math.sin(basePhase - b.lag)
					local tilt = b.amp * 0.20 * math.cos(basePhase - b.lag + 0.5)
					b.bone.Transform = CFrame.fromAxisAngle(b.upAxis, swing) * CFrame.fromAxisAngle(b.rollAxis, tilt)
				end
			end
		end
	end)
end

return FlagWaveController
