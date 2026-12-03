# Kircholm 1605 — Map Design & Asset Reuse Plan

- **Map ID:** `kircholm1605` (`defaultMapId`)
- **Theme:** Battle of Kircholm (Sept 27, 1605) — Livonian autumn meadow by the Daugava (Dźwina) River
- **Concept Art:** [kircholm_concept.jpg](../art/maps/kircholm1605/kircholm_concept.jpg)
- **Status:** Built & verified in `MapsConfig.luau`, `MapLoader.luau`, and `TowerDefense.rbxlx` (`ServerStorage/MapSceneryTemplates` + `ServerStorage/Maps/kircholm1605/Scenery`)

---

## 1. Gameplay Geometry & Path Spec

Total playable footprint: **~200 × 140 studs** (within a **~300 × 240** scenic surround so `CameraMaxZoomDistance = 150` in `CameraController` never shows void edges).

### Waypoints (West → East S-Curve, ~232 studs, Stream Valley + Ridge Flank)
| # | Coordinate `{x, y, z}` | Landmark | Segment Length |
|---|---|---|---|
| 1 | `{ x = -95, y = 0, z = 15 }` | West Forest Ford & Stream Valley (Spawn) | — |
| 2 | `{ x = -55, y = -0.5, z = 15 }` | Low Meadow Dip | 40 studs |
| 3 | `{ x = -25, y = 0.5, z = -25 }` | North-West Ridge Slope | 50 studs |
| 4 | `{ x = 20, y = 0.5, z = -25 }` | Ridge Crest Road | 45 studs |
| 5 | `{ x = 45, y = 0, z = 15 }` | South-East Descent | ~47.2 studs |
| 6 | `{ x = 95, y = 0.5, z = 15 }` | East PLC Palisade Gate (Exit) | 50 studs |

### Build Nodes (12 total)
Designed around `UnitsConfig.luau` attack ranges (`pikeman = 8–12`, `winged_hussar = 18–22`, `musketeer = 24–32`, `cannoneer = 30–38`):

| Node ID | Position `{x, y, z}` | Size | Tactical Role |
|---|---|---|---|
| `n1` | `{ x = -70, y = 0, z = 8 }` | `5×1×5` | Close flank north of West straight (7 studs from path — Pikeman-ready) |
| `n2` | `{ x = -70, y = 0, z = 22 }` | `5×1×5` | Close flank south of West straight (7 studs — Pikeman-ready) |
| `n3` | `{ x = -47, y = 0, z = 10 }` | `5×1×5` | Inner corner of Entry bend (Pikeman / Hussar choke) |
| `n4` | `{ x = -25, y = 0, z = -17 }` | `5×1×5` | Inner corner of NW bend (covers diagonal + crest) |
| `n5` | `{ x = 0, y = 0, z = -32 }` | `5×1×5` | North flank of Ridge Crest (7 studs — Pikeman-ready) |
| `n6` | `{ x = 20, y = 0, z = -17 }` | `5×1×5` | Inner corner of NE bend (covers crest + SE sweep) |
| `n7` | `{ x = 40, y = 0, z = 22 }` | `5×1×5` | Outer south corner of SE bend (Pikeman / Hussar) |
| `n8` | `{ x = 68, y = 0, z = 8 }` | `5×1×5` | Close flank north before PLC Gate (7 studs) |
| `n9` | `{ x = 68, y = 0, z = 22 }` | `5×1×5` | Close flank south before PLC Gate (7 studs) |
| `n10` | `{ x = -2, y = 2, z = -10 }` | `5×1×5` | **Elevated West Ridge Bastion (`y+2`)** — Musketeer/Cannoneer multi-segment overlook |
| `n11` | `{ x = 18, y = 2, z = -5 }` | `5×1×5` | **Elevated East Ridge Bastion (`y+2`)** — Musketeer/Cannoneer multi-segment overlook |
| `n12` | `{ x = -34, y = 1.5, z = 25 }` | `5×1×5` | **Elevated Riverbank Knoll (`y+1.5`)** — West straight + Entry bend coverage |

---

## 2. Asset Reuse Plan (Zone-by-Zone)

Every asset ID below is recorded in [asset-catalog.md](../rcs/asset-catalog.md) and designed to be **reused across Kircholm, Chocim 1621, and future Rzeczpospolita maps** (via `ServerStorage` / `Workspace.MapScenery` templates cloned or positioned per map):

| Zone | Visual Purpose | Reused Asset IDs (`asset-catalog.md`) | Reuse Across Other Maps |
|---|---|---|---|
| **West Entry Ford** | Stream crossing + timber bridge at spawn (`x ≈ -95`) | Wooden Bridge (`5239084052` / `11935185367`), Rocks (`2128776869`), Bushes (`75262562798094`) | Chocim river/ravine crossings |
| **North Livonian Woods & Marsh** | Dense pine/autumn birch border + *chevaux-de-frise* spikes (`z ≈ -48..-80`) | Pine Pack (`121575291347417`), Birch Trees (`119994048581892`, `95316078430275`, `82203616628414`), Rocks (`2128776869`), Spiked Barricades (`346351860`, `346351932`), Fences (`121130511685847`) | Universal forest/border kit for all PLC maps |
| **Central Kircholm Ridge** | Stepped grassy berm + fortified earthwork rim around `n10` & `n11` | Sandbags (`129073963172340`, `12651656400`), Crates/Barrels (`102693581342085`), Decorative Cannon (`140528435158568`) + custom `Part`/`WedgePart` grassy hill | Sandbags/crates/cannons reused on Chocim redoubts |
| **Sunken Wagon Road** | Rutted dirt S-curve path + roadside markers/bushes | Mud/Dirt Decals (`17512928961`, `93828098060627`), Grass/Bush kit (`71980637279487`), Fence fragments (`121130511685847`) | Shared road material/trim kit |
| **Daugava River (South Flank)** | Blue-slate river strip, sandy bank, boulders, wooden piers (`z ≈ +48..+82`) | Water Dock/Pier (`113684099415588`), Rock Pack (`2128776869`), Bushes (`104677047075873`) + transparent/textured water `Part` | Any riverfront map (e.g., Dniester at Chocim) |
| **East PLC Palisade & Camp** | Defended exit (`x ≈ +92..+118`): palisade wall, gatehouse, banners, tents, wagons | Palisade (`37667772`, `37667557`, `37667700`), Gate (`139492148230148` / `130746300760616`), Banners (`105173931053574`, `8562436264`), Tents (`4288562997`, `77905323`), Wagon (`17721327483`), Barrels (`102693581342085`), Campfire (`8636042955`) | **Core Rzeczpospolita Base Kit** — every PLC defense map can drop this camp behind the exit |

---

## 3. Technical & Safety Guardrails (For Build Phase)

1. **Mouse Raycast Protection (`PlacementController`):**
   - `PlacementController.luau` uses `mouse.Hit.Position` to detect hovered build nodes.
   - All decorative scenery in `MapScenery` (trees, foliage, rocks, fences, palisades, ridge slopes, banners) **must have `CanQuery = false`** and `Anchored = true` so clicking a build node is never blocked by an overhanging branch or sandbag.
2. **Creator Store Hygiene on Insert:**
   - When calling `insert_asset` during the build phase, immediately inspect each inserted `Model` via `execute_luau` and **destroy any embedded `Script`, `LocalScript`, `ModuleScript`, or `Weld`/`Motor6D` surprises** before storing them as clean static templates.
   - Normalize colors on banners/tents to the Rzeczpospolita palette (`Style.luau`: Crimson `152, 28, 40`, BorderGold `196, 150, 62`, Parchment `246, 238, 220`).
3. **Hybrid Loader Architecture (`MapLoader.luau`):**
   - Keep `MapsConfig.kircholm1605` as the single source of truth for `waypoints`, `buildNodes` (including elevated `y` values), `groundColor`, `pathColor`, and `nodeColor`.
   - Store the decorated reusable scenery kit in Studio (`ServerStorage/MapSceneryTemplates` + per-map `ServerStorage/Maps/kircholm1605/Scenery`) so `MapLoader.build()` clones/parents it cleanly into `Workspace.Map` alongside procedural path & node pads, and `RestartGame` stays deterministic.
4. **Tests & Sync:**
   - When updating `MapsConfig.kircholm1605`, check `tests/unit/*` and `tests/studio/smoke.server.luau` for any assertions tied to node count (`6` vs `12`) or waypoint length, and sync both `src/` and `TowerDefense.rbxlx`.
