local Constants = require(script.Parent.Constants)
local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

local Functions = {}

function Functions.GetRandomKeyValue(dict)
	local keys = {}
	for key in pairs(dict) do
		table.insert(keys, key)
	end
	if #keys == 0 then
		return nil, nil
	end

	local rng = Random.new()
	local randomNum = rng:NextInteger(1, #keys)
	local chosenKey = keys[randomNum]
	return chosenKey, dict[chosenKey]
end

function Functions.FormatCash(number: number): string
	if not number or number < 1000 then
		return tostring(math.floor(number or 0))
	end

	local suffixIndex = math.floor(math.log10(number) / 3)

	if suffixIndex > #SUFFIXES - 1 then
		suffixIndex = #SUFFIXES - 1
	end

	local reducedNumber = number / (10 ^ (suffixIndex * 3))
	return string.format("%.2f%s", reducedNumber, SUFFIXES[suffixIndex + 1])
end

function Functions.FormatTime(seconds)
	local m = math.floor(seconds / 60)
	local s = seconds % 60
	return string.format("%02d:%02d", m, s)
end

function Functions.FormatTimeAsDuration(currentSeconds: number): string
	local function getHMS(totalSeconds): (number, number, number)
		local hours = math.floor(totalSeconds / 3600)
		local minutes = math.floor((totalSeconds % 3600) / 60)
		local seconds = totalSeconds % 60
		return hours, minutes, seconds
	end

	local curH: number, curM: number, curS: number = getHMS(currentSeconds)

	if curH > 0 then
		if curM > 0 then
			if curS > 0 then
				return string.format("%dh %dm %ds", curH, curM, curS)
			else
				return string.format("%dh %dm", curH, curM)
			end
		else
			return string.format("%dh", curH)
		end
	else
		if curM > 0 then
			return string.format("%dm %ds", curM, curS)
		else
			return string.format("%ds", curS)
		end
	end
end

function Functions.FormatTimeWithDay(currentSeconds: number): string
	local days = math.floor(currentSeconds / 86400)
	local hours = math.floor((currentSeconds % 86400) / 3600)
	local minutes = math.floor((currentSeconds % 3600) / 60)
	local seconds = currentSeconds % 60

	local parts = {}

	if days > 0 then
		table.insert(parts, string.format("%dd", days))
	end
	if hours > 0 then
		table.insert(parts, string.format("%dh", hours))
	end
	if minutes > 0 then
		table.insert(parts, string.format("%dm", minutes))
	end

	if seconds > 0 or currentSeconds <= 0 then
		table.insert(parts, string.format("%ds", seconds))
	end

	return table.concat(parts, " ")
end

function Functions.GetRebirthCost(currentRebirths: number): number
	return Constants.BASE_REBIRTH_COST * (Constants.REBIRTH_COST_MULTIPLIER ^ currentRebirths)
end

return Functions
