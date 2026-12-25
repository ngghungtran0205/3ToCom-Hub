-- 3TC Hub PS99 Kaitun Config
repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer

getgenv().TCHubPS99Kaitun = {
	-- Performance & UI
	["Blurry Screen"] = true,
	["BoostFps"] = true,
	["Disable3DRendering"] = false, -- true = maximum FPS / lowest GPU (black 3D viewport under overlay)
	["AntiAFK"] = true,
	["LockFps"] = {
		["Enabled"] = true,
		["Fps"] = 30,
	},

	-- Onboarding: Pick starter pet -> finish newbie quests -> join ChristmasRNG (or fallback to base world)
	["NewbieFlow"] = {
		["Enabled"] = true,
		["AutoPickStarterPet"] = true,
		["StarterPet"] = "Cat",
		["StarterEgg"] = "Cracked Egg",
		["StarterEggHatches"] = 3,
		["StarterZones"] = { "Colorful Forest" },
		["FallbackToBaseWorld"] = true,
	},

	-- Core Farming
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
		["AutoTeleportBestZone"] = true, -- auto-tele to highest unlocked zone to farm
		["ZoneList"] = {}, -- empty = auto-discover from "Zone" tag
	},

	-- Eggs & Upgrades (all currency-gated via "Currency" tag)
	["AutoEgg"] = {
		["Enabled"] = true,
		["EggName"] = "Hut Egg",
		["EggList"] = {}, -- e.g. { "Hut Egg", "Cracked Egg" }
		["OpenAllTagged"] = false,
		["OpenCount"] = 3,
		["FallbackLowerCount"] = true,
		["TeleportToEgg"] = false,
		["AutoClick"] = true, -- auto-click when opening eggs
		["MinMoney"] = 0,
	},
	["AutoEnchant"] = {
		["Enabled"] = true,
		["Machines"] = { "EnchantVendingMachine1" },
		["BuyAmount"] = 1,
		["MinMoney"] = 0,
	},

	-- Mobility, Obby & Free Rewards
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
		["Enabled"] = true, -- strictly free rewards only, never spends Robux
	},
	["AutoEquipBest"] = {
		["Enabled"] = true,
		["Interval"] = 5.0,
	},
	["AutoDailyQuest"] = {
		["Enabled"] = true,
	},
	["AutoRank"] = {
		["Enabled"] = true, -- Rank 1 -> Max Rank ("Ranks" tag)
		["TargetRank"] = nil, -- nil = Max Rank
	},
	["AutoRebirth"] = {
		["Enabled"] = true, -- Rebirth 1 -> Max Rebirth ("Rebirth" tag)
		["TargetRebirth"] = nil, -- nil = Max Rebirth
	},

	-- Christmas RNG Event
	["ChristmasRng"] = {
		["Enabled"] = true,
		["AutoFarmAllPets"] = true, -- farm all 26 Christmas RNG pets
		["KeepFarmingUntilEventEnd"] = true, -- keep farming even after all pets owned until event ends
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

loadstring(game:HttpGet("https://raw.githubusercontent.com/ngghungtran0205/3ToCom-Hub/main/3ToCom%20Hub/Kaitun/3TCHubPS99Kaitun.lua"))()
