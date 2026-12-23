local _, ns = ...
local Engine = {}
ns.Engine = Engine
Engine.BONUS_EVERY = 10
Engine.PITY = 20
Engine.PRICE = { dungeon = 100, raid = 200, gear = 100 }
Engine.REWARD = { dungeon = 100, raid = 200 }
Engine.FORGE_COST = 200
Engine.DUST = { 5, 10, 15, 25, 40 }
Engine.MAX_LEVEL = 10
local upgradeRate = { 5, 10, 20, 40, 100 }

-- Each row gives percentages from Common through Legendary. The last
-- slot has its own distribution so even the minimum result is guaranteed.
local rules = {
    dungeon = {
        size = 3,
        regular = { 54, 28, 13,  4, 1 },
        final   = {  0, 65, 25,  8, 2 },
    },
    raid = {
        size = 5,
        regular = { 34, 32, 21, 10, 3 },
        final   = {  0,  0, 66, 27, 7 },
    },
}
rules.gear = rules.dungeon

-- Let the in-game guide read the same base odds as the draw code.
function Engine.Odds(kind, final)
    local rule = rules[kind]
    return unpack(final and rule.final or rule.regular)
end

local byID = {}
local function catalog(cards, opened, dry, target)
    local set = {
        cards = cards, byID = {}, pools = { {}, {}, {}, {}, {} },
        opened = opened, dry = dry, target = target,
    }
    for _, card in ipairs(cards) do
        local pool = set.pools[card.rarity]
        pool[#pool + 1] = card
        set.byID[card.id] = card
        byID[card.id] = card
    end
    return set
end
local characters = catalog(ns.Cards, "opened", "dry", "target")
local gear = catalog(ns.Gear or {}, "gearOpened", "gearDry", "gearTarget")

function Engine.Card(id)
    return byID[id]
end

function Engine.Wish(db, id)
    if id ~= nil then
        if not characters.byID[id] then return nil, "Choose a character to wish for." end
        if db.cards[id] then return nil, "You already own that card." end
        db.target = nil
    end
    db.wish = id
    return true
end

function Engine.GetWish(db)
    if db.wish and not db.cards[db.wish] then return characters.byID[db.wish] end
    return nil
end

-- Each album has a separate tenth-pack bonus. An optional third argument
-- limits cancellation to gear (true) or characters (false).
function Engine.Target(db, id, gearOnly)
    if id == nil then
        if gearOnly ~= true then db.target = nil end
        if gearOnly ~= false then db.gearTarget = nil end
        return true
    end
    if not byID[id] or not db.cards[id] then return nil, "Collect this card first." end
    if not Engine.UpgradeCost(db, id) then return nil, "Card is already at maximum level." end
    if gear.byID[id] then
        db.gearTarget = id
    else
        db.target, db.wish = id, nil
    end
    return true
end

function Engine.Wearer(db, gearID)
    for id, equipped in pairs(db.equipped) do
        if equipped == gearID then return id end
    end
    return nil
end

function Engine.Equip(db, characterID, gearID)
    if not characters.byID[characterID] or not db.cards[characterID] then
        return nil, "Collect this character first."
    end
    if gearID ~= nil then
        if not gear.byID[gearID] or not db.cards[gearID] then
            return nil, "Collect this gear first."
        end
        local wearer = Engine.Wearer(db, gearID)
        if wearer and wearer ~= characterID then
            return nil, "Already equipped by " .. (characters.byID[wearer].name or wearer) .. "."
        end
    end
    db.equipped[characterID] = gearID
    return true
end

local function quantity(value)
    if type(value) == "number" and value > 0 and value < math.huge then
        return math.floor(value)
    end
    return 0
end

function Engine.Init(db)
    if type(db) ~= "table" then db = {} end
    if type(db.packs) ~= "table" then db.packs = {} end
    if type(db.cards) ~= "table" then db.cards = {} end
    for kind in pairs(rules) do
        db.packs[kind] = quantity(db.packs[kind])
    end
    db.opened = quantity(db.opened)
    db.dry = math.min(quantity(db.dry), Engine.PITY - 1)
    db.gearOpened = quantity(db.gearOpened)
    db.gearDry = math.min(quantity(db.gearDry), Engine.PITY - 1)
    db.coins = quantity(db.coins)
    db.dust = quantity(db.dust)
    local levels = type(db.levels) == "table" and db.levels or {}
    db.levels = {}
    -- Preserve old IDs so a temporary catalog change never erases a stack.
    for id, count in pairs(db.cards) do
        local n = quantity(count)
        if type(id) == "string" and id ~= "" and n > 0 then
            db.cards[id] = n
            db.levels[id] = math.max(1, math.min(Engine.MAX_LEVEL, quantity(levels[id])))
        else
            db.cards[id] = nil
        end
    end
    if not characters.byID[db.target] or not Engine.UpgradeCost(db, db.target) then db.target = nil end
    if not gear.byID[db.gearTarget] or not Engine.UpgradeCost(db, db.gearTarget) then db.gearTarget = nil end
    if db.target or not Engine.GetWish(db) then db.wish = nil end
    -- Restore in catalog order so a corrupt double assignment consistently
    -- keeps the first character. Unowned or invalid pairings are ignored.
    local equipped = type(db.equipped) == "table" and db.equipped or {}
    db.equipped = {}
    for _, card in ipairs(ns.Cards) do
        if equipped[card.id] then Engine.Equip(db, card.id, equipped[card.id]) end
    end
    return db
end

function Engine.Stats(db, gearOnly)
    local unique, total = 0, 0
    for _, card in ipairs(gearOnly and gear.cards or ns.Cards) do
        local count = db.cards[card.id]
        if count then
            unique = unique + 1
            total = total + count
        end
    end
    return unique, total
end

function Engine.Grant(db, kind, count)
    if not rules[kind] then return nil, "Unknown pack type." end
    if count == nil then count = 1 end
    if count == 0 or quantity(count) ~= count then
        return nil, "Pack count must be a positive whole number."
    end
    db.packs[kind] = db.packs[kind] + count
    return db.packs[kind]
end

function Engine.Earn(db, kind)
    local amount = Engine.REWARD[kind]
    if not amount then return nil, "Unknown reward type." end
    db.coins = db.coins + amount
    return amount
end

local function purchase(db, kind, currency, cost)
    if not cost then return nil, "Unknown pack type." end
    if db[currency] < cost then return nil, "Not enough " .. currency .. "." end
    local total, err = Engine.Grant(db, kind)
    if not total then return nil, err end
    db[currency] = db[currency] - cost
    return total
end

function Engine.Buy(db, kind)
    return purchase(db, kind, "coins", Engine.PRICE[kind])
end

function Engine.Forge(db)
    return purchase(db, "raid", "dust", Engine.FORGE_COST)
end

function Engine.Extras(db, keepSpare)
    local keep = keepSpare and 2 or 1
    local copies, dust = 0, 0
    for _, card in pairs(byID) do
        local count = db.cards[card.id] or 0
        if count > keep then
            copies = copies + count - keep
            dust = dust + (count - keep) * Engine.DUST[card.rarity]
        end
    end
    return copies, dust
end

function Engine.Salvage(db, id, count)
    local card = byID[id]
    if not card then return nil, "Unknown card." end
    if count == 0 or quantity(count) ~= count then
        return nil, "Copy count must be a positive whole number."
    end
    if count >= (db.cards[id] or 0) then return nil, "Keep at least one copy." end
    local dust = count * Engine.DUST[card.rarity]
    db.cards[id] = db.cards[id] - count
    db.dust = db.dust + dust
    return dust
end

function Engine.SalvageAll(db, keepSpare)
    local keep = keepSpare and 2 or 1
    local gained = 0
    for _, card in pairs(byID) do
        local count = db.cards[card.id] or 0
        if count > keep then gained = gained + Engine.Salvage(db, card.id, count - keep) end
    end
    if gained == 0 then return nil, "No extra copies to salvage." end
    return gained
end

-- A locked card previews its base attributes. Upgrades belong to the
-- card ID, so salvaging extra copies always keeps the current level.
function Engine.Level(db, id)
    if not byID[id] then return nil end
    return db.levels[id] or 1
end

function Engine.Attributes(db, card)
    local level = type(card) == "table" and Engine.Level(db, card.id)
    if not level then return nil, "Unknown card." end
    if gear.byID[card.id] then
        return card.power + math.floor(level / 2), card.guard + math.floor((level - 1) / 2), level
    end
    local power, guard = card.power + level - 1, card.guard + level - 1
    local item = gear.byID[db.equipped[card.id]]
    if item then
        local extraPower, extraGuard = Engine.Attributes(db, item)
        power, guard = power + extraPower, guard + extraGuard
    end
    return power, guard, level
end

function Engine.UpgradeCost(db, id)
    local level = Engine.Level(db, id)
    if not level or not db.cards[id] or level >= Engine.MAX_LEVEL then return nil end
    return upgradeRate[byID[id].rarity] * level
end

function Engine.Upgrade(db, id)
    if not byID[id] then return nil, "Unknown card." end
    if not db.cards[id] then return nil, "Collect this card first." end
    local cost = Engine.UpgradeCost(db, id)
    if not cost then return nil, "Card is already at maximum level." end
    if db.cards[id] < 2 then return nil, "You need a matching spare copy." end
    if db.dust < cost then return nil, "Not enough dust." end
    db.cards[id] = db.cards[id] - 1
    db.dust = db.dust - cost
    db.levels[id] = Engine.Level(db, id) + 1
    if db.levels[id] == Engine.MAX_LEVEL then
        if db.target == id then db.target = nil end
        if db.gearTarget == id then db.gearTarget = nil end
    end
    return db.levels[id]
end

local function draw(odds, random, pools)
    local roll = random(100)
    for rarity, chance in ipairs(odds) do
        if roll <= chance then
            local pool = pools[rarity]
            if #pool == 0 then return nil end
            return pool[random(#pool)]
        end
        roll = roll - chance
    end
end

-- Choose uniformly among unowned cards in the requested pool. If none
-- remain, both the bonus and the Legendary guarantee award a Legendary.
local function drawMissing(db, pool, random, excluded, fallback)
    local choices = {}
    for _, card in ipairs(pool) do
        if not db.cards[card.id] and not (excluded and excluded[card.id]) then
            choices[#choices + 1] = card
        end
    end
    if #choices == 0 then choices = fallback or pool end
    if #choices > 0 then return choices[random(#choices)] end
end

function Engine.Open(db, kind, random)
    local rule = rules[kind]
    if not rule then return nil, "Unknown pack type." end
    if db.packs[kind] < 1 then return nil, "No " .. kind .. " packs left." end

    -- Draw the full pack before touching saved data. A missing rarity pool
    -- should leave the pack available until the catalog has been repaired.
    random = random or math.random
    local set = kind == "gear" and gear or characters
    local opened, dry = db[set.opened] + 1, db[set.dry] + 1
    local results, legendary = {}, false
    for slot = 1, rule.size do
        local odds = slot == rule.size and rule.final or rule.regular
        local card = draw(odds, random, set.pools)
        if not card then return nil, "Missing cards in the catalog." end
        results[slot] = { card = card }
        if card.rarity == 5 then legendary = true end
    end

    -- Resolve the final standard slot before choosing the extra card.
    -- An earlier natural Legendary preserves the original final draw.
    if not legendary and dry >= Engine.PITY then
        local card = drawMissing(db, set.pools[5], random)
        if not card then return nil, "Missing Legendary cards in the catalog." end
        results[rule.size] = { card = card, pity = true }
        legendary = true
    end
    if opened % Engine.BONUS_EVERY == 0 then
        -- A requested spare always arrives, even if a normal slot in the
        -- same pack already yielded this card. Wishes only grant new IDs.
        local card = set.byID[db[set.target]]
        local targeted = card ~= nil
        if not targeted then
            local excluded = {}
            for _, result in ipairs(results) do excluded[result.card.id] = true end
            card = set == characters and Engine.GetWish(db)
            if not card or excluded[card.id] then
                card = drawMissing(db, set.cards, random, excluded, set.pools[5])
            end
        end
        if not card then return nil, "Missing bonus cards in the catalog." end
        results[rule.size + 1] = { card = card, bonus = true, targeted = targeted }
        if card.rarity == 5 then legendary = true end
    end

    db.packs[kind] = db.packs[kind] - 1
    db[set.opened] = opened
    db[set.dry] = legendary and 0 or dry
    for _, result in ipairs(results) do
        local id = result.card.id
        local before = db.cards[id] or 0
        result.isNew = before == 0
        db.cards[id] = before + 1
        if result.isNew then db.levels[id] = 1 end
        result.count = db.cards[id]
        if db.wish == id then db.wish = nil end
        if result.targeted then db[set.target] = nil end
    end
    return results
end

-- Keep this session-only state separate from account progress. A boss
-- can report both events in either order, even while other bosses die.
local sources = { party = "dungeon", raid = "raid" }
local duplicateWindow = 10

function Engine.NewTracker()
    return { party = {}, raid = {} }
end

function Engine.Reward(tracker, event, instanceType, encounterID, success, now)
    if issecretvalue and (issecretvalue(encounterID) or issecretvalue(success)) then return end
    local kind = sources[instanceType]
    if not kind then return end
    if event ~= "BOSS_KILL" and not (event == "ENCOUNTER_END" and success == 1) then return end
    if type(encounterID) ~= "number" or encounterID <= 0 then return end
    local last = tracker[instanceType][encounterID]
    if last and now - last < duplicateWindow then return end
    tracker[instanceType][encounterID] = now
    return kind
end
