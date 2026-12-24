local _, ns = ...
local Engine = {}
ns.Engine = Engine
Engine.BONUS_EVERY = 10
Engine.PITY = 20
Engine.PRICE = { dungeon = 100, raid = 500, gear = 250, weapon = 500 }
Engine.REWARD = { dungeon = 10, raid = 250 }
Engine.DUST = { 0.5, 0.5, 0.5, 0.5, 0.5, 0.5 }
Engine.MYTHIC_CHANCE = 0.5
Engine.MAX_LEVEL = 10
local upgradeRate = { 5, 10, 20, 40, 100, 200 }
local mythicRoll = 100 / Engine.MYTHIC_CHANCE

-- Integer weights from Common through Legendary. Raid and weapon packs
-- share a separate distribution in the last slot.
local rules = {
    dungeon = {
        size = 3, total = 1000,
        regular = { 840, 130, 25, 4, 1 },
    },
    raid = {
        size = 5, total = 100,
        regular = { 34, 32, 21, 10, 3 },
        final   = {  0,  0, 66, 27, 7 },
    },
    gear = {
        size = 4, total = 100,
        regular = { 54, 28, 13, 4, 1 },
    },
}
rules.weapon = { size = 3, total = rules.raid.total, regular = rules.raid.regular, final = rules.raid.final }

-- Let the in-game guide read the same base odds as the draw code.
function Engine.Odds(kind, final)
    local rule = rules[kind]
    local weights = final and rule.final or rule.regular
    local odds = {}
    for i, weight in ipairs(weights) do odds[i] = weight * 100 / rule.total end
    return unpack(odds)
end

local byID = {}
local function catalog(cards, opened, dry, target)
    local set = {
        cards = cards, byID = {}, pools = { {}, {}, {}, {}, {} },
        base = {}, baseByID = {}, mythics = {},
        opened = opened, dry = dry, target = target,
    }
    for _, card in ipairs(cards) do
        set.byID[card.id] = card
        byID[card.id] = card
        -- Separate the two catalogs up front so no completion reward,
        -- wish, target or ordinary rarity roll can select a Mythic.
        if card.raidOnly or card.rarity == 6 then
            set.mythics[#set.mythics + 1] = card
        else
            local pool = set.pools[card.rarity]
            pool[#pool + 1] = card
            set.base[#set.base + 1] = card
            set.baseByID[card.id] = card
        end
    end
    return set
end
local characters = catalog(ns.Cards, "opened", "dry", "target")
local gear = catalog(ns.Gear or {}, "gearOpened", "gearDry", "gearTarget")
local slots = ns.Slots or {}
local slotIndex, slotPools = {}, {}
for index, name in ipairs(slots) do
    slotIndex[name] = index
    slotPools[index] = { {}, {}, {}, {}, {} }
end
for _, item in ipairs(gear.base) do
    local pool = slotPools[slotIndex[item.slot]][item.rarity]
    pool[#pool + 1] = item
end

function Engine.Card(id)
    return byID[id]
end

function Engine.Wish(db, id)
    if id ~= nil then
        if not characters.baseByID[id] then return nil, "Choose a non-Mythic character to wish for." end
        if db.cards[id] then return nil, "You already own that card." end
        db.target = nil
    end
    db.wish = id
    return true
end

function Engine.GetWish(db)
    if db.wish and not db.cards[db.wish] then return characters.baseByID[db.wish] end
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
    if not characters.baseByID[id] and not gear.baseByID[id] then return nil, "Mythics cannot be targeted." end
    if not Engine.UpgradeCost(db, id) then return nil, "Card is already at maximum level." end
    if gear.byID[id] then
        db.gearTarget = id
    else
        db.target, db.wish = id, nil
    end
    return true
end

function Engine.Wearer(db, gearID)
    local item = gear.byID[gearID]
    if not item then return nil end
    for _, hero in ipairs(ns.Cards) do
        local equipped = db.equipped[hero.id]
        if equipped and equipped[item.slot] == gearID then return hero.id end
    end
    return nil
end

function Engine.Used(db, gearID)
    local item = gear.byID[gearID]
    if not item then return 0 end
    local used = 0
    for _, equipped in pairs(db.equipped) do
        if equipped[item.slot] == gearID then used = used + 1 end
    end
    return used
end

function Engine.Spares(db, id)
    return math.max(0, (db.cards[id] or 0) - math.max(1, Engine.Used(db, id)))
end

function Engine.GearCount(db, characterID)
    local equipped = db.equipped[characterID]
    if not equipped then return 0 end
    local count = 0
    for _ in pairs(equipped) do count = count + 1 end
    return count
end

local function matchesRole(hero, item)
    return hero.job ~= nil and hero.job == item.job
end

-- Only the wearer gets role and signature bonuses. The design's own
-- stats stay independent so they can be previewed on different heroes.
function Engine.Bonuses(db, heroID)
    local hero, equipped = characters.byID[heroID], db.equipped[heroID]
    if not hero or not equipped then return 0, 0, 0, 0 end
    local matched, signature = 0, 0
    for _, itemID in pairs(equipped) do
        local item = gear.byID[itemID]
        if matchesRole(hero, item) then matched = matched + 1 end
        if item.owner == heroID then signature = signature + 1 end
    end
    local full = signature == 4 and 4 or 0
    local extra = matched + signature
    if hero.job == "Tank" then return full, full + extra, matched, signature end
    return full + extra, full, matched, signature
end

function Engine.Equip(db, characterID, gearID, slotToUnequip)
    if not characters.byID[characterID] or not db.cards[characterID] then
        return nil, "Collect this character first."
    end
    local equipped = db.equipped[characterID] or {}
    if gearID == nil then
        if slotToUnequip == nil then
            db.equipped[characterID] = nil
        else
            if not slotIndex[slotToUnequip] then return nil, "Unknown equipment slot." end
            equipped[slotToUnequip] = nil
            if not next(equipped) then db.equipped[characterID] = nil end
        end
        return true
    end
    local item = gear.byID[gearID]
    if not item or not db.cards[gearID] then return nil, "Collect this gear first." end
    if equipped[item.slot] == gearID then return true end
    if Engine.Used(db, gearID) >= db.cards[gearID] then return nil, "All copies are equipped." end
    equipped[item.slot] = gearID
    db.equipped[characterID] = equipped
    return true
end

-- A matching role adds a point and breaks ties before catalog order.
local function bestAvailable(hero, choices)
    local best, bestScore, bestMatch = nil, -1, false
    for _, choice in ipairs(choices) do
        if choice.left > 0 then
            local match = matchesRole(hero, choice.item)
            local score = choice.score + (match and 1 or 0)
            if score > bestScore or (score == bestScore and match and not bestMatch) then
                best, bestScore, bestMatch = choice, score, match
            end
        end
    end
    return best
end

function Engine.EquipTeam(db, team)
    -- Reserve a free signature copy for its owner before any other team
    -- member can claim it. Never displace a manually equipped item.
    local members, added = {}, 0
    for _, id in ipairs(team) do
        if db.cards[id] then members[id] = characters.byID[id] end
    end
    for _, item in ipairs(gear.cards) do
        local id = item.owner
        if members[id] and not (db.equipped[id] and db.equipped[id][item.slot]) then
            if Engine.Equip(db, id, item.id) then added = added + 1 end
        end
    end

    -- Calculate available copies and their stats once for the whole team.
    local choices = {}
    for _, slot in ipairs(slots) do choices[slot] = {} end
    for _, item in ipairs(gear.cards) do
        local left = (db.cards[item.id] or 0) - Engine.Used(db, item.id)
        if left > 0 then
            local power, guard = Engine.Attributes(db, item)
            local pool = choices[item.slot]
            pool[#pool + 1] = { item = item, score = power + guard, left = left }
        end
    end
    for _, id in ipairs(team) do
        local hero = members[id]
        if hero then
            local equipped = db.equipped[id] or {}
            for _, slot in ipairs(slots) do
                if not equipped[slot] then
                    local best = bestAvailable(hero, choices[slot])
                    if best then
                        equipped[slot] = best.item.id
                        best.left = best.left - 1
                        added = added + 1
                    end
                end
            end
            if next(equipped) then db.equipped[id] = equipped end
        end
    end
    return added
end

function Engine.UnequipTeam(db, team)
    local removed = 0
    for _, id in ipairs(team) do
        removed = removed + Engine.GearCount(db, id)
        db.equipped[id] = nil
    end
    return removed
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
    -- Store Dust in readable units and validate in half-unit increments.
    db.dust = quantity(type(db.dust) == "number" and db.dust * 2) / 2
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
    if not characters.baseByID[db.target] or not Engine.UpgradeCost(db, db.target) then db.target = nil end
    if not gear.baseByID[db.gearTarget] or not Engine.UpgradeCost(db, db.gearTarget) then db.gearTarget = nil end
    if db.target or not Engine.GetWish(db) then db.wish = nil end
    -- Version 1.2 stored a single ID per wearer. Restore both formats
    -- in catalog order and discard assignments above the owned count.
    local equipped = type(db.equipped) == "table" and db.equipped or {}
    db.equipped = {}
    for _, card in ipairs(ns.Cards) do
        local saved = equipped[card.id]
        if type(saved) == "string" then
            Engine.Equip(db, card.id, saved)
        elseif type(saved) == "table" then
            for _, slot in ipairs(slots) do
                local item = gear.byID[saved[slot]]
                if item and item.slot == slot then Engine.Equip(db, card.id, item.id) end
            end
        end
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

function Engine.BaseStats(db, gearOnly)
    local cards = gearOnly and gear.base or characters.base
    local unique = 0
    for _, card in ipairs(cards) do
        if db.cards[card.id] then unique = unique + 1 end
    end
    return unique, #cards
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

function Engine.Buy(db, kind)
    local cost = Engine.PRICE[kind]
    if not cost then return nil, "Unknown pack type." end
    if db.coins < cost then return nil, "Not enough coins." end
    local total, err = Engine.Grant(db, kind)
    if not total then return nil, err end
    db.coins = db.coins - cost
    return total
end

function Engine.Extras(db, keepSpare)
    local keep = keepSpare and 1 or 0
    local copies, dust = 0, 0
    for _, card in pairs(byID) do
        local count = Engine.Spares(db, card.id)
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
    if count > Engine.Spares(db, id) then return nil, "Keep the last copy and all equipped copies." end
    local dust = count * Engine.DUST[card.rarity]
    db.cards[id] = db.cards[id] - count
    db.dust = db.dust + dust
    return dust
end

function Engine.SalvageAll(db, keepSpare)
    local keep = keepSpare and 1 or 0
    local gained = 0
    for _, card in pairs(byID) do
        local count = Engine.Spares(db, card.id)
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
    local equipped = db.equipped[card.id]
    if equipped then
        for _, gearID in pairs(equipped) do
            local extraPower, extraGuard = Engine.Attributes(db, gear.byID[gearID])
            power, guard = power + extraPower, guard + extraGuard
        end
        local bonusPower, bonusGuard = Engine.Bonuses(db, card.id)
        power, guard = power + bonusPower, guard + bonusGuard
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
    if Engine.Spares(db, id) < 1 then return nil, "You need a matching spare copy." end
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

local function draw(odds, total, random, pools)
    if not pools then return nil end
    local roll = random(total)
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

function Engine.Open(db, kind, random, forceMythic)
    local rule = rules[kind]
    if not rule then return nil, "Unknown pack type." end
    if db.packs[kind] < 1 then return nil, "No " .. kind .. " packs left." end

    -- Draw the full pack before touching saved data. A missing rarity pool
    -- should leave the pack available until the catalog has been repaired.
    random = random or math.random
    local weapon = kind == "weapon"
    local set = (kind == "gear" or weapon) and gear or characters
    local opened, dry = db[set.opened] + 1, db[set.dry] + 1
    local results, allCommon = {}, true
    for slot = 1, rule.size do
        local odds = slot == rule.size and rule.final or rule.regular
        local pools = set.pools
        if kind == "gear" then pools = slotPools[slot] end
        if weapon then pools = slotPools[slotIndex.Weapon] end
        local card = draw(odds, rule.total, random, pools)
        if not card then return nil, "Missing cards in the catalog." end
        results[slot] = { card = card }
        if card.rarity > 1 then allCommon = false end
    end

    -- One independent roll per eligible pack. The trial preview can force
    -- this replacement. A displaced Legendary cannot satisfy the guarantee.
    local preview = forceMythic == true and db == ns.trial
    if (kind == "raid" or weapon) and (preview or random(mythicRoll) == mythicRoll) then
        if #set.mythics == 0 then return nil, "Missing Mythic cards in the catalog." end
        local card = set.mythics[random(#set.mythics)]
        if not card then return nil, "Missing Mythic card in the catalog." end
        results[1] = { card = card, mythic = true }
    end
    local legendary = false
    for _, result in ipairs(results) do
        if result.card.rarity == 5 then legendary = true break end
    end

    -- Resolve the final standard slot before choosing the extra card.
    -- An earlier natural Legendary preserves the original final draw.
    if not weapon and not legendary and dry >= Engine.PITY then
        local card = drawMissing(db, set.pools[5], random)
        if not card then return nil, "Missing Legendary cards in the catalog." end
        local index = set == gear and slotIndex[card.slot] or rule.size
        results[index] = { card = card, pity = true }
        legendary = true
    elseif kind == "gear" and allCommon then
        -- Upgrade a uniformly selected slot only when the four original
        -- rolls missed the guarantee. Preserve the one-of-each layout.
        local index = random(rule.size)
        local pool = slotPools[index][2]
        if #pool == 0 then return nil, "Missing Uncommon gear in the catalog." end
        results[index] = { card = pool[random(#pool)] }
    end
    if not weapon and opened % Engine.BONUS_EVERY == 0 then
        -- A requested spare always arrives, even if a normal slot in the
        -- same pack already yielded this card. Wishes only grant new IDs.
        local card = set.baseByID[db[set.target]]
        local targeted = card ~= nil
        if not targeted then
            local excluded = {}
            for _, result in ipairs(results) do excluded[result.card.id] = true end
            card = set == characters and Engine.GetWish(db)
            if not card or excluded[card.id] then
                card = drawMissing(db, set.base, random, excluded, set.pools[5])
            end
        end
        if not card then return nil, "Missing bonus cards in the catalog." end
        results[rule.size + 1] = { card = card, bonus = true, targeted = targeted }
        if card.rarity == 5 then legendary = true end
    end

    db.packs[kind] = db.packs[kind] - 1
    if not weapon then
        db[set.opened] = opened
        db[set.dry] = legendary and 0 or dry
    end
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
