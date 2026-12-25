--!nocheck
-- 3TC Hub PS99 Kaitun Runner (Idiomatic Luau)
-- Reads getgenv().TCHubPS99Kaitun, enables Anti-AFK + FPS Lock + optional 3D render toggle,
-- loads 3TCHubOverlay.lua, applies all Kaitun settings, and orchestrates full AFK progression.

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local localPlayer = Players.LocalPlayer
while not localPlayer do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	localPlayer = Players.LocalPlayer
end

local OVERLAY_URL = "https://raw.githubusercontent.com/ngghungtran0205/3ToCom-Hub/main/3ToCom%20Hub/UI/3TCHubOverlay.lua"

local env = if typeof(getgenv) == "function" then getgenv() else nil
if env and typeof(env.TCHubKaitun) == "table" and typeof(env.TCHubKaitun.Destroy) == "function" then
	pcall(env.TCHubKaitun.Destroy)
end

local DEFAULTS = {
	["Blurry Screen"] = true,
	["BoostFps"] = true,
	["Disable3DRendering"] = false,
	["AntiAFK"] = true,
	["LockFps"] = {
		["Enabled"] = true,
		["Fps"] = 30,
	},
	["NewbieFlow"] = {
		["Enabled"] = true,
		["AutoPickStarterPet"] = true,
		["StarterPet"] = "Cat",
		["StarterEgg"] = "Cracked Egg",
		["StarterEggHatches"] = 3,
		["StarterZones"] = { "Colorful Forest" },
		["FallbackToBaseWorld"] = true,
	},
	["AutoBreak"] = {
		["Enabled"] = true,
		["MaxRange"] = 120,
		["MaxBreakablesPerCycle"] = 12,
		["AutoTeleportToFarm"] = true,
		["FarmCFrame"] = nil,
	},
	["AutoCollect"] = {
		["Enabled"] = true,
		["PullToPlayer"] = true,
		["TeleportToCollect"] = true,
		["TeleportDelay"] = 0.5,
		["ReturnToFarm"] = true,
	},
	["AutoZone"] = {
		["Enabled"] = true,
		["TeleportOnUnlock"] = true,
		["AutoTeleportBestZone"] = true,
		["ZoneList"] = {},
	},
	["AutoEgg"] = {
		["Enabled"] = true,
		["EggName"] = "Hut Egg",
		["EggList"] = {},
		["OpenAllTagged"] = false,
		["OpenCount"] = 3,
		["FallbackLowerCount"] = true,
		["TeleportToEgg"] = false,
		["AutoClick"] = true,
		["MinMoney"] = 0,
	},
	["AutoEnchant"] = {
		["Enabled"] = true,
		["Machines"] = { "EnchantVendingMachine1" },
		["BuyAmount"] = 1,
		["MinMoney"] = 0,
	},
	["AutoHoverboard"] = {
		["Enabled"] = true,
		["EquipOnMove"] = true,
		["UnequipWhenIdle"] = true,
	},
	["AutoObby"] = {
		["Enabled"] = false,
		["InstanceName"] = "SpawnObby",
		["ReturnToFarm"] = true,
	},
	["AutoFreeShop"] = {
		["Enabled"] = true,
	},
	["AutoEquipBest"] = {
		["Enabled"] = true,
		["Interval"] = 5.0,
	},
	["AutoDailyQuest"] = {
		["Enabled"] = true,
	},
	["AutoRank"] = {
		["Enabled"] = true,
		["TargetRank"] = nil,
	},
	["AutoRebirth"] = {
		["Enabled"] = true,
		["TargetRebirth"] = nil,
	},
	["ChristmasRng"] = {
		["Enabled"] = true,
		["AutoFarmAllPets"] = true,
		["KeepFarmingUntilEventEnd"] = true,
		["AutoZone"] = true,
		["AutoRoll"] = true,
		["AutoFactory"] = true,
		["DisableRollVisuals"] = true,
		["UpgradeIds"] = { 1, 2, 3, 4, 5, 6 },
		["MinCurrency"] = 0,
	},
	["EventPass"] = {
		["Enabled"] = true,
		["PassNames"] = { "Winter 2026" },
	},
}

local function mergeDefaults(userTbl, defTbl)
	local out = {}
	for k, v in defTbl do
		if type(v) == "table" then
			local subUser = if type(userTbl) == "table" and type(userTbl[k]) == "table" then userTbl[k] else nil
			-- Preserve array tables verbatim when user supplied one
			if subUser and #v > 0 and #subUser >= 0 then
				out[k] = subUser
			elseif subUser then
				out[k] = mergeDefaults(subUser, v)
			else
				out[k] = v
			end
		elseif type(userTbl) == "table" and userTbl[k] ~= nil then
			out[k] = userTbl[k]
		else
			out[k] = v
		end
	end
	return out
end

local userCfg = if env and type(env.TCHubPS99Kaitun) == "table" then env.TCHubPS99Kaitun else nil
local cfg = mergeDefaults(userCfg, DEFAULTS)

local kaitunConns = {}
local destroyed = false

-- Anti-AFK
if cfg["AntiAFK"] then
	table.insert(kaitunConns, localPlayer.Idled:Connect(function()
		if destroyed then
			return
		end
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end))
end

-- FPS Cap
if cfg["LockFps"] and cfg["LockFps"]["Enabled"] then
	local targetFps = tonumber(cfg["LockFps"]["Fps"]) or 30
	if typeof(setfpscap) == "function" then
		pcall(setfpscap, targetFps)
	end
end

-- Optional 3D Rendering disable for ultra-low GPU AFK
if cfg["Disable3DRendering"] then
	pcall(RunService.Set3dRenderingEnabled, RunService, false)
end

-- Load core 3TC Hub Overlay & Automation Engine
local okFetch, sourceOrErr = pcall(game.HttpGet, game, OVERLAY_URL)
if not okFetch or type(sourceOrErr) ~= "string" or #sourceOrErr == 0 then
	warn("[3TC Kaitun] Failed to fetch 3TCHubOverlay.lua:", tostring(sourceOrErr))
	return nil
end

local chunk, compileErr = loadstring(sourceOrErr)
if not chunk then
	warn("[3TC Kaitun] Failed to compile 3TCHubOverlay.lua:", tostring(compileErr))
	return nil
end

local okRun, Hub = pcall(chunk)
if not okRun or type(Hub) ~= "table" then
	warn("[3TC Kaitun] Failed to run 3TCHubOverlay.lua:", tostring(Hub))
	return nil
end

-- Map Kaitun config onto Hub.Config
local hc = Hub.Config
if hc then
	hc.Overlay.DefaultEnabled = cfg["Blurry Screen"] and true or false
	hc.Overlay.AutoBoostFPS = cfg["BoostFps"] and true or false

	hc.AutoBreak.AutoStart = cfg["AutoBreak"]["Enabled"] and true or false
	hc.AutoBreak.MaxRange = tonumber(cfg["AutoBreak"]["MaxRange"]) or hc.AutoBreak.MaxRange
	hc.AutoBreak.MaxBreakablesPerCycle = tonumber(cfg["AutoBreak"]["MaxBreakablesPerCycle"]) or hc.AutoBreak.MaxBreakablesPerCycle
	hc.AutoBreak.AutoTeleportToFarm = cfg["AutoBreak"]["AutoTeleportToFarm"] and true or false
	hc.AutoBreak.FarmCFrame = cfg["AutoBreak"]["FarmCFrame"]

	hc.AutoCollect.AutoStart = cfg["AutoCollect"]["Enabled"] and true or false
	hc.AutoCollect.PullToPlayer = cfg["AutoCollect"]["PullToPlayer"] and true or false
	hc.AutoCollect.TeleportToCollect = cfg["AutoCollect"]["TeleportToCollect"] and true or false
	hc.AutoCollect.TeleportDelay = tonumber(cfg["AutoCollect"]["TeleportDelay"]) or hc.AutoCollect.TeleportDelay
	hc.AutoCollect.ReturnToFarm = cfg["AutoCollect"]["ReturnToFarm"] and true or false

	hc.AutoZone.AutoStart = cfg["AutoZone"]["Enabled"] and true or false
	hc.AutoZone.TeleportOnUnlock = cfg["AutoZone"]["TeleportOnUnlock"] and true or false
	hc.AutoZone.AutoTeleportBestZone = cfg["AutoZone"]["AutoTeleportBestZone"] and true or false
	if type(cfg["AutoZone"]["ZoneList"]) == "table" then
		hc.AutoZone.ZoneList = cfg["AutoZone"]["ZoneList"]
	end

	hc.AutoEgg.AutoStart = cfg["AutoEgg"]["Enabled"] and true or false
	hc.AutoEgg.EggName = cfg["AutoEgg"]["EggName"]
	if type(cfg["AutoEgg"]["EggList"]) == "table" then
		hc.AutoEgg.EggList = cfg["AutoEgg"]["EggList"]
	end
	hc.AutoEgg.OpenAllTagged = cfg["AutoEgg"]["OpenAllTagged"] and true or false
	hc.AutoEgg.OpenCount = tonumber(cfg["AutoEgg"]["OpenCount"]) or hc.AutoEgg.OpenCount
	hc.AutoEgg.FallbackLowerCount = cfg["AutoEgg"]["FallbackLowerCount"] and true or false
	hc.AutoEgg.TeleportToEgg = cfg["AutoEgg"]["TeleportToEgg"] and true or false
	hc.AutoEgg.AutoClick = cfg["AutoEgg"]["AutoClick"] and true or false
	hc.AutoEgg.MinMoney = tonumber(cfg["AutoEgg"]["MinMoney"]) or 0

	hc.AutoEnchant.AutoStart = cfg["AutoEnchant"]["Enabled"] and true or false
	if type(cfg["AutoEnchant"]["Machines"]) == "table" then
		hc.AutoEnchant.Machines = cfg["AutoEnchant"]["Machines"]
	end
	hc.AutoEnchant.BuyAmount = tonumber(cfg["AutoEnchant"]["BuyAmount"]) or hc.AutoEnchant.BuyAmount
	hc.AutoEnchant.MinMoney = tonumber(cfg["AutoEnchant"]["MinMoney"]) or 0

	hc.AutoHoverboard.AutoStart = cfg["AutoHoverboard"]["Enabled"] and true or false
	hc.AutoHoverboard.EquipOnMove = cfg["AutoHoverboard"]["EquipOnMove"] and true or false
	hc.AutoHoverboard.UnequipWhenIdle = cfg["AutoHoverboard"]["UnequipWhenIdle"] and true or false

	hc.AutoObby.AutoStart = cfg["AutoObby"]["Enabled"] and true or false
	hc.AutoObby.DefaultInstance = cfg["AutoObby"]["InstanceName"] or hc.AutoObby.DefaultInstance
	hc.AutoObby.ReturnToFarm = cfg["AutoObby"]["ReturnToFarm"] and true or false

	hc.AutoFreeShop.AutoStart = cfg["AutoFreeShop"]["Enabled"] and true or false

	hc.AutoEquipBest.AutoStart = cfg["AutoEquipBest"]["Enabled"] and true or false
	hc.AutoEquipBest.Interval = tonumber(cfg["AutoEquipBest"]["Interval"]) or hc.AutoEquipBest.Interval

	hc.AutoDailyQuest.AutoStart = cfg["AutoDailyQuest"]["Enabled"] and true or false

	hc.AutoRank.AutoStart = cfg["AutoRank"]["Enabled"] and true or false
	hc.AutoRank.TargetRank = cfg["AutoRank"]["TargetRank"]

	hc.AutoRebirth.AutoStart = cfg["AutoRebirth"]["Enabled"] and true or false
	hc.AutoRebirth.TargetRebirth = cfg["AutoRebirth"]["TargetRebirth"]

	hc.ChristmasRng.AutoStart = cfg["ChristmasRng"]["Enabled"] and true or false
	hc.ChristmasRng.AutoFarmAllPets = cfg["ChristmasRng"]["AutoFarmAllPets"] and true or false
	hc.ChristmasRng.KeepFarmingUntilEventEnd = cfg["ChristmasRng"]["KeepFarmingUntilEventEnd"] and true or false
	hc.ChristmasRng.AutoZone = cfg["ChristmasRng"]["AutoZone"] and true or false
	hc.ChristmasRng.AutoRoll = cfg["ChristmasRng"]["AutoRoll"] and true or false
	hc.ChristmasRng.AutoFactory = cfg["ChristmasRng"]["AutoFactory"] and true or false
	hc.ChristmasRng.DisableRollVisuals = cfg["ChristmasRng"]["DisableRollVisuals"] and true or false
	if type(cfg["ChristmasRng"]["UpgradeIds"]) == "table" then
		hc.ChristmasRng.UpgradeIds = cfg["ChristmasRng"]["UpgradeIds"]
	end
	hc.ChristmasRng.MinCurrency = tonumber(cfg["ChristmasRng"]["MinCurrency"]) or 0

	hc.EventPass.AutoStart = cfg["EventPass"]["Enabled"] and true or false
	if type(cfg["EventPass"]["PassNames"]) == "table" then
		hc.EventPass.PassNames = cfg["EventPass"]["PassNames"]
	end

	hc.NewbieFlow.AutoStart = cfg["NewbieFlow"]["Enabled"] and true or false
	hc.NewbieFlow.AutoPickStarterPet = cfg["NewbieFlow"]["AutoPickStarterPet"] and true or false
	hc.NewbieFlow.StarterPet = cfg["NewbieFlow"]["StarterPet"] or hc.NewbieFlow.StarterPet
	hc.NewbieFlow.StarterEgg = cfg["NewbieFlow"]["StarterEgg"] or hc.NewbieFlow.StarterEgg
	hc.NewbieFlow.StarterEggHatches = tonumber(cfg["NewbieFlow"]["StarterEggHatches"]) or hc.NewbieFlow.StarterEggHatches
	if type(cfg["NewbieFlow"]["StarterZones"]) == "table" then
		hc.NewbieFlow.StarterZones = cfg["NewbieFlow"]["StarterZones"]
	end
	hc.NewbieFlow.FallbackToBaseWorld = cfg["NewbieFlow"]["FallbackToBaseWorld"] and true or false
end

-- Apply UI & worker states cleanly according to Kaitun config
Hub.SetEnabled(cfg["Blurry Screen"] and true or false)
if cfg["BoostFps"] then
	Hub.BoostFPS()
end

if cfg["NewbieFlow"]["Enabled"] then
	Hub.StopNewPlayerFlow()
	Hub.NewPlayerFlow()
else
	Hub.StopNewPlayerFlow()
	Hub.SetAutoBreak(cfg["AutoBreak"]["Enabled"] and true or false)
	Hub.SetAutoCollect(cfg["AutoCollect"]["Enabled"] and true or false)
	Hub.SetAutoZone(cfg["AutoZone"]["Enabled"] and true or false)
	Hub.SetAutoEgg(cfg["AutoEgg"]["Enabled"] and true or false)
	Hub.SetAutoEnchant(cfg["AutoEnchant"]["Enabled"] and true or false)
	Hub.SetAutoHoverboard(cfg["AutoHoverboard"]["Enabled"] and true or false)
	Hub.SetAutoObby(cfg["AutoObby"]["Enabled"] and true or false)
	Hub.SetAutoFreeShop(cfg["AutoFreeShop"]["Enabled"] and true or false)
	Hub.SetAutoEquipBest(cfg["AutoEquipBest"]["Enabled"] and true or false)
	Hub.SetAutoDailyQuest(cfg["AutoDailyQuest"]["Enabled"] and true or false)
	Hub.SetAutoRank(cfg["AutoRank"]["Enabled"] and true or false)
	Hub.SetAutoRebirth(cfg["AutoRebirth"]["Enabled"] and true or false)
	Hub.SetAutoChristmasRng(cfg["ChristmasRng"]["Enabled"] and true or false)
	Hub.SetAutoChristmasFarm(cfg["ChristmasRng"]["AutoFarmAllPets"] and true or false)
	Hub.SetAutoChristmasZone(cfg["ChristmasRng"]["AutoZone"] and true or false)
	Hub.SetAutoChristmasRoll(cfg["ChristmasRng"]["AutoRoll"] and true or false)
	Hub.SetAutoPeppermintFactory(cfg["ChristmasRng"]["AutoFactory"] and true or false)
	Hub.SetAutoEventPass(cfg["EventPass"]["Enabled"] and true or false)
end

local function destroyKaitun()
	if destroyed then
		return
	end
	destroyed = true
	for _, conn in kaitunConns do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(kaitunConns)
	if cfg["Disable3DRendering"] then
		pcall(RunService.Set3dRenderingEnabled, RunService, true)
	end
	if Hub and typeof(Hub.Destroy) == "function" then
		pcall(Hub.Destroy)
	end
	if env and env.TCHubKaitun then
		env.TCHubKaitun = nil
	end
end

local kaitunApi = {
	Config = cfg,
	Hub = Hub,
	Destroy = destroyKaitun,
}

if env then
	env.TCHubKaitun = kaitunApi
end

print("[3TC Kaitun] PS99 Kaitun loaded successfully.")
return kaitunApi
