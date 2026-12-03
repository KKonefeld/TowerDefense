# TD Engine v1 — Execution Plan

Status: READY FOR CONFIRMATION · Date: 2026-10-18 · Mode: Blueprint consensus
Repo: KKonefeld/TowerDefense · Tooling: Rojo 7.7.1 (aftman), Luau

## 1. Outcome & Success Criteria

A server-authoritative, fully data/config-driven tower-defense engine for a
Polish-Lithuanian Commonwealth themed experience (placeholders only). The user can later
swap mechanics, skins, and content **by editing shared config modules only**.

Engine "works perfectly" means every one of these holds:

- [x] `lune run tests/run.luau` green (161 passed, 0 failed)
- [ ] `rojo build -o TowerDefense.rbxlx` succeeds (structure gate — note: `TowerDefense.rbxlx` also holds v2 Studio additions ahead of `src/`, so sync `src/` before overwriting `TowerDefense.rbxlx`)
- [ ] Full game loop playable in Studio: Lobby → Building → Defending → Intermission → … → Victory/Defeat (verified Lobby → Building → unit placement → Wave 1 Defending with kills/rewards in Studio)
- [ ] Every client remote request rejected server-side when invalid (phase, funds, occupancy, ownership, unknown ids)
- [ ] Endless mode runs to wave 10+ with monotonic difficulty, no crashes
- [ ] Zero gameplay constants hardcoded in server/client code paths (all in shared config)
- [ ] Studio manual checklist (Section 9) passes end-to-end

## 2. Architecture Contracts (immutable for v1)

1. **Server authority first.** All gameplay state (phase, waves, enemies, units, economy, lives)
   lives in `Script`s under `ServerScriptService/Server`. Client never writes state; it sends requests.
2. **Config is content.** Every gameplay number and behavior lives in `src/shared/engine/config/*`.
   Content swap = config edit. Server code reads config; never embeds balance constants.
3. **Pure logic is portable.** All modules under `src/shared/engine/` (except `Remotes.luau`, which is
   runtime-shared) use **no Roblox namespace** — no `Instance`, `Vector3`, `Color3`, `game`, `workspace`.
   Config uses plain `{x,y,z}` / `{r,g,b}` number triples. Roblox datatypes are created only at server/client boundaries.
4. **RemoteEvents are the only network boundary.** Named event per action (no multiplex channels).
   Every payload is validated server-side; the client never sends Manpower deltas or state.
5. **Placeholders only.** Colored Parts + TextLabels. No generated meshes/images (AGENTS.md Asset & Toolbox Policy).

## 3. File Tree (all new/changed; owner in parens)

```
src/
  shared/                                  (ReplicatedStorage/Shared)
    Remotes.luau                           (shared · runtime) remote name constants + createRemotes()
    Types.luau                             (shared · pure) export type definitions for all shapes
    engine/
      Config.luau                          (shared · pure) aggregate + schema validation at load
      WaveMath.luau                        (shared · pure) difficulty scaling, endless formula
      EconomyMath.luau                     (shared · pure) kill/wave rewards, upgrade cost (costs table or fallback formula), sell refund
      Targeting.luau                       (shared · pure) first/last/strong/closest selection
      AbilityEffects.luau                  (shared · pure) slow/stun/regen/armor/speedBoost effect math
      Validation.luau                      (shared · pure) remote payload validators (pure, reused by tests)
      config/
        UnitsConfig.luau                   (shared · config) unit catalog + per-level attack overrides
        EnemiesConfig.luau                 (shared · config) enemy catalog + abilities
        WavesConfig.luau                   (shared · config) per-map wave tables + endless + difficulties
        MapsConfig.luau                    (shared · config) waypoints, build nodes, lives, colors, camera
        BalanceConfig.luau                 (shared · config) economy + game-flow constants
        FactionsConfig.luau                (shared · config) factions (PLC playable; attackers reserved)
        SkinsConfig.luau                   (shared · config) unitId -> displayName/color/size placeholders
  server/                                  (ServerScriptService/Server)
    init.server.luau                       (server) boot: load configs, build map, wire remotes, start GameLoop
    GameLoop.luau                          (server) phase state machine + speed control
    WaveRunner.luau                        (server) wave scheduling, spawn queue, clear/bonus detection
    EnemyService.luau                      (server) enemy instances, waypoint movement, HP, leak, death
    UnitService.luau                       (server) placement, occupancy, targeting, firing, projectiles/splash
    Combat.luau                            (server) damage application + ability dispatch hooks
    TowerUpgradeService.luau               (server) level swap of attack override blocks
    EconomyService.luau                    (server) per-player ledger; spend/refund/validate
    PlayerData.luau                        (server) per-player state (faction, difficulty, units, stats)
    MapLoader.luau                         (server) builds placeholder floor/path/nodes from MapsConfig
    RemoteHandlers.luau                    (server) connect + validate every remote
  client/                                  (StarterPlayerScripts/Client)
    init.client.luau                       (client) boot: controllers + HUD
    RemoteClient.luau                      (client) typed wrappers over Remotes constants
    Controllers/
      PlacementController.luau             (client) ghost follow-mouse, node hit-test, PlaceUnit request
      UnitSelectionController.luau         (client) click-select, UpgradeUnit/SellUnit requests
      CameraController.luau                (client) camera from MapsConfig.camera
    UI/
      HUD.luau                             (client) ScreenGui: Manpower, lives, wave, phase, speed toggle
      Shop.luau                            (client) unit shop rendered from shared UnitsConfig
      UnitPanel.luau                       (client) upgrade/sell panel for selected unit
      Style.luau                           (client) placeholder colors/typography constants
tests/                                     (repo root; NOT built into the place)
  run.luau                                 (lune) test entry: discover + run specs, non-zero exit on failure
  harness.luau                             (lune) zero-dependency assert runner
  unit/
    wave_math_spec.luau
    economy_math_spec.luau
    targeting_spec.luau
    ability_effects_spec.luau
    validation_spec.luau
    config_schema_spec.luau                (calls Config.validateAll with valid + broken fixture tables)
  studio/
    smoke.server.luau                      (server · in-Studio) Script, auto-runs on play (gated by RunService:IsStudio()); prints PASS/FAIL to Output; contained integration driver (map load → wave spawn → kill → reward) that cleans up after itself
default.project.json                       (edit) add DevTests tree under ServerScriptService
aftman.toml                                (edit) add lune tool
```

`default.project.json` edit (only addition):

```json
"ServerScriptService": {
  "Server": { "$path": "src/server" },
  "DevTests": { "$path": "tests/studio" }
}
```

`aftman.toml` edit: add `lune = "lune-org/lune@<resolved>"` via `aftman add lune-org/lune`
(version resolved by aftman at install time; record it in the file).

## 4. Config Schemas (Luau type sketches, plain numbers only)

```luau
-- Types.luau (excerpt)
export type AttackType = "hitscan" | "projectile"   -- delivery mode; splash is a projectile flag (splashRadius)
export type TargetMode = "first" | "last" | "strong" | "closest"
export type Phase = "Lobby" | "Building" | "Defending" | "Intermission" | "Defeat" | "Victory"
export type Vec3 = { x: number, y: number, z: number }
export type ColorRGB = { r: number, g: number, b: number }   -- 0..1

-- UnitsConfig.luau
export type AbilityEffect =
  | { kind: "slow", multiplier: number, duration: number }
  | { kind: "stun", duration: number }
  | { kind: "damageBoost", multiplier: number }
  | { kind: "multiShot", count: number }

export type AttackBlock = {
  delivery: AttackType,         -- "hitscan" | "projectile"
  damage: number,
  range: number,                -- studs
  fireRate: number,             -- shots/sec
  projectileSpeed: number?,     -- projectile only
  splashRadius: number?,        -- projectile only (splash on impact)
  targetMode: TargetMode,
  ability: AbilityEffect?,
}

export type UnitConfig = {
  id: string,
  displayName: string,
  description: string,
  factionId: string,            -- "plc" in v1
  cost: number,
  size: Vec3,
  targetMode: TargetMode,
  upgrade: {
    maxLevel: number,           -- e.g. 3
    costs: { [number]: number },          -- level -> Manpower cost (authoritative when present; else fallback formula)
    attacks: { [number]: AttackBlock },   -- PER-LEVEL ATTACK OVERRIDE (not just stats)
  },
  sellRefundRatio: number?,     -- falls back to BalanceConfig.defaultSellRefundRatio
  unlock: { source: "catalog" | "gacha", rarity: string?, unlockedByDefault: boolean },
}

-- EnemiesConfig.luau
export type EnemyAbility =
  | { kind: "speedBoost", multiplier: number }
  | { kind: "regen", hpPerSec: number }
  | { kind: "armor", flatReduction: number }

export type EnemyConfig = {
  id: string,
  displayName: string,
  maxHp: number,
  speed: number,                -- studs/sec
  reward: number,               -- Manpower on kill
  damage: number,               -- lives lost on leak
  size: Vec3,
  color: ColorRGB,
  abilities: { EnemyAbility }?,
}

-- WavesConfig.luau
export type WaveSpawn = { enemyId: string, count: number, interval: number, delay: number? }
export type Wave = { waveNumber: number, spawns: { WaveSpawn }, rewardBonus: number }  -- explicit per-wave bonus (default 0)

export type Difficulty = { id: string, displayName: string, hpMult: number, speedMult: number, rewardMult: number }  -- displayName shown in difficulty picker (checklist step 3)

export type MapWaves = {
  mapId: string,
  waves: { Wave },                              -- story waves
  endless: {
    enabled: boolean,                           -- default false in v1 sample config; "enable endless" = a WavesConfig edit
    startWave: number,                          -- first generated wave index (story wave count + 1)
    startReward: number,                        -- reward for the first generated wave
    hpGrowth: number,       speedGrowth: number,   -- per-wave multipliers
    speedCap: number,       countGrowth: number,   -- additive per wave
    rewardGrowth: number,                        -- reward multiplier per wave
  },
  difficulties: { [string]: Difficulty },       -- Normal / Hard / Nightmare
}

-- MapsConfig.luau
export type BuildNode = { id: string, position: Vec3, size: Vec3? }

export type MapConfig = {
  id: string,                   -- "kircholm1605"
  displayName: string,
  waypoints: { Vec3 },          -- primary enemy path (>= 2 points)
  branches: { { waypoints: { Vec3 }, weight: number } }?,   -- optional (v1: optional extension)
  buildNodes: { BuildNode },
  startLives: number,           -- shared team lives
  groundColor: ColorRGB, pathColor: ColorRGB, nodeColor: ColorRGB,
  camera: { position: Vec3, lookAt: Vec3 },
  factionRestriction: string?,  -- "plc"
}

-- BalanceConfig.luau
export type BalanceConfig = {
  startingManpower: number,                       -- e.g. 250
  rewardAttribution: "lastHit",                   -- v1: last damager gets full reward
  defaultSellRefundRatio: number,                 -- e.g. 0.7 (floor-rounded)
  defaultUpgradeCostFactor: number,               -- e.g. 1.5 (fallback when unit.upgrade.costs absent)
  intermissionDuration: number,                   -- seconds
  speedMultiplierTiers: { number },               -- {1, 2}
  simTickHz: number,                              -- e.g. 20 (server fixed-step accumulator)
  maxEnemiesAlive: number,                        -- e.g. 200
  simMaxCatchupTicks: number,                     -- e.g. 4
}

-- FactionsConfig.luau
export type FactionConfig = {
  id: string, displayName: string, color: ColorRGB, description: string, playable: boolean,
}
-- v1: plc playable; sweden / muscovy / ottomans reserved with playable = false

-- SkinsConfig.luau
export type Skin = { unitId: string, displayName: string, color: ColorRGB, size: Vec3 }
```

Each config module exports one container table: `UnitsConfig.Units` and `EnemiesConfig.Enemies`
(id-keyed maps), `WavesConfig.Maps` (mapId-keyed), `MapsConfig.Maps` (mapId-keyed) plus
`MapsConfig.defaultMapId` (v1 single map, current-map selection = defaultMapId),
`FactionsConfig.Factions`, `SkinsConfig.Skins` (unitId-keyed); BalanceConfig is a flat constants table.

`engine/Config.luau` exports `Config.validateAll(configs) -> {ok: boolean, errors: {string}}`,
called at server boot (boot calls `error()` listing all failures); the spec calls `validateAll`
directly with valid and broken fixture tables (no require-cache tricks needed). Checks: required
fields, type checks, unique ids, cross-references (`WavesConfig.mapId ∈ MapsConfig`,
`WavesConfig.enemyId ∈ EnemiesConfig`, `UnitsConfig.factionId ∈ FactionsConfig`,
`SkinsConfig.unitId ∈ UnitsConfig`, waypoints >= 2, build node ids unique), `upgrade.attacks` keys
cover 1..maxLevel, `upgrade.costs` keys within 1..maxLevel when present.

Sample v1 catalog (content, config-editable): units `musketeer` (hitscan, slow),
`pikeman` (short-range hitscan, stun), `cannoneer` (delivery projectile + splashRadius), `winged_hussar`
(hitscan, damageBoost); enemies `raider`, `skirmisher`, `heavy`, `boss`; 10 story waves on map
`kircholm1605`. Endless is off by default in the v1 sample config (`endless.enabled = false`);
enabling endless is a WavesConfig edit — generated waves then continue after the story waves and
Victory never fires.

Sample v1 config must author: `startingManpower = 250`, `startLives = 20`, difficulty key `normal` with displayName `Normal`, `endless.enabled = false`.

`EconomyMath.upgradeCost(unit, level)` = `unit.upgrade.costs[level]` when the table entry is present
(authoritative); otherwise `floor(unit.cost * BalanceConfig.defaultUpgradeCostFactor ^ (level - 1))`.
Wave clear reward: story waves pay `wave.rewardBonus` (default 0); endless waves pay
`floor(startReward * rewardGrowth ^ (waveNumber - startWave))`.

## 5. Remote Contract (all RemoteEvents in ReplicatedStorage/Remotes, created by Remotes.luau)

Server boot calls createRemotes() in ReplicatedStorage; clients resolve each remote with WaitForChild.

Client → Server:

| Remote (Event) | Payload | Server validator (RemoteHandlers.luau) | Handler |
|---|---|---|---|
| `SelectFaction` | `{ factionId: string }` | string; exists in FactionsConfig; `playable == true`; phase == Lobby; not already chosen | PlayerData.setFaction; broadcast |
| `SelectDifficulty` | `{ difficulty: string }` | exists in WavesConfig.difficulties; phase == Lobby | PlayerData.setDifficulty |
| `EnterBuilding` | `{}` | phase == Lobby; faction chosen; difficulty defaults to "normal" when unselected | GameLoop → Building |
| `StartWave` | `{}` | phase == Building; any player may start (v1: single-player-primary; co-op all-ready gate is a v2 follow-up) | GameLoop → Defending; WaveRunner.run |
| `PlaceUnit` | `{ unitId: string, nodeId: string }` | phase == Building; unitId ∈ UnitsConfig ∧ `unlock.unlockedByDefault`; nodeId ∈ MapConfig.buildNodes; node unoccupied; affordable (server ledger) | EconomyService.spend; UnitService.place; broadcast `UnitPlaced` |
| `UpgradeUnit` | `{ unitInstanceId: string }` | string is a server-issued GUID owned by sender; phase ∈ {Building, Defending, Intermission}; level < maxLevel; affordable at EconomyMath.upgradeCost | spend; TowerUpgradeService.applyLevel (attack override swap); broadcast |
| `SellUnit` | `{ unitInstanceId: string }` | owned by sender; phase ∈ {Building, Intermission} | refund = EconomyMath.sellRefund; remove; free node; broadcast |
| `ToggleSpeed` | `{ multiplier: number }` | number ∈ BalanceConfig.speedMultiplierTiers | GameLoop.setSpeed; broadcast |
| `GetGameState` (RemoteFunction) | `{}` | read-only | returns plain-table snapshot: phase, manpower, lives, waveNumber, totalWaves, difficulty, factionId, units (id/unitId/nodeId/level), speed |
| `RestartGame` | `{}` | phase ∈ {Victory, Defeat} | reset all game state to Lobby (reset lives, ledger, remove units, reset waves); broadcast. RestartGame resets faction and difficulty selections too (players must re-select), so SelectFaction's 'not already chosen' guard does not block a rematch |

Note: difficulty lookup path for `SelectDifficulty` = `WavesConfig.Maps[MapsConfig.defaultMapId].difficulties` (v1 single map); `Difficulty.id` must match its key in that map.

`Validation.luau` is pure and covers payload shape + config-membership checks (unitId ∈ UnitsConfig,
nodeId ∈ MapConfig.buildNodes, etc.); `RemoteHandlers.luau` owns state predicates (phase, occupancy,
ownership, affordability).

UpgradeUnit is allowed during Defending — upgrading during battle is a baseplate feature (explicit for v1).

Server → Client broadcasts (Event): `PhaseChanged {phase}`, `WaveChanged {waveNumber,totalWaves,isEndless}`,
`EconomyChanged {manpower}`, `LivesChanged {lives}`, `UnitPlaced {unitInstanceId,unitId,nodeId,level}`,
`UnitUpgraded {unitInstanceId,level}`, `UnitSold {unitInstanceId,nodeId}`, `GameResult {result}`,
`SpeedChanged {multiplier}`.

Enemy/world state needs **no enemy remotes**: enemies are server-owned anchored Parts with
`attributes` (`enemyId`, `hpPercent`, `progress`); clients render from replication + shared config.
Bandwidth: `hpPercent` is written only when it changes; `progress` is not written per tick (clients
may compute it or omit it — the server keeps progress internally).
`unitInstanceId` is a server-generated GUID string — never a client-supplied Instance reference.

**Co-op & lifecycle (v1):** on PlayerRemoving the server removes the player's ledger, and the
player's placed units remain on the field server-owned and keep fighting (no refund) but become
unowned (upgrade/sell rejected); build-node occupancy is freed on sell only. StartWave is single-player-primary in v1 — any
player may start the wave (the co-op all-ready gate is a v2 follow-up). Mid-join is unsupported (no
DataStore). Wave clear bonus is credited equally to all players. UnitService owns a single registry of all placed units, each entry with `ownerId: string?`; PlayerData.units holds only the player's current unit ids; on PlayerRemoving the server sets `ownerId = nil` on that player's units and drops their PlayerData references — the units keep simulating.

## 6. System Specs + Acceptance Criteria (per system)

- **GameLoop** — state machine Lobby→Building→Defending→Intermission→(Building|Victory|Defeat).
  AC: illegal transitions impossible; unit placement/sell blocked outside Building/Intermission;
  Defeat fires when lives ≤ 0, evaluated immediately after every leak or kill, regardless of
  alive-enemy count; Victory fires only when the final wave is cleared AND lives > 0 AND
  endless.enabled == false (endless on ⇒ generated waves continue, Victory never fires);
  Intermission timer = BalanceConfig; sim runs on RunService.Heartbeat with a fixed 20 Hz
  accumulator and a max catch-up cap of `BalanceConfig.simMaxCatchupTicks`; speed multiplier scales sim dt only (math results identical).
- **WaveRunner** — reads WavesConfig per map+difficulty; spawns exact count/interval/delay; tracks
  alive+leaked; story clear bonus = `wave.rewardBonus` (default 0); when `endless.enabled == true`,
  generated waves continue after the story waves, produced by WaveMath starting at `startWave`
  (first generated wave index = story wave count + 1); reward =
  floor(startReward * rewardGrowth^(waveNumber - startWave)).
  AC: wave 1 = table exactly; story clear bonus = wave.rewardBonus; endless monotonic (no decrease in hp/count/reward), speed ≤ cap.
- **EnemyService** — server-side movement along waypoints at `speed * speedMult`; movement stops
  exactly at each waypoint and leftover dt carries into the next segment; branch choice by weight if
  `branches` present (optional extension); HP with armor/regen abilities; leak ⇒ lives -= damage;
  death ⇒ reward to `rewardAttribution` owner.
  AC: enemy reaches final waypoint ⇒ leak exactly once; hp never negative; death rewards credited once.
- **UnitService** — placement validates node occupancy; targeting via pure `Targeting`; fire cadence
  from fireRate; hitscan instant, projectile travels at projectileSpeed and expires on impact,
  projectile + splashRadius damages all enemies within radius (no falloff in v1).
  AC: hitscan/projectile/splash resolves per config (projectile + splash expressible via
  delivery = "projectile" + splashRadius); two units can't share a node; targeting picks expected
  enemy for all 4 modes (unit-tested).
- **Combat** — server damage application + ability dispatch hooks.
  AC: Combat applies damage after armor/flat-reduction, dispatches ability hooks (slow/stun/damageBoost), and credits last-hit kill rewards exactly once; dead enemies are removed on the same tick.
- **EconomyService** — per-player ledger; every mutation through spend/earn/refund; never negative.
  AC: kill reward = enemy.reward * difficulty.rewardMult; wave bonus exact (story: wave.rewardBonus;
  endless: floor(startReward * rewardGrowth^(waveNumber - startWave))); sell refund =
  floor((baseCost + sum of paid upgrade costs) * refundRatio); forged PlaceUnit with fake funds rejected.
- **TowerUpgradeService** — swaps the full AttackBlock at each level (per-level attack overrides).
  AC: level N stats == UnitsConfig.upgrade.attacks[N] exactly; cap enforced; cost per EconomyMath.
- **PlayerData** — faction, difficulty, manpower, units map, stats; cleanup on PlayerRemoving.
  AC: two players' ledgers independent; shared team lives decrement once per leak.
- **MapLoader** — builds anchored colored floor/path/node Parts from MapsConfig; registers waypoints.
  AC: place contains exactly the configured build nodes; path parts trace waypoints; no generated assets.
- **Client (HUD/Shop/Ghost)** — HUD shows server-broadcast values only; shop rendered from shared
  UnitsConfig; ghost follows mouse and only permits clicks on free nodes during Building.
  AC: HUD never displays client-computed Manpower; desync impossible (all values broadcast).

## 7. Implementation Phases & Dependencies

- **Phase 0 — Contracts & Config (foundation).** `Types.luau`, `Remotes.luau`, all 7 config modules,
  `Config.luau` validation, `config_schema_spec.luau`, aftman+lune install, default.project.json DevTests.
  Gate: `lune run tests/run.luau` green (schema spec), `rojo build` OK.
- **Phase 1 — Pure logic + headless tests.** `WaveMath`, `EconomyMath`, `Targeting`,
  `AbilityEffects`, `Validation` + 5 spec files. Depends: Phase 0.
  Gate: all headless specs green; each module requires zero Roblox API (grep check for `Instance|Vector3|Color3|CFrame|task\.|game\.|workspace|Enum`; allow-list exception: Remotes.luau).
- **Phase 2 — Server skeleton.** `init.server.luau`, `PlayerData`, `GameLoop`, `EconomyService`,
  `MapLoader`. Depends: Phase 1. Gate: Studio play — map builds, phase transitions via DevTests driver, ledger math correct.
- **Phase 3 — Combat core.** `EnemyService`, `WaveRunner`, `UnitService`, `Combat`,
  `TowerUpgradeService`, `RemoteHandlers`. Depends: Phase 2.
  Gate: full loop playable server-side (DevTests integration: spawn wave, place unit, kill enemy, earn reward).
- **Phase 4 — Client.** `RemoteClient`, controllers, HUD/Shop/UnitPanel/Style.
  Depends: Phase 0 (remote/schema freeze); Phase 3 needed only for final manual-checklist
  verification. Lanes B and C proceed in parallel after Phase 0.
  Gate: manual checklist items 1–12 pass.
- **Phase 5 — Verification hardening.** Exploit/negative tests (invalid unitId, occupied node,
  wrong phase, fake funds, oversized multiplier), endless wave 10+, optional path branch, final
  manual checklist, final `rojo build`. Depends: Phase 4.
  Gate: every Section 1 checkbox true.

Dependency rule: **Phase 0 freezes the remote contract and config schemas** — Lanes B and C then proceed in parallel.

## 8. Testing Strategy (see ADR-0001)

Primary: **Lune headless runner** — `lune run tests/run.luau` (zero-dependency mini harness in
`tests/harness.luau`; failure ⇒ non-zero exit). Tests cover: wave scaling, endless monotonicity +
caps, economy math (rewards/refund/upgrade costs, rounding), targeting selection all 4 modes,
ability effect math, remote payload validators, config schema integrity.
Secondary: **in-Studio smoke** — `tests/studio/smoke.server.luau` (built into ServerScriptService/DevTests)
is a Script that auto-runs on play, gated by `RunService:IsStudio()`; it runs the same unit assertions
inside Roblox, prints PASS/FAIL to Output, and runs a contained server-side integration driver
(map load → wave spawn → kill → reward) that cleans up after itself.
Compile gate: `rojo build -o TowerDefense.rbxlx` must succeed every phase.
Verification tools: `rojo build` is a structure gate only — it does not compile Luau. Add
`luau-analyze` via aftman (`aftman add Luau/luau`) as the headless syntax/type gate when available;
fallback = Studio smoke (`tests/studio/smoke.server.luau`).

## 9. Studio Manual Verification Checklist (user-facing, exact steps)

1. `rojo build -o TowerDefense.rbxlx`; open in Studio; Play.
2. HUD shows Manpower 250, lives 20, wave 0/10, phase Lobby, PLC faction banner.
3. Select difficulty (displayName from WavesConfig.difficulties shown: Normal/Hard/Nightmare; Nightmare multiplies enemy stats).
4. Press "Enter Building" → phase Building; shop lists 4 PLC units from config.
5. Click unit, hover build node → ghost shows; click → unit Part spawns, Manpower drops by cost.
   Click same node again → rejected. Try placing with insufficient funds → rejected.
6. Press "Start Wave" → enemies spawn, follow path, die in range; Manpower rises per kill; wave 1/10.
7. Remove all units from one lane and let an enemy leak → lives drop by that enemy's `damage`.
8. Upgrade a unit to level 2, then 3: cost charged, attack visibly changes per-level (not just stats), cap reached.
9. Sell a unit → refund = floor((baseCost + sum of paid upgrade costs) × refundRatio); node free again.
10. Toggle speed 2× → enemies move faster; wave math results unchanged.
11. Complete wave 10 → Victory phase + restart button (Victory fires only when the final wave is cleared AND lives > 0). Fresh run, leak until lives ≤ 0 → Defeat phase (fires immediately, even with enemies alive).
12. Edit WavesConfig to set `endless.enabled = true` → play reaches generated wave 10+ without Victory firing; difficulty grows, no crashes.
13. (Optional 2-client smoke) Second Studio window: both HUDs update; ledgers independent; lives shared.

## 10. Out of Scope v1 (explicit)

DataStore persistence · monetization/gamepasses · gacha Summon Gate UI (catalog/unlock **model** only,
`unlock.source/rarity` fields reserved) · seasonal events · meshes/skins beyond placeholder colors ·
playable attacker factions (config-reserved, `playable=false`) · multiple maps (one sample map;
path branches optional) · polish/VFX/audio.

## 11. Risks & Mitigations

| Risk | Mitigation |
|---|---|
| Roblox-runtime drift vs Lune for pure modules | Pure-logic contract bans Roblox namespace; Studio smoke runs same assertions in-engine |
| Sim determinism (tick order) | RunService.Heartbeat fixed 20 Hz accumulator with max catch-up cap; sorted iteration; targeting pure-tested. Determinism aids bug reproduction, not cross-client divergence — clients never run the sim |
| Config drift / broken references | `Config.luau` schema + cross-ref validation at load; `config_schema_spec` |
| Exploit surface (client-trusted economy) | All spends validated against server ledger; GUID unit ids; phase checks on every remote |
| Scope creep into content/skins | Review gate: gameplay constants may only enter `engine/config/*` |
| Lune toolchain friction | `aftman add lune-org/lune`; if unavailable, fall back to Studio DevTests as sole runner (ADR follow-up) |

## 12. BLUEPRINT-DR

**Principles**
1. Server authority first — client requests, server validates, server owns state.
2. Config is content — zero gameplay constants outside `engine/config/*`; content swap = config edit.
3. Pure logic is portable — no Roblox namespace in `engine/*`; headless-testable, reusable.
4. Placeholder-first visuals — colored Parts/text only (Asset & Toolbox Policy).
5. Explicit boundaries — every file has one owner (server/client/shared); remotes are the only boundary crossing.

**Naming conventions**
- `*Service` / `Controllers/` naming is an accepted, documented deviation from the canonical-vocabulary
  generic-enterprise ban because these are Roblox runtime system names, not enterprise patterns.

**Drivers (top 3)**
1. "Engine must work perfectly" — correctness over breadth; every system gated by measurable acceptance criteria.
2. Data-driven modifiability — mechanics, skins, and content will be changed later by config-only edits.
3. Researched baseplate parity — War of 1812 TD mechanics (unit abilities, per-level attack upgrades,
   gacha-style unlock model, story + endless Infinity Tower, difficulty multipliers, Manpower economy)
   mapped onto the PLC golden-age theme.

**Options considered (≥2, bounded pros/cons)**
- **Testing runner:** (A) Lune headless primary + Studio DevTests smoke [chosen] — fast CI-able loop,
  but Roblox-runtime drift must be guarded by the smoke path; (B) Studio-only TestService scripts —
  zero new tooling, but no headless/CI gate and manual execution; (C) TestEZ via roblox-cli run-in-place —
  canonical Roblox test lib + real runtime, but adds an authenticated external dependency (roblox-cli + Studio login) and slow iteration.
- **Remote design:** (A) named RemoteEvent per action [chosen] — trivially reviewable, simple validation
  dispatch, ~14 instances cost negligible; (B) single multiplexed channel with tagged payloads — fewer
  instances, but centralized parsing adds failure modes and weakens static security review.
- **Rejected options (invalidated):** Roblox-only unit tests without any headless path (violates the
  "works perfectly" verification demand); client-side economy calculations (violates server authority).

## 13. ADR-0001

**Decision:** Primary headless verification = Lune runner (`lune run tests/run.luau`) over a
zero-dependency mini harness, with a secondary in-Studio smoke (ServerScriptService/DevTests) running
the identical assertions + server-side integration driver; pure-logic modules must not touch the
Roblox namespace; remotes are one named RemoteEvent per action; economy attribution = last-hit full
reward; sell refund floor-rounded; shared team lives; PLC the only playable faction in v1; server sim
tick fixed at 20 Hz via accumulator.

**Drivers:** verifiability headlessly and in CI · server-authority security posture · "engine must
work perfectly" gate before any visual/content work · data-driven modifiability.

**Alternatives considered:** TestEZ + roblox-cli run-in-place (richer assertions, real runtime;
rejected as primary due to authenticated external toolchain and slow loop); Studio-only testing
(rejected: no headless gate); single multiplexed remote (rejected: reviewability); per-player lives
(rejected for v1: baseplate uses shared base lives; config leaves room to change).

**Why chosen:** smallest toolchain delta (one aftman entry), immediate local/CI gate, no Studio login
required for the primary loop, and the Studio smoke covers the Lune-vs-Roblox drift risk. Named remotes
make the security review of RemoteHandlers mechanical.

**Consequences:** `aftman.toml` gains lune; test code must stay Instance-free (enforced by contract +
grep gate); DevTests ships in dev builds only (gated by `RunService:IsStudio()`); future CI can gate
merges on `lune run` without Studio.

**Follow-ups:** add GitHub Actions CI running lune + `rojo build`; adopt TestEZ under Lune if assertion
needs grow; delete DevTests tree for production publishing; revisit reward attribution (split) and
per-player lives when co-op lands.

## 14. Team Staffing (available agent types from .github/agents: 23 roles)

Roster: Planner, Architect, Critic, Analyst, Designer, Executor, Build Fixer, Debugger, Code Simplifier,
Dependency Expert, Writer, Test Engineer, Code Reviewer (read-only), Security Reviewer, Verifier,
Vision, Researcher, Explorer, Explore Harness (subagent-only), Team Orchestrator, Team Executor
(subagent-only), Sisyphus Lite (subagent-only), Git Master.

**Lanes (parallel after Phase 0 contract freeze):**
- **Lane A — Foundations & Config:** Architect + Executor + Writer. Phases 0–1. Reasoning: MEDIUM.
- **Lane B — Server Authority:** Executor + Security Reviewer + Debugger. Phases 2–3. Reasoning: HIGH (authority, validation, exploit surface).
- **Lane C — Client:** Executor + Designer. Phase 4. Reasoning: MEDIUM.
- **Lane D — Quality:** Test Engineer + Verifier + Code Reviewer (read-only). Phases 1–5 gates. Reasoning: HIGH.

**Team orchestration path:** Team Orchestrator delegates Lanes A–D via Team Executor workers;
forge follow-up per AGENTS.md Feature chain: `/brief` → `/blueprint` → `/forge` → `/code-review`
(read-only) → verifier → `/tdd`. Solo path: Planner → Executor → Test Engineer → Code Reviewer → Verifier.

## 15. Launch Hints

- FilteringEnabled already `true` in default.project.json — keep it.
- Strip `DevTests` from the production build path before any publish.
- `rojo serve` for live-sync Studio iteration; `rojo build -o TowerDefense.rbxlx` as the release gate.
- No DataStore keys needed in v1 (no persistence) — do not create any.

## 16. Team Verification Path

1. Test Engineer: `lune run tests/run.luau` all green; `rojo build -o TowerDefense.rbxlx` succeeds.
2. Test Engineer: Studio DevTests smoke auto-runs on Play, prints PASS (unit + integration driver).
3. Creator (user): manual checklist Section 9 fully passes.
4. Security Reviewer: reads RemoteHandlers against Section 5 table — every payload validated; no
   client-supplied economy/state accepted; GUID ownership checks present.
5. Code Reviewer (read-only): boundary check — no `game/workspace` in `shared/engine/*`; no gameplay
   constants outside `engine/config/*`; file ownership matches Section 3.
6. Verifier: re-run Section 1 checklist; sign off CLEAR or return to lane with failing system.
7. Git Master: commit per phase; tag `v1-engine` on final green build.

## 17. Stop Rules / Gates

- Stop a lane if any phase gate fails; fix before advancing (gates in Section 7).
- Stop entirely if `rojo build` fails or config schema validation errors at boot.
- Do not add gameplay constants in code — return to config authoring (Lane A) instead.
- Feature is done only when every Section 1 checkbox is true.

## 18. v1.1 Hardening Amendments (post-review)

- S1 join gate (joined flag, startingManpower on EnterBuilding, spectator rejects)
- S2 active-ledger bonus filter
- S3 ToggleSpeed cooldown
- S4 participation gates incl. RestartGame
- S5 GetGameState throttle + cache invalidation on restart
- S6 refund-on-failed-placement guard
- C1 restart resync (UnitSold+EconomyChanged broadcasts + client mirror rebuild)
- C2 GameLoop.stop for DevTests + smoke determinism
- C3 startWave pre-flight canStartWave (no soft-lock)
- C4 unitInstanceId attribute set/removed
- C6 defaultDifficultyId moved to BalanceConfig + no any-entry fallback
- C7 HUD label clearing on nil snapshot
- C8 projectile clearing on wave clear/restart
- C10 dev warnings for swallowed handler errors
- T1 Validation string length caps

## 19. Runtime & Straight-Path Map Pass (2026-11-27)

- **Boot script parenting fix:** `src/server/init.server.luau` (`local Server = script`) and `src/client/init.client.luau` (`script.*` instead of `script.Parent.*`) fixed so Rojo-compiled `Server` Script and `Client` LocalScript resolve their child modules in Roblox Studio.
- **EnterBuilding economy sync:** `src/server/RemoteHandlers.luau` now calls `economyService.broadcastManpower(ledger)` when granting `startingManpower` on `EnterBuilding`.
- **Character-following camera:** `src/client/Controllers/CameraController.luau` (and Studio copy) uses `Enum.CameraType.Custom` attached to `LocalPlayer.Character` (`Humanoid`) with `CameraMinZoomDistance = 8` and `CameraMaxZoomDistance = 150` so the camera follows the player character and supports native Roblox mouse-wheel zoom and right-drag orbit.
- **Trimmed playable flow (single unit, no Lobby modal):** `UnitsConfig.luau` keeps only `musketeer` `unlockedByDefault = true` (`pikeman`/`cannoneer`/`winged_hussar` set to `false`; `validation_spec.luau` updated accordingly), `Shop.luau` renders a bottom-center unit dock without Summon Gate clutter, and `HUD.luau` hides `LobbyPanel` and auto-enters `Building` with `"plc"` + `defaultDifficultyId` on boot/restart.
- **Rzeczpospolita UI theme & layout:** `Style.luau` updated with royal crimson/burgundy panels, burnished gold `UIStroke` borders, `UICorner` rounding, `Merriweather`/`GothamMedium` typography, and parchment ivory text; centered `AutomaticSize.X` top ribbon (`TopBar`) clears Roblox top-left chat, unit dock sits bottom-center (`ShopPanel`), and `StartWaveButton` sits bottom-right.
- **Engine audit fixes:** `PlacementController.luau` sets `mouse.TargetFilter = player.Character` and `UnitSelectionController.luau` excludes `LocalPlayer.Character` in `Workspace:Raycast` so the player avatar never blocks placing or selecting towers.
- **Multiplayer caps, 1/2 unit scale & voting:**
  - `BalanceConfig.luau` defines `maxPlayers = 4`, `maxUnitsPerPlayer = 50`, and `voteMajorityRatio = 0.5` (validated by `Config.luau`), enforced server-side in `RemoteHandlers.luau` (`EnterBuilding` and `PlaceUnit`) and mirrored in `PlacementController.luau` / `HUD.luau` (`Towers: X/50`).
  - `UnitsConfig.luau` & `SkinsConfig.luau` scale placed unit dimensions 2× smaller (1/2 height) than a standard Roblox player persona (`~2.4–2.7` studs tall; `UnitService.luau` projectile `0.4` studs).
  - Multiplayer majority voting added for `ToggleSpeed`, `StartWave`, and new `SkipWave` remote (skip `Intermission` or call next overlapping wave early during `Defending` via `WaveRunner.callNextWave` / `GameLoop.skipWave`), broadcasting live vote counts via `VoteUpdated` (`1` active player resolves immediately).
- **Basic straight-path grass map:** `src/shared/engine/config/MapsConfig.luau` (`kircholm1605`) simplified to a 160-stud straight path (`(-80,0,0) → (80,0,0)`) on grass with 6 flanking build nodes (`n1`–`n6`, 7 studs off centerline so even 8-range `pikeman` can reach the path).
- **Baseplate Y-alignment in Studio:** `TowerDefense.rbxlx` `Workspace.Baseplate` repositioned to `(0, -10, 0)` (top at `y = 0`) so `MapLoader` parts (`y = 0.05..0.6`) sit above the baseplate instead of inside it.
- **Repo vs `.rbxlx` sync note:** `TowerDefense.rbxlx` (matching `TowerDefense-v2.rbxlx`) contains v2 Studio additions (`chocim1621`, `Endless Tower`, `Summon Gate`) ahead of `src/` on disk; edits in this pass were applied both to `src/` (where applicable) and live in `TowerDefense.rbxlx` via Studio MCP + `save_place`.

## 20. Kircholm 1605 First Map Build (2026-11-27)

- **`MapsConfig.kircholm1605` (`src/` & `TowerDefense.rbxlx`):** Upgraded from the 2-waypoint straight baseline to the planned 6-waypoint West -> East S-curve (~232 studs, `y = -0.5..+0.5`) with 12 `5×1×5` build nodes (`n1`–`n9` ground flankers + elevated `n10`/`n11` ridge bastions at `y = 2` and `n12` riverbank knoll at `y = 1.5`), framing camera `(0, 85, 105)`.
- **`MapLoader.luau` (`src/` & `TowerDefense.rbxlx`):** Unified 3D tilted path segments + rounded interior corner discs + `CanCollide = true` Grass `Floor` (`FLOOR_MARGIN = 75`) + elevated node pedestals (`nodeId .. "_Base"`) + deterministic `MapLoader.destroy()` cleanup + automatic cloning of `ServerStorage/Maps/<mapId>/Scenery` into `Workspace.Map`.
- **Kircholm Scenery Assembly (`TowerDefense.rbxlx`):** Inserted, sanitized (stripped embedded scripts/welds/SpawnLocation/ThumbnailCamera, `CanQuery = false`, `Anchored = true`), and arranged 31 Creator Store kits in `ServerStorage/MapSceneryTemplates` and `ServerStorage/Maps/kircholm1605/Scenery` (213 scenery items, minimum node clearance `5.5` studs): West stream + Wooden Bridge, Daugava River + sandy bank + two docks + skiff + reeds + boulders, North Livonian pine/autumn birch woods + *chevaux-de-frise*, seamless stepped `CentralRidge` (`n10`/`n11`) + `Knoll` (`n12`) with sandbags/barrels/cannon, and East PLC palisade gatehouse + Crimson/Gold banners + inn + crimson/parchment tents + wagon + campfire. Lowered `Workspace.Baseplate` to `(0, -15, 0)` so stream dips and Daugava water never clip.
