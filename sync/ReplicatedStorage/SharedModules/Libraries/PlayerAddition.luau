local PlayerAddition = {}

function PlayerAddition:BindPlayer(playerFunction): ()
	for _, player in game:GetService("Players"):GetPlayers() do
		task.defer(playerFunction, player)
	end
	game:GetService("Players").PlayerAdded:Connect(playerFunction)
end

function PlayerAddition:BindPlayerRemoving(playerFunction): ()
	game:GetService("Players").PlayerRemoving:Connect(playerFunction)
end

function PlayerAddition:BindCharacter(characterFunction): ()
	PlayerAddition:BindPlayer(function(player)
		if player.Character then
			task.defer(characterFunction, player.Character, player)
		end
		player.CharacterAdded:Connect(function(character)
			characterFunction(character, player)
		end)
	end)
end

function PlayerAddition:BindCharacterRemoving(characterFunction): ()
	for _, player in game:GetService("Players"):GetPlayers() do
		player.CharacterRemoving:Connect(characterFunction)
	end
end

return PlayerAddition
