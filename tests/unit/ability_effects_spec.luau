--[[
	ability_effects_spec.luau — slow/stun, armor flat reduction (floored),
	regen tick (capped), speed boost, damage boost, multi shot count.
]]

local Harness = require("../harness")
local AbilityEffects = require("../../src/shared/engine/AbilityEffects")

Harness.describe("AbilityEffects", function()
	Harness.it("applySlow multiplies speed by the slow multiplier", function()
		Harness.expect(AbilityEffects.applySlow(10, { kind = "slow", multiplier = 0.5, duration = 2 })).toBe(5)
		Harness.expect(AbilityEffects.applySlow(10, { kind = "slow", multiplier = 0.45, duration = 3 })).toBeNear(4.5)
	end)

	Harness.it("applyStun returns the stun duration", function()
		Harness.expect(AbilityEffects.applyStun({ kind = "stun", duration = 1.25 })).toBe(1.25)
	end)

	Harness.it("damageWithArmor floors the flat reduction", function()
		Harness.expect(AbilityEffects.damageWithArmor(25, 4.7)).toBe(21) -- 25 - floor(4.7)
		Harness.expect(AbilityEffects.damageWithArmor(10, 2)).toBe(8)
	end)

	Harness.it("damageWithArmor never goes below 0", function()
		Harness.expect(AbilityEffects.damageWithArmor(3, 10)).toBe(0)
	end)

	Harness.it("regenTick adds hpPerSec * dt and caps at maxHp", function()
		Harness.expect(AbilityEffects.regenTick(50, 100, 10, 2)).toBe(70)
		Harness.expect(AbilityEffects.regenTick(50, 100, 10, 0.5)).toBeNear(55)
		Harness.expect(AbilityEffects.regenTick(95, 100, 10, 1)).toBe(100)
	end)

	Harness.it("applySpeedBoost multiplies speed", function()
		Harness.expect(AbilityEffects.applySpeedBoost(6, 1.5)).toBe(9)
	end)

	Harness.it("applyDamageBoost multiplies damage", function()
		Harness.expect(AbilityEffects.applyDamageBoost(20, 1.25)).toBe(25)
	end)

	Harness.it("multiShotCount returns the shot count", function()
		Harness.expect(AbilityEffects.multiShotCount({ kind = "multiShot", count = 3 })).toBe(3)
	end)
end)
