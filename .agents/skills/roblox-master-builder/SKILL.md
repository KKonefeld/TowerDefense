---
name: roblox-master-builder
description: Mandatory hard rules for high-detail Roblox map architecture, Blender 3D asset limits, and automated Luau grounding/alignment verification.
---

# Roblox Master Builder & Alignment Hard Rules

You MUST follow every rule in this document whenever building maps, creating 3D assets, or placing objects in Roblox Studio or Blender. Never mark a task complete until the Verification Audit passes.

## 1. Map Architecture & Anti-Blockiness Rules
- **Zero Giant Monoliths:** Never build walls, floors, cliffs, or roofs out of single large `SmoothPlastic` parts. Break every structure into modular sections with recessed panels, stone foundations, timber framing, pillars, baseboards, and roof overhangs (minimum 0.2 to 0.5 stud depth offsets).
- **Material & Color Variety:** Every building or environment zone MUST combine at least 3 distinct `Materials` (such as `Cobblestone`, `WoodPlanks`, `Slate`, `Brick`, `CorrodedMetal`, `Fabric`) and subtle color tone variations. Never use default grey `Plastic`.
- **Layered Environmental Clutter:** Never leave empty flat floors or bare terrain. Populate walkable areas with clusters of scaled props (crates, barrels, lanterns, fences, weapon racks, foliage tufts, rocks, banners) sized accurately to a 5-stud-tall R6 character.
- **Atmosphere & Terrain:** Use sculpted `Terrain` (`Ground`, `Grass`, `Mud`, `Rock`) instead of flat baseplates. Ensure `Lighting` uses `Realistic` technology with `Atmosphere`, `ColorCorrection`, `Bloom`, and `SunRays`.
- **Modular Kit Workflow:** When building complex scenes, first create 4–6 reusable, high-detail modular assets inside `ServerStorage.MapKit`, then clone, rotate, and assemble them into the final layout rather than spawning crude primitive shapes.

## 2. Blender & 3D Mesh Import Rules
- **Scale & Origin:** Model in Roblox Stud scale (`1 stud = 0.28 meters`). Place the mesh origin at the bottom-center (`Z = 0` or `Y = 0` base) so objects snap cleanly to floors without floating.
- **Triangle & Texture Limits:** Keep every single mesh part under **10,000 triangles** (under **4,000 triangles** for avatar accessories/weapons). Keep textures at **1024x1024** max resolution.
- **Export & Collision:** Export as `.glb` or `.fbx` with baked materials/textures. In Roblox Studio, set `CollisionFidelity` to `Box` for small props/clutter and `Hull` for rocks/structures (`Default` only when exact walkable interiors are needed).

## 3. Mandatory Alignment & Grounding Audit (Run After Every Placement)
After spawning, moving, or building ANY object in Roblox Studio, you MUST execute a Luau verification script via Studio MCP to audit and auto-fix placements before responding to the user:

```lua
local Workspace = game:GetService("Workspace")
local TARGET_FOLDER = Workspace -- Change to specific target folder/model being edited

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local fixedCount = 0
local overlapWarnings = {}

for _, item in ipairs(TARGET_FOLDER:GetDescendants()) do
	if item:IsA("Model") and item.PrimaryPart or (item:IsA("Model") and not item:FindFirstChildOfClass("Humanoid")) then
		local cf, size = item:GetBoundingBox()
		local bottomCenter = cf.Position - Vector3.new(0, size.Y / 2, 0)
		local rayOrigin = bottomCenter + Vector3.new(0, 1.5, 0)

		rayParams.FilterDescendantsInstances = {item}
		local hit = Workspace:Raycast(rayOrigin, Vector3.new(0, -10, 0), rayParams)

		if hit then
			local gap = bottomCenter.Y - hit.Position.Y
			if math.abs(gap) > 0.05 and math.abs(gap) < 5 then
				item:PivotTo(item:GetPivot() - Vector3.new(0, gap, 0))
				fixedCount += 1
			end
		end
	elseif item:IsA("BasePart") and item.Parent == TARGET_FOLDER and item.Anchored then
		-- Check for identical coplanar Z-fighting parts
		local overlapping = Workspace:GetPartsInPart(item)
		for _, other in ipairs(overlapping) do
			if other ~= item and other.Anchored and (item.Position - other.Position).Magnitude < 0.02 and (item.Size - other.Size).Magnitude < 0.02 then
				table.insert(overlapWarnings, item:GetFullName() .. " overlaps " .. other:GetFullName())
			end
		end
	end
end

print(string.format("[Alignment Audit] Snapped %d floating models to ground. Z-fighting overlaps found: %d", fixedCount, #overlapWarnings))
for _, warnMsg in ipairs(overlapWarnings) do
	warn("[Z-Fighting] " .. warnMsg)
end
```

## 4. Final Self-Check Before Finishing Any Turn
1. Confirm all newly created parts/models are anchored (unless physics-driven) and grouped cleanly into named Folders or Models.
2. Verify doorways are at least 4 studs wide by 6.5 studs tall so R6/R15 characters never get stuck.
3. Include a 3-line summary at the end of your response stating: (a) Materials/details added, (b) Models snapped to ground, and (c) Zero Z-fighting/clipping confirmed.
