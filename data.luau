--!nonstrict
-- data
local data = {}

data.actives = {
	farm = false,
}

data.list = {
	Farm = {
		{ key = "season", name = "SEASON Pass" },
	},
	Christmas = {
		{ key = "presents", name = "Santa's Gifts" },
	},
}

data.menu = {
	{ name = "Farm", image = 4795248962 },
	{ name = "Christmas", image = 110292176126343 },
}

data.client_menu = {
	standart_position = UDim2.new(0.5, 0, 0.5, 0),
	position = nil,
	
	name = "Universe Pets",
	image = 92101873773472,
	check_image = 17652426411,
}

return data
