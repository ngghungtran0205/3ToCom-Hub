-- 3TC Hub PS99 Trackstat Config
repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer

getgenv().TCHubPS99Trackstat = {
	Enabled = true,
	RefreshInterval = 2.0,

	UI = {
		Enabled = true,
		StartMinimized = false,
		ToggleKey = Enum.KeyCode.F8,
		HideUsername = false, -- true = mask username in UI & webhooks
	},

	Webhook = {
		Enabled = false, -- set true after pasting your Discord webhook URL
		Url = "",
		Interval = 300, -- seconds between summary embeds
		SendOnStart = true,
		NotifyRareDrops = true, -- instant alert on Huge / Titanic / Gargantuan
		PingUserId = "", -- optional Discord User ID
		PingEveryoneOnTitanic = false,
		BotName = "3TC Hub Trackstat",
	},

	CustomEndpoint = {
		Enabled = true,
		Url = "https://ps99-trackstat-163548494707.asia-southeast1.run.app/api/ingest",
		Interval = 15,
		Headers = {
			["X-Trackstat-Key"] = "", -- sign in on the web dashboard to copy your personal key
		},
	},
}

loadstring(game:HttpGet("https://raw.githubusercontent.com/ngghungtran0205/3ToCom-Hub/refs/heads/main/3ToCom%20Hub/Trackstat/PS99Trackstat.lua"))()
