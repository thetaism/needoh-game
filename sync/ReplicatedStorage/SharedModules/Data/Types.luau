local Types = {}

export type NeeDoh = {
	DisplayName: string,
	ModelName: string,
	PortraitId: string,
	Rarity: "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic",
	RNGWeight: number,
	CashPerTick: number,
	CurrentOwnerId: number?,
}

export type Box = {
	DisplayName: string,
	PortraitId: string,
	Cost: number?,
	GemCost: number?,
	MaxStock: number,
	PityThreshold: number,
	IsPaid: boolean?,
	ProductId: number?,
	RebirthReq: number,
	RobuxCost: number?,
	BuyLimit: number?,
	Drops: {
		{
			Id: string,
			BaseWeight: number,
			Rarity: "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic",
			LuckScale: number,
		}
	},
}

export type PlayerData = {
	Inventory: { string? },
	Cash: number,
	Boxes: {
		[string]: number,
	},
	Plot: { string? },
}

return Types
