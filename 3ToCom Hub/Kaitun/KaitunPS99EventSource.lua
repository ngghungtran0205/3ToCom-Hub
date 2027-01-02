--!nocheck
-- 3TC Hub — KaitunPS99EventSource.lua (Idiomatic Luau)
-- Standalone PS99 Select Starter Pet + ChristmasRNG Event Automation
-- Verified Remotes:
--   Pick Starter Pets                :InvokeServer("Cat")
--   QW_Tick                          :InvokeServer()
--   Instancing_InvokeCustomFromClient:InvokeServer("ChristmasRng", "EW_Allocate", slot)
--   Instancing_InvokeCustomFromClient:InvokeServer("ChristmasRng", "YB_Bind", stationIdx, { petUid })
--   InstanceZones_RequestPurchase    :InvokeServer("ChristmasRng", zoneIdx, cost)
--   EventPass_Get / EventPass_Buy    :InvokeServer(passName, ...)

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local localPlayer = Players.LocalPlayer
while not localPlayer do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	localPlayer = Players.LocalPlayer
end

-- ============================================================================
-- CONFIGURATION (override via getgenv().KaitunPS99Event before running)
-- ============================================================================
local Config = {
	AntiAFK = true,
	LockFps = true,
	TargetFps = 60,
	AutoBoostFPS = true,
	CleanMap = true, -- safely deletes unnecessary decorative map props & cosmetic VFX (keeps floors, chests, portals, machines, trees)
	HideOtherPlayers = true, -- hides other players' characters/effects for higher FPS
	HidePets = true, -- hides 3D pet models in __THINGS.Pets (huge FPS boost, remotes still work)
	HideOrbsAndLoot = true, -- hides 3D orb/lootbag visuals in __THINGS.Orbs & Lootbags (remotes still collect)
	Disable3DRendering = false, -- true = 0% GPU Ultra-AFK mode (can also toggle live via 3D: ON/OFF button)
	ShowStatusGui = true,
	Debug = false,

	Overlay = {
		DefaultEnabled = true, -- starts with blurry overlay ON; click Button: OFF to reveal Event Status HUD
		TitleText = "3TC Hub",
		BlurSize = 24,
		OverlayTransparency = 0.42,
		TweenDuration = 0.22,
	},

	Movement = {
		SmoothMove = true, -- smooth anchored glide (no flying/bouncing)
		MoveSpeed = 65, -- studs per second (lower = slower glide)
		MaxMoveDuration = 3.5,
		MinMoveDuration = 0.25,
		MoveToMachines = false, -- buying dice, crafting potions, upgrading dice & selling pets stay at farm (no tele)
	},

	StarterPet = {
		Enabled = true,
		PetName = "Cat", -- e.g. "Cat" or "Dog"
		RemoteName = "Pick Starter Pets", -- verified
		AutoEquipBest = true,
		EquipBestInterval = 6.0,
		EquipBestCooldown = 4.0,
		EquipBestKeywords = { "equip best", "equipbest" },
		TeamModeRemotes = { "Teams_SetMode", "CustomTeams_SetMode", "Teams: Set Mode", "Pets_SetTeamMode" },
		AutoEquipRemotes = { "Pets_SetAutoEquip", "Pets_EquipBest", "Pets: Equip Best", "EquipBest", "Pet_EquipBest" },
		ManualEquipRemotes = { "Pets_Equip", "Pets_SetEquipped" },
	},

	ChristmasRng = {
		InstanceName = "ChristmasRng",
		RngEggDirectoryName = "RngEgg | ChristmasRng",
		RemoteName = "Instancing_InvokeCustomFromClient", -- verified

		-- Auto Join ChristmasRNG portal
		AutoJoin = true,
		JoinRetries = 3,
		JoinVerifyDelay = 1.5,
		JoinRemoteName = nil, -- unverified; touches physical portal when nil

		-- Auto Roll (verified QW_Tick — pure remote rolling)
		AutoRoll = true,
		RollToggleKey = Enum.KeyCode.Semicolon,
		RollRemoteName = "QW_Tick", -- verified
		RollInterval = 0.25,
		DisableRollVisuals = true,
		RollVisualKeywords = { "roll", "rngroll", "auraroll", "cutscene", "eggopen", "hatch", "spinner" },

		-- Auto Upgrade ("EventUpgrade" tag + EW_Allocate, buy all when affordable)
		AutoUpgrade = true,
		UpgradeToggleKey = Enum.KeyCode.Minus,
		UpgradeActionName = "EW_Allocate", -- verified
		UpgradeTags = { "EventUpgrade" }, -- verified
		UpgradeCostAttrs = { "Cost", "Price", "UpgradeCost", "Coins" },
		UpgradeIds = { 1, 2, 3, 4, 5, 6, 100, 101, 920 },
		UpgradePriority = {
			{ "roll speed", "rollspeed", "speed" }, -- 1. Roll Speed
			{ "auto roll", "autoroll" }, -- 2. Auto Roll
			{ "lucky break", "luckybreak", "super lucky", "superlucky" }, -- 3. Lucky Break & Super Lucky
			{ "double roll", "doubleroll" }, -- 4. Double Roll
			{ "potion" }, -- 5. Potion
			{ "jingle bell", "jinglebell", "jingle" }, -- 6. Jingle Bell
		},
		UpgradeInterval = 1.2,
		UpgradeDelay = 0.15,
		MaxBuyAllPerPass = 25,

		-- Auto Open Zone in ChristmasRNG (verified InstanceZones_RequestPurchase)
		AutoZone = true,
		ZoneToggleKey = Enum.KeyCode.Quote,
		ZoneRemoteName = "InstanceZones_RequestPurchase", -- verified
		ZoneInterval = 2.0,
		InstanceZones = {
			{ Index = 2, Cost = 45000 },
		},

		-- Auto Peppermint Factory (verified YB_Bind)
		AutoFactory = true,
		FactoryToggleKey = Enum.KeyCode.Slash,
		FactoryActionName = "YB_Bind", -- verified
		FactoryStations = { 1, 2, 3, 4 },
		FactoryInterval = 5.0,
		FactoryPetUids = {}, -- empty = auto-read from Save.Inventory.Pet

		-- Auto Farm All 26 Pets & keep farming until event ends
		AutoFarmAllPets = true,
		FarmToggleKey = Enum.KeyCode.BackSlash,
		FarmCheckInterval = 5.0,
		KeepFarmingUntilEventEnd = true,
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

		-- Auto Sell Pets Below Best Pet (NEVER sells Huge / Titanic / Gargantuan / Locked / Best)
		AutoSellPets = true,
		SellToggleKey = Enum.KeyCode.F9,
		SellInterval = 8.0,
		MerchantName = "ChristmasRngPetMerchant", -- verified
		ApproachRemoteName = "Machines: Mark Approached", -- verified
		SellRemoteName = "SW_Steer", -- verified ({ [id] = { t = 3, v = tostring(UserId) } })
		SellActionType = 3, -- verified t = 3
		SellTargetValue = nil, -- nil = tostring(localPlayer.UserId)
		SellActionName = nil,
		ProtectedPetKeywords = { "huge", "titanic", "gargantuan" },

		-- Disable Crafting & Selling Machine Popup Visuals / Particles
		DisableCraftingSellVisuals = true,
		DisablePopups = true, -- instantly suppresses "Oops!", "Message", "Prompt", "Unlock ... in Upgrades!", etc.
		PopupGuiKeywords = {
			"message",
			"prompt",
			"popup",
			"alert",
			"dialog",
			"modal",
			"error",
			"notice",
			"oops",
		},
		MachineVisualKeywords = {
			"merchant",
			"petmerchant",
			"dicemerchant",
			"dicetable",
			"crafting",
			"craft",
			"halloween",
			"sell",
			"craftanim",
			"dicecraft",
			"potioncraft",
			"shop",
			"exclusiveshop",
			"store",
			"foreverpack",
			"vending",
		},

		-- Auto Buy Dice (ChristmasRngDiceMerchant) & Craft/Use Best Dice (ChristmasRngDiceTable)
		AutoDiceMerchant = true,
		DiceMerchantName = "ChristmasRngDiceMerchant", -- verified
		DiceMode = "both", -- "craft" = craft only, "use" = use directly, "both" = craft best & use when no buff
		DiceMerchantInterval = 6.0,
		DiceBuyRemoteName = nil, -- unverified; clicks Merchant Buy UI when nil

		AutoCraftDice = true,
		DiceTableName = "ChristmasRngDiceTable", -- verified
		DiceCraftInterval = 5.0,
		DiceCraftRemoteName = nil, -- unverified; clicks Dice Table Craft UI when nil

		-- Verified remote for consuming Lucky Dice & Luck Buff items (e.g. VO_Deliver:InvokeServer("Lucky Dice II V3", 1))
		DiceUseRemoteName = "VO_Deliver", -- verified
		AutoUseLuckItems = true,
		LuckBuffKeywords = {
			"lucky dice",
			"mega lucky dice",
			"fire dice",
			"golden dice",
			"dice",
			"lucky",
			"clover",
			"cocktail",
		},
		LuckUseCooldown = 12.0,

		-- Auto Craft Best Potion (verified HalloweenCraftingMachine_GetQueue)
		AutoCraftPotion = true,
		PotionQueueRemoteName = "HalloweenCraftingMachine_GetQueue", -- verified
		PotionCraftRemoteName = nil, -- unverified; clicks Crafting UI Craft button when nil
		PotionCraftInterval = 6.0,

		-- Auto Break Event Chest + Auto Farm Season Pass Station Breakables (Snow Globe) & Collect Loot
		AutoBreakChest = true,
		AutoFarmPass = true, -- farms Snow Globe / station breakables & collects loot for Season Pass Quests beside chests
		ChestDealDamageRemote = "Breakables_PlayerDealDamage", -- verified
		ChestJoinPetsRemote = "Breakables_JoinPetBulk", -- verified
		ChestIds = { "171073" }, -- verified chest breakable ID + auto-detects any spawned chest breakable
		ChestDamageInterval = 0.15,

		-- Auto Decorate Christmas Tree (verified QL_View)
		AutoDecorateTree = true,
		TreeViewActionName = "QL_View", -- verified
		TreeDecorateActionName = nil, -- unverified; clicks Tree UI Decorate button when nil
		TreeInterval = 6.0,

		-- Auto Collect Hidden Presents (1:1 with Library.Util.ChristmasRngHidden — permanently boosts Golden/Rainbow/Shiny odds)
		AutoHiddenPresents = true,
		HiddenPresentInterval = 6.0,

		EventCurrencyKeywords = { "christmasrngcoins", "christmas", "gingerbread", "snowflake", "candy", "event", "rng" },
		MinCurrency = 0,
	},

	EventPass = {
		Enabled = true,
		ToggleKey = Enum.KeyCode.Comma,
		Interval = 3.0,
		BuyDelay = 0.2,
		Tags = { "EventPasses" }, -- verified
		PassNames = { "Winter 2026" },
		GetRemoteName = "EventPass_Get", -- verified
		BuyRemoteName = "EventPass_Buy", -- verified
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
			{
				Pass = "Winter 2026",
				Id = "w2_sled_1_1",
				Side = "E",
				Cost = {
					A = 12000,
					S = "E",
					T = 1,
					C = "Currency",
					I = "ChristmasRngCoins",
				},
			},
		},
	},

	-- Auto Claim Free Forever Pack (STRICTLY free rewards only — NEVER spends Robux)
	AutoFreePack = {
		Enabled = true,
		Interval = 15.0,
		PackNames = { "Default" },
		SeenRemoteName = "Exclusive Shop: Seen", -- verified
		ClaimRemoteName = "ForeverPacks: Claim Free", -- verified
	},
}

-- ============================================================================
-- RUNTIME STATE & USER CONFIG MERGE
-- ============================================================================
local env = if typeof(getgenv) == "function" then getgenv() else nil
if env and typeof(env.KaitunPS99EventAPI) == "table" and typeof(env.KaitunPS99EventAPI.Destroy) == "function" then
	pcall(env.KaitunPS99EventAPI.Destroy)
end

local function applyOverrides(dst, src)
	if type(src) ~= "table" then
		return
	end
	for k, v in src do
		if type(v) == "table" and type(dst[k]) == "table" and #v == 0 then
			applyOverrides(dst[k], v)
		elseif dst[k] ~= nil then
			dst[k] = v
		end
	end
end

if env and type(env.KaitunPS99Event) == "table" then
	applyOverrides(Config, env.KaitunPS99Event)
end

local State = {
	Destroyed = false,
	RollVisualsDisabled = false,
	Conns = {},
	RollVisualConns = {},
	Workers = {},
}

local Cache = {
	EventUpgrades = {},
	PurchasedZones = {},
	BoundStations = {},
	EventPasses = {},
	ClaimedPassItems = {},
	SuppressedGuis = {},
}

local SUFFIX = { k = 1e3, m = 1e6, b = 1e9, t = 1e12, qa = 1e15, qi = 1e18, sx = 1e21, sp = 1e24 }
local hasFireTouch = typeof(firetouchinterest) == "function"

-- ============================================================================
-- UTILITIES
-- ============================================================================
local Util = {}

function Util.trackConn(conn)
	table.insert(State.Conns, conn)
	return conn
end

function Util.log(tag, ...)
	if Config.Debug then
		print(tag, ...)
	end
end

function Util.getRemote(name, timeout)
	if not name or name == "" then
		return nil
	end
	local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", timeout or 5)
	if not net then
		return nil
	end
	return net:FindFirstChild(name) or (if (timeout or 0) > 0 then net:WaitForChild(name, timeout) else nil)
end

function Util.callRemote(remote, ...)
	if not remote then
		return false, "missing remote"
	end
	if remote:IsA("RemoteFunction") then
		return pcall(remote.InvokeServer, remote, ...)
	elseif remote:IsA("RemoteEvent") then
		local ok, err = pcall(remote.FireServer, remote, ...)
		return ok, err
	end
	return false, "unsupported remote class"
end

function Util.parseNumber(raw)
	if type(raw) == "number" then
		return raw
	end
	if type(raw) ~= "string" then
		return nil
	end
	local clean = raw:lower():gsub("[,%s]", "")
	local numStr, suf = clean:match("([%d%.]+)(%a*)")
	local n = tonumber(numStr)
	if not n then
		return nil
	end
	return n * (SUFFIX[suf] or 1)
end

function Util.getRootPart()
	local char = localPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function Util.getSaveData()
	local lib = ReplicatedStorage:FindFirstChild("Library")
	local client = lib and lib:FindFirstChild("Client")
	local saveMod = client and client:FindFirstChild("Save")
	if saveMod and saveMod:IsA("ModuleScript") then
		local okReq, Save = pcall(require, saveMod)
		if okReq and type(Save) == "table" and type(Save.Get) == "function" then
			local okGet, data = pcall(Save.Get)
			if okGet and type(data) == "table" then
				return data
			end
		end
	end
	return nil
end

function Util.clickGuiButton(btn)
	if not btn or not btn:IsA("GuiButton") then
		return false
	end
	if typeof(firesignal) == "function" then
		local ok1 = pcall(firesignal, btn.MouseButton1Click)
		local ok2 = pcall(firesignal, btn.Activated)
		if ok1 or ok2 then
			return true
		end
	end
	if typeof(getconnections) == "function" then
		local fired = false
		for _, sig in { btn.MouseButton1Click, btn.Activated } do
			local okConns, conns = pcall(getconnections, sig)
			if okConns and type(conns) == "table" then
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
		if fired then
			return true
		end
	end
	return false
end

function Util.touchPart(part, offset)
	local root = Util.getRootPart()
	if not root or not part or not part:IsA("BasePart") then
		return false
	end
	if hasFireTouch then
		pcall(firetouchinterest, root, part, false)
		task.wait(0.05)
		pcall(firetouchinterest, root, part, true)
		return true
	end
	root.CFrame = CFrame.new(part.Position + (offset or Vector3.new(0, 3, 0)))
	return true
end

local activeMoveTween = nil

function Util.getInstancePosition(inst)
	if not inst then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		local ok, cf = pcall(inst.GetPivot, inst)
		if ok and typeof(cf) == "CFrame" then
			return cf.Position
		end
		local p = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		return if p then p.Position else nil
	end
	local p = inst:FindFirstChildWhichIsA("BasePart", true)
	return if p then p.Position else nil
end

local isMovingLock = false

function Util.smoothMoveTo(targetCFrameOrPos, customSpeed)
	if State.Destroyed then
		return false
	end
	local root = Util.getRootPart()
	if not root then
		return false
	end

	local targetCF = if typeof(targetCFrameOrPos) == "CFrame"
		then targetCFrameOrPos
		elseif typeof(targetCFrameOrPos) == "Vector3" then CFrame.new(targetCFrameOrPos)
		else nil
	if not targetCF then
		return false
	end

	-- Prevent multiple workers from fighting over character position simultaneously
	if isMovingLock then
		return false
	end

	local mCfg = Config.Movement
	local dist = (root.Position - targetCF.Position).Magnitude
	if dist <= 6 then
		return true
	end

	if not mCfg.SmoothMove then
		return pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = targetCF
		end)
	end

	if activeMoveTween then
		pcall(activeMoveTween.Cancel, activeMoveTween)
		activeMoveTween = nil
	end

	isMovingLock = true
	local speed = math.max(15, tonumber(customSpeed or mCfg.MoveSpeed) or 65)
	local duration = math.clamp(dist / speed, tonumber(mCfg.MinMoveDuration) or 0.25, tonumber(mCfg.MaxMoveDuration) or 3.5)

	local char = localPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	-- Anchor HRP during glide so gravity/physics never fight the tween or cause flying/bouncing
	pcall(function()
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end
		root.Anchored = true
	end)

	local tw = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = targetCF })
	activeMoveTween = tw
	tw:Play()

	local finished = false
	local conn = tw.Completed:Connect(function()
		finished = true
	end)
	local deadline = os.clock() + duration + 0.15
	while not finished and not State.Destroyed and activeMoveTween == tw and os.clock() < deadline do
		task.wait(0.05)
	end
	pcall(function() conn:Disconnect() end)

	if activeMoveTween == tw then
		activeMoveTween = nil
	end

	pcall(function()
		if root and root.Parent then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.Anchored = false
		end
	end)
	isMovingLock = false
	return not State.Destroyed
end

function Util.createWorker(name, runFn, onStop)
	local worker = { Name = name, Running = false }
	function worker.Start()
		if State.Destroyed or worker.Running then
			return
		end
		worker.Running = true
		task.spawn(function()
			runFn(worker)
			worker.Running = false
			if onStop then
				pcall(onStop)
			end
		end)
	end
	function worker.Stop()
		if not worker.Running then
			return
		end
		worker.Running = false
		if onStop then
			pcall(onStop)
		end
	end
	function worker.Set(enabled)
		if enabled then
			worker.Start()
		else
			worker.Stop()
		end
	end
	function worker.Toggle()
		worker.Set(not worker.Running)
		print("[" .. name .. "]", worker.Running and "ON" or "OFF")
	end
	function worker.IsRunning()
		return worker.Running
	end
	table.insert(State.Workers, worker)
	return worker
end

-- ============================================================================
-- ANTI-AFK & FPS CAP
-- ============================================================================
if Config.AntiAFK then
	Util.trackConn(localPlayer.Idled:Connect(function()
		if State.Destroyed then
			return
		end
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end))
end

local function applyFpsCap(fps)
	local target = tonumber(fps) or tonumber(Config.TargetFps) or 60
	if typeof(setfpscap) == "function" then
		pcall(setfpscap, target)
	elseif typeof(set_fps_cap) == "function" then
		pcall(set_fps_cap, target)
	end
end

if Config.LockFps then
	applyFpsCap(Config.TargetFps)
	task.delay(5, function()
		if not State.Destroyed and Config.LockFps then
			applyFpsCap(Config.TargetFps)
		end
	end)
end

-- ============================================================================
-- 3TC HUB BLURRY OVERLAY UI + ON/OFF BUTTON + EVENT STATUS HUD
-- ============================================================================
local Status = {}
do
	local oCfg = Config.Overlay
	State.OverlayEnabled = oCfg.DefaultEnabled and true or false
	State.Status = {
		Doing = "Initializing...",
		Next = "Select Starter Pet",
	}

	local statusGui, blurEffect = nil, nil
	local overlayDoingLabel, overlayNextLabel = nil, nil
	local hudDoingLabel, hudNextLabel = nil, nil
	local activeTweens = {}

	local function resolveGuiParent()
		if typeof(gethui) == "function" then
			local ok, hui = pcall(gethui)
			if ok and typeof(hui) == "Instance" then
				return hui
			end
		end
		local okCore, coreGui = pcall(game.GetService, game, "CoreGui")
		if okCore and coreGui then
			local okTest = pcall(function()
				local f = Instance.new("Folder")
				f.Parent = coreGui
				f:Destroy()
			end)
			if okTest then
				return coreGui
			end
		end
		return localPlayer:WaitForChild("PlayerGui")
	end

	local function formatElapsed(seconds)
		if seconds ~= seconds or seconds < 0 or seconds == math.huge then
			return "00:00:00"
		end
		local total = math.floor(seconds)
		return string.format("%02d:%02d:%02d", math.floor(total / 3600), math.floor((total % 3600) / 60), total % 60)
	end

	local function cancelTweens()
		for _, tw in activeTweens do
			tw:Cancel()
		end
		table.clear(activeTweens)
	end

	local function addStroke(parent, color, thickness, transparency)
		local s = Instance.new("UIStroke")
		s.Color = color
		s.Thickness = thickness
		s.Transparency = transparency
		s.Parent = parent
		return s
	end

	local setEnabledImpl = nil

	if Config.ShowStatusGui then
		local existingBlur = Lighting:FindFirstChild("3TCHubEventBlur")
		if existingBlur then
			existingBlur:Destroy()
		end

		local blur = Instance.new("BlurEffect")
		blur.Name = "3TCHubEventBlur"
		blur.Size = if State.OverlayEnabled then oCfg.BlurSize else 0
		blur.Enabled = State.OverlayEnabled
		blur.Parent = Lighting
		blurEffect = blur

		local gui = Instance.new("ScreenGui")
		gui.Name = "KaitunPS99EventStatus"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.DisplayOrder = 950
		gui.Parent = resolveGuiParent()
		statusGui = gui

		-- Dark blurry backdrop
		local backdrop = Instance.new("Frame")
		backdrop.Name = "Backdrop"
		backdrop.Size = UDim2.fromScale(1, 1)
		backdrop.BackgroundColor3 = Color3.fromRGB(8, 13, 22)
		backdrop.BackgroundTransparency = if State.OverlayEnabled then oCfg.OverlayTransparency else 1
		backdrop.BorderSizePixel = 0
		backdrop.Visible = State.OverlayEnabled
		backdrop.Parent = gui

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

		-- Center overlay stack (3TC Hub + Timelapse + FPS + Doing + Next)
		local centerStack = Instance.new("Frame")
		centerStack.Name = "CenterStack"
		centerStack.AnchorPoint = Vector2.new(0.5, 0.5)
		centerStack.Position = UDim2.fromScale(0.5, 0.5)
		centerStack.Size = UDim2.fromOffset(560, 250)
		centerStack.BackgroundTransparency = 1
		centerStack.Visible = State.OverlayEnabled
		centerStack.Parent = gui

		local stackLayout = Instance.new("UIListLayout")
		stackLayout.FillDirection = Enum.FillDirection.Vertical
		stackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		stackLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		stackLayout.SortOrder = Enum.SortOrder.LayoutOrder
		stackLayout.Padding = UDim.new(0, 8)
		stackLayout.Parent = centerStack

		local function makeOverlayLabel(name, order, height, font, text, size, color, strokeThick, strokeTrans)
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
			local st = addStroke(lbl, Color3.fromRGB(10, 14, 22), strokeThick, if State.OverlayEnabled then strokeTrans else 1)
			return lbl, st
		end

		local titleLabel, titleStroke = makeOverlayLabel("Title", 1, 62, Enum.Font.GothamBlack, oCfg.TitleText, 54, Color3.fromRGB(242, 246, 255), 2.2, 0.35)
		local timerLabel, timerStroke = makeOverlayLabel("Timelapse", 2, 40, Enum.Font.Code, "00:00:00", 32, Color3.fromRGB(210, 255, 245), 1.6, 0.42)
		local fpsLabel, fpsStroke = makeOverlayLabel("FPS", 3, 26, Enum.Font.Code, "FPS: 0", 18, Color3.fromRGB(205, 224, 232), 1.2, 0.48)
		local doingLbl, doingStroke = makeOverlayLabel("StatusDoing", 4, 24, Enum.Font.GothamSemibold, "Doing: " .. State.Status.Doing, 15, Color3.fromRGB(165, 245, 210), 1.1, 0.5)
		local nextLbl, nextStroke = makeOverlayLabel("StatusNext", 5, 22, Enum.Font.Gotham, "Next: " .. State.Status.Next, 14, Color3.fromRGB(255, 226, 150), 1.0, 0.52)
		overlayDoingLabel = doingLbl
		overlayNextLabel = nextLbl

		-- Compact top-center Event Status HUD (shown automatically when Overlay UI is OFF)
		local card = Instance.new("Frame")
		card.Name = "StatusCard"
		card.AnchorPoint = Vector2.new(0.5, 0)
		card.Position = UDim2.new(0.5, 0, 0, 14)
		card.Size = UDim2.fromOffset(420, 74)
		card.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
		card.BackgroundTransparency = 0.16
		card.BorderSizePixel = 0
		card.Visible = not State.OverlayEnabled
		card.ZIndex = 9
		card.Parent = gui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = card

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(70, 96, 132)
		stroke.Thickness = 1
		stroke.Transparency = 0.35
		stroke.Parent = card

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.PaddingTop = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 8)
		pad.Parent = card

		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Vertical
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 3)
		list.Parent = card

		local header = Instance.new("TextLabel")
		header.LayoutOrder = 1
		header.Size = UDim2.new(1, 0, 0, 16)
		header.BackgroundTransparency = 1
		header.Font = Enum.Font.GothamBold
		header.Text = oCfg.TitleText .. " — Event Status"
		header.TextSize = 12
		header.TextColor3 = Color3.fromRGB(185, 205, 235)
		header.TextXAlignment = Enum.TextXAlignment.Left
		header.Parent = card

		hudDoingLabel = Instance.new("TextLabel")
		hudDoingLabel.LayoutOrder = 2
		hudDoingLabel.Size = UDim2.new(1, 0, 0, 18)
		hudDoingLabel.BackgroundTransparency = 1
		hudDoingLabel.Font = Enum.Font.GothamSemibold
		hudDoingLabel.Text = "Doing: " .. State.Status.Doing
		hudDoingLabel.TextSize = 13
		hudDoingLabel.TextColor3 = Color3.fromRGB(155, 245, 205)
		hudDoingLabel.TextXAlignment = Enum.TextXAlignment.Left
		hudDoingLabel.TextTruncate = Enum.TextTruncate.AtEnd
		hudDoingLabel.Parent = card

		hudNextLabel = Instance.new("TextLabel")
		hudNextLabel.LayoutOrder = 3
		hudNextLabel.Size = UDim2.new(1, 0, 0, 17)
		hudNextLabel.BackgroundTransparency = 1
		hudNextLabel.Font = Enum.Font.Gotham
		hudNextLabel.Text = "Next: " .. State.Status.Next
		hudNextLabel.TextSize = 12
		hudNextLabel.TextColor3 = Color3.fromRGB(255, 224, 145)
		hudNextLabel.TextXAlignment = Enum.TextXAlignment.Left
		hudNextLabel.TextTruncate = Enum.TextTruncate.AtEnd
		hudNextLabel.Parent = card

		-- Top-right ON / OFF Toggle Button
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
		toggleBtn.Parent = gui

		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 8)
		btnCorner.Parent = toggleBtn

		local btnStroke = Instance.new("UIStroke")
		btnStroke.Color = Color3.fromRGB(72, 78, 92)
		btnStroke.Thickness = 1
		btnStroke.Transparency = 0.35
		btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		btnStroke.Parent = toggleBtn

		-- Top-right 3D Rendering (Ultra-AFK 0% GPU) Toggle Button
		State.Render3DEnabled = not Config.Disable3DRendering
		local renderBtn = Instance.new("TextButton")
		renderBtn.Name = "Render3DToggleButton"
		renderBtn.AnchorPoint = Vector2.new(1, 0)
		renderBtn.Position = UDim2.new(1, -156, 0, 20)
		renderBtn.Size = UDim2.fromOffset(118, 40)
		renderBtn.AutoButtonColor = false
		renderBtn.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
		renderBtn.BackgroundTransparency = 0.08
		renderBtn.Font = Enum.Font.GothamBold
		renderBtn.Text = if State.Render3DEnabled then "3D: ON" else "3D: OFF"
		renderBtn.TextSize = 14
		renderBtn.TextColor3 = if State.Render3DEnabled then Color3.fromRGB(165, 172, 184) else Color3.fromRGB(130, 245, 185)
		renderBtn.ZIndex = 10
		renderBtn.Parent = gui

		local rCorner = Instance.new("UICorner")
		rCorner.CornerRadius = UDim.new(0, 8)
		rCorner.Parent = renderBtn

		local rStroke = Instance.new("UIStroke")
		rStroke.Color = Color3.fromRGB(72, 78, 92)
		rStroke.Thickness = 1
		rStroke.Transparency = 0.35
		rStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rStroke.Parent = renderBtn

		local function applyRender3D(enabled)
			State.Render3DEnabled = enabled and true or false
			pcall(function()
				RunService:Set3dRenderingEnabled(State.Render3DEnabled)
			end)
			renderBtn.Text = if State.Render3DEnabled then "3D: ON" else "3D: OFF"
			renderBtn.TextColor3 = if State.Render3DEnabled then Color3.fromRGB(165, 172, 184) else Color3.fromRGB(130, 245, 185)
		end

		Util.trackConn(renderBtn.MouseButton1Click:Connect(function()
			applyRender3D(not State.Render3DEnabled)
		end))
		Status._applyRender3D = applyRender3D

		local tweenInfo = TweenInfo.new(oCfg.TweenDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local function playTween(target, props)
			local tw = TweenService:Create(target, tweenInfo, props)
			table.insert(activeTweens, tw)
			tw:Play()
			return tw
		end

		local startClock = os.clock()

		setEnabledImpl = function(enabled)
			if State.Destroyed then
				return
			end
			State.OverlayEnabled = enabled and true or false
			cancelTweens()

			toggleBtn.Text = if State.OverlayEnabled then "Button: ON" else "Button: OFF"
			toggleBtn.TextColor3 = if State.OverlayEnabled then Color3.fromRGB(245, 248, 255) else Color3.fromRGB(165, 172, 184)
			card.Visible = not State.OverlayEnabled

			if State.OverlayEnabled then
				timerLabel.Text = formatElapsed(os.clock() - startClock)
				blur.Enabled = true
				backdrop.Visible = true
				centerStack.Visible = true

				playTween(blur, { Size = oCfg.BlurSize })
				playTween(backdrop, { BackgroundTransparency = oCfg.OverlayTransparency })
				playTween(titleLabel, { TextTransparency = 0 })
				playTween(timerLabel, { TextTransparency = 0 })
				playTween(fpsLabel, { TextTransparency = 0 })
				playTween(doingLbl, { TextTransparency = 0 })
				playTween(nextLbl, { TextTransparency = 0 })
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
				playTween(doingLbl, { TextTransparency = 1 })
				playTween(nextLbl, { TextTransparency = 1 })
				playTween(titleStroke, { Transparency = 1 })
				playTween(timerStroke, { Transparency = 1 })
				playTween(fpsStroke, { Transparency = 1 })
				playTween(doingStroke, { Transparency = 1 })
				playTween(nextStroke, { Transparency = 1 })

				blurTween.Completed:Connect(function(pb)
					if pb == Enum.PlaybackState.Completed and not State.OverlayEnabled and not State.Destroyed then
						blur.Enabled = false
						backdrop.Visible = false
						centerStack.Visible = false
					end
				end)
			end
		end

		Util.trackConn(toggleBtn.MouseButton1Click:Connect(function()
			setEnabledImpl(not State.OverlayEnabled)
		end))
		Util.trackConn(toggleBtn.MouseEnter:Connect(function()
			toggleBtn.BackgroundColor3 = Color3.fromRGB(34, 38, 46)
		end))
		Util.trackConn(toggleBtn.MouseLeave:Connect(function()
			toggleBtn.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
		end))

		-- Live Timelapse & FPS updater
		local frameCount, sampleStart, lastTimer = 0, startClock, ""
		Util.trackConn(RunService.RenderStepped:Connect(function()
			if State.Destroyed then
				return
			end
			local now = os.clock()
			frameCount += 1
			if State.OverlayEnabled then
				local txt = formatElapsed(now - startClock)
				if txt ~= lastTimer then
					lastTimer = txt
					timerLabel.Text = txt
				end
			end
			local elapsed = now - sampleStart
			if elapsed >= 0.5 then
				fpsLabel.Text = "FPS: " .. tostring(math.floor((frameCount / elapsed) + 0.5))
				frameCount = 0
				sampleStart = now
			end
		end))
	end

	function Status.setEnabled(enabled)
		if setEnabledImpl then
			setEnabledImpl(enabled)
		end
	end

	function Status.toggle()
		Status.setEnabled(not State.OverlayEnabled)
	end

	function Status.isEnabled()
		return State.OverlayEnabled
	end

	function Status.set(doing, nextStep)
		if State.Destroyed then
			return
		end
		if doing ~= nil then
			State.Status.Doing = tostring(doing)
			local txt = "Doing: " .. State.Status.Doing
			if overlayDoingLabel then
				overlayDoingLabel.Text = txt
			end
			if hudDoingLabel then
				hudDoingLabel.Text = txt
			end
		end
		if nextStep ~= nil then
			State.Status.Next = tostring(nextStep)
			local txt = "Next: " .. State.Status.Next
			if overlayNextLabel then
				overlayNextLabel.Text = txt
			end
			if hudNextLabel then
				hudNextLabel.Text = txt
			end
		end
	end

	function Status.get()
		return {
			Doing = State.Status.Doing,
			Next = State.Status.Next,
		}
	end

	function Status.destroy()
		cancelTweens()
		if blurEffect and blurEffect.Parent then
			blurEffect:Destroy()
		end
		if statusGui and statusGui.Parent then
			statusGui:Destroy()
		end
		blurEffect = nil
		statusGui = nil
		overlayDoingLabel = nil
		overlayNextLabel = nil
		hudDoingLabel = nil
		hudNextLabel = nil
	end
end

-- ============================================================================
-- CRASH-PROOF FPS BOOSTER (PRESERVES 3TCHubEventBlur, BATCHED QUEUE, ZERO-CLOSURE)
-- ============================================================================
local function optBasePart(inst)
	inst.Material = Enum.Material.SmoothPlastic
	inst.Reflectance = 0
	inst.CastShadow = false
end

local function optDecal(inst)
	inst.Transparency = 1
end

local function optParticle(inst)
	inst.Enabled = false
	inst.Rate = 0
end

local function optDisable(inst)
	inst.Enabled = false
end

local function optHideVisible(inst)
	inst.Visible = false
end

local function optSpecialMesh(inst)
	inst.TextureId = ""
end

local function optHideOtherCharPart(inst)
	inst.LocalTransparencyModifier = 1
	inst.CastShadow = false
end

local function boostFps()
	if State.Destroyed or State.FpsBoostApplied then
		return
	end
	State.FpsBoostApplied = true

	-- Zero-closure, zero-Destroy optimizer (safe to call on any workspace instance)
	local function optimizeInst(inst)
		if not inst or not inst.Parent then
			return
		end
		local name = inst.Name
		if name == "3TCHubEventBlur" or name == "3TCHubBlur" then
			return
		end
		if inst:IsA("BasePart") then
			pcall(optBasePart, inst)
		elseif inst:IsA("ParticleEmitter") then
			pcall(optParticle, inst)
		elseif inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke")
			or inst:IsA("Sparkles") or inst:IsA("Highlight")
			or inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight")
			or inst:IsA("Clouds")
		then
			pcall(optDisable, inst)
		elseif inst:IsA("Decal") or inst:IsA("Texture") then
			pcall(optDecal, inst)
		elseif inst:IsA("Explosion") then
			pcall(optHideVisible, inst)
		elseif inst:IsA("SpecialMesh") then
			pcall(optSpecialMesh, inst)
		end
	end

	-- Hide other players' characters & accessories (huge FPS boost in crowded servers, zero Destroy crashes)
	local function hidePlayerCharacter(plr)
		if not Config.HideOtherPlayers or plr == localPlayer then
			return
		end
		local function applyToChar(char)
			if not char or State.Destroyed then
				return
			end
			task.defer(function()
				if State.Destroyed or not char.Parent then
					return
				end
				for _, desc in char:GetDescendants() do
					if desc:IsA("BasePart") then
						pcall(optHideOtherCharPart, desc)
					elseif desc:IsA("Decal") or desc:IsA("Texture") then
						pcall(optDecal, desc)
					elseif desc:IsA("ParticleEmitter") then
						pcall(optParticle, desc)
					elseif desc:IsA("Trail") or desc:IsA("Beam") or desc:IsA("Highlight")
						or desc:IsA("PointLight") or desc:IsA("SpotLight") or desc:IsA("SurfaceLight")
					then
						pcall(optDisable, desc)
					end
				end
			end)
		end
		if plr.Character then
			applyToChar(plr.Character)
		end
		Util.trackConn(plr.CharacterAdded:Connect(applyToChar))
	end

	if Config.HideOtherPlayers then
		for _, plr in Players:GetPlayers() do
			hidePlayerCharacter(plr)
		end
		Util.trackConn(Players.PlayerAdded:Connect(hidePlayerCharacter))
	end

	-- Lighting & Sky optimizations (never mutates Lighting.Technology to avoid GPU shader recompile crash)
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		Lighting.Brightness = 1
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
		Lighting.ShadowSoftness = 0
	end)

	for _, effect in Lighting:GetChildren() do
		if effect.Name ~= "3TCHubEventBlur" and effect.Name ~= "3TCHubBlur" then
			if effect:IsA("PostEffect") then
				pcall(optDisable, effect)
			elseif effect:IsA("Atmosphere") then
				pcall(function()
					effect.Density = 0
					effect.Haze = 0
					effect.Glare = 0
				end)
			elseif effect:IsA("Sky") then
				pcall(function()
					effect.CelestialBodiesShown = false
					effect.StarCount = 0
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
		local SoundService = game:GetService("SoundService")
		SoundService.AmbientReverb = Enum.ReverbType.NoReverb
	end)

	pcall(function()
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
	end)

	-- Throttled initial workspace sweep (yields every 120 instances to prevent freeze/crash)
	task.spawn(function()
		local descendants = workspace:GetDescendants()
		for i, inst in descendants do
			if State.Destroyed then
				return
			end
			optimizeInst(inst)
			if i % 120 == 0 then
				task.wait()
			end
		end
	end)

	-- PS99 __THINGS heavy-entity visual hider (hides 3D Pets, Orbs & Lootbags via LocalTransparencyModifier = 1; remotes keep working)
	local function hideEntityInst(inst)
		if not inst or not inst.Parent then
			return
		end
		if inst:IsA("BasePart") then
			pcall(optHideOtherCharPart, inst)
		elseif inst:IsA("ParticleEmitter") then
			pcall(optParticle, inst)
		elseif inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Highlight")
			or inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight")
			or inst:IsA("BillboardGui") or inst:IsA("SurfaceGui")
		then
			pcall(optDisable, inst)
		elseif inst:IsA("Decal") or inst:IsA("Texture") then
			pcall(optDecal, inst)
		end
	end

	local hiddenQueue = {}
	local MAX_HIDDEN_QUEUE = 2000
	local function watchHeavyFolder(folder)
		if not folder then
			return
		end
		task.spawn(function()
			local descs = folder:GetDescendants()
			for i, inst in descs do
				if State.Destroyed or not folder.Parent then
					return
				end
				hideEntityInst(inst)
				if i % 100 == 0 then
					task.wait()
				end
			end
		end)
		Util.trackConn(folder.DescendantAdded:Connect(function(inst)
			if State.Destroyed then
				return
			end
			if #hiddenQueue < MAX_HIDDEN_QUEUE then
				table.insert(hiddenQueue, inst)
			end
		end))
	end

	task.spawn(function()
		local things = workspace:FindFirstChild("__THINGS") or workspace:WaitForChild("__THINGS", 15)
		if State.Destroyed or not things then
			return
		end
		if Config.HidePets then
			watchHeavyFolder(things:FindFirstChild("Pets"))
		end
		if Config.HideOrbsAndLoot then
			watchHeavyFolder(things:FindFirstChild("Orbs"))
			watchHeavyFolder(things:FindFirstChild("Lootbags"))
		end
		Util.trackConn(things.ChildAdded:Connect(function(child)
			if State.Destroyed then
				return
			end
			if Config.HidePets and child.Name == "Pets" then
				watchHeavyFolder(child)
			elseif Config.HideOrbsAndLoot and (child.Name == "Orbs" or child.Name == "Lootbags") then
				watchHeavyFolder(child)
			end
		end))
	end)

	-- Batched queue for newly spawned instances (prevents DescendantAdded spam & C-stack/GC crashes)
	local pendingQueue = {}
	local MAX_QUEUE = 1500
	Util.trackConn(workspace.DescendantAdded:Connect(function(inst)
		if State.Destroyed then
			return
		end
		if #pendingQueue < MAX_QUEUE then
			table.insert(pendingQueue, inst)
		end
	end))

	task.spawn(function()
		while not State.Destroyed do
			local count = #pendingQueue
			if count > 0 then
				local batch = math.min(count, 80)
				for i = 1, batch do
					local inst = pendingQueue[i]
					if inst then
						optimizeInst(inst)
					end
				end
				if batch >= count then
					table.clear(pendingQueue)
				else
					local remaining = count - batch
					table.move(pendingQueue, batch + 1, count, 1)
					for i = remaining + 1, count do
						pendingQueue[i] = nil
					end
				end
			end

			local hCount = #hiddenQueue
			if hCount > 0 then
				local hBatch = math.min(hCount, 100)
				for i = 1, hBatch do
					local inst = hiddenQueue[i]
					if inst then
						hideEntityInst(inst)
					end
				end
				if hBatch >= hCount then
					table.clear(hiddenQueue)
				else
					local remaining = hCount - hBatch
					table.move(hiddenQueue, hBatch + 1, hCount, 1)
					for i = remaining + 1, hCount do
						hiddenQueue[i] = nil
					end
				end
			end
			task.wait(0.15)
		end
		table.clear(pendingQueue)
		table.clear(hiddenQueue)
	end)
end

local function optDestroy(inst)
	if inst and inst.Parent then
		inst:Destroy()
	end
end

local MAP_PROTECTED_KEYWORDS = {
	"floor", "ground", "baseplate", "platform", "bridge", "path", "road", "stair", "ramp",
	"spawn", "gate", "zone", "portal", "teleport", "door", "chest", "egg", "breakable",
	"orb", "lootbag", "pet", "machine", "merchant", "dice", "potion", "craft", "factory",
	"peppermint", "present", "christmastree", "xmastree", "christmas_tree", "decorate",
	"quest", "bell", "elf", "sled", "upgrade", "shop", "vending", "booth", "stand",
	"hitbox", "trigger", "bound", "barrier", "3tchub",
}

local MAP_DECOR_KEYWORDS = {
	"bush", "grass", "foliage", "flower", "leaf", "leaves", "rock", "boulder", "cliff",
	"mountain", "fence", "lamp", "lantern", "streetlight", "bench", "snowflake", "icicle",
	"snowman", "banner", "balloon", "confetti", "firework", "scenery", "decor", "decoration",
	"prop", "background", "skybox", "cloud", "waterfall", "fountain", "statue", "chimney",
	"shrub", "hedge", "pebble", "pine", "spruce",
}

local function hasAnyKeyword(lowerStr, list)
	for _, kw in list do
		if string.find(lowerStr, kw, 1, true) then
			return true
		end
	end
	return false
end

local function isSafeToDeleteMapProp(inst)
	if not inst or not inst.Parent then
		return false
	end
	if inst:IsA("Terrain") or inst:IsA("Camera") then
		return false
	end
	-- Never delete any player's character or anything inside it
	for _, plr in Players:GetPlayers() do
		if plr.Character and (inst == plr.Character or inst:IsDescendantOf(plr.Character)) then
			return false
		end
	end
	local lowerName = inst.Name:lower()
	if hasAnyKeyword(lowerName, MAP_PROTECTED_KEYWORDS) then
		return false
	end
	-- Check ancestor names up to workspace so we never delete parts of portals/machines/chests/floors
	local cur = inst.Parent
	while cur and cur ~= workspace and cur ~= game do
		local cLower = cur.Name:lower()
		if cLower == "breakables" or cLower == "pets" or cLower == "orbs" or cLower == "lootbags"
			or cLower == "eggs" or cLower == "customeggs" or cLower == "instances"
			or hasAnyKeyword(cLower, MAP_PROTECTED_KEYWORDS)
		then
			return false
		end
		cur = cur.Parent
	end
	-- Never delete large collidable floor/walkable surfaces
	if inst:IsA("BasePart") and inst.CanCollide and (inst.Size.X >= 20 or inst.Size.Z >= 20) then
		return false
	end
	-- Never delete anything interactive or holding a Humanoid/Seat
	if inst:FindFirstChildWhichIsA("ProximityPrompt", true)
		or inst:FindFirstChildWhichIsA("ClickDetector", true)
		or inst:FindFirstChildWhichIsA("TouchTransmitter", true)
		or inst:FindFirstChildWhichIsA("Humanoid", true)
		or inst:FindFirstChildWhichIsA("Seat", true)
		or inst:FindFirstChildWhichIsA("VehicleSeat", true)
	then
		return false
	end
	return true
end

local function cleanMapRoot(root)
	if State.Destroyed or not root or not root.Parent then
		return 0
	end
	local toDelete = {}
	local descs = root:GetDescendants()
	for i, inst in descs do
		if State.Destroyed or not root.Parent then
			return 0
		end
		if inst and inst.Parent then
			if inst:IsA("SurfaceAppearance") or inst:IsA("Clouds")
				or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles")
			then
				table.insert(toDelete, inst)
			elseif (inst:IsA("Model") or inst:IsA("Folder") or inst:IsA("BasePart"))
				and hasAnyKeyword(inst.Name:lower(), MAP_DECOR_KEYWORDS)
				and isSafeToDeleteMapProp(inst)
			then
				table.insert(toDelete, inst)
			end
		end
		if i % 150 == 0 then
			task.wait()
		end
	end

	local deleted = 0
	for i, inst in toDelete do
		if State.Destroyed then
			break
		end
		if inst and inst.Parent then
			local ok = pcall(optDestroy, inst)
			if ok then
				deleted += 1
			end
		end
		if i % 60 == 0 then
			task.wait()
		end
	end
	return deleted
end

local function cleanMapNow()
	if State.Destroyed then
		return
	end
	task.spawn(function()
		-- Delete unnecessary PostEffects in Lighting (always preserve 3TCHubEventBlur / 3TCHubBlur)
		for _, effect in Lighting:GetChildren() do
			if effect.Name ~= "3TCHubEventBlur" and effect.Name ~= "3TCHubBlur" then
				if effect:IsA("SunRaysEffect") or effect:IsA("BloomEffect")
					or effect:IsA("ColorCorrectionEffect") or effect:IsA("DepthOfFieldEffect")
				then
					pcall(optDestroy, effect)
				end
			end
		end
		-- Clean base Map folder if present
		local mapFolder = workspace:FindFirstChild("Map") or workspace:FindFirstChild("Map2") or workspace:FindFirstChild("Map3")
		if mapFolder then
			cleanMapRoot(mapFolder)
		end
		-- Clean active instance map (e.g. ChristmasRng) if present
		local things = workspace:FindFirstChild("__THINGS")
		local container = things and things:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		if active then
			for _, instMap in active:GetChildren() do
				cleanMapRoot(instMap)
			end
		end
	end)
end

if Config.AutoBoostFPS then
	task.defer(boostFps)
end
if Config.CleanMap then
	task.delay(2, cleanMapNow)
	task.spawn(function()
		local things = workspace:FindFirstChild("__THINGS") or workspace:WaitForChild("__THINGS", 15)
		local container = things and (things:FindFirstChild("__INSTANCE_CONTAINER") or things:WaitForChild("__INSTANCE_CONTAINER", 15))
		local active = container and (container:FindFirstChild("Active") or container:WaitForChild("Active", 15))
		if State.Destroyed or not active then
			return
		end
		Util.trackConn(active.ChildAdded:Connect(function(instMap)
			if State.Destroyed or not Config.CleanMap then
				return
			end
			task.delay(2.5, function()
				if not State.Destroyed and Config.CleanMap and instMap and instMap.Parent then
					cleanMapRoot(instMap)
				end
			end)
		end))
	end)
end
if Config.Disable3DRendering then
	pcall(RunService.Set3dRenderingEnabled, RunService, false)
end

-- ============================================================================
-- SELECT STARTER PET & AUTO EQUIP BEST
-- ============================================================================
local StarterPet = {}
do
	local cfg = Config.StarterPet

	function StarterPet.pick(petName)
		if State.Destroyed then
			return false, "destroyed"
		end
		local chosen = petName or cfg.PetName or "Cat"
		local remote = Util.getRemote(cfg.RemoteName, 10)
		if not remote then
			return false, "Pick Starter Pets remote missing"
		end
		local ok, res = Util.callRemote(remote, chosen)
		print("[StarterPet] pick:", chosen, "| ok:", ok, "| res:", res)
		return ok, res
	end

	local lastEquipAttempt = 0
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

	local function isHubGui(inst)
		local cur = inst
		while cur and cur ~= game do
			if cur:IsA("ScreenGui") then
				local n = cur.Name:lower()
				if string.find(n, "3tc", 1, true)
					or string.find(n, "threetc", 1, true)
					or string.find(n, "kaitun", 1, true)
					or string.find(n, "trackstat", 1, true)
				then
					return true
				end
			end
			cur = cur.Parent
		end
		return false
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

	local cachedPetItemMod = nil
	local cachedPetScoreBySpec = {}

	local function computeTopPets(save)
		local inv = type(save) == "table" and save.Inventory
		local petInv = type(inv) == "table" and inv.Pet
		if type(petInv) ~= "table" then
			return {}, ""
		end

		if cachedPetItemMod == nil then
			local lib = ReplicatedStorage:FindFirstChild("Library")
			local items = lib and lib:FindFirstChild("Items")
			local mod = items and items:FindFirstChild("PetItem")
			if mod and mod:IsA("ModuleScript") then
				local ok, res = pcall(require, mod)
				cachedPetItemMod = if ok and (type(res) == "table" or type(res) == "function") then res else false
			else
				cachedPetItemMod = false
			end
		end
		local petItemMod = cachedPetItemMod or nil

		local list = {}
		for uid, entry in petInv do
			if type(entry) == "table" and type(entry.id) == "string" then
				local pt = tonumber(entry.pt) or 0
				local sh = entry.sh == true
				local specKey = entry.id .. ":" .. tostring(pt) .. ":" .. (if sh then "1" else "0")
				local score = cachedPetScoreBySpec[specKey]
				if score == nil then
					score = 0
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
						local mult = (if pt == 2 then 3 elseif pt == 1 then 1.5 else 1) * (if sh then 2 else 1)
						score = tierBase * mult
					end
					cachedPetScoreBySpec[specKey] = score
				end
				table.insert(list, {
					uid = tostring(uid),
					id = entry.id,
					amount = math.max(1, tonumber(entry._am) or 1),
					pt = pt,
					sh = sh,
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

	function StarterPet.equipBestNow(force)
		if State.Destroyed then
			return false
		end
		local now = os.clock()
		if not force and (now - lastEquipAttempt) < (cfg.EquipBestCooldown or 2.0) then
			return false
		end

		local save = Util.getSaveData()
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

		-- Skip work if Team Mode is already OFF, inventory top-N hasn't changed, and all top pets are equipped
		if not force and not teamModeOn and not missingTopPet and fingerprint ~= "" and fingerprint == lastPetFingerprint then
			return false
		end

		lastEquipAttempt = now
		local didAction = false

		-- 1. Disable Team Mode so PS99's built-in server Auto-Equip Best stays enabled
		if teamModeOn or force then
			if disableTeamMode() then
				didAction = true
				Util.log("[AutoEquipBest]", "Disabled TeamMode to enable native Auto-Equip Best")
			end
		end

		-- 2. Trigger PS99 client equip refresh if available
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

		-- 3. Trigger existing Auto-Equip / EquipBest network remote if present
		for _, rName in cfg.AutoEquipRemotes or {} do
			local remote = Util.getRemote(rName, 0)
			if remote then
				local ok = false
				if string.find(rName:lower(), "autoequip", 1, true) then
					ok = Util.callRemote(remote, true)
				else
					ok = Util.callRemote(remote)
				end
				if ok then
					didAction = true
					break
				end
			end
		end

		-- 4. If top pets are still missing and a manual equip remote exists, equip top-N UIDs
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

		-- 5. Safe UI fallback: only click a visible in-game Equip Best button (never 3TC Hub buttons, never toggle TeamMode ON)
		if not didAction and (teamModeOn or missingTopPet or force) then
			local playerGui = localPlayer:FindFirstChild("PlayerGui")
			if playerGui then
				for _, desc in playerGui:GetDescendants() do
					if desc:IsA("GuiButton") and desc.Visible and not isHubGui(desc) then
						local combined = desc.Name:lower()
						if desc:IsA("TextButton") then
							combined ..= " " .. desc.Text:lower()
						end
						for _, child in desc:GetChildren() do
							if child:IsA("TextLabel") then
								combined ..= " " .. child.Text:lower()
							end
						end
						local matched = false
						for _, kw in cfg.EquipBestKeywords do
							if string.find(combined, kw, 1, true) then
								matched = true
								break
							end
						end
						if not matched and teamModeOn and (string.find(combined, "team mode", 1, true) or string.find(combined, "teammode", 1, true)) then
							matched = true
						end
						if matched then
							if Util.clickGuiButton(desc) then
								didAction = true
								break
							end
						end
					end
				end
			end
		end

		if fingerprint ~= "" then
			lastPetFingerprint = fingerprint
		end
		return didAction
	end

	StarterPet.EquipBestWorker = Util.createWorker("AutoEquipBest", function(worker)
		-- Immediate pass on startup to disable TeamMode & equip best pets right away
		StarterPet.equipBestNow(true)
		while not State.Destroyed and worker.Running do
			task.wait(cfg.EquipBestInterval)
			if not worker.Running or State.Destroyed then
				break
			end
			StarterPet.equipBestNow(false)
		end
	end)
end

-- ============================================================================
-- CHRISTMAS RNG EVENT MODULE
-- ============================================================================
local ChristmasRng = {}
do
	local cfg = Config.ChristmasRng

	local function matchesKeyword(str, keywords)
		local lower = str:lower()
		for _, kw in keywords do
			if string.find(lower, kw, 1, true) then
				return true
			end
		end
		return false
	end

	function ChristmasRng.getCurrency()
		-- 1. Try Save.Get().Inventory.Currency for ChristmasRngCoins
		local data = Util.getSaveData()
		local inv = data and data.Inventory
		local currencies = type(inv) == "table" and inv.Currency
		if type(currencies) == "table" then
			for _, item in currencies do
				if type(item) == "table" and type(item.id) == "string" and matchesKeyword(item.id, cfg.EventCurrencyKeywords) then
					local amt = tonumber(item._am) or tonumber(item.Amount) or 1
					return amt
				end
			end
		end
		-- 2. Fallback: scan "Currency"-tagged UI labels
		local best = nil
		for _, inst in CollectionService:GetTagged("Currency") do
			if inst:IsA("TextLabel") or inst:IsA("TextButton") then
				if matchesKeyword(inst:GetFullName(), cfg.EventCurrencyKeywords) then
					local val = Util.parseNumber(inst.Text)
					if val and (not best or val > best) then
						best = val
					end
				end
			end
		end
		return best
	end

	function ChristmasRng.isEventActive()
		local dir = ReplicatedStorage:FindFirstChild("__DIRECTORY")
		local rngEggs = dir and dir:FindFirstChild("RngEggs")
		if rngEggs and rngEggs:FindFirstChild(cfg.RngEggDirectoryName) then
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

	function ChristmasRng.isInInstance()
		local target = cfg.InstanceName:lower()
		for _, attr in { "CurrentInstance", "Instance", "ActiveInstance" } do
			local v = localPlayer:GetAttribute(attr)
			if v ~= nil and string.find(tostring(v):lower(), target, 1, true) then
				return true
			end
		end
		local things = workspace:FindFirstChild("__THINGS")
		local container = (things and things:FindFirstChild("__INSTANCE_CONTAINER")) or workspace:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		if active then
			for _, child in active:GetChildren() do
				if string.find(child.Name:lower(), "christmas", 1, true) then
					return true
				end
			end
		end
		return false
	end

	local function findPortalPart(inst)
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
		return inst:FindFirstChildWhichIsA("BasePart", true)
	end

	local function instantTouchPortal(portal)
		local root = Util.getRootPart()
		if not root or not portal or not portal:IsA("BasePart") then
			return false
		end
		-- Teleport directly onto the portal + fire touch immediately so StreamingEnabled / distance checks never stall entry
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

	function ChristmasRng.join()
		if State.Destroyed then
			return false
		end
		if ChristmasRng.isInInstance() then
			return true
		end
		if cfg.JoinRemoteName then
			local remote = Util.getRemote(cfg.JoinRemoteName, 0)
			if remote and Util.callRemote(remote, cfg.InstanceName) then
				return true
			end
		end

		-- Fast path: exact PS99 path workspace.__THINGS.Instances.ChristmasRng.Teleports.Enter
		local things = workspace:FindFirstChild("__THINGS")
		local instances = things and things:FindFirstChild("Instances")
		local directInst = instances and instances:FindFirstChild(cfg.InstanceName)
		if directInst then
			local portal = findPortalPart(directInst)
			if portal then
				return instantTouchPortal(portal)
			end
		end

		-- Fallback scan
		local roots = {
			instances,
			things and things:FindFirstChild("__INSTANCE_CONTAINER"),
			workspace:FindFirstChild("Instances"),
		}
		for _, root in roots do
			if root then
				for _, child in root:GetChildren() do
					if string.find(child.Name:lower(), "christmas", 1, true) then
						local portal = findPortalPart(child)
						if portal then
							return instantTouchPortal(portal)
						end
					end
				end
			end
		end
		return false
	end

	function ChristmasRng.fastJoin()
		if State.Destroyed then
			return false
		end
		if ChristmasRng.isInInstance() then
			return true
		end
		local retries = math.max(1, tonumber(cfg.JoinRetries) or 4)
		local maxWait = math.min(0.8, tonumber(cfg.JoinVerifyDelay) or 0.6)
		for _ = 1, retries do
			if State.Destroyed then
				return false
			end
			if ChristmasRng.join() then
				local deadline = os.clock() + maxWait
				while os.clock() < deadline and not State.Destroyed do
					if ChristmasRng.isInInstance() then
						return true
					end
					task.wait(0.1)
				end
			else
				task.wait(0.2)
			end
			if ChristmasRng.isInInstance() then
				return true
			end
		end
		return ChristmasRng.isInInstance()
	end

	-- Visual suppression for roll animations
	local function suppressGuiIfMatch(inst)
		if not State.RollVisualsDisabled then
			return
		end
		if (inst:IsA("ScreenGui") or inst:IsA("GuiObject")) and matchesKeyword(inst.Name, cfg.RollVisualKeywords) then
			if Cache.SuppressedGuis[inst] == nil then
				if inst:IsA("ScreenGui") then
					Cache.SuppressedGuis[inst] = inst.Enabled
					inst.Enabled = false
				else
					Cache.SuppressedGuis[inst] = inst.Visible
					inst.Visible = false
				end
			end
		end
	end

	function ChristmasRng.setVisualsDisabled(disabled)
		State.RollVisualsDisabled = disabled and true or false
		for _, conn in State.RollVisualConns do
			if conn.Connected then
				conn:Disconnect()
			end
		end
		table.clear(State.RollVisualConns)

		if not State.RollVisualsDisabled then
			for inst, orig in Cache.SuppressedGuis do
				if inst and inst.Parent then
					if inst:IsA("ScreenGui") then
						inst.Enabled = orig
					elseif inst:IsA("GuiObject") then
						inst.Visible = orig
					end
				end
			end
			table.clear(Cache.SuppressedGuis)
			return
		end

		local playerGui = localPlayer:FindFirstChild("PlayerGui")
		if playerGui then
			for _, desc in playerGui:GetDescendants() do
				suppressGuiIfMatch(desc)
			end
			table.insert(State.RollVisualConns, playerGui.DescendantAdded:Connect(suppressGuiIfMatch))
		end
	end

	-- 1. Auto Roll (pure QW_Tick)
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

	ChristmasRng.RollWorker = Util.createWorker("ChristmasRoll", function(worker)
		if cfg.DisableRollVisuals then
			ChristmasRng.setVisualsDisabled(true)
		end
		local remote = Util.getRemote(cfg.RollRemoteName, 10)
		if State.Destroyed or not remote then
			warn("[ChristmasRoll] QW_Tick missing — disabled.")
			worker.Running = false
			return
		end
		print("[ChristmasRoll] loaded | toggle:", cfg.RollToggleKey.Name)
		while not State.Destroyed and worker.Running do
			Util.callRemote(remote)
			task.wait(cfg.RollInterval)
		end
	end, function()
		if State.RollVisualsDisabled then
			ChristmasRng.setVisualsDisabled(false)
		end
	end)

	-- 2. Auto Upgrade ("EventUpgrade" tag + EW_Allocate, prioritized 1..6, buy-all when affordable)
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

	-- Exact 1:1 integration with Library.Util.ChristmasRngTree (All, CanBuy(localPlayer, id), Price(id), Invalidate)
	local function getChristmasTreeModule()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local util = lib and lib:FindFirstChild("Util")
		local treeMod = util and util:FindFirstChild("ChristmasRngTree")
		if treeMod and treeMod:IsA("ModuleScript") then
			local ok, mod = pcall(require, treeMod)
			if ok and type(mod) == "table" then
				return mod
			end
		end
		return nil
	end

	local function buildNodeLabel(nodeId, node)
		local parts = { tostring(nodeId) }
		if type(node) == "table" then
			for _, field in { "Name", "DisplayName", "Title", "Description", "Desc", "Key" } do
				if type(node[field]) == "string" and node[field] ~= "" then
					table.insert(parts, node[field])
				end
			end
			if type(node.Powers) == "table" then
				for powerKey in node.Powers do
					table.insert(parts, tostring(powerKey))
				end
			end
		end
		return table.concat(parts, " ")
	end

	local function getUpgradeTargets()
		local list = {}
		local treeMod = getChristmasTreeModule()

		if treeMod and type(treeMod.All) == "function" then
			local okAll, allNodes = pcall(treeMod.All)
			if okAll and type(allNodes) == "table" then
				for nodeId, node in allNodes do
					if type(nodeId) == "number" then
						-- Use exact official CanBuy(localPlayer, nodeId) (checks owned, RootId, Part 2, ParentId)
						local canBuy = true
						if type(treeMod.CanBuy) == "function" then
							local okCan, resCan = pcall(treeMod.CanBuy, localPlayer, nodeId)
							canBuy = (okCan and resCan == true)
						elseif type(treeMod.Owns) == "function" then
							local okOwn, owned = pcall(treeMod.Owns, localPlayer, nodeId)
							canBuy = not (okOwn and owned == true)
						end
						if canBuy then
							local price = 0
							if type(treeMod.Price) == "function" then
								local okP, pVal = pcall(treeMod.Price, nodeId)
								if okP and type(pVal) == "number" then
									price = pVal
								end
							elseif type(node) == "table" and type(node.Price) == "number" then
								price = node.Price
							end
							local label = buildNodeLabel(nodeId, node)
							table.insert(list, {
								slot = nodeId,
								cost = price,
								priority = getUpgradePriority(label),
								label = if type(node) == "table" and type(node.Name) == "string" and node.Name ~= "" then node.Name else label,
							})
						end
					end
				end
			end
		end

		-- Fallback ONLY if ChristmasRngTree module couldn't be required
		if #list == 0 then
			for _, id in cfg.UpgradeIds do
				table.insert(list, {
					slot = id,
					cost = nil,
					priority = 99,
					label = tostring(id),
				})
			end
		end

		table.sort(list, function(a, b)
			if a.priority ~= b.priority then
				return a.priority < b.priority
			end
			local ca, cb = a.cost or math.huge, b.cost or math.huge
			if ca ~= cb then
				return ca < cb
			end
			return a.slot < b.slot
		end)
		return list
	end

	local function isRemoteSuccess(ok, res)
		if not ok or res == false or res == nil then
			return false
		end
		if type(res) == "table" then
			if res.ok == false or res.Ok == false or res.success == false or res.Success == false or res.Error ~= nil or res.error ~= nil then
				return false
			end
		end
		return true
	end

	function ChristmasRng.upgradeOnce(slotId, knownCost)
		local beforeCur = ChristmasRng.getCurrency()
		if beforeCur ~= nil then
			if beforeCur < cfg.MinCurrency then
				return false, "below min currency"
			end
			if knownCost and knownCost > 0 and beforeCur < knownCost then
				return false, "not enough currency"
			end
		end
		local remote = Util.getRemote(cfg.RemoteName, 10)
		if not remote then
			return false, "remote missing"
		end
		local ok, res = Util.callRemote(remote, cfg.InstanceName, cfg.UpgradeActionName, slotId)
		local treeMod = getChristmasTreeModule()
		if treeMod and type(treeMod.Invalidate) == "function" then
			pcall(treeMod.Invalidate)
		end
		local afterCur = ChristmasRng.getCurrency()
		local spentCoins = (beforeCur ~= nil and afterCur ~= nil and afterCur < beforeCur)
		local nowOwned = false
		if treeMod and type(treeMod.Owns) == "function" then
			local okOwn, owned = pcall(treeMod.Owns, localPlayer, slotId)
			nowOwned = (okOwn and owned == true)
		end
		local succeeded = isRemoteSuccess(ok, res) or spentCoins or nowOwned
		Util.log("[ChristmasUpgrade]", "node", slotId, "cost", knownCost, "| ok:", ok, "| res:", res, "| owned:", nowOwned)
		return succeeded, res
	end

	ChristmasRng.UpgradeWorker = Util.createWorker("ChristmasUpgrade", function(worker)
		if not Util.getRemote(cfg.RemoteName, 10) then
			warn("[ChristmasUpgrade] Instancing_InvokeCustomFromClient missing — disabled.")
			worker.Running = false
			return
		end
		print("[ChristmasUpgrade] loaded | using Library.Util.ChristmasRngTree | toggle:", cfg.UpgradeToggleKey.Name)
		local nodeCooldowns = {}

		while not State.Destroyed and worker.Running do
			local boughtAny = true
			local boughtTotal = 0

			-- Loop while we keep unlocking new buyable tree nodes (buying a parent unlocks children immediately)
			while boughtAny and not State.Destroyed and worker.Running and boughtTotal < cfg.MaxBuyAllPerPass do
				boughtAny = false
				local targets = getUpgradeTargets()
				local now = os.clock()

				for i, entry in targets do
					if State.Destroyed or not worker.Running or boughtTotal >= cfg.MaxBuyAllPerPass then
						break
					end
					if nodeCooldowns[entry.slot] and now < nodeCooldowns[entry.slot] then
						continue
					end
					local liveCur = ChristmasRng.getCurrency()
					if entry.cost and entry.cost > 0 and liveCur ~= nil and liveCur < entry.cost then
						continue
					end

					local nextEntry = targets[i + 1]
					local nextText = if nextEntry then ("Next Upgrade: " .. tostring(nextEntry.label)) else "Continue Rolling & Farming"
					local okBought = ChristmasRng.upgradeOnce(entry.slot, entry.cost)
					if okBought then
						boughtAny = true
						boughtTotal += 1
						table.clear(nodeCooldowns)
						Status.set(string.format("Upgraded %s (node %d)", tostring(entry.label), entry.slot), nextText)
						task.wait(math.max(0.15, cfg.UpgradeDelay))
						break -- Recompute targets immediately so newly unlocked child nodes are included
					else
						nodeCooldowns[entry.slot] = os.clock() + 12.0
					end
				end
			end

			task.wait(cfg.UpgradeInterval)
		end
	end)

	-- 3. Auto Open Zone in ChristmasRNG (1:1 with Library.Util.ChristmasRngZones + InstanceZoneCmds.IsUnlocked)
	local function getChristmasZonesModule()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local util = lib and lib:FindFirstChild("Util")
		local zMod = util and util:FindFirstChild("ChristmasRngZones")
		if zMod and zMod:IsA("ModuleScript") then
			local ok, mod = pcall(require, zMod)
			if ok and type(mod) == "table" then
				return mod
			end
		end
		return nil
	end

	local function getInstanceZoneCmds()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local client = lib and lib:FindFirstChild("Client")
		local cmdMod = client and client:FindFirstChild("InstanceZoneCmds")
		if cmdMod and cmdMod:IsA("ModuleScript") then
			local ok, mod = pcall(require, cmdMod)
			if ok and type(mod) == "table" then
				return mod
			end
		end
		return nil
	end

	local function isChristmasZoneUnlocked(zoneIndex)
		local key = cfg.InstanceName .. "::" .. tostring(zoneIndex)
		if Cache.PurchasedZones[key] then
			return true
		end
		local izCmds = getInstanceZoneCmds()
		if izCmds and type(izCmds.IsUnlocked) == "function" then
			local okU, unlocked = pcall(izCmds.IsUnlocked, zoneIndex)
			if okU and unlocked == true then
				Cache.PurchasedZones[key] = true
				return true
			end
		end
		return false
	end

	local function getNextChristmasZone()
		local zMod = getChristmasZonesModule()
		if zMod and type(zMod.NextZone) == "function" then
			local okN, nextIdx = pcall(zMod.NextZone, function(i)
				return isChristmasZoneUnlocked(i)
			end)
			if okN and type(nextIdx) == "number" then
				local price = nil
				if type(zMod.PriceForZone) == "function" then
					local okP, pVal = pcall(zMod.PriceForZone, nextIdx)
					if okP and type(pVal) == "number" then
						price = pVal
					end
				end
				return nextIdx, price
			end
			return nil, nil
		end
		-- Fallback if ChristmasRngZones couldn't be required
		for _, entry in cfg.InstanceZones do
			if not isChristmasZoneUnlocked(entry.Index) then
				return entry.Index, entry.Cost
			end
		end
		return nil, nil
	end

	function ChristmasRng.buyZoneOnce(zoneIndex, price)
		local idx = tonumber(zoneIndex)
		if not idx then
			return false, "invalid zoneIndex"
		end
		local key = cfg.InstanceName .. "::" .. tostring(idx)
		if isChristmasZoneUnlocked(idx) then
			return false, "already unlocked"
		end
		local cur = ChristmasRng.getCurrency()
		if cur ~= nil and price and cur < price then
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
		Util.log("[ChristmasZone]", "zone", idx, "price", price, "| cur:", cur, "| ok:", ok, "| res:", res, "| err:", errMsg)
		if isRemoteSuccess(ok, res) or isChristmasZoneUnlocked(idx) then
			Cache.PurchasedZones[key] = true
			Status.set("Unlocked ChristmasRNG Zone " .. tostring(idx), "Continue Rolling & Upgrading")
			return true, res
		end
		local errLower = tostring(errMsg or res or ""):lower()
		if string.find(errLower, "already", 1, true) or string.find(errLower, "owned", 1, true) or string.find(errLower, "unlocked", 1, true) then
			Cache.PurchasedZones[key] = true
		end
		return false, res
	end

	ChristmasRng.ZoneWorker = Util.createWorker("ChristmasZone", function(worker)
		if not Util.getRemote(cfg.ZoneRemoteName, 10) then
			warn("[ChristmasZone] InstanceZones_RequestPurchase missing — disabled.")
			worker.Running = false
			return
		end
		print("[ChristmasZone] loaded | using Library.Util.ChristmasRngZones | toggle:", cfg.ZoneToggleKey.Name)
		local lastFailedAt = 0

		while not State.Destroyed and worker.Running do
			local nextIdx, price = getNextChristmasZone()
			if nextIdx then
				local cur = ChristmasRng.getCurrency()
				local canAfford = (price == nil) or (cur == nil) or (cur >= price)
				if canAfford and (os.clock() - lastFailedAt) >= 5.0 then
					local ok = ChristmasRng.buyZoneOnce(nextIdx, price)
					if not ok then
						lastFailedAt = os.clock()
					else
						lastFailedAt = 0
					end
				end
			end
			task.wait(math.min(1.5, tonumber(cfg.ZoneInterval) or 1.5))
		end
	end)

	-- 4. Auto Peppermint Factory (YB_Bind)
	local function collectPetUids()
		if #cfg.FactoryPetUids > 0 then
			return cfg.FactoryPetUids
		end
		local list = {}
		local data = Util.getSaveData()
		local inv = data and data.Inventory
		local petInv = type(inv) == "table" and inv.Pet
		if type(petInv) == "table" then
			for uid in petInv do
				table.insert(list, tostring(uid))
			end
		end
		return list
	end

	function ChristmasRng.bindFactoryPet(stationIndex, petUid)
		local remote = Util.getRemote(cfg.RemoteName, 10)
		if not remote then
			return false, "remote missing"
		end
		local uid = petUid
		if not uid then
			local uids = collectPetUids()
			uid = uids[((stationIndex - 1) % math.max(1, #uids)) + 1]
		end
		if not uid then
			return false, "no pet UID"
		end
		local ok, res = Util.callRemote(remote, cfg.InstanceName, cfg.FactoryActionName, stationIndex, { uid })
		Util.log("[PeppermintFactory]", "station", stationIndex, "pet", uid, "| ok:", ok, "| res:", res)
		if ok and res ~= false then
			Cache.BoundStations[stationIndex] = uid
			Status.set("Bound Pet to Peppermint Factory #" .. tostring(stationIndex), "Roll & Upgrade Priority #1..6")
		end
		return ok, res
	end

	ChristmasRng.FactoryWorker = Util.createWorker("PeppermintFactory", function(worker)
		if not Util.getRemote(cfg.RemoteName, 10) then
			warn("[PeppermintFactory] Instancing_InvokeCustomFromClient missing — disabled.")
			worker.Running = false
			return
		end
		print("[PeppermintFactory] loaded | toggle:", cfg.FactoryToggleKey.Name)
		while not State.Destroyed and worker.Running do
			local uids = collectPetUids()
			if #uids > 0 then
				for i, station in cfg.FactoryStations do
					if State.Destroyed or not worker.Running then
						break
					end
					if not Cache.BoundStations[station] then
						ChristmasRng.bindFactoryPet(station, uids[((i - 1) % #uids) + 1])
						task.wait(0.25)
					end
				end
			end
			task.wait(cfg.FactoryInterval)
		end
	end)

	-- 5. Auto Sell Pets Below Best Pet (NEVER sells Huge / Titanic / Gargantuan / Locked / Best)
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

	local function buildPetTierMap()
		local tiers = {}
		for idx, petName in cfg.TargetPets do
			if not isProtectedPet(petName) then
				tiers[petName] = idx
			end
		end
		return tiers
	end

	local function isBoundInFactory(uid)
		for _, boundUid in Cache.BoundStations do
			if boundUid == uid then
				return true
			end
		end
		return false
	end

	local function getChristmasMerchantModule()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local util = lib and lib:FindFirstChild("Util")
		local mMod = util and util:FindFirstChild("ChristmasRngMerchant")
		if mMod and mMod:IsA("ModuleScript") then
			local ok, mod = pcall(require, mMod)
			if ok and type(mod) == "table" then
				return mod
			end
		end
		return nil
	end

	function ChristmasRng.getSellablePets()
		local data = Util.getSaveData()
		local inv = data and data.Inventory
		local petInv = type(inv) == "table" and inv.Pet
		if type(petInv) ~= "table" then
			return {}, nil
		end

		local merchantMod = getChristmasMerchantModule()
		local tiers = buildPetTierMap()
		local candidates = {}
		local bestScore, bestPetName = -1, nil

		for uid, entry in petInv do
			if type(entry) == "table" and type(entry.id) == "string" then
				local petId = entry.id
				-- Strictly skip Huge / Titanic / Gargantuan, Holders, non-event pets, locked, untradable, and factory-bound pets
				if not isProtectedPet(petId) then
					local isHolder = merchantMod and type(merchantMod.IsHolder) == "function" and (pcall(merchantMod.IsHolder, petId) and merchantMod.IsHolder(petId) == true)
					local oneIn = nil
					if merchantMod and type(merchantMod.OneIn) == "function" then
						local okO, val = pcall(merchantMod.OneIn, petId)
						if okO and type(val) == "number" and val > 0 then
							oneIn = val
						end
					end
					local baseRank = oneIn or tiers[petId]
					if baseRank and not isHolder then
						local locked = entry._lk == true or entry.lk == true
						local pt = tonumber(entry.pt) or 0 -- 0=Normal, 1=Golden, 2=Rainbow
						local isShiny = (entry.sh == true)
						local variantStr = if pt == 2 then "Rainbow" elseif pt == 1 then "Golden" else nil
						local mult = 1
						if merchantMod and type(merchantMod.VariantMult) == "function" then
							local okM, mVal = pcall(merchantMod.VariantMult, variantStr, isShiny)
							if okM and type(mVal) == "number" then
								mult = mVal
							end
						else
							mult = (if pt == 2 then 2 elseif pt == 1 then 1.5 else 1) * (if isShiny then 2 else 1)
						end
						local score = baseRank * mult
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
		end

		local sellList = {}
		for _, pet in candidates do
			-- Only sell pets STRICTLY below the best regular event pet's score
			if pet.score < bestScore then
				table.insert(sellList, pet)
			end
		end
		return sellList, bestPetName
	end

	-- Suppress crafting & selling machine popup GUIs and particle effects (never hides 3TC Hub GUIs)
	local function isOwnHubGui(inst)
		if not inst then
			return false
		end
		return inst:FindFirstAncestor("KaitunPS99EventStatus") ~= nil
			or inst:FindFirstAncestor("TCHubOverlayGui") ~= nil
			or inst:FindFirstAncestor("TCHubPS99TrackstatGui") ~= nil
			or inst.Name == "KaitunPS99EventStatus"
			or inst.Name == "TCHubOverlayGui"
			or inst.Name == "TCHubPS99TrackstatGui"
	end

	function ChristmasRng.hideMachineVisuals()
		if State.Destroyed or not cfg.DisableCraftingSellVisuals then
			return
		end
		local playerGui = localPlayer:FindFirstChild("PlayerGui")
		if playerGui then
			for _, gui in playerGui:GetChildren() do
				if gui:IsA("ScreenGui") and not isOwnHubGui(gui) then
					if matchesKeyword(gui.Name, cfg.MachineVisualKeywords) then
						pcall(function()
							gui.Enabled = false
						end)
					else
						for _, child in gui:GetChildren() do
							if child:IsA("GuiObject") and child.Visible and matchesKeyword(child.Name, cfg.MachineVisualKeywords) then
								pcall(function()
									child.Visible = false
								end)
							end
						end
					end
				end
			end
		end
		-- Disable noisy particle/beam visuals on crafting/merchant machines in ChristmasRng (once per map instance)
		local things = workspace:FindFirstChild("__THINGS")
		local container = things and things:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		local xmasActive = active and active:FindFirstChild(cfg.InstanceName)
		if xmasActive and Cache.CleanedMachineVisualModel ~= xmasActive then
			Cache.CleanedMachineVisualModel = xmasActive
			task.spawn(function()
				local descs = xmasActive:GetDescendants()
				for i, desc in descs do
					if State.Destroyed or not xmasActive.Parent then
						return
					end
					if desc:IsA("ParticleEmitter") or desc:IsA("Beam") or desc:IsA("Trail") then
						local pName = if desc.Parent then desc.Parent.Name:lower() else ""
						if matchesKeyword(pName, cfg.MachineVisualKeywords) then
							pcall(optDisable, desc)
						end
					end
					if i % 200 == 0 then
						task.wait()
					end
				end
			end)
		end
	end

	-- Instantly suppress all PS99 modal popups ("Oops!", "Unlock ... in Upgrades!", Message, Prompt, Alert)
	-- AND Crafting / Shop / Merchant GUIs whenever they try to open (never hides 3TC Hub GUIs)
	local function dismissPopupGui(gui)
		if State.Destroyed or not gui or isOwnHubGui(gui) then
			return false
		end
		local isNamedPopup = cfg.DisablePopups and matchesKeyword(gui.Name, cfg.PopupGuiKeywords)
		local isMachineOrShop = cfg.DisableCraftingSellVisuals and matchesKeyword(gui.Name, cfg.MachineVisualKeywords)
		local hasOopsText = false
		local okBtn = nil

		if cfg.DisablePopups and not isMachineOrShop then
			for _, desc in gui:GetDescendants() do
				if desc:IsA("TextLabel") then
					local t = (desc.Text or ""):lower()
					if string.find(t, "oops!", 1, true)
						or string.find(t, "in upgrades!", 1, true)
						or string.find(t, "unlock rng", 1, true)
						or string.find(t, "not enough", 1, true)
					then
						hasOopsText = true
					end
				elseif desc:IsA("GuiButton") then
					local bText = desc.Name:lower()
					if desc:IsA("TextButton") then
						bText ..= " " .. (desc.Text or ""):lower()
					end
					for _, ch in desc:GetChildren() do
						if ch:IsA("TextLabel") then
							bText ..= " " .. (ch.Text or ""):lower()
						end
					end
					if bText == "ok!" or bText == "ok" or string.find(bText, "ok!", 1, true) or string.find(bText, "close", 1, true) then
						okBtn = desc
					end
				end
			end
		end

		if not isNamedPopup and not isMachineOrShop and not hasOopsText then
			return false
		end

		-- Click Ok!/Close silently on error/oops modals to clear PS99's internal modal state
		if (isNamedPopup or hasOopsText) and okBtn then
			pcall(Util.clickGuiButton, okBtn)
		end
		if gui:IsA("ScreenGui") then
			pcall(function()
				gui.Enabled = false
			end)
		elseif gui:IsA("GuiObject") then
			pcall(function()
				gui.Visible = false
			end)
		end
		return true
	end

	local popupHooked = {}
	local dismissingGuis = {}
	local function safeDismissPopup(gui)
		if State.Destroyed or not gui or not gui.Parent or dismissingGuis[gui] then
			return
		end
		dismissingGuis[gui] = true
		pcall(dismissPopupGui, gui)
		task.delay(0.15, function()
			dismissingGuis[gui] = nil
		end)
	end

	local function watchPopupGui(gui)
		if not gui or isOwnHubGui(gui) or popupHooked[gui] then
			return
		end
		local isPopupCandidate = matchesKeyword(gui.Name, cfg.PopupGuiKeywords)
			or matchesKeyword(gui.Name, cfg.MachineVisualKeywords)
		if not isPopupCandidate then
			return
		end
		popupHooked[gui] = true

		if gui:IsA("ScreenGui") then
			task.defer(safeDismissPopup, gui)
			table.insert(State.Conns, gui:GetPropertyChangedSignal("Enabled"):Connect(function()
				if gui.Enabled and cfg.DisablePopups then
					task.defer(safeDismissPopup, gui)
				end
			end))
			for _, child in gui:GetChildren() do
				if child:IsA("GuiObject") then
					table.insert(State.Conns, child:GetPropertyChangedSignal("Visible"):Connect(function()
						if child.Visible and cfg.DisablePopups then
							task.defer(safeDismissPopup, gui)
						end
					end))
				end
			end
		elseif gui:IsA("GuiObject") then
			task.defer(safeDismissPopup, gui)
			table.insert(State.Conns, gui:GetPropertyChangedSignal("Visible"):Connect(function()
				if gui.Visible and cfg.DisablePopups then
					task.defer(safeDismissPopup, gui)
				end
			end))
		end
	end

	function ChristmasRng.startPopupSuppressor()
		if State.Destroyed or not cfg.DisablePopups then
			return
		end
		local playerGui = localPlayer:FindFirstChild("PlayerGui")
		if not playerGui then
			return
		end
		for _, child in playerGui:GetChildren() do
			watchPopupGui(child)
		end
		table.insert(State.Conns, playerGui.ChildAdded:Connect(function(child)
			if State.Destroyed or not cfg.DisablePopups then
				return
			end
			watchPopupGui(child)
			task.defer(safeDismissPopup, child)
		end))
	end

	local function clickMerchantSellButton(sellList)
		local playerGui = localPlayer:FindFirstChild("PlayerGui")
		if not playerGui then
			return false
		end
		-- Build lowercase lookup of non-protected sellable pet names
		local sellableNames = {}
		if type(sellList) == "table" then
			for _, pet in sellList do
				if type(pet.id) == "string" then
					sellableNames[pet.id:lower()] = true
				end
			end
		end

		local sellButtons = {}
		local confirmButtons = {}
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") and not isOwnHubGui(desc) then
				local cur = desc.Parent
				local inMerchantGui = false
				while cur and cur ~= game do
					local cLower = cur.Name:lower()
					if string.find(cLower, "merchant", 1, true)
						or string.find(cLower, "sell", 1, true)
						or string.find(cLower, "petmerchant", 1, true)
					then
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
					local isProtectedBtn = isProtectedPet(combined)
					if not isRobuxBtn and not isProtectedBtn then
						if string.find(combined, "confirm", 1, true) or combined == "yes" or string.find(combined, "yes", 1, true) then
							table.insert(confirmButtons, desc)
						elseif string.find(combined, "sell", 1, true) then
							-- Prioritize buttons matching a specific sellable pet or non-protected sell action
							local parentText = if desc.Parent then desc.Parent.Name:lower() else ""
							if not isProtectedPet(parentText) then
								local matchesPet = false
								for petNameLower in sellableNames do
									if string.find(combined, petNameLower, 1, true) or string.find(parentText, petNameLower, 1, true) then
										matchesPet = true
										break
									end
								end
								if matchesPet then
									table.insert(sellButtons, 1, desc)
								else
									table.insert(sellButtons, desc)
								end
							end
						end
					end
				end
			end
		end

		local clickedAny = false
		for i = 1, math.min(#sellButtons, 5) do
			if Util.clickGuiButton(sellButtons[i]) then
				clickedAny = true
				task.wait(0.08)
			end
		end
		if clickedAny and #confirmButtons > 0 then
			task.wait(0.1)
			for _, cBtn in confirmButtons do
				Util.clickGuiButton(cBtn)
			end
		end
		return clickedAny
	end

	function ChristmasRng.sellBelowBestPets()
		if State.Destroyed then
			return false, "destroyed"
		end
		local sellList, bestPetName = ChristmasRng.getSellablePets()
		if #sellList == 0 then
			return false, "no pets below best"
		end

		-- 1. Smoothly move to ChristmasRngPetMerchant and touch its pad if present
		ChristmasRng.moveToMachine({ "petmerchant", "pet merchant", "sellmerchant" }, "Pet Merchant")
		local things = workspace:FindFirstChild("__THINGS")
		local container = things and things:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		local xmasActive = active and active:FindFirstChild(cfg.InstanceName)
		if xmasActive then
			for _, desc in xmasActive:GetDescendants() do
				local nLower = desc.Name:lower()
				if desc:IsA("BasePart") and (string.find(nLower, "petmerchant", 1, true) or string.find(nLower, "merchant", 1, true)) then
					if string.find(nLower, "pad", 1, true) or string.find(nLower, "touch", 1, true) or string.find(nLower, "petmerchant", 1, true) then
						Util.touchPart(desc)
						break
					end
				end
			end
		end

		-- 2. Approach ChristmasRngPetMerchant using verified remote
		local approachRemote = Util.getRemote(cfg.ApproachRemoteName, 5)
		if approachRemote then
			Util.callRemote(approachRemote, cfg.MerchantName)
		end

		-- Hide merchant popup visuals immediately if enabled
		ChristmasRng.hideMachineVisuals()

		-- 3. Fire verified SW_Steer sell remote with ONLY non-protected pets below best pet
		if cfg.SellRemoteName then
			local sellRemote = Util.getRemote(cfg.SellRemoteName, 5)
			if sellRemote then
				local targetVal = tostring(cfg.SellTargetValue or localPlayer.UserId)
				local actionType = tonumber(cfg.SellActionType) or 3
				local payload = {}
				for _, pet in sellList do
					if cfg.SellRemoteName == "SW_Steer" then
						payload[pet.uid] = {
							t = actionType,
							v = targetVal,
						}
					else
						payload[pet.uid] = pet.amount
					end
				end
				local ok, res
				if cfg.SellActionName then
					ok, res = Util.callRemote(sellRemote, cfg.InstanceName, cfg.SellActionName, payload)
				else
					ok, res = Util.callRemote(sellRemote, payload)
				end
				Util.log("[ChristmasSellPets]", cfg.SellRemoteName, "sold", #sellList, "pets below", tostring(bestPetName), "| ok:", ok, "| res:", res)
				if ok and res ~= false then
					Status.set(
						string.format("Sold %d pets below %s", #sellList, tostring(bestPetName)),
						"Continue Rolling & Upgrading ChristmasRNG"
					)
					ChristmasRng.hideMachineVisuals()
					return true, res
				end
			end
		end

		-- 4. Fallback: click Merchant Sell button silently (works even when popup visual is hidden)
		task.wait(0.2)
		ChristmasRng.hideMachineVisuals()
		local clicked = clickMerchantSellButton(sellList)
		if clicked then
			Status.set(
				string.format("Sold %d pets below %s", #sellList, tostring(bestPetName)),
				"Continue Rolling & Upgrading ChristmasRNG"
			)
		end
		ChristmasRng.hideMachineVisuals()
		return clicked, #sellList
	end

	ChristmasRng.SellWorker = Util.createWorker("ChristmasSellPets", function(worker)
		print("[ChristmasSellPets] loaded | toggle:", cfg.SellToggleKey.Name, "| protected: Huge/Titanic/Gargantuan")
		while not State.Destroyed and worker.Running do
			ChristmasRng.sellBelowBestPets()
			task.wait(cfg.SellInterval)
		end
	end)

	-- Shared helper: smoothly glide (slow-tele) to a ChristmasRNG machine or farm target
	function ChristmasRng.findMachinePosition(keywords)
		local things = workspace:FindFirstChild("__THINGS")
		local container = (things and things:FindFirstChild("__INSTANCE_CONTAINER")) or workspace:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		local xmasActive = active and active:FindFirstChild(cfg.InstanceName)
		local roots = {}
		if xmasActive then
			table.insert(roots, xmasActive)
		end
		local instances = things and things:FindFirstChild("Instances")
		local xmasInst = instances and instances:FindFirstChild(cfg.InstanceName)
		if xmasInst then
			table.insert(roots, xmasInst)
		end

		for _, root in roots do
			for _, desc in root:GetDescendants() do
				local nLower = desc.Name:lower()
				for _, kw in keywords do
					if string.find(nLower, kw:lower(), 1, true) then
						local pos = Util.getInstancePosition(desc)
						if pos then
							return pos
						end
					end
				end
			end
		end
		return nil
	end

	function ChristmasRng.moveToMachine(keywords, label)
		if State.Destroyed or not Config.Movement.MoveToMachines then
			return false
		end
		local pos = ChristmasRng.findMachinePosition(keywords)
		if not pos then
			return false
		end
		local root = Util.getRootPart()
		if root and (root.Position - pos).Magnitude <= 12 then
			return true
		end
		if label then
			Status.set("Moving to " .. tostring(label) .. "...", "Interact & Continue ChristmasRNG")
		end
		return Util.smoothMoveTo(CFrame.new(pos + Vector3.new(0, 3, 4)))
	end

	-- Shared helper: click non-Robux button inside a matching machine GUI (works even if visual is hidden)
	local function clickMachineGuiButton(guiKeywords, buttonKeyword)
		local playerGui = localPlayer:FindFirstChild("PlayerGui")
		if not playerGui then
			return false
		end
		local matches = {}
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") and not isOwnHubGui(desc) then
				local cur = desc.Parent
				local inTargetGui = false
				while cur and cur ~= game do
					local cLower = cur.Name:lower()
					for _, gkw in guiKeywords do
						if string.find(cLower, gkw, 1, true) then
							inTargetGui = true
							break
						end
					end
					if inTargetGui or cur:IsA("ScreenGui") then
						break
					end
					cur = cur.Parent
				end
				if inTargetGui then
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
					if not isRobuxBtn and string.find(combined, buttonKeyword, 1, true) then
						table.insert(matches, desc)
					end
				end
			end
		end
		-- Prefer bottom/last item (usually highest tier / best craft)
		if #matches > 0 then
			return Util.clickGuiButton(matches[#matches])
		end
		return false
	end

	-- 6. Auto Buy Dice (ChristmasRngDiceMerchant) — keep for craft or use directly
	function ChristmasRng.buyDiceMerchant()
		if State.Destroyed then
			return false
		end
		ChristmasRng.moveToMachine({ "dicemerchant", "dice merchant" }, "Dice Merchant")
		local approach = Util.getRemote(cfg.ApproachRemoteName, 5)
		if approach then
			Util.callRemote(approach, cfg.DiceMerchantName)
		end
		ChristmasRng.hideMachineVisuals()
		if cfg.DiceBuyRemoteName then
			local remote = Util.getRemote(cfg.DiceBuyRemoteName, 5)
			if remote then
				local ok, res = Util.callRemote(remote, cfg.DiceMerchantName)
				if ok and res ~= false then
					Status.set("Bought Dice from Dice Merchant", if cfg.DiceMode == "craft" then "Keep for Crafting Best Dice" else "Use Dice when no buff")
					return true
				end
			end
		end
		task.wait(0.15)
		ChristmasRng.hideMachineVisuals()
		local clicked = clickMachineGuiButton({ "dicemerchant", "merchant", "dice" }, "buy")
		if clicked then
			Status.set("Buying Dice at Dice Merchant", if cfg.DiceMode == "craft" then "Keep for Crafting Best Dice" else "Use Dice when no buff")
		end
		ChristmasRng.hideMachineVisuals()
		return clicked
	end

	ChristmasRng.DiceMerchantWorker = Util.createWorker("ChristmasDiceMerchant", function(worker)
		print("[ChristmasDiceMerchant] loaded | mode:", cfg.DiceMode)
		while not State.Destroyed and worker.Running do
			ChristmasRng.buyDiceMerchant()
			task.wait(cfg.DiceMerchantInterval)
		end
	end)

	-- 7. Auto Craft Best Dice (ChristmasRngDiceTable) & Auto Consume Best Dice + Roll Speed / Perk Potions (verified VO_Deliver)
	local lastLuckItemUsedAt = {}

	local function getChristmasConsumableCatalog()
		local diceSet, perkSet = {}, {}
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local types = lib and lib:FindFirstChild("Types")
		local xmasTypes = types and types:FindFirstChild("ChristmasRng")
		if xmasTypes and xmasTypes:IsA("ModuleScript") then
			local okReq, mod = pcall(require, xmasTypes)
			if okReq and type(mod) == "table" then
				if type(mod.DICE) == "table" then
					for _, itemId in mod.DICE do
						if type(itemId) == "string" then
							diceSet[itemId:lower()] = true
						end
					end
				end
				if type(mod.PERK_POTIONS) == "table" then
					for _, itemId in mod.PERK_POTIONS do
						if type(itemId) == "string" then
							perkSet[itemId:lower()] = true
						end
					end
				end
			end
		end
		return diceSet, perkSet
	end

	local function scoreLuckItem(idStr, tierNum)
		local low = tostring(idStr or ""):lower()
		local score = (tonumber(tierNum) or 1) * 10
		local vNum = tonumber(low:match("v(%d+)"))
		if vNum then
			score += vNum * 100
		end
		if string.find(low, "mega", 1, true) then
			score += 450
		end
		if string.find(low, "fire", 1, true) or string.find(low, "golden", 1, true) then
			score += 280
		end
		if string.find(low, "iii", 1, true) then
			score += 90
		elseif string.find(low, "ii", 1, true) then
			score += 60
		end
		if string.find(low, "dice", 1, true) then
			score += 500
		elseif string.find(low, "rollfaster", 1, true) or string.find(low, "roll speed", 1, true) or string.find(low, "speed", 1, true) then
			score += 420
		elseif string.find(low, "goldrainbow", 1, true) or string.find(low, "shiny", 1, true) then
			score += 360
		elseif string.find(low, "morecoins", 1, true) or string.find(low, "cocktail", 1, true) or string.find(low, "clover", 1, true) then
			score += 300
		elseif string.find(low, "lucky", 1, true) then
			score += 220
		end
		return score
	end

	local function isBoostActiveByKeyword(keyword)
		local kw = tostring(keyword or ""):lower()
		local data = Util.getSaveData()
		if type(data) == "table" then
			for _, field in { "ActiveBoosts", "Boosts", "ActiveDice", "DiceBoosts", "Consumables", "TimedConsumables", "Effects" } do
				local tbl = data[field]
				if type(tbl) == "table" then
					for k, v in tbl do
						if string.find(tostring(k):lower(), kw, 1, true) then
							if type(v) == "number" and v > 0 then
								return true
							elseif type(v) == "table" and next(v) ~= nil then
								return true
							elseif v == true then
								return true
							end
						end
					end
				end
			end
		end
		return false
	end

	function ChristmasRng.hasActiveDiceBuff()
		if isBoostActiveByKeyword("dice") then
			return true
		end
		for _, attr in { "ActiveDice", "DiceBoost", "LuckyDice" } do
			local v = localPlayer:GetAttribute(attr)
			if v ~= nil and v ~= false and v ~= 0 and v ~= "" then
				return true
			end
		end
		return false
	end

	function ChristmasRng.useBestDiceAndLuckItems()
		if State.Destroyed or not cfg.DiceUseRemoteName then
			return false
		end
		local useRemote = Util.getRemote(cfg.DiceUseRemoteName, 5)
		if not useRemote then
			return false
		end
		local data = Util.getSaveData()
		local inv = type(data) == "table" and data.Inventory
		if type(inv) ~= "table" then
			return false
		end

		local diceSet, perkSet = getChristmasConsumableCatalog()
		local bestDice, bestDiceScore = nil, -1
		local perkItems = {}
		local perkSeen = {}

		local buckets = { inv.Misc, inv.Consumable, inv.Dice, inv.Potion, inv.Fruit }
		for _, bucket in buckets do
			if type(bucket) == "table" then
				for _, entry in bucket do
					if type(entry) == "table" and type(entry.id) == "string" then
						local amt = tonumber(entry._am) or 1
						if amt > 0 then
							local id = entry.id
							local low = id:lower()
							if diceSet[low] or string.find(low, "dice", 1, true) then
								local sc = scoreLuckItem(id, entry.tn)
								if sc > bestDiceScore then
									bestDiceScore = sc
									bestDice = id
								end
							elseif cfg.AutoUseLuckItems and (
								perkSet[low]
								or string.find(low, "christmasrng", 1, true)
								or string.find(low, "rollfaster", 1, true)
								or string.find(low, "roll speed", 1, true)
								or string.find(low, "goldrainbow", 1, true)
								or string.find(low, "morecoins", 1, true)
								or string.find(low, "shiny", 1, true)
								or matchesKeyword(id, cfg.LuckBuffKeywords)
							) then
								if not perkSeen[low] then
									perkSeen[low] = true
									table.insert(perkItems, {
										id = id,
										low = low,
										score = scoreLuckItem(id, entry.tn),
									})
								end
							end
						end
					end
				end
			end
		end

		local usedAny = false
		local now = os.clock()

		-- 1. Consume best Lucky Dice via verified VO_Deliver:InvokeServer(itemId, 1) when no dice buff is active
		if bestDice and not ChristmasRng.hasActiveDiceBuff() then
			if now - (lastLuckItemUsedAt[bestDice] or 0) >= cfg.LuckUseCooldown then
				local ok, res = Util.callRemote(useRemote, bestDice, 1)
				lastLuckItemUsedAt[bestDice] = now
				Util.log("[ChristmasDice]", "VO_Deliver", bestDice, "x1 | ok:", ok, "| res:", res)
				if ok and res ~= false then
					usedAny = true
					Status.set("Used " .. tostring(bestDice) .. " (Luck Buff)", "Roll ChristmasRNG with Dice Buff")
				end
			end
		end

		-- 2. Consume Roll Speed (RollFaster), GoldRainbow, Shiny, MoreCoins & Luck consumables via verified VO_Deliver
		if cfg.AutoUseLuckItems and #perkItems > 0 then
			table.sort(perkItems, function(a, b)
				return a.score > b.score
			end)
			for _, item in perkItems do
				local onCooldown = (now - (lastLuckItemUsedAt[item.id] or 0)) < cfg.LuckUseCooldown
				local alreadyActive = isBoostActiveByKeyword(item.low)
				if not onCooldown and not alreadyActive then
					local ok, res = Util.callRemote(useRemote, item.id, 1)
					lastLuckItemUsedAt[item.id] = now
					Util.log("[ChristmasConsumable]", "VO_Deliver", item.id, "x1 | ok:", ok, "| res:", res)
					if ok and res ~= false then
						usedAny = true
						Status.set("Used " .. tostring(item.id) .. " (Buff)", "Roll ChristmasRNG with Max Speed & Luck")
						task.wait(0.15)
					end
				end
			end
		end

		return usedAny
	end

	function ChristmasRng.craftAndUseBestDice()
		if State.Destroyed then
			return false
		end
		-- 1. Approach ChristmasRngDiceTable & craft best dice (when DiceMode is "craft" or "both")
		if cfg.DiceMode ~= "use" then
			ChristmasRng.moveToMachine({ "dicetable", "dice table" }, "Dice Crafting Table")
			local approach = Util.getRemote(cfg.ApproachRemoteName, 5)
			if approach then
				Util.callRemote(approach, cfg.DiceTableName)
			end
			ChristmasRng.hideMachineVisuals()
			if cfg.DiceCraftRemoteName then
				local craftRemote = Util.getRemote(cfg.DiceCraftRemoteName, 5)
				if craftRemote then
					local ok, res = Util.callRemote(craftRemote)
					if ok and res ~= false then
						Status.set("Crafted Best Dice at Dice Table", "Use Best Dice when no buff active")
					end
				end
			else
				task.wait(0.15)
				ChristmasRng.hideMachineVisuals()
				if clickMachineGuiButton({ "dicetable", "dice", "craft" }, "craft") then
					Status.set("Crafting Best Dice at Dice Table", "Use Best Dice when no buff active")
				end
				ChristmasRng.hideMachineVisuals()
			end
		end

		-- 2. Consume best Lucky Dice & luck-buffing items via verified VO_Deliver remote
		return ChristmasRng.useBestDiceAndLuckItems()
	end

	ChristmasRng.DiceCraftWorker = Util.createWorker("ChristmasCraftDice", function(worker)
		print("[ChristmasCraftDice] loaded | table:", cfg.DiceTableName, "| useRemote:", tostring(cfg.DiceUseRemoteName))
		while not State.Destroyed and worker.Running do
			ChristmasRng.craftAndUseBestDice()
			task.wait(cfg.DiceCraftInterval)
		end
	end)

	-- 8. Auto Craft Best Potion (verified HalloweenCraftingMachine_GetQueue) — visuals suppressed
	function ChristmasRng.craftBestPotion()
		if State.Destroyed then
			return false
		end
		ChristmasRng.moveToMachine({ "halloweencrafting", "crafting", "potion" }, "Potion Crafting Machine")
		local queueRemote = Util.getRemote(cfg.PotionQueueRemoteName, 5)
		if queueRemote then
			local okQ, queueData = Util.callRemote(queueRemote)
			Util.log("[ChristmasCraftPotion]", "queue ok:", okQ, "| data:", queueData)
		end
		ChristmasRng.hideMachineVisuals()
		if cfg.PotionCraftRemoteName then
			local craftRemote = Util.getRemote(cfg.PotionCraftRemoteName, 5)
			if craftRemote then
				local ok, res = Util.callRemote(craftRemote)
				if ok and res ~= false then
					Status.set("Crafted Best Potion", "Continue ChristmasRNG Farm")
					return true
				end
			end
		end
		local clicked = clickMachineGuiButton({ "crafting", "potion", "halloween" }, "craft")
		if clicked then
			Status.set("Crafting Best Potion", "Continue ChristmasRNG Farm")
		end
		ChristmasRng.hideMachineVisuals()
		return clicked
	end

	ChristmasRng.PotionCraftWorker = Util.createWorker("ChristmasCraftPotion", function(worker)
		print("[ChristmasCraftPotion] loaded | queueRemote:", cfg.PotionQueueRemoteName)
		while not State.Destroyed and worker.Running do
			ChristmasRng.craftBestPotion()
			task.wait(cfg.PotionCraftInterval)
		end
	end)

	-- 9. Auto Break Event Chest + Auto Farm Season Pass Station Breakables (Snow Globe) & Collect Loot
	local function readBreakableId(inst)
		for _, attr in { "Id", "ID", "id", "BreakableId", "BreakableID" } do
			local v = inst:GetAttribute(attr)
			if v ~= nil then
				return tostring(v)
			end
		end
		if tonumber(inst.Name) then
			return inst.Name
		end
		return nil
	end

	local function isChestBreakable(inst)
		local nameLower = inst.Name:lower()
		if string.find(nameLower, "chest", 1, true) then
			return true
		end
		for _, attr in { "Class", "BreakableClass", "Type", "Id", "Name" } do
			local v = inst:GetAttribute(attr)
			if v ~= nil and string.find(tostring(v):lower(), "chest", 1, true) then
				return true
			end
		end
		local id = readBreakableId(inst)
		if id then
			for _, knownId in cfg.ChestIds do
				if tostring(knownId) == id then
					return true
				end
			end
		end
		return false
	end

	-- Zone boundary & best-unlocked-zone helpers (1:1 with Library.Types.ChristmasRng.World + InstanceZoneCmds)
	local function getChristmasWorldAndModel()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local types = lib and lib:FindFirstChild("Types")
		local xmasTypes = types and types:FindFirstChild("ChristmasRng")
		local worldMod = xmasTypes and xmasTypes:FindFirstChild("World")
		local world = nil
		if worldMod and worldMod:IsA("ModuleScript") then
			local okW, w = pcall(require, worldMod)
			if okW and type(w) == "table" then
				world = w
			end
		end
		local zoneCount = 5
		if xmasTypes and xmasTypes:IsA("ModuleScript") then
			local okT, t = pcall(require, xmasTypes)
			if okT and type(t) == "table" and type(t.ZONES) == "table" and #t.ZONES > 0 then
				zoneCount = #t.ZONES
			end
		end
		local things = workspace:FindFirstChild("__THINGS")
		local container = things and things:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		local xmasModel = active and active:FindFirstChild(cfg.InstanceName)
		return world, xmasModel, zoneCount
	end

	local function getPositionZoneIndex(pos)
		if not pos then
			return 1
		end
		local world, xmasModel, zoneCount = getChristmasWorldAndModel()
		if world and type(world.Inside) == "function" and xmasModel then
			for z = 2, zoneCount do
				local okIn, inside = pcall(world.Inside, xmasModel, z, pos)
				if okIn and inside == true then
					return z
				end
			end
		end
		return 1
	end

	local function isPositionInUnlockedZone(pos)
		local z = getPositionZoneIndex(pos)
		if z <= 1 then
			return true
		end
		return isChristmasZoneUnlocked(z)
	end

	local function getBestUnlockedZoneIndex()
		local _, _, zoneCount = getChristmasWorldAndModel()
		for z = zoneCount, 2, -1 do
			if isChristmasZoneUnlocked(z) then
				return z
			end
		end
		return 1
	end

	local function getEventBreakables()
		local chestEntries = {}
		local bestZoneIds, fallbackIds = {}, {}
		local seen = {}
		local bestZonePos, fallbackPos = nil, nil
		local bestZoneIdx = getBestUnlockedZoneIndex()
		local root = Util.getRootPart()
		local rootPos = if root then root.Position else nil
		local bestDistBestZone, bestDistFallback = math.huge, math.huge

		local function consider(inst)
			if not inst or not inst.Parent then
				return
			end
			local idStr = readBreakableId(inst)
			if not idStr or idStr == "" or seen[idStr] then
				return
			end
			seen[idStr] = true
			local pos = Util.getInstancePosition(inst)
			-- Never target breakables inside a locked zone
			if pos and not isPositionInUnlockedZone(pos) then
				return
			end
			if isChestBreakable(inst) then
				table.insert(chestEntries, { id = idStr, pos = pos })
			elseif cfg.AutoFarmPass then
				local z = if pos then getPositionZoneIndex(pos) else 1
				local d = if (pos and rootPos) then (pos - rootPos).Magnitude else 0
				if z == bestZoneIdx then
					table.insert(bestZoneIds, idStr)
					if pos and d < bestDistBestZone then
						bestDistBestZone = d
						bestZonePos = pos
					end
				else
					table.insert(fallbackIds, idStr)
					if pos and d < bestDistFallback then
						bestDistFallback = d
						fallbackPos = pos
					end
				end
			end
		end

		for _, tag in { "Breakable", "Breakables" } do
			for _, inst in CollectionService:GetTagged(tag) do
				consider(inst)
			end
		end

		local things = workspace:FindFirstChild("__THINGS")
		local breakablesFolder = (things and things:FindFirstChild("Breakables")) or workspace:FindFirstChild("Breakables")
		if breakablesFolder then
			for _, inst in breakablesFolder:GetChildren() do
				consider(inst)
			end
		end

		local stationIds = if #bestZoneIds > 0 then bestZoneIds else fallbackIds
		local stationPos = if #bestZoneIds > 0 then bestZonePos else fallbackPos
		return chestEntries, stationIds, stationPos, bestZoneIdx
	end

	local function collectEventLoot()
		local root = Util.getRootPart()
		if not root then
			return 0
		end
		local collected = 0
		local things = workspace:FindFirstChild("__THINGS")
		if not things then
			return 0
		end
		for _, folderName in { "Lootbags", "Orbs" } do
			local folder = things:FindFirstChild(folderName)
			if folder then
				for _, item in folder:GetChildren() do
					local part = if item:IsA("BasePart") then item else item:FindFirstChildWhichIsA("BasePart", true)
					if part then
						pcall(function()
							part.CFrame = root.CFrame
						end)
						Util.touchPart(part)
						collected += 1
					end
				end
			end
		end
		return collected
	end

	-- Auto-interact with Winter 2026 Event Pass Quest targets (only in unlocked zones, never interrupting chest breaking)
	local lastQuestInteractAt = 0
	local function interactPassQuestTargets()
		if not cfg.AutoFarmPass or (os.clock() - lastQuestInteractAt) < 15.0 then
			return false
		end
		lastQuestInteractAt = os.clock()
		local things = workspace:FindFirstChild("__THINGS")
		local container = things and things:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		local xmasActive = active and active:FindFirstChild(cfg.InstanceName)
		if not xmasActive then
			return false
		end

		local questKeywords = { "megapresent", "silverbell", "greenbell", "findelf" }
		local descs = xmasActive:GetDescendants()
		for i, desc in descs do
			if State.Destroyed then
				return false
			end
			if i % 250 == 0 then
				task.wait()
			end
			local nLower = desc.Name:lower()
			local matched = false
			for _, kw in questKeywords do
				if string.find(nLower, kw, 1, true) then
					matched = true
					break
				end
			end
			if matched then
				local prompt = desc:FindFirstChildWhichIsA("ProximityPrompt", true)
				local clickDet = desc:FindFirstChildWhichIsA("ClickDetector", true)
				local pos = Util.getInstancePosition(desc)
				if pos and isPositionInUnlockedZone(pos) and (prompt or clickDet or desc:IsA("BasePart") or desc:IsA("Model")) then
					local root = Util.getRootPart()
					if root and (root.Position - pos).Magnitude > 16 and (root.Position - pos).Magnitude < 350 then
						Status.set("Pass Quest: Moving to " .. desc.Name, "Complete Event Pass Quest")
						Util.smoothMoveTo(CFrame.new(pos + Vector3.new(0, 3, 3)))
					end
					if prompt and typeof(fireproximityprompt) == "function" then
						pcall(fireproximityprompt, prompt)
					end
					if clickDet and typeof(fireclickdetector) == "function" then
						pcall(fireclickdetector, clickDet)
					end
					local part = if desc:IsA("BasePart") then desc else desc:FindFirstChildWhichIsA("BasePart", true)
					if part then
						Util.touchPart(part)
					end
					return true
				end
			end
		end
		return false
	end

	ChristmasRng.ChestWorker = Util.createWorker("ChristmasBreakChest", function(worker)
		local damageRemote = Util.getRemote(cfg.ChestDealDamageRemote, 10)
		local joinRemote = Util.getRemote(cfg.ChestJoinPetsRemote, 5)
		if State.Destroyed or not damageRemote then
			warn("[ChristmasBreakChest] Breakables_PlayerDealDamage missing — disabled.")
			worker.Running = false
			return
		end
		print("[ChristmasBreakChest] loaded | Chest-until-broken + Best Unlocked Zone farm...")
		local cycle = 0
		local lockedChestId = nil

		while not State.Destroyed and worker.Running do
			local chestEntries, stationIds, stationPos, bestZoneIdx = getEventBreakables()

			-- Priority 1: If a chest exists, lock onto it and keep breaking UNTIL IT IS COMPLETELY BROKEN
			local activeChest = nil
			if #chestEntries > 0 then
				if lockedChestId then
					for _, c in chestEntries do
						if c.id == lockedChestId then
							activeChest = c
							break
						end
					end
				end
				if not activeChest then
					activeChest = chestEntries[1]
					lockedChestId = activeChest.id
				end
			else
				lockedChestId = nil
			end

			if activeChest then
				cycle += 1
				if activeChest.pos then
					local root = Util.getRootPart()
					if root and (root.Position - activeChest.pos).Magnitude > 18 then
						Status.set("Moving to Chest (#" .. tostring(activeChest.id) .. ")", "Break Chest Until Broken")
						Util.smoothMoveTo(CFrame.new(activeChest.pos + Vector3.new(0, 3, 5)))
					end
				end
				Status.set("Breaking Chest (#" .. tostring(activeChest.id) .. ")", "Stay Until Chest Is Broken")
				Util.callRemote(damageRemote, activeChest.id)
				if joinRemote and cycle % 3 == 1 then
					local petUids = collectPetUids()
					if #petUids > 0 then
						local map = {}
						for _, c in chestEntries do
							map[c.id] = petUids[1]
						end
						Util.callRemote(joinRemote, map)
					end
				end
				collectEventLoot()
				task.wait(cfg.ChestDamageInterval)
			else
				-- No chest spawned: check pass quest targets & farm at Best Unlocked Zone
				interactPassQuestTargets()
				if #stationIds > 0 then
					cycle += 1
					if stationPos then
						local root = Util.getRootPart()
						if root and (root.Position - stationPos).Magnitude > 22 then
							Status.set("Moving to Best Zone " .. tostring(bestZoneIdx), "Farm Best Place Until Chest Spawns")
							Util.smoothMoveTo(CFrame.new(stationPos + Vector3.new(0, 3, 5)))
						end
					end
					Status.set("Farming Best Zone " .. tostring(bestZoneIdx) .. " (" .. tostring(#stationIds) .. ")", "Break & Collect Loot")
					local limit = math.min(#stationIds, 12)
					for i = 1, limit do
						Util.callRemote(damageRemote, stationIds[i])
					end
					if joinRemote and cycle % 4 == 1 then
						local petUids = collectPetUids()
						if #petUids > 0 then
							local map = {}
							for i = 1, limit do
								map[stationIds[i]] = petUids[((i - 1) % #petUids) + 1]
							end
							Util.callRemote(joinRemote, map)
						end
					end
					collectEventLoot()
					task.wait(cfg.ChestDamageInterval)
				else
					collectEventLoot()
					task.wait(0.6)
				end
			end
		end
	end)

	-- 10. Auto Decorate Christmas Tree When Enough Items (verified QL_View)
	function ChristmasRng.decorateTree()
		if State.Destroyed then
			return false
		end
		ChristmasRng.moveToMachine({ "christmastree", "tree" }, "Christmas Tree")
		local remote = Util.getRemote(cfg.RemoteName, 10)
		if not remote then
			return false, "Instancing_InvokeCustomFromClient missing"
		end
		local okView, viewData = Util.callRemote(remote, cfg.InstanceName, cfg.TreeViewActionName)
		Util.log("[ChristmasTree]", "QL_View ok:", okView, "| data:", viewData)

		if cfg.TreeDecorateActionName then
			local okDec, resDec = Util.callRemote(remote, cfg.InstanceName, cfg.TreeDecorateActionName)
			if okDec and resDec ~= false then
				Status.set("Decorated Christmas Tree", "Continue Rolling & Upgrading ChristmasRNG")
				return true, resDec
			end
		end

		task.wait(0.2)
		local clicked = clickMachineGuiButton({ "tree", "decorate", "ornament", "christmas" }, "decorate")
			or clickMachineGuiButton({ "tree", "decorate", "ornament" }, "place")
			or clickMachineGuiButton({ "tree", "decorate", "ornament" }, "add")
		if clicked then
			Status.set("Decorating Christmas Tree", "Continue Rolling & Upgrading ChristmasRNG")
		end
		return clicked, viewData
	end

	ChristmasRng.TreeWorker = Util.createWorker("ChristmasTree", function(worker)
		print("[ChristmasTree] loaded | action:", cfg.TreeViewActionName)
		while not State.Destroyed and worker.Running do
			ChristmasRng.decorateTree()
			task.wait(cfg.TreeInterval)
		end
	end)

	-- 10b. Auto Collect Hidden Presents (1:1 with Library.Util.ChristmasRngHidden — SKIPS locked zones!)
	local function getChristmasHiddenModule()
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local util = lib and lib:FindFirstChild("Util")
		local hMod = util and util:FindFirstChild("ChristmasRngHidden")
		if hMod and hMod:IsA("ModuleScript") then
			local ok, mod = pcall(require, hMod)
			if ok and type(mod) == "table" then
				return mod
			end
		end
		return nil
	end

	function ChristmasRng.collectHiddenPresents()
		if State.Destroyed then
			return 0
		end
		local hMod = getChristmasHiddenModule()
		if not hMod then
			return 0
		end
		if type(hMod.Enabled) == "function" then
			local okEn, en = pcall(hMod.Enabled)
			if okEn and en == false then
				return 0
			end
		end

		local total = if type(hMod.Total) == "function" then (select(2, pcall(hMod.Total)) or 0) else 0
		local foundCount = if type(hMod.Found) == "function" then (select(2, pcall(hMod.Found, localPlayer)) or 0) else 0
		if total > 0 and foundCount >= total then
			return 0
		end

		local foundSet = {}
		if type(hMod.List) == "function" then
			local okL, foundList = pcall(hMod.List, localPlayer)
			if okL and type(foundList) == "table" then
				for _, id in foundList do
					foundSet[id] = true
				end
			end
		end

		local spots = if type(hMod.Spots) == "function" then select(2, pcall(hMod.Spots)) else nil
		if type(spots) ~= "table" or #spots == 0 then
			return 0
		end

		local things = workspace:FindFirstChild("__THINGS")
		local container = things and things:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		local xmasActive = active and active:FindFirstChild(cfg.InstanceName)

		local visited = 0
		for _, spot in spots do
			if State.Destroyed then
				break
			end
			if type(spot) == "table" and spot.Id and not foundSet[spot.Id] and typeof(spot.CFrame) == "CFrame" then
				local targetPos = spot.CFrame.Position
				-- NEVER teleport to a hidden present located inside a locked zone
				if not isPositionInUnlockedZone(targetPos) then
					continue
				end
				Status.set(
					string.format("Getting Hidden Present #%d (%d/%d)", spot.Id, foundCount + visited, math.max(total, #spots)),
					"Boost Golden/Rainbow/Shiny Odds"
				)
				Util.smoothMoveTo(CFrame.new(targetPos + Vector3.new(0, 3, 0)))
				task.wait(0.15)

				-- Trigger any ProximityPrompt, ClickDetector, or BasePart at this hidden present spot
				local searchRoot = xmasActive or workspace
				for _, desc in searchRoot:GetDescendants() do
					if desc:IsA("ProximityPrompt") or desc:IsA("ClickDetector") then
						local pPos = Util.getInstancePosition(desc.Parent)
						if pPos and (pPos - targetPos).Magnitude <= 22 then
							if desc:IsA("ProximityPrompt") and typeof(fireproximityprompt) == "function" then
								pcall(fireproximityprompt, desc)
							elseif desc:IsA("ClickDetector") and typeof(fireclickdetector) == "function" then
								pcall(fireclickdetector, desc)
							end
						end
					elseif desc:IsA("BasePart") then
						local nLower = desc.Name:lower()
						if (string.find(nLower, "present", 1, true) or string.find(nLower, "hidden", 1, true) or string.find(nLower, "gift", 1, true))
							and (desc.Position - targetPos).Magnitude <= 22
						then
							Util.touchPart(desc)
						end
					end
				end
				visited += 1
				task.wait(0.25)
			end
		end
		return visited
	end

	ChristmasRng.HiddenPresentWorker = Util.createWorker("ChristmasHiddenPresents", function(worker)
		print("[ChristmasHiddenPresents] loaded | using Library.Util.ChristmasRngHidden")
		while not State.Destroyed and worker.Running do
			local visited = ChristmasRng.collectHiddenPresents()
			-- If all hidden presents are collected, sleep longer
			task.wait(if visited > 0 then cfg.HiddenPresentInterval else math.max(20.0, cfg.HiddenPresentInterval))
		end
	end)

	-- 11. Pet Progress Tracker & Farm-Until-Event-End Orchestrator
	function ChristmasRng.getPetProgress()
		local ownedSet = {}
		local data = Util.getSaveData()
		local inv = data and data.Inventory
		local petInv = type(inv) == "table" and inv.Pet
		if type(petInv) == "table" then
			for _, entry in petInv do
				if type(entry) == "table" and type(entry.id) == "string" then
					ownedSet[entry.id] = true
				end
			end
		end
		local owned, missing = 0, {}
		for _, petName in cfg.TargetPets do
			if ownedSet[petName] then
				owned += 1
			else
				table.insert(missing, petName)
			end
		end
		return {
			Owned = owned,
			Total = #cfg.TargetPets,
			Missing = missing,
			AllOwned = (#cfg.TargetPets > 0 and owned >= #cfg.TargetPets),
		}
	end

	ChristmasRng.FarmWorker = Util.createWorker("ChristmasFarm", function(worker)
		print("[ChristmasFarm] loaded | toggle:", cfg.FarmToggleKey.Name, "| keepUntilEventEnd:", cfg.KeepFarmingUntilEventEnd)
		local announcedAll = false
		while not State.Destroyed and worker.Running do
			if not ChristmasRng.isEventActive() then
				Status.set("ChristmasRNG Event Ended", "Stopped event workers")
				print("[ChristmasFarm] Event ended — stopping ChristmasRNG workers.")
				ChristmasRng.RollWorker.Stop()
				ChristmasRng.UpgradeWorker.Stop()
				ChristmasRng.ZoneWorker.Stop()
				ChristmasRng.FactoryWorker.Stop()
				ChristmasRng.SellWorker.Stop()
				ChristmasRng.DiceMerchantWorker.Stop()
				ChristmasRng.DiceCraftWorker.Stop()
				ChristmasRng.PotionCraftWorker.Stop()
				ChristmasRng.ChestWorker.Stop()
				ChristmasRng.TreeWorker.Stop()
				ChristmasRng.HiddenPresentWorker.Stop()
				worker.Running = false
				break
			end
			if cfg.AutoRoll and not ChristmasRng.RollWorker.IsRunning() then ChristmasRng.RollWorker.Start() end
			if cfg.AutoUpgrade and not ChristmasRng.UpgradeWorker.IsRunning() then ChristmasRng.UpgradeWorker.Start() end
			if cfg.AutoZone and not ChristmasRng.ZoneWorker.IsRunning() then ChristmasRng.ZoneWorker.Start() end
			if cfg.AutoFactory and not ChristmasRng.FactoryWorker.IsRunning() then ChristmasRng.FactoryWorker.Start() end
			if cfg.AutoSellPets and not ChristmasRng.SellWorker.IsRunning() then ChristmasRng.SellWorker.Start() end
			if cfg.AutoHiddenPresents and not ChristmasRng.HiddenPresentWorker.IsRunning() then ChristmasRng.HiddenPresentWorker.Start() end
			if cfg.AutoDiceMerchant and not ChristmasRng.DiceMerchantWorker.IsRunning() then ChristmasRng.DiceMerchantWorker.Start() end
			if cfg.AutoCraftDice and not ChristmasRng.DiceCraftWorker.IsRunning() then ChristmasRng.DiceCraftWorker.Start() end
			if cfg.AutoCraftPotion and not ChristmasRng.PotionCraftWorker.IsRunning() then ChristmasRng.PotionCraftWorker.Start() end
			if cfg.AutoBreakChest and not ChristmasRng.ChestWorker.IsRunning() then ChristmasRng.ChestWorker.Start() end
			if cfg.AutoDecorateTree and not ChristmasRng.TreeWorker.IsRunning() then ChristmasRng.TreeWorker.Start() end

			local prog = ChristmasRng.getPetProgress()
			if prog.AllOwned then
				Status.set(
					string.format("Farming ChristmasRNG (%d/%d Pets Owned)", prog.Owned, prog.Total),
					if cfg.KeepFarmingUntilEventEnd then "Keep farming until event ends" else "Complete!"
				)
				if not announcedAll then
					announcedAll = true
					print(string.format("[ChristmasFarm] Owned %d/%d pets — %s", prog.Owned, prog.Total, if cfg.KeepFarmingUntilEventEnd then "keeping farm active until event ends!" else "done!"))
				end
				if not cfg.KeepFarmingUntilEventEnd then
					worker.Running = false
					break
				end
			else
				local nextPet = prog.Missing[1] or "Event Pets"
				Status.set(
					string.format("Rolling & Upgrading ChristmasRNG (%d/%d Pets)", prog.Owned, prog.Total),
					"Target Pet: " .. tostring(nextPet)
				)
			end
			task.wait(cfg.FarmCheckInterval)
		end
	end)
end

-- ============================================================================
-- EVENT PASS / SEASON PASS AUTO-CLAIM (FREE & CURRENCY ONLY, NEVER ROBUX)
-- ============================================================================
local EventPass = {}
do
	local cfg = Config.EventPass

	-- Serialize a PS99 Item object returned by entry.Item() into the exact 4th arg expected by EventPass_Buy:
	-- e.g. { A = 28000, S = "E", T = 1, C = "Currency", I = "ChristmasRngCoins" }
	local function serializePassRewardItem(itemFnOrObj, tierIdx, side)
		local itemObj = itemFnOrObj
		if type(itemFnOrObj) == "function" then
			local okCall, res = pcall(itemFnOrObj)
			if not okCall or res == nil then
				return nil
			end
			itemObj = res
		end
		if type(itemObj) ~= "table" then
			return nil
		end

		local className = nil
		if type(itemObj.ClassName) == "function" then
			local okC, c = pcall(itemObj.ClassName, itemObj)
			if okC and type(c) == "string" then
				className = c
			end
		elseif type(itemObj.ClassName) == "string" then
			className = itemObj.ClassName
		elseif type(itemObj.Class) == "table" and type(itemObj.Class.Name) == "string" then
			className = itemObj.Class.Name
		elseif type(itemObj._class) == "string" then
			className = itemObj._class
		end

		local data = if type(itemObj._data) == "table" then itemObj._data else itemObj
		local itemId = data.id or data.Id or data.I
		if not itemId and type(itemObj.GetId) == "function" then
			local okId, v = pcall(itemObj.GetId, itemObj)
			if okId then
				itemId = v
			end
		end

		local amt = tonumber(data._am or data.Amount or data.A)
		if not amt and type(itemObj.GetAmount) == "function" then
			local okA, v = pcall(itemObj.GetAmount, itemObj)
			if okA then
				amt = tonumber(v)
			end
		end

		if type(itemId) ~= "string" or itemId == "" then
			return nil
		end

		local resolvedClass = className or "Misc"
		local resolvedTier = tonumber(data.tn)
		if resolvedTier == nil then
			resolvedTier = if resolvedClass == "Currency" then 1 else 0
		end

		return {
			A = amt or 1,
			S = side or "E",
			T = resolvedTier,
			C = resolvedClass,
			I = itemId,
		}
	end

	local function readServerPassState(serverData)
		local stars = nil
		local totalStars = nil
		local claimed = {}
		if type(serverData) ~= "table" then
			return stars, totalStars, claimed
		end

		stars = tonumber(serverData.Stars or serverData.stars or serverData.Points or serverData.Balance)
		totalStars = tonumber(serverData.TotalStars or serverData.LifetimeStars or serverData.EarnedStars or serverData.XP) or stars

		local function markClaimed(tbl)
			if type(tbl) ~= "table" then
				return
			end
			for k, v in tbl do
				if type(k) == "string" and (v == true or (type(v) == "number" and v > 0)) then
					claimed[k] = true
				elseif type(v) == "string" then
					claimed[v] = true
				end
			end
		end

		for _, field in { "Claimed", "Purchased", "Bought", "BoughtKeys", "ClaimedKeys", "Redeemed" } do
			markClaimed(serverData[field])
		end
		return stars, totalStars, claimed
	end

	-- Cache directory entries per passName so we don't re-require & re-call entry.Item() every 3s
	local cachedPassEntries = {}
	local function loadDirectoryPassEntries(passName)
		if cachedPassEntries[passName] then
			return cachedPassEntries[passName]
		end

		local entries, seen = {}, {}
		local function addEntry(key, starCost, tierIdx, tierUnlockStars, rewardSpec, comingSoonFn)
			if type(key) ~= "string" or key == "" or seen[key] then
				return
			end
			if type(comingSoonFn) == "function" then
				local okCS, isSoon = pcall(comingSoonFn)
				if okCS and isSoon == true then
					return
				end
			end
			seen[key] = true
			table.insert(entries, {
				Pass = passName,
				Key = key,
				StarCost = tonumber(starCost) or 0,
				Tier = tonumber(tierIdx) or 1,
				TierUnlock = tonumber(tierUnlockStars) or 0,
				Side = "E",
				RewardSpec = rewardSpec,
			})
		end

		local dir = ReplicatedStorage:FindFirstChild("__DIRECTORY")
		local passesDir = dir and dir:FindFirstChild("EventPasses")
		local passFolder = passesDir and passesDir:FindFirstChild(passName)

		local modules = {}
		if passFolder then
			if passFolder:IsA("ModuleScript") then
				table.insert(modules, passFolder)
			else
				for _, child in passFolder:GetDescendants() do
					if child:IsA("ModuleScript") then
						table.insert(modules, child)
					end
				end
			end
		elseif passesDir then
			for _, child in passesDir:GetDescendants() do
				if child:IsA("ModuleScript") and string.find(child:GetFullName():lower(), passName:lower(), 1, true) then
					table.insert(modules, child)
				end
			end
		end

		local function ingestPassSet(passSet)
			if type(passSet) ~= "table" or type(passSet.Tiers) ~= "table" then
				return
			end
			local tierUnlocks = if type(passSet.TierUnlock) == "table" then passSet.TierUnlock else {}
			for tierIdx, tierList in passSet.Tiers do
				if type(tierList) == "table" then
					local unlockStars = tonumber(tierUnlocks[tierIdx]) or 0
					for _, item in tierList do
						if type(item) == "table" and type(item.Key) == "string" then
							local rewardSpec = serializePassRewardItem(item.Item, tierIdx, "E")
							if rewardSpec then
								addEntry(item.Key, item.Cost, tierIdx, unlockStars, rewardSpec, item.ComingSoon)
							end
						end
					end
				end
			end
		end

		for _, mod in modules do
			local okReq, passMod = pcall(require, mod)
			if okReq and type(passMod) == "table" then
				-- Always include Refresh.Set (e.g. w2_sled_1_1..w2_sled_5_5) regardless of local PC clock skew
				if type(passMod.Refresh) == "table" and type(passMod.Refresh.Set) == "table" then
					ingestPassSet(passMod.Refresh.Set)
				end
				-- Also include base Tiers (e.g. w2_coins10k, w2_huge, etc.)
				ingestPassSet(passMod)
			end
		end

		-- Exact decompile-verified Winter 2026 Week 2 Refresh.Set fallbacks (in case require/Item() fails)
		if passName == "Winter 2026" then
			local diceMap, perkMap = {}, {}
			local lib = ReplicatedStorage:FindFirstChild("Library")
			local types = lib and lib:FindFirstChild("Types")
			local xmasTypes = types and types:FindFirstChild("ChristmasRng")
			if xmasTypes and xmasTypes:IsA("ModuleScript") then
				local okT, tMod = pcall(require, xmasTypes)
				if okT and type(tMod) == "table" then
					diceMap = if type(tMod.DICE) == "table" then tMod.DICE else {}
					perkMap = if type(tMod.PERK_POTIONS) == "table" then tMod.PERK_POTIONS else {}
				end
			end
			local function curSpec(amt)
				return { A = amt, S = "E", T = 1, C = "Currency", I = "ChristmasRngCoins" }
			end
			local function itemSpec(cls, id, amt, fallbackCoins)
				if type(id) == "string" and id ~= "" then
					return { A = amt, S = "E", T = 0, C = cls, I = id }
				end
				return curSpec(fallbackCoins)
			end
			-- Tier 1 (TierUnlock = 0)
			addEntry("w2_sled_1_1", 110, 1, 0, curSpec(12000), nil)
			addEntry("w2_sled_1_2", 140, 1, 0, itemSpec("Consumable", perkMap.RollFaster, 2, 40000), nil)
			addEntry("w2_sled_1_3", 160, 1, 0, curSpec(28000), nil)
			addEntry("w2_sled_1_4", 200, 1, 0, curSpec(40000), nil)
			addEntry("w2_sled_1_5", 200, 1, 0, itemSpec("Misc", diceMap.LD2, 1, 20000), nil)
			-- Tier 2 (TierUnlock = 300)
			addEntry("w2_booth", 250, 2, 300, { A = 1, S = "E", T = 0, C = "Booth", I = "Christmas Tree" }, nil)
			addEntry("w2_sled_2_2", 400, 2, 300, itemSpec("Consumable", perkMap.MoreCoins, 2, 200000), nil)
			addEntry("w2_sled_2_3", 470, 2, 300, curSpec(400000), nil)
			addEntry("w2_sled_2_4", 540, 2, 300, curSpec(600000), nil)
			addEntry("w2_sled_2_5", 600, 2, 300, itemSpec("Misc", diceMap.LD2, 3, 160000), nil)
			-- Tier 3 (TierUnlock = 1500)
			addEntry("w2_hoverboard", 500, 3, 1500, { A = 1, S = "E", T = 0, C = "Hoverboard", I = "Christmas Tree" }, nil)
			addEntry("w2_sled_3_2", 800, 3, 1500, itemSpec("Consumable", perkMap.GoldRainbow, 2, 3000000), nil)
			addEntry("w2_sled_3_3", 940, 3, 1500, curSpec(6000000), nil)
			addEntry("w2_sled_3_4", 1070, 3, 1500, itemSpec("Misc", diceMap.Fire, 1, 2000000), nil)
			addEntry("w2_sled_3_5", 1200, 3, 1500, itemSpec("Misc", diceMap.Mega1, 2, 4000000), nil)
			-- Tier 4 (TierUnlock = 4000)
			addEntry("w2_sled_4_1", 400, 4, 4000, itemSpec("Misc", diceMap.LD2, 5, 1200000), nil)
			addEntry("w2_sled_4_2", 470, 4, 4000, curSpec(8000000), nil)
			addEntry("w2_sled_4_3", 470, 4, 4000, itemSpec("Consumable", perkMap.Shiny, 1, 10000000), nil)
			addEntry("w2_sled_4_4", 470, 4, 4000, itemSpec("Consumable", perkMap.GoldRainbow, 1, 1500000), nil)
			addEntry("w2_sled_4_5", 470, 4, 4000, curSpec(12000000), nil)
			-- Tier 5 (TierUnlock = 6200)
			addEntry("w2_sled_5_2", 970, 5, 6200, curSpec(24000000), nil)
			addEntry("w2_sled_5_3", 1100, 5, 6200, itemSpec("Consumable", perkMap.Shiny, 1, 10000000), nil)
			addEntry("w2_sled_5_4", 1100, 5, 6200, itemSpec("Misc", diceMap.Mega2, 1, 40000000), nil)
			addEntry("w2_sled_5_5", 1380, 5, 6200, itemSpec("Misc", diceMap.LD3, 1, 16000000), nil)
		end

		-- Seed with verified Config.EventPass.Items as fallback if directory wasn't loaded
		for _, item in cfg.Items do
			if item.Pass == nil or item.Pass == passName then
				addEntry(item.Id, 0, 1, 0, item.Cost, nil)
			end
		end

		-- Sort by Tier ascending, then StarCost ascending so cheaper Tier 1 items claim first
		table.sort(entries, function(a, b)
			if a.Tier ~= b.Tier then
				return a.Tier < b.Tier
			end
			return a.StarCost < b.StarCost
		end)
		if #entries > 0 then
			cachedPassEntries[passName] = entries
		end
		return entries
	end

	local function isPassBuySuccess(ok, res)
		if not ok or res == false or res == nil then
			return false
		end
		if type(res) == "table" and (res.ok == false or res.Ok == false or res.success == false or res.Error ~= nil or res.error ~= nil) then
			return false
		end
		return true
	end

	function EventPass.buyItem(passName, itemKey, side, rewardSpec, claimedSet)
		if State.Destroyed then
			return false
		end
		-- Strictly never buy Paid / Premium / Robux sides
		local sLower = tostring(side or "E"):lower()
		if sLower == "p" or sLower == "paid" or sLower == "premium" or sLower == "robux" then
			return false
		end
		if type(rewardSpec) ~= "table" then
			return false
		end
		local cacheKey = passName .. "::" .. tostring(itemKey)
		if Cache.ClaimedPassItems[cacheKey] or (claimedSet and claimedSet[tostring(itemKey)]) then
			Cache.ClaimedPassItems[cacheKey] = true
			return false
		end
		local remote = Util.getRemote(cfg.BuyRemoteName, 10)
		if not remote then
			return false
		end
		local ok, res = Util.callRemote(remote, passName, tostring(itemKey), side or "E", rewardSpec)
		Util.log("[EventPass]", "buy", passName, itemKey, "T=" .. tostring(rewardSpec.T), "| ok:", ok, "| res:", res)
		if isPassBuySuccess(ok, res) then
			Cache.ClaimedPassItems[cacheKey] = true
			return true
		end
		-- If a non-currency item rejected T=0 (or T=1), retry once with the alternate T (1 <-> 0)
		if rewardSpec.C ~= "Currency" then
			local altSpec = table.clone(rewardSpec)
			altSpec.T = if (tonumber(rewardSpec.T) or 0) == 0 then 1 else 0
			local ok2, res2 = Util.callRemote(remote, passName, tostring(itemKey), side or "E", altSpec)
			Util.log("[EventPass]", "retry", passName, itemKey, "T=" .. tostring(altSpec.T), "| ok:", ok2, "| res:", res2)
			if isPassBuySuccess(ok2, res2) then
				rewardSpec.T = altSpec.T
				Cache.ClaimedPassItems[cacheKey] = true
				return true
			end
		end
		return false
	end

	EventPass.Worker = Util.createWorker("EventPass", function(worker)
		local getRemote = Util.getRemote(cfg.GetRemoteName, 10)
		if not Util.getRemote(cfg.BuyRemoteName, 10) then
			warn("[EventPass] EventPass_Buy missing — disabled.")
			worker.Running = false
			return
		end
		print("[EventPass] loaded | toggle:", cfg.ToggleKey.Name, "| auto-claiming Winter 2026 Event Pass rewards (Stars, no Robux)")
		local failCooldowns = {}
		local lastStars = -1

		while not State.Destroyed and worker.Running do
			local now = os.clock()
			for _, passName in cfg.PassNames do
				local serverData = nil
				if getRemote then
					local okGet, resGet = Util.callRemote(getRemote, passName)
					if okGet and type(resGet) == "table" then
						serverData = resGet
					end
				end

				local stars, totalStars, claimedSet = readServerPassState(serverData)
				if stars ~= nil and stars > lastStars then
					table.clear(failCooldowns)
					lastStars = stars
				end

				local entries = loadDirectoryPassEntries(passName)

				for _, entry in entries do
					if State.Destroyed or not worker.Running then
						break
					end
					local cacheKey = passName .. "::" .. entry.Key
					local alreadyClaimed = claimedSet[entry.Key] or Cache.ClaimedPassItems[cacheKey]
					local onCooldown = failCooldowns[cacheKey] and now < failCooldowns[cacheKey]
					local tierUnlocked = (totalStars == nil) or (totalStars >= entry.TierUnlock)
					local canAffordStars = (stars == nil) or (entry.StarCost <= 0) or (stars >= entry.StarCost)

					if not alreadyClaimed and not onCooldown and tierUnlocked and canAffordStars then
						if EventPass.buyItem(passName, entry.Key, entry.Side, entry.RewardSpec, claimedSet) then
							if stars ~= nil and entry.StarCost > 0 then
								stars -= entry.StarCost
							end
							Status.set(
								string.format("Claimed Event Pass: %s (Tier %d)", entry.Key, entry.Tier),
								"Continue Farming Pass Quests & ChristmasRNG"
							)
							if cfg.BuyDelay > 0 then
								task.wait(cfg.BuyDelay)
							end
						else
							-- Cooldown rejected/locked items for 20s (clears immediately when Stars increase)
							failCooldowns[cacheKey] = os.clock() + 20.0
						end
					end
				end
			end
			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- AUTO CLAIM FREE FOREVER PACK (STRICTLY FREE ONLY — NEVER SPENDS ROBUX)
-- ============================================================================
local FreePack = {}
do
	local cfg = Config.AutoFreePack

	function FreePack.claimOnce(packName)
		if State.Destroyed then
			return false, "destroyed"
		end
		local pack = packName or cfg.PackNames[1] or "Default"
		local seenRemote = Util.getRemote(cfg.SeenRemoteName, 0)
		if seenRemote then
			Util.callRemote(seenRemote)
		end
		local claimRemote = Util.getRemote(cfg.ClaimRemoteName, 10)
		if not claimRemote then
			return false, "ForeverPacks: Claim Free missing"
		end
		local ok, res = Util.callRemote(claimRemote, pack)
		Util.log("[AutoFreePack]", "claim free", pack, "| ok:", ok, "| res:", res)
		if ok and res ~= false and res ~= nil then
			Status.set("Claimed Free Forever Pack (" .. tostring(pack) .. ")", "Continue ChristmasRNG Farm")
			return true, res
		end
		return false, res
	end

	FreePack.Worker = Util.createWorker("AutoFreePack", function(worker)
		if not Util.getRemote(cfg.ClaimRemoteName, 10) then
			warn("[AutoFreePack] ForeverPacks: Claim Free missing — disabled.")
			worker.Running = false
			return
		end
		print("[AutoFreePack] loaded | free-only (no Robux)")
		while not State.Destroyed and worker.Running do
			for _, pack in cfg.PackNames do
				if State.Destroyed or not worker.Running then
					break
				end
				FreePack.claimOnce(pack)
				task.wait(0.3)
			end
			task.wait(cfg.Interval)
		end
	end)
end

-- ============================================================================
-- HOTKEYS, STARTUP & CLEANUP
-- ============================================================================
local keyBindings = {
	[Config.ChristmasRng.RollToggleKey] = ChristmasRng.RollWorker.Toggle,
	[Config.ChristmasRng.UpgradeToggleKey] = ChristmasRng.UpgradeWorker.Toggle,
	[Config.ChristmasRng.ZoneToggleKey] = ChristmasRng.ZoneWorker.Toggle,
	[Config.ChristmasRng.FactoryToggleKey] = ChristmasRng.FactoryWorker.Toggle,
	[Config.ChristmasRng.SellToggleKey] = ChristmasRng.SellWorker.Toggle,
	[Config.ChristmasRng.FarmToggleKey] = ChristmasRng.FarmWorker.Toggle,
	[Config.EventPass.ToggleKey] = EventPass.Worker.Toggle,
}

Util.trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or State.Destroyed then
		return
	end
	local fn = keyBindings[input.KeyCode]
	if fn then
		fn()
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
	ChristmasRng.setVisualsDisabled(false)
	if activeMoveTween then
		pcall(activeMoveTween.Cancel, activeMoveTween)
		activeMoveTween = nil
	end
	Status.destroy()
	if Config.Disable3DRendering or State.Render3DEnabled == false then
		pcall(RunService.Set3dRenderingEnabled, RunService, true)
	end
	for _, conn in State.Conns do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(State.Conns)
	if env and env.KaitunPS99EventAPI then
		env.KaitunPS99EventAPI = nil
	end
end

-- Orchestrate: 0) Suppress Popups -> 1) Select Starter Pet -> 2) Fast-Join ChristmasRNG -> 3) Start Event Workers
task.spawn(function()
	if Config.ChristmasRng.DisablePopups then
		ChristmasRng.startPopupSuppressor()
	end
	if Config.StarterPet.Enabled then
		task.spawn(function()
			StarterPet.pick(Config.StarterPet.PetName)
		end)
	end
	if Config.StarterPet.AutoEquipBest then
		StarterPet.EquipBestWorker.Start()
	end
	if Config.ChristmasRng.AutoJoin and not ChristmasRng.isInInstance() then
		Status.set("Fast-Joining ChristmasRNG Event...", "Start ChristmasRNG Farm & Upgrades")
		ChristmasRng.fastJoin()
	end
	if State.Destroyed then
		return
	end
	if Config.ChristmasRng.AutoFarmAllPets then
		Status.set("Farming ChristmasRNG Event (All 34 Pets)", "Priority Upgrade #1: Roll Speed")
		ChristmasRng.FarmWorker.Start()
	else
		Status.set("Running ChristmasRNG Workers", "Roll, Upgrade & Claim Event Pass")
		if Config.ChristmasRng.AutoRoll then ChristmasRng.RollWorker.Start() end
		if Config.ChristmasRng.AutoUpgrade then ChristmasRng.UpgradeWorker.Start() end
		if Config.ChristmasRng.AutoZone then ChristmasRng.ZoneWorker.Start() end
		if Config.ChristmasRng.AutoFactory then ChristmasRng.FactoryWorker.Start() end
		if Config.ChristmasRng.AutoSellPets then ChristmasRng.SellWorker.Start() end
		if Config.ChristmasRng.AutoDiceMerchant then ChristmasRng.DiceMerchantWorker.Start() end
		if Config.ChristmasRng.AutoCraftDice then ChristmasRng.DiceCraftWorker.Start() end
		if Config.ChristmasRng.AutoCraftPotion then ChristmasRng.PotionCraftWorker.Start() end
		if Config.ChristmasRng.AutoBreakChest then ChristmasRng.ChestWorker.Start() end
		if Config.ChristmasRng.AutoDecorateTree then ChristmasRng.TreeWorker.Start() end
	end
	if Config.EventPass.Enabled then
		EventPass.Worker.Start()
	end
	if Config.AutoFreePack.Enabled then
		FreePack.Worker.Start()
	end
end)

local api = {
	Config = Config,
	BoostFPS = boostFps,
	CleanMap = cleanMapNow,
	SetFpsCap = applyFpsCap,
	Set3DRendering = function(enabled)
		if Status._applyRender3D then
			Status._applyRender3D(enabled)
		else
			State.Render3DEnabled = enabled and true or false
			pcall(RunService.Set3dRenderingEnabled, RunService, State.Render3DEnabled)
		end
	end,
	SetOverlayEnabled = Status.setEnabled,
	ToggleOverlay = Status.toggle,
	IsOverlayEnabled = Status.isEnabled,
	GetStatus = Status.get,
	SetStatus = Status.set,
	PickStarterPet = StarterPet.pick,
	EquipBestNow = StarterPet.equipBestNow,
	JoinChristmasRng = ChristmasRng.join,
	IsInChristmasRng = ChristmasRng.isInInstance,
	IsChristmasEventActive = ChristmasRng.isEventActive,
	GetChristmasCurrency = ChristmasRng.getCurrency,
	GetChristmasPetProgress = ChristmasRng.getPetProgress,
	GetSellablePets = ChristmasRng.getSellablePets,
	SellBelowBestPets = ChristmasRng.sellBelowBestPets,
	BuyDiceMerchant = ChristmasRng.buyDiceMerchant,
	HasActiveDiceBuff = ChristmasRng.hasActiveDiceBuff,
	CraftAndUseBestDice = ChristmasRng.craftAndUseBestDice,
	CraftBestPotion = ChristmasRng.craftBestPotion,
	DecorateChristmasTree = ChristmasRng.decorateTree,
	RollOnce = ChristmasRng.rollOnce,
	UpgradeOnce = ChristmasRng.upgradeOnce,
	BuyZoneOnce = ChristmasRng.buyZoneOnce,
	BindFactoryPet = ChristmasRng.bindFactoryPet,
	BuyPassItem = EventPass.buyItem,
	ClaimFreePack = FreePack.claimOnce,
	SmoothMoveTo = Util.smoothMoveTo,
	MoveToMachine = ChristmasRng.moveToMachine,
	Destroy = destroyAll,
}

if env then
	env.KaitunPS99EventAPI = api
end

print("[KaitunPS99EventSource] loaded successfully.")
return api
