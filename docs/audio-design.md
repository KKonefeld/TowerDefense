# TowerDefense — Maps, Units & Audio Design Analysis

Snapshot of all **in-game vs. planned** maps, units, enemies, and audio assets across `src/` and live Studio (`TowerDefense.rbxlx`), plus verified Creator Store audio research and client-side audio architecture notes.

---

## 1. Current Audio State in the Project

- **Audio playback code:** None in `src/` or `TowerDefense.rbxlx` (`script_grep` for `Sound|Audio|SFX|Voice|Music` = 0 matches).
- **`SoundService`:** Empty (`RespectFilteringEnabled = true` in [default.project.json](../default.project.json#L69-L73)); no `SoundGroup`s configured.
- **Asset catalog:** Audio table now populated in [docs/rcs/asset-catalog.md](./rcs/asset-catalog.md#audio).
- **Existing embedded sounds in Studio:** `Workspace.RoyalMusketeer.FlintlockMusket` (also in `ReplicatedStorage.UnitModels.musketeer`) contains **19 legacy `Sound` instances** (`FireBass`, `FireSmoke`, `FireSmokeEcho`, `Hammer`, `Frizzen`, `Pour`, `Ram`, `TakeOut`, `Tap`, `Tear`, `Search`, `Insert`, `Bayonet`, `Lunge`, `HitFlesh`, `HitConstruct`, `Block`, `Equip`, `Unequip`). However, [UnitService.luau](../src/server/UnitService.luau#L135-L143) spawns colored placeholder `Part`s and does not yet clone `UnitModels` or play sounds.

---

## 2. Maps Audit (9 Total: 1 Active Default, 1 Studio v2, 7 Prototypes)

All 9 maps are defined in [MapsConfig.luau](../src/shared/engine/config/MapsConfig.luau) and [WavesConfig.luau](../src/shared/engine/config/WavesConfig.luau), with scenery kits documented in [historical-blueprints.md](./maps/historical-blueprints.md) and [campaign-prototypes.md](./maps/campaign-prototypes.md). Live Studio (`TowerDefense.rbxlx`) currently only contains `kircholm1605` and `chocim1621` in `ReplicatedStorage.Shared.engine.config.MapsConfig`.

| Map ID | Status (`src/` vs Studio) | Attacker | Layout & Biome | Surrounding / Ambient Soundscape |
|---|---|---|---|---|
| `kircholm1605` | Active default in both (6-node straight baseline; 12-node S-curve planned in [kircholm1605.md](./maps/kircholm1605.md)) | `sweden` | Livonian meadow, Daugava river south, woods/morass north, ridge, PLC camp | Meadow breeze (`9112777807`), forest birds (`9112832288`), river lap (`9118187543`, `9120570701`), campfire at east camp (`134868242817030`) |
| `chocim1621` | In `src/` + Studio (14 nodes) | `ottomans` | Fortified Dniester zig-zag camp, earthen berms, corner stone fortress | Fast Dniester flow (`9118187543`), camp wind (`9112777914`), campfires (`134868242817030`), distant siege snare drums (`1840205857`) |
| `kluszyn1610` | `src/` prototype (10 nodes, `branches` ready) | `muscovy` | Twin-lane agricultural clearing, picket fences, 2 villages, birch/pine woods | Rural wind (`9112777807`), woodland birds (`9112832297`), wagon/stagecoach creaks (`9119568685`), campfire (`90775708931474`) |
| `oliwa1627` | `src/` prototype (9 nodes) | `sweden` | Baltic coastal sandbar, wooden sea piers, offshore boarding galleons | Harbor & rigging (`9112829678`, `9112792352`), dock water slosh (`9120570661`), seagulls (`9112870844`, `9113592145`), naval cannon (`138726661215326`) |
| `smolensk1633` | `src/` prototype (10 nodes) | `muscovy` | Muddy siege trench switchbacks, north hill battery, east stone walls + Dnieper | Blustery cold wind (`9113286782`), distant artillery (`88130167978900`), campfires (`134868242817030`), river below (`9118187560`) |
| `zbaraz1649` | `src/` prototype (10 nodes, `branches` ready) | `ottomans` | Wagon *tabor* perimeter, inner stone redoubt, Hniezna river marsh | Sluggish marsh/dock water (`9120570701`), wagon creaks (`9119568685`), siege drums (`1840205889`), campfire (`90775708931474`) |
| `jasnagora1655` | `src/` prototype (10 nodes) | `sweden` | 270° snowy hill climb (`y+4`), monastery spire, star bastion | Winter howling wind (`9113286969`, `4175285709`), monastery bell toll on wave/boss (`9113804436`, `87058958593472`), brazier fire (`90775708931474`) |
| `kamieniec1672` | `src/` prototype (10 nodes) | `ottomans` | Limestone canyon gorge (`y=-18` Smotrycz river), narrow Castle Bridge | Canyon wind howl (`9113286782`), deep river rush (`9118752981`), town bell (`9113804573`) |
| `wieden1683` | `src/` prototype (12 nodes) | `ottomans` | Wooded Kahlenberg vineyards descending into sprawling Ottoman siege camp | Hillside wind/birds (`9112777914`, `9112832297`), siege campfires (`134868242817030`), war drums/horns (`1840205893`, `6875748361`) |

---

## 3. Units & Enemies Audit (`src/` vs Studio v2)

### Defender Units (4 in `src/` + 3 Gacha Units in Studio = 7 Total)

| Unit ID | Skin / Display Name | Status | Attack & Ability | Required SFX & Voice Cues |
|---|---|---|---|---|
| `musketeer` | **Royal Musketeer** | Active (`unlockedByDefault = true`); `UnitModels.musketeer` exists | Hitscan + `slow` (0.8–0.45x) | Flintlock cock/frizzen + musket shot + echo (embedded IDs or `99091571902207`), ramrod reload, place/upgrade bark |
| `pikeman` | **Sarmatian Pikeman** | Locked in config; `UnitModels.pikeman` exists (0 sounds) | Hitscan melee (range 8–12) + `stun` (0.5–1.0s) | Pike thrust/blade hit (`9119747138`), heavy stun clank (`9116668848`), brace/shield thud, place/upgrade bark |
| `cannoneer` | **Gunner of the Rzeczpospolita** | Locked, placeholder `Part` only | `projectile` + `splashRadius` (6–9) | Cannon boom (`138726661215326`), splash explosion (`3149249837` / `9114361763`), reload clank, artilleryman bark |
| `winged_hussar` | **Winged Hussar** | Locked, placeholder `Part` only | Hitscan (range 18–22) + `damageBoost` (1.1–1.5x) | Hooves/gallop (`122175333921690` / `1848358857`), lance/sabre impact (`9119747138`), winged clatter/whoosh, war horn (`6875748361`), charge cry |
| `arbalestier` | **Steppe Arbalestier** | **Studio v2 only** (`gacha`, common) | Hitscan extreme range (40–48), no ability | Crossbow shoot (`112921082350768` / `165946246`), crank load (`88084207927715`), bolt impact (`9113160887` / `9113161553`) |
| `hajduk` | **Hajduk of the Dniester** | **Studio v2 only** (`gacha`, rare) | Hitscan short range (9–13) + `damageBoost` (1.1–1.5x) | Carbine/musket snap (`107709426730666`) or sabre hit (`9119747138`), fierce raider bark |
| `lisowczyk` | **Lisowczyk Rider** | **Studio v2 only** (`gacha`, epic) | Fast `projectile` (70–90) + `splashRadius` (3–4) | Horse gallop/trot (`122175333921690`, `92630369612488`), light blast (`127224055692526`), cavalry shout |

### Attacker Factions & Enemies (4 in `src/` + 2 in Studio = 6 Total)

- **Factions** ([FactionsConfig.luau](../src/shared/engine/config/FactionsConfig.luau)): `plc` (playable defender), `sweden`, `muscovy`, `ottomans` (`playable = false`).
- **In `src/` & Studio** ([EnemiesConfig.luau](../src/shared/engine/config/EnemiesConfig.luau)):
  - `raider` (60 HP, speed 6): footstep cadence, hit/death grunt (`9120415730`).
  - `skirmisher` (40 HP, speed 9, `speedBoost` 1.5x): light/rapid footsteps, dash cue.
  - `heavy` (400 HP, speed 3.5, `armor` 5): metallic armor deflection clink on hit (`9116668848`, `9116653976`), heavy body fall.
  - `boss` (3000 HP, speed 3, `regen` 20 HP/s): war horn on spawn (`6875748361`), deep hits, crowd cheer on defeat (`9112766176`).
- **Additional Enemies in Studio (`TowerDefense.rbxlx`)**:
  - `swedish_pikeman` (180 HP, speed 4.5, `armor` 3): armor clank (`9116670099`) + march snare cue (`1840205857`).
  - `cossack_raider` (30 HP, speed 11): rapid rush / hoofbeats (`159005189`).

---

## 4. Voice Acting & Audio Permission Gaps

1. **Polish / 17th-Century Voice Barks (Custom Upload Required):**
   - Free Creator Store audio has generic combat grunts (`9120415730`), cheers (`9112766176`), and a few generic English/Russian yells (`82597778993895`, `18860094556`), **but no authentic Polish or period PLC voice lines**.
   - **Recommended custom VO clips (1–2s `.ogg`/`.mp3`, uploaded to Universe/Group via Asset Manager):**
     - `musketeer`: *"Gotów do ognia!"* (place), *"Pal!"* / *"Ognia!"* (fire/upgrade)
     - `pikeman`: *"Piki w dół!"* (place), *"Nie przejdą!"* (upgrade)
     - `cannoneer`: *"Lont gotowy!"* (place), *"Ognia z dział!"* (upgrade)
     - `winged_hussar`: *"Jezus Maria!"* / *"Naprzód!"* (place), *"Za Rzeczpospolitą!"* (upgrade)
     - `arbalestier` / `hajduk` / `lisowczyk`: distinct steppe/raider/cavalry acknowledgements
     - Announcer / Wave cues: wave start horn + *"Wróg u bram!"*, boss incoming, victory/defeat stings.
2. **Audio Privacy / Third-Party ID Verification:**
   - `RoyalMusketeer.FlintlockMusket` embeds legacy `http://www.roblox.com/asset/?id=...` links from third-party uploaders. Verify in a published place whether each ID passes Roblox audio distribution permissions, or swap them to `ProSoundEffects` / `APMOfficial` / `DailySoundsFX` / Universe-owned uploads and normalize to `rbxassetid://`.

---

## 5. Recommended Audio Architecture (Respecting `td-engine-v1` Contracts)

- **Keep `src/shared/engine/` pure:** No `Instance` or `Sound` references inside shared simulation/math modules. Add an optional `audio` config table (`AudioConfig.luau` or per-unit/per-map sound ID fields) under `src/shared/engine/config/`.
- **Create `SoundGroup`s in `SoundService`:** `Music`, `Ambience`, `CombatSFX`, `Voices`, `UI` (enables per-category volume sliders/mute toggles in HUD).
- **Play audio strictly on the Client (`AudioController.luau` in `src/client/Controllers/`):**
  - Listen to `RemoteClient` broadcasts (`PhaseChanged`, `WaveChanged`, `UnitPlaced`, `UnitUpgraded`, `UnitSold`, `LivesChanged`, `GameResult`) for UI, economy, fanfare, horns, and unit voice barks.
  - Watch `Workspace.Units` / `Workspace.Projectiles` / `Workspace.Enemies` child added/removed or lightweight visual attributes for 3D combat SFX (pooled or `Debris`-cleaned `Sound`s on `Attachment`/`Part`s with appropriate `RollOffMinDistance` / `RollOffMaxDistance` and voice-stealing/concurrency caps so 20 units firing don't clip).
  - Attach 3D environmental loops (rivers, docks, campfires, church bells) to scenery anchors in `MapScenery`, and 2D weather/wind/music beds under `SoundService` per `mapId`.
