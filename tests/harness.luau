--[[
	harness.luau — zero-dependency mini test harness for the Lune runner.
	describe/it registration plus a small set of assertion matchers.
	No external packages. Any failed assertion makes run.luau exit non-zero.
]]

local Harness = {
	groups = {},
	currentGroup = nil,
}

local function raise(message)
	error({
		isAssertionFailure = true,
		message = message,
	}, 3)
end

-- Immediate test failure with a custom message.
function Harness.fail(message)
	raise(message)
end

function Harness.deepEqual(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for key, value in pairs(a) do
		if not Harness.deepEqual(value, b[key]) then
			return false
		end
	end
	for key in pairs(b) do
		if a[key] == nil then
			return false
		end
	end
	return true
end

function Harness.deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in pairs(value) do
		copy[key] = Harness.deepCopy(child)
	end
	return copy
end

function Harness.expect(actual)
	return {
		toBe = function(expected)
			if actual ~= expected then
				raise("expected " .. tostring(actual) .. " to be " .. tostring(expected))
			end
		end,
		toEqual = function(expected)
			if not Harness.deepEqual(actual, expected) then
				raise("expected values to be deeply equal (got " .. tostring(actual) .. ")")
			end
		end,
		toBeNear = function(expected, epsilon)
			epsilon = epsilon or 1e-6
			if type(actual) ~= "number" or type(expected) ~= "number" or math.abs(actual - expected) > epsilon then
				raise("expected " .. tostring(actual) .. " to be near " .. tostring(expected) .. " (±" .. tostring(epsilon) .. ")")
			end
		end,
		toBeTruthy = function()
			if not actual then
				raise("expected value to be truthy, got " .. tostring(actual))
			end
		end,
		toBeFalsey = function()
			if actual then
				raise("expected value to be falsey, got " .. tostring(actual))
			end
		end,
		toBeNil = function()
			if actual ~= nil then
				raise("expected nil, got " .. tostring(actual))
			end
		end,
		toContainError = function(fragment)
			if type(actual) ~= "table" then
				raise("toContainError expects an errors list")
			end
			for _, message in ipairs(actual) do
				if type(message) == "string" and string.find(message, fragment, 1, true) then
					return
				end
			end
			raise("expected an error mentioning '" .. tostring(fragment) .. "', got: " .. table.concat(actual, " | "))
		end,
	}
end

function Harness.describe(name, fn)
	local group = { name = name, tests = {} }
	table.insert(Harness.groups, group)
	local previous = Harness.currentGroup
	Harness.currentGroup = group
	fn()
	Harness.currentGroup = previous
end

function Harness.it(name, fn)
	local group = Harness.currentGroup
	if group == nil then
		group = { name = "(root)", tests = {} }
		table.insert(Harness.groups, group)
	end
	table.insert(group.tests, { name = name, fn = fn })
end

local function formatError(err)
	if type(err) == "table" and err.isAssertionFailure == true then
		return err.message
	end
	return tostring(err)
end

-- Runs all registered tests, prints results, returns summary.
function Harness.run()
	local passed = 0
	local failed = 0
	local failures = {}
	for _, group in ipairs(Harness.groups) do
		print("")
		print("# " .. group.name)
		for _, test in ipairs(group.tests) do
			local ok, err = pcall(test.fn)
			if ok then
				passed = passed + 1
				print("  [PASS] " .. test.name)
			else
				failed = failed + 1
				local message = formatError(err)
				print("  [FAIL] " .. test.name)
				print("        " .. message)
				table.insert(failures, { group = group.name, name = test.name, error = message })
			end
		end
	end
	print("")
	print(string.format("%d passed, %d failed", passed, failed))
	return {
		passed = passed,
		failed = failed,
		failures = failures,
	}
end

return Harness
