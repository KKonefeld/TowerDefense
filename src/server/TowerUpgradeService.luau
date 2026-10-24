--[[
	TowerUpgradeService.luau — per-level attack block swap (server).
	PURE: no Roblox namespace. applyLevel(unit, currentLevel) returns the
	next level + its full AttackBlock override from UnitsConfig, or nil when
	the unit is already at maxLevel. RemoteHandlers validates phase/ownership/
	affordability and pays BEFORE calling UnitService.upgrade, which swaps the
	block through this module.
]]

local TowerUpgradeService = {}

-- unit: UnitConfig from UnitsConfig (shared, frozen).
-- currentLevel: integer >= 1.
-- Returns { level: number, attack: AttackBlock } or nil when capped.
function TowerUpgradeService.applyLevel(unit, currentLevel)
	if type(unit) ~= "table" then
		return nil
	end
	local upgrade = unit.upgrade
	if type(upgrade) ~= "table" or type(upgrade.attacks) ~= "table" then
		return nil
	end
	local maxLevel = upgrade.maxLevel
	if type(currentLevel) ~= "number" or currentLevel < 1 or currentLevel >= maxLevel then
		return nil
	end
	local nextLevel = currentLevel + 1
	local attack = upgrade.attacks[nextLevel]
	if attack == nil then
		return nil
	end
	return {
		level = nextLevel,
		attack = attack,
	}
end

return TowerUpgradeService
