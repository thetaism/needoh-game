local TutorialIndex = {
	[1] = {
		Action = "OpenBoxShop",
		Message = "Welcome to Spin a NeeDoh! Open the Box Shop menu.",
		TargetLocation = "ShopButton",
	},
	[2] = {
		Action = "BuyBox",
		Message = "Buy a Common Box.",
		TargetLocation = "CommonBoxBuyButton",
	},
	[3] = {
		Action = "CloseBoxShop",
		Message = "Close the Box Shop.",
		TargetLocation = "BoxesCloseButton",
	},
	[4] = {
		Action = "OpenBox",
		Message = "Unbox your first Box to get a NeeDoh.",
		TargetLocation = "BoxButton",
	},
	[5] = {
		Action = "EquipNeeDoh",
		Message = "Equip the NeeDoh.",
		TargetLocation = "Hotbar1",
	},
	[6] = {
		Action = "PlaceNeeDoh",
		Message = "Place your NeeDoh down onto the first slot by clicking the prompt.",
		TargetLocation = "Slot1",
	},
	[7] = {
		Action = "EarnCash",
		Message = "Earn 100 Cash. With that, you can afford another Box!",
		TargetLocation = "Slot1EarningPart",
	},
}

return TutorialIndex
