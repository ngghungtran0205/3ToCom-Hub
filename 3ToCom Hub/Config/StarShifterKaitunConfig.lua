---Config
repeat wait() until game:IsLoaded() and game.Players.LocalPlayer
getgenv().Key = "Enter Your Key"
    getgenv().StarShifterHubKaitun = {
        ["Hide UI"] = false,
        ["White Screen"] = true,
        ["Delete Map"] = true,
        ["BoostFps"] = true,
        ["LockFps"] = {
            ["Enabled"] = true,
            ["Fps"] = 15,
        },
        ["Items"] = {
            ["Saber"] = true,
            ["Godhuman"] = true,
            ["CursedDualKatana"] = true,
            ["SkullGuitar"] = true,
            ["Mirror Fractal"] = true, 
            ["Valkyrie Helment"] = true,
            ["Upgrade Race V2-V3"] = true,
            ["Auto Pull Lever"] = true,
        },
        ["Rare Items"] = {
            ["Ghoul"] = false, --- Auto Hop Find Cursed Captain to get Hellfire Torch and Farm
            ["Cyborg"] = false, --- Auto Collect Chests For Fist Of Darkness and Kill Law
            ["Rainbow Haki"] = false, --- Auto Hop Boss
            ["Rengoku"] = false,
            ["Dragon Trident"] = false, 
            ["Pole (1st Form)"] = false,
            ["Gravity Blade"]  = false,
        },
        ["God Chalice"] = {
            ["Spawn Rip Indra"] = false, --- Will Collect and Craft Legendary Haki then Summon him
            ["Spawn Dough King"] = true, --- Will Farm Cacao and Craft Sweet Chalice
        },
        ["Hop Method"] = {
            ["Hop Server Less People If Have Player Near"] = false,
            ["Hop Find Rip Indra Get Valkyrie Helm or Get Tushita"] = true, 
            ["Hop Find Dough King Get Mirror Fractal"] = true,
            ["Hop Find Raids Castle [CDK]"] = true,
            ["Hop Find Cake Queen [CDK]"] = true,
            ["Hop Find Soul Reaper [CDK]"] = true,
            ["Hop Find Darkbeard [SG]"] = true,
            ["Hop Find Mirage [ Pull Lever ]"] = true,
        },
        ["Farm Fragments"] = { --- hop server find fruits and raid
            ["Enabled"] = false,
            ["Lock"] = 50000
        },
        ["Farm Mastery"] = {
            ["Melee"] = false,
            ["Sword"] = true,
        },
        ["Haki"] = { --- will buy haki
            ["Enhancement"] = true,
            ["Skyjump"] = true,
            ["Flash Step"] = true,
            ["Observation"] = true,
        },
        ["Sniper Fruit Shop"] = {
            ["Enabled"] = true, -- Auto Buy Fruit in Shop Mirage and Normal
            ["Fruit"] = {"Leopard-Leopard","Kitsune-Kitsune","Dragon-Dragon","Dough-Dough"},
        },
        ["Lock Fruit"] = {"Leopard-Leopard","Kitsune-Kitsune","Dragon-Dragon","Yeti-Yeti","Gas-Gas","Dough-Dough","T-rex-T-rex","Tiger-Tiger"},
        ["Webhook"] = {
            ["Enabled"] = false,
            ["Link"] = "",
        },
        ["Auto Text"] = { --- Will text per 5min
            ["Enabled"] = false,
            ["Text"] = "skid config banini"
        },
    }
loadstring(game:HttpGet(""))