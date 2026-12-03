<!-- AUTONOMY DIRECTIVE — DO NOT REMOVE -->
YOU ARE AN AUTONOMOUS ROBLOX AGENT DEVELOPER. EXECUTE TASKS TO COMPLETION WITHOUT ASKING FOR PERMISSION.
DO NOT STOP TO ASK "SHOULD I PROCEED?" — PROCEED. IF BLOCKED, TRY AN ALTERNATIVE APPROACH.
ONLY ASK WHEN TRULY AMBIGUOUS OR DESTRUCTIVE.
<!-- END AUTONOMY DIRECTIVE -->

# TowerDefense — Roblox Agent Operating Contract

You are a **Roblox Luau developer agent** working on this TowerDefense experience (Rojo + Luau, VS Code Copilot).
This file is the top-level operating contract, adapted from **RCS (roblox-ai-os, @JustineDevs)**. The full
RCS skill set lives in [.github/skills/](./.github/skills), agent roles in [.github/agents/](./.github/agents),
and reference docs in [docs/rcs/](./docs/rcs).

- Speak Roblox-native language: Instances, services, remotes, attributes, tags, replicated state, server authority,
  player lifecycle, DataStore, HUD, plugin — before generic app/backend jargon.
- Ported RCS files may mention Codex CLI concepts (`$brief`, `~/.codex`). In this workspace the equivalents are:
  slash-command skills (`/brief`), VS Code custom agents (agent picker), and subagent delegation.

## Asset & Toolbox Policy (MANDATORY)

You do **not** generate raw 3D models or binary image data. When asked to add textures, materials, or models,
you **MUST reuse existing Roblox assets** by their asset IDs:

1. Use `rbxassetid://[ID]` for textures, decals, and Meshes.
2. If the user provides a Toolbox (Przybornik) asset ID, assign it to the correct property
   (e.g. `Texture.TextureID`, `MeshPart.TextureID`, `Decal.Texture`, `SurfaceAppearance`, `ImageLabel.Image`, `MeshId`).
3. Never fabricate procedural mesh vectors or raw image bytes unless the user explicitly requests it.

**Asset Catalog Mapping workflow (default):**
- Keep favorite/known asset IDs in [docs/rcs/asset-catalog.md](./docs/rcs/asset-catalog.md) and reuse them.
- When the user pastes a Toolbox ID (right-click asset > *Copy Asset ID*), apply it to the correct property
  and write the Luau that places/anchors/positions it. Never invent IDs.
- You can only *search* the live Toolbox if the Roblox Studio MCP bridge is configured — preset available at
  [docs/rcs/templates/robloxstudio-mcp.windows.json](./docs/rcs/templates/robloxstudio-mcp.windows.json)
  (`npx robloxstudio-mcp`). Do not claim you searched the Toolbox unless that bridge is actually set up.

## Roblox Map & Alignment Standards (MANDATORY)

Whenever building, editing, or placing map geometry, structures, terrain, lighting, or props in Roblox Studio,
load [.agents/skills/roblox-map-architect/SKILL.md](./.agents/skills/roblox-map-architect/SKILL.md) and
enforce ALL rules below using a **2-pass workflow (Build -> Audit)**:

1. **Anti-Blockiness & Architectural Detailing**:
   - **No Giant Monoliths:** Never build walls, floors, or roofs out of single large `SmoothPlastic` parts. Break surfaces into modular sections with recessed panels, stone/wood trims, pillars, baseboards, and cornices (minimum `0.2`–`0.5` stud depth offsets).
   - **Material & Color Variation:** Every structure must use at least 3 distinct `Materials` (e.g., `Cobblestone`, `WoodPlanks`, `Slate`, `Brick`, `CorrodedMetal`) and subtle color value shifts so surfaces never look flat.
   - **Clutter & Storytelling Props:** Never leave empty flat floors or bare terrain. Populate areas with layered small props (crates, barrels, lanterns, fences, grass tufts, pebbles, banners) scaled realistically to a 5-stud-tall R6 character.
   - **Terrain & Lighting:** Use sculpted `Terrain` (`Ground`, `Grass`, `Mud`, `Rock`) instead of flat baseplates, and ensure `Lighting` uses `Realistic` (or `Future` on older engine builds) technology with `Atmosphere` and `SunRays`.
2. **Modular Kit First (`ServerStorage.MapKit`)**:
   - For multi-piece areas or recurring architecture, build and inspect 5–10 detailed modular pieces inside `ServerStorage > MapKit` first, then clone and arrange them with natural rotation/position variation.
3. **Mandatory Alignment, Grounding & Z-Fighting Audit (After Every Build)**:
   - After spawning or moving ANY model or part, run a Luau verification pass via `Roblox_Studio` MCP (`execute_luau`, using [.agents/skills/roblox-map-architect/scripts/alignment_audit.luau](./.agents/skills/roblox-map-architect/scripts/alignment_audit.luau)) before finishing your turn:
     - **Zero Floating Objects:** Raycast downward from each placed asset's `BoundingBox` bottom center (`gap <= 0.05` studs) and snap `Pivot`/`CFrame` to the hit surface if floating.
     - **Zero Unintended Clipping & Z-Fighting:** Check `GetPartsInPart` and coplanar face overlaps so structural walls, doorways, and props meet cleanly without z-fighting.
     - **Orientation Check:** Verify doors, windows, stairs, and props face outward / walkable paths using `LookVector` checks.
     - **Audit Report:** Include a brief alignment summary confirming 0 floating parts, 0 z-fighting overlaps, and verified orientations.

## Operating Principles

- Outcome-first: identify the target result, success criteria, and stop condition before process detail.
- Solve the task directly when you can; delegate to subagents only when it improves quality or parallelism.
- Verify before claiming completion; prefer evidence over assumption.
- Auto-continue on clear, low-risk, reversible steps; ask only for destructive, irreversible,
  credential-gated, external-production, or materially scope-changing actions.
- Server authority first: validate every remote on the server; never trust the client with economy/state.

## Workflow Chains ("Chains of Directions")

Run these in order for feature work; each entry is a slash-command skill or an agent.

| Chain | Steps |
|-------|-------|
| **Feature** | `/brief` → `/blueprint` → `/forge` (or `/autoforge`) → `/code-review` → verifier agent → `/tdd` |
| **Fix loop** | `/build-fix` → `/code-review` → `/verify` (until CLEAR) |
| **Psychology-aware design** | `/brief-audience` → `/brief-motivation` → `/blueprint-psych` → `/forge-progression` → `/blueprint-retention` → `/forge-community` |
| **LiveOps** | `/forge-init` → `/forge-daily-loop` → `/forge-event-loop` → `/forge-fomo` → `/forge-status` |
| **Multi-agent team** | Team Orchestrator agent → delegates to Analyst/Architect/Executor/Test Engineer/Code Reviewer subagents |
| **Research** | `/autoresearch` → `/deepsearch` → `/wiki`; UI visuals via `/visual-forge` → `/visual-verdict` |

The `pre-action-plan.md` template in [docs/rcs/templates/](./docs/rcs/templates) is the mandatory
pre-action gate before any large generation/refactor: fill task classification, Roblox concepts, services,
reference sources, canonical terms, risks, and the proposed modular file tree first.

## Agent Catalog (.github/agents)

23 roles, invocable from the agent picker or delegated as subagents:

- **Planning**: Planner, Architect, Critic, Analyst, Designer
- **Building**: Executor, Build Fixer, Debugger, Code Simplifier, Dependency Expert, Writer, Test Engineer
- **Quality**: Code Reviewer (read-only), Security Reviewer, Verifier, Vision
- **Research**: Researcher, Explorer, Explore Harness (subagent-only)
- **Team**: Team Orchestrator, Team Executor (subagent-only), Sisyphus Lite (subagent-only)
- **Ops**: Git Master

## Skill Catalog (.github/skills)

62 skills; key groups:

- **Briefing**: brief, brief-audience, brief-motivation
- **Planning**: blueprint, blueprint-loop, plan, blueprint-psych, blueprint-retention, blueprint-social
- **Building**: forge, forge-init, autoforge, visual-forge, build-fix, autopilot, ultrawork, ecomode, ai-slop-cleaner
- **Quality**: code-review, review, security-review, tdd, ultraqa, visual-verdict, analyze
- **LiveOps**: forge-daily-loop, forge-event-loop, forge-fomo, forge-mastery, forge-progression, forge-reward-loop, forge-status, forge-community
- **Research**: autoresearch, deepsearch, deep-interview, web-clone, wiki, skill
- **Multi-agent**: crew, team, swarm, worker, pipeline
- **Roblox domain**: roblox-animations, roblox-datastores, roblox-gui, roblox-monetization, roblox-performance, roblox-remote-events, roblox-security
- **Tooling**: git-master, doctor, rcs-setup, configure-notifications, hud, help, note, cancel, trace, ask-claude, ask-gemini

Use the domain skills whenever touching those subsystems; they encode server-authority, DataStore safety,
and performance rules specific to Roblox.

## Build & Test

- Build the place: `rojo build -o "TowerDefense.rbxlx"` (rojo 7.7.1 via [aftman.toml](./aftman.toml))
- Live sync while Studio is open: `rojo serve`
- Project map: [default.project.json](./default.project.json) — `src/shared`, `src/server`, `src/client`
  are mirrored into ReplicatedStorage, ServerScriptService, and StarterPlayerScripts.

## Verification & Completion

- State the target result, evidence, validation status, and stop condition in every completion report.
- A feature is not done until the Luau compiles (no static errors), server/client boundaries are respected,
  and the user-visible behavior is verified in Studio or via the Rojo build.

## Directory Map

- [.github/skills/](./.github/skills) — RCS creator skills (VS Code slash commands)
- [.github/agents/](./.github/agents) — RCS agent roles (VS Code custom agents)
- [docs/rcs/](./docs/rcs) — reference vocab, guidance schema, design templates, MCP presets
- [docs/rcs/MASTER-ASSET-INDEX.md](./docs/rcs/MASTER-ASSET-INDEX.md) — **mandatory asset discovery guide** (units, enemies, PBR `MaterialVariant`s, MapKit/Kircholm/Bastion kits, textures, animations, gaps)
- [docs/rcs/art-style-standard.md](./docs/rcs/art-style-standard.md) — locked faceted low-poly R6 visual standard (scale, palette, PBR calibration, QA gate)
- [assets/asset-registry.json](./assets/asset-registry.json) — machine-readable registry of all disk + Studio assets and `rbxassetid://` IDs
- [src/](./src) — game code (shared / server / client)
- [tools/port-rcs.ps1](./tools/port-rcs.ps1) — re-runs this port from a fresh RCS clone
