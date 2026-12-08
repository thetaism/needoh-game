local TextEffects = require(script.Parent.Parent)

return function(uiInstance: GuiObject, speed: number, size: number)
	local mainStroke = TextEffects.Stroke.new(uiInstance, size)
	local strokeGradient = TextEffects.Gradient.new(mainStroke.Instance, TextEffects.Templates.Death.Color, 0)
	strokeGradient:SetOffsetSpeed(-speed - 0.001, 1)
	strokeGradient:SetRotation(-85, 1)
	return {
		Effects = { strokeGradient, mainStroke },
	}
end
