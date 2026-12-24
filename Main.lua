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
    "Mythic heroes",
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
    Engine.Grant(ns.trial, "weapon", 3)
    ns.trial.coins = ns.trial.coins + 600
    ns.Book.Show("packs")
end

-- A separate sample roster lets players compare fresh and upgraded teams.
-- Extra gear copies cover every slot even if the two rosters do not overlap.
local function supply(level)
    if not ns.trial then ns.Test() end
    local db = ns.trial
    for _, roster in ipairs({ ns.Cards, ns.Gear }) do
        for _, card in ipairs(roster) do
            if not card.raidOnly then
                db.cards[card.id] = math.max(card.gear and 6 or 3, db.cards[card.id] or 0)
            end
            -- A level boost also applies to Mythics already in this trial.
            if db.cards[card.id] then
                db.levels[card.id] = math.max(level, db.levels[card.id] or 1)
            end
        end
    end
    db.wish = nil
    if #db.team < 5 then ns.Arena.Auto(db) end
    if #db.raidTeam < 20 then ns.Arena.Auto(db, "raid") end
    Engine.EquipTeam(db, db.team)
    Engine.EquipTeam(db, db.raidTeam)
    ns.Book.Show("arena")
end

function ns.Spar() supply(1) end
function ns.Veteran() supply(7) end

-- Supply a dungeon party with five complete sets in the temporary book.
-- Leave any additional copies worn by the rest of the test roster in place.
function ns.TestSets()
    if not ns.trial then ns.Test() end
    local db = ns.trial
    ns.Book.Reset()
    db.team = {}
    for _, hero in ipairs(ns.Cards) do
        local set = ns.Sets[hero.id]
        if set then
            db.team[#db.team + 1] = hero.id
            db.cards[hero.id] = db.cards[hero.id] or 1
            for _, slot in ipairs(ns.Slots) do
                local id = set[slot]
                if (db.equipped[hero.id] or {})[slot] ~= id then
                    db.cards[id] = math.max(db.cards[id] or 0, Engine.Used(db, id) + 1)
                    Engine.Equip(db, hero.id, id)
                end
            end
        end
    end
    ns.Book.ShowSets()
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

-- Only the temporary collection can prime either Mythic roll.
function ns.TestMythic()
    if not ns.trial then ns.Test() end
    for _, kind in ipairs({"raid","weapon"}) do
        if ns.trial.packs[kind]==0 then Engine.Grant(ns.trial,kind) end
    end
    ns.trial.mythicPreview = {raid=true,weapon=true}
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
    elseif cmd == "veteran" then
        ns.Veteran()
    elseif cmd == "mythic" then
        ns.TestMythic()
    elseif cmd == "sets" then
        ns.TestSets()
    elseif cmd == "minimap" and ns.Minimap then
        ns.Minimap.Reset()
    elseif cmd == "bonus" then
        ns.TestBonus()
    elseif cmd == "test" then
        ns.Test()
    elseif cmd == "live" then
        ns.Live()
    else
        message("/vof toggles the book. /vof shop buys and opens packs.")
        message("/vof forge upgrades cards. /vof armory equips gear. /vof arena opens solo battles.")
        message("/vof spar gives temporary geared teams. /vof veteran boosts your test roster to level 7.")
        message("/vof test adds temporary packs. /vof live leaves testing and discards test cards.")
        message("/vof bonus tests a wish and a Legendary. /vof mythic tests a Mythic hero and weapon.")
        message("/vof sets gives you five temporary Mythic heroes wearing their full sets.")
        message("/vof minimap resets the minimap button position.")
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
    if ns.Minimap then ns.Minimap.Start() end
    if ns.forever then
        ns.ZF.Start(function(encounterID) reward("BOSS_KILL", encounterID) end)
    end
end)
