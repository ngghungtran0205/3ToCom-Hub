--!nocheck
-- 3TC Hub — PS99Trackstat.lua (Idiomatic Luau)
-- Pet Simulator 99 + ChristmasRNG Event Live Stat Tracker
-- Reads directly from PS99 Save.Get(), CollectionService tags ("Currency", "Zone", "Ranks", "Rebirth"),
-- and the 34-pet ChristmasRNG Part 1-3 catalog.
-- Supports: In-Game 3TC Hub UI, Discord Webhook (Periodic + Instant Huge/Titanic/Gargantuan Alert),
--           and Custom JSON HTTP Endpoint (for external dashboards).

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local StatsService = game:GetService("Stats")

local localPlayer = Players.LocalPlayer
while not localPlayer do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	localPlayer = Players.LocalPlayer
end

-- ============================================================================
-- CONFIGURATION (override via getgenv().TCHubPS99Trackstat before running)
-- ============================================================================
local Config = {
	Enabled = true,
	RefreshInterval = 2.0, -- seconds between stat snapshots
	Debug = false,

	UI = {
		Enabled = true,
		StartMinimized = false,
		ToggleKey = Enum.KeyCode.F8,
		TitleText = "3TC Hub • PS99 Trackstat",
		Position = UDim2.new(0, 16, 0, 74), -- top-left, clear of top-center HUD & top-right ON/OFF
		HideUsername = false, -- true = mask username in UI & webhooks
	},

	Webhook = {
		Enabled = false,
		Url = "", -- Discord webhook URL
		Interval = 300, -- periodic summary interval in seconds
		SendOnStart = true,
		NotifyRareDrops = true, -- instant alert on new Huge / Titanic / Gargantuan
		PingUserId = "", -- optional Discord User ID for rare drop pings (e.g. "123456789")
		PingEveryoneOnTitanic = false,
		BotName = "3TC Hub Trackstat",
	},

	CustomEndpoint = {
		Enabled = false,
		Url = "", -- optional custom HTTP POST endpoint (receives JSON snapshot)
		Interval = 30,
		Headers = {}, -- e.g. { ["Authorization"] = "Bearer ..." }
	},

	Event = {
		InstanceName = "ChristmasRng",
		EventCurrencyKeywords = { "christmasrngcoins", "christmas", "gingerbread", "snowflake", "candy", "event", "rng" },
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
	},
}

-- ============================================================================
-- CLEANUP PREVIOUS INSTANCE & MERGE USER CONFIG
-- ============================================================================
local env = if typeof(getgenv) == "function" then getgenv() else nil
if env and typeof(env.TCHubPS99TrackstatAPI) == "table" and typeof(env.TCHubPS99TrackstatAPI.Destroy) == "function" then
	pcall(env.TCHubPS99TrackstatAPI.Destroy)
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

if env and type(env.TCHubPS99Trackstat) == "table" then
	applyOverrides(Config, env.TCHubPS99Trackstat)
end

-- ============================================================================
-- STATE
-- ============================================================================
local State = {
	Destroyed = false,
	StartTime = os.clock(),
	StartUnix = os.time(),
	CurrentFps = 0,
	CurrentPing = 0,
	Connections = {},

	Baseline = {
		Initialized = false,
		Diamonds = 0,
		Coins = 0,
		EventCoins = 0,
		TotalPets = 0,
		KnownRareUids = {}, -- [uid] = true
	},

	RecentRareDrops = {}, -- array of { name, tier, variant, timestamp }
	LastSnapshot = nil,
	LastWebhookAt = 0,
	LastCustomAt = 0,

	UI = {
		ScreenGui = nil,
		MainFrame = nil,
		ContentFrame = nil,
		Minimized = Config.UI.StartMinimized,
		Visible = true,
		ActiveTab = "Overview",
		Labels = {},
		TabButtons = {},
		TabPages = {},
	},
}

-- Build lookup set for the 34 ChristmasRNG target pets
local TargetPetSet = {}
local TargetPetCount = #Config.Event.TargetPets
for _, petName in Config.Event.TargetPets do
	TargetPetSet[petName:lower()] = petName
end

-- ============================================================================
-- UTILITIES
-- ============================================================================
local Util = {}

function Util.log(...)
	if Config.Debug then
		print("[3TC Trackstat]", ...)
	end
end

function Util.trackConn(conn)
	if conn then
		table.insert(State.Connections, conn)
	end
	return conn
end

local SUFFIX = {
	k = 1e3,
	m = 1e6,
	b = 1e9,
	t = 1e12,
	qa = 1e15,
	qi = 1e18,
	sx = 1e21,
	sp = 1e24,
}

function Util.parseNumber(raw)
	if type(raw) == "number" then
		return raw
	end
	if type(raw) ~= "string" then
		return nil
	end
	local s = raw:gsub(",", ""):gsub("%$", ""):gsub("^%s+", ""):gsub("%s+$", "")
	local numStr, suf = s:match("([%d%.]+)%s*([a-zA-Z]*)")
	local n = tonumber(numStr)
	if not n then
		return nil
	end
	return n * (SUFFIX[(suf or ""):lower()] or 1)
end

function Util.formatNumber(n)
	n = tonumber(n) or 0
	local sign = if n < 0 then "-" else ""
	local absN = math.abs(n)
	if absN >= 1e15 then
		return string.format("%s%.2fQa", sign, absN / 1e15)
	elseif absN >= 1e12 then
		return string.format("%s%.2fT", sign, absN / 1e12)
	elseif absN >= 1e9 then
		return string.format("%s%.2fB", sign, absN / 1e9)
	elseif absN >= 1e6 then
		return string.format("%s%.2fM", sign, absN / 1e6)
	elseif absN >= 1e3 then
		return string.format("%s%.2fK", sign, absN / 1e3)
	end
	return string.format("%s%d", sign, math.floor(absN + 0.5))
end

function Util.formatSigned(n)
	n = tonumber(n) or 0
	if n > 0 then
		return "+" .. Util.formatNumber(n)
	elseif n < 0 then
		return Util.formatNumber(n)
	end
	return "+0"
end

function Util.formatDuration(seconds)
	local s = math.max(0, math.floor(tonumber(seconds) or 0))
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	local sec = s % 60
	return string.format("%02d:%02d:%02d", h, m, sec)
end

function Util.maskName(name)
	if not Config.UI.HideUsername then
		return tostring(name or "Unknown")
	end
	local s = tostring(name or "Player")
	if #s <= 3 then
		return "***"
	end
	return s:sub(1, 2) .. string.rep("*", math.min(6, #s - 2)) .. s:sub(-1)
end

function Util.matchesKeyword(text, keywords)
	if type(text) ~= "string" then
		return false
	end
	local low = text:lower()
	for _, kw in keywords do
		if low:find(kw, 1, true) then
			return true
		end
	end
	return false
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

function Util.getHttpRequestFn()
	if typeof(request) == "function" then
		return request
	end
	if typeof(http_request) == "function" then
		return http_request
	end
	if typeof(syn) == "table" and typeof(syn.request) == "function" then
		return syn.request
	end
	if typeof(fluxus) == "table" and typeof(fluxus.request) == "function" then
		return fluxus.request
	end
	if typeof(http) == "table" and typeof(http.request) == "function" then
		return http.request
	end
	return nil
end

function Util.postJson(url, payloadTable, extraHeaders)
	if type(url) ~= "string" or url == "" then
		return false, "empty_url"
	end
	local reqFn = Util.getHttpRequestFn()
	if not reqFn then
		return false, "no_http_request"
	end
	local okEnc, body = pcall(HttpService.JSONEncode, HttpService, payloadTable)
	if not okEnc or type(body) ~= "string" then
		return false, "json_encode_failed"
	end
	local headers = {
		["Content-Type"] = "application/json",
	}
	if type(extraHeaders) == "table" then
		for k, v in extraHeaders do
			headers[k] = v
		end
	end
	local okReq, res = pcall(reqFn, {
		Url = url,
		Method = "POST",
		Headers = headers,
		Body = body,
	})
	if not okReq then
		return false, tostring(res)
	end
	local code = if type(res) == "table" then (res.StatusCode or res.status_code or 200) else 200
	return code >= 200 and code < 300, tostring(code)
end

function Util.getPingMs()
	local ok, val = pcall(function()
		local net = StatsService and StatsService:FindFirstChild("Network")
		local serverStats = net and net:FindFirstChild("ServerStatsItem")
		local pingItem = serverStats and serverStats:FindFirstChild("Data Ping")
		if pingItem then
			if typeof(pingItem.GetValue) == "function" then
				return math.floor(pingItem:GetValue() + 0.5)
			end
			local s = pingItem:GetValueString()
			return tonumber(s:match("(%d+)")) or 0
		end
		return 0
	end)
	return if ok and type(val) == "number" then val else 0
end

function Util.getHubStatus()
	-- Pull live Doing / Next status if KaitunPS99EventSource or 3TCHubOverlay is running
	if env then
		if type(env.KaitunPS99EventAPI) == "table" and type(env.KaitunPS99EventAPI.GetStatus) == "function" then
			local ok, st = pcall(env.KaitunPS99EventAPI.GetStatus)
			if ok and type(st) == "table" then
				return tostring(st.Doing or "Idle"), tostring(st.Next or "Idle")
			end
		end
		if type(env.TCHubAPI) == "table" and type(env.TCHubAPI.GetStatus) == "function" then
			local ok, st = pcall(env.TCHubAPI.GetStatus)
			if ok and type(st) == "table" then
				return tostring(st.Doing or "Idle"), tostring(st.Next or "Idle")
			end
		end
	end
	return "Tracking", "Waiting for next tick"
end

-- ============================================================================
-- STAT COLLECTORS (PS99 Save.Get + Tags + __DIRECTORY)
-- ============================================================================
local Collector = {}

function Collector.getPetTier(petId)
	local low = tostring(petId or ""):lower()
	if low:find("gargantuan", 1, true) then
		return "Gargantuan"
	elseif low:find("titanic", 1, true) then
		return "Titanic"
	elseif low:find("huge", 1, true) then
		return "Huge"
	end
	return "Normal"
end

function Collector.getPetVariant(entry)
	if type(entry) ~= "table" then
		return ""
	end
	local tags = {}
	if entry.sh == true then
		table.insert(tags, "SH")
	end
	if entry.pt == 1 then
		table.insert(tags, "G")
	elseif entry.pt == 2 then
		table.insert(tags, "RB")
	end
	if #tags == 0 then
		return ""
	end
	return "[" .. table.concat(tags, "/") .. "] "
end

function Collector.readCurrencies(save)
	local result = {
		Diamonds = 0,
		Coins = 0,
		EventCoins = 0,
		All = {},
	}

	local inv = type(save) == "table" and save.Inventory
	local currencies = type(inv) == "table" and inv.Currency
	if type(currencies) == "table" then
		for _, item in currencies do
			if type(item) == "table" and type(item.id) == "string" then
				local id = item.id
				local amt = tonumber(item._am) or 1
				result.All[id] = (result.All[id] or 0) + amt

				local low = id:lower()
				if low == "diamonds" then
					result.Diamonds += amt
				elseif low == "coins" then
					result.Coins += amt
				elseif Util.matchesKeyword(id, Config.Event.EventCurrencyKeywords) then
					result.EventCoins += amt
				end
			end
		end
	end

	-- Fallback to leaderstats if Save.Inventory.Currency didn't populate Diamonds/Coins
	local ls = localPlayer:FindFirstChild("leaderstats")
	if ls then
		if result.Diamonds == 0 then
			local d = ls:FindFirstChild("Diamonds") or ls:FindFirstChild("\240\159\146\142 Diamonds")
			if d and d:IsA("ValueBase") then
				result.Diamonds = Util.parseNumber(d.Value) or 0
			end
		end
		if result.Coins == 0 then
			local c = ls:FindFirstChild("Coins")
			if c and c:IsA("ValueBase") then
				result.Coins = Util.parseNumber(c.Value) or 0
			end
		end
	end

	-- Fallback to "Currency" tag UI labels for EventCoins if still 0
	if result.EventCoins == 0 then
		for _, inst in CollectionService:GetTagged("Currency") do
			if inst:IsA("TextLabel") or inst:IsA("TextBox") then
				if Util.matchesKeyword(inst:GetFullName(), Config.Event.EventCurrencyKeywords) then
					local val = Util.parseNumber(inst.Text)
					if val and val > result.EventCoins then
						result.EventCoins = val
					end
				end
			end
		end
	end

	return result
end

function Collector.readProgression(save)
	local prog = {
		Rank = 0,
		MaxRank = 0,
		Rebirth = 0,
		MaxRebirth = 0,
		UnlockedZonesCount = 0,
		BestZoneName = "Unknown",
		EventZonesCount = 0,
		EventZonesList = {},
		EventUpgradesCount = 0,
		InChristmasRng = false,
	}

	if type(save) == "table" then
		prog.Rank = tonumber(save.Rank) or 0
		prog.Rebirth = tonumber(save.Rebirths) or 0

		if type(save.UnlockedZones) == "table" then
			local count = 0
			local lastZone = "Unknown"
			for zoneKey, val in save.UnlockedZones do
				if val then
					count += 1
					lastZone = tostring(zoneKey)
				end
			end
			prog.UnlockedZonesCount = count
			prog.BestZoneName = lastZone
		end

		if type(save.InstanceZones) == "table" then
			local instZones = save.InstanceZones[Config.Event.InstanceName]
			if type(instZones) == "table" then
				for zKey, val in instZones do
					if val then
						prog.EventZonesCount += 1
						table.insert(prog.EventZonesList, tostring(zKey))
					end
				end
			end
		end

		if type(save.EventUpgrades) == "table" then
			for _, lvl in save.EventUpgrades do
				if type(lvl) == "number" then
					prog.EventUpgradesCount += lvl
				elseif type(lvl) == "table" then
					for _, sub in lvl do
						if type(sub) == "number" then
							prog.EventUpgradesCount += sub
						end
					end
				end
			end
		end
	end

	-- Detect MaxRank / MaxRebirth from __DIRECTORY if available
	local dir = ReplicatedStorage:FindFirstChild("__DIRECTORY")
	if dir then
		local ranksDir = dir:FindFirstChild("Ranks")
		if ranksDir then
			local maxR = 0
			for _, ch in ranksDir:GetChildren() do
				local n = tonumber(ch.Name:match("(%d+)"))
				if n and n > maxR then
					maxR = n
				end
			end
			prog.MaxRank = maxR
		end

		local rebDir = dir:FindFirstChild("Rebirths")
		if rebDir then
			local maxReb = 0
			for _, ch in rebDir:GetChildren() do
				local n = tonumber(ch.Name:match("(%d+)"))
				if n and n > maxReb then
					maxReb = n
				end
			end
			prog.MaxRebirth = maxReb
		end
	end

	-- Check if currently inside ChristmasRng instance
	local things = workspace:FindFirstChild("__THINGS")
	local instances = things and things:FindFirstChild("__INSTANCE_CONTAINER")
	local active = instances and instances:FindFirstChild("Active")
	if active and active:FindFirstChild(Config.Event.InstanceName) then
		prog.InChristmasRng = true
	end

	return prog
end

function Collector.readPets(save)
	local pets = {
		Total = 0,
		Huges = 0,
		Titanics = 0,
		Gargantuans = 0,
		HugeList = {},
		TitanicList = {},
		GargantuanList = {},
		EventOwnedCount = 0,
		EventTargetCount = TargetPetCount,
		EventOwnedSet = {},
		EventHuges = 0,
		EventTitanics = 0,
		EventGargantuans = 0,
		NewRareDrops = {},
	}

	local inv = type(save) == "table" and save.Inventory
	local petMap = type(inv) == "table" and inv.Pet
	if type(petMap) ~= "table" then
		return pets
	end

	for uid, entry in petMap do
		if type(entry) == "table" and type(entry.id) == "string" then
			local id = entry.id
			local amt = tonumber(entry._am) or 1
			local tier = Collector.getPetTier(id)
			local variant = Collector.getPetVariant(entry)
			local label = variant .. id

			pets.Total += amt

			if tier == "Gargantuan" then
				pets.Gargantuans += amt
				table.insert(pets.GargantuanList, label)
			elseif tier == "Titanic" then
				pets.Titanics += amt
				table.insert(pets.TitanicList, label)
			elseif tier == "Huge" then
				pets.Huges += amt
				table.insert(pets.HugeList, label)
			end

			-- Track ChristmasRNG 34-pet collection
			local lowId = id:lower()
			if TargetPetSet[lowId] then
				if not pets.EventOwnedSet[lowId] then
					pets.EventOwnedSet[lowId] = true
					pets.EventOwnedCount += 1
				end
				if tier == "Huge" then
					pets.EventHuges += amt
				elseif tier == "Titanic" then
					pets.EventTitanics += amt
				elseif tier == "Gargantuan" then
					pets.EventGargantuans += amt
				end
			end

			-- Detect new rare drops (after baseline is initialized)
			if tier ~= "Normal" then
				local uidKey = tostring(uid)
				if State.Baseline.Initialized and not State.Baseline.KnownRareUids[uidKey] then
					State.Baseline.KnownRareUids[uidKey] = true
					local drop = {
						uid = uidKey,
						name = id,
						tier = tier,
						variant = variant,
						label = label,
						time = os.time(),
					}
					table.insert(pets.NewRareDrops, drop)
					table.insert(State.RecentRareDrops, 1, drop)
					if #State.RecentRareDrops > 12 then
						table.remove(State.RecentRareDrops)
					end
				elseif not State.Baseline.Initialized then
					State.Baseline.KnownRareUids[uidKey] = true
				end
			end
		end
	end

	table.sort(pets.GargantuanList)
	table.sort(pets.TitanicList)
	table.sort(pets.HugeList)
	return pets
end

function Collector.readItems(save)
	local items = {
		Eggs = 0,
		Keys = 0,
		Tickets = 0,
		CharmStones = 0,
		GiftBags = 0,
		Bundles = 0,
		Dice = 0,
		Potions = 0,
		Enchants = 0,
	}

	local inv = type(save) == "table" and save.Inventory
	if type(inv) ~= "table" then
		return items
	end

	local function sumCategory(cat)
		local total = 0
		if type(cat) == "table" then
			for _, entry in cat do
				if type(entry) == "table" then
					total += tonumber(entry._am) or 1
				end
			end
		end
		return total
	end

	items.Eggs = sumCategory(inv.Egg)
	items.Potions = sumCategory(inv.Potion)
	items.Enchants = sumCategory(inv.Enchant)

	local function scanBucket(bucket)
		if type(bucket) ~= "table" then
			return
		end
		for _, entry in bucket do
			if type(entry) == "table" and type(entry.id) == "string" then
				local low = entry.id:lower()
				local amt = tonumber(entry._am) or 1
				if low:find("key", 1, true) then
					items.Keys += amt
				elseif low:find("ticket", 1, true) then
					items.Tickets += amt
				elseif low:find("charm stone", 1, true) then
					items.CharmStones += amt
				elseif low:find("gift bag", 1, true) then
					items.GiftBags += amt
				elseif low:find("bundle", 1, true) then
					items.Bundles += amt
				elseif low:find("dice", 1, true) then
					items.Dice += amt
				end
			end
		end
	end

	scanBucket(inv.Misc)
	scanBucket(inv.Lootbox)
	scanBucket(inv.Consumable)
	return items
end

function Collector.captureSnapshot()
	local save = Util.getSaveData()
	local currencies = Collector.readCurrencies(save)
	local prog = Collector.readProgression(save)
	local pets = Collector.readPets(save)
	local items = Collector.readItems(save)
	local doing, nextStep = Util.getHubStatus()

	if not State.Baseline.Initialized then
		State.Baseline.Initialized = true
		State.Baseline.Diamonds = currencies.Diamonds
		State.Baseline.Coins = currencies.Coins
		State.Baseline.EventCoins = currencies.EventCoins
		State.Baseline.TotalPets = pets.Total
	end

	local uptime = math.max(1, os.clock() - State.StartTime)
	local hours = uptime / 3600

	local deltaDiamonds = currencies.Diamonds - State.Baseline.Diamonds
	local deltaCoins = currencies.Coins - State.Baseline.Coins
	local deltaEventCoins = currencies.EventCoins - State.Baseline.EventCoins

	local snapshot = {
		Timestamp = os.time(),
		UptimeSeconds = math.floor(uptime),
		UptimeText = Util.formatDuration(uptime),
		Account = {
			Username = Util.maskName(localPlayer.Name),
			DisplayName = Util.maskName(localPlayer.DisplayName),
			UserId = if Config.UI.HideUsername then 0 else localPlayer.UserId,
			PlaceId = game.PlaceId,
			JobId = game.JobId,
		},
		Performance = {
			FPS = State.CurrentFps,
			Ping = State.CurrentPing,
		},
		Status = {
			Doing = doing,
			Next = nextStep,
		},
		Currencies = {
			Diamonds = currencies.Diamonds,
			DiamondsDelta = deltaDiamonds,
			DiamondsPerHour = math.floor(deltaDiamonds / hours),
			Coins = currencies.Coins,
			CoinsDelta = deltaCoins,
			CoinsPerHour = math.floor(deltaCoins / hours),
			EventCoins = currencies.EventCoins,
			EventCoinsDelta = deltaEventCoins,
			EventCoinsPerHour = math.floor(deltaEventCoins / hours),
		},
		Progression = prog,
		Pets = pets,
		Items = items,
	}

	State.LastSnapshot = snapshot
	return snapshot
end

-- ============================================================================
-- DISCORD WEBHOOK & CUSTOM HTTP REPORTER
-- ============================================================================
local Reporter = {}

function Reporter.sendSummaryWebhook(snap)
	if not Config.Webhook.Enabled or Config.Webhook.Url == "" or not snap then
		return false
	end

	local c = snap.Currencies
	local p = snap.Progression
	local pets = snap.Pets
	local it = snap.Items

	local rankText = if p.MaxRank > 0 then string.format("%d / %d", p.Rank, p.MaxRank) else tostring(p.Rank)
	local rebText = if p.MaxRebirth > 0 then string.format("%d / %d", p.Rebirth, p.MaxRebirth) else tostring(p.Rebirth)

	local payload = {
		username = Config.Webhook.BotName,
		embeds = {
			{
				title = "3TC Hub • PS99 Trackstat",
				color = 0x38BDF8,
				fields = {
					{
						name = "Account",
						value = string.format(
							"**User:** `%s`\n**Uptime:** `%s`\n**FPS / Ping:** `%d FPS` • `%d ms`",
							snap.Account.Username,
							snap.UptimeText,
							snap.Performance.FPS,
							snap.Performance.Ping
						),
						inline = true,
					},
					{
						name = "Progression",
						value = string.format(
							"**Rank:** `%s`\n**Rebirth:** `%s`\n**Zones:** `%d` (%s)",
							rankText,
							rebText,
							p.UnlockedZonesCount,
							p.BestZoneName
						),
						inline = true,
					},
					{
						name = "Currencies",
						value = string.format(
							"**Diamonds:** `%s` (%s | `%s/hr`)\n**Coins:** `%s` (%s | `%s/hr`)\n**XmasRNG Coins:** `%s` (%s | `%s/hr`)",
							Util.formatNumber(c.Diamonds),
							Util.formatSigned(c.DiamondsDelta),
							Util.formatNumber(c.DiamondsPerHour),
							Util.formatNumber(c.Coins),
							Util.formatSigned(c.CoinsDelta),
							Util.formatNumber(c.CoinsPerHour),
							Util.formatNumber(c.EventCoins),
							Util.formatSigned(c.EventCoinsDelta),
							Util.formatNumber(c.EventCoinsPerHour)
						),
						inline = false,
					},
					{
						name = "Pets & ChristmasRNG Event",
						value = string.format(
							"**Total Pets:** `%d` • **Huges:** `%d` • **Titanics:** `%d` • **Gargantuans:** `%d`\n**Event Collection:** `%d / %d` • **In Event:** `%s` • **Event Zones:** `%d`",
							pets.Total,
							pets.Huges,
							pets.Titanics,
							pets.Gargantuans,
							pets.EventOwnedCount,
							pets.EventTargetCount,
							if p.InChristmasRng then "Yes" else "No",
							p.EventZonesCount
						),
						inline = false,
					},
					{
						name = "Items & Live Status",
						value = string.format(
							"**Eggs:** `%d` • **Keys:** `%d` • **Tickets:** `%d` • **Dice:** `%d` • **Bundles:** `%d`\n**Doing:** %s\n**Next:** %s",
							it.Eggs,
							it.Keys,
							it.Tickets,
							it.Dice,
							it.Bundles,
							snap.Status.Doing,
							snap.Status.Next
						),
						inline = false,
					},
				},
				footer = {
					text = "3TC Hub Trackstat • PlaceId " .. tostring(snap.Account.PlaceId),
				},
				timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
			},
		},
	}

	local ok, info = Util.postJson(Config.Webhook.Url, payload)
	Util.log("Summary webhook:", ok, info)
	return ok
end

function Reporter.sendRareDropWebhook(snap, drop)
	if not Config.Webhook.Enabled or not Config.Webhook.NotifyRareDrops or Config.Webhook.Url == "" then
		return false
	end

	local color = 0xA855F7 -- Huge purple
	if drop.tier == "Titanic" then
		color = 0xF59E0B -- Titanic gold
	elseif drop.tier == "Gargantuan" then
		color = 0xEF4444 -- Gargantuan red
	end

	local content = ""
	if Config.Webhook.PingEveryoneOnTitanic and (drop.tier == "Titanic" or drop.tier == "Gargantuan") then
		content = "@everyone"
	elseif type(Config.Webhook.PingUserId) == "string" and Config.Webhook.PingUserId ~= "" then
		content = "<@" .. Config.Webhook.PingUserId .. ">"
	end

	local payload = {
		username = Config.Webhook.BotName,
		content = if content ~= "" then content else nil,
		embeds = {
			{
				title = string.format("NEW %s OBTAINED!", drop.tier:upper()),
				description = string.format(
					"**Account:** `%s`\n**Pet:** **%s**\n**Uptime:** `%s`\n**Event Collection:** `%d / %d`",
					snap.Account.Username,
					drop.label,
					snap.UptimeText,
					snap.Pets.EventOwnedCount,
					snap.Pets.EventTargetCount
				),
				color = color,
				footer = { text = "3TC Hub PS99 Trackstat" },
				timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
			},
		},
	}

	local ok, info = Util.postJson(Config.Webhook.Url, payload)
	Util.log("Rare drop webhook:", drop.label, ok, info)
	return ok
end

function Reporter.sendCustomEndpoint(snap)
	if not Config.CustomEndpoint.Enabled or Config.CustomEndpoint.Url == "" or not snap then
		return false
	end
	local ok, info = Util.postJson(Config.CustomEndpoint.Url, snap, Config.CustomEndpoint.Headers)
	Util.log("Custom endpoint POST:", ok, info)
	return ok
end

-- ============================================================================
-- 3TC HUB TRACKSTAT UI
-- ============================================================================
local UI = {}

local function getGuiParent()
	if typeof(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then
			return h
		end
	end
	local ok, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and core then
		return core
	end
	return localPlayer:WaitForChild("PlayerGui")
end

local function makeRow(parent, keyText, order)
	local row = Instance.new("Frame")
	row.Name = "Row_" .. keyText:gsub("%W+", "")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 20)
	row.LayoutOrder = order
	row.Parent = parent

	local k = Instance.new("TextLabel")
	k.BackgroundTransparency = 1
	k.Size = UDim2.new(0.42, 0, 1, 0)
	k.Font = Enum.Font.GothamMedium
	k.Text = keyText
	k.TextColor3 = Color3.fromRGB(148, 163, 184)
	k.TextSize = 12
	k.TextXAlignment = Enum.TextXAlignment.Left
	k.TextTruncate = Enum.TextTruncate.AtEnd
	k.Parent = row

	local v = Instance.new("TextLabel")
	v.BackgroundTransparency = 1
	v.Position = UDim2.new(0.42, 0, 0, 0)
	v.Size = UDim2.new(0.58, 0, 1, 0)
	v.Font = Enum.Font.GothamSemibold
	v.Text = "--"
	v.TextColor3 = Color3.fromRGB(241, 245, 249)
	v.TextSize = 12
	v.TextXAlignment = Enum.TextXAlignment.Right
	v.TextTruncate = Enum.TextTruncate.AtEnd
	v.Parent = row

	return v
end

function UI.setTab(tabName)
	State.UI.ActiveTab = tabName
	for name, page in State.UI.TabPages do
		page.Visible = (name == tabName)
	end
	for name, btn in State.UI.TabButtons do
		local active = (name == tabName)
		btn.BackgroundColor3 = if active then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(30, 41, 59)
		btn.TextColor3 = if active then Color3.fromRGB(15, 23, 42) else Color3.fromRGB(203, 213, 225)
	end
end

function UI.setMinimized(minimized)
	State.UI.Minimized = minimized
	local main = State.UI.MainFrame
	local content = State.UI.ContentFrame
	if not main or not content then
		return
	end
	content.Visible = not minimized
	main.Size = if minimized then UDim2.new(0, 320, 0, 36) else UDim2.new(0, 340, 0, 346)
end

function UI.build()
	if not Config.UI.Enabled then
		return
	end

	local parent = getGuiParent()
	local old = parent:FindFirstChild("TCHubPS99TrackstatGui")
	if old then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "TCHubPS99TrackstatGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 1000001
	gui.Parent = parent
	State.UI.ScreenGui = gui

	local main = Instance.new("Frame")
	main.Name = "Main"
	main.Position = Config.UI.Position
	main.Size = UDim2.new(0, 340, 0, 346)
	main.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	main.BackgroundTransparency = 0.14
	main.BorderSizePixel = 0
	main.Active = true
	main.Parent = gui
	State.UI.MainFrame = main

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = main

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(56, 189, 248)
	stroke.Transparency = 0.55
	stroke.Thickness = 1.2
	stroke.Parent = main

	-- Header bar (draggable)
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 36)
	header.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	header.BackgroundTransparency = 0.2
	header.BorderSizePixel = 0
	header.Parent = main

	local headerCorner = Instance.new("UICorner")
	headerCorner.CornerRadius = UDim.new(0, 12)
	headerCorner.Parent = header

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 12, 0, 0)
	title.Size = UDim2.new(1, -76, 1, 0)
	title.Font = Enum.Font.GothamBold
	title.Text = Config.UI.TitleText
	title.TextColor3 = Color3.fromRGB(248, 250, 252)
	title.TextSize = 13
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = header

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.new(0, 26, 0, 22)
	minBtn.Position = UDim2.new(1, -60, 0.5, -11)
	minBtn.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
	minBtn.Font = Enum.Font.GothamBold
	minBtn.Text = "-"
	minBtn.TextColor3 = Color3.fromRGB(241, 245, 249)
	minBtn.TextSize = 14
	minBtn.Parent = header
	Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 26, 0, 22)
	closeBtn.Position = UDim2.new(1, -30, 0.5, -11)
	closeBtn.BackgroundColor3 = Color3.fromRGB(185, 28, 28)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBtn.TextSize = 12
	closeBtn.Parent = header
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

	Util.trackConn(minBtn.MouseButton1Click:Connect(function()
		UI.setMinimized(not State.UI.Minimized)
		minBtn.Text = if State.UI.Minimized then "+" else "-"
	end))

	Util.trackConn(closeBtn.MouseButton1Click:Connect(function()
		State.UI.Visible = false
		main.Visible = false
	end))

	-- Dragging support
	local dragging = false
	local dragStart = nil
	local startPos = nil
	Util.trackConn(header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.Position
		end
	end))
	Util.trackConn(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))
	Util.trackConn(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	-- Content container
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Position = UDim2.new(0, 10, 0, 42)
	content.Size = UDim2.new(1, -20, 1, -50)
	content.BackgroundTransparency = 1
	content.Parent = main
	State.UI.ContentFrame = content

	-- Tab bar
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, 0, 0, 26)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = content

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabBar

	local tabs = { "Overview", "Event", "Pets" }
	for _, tabName in tabs do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1 / 3, -4, 1, 0)
		btn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
		btn.Font = Enum.Font.GothamSemibold
		btn.Text = tabName
		btn.TextColor3 = Color3.fromRGB(203, 213, 225)
		btn.TextSize = 12
		btn.Parent = tabBar
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

		State.UI.TabButtons[tabName] = btn
		Util.trackConn(btn.MouseButton1Click:Connect(function()
			UI.setTab(tabName)
		end))
	end

	-- Pages container
	local pagesHolder = Instance.new("Frame")
	pagesHolder.Position = UDim2.new(0, 0, 0, 32)
	pagesHolder.Size = UDim2.new(1, 0, 1, -64)
	pagesHolder.BackgroundTransparency = 1
	pagesHolder.Parent = content

	local function createPage(name)
		local page = Instance.new("ScrollingFrame")
		page.Name = "Page_" .. name
		page.Size = UDim2.new(1, 0, 1, 0)
		page.CanvasSize = UDim2.new(0, 0, 0, 0)
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.ScrollBarThickness = 3
		page.ScrollBarImageColor3 = Color3.fromRGB(56, 189, 248)
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.Visible = false
		page.Parent = pagesHolder

		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 3)
		layout.Parent = page

		State.UI.TabPages[name] = page
		return page
	end

	local L = State.UI.Labels

	-- Page 1: Overview
	local pOver = createPage("Overview")
	L.Account = makeRow(pOver, "Account", 1)
	L.Uptime = makeRow(pOver, "Uptime / FPS", 2)
	L.Diamonds = makeRow(pOver, "Diamonds", 3)
	L.DiamondsRate = makeRow(pOver, "Diamonds / hr", 4)
	L.Coins = makeRow(pOver, "Coins", 5)
	L.EventCoins = makeRow(pOver, "XmasRNG Coins", 6)
	L.EventCoinsRate = makeRow(pOver, "XmasRNG / hr", 7)
	L.RankRebirth = makeRow(pOver, "Rank / Rebirth", 8)
	L.Zones = makeRow(pOver, "Zones", 9)
	L.Doing = makeRow(pOver, "Doing", 10)

	-- Page 2: Event (ChristmasRNG)
	local pEv = createPage("Event")
	L.EvInEvent = makeRow(pEv, "In ChristmasRNG", 1)
	L.EvCollection = makeRow(pEv, "Event Pets", 2)
	L.EvCoins = makeRow(pEv, "Event Coins", 3)
	L.EvCoinsDelta = makeRow(pEv, "Session Gained", 4)
	L.EvZones = makeRow(pEv, "Event Zones", 5)
	L.EvUpgrades = makeRow(pEv, "Event Upgrades", 6)
	L.EvHuges = makeRow(pEv, "Event Huges", 7)
	L.EvTitanics = makeRow(pEv, "Event Titanics", 8)
	L.EvGargs = makeRow(pEv, "Event Gargs", 9)
	L.EvRecent = makeRow(pEv, "Last Rare Drop", 10)

	-- Page 3: Pets & Items
	local pPets = createPage("Pets")
	L.PetsTotal = makeRow(pPets, "Total Pets", 1)
	L.PetsHuges = makeRow(pPets, "Huges", 2)
	L.PetsTitanics = makeRow(pPets, "Titanics", 3)
	L.PetsGargs = makeRow(pPets, "Gargantuans", 4)
	L.ItemsEggs = makeRow(pPets, "Eggs", 5)
	L.ItemsDice = makeRow(pPets, "Dice", 6)
	L.ItemsKeys = makeRow(pPets, "Keys / Tickets", 7)
	L.ItemsBundles = makeRow(pPets, "Bundles / Gifts", 8)
	L.ItemsPotEnc = makeRow(pPets, "Potions / Enchants", 9)
	L.TopRare = makeRow(pPets, "Top Rare Pet", 10)

	-- Footer action bar
	local footer = Instance.new("Frame")
	footer.Position = UDim2.new(0, 0, 1, -26)
	footer.Size = UDim2.new(1, 0, 0, 26)
	footer.BackgroundTransparency = 1
	footer.Parent = content

	local copyBtn = Instance.new("TextButton")
	copyBtn.Size = UDim2.new(0.48, 0, 1, 0)
	copyBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	copyBtn.Font = Enum.Font.GothamSemibold
	copyBtn.Text = "Copy JSON"
	copyBtn.TextColor3 = Color3.fromRGB(125, 211, 252)
	copyBtn.TextSize = 11
	copyBtn.Parent = footer
	Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 6)

	local sendBtn = Instance.new("TextButton")
	sendBtn.Position = UDim2.new(0.52, 0, 0, 0)
	sendBtn.Size = UDim2.new(0.48, 0, 1, 0)
	sendBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	sendBtn.Font = Enum.Font.GothamSemibold
	sendBtn.Text = "Send Webhook"
	sendBtn.TextColor3 = Color3.fromRGB(134, 239, 172)
	sendBtn.TextSize = 11
	sendBtn.Parent = footer
	Instance.new("UICorner", sendBtn).CornerRadius = UDim.new(0, 6)

	Util.trackConn(copyBtn.MouseButton1Click:Connect(function()
		if State.LastSnapshot and typeof(setclipboard) == "function" then
			local ok, json = pcall(HttpService.JSONEncode, HttpService, State.LastSnapshot)
			if ok then
				pcall(setclipboard, json)
				copyBtn.Text = "Copied!"
				task.delay(1.5, function()
					if copyBtn and copyBtn.Parent then
						copyBtn.Text = "Copy JSON"
					end
				end)
			end
		end
	end))

	Util.trackConn(sendBtn.MouseButton1Click:Connect(function()
		if State.LastSnapshot then
			local ok = Reporter.sendSummaryWebhook(State.LastSnapshot)
			sendBtn.Text = if ok then "Sent!" else "No Webhook"
			task.delay(1.5, function()
				if sendBtn and sendBtn.Parent then
					sendBtn.Text = "Send Webhook"
				end
			end)
		end
	end))

	UI.setTab("Overview")
	UI.setMinimized(Config.UI.StartMinimized)
	if Config.UI.StartMinimized then
		minBtn.Text = "+"
	end
end

function UI.render(snap)
	if not Config.UI.Enabled or not snap then
		return
	end
	local L = State.UI.Labels
	if not L.Account then
		return
	end

	local c = snap.Currencies
	local p = snap.Progression
	local pets = snap.Pets
	local it = snap.Items

	-- Overview
	L.Account.Text = snap.Account.Username
	L.Uptime.Text = string.format("%s | %d FPS | %dms", snap.UptimeText, snap.Performance.FPS, snap.Performance.Ping)
	L.Diamonds.Text = string.format("%s (%s)", Util.formatNumber(c.Diamonds), Util.formatSigned(c.DiamondsDelta))
	L.Diamonds.TextColor3 = Color3.fromRGB(56, 189, 248)
	L.DiamondsRate.Text = Util.formatNumber(c.DiamondsPerHour) .. "/hr"
	L.Coins.Text = string.format("%s (%s)", Util.formatNumber(c.Coins), Util.formatSigned(c.CoinsDelta))
	L.EventCoins.Text = string.format("%s (%s)", Util.formatNumber(c.EventCoins), Util.formatSigned(c.EventCoinsDelta))
	L.EventCoins.TextColor3 = Color3.fromRGB(251, 191, 36)
	L.EventCoinsRate.Text = Util.formatNumber(c.EventCoinsPerHour) .. "/hr"

	local rankStr = if p.MaxRank > 0 then string.format("R%d/%d", p.Rank, p.MaxRank) else ("R" .. tostring(p.Rank))
	local rebStr = if p.MaxRebirth > 0 then string.format("Reb %d/%d", p.Rebirth, p.MaxRebirth) else ("Reb " .. tostring(p.Rebirth))
	L.RankRebirth.Text = rankStr .. " • " .. rebStr
	L.Zones.Text = string.format("%d (%s)", p.UnlockedZonesCount, p.BestZoneName)
	L.Doing.Text = snap.Status.Doing

	-- Event
	L.EvInEvent.Text = if p.InChristmasRng then "Active" else "Base World"
	L.EvInEvent.TextColor3 = if p.InChristmasRng then Color3.fromRGB(74, 222, 128) else Color3.fromRGB(248, 113, 113)
	L.EvCollection.Text = string.format("%d / %d", pets.EventOwnedCount, pets.EventTargetCount)
	L.EvCoins.Text = Util.formatNumber(c.EventCoins)
	L.EvCoinsDelta.Text = Util.formatSigned(c.EventCoinsDelta)
	L.EvZones.Text = tostring(p.EventZonesCount)
	L.EvUpgrades.Text = tostring(p.EventUpgradesCount)
	L.EvHuges.Text = tostring(pets.EventHuges)
	L.EvTitanics.Text = tostring(pets.EventTitanics)
	L.EvGargs.Text = tostring(pets.EventGargantuans)
	local lastDrop = State.RecentRareDrops[1]
	L.EvRecent.Text = if lastDrop then lastDrop.label else "None yet"

	-- Pets & Items
	L.PetsTotal.Text = tostring(pets.Total)
	L.PetsHuges.Text = tostring(pets.Huges)
	L.PetsHuges.TextColor3 = Color3.fromRGB(192, 132, 252)
	L.PetsTitanics.Text = tostring(pets.Titanics)
	L.PetsTitanics.TextColor3 = Color3.fromRGB(251, 191, 36)
	L.PetsGargs.Text = tostring(pets.Gargantuans)
	L.PetsGargs.TextColor3 = Color3.fromRGB(248, 113, 113)
	L.ItemsEggs.Text = tostring(it.Eggs)
	L.ItemsDice.Text = tostring(it.Dice)
	L.ItemsKeys.Text = string.format("%d / %d", it.Keys, it.Tickets)
	L.ItemsBundles.Text = string.format("%d / %d", it.Bundles, it.GiftBags)
	L.ItemsPotEnc.Text = string.format("%d / %d", it.Potions, it.Enchants)
	local topRare = pets.GargantuanList[1] or pets.TitanicList[1] or pets.HugeList[1] or "None"
	L.TopRare.Text = topRare
end

-- ============================================================================
-- FPS COUNTER, KEYBIND & MAIN LOOP
-- ============================================================================
local frameCount = 0
local lastFpsTime = os.clock()
Util.trackConn(RunService.RenderStepped:Connect(function()
	frameCount += 1
	local now = os.clock()
	if now - lastFpsTime >= 0.5 then
		State.CurrentFps = math.floor((frameCount / (now - lastFpsTime)) + 0.5)
		frameCount = 0
		lastFpsTime = now
	end
end))

Util.trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or State.Destroyed then
		return
	end
	if input.KeyCode == Config.UI.ToggleKey and State.UI.MainFrame then
		State.UI.Visible = not State.UI.Visible
		State.UI.MainFrame.Visible = State.UI.Visible
	end
end))

local function destroyAll()
	if State.Destroyed then
		return
	end
	State.Destroyed = true
	for _, conn in State.Connections do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(State.Connections)
	if State.UI.ScreenGui then
		pcall(function()
			State.UI.ScreenGui:Destroy()
		end)
		State.UI.ScreenGui = nil
	end
end

-- Build UI and start tracking loop
UI.build()

task.spawn(function()
	local sentInitialWebhook = false
	while not State.Destroyed do
		if Config.Enabled then
			State.CurrentPing = Util.getPingMs()
			local ok, snap = pcall(Collector.captureSnapshot)
			if ok and snap then
				pcall(UI.render, snap)

				-- Instant alert for any newly acquired Huge / Titanic / Gargantuan
				if #snap.Pets.NewRareDrops > 0 then
					for _, drop in snap.Pets.NewRareDrops do
						task.spawn(Reporter.sendRareDropWebhook, snap, drop)
					end
				end

				local now = os.clock()

				-- Periodic Discord Webhook
				if Config.Webhook.Enabled and Config.Webhook.Url ~= "" then
					if (not sentInitialWebhook and Config.Webhook.SendOnStart) or (now - State.LastWebhookAt >= Config.Webhook.Interval) then
						sentInitialWebhook = true
						State.LastWebhookAt = now
						task.spawn(Reporter.sendSummaryWebhook, snap)
					end
				end

				-- Periodic Custom HTTP Endpoint
				if Config.CustomEndpoint.Enabled and Config.CustomEndpoint.Url ~= "" then
					if now - State.LastCustomAt >= Config.CustomEndpoint.Interval then
						State.LastCustomAt = now
						task.spawn(Reporter.sendCustomEndpoint, snap)
					end
				end
			end
		end
		task.wait(math.max(0.5, Config.RefreshInterval))
	end
end)

-- ============================================================================
-- PUBLIC API
-- ============================================================================
local API = {
	Config = Config,
	GetSnapshot = function()
		return State.LastSnapshot or Collector.captureSnapshot()
	end,
	SendWebhookNow = function()
		return Reporter.sendSummaryWebhook(State.LastSnapshot or Collector.captureSnapshot())
	end,
	SendCustomNow = function()
		return Reporter.sendCustomEndpoint(State.LastSnapshot or Collector.captureSnapshot())
	end,
	ToggleUI = function()
		if State.UI.MainFrame then
			State.UI.Visible = not State.UI.Visible
			State.UI.MainFrame.Visible = State.UI.Visible
		end
	end,
	Destroy = destroyAll,
}

if env then
	env.TCHubPS99TrackstatAPI = API
end

return API
