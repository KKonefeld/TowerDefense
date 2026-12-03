# Open Questions — TD Engine v1

- [ ] Gacha/Summon Gate: confirm v1 approach (catalog with `unlock.unlockedByDefault=true` + reserved `source:"gacha"`/`rarity` fields) is acceptable as the unlock model without UI.
- [ ] Manpower earn rules are self-defined (kill = enemy.reward × difficulty.rewardMult; wave clear bonus = base + perWave×n). Confirm these numbers feel right before content pass.
- [x] Co-op verification depth & player cap: `maxPlayers = 4` and `maxUnitsPerPlayer = 50` in `BalanceConfig`, shared team lives (`startLives = 20`), and majority voting (`voteMajorityRatio = 0.5`) for tempo (`ToggleSpeed`), wave start (`StartWave`), and wave skip/early call (`SkipWave`).
- [ ] Lune version: pin the exact version resolved by `aftman add lune-org/lune` into aftman.toml (to be recorded at execution).
- [ ] Path branches: default v1 = single path; `branches` schema reserved as optional Phase 5 extension. Confirm whether branch is wanted for the sample map.
- [x] Speed tiers: `{1, 2}` in `src/` (`{1, 2, 3}` in Studio `TowerDefense.rbxlx`), gated by multiplayer majority vote (`ToggleSpeed`).
- [ ] Sample content: confirm placeholder unit/enemy roster (musketeer, pikeman, cannoneer, winged_hussar / raider, skirmisher, heavy, boss) and 10 story waves on "Kircholm 1605".
