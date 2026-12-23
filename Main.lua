local addonName, ns = ...
local Engine = ns.Engine
local events = CreateFrame("Frame")
local tracker = Engine.NewTracker()

-- The same card IDs are organized by location in Forever and era in Retail.
local foreverChapters = {
    "Hyjal Summit", "City of Dalaran", "Hall of Thanes",
    "Blackrock Depths", "Shaper's Terrace", "Krol'dok Stronghold",
    "Barrow Deeps", "The Drowned City", "Ruins of Lordaeron",
    "Upper Blackrock Spire", "Excavation Site: Wetlands", "Blackmaw Hold",
}
local interface = select(4, GetBuildInfo())
ns.forever = interface >= 16000 and interface < 20000
ns.Chapters = ns.forever and foreverChapters or ns.Eras

local function message(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd689Vault of Fables|r   " .. text)
end
ns.Message = message

function ns.Current()
    return ns.trial or VaultOfFablesDB
end

-- Trial progress is deliberately kept out of SavedVariables. Any real boss
-- defeated while testing still grants Coins to the account collection.
function ns.Test()
    if not ns.trial then
        ns.trial = Engine.Init()
        ns.Arena.Init(ns.trial)
        ns.Book.Reset()
    end
    Engine.Grant(ns.trial, "dungeon", 3)
    Engine.Grant(ns.trial, "raid", 3)
    Engine.Grant(ns.trial, "gear", 3)
    ns.trial.coins = ns.trial.coins + 600
    ns.Book.Show("packs")
end

-- Supply a starter team and spare copies so the whole upgrade loop can
-- be tried without a kill. Never change the live team or repeat a payout.
function ns.Spar()
    if not ns.trial then ns.Test() end
    local db = ns.trial
    for _, roster in ipairs({ ns.Cards, ns.Gear }) do
        for i, card in ipairs(roster) do
            if card.gear or i % 3 == 0 then
                db.cards[card.id] = math.max(3, db.cards[card.id] or 0)
                db.levels[card.id] = db.levels[card.id] or 1
                if db.wish == card.id then db.wish = nil end
            end
        end
    end
    if #db.team < 5 then ns.Arena.Auto(db) end
    if #db.raidTeam < 20 then ns.Arena.Auto(db, "raid") end
    ns.Book.Show("arena")
end

function ns.Live()
    if ns.trial then
        ns.trial = nil
        ns.Book.Reset()
    end
    ns.Book.Show("packs")
end

-- A shortcut for previewing a wish and the Legendary guarantee together.
-- Only mutate the temporary table, even when called from a live session.
function ns.TestBonus()
    if not ns.trial then ns.Test() end
    local db = ns.trial
    local cycle = Engine.BONUS_EVERY
    local staged = math.max(Engine.PITY - 1, db.opened + cycle - 1 - db.opened % cycle)
    db.simulated = (db.simulated or 0) + (staged - db.opened)
    db.opened = staged
    db.dry = Engine.PITY - 1
    for _, kind in ipairs({ "dungeon", "raid", "gear" }) do
        if db.packs[kind] == 0 then Engine.Grant(db, kind) end
    end
    local gearStage = math.max(Engine.PITY-1, db.gearOpened + cycle - 1 - db.gearOpened % cycle)
    db.simulated = db.simulated + (gearStage - db.gearOpened)
    db.gearOpened, db.gearDry = gearStage, Engine.PITY-1
    ns.Book.Show("packs")
end

local function command(input)
    local cmd = string.lower(input:match("^%s*(%S*)"))
    if cmd == "" then
        ns.Book.Toggle()
    elseif cmd == "book" or cmd == "packs" or cmd == "arena" or cmd == "forge" or cmd == "armory" then
        ns.Book.Show(cmd)
    elseif cmd == "shop" then
        ns.Book.Show("packs")
    elseif cmd == "spar" then
        ns.Spar()
    elseif cmd == "bonus" then
        ns.TestBonus()
    elseif cmd == "test" then
        ns.Test()
    elseif cmd == "live" then
        ns.Live()
    else
        message("/vof toggles the book. /vof shop buys and opens packs.")
        message("/vof forge upgrades cards. /vof armory equips gear. /vof arena opens solo battles.")
        message("/vof spar lets you try the Arena and Forge with temporary cards.")
        message("/vof test adds temporary packs. /vof live leaves testing and discards test cards.")
        message("/vof bonus sets up a temporary pack with a wish bonus and a guaranteed Legendary.")
    end
end

local function reward(event, id, success)
    local inside, instanceType = IsInInstance()
    if not inside then return end
    local kind = Engine.Reward(tracker, event, instanceType, id, success, GetTime())
    if not kind then return end
    local coins = Engine.Earn(VaultOfFablesDB, kind)
    local hint = ns.trial and "Use /vof live to spend them." or "Buy packs with /vof shop."
    message("|cffffd689+" .. coins .. " Coins|r  (" .. VaultOfFablesDB.coins .. " total)  " .. hint)
    if not ns.trial then ns.Book.Refresh() end
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, id, _, _, _, success)
    if event ~= "ADDON_LOADED" then return reward(event, id, success) end
    if id ~= addonName then return end
    self:UnregisterEvent(event)
    VaultOfFablesDB = Engine.Init(VaultOfFablesDB)
    ns.Arena.Init(VaultOfFablesDB)
    SLASH_VAULTOFFABLES1 = "/vof"
    SLASH_VAULTOFFABLES2 = "/fables"
    SlashCmdList.VAULTOFFABLES = command
    self:RegisterEvent("ENCOUNTER_END")
    self:RegisterEvent("BOSS_KILL")
    if ns.forever then
        ns.ZF.Start(function(encounterID) reward("BOSS_KILL", encounterID) end)
    end
end)
