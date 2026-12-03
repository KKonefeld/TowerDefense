--[[
	BalanceConfig.luau — economy, placement + game-flow constants (flat table).
	Zero gameplay constants outside engine/config/*.
]]

return {
	startingManpower = 250,
	rewardAttribution = "lastHit", -- v1: last damager gets the full reward
	defaultSellRefundRatio = 0.7, -- floor-rounded
	defaultUpgradeCostFactor = 1.5, -- fallback when unit.upgrade.costs absent
	defaultDifficultyId = "normal", -- contract default when the player never picked one
	summonCost = 100, -- Summon Gate (gacha) price per pull
	summonRarityWeights = {
		common = 0.6,
		rare = 0.3,
		epic = 0.1,
	},
	summonDuplicateRefundRatio = 0.5,
	placementFootprintRadius = 2.6, -- minimum stud distance between placed towers
	pathExclusionMargin = 4.5, -- minimum distance from enemy path centerline
	mapPlayableMargin = 55, -- extra buildable field extent around waypoints/nodes
	intermissionDuration = 10, -- seconds
	speedMultiplierTiers = { 1, 2, 3 },
	toggleSpeedCooldown = 2, -- server-side per-player minimum seconds between ToggleSpeed calls
	gameStateThrottleInterval = 0.5, -- server-side per-player minimum seconds between GetGameState rebuilds
	simTickHz = 20, -- server fixed-step accumulator
	simMaxCatchupTicks = 4,
	maxEnemiesAlive = 200,
	maxPlayers = 4, -- max active joined players per match
	maxUnitsPerPlayer = 50, -- max placed towers per player
	voteMajorityRatio = 0.5, -- strict majority threshold (> ratio): floor(n * ratio) + 1
}
