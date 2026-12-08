--[[                                       
████████╗██╗  ██╗███████╗████████╗ █████╗       ██╗██████╗ 
╚══██╔══╝██║  ██║██╔════╝╚══██╔══╝██╔══██╗     ██╔╝╚════██╗
   ██║   ███████║█████╗     ██║   ███████║    ██╔╝  █████╔╝
   ██║   ██╔══██║██╔══╝     ██║   ██╔══██║    ╚██╗  ╚═══██╗
   ██║   ██║  ██║███████╗   ██║   ██║  ██║     ╚██╗██████╔╝
   ╚═╝   ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝  ╚═╝      ╚═╝╚═════╝ 
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local DEFAULT_SIZE: UDim2 = UDim2.fromOffset(30, 30)
local DEFAULT_TRANSPARENCY: number = 0.3

local localPlayer: Player = Players.LocalPlayer
local playerGui: PlayerGui = localPlayer:WaitForChild("PlayerGui", math.huge) :: PlayerGui

local rootGui: ScreenGui = playerGui:WaitForChild("ClickIndicatorUI", math.huge) :: ScreenGui
local frame: Frame = rootGui:WaitForChild("Frame") :: Frame

local ClickIndicator = {}

function ClickIndicator.Init(): ()
	UserInputService.InputBegan:Connect(function(a0: InputObject, _: boolean)
		if a0.UserInputType == Enum.UserInputType.MouseButton1 or a0.UserInputType == Enum.UserInputType.Touch then
			frame.Visible = true
			frame.Size = DEFAULT_SIZE
			frame.BackgroundTransparency = DEFAULT_TRANSPARENCY
			frame.Position = UDim2.fromOffset(
				localPlayer:GetMouse().X + GuiService:GetGuiInset().X,
				localPlayer:GetMouse().Y + GuiService:GetGuiInset().Y
			)

			local tween: Tween = TweenService:Create(frame, TweenInfo.new(0.3), {
				Size = UDim2.fromOffset(80, 80),
				BackgroundTransparency = 1,
			})

			tween:Play()
		end
	end)
end

return ClickIndicator
