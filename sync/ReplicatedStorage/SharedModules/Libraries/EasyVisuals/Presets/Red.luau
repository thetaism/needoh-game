local TextEffects = require(script.Parent.Parent)

return function(uiInstance: GuiObject, speed: number, size: number)
	local mainGradient = TextEffects.Gradient.new(
		uiInstance,
		ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
			ColorSequenceKeypoint.new(0.015625, Color3.new(1, 0, 0)),
			ColorSequenceKeypoint.new(0.1458333283662796, Color3.new(1, 0, 0)),
			ColorSequenceKeypoint.new(0.2482638955116272, Color3.new(1, 0, 0)),
			ColorSequenceKeypoint.new(0.3559027910232544, Color3.new(1, 0, 0)),
			ColorSequenceKeypoint.new(0.4970000088214874, Color3.new(1, 0, 0)),
			ColorSequenceKeypoint.new(0.503000020980835, Color3.new(0, 0, 0)),
			ColorSequenceKeypoint.new(0.647569477558136, Color3.new(0, 0, 0)),
			ColorSequenceKeypoint.new(0.7829861044883728, Color3.new(0, 0, 0)),
			ColorSequenceKeypoint.new(0.890625, Color3.new(0, 0, 0)),
			ColorSequenceKeypoint.new(0.9774305820465088, Color3.new(0, 0, 0)),
			ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0)),
		}),
		0
	)
	local mainStroke = TextEffects.Stroke.new(uiInstance, size)

	local strokeGradient = TextEffects.Gradient.new(mainStroke.Instance, ColorSequence.new(Color3.new()), 0)
	strokeGradient:SetOffset(0.5, 1)
	strokeGradient:SetRotation(90, 1)

	mainGradient:SetOffsetSpeed(speed, 1)
	mainGradient:SetRotation(90, 1)

	task.delay(0.1, function()
		strokeGradient:SetOffsetSpeed(speed, 1)
	end)

	return {
		Effects = { mainGradient, strokeGradient, mainStroke },
	}
end
