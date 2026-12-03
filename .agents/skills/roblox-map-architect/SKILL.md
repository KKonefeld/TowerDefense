---
name: roblox-map-architect
description: >-
  Enforces high-detail environment design, architectural trim, material variety,
  modular MapKit-first construction, and strict bounding-box alignment, grounding,
  z-fighting, and orientation checks in Roblox Studio. Use whenever building,
  editing, or placing map geometry, structures, terrain, lighting, or props.
---

# Roblox Map & Alignment Standards

Whenever building, editing, or placing assets in Roblox Studio, follow a **2-pass workflow (Build -> Audit)** and enforce every standard below.

## 1. Anti-Blockiness & Detailing Rules
- **No Giant Monoliths:** Never build walls, floors, or roofs out of single large `SmoothPlastic` parts. Break surfaces into modular sections with recessed panels, stone/wood trims, pillars, baseboards, and cornices (minimum `0.2`–`0.5` stud depth offsets).
- **Material & Color Variation:** Every structure must use at least 3 distinct `Materials` (e.g., `Cobblestone`, `WoodPlanks`, `Slate`, `Brick`, `CorrodedMetal`) and subtle color value shifts so surfaces never look flat.
- **Clutter & Storytelling Props:** Never leave empty flat floors or bare terrain. Populate areas with layered small props (crates, barrels, lanterns, fences, grass tufts, pebbles, banners) scaled realistically to a 5-stud-tall R6 character.
- **Terrain & Lighting:** Use sculpted `Terrain` (with `Ground`, `Grass`, `Mud`, `Rock`) instead of flat baseplates, and configure `Lighting` with `Realistic` (or `Future` on older engine builds) technology alongside `Atmosphere` and `SunRays`.

## 2. Reusable Modular Kit Workflow (`ServerStorage.MapKit`)
Before constructing a full area from scratch, build a reusable kit of 5–10 detailed modular pieces inside `ServerStorage > MapKit` first (for example: modular wall segment with stone base/timber framing/roof overhang, lantern post, supply crate cluster, barricade):
1. Build and inspect the modular kit pieces first.
2. Clone and arrange pieces from `ServerStorage.MapKit` along paths/layouts with slight rotation/position variation for natural diversity.
3. Run the mandatory grounding & alignment audit after placement.

## 3. Mandatory Alignment & Grounding Audit (Run After Every Build)
After spawning or moving ANY model or part in Roblox Studio, run a Luau verification pass via the `Roblox_Studio` MCP (`execute_luau`) before finishing your turn. You can adapt [alignment_audit.luau](./scripts/alignment_audit.luau):

1. **Zero Floating Objects:** Raycast downward from each placed asset's `BoundingBox` bottom center to verify it rests flush on the ground/floor (`gap <= 0.05` studs). Snap its `Pivot` or `CFrame` to the hit surface if floating.
2. **Zero Unintended Clipping & Z-Fighting:** Check `workspace:GetPartsInPart` / bounding-box overlaps on structural walls, doorways, and props to ensure walls meet cleanly at corners without z-fighting (overlapping faces on the exact same plane).
3. **Orientation Check:** Verify that doors, windows, stairs, and props face outward / walkable paths properly using `LookVector` checks.
4. **Screen Capture & Report:** Take a Studio screenshot (`screen_capture`) when available and output a brief alignment summary confirming 0 floating parts, 0 z-fighting overlaps, and verified orientations.
