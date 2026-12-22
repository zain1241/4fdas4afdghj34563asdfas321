--!nonstrict
-- client loader
local HttpService = game:GetService("HttpService")

local CONFIG_FILE = "Nectar_config.json"
local AUTOSAVE_INTERVAL = 10 -- seconds

-- keys in `actives` that are never saved or loaded
local EXCLUDED_KEYS = {
	script_name = true,
	position_script = true,
}

local env = (getgenv and getgenv()) or _G

-- write each module name here once
local MODULE_NAMES = { "data", "menu", "features" }

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local function loadModules()
	-- use preloaded modules only if all of them are present
	local loaded = rawget(env, "__modules_ui")
	local result = {}

	if loaded then
		for _, name in ipairs(MODULE_NAMES) do
			result[name] = loaded[name]
			if not result[name] then
				loaded = nil
				break
			end
		end
	end

	if not loaded then
		for _, name in ipairs(MODULE_NAMES) do
			result[name] = require(script:WaitForChild(name))
		end
	end

	return result
end

local modules = loadModules()
local data, menu, features = modules.data, modules.menu, modules.features

-- every module from MODULE_NAMES must be a table
for _, name in ipairs(MODULE_NAMES) do
	assert(type(modules[name]) == "table", "client: " .. name .. " not loaded")
end

-- data and menu are required
assert(data and type(data.list) == "table", "client: data.list not loaded")
assert(menu and type(menu.client_menu) == "function", "client: menu.client_menu not loaded")
assert(features and type(features.set) == "function", "client: features.set not loaded")

local actives = data.actives

local function copySettings(source, target)
	for key, value in pairs(source) do
		if not EXCLUDED_KEYS[key] then
			target[key] = value
		end
	end
end

local function saveConfig()
	if not writefile then
		return
	end
	
	local settings = {}
	copySettings(actives, settings)
	
	local ok, encoded = pcall(HttpService.JSONEncode, HttpService, { actives = settings })
	if ok then
		pcall(writefile, CONFIG_FILE, encoded)
	end
end

local function loadConfig()
	if not (isfile and readfile) or not isfile(CONFIG_FILE) then
		return
	end
	
	local readOk, content = pcall(readfile, CONFIG_FILE)
	if not readOk or not content or content == "" then
		return
	end
	
	local decodeOk, decoded = pcall(HttpService.JSONDecode, HttpService, content)
	if decodeOk and type(decoded) == "table" and type(decoded.actives) == "table" then
		copySettings(decoded.actives, actives)
	end
end

local function startAutosave()
	if not writefile then
		return
	end
	
	task.spawn(function()
		while task.wait(AUTOSAVE_INTERVAL) do
			saveConfig()
		end
	end)
end

loadConfig()
env.__NECTAR_SAVE = saveConfig

features.init(actives)

local ok, err = xpcall(menu.client_menu, debug.traceback, features)
if not ok then
	warn("client: failed to create menu:\n" .. tostring(err))
end

-- each name must match both actives.<name>
local FEATURES = {
	"season",
	"presents",
}

--if farming then
--	for _, name in ipairs(FEATURES) do
--		if actives[name] == true then
--			if type(farming[name]) == "function" then
--				task.spawn(farming[name])
--			else
--				warn("client: farming." .. name .. " not found")
--			end
--		end
--	end
--end

startAutosave()

modules.save = saveConfig

return modules
