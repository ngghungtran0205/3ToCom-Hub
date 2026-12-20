--!nocheck
-- 3TC Hub Blurry Screen Overlay UI (Roblox Luau)
-- Features: Full-screen blur + dark tint, "3TC Hub" title, live HH:MM:SS timelapse, live FPS counter, top-right ON/OFF toggle button, FPS booster, Auto-Break.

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

	-- folder names checked under workspace.__THINGS and workspace
	COLLECT_FOLDERS = { "Orbs", "Lootbags" },
	COLLECT_TAGS = {},

	-- Unverified remote names: keep nil until confirmed with RemoteSpy in your build
	ORB_REMOTE_NAME = nil, -- e.g. set to verified ReplicatedStorage.Network remote name
	LOOTBAG_REMOTE_NAME = nil, -- e.g. set to verified ReplicatedStorage.Network remote name
}

-- Clean up any prior instance if re-executed
local env = (typeof(getgenv) == "function" and getgenv()) or nil
if env and typeof(env.TCHubOverlay) == "table" and typeof(env.TCHubOverlay.Destroy) == "function" then
	pcall(env.TCHubOverlay.Destroy)
end

local function resolveGuiParent(): Instance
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

local function formatElapsed(seconds: number): string
	if seconds ~= seconds or seconds < 0 or seconds == math.huge then
		return "00:00:00"
	end
	local total = math.floor(seconds)
	local hours = math.floor(total / 3600)
	local minutes = math.floor((total % 3600) / 60)
	local secs = total % 60
	return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

local function addStroke(parent: Instance, color: Color3, thickness: number, transparency: number): UIStroke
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
local activeTweens: { Tween } = {}

local tweenInfo = TweenInfo.new(CONFIG.TweenDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function cancelActiveTweens()
	for _, tween in ipairs(activeTweens) do
		tween:Cancel()
	end
	table.clear(activeTweens)
end

local function playTween(target: Instance, props: { [string]: any }): Tween
	local tween = TweenService:Create(target, tweenInfo, props)
	table.insert(activeTweens, tween)
	tween:Play()
	return tween
end

local function setEnabled(state: boolean)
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
local fpsDescendantConn: RBXScriptConnection? = nil

local function optimizeInstance(inst: Instance)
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

-- Auto-Break (Breakables_PlayerDealDamage + Breakables_JoinPetBulk)
local autoBreakRunning = AUTO_BREAK.AUTO_START
local autoBreakCycles = 0
local autoBreakThread: thread? = nil
local autoBreakConns: { RBXScriptConnection } = {}

local cachedBreakables: { [string]: Instance } = {} -- id -> Instance
local breakableIdByInst: { [Instance]: string } = {}
local cachedPets: { [string]: Instance } = {} -- id -> Instance
local petIdByInst: { [Instance]: string } = {}
local lastBreakableFallbackScan = 0
local lastPetFallbackScan = 0

local function trackAutoBreakConn(conn: RBXScriptConnection)
	table.insert(autoBreakConns, conn)
end

local function abLog(...)
	if AUTO_BREAK.DEBUG then
		print("[AutoBreak]", ...)
	end
end

local function readInstanceId(inst: Instance): string?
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

local function getInstancePosition(inst: Instance): Vector3?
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

local function getLocalRootPosition(): Vector3?
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

local function registerTracked(inst: Instance, idToInst: { [string]: Instance }, instToId: { [Instance]: string })
	if instToId[inst] then
		return
	end
	local id = readInstanceId(inst)
	if id then
		idToInst[id] = inst
		instToId[inst] = id
	end
end

local function unregisterTracked(inst: Instance, idToInst: { [string]: Instance }, instToId: { [Instance]: string })
	local id = instToId[inst]
	if id then
		if idToInst[id] == inst then
			idToInst[id] = nil
		end
		instToId[inst] = nil
	end
end

local function watchTags(tags: { string }, idToInst: { [string]: Instance }, instToId: { [Instance]: string })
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

local function watchContainer(folder: Instance?, idToInst: { [string]: Instance }, instToId: { [Instance]: string })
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

local function throttledRootScan(
	roots: { Instance? },
	accept: (Instance) -> boolean,
	idToInst: { [string]: Instance },
	instToId: { [Instance]: string }
)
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

local function collectTargetBreakableIds(): { string }
	if #AUTO_BREAK.MANUAL_BREAKABLE_IDS > 0 then
		local ids = {}
		for i = 1, math.min(#AUTO_BREAK.MANUAL_BREAKABLE_IDS, AUTO_BREAK.MAX_BREAKABLES_PER_CYCLE) do
			ids[i] = tostring(AUTO_BREAK.MANUAL_BREAKABLE_IDS[i])
		end
		return ids
	end

	-- Prune destroyed breakables from cache
	for id, inst in pairs(cachedBreakables) do
		if not inst or inst.Parent == nil then
			cachedBreakables[id] = nil
			if inst then
				breakableIdByInst[inst] = nil
			end
		end
	end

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

local function collectPetIds(): { string }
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

local function setAutoBreak(state: boolean)
	if isDestroyed then
		return
	end
	autoBreakRunning = state
	print("[AutoBreak]", autoBreakRunning and "ON" or "OFF")
end

trackAutoBreakConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or isDestroyed then
		return
	end
	if input.KeyCode == AUTO_BREAK.TOGGLE_KEY then
		setAutoBreak(not autoBreakRunning)
	end
end))

autoBreakThread = task.spawn(function()
	local net = ReplicatedStorage:WaitForChild("Network", 10)
	if isDestroyed then
		return
	end
	if not net then
		warn("[AutoBreak] ReplicatedStorage.Network not found — auto-break disabled.")
		return
	end

	local dealDamageRemote = net:WaitForChild("Breakables_PlayerDealDamage", 10)
	local joinPetsRemote = net:WaitForChild("Breakables_JoinPetBulk", 10)
	if isDestroyed then
		return
	end
	if not dealDamageRemote or not joinPetsRemote then
		warn("[AutoBreak] remote(s) missing — auto-break disabled.")
		return
	end

	local fireDealDamage = dealDamageRemote.FireServer
	local fireJoinPets = joinPetsRemote.FireServer

	initAutoBreakWatchers()
	print("[AutoBreak] loaded | toggle:", AUTO_BREAK.TOGGLE_KEY.Name, "| state:", autoBreakRunning and "ON" or "OFF")

	while not isDestroyed do
		task.wait(AUTO_BREAK.DEAL_DAMAGE_INTERVAL)
		if isDestroyed then
			break
		end
		if autoBreakRunning then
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
	end
end)

-- Auto-Collect (event-driven orb/lootbag magnet + gated remote collect)
local autoCollectRunning = AUTO_COLLECT.AUTO_START
local autoCollectThread: thread? = nil
local cachedCollectibles: { [Instance]: string } = {} -- Instance -> kind ("Orbs" / "Lootbags" / tag)
local hasFireTouch = typeof(firetouchinterest) == "function"

local function registerCollectible(inst: Instance, kind: string)
	if inst and inst.Parent then
		cachedCollectibles[inst] = kind
	end
end

local function watchCollectFolder(folder: Instance?, kind: string)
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

local function pullCollectibleToRoot(inst: Instance, root: BasePart)
	local targetPart: BasePart? = nil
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
			pcall(firetouchinterest, root, targetPart, 0)
			pcall(firetouchinterest, root, targetPart, 1)
		end
	elseif inst:IsA("Model") then
		pcall(inst.PivotTo, inst, root.CFrame)
	end
end

local function setAutoCollect(state: boolean)
	if isDestroyed then
		return
	end
	autoCollectRunning = state
	print("[AutoCollect]", autoCollectRunning and "ON" or "OFF")
end

autoCollectThread = task.spawn(function()
	initAutoCollectWatchers()

	local net = ReplicatedStorage:FindFirstChild("Network") or ReplicatedStorage:WaitForChild("Network", 10)
	if isDestroyed then
		return
	end

	local orbRemote = (net and AUTO_COLLECT.ORB_REMOTE_NAME) and net:FindFirstChild(AUTO_COLLECT.ORB_REMOTE_NAME) or nil
	local lootbagRemote = (net and AUTO_COLLECT.LOOTBAG_REMOTE_NAME) and net:FindFirstChild(AUTO_COLLECT.LOOTBAG_REMOTE_NAME) or nil

	while not isDestroyed do
		task.wait(AUTO_COLLECT.INTERVAL)
		if isDestroyed then
			break
		end
		if autoCollectRunning then
			local lp = Players.LocalPlayer
			local char = lp and lp.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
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
			end
		end
	end
end)

-- Cleanup handler
local function destroyOverlay()
	if isDestroyed then
		return
	end
	isDestroyed = true
	autoBreakRunning = false
	autoCollectRunning = false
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
	if autoBreakThread then
		pcall(task.cancel, autoBreakThread)
		autoBreakThread = nil
	end
	if autoCollectThread then
		pcall(task.cancel, autoCollectThread)
		autoCollectThread = nil
	end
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

local api = {
	SetEnabled = setEnabled,
	Toggle = function()
		setEnabled(not isEnabled)
	end,
	IsEnabled = function(): boolean
		return isEnabled
	end,
	BoostFPS = boostFps,
	SetAutoBreak = setAutoBreak,
	ToggleAutoBreak = function()
		setAutoBreak(not autoBreakRunning)
	end,
	IsAutoBreakRunning = function(): boolean
		return autoBreakRunning
	end,
	SetAutoCollect = setAutoCollect,
	ToggleAutoCollect = function()
		setAutoCollect(not autoCollectRunning)
	end,
	IsAutoCollectRunning = function(): boolean
		return autoCollectRunning
	end,
	Destroy = destroyOverlay,
}

if env then
	env.TCHubOverlay = api
end

return api
