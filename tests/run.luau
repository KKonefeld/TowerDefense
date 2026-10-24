--[[
	run.luau — headless test entry point. Run from the repo root:
	    lune run tests/run.luau
	Discovers tests/unit/*_spec.luau, requires each spec (specs register on
	the shared harness), runs everything, and exits non-zero on any failure.
]]

local Harness = require("./harness")
local fs = require("@lune/fs")

local specNames = {}
local entries = fs.readDir("tests/unit")
for _, entryName in ipairs(entries) do
	if type(entryName) == "string" and string.match(entryName, "_spec%.luau$") then
		table.insert(specNames, entryName)
	end
end
table.sort(specNames)

if #specNames == 0 then
	error("No *_spec.luau files found in tests/unit (run from the repo root)", 0)
end

for _, specName in ipairs(specNames) do
	-- Lune require specifiers are extension-free relative paths.
	local specifier = "./unit/" .. string.sub(specName, 1, #specName - #".luau")
	require(specifier)
end

local results = Harness.run()
if results.failed > 0 then
	local procOk, processModule = pcall(require, "@lune/process")
	if procOk and processModule and processModule.exit then
		processModule.exit(1)
	end
	error(string.format("TESTS FAILED: %d failure(s)", results.failed), 0)
end
