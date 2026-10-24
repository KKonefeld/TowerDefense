--[[
	targeting_spec.luau — all 4 targeting modes, ties, empty input,
	invalid mode, and missing position handling.
]]

local Harness = require("../harness")
local Targeting = require("../../src/shared/engine/Targeting")

local ENEMIES = {
	{ id = "a", progress = 0.2, hp = 100, position = { x = 0, y = 0, z = 10 } },
	{ id = "b", progress = 0.8, hp = 40, position = { x = 3, y = 0, z = 3 } },
	{ id = "c", progress = 0.5, hp = 250, position = { x = -10, y = 0, z = -10 } },
	{ id = "d", progress = 0.8, hp = 60, position = { x = 1, y = 0, z = 1 } },
}

Harness.describe("Targeting.selectTarget", function()
	Harness.it("first picks max path progress (ties resolve to first occurrence)", function()
		Harness.expect(Targeting.selectTarget(ENEMIES, "first").id).toBe("b")
	end)

	Harness.it("last picks min path progress", function()
		Harness.expect(Targeting.selectTarget(ENEMIES, "last").id).toBe("a")
	end)

	Harness.it("strong picks max hp", function()
		Harness.expect(Targeting.selectTarget(ENEMIES, "strong").id).toBe("c")
	end)

	Harness.it("closest picks min distance to position", function()
		local target = Targeting.selectTarget(ENEMIES, "closest", { x = 0, y = 0, z = 0 })
		Harness.expect(target.id).toBe("d")
	end)

	Harness.it("returns nil for an empty list", function()
		Harness.expect(Targeting.selectTarget({}, "first")).toBeNil()
	end)

	Harness.it("returns nil for an invalid mode", function()
		Harness.expect(Targeting.selectTarget(ENEMIES, "random")).toBeNil()
	end)

	Harness.it("returns nil for closest without a position", function()
		Harness.expect(Targeting.selectTarget(ENEMIES, "closest")).toBeNil()
	end)

	Harness.it("returns the only enemy regardless of mode", function()
		local single = { { id = "solo", progress = 0.4, hp = 10, position = { x = 2, y = 0, z = 2 } } }
		Harness.expect(Targeting.selectTarget(single, "first").id).toBe("solo")
		Harness.expect(Targeting.selectTarget(single, "last").id).toBe("solo")
		Harness.expect(Targeting.selectTarget(single, "strong").id).toBe("solo")
		Harness.expect(Targeting.selectTarget(single, "closest", { x = 0, y = 0, z = 0 }).id).toBe("solo")
	end)
end)
