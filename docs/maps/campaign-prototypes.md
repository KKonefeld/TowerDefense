# Rzeczpospolita Campaign — Map Prototypes

All 9 historical maps are prototyped in [MapsConfig.luau](../../src/shared/engine/config/MapsConfig.luau) and [WavesConfig.luau](../../src/shared/engine/config/WavesConfig.luau) (schema-validated via `Config.validateAll`), reusing props cataloged in [asset-catalog.md](../rcs/asset-catalog.md). Detailed historical topography and zone-by-zone asset placement live in [historical-blueprints.md](./historical-blueprints.md).

`defaultMapId` remains `kircholm1605` so the v1 baseline and smoke suite stay unchanged; swap `defaultMapId` (or wire a map picker) to preview any prototype in `MapLoader`.

| # | Map ID | Battle & Year | Attacker Faction | Layout Archetype | Nodes | Reusable Asset Kits (`asset-catalog.md`) |
|---|---|---|---|---|---:|---|
| 1 | `kircholm1605` | Kircholm 1605 | `sweden` | v1 straight baseline (S-curve plan in [kircholm1605.md](./kircholm1605.md)) | 6 (12 planned) | Pine/Birch, Rocks, Bridge, Dock, Sandbags, PLC Camp |
| 2 | `kluszyn1610` | Kłuszyn 1610 | `muscovy` | Twin-lane village fences merging at crossroads (`branches` ready) | 10 | Wooden Fence Pack, Birch/Pine, Wagons, Campfire |
| 3 | `chocim1621` | Chocim 1621 | `ottomans` | Fortified Dniester zig-zag camp (`TowerDefense.rbxlx` v2 parity) | 14 | Palisade, Sandbags, Tents, Banners, Water Dock |
| 4 | `oliwa1627` | Oliwa 1627 | `sweden` | Coastal sandbar & wooden sea piers | 9 | Water Dock/Pier, Wooden Bridge, Sandbags, Barrels, Rocks |
| 5 | `smolensk1633` | Smoleńsk 1633 | `muscovy` | Siege trench switchbacks + north parapet (`n10 y+2`) | 10 | Sandbags, Spiked Barricades, Palisade, Gate, Cannon |
| 6 | `zbaraz1649` | Zbaraż 1649 | `ottomans` | Wagon *tabor* ring + inner redoubt (`branches` ready) | 10 | Wooden Wagon ring, Sandbags, Palisade, Spiked Barricades, Tents |
| 7 | `jasnagora1655` | Jasna Góra 1655 | `sweden` | 270° spiral hill climb to `y+4` sanctuary plateau | 10 | Gate, Palisade, Pine Pack, Sandbags, Banners |
| 8 | `kamieniec1672` | Kamieniec Podolski 1672 | `ottomans` | Smotrycz canyon rim & narrow bridge chokepoint | 10 | Rock Pack cliffs, Wooden Bridge, Gate, Banners, Cannon |
| 9 | `wieden1683` | Wiedeń 1683 | `ottomans` | Ottoman siege camp gauntlet + Kahlenberg relief ridge | 12 | Tents, Sandbags, Banners, Campfire, Cannons, Barrels |

> **Note on `branches`:** `kluszyn1610` and `zbaraz1649` already carry validated `branches` tables in `MapsConfig.luau`. Until `EnemyService.luau` and `MapLoader.luau` add branch-path rendering/selection, both maps route along their primary `waypoints` cleanly without errors.
