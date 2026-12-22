--!nonstrict
-- data
local data = {}

data.actives = {
	season = false,
	presents = false,
}

data.list = {
	Farm = {
		{ key = "season", name = "Claim Season Pass" },
	},
	Christmas = {
		{ key = "presents", name = "Santa's Gifts" },
	},
}

data.menu = {
	{ name = "Farm", image = 15332137726 },
	{ name = "Christmas", image = 4857706689 },
}

data.client_menu = {
	standart_position = UDim2.new(0.5, 0, 0.5, 0),
	position = nil,
	
	name = "Universe Pets",
	image = 92101873773472,
}

return data
