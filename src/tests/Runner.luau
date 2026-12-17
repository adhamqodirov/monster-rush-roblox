--!strict
-- Tiny test runner. Usage: require(ReplicatedStorage.Tests.Runner).runAll()
local Runner = {}

export type T = {
	eq: (a: any, b: any, msg: string?) -> (),
	near: (a: number, b: number, eps: number, msg: string?) -> (),
	ok: (cond: any, msg: string?) -> (),
}

function Runner.runAll(): (number, number, { string })
	local passed, failed, failures = 0, 0, {}
	for _, mod in script.Parent:GetChildren() do
		if mod:IsA("ModuleScript") and mod.Name:match("Spec$") then
			local specs = require(mod) :: any
			for name, fn in specs do
				local t: T = {
					eq = function(a, b, msg)
						if a ~= b then
							error(`{msg or "eq"}: expected {tostring(b)}, got {tostring(a)}`, 2)
						end
					end,
					near = function(a, b, eps, msg)
						if math.abs(a - b) > eps then
							error(`{msg or "near"}: expected {b} ± {eps}, got {a}`, 2)
						end
					end,
					ok = function(c, msg)
						if not c then
							error(msg or "expected truthy", 2)
						end
					end,
				}
				local ok, err = pcall(fn, t)
				if ok then
					passed += 1
				else
					failed += 1
					table.insert(failures, `{mod.Name}.{name}: {err}`)
				end
			end
		end
	end
	return passed, failed, failures
end

return Runner
