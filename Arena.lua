local _, ns = ...
local Engine, Arena = ns.Engine, {}
ns.Arena = Arena

-- Raid opponents repeat five attacks against four rotating squads. This
-- shifts the heaviest hit to a different squad on each trip through the cycle.
local dungeon = {
    { maxHP =  32, hits = {  3,  6,  4,  8 } },
    { maxHP =  42, hits = {  5,  4,  8,  7 } },
    { maxHP =  54, hits = {  7, 10,  5,  9 } },
    { maxHP =  68, hits = {  5, 10,  7, 14 } },
    { maxHP =  84, hits = { 10,  5, 14,  9 } },
    { maxHP =  98, hits = {  7, 12,  8, 16 } },
    { maxHP = 114, hits = { 13,  8, 16, 11 } },
    { maxHP = 132, hits = {  8, 16,  9, 20 } },
    { maxHP = 151, hits = { 11, 21,  9, 17 } },
    { maxHP = 174, hits = { 12, 22, 10, 24 } },
    { maxHP = 197, hits = { 24, 13, 12, 28 } },
    { maxHP = 225, hits = { 14, 27, 15, 34 } },
}
local raid = {
    { maxHP =  90, hits = {  7, 11,  8, 14,  9 } },
    { maxHP = 114, hits = { 11,  8, 14,  9, 15 } },
    { maxHP = 136, hits = { 12, 16,  9, 15, 11 } },
    { maxHP = 162, hits = { 10, 17, 12, 20, 11 } },
    { maxHP = 190, hits = { 18, 11, 20, 14, 16 } },
    { maxHP = 222, hits = { 11, 19, 13, 23, 17 } },
    { maxHP = 258, hits = { 21, 14, 24, 18, 16 } },
    { maxHP = 302, hits = { 14, 24, 15, 28, 21 } },
    { maxHP = 350, hits = { 18, 30, 15, 24, 22 } },
    { maxHP = 402, hits = { 18, 33, 16, 30, 24 } },
    { maxHP = 456, hits = { 35, 20, 18, 38, 21 } },
    { maxHP = 515, hits = { 20, 36, 23, 43, 26 } },
}
local modes = {
    dungeon = { size = 5, team = "team", progress = "cleared", stages = dungeon },
    raid = { size = 20, team = "raidTeam", progress = "raidCleared", stages = raid },
}
Arena.STAGES = #dungeon

-- Only characters occupy team slots. Equipment stats come from their wearer.
local heroes = {}
for _, card in ipairs(ns.Cards) do
    heroes[card.id] = card
    local i = card.era
    if dungeon[i] and card.rarity == 5 then
        local reward = i % 4 == 0 and 200 or 100
        dungeon[i].enemy, dungeon[i].reward = card, reward
        raid[i].enemy, raid[i].reward = card, reward * 2
    end
end

function Arena.Size(mode)
    local rule = modes[mode or "dungeon"]
    return rule and rule.size
end

function Arena.Stage(number, mode)
    local rule = modes[mode or "dungeon"]
    return rule and rule.stages[number]
end

-- Rank equipped characters once. Deal a full raid across all four squads
-- so the highest-level characters don't all end up in the first five slots.
function Arena.Auto(db, mode)
    local rule = modes[mode or "dungeon"]
    if not rule then return nil, "Unknown battle mode." end
    local owned, team = {}, {}
    for _, card in ipairs(ns.Cards) do
        if db.cards[card.id] then
            local power, guard = Engine.Attributes(db, card)
            owned[#owned + 1] = { id = card.id, score = power + guard, power = power }
        end
    end
    table.sort(owned, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.power ~= b.power then return a.power > b.power end
        return a.id < b.id
    end)
    local count = math.min(rule.size, #owned)
    for i = 1, count do
        local slot = i
        if count == 20 then slot = (i - 1) % 4 * 5 + math.ceil(i / 4) end
        team[slot] = owned[i].id
    end
    db[rule.team] = team
    return team
end

function Arena.Init(db)
    for mode, rule in pairs(modes) do
        local n = db[rule.progress]
        if type(n) ~= "number" or not (n > 0 and n < math.huge) then n = 0 end
        db[rule.progress] = math.min(math.floor(n), Arena.STAGES)
        local saved = db[rule.team]
        local used, team = {}, {}
        if type(saved) == "table" then
            for slot = 1, rule.size do
                local id = saved[slot]
                if heroes[id] and db.cards[id] and not used[id] then
                    team[#team + 1], used[id] = id, true
                end
            end
        end
        db[rule.team] = team
        if #team == 0 then Arena.Auto(db, mode) end
    end
    return db
end

function Arena.Toggle(db, id, mode)
    local rule = modes[mode or "dungeon"]
    if not rule then return nil, "Unknown battle mode." end
    if not heroes[id] or not db.cards[id] then return nil, "Choose an owned character." end
    local team = db[rule.team]
    for i, member in ipairs(team) do
        if member == id then
            table.remove(team, i)
            return true
        end
    end
    if #team >= rule.size then return nil, "Remove a character to make room." end
    team[#team + 1] = id
    return true
end

-- The caller holds this snapshot outside the save. Changing gear, swapping
-- characters or switching collections cannot change an active battle.
function Arena.Start(db, number, mode)
    mode = mode or "dungeon"
    local rule = modes[mode]
    local stage = Arena.Stage(number, mode)
    if not stage or not stage.enemy then return nil, "Unknown stage." end
    if number > db[rule.progress] + 1 then return nil, "Clear the previous stage first." end
    local selected = db[rule.team]
    if #selected ~= rule.size then return nil, "Choose " .. rule.size .. " different characters." end
    local team, used, hp = {}, {}, 14
    for i = 1, rule.size do
        local id = selected[i]
        local card = heroes[id]
        if not card or not db.cards[id] or used[id] then return nil, "Choose distinct owned characters." end
        local power, guard, level = Engine.Attributes(db, card)
        team[i] = { card = card, power = power, guard = guard, level = level }
        hp, used[id] = hp + guard, true
    end
    return {
        db = db, mode = mode, stage = number, team = team, hp = hp, maxHP = hp,
        enemy = stage.enemy, enemyHP = stage.maxHP, enemyMaxHP = stage.maxHP,
        incoming = stage.hits[1], turn = 1, charge = 0, status = "active", reward = 0,
    }
end

function Arena.Squad(fight)
    if fight.mode == "raid" then return (fight.turn - 1) % 4 + 1 end
    return 1
end

-- Preview and Play use absolute slot numbers, even in a rotating raid.
function Arena.Preview(fight, slot, action)
    if fight.status ~= "active" then return nil, "This battle is over." end
    local member = fight.team[slot]
    if not member then return nil, "Choose a team member." end
    if math.ceil(slot / 5) ~= Arena.Squad(fight) then return nil, "Choose a member of the active squad." end
    if slot == fight.rest then return nil, "This card is resting." end
    local strike, block = member.power + 4, member.guard + 2
    if action == "strike" then return strike, 0 end
    if action == "guard" then return math.floor(member.power / 2) + 1, block end
    if action == "burst" then
        if fight.charge < 3 then return nil, "Burst needs 3 charge." end
        return strike * 2, block
    end
    return nil, "Unknown action."
end

function Arena.Play(fight, slot, action)
    local hit, block = Arena.Preview(fight, slot, action)
    if not hit then return nil, block end
    local last = { damage = math.min(fight.enemyHP, hit), blocked = 0, taken = 0 }
    fight.last = last
    fight.charge = action == "burst" and 0 or math.min(3, fight.charge + 1)
    fight.rest = fight.mode == "dungeon" and slot or nil
    fight.enemyHP = fight.enemyHP - last.damage
    local db, rule = fight.db, modes[fight.mode]
    local stage = rule.stages[fight.stage]
    if fight.enemyHP == 0 then
        fight.status, fight.incoming = "won", 0
        -- Check current progress at victory so a replay or a second snapshot
        -- of this same fight can never grant another first-clear bonus.
        if db[rule.progress] + 1 == fight.stage then
            db[rule.progress] = fight.stage
            db.coins = db.coins + stage.reward
            fight.reward = stage.reward
        end
        return true
    end
    last.blocked = math.min(block, fight.incoming)
    last.taken = math.min(fight.hp, fight.incoming - last.blocked)
    fight.hp = fight.hp - last.taken
    if fight.hp == 0 then
        fight.status, fight.incoming = "lost", 0
    else
        fight.incoming = stage.hits[fight.turn % #stage.hits + 1]
        fight.turn = fight.turn + 1
    end
    return true
end
