local Types = require(script.Parent.Types)

local BoxIndex: { [string]: Types.Box } = {
	["Box"] = {
		DisplayName = "Common Box",
		Cost = 100,
		RobuxCost = 2,
		MaxStock = 2000,
		BuyLimit = 300,
		RebirthReq = 0,
		PityThreshold = 8,
		PortraitId = "rbxassetid://83054627849170",
		ProductId = 3604026865,
		Drops = {
			{ Id = "ButterMuff", BaseWeight = 55, Rarity = "Common", LuckScale = 0 },
			{ Id = "Slime", BaseWeight = 35, Rarity = "Common", LuckScale = 0.2 },
			{ Id = "Jelly", BaseWeight = 7.5, Rarity = "Common", LuckScale = 0.5 },
			{ Id = "Vanilla", BaseWeight = 2, Rarity = "Uncommon", LuckScale = 0.8 },
			{ Id = "Cake", BaseWeight = 0.5, Rarity = "Rare", LuckScale = 1.2 },
		},
	},

	["WatermelonBox"] = {
		DisplayName = "Watermelon Box",
		PortraitId = "rbxassetid://102041859626761",
		ProductId = 3604026925,
		Cost = 7500,
		RobuxCost = 9,
		MaxStock = 1000,
		BuyLimit = 300,
		RebirthReq = 0,
		PityThreshold = 15,
		Drops = {
			{ Id = "LimePop", BaseWeight = 55, Rarity = "Common", LuckScale = 0.4 },
			{ Id = "LimeCandy", BaseWeight = 35, Rarity = "Common", LuckScale = 0.6 },
			{ Id = "SugarBite", BaseWeight = 7.5, Rarity = "Uncommon", LuckScale = 1.0 },
			{ Id = "Strawberry", BaseWeight = 2, Rarity = "Uncommon", LuckScale = 1.2 },
			{ Id = "SugarPuff", BaseWeight = 0.5, Rarity = "Rare", LuckScale = 1.5 },
		},
	},

	["SakuraBox"] = {
		DisplayName = "Sakura Box",
		PortraitId = "rbxassetid://87568477138535",
		ProductId = 3604026990,
		Cost = 60000,
		RobuxCost = 29,
		MaxStock = 1000,
		RebirthReq = 3,
		PityThreshold = 20,
		Drops = {
			{ Id = "Cherry", BaseWeight = 55, Rarity = "Common", LuckScale = 0.5 },
			{ Id = "MushyPop", BaseWeight = 35, Rarity = "Common", LuckScale = 0.7 },
			{ Id = "PeachyPop", BaseWeight = 7.5, Rarity = "Uncommon", LuckScale = 1.2 },
			{ Id = "BubbleTwist", BaseWeight = 2, Rarity = "Rare", LuckScale = 1.5 },
			{ Id = "CherryCrunch", BaseWeight = 0.5, Rarity = "Epic", LuckScale = 2.0 },
		},
	},

	["SunshineBox"] = {
		DisplayName = "Sunshine Box",
		PortraitId = "rbxassetid://96856352729315",
		ProductId = 3604027057,
		Cost = 800000,
		RobuxCost = 59,
		MaxStock = 1000,
		RebirthReq = 7,
		PityThreshold = 15,
		Drops = {
			{ Id = "Aqua", BaseWeight = 55, Rarity = "Common", LuckScale = 0.5 },
			{ Id = "CheezyPop", BaseWeight = 35, Rarity = "Common", LuckScale = 0.8 },
			{ Id = "ShrimpPop", BaseWeight = 7.5, Rarity = "Uncommon", LuckScale = 1.3 },
			{ Id = "SunnyPuff", BaseWeight = 2, Rarity = "Rare", LuckScale = 1.8 },
			{ Id = "AquaCrunch", BaseWeight = 0.5, Rarity = "Epic", LuckScale = 2.5 },
		},
	},

	["RainbowBox"] = {
		DisplayName = "Rainbow Box",
		PortraitId = "rbxassetid://129972656210997",
		ProductId = 3604027093,
		Cost = 12000000,
		RobuxCost = 99,
		MaxStock = 500,
		RebirthReq = 10,
		PityThreshold = 15,
		Drops = {
			{ Id = "Candy", BaseWeight = 55, Rarity = "Common", LuckScale = 0.5 },
			{ Id = "SprinkleBite", BaseWeight = 35, Rarity = "Uncommon", LuckScale = 1.0 },
			{ Id = "HoneySwirl", BaseWeight = 7.5, Rarity = "Uncommon", LuckScale = 1.4 },
			{ Id = "CoffeePuff", BaseWeight = 2, Rarity = "Rare", LuckScale = 2.0 },
			{ Id = "ChocoBerry", BaseWeight = 0.5, Rarity = "Legendary", LuckScale = 3.5 },
		},
	},

	["MatchaBox"] = {
		DisplayName = "Matcha Box",
		PortraitId = "rbxassetid://103496922927056",
		ProductId = 3604027175,
		Cost = 45000000,
		RobuxCost = 149,
		MaxStock = 500,
		RebirthReq = 13,
		PityThreshold = 15,
		Drops = {
			{ Id = "MatchaPuff", BaseWeight = 55, Rarity = "Common", LuckScale = 0.8 },
			{ Id = "Marsh", BaseWeight = 35, Rarity = "Uncommon", LuckScale = 1.2 },
			{ Id = "CheddarPuff", BaseWeight = 7.5, Rarity = "Rare", LuckScale = 1.8 },
			{ Id = "MintyGlow", BaseWeight = 2, Rarity = "Rare", LuckScale = 2.2 },
			{ Id = "CookieSwirl", BaseWeight = 0.5, Rarity = "Epic", LuckScale = 3.0 },
		},
	},

	["InfernoBox"] = {
		DisplayName = "Inferno Box",
		PortraitId = "rbxassetid://75935158337187",
		ProductId = 3604027255,
		Cost = 750000000,
		RobuxCost = 299,
		MaxStock = 500,
		RebirthReq = 20,
		PityThreshold = 15,
		Drops = {
			{ Id = "SpicyRush", BaseWeight = 55, Rarity = "Rare", LuckScale = 1.2 },
			{ Id = "SpicyShrimpPop", BaseWeight = 35, Rarity = "Rare", LuckScale = 1.5 },
			{ Id = "LavaBite", BaseWeight = 7.5, Rarity = "Epic", LuckScale = 2.2 },
			{ Id = "ChilliCrunch", BaseWeight = 2, Rarity = "Epic", LuckScale = 2.8 },
			{ Id = "Lava", BaseWeight = 0.5, Rarity = "Legendary", LuckScale = 4.0 },
		},
	},

	["DiamondBox"] = {
		DisplayName = "Diamond Box",
		PortraitId = "rbxassetid://83660938336358",
		ProductId = 3604027343,
		Cost = 2000000000,
		RobuxCost = 449,
		MaxStock = 250,
		RebirthReq = 35,
		PityThreshold = 15,
		Drops = {
			{ Id = "FrostyCloud", BaseWeight = 60, Rarity = "Epic", LuckScale = 1.5 },
			{ Id = "CookiesAndCream", BaseWeight = 30, Rarity = "Legendary", LuckScale = 2.2 },
			{ Id = "MintMallow", BaseWeight = 8.5, Rarity = "Legendary", LuckScale = 3.0 },
			{ Id = "RainbowBerry", BaseWeight = 1.25, Rarity = "Mythic", LuckScale = 4.5 },
			{ Id = "BerryTwirl", BaseWeight = 0.25, Rarity = "Mythic", LuckScale = 6.0 },
		},
	},

	-- SPECIAL BOXES

	["SixSevenBox"] = {
		DisplayName = "Six Seven Box",
		PortraitId = "rbxassetid://104480468859935",
		MaxStock = math.huge,
		RebirthReq = 0,
		PityThreshold = 25,
		Drops = {
			{ Id = "Potato", BaseWeight = 62, Rarity = "Common", LuckScale = 0.5 },
			{ Id = "TungSahur", BaseWeight = 35, Rarity = "Common", LuckScale = 0.8 },
			{ Id = "TralaleroTralala", BaseWeight = 2.5, Rarity = "Rare", LuckScale = 2.0 },
			{ Id = "SixSeven", BaseWeight = 0.5, Rarity = "Legendary", LuckScale = 4.0 },
		},
	},
	["YinYangBox"] = {
		DisplayName = "Yin Yang Box",
		PortraitId = "rbxassetid://125321802615367",
		ProductId = 3604027220,
		MaxStock = math.huge,
		RebirthReq = 0,
		PityThreshold = 25,
		Drops = {
			{ Id = "MushyPop", BaseWeight = 55, Rarity = "Uncommon", LuckScale = 1.0 },
			{ Id = "ShrimpPop", BaseWeight = 35, Rarity = "Uncommon", LuckScale = 1.3 },
			{ Id = "CoffeePuff", BaseWeight = 7.5, Rarity = "Rare", LuckScale = 1.8 },
			{ Id = "CookieSwirl", BaseWeight = 2, Rarity = "Epic", LuckScale = 2.5 },
			{ Id = "BerryTwirl", BaseWeight = 0.5, Rarity = "Legendary", LuckScale = 3.5 },
		},
	},
}

--[[
ODL YING YANG:
{ Id = "CocoaSplash", BaseWeight = 55, Rarity = "Uncommon", LuckScale = 1.0 },
{ Id = "ChocoMelt", BaseWeight = 35, Rarity = "Uncommon", LuckScale = 1.3 },
{ Id = "ToffeePop", BaseWeight = 7.5, Rarity = "Rare", LuckScale = 1.8 },
{ Id = "Frost", BaseWeight = 2, Rarity = "Epic", LuckScale = 2.5 },
{ Id = "Toxic", BaseWeight = 0.5, Rarity = "Legendary", LuckScale = 3.5 },
]]

return BoxIndex
