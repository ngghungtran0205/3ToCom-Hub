--!nocheck
-- 3TC Hub Overlay & Automation Suite (Idiomatic Luau)
-- UI: Blurry screen overlay, "3TC Hub", live HH:MM:SS timelapse, live FPS, ON/OFF toggle, FPS booster.
-- Automation: Auto-Break, Auto-Collect (0.5s TP), Auto-Egg (Multi), Auto-Zone, Auto-Hoverboard,
--             Auto-Obby ("InstanceChests"), Auto-Enchant, Free Exclusive Shop, ChristmasRNG (Upgrades + QW_Tick Roll),
--             and New Player Onboarding -> ChristmasRNG Grind.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

-- ============================================================================
-- CONFIGURATION
-- ============================================================================
local Config = {
	Overlay = {
		GuiName = "3TCHubOverlay",
		BlurName = "3TCHubBlur",
		TitleText = "3TC Hub",
		DefaultEnabled = true,
		AutoBoostFPS = true,
		BlurSize = 24,
		OverlayTransparency = 0.42,
		TweenDuration = 0.22,
		FpsSampleInterval = 0.5,
		DisplayOrder = 999999,
	},
	Movement = {
		SmoothMove = true, -- slowly glide (tween-tele) to farm / crafting instead of instant snap
		MoveSpeed = 65, -- studs per second (lower = slower glide)
		MaxMoveDuration = 4.0,
		MinMoveDuration = 0.25,
	},
	Currency = {
		Tags = { "Currency" },
		ValueAttrs = { "Amount", "Value", "Coins", "Money", "Balance", "Currency" },
		Names = { "Coins", "Money", "Cash", "Currency" },
		Suffixes = { k = 1e3, m = 1e6, b = 1e9, t = 1e12, qa = 1e15, qi = 1e18, sx = 1e21, sp = 1e24 },
	},
	AutoBreak = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.RightShift,
		Interval = 0.2,
		JoinPetsEveryN = 5,
		MaxBreakablesPerCycle = 12,
		MaxPetsPerMap = 25,
		MaxRange = 120, -- studs (0 = unlimited)
		AutoTeleportToFarm = true,
		FarmCFrame = nil, -- optional fixed CFrame or Vector3
		FarmTeleportOffset = Vector3.new(0, 4, 0),
		FarmTeleportCooldown = 2.0,
		RescanInterval = 4.0,
		ScanYieldEvery = 350,
		IdAttrs = { "Id", "ID", "id", "BreakableId", "BreakableID", "PetId", "PetID" },
		BreakableTags = { "Breakable", "Breakables" },
		PetTags = { "Pet", "Pets" },
		BreakableSearch = { workspace },
		PetSearch = { workspace, Players.LocalPlayer },
		ManualBreakableIds = {},
		ManualPetIds = {},
		Debug = false,
	},
	AutoCollect = {
		AutoStart = true,
		Interval = 0.25,
		MaxRange = 160,
		MaxPerCycle = 40,
		PullToPlayer = true,
		TeleportToCollect = true,
		TeleportDelay = 0.5,
		TeleportOffset = Vector3.new(0, 3, 0),
		ReturnToFarm = true,
		ReturnDistance = 14,
		Folders = { "Orbs", "Lootbags" },
		Tags = {},
		-- Unverified remote names: keep nil until confirmed via RemoteSpy
		OrbRemoteName = nil,
		LootbagRemoteName = nil,
	},
	AutoEgg = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.RightControl,
		EggName = "Hut Egg", -- nil/"" = nearest tagged "Eggs" instance
		EggList = {}, -- optional multi-egg list, e.g. { "Hut Egg", "Cracked Egg" }
		OpenAllTagged = false,
		OpenCount = 3,
		FallbackLowerCount = true,
		Interval = 0.6,
		MultiEggDelay = 0.25,
		Tags = { "Eggs" },
		NameAttrs = { "Egg", "EggName", "Name", "Id", "ID" },
		CostAttrs = { "Cost", "Price", "EggCost", "Coins" },
		MinMoney = 0,
		TeleportToEgg = false,
		TeleportOffset = Vector3.new(0, 3, 5),
		MaxOpenDistance = 20,
		AutoClick = true, -- auto-click while hatching eggs to speed up/skip hatch animation
		AutoClickCount = 4,
		AutoClickInterval = 0.08,
		Debug = false,
	},
	AutoZone = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.RightAlt,
		Interval = 1.5,
		Tags = { "Zone" },
		NameAttrs = { "Zone", "ZoneName", "Name", "Id", "ID" },
		OrderAttrs = { "ZoneNumber", "Order", "Index", "Number" },
		CostAttrs = { "Cost", "Price", "ZoneCost", "RequiredCoins", "Coins" },
		UnlockedAttrs = { "Unlocked", "Owned", "Purchased" },
		ZoneList = {}, -- optional ordered list, e.g. { "Colorful Forest" }
		SkipUnlocked = true,
		TeleportOnUnlock = true,
		AutoTeleportBestZone = true, -- auto-teleport to highest unlocked zone to farm
		BestZoneMaxDistance = 85, -- re-teleport if player drifts farther than this from best zone
		TeleportOffset = Vector3.new(0, 5, 0),
		Debug = false,
	},
	AutoHoverboard = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.RightBracket,
		CheckInterval = 0.35,
		Tags = { "Hoverboards" },
		NameAttrs = { "Hoverboard", "Board", "Name", "Id", "ID" },
		UnequipRemoteName = "Hoverboard_RequestUnequip", -- verified
		EquipRemoteName = "Hoverboard_RequestEquip", -- verify via RemoteSpy if different
		EquipArgs = {},
		EquipOnMove = true,
		UnequipWhenIdle = true,
		IdleUnequipDelay = 2.0,
		Cooldown = 0.5,
		Debug = false,
	},
	AutoObby = {
		AutoStart = false,
		ToggleKey = Enum.KeyCode.LeftBracket,
		Interval = 2.0,
		DefaultInstance = "SpawnObby",
		ChestTags = { "InstanceChests" },
		ChestIdAttrs = { "ChestId", "Id", "ID", "Name" },
		InstanceAttrs = { "Instance", "InstanceName", "Obby", "Zone" },
		ClaimRemoteName = "InstanceChests_Claim", -- verified
		JoinRemoteName = nil, -- unverified; uses physical portal touch when nil
		AutoJoin = true,
		TeleportToChest = true,
		TeleportOffset = Vector3.new(0, 4, 0),
		StageDelay = 0.35,
		ReclaimCooldown = 60,
		ReturnToFarm = true,
		Debug = false,
	},
	AutoEnchant = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.BackSlash,
		Interval = 2.0,
		FirstFundsRemoteName = "Vending: Request First Funds", -- verified
		PurchaseRemoteName = "VendingMachines_Purchase", -- verified
		Machines = { "EnchantVendingMachine1" },
		BuyAmount = 1,
		RequestFirstFunds = true,
		CostAttrs = { "Cost", "Price", "VendingCost", "Coins" },
		MinMoney = 0,
		Debug = false,
	},
	AutoFreeShop = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.Equals,
		Interval = 30.0,
		-- Strictly free-only; never invokes any paid Robux purchase
		SeenRemoteName = "Exclusive Shop: Seen", -- verified
		ClaimFreeRemoteName = "ForeverPacks: Claim Free", -- verified
		PackNames = { "Default" },
		Debug = false,
	},
	ChristmasRng = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.Minus,
		Interval = 1.2,
		UpgradeDelay = 0.15,
		MaxBuyAllPerPass = 25,
		RemoteName = "Instancing_InvokeCustomFromClient", -- verified
		InstanceName = "ChristmasRng",
		ActionName = "EW_Allocate",
		UpgradeTags = { "EventUpgrade" }, -- verified
		UpgradeCostAttrs = { "Cost", "Price", "UpgradeCost", "Coins" },
		UpgradeIds = { 1, 2, 3, 4, 5, 6, 100, 101, 920 }, -- verified + dynamic tree discovery
		UpgradePriority = {
			{ "roll speed", "rollspeed", "speed" }, -- 1. Roll Speed
			{ "auto roll", "autoroll" }, -- 2. Auto Roll
			{ "lucky break", "luckybreak", "super lucky", "superlucky" }, -- 3. Lucky Break & Super Lucky
			{ "double roll", "doubleroll" }, -- 4. Double Roll
			{ "potion" }, -- 5. Potion
			{ "jingle bell", "jinglebell", "jingle" }, -- 6. Jingle Bell
		},
		-- ChristmasRNG Instance Zones (verified InstanceZones_RequestPurchase):
		AutoZone = true,
		ZoneToggleKey = Enum.KeyCode.Quote,
		ZoneRemoteName = "InstanceZones_RequestPurchase", -- verified
		ZoneInterval = 2.0,
		InstanceZones = {
			{ Index = 2, Cost = 45000 },
		},
		-- Peppermint Factory pet binding (verified Instancing_InvokeCustomFromClient: "ChristmasRng", "YB_Bind", stationIdx, { petUid }):
		AutoFactory = true,
		FactoryToggleKey = Enum.KeyCode.Slash,
		FactoryActionName = "YB_Bind", -- verified
		FactoryStations = { 1, 2, 3, 4 },
		FactoryInterval = 5.0,
		FactoryPetUids = {}, -- optional manual pet UIDs; empty = auto-read from Save.Inventory.Pet / Cache.Pets
		-- Auto Farm all Christmas RNG pets & keep farming until event ends (from RngEgg | ChristmasRng):
		AutoFarmAllPets = true,
		FarmToggleKey = Enum.KeyCode.BackSlash,
		FarmCheckInterval = 5.0,
		KeepFarmingUntilEventEnd = true,
		RngEggDirectoryName = "RngEgg | ChristmasRng",
		TargetPets = {
			"Festive Dog",
			"Jolly Husky",
			"Cookie Mouse",
			"Jolly Owl",
			"Nightcap Sloth",
			"Gingerbread Dragon",
			"Festive Elf",
			"Present Dog",
			"Candycane Kraken",
			"Frostbite Deer",
			"Reindeer Agony",
			"Sleigh Cat",
			"Baker Crocodile",
			"Holly Hedgehog",
			"Nice Cat",
			"Krampus Hound",
			"Elf Cat",
			"Jolly Moose",
			"Greedy Goblin",
			"Huge Blizzard Lion",
			"Huge Solstice Phoenix",
			"Huge Harmony Owl",
			"Huge Gumdrop Penguin",
			"Huge Wishful Pegasus",
			"Huge Enchanted Stag",
			"Huge Plenty Fox",
			"Huge Frostfire Bison",
			"Huge Smoresman",
			"Huge Foxfire Fennec",
			"Titanic Arcane Aurora Cat",
			"Titanic Arcane Miracle Cat",
			"Titanic Snowman Yeti",
			"Gargantuan Wonderland Mammoth",
			"Gargantuan Santa Dominus",
		},
		-- Auto Sell Pets Below Best Pet (NEVER sells Huge / Titanic / Gargantuan / Locked / Best):
		AutoSellPets = true,
		SellToggleKey = Enum.KeyCode.F9,
		SellInterval = 10.0,
		MerchantName = "ChristmasRngPetMerchant", -- verified
		ApproachRemoteName = "Machines: Mark Approached", -- verified
		-- Unverified sell remote/action: leave nil until confirmed via RemoteSpy
		SellRemoteName = nil,
		SellActionName = nil,
		ProtectedPetKeywords = { "huge", "titanic", "gargantuan" },
		AutoRoll = true,
		RollToggleKey = Enum.KeyCode.Semicolon,
		RollRemoteName = "QW_Tick", -- verified
		RollInterval = 0.25,
		DisableRollVisuals = true,
		RollVisualKeywords = { "roll", "rngroll", "auraroll", "cutscene", "eggopen", "hatch", "spinner" },
		EventCurrencyKeywords = { "christmasrngcoins", "christmas", "gingerbread", "snowflake", "candy", "event", "rng" },
		MinCurrency = 0,
		Debug = false,
	},
	EventPass = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.Comma,
		Interval = 3.0,
		BuyDelay = 0.2,
		Tags = { "EventPasses" }, -- verified
		PassNames = { "Winter 2026" },
		GetRemoteName = "EventPass_Get", -- verified
		BuyRemoteName = "EventPass_Buy", -- verified
		-- Known currency-bought items (strictly skips any Robux items):
		Items = {
			{
				Pass = "Winter 2026",
				Id = "w2_coins10k",
				Side = "E",
				Cost = {
					A = 10000,
					S = "E",
					T = 1,
					C = "Currency",
					I = "ChristmasRngCoins",
				},
			},
		},
		Debug = false,
	},
	AutoDailyQuest = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.Period,
		Interval = 5.0, -- seconds between daily quest progression & claim checks
		RequiredZone = 29,
		-- Unverified claim remote: leave nil until confirmed via RemoteSpy (also clicks visible Daily Quest "Claim" button)
		ClaimRemoteName = nil,
		Debug = false,
	},
	AutoRank = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.F7,
		Interval = 4.0, -- seconds between rank progress & reward claim checks
		Tags = { "Ranks" }, -- verified
		StartRank = 1,
		TargetRank = nil, -- nil = auto-detect max rank from "Ranks" tag / __DIRECTORY.Ranks
		-- Unverified claim remote: leave nil until confirmed via RemoteSpy (clicks visible Rank "Claim" buttons otherwise)
		ClaimRemoteName = nil,
		Debug = false,
	},
	AutoRebirth = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.F8,
		Interval = 4.0, -- seconds between rebirth eligibility checks
		Tags = { "Rebirth" }, -- verified
		TargetRebirth = nil, -- nil = auto-detect max rebirth from "Rebirth" tag / __DIRECTORY.Rebirths
		-- Unverified rebirth remote: leave nil until confirmed via RemoteSpy (touches tagged "Rebirth" shrine & clicks confirm otherwise)
		RemoteName = nil,
		TouchShrine = true,
		ClickConfirmButton = true,
		Debug = false,
	},
	AutoEquipBest = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.P,
		Interval = 3.0, -- seconds between equip-best checks
		Cooldown = 2.0, -- minimum seconds between equip-best triggers
		RemoteName = nil,
		ButtonKeywords = { "equip best", "equipbest" },
		TeamModeRemotes = { "Teams_SetMode", "CustomTeams_SetMode", "Teams: Set Mode", "Pets_SetTeamMode" },
		AutoEquipRemotes = { "Pets_SetAutoEquip", "Pets_EquipBest", "Pets: Equip Best", "EquipBest", "Pet_EquipBest" },
		ManualEquipRemotes = { "Pets_Equip", "Pets_SetEquipped" },
		Debug = false,
	},
	NewbieFlow = {
		AutoStart = true,
		ToggleKey = Enum.KeyCode.F6,
		CheckInterval = 1.5,
		AutoPickStarterPet = true,
		StarterPet = "Cat", -- e.g. "Cat" or "Dog"
		PickStarterPetRemoteName = "Pick Starter Pets", -- verified
		StarterEgg = "Cracked Egg",
		StarterEggHatches = 3,
		StarterZones = { "Colorful Forest" },
		ClaimFreeShop = true,
		MaxNewbieSeconds = 180,
		TutorialGuiKeywords = { "tutorial", "newbie", "starterquest", "beginner" },
		CompletedTutorialAttrs = { "CompletedTutorial", "TutorialCompleted", "NewbieDone" },
		ChristmasInstanceName = "ChristmasRng",
		ChristmasJoinRemoteName = nil, -- unverified; uses physical portal touch when nil
		QuestClaimRemoteName = nil, -- unverified
		JoinRetries = 2,
		JoinVerifyDelay = 1.5,
		FallbackToBaseWorld = true, -- if account can't join ChristmasRng, skip it and farm base world
		Debug = false,
	},
}

-- ============================================================================
-- RUNTIME STATE & CLEANUP ON RE-EXECUTION
-- ============================================================================
local env = if typeof(getgenv) == "function" then getgenv() else nil
if env and typeof(env.TCHubOverlay) == "table" and typeof(env.TCHubOverlay.Destroy) == "function" then
	pcall(env.TCHubOverlay.Destroy)
end

local State = {
	Destroyed = false,
	OverlayEnabled = Config.Overlay.DefaultEnabled,
	FpsBoostApplied = false,
	HoverboardEquipped = false,
	RollVisualsDisabled = false,
	FarmAnchor = nil,
	Timers = {
		StartClock = os.clock(),
		LastBreakableScan = 0,
		LastPetScan = 0,
		LastCollectTp = 0,
		LastFarmTp = 0,
		LastHoverboard = 0,
	},
	Conns = {},
	RollVisualConns = {},
	ActiveTweens = {},
	Watchers = {},
	Workers = {},
}

local Cache = {
	Breakables = {}, -- id -> Instance
	BreakableByInst = {}, -- Instance -> id
	Pets = {}, -- id -> Instance
	PetByInst = {}, -- Instance -> id
	Collectibles = {}, -- Instance -> kind
	Currencies = {}, -- Instance -> true
	Eggs = {}, -- Instance -> eggName
	Zones = {}, -- Instance -> zoneName
	PurchasedZones = {}, -- zoneName -> true
	Hoverboards = {}, -- Instance -> boardName
	InstanceChests = {}, -- Instance -> { chestId, instanceName }
	ClaimedChests = {}, -- "instance::chestId" -> timestamp
	EventUpgrades = {}, -- Instance -> slotNumber
	PurchasedInstanceZones = {}, -- "instance::zoneIdx" -> true
	BoundFactoryStations = {}, -- stationIndex -> petUid
	EventPasses = {}, -- Instance -> passName
	PurchasedPassItems = {}, -- "pass::itemId" -> true
	Ranks = {}, -- Instance -> rankNumber
	Rebirths = {}, -- Instance -> rebirthNumber
	SuppressedGuis = {}, -- Instance -> original Enabled/Visible
}

local hasFireTouch = typeof(firetouchinterest) == "function"

-- ============================================================================
-- CORE UTILITIES
-- ============================================================================
local Util = {}

function Util.trackConn(conn)
	table.insert(State.Conns, conn)
	return conn
end

function Util.log(enabled, tag, ...)
	if enabled then
		print(tag, ...)
	end
end

function Util.resolveGuiParent()
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end
	local okCore = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = CoreGui
		probe:Destroy()
	end)
	if okCore then
		return CoreGui
	end
	local lp = Players.LocalPlayer
	while not lp do
		Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
		lp = Players.LocalPlayer
	end
	return lp:WaitForChild("PlayerGui")
end

function Util.formatElapsed(seconds)
	if seconds ~= seconds or seconds < 0 or seconds == math.huge then
		return "00:00:00"
	end
	local total = math.floor(seconds)
	return string.format("%02d:%02d:%02d", math.floor(total / 3600), math.floor((total % 3600) / 60), total % 60)
end

function Util.getRootPart()
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Util.getRootPosition()
	local root = Util.getRootPart()
	return if root then root.Position else nil
end

function Util.getInstancePosition(inst)
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		if inst.PrimaryPart then
			return inst.PrimaryPart.Position
		end
		local ok, cf = pcall(inst.GetPivot, inst)
		if ok and typeof(cf) == "CFrame" then
			return cf.Position
		end
	end
	return nil
end

local activeMoveTween = nil

function Util.safeTeleport(targetCFrame, instant)
	local root = Util.getRootPart()
	if not root or typeof(targetCFrame) ~= "CFrame" then
		return false
	end

	if activeMoveTween then
		pcall(activeMoveTween.Cancel, activeMoveTween)
		activeMoveTween = nil
	end

	local mCfg = Config.Movement
	local dist = (root.Position - targetCFrame.Position).Magnitude
	if instant or not mCfg or not mCfg.SmoothMove or dist <= 4 then
		return pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = targetCFrame
		end)
	end

	local speed = math.max(10, tonumber(mCfg.MoveSpeed) or 65)
	local duration = math.clamp(dist / speed, tonumber(mCfg.MinMoveDuration) or 0.25, tonumber(mCfg.MaxMoveDuration) or 4.0)

	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local restoredParts = {}
	if char then
		for _, desc in char:GetDescendants() do
			if desc:IsA("BasePart") and desc.CanCollide then
				restoredParts[desc] = true
				pcall(function() desc.CanCollide = false end)
			end
		end
	end

	pcall(function()
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end)

	local tw = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = targetCFrame })
	activeMoveTween = tw
	tw:Play()

	local finished = false
	tw.Completed:Connect(function()
		finished = true
	end)
	local deadline = os.clock() + duration + 0.2
	while not finished and not State.Destroyed and activeMoveTween == tw and os.clock() < deadline do
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end)
		task.wait(0.05)
	end

	if activeMoveTween == tw then
		activeMoveTween = nil
	end
	for part in restoredParts do
		if part and part.Parent then
			pcall(function() part.CanCollide = true end)
		end
	end
	return not State.Destroyed
end

function Util.fireTouch(root, part)
	if hasFireTouch and root and part and part:IsA("BasePart") then
		pcall(firetouchinterest, root, part, false)
		pcall(firetouchinterest, root, part, true)
	end
end

function Util.touchPart(part, offset)
	local root = Util.getRootPart()
	if not root or not part or not part:IsA("BasePart") then
		return false
	end
	local moved = Util.safeTeleport(part.CFrame + (offset or Vector3.new(0, 4, 0)))
	Util.fireTouch(root, part)
	return moved
end

function Util.clickGuiButton(btn)
	if not btn or not btn.Parent or not btn:IsA("GuiButton") then
		return false
	end
	local fired = false
	if typeof(firesignal) == "function" then
		if pcall(firesignal, btn.Activated) then
			fired = true
		end
		if pcall(firesignal, btn.MouseButton1Click) then
			fired = true
		end
	end
	if not fired and typeof(getconnections) == "function" then
		for _, signal in { btn.Activated, btn.MouseButton1Click } do
			local ok, conns = pcall(getconnections, signal)
			if ok and type(conns) == "table" then
				for _, conn in conns do
					if typeof(conn.Fire) == "function" then
						pcall(conn.Fire, conn)
						fired = true
					elseif typeof(conn.Function) == "function" then
						pcall(conn.Function)
						fired = true
					end
				end
			end
		end
	end
	return fired
end

function Util.getNetwork(timeout)
	return ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", timeout or 10)
end

function Util.getRemote(name, timeout)
	if not name or name == "" then
		return nil
	end
	local net = Util.getNetwork(timeout)
	if not net then
		return nil
	end
	return net:FindFirstChild(name) or (if timeout and timeout > 0 then net:WaitForChild(name, timeout) else nil)
end

function Util.callRemote(remote, ...)
	if not remote then
		return false, "remote missing"
	end
	if remote:IsA("RemoteEvent") then
		return pcall(remote.FireServer, remote, ...)
	elseif remote:IsA("RemoteFunction") then
		return pcall(remote.InvokeServer, remote, ...)
	end
	return false, "unsupported remote class"
end

function Util.readAttrOrName(inst, attrs, fallbackNumericOnly)
	for _, attr in attrs do
		local v = inst:GetAttribute(attr)
		if v ~= nil and tostring(v) ~= "" then
			return tostring(v)
		end
	end
	if fallbackNumericOnly then
		if tonumber(inst.Name) then
			return inst.Name
		end
		for _, child in inst:GetChildren() do
			if child:IsA("ValueBase") and string.find(child.Name:lower(), "id", 1, true) then
				return tostring(child.Value)
			end
		end
		return nil
	end
	return if inst.Name ~= "" then inst.Name else nil
end

function Util.watchTags(tags, onAdd, onRemove)
	for _, tag in tags do
		for _, inst in CollectionService:GetTagged(tag) do
			onAdd(inst, tag)
		end
		Util.trackConn(CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			if not State.Destroyed then
				onAdd(inst, tag)
			end
		end))
		Util.trackConn(CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			onRemove(inst, tag)
		end))
	end
end

function Util.watchFolder(folder, onAdd, onRemove)
	if not folder then
		return
	end
	for _, child in folder:GetChildren() do
		onAdd(child)
	end
	Util.trackConn(folder.ChildAdded:Connect(function(child)
		if not State.Destroyed then
			onAdd(child)
		end
	end))
	Util.trackConn(folder.ChildRemoved:Connect(function(child)
		onRemove(child)
	end))
end

function Util.createWorker(name, runner, onStop)
	local worker = { Running = false, Thread = nil }
	State.Workers[name] = worker

	function worker.Start()
		if State.Destroyed then
			return
		end
		worker.Running = true
		if worker.Thread then
			return
		end
		worker.Thread = task.spawn(function()
			runner(worker)
			worker.Thread = nil
		end)
	end

	function worker.Stop()
		worker.Running = false
		if worker.Thread then
			pcall(task.cancel, worker.Thread)
			worker.Thread = nil
		end
		if onStop then
			onStop()
		end
	end

	function worker.Set(enabled)
		if State.Destroyed then
			return
		end
		if enabled then
			worker.Start()
		else
			worker.Stop()
		end
		print("[" .. name .. "]", if worker.Running then "ON" else "OFF")
	end

	function worker.Toggle()
		worker.Set(not worker.Running)
	end

	function worker.IsRunning()
		return worker.Running
	end

	return worker
end

-- ============================================================================
-- OVERLAY UI (BLURRY SCREEN, 3TC HUB, TIMELAPSE, FPS, ON/OFF BUTTON)
-- ============================================================================
local UI = {}
do
	local cfg = Config.Overlay
	local guiParent = Util.resolveGuiParent()

	local oldGui = guiParent:FindFirstChild(cfg.GuiName)
	if oldGui then
		oldGui:Destroy()
	end
	local oldBlur = Lighting:FindFirstChild(cfg.BlurName)
	if oldBlur then
		oldBlur:Destroy()
	end

	local function addStroke(parent, color, thickness, transparency)
		local stroke = Instance.new("UIStroke")
		stroke.Color = color
		stroke.Thickness = thickness
		stroke.Transparency = transparency
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		stroke.Parent = parent
		return stroke
	end

	local blur = Instance.new("BlurEffect")
	blur.Name = cfg.BlurName
	blur.Size = if State.OverlayEnabled then cfg.BlurSize else 0
	blur.Enabled = State.OverlayEnabled
	blur.Parent = Lighting
	UI.Blur = blur

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = cfg.GuiName
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.DisplayOrder = cfg.DisplayOrder
	screenGui.Parent = guiParent
	UI.ScreenGui = screenGui

	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(8, 13, 22)
	backdrop.BackgroundTransparency = if State.OverlayEnabled then cfg.OverlayTransparency else 1
	backdrop.BorderSizePixel = 0
	backdrop.Visible = State.OverlayEnabled
	backdrop.Parent = screenGui

	local vignette = Instance.new("UIGradient")
	vignette.Rotation = 90
	vignette.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(6, 10, 18)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(12, 20, 32)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 8, 14)),
	})
	vignette.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	vignette.Parent = backdrop

	local centerStack = Instance.new("Frame")
	centerStack.Name = "CenterStack"
	centerStack.AnchorPoint = Vector2.new(0.5, 0.5)
	centerStack.Position = UDim2.fromScale(0.5, 0.5)
	centerStack.Size = UDim2.fromOffset(560, 250)
	centerStack.BackgroundTransparency = 1
	centerStack.Visible = State.OverlayEnabled
	centerStack.Parent = screenGui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = centerStack

	local function makeLabel(name, order, height, font, text, size, color, strokeThick, strokeTrans)
		local lbl = Instance.new("TextLabel")
		lbl.Name = name
		lbl.LayoutOrder = order
		lbl.Size = UDim2.new(1, 0, 0, height)
		lbl.BackgroundTransparency = 1
		lbl.Font = font
		lbl.Text = text
		lbl.TextSize = size
		lbl.TextColor3 = color
		lbl.TextTransparency = if State.OverlayEnabled then 0 else 1
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Parent = centerStack
		local stroke = addStroke(lbl, Color3.fromRGB(10, 14, 22), strokeThick, if State.OverlayEnabled then strokeTrans else 1)
		return lbl, stroke
	end

	local titleLabel, titleStroke = makeLabel("Title", 1, 62, Enum.Font.GothamBlack, cfg.TitleText, 54, Color3.fromRGB(242, 246, 255), 2.2, 0.35)
	local timerLabel, timerStroke = makeLabel("Timelapse", 2, 40, Enum.Font.Code, "00:00:00", 32, Color3.fromRGB(210, 255, 245), 1.6, 0.42)
	local fpsLabel, fpsStroke = makeLabel("FPS", 3, 26, Enum.Font.Code, "FPS: 0", 18, Color3.fromRGB(205, 224, 232), 1.2, 0.48)
	local doingLabel, doingStroke = makeLabel("StatusDoing", 4, 24, Enum.Font.GothamSemibold, "Doing: Initializing...", 15, Color3.fromRGB(165, 245, 210), 1.1, 0.5)
	local nextLabel, nextStroke = makeLabel("StatusNext", 5, 22, Enum.Font.Gotham, "Next: Starting automation...", 14, Color3.fromRGB(255, 226, 150), 1.0, 0.52)

	-- Compact top-center Event Status HUD (shown automatically when blurry Overlay UI is OFF)
	local eventStatusCard = Instance.new("Frame")
	eventStatusCard.Name = "EventStatusHUD"
	eventStatusCard.AnchorPoint = Vector2.new(0.5, 0)
	eventStatusCard.Position = UDim2.new(0.5, 0, 0, 14)
	eventStatusCard.Size = UDim2.fromOffset(420, 74)
	eventStatusCard.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	eventStatusCard.BackgroundTransparency = 0.16
	eventStatusCard.BorderSizePixel = 0
	eventStatusCard.Visible = not State.OverlayEnabled
	eventStatusCard.ZIndex = 9
	eventStatusCard.Parent = screenGui

	local hudCorner = Instance.new("UICorner")
	hudCorner.CornerRadius = UDim.new(0, 10)
	hudCorner.Parent = eventStatusCard

	local hudStroke = Instance.new("UIStroke")
	hudStroke.Color = Color3.fromRGB(70, 96, 132)
	hudStroke.Thickness = 1
	hudStroke.Transparency = 0.35
	hudStroke.Parent = eventStatusCard

	local hudPad = Instance.new("UIPadding")
	hudPad.PaddingLeft = UDim.new(0, 12)
	hudPad.PaddingRight = UDim.new(0, 12)
	hudPad.PaddingTop = UDim.new(0, 8)
	hudPad.PaddingBottom = UDim.new(0, 8)
	hudPad.Parent = eventStatusCard

	local hudList = Instance.new("UIListLayout")
	hudList.FillDirection = Enum.FillDirection.Vertical
	hudList.SortOrder = Enum.SortOrder.LayoutOrder
	hudList.Padding = UDim.new(0, 3)
	hudList.Parent = eventStatusCard

	local hudHeader = Instance.new("TextLabel")
	hudHeader.LayoutOrder = 1
	hudHeader.Size = UDim2.new(1, 0, 0, 16)
	hudHeader.BackgroundTransparency = 1
	hudHeader.Font = Enum.Font.GothamBold
	hudHeader.Text = cfg.TitleText .. " — Event Status"
	hudHeader.TextSize = 12
	hudHeader.TextColor3 = Color3.fromRGB(185, 205, 235)
	hudHeader.TextXAlignment = Enum.TextXAlignment.Left
	hudHeader.Parent = eventStatusCard

	local hudDoingLabel = Instance.new("TextLabel")
	hudDoingLabel.LayoutOrder = 2
	hudDoingLabel.Size = UDim2.new(1, 0, 0, 18)
	hudDoingLabel.BackgroundTransparency = 1
	hudDoingLabel.Font = Enum.Font.GothamSemibold
	hudDoingLabel.Text = "Doing: Initializing..."
	hudDoingLabel.TextSize = 13
	hudDoingLabel.TextColor3 = Color3.fromRGB(155, 245, 205)
	hudDoingLabel.TextXAlignment = Enum.TextXAlignment.Left
	hudDoingLabel.TextTruncate = Enum.TextTruncate.AtEnd
	hudDoingLabel.Parent = eventStatusCard

	local hudNextLabel = Instance.new("TextLabel")
	hudNextLabel.LayoutOrder = 3
	hudNextLabel.Size = UDim2.new(1, 0, 0, 17)
	hudNextLabel.BackgroundTransparency = 1
	hudNextLabel.Font = Enum.Font.Gotham
	hudNextLabel.Text = "Next: Starting automation..."
	hudNextLabel.TextSize = 12
	hudNextLabel.TextColor3 = Color3.fromRGB(255, 224, 145)
	hudNextLabel.TextXAlignment = Enum.TextXAlignment.Left
	hudNextLabel.TextTruncate = Enum.TextTruncate.AtEnd
	hudNextLabel.Parent = eventStatusCard

	State.Status = {
		Doing = "Initializing...",
		Next = "Starting automation...",
	}

	function UI.setStatus(doing, nextStep)
		if State.Destroyed then
			return
		end
		if doing ~= nil then
			State.Status.Doing = tostring(doing)
			local txt = "Doing: " .. State.Status.Doing
			doingLabel.Text = txt
			hudDoingLabel.Text = txt
		end
		if nextStep ~= nil then
			State.Status.Next = tostring(nextStep)
			local txt = "Next: " .. State.Status.Next
			nextLabel.Text = txt
			hudNextLabel.Text = txt
		end
	end

	function UI.getStatus()
		return {
			Doing = State.Status.Doing,
			Next = State.Status.Next,
		}
	end

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Name = "ToggleButton"
	toggleBtn.AnchorPoint = Vector2.new(1, 0)
	toggleBtn.Position = UDim2.new(1, -20, 0, 20)
	toggleBtn.Size = UDim2.fromOffset(128, 40)
	toggleBtn.AutoButtonColor = false
	toggleBtn.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
	toggleBtn.BackgroundTransparency = 0.08
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.Text = if State.OverlayEnabled then "Button: ON" else "Button: OFF"
	toggleBtn.TextSize = 15
	toggleBtn.TextColor3 = if State.OverlayEnabled then Color3.fromRGB(245, 248, 255) else Color3.fromRGB(165, 172, 184)
	toggleBtn.ZIndex = 10
	toggleBtn.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = toggleBtn

	local btnStroke = Instance.new("UIStroke")
	btnStroke.Color = Color3.fromRGB(72, 78, 92)
	btnStroke.Thickness = 1
	btnStroke.Transparency = 0.35
	btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	btnStroke.Parent = toggleBtn

	local tweenInfo = TweenInfo.new(cfg.TweenDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	function UI.cancelTweens()
		for _, tw in State.ActiveTweens do
			tw:Cancel()
		end
		table.clear(State.ActiveTweens)
	end

	local function playTween(target, props)
		local tw = TweenService:Create(target, tweenInfo, props)
		table.insert(State.ActiveTweens, tw)
		tw:Play()
		return tw
	end

	function UI.setEnabled(enabled)
		if State.Destroyed then
			return
		end
		State.OverlayEnabled = enabled and true or false
		UI.cancelTweens()

		toggleBtn.Text = if State.OverlayEnabled then "Button: ON" else "Button: OFF"
		toggleBtn.TextColor3 = if State.OverlayEnabled then Color3.fromRGB(245, 248, 255) else Color3.fromRGB(165, 172, 184)
		eventStatusCard.Visible = not State.OverlayEnabled

		if State.OverlayEnabled then
			timerLabel.Text = Util.formatElapsed(os.clock() - State.Timers.StartClock)
			blur.Enabled = true
			backdrop.Visible = true
			centerStack.Visible = true

			playTween(blur, { Size = cfg.BlurSize })
			playTween(backdrop, { BackgroundTransparency = cfg.OverlayTransparency })
			playTween(titleLabel, { TextTransparency = 0 })
			playTween(timerLabel, { TextTransparency = 0 })
			playTween(fpsLabel, { TextTransparency = 0 })
			playTween(doingLabel, { TextTransparency = 0 })
			playTween(nextLabel, { TextTransparency = 0 })
			playTween(titleStroke, { Transparency = 0.35 })
			playTween(timerStroke, { Transparency = 0.42 })
			playTween(fpsStroke, { Transparency = 0.48 })
			playTween(doingStroke, { Transparency = 0.5 })
			playTween(nextStroke, { Transparency = 0.52 })
		else
			local blurTween = playTween(blur, { Size = 0 })
			playTween(backdrop, { BackgroundTransparency = 1 })
			playTween(titleLabel, { TextTransparency = 1 })
			playTween(timerLabel, { TextTransparency = 1 })
			playTween(fpsLabel, { TextTransparency = 1 })
			playTween(doingLabel, { TextTransparency = 1 })
			playTween(nextLabel, { TextTransparency = 1 })
			playTween(titleStroke, { Transparency = 1 })
			playTween(timerStroke, { Transparency = 1 })
			playTween(fpsStroke, { Transparency = 1 })
			playTween(doingStroke, { Transparency = 1 })
			playTween(nextStroke, { Transparency = 1 })

			blurTween.Completed:Connect(function(playbackState)
				if playbackState == Enum.PlaybackState.Completed and not State.OverlayEnabled and not State.Destroyed then
					blur.Enabled = false
					backdrop.Visible = false
					centerStack.Visible = false
				end
			end)
		end
	end

	Util.trackConn(toggleBtn.MouseButton1Click:Connect(function()
		UI.setEnabled(not State.OverlayEnabled)
	end))
	Util.trackConn(toggleBtn.MouseEnter:Connect(function()
		toggleBtn.BackgroundColor3 = Color3.fromRGB(34, 38, 46)
	end))
	Util.trackConn(toggleBtn.MouseLeave:Connect(function()
		toggleBtn.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
	end))

	local frameCount, sampleStart, lastTimer = 0, State.Timers.StartClock, ""
	Util.trackConn(RunService.RenderStepped:Connect(function()
		if State.Destroyed then
			return
		end
		local now = os.clock()
		frameCount += 1

		if State.OverlayEnabled then
			local text = Util.formatElapsed(now - State.Timers.StartClock)
			if text ~= lastTimer then
				lastTimer = text
				timerLabel.Text = text
			end
		end

		local elapsed = now - sampleStart
		if elapsed >= cfg.FpsSampleInterval then
			fpsLabel.Text = "FPS: " .. tostring(math.floor((frameCount / elapsed) + 0.5))
			frameCount = 0
			sampleStart = now
		end
	end))
end

-- ============================================================================
-- FPS BOOSTER (PRESERVES 3TCHubBlur)
-- ============================================================================
local function optimizeInstance(inst)
	if inst == UI.Blur then
		return
	end
	if inst:IsA("BasePart") then
		pcall(function()
			inst.Material = Enum.Material.SmoothPlastic
			inst.Reflectance = 0
			inst.CastShadow = false
		end)
		if inst:IsA("MeshPart") then
			pcall(function()
				inst.TextureID = ""
				inst.RenderFidelity = Enum.RenderFidelity.Performance
			end)
		end
	elseif inst:IsA("Decal") or inst:IsA("Texture") then
		pcall(function()
			inst.Transparency = 1
		end)
	elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") then
		pcall(function()
			inst.Lifetime = NumberRange.new(0)
			inst.Rate = 0
			inst.Enabled = false
		end)
	elseif inst:IsA("Fire") or inst:IsA("SpotLight") or inst:IsA("PointLight") or inst:IsA("SurfaceLight") or inst:IsA("Smoke") or inst:IsA("Sparkles") or inst:IsA("Beam") or inst:IsA("Highlight") then
		pcall(function()
			inst.Enabled = false
		end)
	elseif inst:IsA("Explosion") then
		pcall(function()
			inst.BlastPressure = 1
			inst.BlastRadius = 1
			inst.Visible = false
		end)
	elseif inst:IsA("SpecialMesh") then
		pcall(function()
			inst.TextureId = ""
		end)
	elseif inst:IsA("SurfaceAppearance") or inst:IsA("Clouds") then
		pcall(function()
			inst:Destroy()
		end)
	elseif inst:IsA("ShirtGraphic") or inst:IsA("Shirt") or inst:IsA("Pants") then
		pcall(function()
			inst:Destroy()
		end)
	end
end

local function boostFps()
	if State.Destroyed or State.FpsBoostApplied then
		return
	end
	State.FpsBoostApplied = true

	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		Lighting.Brightness = 1
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
		Lighting.ShadowSoftness = 0
	end)
	pcall(function()
		if typeof(sethiddenproperty) == "function" then
			sethiddenproperty(Lighting, "Technology", Enum.Technology.Compatibility)
		end
	end)

	for _, effect in Lighting:GetChildren() do
		if effect ~= UI.Blur then
			if effect:IsA("PostEffect") then
				pcall(function()
					effect.Enabled = false
				end)
			elseif effect:IsA("Atmosphere") then
				pcall(function()
					effect.Density = 0
					effect.Haze = 0
					effect.Glare = 0
				end)
			end
		end
	end

	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		pcall(function()
			terrain.WaterWaveSize = 0
			terrain.WaterWaveSpeed = 0
			terrain.WaterReflectance = 0
			terrain.WaterTransparency = 0
		end)
		pcall(function()
			if typeof(sethiddenproperty) == "function" then
				sethiddenproperty(terrain, "Decoration", false)
			end
		end)
	end

	pcall(function()
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
	end)

	-- Throttled scan so FPS boost doesn't freeze the client on startup
	task.spawn(function()
		local descendants = workspace:GetDescendants()
		for i, inst in descendants do
			if State.Destroyed then
				return
			end
			optimizeInstance(inst)
			if i % 250 == 0 then
				task.wait()
			end
		end
	end)

	Util.trackConn(workspace.DescendantAdded:Connect(function(inst)
		if not State.Destroyed then
			optimizeInstance(inst)
		end
	end))
end

-- ============================================================================
-- CURRENCY & COST SYSTEM ("Currency" TAG + SUFFIX PARSER)
-- ============================================================================
local Currency = {}

function Currency.parse(raw)
	if type(raw) == "number" then
		return if raw == raw and raw ~= math.huge then raw else nil
	end
	if type(raw) ~= "string" then
		return nil
	end
	local cleaned = raw:gsub(",", ""):gsub("%s+", "")
	local direct = tonumber(cleaned)
	if direct then
		return direct
	end
	local numPart, suffix = cleaned:match("([%d%.]+)([a-zA-Z]+)")
	if numPart then
		local base = tonumber(numPart)
		local mult = suffix and Config.Currency.Suffixes[suffix:lower()] or nil
		if base and mult then
			return base * mult
		end
	end
	return nil
end

function Currency.initWatchers()
	if State.Watchers.Currency then
		return
	end
	State.Watchers.Currency = true
	Util.watchTags(Config.Currency.Tags, function(inst)
		if inst and inst.Parent then
			Cache.Currencies[inst] = true
		end
	end, function(inst)
		Cache.Currencies[inst] = nil
	end)
end

function Currency.readInstance(inst)
	if not inst or inst.Parent == nil then
		return nil
	end
	if inst:IsA("ValueBase") then
		return Currency.parse(inst.Value)
	end
	for _, attr in Config.Currency.ValueAttrs do
		local v = Currency.parse(inst:GetAttribute(attr))
		if v then
			return v
		end
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		local v = Currency.parse(inst.Text)
		if v then
			return v
		end
	end
	for _, child in inst:GetChildren() do
		if child:IsA("ValueBase") then
			local v = Currency.parse(child.Value)
			if v then
				return v
			end
		elseif child:IsA("TextLabel") then
			local v = Currency.parse(child.Text)
			if v then
				return v
			end
		end
	end
	return nil
end

function Currency.readCost(inst, attrs)
	if not inst then
		return nil
	end
	for _, attr in attrs do
		local v = Currency.parse(inst:GetAttribute(attr))
		if v then
			return v
		end
	end
	for _, child in inst:GetChildren() do
		if child:IsA("ValueBase") then
			local n = child.Name:lower()
			if string.find(n, "cost", 1, true) or string.find(n, "price", 1, true) then
				local v = Currency.parse(child.Value)
				if v then
					return v
				end
			end
		end
	end
	return nil
end

function Currency.getMoney()
	Currency.initWatchers()

	local bestTagged = nil
	for inst in Cache.Currencies do
		if not inst or inst.Parent == nil then
			Cache.Currencies[inst] = nil
		else
			local lower = inst.Name:lower()
			if not (string.find(lower, "diamond", 1, true) or string.find(lower, "gem", 1, true)) then
				local v = Currency.readInstance(inst)
				if v and (bestTagged == nil or v > bestTagged) then
					bestTagged = v
				end
			end
		end
	end
	if bestTagged ~= nil then
		return bestTagged
	end

	local lp = Players.LocalPlayer
	if not lp then
		return nil
	end
	local leaderstats = lp:FindFirstChild("leaderstats")
	if leaderstats then
		for _, name in Config.Currency.Names do
			local stat = leaderstats:FindFirstChild(name)
			if stat and stat:IsA("ValueBase") then
				local v = Currency.parse(stat.Value)
				if v then
					return v
				end
			end
		end
	end
	for _, name in Config.Currency.Names do
		local attrVal = Currency.parse(lp:GetAttribute(name))
		if attrVal then
			return attrVal
		end
		local child = lp:FindFirstChild(name)
		if child and child:IsA("ValueBase") then
			local v = Currency.parse(child.Value)
			if v then
				return v
			end
		end
	end
	return nil
end

function Currency.hasEnough(requiredCost, minReserve)
	local money = Currency.getMoney()
	local threshold = math.max(tonumber(requiredCost) or 0, tonumber(minReserve) or 0)
	if threshold <= 0 or money == nil then
		return true, money
	end
	return money >= threshold, money
end

-- ============================================================================
-- AUTO-BREAK & FARM TELEPORT
-- ============================================================================
local Break = {}
do
	local cfg = Config.AutoBreak

	local function register(inst, idMap, instMap)
		if instMap[inst] then
			return
		end
		local id = Util.readAttrOrName(inst, cfg.IdAttrs, true)
		if id then
			idMap[id] = inst
			instMap[inst] = id
		end
	end

	local function unregister(inst, idMap, instMap)
		local id = instMap[inst]
		if id then
			if idMap[id] == inst then
				idMap[id] = nil
			end
			instMap[inst] = nil
		end
	end

	function Break.initWatchers()
		if State.Watchers.Break then
			return
		end
		State.Watchers.Break = true

		Util.watchTags(cfg.BreakableTags, function(i)
			register(i, Cache.Breakables, Cache.BreakableByInst)
		end, function(i)
			unregister(i, Cache.Breakables, Cache.BreakableByInst)
		end)
		Util.watchTags(cfg.PetTags, function(i)
			register(i, Cache.Pets, Cache.PetByInst)
		end, function(i)
			unregister(i, Cache.Pets, Cache.PetByInst)
		end)

		local things = workspace:FindFirstChild("__THINGS")
		for _, folder in {
			things and things:FindFirstChild("Breakables") or nil,
			workspace:FindFirstChild("Breakables"),
		} do
			Util.watchFolder(folder, function(i)
				register(i, Cache.Breakables, Cache.BreakableByInst)
			end, function(i)
				unregister(i, Cache.Breakables, Cache.BreakableByInst)
			end)
		end
		for _, folder in {
			things and things:FindFirstChild("Pets") or nil,
			workspace:FindFirstChild("Pets"),
		} do
			Util.watchFolder(folder, function(i)
				register(i, Cache.Pets, Cache.PetByInst)
			end, function(i)
				unregister(i, Cache.Pets, Cache.PetByInst)
			end)
		end
	end

	local function pruneMap(idMap, instMap)
		for id, inst in idMap do
			if not inst or inst.Parent == nil then
				idMap[id] = nil
				if inst then
					instMap[inst] = nil
				end
			end
		end
	end

	local function throttledScan(roots, accept, idMap, instMap)
		local scanned = 0
		for _, root in roots do
			if root and not State.Destroyed then
				for _, inst in root:GetDescendants() do
					if State.Destroyed then
						return
					end
					scanned += 1
					if accept(inst) then
						register(inst, idMap, instMap)
					end
					if scanned % cfg.ScanYieldEvery == 0 then
						task.wait()
					end
				end
			end
		end
	end

	function Break.teleportToFarm(customTarget)
		if State.Destroyed then
			return false
		end
		Break.initWatchers()
		pruneMap(Cache.Breakables, Cache.BreakableByInst)

		local target = customTarget or cfg.FarmCFrame
		if typeof(target) == "CFrame" then
			State.FarmAnchor = target
			State.Timers.LastFarmTp = os.clock()
			return Util.safeTeleport(target)
		elseif typeof(target) == "Vector3" then
			local cf = CFrame.new(target + cfg.FarmTeleportOffset)
			State.FarmAnchor = cf
			State.Timers.LastFarmTp = os.clock()
			return Util.safeTeleport(cf)
		end

		local rootPos = Util.getRootPosition()
		local bestPos, bestDistSq = nil, math.huge
		for _, inst in Cache.Breakables do
			local pos = Util.getInstancePosition(inst)
			if pos then
				if rootPos then
					local d = pos - rootPos
					local distSq = d:Dot(d)
					if distSq < bestDistSq then
						bestDistSq = distSq
						bestPos = pos
					end
				else
					bestPos = pos
					break
				end
			end
		end

		if bestPos then
			local cf = CFrame.new(bestPos + cfg.FarmTeleportOffset)
			State.FarmAnchor = cf
			State.Timers.LastFarmTp = os.clock()
			return Util.safeTeleport(cf)
		end
		return false
	end

	local function collectTargets()
		if #cfg.ManualBreakableIds > 0 then
			local limit = math.min(#cfg.ManualBreakableIds, cfg.MaxBreakablesPerCycle)
			local ids = table.create(limit)
			for i = 1, limit do
				ids[i] = tostring(cfg.ManualBreakableIds[i])
			end
			return ids
		end

		pruneMap(Cache.Breakables, Cache.BreakableByInst)
		if next(Cache.Breakables) == nil then
			local now = os.clock()
			if now - State.Timers.LastBreakableScan >= cfg.RescanInterval then
				State.Timers.LastBreakableScan = now
				throttledScan(cfg.BreakableSearch, function(i)
					return i:IsA("Model") or i:IsA("BasePart")
				end, Cache.Breakables, Cache.BreakableByInst)
			end
		end

		local rootPos = Util.getRootPosition()
		local maxRangeSq = if cfg.MaxRange > 0 then cfg.MaxRange * cfg.MaxRange else 0
		local candidates = {}

		for id, inst in Cache.Breakables do
			if rootPos then
				local pos = Util.getInstancePosition(inst)
				if pos then
					local d = pos - rootPos
					local distSq = d:Dot(d)
					if maxRangeSq == 0 or distSq <= maxRangeSq then
						table.insert(candidates, { id = id, distSq = distSq })
					end
				else
					table.insert(candidates, { id = id, distSq = math.huge })
				end
			else
				table.insert(candidates, { id = id, distSq = 0 })
			end
		end

		if #candidates == 0 and cfg.AutoTeleportToFarm and next(Cache.Breakables) ~= nil then
			local now = os.clock()
			if now - State.Timers.LastFarmTp >= cfg.FarmTeleportCooldown then
				Break.teleportToFarm()
			end
		elseif #candidates > 0 and not State.FarmAnchor then
			local root = Util.getRootPart()
			if root then
				State.FarmAnchor = root.CFrame
			end
		end

		if rootPos and #candidates > cfg.MaxBreakablesPerCycle then
			table.sort(candidates, function(a, b)
				return a.distSq < b.distSq
			end)
		end

		local limit = math.min(#candidates, cfg.MaxBreakablesPerCycle)
		local result = table.create(limit)
		for i = 1, limit do
			result[i] = candidates[i].id
		end
		return result
	end

	local function collectPets()
		if #cfg.ManualPetIds > 0 then
			local list = table.create(#cfg.ManualPetIds)
			for i, id in cfg.ManualPetIds do
				list[i] = tostring(id)
			end
			return list
		end

		pruneMap(Cache.Pets, Cache.PetByInst)
		if next(Cache.Pets) == nil then
			local now = os.clock()
			if now - State.Timers.LastPetScan >= cfg.RescanInterval then
				State.Timers.LastPetScan = now
				throttledScan(cfg.PetSearch, function(i)
					return i:IsA("Model") or i:IsA("Folder") or i:IsA("StringValue") or i:IsA("IntValue")
				end, Cache.Pets, Cache.PetByInst)
			end
		end

		local list = {}
		for id in Cache.Pets do
			table.insert(list, id)
		end
		return list
	end

	Break.Worker = Util.createWorker("AutoBreak", function(worker)
		local dealDamage = Util.getRemote("Breakables_PlayerDealDamage", 10)
		local joinPets = Util.getRemote("Breakables_JoinPetBulk", 10)
		if State.Destroyed or not dealDamage or not joinPets then
			if not State.Destroyed then
				warn("[AutoBreak] remote(s) missing — auto-break disabled.")
			end
			worker.Running = false
			return
		end

		Break.initWatchers()
		local fireDamage = dealDamage.FireServer
		local fireJoin = joinPets.FireServer
		local cycles = 0
		print("[AutoBreak] loaded | toggle:", cfg.ToggleKey.Name)

		while not State.Destroyed and worker.Running do
			task.wait(cfg.Interval)
			if State.Destroyed or not worker.Running then
				break
			end
			cycles += 1
			local targets = collectTargets()
			local tCount = #targets

			for i = 1, tCount do
				pcall(fireDamage, dealDamage, targets[i])
			end

			if tCount > 0 and (cycles == 1 or cycles % cfg.JoinPetsEveryN == 0) then
				local pets = collectPets()
				local pCount = #pets
				if pCount > 0 then
					local map = {}
					local assignCount = math.min(tCount, cfg.MaxPetsPerMap)
					for i = 1, assignCount do
						map[targets[i]] = pets[((i - 1) % pCount) + 1]
					end
					pcall(fireJoin, joinPets, map)
				end
			end

			if cfg.Debug and cycles % 25 == 0 then
				Util.log(true, "[AutoBreak]", "cycle", cycles, "| targets:", tCount)
			end
		end
	end)
end

-- ============================================================================
-- AUTO-COLLECT (MAGNET + 0.5s TELEPORT COLLECT + RETURN TO FARM)
-- ============================================================================
local Collect = {}
do
	local cfg = Config.AutoCollect

	local function initWatchers()
		if State.Watchers.Collect then
			return
		end
		State.Watchers.Collect = true

		local things = workspace:FindFirstChild("__THINGS")
		for _, folderName in cfg.Folders do
			for _, folder in {
				things and things:FindFirstChild(folderName) or nil,
				workspace:FindFirstChild(folderName),
			} do
				Util.watchFolder(folder, function(inst)
					if inst and inst.Parent then
						Cache.Collectibles[inst] = folderName
					end
				end, function(inst)
					Cache.Collectibles[inst] = nil
				end)
			end
		end
		Util.watchTags(cfg.Tags, function(inst, tag)
			if inst and inst.Parent then
				Cache.Collectibles[inst] = tag
			end
		end, function(inst)
			Cache.Collectibles[inst] = nil
		end)
	end

	local function pullToRoot(inst, root)
		local targetPart = if inst:IsA("BasePart")
			then inst
			elseif inst:IsA("Model") then (inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true))
			else nil

		if targetPart then
			pcall(function()
				targetPart.CFrame = root.CFrame
			end)
			Util.fireTouch(root, targetPart)
		elseif inst:IsA("Model") then
			pcall(inst.PivotTo, inst, root.CFrame)
		end
	end

	function Collect.teleportNext()
		if State.Destroyed then
			return false
		end
		local now = os.clock()
		if now - State.Timers.LastCollectTp < cfg.TeleportDelay then
			return false
		end
		local root = Util.getRootPart()
		if not root then
			return false
		end

		local rootPos = root.Position
		local maxRangeSq = if cfg.MaxRange > 0 then cfg.MaxRange * cfg.MaxRange else 0
		local bestInst, bestPos, bestDistSq = nil, nil, math.huge

		for inst in Cache.Collectibles do
			if not inst or inst.Parent == nil then
				Cache.Collectibles[inst] = nil
			else
				local pos = Util.getInstancePosition(inst)
				if pos then
					local d = pos - rootPos
					local distSq = d:Dot(d)
					if (maxRangeSq == 0 or distSq <= maxRangeSq) and distSq < bestDistSq then
						bestDistSq, bestInst, bestPos = distSq, inst, pos
					end
				end
			end
		end

		if bestInst and bestPos then
			if not State.FarmAnchor then
				State.FarmAnchor = root.CFrame
			end
			State.Timers.LastCollectTp = now
			local moved = Util.safeTeleport(CFrame.new(bestPos + cfg.TeleportOffset))
			if moved then
				pullToRoot(bestInst, root)
			end
			return moved
		end

		if cfg.ReturnToFarm and State.FarmAnchor then
			if (rootPos - State.FarmAnchor.Position).Magnitude >= cfg.ReturnDistance then
				State.Timers.LastCollectTp = now
				return Util.safeTeleport(State.FarmAnchor)
			end
		end
		return false
	end

	Collect.Worker = Util.createWorker("AutoCollect", function(worker)
		initWatchers()
		local orbRemote = Util.getRemote(cfg.OrbRemoteName, 0)
		local lootbagRemote = Util.getRemote(cfg.LootbagRemoteName, 0)

		while not State.Destroyed and worker.Running do
			task.wait(cfg.Interval)
			if State.Destroyed or not worker.Running then
				break
			end
			local root = Util.getRootPart()
			if root then
				local rootPos = root.Position
				local maxRangeSq = if cfg.MaxRange > 0 then cfg.MaxRange * cfg.MaxRange else 0
				local processed = 0
				local orbIds = if orbRemote then {} else nil

				for inst, kind in Cache.Collectibles do
					if not inst or inst.Parent == nil then
						Cache.Collectibles[inst] = nil
					else
						local inRange = true
						if maxRangeSq > 0 then
							local pos = Util.getInstancePosition(inst)
							if pos then
								local d = pos - rootPos
								inRange = d:Dot(d) <= maxRangeSq
							end
						end
						if inRange then
							processed += 1
							if cfg.PullToPlayer then
								pullToRoot(inst, root)
							end
							if orbRemote and kind == "Orbs" then
								local id = Util.readAttrOrName(inst, Config.AutoBreak.IdAttrs, true)
								if id then
									table.insert(orbIds, tonumber(id) or id)
								end
							elseif lootbagRemote and kind == "Lootbags" then
								local id = Util.readAttrOrName(inst, Config.AutoBreak.IdAttrs, true)
								if id then
									Util.callRemote(lootbagRemote, id)
								end
							end
							if processed >= cfg.MaxPerCycle then
								break
							end
						end
					end
				end

				if orbRemote and orbIds and #orbIds > 0 then
					Util.callRemote(orbRemote, orbIds)
				end
				if cfg.TeleportToCollect then
					Collect.teleportNext()
				end
			end
		end
	end)
end

-- ============================================================================
-- AUTO OPEN EGG & MULTI-EGG ("Eggs" TAG + Eggs_RequestPurchase)
-- ============================================================================
local Egg = {}
do
	local cfg = Config.AutoEgg

	local function registerEgg(inst)
		if inst and inst.Parent then
			local name = Util.readAttrOrName(inst, cfg.NameAttrs, false)
			if name then
				Cache.Eggs[inst] = name
			end
		end
	end

	function Egg.initWatchers()
		if State.Watchers.Egg then
			return
		end
		State.Watchers.Egg = true
		Util.watchTags(cfg.Tags, registerEgg, function(i)
			Cache.Eggs[i] = nil
		end)
		local things = workspace:FindFirstChild("__THINGS")
		Util.watchFolder((things and things:FindFirstChild("Eggs")) or workspace:FindFirstChild("Eggs"), registerEgg, function(i)
			Cache.Eggs[i] = nil
		end)
	end

	function Egg.find(targetName)
		Egg.initWatchers()
		local rootPos = Util.getRootPosition()
		local want = if targetName and targetName ~= "" then targetName:lower() else nil
		local bestInst, bestName, bestDistSq = nil, nil, math.huge

		for inst, eggName in Cache.Eggs do
			if not inst or inst.Parent == nil then
				Cache.Eggs[inst] = nil
			elseif not want or eggName:lower() == want or inst.Name:lower() == want then
				local pos = Util.getInstancePosition(inst)
				if rootPos and pos then
					local d = pos - rootPos
					local distSq = d:Dot(d)
					if distSq < bestDistSq then
						bestDistSq, bestInst, bestName = distSq, inst, eggName
					end
				elseif not bestInst then
					bestInst, bestName = inst, eggName
				end
			end
		end
		return bestInst, bestName
	end

	function Egg.getTaggedNames()
		Egg.initWatchers()
		local seen, list = {}, {}
		for inst, name in Cache.Eggs do
			if not inst or inst.Parent == nil then
				Cache.Eggs[inst] = nil
			elseif name ~= "" and not seen[name] then
				seen[name] = true
				table.insert(list, name)
			end
		end
		table.sort(list)
		return list
	end

	function Egg.teleportTo(targetName)
		if State.Destroyed then
			return false
		end
		local inst = Egg.find(targetName or cfg.EggName)
		local pos = inst and Util.getInstancePosition(inst)
		if not pos then
			return false
		end
		local root = Util.getRootPart()
		if root and not State.FarmAnchor then
			State.FarmAnchor = root.CFrame
		end
		return Util.safeTeleport(CFrame.new(pos + cfg.TeleportOffset))
	end

	local clickBurstActive = false

	function Egg.clickOnce(eggInst)
		if State.Destroyed then
			return false
		end

		local clicked = false
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local cx, cy = math.floor(vp.X * 0.5), math.floor(vp.Y * 0.5)

		-- 1. Simulate screen click to speed up / skip PS99 egg hatch animation
		local okVim, vim = pcall(game.GetService, game, "VirtualInputManager")
		if okVim and vim then
			local okDown = pcall(vim.SendMouseButtonEvent, vim, cx, cy, 0, true, game, 0)
			local okUp = pcall(vim.SendMouseButtonEvent, vim, cx, cy, 0, false, game, 0)
			if okDown or okUp then
				clicked = true
			end
		end
		if not clicked and typeof(mouse1click) == "function" then
			clicked = pcall(mouse1click)
		end
		if not clicked then
			local okVu, vu = pcall(game.GetService, game, "VirtualUser")
			if okVu and vu then
				clicked = pcall(function()
					vu:CaptureController()
					vu:ClickButton1(Vector2.new(cx, cy))
				end)
			end
		end

		-- 2. Also fire verified Click remote toward egg/root position
		local clickRemote = Util.getRemote("Click", 0)
		if clickRemote then
			local targetPos = (eggInst and Util.getInstancePosition(eggInst)) or Util.getRootPosition()
			if targetPos then
				local origin = targetPos + Vector3.new(0, 3, 0)
				local dir = (targetPos - origin)
				if dir.Magnitude > 0 then
					dir = dir.Unit
				else
					dir = Vector3.new(0, -1, 0)
				end
				Util.callRemote(clickRemote, Ray.new(origin, dir), targetPos)
				clicked = true
			end
		end

		return clicked
	end

	function Egg.autoClickBurst(eggInst)
		if State.Destroyed or not cfg.AutoClick or clickBurstActive then
			return
		end
		clickBurstActive = true
		task.spawn(function()
			local clicks = math.max(1, math.floor(tonumber(cfg.AutoClickCount) or 4))
			local delaySec = math.max(0.02, tonumber(cfg.AutoClickInterval) or 0.08)
			for _ = 1, clicks do
				if State.Destroyed then
					break
				end
				Egg.clickOnce(eggInst)
				task.wait(delaySec)
			end
			clickBurstActive = false
		end)
	end

	function Egg.openOnce(eggName, count)
		if State.Destroyed then
			return false, "destroyed"
		end
		local remote = Util.getRemote("Eggs_RequestPurchase", 10)
		if not remote then
			return false, "Eggs_RequestPurchase missing"
		end

		local targetName = eggName or cfg.EggName
		local eggInst, resolved = Egg.find(targetName)
		if not targetName or targetName == "" then
			targetName = resolved
		end
		if not targetName or targetName == "" then
			return false, "no egg found"
		end

		local qty = math.max(1, math.floor(tonumber(count or cfg.OpenCount) or 1))
		local unitCost = Currency.readCost(eggInst, cfg.CostAttrs)
		local totalCost = if unitCost then unitCost * qty else nil
		local canAfford, money = Currency.hasEnough(totalCost, cfg.MinMoney)

		if not canAfford and cfg.FallbackLowerCount and unitCost and unitCost > 0 and money then
			local affordable = math.floor(money / unitCost)
			if affordable >= 1 and (cfg.MinMoney <= 0 or money >= cfg.MinMoney) then
				qty = math.min(qty, affordable)
				totalCost = unitCost * qty
				canAfford = true
			end
		end
		if not canAfford then
			return false, "not enough money"
		end

		if cfg.TeleportToEgg and eggInst then
			local ePos, rPos = Util.getInstancePosition(eggInst), Util.getRootPosition()
			if ePos and rPos and (ePos - rPos).Magnitude > cfg.MaxOpenDistance then
				Util.safeTeleport(CFrame.new(ePos + cfg.TeleportOffset))
			end
		end

		local ok, res = Util.callRemote(remote, targetName, qty)
		Util.log(cfg.Debug, "[AutoEgg]", "open", targetName, "x" .. tostring(qty), "| money:", money, "| cost:", totalCost, "| ok:", ok, "| res:", res)
		if cfg.AutoClick and ok and res ~= false then
			Egg.autoClickBurst(eggInst)
		end
		return ok, res
	end

	function Egg.openMulti(eggOrList, count)
		if State.Destroyed then
			return false, {}
		end
		local targets = {}
		if type(eggOrList) == "table" then
			for _, name in eggOrList do
				if name and tostring(name) ~= "" then
					table.insert(targets, tostring(name))
				end
			end
		elseif type(eggOrList) == "string" and eggOrList ~= "" then
			table.insert(targets, eggOrList)
		elseif #cfg.EggList > 0 then
			for _, name in cfg.EggList do
				if name and tostring(name) ~= "" then
					table.insert(targets, tostring(name))
				end
			end
		elseif cfg.OpenAllTagged then
			targets = Egg.getTaggedNames()
		else
			local name = cfg.EggName
			if not name or name == "" then
				local _, nearest = Egg.find(nil)
				name = nearest
			end
			if name and name ~= "" then
				table.insert(targets, name)
			end
		end

		local results, anyOk = {}, false
		for i, name in targets do
			if State.Destroyed then
				break
			end
			local ok, res = Egg.openOnce(name, count or cfg.OpenCount)
			results[name] = { ok = ok, result = res }
			if ok then
				anyOk = true
			end
			if i < #targets and cfg.MultiEggDelay > 0 then
				task.wait(cfg.MultiEggDelay)
			end
		end
		return anyOk, results
	end

	function Egg.setTarget(name, count)
		if name ~= nil then
			cfg.EggName = name
		end
		if count ~= nil then
			cfg.OpenCount = math.max(1, math.floor(tonumber(count) or cfg.OpenCount))
		end
	end

	function Egg.setList(list, count)
		if type(list) == "table" then
			cfg.EggList = list
		end
		if count ~= nil then
			cfg.OpenCount = math.max(1, math.floor(tonumber(count) or cfg.OpenCount))
		end
	end

	Egg.Worker = Util.createWorker("AutoEgg", function(worker)
		Egg.initWatchers()
		if not Util.getRemote("Eggs_RequestPurchase", 10) then
			if not State.Destroyed then
				warn("[AutoEgg] Eggs_RequestPurchase missing — auto-egg disabled.")
			end
			worker.Running = false
			return
		end
		print("[AutoEgg] loaded | egg:", tostring(cfg.EggName), "| count:", cfg.OpenCount, "| toggle:", cfg.ToggleKey.Name)
		while not State.Destroyed and worker.Running do
			Egg.openMulti(nil, cfg.OpenCount)
			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- AUTO OPEN WORLD / ZONE ("Zone" TAG + Zones_RequestPurchase)
-- ============================================================================
local Zone = {}
do
	local cfg = Config.AutoZone

	local function registerZone(inst)
		if inst and inst.Parent then
			local name = Util.readAttrOrName(inst, cfg.NameAttrs, false)
			if name then
				Cache.Zones[inst] = name
			end
		end
	end

	function Zone.initWatchers()
		if State.Watchers.Zone then
			return
		end
		State.Watchers.Zone = true
		Util.watchTags(cfg.Tags, registerZone, function(i)
			Cache.Zones[i] = nil
		end)
		local things = workspace:FindFirstChild("__THINGS")
		Util.watchFolder((things and things:FindFirstChild("Zones")) or workspace:FindFirstChild("Zones"), registerZone, function(i)
			Cache.Zones[i] = nil
		end)
	end

	function Zone.findByName(zoneName)
		local want = zoneName:lower()
		for inst, name in Cache.Zones do
			if not inst or inst.Parent == nil then
				Cache.Zones[inst] = nil
			elseif name:lower() == want or inst.Name:lower() == want then
				return inst
			end
		end
		return nil
	end

	function Zone.isUnlocked(inst, zoneName)
		if zoneName and Cache.PurchasedZones[zoneName] then
			return true
		end
		if inst then
			for _, attr in cfg.UnlockedAttrs do
				if inst:GetAttribute(attr) == true then
					return true
				end
			end
		end
		return false
	end

	local function readOrder(inst)
		for _, attr in cfg.OrderAttrs do
			local v = tonumber(inst:GetAttribute(attr))
			if v then
				return v
			end
		end
		return tonumber(tostring(inst.Name):match("^(%d+)")) or math.huge
	end

	local function getLockedCandidates()
		Zone.initWatchers()
		local list = {}
		if #cfg.ZoneList > 0 then
			for i, name in cfg.ZoneList do
				local zName = tostring(name)
				local inst = Zone.findByName(zName)
				if not (cfg.SkipUnlocked and Zone.isUnlocked(inst, zName)) then
					table.insert(list, { name = zName, inst = inst, order = i, cost = Currency.readCost(inst, cfg.CostAttrs) })
				end
			end
			return list
		end

		local seen = {}
		for inst, name in Cache.Zones do
			if not inst or inst.Parent == nil then
				Cache.Zones[inst] = nil
			elseif not seen[name] and not (cfg.SkipUnlocked and Zone.isUnlocked(inst, name)) then
				seen[name] = true
				table.insert(list, { name = name, inst = inst, order = readOrder(inst), cost = Currency.readCost(inst, cfg.CostAttrs) })
			end
		end

		table.sort(list, function(a, b)
			if a.order ~= b.order then
				return a.order < b.order
			end
			local ca, cb = a.cost or math.huge, b.cost or math.huge
			return if ca ~= cb then ca < cb else a.name < b.name
		end)
		return list
	end

	function Zone.buyOnce(zoneName)
		if State.Destroyed or not zoneName or zoneName == "" then
			return false, "invalid zone"
		end
		local remote = Util.getRemote("Zones_RequestPurchase", 10)
		if not remote then
			return false, "Zones_RequestPurchase missing"
		end
		local ok, res = Util.callRemote(remote, zoneName)
		if ok and res == true then
			Cache.PurchasedZones[zoneName] = true
		end
		return ok, res
	end

	local lastBestZoneOrder = -1

	local function getSaveUnlockedZones()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local saveMod = client and client:FindFirstChild("Save")
		if saveMod and saveMod:IsA("ModuleScript") then
			local okReq, Save = pcall(require, saveMod)
			if okReq and type(Save) == "table" and type(Save.Get) == "function" then
				local okGet, data = pcall(Save.Get)
				if okGet and type(data) == "table" and type(data.UnlockedZones) == "table" then
					return data.UnlockedZones
				end
			end
		end
		return nil
	end

	local function isInActiveInstance()
		local things = workspace:FindFirstChild("__THINGS")
		local container = (things and things:FindFirstChild("__INSTANCE_CONTAINER")) or workspace:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		if active and #active:GetChildren() > 0 then
			return true
		end
		return false
	end

	local function resolveZoneFarmPos(zoneInst)
		if not zoneInst then
			return nil
		end
		local interact = zoneInst:FindFirstChild("INTERACT")
		if interact then
			local spawns = interact:FindFirstChild("BREAKABLE_SPAWNS")
			local main = spawns and (spawns:FindFirstChild("Main") or spawns:FindFirstChildWhichIsA("BasePart"))
			if main and main:IsA("BasePart") then
				return main.Position
			end
			local bz = interact:FindFirstChild("BREAK_ZONES")
			local bzPart = bz and bz:FindFirstChildWhichIsA("BasePart", true)
			if bzPart then
				return bzPart.Position
			end
		end
		local persistent = zoneInst:FindFirstChild("PERSISTENT")
		local tp = persistent and persistent:FindFirstChild("Teleport")
		if tp and tp:IsA("BasePart") then
			return tp.Position
		end
		return Util.getInstancePosition(zoneInst)
	end

	function Zone.getBestUnlockedZone()
		Zone.initWatchers()
		local saveUnlocked = getSaveUnlockedZones()
		local bestInst, bestName, bestOrder, bestPos = nil, nil, -1, nil

		local function consider(inst, name)
			if not inst or inst.Parent == nil then
				return
			end
			local cleanName = name or inst.Name
			local stripped = string.match(cleanName, "|%s*(.+)$") or cleanName
			local unlocked = Zone.isUnlocked(inst, cleanName)
				or Zone.isUnlocked(inst, stripped)
				or (saveUnlocked ~= nil and (saveUnlocked[cleanName] == true or saveUnlocked[stripped] == true))
			if not unlocked then
				return
			end
			local ord = readOrder(inst)
			if ord == math.huge then
				ord = tonumber(tostring(cleanName):match("(%d+)")) or 0
			end
			if ord > bestOrder then
				local pos = resolveZoneFarmPos(inst)
				if pos then
					bestInst, bestName, bestOrder, bestPos = inst, stripped, ord, pos
				end
			end
		end

		for inst, name in Cache.Zones do
			consider(inst, name)
		end

		local mapFolder = workspace:FindFirstChild("Map") or workspace:FindFirstChild("Map2") or workspace:FindFirstChild("Map3")
		if mapFolder then
			for _, child in mapFolder:GetChildren() do
				consider(child, child.Name)
			end
		end

		return bestInst, bestName, bestOrder, bestPos
	end

	function Zone.teleportToBestZone(force)
		if State.Destroyed then
			return false, "destroyed"
		end
		local _, bestName, bestOrder, farmPos = Zone.getBestUnlockedZone()
		if not farmPos then
			return false, "no unlocked zone found"
		end

		local rootPos = Util.getRootPosition()
		local dist = if rootPos then (rootPos - farmPos).Magnitude else math.huge
		local shouldTp = force == true or bestOrder > lastBestZoneOrder or dist > (cfg.BestZoneMaxDistance or 85)
		if not shouldTp then
			return false, "already in best zone"
		end

		lastBestZoneOrder = bestOrder
		local cf = CFrame.new(farmPos + cfg.TeleportOffset)
		State.FarmAnchor = cf
		local ok = Util.safeTeleport(cf)
		if ok then
			UI.setStatus("Farming Best Zone: " .. tostring(bestName), "Break, Collect & Unlock Next Zone")
			Util.log(cfg.Debug, "[AutoZone]", "teleported to best zone:", bestName, "(#" .. tostring(bestOrder) .. ")")
		end
		return ok, bestName
	end

	Zone.Worker = Util.createWorker("AutoZone", function(worker)
		Zone.initWatchers()
		local remote = Util.getRemote("Zones_RequestPurchase", 10)
		if State.Destroyed or not remote then
			if not State.Destroyed then
				warn("[AutoZone] Zones_RequestPurchase missing — auto-zone disabled.")
			end
			worker.Running = false
			return
		end
		print("[AutoZone] loaded | toggle:", cfg.ToggleKey.Name)

		while not State.Destroyed and worker.Running do
			for _, entry in getLockedCandidates() do
				if State.Destroyed or not worker.Running then
					break
				end
				local canAfford, money = Currency.hasEnough(entry.cost, 0)
				if not canAfford then
					break
				end
				local ok, res = Util.callRemote(remote, entry.name)
				Util.log(cfg.Debug, "[AutoZone]", "buy", entry.name, "| money:", money, "| cost:", entry.cost, "| ok:", ok, "| res:", res)
				if ok and res == true then
					Cache.PurchasedZones[entry.name] = true
					print("[AutoZone] unlocked:", entry.name)
					if cfg.TeleportOnUnlock and entry.inst then
						local pos = resolveZoneFarmPos(entry.inst)
						if pos then
							local cf = CFrame.new(pos + cfg.TeleportOffset)
							State.FarmAnchor = cf
							Util.safeTeleport(cf)
							UI.setStatus("Farming New Zone: " .. tostring(entry.name), "Break, Collect & Unlock Next Zone")
						end
					end
				else
					break
				end
			end

			if cfg.AutoTeleportBestZone and not isInActiveInstance() then
				Zone.teleportToBestZone(false)
			end
			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- AUTO HOVERBOARD ("Hoverboards" TAG + TRAVEL SPEED)
-- ============================================================================
local Hoverboard = {}
do
	local cfg = Config.AutoHoverboard

	function Hoverboard.initWatchers()
		if State.Watchers.Hoverboard then
			return
		end
		State.Watchers.Hoverboard = true
		Util.watchTags(cfg.Tags, function(inst)
			if inst and inst.Parent then
				local name = Util.readAttrOrName(inst, cfg.NameAttrs, false)
				if name then
					Cache.Hoverboards[inst] = name
				end
			end
		end, function(inst)
			Cache.Hoverboards[inst] = nil
		end)
	end

	local function isActiveForPlayer()
		local lp = Players.LocalPlayer
		local char = lp and lp.Character
		for inst in Cache.Hoverboards do
			if not inst or inst.Parent == nil then
				Cache.Hoverboards[inst] = nil
			else
				if char and inst:IsDescendantOf(char) then
					return true
				end
				if lp then
					local owner = inst:GetAttribute("Owner") or inst:GetAttribute("Player") or inst:GetAttribute("UserId")
					if owner == lp.Name or owner == lp.UserId or tostring(owner) == tostring(lp.UserId) then
						return true
					end
				end
			end
		end
		return State.HoverboardEquipped
	end

	function Hoverboard.equip(boardName)
		if State.Destroyed then
			return false
		end
		Hoverboard.initWatchers()
		local now = os.clock()
		if now - State.Timers.LastHoverboard < cfg.Cooldown then
			return false
		end
		local remote = Util.getRemote(cfg.EquipRemoteName, 0)
		if not remote then
			return false
		end

		local arg = boardName
		if not arg or arg == "" then
			if #cfg.EquipArgs > 0 then
				arg = cfg.EquipArgs[1]
			else
				for inst, name in Cache.Hoverboards do
					if inst and inst.Parent and name ~= "" then
						arg = name
						break
					end
				end
			end
		end

		State.Timers.LastHoverboard = now
		local ok = if arg then Util.callRemote(remote, arg) else Util.callRemote(remote)
		if ok then
			State.HoverboardEquipped = true
			Util.log(cfg.Debug, "[AutoHoverboard]", "equipped", arg or "(default)")
		end
		return ok
	end

	function Hoverboard.unequip()
		if State.Destroyed then
			return false
		end
		local now = os.clock()
		if now - State.Timers.LastHoverboard < cfg.Cooldown then
			return false
		end
		local remote = Util.getRemote(cfg.UnequipRemoteName, 0)
		if not remote then
			return false
		end

		State.Timers.LastHoverboard = now
		local ok = Util.callRemote(remote)
		if ok then
			State.HoverboardEquipped = false
			Util.log(cfg.Debug, "[AutoHoverboard]", "unequipped")
		end
		return ok
	end

	Hoverboard.Worker = Util.createWorker("AutoHoverboard", function(worker)
		Hoverboard.initWatchers()
		local unequipRemote = Util.getRemote(cfg.UnequipRemoteName, 10)
		local equipRemote = Util.getRemote(cfg.EquipRemoteName, 0)
		if State.Destroyed or (not unequipRemote and not equipRemote) then
			if not State.Destroyed then
				warn("[AutoHoverboard] hoverboard remotes not found — disabled.")
			end
			worker.Running = false
			return
		end
		print("[AutoHoverboard] loaded | toggle:", cfg.ToggleKey.Name)

		local idleSince = nil
		while not State.Destroyed and worker.Running do
			task.wait(cfg.CheckInterval)
			if State.Destroyed or not worker.Running then
				break
			end
			local lp = Players.LocalPlayer
			local char = lp and lp.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = Util.getRootPart()

			if hum and root then
				local horizSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
				local moving = hum.MoveDirection.Magnitude > 0.1 or horizSpeed > 4
				local equippedNow = isActiveForPlayer()

				if moving then
					idleSince = nil
					if cfg.EquipOnMove and not equippedNow then
						Hoverboard.equip()
					end
				else
					local now = os.clock()
					if not idleSince then
						idleSince = now
					elseif cfg.UnequipWhenIdle and equippedNow and (now - idleSince) >= cfg.IdleUnequipDelay then
						Hoverboard.unequip()
					end
				end
			end
		end
	end)
end

-- ============================================================================
-- AUTO OBBY & INSTANCE CHESTS ("InstanceChests" TAG + InstanceChests_Claim)
-- ============================================================================
local Obby = {}
do
	local cfg = Config.AutoObby

	local function registerChest(inst)
		if not inst or not inst.Parent then
			return
		end
		local chestId = Util.readAttrOrName(inst, cfg.ChestIdAttrs, false)
		if not chestId then
			return
		end
		local instName = nil
		for _, attr in cfg.InstanceAttrs do
			local v = inst:GetAttribute(attr)
			if v ~= nil and tostring(v) ~= "" then
				instName = tostring(v)
				break
			end
		end
		if not instName then
			local cur = inst.Parent
			while cur and cur ~= workspace do
				if string.find(cur.Name:lower(), "obby", 1, true) then
					instName = cur.Name
					break
				end
				cur = cur.Parent
			end
		end
		Cache.InstanceChests[inst] = { chestId = chestId, instanceName = instName or cfg.DefaultInstance }
	end

	function Obby.initWatchers()
		if State.Watchers.Obby then
			return
		end
		State.Watchers.Obby = true
		Util.watchTags(cfg.ChestTags, registerChest, function(i)
			Cache.InstanceChests[i] = nil
		end)
	end

	local function findContainer(instanceName)
		local target = (instanceName or cfg.DefaultInstance):lower()
		local things = workspace:FindFirstChild("__THINGS")
		for _, root in {
			things and things:FindFirstChild("Instances") or nil,
			things and things:FindFirstChild("__INSTANCE_CONTAINER") or nil,
			workspace:FindFirstChild("__INSTANCE_CONTAINER"),
			workspace:FindFirstChild("Instances"),
			workspace,
		} do
			if root then
				for _, child in root:GetChildren() do
					if child.Name:lower() == target then
						return child
					end
				end
			end
		end
		return nil
	end

	function Obby.join(instanceName)
		if State.Destroyed then
			return false
		end
		local name = instanceName or cfg.DefaultInstance
		if cfg.JoinRemoteName then
			local joinRemote = Util.getRemote(cfg.JoinRemoteName, 0)
			if joinRemote and Util.callRemote(joinRemote, name) then
				return true
			end
		end
		local container = findContainer(name)
		if container then
			local portal = container:FindFirstChild("Enter", true)
				or container:FindFirstChild("Entrance", true)
				or container:FindFirstChild("Portal", true)
				or container:FindFirstChild("Teleport", true)
			if portal and portal:IsA("BasePart") then
				return Util.touchPart(portal, cfg.TeleportOffset)
			end
			local pos = Util.getInstancePosition(container)
			if pos then
				return Util.safeTeleport(CFrame.new(pos + cfg.TeleportOffset))
			end
		end
		return false
	end

	function Obby.claimChest(chestId, instanceName, chestInst)
		if State.Destroyed or not chestId or chestId == "" then
			return false, "invalid chestId"
		end
		local instName = instanceName or cfg.DefaultInstance
		local key = instName .. "::" .. chestId
		local last = Cache.ClaimedChests[key]
		if last and (cfg.ReclaimCooldown <= 0 or (os.clock() - last) < cfg.ReclaimCooldown) then
			return false, "cooldown"
		end

		if cfg.TeleportToChest and chestInst and chestInst.Parent then
			local pos = Util.getInstancePosition(chestInst)
			if pos then
				Util.safeTeleport(CFrame.new(pos + cfg.TeleportOffset))
				task.wait(0.15)
			end
		end

		local remote = Util.getRemote(cfg.ClaimRemoteName, 10)
		if not remote then
			return false, "InstanceChests_Claim missing"
		end
		local ok, res = Util.callRemote(remote, chestId, instName)
		if ok then
			Cache.ClaimedChests[key] = os.clock()
			Util.log(cfg.Debug, "[AutoObby]", "claimed", chestId, "in", instName, "| res:", res)
		end
		return ok, res
	end

	function Obby.complete(instanceName)
		if State.Destroyed then
			return false
		end
		Obby.initWatchers()
		local target = instanceName or cfg.DefaultInstance
		local root = Util.getRootPart()
		if root and not State.FarmAnchor then
			State.FarmAnchor = root.CFrame
		end

		if cfg.AutoJoin then
			Obby.join(target)
			task.wait(cfg.StageDelay)
		end

		local container = findContainer(target)
		if container then
			local checkpoints, goalPart = {}, nil
			for _, desc in container:GetDescendants() do
				if desc:IsA("BasePart") then
					local lower = desc.Name:lower()
					if string.find(lower, "goal", 1, true) or string.find(lower, "finish", 1, true) or string.find(lower, "end", 1, true) then
						goalPart = desc
					elseif string.find(lower, "checkpoint", 1, true) or string.find(lower, "stage", 1, true) then
						table.insert(checkpoints, { part = desc, order = tonumber(desc.Name:match("%d+")) or math.huge })
					end
				end
			end
			table.sort(checkpoints, function(a, b)
				return a.order < b.order
			end)
			for _, cp in checkpoints do
				if State.Destroyed then
					return false
				end
				Util.touchPart(cp.part, cfg.TeleportOffset)
				task.wait(cfg.StageDelay)
			end
			if goalPart and not State.Destroyed then
				Util.touchPart(goalPart, cfg.TeleportOffset)
				task.wait(cfg.StageDelay)
			end
		end

		local claimedAny = false
		for inst, meta in Cache.InstanceChests do
			if State.Destroyed then
				return false
			end
			if not inst or inst.Parent == nil then
				Cache.InstanceChests[inst] = nil
			elseif meta.instanceName:lower() == target:lower() then
				if Obby.claimChest(meta.chestId, meta.instanceName, inst) then
					claimedAny = true
				end
				task.wait(0.2)
			end
		end

		if cfg.ReturnToFarm and State.FarmAnchor and not State.Destroyed then
			Util.safeTeleport(State.FarmAnchor)
		end
		return claimedAny
	end

	Obby.Worker = Util.createWorker("AutoObby", function(worker)
		Obby.initWatchers()
		print("[AutoObby] loaded | instance:", cfg.DefaultInstance, "| toggle:", cfg.ToggleKey.Name)
		while not State.Destroyed and worker.Running do
			Obby.complete(cfg.DefaultInstance)
			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- AUTO BUY ENCHANT (Vending: Request First Funds + VendingMachines_Purchase)
-- ============================================================================
local Enchant = {}
do
	local cfg = Config.AutoEnchant

	local function findMachine(name)
		local target = (name or ""):lower()
		local things = workspace:FindFirstChild("__THINGS")
		for _, root in {
			things and things:FindFirstChild("VendingMachines") or nil,
			workspace:FindFirstChild("VendingMachines"),
			things,
			workspace,
		} do
			if root then
				for _, child in root:GetChildren() do
					if child.Name:lower() == target then
						return child
					end
				end
			end
		end
		return nil
	end

	function Enchant.buyOnce(machineName, amount)
		if State.Destroyed then
			return false, "destroyed"
		end
		local target = machineName or cfg.Machines[1]
		if not target or target == "" then
			return false, "invalid machine"
		end
		local qty = tonumber(amount or cfg.BuyAmount) or 1
		local unitCost = Currency.readCost(findMachine(target), cfg.CostAttrs)
		local totalCost = if unitCost then unitCost * qty else nil
		local canAfford, money = Currency.hasEnough(totalCost, cfg.MinMoney)
		if not canAfford then
			return false, "not enough money"
		end

		if cfg.RequestFirstFunds then
			local firstFunds = Util.getRemote(cfg.FirstFundsRemoteName, 0)
			if firstFunds then
				Util.callRemote(firstFunds, target)
			end
		end
		local purchase = Util.getRemote(cfg.PurchaseRemoteName, 10)
		if not purchase then
			return false, "VendingMachines_Purchase missing"
		end
		local ok, res = Util.callRemote(purchase, target, qty)
		Util.log(cfg.Debug, "[AutoEnchant]", "buy", target, "x" .. tostring(qty), "| money:", money, "| ok:", ok, "| res:", res)
		return ok, res
	end

	Enchant.Worker = Util.createWorker("AutoEnchant", function(worker)
		if not Util.getRemote(cfg.PurchaseRemoteName, 10) then
			if not State.Destroyed then
				warn("[AutoEnchant] VendingMachines_Purchase missing — disabled.")
			end
			worker.Running = false
			return
		end
		print("[AutoEnchant] loaded | toggle:", cfg.ToggleKey.Name)
		while not State.Destroyed and worker.Running do
			for _, name in cfg.Machines do
				if State.Destroyed or not worker.Running then
					break
				end
				Enchant.buyOnce(name, cfg.BuyAmount)
			end
			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- FREE-ONLY EXCLUSIVE SHOP AUTO-CLAIM (NO PAID ROBUX)
-- ============================================================================
local FreeShop = {}
do
	local cfg = Config.AutoFreeShop

	function FreeShop.claimOnce(packName)
		if State.Destroyed then
			return false, "destroyed"
		end
		local seen = Util.getRemote(cfg.SeenRemoteName, 0)
		if seen then
			Util.callRemote(seen)
		end
		local claimFree = Util.getRemote(cfg.ClaimFreeRemoteName, 10)
		if not claimFree then
			return false, "ForeverPacks: Claim Free missing"
		end
		local pack = packName or cfg.PackNames[1] or "Default"
		local ok, res = Util.callRemote(claimFree, pack)
		Util.log(cfg.Debug, "[AutoFreeShop]", "claim free", pack, "| ok:", ok, "| res:", res)
		return ok, res
	end

	FreeShop.Worker = Util.createWorker("AutoFreeShop", function(worker)
		if not Util.getRemote(cfg.ClaimFreeRemoteName, 10) then
			if not State.Destroyed then
				warn("[AutoFreeShop] ForeverPacks: Claim Free missing — disabled.")
			end
			worker.Running = false
			return
		end
		print("[AutoFreeShop] loaded | toggle:", cfg.ToggleKey.Name)
		while not State.Destroyed and worker.Running do
			for _, pack in cfg.PackNames do
				if State.Destroyed or not worker.Running then
					break
				end
				FreeShop.claimOnce(pack)
			end
			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- CHRISTMAS RNG (AUTO UPGRADE EW_Allocate + AUTO ROLL QW_Tick + VISUALS OFF)
-- ============================================================================
local ChristmasRng = {}
do
	local cfg = Config.ChristmasRng

	function ChristmasRng.getCurrency()
		Currency.initWatchers()
		local best = nil
		for inst in Cache.Currencies do
			if not inst or inst.Parent == nil then
				Cache.Currencies[inst] = nil
			else
				local lower = inst.Name:lower()
				for _, kw in cfg.EventCurrencyKeywords do
					if string.find(lower, kw, 1, true) then
						local v = Currency.readInstance(inst)
						if v and (best == nil or v > best) then
							best = v
						end
						break
					end
				end
			end
		end
		return if best ~= nil then best else Currency.getMoney()
	end

	local function hasEnoughEventCurrency(requiredCost)
		local val = ChristmasRng.getCurrency()
		local threshold = math.max(tonumber(requiredCost) or 0, tonumber(cfg.MinCurrency) or 0)
		if val ~= nil then
			return (if threshold > 0 then val >= threshold else val > 0), val
		end
		return true, nil
	end

	local function registerEventUpgrade(inst)
		if not inst or not inst.Parent then
			return
		end
		local slot = tonumber(inst:GetAttribute("Id") or inst:GetAttribute("ID") or inst:GetAttribute("UpgradeId") or inst:GetAttribute("Index") or inst.Name:match("%d+"))
		if slot then
			Cache.EventUpgrades[inst] = slot
		end
	end

	function ChristmasRng.initUpgradeWatchers()
		if State.Watchers.EventUpgrade then
			return
		end
		State.Watchers.EventUpgrade = true
		Util.watchTags(cfg.UpgradeTags, registerEventUpgrade, function(i)
			Cache.EventUpgrades[i] = nil
		end)
	end

	local function getUpgradePriority(labelText)
		if not labelText or labelText == "" or type(cfg.UpgradePriority) ~= "table" then
			return 99
		end
		local lower = labelText:lower()
		for prio, keywords in cfg.UpgradePriority do
			if type(keywords) == "table" then
				for _, kw in keywords do
					if string.find(lower, kw:lower(), 1, true) then
						return prio
					end
				end
			elseif type(keywords) == "string" then
				if string.find(lower, keywords:lower(), 1, true) then
					return prio
				end
			end
		end
		return 99
	end

	local function readUpgradeLabel(inst)
		local parts = { inst.Name }
		for _, attr in { "DisplayName", "Title", "UpgradeName", "Name", "Upgrade", "Description" } do
			local v = inst:GetAttribute(attr)
			if v ~= nil and tostring(v) ~= "" then
				table.insert(parts, tostring(v))
			end
		end
		for _, desc in inst:GetDescendants() do
			if desc:IsA("TextLabel") or desc:IsA("TextButton") then
				if desc.Text ~= "" then
					table.insert(parts, desc.Text)
				end
			end
		end
		return table.concat(parts, " ")
	end

	local function getUpgradeTargets()
		ChristmasRng.initUpgradeWatchers()
		local bySlot = {}
		local list = {}

		for inst, slot in Cache.EventUpgrades do
			if not inst or inst.Parent == nil then
				Cache.EventUpgrades[inst] = nil
			elseif not bySlot[slot] then
				bySlot[slot] = true
				local label = readUpgradeLabel(inst)
				table.insert(list, {
					slot = slot,
					cost = Currency.readCost(inst, cfg.UpgradeCostAttrs),
					priority = getUpgradePriority(label),
					label = label,
				})
			end
		end

		if #list == 0 then
			for _, id in cfg.UpgradeIds do
				local slot = tonumber(id)
				if slot then
					table.insert(list, {
						slot = slot,
						cost = nil,
						priority = 99,
						label = tostring(slot),
					})
				end
			end
		end

		table.sort(list, function(a, b)
			if a.priority ~= b.priority then
				return a.priority < b.priority
			end
			local ca, cb = a.cost or math.huge, b.cost or math.huge
			return if ca ~= cb then ca < cb else a.slot < b.slot
		end)
		return list
	end

	function ChristmasRng.upgradeOnce(upgradeId, knownCost)
		if State.Destroyed then
			return false, "destroyed"
		end
		local slot = tonumber(upgradeId)
		if not slot then
			return false, "invalid upgradeId"
		end
		local canAfford, val = hasEnoughEventCurrency(knownCost)
		if not canAfford then
			return false, "not enough currency"
		end
		local remote = Util.getRemote(cfg.RemoteName, 10)
		if not remote then
			return false, "Instancing_InvokeCustomFromClient missing"
		end
		local ok, res = Util.callRemote(remote, cfg.InstanceName, cfg.ActionName, slot)
		Util.log(cfg.Debug, "[AutoChristmasRng]", "allocate", slot, "| currency:", val, "| cost:", knownCost, "| ok:", ok, "| res:", res)
		return ok, res
	end

	function ChristmasRng.setUpgrades(idList)
		if type(idList) == "table" then
			cfg.UpgradeIds = idList
		end
	end

	ChristmasRng.UpgradeWorker = Util.createWorker("AutoChristmasRng", function(worker)
		Currency.initWatchers()
		ChristmasRng.initUpgradeWatchers()
		if not Util.getRemote(cfg.RemoteName, 10) then
			if not State.Destroyed then
				warn("[AutoChristmasRng] Instancing_InvokeCustomFromClient missing — disabled.")
			end
			worker.Running = false
			return
		end
		print("[AutoChristmasRng] loaded | toggle:", cfg.ToggleKey.Name)
		while not State.Destroyed and worker.Running do
			if hasEnoughEventCurrency(0) then
				local targets = getUpgradeTargets()
				local bought = 0
				for _, entry in targets do
					if State.Destroyed or not worker.Running or bought >= cfg.MaxBuyAllPerPass then
						break
					end
					-- Keep buying while affordable and server accepts (buy-all)
					while not State.Destroyed and worker.Running and bought < cfg.MaxBuyAllPerPass do
						local ok, res = ChristmasRng.upgradeOnce(entry.slot, entry.cost)
						bought += 1
						if cfg.UpgradeDelay > 0 then
							task.wait(cfg.UpgradeDelay)
						end
						if not ok or res == false or res == nil then
							break
						end
					end
				end
			end
			task.wait(cfg.Interval)
		end
	end)

	-- Reversible roll-visual suppression
	local function isRollGui(inst)
		if not inst or inst == UI.ScreenGui or inst.Name == Config.Overlay.GuiName then
			return false
		end
		local lower = inst.Name:lower()
		for _, kw in cfg.RollVisualKeywords do
			if string.find(lower, kw, 1, true) then
				return true
			end
		end
		return false
	end

	local function suppressGui(inst)
		if not State.RollVisualsDisabled or not inst or not inst.Parent then
			return
		end
		if inst:IsA("ScreenGui") and isRollGui(inst) then
			if Cache.SuppressedGuis[inst] == nil then
				Cache.SuppressedGuis[inst] = inst.Enabled
			end
			pcall(function()
				inst.Enabled = false
			end)
		elseif inst:IsA("GuiObject") and isRollGui(inst) then
			if Cache.SuppressedGuis[inst] == nil then
				Cache.SuppressedGuis[inst] = inst.Visible
			end
			pcall(function()
				inst.Visible = false
			end)
		end
	end

	function ChristmasRng.restoreVisuals()
		for _, conn in State.RollVisualConns do
			if conn.Connected then
				conn:Disconnect()
			end
		end
		table.clear(State.RollVisualConns)

		for inst, prev in Cache.SuppressedGuis do
			if inst and inst.Parent then
				pcall(function()
					if inst:IsA("ScreenGui") then
						inst.Enabled = prev
					elseif inst:IsA("GuiObject") then
						inst.Visible = prev
					end
				end)
			end
		end
		table.clear(Cache.SuppressedGuis)
	end

	function ChristmasRng.setVisualsDisabled(disabled)
		State.RollVisualsDisabled = disabled and true or false
		cfg.DisableRollVisuals = State.RollVisualsDisabled
		if not State.RollVisualsDisabled then
			ChristmasRng.restoreVisuals()
			return
		end

		for _, conn in State.RollVisualConns do
			if conn.Connected then
				conn:Disconnect()
			end
		end
		table.clear(State.RollVisualConns)

		local lp = Players.LocalPlayer
		local playerGui = lp and lp:FindFirstChild("PlayerGui")
		if playerGui then
			for _, child in playerGui:GetChildren() do
				suppressGui(child)
				if child:IsA("ScreenGui") and child ~= UI.ScreenGui then
					for _, sub in child:GetChildren() do
						suppressGui(sub)
					end
				end
			end
			table.insert(State.RollVisualConns, playerGui.ChildAdded:Connect(function(c)
				if State.RollVisualsDisabled and not State.Destroyed then
					suppressGui(c)
				end
			end))
			table.insert(State.RollVisualConns, playerGui.DescendantAdded:Connect(function(d)
				if State.RollVisualsDisabled and not State.Destroyed and (d:IsA("ScreenGui") or d:IsA("GuiObject")) then
					suppressGui(d)
				end
			end))
		end

		local cam = workspace.CurrentCamera
		if cam then
			if cam.CameraType == Enum.CameraType.Scriptable then
				pcall(function()
					cam.CameraType = Enum.CameraType.Custom
				end)
			end
			table.insert(State.RollVisualConns, cam:GetPropertyChangedSignal("CameraType"):Connect(function()
				if State.RollVisualsDisabled and not State.Destroyed and cam.CameraType == Enum.CameraType.Scriptable then
					pcall(function()
						cam.CameraType = Enum.CameraType.Custom
					end)
				end
			end))
		end
	end

	function ChristmasRng.findRollButton()
		local lp = Players.LocalPlayer
		local playerGui = lp and lp:FindFirstChild("PlayerGui")
		if not playerGui then
			return nil
		end
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") and desc.Visible and not desc:IsDescendantOf(UI.ScreenGui) then
				local nameLower = desc.Name:lower()
				if nameLower == "roll" or nameLower == "rollbutton" or nameLower == "rollbtn" then
					return desc
				end
				if desc:IsA("TextButton") then
					local txt = desc.Text:lower():gsub("%s+", "")
					if txt == "roll!" or txt == "roll" then
						return desc
					end
				end
				for _, child in desc:GetChildren() do
					if child:IsA("TextLabel") then
						local txt = child.Text:lower():gsub("%s+", "")
						if txt == "roll!" or txt == "roll" then
							return desc
						end
					end
				end
			end
		end
		return nil
	end

	function ChristmasRng.clickRollButton()
		local btn = ChristmasRng.findRollButton()
		if btn then
			return Util.clickGuiButton(btn)
		end
		return false
	end

	function ChristmasRng.rollOnce()
		if State.Destroyed then
			return false, "destroyed"
		end
		local remote = Util.getRemote(cfg.RollRemoteName, 10)
		if not remote then
			return false, "QW_Tick missing"
		end
		return Util.callRemote(remote)
	end

	ChristmasRng.RollWorker = Util.createWorker("AutoChristmasRoll", function(worker)
		if cfg.DisableRollVisuals then
			ChristmasRng.setVisualsDisabled(true)
		end
		local remote = Util.getRemote(cfg.RollRemoteName, 10)
		if State.Destroyed or not remote then
			if not State.Destroyed then
				warn("[AutoChristmasRoll] QW_Tick missing — disabled.")
			end
			worker.Running = false
			return
		end
		print("[AutoChristmasRoll] loaded | toggle:", cfg.RollToggleKey.Name, "| visualsOff:", cfg.DisableRollVisuals)
		while not State.Destroyed and worker.Running do
			Util.callRemote(remote)
			task.wait(cfg.RollInterval)
		end
	end, function()
		if State.RollVisualsDisabled then
			ChristmasRng.setVisualsDisabled(false)
		end
	end)

	-- ChristmasRNG Instance Zones (InstanceZones_RequestPurchase — dynamic discovery + instant unlock when enough currency)
	local function getSaveUnlockedInstanceZones()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local saveMod = client and client:FindFirstChild("Save")
		if saveMod and saveMod:IsA("ModuleScript") then
			local okReq, Save = pcall(require, saveMod)
			if okReq and type(Save) == "table" and type(Save.Get) == "function" then
				local okGet, data = pcall(Save.Get)
				if okGet and type(data) == "table" then
					for _, field in { "InstanceZones", "UnlockedInstanceZones", "ChristmasRngZones" } do
						local tbl = data[field]
						if type(tbl) == "table" then
							local instTbl = tbl[cfg.InstanceName]
							return if type(instTbl) == "table" then instTbl else tbl
						end
					end
				end
			end
		end
		return nil
	end

	local function isChristmasZoneUnlocked(zoneIndex)
		local key = cfg.InstanceName .. "::" .. tostring(zoneIndex)
		if Cache.PurchasedInstanceZones[key] then
			return true
		end
		local saved = getSaveUnlockedInstanceZones()
		if type(saved) == "table" then
			if saved[zoneIndex] == true or saved[tostring(zoneIndex)] == true then
				Cache.PurchasedInstanceZones[key] = true
				return true
			end
		end
		return false
	end

	local function readChristmasZoneCost(inst)
		local direct = Currency.readCost(inst, Config.AutoZone.CostAttrs)
		if direct and direct > 0 then
			return direct
		end
		for _, desc in inst:GetDescendants() do
			if desc:IsA("TextLabel") or desc:IsA("TextButton") then
				local txt = desc.Text
				if txt ~= "" and not string.find(txt:lower(), "robux", 1, true) and not string.find(txt:lower(), "r$", 1, true) then
					local v = Currency.parseNumber(txt)
					if v and v >= 100 then
						return v
					end
				end
			end
		end
		return nil
	end

	local function getChristmasZoneCandidates()
		local byIndex = {}

		local function registerZone(idx, cost)
			idx = tonumber(idx)
			if not idx or idx < 2 then
				return
			end
			idx = math.floor(idx)
			local parsedCost = if cost ~= nil then tonumber(cost) else nil
			local prev = byIndex[idx]
			if not prev then
				byIndex[idx] = { Index = idx, Cost = parsedCost }
			elseif prev.Cost == nil and parsedCost ~= nil then
				prev.Cost = parsedCost
			end
		end

		-- 1. Active ChristmasRng workspace "Zone"-tagged instances and zone gates
		local things = workspace:FindFirstChild("__THINGS")
		local container = (things and things:FindFirstChild("__INSTANCE_CONTAINER")) or workspace:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		local xmasActive = active and active:FindFirstChild(cfg.InstanceName)
		if xmasActive then
			for _, inst in CollectionService:GetTagged("Zone") do
				if inst and inst.Parent and inst:IsDescendantOf(xmasActive) then
					local idx = inst:GetAttribute("ZoneNumber") or inst:GetAttribute("Zone") or inst:GetAttribute("Index") or inst:GetAttribute("Order") or inst.Name:match("%d+")
					registerZone(idx, readChristmasZoneCost(inst))
				end
			end
			for _, desc in xmasActive:GetDescendants() do
				local nLower = desc.Name:lower()
				if string.find(nLower, "zone", 1, true) or string.find(nLower, "gate", 1, true) or string.find(nLower, "door", 1, true) or string.find(nLower, "buy", 1, true) then
					local idx = desc:GetAttribute("ZoneNumber") or desc:GetAttribute("Zone") or desc:GetAttribute("Index") or desc.Name:match("%d+")
					local cost = readChristmasZoneCost(desc)
					if idx and cost then
						registerZone(idx, cost)
					end
				end
			end
		end

		-- 2. ReplicatedStorage __DIRECTORY.InstanceZones if present
		local dir = ReplicatedStorage:FindFirstChild("__DIRECTORY")
		local instZonesDir = dir and dir:FindFirstChild("InstanceZones")
		if instZonesDir then
			for _, child in instZonesDir:GetChildren() do
				if child:IsA("ModuleScript") and string.find(child.Name:lower(), "christmas", 1, true) then
					local okReq, tbl = pcall(require, child)
					if okReq and type(tbl) == "table" then
						for k, v in tbl do
							if type(v) == "table" then
								local idx = tonumber(v.ZoneNumber or v.Index or v.Zone or k)
								local cost = Currency.parseNumber(v.Cost or v.Price or v.Coins)
								if idx and cost then
									registerZone(idx, cost)
								end
							end
						end
					end
				end
			end
		end

		-- 3. Include configured InstanceZones (e.g. { Index = 2, Cost = 45000 })
		for _, entry in cfg.InstanceZones do
			registerZone(entry.Index, entry.Cost)
		end

		local list = {}
		for _, entry in byIndex do
			if not isChristmasZoneUnlocked(entry.Index) then
				table.insert(list, entry)
			end
		end
		table.sort(list, function(a, b)
			if a.Index ~= b.Index then
				return a.Index < b.Index
			end
			return (a.Cost or math.huge) < (b.Cost or math.huge)
		end)
		return list
	end

	function ChristmasRng.buyZoneOnce(zoneIndex, cost)
		if State.Destroyed then
			return false, "destroyed"
		end
		local idx = tonumber(zoneIndex)
		if not idx then
			return false, "invalid zoneIndex"
		end
		local price = if cost ~= nil then tonumber(cost) else nil
		local key = cfg.InstanceName .. "::" .. tostring(idx)
		if isChristmasZoneUnlocked(idx) then
			return false, "already unlocked"
		end
		local canAfford, val = hasEnoughEventCurrency(price or 0)
		if price and not canAfford then
			return false, "not enough currency"
		end
		local remote = Util.getRemote(cfg.ZoneRemoteName, 10)
		if not remote then
			return false, "InstanceZones_RequestPurchase missing"
		end
		local ok, res, errMsg
		if price ~= nil then
			ok, res, errMsg = Util.callRemote(remote, cfg.InstanceName, idx, price)
		else
			ok, res, errMsg = Util.callRemote(remote, cfg.InstanceName, idx)
		end
		Util.log(cfg.Debug, "[AutoChristmasZone]", "buy zone", idx, "cost", price, "| currency:", val, "| ok:", ok, "| res:", res, "| err:", errMsg)
		if ok and res ~= false and res ~= nil then
			Cache.PurchasedInstanceZones[key] = true
			UI.setStatus("Unlocked ChristmasRNG Zone " .. tostring(idx), "Continue Rolling & Upgrading")
			print("[AutoChristmasZone] unlocked zone", idx, "in", cfg.InstanceName)
			return true, res
		end
		local errLower = tostring(errMsg or res or ""):lower()
		if string.find(errLower, "already", 1, true) or string.find(errLower, "owned", 1, true) or string.find(errLower, "unlocked", 1, true) then
			Cache.PurchasedInstanceZones[key] = true
		end
		return false, res
	end

	ChristmasRng.ZoneWorker = Util.createWorker("AutoChristmasZone", function(worker)
		Currency.initWatchers()
		if not Util.getRemote(cfg.ZoneRemoteName, 10) then
			if not State.Destroyed then
				warn("[AutoChristmasZone] InstanceZones_RequestPurchase missing — disabled.")
			end
			worker.Running = false
			return
		end
		print("[AutoChristmasZone] loaded | toggle:", cfg.ZoneToggleKey.Name)
		local zoneCooldowns = {}
		local lastCurrency = -1

		while not State.Destroyed and worker.Running do
			local cur = ChristmasRng.getCurrency()
			if cur ~= nil and cur > lastCurrency then
				table.clear(zoneCooldowns)
				lastCurrency = cur
			end

			local now = os.clock()
			for _, entry in getChristmasZoneCandidates() do
				if State.Destroyed or not worker.Running then
					break
				end
				if zoneCooldowns[entry.Index] and now < zoneCooldowns[entry.Index] then
					continue
				end
				local liveCur = ChristmasRng.getCurrency()
				if liveCur ~= nil and entry.Cost and liveCur < entry.Cost then
					continue
				end
				local ok = ChristmasRng.buyZoneOnce(entry.Index, entry.Cost)
				if ok then
					table.clear(zoneCooldowns)
					task.wait(0.25)
				else
					zoneCooldowns[entry.Index] = os.clock() + 8.0
				end
			end
			task.wait(math.min(1.5, tonumber(cfg.ZoneInterval) or 1.5))
		end
	end)

	-- Peppermint Factory pet binding (Instancing_InvokeCustomFromClient: "ChristmasRng", "YB_Bind", stationIdx, { petUid })
	local function collectFactoryPetUids()
		local list, seen = {}, {}
		if #cfg.FactoryPetUids > 0 then
			for _, uid in cfg.FactoryPetUids do
				local s = tostring(uid)
				if s ~= "" and not seen[s] then
					seen[s] = true
					table.insert(list, s)
				end
			end
			return list
		end

		-- 1. Try reading owned Pet UIDs from PS99 Save.Get().Inventory.Pet (32-char hex UIDs)
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local saveMod = client and client:FindFirstChild("Save")
		if saveMod and saveMod:IsA("ModuleScript") then
			local okReq, Save = pcall(require, saveMod)
			if okReq and type(Save) == "table" and type(Save.Get) == "function" then
				local okGet, data = pcall(Save.Get)
				local inv = okGet and type(data) == "table" and data.Inventory
				local petInv = type(inv) == "table" and inv.Pet
				if type(petInv) == "table" then
					for uid in petInv do
						local s = tostring(uid)
						if s ~= "" and not seen[s] then
							seen[s] = true
							table.insert(list, s)
						end
					end
				end
			end
		end

		-- 2. Fallback to Cache.Pets UIDs/IDs
		if #list == 0 then
			Break.initWatchers()
			for id, inst in Cache.Pets do
				if inst and inst.Parent then
					local uid = inst:GetAttribute("UID") or inst:GetAttribute("Uid") or id
					local s = tostring(uid)
					if s ~= "" and not seen[s] then
						seen[s] = true
						table.insert(list, s)
					end
				end
			end
		end

		return list
	end

	function ChristmasRng.bindFactoryPet(stationIndex, petUid)
		if State.Destroyed then
			return false, "destroyed"
		end
		local station = tonumber(stationIndex)
		if not station then
			return false, "invalid stationIndex"
		end
		local uid = petUid
		if not uid or uid == "" then
			local uids = collectFactoryPetUids()
			uid = uids[((station - 1) % math.max(1, #uids)) + 1]
		end
		if not uid or uid == "" then
			return false, "no pet UID found"
		end
		local remote = Util.getRemote(cfg.RemoteName, 10)
		if not remote then
			return false, "Instancing_InvokeCustomFromClient missing"
		end
		local ok, res = Util.callRemote(remote, cfg.InstanceName, cfg.FactoryActionName, station, { uid })
		Util.log(cfg.Debug, "[PeppermintFactory]", "bind station", station, "pet", uid, "| ok:", ok, "| res:", res)
		if ok and res ~= false then
			Cache.BoundFactoryStations[station] = uid
		end
		return ok, res
	end

	ChristmasRng.FactoryWorker = Util.createWorker("AutoPeppermintFactory", function(worker)
		if not Util.getRemote(cfg.RemoteName, 10) then
			if not State.Destroyed then
				warn("[PeppermintFactory] Instancing_InvokeCustomFromClient missing — disabled.")
			end
			worker.Running = false
			return
		end
		print("[PeppermintFactory] loaded | toggle:", cfg.FactoryToggleKey.Name)
		while not State.Destroyed and worker.Running do
			local uids = collectFactoryPetUids()
			if #uids > 0 then
				for i, station in cfg.FactoryStations do
					if State.Destroyed or not worker.Running then
						break
					end
					if not Cache.BoundFactoryStations[station] then
						local petUid = uids[((i - 1) % #uids) + 1]
						if petUid then
							ChristmasRng.bindFactoryPet(station, petUid)
							task.wait(0.25)
						end
					end
				end
			end
			task.wait(cfg.FactoryInterval)
		end
	end)

	function ChristmasRng.isEventActive()
		local dir = ReplicatedStorage:FindFirstChild("__DIRECTORY")
		local rngEggs = dir and dir:FindFirstChild("RngEggs")
		if rngEggs and rngEggs:FindFirstChild(cfg.RngEggDirectoryName) then
			return true
		end
		if ChristmasRng.findRollButton() ~= nil then
			return true
		end
		local things = workspace:FindFirstChild("__THINGS")
		local instances = things and things:FindFirstChild("Instances")
		if instances and instances:FindFirstChild(cfg.InstanceName) then
			return true
		end
		local container = (things and things:FindFirstChild("__INSTANCE_CONTAINER")) or workspace:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		if active and active:FindFirstChild(cfg.InstanceName) then
			return true
		end
		return false
	end

	function ChristmasRng.getPetProgress()
		local targetSet, targetList = {}, {}
		for _, petName in cfg.TargetPets do
			if not targetSet[petName] then
				targetSet[petName] = true
				table.insert(targetList, petName)
			end
		end

		-- Also check owned pets from PS99 Save.Get().Inventory.Pet
		local ownedSet = {}
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local saveMod = client and client:FindFirstChild("Save")
		if saveMod and saveMod:IsA("ModuleScript") then
			local okReq, Save = pcall(require, saveMod)
			if okReq and type(Save) == "table" and type(Save.Get) == "function" then
				local okGet, data = pcall(Save.Get)
				local inv = okGet and type(data) == "table" and data.Inventory
				local petInv = type(inv) == "table" and inv.Pet
				if type(petInv) == "table" then
					for _, entry in petInv do
						if type(entry) == "table" and type(entry.id) == "string" then
							ownedSet[entry.id] = true
						end
					end
				end
			end
		end

		local ownedCount, missing = 0, {}
		for _, petName in targetList do
			if ownedSet[petName] then
				ownedCount += 1
			else
				table.insert(missing, petName)
			end
		end

		return {
			Owned = ownedCount,
			Total = #targetList,
			Missing = missing,
			AllOwned = (#targetList > 0 and ownedCount >= #targetList),
		}
	end

	-- Auto Sell Pets Below Best Pet (NEVER sells Huge / Titanic / Gargantuan / Locked / Best)
	local function isProtectedPet(petId)
		if type(petId) ~= "string" then
			return true
		end
		local lower = petId:lower()
		for _, kw in cfg.ProtectedPetKeywords do
			if string.find(lower, kw:lower(), 1, true) then
				return true
			end
		end
		return false
	end

	local function isBoundInFactory(uid)
		for _, boundUid in Cache.BoundFactoryStations do
			if boundUid == uid then
				return true
			end
		end
		return false
	end

	function ChristmasRng.getSellablePets()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local saveMod = client and client:FindFirstChild("Save")
		local petInv = nil
		if saveMod and saveMod:IsA("ModuleScript") then
			local okReq, Save = pcall(require, saveMod)
			if okReq and type(Save) == "table" and type(Save.Get) == "function" then
				local okGet, data = pcall(Save.Get)
				local inv = okGet and type(data) == "table" and data.Inventory
				petInv = type(inv) == "table" and inv.Pet
			end
		end
		if type(petInv) ~= "table" then
			return {}, nil
		end

		local tiers = {}
		for idx, petName in cfg.TargetPets do
			if not isProtectedPet(petName) then
				tiers[petName] = idx
			end
		end

		local candidates = {}
		local bestScore, bestPetName = -1, nil
		for uid, entry in petInv do
			if type(entry) == "table" and type(entry.id) == "string" then
				local petId = entry.id
				local baseTier = tiers[petId]
				if baseTier and not isProtectedPet(petId) then
					local locked = entry._lk == true or entry.lk == true
					local pt = tonumber(entry.pt) or 0
					local sh = if entry.sh then 1 else 0
					local score = (baseTier * 10) + (pt * 2) + sh
					if score > bestScore then
						bestScore = score
						bestPetName = petId
					end
					if not locked and not isBoundInFactory(tostring(uid)) then
						table.insert(candidates, {
							uid = tostring(uid),
							id = petId,
							amount = tonumber(entry._am) or 1,
							score = score,
						})
					end
				end
			end
		end

		local sellList = {}
		for _, pet in candidates do
			if pet.score < bestScore then
				table.insert(sellList, pet)
			end
		end
		return sellList, bestPetName
	end

	local function clickMerchantSellButton()
		local lp = Players.LocalPlayer
		local playerGui = lp and lp:FindFirstChild("PlayerGui")
		if not playerGui then
			return false
		end
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") and desc.Visible and not desc:IsDescendantOf(UI.ScreenGui) then
				local cur = desc.Parent
				local inMerchantGui = false
				while cur and cur ~= game do
					local cLower = cur.Name:lower()
					if string.find(cLower, "merchant", 1, true) or string.find(cLower, "sell", 1, true) then
						inMerchantGui = true
						break
					end
					if cur:IsA("ScreenGui") then
						break
					end
					cur = cur.Parent
				end
				if inMerchantGui then
					local combined = desc.Name:lower()
					if desc:IsA("TextButton") then
						combined ..= " " .. desc.Text:lower()
					end
					for _, child in desc:GetChildren() do
						if child:IsA("TextLabel") then
							combined ..= " " .. child.Text:lower()
						end
					end
					local isRobuxBtn = string.find(combined, "robux", 1, true) ~= nil or string.find(combined, "r$", 1, true) ~= nil
					if not isRobuxBtn and string.find(combined, "sell", 1, true) then
						if Util.clickGuiButton(desc) then
							return true
						end
					end
				end
			end
		end
		return false
	end

	function ChristmasRng.sellBelowBestPets()
		if State.Destroyed then
			return false, "destroyed"
		end
		local sellList, bestPetName = ChristmasRng.getSellablePets()
		if #sellList == 0 then
			return false, "no pets below best"
		end

		local approachRemote = Util.getRemote(cfg.ApproachRemoteName, 5)
		if approachRemote then
			Util.callRemote(approachRemote, cfg.MerchantName)
		end

		if cfg.SellRemoteName then
			local sellRemote = Util.getRemote(cfg.SellRemoteName, 5)
			if sellRemote then
				local uidMap = {}
				for _, pet in sellList do
					uidMap[pet.uid] = pet.amount
				end
				local ok, res
				if cfg.SellActionName then
					ok, res = Util.callRemote(sellRemote, cfg.InstanceName, cfg.SellActionName, uidMap)
				else
					ok, res = Util.callRemote(sellRemote, uidMap)
				end
				Util.log(cfg.Debug, "[ChristmasSellPets]", "sold", #sellList, "pets below", tostring(bestPetName), "| ok:", ok, "| res:", res)
				if ok and res ~= false then
					UI.setStatus(
						string.format("Sold %d pets below %s", #sellList, tostring(bestPetName)),
						"Continue Rolling & Upgrading ChristmasRNG"
					)
					return true, res
				end
			end
		end

		task.wait(0.25)
		local clicked = clickMerchantSellButton()
		if clicked then
			UI.setStatus(
				string.format("Selling %d pets below %s", #sellList, tostring(bestPetName)),
				"Continue Rolling & Upgrading ChristmasRNG"
			)
		end
		return clicked, #sellList
	end

	ChristmasRng.SellWorker = Util.createWorker("AutoChristmasSellPets", function(worker)
		print("[ChristmasSellPets] loaded | toggle:", cfg.SellToggleKey.Name, "| protected: Huge/Titanic/Gargantuan")
		while not State.Destroyed and worker.Running do
			ChristmasRng.sellBelowBestPets()
			task.wait(cfg.SellInterval)
		end
	end)
end

-- ============================================================================
-- EVENT PASS AUTO-BUY ("EventPasses" TAG + EventPass_Get + EventPass_Buy)
-- ============================================================================
local EventPass = {}
do
	local cfg = Config.EventPass
	local lastUiClaimTime = 0

	function EventPass.initWatchers()
		if State.Watchers.EventPass then
			return
		end
		State.Watchers.EventPass = true
		Util.watchTags(cfg.Tags, function(inst)
			if inst and inst.Parent then
				local name = Util.readAttrOrName(inst, { "Pass", "PassName", "Name", "Id", "ID" }, false)
				if name then
					Cache.EventPasses[inst] = name
				end
			end
		end, function(inst)
			Cache.EventPasses[inst] = nil
		end)
	end

	local function getDirectoryPassesFolder()
		local dir = ReplicatedStorage:FindFirstChild("__DIRECTORY")
		if not dir then
			return nil
		end
		return dir:FindFirstChild("EventPasses") or dir:FindFirstChild("SeasonPasses") or dir:FindFirstChild("Passes")
	end

	local function extractPassNameFromModule(modName)
		local afterPipe = string.match(modName, "|%s*(.+)$")
		return if afterPipe and afterPipe ~= "" then afterPipe else modName
	end

	local function getPassNames()
		EventPass.initWatchers()
		local seen, list = {}, {}
		for _, name in cfg.PassNames do
			if name and name ~= "" and not seen[name] then
				seen[name] = true
				table.insert(list, name)
			end
		end
		for inst, name in Cache.EventPasses do
			if not inst or inst.Parent == nil then
				Cache.EventPasses[inst] = nil
			elseif name and name ~= "" and not seen[name] then
				seen[name] = true
				table.insert(list, name)
			end
		end
		local folder = getDirectoryPassesFolder()
		if folder then
			for _, child in folder:GetChildren() do
				local name = extractPassNameFromModule(child.Name)
				if name ~= "" and not seen[name] then
					seen[name] = true
					table.insert(list, name)
				end
			end
		end
		return list
	end

	local function isRobuxSideOrItem(side, entryTbl, costTbl)
		local sLower = tostring(side or ""):lower()
		if sLower == "robux" or sLower == "paid" or sLower == "premium" or sLower == "p" or sLower == "r" then
			return true
		end
		if type(entryTbl) == "table" then
			if entryTbl.ProductId or entryTbl.DevProduct or entryTbl.Gamepass or entryTbl.Robux or entryTbl.Paid == true or entryTbl.Premium == true then
				return true
			end
		end
		if type(costTbl) == "table" then
			local cType = tostring(costTbl.C or costTbl.Class or ""):lower()
			if cType == "robux" or cType == "product" or cType == "devproduct" or cType == "gamepass" or costTbl.ProductId or costTbl.DevProduct then
				return true
			end
		end
		return false
	end

	local function isSafeClaimableCost(costTbl, side, entryTbl)
		if isRobuxSideOrItem(side, entryTbl, costTbl) then
			return false
		end
		if costTbl == nil then
			return true -- Free pass reward
		end
		if type(costTbl) ~= "table" then
			local n = tonumber(costTbl)
			return n ~= nil and n == 0
		end
		local cType = tostring(costTbl.C or costTbl.Class or ""):lower()
		if cType == "free" then
			return true
		end
		local amt = tonumber(costTbl.A or costTbl.Amount)
		return (cType == "currency" or cType == "") and amt ~= nil
	end

	local function hasEnoughForPassCost(costTbl, side, entryTbl)
		if not isSafeClaimableCost(costTbl, side, entryTbl) then
			return false, nil
		end
		if costTbl == nil or type(costTbl) ~= "table" then
			return true, 0
		end
		local amount = tonumber(costTbl.A or costTbl.Amount) or 0
		if amount <= 0 then
			return true, 0
		end
		local currencyId = tostring(costTbl.I or costTbl.Id or ""):lower()
		if string.find(currencyId, "christmas", 1, true) or string.find(currencyId, "event", 1, true) or string.find(currencyId, "rng", 1, true) then
			local val = ChristmasRng.getCurrency()
			if val == nil then
				return true, nil
			end
			return val >= amount, val
		end
		return Currency.hasEnough(amount, 0)
	end

	function EventPass.getPassData(passName)
		if State.Destroyed then
			return false, "destroyed"
		end
		local remote = Util.getRemote(cfg.GetRemoteName, 10)
		if not remote then
			return false, "EventPass_Get missing"
		end
		return Util.callRemote(remote, passName or cfg.PassNames[1] or "Winter 2026")
	end

	local function collectClaimedIds(data, outSet, visited)
		if type(data) ~= "table" or visited[data] then
			return
		end
		visited[data] = true
		for k, v in data do
			local kLower = if type(k) == "string" then k:lower() else ""
			if (kLower == "claimed" or kLower == "bought" or kLower == "purchased" or kLower == "owned") and type(v) == "table" then
				for ck, cv in v do
					if type(ck) == "string" and cv then
						outSet[ck] = true
					elseif type(cv) == "string" then
						outSet[cv] = true
					end
				end
			elseif type(v) == "table" then
				if v.Owned == true or v.Purchased == true or v.Claimed == true then
					local id = v.Id or v.ItemId or (if type(k) == "string" then k else nil)
					if id then
						outSet[tostring(id)] = true
					end
				end
				collectClaimedIds(v, outSet, visited)
			end
		end
	end

	local function collectPassItemsRecursive(passName, data, outList, seen, claimedSet, visited, inheritedSide)
		if type(data) ~= "table" or visited[data] then
			return
		end
		visited[data] = true

		for k, v in data do
			if type(v) == "table" then
				local kStr = if type(k) == "string" then k else ""
				local kLower = kStr:lower()
				-- Skip paid/robux branches completely
				if kLower == "paid" or kLower == "premium" or kLower == "robux" or kStr == "P" or kStr == "R" then
					continue
				end

				local itemId = v.Id or v.ItemId or v.RewardId
				local costTbl = v.Cost or v.Price
				if not itemId and type(k) == "string" and (costTbl ~= nil or v.Reward ~= nil or v.Item ~= nil) then
					itemId = k
				end

				local side = v.Side or v.S or (type(costTbl) == "table" and costTbl.S) or inheritedSide or "E"
				local alreadyClaimed = (v.Owned == true or v.Purchased == true or v.Claimed == true)
					or (itemId ~= nil and claimedSet[tostring(itemId)] == true)

				if itemId and not alreadyClaimed and isSafeClaimableCost(costTbl, side, v) then
					local idStr = tostring(itemId)
					if not seen[idStr] then
						seen[idStr] = true
						table.insert(outList, {
							Pass = passName,
							Id = idStr,
							Side = side,
							Cost = costTbl,
							Entry = v,
						})
					end
				else
					local nextSide = inheritedSide
					if kStr == "E" or kStr == "F" or kLower == "free" or kLower == "event" then
						nextSide = if kLower == "free" then "F" elseif kLower == "event" then "E" else kStr
					end
					collectPassItemsRecursive(passName, v, outList, seen, claimedSet, visited, nextSide)
				end
			end
		end
	end

	local function loadDirectoryPassTable(passName)
		local folder = getDirectoryPassesFolder()
		if not folder then
			return nil
		end
		local want = passName:lower()
		for _, child in folder:GetChildren() do
			if child:IsA("ModuleScript") then
				local modLower = child.Name:lower()
				local extracted = extractPassNameFromModule(child.Name):lower()
				if extracted == want or modLower == want or string.find(modLower, want, 1, true) then
					local okReq, tbl = pcall(require, child)
					if okReq and type(tbl) == "table" then
						return tbl
					end
				end
			end
		end
		return nil
	end

	function EventPass.buyItem(passName, itemId, side, costInfo, entryTbl)
		if State.Destroyed or not passName or not itemId then
			return false, "invalid item"
		end
		if not isSafeClaimableCost(costInfo, side, entryTbl) then
			return false, "skipped non-free/robux item"
		end
		local key = passName .. "::" .. tostring(itemId)
		if Cache.PurchasedPassItems[key] then
			return false, "already claimed"
		end
		local canAfford, money = hasEnoughForPassCost(costInfo, side, entryTbl)
		if not canAfford then
			return false, "not enough currency"
		end
		local remote = Util.getRemote(cfg.BuyRemoteName, 10)
		if not remote then
			return false, "EventPass_Buy missing"
		end

		local resolvedSide = side or (type(costInfo) == "table" and costInfo.S) or "E"
		local ok, res, errMsg
		if costInfo ~= nil then
			ok, res, errMsg = Util.callRemote(remote, passName, itemId, resolvedSide, costInfo)
		else
			ok, res, errMsg = Util.callRemote(remote, passName, itemId, resolvedSide)
		end

		local costAmt = if type(costInfo) == "table" then (costInfo.A or costInfo.Amount or 0) else 0
		Util.log(cfg.Debug, "[EventPass]", "claim/buy", passName, itemId, "side:", resolvedSide, "| money:", money, "| cost:", costAmt, "| ok:", ok, "| res:", res, "| err:", errMsg)

		if ok and res ~= false and res ~= nil then
			Cache.PurchasedPassItems[key] = true
			return true, res
		end
		local errLower = tostring(errMsg or res or ""):lower()
		if string.find(errLower, "already", 1, true) or string.find(errLower, "owned", 1, true) or string.find(errLower, "claimed", 1, true) then
			Cache.PurchasedPassItems[key] = true
		end
		return false, res
	end

	function EventPass.claimVisibleButtons()
		if State.Destroyed then
			return false
		end
		local now = os.clock()
		if (now - lastUiClaimTime) < 2.0 then
			return false
		end
		local lp = Players.LocalPlayer
		local playerGui = lp and lp:FindFirstChild("PlayerGui")
		if not playerGui then
			return false
		end

		local claimedAny = false
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") and desc.Visible and not desc:IsDescendantOf(UI.ScreenGui) then
				local cur = desc.Parent
				local inPassGui = false
				while cur and cur ~= game do
					local cLower = cur.Name:lower()
					if string.find(cLower, "pass", 1, true) or string.find(cLower, "season", 1, true) then
						inPassGui = true
						break
					end
					if cur:IsA("ScreenGui") then
						break
					end
					cur = cur.Parent
				end

				if inPassGui then
					local combined = desc.Name:lower()
					if desc:IsA("TextButton") then
						combined ..= " " .. desc.Text:lower()
					end
					for _, child in desc:GetChildren() do
						if child:IsA("TextLabel") then
							combined ..= " " .. child.Text:lower()
						end
					end

					local isRobuxBtn = string.find(combined, "robux", 1, true) ~= nil
						or string.find(combined, "r$", 1, true) ~= nil
						or string.find(combined, "premium", 1, true) ~= nil
						or string.find(combined, "unlock all", 1, true) ~= nil
						or string.find(combined, "buy", 1, true) ~= nil
					local isClaimBtn = string.find(combined, "claim", 1, true) ~= nil

					if isClaimBtn and not isRobuxBtn then
						lastUiClaimTime = now
						if Util.clickGuiButton(desc) then
							claimedAny = true
							Util.log(cfg.Debug, "[EventPass]", "clicked free pass claim button", desc:GetFullName())
						end
					end
				end
			end
		end
		return claimedAny
	end

	EventPass.Worker = Util.createWorker("AutoEventPass", function(worker)
		EventPass.initWatchers()
		Currency.initWatchers()
		if not Util.getRemote(cfg.BuyRemoteName, 10) then
			if not State.Destroyed then
				warn("[EventPass] EventPass_Buy missing — disabled.")
			end
			worker.Running = false
			return
		end
		print("[EventPass] loaded | toggle:", cfg.ToggleKey.Name)

		while not State.Destroyed and worker.Running do
			for _, passName in getPassNames() do
				if State.Destroyed or not worker.Running then
					break
				end

				local claimedSet = {}
				local okGet, passData = EventPass.getPassData(passName)
				if okGet and type(passData) == "table" then
					collectClaimedIds(passData, claimedSet, {})
				end

				local toClaim, seen = {}, {}
				-- 1. Configured items for this pass
				for _, item in cfg.Items do
					if (item.Pass == nil or item.Pass == passName) and item.Id and not claimedSet[tostring(item.Id)] and isSafeClaimableCost(item.Cost, item.Side, item) then
						local idStr = tostring(item.Id)
						seen[idStr] = true
						table.insert(toClaim, { Pass = passName, Id = idStr, Side = item.Side or "E", Cost = item.Cost, Entry = item })
					end
				end
				-- 2. Full catalog from __DIRECTORY.EventPasses / SeasonPasses
				local dirTbl = loadDirectoryPassTable(passName)
				if dirTbl then
					collectPassItemsRecursive(passName, dirTbl, toClaim, seen, claimedSet, {}, nil)
				end
				-- 3. Any dynamic items returned directly by EventPass_Get
				if okGet and type(passData) == "table" then
					collectPassItemsRecursive(passName, passData, toClaim, seen, claimedSet, {}, nil)
				end

				-- Sort free & cheapest first, then claim/buy all affordable
				table.sort(toClaim, function(a, b)
					local ca = if type(a.Cost) == "table" then (tonumber(a.Cost.A or a.Cost.Amount) or 0) else 0
					local cb = if type(b.Cost) == "table" then (tonumber(b.Cost.A or b.Cost.Amount) or 0) else 0
					return ca < cb
				end)

				for _, item in toClaim do
					if State.Destroyed or not worker.Running then
						break
					end
					local ok = EventPass.buyItem(item.Pass, item.Id, item.Side, item.Cost, item.Entry)
					if ok and cfg.BuyDelay > 0 then
						task.wait(cfg.BuyDelay)
					end
				end
			end

			-- Also click any visible free Season/Event Pass Claim buttons
			EventPass.claimVisibleButtons()
			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- AUTO EQUIP BEST PET
-- ============================================================================
local EquipBest = {}
do
	local cfg = Config.AutoEquipBest
	local lastEquipTime = 0
	local lastPetFingerprint = nil
	local cachedClientMods = {}

	local function getClientMod(modName)
		if cachedClientMods[modName] ~= nil then
			return cachedClientMods[modName] or nil
		end
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local mod = client and client:FindFirstChild(modName)
		if mod and mod:IsA("ModuleScript") then
			local ok, res = pcall(require, mod)
			if ok and type(res) == "table" then
				cachedClientMods[modName] = res
				return res
			end
		end
		cachedClientMods[modName] = false
		return nil
	end

	local function getSaveData()
		local saveMod = getClientMod("Save")
		if saveMod and type(saveMod.Get) == "function" then
			local ok, data = pcall(saveMod.Get)
			if ok and type(data) == "table" then
				return data
			end
		end
		return nil
	end

	local function isTeamModeActive(save)
		if type(save) == "table" and save.TeamMode == true then
			return true
		end
		local teamsCmds = getClientMod("CustomTeamsCmds")
		if teamsCmds then
			for _, fnName in { "GetMode", "IsTeamMode", "IsEnabled" } do
				if type(teamsCmds[fnName]) == "function" then
					local ok, val = pcall(teamsCmds[fnName])
					if ok and val == true then
						return true
					end
				end
			end
		end
		return false
	end

	local function disableTeamMode()
		local changed = false
		local teamsCmds = getClientMod("CustomTeamsCmds")
		if teamsCmds then
			for _, fnName in { "SetMode", "SetTeamMode" } do
				if type(teamsCmds[fnName]) == "function" then
					local ok = pcall(teamsCmds[fnName], false)
					if ok then
						changed = true
						break
					end
				end
			end
		end
		for _, rName in cfg.TeamModeRemotes or {} do
			local remote = Util.getRemote(rName, 0)
			if remote then
				local ok = Util.callRemote(remote, false)
				if ok then
					changed = true
					break
				end
			end
		end
		return changed
	end

	local function computeTopPets(save)
		local inv = type(save) == "table" and save.Inventory
		local petInv = type(inv) == "table" and inv.Pet
		if type(petInv) ~= "table" then
			return {}, ""
		end

		local petItemMod = nil
		do
			local lib = ReplicatedStorage:FindFirstChild("Library")
			local items = lib and lib:FindFirstChild("Items")
			local mod = items and items:FindFirstChild("PetItem")
			if mod and mod:IsA("ModuleScript") then
				local ok, res = pcall(require, mod)
				if ok and (type(res) == "table" or type(res) == "function") then
					petItemMod = res
				end
			end
		end

		local list = {}
		for uid, entry in petInv do
			if type(entry) == "table" and type(entry.id) == "string" then
				local score = 0
				if petItemMod then
					local okItem, petObj = pcall(function()
						if type(petItemMod) == "function" then
							return petItemMod(entry.id, entry)
						elseif type(petItemMod.From) == "function" then
							return petItemMod.From(entry)
						elseif type(petItemMod.new) == "function" then
							return petItemMod.new(entry.id, entry)
						end
						return nil
					end)
					if okItem and petObj then
						for _, methodName in { "GetStrength", "GetPower", "Strength" } do
							if type(petObj[methodName]) == "function" then
								local okS, sVal = pcall(petObj[methodName], petObj)
								if okS and type(sVal) == "number" and sVal > 0 then
									score = sVal
									break
								end
							end
						end
					end
				end
				if score <= 0 then
					local idLower = entry.id:lower()
					local tierBase = 10
					if string.find(idLower, "gargantuan", 1, true) then
						tierBase = 1e15
					elseif string.find(idLower, "titanic", 1, true) then
						tierBase = 1e12
					elseif string.find(idLower, "huge", 1, true) then
						tierBase = 1e9
					end
					local pt = tonumber(entry.pt) or 0
					local mult = (if pt == 2 then 3 elseif pt == 1 then 1.5 else 1) * (if entry.sh == true then 2 else 1)
					score = tierBase * mult
				end
				table.insert(list, {
					uid = tostring(uid),
					id = entry.id,
					amount = math.max(1, tonumber(entry._am) or 1),
					pt = tonumber(entry.pt) or 0,
					sh = entry.sh == true,
					score = score,
				})
			end
		end

		table.sort(list, function(a, b)
			if a.score ~= b.score then
				return a.score > b.score
			end
			return a.uid < b.uid
		end)

		local maxSlots = math.max(1, tonumber(save.MaxPetsEquipped) or 15)
		local topUids = {}
		local fpParts = {}
		local used = 0
		for _, pet in list do
			if used >= maxSlots then
				break
			end
			local take = math.min(pet.amount, maxSlots - used)
			used += take
			table.insert(topUids, pet.uid)
			table.insert(fpParts, string.format("%s:%d:%d:%s:%d", pet.id, pet.pt, if pet.sh then 1 else 0, pet.uid, take))
		end
		return topUids, table.concat(fpParts, "|")
	end

	local function getEquippedUidSet(save)
		local equipped = {}
		local petNet = getClientMod("PetNetworking")
		if petNet and type(petNet.EquippedPets) == "function" then
			local ok, eqMap = pcall(petNet.EquippedPets)
			if ok and type(eqMap) == "table" then
				for k, v in eqMap do
					if type(v) == "table" and v.euid then
						equipped[tostring(v.euid)] = true
					elseif type(v) == "table" and v.uid then
						equipped[tostring(v.uid)] = true
					else
						equipped[tostring(k)] = true
					end
				end
			end
		end
		if type(save) == "table" and type(save.EquippedPets) == "table" then
			for k, v in save.EquippedPets do
				if type(v) == "string" then
					equipped[v] = true
				elseif type(k) == "string" then
					equipped[k] = true
				end
			end
		end
		return equipped
	end

	local function findEquipBestButton(teamModeOn)
		local lp = Players.LocalPlayer
		local playerGui = lp and lp:FindFirstChild("PlayerGui")
		if not playerGui then
			return nil
		end
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") and desc.Visible and not desc:IsDescendantOf(UI.ScreenGui) then
				local combined = desc.Name:lower()
				if desc:IsA("TextButton") then
					combined ..= " " .. desc.Text:lower()
				end
				for _, child in desc:GetChildren() do
					if child:IsA("TextLabel") then
						combined ..= " " .. child.Text:lower()
					end
				end
				for _, kw in cfg.ButtonKeywords do
					if string.find(combined, kw, 1, true) then
						return desc
					end
				end
				if teamModeOn and (string.find(combined, "team mode", 1, true) or string.find(combined, "teammode", 1, true)) then
					return desc
				end
			end
		end
		return nil
	end

	function EquipBest.equipNow(force)
		if State.Destroyed then
			return false
		end
		local now = os.clock()
		if not force and (now - lastEquipTime) < cfg.Cooldown then
			return false
		end

		local save = getSaveData()
		local teamModeOn = isTeamModeActive(save)
		local topUids, fingerprint = computeTopPets(save)

		local missingTopPet = false
		if #topUids > 0 then
			local equippedSet = getEquippedUidSet(save)
			if next(equippedSet) ~= nil then
				for _, uid in topUids do
					if not equippedSet[uid] then
						missingTopPet = true
						break
					end
				end
			end
		end

		if not force and not teamModeOn and not missingTopPet and fingerprint ~= "" and fingerprint == lastPetFingerprint then
			return false
		end

		lastEquipTime = now
		local didAction = false

		if cfg.RemoteName then
			local remote = Util.getRemote(cfg.RemoteName, 0)
			if remote then
				local ok, res = Util.callRemote(remote)
				Util.log(cfg.Debug, "[AutoEquipBest]", "remote", cfg.RemoteName, "| ok:", ok, "| res:", res)
				if ok then
					didAction = true
				end
			end
		end

		if teamModeOn or force then
			if disableTeamMode() then
				didAction = true
				Util.log(cfg.Debug, "[AutoEquipBest]", "Disabled TeamMode")
			end
		end

		for _, modName in { "PetNetworking", "PetCmds", "EquipsCmds" } do
			local mod = getClientMod(modName)
			if mod then
				for _, fnName in { "EquipBest", "RefreshEquipped", "UpdateEquipped" } do
					if type(mod[fnName]) == "function" then
						local ok = pcall(mod[fnName])
						if ok then
							didAction = true
							break
						end
					end
				end
			end
		end

		for _, rName in cfg.AutoEquipRemotes or {} do
			local remote = Util.getRemote(rName, 0)
			if remote then
				local ok = if string.find(rName:lower(), "autoequip", 1, true)
					then Util.callRemote(remote, true)
					else Util.callRemote(remote)
				if ok then
					didAction = true
					break
				end
			end
		end

		if (missingTopPet or force) and #topUids > 0 then
			for _, rName in cfg.ManualEquipRemotes or {} do
				local remote = Util.getRemote(rName, 0)
				if remote then
					local ok = Util.callRemote(remote, topUids)
					if ok then
						didAction = true
						break
					end
				end
			end
		end

		if not didAction and (teamModeOn or missingTopPet or force) then
			local btn = findEquipBestButton(teamModeOn)
			if btn then
				local ok = Util.clickGuiButton(btn)
				Util.log(cfg.Debug, "[AutoEquipBest]", "clicked", btn:GetFullName(), "| ok:", ok)
				if ok then
					didAction = true
				end
			end
		end

		if fingerprint ~= "" then
			lastPetFingerprint = fingerprint
		end
		return didAction
	end

	EquipBest.Worker = Util.createWorker("AutoEquipBest", function(worker)
		print("[AutoEquipBest] loaded | toggle:", cfg.ToggleKey.Name)
		EquipBest.equipNow(true)
		while not State.Destroyed and worker.Running do
			task.wait(cfg.Interval)
			if not worker.Running or State.Destroyed then
				break
			end
			EquipBest.equipNow(false)
		end
	end)
end

-- ============================================================================
-- AUTO DAILY QUEST (Zone 29+ — Breakables, Diamonds, Potions, Enchants, Mini Chests, Best Egg)
-- ============================================================================
local DailyQuest = {}
do
	local cfg = Config.AutoDailyQuest
	local lastClaimTime = 0

	local function isDailyQuestAncestor(inst)
		local cur = inst.Parent
		while cur and cur ~= game do
			local lower = cur.Name:lower()
			if string.find(lower, "daily", 1, true) or string.find(lower, "quest", 1, true) then
				return true
			end
			if cur:IsA("ScreenGui") then
				break
			end
			cur = cur.Parent
		end
		return false
	end

	local function findClaimButton()
		local lp = Players.LocalPlayer
		local playerGui = lp and lp:FindFirstChild("PlayerGui")
		if not playerGui then
			return nil
		end
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") and desc.Visible and not desc:IsDescendantOf(UI.ScreenGui) then
				if isDailyQuestAncestor(desc) then
					local nameLower = desc.Name:lower()
					if string.find(nameLower, "claim", 1, true) then
						return desc
					end
					if desc:IsA("TextButton") and string.find(desc.Text:lower(), "claim", 1, true) then
						return desc
					end
					for _, child in desc:GetChildren() do
						if child:IsA("TextLabel") and string.find(child.Text:lower(), "claim", 1, true) then
							return desc
						end
					end
				end
			end
		end
		return nil
	end

	function DailyQuest.claimReward()
		if State.Destroyed then
			return false
		end
		local now = os.clock()
		if (now - lastClaimTime) < 2.0 then
			return false
		end

		if cfg.ClaimRemoteName then
			local remote = Util.getRemote(cfg.ClaimRemoteName, 0)
			if remote then
				lastClaimTime = now
				local ok, res = Util.callRemote(remote)
				Util.log(cfg.Debug, "[AutoDailyQuest]", "claim remote", cfg.ClaimRemoteName, "| ok:", ok, "| res:", res)
				if ok then
					return true
				end
			end
		end

		local btn = findClaimButton()
		if btn then
			lastClaimTime = now
			local ok = Util.clickGuiButton(btn)
			Util.log(cfg.Debug, "[AutoDailyQuest]", "clicked claim", btn:GetFullName(), "| ok:", ok)
			return ok
		end
		return false
	end

	DailyQuest.Worker = Util.createWorker("AutoDailyQuest", function(worker)
		print("[AutoDailyQuest] loaded | toggle:", cfg.ToggleKey.Name, "| requiredZone:", cfg.RequiredZone)
		-- Ensure all workers needed for the 7 daily quest goals are active:
		-- CURRENT_BREAKABLE, DIAMOND_BREAKABLE, CURRENCY (Diamonds), COLLECT_POTION,
		-- COLLECT_ENCHANT, BEST_MINI_CHEST, BEST_EGG
		while not State.Destroyed and worker.Running do
			if not Break.Worker.IsRunning() then
				Break.Worker.Start()
			end
			if not Collect.Worker.IsRunning() then
				Collect.Worker.Start()
			end
			if not Zone.Worker.IsRunning() then
				Zone.Worker.Start()
			end
			if not Enchant.Worker.IsRunning() then
				Enchant.Worker.Start()
			end
			if not Egg.Worker.IsRunning() then
				Egg.Worker.Start()
			end
			if not EquipBest.Worker.IsRunning() then
				EquipBest.Worker.Start()
			end

			DailyQuest.claimReward()
			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- AUTO FARM CHRISTMAS RNG (ALL 26 PETS + KEEP FARMING UNTIL EVENT END)
-- ============================================================================
do
	local cfg = Config.ChristmasRng

	ChristmasRng.FarmWorker = Util.createWorker("AutoChristmasFarm", function(worker)
		print("[ChristmasFarm] loaded | toggle:", cfg.FarmToggleKey.Name, "| keepUntilEventEnd:", cfg.KeepFarmingUntilEventEnd)
		local announcedAllOwned = false

		while not State.Destroyed and worker.Running do
			if not ChristmasRng.isEventActive() then
				print("[ChristmasFarm] Christmas RNG event ended — stopping event workers.")
				ChristmasRng.RollWorker.Stop()
				ChristmasRng.UpgradeWorker.Stop()
				ChristmasRng.ZoneWorker.Stop()
				ChristmasRng.FactoryWorker.Stop()
				ChristmasRng.SellWorker.Stop()
				worker.Running = false
				break
			end

			-- Keep all Christmas RNG farm workers active
			if cfg.AutoRoll and not ChristmasRng.RollWorker.IsRunning() then
				ChristmasRng.RollWorker.Start()
			end
			if cfg.AutoStart and not ChristmasRng.UpgradeWorker.IsRunning() then
				ChristmasRng.UpgradeWorker.Start()
			end
			if cfg.AutoZone and not ChristmasRng.ZoneWorker.IsRunning() then
				ChristmasRng.ZoneWorker.Start()
			end
			if cfg.AutoFactory and not ChristmasRng.FactoryWorker.IsRunning() then
				ChristmasRng.FactoryWorker.Start()
			end
			if cfg.AutoSellPets and not ChristmasRng.SellWorker.IsRunning() then
				ChristmasRng.SellWorker.Start()
			end
			if Config.EventPass.AutoStart and not EventPass.Worker.IsRunning() then
				EventPass.Worker.Start()
			end
			if not Break.Worker.IsRunning() then
				Break.Worker.Start()
			end
			if not Collect.Worker.IsRunning() then
				Collect.Worker.Start()
			end
			if not EquipBest.Worker.IsRunning() then
				EquipBest.Worker.Start()
			end

			local progress = ChristmasRng.getPetProgress()
			if progress.AllOwned then
				if not announcedAllOwned then
					announcedAllOwned = true
					if cfg.KeepFarmingUntilEventEnd then
						print(string.format("[ChristmasFarm] Owned %d/%d Christmas RNG pets — keeping farm active until event ends!", progress.Owned, progress.Total))
					else
						print(string.format("[ChristmasFarm] Owned %d/%d Christmas RNG pets — target complete!", progress.Owned, progress.Total))
					end
				end
				if not cfg.KeepFarmingUntilEventEnd then
					worker.Running = false
					break
				end
			else
				Util.log(cfg.Debug, "[ChristmasFarm]", string.format("pets %d/%d | next missing: %s", progress.Owned, progress.Total, tostring(progress.Missing[1])))
			end

			task.wait(cfg.FarmCheckInterval)
		end
	end)
end

-- ============================================================================
-- AUTO COMPLETE RANK 1 TO MAX RANK ("Ranks" TAG)
-- ============================================================================
local Rank = {}
do
	local cfg = Config.AutoRank
	local lastClaimTime = 0

	local function readRankNumber(inst)
		for _, attr in { "Rank", "RankNumber", "Number", "Index", "Tier" } do
			local v = tonumber(inst:GetAttribute(attr))
			if v then
				return math.floor(v)
			end
		end
		local digits = string.match(inst.Name, "%d+")
		return if digits then tonumber(digits) else nil
	end

	function Rank.initWatchers()
		if State.Watchers.Rank then
			return
		end
		State.Watchers.Rank = true
		for _, tag in cfg.Tags do
			Util.watchTag(
				tag,
				function(inst)
					local num = readRankNumber(inst)
					if num then
						Cache.Ranks[inst] = num
					end
				end,
				function(inst)
					Cache.Ranks[inst] = nil
				end
			)
		end
	end

	function Rank.getCurrentRank()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local saveMod = client and client:FindFirstChild("Save")
		if saveMod and saveMod:IsA("ModuleScript") then
			local okReq, Save = pcall(require, saveMod)
			if okReq and type(Save) == "table" and type(Save.Get) == "function" then
				local okGet, data = pcall(Save.Get)
				if okGet and type(data) == "table" and tonumber(data.Rank) then
					return math.floor(tonumber(data.Rank))
				end
			end
		end
		local lp = Players.LocalPlayer
		local attrRank = lp and tonumber(lp:GetAttribute("Rank"))
		return if attrRank then math.floor(attrRank) else 0
	end

	function Rank.getMaxRank()
		Rank.initWatchers()
		local maxR = 0
		for inst, num in Cache.Ranks do
			if inst and inst.Parent and num > maxR then
				maxR = num
			end
		end
		local dir = ReplicatedStorage:FindFirstChild("__DIRECTORY")
		local ranksFolder = dir and dir:FindFirstChild("Ranks")
		if ranksFolder then
			for _, child in ranksFolder:GetChildren() do
				local digits = string.match(child.Name, "%d+")
				local num = digits and tonumber(digits)
				if num and num > maxR then
					maxR = num
				end
			end
		end
		return if maxR > 0 then maxR else 33
	end

	local function isRankGuiAncestor(inst)
		local cur = inst.Parent
		while cur and cur ~= game do
			if string.find(cur.Name:lower(), "rank", 1, true) then
				return true
			end
			if cur:IsA("ScreenGui") then
				break
			end
			cur = cur.Parent
		end
		return false
	end

	local function findRankClaimButton()
		local lp = Players.LocalPlayer
		local playerGui = lp and lp:FindFirstChild("PlayerGui")
		if not playerGui then
			return nil
		end
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") and desc.Visible and not desc:IsDescendantOf(UI.ScreenGui) then
				if isRankGuiAncestor(desc) then
					local nameLower = desc.Name:lower()
					if string.find(nameLower, "claim", 1, true) or string.find(nameLower, "redeem", 1, true) then
						return desc
					end
					if desc:IsA("TextButton") then
						local txt = desc.Text:lower()
						if string.find(txt, "claim", 1, true) or string.find(txt, "redeem", 1, true) then
							return desc
						end
					end
					for _, child in desc:GetChildren() do
						if child:IsA("TextLabel") then
							local txt = child.Text:lower()
							if string.find(txt, "claim", 1, true) or string.find(txt, "redeem", 1, true) then
								return desc
							end
						end
					end
				end
			end
		end
		return nil
	end

	function Rank.claimRewards()
		if State.Destroyed then
			return false
		end
		local now = os.clock()
		if (now - lastClaimTime) < 1.5 then
			return false
		end
		if cfg.ClaimRemoteName then
			local remote = Util.getRemote(cfg.ClaimRemoteName, 0)
			if remote then
				lastClaimTime = now
				local ok, res = Util.callRemote(remote)
				Util.log(cfg.Debug, "[AutoRank]", "claim remote", cfg.ClaimRemoteName, "| ok:", ok, "| res:", res)
				if ok then
					return true
				end
			end
		end
		local btn = findRankClaimButton()
		if btn then
			lastClaimTime = now
			local ok = Util.clickGuiButton(btn)
			Util.log(cfg.Debug, "[AutoRank]", "clicked claim", btn:GetFullName(), "| ok:", ok)
			return ok
		end
		return false
	end

	Rank.Worker = Util.createWorker("AutoRank", function(worker)
		Rank.initWatchers()
		print("[AutoRank] loaded | toggle:", cfg.ToggleKey.Name, "| maxRank:", Rank.getMaxRank())
		local announcedMax = false

		while not State.Destroyed and worker.Running do
			local currentRank = Rank.getCurrentRank()
			local targetRank = tonumber(cfg.TargetRank) or Rank.getMaxRank()

			if currentRank >= targetRank and targetRank > 0 then
				if not announcedMax then
					announcedMax = true
					print(string.format("[AutoRank] Reached Max Rank (%d/%d)!", currentRank, targetRank))
				end
				Rank.claimRewards()
				task.wait(cfg.Interval * 2)
			else
				announcedMax = false
				-- Keep all rank-quest progression workers active
				if not Break.Worker.IsRunning() then Break.Worker.Start() end
				if not Collect.Worker.IsRunning() then Collect.Worker.Start() end
				if not Zone.Worker.IsRunning() then Zone.Worker.Start() end
				if not Egg.Worker.IsRunning() then Egg.Worker.Start() end
				if not Enchant.Worker.IsRunning() then Enchant.Worker.Start() end
				if not EquipBest.Worker.IsRunning() then EquipBest.Worker.Start() end
				Rank.claimRewards()
				Util.log(cfg.Debug, "[AutoRank]", string.format("progress: Rank %d / %d", currentRank, targetRank))
				task.wait(cfg.Interval)
			end
		end
	end)
end

-- ============================================================================
-- AUTO REBIRTH TO MAX ("Rebirth" TAG)
-- ============================================================================
local Rebirth = {}
do
	local cfg = Config.AutoRebirth
	local lastAttempt = 0

	local function readRebirthNumber(inst)
		for _, attr in { "RebirthNumber", "Rebirth", "Number", "Index", "Tier" } do
			local v = tonumber(inst:GetAttribute(attr))
			if v then
				return math.floor(v)
			end
		end
		local digits = string.match(inst.Name, "%d+")
		return if digits then tonumber(digits) else nil
	end

	function Rebirth.initWatchers()
		if State.Watchers.Rebirth then
			return
		end
		State.Watchers.Rebirth = true
		for _, tag in cfg.Tags do
			Util.watchTag(
				tag,
				function(inst)
					Cache.Rebirths[inst] = readRebirthNumber(inst) or 0
				end,
				function(inst)
					Cache.Rebirths[inst] = nil
				end
			)
		end
	end

	function Rebirth.getDefinitions()
		Rebirth.initWatchers()
		local defs, maxNum = {}, 0

		local dir = ReplicatedStorage:FindFirstChild("__DIRECTORY")
		local folder = dir and dir:FindFirstChild("Rebirths")
		if folder then
			for _, mod in folder:GetChildren() do
				if mod:IsA("ModuleScript") then
					local okReq, info = pcall(require, mod)
					local num = (okReq and type(info) == "table" and tonumber(info.RebirthNumber))
						or tonumber(string.match(mod.Name, "%d+"))
					if num then
						num = math.floor(num)
						defs[num] = {
							Number = num,
							ZoneRequired = (okReq and type(info) == "table" and tonumber(info.ZoneNumberRequired)) or 0,
							DisplayName = (okReq and type(info) == "table" and tostring(info.DisplayName)) or mod.Name,
						}
						if num > maxNum then
							maxNum = num
						end
					end
				end
			end
		end

		for inst, num in Cache.Rebirths do
			if inst and inst.Parent and num > 0 then
				defs[num] = defs[num] or { Number = num, ZoneRequired = 0, DisplayName = inst.Name }
				defs[num].Instance = inst
				if num > maxNum then
					maxNum = num
				end
			end
		end

		return defs, maxNum
	end

	function Rebirth.getCurrentRebirth()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local saveMod = client and client:FindFirstChild("Save")
		if saveMod and saveMod:IsA("ModuleScript") then
			local okReq, Save = pcall(require, saveMod)
			if okReq and type(Save) == "table" and type(Save.Get) == "function" then
				local okGet, data = pcall(Save.Get)
				if okGet and type(data) == "table" then
					local r = tonumber(data.Rebirths) or tonumber(data.Rebirth)
					if r then
						return math.floor(r)
					end
				end
			end
		end
		local lp = Players.LocalPlayer
		local attrR = lp and (tonumber(lp:GetAttribute("Rebirths")) or tonumber(lp:GetAttribute("Rebirth")))
		return if attrR then math.floor(attrR) else 0
	end

	function Rebirth.getUnlockedZoneCount()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local saveMod = client and client:FindFirstChild("Save")
		if saveMod and saveMod:IsA("ModuleScript") then
			local okReq, Save = pcall(require, saveMod)
			if okReq and type(Save) == "table" and type(Save.Get) == "function" then
				local okGet, data = pcall(Save.Get)
				if okGet and type(data) == "table" and type(data.UnlockedZones) == "table" then
					local c = 0
					for _ in data.UnlockedZones do
						c += 1
					end
					return c
				end
			end
		end
		return nil
	end

	local function findRebirthConfirmButton()
		local lp = Players.LocalPlayer
		local playerGui = lp and lp:FindFirstChild("PlayerGui")
		if not playerGui then
			return nil
		end
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") and desc.Visible and not desc:IsDescendantOf(UI.ScreenGui) then
				local cur = desc.Parent
				local inRebirthGui = false
				while cur and cur ~= game do
					if string.find(cur.Name:lower(), "rebirth", 1, true) then
						inRebirthGui = true
						break
					end
					if cur:IsA("ScreenGui") then
						break
					end
					cur = cur.Parent
				end
				if inRebirthGui then
					local n = desc.Name:lower()
					if string.find(n, "rebirth", 1, true) or string.find(n, "confirm", 1, true) or string.find(n, "yes", 1, true) then
						return desc
					end
					if desc:IsA("TextButton") then
						local t = desc.Text:lower()
						if string.find(t, "rebirth", 1, true) or string.find(t, "confirm", 1, true) then
							return desc
						end
					end
				end
			end
		end
		return nil
	end

	function Rebirth.rebirthOnce(nextNum)
		if State.Destroyed then
			return false
		end
		local now = os.clock()
		if (now - lastAttempt) < 2.0 then
			return false
		end
		lastAttempt = now

		if cfg.RemoteName then
			local remote = Util.getRemote(cfg.RemoteName, 0)
			if remote then
				local ok, res = Util.callRemote(remote, nextNum)
				Util.log(cfg.Debug, "[AutoRebirth]", "remote", cfg.RemoteName, nextNum, "| ok:", ok, "| res:", res)
				if ok then
					return true
				end
			end
		end

		if cfg.TouchShrine then
			Rebirth.initWatchers()
			local targetInst = nil
			for inst, num in Cache.Rebirths do
				if inst and inst.Parent then
					if num == nextNum then
						targetInst = inst
						break
					end
					if not targetInst then
						targetInst = inst
					end
				end
			end
			if targetInst then
				local part = Util.getTouchPart(targetInst)
				if part then
					Util.touchPart(part, Vector3.new(0, 3, 0))
					task.wait(0.35)
				end
			end
		end

		if cfg.ClickConfirmButton then
			local btn = findRebirthConfirmButton()
			if btn then
				local ok = Util.clickGuiButton(btn)
				Util.log(cfg.Debug, "[AutoRebirth]", "clicked confirm", btn:GetFullName(), "| ok:", ok)
				return ok
			end
		end

		return false
	end

	Rebirth.Worker = Util.createWorker("AutoRebirth", function(worker)
		Rebirth.initWatchers()
		local _, initialMax = Rebirth.getDefinitions()
		print("[AutoRebirth] loaded | toggle:", cfg.ToggleKey.Name, "| maxRebirth:", initialMax)

		while not State.Destroyed and worker.Running do
			local defs, maxRebirth = Rebirth.getDefinitions()
			local target = tonumber(cfg.TargetRebirth) or maxRebirth
			local current = Rebirth.getCurrentRebirth()

			if target > 0 and current >= target then
				print(string.format("[AutoRebirth] Reached Max Rebirth (%d/%d)!", current, target))
				worker.Running = false
				break
			end

			local nextNum = current + 1
			local nextDef = defs[nextNum]
			local reqZone = (nextDef and tonumber(nextDef.ZoneRequired)) or 0
			local unlockedCount = Rebirth.getUnlockedZoneCount()

			if reqZone > 0 and unlockedCount ~= nil and unlockedCount < reqZone then
				-- Keep unlocking zones until rebirth zone requirement is met
				if not Zone.Worker.IsRunning() then
					Zone.Worker.Start()
				end
				Util.log(cfg.Debug, "[AutoRebirth]", string.format("waiting for zone %d (currently %d) for Rebirth %d", reqZone, unlockedCount, nextNum))
			else
				Rebirth.rebirthOnce(nextNum)
			end

			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- NEW PLAYER ONBOARDING -> COMPLETE NEWBIE QUESTS -> JOIN CHRISTMAS RNG GRIND
-- ============================================================================
local NewbieFlow = {}
do
	local cfg = Config.NewbieFlow

	function NewbieFlow.isInChristmasRng()
		local target = (cfg.ChristmasInstanceName or "ChristmasRng"):lower()

		-- If the Christmas RNG "Roll!" button is on screen, we are already inside ChristmasRNG
		if ChristmasRng.findRollButton() ~= nil then
			return true
		end

		local lp = Players.LocalPlayer
		if lp then
			for _, attr in { "CurrentInstance", "Instance", "ActiveInstance" } do
				local v = lp:GetAttribute(attr)
				if v ~= nil and string.find(tostring(v):lower(), target, 1, true) then
					return true
				end
			end
		end

		local things = workspace:FindFirstChild("__THINGS")
		local container = (things and things:FindFirstChild("__INSTANCE_CONTAINER")) or workspace:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		if active then
			for _, child in active:GetChildren() do
				local lower = child.Name:lower()
				if lower == target or string.find(lower, "christmas", 1, true) then
					return true
				end
			end
		end

		return false
	end

	function NewbieFlow.isNewPlayer()
		-- Already inside ChristmasRNG -> not stuck in newbie spawn
		if NewbieFlow.isInChristmasRng() then
			return false
		end

		local lp = Players.LocalPlayer
		if lp then
			for _, attr in cfg.CompletedTutorialAttrs do
				if lp:GetAttribute(attr) == true then
					return false
				end
			end
			local playerGui = lp:FindFirstChild("PlayerGui")
			if playerGui then
				for _, child in playerGui:GetChildren() do
					if child ~= UI.ScreenGui and child:IsA("ScreenGui") and child.Enabled then
						local lower = child.Name:lower()
						for _, kw in cfg.TutorialGuiKeywords do
							if string.find(lower, kw, 1, true) then
								return true
							end
						end
					end
				end
			end
		end

		if #cfg.StarterZones > 0 then
			-- Fast check against Save.Get().UnlockedZones so we don't stall in Phase 1 while workspace streams
			local saveUnlocked = nil
			local lib = ReplicatedStorage:FindFirstChild("Library")
			local client = lib and lib:FindFirstChild("Client")
			local saveMod = client and client:FindFirstChild("Save")
			if saveMod and saveMod:IsA("ModuleScript") then
				local okReq, Save = pcall(require, saveMod)
				if okReq and type(Save) == "table" and type(Save.Get) == "function" then
					local okGet, data = pcall(Save.Get)
					if okGet and type(data) == "table" and type(data.UnlockedZones) == "table" then
						saveUnlocked = data.UnlockedZones
					end
				end
			end

			Zone.initWatchers()
			for _, zName in cfg.StarterZones do
				local unlockedInSave = saveUnlocked ~= nil and saveUnlocked[zName] == true
				if not unlockedInSave and not Zone.isUnlocked(Zone.findByName(zName), zName) then
					return true
				end
			end
		end
		return false
	end

	local function findChristmasPortalPart(inst)
		if not inst then
			return nil
		end
		if inst:IsA("BasePart") then
			return inst
		end
		local teleports = inst:FindFirstChild("Teleports")
		if teleports then
			local enter = teleports:FindFirstChild("Enter") or teleports:FindFirstChild("Entrance")
			if enter then
				if enter:IsA("BasePart") then
					return enter
				end
				local p = enter:FindFirstChildWhichIsA("BasePart", true)
				if p then
					return p
				end
			end
		end
		local portal = inst:FindFirstChild("Enter", true)
			or inst:FindFirstChild("Entrance", true)
			or inst:FindFirstChild("Portal", true)
			or inst:FindFirstChild("Teleport", true)
		if portal then
			if portal:IsA("BasePart") then
				return portal
			end
			return portal:FindFirstChildWhichIsA("BasePart", true)
		end
		return nil
	end

	local function instantTouchPortal(portal)
		local root = Util.getRootPart()
		if not root or not portal or not portal:IsA("BasePart") then
			return false
		end
		pcall(function()
			root.CFrame = portal.CFrame + Vector3.new(0, 2, 0)
		end)
		if hasFireTouch then
			pcall(firetouchinterest, root, portal, false)
			task.wait(0.03)
			pcall(firetouchinterest, root, portal, true)
		end
		return true
	end

	function NewbieFlow.joinChristmasRng()
		if State.Destroyed then
			return false
		end
		local instName = cfg.ChristmasInstanceName or "ChristmasRng"
		if cfg.ChristmasJoinRemoteName then
			local remote = Util.getRemote(cfg.ChristmasJoinRemoteName, 0)
			if remote and Util.callRemote(remote, instName) then
				return true
			end
		end

		-- Fast path: direct PS99 portal path workspace.__THINGS.Instances.ChristmasRng.Teleports.Enter
		local things = workspace:FindFirstChild("__THINGS")
		local instances = things and things:FindFirstChild("Instances")
		local directInst = instances and instances:FindFirstChild(instName)
		if directInst then
			local portal = findChristmasPortalPart(directInst)
			if portal then
				return instantTouchPortal(portal)
			end
		end

		local target = instName:lower()
		for _, root in {
			instances,
			things and things:FindFirstChild("__INSTANCE_CONTAINER") or nil,
			workspace:FindFirstChild("__INSTANCE_CONTAINER"),
			workspace:FindFirstChild("Instances"),
			things,
			workspace,
		} do
			if root then
				for _, child in root:GetChildren() do
					local lower = child.Name:lower()
					if lower == target or string.find(lower, "christmas", 1, true) then
						local portal = findChristmasPortalPart(child)
						if portal then
							return instantTouchPortal(portal)
						end
						local pos = Util.getInstancePosition(child)
						if pos then
							return Util.safeTeleport(CFrame.new(pos + Config.AutoBreak.FarmTeleportOffset))
						end
					end
				end
			end
		end
		return false
	end

	function NewbieFlow.tryJoinChristmasRng()
		if State.Destroyed then
			return false
		end
		if NewbieFlow.isInChristmasRng() then
			return true
		end

		local retries = math.max(1, tonumber(cfg.JoinRetries) or 3)
		local maxWait = math.min(0.8, tonumber(cfg.JoinVerifyDelay) or 0.6)
		for attempt = 1, retries do
			if State.Destroyed then
				return false
			end
			local attempted = NewbieFlow.joinChristmasRng()
			if attempted then
				local deadline = os.clock() + maxWait
				while os.clock() < deadline and not State.Destroyed do
					if NewbieFlow.isInChristmasRng() then
						return true
					end
					task.wait(0.1)
				end
			else
				Util.log(cfg.Debug, "[NewPlayerFlow]", "ChristmasRng portal/remote unavailable on attempt", attempt)
				if attempt < retries then
					task.wait(0.2)
				end
			end
		end

		return NewbieFlow.isInChristmasRng()
	end

	function NewbieFlow.startBaseWorldFarm()
		if State.Destroyed then
			return
		end
		-- Stop ChristmasRNG event workers so they don't spam remotes or suppress UI in base world
		ChristmasRng.FarmWorker.Stop()
		ChristmasRng.RollWorker.Stop()
		ChristmasRng.UpgradeWorker.Stop()
		ChristmasRng.ZoneWorker.Stop()
		ChristmasRng.FactoryWorker.Stop()
		State.FarmAnchor = nil

		Break.Worker.Start()
		Collect.Worker.Start()
		Zone.Worker.Start()
		Egg.Worker.Start()
		Enchant.Worker.Start()
		Hoverboard.Worker.Start()
		EquipBest.Worker.Start()
		EventPass.Worker.Start()
		if Config.AutoDailyQuest.AutoStart then
			DailyQuest.Worker.Start()
		end
		if Config.AutoRank.AutoStart then
			Rank.Worker.Start()
		end
		if Config.AutoRebirth.AutoStart then
			Rebirth.Worker.Start()
		end
		if cfg.ClaimFreeShop then
			FreeShop.Worker.Start()
		end
		if not Zone.teleportToBestZone(true) then
			Break.teleportToFarm()
		end
		UI.setStatus("Farming Base World (Best Unlocked Zone)", "Daily Quest, Rank & Rebirth")
		print("[NewPlayerFlow] Base world farming active.")
	end

	function NewbieFlow.pickStarterPet(petName)
		if State.Destroyed then
			return false, "destroyed"
		end
		local chosen = petName or cfg.StarterPet or "Cat"
		local remote = Util.getRemote(cfg.PickStarterPetRemoteName, 10)
		if not remote then
			return false, "Pick Starter Pets remote missing"
		end
		local ok, res = Util.callRemote(remote, chosen)
		Util.log(cfg.Debug, "[NewPlayerFlow]", "pick starter pet", chosen, "| ok:", ok, "| res:", res)
		return ok, res
	end

	NewbieFlow.Worker = Util.createWorker("NewPlayerFlow", function(worker)
		print("[NewPlayerFlow] started | toggle:", cfg.ToggleKey.Name)
		if cfg.AutoPickStarterPet then
			UI.setStatus("Selecting Starter Pet (" .. tostring(cfg.StarterPet) .. ")", "Fast-Join ChristmasRNG Event")
			task.spawn(function()
				NewbieFlow.pickStarterPet(cfg.StarterPet)
			end)
		end
		Break.Worker.Start()
		Collect.Worker.Start()
		Hoverboard.Worker.Start()
		EquipBest.Worker.Start()
		if cfg.ClaimFreeShop then
			FreeShop.Worker.Start()
		end

		-- If already inside ChristmasRNG, skip Phase 1 and start rolling/upgrading immediately
		if not NewbieFlow.isInChristmasRng() and NewbieFlow.isNewPlayer() then
			UI.setStatus("Phase 1: Completing Newbie Quests", "Join ChristmasRNG Event")
			print("[NewPlayerFlow] Phase 1: completing newbie quests...")
			Zone.Worker.Start()

			local startedAt, hatches = os.clock(), 0
			local questRemote = Util.getRemote(cfg.QuestClaimRemoteName, 0)

			while not State.Destroyed and worker.Running do
				if hatches < cfg.StarterEggHatches and Egg.openOnce(cfg.StarterEgg, 1) then
					hatches += 1
					EquipBest.equipNow(false)
					UI.setStatus(string.format("Phase 1: Hatching %s (%d/%d)", tostring(cfg.StarterEgg), hatches, cfg.StarterEggHatches), "Unlock Starter Zones & Join ChristmasRNG")
				end
				for _, zName in cfg.StarterZones do
					if State.Destroyed or not worker.Running then
						break
					end
					local zInst = Zone.findByName(zName)
					if not Zone.isUnlocked(zInst, zName) and Currency.hasEnough(Currency.readCost(zInst, Config.AutoZone.CostAttrs), 0) then
						UI.setStatus("Phase 1: Unlocking " .. tostring(zName), "Join ChristmasRNG Event")
						Zone.buyOnce(zName)
					end
				end
				if questRemote then
					Util.callRemote(questRemote)
				end
				if (hatches >= cfg.StarterEggHatches and not NewbieFlow.isNewPlayer()) or (os.clock() - startedAt) >= cfg.MaxNewbieSeconds then
					break
				end
				task.wait(cfg.CheckInterval)
			end
		end

		if State.Destroyed or not worker.Running then
			return
		end

		UI.setStatus("Phase 2: Joining ChristmasRNG Event...", "Start ChristmasRNG Farm & Upgrades")
		print("[NewPlayerFlow] Phase 2: attempting to join ChristmasRng...")
		local joined = NewbieFlow.tryJoinChristmasRng()
		if State.Destroyed or not worker.Running then
			return
		end

		if joined then
			State.FarmAnchor = nil
			ChristmasRng.RollWorker.Start()
			ChristmasRng.UpgradeWorker.Start()
			ChristmasRng.ZoneWorker.Start()
			if Config.ChristmasRng.AutoFactory then
				ChristmasRng.FactoryWorker.Start()
			end
			if Config.ChristmasRng.AutoFarmAllPets then
				ChristmasRng.FarmWorker.Start()
			end
			EventPass.Worker.Start()
			Break.Worker.Start()
			Collect.Worker.Start()
			EquipBest.Worker.Start()
			if Config.AutoDailyQuest.AutoStart then
				DailyQuest.Worker.Start()
			end
			if Config.AutoRank.AutoStart then
				Rank.Worker.Start()
			end
			if Config.AutoRebirth.AutoStart then
				Rebirth.Worker.Start()
			end
			FreeShop.Worker.Start()
			UI.setStatus("Grinding ChristmasRNG (Roll, Upgrades, Factory)", "Farm All 26 Pets & Event Pass")
			print("[NewPlayerFlow] ChristmasRng grind active.")
		elseif cfg.FallbackToBaseWorld then
			UI.setStatus("ChristmasRNG Unavailable — Switching to Base World", "Farm Base World, Rank & Rebirth")
			print("[NewPlayerFlow] Could not join ChristmasRng — skipping event and farming in base world.")
			NewbieFlow.startBaseWorldFarm()
		else
			UI.setStatus("Idle (Could not join ChristmasRNG)", "Waiting for user action")
			print("[NewPlayerFlow] Could not join ChristmasRng.")
		end
		worker.Running = false
	end)
end

-- ============================================================================
-- HOTKEYS, CLEANUP & PUBLIC API
-- ============================================================================
local keyBindings = {
	[Config.AutoBreak.ToggleKey] = Break.Worker.Toggle,
	[Config.AutoEgg.ToggleKey] = Egg.Worker.Toggle,
	[Config.AutoZone.ToggleKey] = Zone.Worker.Toggle,
	[Config.AutoHoverboard.ToggleKey] = Hoverboard.Worker.Toggle,
	[Config.AutoObby.ToggleKey] = Obby.Worker.Toggle,
	[Config.AutoEnchant.ToggleKey] = Enchant.Worker.Toggle,
	[Config.AutoFreeShop.ToggleKey] = FreeShop.Worker.Toggle,
	[Config.ChristmasRng.ToggleKey] = ChristmasRng.UpgradeWorker.Toggle,
	[Config.ChristmasRng.ZoneToggleKey] = ChristmasRng.ZoneWorker.Toggle,
	[Config.ChristmasRng.RollToggleKey] = ChristmasRng.RollWorker.Toggle,
	[Config.ChristmasRng.FactoryToggleKey] = ChristmasRng.FactoryWorker.Toggle,
	[Config.ChristmasRng.SellToggleKey] = ChristmasRng.SellWorker.Toggle,
	[Config.ChristmasRng.FarmToggleKey] = ChristmasRng.FarmWorker.Toggle,
	[Config.EventPass.ToggleKey] = EventPass.Worker.Toggle,
	[Config.AutoEquipBest.ToggleKey] = EquipBest.Worker.Toggle,
	[Config.AutoDailyQuest.ToggleKey] = DailyQuest.Worker.Toggle,
	[Config.AutoRank.ToggleKey] = Rank.Worker.Toggle,
	[Config.AutoRebirth.ToggleKey] = Rebirth.Worker.Toggle,
	[Config.NewbieFlow.ToggleKey] = NewbieFlow.Worker.Toggle,
}

Util.trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or State.Destroyed then
		return
	end
	local action = keyBindings[input.KeyCode]
	if action then
		action()
	end
end))

local function destroyAll()
	if State.Destroyed then
		return
	end
	State.Destroyed = true

	for _, worker in State.Workers do
		worker.Stop()
	end
	ChristmasRng.restoreVisuals()
	UI.cancelTweens()

	for _, conn in State.Conns do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(State.Conns)

	for _, tbl in Cache do
		table.clear(tbl)
	end
	State.FarmAnchor = nil

	if UI.Blur and UI.Blur.Parent then
		UI.Blur:Destroy()
	end
	if UI.ScreenGui and UI.ScreenGui.Parent then
		UI.ScreenGui:Destroy()
	end
	if env and env.TCHubOverlay then
		env.TCHubOverlay = nil
	end
end

UI.ScreenGui.Destroying:Connect(destroyAll)

if Config.Overlay.AutoBoostFPS then
	task.defer(boostFps)
end
if Config.NewbieFlow.AutoStart then
	NewbieFlow.Worker.Start()
else
	if Config.AutoBreak.AutoStart then Break.Worker.Start() end
	if Config.AutoCollect.AutoStart then Collect.Worker.Start() end
	if Config.AutoEgg.AutoStart then Egg.Worker.Start() end
	if Config.AutoZone.AutoStart then Zone.Worker.Start() end
	if Config.AutoHoverboard.AutoStart then Hoverboard.Worker.Start() end
	if Config.AutoObby.AutoStart then Obby.Worker.Start() end
	if Config.AutoEnchant.AutoStart then Enchant.Worker.Start() end
	if Config.AutoFreeShop.AutoStart then FreeShop.Worker.Start() end
	if Config.ChristmasRng.AutoStart then ChristmasRng.UpgradeWorker.Start() end
	if Config.ChristmasRng.AutoZone then ChristmasRng.ZoneWorker.Start() end
	if Config.ChristmasRng.AutoRoll then ChristmasRng.RollWorker.Start() end
	if Config.ChristmasRng.AutoFactory then ChristmasRng.FactoryWorker.Start() end
	if Config.ChristmasRng.AutoSellPets then ChristmasRng.SellWorker.Start() end
	if Config.ChristmasRng.AutoFarmAllPets then ChristmasRng.FarmWorker.Start() end
	if Config.EventPass.AutoStart then EventPass.Worker.Start() end
	if Config.AutoEquipBest.AutoStart then EquipBest.Worker.Start() end
	if Config.AutoDailyQuest.AutoStart then DailyQuest.Worker.Start() end
	if Config.AutoRank.AutoStart then Rank.Worker.Start() end
	if Config.AutoRebirth.AutoStart then Rebirth.Worker.Start() end
end

local api = {
	Config = Config,
	SetEnabled = UI.setEnabled,
	Toggle = function() UI.setEnabled(not State.OverlayEnabled) end,
	IsEnabled = function() return State.OverlayEnabled end,
	GetStatus = UI.getStatus,
	SetStatus = UI.setStatus,
	BoostFPS = boostFps,
	GetPlayerMoney = Currency.getMoney,
	GetChristmasCurrency = ChristmasRng.getCurrency,

	AutoBreak = Break.Worker.Start,
	StopAutoBreak = Break.Worker.Stop,
	SetAutoBreak = Break.Worker.Set,
	ToggleAutoBreak = Break.Worker.Toggle,
	IsAutoBreakRunning = Break.Worker.IsRunning,

	AutoCollect = Collect.Worker.Start,
	StopAutoCollect = Collect.Worker.Stop,
	SetAutoCollect = Collect.Worker.Set,
	ToggleAutoCollect = Collect.Worker.Toggle,
	IsAutoCollectRunning = Collect.Worker.IsRunning,

	AutoEgg = Egg.Worker.Start,
	StopAutoEgg = Egg.Worker.Stop,
	SetAutoEgg = Egg.Worker.Set,
	ToggleAutoEgg = Egg.Worker.Toggle,
	IsAutoEggRunning = Egg.Worker.IsRunning,
	OpenEgg = Egg.openOnce,
	OpenMultiEgg = Egg.openMulti,
	SetEggTarget = Egg.setTarget,
	SetEggList = Egg.setList,
	GetTaggedEggs = Egg.getTaggedNames,
	TeleportToEgg = Egg.teleportTo,

	AutoZone = Zone.Worker.Start,
	StopAutoZone = Zone.Worker.Stop,
	SetAutoZone = Zone.Worker.Set,
	ToggleAutoZone = Zone.Worker.Toggle,
	IsAutoZoneRunning = Zone.Worker.IsRunning,
	BuyZone = Zone.buyOnce,
	GetBestUnlockedZone = Zone.getBestUnlockedZone,
	TeleportToBestZone = Zone.teleportToBestZone,

	AutoHoverboard = Hoverboard.Worker.Start,
	StopAutoHoverboard = Hoverboard.Worker.Stop,
	SetAutoHoverboard = Hoverboard.Worker.Set,
	ToggleAutoHoverboard = Hoverboard.Worker.Toggle,
	IsAutoHoverboardRunning = Hoverboard.Worker.IsRunning,
	EquipHoverboard = Hoverboard.equip,
	UnequipHoverboard = Hoverboard.unequip,

	AutoObby = Obby.Worker.Start,
	StopAutoObby = Obby.Worker.Stop,
	SetAutoObby = Obby.Worker.Set,
	ToggleAutoObby = Obby.Worker.Toggle,
	IsAutoObbyRunning = Obby.Worker.IsRunning,
	JoinObby = Obby.join,
	CompleteObby = Obby.complete,
	ClaimInstanceChest = Obby.claimChest,

	AutoEnchant = Enchant.Worker.Start,
	StopAutoEnchant = Enchant.Worker.Stop,
	SetAutoEnchant = Enchant.Worker.Set,
	ToggleAutoEnchant = Enchant.Worker.Toggle,
	IsAutoEnchantRunning = Enchant.Worker.IsRunning,
	BuyEnchant = Enchant.buyOnce,

	AutoFreeShop = FreeShop.Worker.Start,
	StopAutoFreeShop = FreeShop.Worker.Stop,
	SetAutoFreeShop = FreeShop.Worker.Set,
	ToggleAutoFreeShop = FreeShop.Worker.Toggle,
	IsAutoFreeShopRunning = FreeShop.Worker.IsRunning,
	ClaimFreeShop = FreeShop.claimOnce,

	AutoChristmasRng = ChristmasRng.UpgradeWorker.Start,
	StopAutoChristmasRng = ChristmasRng.UpgradeWorker.Stop,
	SetAutoChristmasRng = ChristmasRng.UpgradeWorker.Set,
	ToggleAutoChristmasRng = ChristmasRng.UpgradeWorker.Toggle,
	IsAutoChristmasRngRunning = ChristmasRng.UpgradeWorker.IsRunning,
	UpgradeChristmasRng = ChristmasRng.upgradeOnce,
	SetChristmasUpgrades = ChristmasRng.setUpgrades,

	AutoChristmasZone = ChristmasRng.ZoneWorker.Start,
	StopAutoChristmasZone = ChristmasRng.ZoneWorker.Stop,
	SetAutoChristmasZone = ChristmasRng.ZoneWorker.Set,
	ToggleAutoChristmasZone = ChristmasRng.ZoneWorker.Toggle,
	IsAutoChristmasZoneRunning = ChristmasRng.ZoneWorker.IsRunning,
	BuyChristmasZone = ChristmasRng.buyZoneOnce,

	AutoChristmasRoll = ChristmasRng.RollWorker.Start,
	StopAutoChristmasRoll = ChristmasRng.RollWorker.Stop,
	SetAutoChristmasRoll = ChristmasRng.RollWorker.Set,
	ToggleAutoChristmasRoll = ChristmasRng.RollWorker.Toggle,
	IsAutoChristmasRollRunning = ChristmasRng.RollWorker.IsRunning,
	RollChristmasAura = ChristmasRng.rollOnce,
	ClickRollButton = ChristmasRng.clickRollButton,
	SetRollVisualsDisabled = ChristmasRng.setVisualsDisabled,

	AutoPeppermintFactory = ChristmasRng.FactoryWorker.Start,
	StopAutoPeppermintFactory = ChristmasRng.FactoryWorker.Stop,
	SetAutoPeppermintFactory = ChristmasRng.FactoryWorker.Set,
	ToggleAutoPeppermintFactory = ChristmasRng.FactoryWorker.Toggle,
	IsAutoPeppermintFactoryRunning = ChristmasRng.FactoryWorker.IsRunning,
	BindPeppermintFactoryPet = ChristmasRng.bindFactoryPet,

	AutoChristmasSellPets = ChristmasRng.SellWorker.Start,
	StopAutoChristmasSellPets = ChristmasRng.SellWorker.Stop,
	SetAutoChristmasSellPets = ChristmasRng.SellWorker.Set,
	ToggleAutoChristmasSellPets = ChristmasRng.SellWorker.Toggle,
	IsAutoChristmasSellPetsRunning = ChristmasRng.SellWorker.IsRunning,
	GetSellablePets = ChristmasRng.getSellablePets,
	SellBelowBestPets = ChristmasRng.sellBelowBestPets,

	AutoChristmasFarm = ChristmasRng.FarmWorker.Start,
	StopAutoChristmasFarm = ChristmasRng.FarmWorker.Stop,
	SetAutoChristmasFarm = ChristmasRng.FarmWorker.Set,
	ToggleAutoChristmasFarm = ChristmasRng.FarmWorker.Toggle,
	IsAutoChristmasFarmRunning = ChristmasRng.FarmWorker.IsRunning,
	GetChristmasPetProgress = ChristmasRng.getPetProgress,
	IsChristmasEventActive = ChristmasRng.isEventActive,

	AutoEventPass = EventPass.Worker.Start,
	StopAutoEventPass = EventPass.Worker.Stop,
	SetAutoEventPass = EventPass.Worker.Set,
	ToggleAutoEventPass = EventPass.Worker.Toggle,
	IsAutoEventPassRunning = EventPass.Worker.IsRunning,
	GetEventPass = EventPass.getPassData,
	BuyEventPassItem = EventPass.buyItem,

	AutoEquipBest = EquipBest.Worker.Start,
	StopAutoEquipBest = EquipBest.Worker.Stop,
	SetAutoEquipBest = EquipBest.Worker.Set,
	ToggleAutoEquipBest = EquipBest.Worker.Toggle,
	IsAutoEquipBestRunning = EquipBest.Worker.IsRunning,
	EquipBestPets = EquipBest.equipNow,

	AutoDailyQuest = DailyQuest.Worker.Start,
	StopAutoDailyQuest = DailyQuest.Worker.Stop,
	SetAutoDailyQuest = DailyQuest.Worker.Set,
	ToggleAutoDailyQuest = DailyQuest.Worker.Toggle,
	IsAutoDailyQuestRunning = DailyQuest.Worker.IsRunning,
	ClaimDailyQuest = DailyQuest.claimReward,

	AutoRank = Rank.Worker.Start,
	StopAutoRank = Rank.Worker.Stop,
	SetAutoRank = Rank.Worker.Set,
	ToggleAutoRank = Rank.Worker.Toggle,
	IsAutoRankRunning = Rank.Worker.IsRunning,
	GetCurrentRank = Rank.getCurrentRank,
	GetMaxRank = Rank.getMaxRank,
	ClaimRankRewards = Rank.claimRewards,

	AutoRebirth = Rebirth.Worker.Start,
	StopAutoRebirth = Rebirth.Worker.Stop,
	SetAutoRebirth = Rebirth.Worker.Set,
	ToggleAutoRebirth = Rebirth.Worker.Toggle,
	IsAutoRebirthRunning = Rebirth.Worker.IsRunning,
	GetCurrentRebirth = Rebirth.getCurrentRebirth,
	RebirthOnce = Rebirth.rebirthOnce,

	NewPlayerFlow = NewbieFlow.Worker.Start,
	StopNewPlayerFlow = NewbieFlow.Worker.Stop,
	SetNewPlayerFlow = NewbieFlow.Worker.Set,
	ToggleNewPlayerFlow = NewbieFlow.Worker.Toggle,
	IsNewPlayerFlowRunning = NewbieFlow.Worker.IsRunning,
	IsNewPlayer = NewbieFlow.isNewPlayer,
	PickStarterPet = NewbieFlow.pickStarterPet,
	JoinChristmasRng = NewbieFlow.joinChristmasRng,
	IsInChristmasRng = NewbieFlow.isInChristmasRng,
	TryJoinChristmasRng = NewbieFlow.tryJoinChristmasRng,
	StartBaseWorldFarm = NewbieFlow.startBaseWorldFarm,

	TeleportToFarm = Break.teleportToFarm,
	TeleportToCollect = Collect.teleportNext,
	Destroy = destroyAll,
}

if env then
	env.TCHubOverlay = api
end

return api
