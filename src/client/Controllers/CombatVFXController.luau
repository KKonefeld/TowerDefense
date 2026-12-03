--[[
	CombatVFXController.luau — drives R15 idle/walk/attack animations,
	volumetric musket & cannon smoke billows, muzzle flashes, tracers,
	cannonball shockwaves, melee slash sparks, and enemy overhead HP bars.
]]

local Debris = game:GetService("Debris")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ConfigFolder = Shared:WaitForChild("engine"):WaitForChild("config")
local EnemiesConfig = require(ConfigFolder:WaitForChild("EnemiesConfig"))

local RemoteClient = require(script.Parent.Parent.RemoteClient)

local CombatVFXController = {}

local MUSKET_SMOKE_TEX = "rbxassetid://90281344363085"
local MUZZLE_FLASH_TEX = "rbxassetid://88102257032883"
local CANNON_BLAST_TEX = "rbxassetid://78771929855149"

local unitRecords: { [string]: { model: Instance, animator: Animator?, attackTrack: AnimationTrack?, muzzle: Attachment? } } = {}
local registeredSeqIds: { [string]: string } = {}

local function getOrCreateAnimator(model: Instance): Animator?
	local container: Instance? = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
	if container == nil then
		return nil
	end
	local animator = container:FindFirstChildOfClass("Animator")
	if animator == nil then
		animator = Instance.new("Animator")
		animator.Parent = container
	end
	return animator
end

local function resolveSequenceAnimation(model: Instance, seqName: string, cacheKey: string): Animation?
	local cached = registeredSeqIds[cacheKey]
	if cached == nil then
		local animSaves = model:FindFirstChild("AnimSaves")
		local ks = animSaves and animSaves:FindFirstChild(seqName)
		if ks == nil then
			local unitModels = ReplicatedStorage:FindFirstChild("UnitModels")
			local enemyModels = ReplicatedStorage:FindFirstChild("EnemyModels")
			local unitId = model:GetAttribute("unitId")
			local enemyId = model:GetAttribute("enemyId")
			local lookupList = {}
			if type(unitId) == "string" and unitModels ~= nil then
				table.insert(lookupList, unitModels:FindFirstChild(unitId))
			end
			if type(enemyId) == "string" and enemyModels ~= nil then
				table.insert(lookupList, enemyModels:FindFirstChild(enemyId))
			end
			if unitModels ~= nil then
				table.insert(lookupList, unitModels:FindFirstChild("pikeman"))
				table.insert(lookupList, unitModels:FindFirstChild("musketeer"))
			end
			for _, tpl in ipairs(lookupList) do
				local fallbackSaves = tpl and tpl:FindFirstChild("AnimSaves")
				ks = fallbackSaves and fallbackSaves:FindFirstChild(seqName)
				if ks ~= nil then
					break
				end
			end
		end
		if ks ~= nil and ks:IsA("KeyframeSequence") then
			local ok, seqId = pcall(function()
				return KeyframeSequenceProvider:RegisterKeyframeSequence(ks:Clone())
			end)
			if ok and type(seqId) == "string" and seqId ~= "" then
				registeredSeqIds[cacheKey] = seqId
				cached = seqId
			end
		end
	end
	if cached ~= nil then
		local anim = Instance.new("Animation")
		anim.Name = seqName
		anim.AnimationId = cached
		return anim
	end
	return nil
end

local function playAnimation(animator: Animator?, animObj: Instance?, looped: boolean, priority: Enum.AnimationPriority): AnimationTrack?
	if animator == nil or animObj == nil or not animObj:IsA("Animation") or animObj.AnimationId == "" then
		return nil
	end
	local ok, track = pcall(function()
		local loaded = animator:LoadAnimation(animObj)
		loaded.Looped = looped
		loaded.Priority = priority
		loaded:Play(0.1)
		return loaded
	end)
	if ok then
		return track
	end
	return nil
end

local function findMuzzleAttachment(model: Instance): Attachment?
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("Attachment") and desc.Name == "Muzzle" then
			return desc
		end
	end
	return nil
end

local function attachUnitRig(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	task.spawn(function()
		local unitInstanceId = instance:GetAttribute("unitInstanceId")
		if type(unitInstanceId) ~= "string" then
			task.wait(0.05)
			unitInstanceId = instance:GetAttribute("unitInstanceId")
		end
		if type(unitInstanceId) ~= "string" or instance.Parent == nil then
			return
		end

		local animator = getOrCreateAnimator(instance)
		if animator == nil then
			local waited = instance:WaitForChild("AnimationController", 2) or instance:WaitForChild("Humanoid", 2)
			if waited ~= nil then
				animator = getOrCreateAnimator(instance)
			end
		end

		local anims = instance:FindFirstChild("Animations")
		local useKS = instance:GetAttribute("useKeyframeSequences") == true
		local idleSeqName = instance:GetAttribute("idleSequence") or "PikeGuardIdle"
		local attackSeqName = instance:GetAttribute("attackSequence") or "PikeThrust"
		local idleAnim = (useKS and resolveSequenceAnimation(instance, idleSeqName, idleSeqName))
			or (anims and anims:FindFirstChild("Idle"))
		local attackAnim = (useKS and resolveSequenceAnimation(instance, attackSeqName, attackSeqName))
			or (anims and anims:FindFirstChild("Attack"))

		if idleAnim ~= nil then
			playAnimation(animator, idleAnim, true, Enum.AnimationPriority.Idle)
		end

		local attackTrack: AnimationTrack? = nil
		if animator ~= nil and attackAnim ~= nil and attackAnim:IsA("Animation") and attackAnim.AnimationId ~= "" then
			pcall(function()
				attackTrack = animator:LoadAnimation(attackAnim)
				attackTrack.Looped = false
				attackTrack.Priority = Enum.AnimationPriority.Action
			end)
		end

		unitRecords[unitInstanceId] = {
			model = instance,
			animator = animator,
			attackTrack = attackTrack,
			muzzle = findMuzzleAttachment(instance),
		}

		instance.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				local rec = unitRecords[unitInstanceId]
				if rec ~= nil and rec.model == instance then
					unitRecords[unitInstanceId] = nil
				end
			end
		end)
	end)
end

local function attachEnemyRig(instance: Instance)
	if not instance:IsA("Model") and not instance:IsA("BasePart") then
		return
	end

	task.spawn(function()
		if instance:IsA("Model") then
			if instance:FindFirstChildOfClass("AnimationController") == nil and instance:FindFirstChildOfClass("Humanoid") == nil then
				instance:WaitForChild("AnimationController", 2)
			end
			if instance:FindFirstChild("RootPart") == nil and instance:FindFirstChild("Head") == nil then
				instance:WaitForChild("RootPart", 1)
			end
		end
		if instance.Parent == nil then
			return
		end

		local animator = getOrCreateAnimator(instance)
		local anims = instance:FindFirstChild("Animations")
		local useKS = instance:GetAttribute("useKeyframeSequences") == true
		local walkSeqName = instance:GetAttribute("walkSequence")
		local walkAnim = (useKS and type(walkSeqName) == "string" and resolveSequenceAnimation(instance, walkSeqName, walkSeqName))
			or (anims and anims:FindFirstChild("Walk"))
		if walkAnim ~= nil then
			playAnimation(animator, walkAnim, true, Enum.AnimationPriority.Movement)
		end

		local enemyId = instance:GetAttribute("enemyId")
		local enemyConfig = type(enemyId) == "string" and EnemiesConfig.Enemies[enemyId] or nil
		local isBoss = (enemyId == "boss")

		local adornee = instance:IsA("Model")
			and (instance:FindFirstChild("Head") or instance:FindFirstChild("RootPart") or instance.PrimaryPart or instance:FindFirstChildWhichIsA("BasePart"))
			or instance

		if adornee ~= nil and instance:FindFirstChild("OverheadHP") == nil then
			local isSolesPivot = instance:IsA("Model") and instance:FindFirstChild("RootPart") ~= nil
			local yOff = isSolesPivot and (isBoss and 8.0 or 4.9) or (isBoss and 3.8 or 2.4)
			local billboard = Instance.new("BillboardGui")
			billboard.Name = "OverheadHP"
			billboard.Adornee = adornee
			billboard.Size = isBoss and UDim2.new(0, 108, 0, 28) or UDim2.new(0, 62, 0, 12)
			billboard.StudsOffsetWorldSpace = Vector3.new(0, yOff, 0)
			billboard.AlwaysOnTop = true
			billboard.MaxDistance = 160
			billboard.Parent = instance

			if isBoss and enemyConfig ~= nil then
				local title = Instance.new("TextLabel")
				title.Name = "BossName"
				title.BackgroundTransparency = 1
				title.Size = UDim2.new(1, 0, 0, 14)
				title.Position = UDim2.new(0, 0, 0, 0)
				title.Font = Enum.Font.Merriweather
				title.Text = enemyConfig.displayName
				title.TextSize = 12
				title.TextColor3 = Color3.fromRGB(255, 224, 150)
				title.TextStrokeTransparency = 0.2
				title.Parent = billboard
			end

			local bg = Instance.new("Frame")
			bg.Name = "BarBG"
			bg.Size = isBoss and UDim2.new(1, 0, 0, 9) or UDim2.new(1, 0, 1, 0)
			bg.Position = isBoss and UDim2.new(0, 0, 0, 15) or UDim2.new(0, 0, 0, 0)
			bg.BackgroundColor3 = Color3.fromRGB(22, 12, 14)
			bg.BorderSizePixel = 0
			bg.Parent = billboard

			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 3)
			corner.Parent = bg

			local stroke = Instance.new("UIStroke")
			stroke.Color = isBoss and Color3.fromRGB(222, 172, 66) or Color3.fromRGB(70, 40, 44)
			stroke.Thickness = 1.2
			stroke.Parent = bg

			local fill = Instance.new("Frame")
			fill.Name = "Fill"
			fill.Size = UDim2.new(1, -2, 1, -2)
			fill.Position = UDim2.new(0, 1, 0, 1)
			fill.BackgroundColor3 = isBoss and Color3.fromRGB(215, 42, 52) or Color3.fromRGB(190, 46, 52)
			fill.BorderSizePixel = 0
			fill.Parent = bg

			local fillCorner = Instance.new("UICorner")
			fillCorner.CornerRadius = UDim.new(0, 2)
			fillCorner.Parent = fill

			local function updateHp()
				local pct = tonumber(instance:GetAttribute("hpPercent")) or 100
				pct = math.clamp(pct, 0, 100)
				fill.Size = UDim2.new(math.max(0.02, pct / 100), -2, 1, -2)
				if pct > 55 then
					fill.BackgroundColor3 = Color3.fromRGB(80, 195, 92)
				elseif pct > 25 then
					fill.BackgroundColor3 = Color3.fromRGB(230, 172, 48)
				else
					fill.BackgroundColor3 = Color3.fromRGB(214, 48, 52)
				end
			end
			updateHp()
			instance:GetAttributeChangedSignal("hpPercent"):Connect(updateHp)
		end
	end)

	-- Status tint indicator (Slowed = icy cyan outline, Stunned = golden flash)
	if instance:IsA("Model") then
		local statusHighlight = Instance.new("Highlight")
		statusHighlight.Name = "StatusHighlight"
		statusHighlight.Enabled = false
		statusHighlight.FillTransparency = 0.65
		statusHighlight.OutlineTransparency = 0.1
		statusHighlight.Parent = instance

		local function updateStatus()
			local stunned = instance:GetAttribute("stunned") == true
			local slowed = instance:GetAttribute("slowed") == true
			if stunned then
				statusHighlight.Enabled = true
				statusHighlight.FillColor = Color3.fromRGB(255, 210, 60)
				statusHighlight.OutlineColor = Color3.fromRGB(255, 240, 140)
			elseif slowed then
				statusHighlight.Enabled = true
				statusHighlight.FillColor = Color3.fromRGB(90, 185, 255)
				statusHighlight.OutlineColor = Color3.fromRGB(150, 225, 255)
			else
				statusHighlight.Enabled = false
			end
		end
		instance:GetAttributeChangedSignal("stunned"):Connect(updateStatus)
		instance:GetAttributeChangedSignal("slowed"):Connect(updateStatus)
	end
end

local function emitSmokeBurst(originPos: Vector3, direction: Vector3, count: number, scaleMult: number)
	local holder = Instance.new("Part")
	holder.Name = "SmokeBurst"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.lookAt(originPos, originPos + direction)
	holder.Parent = Workspace

	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = MUSKET_SMOKE_TEX
	smoke.LightEmission = 0.15
	smoke.LightInfluence = 0.85
	smoke.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(242, 238, 226)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(192, 188, 182)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(145, 142, 140)),
	})
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45 * scaleMult),
		NumberSequenceKeypoint.new(0.35, 1.35 * scaleMult),
		NumberSequenceKeypoint.new(1, 2.35 * scaleMult),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.3, 0.42),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime = NumberRange.new(1.1, 2.0)
	smoke.Speed = NumberRange.new(3 * scaleMult, 7 * scaleMult)
	smoke.Drag = 3.2
	smoke.Acceleration = Vector3.new(0.5, 1.8, 0.3)
	smoke.SpreadAngle = Vector2.new(28, 24)
	smoke.RotSpeed = NumberRange.new(-90, 90)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.EmissionDirection = Enum.NormalId.Front
	smoke.Enabled = false
	smoke.Parent = holder

	local flash = Instance.new("ParticleEmitter")
	flash.Texture = MUZZLE_FLASH_TEX
	flash.LightEmission = 1
	flash.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.8 * scaleMult),
		NumberSequenceKeypoint.new(0.4, 1.2 * scaleMult),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	flash.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	flash.Lifetime = NumberRange.new(0.08, 0.14)
	flash.Speed = NumberRange.new(0.5, 2)
	flash.EmissionDirection = Enum.NormalId.Front
	flash.Enabled = false
	flash.Parent = holder

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 192, 92)
	light.Range = 9 * scaleMult
	light.Brightness = 3
	light.Parent = holder

	smoke:Emit(count)
	flash:Emit(3)
	task.delay(0.1, function()
		if light.Parent ~= nil then
			light.Enabled = false
		end
	end)
	Debris:AddItem(holder, 2.4)
end

local function spawnTracer(fromPos: Vector3, toPos: Vector3, color: Color3)
	local distance = (toPos - fromPos).Magnitude
	if distance < 0.2 then
		return
	end
	local beamPart = Instance.new("Part")
	beamPart.Name = "Tracer"
	beamPart.Anchored = true
	beamPart.CanCollide = false
	beamPart.CanQuery = false
	beamPart.CanTouch = false
	beamPart.Material = Enum.Material.Neon
	beamPart.Color = color
	beamPart.Transparency = 0.2
	beamPart.Size = Vector3.new(0.09, 0.09, distance)
	beamPart.CFrame = CFrame.lookAt(fromPos:Lerp(toPos, 0.5), toPos)
	beamPart.Parent = Workspace

	TweenService:Create(beamPart, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 1,
		Size = Vector3.new(0.02, 0.02, distance),
	}):Play()
	Debris:AddItem(beamPart, 0.16)
end

local function spawnSplashExplosion(pos: Vector3, radius: number)
	emitSmokeBurst(pos + Vector3.new(0, 0.6, 0), Vector3.new(0, 1, 0), 18, 1.5)

	local ring = Instance.new("Part")
	ring.Name = "CannonShockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 165, 65)
	ring.Transparency = 0.25
	ring.Size = Vector3.new(0.18, 1.5, 1.5)
	ring.CFrame = CFrame.new(pos.X, pos.Y + 0.2, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = Workspace

	local diameter = math.max(3, radius * 2)
	TweenService:Create(ring, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.08, diameter, diameter),
		Transparency = 1,
	}):Play()

	local decalPart = Instance.new("Part")
	decalPart.Name = "BlastDecal"
	decalPart.Anchored = true
	decalPart.CanCollide = false
	decalPart.CanQuery = false
	decalPart.CanTouch = false
	decalPart.Transparency = 1
	decalPart.Size = Vector3.new(diameter * 0.75, 0.1, diameter * 0.75)
	decalPart.CFrame = CFrame.new(pos.X, pos.Y + 0.22, pos.Z)
	decalPart.Parent = Workspace
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = CANNON_BLAST_TEX
	decal.Transparency = 0.15
	decal.Parent = decalPart
	TweenService:Create(decal, TweenInfo.new(0.45), { Transparency = 1 }):Play()

	Debris:AddItem(ring, 0.35)
	Debris:AddItem(decalPart, 0.5)
end

local function bindFolder(folderName: string, handler: (Instance) -> ())
	local wired: { [Instance]: boolean } = {}
	local function wire(container: Instance)
		if wired[container] then
			return
		end
		wired[container] = true
		for _, child in ipairs(container:GetChildren()) do
			handler(child)
		end
		container.ChildAdded:Connect(handler)
	end
	local existing = Workspace:FindFirstChild(folderName)
	if existing ~= nil then
		wire(existing)
	end
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == folderName then
			wire(child)
		end
	end)
end

local function animateShowcaseRig(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local hrp = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("RootPart") or model.PrimaryPart
	if hrp ~= nil and hrp:IsA("BasePart") then
		hrp.Anchored = true
	end
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") and desc ~= hrp then
			desc.Anchored = false
		end
	end

	local animator = getOrCreateAnimator(model)
	local animsFolder = model:FindFirstChild("Animations")
	local useKS = model:GetAttribute("useKeyframeSequences") == true
	if animator == nil or (animsFolder == nil and not useKS) then
		return
	end

	local sequence = {}
	local availableNames = {}
	local idleSeqName = model:GetAttribute("idleSequence")
	local walkSeqName = model:GetAttribute("walkSequence")
	local attackSeqName = model:GetAttribute("attackSequence")
	local ksMap = {
		Idle = type(idleSeqName) == "string" and idleSeqName or nil,
		Walk = type(walkSeqName) == "string" and walkSeqName or nil,
		Attack = type(attackSeqName) == "string" and attackSeqName or nil,
	}
	for _, animName in ipairs({ "Idle", "Walk", "Attack" }) do
		local ksName = ksMap[animName]
		local animObj = nil
		if useKS then
			if type(ksName) == "string" then
				animObj = resolveSequenceAnimation(model, ksName, ksName)
			end
		else
			animObj = animsFolder and animsFolder:FindFirstChild(animName)
		end
		if animObj ~= nil and animObj:IsA("Animation") and animObj.AnimationId ~= "" then
			local displayName = (useKS and type(ksName) == "string" and ksName) or animName
			local ok, track = pcall(function()
				local loaded = animator:LoadAnimation(animObj)
				loaded.Looped = (animName ~= "Attack")
				loaded.Priority = (animName == "Attack") and Enum.AnimationPriority.Action
					or (animName == "Walk" and Enum.AnimationPriority.Movement or Enum.AnimationPriority.Idle)
				return loaded
			end)
			if ok and track ~= nil then
				table.insert(sequence, { name = animName, displayName = displayName, track = track })
				table.insert(availableNames, displayName)
			end
		end
	end

	if #sequence == 0 then
		return
	end

	local titlePrefix = model:GetAttribute("showcaseTitle")
	local anchorPart = hrp or model:FindFirstChild("Head")
	local statusLabel: TextLabel? = nil
	if anchorPart ~= nil and anchorPart:IsA("BasePart") then
		local existingTag = anchorPart:FindFirstChild("ShowcaseAnimTag")
		if existingTag ~= nil then
			existingTag:Destroy()
		end
		local bb = Instance.new("BillboardGui")
		bb.Name = "ShowcaseAnimTag"
		bb.Size = UDim2.new(0, 195, 0, titlePrefix and 46 or 38)
		local _, bboxSize = model:GetBoundingBox()
		local yTag = (anchorPart.Name == "RootPart") and math.max(5.8, bboxSize.Y + 0.8) or 3.6
		bb.StudsOffsetWorldSpace = Vector3.new(0, yTag, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 95
		bb.Parent = anchorPart

		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, 0, 1, 0)
		frame.BackgroundColor3 = Color3.fromRGB(24, 18, 20)
		frame.BackgroundTransparency = 0.2
		frame.BorderSizePixel = 0
		frame.Parent = bb

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = frame

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(218, 172, 74)
		stroke.Thickness = 1.2
		stroke.Parent = frame

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -8, 1, -4)
		lbl.Position = UDim2.new(0, 4, 0, 2)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextColor3 = Color3.fromRGB(248, 224, 150)
		lbl.TextScaled = true
		lbl.Text = "Idle"
		lbl.Parent = frame
		statusLabel = lbl
	end

	local muzzle = findMuzzleAttachment(model)
	local modelLower = model.Name:lower()
	local isGunpowder = modelLower:find("musketeer") ~= nil
		or modelLower:find("hajduk") ~= nil
		or modelLower:find("lisowczyk") ~= nil
		or modelLower:find("cannoneer") ~= nil

	task.spawn(function()
		local idx = 1
		while model.Parent ~= nil do
			local entry = sequence[idx]
			for _, other in ipairs(sequence) do
				if other ~= entry and other.track.IsPlaying then
					pcall(function()
						other.track:Stop(0.12)
					end)
				end
			end
			pcall(function()
				entry.track:Play(0.12)
			end)
			if statusLabel ~= nil then
				local header = (type(titlePrefix) == "string" and (titlePrefix .. "\n") or "")
				statusLabel.Text = string.format("%s▶ %s\n(%s)", header, entry.displayName or entry.name, table.concat(availableNames, " · "))
			end

			if entry.name == "Attack" and muzzle ~= nil and isGunpowder then
				local delaySec = (entry.displayName == "MusketFireReload") and 0.45 or 0.05
				task.delay(delaySec, function()
					if model.Parent == nil then
						return
					end
					local fromPos = muzzle.WorldPosition
					local dir = (hrp and hrp:IsA("BasePart") and hrp.CFrame.LookVector) or Vector3.new(0, 0, 1)
					emitSmokeBurst(fromPos, dir, modelLower:find("cannoneer") ~= nil and 14 or 9, modelLower:find("cannoneer") ~= nil and 1.1 or 0.75)
				end)
			end

			task.wait(entry.name == "Attack" and (entry.displayName == "MusketFireReload" and 3.1 or 1.6) or 2.2)
			idx = (idx % #sequence) + 1
		end
	end)
end

local function wireShowcaseStand()
	local wiredStands: { [Instance]: boolean } = {}
	local function setupStand(stand: Instance)
		if wiredStands[stand] then
			return
		end
		wiredStands[stand] = true
		for _, child in ipairs(stand:GetChildren()) do
			if child:IsA("Model") and child.Name:match("^Showcase") then
				animateShowcaseRig(child)
			end
		end
		stand.ChildAdded:Connect(function(child)
			if child:IsA("Model") and child.Name:match("^Showcase") then
				animateShowcaseRig(child)
			end
		end)
	end

	local existing = Workspace:FindFirstChild("UnitShowcaseStand")
	if existing ~= nil then
		setupStand(existing)
	end
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == "UnitShowcaseStand" then
			setupStand(child)
		end
	end)
end

function CombatVFXController.start()
	bindFolder("Units", attachUnitRig)
	bindFolder("Enemies", attachEnemyRig)
	wireShowcaseStand()

	RemoteClient.onUnitFired(function(payload)
		if payload == nil then
			return
		end
		if payload.phase == "impact" then
			local pos = payload.targetPosition
			if type(pos) == "table" then
				spawnSplashExplosion(Vector3.new(pos.x, pos.y + 0.2, pos.z), payload.splashRadius or 6)
			end
			return
		end

		local unitId = payload.unitId
		local originTbl = payload.origin
		local targetTbl = payload.targetPosition
		if type(originTbl) ~= "table" or type(targetTbl) ~= "table" then
			return
		end

		local rec = payload.unitInstanceId and unitRecords[payload.unitInstanceId] or nil
		if rec ~= nil then
			if rec.attackTrack ~= nil then
				pcall(function()
					rec.attackTrack:Play(0.06)
				end)
			end
			if rec.muzzle ~= nil then
				for _, emitter in ipairs(rec.muzzle:GetChildren()) do
					if emitter:IsA("ParticleEmitter") then
						if emitter.Name == "MusketSmoke" then
							emitter:Emit(unitId == "cannoneer" and 16 or 12)
						elseif emitter.Name == "MuzzleFlash" then
							emitter:Emit(3)
						end
					end
				end
			end
		end

		local fromPos = (rec and rec.muzzle and rec.muzzle.WorldPosition)
			or Vector3.new(originTbl.x, originTbl.y + 1.5, originTbl.z)
		local toPos = Vector3.new(targetTbl.x, targetTbl.y + 1.4, targetTbl.z)
		local dir = (toPos - fromPos)
		if dir.Magnitude < 0.05 then
			dir = Vector3.new(0, 0, -1)
		else
			dir = dir.Unit
		end

		local levelMult = 1 + ((payload.level or 1) - 1) * 0.25
		if unitId == "cannoneer" then
			emitSmokeBurst(fromPos, dir, 18, 1.35 * levelMult)
		elseif unitId == "musketeer" or unitId == "hajduk" or unitId == "lisowczyk" then
			emitSmokeBurst(fromPos, dir, 12, 0.9 * levelMult)
			spawnTracer(fromPos, toPos, Color3.fromRGB(255, 224, 150))
		elseif unitId == "arbalestier" then
			spawnTracer(fromPos, toPos, Color3.fromRGB(220, 235, 245))
		else
			-- Melee strike spark (Pikeman / Winged Hussar)
			spawnTracer(fromPos, toPos, Color3.fromRGB(255, 235, 190))
		end
	end)
end

return CombatVFXController
