# Master Asset Index & Agent Usage Registry

> **For All Agents / Models:** Start here to see **every** visual asset in the project (Blender `.blend`/`.glb`, Roblox Studio `MaterialVariant` PBR textures, `UnitModels`, `EnemyModels`, `MapKit`, portraits, VFX, and animations), which style rules apply ([art-style-standard.md](./art-style-standard.md)), and what is **production-ready** vs **pending upgrade**.
> - **Machine-readable index:** [assets/asset-registry.json](../../assets/asset-registry.json)
> - **Total on disk:** `210` `.glb` files, `9` `.blend` master scenes, `4` manifests (`.json`), `5` portrait `.jpg`s, `4` VFX `.png`s, `2` `.rbxmx` animations.
> - **Live Studio (`placeId: 127869345544101`):** `36` PBR `MaterialVariant`s, `13` `UnitModels`, `6` `EnemyModels`, `13` `MapKit` assemblies, `7` animations.

---

## Quick Decision Guide for Other Models

| If your task needs... | Use this category / path | Style / Status |
|---|---|---|
| **Standard-compliant Unit or Enemy rigs** | Studio `ReplicatedStorage.UnitModels.{pikeman_lvl1..3, musketeer_lvl1..3}` & `EnemyModels.*`; Disk [modular-unit-assets.md](./modular-unit-assets.md) (`74` GLBs) & [modular-enemy-assets.md](./modular-enemy-assets.md) (`79` GLBs) | **Ready** — Canonical Blender low-poly R6 + Studio `KMK_*` PBR MaterialVariants applied |
| **Unupgraded Allied Units** (`winged_hussar`, `cannoneer`, `arbalestier`, `hajduk`, `lisowczyk`) | Currently Studio `UnitModels` use legacy Roblox R15 bodies + standalone Blender accessories (`SM_HussarWings`, `SM_FieldCannon`, etc.) | **Needs Modular R6 Upgrade** — rebuild to match [art-style-standard.md](./art-style-standard.md) |
| **Clothing, Armor, Leather, Wood PBR Materials (Studio)** | `MaterialService.AssistantMaterials.KMK_*` (`36` variants across `9` families, `StudsPerTile = 1.6`) | **Ready** — Use these instead of default `Plastic`/`Fabric` so units match Blender |
| **Environment & Scenery Building** | Studio `ServerStorage.MapKit.KMK_*` (`13` models) + `assets/models/kircholm/*.glb` (`19` GLBs) | **Ready** — Follow `AGENTS.md` / `roblox-map-architect` (`CanQuery = false`, `Anchored = true`) |
| **UI Thumbnails / Combat VFX / Animations** | [asset-catalog.md](./asset-catalog.md) + `assets/textures/{portraits,vfx}/` | **Ready** — Verified `rbxassetid://` IDs |

---

## 1. Allied Defender Rigs (`ReplicatedStorage.UnitModels` & `assets/models/`)

| Unit ID | Studio Scale | Meshes | Blender Rig / Lv 1–3 Progression | Modular Kit Count | Visual Style Status | Primary Source / Asset IDs |
|---|---:|---:|---|---:|---|---|
| `musketeer` (+ `_lvl1..3`) | `1.58` | `23–31` | `musketeer_lvl1..3.glb` ([musketeer_progression.blend](../../assets/models/musketeer_progression.blend)) | `42` GLBs (`assets/models/modular/musketeer/`) | **Ready** (Canonical + `KMK_*` PBR) | `rbxassetid://136899774777315`, `136415633174649`, `130844490902004` |
| `pikeman` (+ `_lvl1..3`) | `1.58` | `17–28` | `pikeman_lvl1..3.glb` + `sarmatian_pikeman.glb` ([pikeman_progression.blend](../../assets/models/pikeman_progression.blend)) | `32` GLBs (`assets/models/modular/pikeman/`) | **Ready** (Canonical + `KMK_*` PBR) | `rbxassetid://85809050163147`, `128574578668503`, `78161178038288` |
| `winged_hussar` | `0.47` | `28` | Accessories only (`hussar_wings.glb`, `hussar_szyszak_helmet.glb`, `hussar_lance.glb`) | — | **Partial** (R15 block body; needs R6 modular rig + horse) | `118365474070992`, `103844601645479`, `132024515933240` |
| `cannoneer` | `0.43` | `22` | Crew hat + gun only (`sarmatian_delia_czapka.glb`, `plc_cannon_carriage.glb`) | — | **Partial** (R15 block body; needs R6 gunner rig + Lv 1–3) | `75055106706664`, `81409525265994` |
| `arbalestier` | `0.46` | `20` | Crossbow + cap only (`steppe_arbalest.glb`, `SM_CossackPapakha`) | — | **Partial** (R15 block body; needs R6 modular rig + Lv 1–3) | `103821993219314`, `82323803566050` |
| `hajduk` | `0.46` | `25` | Hat + weapons only (`sarmatian_delia_czapka.glb`, `SM_MusketWeapon`, `SM_CossackSabre`) | — | **Partial** (R15 block body; needs R6 modular rig + Lv 1–3) | `81409525265994`, `138276656159829`, `93203423366694` |
| `lisowczyk` | `0.43` | `20` | Hat + carbine only (`SM_MusketWeapon`, `SM_CossackPapakha`, `SM_HussarSzyszak`) | — | **Partial** (R15 block body; needs R6 rider rig + horse) | `138276656159829`, `82323803566050` |

**Standalone Allied Accessory & Weapon GLBs (`assets/models/`, `19` total w/ enemy props):**
`cavalier_hat.glb`, `SM_Bandolier.glb`, `SM_ShootingFork.glb`, `hussar_wings.glb`, `hussar_szyszak_helmet.glb`, `hussar_lance.glb`, `sarmatian_delia_czapka.glb`, `steppe_arbalest.glb`, `plc_cannon_carriage.glb`, `SM_MusketWeapon.glb`.

---

## 2. Enemy Rigs (`ReplicatedStorage.EnemyModels` & `assets/models/`)

All **6** enemies share [enemies_lineup.blend](../../assets/models/enemies_lineup.blend), pass `qa_check` (`0` errors), have separated modular GLBs in `assets/models/modular/enemies/` (`79` files), and are styled in Studio with `KMK_*` PBR MaterialVariants:

| Enemy ID | Studio Scale | Meshes | Modular Parts | Full Rig GLB | Style Status |
|---|---:|---:|---:|---|---|
| `raider` | `2.25` | `22` | `13` (`modular/enemies/raider/`) | [enemy_raider.glb](../../assets/models/enemy_raider.glb) | **Ready** (`120197279420612`) |
| `skirmisher` | `2.15` | `30` | `14` (`modular/enemies/skirmisher/`) | [enemy_skirmisher.glb](../../assets/models/enemy_skirmisher.glb) | **Ready** (`93263323885055`) |
| `cossack_raider` | `2.20` | `26` | `13` (`modular/enemies/cossack_raider/`) | [enemy_cossack_raider.glb](../../assets/models/enemy_cossack_raider.glb) | **Ready** (`125244199741536`) |
| `swedish_pikeman` | `2.45` | `26` | `14` (`modular/enemies/swedish_pikeman/`) | [enemy_swedish_pikeman.glb](../../assets/models/enemy_swedish_pikeman.glb) | **Ready** (`120109459022589`) |
| `heavy` | `2.75` | `24` | `12` (`modular/enemies/heavy/`) | [enemy_heavy.glb](../../assets/models/enemy_heavy.glb) | **Ready** (`110737867344185`) |
| `boss` | `2.90` | `34` | `13` (`modular/enemies/boss/`) | [enemy_boss.glb](../../assets/models/enemy_boss.glb) | **Ready** (`138780395056287`) |

**Standalone Enemy Gear GLBs (`assets/models/`):**
`SM_SwedishMorion.glb`, `SM_SwedishPike.glb`, `SM_CossackPapakha.glb`, `SM_CossackSabre.glb`, `SM_HeavyBurgonet.glb`, `SM_HeavyHalberd.glb`, `SM_BossCommanderHelm.glb`, `SM_BossBulawa.glb` (+ `SM_TimberWatchtower.glb`).

---

## 3. Studio PBR `MaterialVariant` Library (`MaterialService.AssistantMaterials`)

Every family has **4 unique PBR variations** (base + suffix `1`, `2`, `3`) at **`StudsPerTile = 1.6`**, each with `ColorMap`, `NormalMap`, `RoughnessMap`, and `MetalnessMap`. Tint via `BasePart.Color` (see [art-style-standard.md](./art-style-standard.md) palette):

| Family Name (`+ 1..3`) | `BaseMaterial` | Primary Variant `ColorMap` | Intended Use |
|---|---|---|---|
| `KMK_WoolCoatCloth` | `Fabric` | `rbxassetid://96204886855148` | Military wool coats (`LevyBrickRed`, `PLCCrimson`, `SwedishBlue`, `CossackIndigo`) |
| `KMK_RoyalSilkDamask` | `Fabric` | `rbxassetid://72604383767425` | Lv 3 / Boss royal crimson damask, gold-yellow sashes, plumes |
| `KMK_SuedeBuffLeather` | `Leather` | `rbxassetid://108943838485104` | Buff coats (*kollert*), Musketeer Lv 2 vest, Skirmisher suede jerkin |
| `KMK_BootHideLeather` | `Leather` | `rbxassetid://103466994655083` | Boots, baldrics, waist belts, leather straps |
| `KMK_BurnishedArmorSteel` | `Metal` | `rbxassetid://95280571811020` | Morions, cuirasses, *szyszaks*, barrels, blades (`Reflectance ≈ 0.14`) |
| `KMK_BlackenedPlateIron` | `Metal` | `rbxassetid://118425079962561` | Heavy Cuirassier & Boss blackened armor plate (`Reflectance ≈ 0.14`) |
| `KMK_ChasedBrassGold` | `Metal` | `rbxassetid://116642052238754` | Antique gold/brass buttons, *pas kontuszowy* trim, parade crosses (`Reflectance ≈ 0.10`) |
| `KMK_GunstockWalnut` | `Wood` | `rbxassetid://133875443887720` | Musket stocks, pike shafts, shooting forks, halberd hafts |
| `KMK_WolfFurTrim` | `Fabric` | `rbxassetid://113848541711395` | *Kołpak*, *czapka*, and *papakha* fur cuffs |

---

## 4. Battlefield Scenery, Fortifications & Environment Assets

### A. Studio Modular Map Kits (`ServerStorage.MapKit`, `29` Blender MeshPart Models + `2` Camp Extras)
Ready-to-clone static & banner scenery assemblies (`Anchored = true`, `CanCollide = true` on solid obstacles/rails, `CanQuery = false`):
- **Architecture & Camp (`MeshPart`s):** `KMK_PalisadeGatehouse` (`80470291844216`), `KMK_PalisadeWallSeg` (`130280385537921`), `KMK_KircholmChapel` (`72655371251957`), `KMK_HetmanPavilion` (`105029161237811`), `KMK_HetmanMapTable` (`97376619072563`), `KMK_LivonianCottage` (`97869926060738`), `KMK_HussarWeaponRack` (`102290066028367`), `KMK_CampaignTent`, `KMK_CoveredWagon`
- **Middle Bastion 1605 & PLC Standards (`MeshPart`s / Rig):** `KMK_PLCBanner1605` / `KMK_HetmanBastionBanner1605` (animated rig `SK_PLCBanner1605`: `121712183708634`), `KMK_GabionBattery1605` (`77204386946794`), `KMK_FascineSandbagWall1605` (`115349854263297`), `KMK_PolishFieldCannon1605` (`128881579272188`), `KMK_GlacisFraiseStakes1605` (`117301356820056`), `KMK_BastionPowderShelter1605` (`137449916645234`), `KMK_BattlefieldDebris` (`80116470274981`)
- **Roadside Fences, Fields, Stones & Bushes (`MeshPart`s):** `KMK_SplitRailFence1605` (`81643792886675`), `KMK_WattleHurdleFence1605` (`74318819062276`), `KMK_FieldStoneCairn1605` (`112079155640517`), `KMK_RoadsideMilestone1605` (`74705811236717`), `KMK_LivonianRyeField1605` (`117228894022534`), `KMK_HarvestHaystack1605` (`72977244849327`), `KMK_LivonianJuniperBush1605` (`114700689076985`), `KMK_AutumnBrackenShrub1605` (`136678418596663`)
- **Bridges, Swedish Boats, Riverfront & Nature (`MeshPart`s):** `KMK_KircholmStreamBridge1605` (`137695441298790`), `KMK_SwedishSupplyBarge1605` / `KMK_DaugavaBarge` (`126123822646342`), `KMK_SwedishLandingSkiff1605` (`75703147927976`), `KMK_RiverCribPier` (`117331319930588`), `KMK_PineCluster` (`102467929126684`), `KMK_BirchCluster` (`132492034837452`), `KMK_BoulderMoss` (`83796560353387`)

### B. Blender Scenery & Kircholm 1605 GLBs (`assets/models/` & `assets/models/kircholm/`)
- **General Campaign Kit (`6` GLBs in `assets/models/`):**
  `cheval_de_frise.glb`, `tabor_war_wagon.glb`, `gabion_fascine_set.glb`, `ottoman_tugh_banner.glb`, `plc_eagle_banner.glb`, `jasnagora_bastion_lantern.glb` ([historical_assets_master.blend](../../assets/models/historical_assets_master.blend))
- **Kircholm 1605 Scenery Kit (`13` GLBs in `assets/models/kircholm/`, all `qa_pass: true` & uploaded to Studio):**
  `SM_KircholmChapel.glb`, `SM_HetmanCommandTent.glb`, `SM_HetmanMapTable.glb`, `SM_PLCPalisadeGatehouse.glb`, `SM_PalisadeWallModule.glb`, `SM_LivonianCottage.glb`, `SM_HussarWeaponRack.glb`, `SM_DaugavaRiverBarge.glb`, `SM_RiverStonePier.glb`, `SM_LivonianPineCluster.glb`, `SM_AutumnBirchCluster.glb`, `SM_ErraticBoulderCluster.glb`, `SM_BattlefieldDebris.glb` ([kircholm_assets_kit.blend](../../assets/models/kircholm_assets_kit.blend))
- **Middle Bastion 1605 Fortification Kit (`6` GLBs in `assets/models/kircholm/`, all `qa_pass: true` & uploaded to Studio):**
  `SM_GabionBattery1605.glb`, `SM_FascineSandbagWall1605.glb`, `SM_PolishFieldCannon1605.glb`, `SM_GlacisFraiseStakes1605.glb`, `SM_BastionPowderShelter1605.glb`, `SM_HetmanBastionBanner1605.glb` ([kircholm_bastion_kit.blend](../../assets/models/kircholm_bastion_kit.blend))
- **Kircholm 1605 Roadside, Rural, Bridge, Boats & Animated PLC Flag Pack (`12` GLBs in `assets/models/kircholm/`, all `qa_pass: true` & uploaded to Studio):**
  `SK_PLCBanner1605.glb` (animated bone-skinned PLC tri-band standard + `FlagWaveController.luau`), `SM_SplitRailFence1605.glb`, `SM_WattleHurdleFence1605.glb`, `SM_FieldStoneCairn1605.glb`, `SM_RoadsideMilestone1605.glb`, `SM_LivonianRyeField1605.glb`, `SM_HarvestHaystack1605.glb`, `SM_LivonianJuniperBush1605.glb`, `SM_AutumnBrackenShrub1605.glb`, `SM_KircholmStreamBridge1605.glb`, `SM_SwedishSupplyBarge1605.glb`, `SM_SwedishLandingSkiff1605.glb` ([kircholm_props_pack.blend](../../assets/models/kircholm_props_pack.blend))

---

## 5. 2D Textures, Portraits, VFX & Animations

- **Shop / UnitPanel Portraits (`7` verified `rbxassetid://`, `5` local `.jpg`s in `assets/textures/portraits/` + `2` in `docs/art/units/`):**
  `pikeman` (`105624155008682`), `musketeer` (`112101542648692`), `winged_hussar` (`115206554412875`), `cannoneer` (`135902075295972`), `arbalestier` (`81268035316105`), `hajduk` (`81744545225270`), `lisowczyk` (`79778816549056`).
- **Combat & UI VFX (`4` `.png`s in `assets/textures/vfx/`):**
  `musket_smoke.png` (`90281344363085`), `muzzle_flash.png` (`88102257032883`), `cannon_blast.png` (`78771929855149`), `range_ring.png` (`139909679557739`).
- **Animations (`7` Roblox IDs + `2` `.rbxmx` files):**
  `Pikeman Idle` (`94487086205983`), `Pikeman Attack` (`101877466735166`), `Musketeer Idle` (`126382182449003`), `Musketeer Attack` (`90465229966640`), `Soldier Walk` (`79396213919261`), `Melee Strike` (`138821480147422`), `Crossbow / Cannon Fire` (`82362108595753`); local `.rbxmx`: [PikeGuardIdle.rbxmx](../../assets/models/PikeGuardIdle.rbxmx), [PikeThrust.rbxmx](../../assets/models/PikeThrust.rbxmx).

---

## 6. Known Gaps / Do Not Reuse Legacy Fallbacks
1. **Unfinished Allied Characters:** `winged_hussar`, `cannoneer`, `arbalestier`, `hajduk`, and `lisowczyk` still have legacy R15 block torsos/limbs in `UnitModels`; do not copy their torso pattern for new units — follow [art-style-standard.md](./art-style-standard.md) (modular R6 faceted blocks + `KMK_*` MaterialVariants).
2. **Legacy Non-UV Collage:** [docs/art/units/musketeer/musketeer_clothing_textures.jpg](../art/units/musketeer/musketeer_clothing_textures.jpg) is a concept/collage sheet, **not** a `585×559` Roblox Classic Shirt/Pants UV template — never apply it as `Shirt`/`Pants` or `TextureID`.
