--[[
	tower_upgrade_spec.luau — TowerUpgradeService.applyLevel (pure).
	Per-level attack overrides must swap the FULL AttackBlock from
	UnitsConfig; capped and malformed inputs return nil.
]]

local Harness = require("../harness")
local TowerUpgradeService = require("../../src/server/TowerUpgradeService")
local UnitsConfig = require("../../src/shared/engine/config/UnitsConfig")

Harness.describe("TowerUpgradeService.applyLevel", function()
	Harness.it("returns the next level with the exact attack block from the unit config", function()
		local unit = UnitsConfig.Units.musketeer
		local result = TowerUpgradeService.applyLevel(unit, 1)
		Harness.expect(result.level).toBe(2)
		Harness.expect(result.attack).toEqual(unit.upgrade.attacks[2])
	end)

	Harness.it("level N attack equals UnitsConfig.upgrade.attacks[N] for every unit and level", function()
		for _, unit in pairs(UnitsConfig.Units) do
			local maxLevel = unit.upgrade.maxLevel
			for currentLevel = 1, maxLevel - 1 do
				local result = TowerUpgradeService.applyLevel(unit, currentLevel)
				Harness.expect(result.level).toBe(currentLevel + 1)
				Harness.expect(result.attack).toEqual(unit.upgrade.attacks[currentLevel + 1])
			end
		end
	end)

	Harness.it("returns nil when the unit is already at max level", function()
		Harness.expect(TowerUpgradeService.applyLevel(UnitsConfig.Units.musketeer, 3)).toBeNil()
	end)

	Harness.it("returns nil for invalid units and levels below 1", function()
		Harness.expect(TowerUpgradeService.applyLevel(nil, 1)).toBeNil()
		Harness.expect(TowerUpgradeService.applyLevel({}, 1)).toBeNil()
		Harness.expect(TowerUpgradeService.applyLevel(UnitsConfig.Units.musketeer, 0)).toBeNil()
		Harness.expect(TowerUpgradeService.applyLevel(UnitsConfig.Units.musketeer, "2")).toBeNil()
	end)

	Harness.it("returns nil when the next attack block is missing", function()
		local unit = Harness.deepCopy(UnitsConfig.Units.musketeer)
		unit.upgrade.attacks[2] = nil
		Harness.expect(TowerUpgradeService.applyLevel(unit, 1)).toBeNil()
	end)
end)
