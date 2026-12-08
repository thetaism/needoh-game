-- example class i can use for future classes

local ExampleClass = {}
ExampleClass.__index = ExampleClass

function ExampleClass.new(): ExampleClass
	local self = {} :: ExampleClass

	return setmetatable(self, ExampleClass)
end

function ExampleClass.destroy(self: ExampleClass): ()
	table.clear(self)
end

export type ExampleClass = typeof(ExampleClass) & {
	new: (Vector3, Vector3) -> ExampleClass,
	destroy: (ExampleClass) -> (),
}

return ExampleClass
