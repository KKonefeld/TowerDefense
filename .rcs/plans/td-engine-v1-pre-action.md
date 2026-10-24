# Roblox Pre-Action Plan

`PRE_ACTION_COMPLETE: true`

## 1. Task Classification

- Task type: Feature — greenfield v1 engine build (broad initiative, bounded scope)
- Genre: Tower defense (unit-deployment, "War of 1812 TD"-style), PLC golden-age theme (~1569–1648)
- Audience: Solo creator iterating mechanics/skins/content later; co-op-ready architecture
- Scale: MEDIUM — ~35 files across shared/server/client/tests, 6 phases
- Multiplayer assumptions: v1 single-player-first, multiplayer-ready (per-player economy, shared lives, broadcast remotes); optional 2-client Studio smoke
- Monetization intent: none in v1 (gacha Summon Gate modeled as catalog/unlock config only; UI deferred)

## 2. Relevant Roblox Concepts

- Concepts: server authority, FilteringEnabled, replication via attributes, RemoteEvent/RemoteFunction contract, fixed-step server simulation, per-player economy ledger, phase state machine
- Services: ServerScriptService (Scripts), ReplicatedStorage (shared modules + Remotes), StarterPlayerScripts (LocalScripts), RunService (Heartbeat sim), Workspace (FilteringEnabled true)
- Classes: Part (anchored placeholders), Folder, ScreenGui + TextLabel, ModuleScript
- Gameplay patterns: wave-based defense, unit deployment with per-level attack overrides, targeting modes (first/last/strong/closest), hitscan/projectile/splash, leak-based lives, endless scaling

## 3. Reference Sources Consulted

- Canonical Roblox docs: Roblox creator-docs conventions (server authority, remotes, attributes); no live doc fetch performed this session
- Implementation references: repo-local AGENTS.md (operating contract, Asset & Toolbox Policy, build/test commands), default.project.json (Rojo tree), docs/rcs/reference/guidance-schema.md, docs/rcs/templates/reference-sources.md
- Dataset/corpus support: none required (greenfield; baseplate facts supplied by user from verified official sources)

## 4. Canonical Terms To Use

- Term standardization: experience (not app), player (not user), ModuleScript/Script/LocalScript (not service/controller), RemoteEvent/RemoteFunction (not API endpoint), server authority (not backend validation), economy (not billing), progression, HUD/ScreenGui (not page/dashboard), DataStore deferred/out-of-scope
- Naming vocabulary: `engine/config/*` for content data; `engine/*` for pure logic; `*Service` server systems; `Controllers`/`UI` client surfaces
- Vocabulary source: `docs/rcs/reference/canonical-vocabulary.md`

## 5. Risks and Uncertainties

- Unsafe assumptions: Lune supports all Luau used (mitigate: pure modules avoid Roblox namespace; Studio smoke fallback); user-defined Manpower earn rules must be self-defined (done: kill = enemy.reward × difficulty rewardMult + wave clear bonus)
- Required validation: config cross-references, remote payload validation, rojo build, headless tests, Studio manual checklist
- Likely pitfalls: client-trusted economy, tick-order nondeterminism, config drift, gacha scope creep, Roblox-runtime drift in headless-tested math

## 6. Proposed Modular File Tree

```text
src/shared/        Remotes, Types, engine/ (pure logic + config/ data)
src/server/        init, GameLoop, WaveRunner, EnemyService, UnitService, Combat,
                   TowerUpgradeService, EconomyService, PlayerData, MapLoader, RemoteHandlers
src/client/        init, RemoteClient, Controllers/ (Placement, UnitSelection, Camera),
                   UI/ (HUD, Shop, UnitPanel, Style)
tests/             run.luau, harness.luau, unit/*_spec.luau, studio/smoke.server.luau
```

## 7. Category Ownership

- Client: src/client (StarterPlayerScripts/Client) — HUD, shop, ghost placement, selection, camera
- Server: src/server (ServerScriptService/Server) — all gameplay state, simulation, validation
- Shared: src/shared (ReplicatedStorage/Shared) — types, remotes contract, pure logic, configs
- Systems: server services per Section 6 of td-engine-v1.md
- Features: none beyond engine core in v1
- UI: src/client/UI — placeholder ScreenGui + TextLabels
- Config: src/shared/engine/config — single source of all gameplay data
- Assets: none generated (colored Parts only; asset-catalog reuse policy if any future IDs)
- Tests: tests/ (Lune headless) + tests/studio (in-Studio smoke)

## 8. Naming Convention

- Folder naming: lowercase, domain-first (`engine/`, `config/`, `Controllers/`, `UI/`)
- Module naming: PascalCase for systems/controllers; `*Config` for data; `*_spec.luau` for tests
- Remote/event naming: PascalCase action verbs (`PlaceUnit`, `UpgradeUnit`, `SellUnit`, `StartWave`, `PhaseChanged`); broadcasts past-tense (`UnitPlaced`, `EconomyChanged`)
- Config naming: id fields lowercase_snake (`winged_hussar`, `kircholm1605`)

## 9. Implementation Phases

1. Phase 0 — Contracts & Config: types, remotes constants, 7 config modules, schema validation, tooling (lune, DevTests tree)
2. Phase 1 — Pure logic + headless tests: WaveMath, EconomyMath, Targeting, AbilityEffects, Validation + specs
3. Phase 2 — Server skeleton: init, PlayerData, GameLoop, EconomyService, MapLoader
4. Phase 3 — Combat core: EnemyService, WaveRunner, UnitService, Combat, TowerUpgradeService, RemoteHandlers
5. Phase 4 — Client: RemoteClient, controllers, HUD/Shop/UnitPanel
6. Phase 5 — Verification hardening: negative tests, endless wave 10+, optional path branch, final checklist + build

## 10. Validation Checkpoints

- Docs verified: AGENTS.md, default.project.json, canonical-vocabulary, guidance-schema, reference-sources, pre-action template — inspected this session
- Architecture reviewed: server-authority, pure-logic, config-as-content, named-remotes contracts (BLUEPRINT-DR + ADR-0001 in td-engine-v1.md)
- File tree approved: Section 3 of td-engine-v1.md
- Implementation gate: `lune run tests/run.luau` green + `rojo build -o TowerDefense.rbxlx` succeeds + Studio manual checklist (Section 9 of td-engine-v1.md)

`PRE_ACTION_COMPLETE: true` only after all sections are filled. — FILLED.
