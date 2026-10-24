--[[
	BalanceConfig.luau — economy + game-flow constants (flat table).
	Zero gameplay constants outside engine/config/* — if a number changes
	gameplay, it belongs here, not in server/client code.
]]

return {
	startingManpower = 250,
	rewardAttribution = "lastHit", -- v1: last damager gets the full reward
	defaultSellRefundRatio = 0.7, -- floor-rounded
	defaultUpgradeCostFactor = 1.5, -- fallback when unit.upgrade.costs absent
	defaultDifficultyId = "normal", -- contract default when the player never picked one
	intermissionDuration = 10, -- seconds
	speedMultiplierTiers = { 1, 2 },
	toggleSpeedCooldown = 2, -- server-side per-player minimum seconds between ToggleSpeed calls
	gameStateThrottleInterval = 0.5, -- server-side per-player minimum seconds between GetGameState rebuilds
	simTickHz = 20, -- server fixed-step accumulator
	simMaxCatchupTicks = 4,
	maxEnemiesAlive = 200,
}
