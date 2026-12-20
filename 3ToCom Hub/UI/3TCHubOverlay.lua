-- 3TC Hub Blurry Screen Overlay UI (Roblox Luau)
-- Features: Full-screen blur + dark tint, "3TC Hub" title, live HH:MM:SS timelapse, live FPS counter, top-right ON/OFF toggle button, FPS booster, Auto-Break, Auto-Collect, Farm Teleport.

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local CONFIG = {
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
}

local AUTO_BREAK = {
	AUTO_START = true,
	TOGGLE_KEY = Enum.KeyCode.RightShift,

	DEAL_DAMAGE_INTERVAL = 0.2, -- seconds between damage cycles
	JOIN_PETS_EVERY_N = 5, -- send JoinPetBulk every N cycles
	MAX_BREAKABLES_PER_CYCLE = 12,
	MAX_PETS_PER_MAP = 25,
	MAX_RANGE = 120, -- studs around character (0 = unlimited)

	AUTO_TELEPORT_TO_FARM = true, -- automatically teleport to the farm/nearest breakables when out of range
	FARM_CFRAME = nil, -- optional CFrame or Vector3 for a fixed farm spot
	FARM_TELEPORT_OFFSET = Vector3.new(0, 4, 0),
	FARM_TELEPORT_COOLDOWN = 2.0,

	RESCAN_INTERVAL = 4.0, -- minimum seconds between fallback root scans
	SCAN_YIELD_EVERY = 350, -- yield during fallback scans to avoid frame freezes

	-- attribute names to try when reading an id off an instance
	ID_ATTRS = { "Id", "ID", "id", "BreakableId", "BreakableID", "PetId", "PetID" },

	BREAKABLE_TAGS = { "Breakable", "Breakables" },
	PET_TAGS = { "Pet", "Pets" },

	-- searched only if neither tags nor known folders yield results
	BREAKABLE_SEARCH = { workspace },
	PET_SEARCH = { workspace, Players.LocalPlayer },

	-- known ids — used first if non-empty
	MANUAL_BREAKABLE_IDS = {}, -- e.g. {"163506"}
	MANUAL_PET_IDS = {}, -- e.g. {"165720"}

	DEBUG = false,
}

local AUTO_COLLECT = {
	AUTO_START = true,
	INTERVAL = 0.25, -- seconds between collect passes
	MAX_RANGE = 160, -- studs around character (0 = unlimited)
	MAX_PER_CYCLE = 40,
	PULL_TO_PLAYER = true, -- moves dropped orbs/lootbags onto HumanoidRootPart

	TELEPORT_TO_COLLECT = true, -- teleports character to dropped items with a 0.5s delay
	TELEPORT_DELAY = 0.5, -- seconds between collect teleports
	TELEPORT_OFFSET = Vector3.new(0, 3, 0),
	RETURN_TO_FARM = true, -- return to farm anchor once nearby drops are collected
	RETURN_DISTANCE = 14, -- minimum drift from farm anchor before returning

	-- folder names checked under workspace.__THINGS and workspace
	COLLECT_FOLDERS = { "Orbs", "Lootbags" },
	COLLECT_TAGS = {},

	-- Unverified remote names: keep nil until confirmed with RemoteSpy in your build
	ORB_REMOTE_NAME = nil, -- e.g. set to verified ReplicatedStorage.Network remote name
	LOOTBAG_REMOTE_NAME = nil, -- e.g. set to verified ReplicatedStorage.Network remote name
}

local AUTO_EGG = {
	AUTO_START = true,
	TOGGLE_KEY = Enum.KeyCode.RightControl,

	EGG_NAME = "Hut Egg", -- default single egg (set nil/"" to auto-pick nearest tagged "Eggs" instance)
	EGG_LIST = {}, -- optional multi-egg list, e.g. { "Hut Egg", "Cracked Egg" }
	OPEN_ALL_TAGGED = false, -- set true to cycle all discovered "Eggs"-tagged stands
	OPEN_COUNT = 3, -- eggs per Eggs_RequestPurchase invoke (multi-egg hatch count)
	FALLBACK_LOWER_COUNT = true, -- if coins < OPEN_COUNT * cost, drop count down to max affordable (3 -> 2 -> 1)
	INTERVAL = 0.6, -- seconds between purchase cycles
	MULTI_EGG_DELAY = 0.25, -- seconds between different eggs when hatching a list

	EGG_TAGS = { "Eggs" },
	EGG_NAME_ATTRS = { "Egg", "EggName", "Name", "Id", "ID" },
	EGG_COST_ATTRS = { "Cost", "Price", "EggCost", "Coins" },
	MIN_MONEY = 0, -- minimum coins required before opening (0 = use egg cost attribute if available)

	TELEPORT_TO_EGG = false, -- set true to teleport near the tagged egg stand before opening
	EGG_TELEPORT_OFFSET = Vector3.new(0, 3, 5),
	MAX_OPEN_DISTANCE = 20, -- studs from egg before teleporting (when TELEPORT_TO_EGG = true)

	DEBUG = false,
}

local AUTO_ZONE = {
	AUTO_START = true,
	TOGGLE_KEY = Enum.KeyCode.RightAlt,
	INTERVAL = 1.5, -- seconds between zone unlock checks

	ZONE_TAGS = { "Zone" },
	ZONE_NAME_ATTRS = { "Zone", "ZoneName", "Name", "Id", "ID" },
	ZONE_ORDER_ATTRS = { "ZoneNumber", "Order", "Index", "Number" },
	COST_ATTRS = { "Cost", "Price", "ZoneCost", "RequiredCoins", "Coins" },
	UNLOCKED_ATTRS = { "Unlocked", "Owned", "Purchased" },
	CURRENCY_NAMES = { "Coins", "Money", "Cash", "Currency" },

	-- Optional explicit ordered list, e.g. { "Colorful Forest", ... }; empty = auto-discover from "Zone" tag
	ZONE_LIST = {},
	SKIP_UNLOCKED = true,
	TELEPORT_ON_UNLOCK = false, -- set true to teleport into newly unlocked zone and update farm anchor
	ZONE_TELEPORT_OFFSET = Vector3.new(0, 5, 0),

	DEBUG = false,
}

local AUTO_HOVERBOARD = {
	AUTO_START = true,
	TOGGLE_KEY = Enum.KeyCode.RightBracket,
	CHECK_INTERVAL = 0.35, -- seconds between movement checks

	HOVERBOARD_TAGS = { "Hoverboards" },
	HOVERBOARD_NAME_ATTRS = { "Hoverboard", "Board", "Name", "Id", "ID" },

	-- Verified from snippet:
	UNEQUIP_REMOTE_NAME = "Hoverboard_RequestUnequip",
	-- Unverified sibling name: confirm with RemoteSpy if equip remote name or args differ
	EQUIP_REMOTE_NAME = "Hoverboard_RequestEquip",
	EQUIP_ARGS = {}, -- optional override; if empty, uses discovered "Hoverboards" entry when needed

	EQUIP_ON_MOVE = true, -- auto-equip while character is moving
	UNEQUIP_WHEN_IDLE = true, -- auto-unequip after standing still
	IDLE_UNEQUIP_DELAY = 2.0, -- seconds of standing still before unequipping
	COOLDOWN = 0.5, -- minimum seconds between equip/unequip remote calls

	DEBUG = false,
}

local AUTO_OBBY = {
	AUTO_START = false, -- toggle with LeftBracket or call api.AutoObby() / api.CompleteObby()
	TOGGLE_KEY = Enum.KeyCode.LeftBracket,
	INTERVAL = 2.0, -- seconds between obby/chest passes

	DEFAULT_INSTANCE_NAME = "SpawnObby",
	CHEST_TAGS = { "InstanceChests" },
	CHEST_ID_ATTRS = { "ChestId", "Id", "ID", "Name" },
	INSTANCE_ATTRS = { "Instance", "InstanceName", "Obby", "Zone" },

	-- Verified from snippet:
	CLAIM_REMOTE_NAME = "InstanceChests_Claim",
	-- Unverified join remote: leave nil until confirmed with RemoteSpy (uses physical portal/entrance otherwise)
	JOIN_REMOTE_NAME = nil,

	AUTO_JOIN = true,
	TELEPORT_TO_CHEST = true,
	CHEST_TELEPORT_OFFSET = Vector3.new(0, 4, 0),
	STAGE_DELAY = 0.35, -- seconds between obby checkpoint/finish teleports
	RECLAIM_COOLDOWN = 60, -- seconds before attempting the same chest again (0 = once per session)
	RETURN_TO_FARM = true,

	DEBUG = false,
}

local AUTO_ENCHANT = {
	AUTO_START = true,
	TOGGLE_KEY = Enum.KeyCode.BackSlash,
	INTERVAL = 2.0, -- seconds between enchant vending machine checks

	-- Verified from snippet:
	FIRST_FUNDS_REMOTE_NAME = "Vending: Request First Funds",
	PURCHASE_REMOTE_NAME = "VendingMachines_Purchase",
	MACHINES = { "EnchantVendingMachine1" },
	BUY_AMOUNT = 1,
	REQUEST_FIRST_FUNDS = true, -- invoke "Vending: Request First Funds" before purchasing

	COST_ATTRS = { "Cost", "Price", "VendingCost", "Coins" },
	MIN_MONEY = 0, -- minimum coins required before buying (0 = use machine cost attribute if available)

	DEBUG = false,
}

local AUTO_FREE_SHOP = {
	AUTO_START = true,
	TOGGLE_KEY = Enum.KeyCode.Equals,
	INTERVAL = 30.0, -- seconds between free reward claim checks

	-- Verified from snippet (strictly free-only; never invokes any paid Robux purchase):
	SEEN_REMOTE_NAME = "Exclusive Shop: Seen",
	CLAIM_FREE_REMOTE_NAME = "ForeverPacks: Claim Free",
	PACK_NAMES = { "Default" },

	DEBUG = false,
}

local AUTO_CHRISTMAS_RNG = {
	AUTO_START = true,
	TOGGLE_KEY = Enum.KeyCode.Minus,
	INTERVAL = 1.5, -- seconds between upgrade passes
	UPGRADE_DELAY = 0.2, -- seconds between individual upgrade IDs

	-- Verified from snippet:
	REMOTE_NAME = "Instancing_InvokeCustomFromClient",
	INSTANCE_NAME = "ChristmasRng",
	ACTION_NAME = "EW_Allocate",
	UPGRADE_IDS = { 1, 2, 3, 4, 5, 6 }, -- upgrade slots to auto-allocate when currency is sufficient

	-- Auto Roll Auras (verified QW_Tick remote):
	AUTO_ROLL = true,
	ROLL_TOGGLE_KEY = Enum.KeyCode.Semicolon,
	ROLL_REMOTE_NAME = "QW_Tick",
	ROLL_INTERVAL = 0.25, -- seconds between QW_Tick roll invokes
	DISABLE_ROLL_VISUALS = true, -- hides roll/cutscene GUIs & restores camera lock so you can do other things
	ROLL_VISUAL_KEYWORDS = { "roll", "rngroll", "auraroll", "cutscene", "eggopen", "hatch", "spinner" },

	EVENT_CURRENCY_KEYWORDS = { "christmas", "gingerbread", "snowflake", "candy", "event", "rng" },
	MIN_CURRENCY = 0, -- minimum event/player currency required before attempting upgrades

	DEBUG = false,
}

local CURRENCY_CONFIG = {
	TAGS = { "Currency" },
	VALUE_ATTRS = { "Amount", "Value", "Coins", "Money", "Balance", "Currency" },
	NAMES = { "Coins", "Money", "Cash", "Currency" },
}

local AUTO_NEWBIE_FLOW = {
	AUTO_START = true,
	TOGGLE_KEY = Enum.KeyCode.F6,
	CHECK_INTERVAL = 1.5, -- seconds between progression checks

	-- Phase 1: Newbie quests (auto-break, collect, starter egg hatch, unlock starter zone)
	STARTER_EGG = "Cracked Egg",
	STARTER_EGG_HATCHES = 3, -- starter hatches to satisfy beginner hatch quests
	STARTER_ZONES = { "Colorful Forest" }, -- starter zone(s) to unlock before moving to ChristmasRNG
	CLAIM_FREE_SHOP = true,
	MAX_NEWBIE_SECONDS = 180, -- safety cap before transitioning to ChristmasRNG

	TUTORIAL_GUI_KEYWORDS = { "tutorial", "newbie", "starterquest", "beginner" },
	COMPLETED_TUTORIAL_ATTRS = { "CompletedTutorial", "TutorialCompleted", "NewbieDone" },

	-- Phase 2: Join ChristmasRNG & start full event grind
	CHRISTMAS_INSTANCE_NAME = "ChristmasRng",
	-- Unverified remotes: leave nil until confirmed with RemoteSpy (uses physical portal/entrance otherwise)
	CHRISTMAS_JOIN_REMOTE_NAME = nil,
	QUEST_CLAIM_REMOTE_NAME = nil,

	DEBUG = false,
}

-- Clean up any prior instance if re-executed
local env = (typeof(getgenv) == "function" and getgenv()) or nil
if env and typeof(env.TCHubOverlay) == "table" and typeof(env.TCHubOverlay.Destroy) == "function" then
	pcall(env.TCHubOverlay.Destroy)
end

local function resolveGuiParent()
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

	local localPlayer = Players.LocalPlayer
	while not localPlayer do
		Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
		localPlayer = Players.LocalPlayer
	end
	return localPlayer:WaitForChild("PlayerGui")
end

local function formatElapsed(seconds)
	if seconds ~= seconds or seconds < 0 or seconds == math.huge then
		return "00:00:00"
	end
	local total = math.floor(seconds)
	local hours = math.floor(total / 3600)
	local minutes = math.floor((total % 3600) / 60)
	local secs = total % 60
	return string.format("%02d:%02d:%02d", hours, minutes, secs)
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

-- Remove leftover instances with the same names
local guiParent = resolveGuiParent()
local existingGui = guiParent:FindFirstChild(CONFIG.GuiName)
if existingGui then
	existingGui:Destroy()
end
local existingBlur = Lighting:FindFirstChild(CONFIG.BlurName)
if existingBlur then
	existingBlur:Destroy()
end

-- Blur effect in Lighting
local blur = Instance.new("BlurEffect")
blur.Name = CONFIG.BlurName
blur.Size = CONFIG.DefaultEnabled and CONFIG.BlurSize or 0
blur.Enabled = CONFIG.DefaultEnabled
blur.Parent = Lighting

-- Root ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = CONFIG.GuiName
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = CONFIG.DisplayOrder
screenGui.Parent = guiParent

-- Full-screen dark tint backdrop
local backdrop = Instance.new("Frame")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.Position = UDim2.fromScale(0, 0)
backdrop.BackgroundColor3 = Color3.fromRGB(8, 13, 22)
backdrop.BackgroundTransparency = CONFIG.DefaultEnabled and CONFIG.OverlayTransparency or 1
backdrop.BorderSizePixel = 0
backdrop.Visible = CONFIG.DefaultEnabled
backdrop.Parent = screenGui

-- Subtle radial-like top/bottom vignette gradient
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

-- Center HUD stack
local centerStack = Instance.new("Frame")
centerStack.Name = "CenterStack"
centerStack.AnchorPoint = Vector2.new(0.5, 0.5)
centerStack.Position = UDim2.fromScale(0.5, 0.5)
centerStack.Size = UDim2.fromOffset(420, 180)
centerStack.BackgroundTransparency = 1
centerStack.Visible = CONFIG.DefaultEnabled
centerStack.Parent = screenGui

local stackLayout = Instance.new("UIListLayout")
stackLayout.FillDirection = Enum.FillDirection.Vertical
stackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
stackLayout.VerticalAlignment = Enum.VerticalAlignment.Center
stackLayout.SortOrder = Enum.SortOrder.LayoutOrder
stackLayout.Padding = UDim.new(0, 8)
stackLayout.Parent = centerStack

-- Title: "3TC Hub"
local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.LayoutOrder = 1
titleLabel.Size = UDim2.new(1, 0, 0, 62)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.Text = CONFIG.TitleText
titleLabel.TextSize = 54
titleLabel.TextColor3 = Color3.fromRGB(242, 246, 255)
titleLabel.TextTransparency = CONFIG.DefaultEnabled and 0 or 1
titleLabel.Parent = centerStack
local titleStroke = addStroke(titleLabel, Color3.fromRGB(10, 14, 22), 2.2, CONFIG.DefaultEnabled and 0.35 or 1)

-- Timelapse: "00:00:00"
local timerLabel = Instance.new("TextLabel")
timerLabel.Name = "Timelapse"
timerLabel.LayoutOrder = 2
timerLabel.Size = UDim2.new(1, 0, 0, 40)
timerLabel.BackgroundTransparency = 1
timerLabel.Font = Enum.Font.Code
timerLabel.Text = "00:00:00"
timerLabel.TextSize = 32
timerLabel.TextColor3 = Color3.fromRGB(210, 255, 245)
timerLabel.TextTransparency = CONFIG.DefaultEnabled and 0 or 1
timerLabel.Parent = centerStack
local timerStroke = addStroke(timerLabel, Color3.fromRGB(10, 14, 22), 1.6, CONFIG.DefaultEnabled and 0.42 or 1)

-- FPS: "FPS: 60"
local fpsLabel = Instance.new("TextLabel")
fpsLabel.Name = "FPS"
fpsLabel.LayoutOrder = 3
fpsLabel.Size = UDim2.new(1, 0, 0, 26)
fpsLabel.BackgroundTransparency = 1
fpsLabel.Font = Enum.Font.Code
fpsLabel.Text = "FPS: 0"
fpsLabel.TextSize = 18
fpsLabel.TextColor3 = Color3.fromRGB(205, 224, 232)
fpsLabel.TextTransparency = CONFIG.DefaultEnabled and 0 or 1
fpsLabel.Parent = centerStack
local fpsStroke = addStroke(fpsLabel, Color3.fromRGB(10, 14, 22), 1.2, CONFIG.DefaultEnabled and 0.48 or 1)

-- Top-right toggle button: "Button: ON" / "Button: OFF"
local toggleButton = Instance.new("TextButton")
toggleButton.Name = "ToggleButton"
toggleButton.AnchorPoint = Vector2.new(1, 0)
toggleButton.Position = UDim2.new(1, -20, 0, 20)
toggleButton.Size = UDim2.fromOffset(128, 40)
toggleButton.AutoButtonColor = false
toggleButton.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
toggleButton.BackgroundTransparency = 0.08
toggleButton.Font = Enum.Font.GothamBold
toggleButton.Text = CONFIG.DefaultEnabled and "Button: ON" or "Button: OFF"
toggleButton.TextSize = 15
toggleButton.TextColor3 = CONFIG.DefaultEnabled and Color3.fromRGB(245, 248, 255) or Color3.fromRGB(165, 172, 184)
toggleButton.ZIndex = 10
toggleButton.Parent = screenGui

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 8)
buttonCorner.Parent = toggleButton

local buttonStroke = Instance.new("UIStroke")
buttonStroke.Color = Color3.fromRGB(72, 78, 92)
buttonStroke.Thickness = 1
buttonStroke.Transparency = 0.35
buttonStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
buttonStroke.Parent = toggleButton

-- State and transitions
local isEnabled = CONFIG.DefaultEnabled
local isDestroyed = false
local startClock = os.clock()
local frameCount = 0
local sampleStart = startClock
local activeTweens = {}

local tweenInfo = TweenInfo.new(CONFIG.TweenDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function cancelActiveTweens()
	for _, tween in ipairs(activeTweens) do
		tween:Cancel()
	end
	table.clear(activeTweens)
end

local function playTween(target, props)
	local tween = TweenService:Create(target, tweenInfo, props)
	table.insert(activeTweens, tween)
	tween:Play()
	return tween
end

local function setEnabled(state)
	if isDestroyed then
		return
	end
	isEnabled = state
	cancelActiveTweens()

	toggleButton.Text = isEnabled and "Button: ON" or "Button: OFF"
	toggleButton.TextColor3 = isEnabled and Color3.fromRGB(245, 248, 255) or Color3.fromRGB(165, 172, 184)

	if isEnabled then
		timerLabel.Text = formatElapsed(os.clock() - startClock)
		blur.Enabled = true
		backdrop.Visible = true
		centerStack.Visible = true

		playTween(blur, { Size = CONFIG.BlurSize })
		playTween(backdrop, { BackgroundTransparency = CONFIG.OverlayTransparency })
		playTween(titleLabel, { TextTransparency = 0 })
		playTween(timerLabel, { TextTransparency = 0 })
		playTween(fpsLabel, { TextTransparency = 0 })
		playTween(titleStroke, { Transparency = 0.35 })
		playTween(timerStroke, { Transparency = 0.42 })
		playTween(fpsStroke, { Transparency = 0.48 })
	else
		local blurTween = playTween(blur, { Size = 0 })
		playTween(backdrop, { BackgroundTransparency = 1 })
		playTween(titleLabel, { TextTransparency = 1 })
		playTween(timerLabel, { TextTransparency = 1 })
		playTween(fpsLabel, { TextTransparency = 1 })
		playTween(titleStroke, { Transparency = 1 })
		playTween(timerStroke, { Transparency = 1 })
		playTween(fpsStroke, { Transparency = 1 })

		blurTween.Completed:Connect(function(playbackState)
			if playbackState == Enum.PlaybackState.Completed and not isEnabled and not isDestroyed then
				blur.Enabled = false
				backdrop.Visible = false
				centerStack.Visible = false
			end
		end)
	end
end

-- Button interactions
local clickConn = toggleButton.MouseButton1Click:Connect(function()
	setEnabled(not isEnabled)
end)

local hoverEnterConn = toggleButton.MouseEnter:Connect(function()
	toggleButton.BackgroundColor3 = Color3.fromRGB(34, 38, 46)
end)

local hoverLeaveConn = toggleButton.MouseLeave:Connect(function()
	toggleButton.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
end)

-- Live timelapse & FPS loop
local lastSecondText = ""
local renderConn = RunService.RenderStepped:Connect(function()
	if isDestroyed then
		return
	end

	local now = os.clock()
	frameCount += 1

	if isEnabled then
		local elapsedText = formatElapsed(now - startClock)
		if elapsedText ~= lastSecondText then
			lastSecondText = elapsedText
			timerLabel.Text = elapsedText
		end
	end

	local sampleElapsed = now - sampleStart
	if sampleElapsed >= CONFIG.FpsSampleInterval then
		local fps = math.floor((frameCount / sampleElapsed) + 0.5)
		fpsLabel.Text = "FPS: " .. tostring(fps)
		frameCount = 0
		sampleStart = now
	end
end)

-- FPS booster (preserves 3TCHubBlur)
local fpsBoostApplied = false
local fpsDescendantConn = nil

local function optimizeInstance(inst)
	if inst == blur then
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
			end)
		end
	elseif inst:IsA("Decal") or inst:IsA("Texture") then
		pcall(function()
			inst.Transparency = 1
		end)
	elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") then
		pcall(function()
			inst.Lifetime = NumberRange.new(0)
			inst.Enabled = false
		end)
	elseif inst:IsA("Fire") or inst:IsA("SpotLight") or inst:IsA("PointLight") or inst:IsA("SurfaceLight") or inst:IsA("Smoke") or inst:IsA("Sparkles") or inst:IsA("Beam") then
		pcall(function()
			inst.Enabled = false
		end)
	elseif inst:IsA("Explosion") then
		pcall(function()
			inst.BlastPressure = 1
			inst.BlastRadius = 1
		end)
	elseif inst:IsA("SpecialMesh") then
		pcall(function()
			inst.TextureId = ""
		end)
	end
end

local function boostFps()
	if isDestroyed or fpsBoostApplied then
		return
	end
	fpsBoostApplied = true

	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		Lighting.Brightness = 1
	end)

	for _, effect in ipairs(Lighting:GetChildren()) do
		if effect ~= blur then
			if effect:IsA("PostEffect") then
				pcall(function()
					effect.Enabled = false
				end)
			elseif effect:IsA("Atmosphere") then
				pcall(function()
					effect.Density = 0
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
	end)

	for _, inst in ipairs(workspace:GetDescendants()) do
		optimizeInstance(inst)
	end

	fpsDescendantConn = workspace.DescendantAdded:Connect(function(inst)
		if not isDestroyed then
			optimizeInstance(inst)
		end
	end)
end

-- Auto-Break, Auto-Collect & Farm Teleport (function-based, event-driven)
local autoBreakRunning = false
local autoBreakCycles = 0
local autoBreakThread = nil
local autoBreakWatchersInit = false

local autoCollectRunning = false
local autoCollectThread = nil
local autoCollectWatchersInit = false

local autoBreakConns = {}
local cachedBreakables = {} -- id -> Instance
local breakableIdByInst = {} -- Instance -> id
local cachedPets = {} -- id -> Instance
local petIdByInst = {} -- Instance -> id
local cachedCollectibles = {} -- Instance -> kind

local lastBreakableFallbackScan = 0
local lastPetFallbackScan = 0
local lastCollectTeleport = 0
local lastFarmTeleport = 0
local farmAnchorCFrame = nil

local hasFireTouch = typeof(firetouchinterest) == "function"

local function trackAutoBreakConn(conn)
	table.insert(autoBreakConns, conn)
end

local function abLog(...)
	if AUTO_BREAK.DEBUG then
		print("[AutoBreak]", ...)
	end
end

local function readInstanceId(inst)
	for _, attr in ipairs(AUTO_BREAK.ID_ATTRS) do
		local v = inst:GetAttribute(attr)
		if v ~= nil then
			return tostring(v)
		end
	end
	if tonumber(inst.Name) then
		return inst.Name
	end
	for _, child in ipairs(inst:GetChildren()) do
		if child:IsA("ValueBase") then
			local n = child.Name:lower()
			if n:find("id", 1, true) then
				return tostring(child.Value)
			end
		end
	end
	return nil
end

local function getInstancePosition(inst)
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		local primary = inst.PrimaryPart
		if primary then
			return primary.Position
		end
		local ok, cf = pcall(inst.GetPivot, inst)
		if ok and typeof(cf) == "CFrame" then
			return cf.Position
		end
	end
	return nil
end

local function getLocalRootPart()
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function getLocalRootPosition()
	local root = getLocalRootPart()
	return root and root.Position or nil
end

local function safeTeleport(targetCFrame)
	local root = getLocalRootPart()
	if not root or typeof(targetCFrame) ~= "CFrame" then
		return false
	end
	local ok = pcall(function()
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = targetCFrame
	end)
	return ok
end

local function registerTracked(inst, idToInst, instToId)
	if instToId[inst] then
		return
	end
	local id = readInstanceId(inst)
	if id then
		idToInst[id] = inst
		instToId[inst] = id
	end
end

local function unregisterTracked(inst, idToInst, instToId)
	local id = instToId[inst]
	if id then
		if idToInst[id] == inst then
			idToInst[id] = nil
		end
		instToId[inst] = nil
	end
end

local function watchTags(tags, idToInst, instToId)
	for _, tag in ipairs(tags) do
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			registerTracked(inst, idToInst, instToId)
		end
		trackAutoBreakConn(CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			if not isDestroyed then
				registerTracked(inst, idToInst, instToId)
			end
		end))
		trackAutoBreakConn(CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			unregisterTracked(inst, idToInst, instToId)
		end))
	end
end

local function watchContainer(folder, idToInst, instToId)
	if not folder then
		return
	end
	for _, child in ipairs(folder:GetChildren()) do
		registerTracked(child, idToInst, instToId)
	end
	trackAutoBreakConn(folder.ChildAdded:Connect(function(child)
		if not isDestroyed then
			registerTracked(child, idToInst, instToId)
		end
	end))
	trackAutoBreakConn(folder.ChildRemoved:Connect(function(child)
		unregisterTracked(child, idToInst, instToId)
	end))
end

local function initAutoBreakWatchers()
	if autoBreakWatchersInit then
		return
	end
	autoBreakWatchersInit = true

	watchTags(AUTO_BREAK.BREAKABLE_TAGS, cachedBreakables, breakableIdByInst)
	watchTags(AUTO_BREAK.PET_TAGS, cachedPets, petIdByInst)

	-- Watch common game containers directly (avoids full-workspace scans)
	local things = workspace:FindFirstChild("__THINGS")
	if things then
		watchContainer(things:FindFirstChild("Breakables"), cachedBreakables, breakableIdByInst)
		watchContainer(things:FindFirstChild("Pets"), cachedPets, petIdByInst)
	end
	watchContainer(workspace:FindFirstChild("Breakables"), cachedBreakables, breakableIdByInst)
	watchContainer(workspace:FindFirstChild("Pets"), cachedPets, petIdByInst)
end

local function throttledRootScan(roots, accept, idToInst, instToId)
	local scanned = 0
	for _, root in ipairs(roots) do
		if root and not isDestroyed then
			for _, inst in ipairs(root:GetDescendants()) do
				if isDestroyed then
					return
				end
				scanned += 1
				if accept(inst) then
					registerTracked(inst, idToInst, instToId)
				end
				if scanned % AUTO_BREAK.SCAN_YIELD_EVERY == 0 then
					task.wait()
				end
			end
		end
	end
end

local function pruneBreakables()
	for id, inst in pairs(cachedBreakables) do
		if not inst or inst.Parent == nil then
			cachedBreakables[id] = nil
			if inst then
				breakableIdByInst[inst] = nil
			end
		end
	end
end

-- Teleport to configured farm spot or nearest active breakable area
local function teleportToFarm(customTarget)
	if isDestroyed then
		return false
	end

	initAutoBreakWatchers()
	pruneBreakables()

	local target = customTarget or AUTO_BREAK.FARM_CFRAME
	if typeof(target) == "CFrame" then
		farmAnchorCFrame = target
		lastFarmTeleport = os.clock()
		return safeTeleport(target)
	elseif typeof(target) == "Vector3" then
		local cf = CFrame.new(target + AUTO_BREAK.FARM_TELEPORT_OFFSET)
		farmAnchorCFrame = cf
		lastFarmTeleport = os.clock()
		return safeTeleport(cf)
	end

	local rootPos = getLocalRootPosition()
	local bestPos = nil
	local bestDistSq = math.huge

	for _, inst in pairs(cachedBreakables) do
		local pos = getInstancePosition(inst)
		if pos then
			if rootPos then
				local delta = pos - rootPos
				local distSq = delta:Dot(delta)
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
		local cf = CFrame.new(bestPos + AUTO_BREAK.FARM_TELEPORT_OFFSET)
		farmAnchorCFrame = cf
		lastFarmTeleport = os.clock()
		return safeTeleport(cf)
	end

	return false
end

local function collectTargetBreakableIds()
	if #AUTO_BREAK.MANUAL_BREAKABLE_IDS > 0 then
		local ids = {}
		for i = 1, math.min(#AUTO_BREAK.MANUAL_BREAKABLE_IDS, AUTO_BREAK.MAX_BREAKABLES_PER_CYCLE) do
			ids[i] = tostring(AUTO_BREAK.MANUAL_BREAKABLE_IDS[i])
		end
		return ids
	end

	pruneBreakables()

	-- Fallback scan only if cache is empty and cooldown elapsed
	if next(cachedBreakables) == nil then
		local now = os.clock()
		if now - lastBreakableFallbackScan >= AUTO_BREAK.RESCAN_INTERVAL then
			lastBreakableFallbackScan = now
			throttledRootScan(AUTO_BREAK.BREAKABLE_SEARCH, function(i)
				return i:IsA("Model") or i:IsA("BasePart")
			end, cachedBreakables, breakableIdByInst)
		end
	end

	local rootPos = getLocalRootPosition()
	local maxRangeSq = AUTO_BREAK.MAX_RANGE > 0 and (AUTO_BREAK.MAX_RANGE * AUTO_BREAK.MAX_RANGE) or 0
	local candidates = {}

	for id, inst in pairs(cachedBreakables) do
		if rootPos then
			local pos = getInstancePosition(inst)
			if pos then
				local delta = pos - rootPos
				local distSq = delta:Dot(delta)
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

	-- If no breakables are in range, make our way to the farm automatically
	if #candidates == 0 and AUTO_BREAK.AUTO_TELEPORT_TO_FARM and next(cachedBreakables) ~= nil then
		local now = os.clock()
		if now - lastFarmTeleport >= AUTO_BREAK.FARM_TELEPORT_COOLDOWN then
			teleportToFarm()
		end
	elseif #candidates > 0 and not farmAnchorCFrame then
		local root = getLocalRootPart()
		if root then
			farmAnchorCFrame = root.CFrame
		end
	end

	if rootPos and #candidates > AUTO_BREAK.MAX_BREAKABLES_PER_CYCLE then
		table.sort(candidates, function(a, b)
			return a.distSq < b.distSq
		end)
	end

	local limit = math.min(#candidates, AUTO_BREAK.MAX_BREAKABLES_PER_CYCLE)
	local result = table.create(limit)
	for i = 1, limit do
		result[i] = candidates[i].id
	end
	return result
end

local function collectPetIds()
	if #AUTO_BREAK.MANUAL_PET_IDS > 0 then
		local list = table.create(#AUTO_BREAK.MANUAL_PET_IDS)
		for i, id in ipairs(AUTO_BREAK.MANUAL_PET_IDS) do
			list[i] = tostring(id)
		end
		return list
	end

	for id, inst in pairs(cachedPets) do
		if not inst or inst.Parent == nil then
			cachedPets[id] = nil
			if inst then
				petIdByInst[inst] = nil
			end
		end
	end

	if next(cachedPets) == nil then
		local now = os.clock()
		if now - lastPetFallbackScan >= AUTO_BREAK.RESCAN_INTERVAL then
			lastPetFallbackScan = now
			throttledRootScan(AUTO_BREAK.PET_SEARCH, function(i)
				return i:IsA("Model") or i:IsA("Folder") or i:IsA("StringValue") or i:IsA("IntValue")
			end, cachedPets, petIdByInst)
		end
	end

	local list = {}
	for id in pairs(cachedPets) do
		table.insert(list, id)
	end
	return list
end

local function stopAutoBreak()
	autoBreakRunning = false
	if autoBreakThread then
		pcall(task.cancel, autoBreakThread)
		autoBreakThread = nil
	end
end

local function startAutoBreak()
	if isDestroyed then
		return
	end
	autoBreakRunning = true
	if autoBreakThread then
		return
	end

	autoBreakThread = task.spawn(function()
		local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
		if isDestroyed then
			autoBreakThread = nil
			return
		end
		if not net then
			warn("[AutoBreak] ReplicatedStorage.Network not found — auto-break disabled.")
			autoBreakRunning = false
			autoBreakThread = nil
			return
		end

		local dealDamageRemote = net:FindFirstChild("Breakables_PlayerDealDamage") or net:WaitForChild("Breakables_PlayerDealDamage", 10)
		local joinPetsRemote = net:FindFirstChild("Breakables_JoinPetBulk") or net:WaitForChild("Breakables_JoinPetBulk", 10)
		if isDestroyed then
			autoBreakThread = nil
			return
		end
		if not dealDamageRemote or not joinPetsRemote then
			warn("[AutoBreak] remote(s) missing — auto-break disabled.")
			autoBreakRunning = false
			autoBreakThread = nil
			return
		end

		local fireDealDamage = dealDamageRemote.FireServer
		local fireJoinPets = joinPetsRemote.FireServer

		initAutoBreakWatchers()
		print("[AutoBreak] loaded | toggle:", AUTO_BREAK.TOGGLE_KEY.Name, "| state:", autoBreakRunning and "ON" or "OFF")

		while not isDestroyed and autoBreakRunning do
			task.wait(AUTO_BREAK.DEAL_DAMAGE_INTERVAL)
			if isDestroyed or not autoBreakRunning then
				break
			end

			autoBreakCycles += 1

			local targetIds = collectTargetBreakableIds()
			local targetCount = #targetIds

			for i = 1, targetCount do
				pcall(fireDealDamage, dealDamageRemote, targetIds[i])
			end

			if targetCount > 0 and (autoBreakCycles == 1 or autoBreakCycles % AUTO_BREAK.JOIN_PETS_EVERY_N == 0) then
				local pets = collectPetIds()
				local petCount = #pets
				if petCount > 0 then
					local map = {}
					local assignCount = math.min(targetCount, AUTO_BREAK.MAX_PETS_PER_MAP)
					for i = 1, assignCount do
						map[targetIds[i]] = pets[((i - 1) % petCount) + 1]
					end
					pcall(fireJoinPets, joinPetsRemote, map)
				end
			end

			if AUTO_BREAK.DEBUG and autoBreakCycles % 25 == 0 then
				abLog("cycle", autoBreakCycles, "| targets:", targetCount)
			end
		end

		autoBreakThread = nil
	end)
end

local function setAutoBreak(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoBreak()
	else
		stopAutoBreak()
	end
	print("[AutoBreak]", autoBreakRunning and "ON" or "OFF")
end

-- Auto-Collect (physical pull + 0.5s delayed teleport collect + return to farm + gated remote collect)
local function registerCollectible(inst, kind)
	if inst and inst.Parent then
		cachedCollectibles[inst] = kind
	end
end

local function watchCollectFolder(folder, kind)
	if not folder then
		return
	end
	for _, child in ipairs(folder:GetChildren()) do
		registerCollectible(child, kind)
	end
	trackAutoBreakConn(folder.ChildAdded:Connect(function(child)
		if not isDestroyed then
			registerCollectible(child, kind)
		end
	end))
	trackAutoBreakConn(folder.ChildRemoved:Connect(function(child)
		cachedCollectibles[child] = nil
	end))
end

local function initAutoCollectWatchers()
	if autoCollectWatchersInit then
		return
	end
	autoCollectWatchersInit = true

	local things = workspace:FindFirstChild("__THINGS")
	for _, folderName in ipairs(AUTO_COLLECT.COLLECT_FOLDERS) do
		if things then
			watchCollectFolder(things:FindFirstChild(folderName), folderName)
		end
		watchCollectFolder(workspace:FindFirstChild(folderName), folderName)
	end

	for _, tag in ipairs(AUTO_COLLECT.COLLECT_TAGS) do
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			registerCollectible(inst, tag)
		end
		trackAutoBreakConn(CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			if not isDestroyed then
				registerCollectible(inst, tag)
			end
		end))
		trackAutoBreakConn(CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			cachedCollectibles[inst] = nil
		end))
	end
end

local function pullCollectibleToRoot(inst, root)
	local targetPart = nil
	if inst:IsA("BasePart") then
		targetPart = inst
	elseif inst:IsA("Model") then
		targetPart = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	end

	if targetPart then
		pcall(function()
			targetPart.CFrame = root.CFrame
		end)
		if hasFireTouch then
			pcall(firetouchinterest, root, targetPart, false)
			pcall(firetouchinterest, root, targetPart, true)
		end
	elseif inst:IsA("Model") then
		pcall(inst.PivotTo, inst, root.CFrame)
	end
end

local function teleportToNextCollectible()
	if isDestroyed then
		return false
	end

	local now = os.clock()
	if now - lastCollectTeleport < AUTO_COLLECT.TELEPORT_DELAY then
		return false
	end

	local root = getLocalRootPart()
	if not root then
		return false
	end

	local rootPos = root.Position
	local maxRangeSq = AUTO_COLLECT.MAX_RANGE > 0 and (AUTO_COLLECT.MAX_RANGE * AUTO_COLLECT.MAX_RANGE) or 0
	local nearestInst = nil
	local nearestPos = nil
	local nearestDistSq = math.huge

	for inst in pairs(cachedCollectibles) do
		if not inst or inst.Parent == nil then
			cachedCollectibles[inst] = nil
		else
			local pos = getInstancePosition(inst)
			if pos then
				local delta = pos - rootPos
				local distSq = delta:Dot(delta)
				if (maxRangeSq == 0 or distSq <= maxRangeSq) and distSq < nearestDistSq then
					nearestDistSq = distSq
					nearestInst = inst
					nearestPos = pos
				end
			end
		end
	end

	if nearestInst and nearestPos then
		if not farmAnchorCFrame then
			farmAnchorCFrame = root.CFrame
		end
		lastCollectTeleport = now
		local moved = safeTeleport(CFrame.new(nearestPos + AUTO_COLLECT.TELEPORT_OFFSET))
		if moved then
			pullCollectibleToRoot(nearestInst, root)
		end
		return moved
	end

	-- No collectibles left: return to farm anchor if drifted away
	if AUTO_COLLECT.RETURN_TO_FARM and farmAnchorCFrame then
		local drift = (rootPos - farmAnchorCFrame.Position).Magnitude
		if drift >= AUTO_COLLECT.RETURN_DISTANCE then
			lastCollectTeleport = now
			return safeTeleport(farmAnchorCFrame)
		end
	end

	return false
end

local function stopAutoCollect()
	autoCollectRunning = false
	if autoCollectThread then
		pcall(task.cancel, autoCollectThread)
		autoCollectThread = nil
	end
end

local function startAutoCollect()
	if isDestroyed then
		return
	end
	autoCollectRunning = true
	if autoCollectThread then
		return
	end

	autoCollectThread = task.spawn(function()
		initAutoCollectWatchers()

		local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
		if isDestroyed then
			autoCollectThread = nil
			return
		end

		local orbRemote = (net and AUTO_COLLECT.ORB_REMOTE_NAME) and net:FindFirstChild(AUTO_COLLECT.ORB_REMOTE_NAME) or nil
		local lootbagRemote = (net and AUTO_COLLECT.LOOTBAG_REMOTE_NAME) and net:FindFirstChild(AUTO_COLLECT.LOOTBAG_REMOTE_NAME) or nil

		while not isDestroyed and autoCollectRunning do
			task.wait(AUTO_COLLECT.INTERVAL)
			if isDestroyed or not autoCollectRunning then
				break
			end

			local root = getLocalRootPart()
			if root then
				local rootPos = root.Position
				local maxRangeSq = AUTO_COLLECT.MAX_RANGE > 0 and (AUTO_COLLECT.MAX_RANGE * AUTO_COLLECT.MAX_RANGE) or 0
				local processed = 0
				local orbIds = orbRemote and {} or nil

				for inst, kind in pairs(cachedCollectibles) do
					if not inst or inst.Parent == nil then
						cachedCollectibles[inst] = nil
					else
						local inRange = true
						if maxRangeSq > 0 then
							local pos = getInstancePosition(inst)
							if pos then
								local delta = pos - rootPos
								inRange = delta:Dot(delta) <= maxRangeSq
							end
						end

						if inRange then
							processed += 1
							if AUTO_COLLECT.PULL_TO_PLAYER then
								pullCollectibleToRoot(inst, root)
							end

							if orbRemote and kind == "Orbs" then
								local id = readInstanceId(inst)
								if id then
									table.insert(orbIds, tonumber(id) or id)
								end
							elseif lootbagRemote and kind == "Lootbags" then
								local id = readInstanceId(inst)
								if id then
									pcall(lootbagRemote.FireServer, lootbagRemote, id)
								end
							end

							if processed >= AUTO_COLLECT.MAX_PER_CYCLE then
								break
							end
						end
					end
				end

				if orbRemote and orbIds and #orbIds > 0 then
					pcall(orbRemote.FireServer, orbRemote, orbIds)
				end

				if AUTO_COLLECT.TELEPORT_TO_COLLECT then
					teleportToNextCollectible()
				end
			end
		end

		autoCollectThread = nil
	end)
end

local function setAutoCollect(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoCollect()
	else
		stopAutoCollect()
	end
	print("[AutoCollect]", autoCollectRunning and "ON" or "OFF")
end

-- Shared currency & cost checks (used by Auto-Egg, Auto-Zone, Auto-Enchant)
local currencyWatchersInit = false
local cachedCurrencies = {} -- Instance -> true

local CURRENCY_SUFFIXES = {
	k = 1e3,
	m = 1e6,
	b = 1e9,
	t = 1e12,
	qa = 1e15,
	qi = 1e18,
	sx = 1e21,
	sp = 1e24,
}

local function parseCurrencyNumber(raw)
	if type(raw) == "number" then
		if raw == raw and raw ~= math.huge then
			return raw
		end
		return nil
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
		local mult = suffix and CURRENCY_SUFFIXES[suffix:lower()] or nil
		if base and mult then
			return base * mult
		end
	end
	return nil
end

local function initCurrencyWatchers()
	if currencyWatchersInit then
		return
	end
	currencyWatchersInit = true

	for _, tag in ipairs(CURRENCY_CONFIG.TAGS) do
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			if inst and inst.Parent then
				cachedCurrencies[inst] = true
			end
		end
		trackAutoBreakConn(CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			if not isDestroyed and inst and inst.Parent then
				cachedCurrencies[inst] = true
			end
		end))
		trackAutoBreakConn(CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			cachedCurrencies[inst] = nil
		end))
	end
end

local function readCurrencyFromInstance(inst)
	if not inst or inst.Parent == nil then
		return nil
	end
	if inst:IsA("ValueBase") then
		return parseCurrencyNumber(inst.Value)
	end
	for _, attr in ipairs(CURRENCY_CONFIG.VALUE_ATTRS) do
		local v = parseCurrencyNumber(inst:GetAttribute(attr))
		if v then
			return v
		end
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		local v = parseCurrencyNumber(inst.Text)
		if v then
			return v
		end
	end
	for _, child in ipairs(inst:GetChildren()) do
		if child:IsA("ValueBase") then
			local v = parseCurrencyNumber(child.Value)
			if v then
				return v
			end
		elseif child:IsA("TextLabel") then
			local v = parseCurrencyNumber(child.Text)
			if v then
				return v
			end
		end
	end
	return nil
end

local function getPlayerMoney()
	initCurrencyWatchers()

	-- 1. Check CollectionService "Currency" tagged instances first
	local bestTagged = nil
	for inst in pairs(cachedCurrencies) do
		if not inst or inst.Parent == nil then
			cachedCurrencies[inst] = nil
		else
			local lowerName = inst.Name:lower()
			local isDiamonds = lowerName:find("diamond", 1, true) or lowerName:find("gem", 1, true)
			if not isDiamonds then
				local v = readCurrencyFromInstance(inst)
				if v and (bestTagged == nil or v > bestTagged) then
					bestTagged = v
				end
			end
		end
	end
	if bestTagged ~= nil then
		return bestTagged
	end

	-- 2. Fallback to leaderstats / LocalPlayer attributes & ValueBase children
	local lp = Players.LocalPlayer
	if not lp then
		return nil
	end

	local leaderstats = lp:FindFirstChild("leaderstats")
	if leaderstats then
		for _, name in ipairs(CURRENCY_CONFIG.NAMES) do
			local stat = leaderstats:FindFirstChild(name)
			if stat and stat:IsA("ValueBase") then
				local v = parseCurrencyNumber(stat.Value)
				if v then
					return v
				end
			end
		end
	end

	for _, name in ipairs(CURRENCY_CONFIG.NAMES) do
		local attrVal = parseCurrencyNumber(lp:GetAttribute(name))
		if attrVal then
			return attrVal
		end
		local child = lp:FindFirstChild(name)
		if child and child:IsA("ValueBase") then
			local v = parseCurrencyNumber(child.Value)
			if v then
				return v
			end
		end
	end

	return nil
end

local function readInstanceCost(inst, costAttrs)
	if not inst then
		return nil
	end
	for _, attr in ipairs(costAttrs) do
		local v = tonumber(inst:GetAttribute(attr))
		if v then
			return v
		end
	end
	for _, child in ipairs(inst:GetChildren()) do
		if child:IsA("ValueBase") then
			local n = child.Name:lower()
			if n:find("cost", 1, true) or n:find("price", 1, true) then
				local v = tonumber(child.Value)
				if v then
					return v
				end
			end
		end
	end
	return nil
end

local function hasEnoughMoney(requiredCost, minReserve)
	local money = getPlayerMoney()
	local needed = tonumber(requiredCost) or 0
	local reserve = tonumber(minReserve) or 0
	local threshold = math.max(needed, reserve)
	if threshold <= 0 or money == nil then
		return true, money
	end
	return money >= threshold, money
end

-- Auto Open Egg (CollectionService "Eggs" tag + ReplicatedStorage.Network.Eggs_RequestPurchase)
local autoEggRunning = false
local autoEggThread = nil
local autoEggWatchersInit = false
local cachedEggs = {} -- Instance -> eggName

local function eggLog(...)
	if AUTO_EGG.DEBUG then
		print("[AutoEgg]", ...)
	end
end

local function readEggName(inst)
	for _, attr in ipairs(AUTO_EGG.EGG_NAME_ATTRS) do
		local v = inst:GetAttribute(attr)
		if v ~= nil and tostring(v) ~= "" then
			return tostring(v)
		end
	end
	if inst.Name and inst.Name ~= "" then
		return inst.Name
	end
	return nil
end

local function registerEgg(inst)
	if inst and inst.Parent then
		local name = readEggName(inst)
		if name then
			cachedEggs[inst] = name
		end
	end
end

local function initAutoEggWatchers()
	if autoEggWatchersInit then
		return
	end
	autoEggWatchersInit = true

	for _, tag in ipairs(AUTO_EGG.EGG_TAGS) do
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			registerEgg(inst)
		end
		trackAutoBreakConn(CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			if not isDestroyed then
				registerEgg(inst)
			end
		end))
		trackAutoBreakConn(CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			cachedEggs[inst] = nil
		end))
	end

	local things = workspace:FindFirstChild("__THINGS")
	local eggsFolder = (things and things:FindFirstChild("Eggs")) or workspace:FindFirstChild("Eggs")
	if eggsFolder then
		for _, child in ipairs(eggsFolder:GetChildren()) do
			registerEgg(child)
		end
		trackAutoBreakConn(eggsFolder.ChildAdded:Connect(function(child)
			if not isDestroyed then
				registerEgg(child)
			end
		end))
		trackAutoBreakConn(eggsFolder.ChildRemoved:Connect(function(child)
			cachedEggs[child] = nil
		end))
	end
end

local function findEggInstance(targetName)
	initAutoEggWatchers()

	local rootPos = getLocalRootPosition()
	local bestInst = nil
	local bestName = nil
	local bestDistSq = math.huge
	local wantName = (targetName and targetName ~= "") and targetName:lower() or nil

	for inst, eggName in pairs(cachedEggs) do
		if not inst or inst.Parent == nil then
			cachedEggs[inst] = nil
		else
			local matches = (not wantName) or (eggName:lower() == wantName) or (inst.Name:lower() == wantName)
			if matches then
				local pos = getInstancePosition(inst)
				if rootPos and pos then
					local delta = pos - rootPos
					local distSq = delta:Dot(delta)
					if distSq < bestDistSq then
						bestDistSq = distSq
						bestInst = inst
						bestName = eggName
					end
				elseif not bestInst then
					bestInst = inst
					bestName = eggName
				end
			end
		end
	end

	return bestInst, bestName
end

local function teleportToEgg(targetName)
	if isDestroyed then
		return false
	end
	local eggInst = findEggInstance(targetName or AUTO_EGG.EGG_NAME)
	if not eggInst then
		return false
	end
	local pos = getInstancePosition(eggInst)
	if not pos then
		return false
	end
	local root = getLocalRootPart()
	if root and not farmAnchorCFrame then
		farmAnchorCFrame = root.CFrame
	end
	return safeTeleport(CFrame.new(pos + AUTO_EGG.EGG_TELEPORT_OFFSET))
end

local function getTaggedEggNames()
	initAutoEggWatchers()

	local seen = {}
	local list = {}
	for inst, eggName in pairs(cachedEggs) do
		if not inst or inst.Parent == nil then
			cachedEggs[inst] = nil
		elseif eggName and eggName ~= "" and not seen[eggName] then
			seen[eggName] = true
			table.insert(list, eggName)
		end
	end
	table.sort(list)
	return list
end

local function resolveAffordableEggCount(eggInst, requestedCount)
	local qty = math.max(1, math.floor(tonumber(requestedCount or AUTO_EGG.OPEN_COUNT) or 1))
	local unitCost = readInstanceCost(eggInst, AUTO_EGG.EGG_COST_ATTRS)
	local totalCost = unitCost and (unitCost * qty) or nil
	local canAfford, money = hasEnoughMoney(totalCost, AUTO_EGG.MIN_MONEY)

	if not canAfford and AUTO_EGG.FALLBACK_LOWER_COUNT and unitCost and unitCost > 0 and money then
		local affordable = math.floor(money / unitCost)
		if affordable >= 1 and (AUTO_EGG.MIN_MONEY <= 0 or money >= AUTO_EGG.MIN_MONEY) then
			qty = math.min(qty, affordable)
			totalCost = unitCost * qty
			canAfford = true
		end
	end

	return canAfford, qty, totalCost, money
end

local function openEggOnce(eggName, count)
	if isDestroyed then
		return false, "destroyed"
	end

	local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
	if not net then
		return false, "Network missing"
	end

	local eggRemote = net:FindFirstChild("Eggs_RequestPurchase") or net:WaitForChild("Eggs_RequestPurchase", 10)
	if not eggRemote then
		return false, "Eggs_RequestPurchase missing"
	end

	local targetName = eggName or AUTO_EGG.EGG_NAME
	local eggInst, resolvedName = findEggInstance(targetName)
	if not targetName or targetName == "" then
		targetName = resolvedName
	end
	if not targetName or targetName == "" then
		return false, "no egg found"
	end

	local canAfford, qty, totalCost, money = resolveAffordableEggCount(eggInst, count)
	if not canAfford then
		return false, "not enough money"
	end

	if AUTO_EGG.TELEPORT_TO_EGG and eggInst then
		local eggPos = getInstancePosition(eggInst)
		local rootPos = getLocalRootPosition()
		if eggPos and rootPos and (eggPos - rootPos).Magnitude > AUTO_EGG.MAX_OPEN_DISTANCE then
			safeTeleport(CFrame.new(eggPos + AUTO_EGG.EGG_TELEPORT_OFFSET))
		end
	end

	local args = { targetName, qty }
	local ok, res = pcall(eggRemote.InvokeServer, eggRemote, unpack(args))
	if AUTO_EGG.DEBUG then
		eggLog("open", targetName, "x" .. tostring(qty), "| money:", money, "| cost:", totalCost, "| ok:", ok, "| res:", res)
	end
	return ok, res
end

local function openMultiEgg(eggOrList, count)
	if isDestroyed then
		return false, {}
	end

	local targets = {}
	if type(eggOrList) == "table" then
		for _, name in ipairs(eggOrList) do
			if name and tostring(name) ~= "" then
				table.insert(targets, tostring(name))
			end
		end
	elseif type(eggOrList) == "string" and eggOrList ~= "" then
		table.insert(targets, eggOrList)
	elseif #AUTO_EGG.EGG_LIST > 0 then
		for _, name in ipairs(AUTO_EGG.EGG_LIST) do
			if name and tostring(name) ~= "" then
				table.insert(targets, tostring(name))
			end
		end
	elseif AUTO_EGG.OPEN_ALL_TAGGED then
		targets = getTaggedEggNames()
	else
		local targetName = AUTO_EGG.EGG_NAME
		if not targetName or targetName == "" then
			local _, nearestName = findEggInstance(nil)
			targetName = nearestName
		end
		if targetName and targetName ~= "" then
			table.insert(targets, targetName)
		end
	end

	local results = {}
	local anyOk = false
	for idx, eggName in ipairs(targets) do
		if isDestroyed then
			break
		end
		local ok, res = openEggOnce(eggName, count or AUTO_EGG.OPEN_COUNT)
		results[eggName] = { ok = ok, result = res }
		if ok then
			anyOk = true
		end
		if idx < #targets and AUTO_EGG.MULTI_EGG_DELAY > 0 then
			task.wait(AUTO_EGG.MULTI_EGG_DELAY)
		end
	end

	return anyOk, results
end

local function stopAutoEgg()
	autoEggRunning = false
	if autoEggThread then
		pcall(task.cancel, autoEggThread)
		autoEggThread = nil
	end
end

local function startAutoEgg()
	if isDestroyed then
		return
	end
	autoEggRunning = true
	if autoEggThread then
		return
	end

	autoEggThread = task.spawn(function()
		initAutoEggWatchers()

		local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
		if isDestroyed then
			autoEggThread = nil
			return
		end
		if not net then
			warn("[AutoEgg] ReplicatedStorage.Network not found — auto-egg disabled.")
			autoEggRunning = false
			autoEggThread = nil
			return
		end

		local eggRemote = net:FindFirstChild("Eggs_RequestPurchase") or net:WaitForChild("Eggs_RequestPurchase", 10)
		if isDestroyed then
			autoEggThread = nil
			return
		end
		if not eggRemote then
			warn("[AutoEgg] Eggs_RequestPurchase remote missing — auto-egg disabled.")
			autoEggRunning = false
			autoEggThread = nil
			return
		end

		print("[AutoEgg] loaded | egg:", tostring(AUTO_EGG.EGG_NAME), "| count:", tostring(AUTO_EGG.OPEN_COUNT), "| toggle:", AUTO_EGG.TOGGLE_KEY.Name, "| state:", autoEggRunning and "ON" or "OFF")

		while not isDestroyed and autoEggRunning do
			openMultiEgg(nil, AUTO_EGG.OPEN_COUNT)
			task.wait(AUTO_EGG.INTERVAL)
		end

		autoEggThread = nil
	end)
end

local function setAutoEgg(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoEgg()
	else
		stopAutoEgg()
	end
	print("[AutoEgg]", autoEggRunning and "ON" or "OFF")
end

local function setEggTarget(eggName, count)
	if eggName ~= nil then
		AUTO_EGG.EGG_NAME = eggName
	end
	if count ~= nil then
		AUTO_EGG.OPEN_COUNT = math.max(1, math.floor(tonumber(count) or AUTO_EGG.OPEN_COUNT))
	end
end

local function setEggList(eggList, count)
	if type(eggList) == "table" then
		AUTO_EGG.EGG_LIST = eggList
	end
	if count ~= nil then
		AUTO_EGG.OPEN_COUNT = math.max(1, math.floor(tonumber(count) or AUTO_EGG.OPEN_COUNT))
	end
end

-- Auto Open World / Zone (CollectionService "Zone" tag + ReplicatedStorage.Network.Zones_RequestPurchase)
local autoZoneRunning = false
local autoZoneThread = nil
local autoZoneWatchersInit = false
local cachedZones = {} -- Instance -> zoneName
local purchasedZones = {} -- zoneName -> true

local function zoneLog(...)
	if AUTO_ZONE.DEBUG then
		print("[AutoZone]", ...)
	end
end

local function readZoneName(inst)
	for _, attr in ipairs(AUTO_ZONE.ZONE_NAME_ATTRS) do
		local v = inst:GetAttribute(attr)
		if v ~= nil and tostring(v) ~= "" then
			return tostring(v)
		end
	end
	if inst.Name and inst.Name ~= "" then
		return inst.Name
	end
	return nil
end

local function readZoneOrder(inst)
	for _, attr in ipairs(AUTO_ZONE.ZONE_ORDER_ATTRS) do
		local v = tonumber(inst:GetAttribute(attr))
		if v then
			return v
		end
	end
	local leadingNum = tonumber(tostring(inst.Name):match("^(%d+)"))
	return leadingNum or math.huge
end

local function readZoneCost(inst)
	return readInstanceCost(inst, AUTO_ZONE.COST_ATTRS)
end

local function isZoneUnlocked(inst, zoneName)
	if zoneName and purchasedZones[zoneName] then
		return true
	end
	if inst then
		for _, attr in ipairs(AUTO_ZONE.UNLOCKED_ATTRS) do
			if inst:GetAttribute(attr) == true then
				return true
			end
		end
	end
	return false
end

local function registerZone(inst)
	if inst and inst.Parent then
		local name = readZoneName(inst)
		if name then
			cachedZones[inst] = name
		end
	end
end

local function initAutoZoneWatchers()
	if autoZoneWatchersInit then
		return
	end
	autoZoneWatchersInit = true

	for _, tag in ipairs(AUTO_ZONE.ZONE_TAGS) do
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			registerZone(inst)
		end
		trackAutoBreakConn(CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			if not isDestroyed then
				registerZone(inst)
			end
		end))
		trackAutoBreakConn(CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			cachedZones[inst] = nil
		end))
	end

	local things = workspace:FindFirstChild("__THINGS")
	local zonesFolder = (things and things:FindFirstChild("Zones")) or workspace:FindFirstChild("Zones")
	if zonesFolder then
		for _, child in ipairs(zonesFolder:GetChildren()) do
			registerZone(child)
		end
		trackAutoBreakConn(zonesFolder.ChildAdded:Connect(function(child)
			if not isDestroyed then
				registerZone(child)
			end
		end))
		trackAutoBreakConn(zonesFolder.ChildRemoved:Connect(function(child)
			cachedZones[child] = nil
		end))
	end
end

local function findZoneInstanceByName(zoneName)
	local want = zoneName:lower()
	for inst, name in pairs(cachedZones) do
		if not inst or inst.Parent == nil then
			cachedZones[inst] = nil
		elseif name:lower() == want or inst.Name:lower() == want then
			return inst
		end
	end
	return nil
end

local function getLockedZoneCandidates()
	initAutoZoneWatchers()

	local list = {}
	if #AUTO_ZONE.ZONE_LIST > 0 then
		for i, name in ipairs(AUTO_ZONE.ZONE_LIST) do
			local zName = tostring(name)
			local inst = findZoneInstanceByName(zName)
			if not (AUTO_ZONE.SKIP_UNLOCKED and isZoneUnlocked(inst, zName)) then
				table.insert(list, {
					name = zName,
					inst = inst,
					order = i,
					cost = readZoneCost(inst),
				})
			end
		end
		return list
	end

	local seen = {}
	for inst, name in pairs(cachedZones) do
		if not inst or inst.Parent == nil then
			cachedZones[inst] = nil
		elseif not seen[name] and not (AUTO_ZONE.SKIP_UNLOCKED and isZoneUnlocked(inst, name)) then
			seen[name] = true
			table.insert(list, {
				name = name,
				inst = inst,
				order = readZoneOrder(inst),
				cost = readZoneCost(inst),
			})
		end
	end

	table.sort(list, function(a, b)
		if a.order ~= b.order then
			return a.order < b.order
		end
		local ca = a.cost or math.huge
		local cb = b.cost or math.huge
		if ca ~= cb then
			return ca < cb
		end
		return a.name < b.name
	end)

	return list
end

local function buyZoneOnce(zoneName)
	if isDestroyed or not zoneName or zoneName == "" then
		return false, "invalid zone"
	end

	local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
	if not net then
		return false, "Network missing"
	end

	local zoneRemote = net:FindFirstChild("Zones_RequestPurchase") or net:WaitForChild("Zones_RequestPurchase", 10)
	if not zoneRemote then
		return false, "Zones_RequestPurchase missing"
	end

	local args = { zoneName }
	local ok, res = pcall(zoneRemote.InvokeServer, zoneRemote, unpack(args))
	if ok and res == true then
		purchasedZones[zoneName] = true
	end
	return ok, res
end

local function stopAutoZone()
	autoZoneRunning = false
	if autoZoneThread then
		pcall(task.cancel, autoZoneThread)
		autoZoneThread = nil
	end
end

local function startAutoZone()
	if isDestroyed then
		return
	end
	autoZoneRunning = true
	if autoZoneThread then
		return
	end

	autoZoneThread = task.spawn(function()
		initAutoZoneWatchers()

		local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
		if isDestroyed then
			autoZoneThread = nil
			return
		end
		if not net then
			warn("[AutoZone] ReplicatedStorage.Network not found — auto-zone disabled.")
			autoZoneRunning = false
			autoZoneThread = nil
			return
		end

		local zoneRemote = net:FindFirstChild("Zones_RequestPurchase") or net:WaitForChild("Zones_RequestPurchase", 10)
		if isDestroyed then
			autoZoneThread = nil
			return
		end
		if not zoneRemote then
			warn("[AutoZone] Zones_RequestPurchase remote missing — auto-zone disabled.")
			autoZoneRunning = false
			autoZoneThread = nil
			return
		end

		local invokeZonePurchase = zoneRemote.InvokeServer
		print("[AutoZone] loaded | toggle:", AUTO_ZONE.TOGGLE_KEY.Name, "| state:", autoZoneRunning and "ON" or "OFF")

		while not isDestroyed and autoZoneRunning do
			local candidates = getLockedZoneCandidates()
			local money = getPlayerMoney()

			for _, entry in ipairs(candidates) do
				if isDestroyed or not autoZoneRunning then
					break
				end

				local canAfford = true
				if money ~= nil and entry.cost ~= nil then
					canAfford = money >= entry.cost
				end

				if canAfford then
					local ok, res = pcall(invokeZonePurchase, zoneRemote, entry.name)
					if AUTO_ZONE.DEBUG then
						zoneLog("purchase", entry.name, "| money:", money, "| cost:", entry.cost, "| ok:", ok, "| res:", res)
					end
					if ok and res == true then
						purchasedZones[entry.name] = true
						print("[AutoZone] unlocked:", entry.name)
						if AUTO_ZONE.TELEPORT_ON_UNLOCK and entry.inst then
							local pos = getInstancePosition(entry.inst)
							if pos then
								local cf = CFrame.new(pos + AUTO_ZONE.ZONE_TELEPORT_OFFSET)
								farmAnchorCFrame = cf
								safeTeleport(cf)
							end
						end
					else
						-- Stop trying further zones this cycle once the next locked zone cannot be purchased yet
						break
					end
				else
					break
				end
			end

			task.wait(AUTO_ZONE.INTERVAL)
		end

		autoZoneThread = nil
	end)
end

local function setAutoZone(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoZone()
	else
		stopAutoZone()
	end
	print("[AutoZone]", autoZoneRunning and "ON" or "OFF")
end

-- Auto Equip / Unequip Hoverboard ("Hoverboards" tag + travel speed)
local autoHoverboardRunning = false
local autoHoverboardThread = nil
local autoHoverboardWatchersInit = false
local hoverboardEquipped = false
local lastHoverboardAction = 0
local cachedHoverboards = {} -- Instance -> boardName

local function hbLog(...)
	if AUTO_HOVERBOARD.DEBUG then
		print("[AutoHoverboard]", ...)
	end
end

local function readHoverboardName(inst)
	for _, attr in ipairs(AUTO_HOVERBOARD.HOVERBOARD_NAME_ATTRS) do
		local v = inst:GetAttribute(attr)
		if v ~= nil and tostring(v) ~= "" then
			return tostring(v)
		end
	end
	if inst.Name and inst.Name ~= "" then
		return inst.Name
	end
	return nil
end

local function registerHoverboard(inst)
	if inst and inst.Parent then
		local name = readHoverboardName(inst)
		if name then
			cachedHoverboards[inst] = name
		end
	end
end

local function initAutoHoverboardWatchers()
	if autoHoverboardWatchersInit then
		return
	end
	autoHoverboardWatchersInit = true

	for _, tag in ipairs(AUTO_HOVERBOARD.HOVERBOARD_TAGS) do
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			registerHoverboard(inst)
		end
		trackAutoBreakConn(CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			if not isDestroyed then
				registerHoverboard(inst)
			end
		end))
		trackAutoBreakConn(CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			cachedHoverboards[inst] = nil
		end))
	end
end

local function isHoverboardActiveForPlayer()
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	for inst in pairs(cachedHoverboards) do
		if not inst or inst.Parent == nil then
			cachedHoverboards[inst] = nil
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
	return hoverboardEquipped
end

local function getFirstTaggedHoverboardName()
	for inst, name in pairs(cachedHoverboards) do
		if not inst or inst.Parent == nil then
			cachedHoverboards[inst] = nil
		elseif name and name ~= "" then
			return name
		end
	end
	return nil
end

local function callRemoteSafe(remote, args)
	if not remote then
		return false, "remote missing"
	end
	if remote:IsA("RemoteEvent") then
		if args and #args > 0 then
			return pcall(remote.FireServer, remote, unpack(args))
		end
		return pcall(remote.FireServer, remote)
	elseif remote:IsA("RemoteFunction") then
		if args and #args > 0 then
			return pcall(remote.InvokeServer, remote, unpack(args))
		end
		return pcall(remote.InvokeServer, remote)
	end
	return false, "unsupported remote class"
end

local function equipHoverboard(boardName)
	if isDestroyed then
		return false
	end
	initAutoHoverboardWatchers()

	local now = os.clock()
	if now - lastHoverboardAction < AUTO_HOVERBOARD.COOLDOWN then
		return false
	end

	local net = ReplicatedStorage:FindFirstChild("Network")
	local equipRemote = (net and AUTO_HOVERBOARD.EQUIP_REMOTE_NAME) and net:FindFirstChild(AUTO_HOVERBOARD.EQUIP_REMOTE_NAME) or nil
	if not equipRemote then
		return false
	end

	local args = AUTO_HOVERBOARD.EQUIP_ARGS
	if boardName and boardName ~= "" then
		args = { boardName }
	elseif not args or #args == 0 then
		local discovered = getFirstTaggedHoverboardName()
		if discovered then
			args = { discovered }
		end
	end

	lastHoverboardAction = now
	local ok = callRemoteSafe(equipRemote, args)
	if ok then
		hoverboardEquipped = true
		hbLog("equipped", args and args[1] or "(default)")
	end
	return ok
end

local function unequipHoverboard()
	if isDestroyed then
		return false
	end
	local now = os.clock()
	if now - lastHoverboardAction < AUTO_HOVERBOARD.COOLDOWN then
		return false
	end

	local net = ReplicatedStorage:FindFirstChild("Network")
	local unequipRemote = (net and AUTO_HOVERBOARD.UNEQUIP_REMOTE_NAME) and net:FindFirstChild(AUTO_HOVERBOARD.UNEQUIP_REMOTE_NAME) or nil
	if not unequipRemote then
		return false
	end

	lastHoverboardAction = now
	local ok = callRemoteSafe(unequipRemote, nil)
	if ok then
		hoverboardEquipped = false
		hbLog("unequipped")
	end
	return ok
end

local function stopAutoHoverboard()
	autoHoverboardRunning = false
	if autoHoverboardThread then
		pcall(task.cancel, autoHoverboardThread)
		autoHoverboardThread = nil
	end
end

local function startAutoHoverboard()
	if isDestroyed then
		return
	end
	autoHoverboardRunning = true
	if autoHoverboardThread then
		return
	end

	autoHoverboardThread = task.spawn(function()
		initAutoHoverboardWatchers()

		local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
		if isDestroyed then
			autoHoverboardThread = nil
			return
		end
		if not net then
			warn("[AutoHoverboard] ReplicatedStorage.Network not found — auto-hoverboard disabled.")
			autoHoverboardRunning = false
			autoHoverboardThread = nil
			return
		end

		local unequipRemote = net:FindFirstChild(AUTO_HOVERBOARD.UNEQUIP_REMOTE_NAME) or net:WaitForChild(AUTO_HOVERBOARD.UNEQUIP_REMOTE_NAME, 10)
		local equipRemote = AUTO_HOVERBOARD.EQUIP_REMOTE_NAME and net:FindFirstChild(AUTO_HOVERBOARD.EQUIP_REMOTE_NAME) or nil
		if isDestroyed then
			autoHoverboardThread = nil
			return
		end
		if not unequipRemote and not equipRemote then
			warn("[AutoHoverboard] hoverboard remotes not found — auto-hoverboard disabled.")
			autoHoverboardRunning = false
			autoHoverboardThread = nil
			return
		end

		print("[AutoHoverboard] loaded | toggle:", AUTO_HOVERBOARD.TOGGLE_KEY.Name, "| state:", autoHoverboardRunning and "ON" or "OFF")

		local idleSince = nil

		while not isDestroyed and autoHoverboardRunning do
			task.wait(AUTO_HOVERBOARD.CHECK_INTERVAL)
			if isDestroyed or not autoHoverboardRunning then
				break
			end

			local lp = Players.LocalPlayer
			local char = lp and lp.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")

			if hum and root and root:IsA("BasePart") then
				local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
				local moving = hum.MoveDirection.Magnitude > 0.1 or speed > 4
				local equippedNow = isHoverboardActiveForPlayer()

				if moving then
					idleSince = nil
					if AUTO_HOVERBOARD.EQUIP_ON_MOVE and not equippedNow then
						equipHoverboard()
					end
				else
					local now = os.clock()
					if not idleSince then
						idleSince = now
					elseif AUTO_HOVERBOARD.UNEQUIP_WHEN_IDLE and equippedNow and (now - idleSince) >= AUTO_HOVERBOARD.IDLE_UNEQUIP_DELAY then
						unequipHoverboard()
					end
				end
			end
		end

		autoHoverboardThread = nil
	end)
end

local function setAutoHoverboard(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoHoverboard()
	else
		stopAutoHoverboard()
	end
	print("[AutoHoverboard]", autoHoverboardRunning and "ON" or "OFF")
end

-- Auto Join, Open Chest & Complete Obby (CollectionService "InstanceChests" + InstanceChests_Claim)
local autoObbyRunning = false
local autoObbyThread = nil
local autoObbyWatchersInit = false
local cachedInstanceChests = {} -- Instance -> { chestId = string, instanceName = string }
local claimedInstanceChests = {} -- "instanceName::chestId" -> timestamp

local function obbyLog(...)
	if AUTO_OBBY.DEBUG then
		print("[AutoObby]", ...)
	end
end

local function readChestMeta(inst)
	local chestId = nil
	for _, attr in ipairs(AUTO_OBBY.CHEST_ID_ATTRS) do
		local v = inst:GetAttribute(attr)
		if v ~= nil and tostring(v) ~= "" then
			chestId = tostring(v)
			break
		end
	end
	if not chestId and inst.Name and inst.Name ~= "" then
		chestId = inst.Name
	end

	local instanceName = nil
	for _, attr in ipairs(AUTO_OBBY.INSTANCE_ATTRS) do
		local v = inst:GetAttribute(attr)
		if v ~= nil and tostring(v) ~= "" then
			instanceName = tostring(v)
			break
		end
	end
	if not instanceName then
		local cur = inst.Parent
		while cur and cur ~= workspace do
			local lower = cur.Name:lower()
			if lower:find("obby", 1, true) then
				instanceName = cur.Name
				break
			end
			cur = cur.Parent
		end
	end

	return chestId, instanceName or AUTO_OBBY.DEFAULT_INSTANCE_NAME
end

local function registerInstanceChest(inst)
	if inst and inst.Parent then
		local chestId, instanceName = readChestMeta(inst)
		if chestId then
			cachedInstanceChests[inst] = {
				chestId = chestId,
				instanceName = instanceName,
			}
		end
	end
end

local function initAutoObbyWatchers()
	if autoObbyWatchersInit then
		return
	end
	autoObbyWatchersInit = true

	for _, tag in ipairs(AUTO_OBBY.CHEST_TAGS) do
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			registerInstanceChest(inst)
		end
		trackAutoBreakConn(CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			if not isDestroyed then
				registerInstanceChest(inst)
			end
		end))
		trackAutoBreakConn(CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			cachedInstanceChests[inst] = nil
		end))
	end
end

local function findObbyContainer(instanceName)
	local target = (instanceName or AUTO_OBBY.DEFAULT_INSTANCE_NAME):lower()
	local things = workspace:FindFirstChild("__THINGS")
	local searchRoots = {
		things and things:FindFirstChild("Instances") or nil,
		things and things:FindFirstChild("__INSTANCE_CONTAINER") or nil,
		workspace:FindFirstChild("__INSTANCE_CONTAINER"),
		workspace:FindFirstChild("Instances"),
		workspace,
	}

	for _, root in ipairs(searchRoots) do
		if root then
			for _, child in ipairs(root:GetChildren()) do
				if child.Name:lower() == target then
					return child
				end
			end
		end
	end
	return nil
end

local function touchPartForPlayer(part)
	local root = getLocalRootPart()
	if not root or not part or not part:IsA("BasePart") then
		return false
	end
	local moved = safeTeleport(part.CFrame + AUTO_OBBY.CHEST_TELEPORT_OFFSET)
	if hasFireTouch then
		pcall(firetouchinterest, root, part, false)
		pcall(firetouchinterest, root, part, true)
	end
	return moved
end

local function joinObby(instanceName)
	if isDestroyed then
		return false
	end
	local name = instanceName or AUTO_OBBY.DEFAULT_INSTANCE_NAME

	-- Optional verified join remote if configured
	if AUTO_OBBY.JOIN_REMOTE_NAME then
		local net = ReplicatedStorage:FindFirstChild("Network")
		local joinRemote = net and net:FindFirstChild(AUTO_OBBY.JOIN_REMOTE_NAME) or nil
		if joinRemote then
			local ok = callRemoteSafe(joinRemote, { name })
			if ok then
				obbyLog("joined via remote:", name)
				return true
			end
		end
	end

	-- Physical portal / entrance fallback
	local container = findObbyContainer(name)
	if container then
		local enterPart = container:FindFirstChild("Enter", true)
			or container:FindFirstChild("Entrance", true)
			or container:FindFirstChild("Portal", true)
			or container:FindFirstChild("Teleport", true)
		if enterPart and enterPart:IsA("BasePart") then
			obbyLog("joining via portal:", enterPart:GetFullName())
			return touchPartForPlayer(enterPart)
		end
		local pos = getInstancePosition(container)
		if pos then
			return safeTeleport(CFrame.new(pos + AUTO_OBBY.CHEST_TELEPORT_OFFSET))
		end
	end

	return false
end

local function claimInstanceChest(chestId, instanceName, chestInst)
	if isDestroyed or not chestId or chestId == "" then
		return false, "invalid chestId"
	end

	local instName = instanceName or AUTO_OBBY.DEFAULT_INSTANCE_NAME
	local key = instName .. "::" .. chestId
	local now = os.clock()
	local lastClaim = claimedInstanceChests[key]
	if lastClaim then
		if AUTO_OBBY.RECLAIM_COOLDOWN <= 0 or (now - lastClaim) < AUTO_OBBY.RECLAIM_COOLDOWN then
			return false, "cooldown"
		end
	end

	if AUTO_OBBY.TELEPORT_TO_CHEST and chestInst and chestInst.Parent then
		local pos = getInstancePosition(chestInst)
		if pos then
			safeTeleport(CFrame.new(pos + AUTO_OBBY.CHEST_TELEPORT_OFFSET))
			task.wait(0.15)
		end
	end

	local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
	if not net then
		return false, "Network missing"
	end

	local claimRemote = net:FindFirstChild(AUTO_OBBY.CLAIM_REMOTE_NAME) or net:WaitForChild(AUTO_OBBY.CLAIM_REMOTE_NAME, 10)
	if not claimRemote then
		return false, "InstanceChests_Claim missing"
	end

	local args = { chestId, instName }
	local ok, res = pcall(claimRemote.InvokeServer, claimRemote, unpack(args))
	if ok then
		claimedInstanceChests[key] = os.clock()
		obbyLog("claimed", chestId, "in", instName, "| res:", res)
	end
	return ok, res
end

local function completeObby(instanceName)
	if isDestroyed then
		return false
	end

	initAutoObbyWatchers()

	local targetInstance = instanceName or AUTO_OBBY.DEFAULT_INSTANCE_NAME
	local root = getLocalRootPart()
	if root and not farmAnchorCFrame then
		farmAnchorCFrame = root.CFrame
	end

	if AUTO_OBBY.AUTO_JOIN then
		joinObby(targetInstance)
		task.wait(AUTO_OBBY.STAGE_DELAY)
	end

	-- Step through checkpoints / goal parts if present in the obby container
	local container = findObbyContainer(targetInstance)
	if container then
		local checkpoints = {}
		local goalPart = nil
		for _, desc in ipairs(container:GetDescendants()) do
			if desc:IsA("BasePart") then
				local lower = desc.Name:lower()
				if lower:find("goal", 1, true) or lower:find("finish", 1, true) or lower:find("end", 1, true) then
					goalPart = desc
				elseif lower:find("checkpoint", 1, true) or lower:find("stage", 1, true) then
					local num = tonumber(desc.Name:match("%d+")) or math.huge
					table.insert(checkpoints, { part = desc, order = num })
				end
			end
		end

		table.sort(checkpoints, function(a, b)
			return a.order < b.order
		end)

		for _, cp in ipairs(checkpoints) do
			if isDestroyed then
				return false
			end
			touchPartForPlayer(cp.part)
			task.wait(AUTO_OBBY.STAGE_DELAY)
		end

		if goalPart and not isDestroyed then
			touchPartForPlayer(goalPart)
			task.wait(AUTO_OBBY.STAGE_DELAY)
		end
	end

	-- Claim all tagged InstanceChests matching this obby (or any active InstanceChest)
	local claimedAny = false
	for inst, meta in pairs(cachedInstanceChests) do
		if isDestroyed then
			return false
		end
		if not inst or inst.Parent == nil then
			cachedInstanceChests[inst] = nil
		elseif meta.instanceName:lower() == targetInstance:lower() then
			local ok = claimInstanceChest(meta.chestId, meta.instanceName, inst)
			if ok then
				claimedAny = true
			end
			task.wait(0.2)
		end
	end

	if AUTO_OBBY.RETURN_TO_FARM and farmAnchorCFrame and not isDestroyed then
		safeTeleport(farmAnchorCFrame)
	end

	return claimedAny
end

local function stopAutoObby()
	autoObbyRunning = false
	if autoObbyThread then
		pcall(task.cancel, autoObbyThread)
		autoObbyThread = nil
	end
end

local function startAutoObby()
	if isDestroyed then
		return
	end
	autoObbyRunning = true
	if autoObbyThread then
		return
	end

	autoObbyThread = task.spawn(function()
		initAutoObbyWatchers()
		print("[AutoObby] loaded | instance:", AUTO_OBBY.DEFAULT_INSTANCE_NAME, "| toggle:", AUTO_OBBY.TOGGLE_KEY.Name, "| state:", autoObbyRunning and "ON" or "OFF")

		while not isDestroyed and autoObbyRunning do
			completeObby(AUTO_OBBY.DEFAULT_INSTANCE_NAME)
			task.wait(AUTO_OBBY.INTERVAL)
		end

		autoObbyThread = nil
	end)
end

local function setAutoObby(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoObby()
	else
		stopAutoObby()
	end
	print("[AutoObby]", autoObbyRunning and "ON" or "OFF")
end

-- Auto Buy Enchant (Vending: Request First Funds + VendingMachines_Purchase when enough money)
local autoEnchantRunning = false
local autoEnchantThread = nil

local function enchantLog(...)
	if AUTO_ENCHANT.DEBUG then
		print("[AutoEnchant]", ...)
	end
end

local function findVendingMachineInstance(machineName)
	local target = (machineName or ""):lower()
	local things = workspace:FindFirstChild("__THINGS")
	local searchRoots = {
		things and things:FindFirstChild("VendingMachines") or nil,
		workspace:FindFirstChild("VendingMachines"),
		things,
		workspace,
	}
	for _, root in ipairs(searchRoots) do
		if root then
			for _, child in ipairs(root:GetChildren()) do
				if child.Name:lower() == target then
					return child
				end
			end
		end
	end
	return nil
end

local function buyEnchantOnce(machineName, amount)
	if isDestroyed then
		return false, "destroyed"
	end

	local targetMachine = machineName or AUTO_ENCHANT.MACHINES[1]
	if not targetMachine or targetMachine == "" then
		return false, "invalid machine"
	end

	local qty = tonumber(amount or AUTO_ENCHANT.BUY_AMOUNT) or 1
	local machineInst = findVendingMachineInstance(targetMachine)
	local unitCost = readInstanceCost(machineInst, AUTO_ENCHANT.COST_ATTRS)
	local totalCost = unitCost and (unitCost * qty) or nil
	local canAfford, money = hasEnoughMoney(totalCost, AUTO_ENCHANT.MIN_MONEY)
	if not canAfford then
		enchantLog("skip", targetMachine, "| money:", money, "| need:", totalCost or AUTO_ENCHANT.MIN_MONEY)
		return false, "not enough money"
	end

	local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
	if not net then
		return false, "Network missing"
	end

	if AUTO_ENCHANT.REQUEST_FIRST_FUNDS and AUTO_ENCHANT.FIRST_FUNDS_REMOTE_NAME then
		local firstFundsRemote = net:FindFirstChild(AUTO_ENCHANT.FIRST_FUNDS_REMOTE_NAME)
		if firstFundsRemote then
			callRemoteSafe(firstFundsRemote, { targetMachine })
		end
	end

	local purchaseRemote = net:FindFirstChild(AUTO_ENCHANT.PURCHASE_REMOTE_NAME) or net:WaitForChild(AUTO_ENCHANT.PURCHASE_REMOTE_NAME, 10)
	if not purchaseRemote then
		return false, "VendingMachines_Purchase missing"
	end

	local ok, res = callRemoteSafe(purchaseRemote, { targetMachine, qty })
	if AUTO_ENCHANT.DEBUG then
		enchantLog("buy", targetMachine, "x" .. tostring(qty), "| money:", money, "| cost:", totalCost, "| ok:", ok, "| res:", res)
	end
	return ok, res
end

local function stopAutoEnchant()
	autoEnchantRunning = false
	if autoEnchantThread then
		pcall(task.cancel, autoEnchantThread)
		autoEnchantThread = nil
	end
end

local function startAutoEnchant()
	if isDestroyed then
		return
	end
	autoEnchantRunning = true
	if autoEnchantThread then
		return
	end

	autoEnchantThread = task.spawn(function()
		local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
		if isDestroyed then
			autoEnchantThread = nil
			return
		end
		if not net then
			warn("[AutoEnchant] ReplicatedStorage.Network not found — auto-enchant disabled.")
			autoEnchantRunning = false
			autoEnchantThread = nil
			return
		end

		local purchaseRemote = net:FindFirstChild(AUTO_ENCHANT.PURCHASE_REMOTE_NAME) or net:WaitForChild(AUTO_ENCHANT.PURCHASE_REMOTE_NAME, 10)
		if isDestroyed then
			autoEnchantThread = nil
			return
		end
		if not purchaseRemote then
			warn("[AutoEnchant] VendingMachines_Purchase remote missing — auto-enchant disabled.")
			autoEnchantRunning = false
			autoEnchantThread = nil
			return
		end

		print("[AutoEnchant] loaded | toggle:", AUTO_ENCHANT.TOGGLE_KEY.Name, "| state:", autoEnchantRunning and "ON" or "OFF")

		while not isDestroyed and autoEnchantRunning do
			for _, machineName in ipairs(AUTO_ENCHANT.MACHINES) do
				if isDestroyed or not autoEnchantRunning then
					break
				end
				buyEnchantOnce(machineName, AUTO_ENCHANT.BUY_AMOUNT)
			end
			task.wait(AUTO_ENCHANT.INTERVAL)
		end

		autoEnchantThread = nil
	end)
end

local function setAutoEnchant(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoEnchant()
	else
		stopAutoEnchant()
	end
	print("[AutoEnchant]", autoEnchantRunning and "ON" or "OFF")
end

-- Auto Claim Free Exclusive Shop Reward (strictly free-only; never touches any paid Robux purchase)
local autoFreeShopRunning = false
local autoFreeShopThread = nil

local function freeShopLog(...)
	if AUTO_FREE_SHOP.DEBUG then
		print("[AutoFreeShop]", ...)
	end
end

local function claimFreeShopOnce(packName)
	if isDestroyed then
		return false, "destroyed"
	end

	local targetPack = packName or AUTO_FREE_SHOP.PACK_NAMES[1] or "Default"
	local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
	if not net then
		return false, "Network missing"
	end

	local seenRemote = net:FindFirstChild(AUTO_FREE_SHOP.SEEN_REMOTE_NAME)
	if seenRemote then
		callRemoteSafe(seenRemote, nil)
	end

	local claimFreeRemote = net:FindFirstChild(AUTO_FREE_SHOP.CLAIM_FREE_REMOTE_NAME) or net:WaitForChild(AUTO_FREE_SHOP.CLAIM_FREE_REMOTE_NAME, 10)
	if not claimFreeRemote then
		return false, "ForeverPacks: Claim Free missing"
	end

	local ok, res = callRemoteSafe(claimFreeRemote, { targetPack })
	if AUTO_FREE_SHOP.DEBUG then
		freeShopLog("claim free", targetPack, "| ok:", ok, "| res:", res)
	end
	return ok, res
end

local function stopAutoFreeShop()
	autoFreeShopRunning = false
	if autoFreeShopThread then
		pcall(task.cancel, autoFreeShopThread)
		autoFreeShopThread = nil
	end
end

local function startAutoFreeShop()
	if isDestroyed then
		return
	end
	autoFreeShopRunning = true
	if autoFreeShopThread then
		return
	end

	autoFreeShopThread = task.spawn(function()
		local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
		if isDestroyed then
			autoFreeShopThread = nil
			return
		end
		if not net then
			warn("[AutoFreeShop] ReplicatedStorage.Network not found — auto-free-shop disabled.")
			autoFreeShopRunning = false
			autoFreeShopThread = nil
			return
		end

		local claimFreeRemote = net:FindFirstChild(AUTO_FREE_SHOP.CLAIM_FREE_REMOTE_NAME) or net:WaitForChild(AUTO_FREE_SHOP.CLAIM_FREE_REMOTE_NAME, 10)
		if isDestroyed then
			autoFreeShopThread = nil
			return
		end
		if not claimFreeRemote then
			warn("[AutoFreeShop] ForeverPacks: Claim Free remote missing — auto-free-shop disabled.")
			autoFreeShopRunning = false
			autoFreeShopThread = nil
			return
		end

		print("[AutoFreeShop] loaded | toggle:", AUTO_FREE_SHOP.TOGGLE_KEY.Name, "| state:", autoFreeShopRunning and "ON" or "OFF")

		while not isDestroyed and autoFreeShopRunning do
			for _, packName in ipairs(AUTO_FREE_SHOP.PACK_NAMES) do
				if isDestroyed or not autoFreeShopRunning then
					break
				end
				claimFreeShopOnce(packName)
			end
			task.wait(AUTO_FREE_SHOP.INTERVAL)
		end

		autoFreeShopThread = nil
	end)
end

local function setAutoFreeShop(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoFreeShop()
	else
		stopAutoFreeShop()
	end
	print("[AutoFreeShop]", autoFreeShopRunning and "ON" or "OFF")
end

-- Auto ChristmasRNG Event Upgrade (Instancing_InvokeCustomFromClient: "ChristmasRng", "EW_Allocate", upgradeId)
local autoChristmasRngRunning = false
local autoChristmasRngThread = nil

local function xmasLog(...)
	if AUTO_CHRISTMAS_RNG.DEBUG then
		print("[AutoChristmasRng]", ...)
	end
end

local function getChristmasCurrency()
	initCurrencyWatchers()

	local bestEventVal = nil
	for inst in pairs(cachedCurrencies) do
		if not inst or inst.Parent == nil then
			cachedCurrencies[inst] = nil
		else
			local lowerName = inst.Name:lower()
			local matched = false
			for _, kw in ipairs(AUTO_CHRISTMAS_RNG.EVENT_CURRENCY_KEYWORDS) do
				if lowerName:find(kw, 1, true) then
					matched = true
					break
				end
			end
			if matched then
				local v = readCurrencyFromInstance(inst)
				if v and (bestEventVal == nil or v > bestEventVal) then
					bestEventVal = v
				end
			end
		end
	end

	if bestEventVal ~= nil then
		return bestEventVal
	end
	return getPlayerMoney()
end

local function hasEnoughChristmasCurrency(minAmount)
	local currency = getChristmasCurrency()
	local threshold = tonumber(minAmount or AUTO_CHRISTMAS_RNG.MIN_CURRENCY) or 0
	if currency ~= nil then
		if threshold > 0 then
			return currency >= threshold, currency
		end
		return currency > 0, currency
	end
	return true, nil
end

local function upgradeChristmasRngOnce(upgradeId)
	if isDestroyed then
		return false, "destroyed"
	end

	local slot = tonumber(upgradeId)
	if not slot then
		return false, "invalid upgradeId"
	end

	local canAfford, currency = hasEnoughChristmasCurrency(AUTO_CHRISTMAS_RNG.MIN_CURRENCY)
	if not canAfford then
		xmasLog("skip slot", slot, "| currency:", currency, "| min:", AUTO_CHRISTMAS_RNG.MIN_CURRENCY)
		return false, "not enough currency"
	end

	local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
	if not net then
		return false, "Network missing"
	end

	local customRemote = net:FindFirstChild(AUTO_CHRISTMAS_RNG.REMOTE_NAME) or net:WaitForChild(AUTO_CHRISTMAS_RNG.REMOTE_NAME, 10)
	if not customRemote then
		return false, "Instancing_InvokeCustomFromClient missing"
	end

	local args = {
		AUTO_CHRISTMAS_RNG.INSTANCE_NAME,
		AUTO_CHRISTMAS_RNG.ACTION_NAME,
		slot,
	}
	local ok, res = callRemoteSafe(customRemote, args)
	if AUTO_CHRISTMAS_RNG.DEBUG then
		xmasLog("allocate", slot, "| currency:", currency, "| ok:", ok, "| res:", res)
	end
	return ok, res
end

local function stopAutoChristmasRng()
	autoChristmasRngRunning = false
	if autoChristmasRngThread then
		pcall(task.cancel, autoChristmasRngThread)
		autoChristmasRngThread = nil
	end
end

local function startAutoChristmasRng()
	if isDestroyed then
		return
	end
	autoChristmasRngRunning = true
	if autoChristmasRngThread then
		return
	end

	autoChristmasRngThread = task.spawn(function()
		initCurrencyWatchers()

		local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
		if isDestroyed then
			autoChristmasRngThread = nil
			return
		end
		if not net then
			warn("[AutoChristmasRng] ReplicatedStorage.Network not found — auto-christmas-rng disabled.")
			autoChristmasRngRunning = false
			autoChristmasRngThread = nil
			return
		end

		local customRemote = net:FindFirstChild(AUTO_CHRISTMAS_RNG.REMOTE_NAME) or net:WaitForChild(AUTO_CHRISTMAS_RNG.REMOTE_NAME, 10)
		if isDestroyed then
			autoChristmasRngThread = nil
			return
		end
		if not customRemote then
			warn("[AutoChristmasRng] Instancing_InvokeCustomFromClient remote missing — auto-christmas-rng disabled.")
			autoChristmasRngRunning = false
			autoChristmasRngThread = nil
			return
		end

		print("[AutoChristmasRng] loaded | toggle:", AUTO_CHRISTMAS_RNG.TOGGLE_KEY.Name, "| state:", autoChristmasRngRunning and "ON" or "OFF")

		while not isDestroyed and autoChristmasRngRunning do
			local canAfford = hasEnoughChristmasCurrency(AUTO_CHRISTMAS_RNG.MIN_CURRENCY)
			if canAfford then
				for idx, upgradeId in ipairs(AUTO_CHRISTMAS_RNG.UPGRADE_IDS) do
					if isDestroyed or not autoChristmasRngRunning then
						break
					end
					upgradeChristmasRngOnce(upgradeId)
					if idx < #AUTO_CHRISTMAS_RNG.UPGRADE_IDS and AUTO_CHRISTMAS_RNG.UPGRADE_DELAY > 0 then
						task.wait(AUTO_CHRISTMAS_RNG.UPGRADE_DELAY)
					end
				end
			end
			task.wait(AUTO_CHRISTMAS_RNG.INTERVAL)
		end

		autoChristmasRngThread = nil
	end)
end

local function setAutoChristmasRng(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoChristmasRng()
	else
		stopAutoChristmasRng()
	end
	print("[AutoChristmasRng]", autoChristmasRngRunning and "ON" or "OFF")
end

local function setChristmasUpgrades(idList)
	if type(idList) == "table" then
		AUTO_CHRISTMAS_RNG.UPGRADE_IDS = idList
	end
end

-- Auto Roll Auras in ChristmasRNG (QW_Tick) + Reversible Roll-Visual Suppression
local autoChristmasRollRunning = false
local autoChristmasRollThread = nil
local rollVisualsDisabled = false
local rollVisualConns = {}
local suppressedRollGuis = {} -- Instance -> original Enabled/Visible

local function isRollVisualGui(inst)
	if not inst or inst == screenGui or inst.Name == CONFIG.GuiName then
		return false
	end
	local lower = inst.Name:lower()
	for _, kw in ipairs(AUTO_CHRISTMAS_RNG.ROLL_VISUAL_KEYWORDS) do
		if lower:find(kw, 1, true) then
			return true
		end
	end
	return false
end

local function suppressVisualInstance(inst)
	if not rollVisualsDisabled or not inst or not inst.Parent then
		return
	end
	if inst:IsA("ScreenGui") and isRollVisualGui(inst) then
		if suppressedRollGuis[inst] == nil then
			suppressedRollGuis[inst] = inst.Enabled
		end
		pcall(function()
			inst.Enabled = false
		end)
	elseif inst:IsA("GuiObject") and isRollVisualGui(inst) then
		if suppressedRollGuis[inst] == nil then
			suppressedRollGuis[inst] = inst.Visible
		end
		pcall(function()
			inst.Visible = false
		end)
	end
end

local function restoreRollVisuals()
	for _, conn in ipairs(rollVisualConns) do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(rollVisualConns)

	for inst, prevState in pairs(suppressedRollGuis) do
		if inst and inst.Parent then
			if inst:IsA("ScreenGui") then
				pcall(function()
					inst.Enabled = prevState
				end)
			elseif inst:IsA("GuiObject") then
				pcall(function()
					inst.Visible = prevState
				end)
			end
		end
	end
	table.clear(suppressedRollGuis)
end

local function setRollVisualsDisabled(disabled)
	rollVisualsDisabled = disabled and true or false
	AUTO_CHRISTMAS_RNG.DISABLE_ROLL_VISUALS = rollVisualsDisabled

	if not rollVisualsDisabled then
		restoreRollVisuals()
		return
	end

	-- Clear existing listeners before re-attaching
	for _, conn in ipairs(rollVisualConns) do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(rollVisualConns)

	local lp = Players.LocalPlayer
	local playerGui = lp and lp:FindFirstChild("PlayerGui")
	if playerGui then
		for _, child in ipairs(playerGui:GetChildren()) do
			suppressVisualInstance(child)
			if child:IsA("ScreenGui") and child ~= screenGui then
				for _, sub in ipairs(child:GetChildren()) do
					suppressVisualInstance(sub)
				end
			end
		end

		table.insert(rollVisualConns, playerGui.ChildAdded:Connect(function(child)
			if rollVisualsDisabled and not isDestroyed then
				suppressVisualInstance(child)
			end
		end))

		table.insert(rollVisualConns, playerGui.DescendantAdded:Connect(function(desc)
			if rollVisualsDisabled and not isDestroyed and (desc:IsA("ScreenGui") or desc:IsA("GuiObject")) then
				suppressVisualInstance(desc)
			end
		end))
	end

	-- Keep camera unlocked if a roll cutscene switches it to Scriptable
	local cam = workspace.CurrentCamera
	if cam then
		if cam.CameraType == Enum.CameraType.Scriptable then
			pcall(function()
				cam.CameraType = Enum.CameraType.Custom
			end)
		end
		table.insert(rollVisualConns, cam:GetPropertyChangedSignal("CameraType"):Connect(function()
			if rollVisualsDisabled and not isDestroyed and cam.CameraType == Enum.CameraType.Scriptable then
				pcall(function()
					cam.CameraType = Enum.CameraType.Custom
				end)
			end
		end))
	end
end

local function rollChristmasAuraOnce()
	if isDestroyed then
		return false, "destroyed"
	end

	local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
	if not net then
		return false, "Network missing"
	end

	local rollRemote = net:FindFirstChild(AUTO_CHRISTMAS_RNG.ROLL_REMOTE_NAME) or net:WaitForChild(AUTO_CHRISTMAS_RNG.ROLL_REMOTE_NAME, 10)
	if not rollRemote then
		return false, "QW_Tick missing"
	end

	local ok, res = callRemoteSafe(rollRemote, nil)
	if AUTO_CHRISTMAS_RNG.DEBUG then
		xmasLog("roll QW_Tick | ok:", ok, "| res:", res)
	end
	return ok, res
end

local function stopAutoChristmasRoll()
	autoChristmasRollRunning = false
	if autoChristmasRollThread then
		pcall(task.cancel, autoChristmasRollThread)
		autoChristmasRollThread = nil
	end
	if rollVisualsDisabled then
		setRollVisualsDisabled(false)
	end
end

local function startAutoChristmasRoll()
	if isDestroyed then
		return
	end
	autoChristmasRollRunning = true
	if AUTO_CHRISTMAS_RNG.DISABLE_ROLL_VISUALS then
		setRollVisualsDisabled(true)
	end
	if autoChristmasRollThread then
		return
	end

	autoChristmasRollThread = task.spawn(function()
		local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
		if isDestroyed then
			autoChristmasRollThread = nil
			return
		end
		if not net then
			warn("[AutoChristmasRoll] ReplicatedStorage.Network not found — auto-roll disabled.")
			autoChristmasRollRunning = false
			autoChristmasRollThread = nil
			return
		end

		local rollRemote = net:FindFirstChild(AUTO_CHRISTMAS_RNG.ROLL_REMOTE_NAME) or net:WaitForChild(AUTO_CHRISTMAS_RNG.ROLL_REMOTE_NAME, 10)
		if isDestroyed then
			autoChristmasRollThread = nil
			return
		end
		if not rollRemote then
			warn("[AutoChristmasRoll] QW_Tick remote missing — auto-roll disabled.")
			autoChristmasRollRunning = false
			autoChristmasRollThread = nil
			return
		end

		print("[AutoChristmasRoll] loaded | toggle:", AUTO_CHRISTMAS_RNG.ROLL_TOGGLE_KEY.Name, "| visualsOff:", tostring(AUTO_CHRISTMAS_RNG.DISABLE_ROLL_VISUALS), "| state:", autoChristmasRollRunning and "ON" or "OFF")

		while not isDestroyed and autoChristmasRollRunning do
			local ok, res = callRemoteSafe(rollRemote, nil)
			if AUTO_CHRISTMAS_RNG.DEBUG then
				xmasLog("roll QW_Tick | ok:", ok, "| res:", res)
			end
			task.wait(AUTO_CHRISTMAS_RNG.ROLL_INTERVAL)
		end

		autoChristmasRollThread = nil
	end)
end

local function setAutoChristmasRoll(state)
	if isDestroyed then
		return
	end
	if state then
		startAutoChristmasRoll()
	else
		stopAutoChristmasRoll()
	end
	print("[AutoChristmasRoll]", autoChristmasRollRunning and "ON" or "OFF")
end

-- New Player Onboarding -> Complete Newbie Quests -> Join ChristmasRNG & Grind
local newPlayerFlowRunning = false
local newPlayerFlowThread = nil

local function newbieLog(...)
	if AUTO_NEWBIE_FLOW.DEBUG then
		print("[NewPlayerFlow]", ...)
	end
end

local function hasActiveTutorialGui()
	local lp = Players.LocalPlayer
	local playerGui = lp and lp:FindFirstChild("PlayerGui")
	if not playerGui then
		return false
	end

	for _, child in ipairs(playerGui:GetChildren()) do
		if child ~= screenGui and child:IsA("ScreenGui") and child.Enabled then
			local lower = child.Name:lower()
			for _, kw in ipairs(AUTO_NEWBIE_FLOW.TUTORIAL_GUI_KEYWORDS) do
				if lower:find(kw, 1, true) then
					return true
				end
			end
		end
	end
	return false
end

local function areStarterZonesUnlocked()
	initAutoZoneWatchers()
	for _, zName in ipairs(AUTO_NEWBIE_FLOW.STARTER_ZONES) do
		local inst = findZoneInstanceByName(zName)
		if not isZoneUnlocked(inst, zName) then
			return false
		end
	end
	return true
end

local function isNewPlayer()
	local lp = Players.LocalPlayer
	if lp then
		for _, attr in ipairs(AUTO_NEWBIE_FLOW.COMPLETED_TUTORIAL_ATTRS) do
			if lp:GetAttribute(attr) == true then
				return false
			end
		end
	end

	if hasActiveTutorialGui() then
		return true
	end

	if #AUTO_NEWBIE_FLOW.STARTER_ZONES > 0 and not areStarterZonesUnlocked() then
		return true
	end

	return false
end

local function findChristmasRngPortal()
	local target = (AUTO_NEWBIE_FLOW.CHRISTMAS_INSTANCE_NAME or "ChristmasRng"):lower()
	local things = workspace:FindFirstChild("__THINGS")
	local searchRoots = {
		things and things:FindFirstChild("Instances") or nil,
		things and things:FindFirstChild("__INSTANCE_CONTAINER") or nil,
		workspace:FindFirstChild("__INSTANCE_CONTAINER"),
		workspace:FindFirstChild("Instances"),
		things,
		workspace,
	}

	for _, root in ipairs(searchRoots) do
		if root then
			for _, child in ipairs(root:GetChildren()) do
				local lower = child.Name:lower()
				if lower == target or lower:find("christmas", 1, true) then
					local enterPart = child:FindFirstChild("Enter", true)
						or child:FindFirstChild("Entrance", true)
						or child:FindFirstChild("Portal", true)
						or child:FindFirstChild("Teleport", true)
					if enterPart and enterPart:IsA("BasePart") then
						return enterPart, child
					end
					if child:IsA("BasePart") then
						return child, child
					end
					return nil, child
				end
			end
		end
	end
	return nil, nil
end

local function joinChristmasRng()
	if isDestroyed then
		return false
	end

	local instanceName = AUTO_NEWBIE_FLOW.CHRISTMAS_INSTANCE_NAME or "ChristmasRng"

	-- 1. Optional verified join remote if configured
	if AUTO_NEWBIE_FLOW.CHRISTMAS_JOIN_REMOTE_NAME then
		local net = ReplicatedStorage:FindFirstChild("Network")
		local joinRemote = net and net:FindFirstChild(AUTO_NEWBIE_FLOW.CHRISTMAS_JOIN_REMOTE_NAME) or nil
		if joinRemote then
			local ok = callRemoteSafe(joinRemote, { instanceName })
			if ok then
				newbieLog("joined ChristmasRng via remote")
				return true
			end
		end
	end

	-- 2. Physical portal / entrance fallback
	local enterPart, container = findChristmasRngPortal()
	if enterPart then
		newbieLog("entering ChristmasRng via portal:", enterPart:GetFullName())
		return touchPartForPlayer(enterPart)
	end
	if container then
		local pos = getInstancePosition(container)
		if pos then
			newbieLog("teleporting to ChristmasRng container:", container:GetFullName())
			return safeTeleport(CFrame.new(pos + AUTO_BREAK.FARM_TELEPORT_OFFSET))
		end
	end

	return false
end

local function stopNewPlayerFlow()
	newPlayerFlowRunning = false
	if newPlayerFlowThread then
		pcall(task.cancel, newPlayerFlowThread)
		newPlayerFlowThread = nil
	end
end

local function startNewPlayerFlow()
	if isDestroyed then
		return
	end
	newPlayerFlowRunning = true
	if newPlayerFlowThread then
		return
	end

	newPlayerFlowThread = task.spawn(function()
		print("[NewPlayerFlow] started | toggle:", AUTO_NEWBIE_FLOW.TOGGLE_KEY.Name)

		-- Always ensure core farming + collection + hoverboard are active
		startAutoBreak()
		startAutoCollect()
		startAutoHoverboard()
		if AUTO_NEWBIE_FLOW.CLAIM_FREE_SHOP then
			startAutoFreeShop()
		end

		-- Phase 1: Complete newbie quests if detected as a new player
		if isNewPlayer() then
			print("[NewPlayerFlow] Phase 1: completing newbie quests...")
			startAutoZone()

			local startedAt = os.clock()
			local starterHatches = 0
			local net = ReplicatedStorage:FindFirstChild("Network")
			local questClaimRemote = (net and AUTO_NEWBIE_FLOW.QUEST_CLAIM_REMOTE_NAME) and net:FindFirstChild(AUTO_NEWBIE_FLOW.QUEST_CLAIM_REMOTE_NAME) or nil

			while not isDestroyed and newPlayerFlowRunning do
				-- Hatch starter egg until starter quest count is satisfied
				if starterHatches < AUTO_NEWBIE_FLOW.STARTER_EGG_HATCHES then
					local ok = openEggOnce(AUTO_NEWBIE_FLOW.STARTER_EGG, 1)
					if ok then
						starterHatches += 1
						newbieLog("starter hatch", starterHatches, "/", AUTO_NEWBIE_FLOW.STARTER_EGG_HATCHES)
					end
				end

				-- Unlock required starter zones as soon as coins are enough
				for _, zName in ipairs(AUTO_NEWBIE_FLOW.STARTER_ZONES) do
					if isDestroyed or not newPlayerFlowRunning then
						break
					end
					local zInst = findZoneInstanceByName(zName)
					if not isZoneUnlocked(zInst, zName) then
						local zCost = readZoneCost(zInst)
						local canAfford = hasEnoughMoney(zCost, 0)
						if canAfford then
							buyZoneOnce(zName)
						end
					end
				end

				-- Optional quest claim remote if verified & configured
				if questClaimRemote then
					callRemoteSafe(questClaimRemote, nil)
				end

				local timedOut = (os.clock() - startedAt) >= AUTO_NEWBIE_FLOW.MAX_NEWBIE_SECONDS
				local questsDone = (starterHatches >= AUTO_NEWBIE_FLOW.STARTER_EGG_HATCHES) and not isNewPlayer()
				if questsDone or timedOut then
					newbieLog("Phase 1 finished | questsDone:", questsDone, "| timedOut:", timedOut)
					break
				end

				task.wait(AUTO_NEWBIE_FLOW.CHECK_INTERVAL)
			end
		end

		if isDestroyed or not newPlayerFlowRunning then
			newPlayerFlowThread = nil
			return
		end

		-- Phase 2: Join ChristmasRNG and start full event grind
		print("[NewPlayerFlow] Phase 2: joining ChristmasRng & starting grind...")
		joinChristmasRng()
		task.wait(1.0)

		if not isDestroyed and newPlayerFlowRunning then
			farmAnchorCFrame = nil -- reset farm anchor inside ChristmasRng
			startAutoChristmasRoll()
			startAutoChristmasRng()
			startAutoBreak()
			startAutoCollect()
			startAutoFreeShop()
			print("[NewPlayerFlow] ChristmasRng grind active.")
		end

		newPlayerFlowRunning = false
		newPlayerFlowThread = nil
	end)
end

local function setNewPlayerFlow(state)
	if isDestroyed then
		return
	end
	if state then
		startNewPlayerFlow()
	else
		stopNewPlayerFlow()
	end
	print("[NewPlayerFlow]", newPlayerFlowRunning and "ON" or "OFF")
end

trackAutoBreakConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or isDestroyed then
		return
	end
	if input.KeyCode == AUTO_BREAK.TOGGLE_KEY then
		setAutoBreak(not autoBreakRunning)
	elseif input.KeyCode == AUTO_EGG.TOGGLE_KEY then
		setAutoEgg(not autoEggRunning)
	elseif input.KeyCode == AUTO_ZONE.TOGGLE_KEY then
		setAutoZone(not autoZoneRunning)
	elseif input.KeyCode == AUTO_HOVERBOARD.TOGGLE_KEY then
		setAutoHoverboard(not autoHoverboardRunning)
	elseif input.KeyCode == AUTO_OBBY.TOGGLE_KEY then
		setAutoObby(not autoObbyRunning)
	elseif input.KeyCode == AUTO_ENCHANT.TOGGLE_KEY then
		setAutoEnchant(not autoEnchantRunning)
	elseif input.KeyCode == AUTO_FREE_SHOP.TOGGLE_KEY then
		setAutoFreeShop(not autoFreeShopRunning)
	elseif input.KeyCode == AUTO_CHRISTMAS_RNG.TOGGLE_KEY then
		setAutoChristmasRng(not autoChristmasRngRunning)
	elseif input.KeyCode == AUTO_CHRISTMAS_RNG.ROLL_TOGGLE_KEY then
		setAutoChristmasRoll(not autoChristmasRollRunning)
	elseif input.KeyCode == AUTO_NEWBIE_FLOW.TOGGLE_KEY then
		setNewPlayerFlow(not newPlayerFlowRunning)
	end
end))

-- Cleanup handler
local function destroyOverlay()
	if isDestroyed then
		return
	end
	isDestroyed = true
	stopNewPlayerFlow()
	stopAutoBreak()
	stopAutoCollect()
	stopAutoEgg()
	stopAutoZone()
	stopAutoHoverboard()
	stopAutoObby()
	stopAutoEnchant()
	stopAutoFreeShop()
	stopAutoChristmasRng()
	stopAutoChristmasRoll()
	restoreRollVisuals()
	cancelActiveTweens()

	if renderConn.Connected then
		renderConn:Disconnect()
	end
	if clickConn.Connected then
		clickConn:Disconnect()
	end
	if hoverEnterConn.Connected then
		hoverEnterConn:Disconnect()
	end
	if hoverLeaveConn.Connected then
		hoverLeaveConn:Disconnect()
	end
	if fpsDescendantConn and fpsDescendantConn.Connected then
		fpsDescendantConn:Disconnect()
		fpsDescendantConn = nil
	end
	for _, conn in ipairs(autoBreakConns) do
		if conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(autoBreakConns)
	table.clear(cachedBreakables)
	table.clear(breakableIdByInst)
	table.clear(cachedPets)
	table.clear(petIdByInst)
	table.clear(cachedCollectibles)
	table.clear(cachedCurrencies)
	table.clear(cachedEggs)
	table.clear(cachedZones)
	table.clear(purchasedZones)
	table.clear(cachedHoverboards)
	table.clear(cachedInstanceChests)
	table.clear(claimedInstanceChests)
	farmAnchorCFrame = nil
	if blur and blur.Parent then
		blur:Destroy()
	end
	if screenGui and screenGui.Parent then
		screenGui:Destroy()
	end
	if env and env.TCHubOverlay then
		env.TCHubOverlay = nil
	end
end

screenGui.Destroying:Connect(destroyOverlay)

if CONFIG.AutoBoostFPS then
	task.defer(boostFps)
end
if AUTO_NEWBIE_FLOW.AUTO_START then
	startNewPlayerFlow()
else
	if AUTO_BREAK.AUTO_START then
		startAutoBreak()
	end
	if AUTO_COLLECT.AUTO_START then
		startAutoCollect()
	end
	if AUTO_EGG.AUTO_START then
		startAutoEgg()
	end
	if AUTO_ZONE.AUTO_START then
		startAutoZone()
	end
	if AUTO_HOVERBOARD.AUTO_START then
		startAutoHoverboard()
	end
	if AUTO_OBBY.AUTO_START then
		startAutoObby()
	end
	if AUTO_ENCHANT.AUTO_START then
		startAutoEnchant()
	end
	if AUTO_FREE_SHOP.AUTO_START then
		startAutoFreeShop()
	end
	if AUTO_CHRISTMAS_RNG.AUTO_START then
		startAutoChristmasRng()
	end
	if AUTO_CHRISTMAS_RNG.AUTO_ROLL then
		startAutoChristmasRoll()
	end
end

local api = {
	SetEnabled = setEnabled,
	Toggle = function()
		setEnabled(not isEnabled)
	end,
	IsEnabled = function()
		return isEnabled
	end,
	BoostFPS = boostFps,
	GetPlayerMoney = getPlayerMoney,
	GetChristmasCurrency = getChristmasCurrency,
	AutoBreak = startAutoBreak,
	StopAutoBreak = stopAutoBreak,
	SetAutoBreak = setAutoBreak,
	ToggleAutoBreak = function()
		setAutoBreak(not autoBreakRunning)
	end,
	IsAutoBreakRunning = function()
		return autoBreakRunning
	end,
	AutoCollect = startAutoCollect,
	StopAutoCollect = stopAutoCollect,
	SetAutoCollect = setAutoCollect,
	ToggleAutoCollect = function()
		setAutoCollect(not autoCollectRunning)
	end,
	IsAutoCollectRunning = function()
		return autoCollectRunning
	end,
	AutoEgg = startAutoEgg,
	StopAutoEgg = stopAutoEgg,
	SetAutoEgg = setAutoEgg,
	ToggleAutoEgg = function()
		setAutoEgg(not autoEggRunning)
	end,
	IsAutoEggRunning = function()
		return autoEggRunning
	end,
	OpenEgg = openEggOnce,
	OpenMultiEgg = openMultiEgg,
	SetEggTarget = setEggTarget,
	SetEggList = setEggList,
	GetTaggedEggs = getTaggedEggNames,
	TeleportToEgg = teleportToEgg,
	AutoZone = startAutoZone,
	StopAutoZone = stopAutoZone,
	SetAutoZone = setAutoZone,
	ToggleAutoZone = function()
		setAutoZone(not autoZoneRunning)
	end,
	IsAutoZoneRunning = function()
		return autoZoneRunning
	end,
	BuyZone = buyZoneOnce,
	AutoHoverboard = startAutoHoverboard,
	StopAutoHoverboard = stopAutoHoverboard,
	SetAutoHoverboard = setAutoHoverboard,
	ToggleAutoHoverboard = function()
		setAutoHoverboard(not autoHoverboardRunning)
	end,
	IsAutoHoverboardRunning = function()
		return autoHoverboardRunning
	end,
	EquipHoverboard = equipHoverboard,
	UnequipHoverboard = unequipHoverboard,
	AutoObby = startAutoObby,
	StopAutoObby = stopAutoObby,
	SetAutoObby = setAutoObby,
	ToggleAutoObby = function()
		setAutoObby(not autoObbyRunning)
	end,
	IsAutoObbyRunning = function()
		return autoObbyRunning
	end,
	JoinObby = joinObby,
	CompleteObby = completeObby,
	ClaimInstanceChest = claimInstanceChest,
	AutoEnchant = startAutoEnchant,
	StopAutoEnchant = stopAutoEnchant,
	SetAutoEnchant = setAutoEnchant,
	ToggleAutoEnchant = function()
		setAutoEnchant(not autoEnchantRunning)
	end,
	IsAutoEnchantRunning = function()
		return autoEnchantRunning
	end,
	BuyEnchant = buyEnchantOnce,
	AutoFreeShop = startAutoFreeShop,
	StopAutoFreeShop = stopAutoFreeShop,
	SetAutoFreeShop = setAutoFreeShop,
	ToggleAutoFreeShop = function()
		setAutoFreeShop(not autoFreeShopRunning)
	end,
	IsAutoFreeShopRunning = function()
		return autoFreeShopRunning
	end,
	ClaimFreeShop = claimFreeShopOnce,
	AutoChristmasRng = startAutoChristmasRng,
	StopAutoChristmasRng = stopAutoChristmasRng,
	SetAutoChristmasRng = setAutoChristmasRng,
	ToggleAutoChristmasRng = function()
		setAutoChristmasRng(not autoChristmasRngRunning)
	end,
	IsAutoChristmasRngRunning = function()
		return autoChristmasRngRunning
	end,
	UpgradeChristmasRng = upgradeChristmasRngOnce,
	SetChristmasUpgrades = setChristmasUpgrades,
	AutoChristmasRoll = startAutoChristmasRoll,
	StopAutoChristmasRoll = stopAutoChristmasRoll,
	SetAutoChristmasRoll = setAutoChristmasRoll,
	ToggleAutoChristmasRoll = function()
		setAutoChristmasRoll(not autoChristmasRollRunning)
	end,
	IsAutoChristmasRollRunning = function()
		return autoChristmasRollRunning
	end,
	RollChristmasAura = rollChristmasAuraOnce,
	SetRollVisualsDisabled = setRollVisualsDisabled,
	NewPlayerFlow = startNewPlayerFlow,
	StopNewPlayerFlow = stopNewPlayerFlow,
	SetNewPlayerFlow = setNewPlayerFlow,
	ToggleNewPlayerFlow = function()
		setNewPlayerFlow(not newPlayerFlowRunning)
	end,
	IsNewPlayerFlowRunning = function()
		return newPlayerFlowRunning
	end,
	IsNewPlayer = isNewPlayer,
	JoinChristmasRng = joinChristmasRng,
	TeleportToFarm = teleportToFarm,
	TeleportToCollect = teleportToNextCollectible,
	Destroy = destroyOverlay,
}

if env then
	env.TCHubOverlay = api
end

return api
