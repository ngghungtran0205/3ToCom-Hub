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
	TargetFps = 30,
	AutoBoostFPS = true,
	Disable3DRendering = false, -- true = ultra-low GPU AFK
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
		SmoothMove = true, -- slowly glide (tween-tele) to farm & crafting machines
		MoveSpeed = 65, -- studs per second (lower = slower glide)
		MaxMoveDuration = 4.0,
		MinMoveDuration = 0.25,
		MoveToMachines = true, -- glide to Dice Table, Potion Crafting, Merchants, Tree & Chests
	},

	StarterPet = {
		Enabled = true,
		PetName = "Cat", -- e.g. "Cat" or "Dog"
		RemoteName = "Pick Starter Pets", -- verified
		AutoEquipBest = true,
		EquipBestInterval = 5.0,
		EquipBestKeywords = { "equip best", "equipbest" },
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

	if activeMoveTween then
		pcall(activeMoveTween.Cancel, activeMoveTween)
		activeMoveTween = nil
	end

	local mCfg = Config.Movement
	local dist = (root.Position - targetCF.Position).Magnitude
	if not mCfg.SmoothMove or dist <= 4 then
		return pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = targetCF
		end)
	end

	local speed = math.max(10, tonumber(customSpeed or mCfg.MoveSpeed) or 65)
	local duration = math.clamp(dist / speed, tonumber(mCfg.MinMoveDuration) or 0.25, tonumber(mCfg.MaxMoveDuration) or 4.0)

	local char = localPlayer.Character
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

	local tw = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = targetCF })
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

if Config.LockFps and typeof(setfpscap) == "function" then
	pcall(setfpscap, tonumber(Config.TargetFps) or 30)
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
-- IMPROVED FPS BOOSTER (PRESERVES 3TCHubEventBlur, THROTTLED ZERO-FREEZE SCAN)
-- ============================================================================
local function boostFps()
	if State.Destroyed or State.FpsBoostApplied then
		return
	end
	State.FpsBoostApplied = true

	local function optimizeInst(inst)
		if inst.Name == "3TCHubEventBlur" or inst.Name == "3TCHubBlur" then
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
			pcall(function() inst.Transparency = 1 end)
		elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") then
			pcall(function()
				inst.Lifetime = NumberRange.new(0)
				inst.Rate = 0
				inst.Enabled = false
			end)
		elseif inst:IsA("Fire") or inst:IsA("SpotLight") or inst:IsA("PointLight") or inst:IsA("SurfaceLight")
			or inst:IsA("Smoke") or inst:IsA("Sparkles") or inst:IsA("Beam") or inst:IsA("Highlight") then
			pcall(function() inst.Enabled = false end)
		elseif inst:IsA("Explosion") then
			pcall(function() inst.Visible = false end)
		elseif inst:IsA("SpecialMesh") then
			pcall(function() inst.TextureId = "" end)
		elseif inst:IsA("SurfaceAppearance") or inst:IsA("Clouds") or inst:IsA("ShirtGraphic") or inst:IsA("Shirt") or inst:IsA("Pants") then
			pcall(function() inst:Destroy() end)
		end
	end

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
		if effect.Name ~= "3TCHubEventBlur" and effect.Name ~= "3TCHubBlur" then
			if effect:IsA("PostEffect") then
				pcall(function() effect.Enabled = false end)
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

	task.spawn(function()
		local descendants = workspace:GetDescendants()
		for i, inst in descendants do
			if State.Destroyed then
				return
			end
			optimizeInst(inst)
			if i % 250 == 0 then
				task.wait()
			end
		end
	end)

	Util.trackConn(workspace.DescendantAdded:Connect(function(inst)
		if not State.Destroyed then
			optimizeInst(inst)
		end
	end))
end

if Config.AutoBoostFPS then
	task.defer(boostFps)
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

	function StarterPet.equipBestNow()
		local playerGui = localPlayer:FindFirstChild("PlayerGui")
		if not playerGui then
			return false
		end
		for _, desc in playerGui:GetDescendants() do
			if desc:IsA("GuiButton") then
				local combined = desc.Name:lower()
				if desc:IsA("TextButton") then
					combined ..= " " .. desc.Text:lower()
				end
				for _, child in desc:GetChildren() do
					if child:IsA("TextLabel") then
						combined ..= " " .. child.Text:lower()
					end
				end
				for _, kw in cfg.EquipBestKeywords do
					if string.find(combined, kw, 1, true) then
						return Util.clickGuiButton(desc)
					end
				end
			end
		end
		return false
	end

	StarterPet.EquipBestWorker = Util.createWorker("AutoEquipBest", function(worker)
		while not State.Destroyed and worker.Running do
			StarterPet.equipBestNow()
			task.wait(cfg.EquipBestInterval)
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

	local function scanUpgradeTable(tbl, outMap, visited, depth)
		if type(tbl) ~= "table" or visited[tbl] or depth > 4 then
			return
		end
		visited[tbl] = true
		for k, v in tbl do
			if type(v) == "table" then
				local id = (type(k) == "number" and k >= 1 and math.floor(k) == k and k)
					or tonumber(v.Id or v.ID or v.NodeId or v.UpgradeId or v.Slot)
				local labelParts = {}
				for _, field in { "DisplayName", "Title", "Name", "UpgradeName", "Desc", "Description", "Key", "Stat" } do
					if type(v[field]) == "string" and v[field] ~= "" then
						table.insert(labelParts, v[field])
					end
				end
				if id and (#labelParts > 0 or v.Cost ~= nil or v.Costs ~= nil or v.Price ~= nil or v.MaxLevel ~= nil or v.Max ~= nil) then
					local costVal = Util.parseNumber(v.Cost or v.Price or v.BaseCost)
					local label = table.concat(labelParts, " ")
					if not outMap[id] or (#label > #(outMap[id].label or "")) then
						outMap[id] = {
							slot = id,
							cost = costVal or (outMap[id] and outMap[id].cost),
							label = if label ~= "" then label else (outMap[id] and outMap[id].label) or tostring(id),
						}
					end
				else
					scanUpgradeTable(v, outMap, visited, depth + 1)
				end
			end
		end
	end

	local function readItemAmount(itemObj)
		if type(itemObj) == "number" then
			return itemObj
		end
		if type(itemObj) ~= "table" then
			return nil
		end
		local data = if type(itemObj._data) == "table" then itemObj._data else itemObj
		local amt = tonumber(data._am or data.Amount or data.A)
		if amt then
			return amt
		end
		if type(itemObj.GetAmount) == "function" then
			local okA, v = pcall(itemObj.GetAmount, itemObj)
			if okA and tonumber(v) then
				return tonumber(v)
			end
		end
		return nil
	end

	local function getCurrentEventUpgradeTier(upgradeKey, orderNum)
		local data = Util.getSaveData()
		if type(data) ~= "table" then
			return 0
		end
		for _, field in { "EventUpgrades", "ChristmasRngUpgrades", "Upgrades" } do
			local tbl = data[field]
			if type(tbl) == "table" then
				local v = tbl[upgradeKey] or tbl[tostring(orderNum)] or tbl[orderNum]
				if type(v) == "number" then
					return v
				end
				-- Also check nested event sub-tables (e.g. Save.EventUpgrades.ChristmasRng[key])
				for _, sub in tbl do
					if type(sub) == "table" then
						local sv = sub[upgradeKey] or sub[tostring(orderNum)] or sub[orderNum]
						if type(sv) == "number" then
							return sv
						end
					end
				end
			end
		end
		return 0
	end

	local cachedTreeNodes = nil
	local function getTreeNodes()
		if cachedTreeNodes then
			return cachedTreeNodes
		end
		local nodes = {}
		local lib = ReplicatedStorage:FindFirstChild("Library")
		local types = lib and lib:FindFirstChild("Types")
		local util = lib and lib:FindFirstChild("Util")
		for _, mod in {
			types and types:FindFirstChild("ChristmasRng"),
			util and util:FindFirstChild("ChristmasRngTree"),
		} do
			if mod and mod:IsA("ModuleScript") then
				local ok, tbl = pcall(require, mod)
				if ok and type(tbl) == "table" then
					scanUpgradeTable(tbl, nodes, {}, 0)
				end
			end
		end
		-- Scan ALL nested descendants under __DIRECTORY.EventUpgrades (e.g. EventUpgrades/Event/ChristmasRng/...)
		local dir = ReplicatedStorage:FindFirstChild("__DIRECTORY")
		local upgDir = dir and dir:FindFirstChild("EventUpgrades")
		if upgDir then
			for _, child in upgDir:GetDescendants() do
				if child:IsA("ModuleScript") then
					local fullLower = child:GetFullName():lower()
					if string.find(fullLower, "christmas", 1, true)
						or string.find(fullLower, "winter", 1, true)
						or string.find(fullLower, "rng", 1, true)
					then
						local ok, tbl = pcall(require, child)
						if ok and type(tbl) == "table" then
							local orderNum = tonumber(tbl.Order or tbl.Id or tbl.NodeId or tbl.Slot)
							local upgKey = child.Name:match("|%s*(.+)$") or child.Name
							local label = tostring(tbl.Name or tbl.DisplayName or upgKey)
							if orderNum and (type(tbl.TierCosts) == "table" or type(tbl.TierPowers) == "table") then
								nodes[orderNum] = {
									slot = orderNum,
									upgradeKey = upgKey,
									label = label,
									tierCosts = tbl.TierCosts,
									maxTier = if type(tbl.TierPowers) == "table" then #tbl.TierPowers elseif type(tbl.TierCosts) == "table" then #tbl.TierCosts else nil,
								}
							else
								scanUpgradeTable(tbl, nodes, {}, 0)
							end
						end
					end
				end
			end
		end
		cachedTreeNodes = nodes
		return nodes
	end

	local function getUpgradeTargets()
		local bySlot = {}
		-- 1. Live tagged "EventUpgrade" instances (highest priority for live cost/label)
		for _, tag in cfg.UpgradeTags do
			for _, inst in CollectionService:GetTagged(tag) do
				local slot = tonumber(inst:GetAttribute("NodeId") or inst:GetAttribute("Slot") or inst:GetAttribute("UpgradeId") or inst:GetAttribute("Order") or inst:GetAttribute("Id") or inst:GetAttribute("ID") or inst.Name:match("%d+"))
				if slot then
					local cost = nil
					for _, attr in cfg.UpgradeCostAttrs do
						local v = Util.parseNumber(inst:GetAttribute(attr))
						if v then
							cost = v
							break
						end
					end
					local label = readUpgradeLabel(inst)
					bySlot[slot] = {
						slot = slot,
						cost = cost,
						priority = getUpgradePriority(label),
						label = label,
					}
				end
			end
		end
		-- 2. Dynamically discovered ChristmasRNG tree & EventUpgrades nodes (with live TierCosts & maxTier checks)
		for slot, info in getTreeNodes() do
			local nextCost = info.cost
			local isMaxed = false
			if type(info.tierCosts) == "table" then
				local curTier = getCurrentEventUpgradeTier(info.upgradeKey or info.label, slot)
				if info.maxTier and curTier >= info.maxTier then
					isMaxed = true
				else
					local nextItem = info.tierCosts[curTier + 1]
					local parsedAmt = readItemAmount(nextItem)
					if parsedAmt then
						nextCost = parsedAmt
					end
				end
			end
			if not isMaxed then
				if not bySlot[slot] then
					bySlot[slot] = {
						slot = slot,
						cost = nextCost,
						priority = getUpgradePriority(info.label),
						label = info.label,
					}
				else
					if bySlot[slot].cost == nil and nextCost ~= nil then
						bySlot[slot].cost = nextCost
					end
					if bySlot[slot].priority == 99 and info.label ~= "" then
						bySlot[slot].priority = getUpgradePriority(info.label)
						bySlot[slot].label = info.label
					end
				end
			else
				bySlot[slot] = nil
			end
		end
		-- 3. Configured/verified fallback IDs (1..6, 100, 101, 920)
		for _, id in cfg.UpgradeIds do
			if not bySlot[id] then
				bySlot[id] = {
					slot = id,
					cost = nil,
					priority = 99,
					label = tostring(id),
				}
			end
		end

		local list = {}
		for _, entry in bySlot do
			table.insert(list, entry)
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

	function ChristmasRng.upgradeOnce(slotId, knownCost)
		local cur = ChristmasRng.getCurrency()
		if cur ~= nil then
			if cur < cfg.MinCurrency then
				return false, "below min currency"
			end
			if knownCost and cur < knownCost then
				return false, "not enough currency"
			end
		end
		local remote = Util.getRemote(cfg.RemoteName, 10)
		if not remote then
			return false, "remote missing"
		end
		local ok, res = Util.callRemote(remote, cfg.InstanceName, cfg.UpgradeActionName, slotId)
		Util.log("[ChristmasUpgrade]", "slot", slotId, "| ok:", ok, "| res:", res)
		return ok, res
	end

	ChristmasRng.UpgradeWorker = Util.createWorker("ChristmasUpgrade", function(worker)
		if not Util.getRemote(cfg.RemoteName, 10) then
			warn("[ChristmasUpgrade] Instancing_InvokeCustomFromClient missing — disabled.")
			worker.Running = false
			return
		end
		print("[ChristmasUpgrade] loaded | toggle:", cfg.UpgradeToggleKey.Name)
		local nodeCooldowns = {}
		local lastCurrency = -1

		while not State.Destroyed and worker.Running do
			local cur = ChristmasRng.getCurrency()
			-- Whenever currency increases, clear cooldowns so newly affordable nodes buy immediately
			if cur ~= nil and cur > lastCurrency then
				table.clear(nodeCooldowns)
				lastCurrency = cur
			end

			local targets = getUpgradeTargets()
			local bought = 0
			local now = os.clock()

			for i, entry in targets do
				if State.Destroyed or not worker.Running or bought >= cfg.MaxBuyAllPerPass then
					break
				end
				-- Skip if known cost exceeds current currency
				local liveCur = ChristmasRng.getCurrency()
				if entry.cost and liveCur ~= nil and liveCur < entry.cost then
					continue
				end
				-- Skip temporarily rejected/maxed nodes until cooldown expires or currency rises
				if nodeCooldowns[entry.slot] and now < nodeCooldowns[entry.slot] then
					continue
				end

				local nextEntry = targets[i + 1]
				local nextText = if nextEntry then string.format("Upgrade #%d (node %d)", nextEntry.priority, nextEntry.slot) else "Continue Rolling & Farming"
				local succeededThisNode = false

				while not State.Destroyed and worker.Running and bought < cfg.MaxBuyAllPerPass do
					local ok, res = ChristmasRng.upgradeOnce(entry.slot, entry.cost)
					if ok and res ~= false and res ~= nil then
						succeededThisNode = true
						bought += 1
						-- Unlocking/upgrading a node may unlock child nodes in the tree
						table.clear(nodeCooldowns)
						Status.set(string.format("Upgrading Priority #%d (node %d)", entry.priority, entry.slot), nextText)
						if cfg.UpgradeDelay > 0 then
							task.wait(cfg.UpgradeDelay)
						end
					else
						if not succeededThisNode then
							nodeCooldowns[entry.slot] = os.clock() + 10.0
						end
						break
					end
				end
			end
			task.wait(cfg.UpgradeInterval)
		end
	end)

	-- 3. Auto Open Zone in ChristmasRNG (InstanceZones_RequestPurchase — dynamic discovery + instant unlock when enough currency)
	local function getSaveUnlockedInstanceZones()
		local data = Util.getSaveData()
		if type(data) ~= "table" then
			return nil
		end
		for _, field in { "InstanceZones", "UnlockedInstanceZones", "ChristmasRngZones" } do
			local tbl = data[field]
			if type(tbl) == "table" then
				local instTbl = tbl[cfg.InstanceName]
				return if type(instTbl) == "table" then instTbl else tbl
			end
		end
		return nil
	end

	local function isChristmasZoneUnlocked(zoneIndex)
		local key = cfg.InstanceName .. "::" .. tostring(zoneIndex)
		if Cache.PurchasedZones[key] then
			return true
		end
		local saved = getSaveUnlockedInstanceZones()
		if type(saved) == "table" then
			if saved[zoneIndex] == true or saved[tostring(zoneIndex)] == true then
				Cache.PurchasedZones[key] = true
				return true
			end
		end
		return false
	end

	local function readZoneCostFromInstance(inst)
		for _, attr in { "Cost", "Price", "ZoneCost", "RequiredCoins", "Coins", "Amount" } do
			local v = Util.parseNumber(inst:GetAttribute(attr))
			if v and v > 0 then
				return v
			end
		end
		for _, desc in inst:GetDescendants() do
			if desc:IsA("TextLabel") or desc:IsA("TextButton") then
				local txt = desc.Text
				if txt ~= "" and not string.find(txt:lower(), "robux", 1, true) and not string.find(txt:lower(), "r$", 1, true) then
					local v = Util.parseNumber(txt)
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

		-- 1. Active ChristmasRNG workspace "Zone"-tagged instances and zone gates
		local things = workspace:FindFirstChild("__THINGS")
		local container = (things and things:FindFirstChild("__INSTANCE_CONTAINER")) or workspace:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		local xmasActive = active and active:FindFirstChild(cfg.InstanceName)
		if xmasActive then
			for _, inst in CollectionService:GetTagged("Zone") do
				if inst and inst.Parent and inst:IsDescendantOf(xmasActive) then
					local idx = inst:GetAttribute("ZoneNumber") or inst:GetAttribute("Zone") or inst:GetAttribute("Index") or inst:GetAttribute("Order") or inst.Name:match("%d+")
					registerZone(idx, readZoneCostFromInstance(inst))
				end
			end
			for _, desc in xmasActive:GetDescendants() do
				local nLower = desc.Name:lower()
				if string.find(nLower, "zone", 1, true) or string.find(nLower, "gate", 1, true) or string.find(nLower, "door", 1, true) or string.find(nLower, "buy", 1, true) then
					local idx = desc:GetAttribute("ZoneNumber") or desc:GetAttribute("Zone") or desc:GetAttribute("Index") or desc.Name:match("%d+")
					local cost = readZoneCostFromInstance(desc)
					if idx and cost then
						registerZone(idx, cost)
					end
				end
			end
		end

		-- 2. ReplicatedStorage ChristmasRng config / __DIRECTORY.InstanceZones if present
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
								local cost = Util.parseNumber(v.Cost or v.Price or v.Coins)
								if idx and cost then
									registerZone(idx, cost)
								end
							end
						end
					end
				end
			end
		end

		-- 3. Configured/verified InstanceZones (e.g. { Index = 2, Cost = 45000 })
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
		Util.log("[ChristmasZone]", "zone", idx, "cost", price, "| currency:", cur, "| ok:", ok, "| res:", res, "| err:", errMsg)
		if ok and res ~= false and res ~= nil then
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
		print("[ChristmasZone] loaded | toggle:", cfg.ZoneToggleKey.Name)
		local zoneCooldowns = {}
		local lastCurrency = -1

		while not State.Destroyed and worker.Running do
			local cur = ChristmasRng.getCurrency()
			-- Whenever currency rises, clear cooldowns so newly affordable zones unlock immediately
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

	function ChristmasRng.getSellablePets()
		local data = Util.getSaveData()
		local inv = data and data.Inventory
		local petInv = type(inv) == "table" and inv.Pet
		if type(petInv) ~= "table" then
			return {}, nil
		end

		local tiers = buildPetTierMap()
		local candidates = {}
		local bestScore, bestPetName = -1, nil

		for uid, entry in petInv do
			if type(entry) == "table" and type(entry.id) == "string" then
				local petId = entry.id
				local baseTier = tiers[petId]
				-- Strictly skip Huge / Titanic / Gargantuan, non-event pets, locked pets, and factory-bound pets
				if baseTier and not isProtectedPet(petId) then
					local locked = entry._lk == true or entry.lk == true
					local pt = tonumber(entry.pt) or 0 -- 0=Normal, 1=Golden, 2=Rainbow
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
			-- Only sell pets STRICTLY below the best pet's score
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
		-- Disable noisy particle/beam visuals on crafting/merchant machines in ChristmasRng
		local things = workspace:FindFirstChild("__THINGS")
		local container = things and things:FindFirstChild("__INSTANCE_CONTAINER")
		local active = container and container:FindFirstChild("Active")
		local xmasActive = active and active:FindFirstChild(cfg.InstanceName)
		if xmasActive then
			for _, desc in xmasActive:GetDescendants() do
				if desc:IsA("ParticleEmitter") or desc:IsA("Beam") or desc:IsA("Trail") then
					local pName = if desc.Parent then desc.Parent.Name:lower() else ""
					if matchesKeyword(pName, cfg.MachineVisualKeywords) then
						pcall(function()
							desc.Enabled = false
						end)
					end
				end
			end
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
			dismissPopupGui(gui)
			table.insert(State.Conns, gui:GetPropertyChangedSignal("Enabled"):Connect(function()
				if gui.Enabled and cfg.DisablePopups then
					dismissPopupGui(gui)
				end
			end))
			for _, child in gui:GetChildren() do
				if child:IsA("GuiObject") then
					table.insert(State.Conns, child:GetPropertyChangedSignal("Visible"):Connect(function()
						if child.Visible and cfg.DisablePopups then
							dismissPopupGui(gui)
						end
					end))
				end
			end
		elseif gui:IsA("GuiObject") then
			dismissPopupGui(gui)
			table.insert(State.Conns, gui:GetPropertyChangedSignal("Visible"):Connect(function()
				if gui.Visible and cfg.DisablePopups then
					dismissPopupGui(gui)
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
			dismissPopupGui(child)
		end
		table.insert(State.Conns, playerGui.ChildAdded:Connect(function(child)
			if State.Destroyed or not cfg.DisablePopups then
				return
			end
			watchPopupGui(child)
			task.defer(dismissPopupGui, child)
		end))
		table.insert(State.Conns, playerGui.DescendantAdded:Connect(function(desc)
			if State.Destroyed or not cfg.DisablePopups or isOwnHubGui(desc) then
				return
			end
			if desc:IsA("TextLabel") then
				local t = (desc.Text or ""):lower()
				if string.find(t, "oops!", 1, true) or string.find(t, "in upgrades!", 1, true) then
					local sg = desc:FindFirstAncestorOfClass("ScreenGui")
					if sg then
						watchPopupGui(sg)
						dismissPopupGui(sg)
					end
				end
			end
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

	local function getEventBreakables()
		local chestIds, stationIds = {}, {}
		local seen = {}
		local chestPos, stationPos = nil, nil
		local root = Util.getRootPart()
		local rootPos = if root then root.Position else nil
		local bestStationDist = math.huge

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
			if isChestBreakable(inst) then
				table.insert(chestIds, idStr)
				if not chestPos and pos then
					chestPos = pos
				end
			elseif cfg.AutoFarmPass then
				table.insert(stationIds, idStr)
				if pos then
					local d = if rootPos then (pos - rootPos).Magnitude else 0
					if d < bestStationDist then
						bestStationDist = d
						stationPos = pos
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

		return chestIds, chestPos, stationIds, stationPos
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

	-- Auto-interact with Winter 2026 Event Pass Quest targets:
	-- Hidden Present, Mega Present, Green/Silver Bell, Elf (touch / ProximityPrompt / ClickDetector)
	local lastQuestInteractAt = 0
	local function interactPassQuestTargets()
		if not cfg.AutoFarmPass or (os.clock() - lastQuestInteractAt) < 4.0 then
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

		local questKeywords = { "hiddenpresent", "megapresent", "silverbell", "greenbell", "findelf", "elf" }
		for _, desc in xmasActive:GetDescendants() do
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
				if pos and (prompt or clickDet or desc:IsA("BasePart") or desc:IsA("Model")) then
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
		print("[ChristmasBreakChest] loaded | farming Chests + Winter 2026 Pass Quests & Station Breakables...")
		local cycle = 0
		while not State.Destroyed and worker.Running do
			-- Check interactive Pass Quest targets (Hidden Present, Mega Present, Green Bell, Elf)
			interactPassQuestTargets()

			local chestIds, chestPos, stationIds, stationPos = getEventBreakables()

			-- Priority 1: Spawned Luck/Mega Chests; Priority 2: Station Breakables (Zones 2-5) for Pass Quests
			local targetIds = if #chestIds > 0 then chestIds else stationIds
			local targetPos = if #chestIds > 0 then chestPos else stationPos
			local isChest = (#chestIds > 0)

			if #targetIds > 0 then
				cycle += 1
				if targetPos then
					local root = Util.getRootPart()
					if root and (root.Position - targetPos).Magnitude > 20 then
						Status.set(
							if isChest then ("Moving to Spawned Chest (#" .. tostring(targetIds[1]) .. ")") else "Moving to Season Pass Station Breakables",
							"Break & Collect Loot"
						)
						Util.smoothMoveTo(CFrame.new(targetPos + Vector3.new(0, 3, 5)))
					end
				end
				Status.set(
					if isChest then ("Breaking Spawned Chest (#" .. tostring(targetIds[1]) .. ")") else ("Farming Season Pass Breakables (" .. tostring(#targetIds) .. ")"),
					"Collect Loot & Progress Season Pass"
				)
				local limit = math.min(#targetIds, if isChest then #targetIds else 12)
				for i = 1, limit do
					Util.callRemote(damageRemote, targetIds[i])
				end
				if joinRemote and cycle % 4 == 1 then
					local petUids = collectPetUids()
					if #petUids > 0 then
						local map = {}
						for i = 1, limit do
							map[targetIds[i]] = petUids[((i - 1) % #petUids) + 1]
						end
						Util.callRemote(joinRemote, map)
					end
				end
				-- Always pull & collect dropped Lootbags/Orbs so "Collect loot from 20 station breakables" completes
				collectEventLoot()
				task.wait(cfg.ChestDamageInterval)
			else
				collectEventLoot()
				task.wait(0.6)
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
				worker.Running = false
				break
			end
			if cfg.AutoRoll and not ChristmasRng.RollWorker.IsRunning() then ChristmasRng.RollWorker.Start() end
			if cfg.AutoUpgrade and not ChristmasRng.UpgradeWorker.IsRunning() then ChristmasRng.UpgradeWorker.Start() end
			if cfg.AutoZone and not ChristmasRng.ZoneWorker.IsRunning() then ChristmasRng.ZoneWorker.Start() end
			if cfg.AutoFactory and not ChristmasRng.FactoryWorker.IsRunning() then ChristmasRng.FactoryWorker.Start() end
			if cfg.AutoSellPets and not ChristmasRng.SellWorker.IsRunning() then ChristmasRng.SellWorker.Start() end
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

		return {
			A = amt or 1,
			S = side or "E",
			T = tonumber(tierIdx) or 1,
			C = className or "Misc",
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

		for _, field in { "Claimed", "Purchased", "Bought", "Owned", "Redeemed", "Unlocked", "Items" } do
			markClaimed(serverData[field])
		end
		return stars, totalStars, claimed
	end

	-- Load all entries from __DIRECTORY.EventPasses["Winter 2026"] (exact Week 2 + Refresh.Set structure)
	local function loadDirectoryPassEntries(passName)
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
							addEntry(item.Key, item.Cost, tierIdx, unlockStars, rewardSpec, item.ComingSoon)
						end
					end
				end
			end
		end

		local nowUnix = os.time()
		for _, mod in modules do
			local okReq, passMod = pcall(require, mod)
			if okReq and type(passMod) == "table" then
				-- Prefer active Refresh.Set when os.time() >= Refresh.At (e.g. w2_sled_1_1..w2_sled_5_4 + Special items)
				if type(passMod.Refresh) == "table" and type(passMod.Refresh.Set) == "table" then
					if nowUnix >= (tonumber(passMod.Refresh.At) or 0) then
						ingestPassSet(passMod.Refresh.Set)
					end
				end
				-- Also include base Tiers (e.g. w2_coins10k, w2_huge, etc.)
				ingestPassSet(passMod)
			end
		end

		-- Seed with verified Config.EventPass.Items as fallback if directory wasn't loaded
		for _, item in cfg.Items do
			if item.Pass == nil or item.Pass == passName then
				addEntry(item.Id, 0, if type(item.Cost) == "table" then item.Cost.T else 1, 0, item.Cost, nil)
			end
		end

		-- Sort by Tier ascending, then StarCost ascending so cheaper Tier 1 items claim first
		table.sort(entries, function(a, b)
			if a.Tier ~= b.Tier then
				return a.Tier < b.Tier
			end
			return a.StarCost < b.StarCost
		end)
		return entries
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
		local cacheKey = passName .. "::" .. tostring(itemKey)
		if Cache.ClaimedPassItems[cacheKey] or (claimedSet and claimedSet[tostring(itemKey)]) then
			Cache.ClaimedPassItems[cacheKey] = true
			return false
		end
		local remote = Util.getRemote(cfg.BuyRemoteName, 10)
		if not remote then
			return false
		end
		local ok, res
		if type(rewardSpec) == "table" then
			ok, res = Util.callRemote(remote, passName, tostring(itemKey), side or "E", rewardSpec)
		else
			ok, res = Util.callRemote(remote, passName, tostring(itemKey), side or "E")
		end
		Util.log("[EventPass]", "buy", passName, itemKey, "| ok:", ok, "| res:", res)
		if ok and res ~= false and res ~= nil then
			Cache.ClaimedPassItems[cacheKey] = true
			return true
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
		while not State.Destroyed and worker.Running do
			for _, passName in cfg.PassNames do
				local serverData = nil
				if getRemote then
					local okGet, resGet = Util.callRemote(getRemote, passName)
					if okGet and type(resGet) == "table" then
						serverData = resGet
					end
				end

				local stars, totalStars, claimedSet = readServerPassState(serverData)
				local entries = loadDirectoryPassEntries(passName)

				for _, entry in entries do
					if State.Destroyed or not worker.Running then
						break
					end
					local alreadyClaimed = claimedSet[entry.Key] or Cache.ClaimedPassItems[passName .. "::" .. entry.Key]
					local tierUnlocked = (totalStars == nil) or (totalStars >= entry.TierUnlock)
					local canAffordStars = (stars == nil) or (entry.StarCost <= 0) or (stars >= entry.StarCost)

					if not alreadyClaimed and tierUnlocked and canAffordStars then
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
	if Config.Disable3DRendering then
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
