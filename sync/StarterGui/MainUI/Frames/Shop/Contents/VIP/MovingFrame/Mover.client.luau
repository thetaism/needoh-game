local TS = game:GetService("TweenService")
local frame = script.Parent

local sensivity = 0.1
local speed = 2 --   higher = slower

local tInfo = TweenInfo.new(speed, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local startPos = frame.Position

frame.Position = UDim2.new(frame.Position.X.Scale, 0, frame.Position.Y.Scale-sensivity)
TS:Create(frame, tInfo, {Position = UDim2.new(startPos.X.Scale, 0, startPos.Y.Scale+sensivity)}):Play()