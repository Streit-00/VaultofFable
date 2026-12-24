local _, ns = ...
local Engine, Arena = ns.Engine, {}
ns.Arena = Arena

Arena.Jobs = { "Tank", "Healer", "Caster", "Melee", "Hunter" }
local heroes = {}
for _, card in ipairs(ns.Cards) do heroes[card.id] = card end

local function emptyCounts()
    return { Tank = 0, Healer = 0, Caster = 0, Melee = 0, Hunter = 0 }
end

-- Four repeating attacks per encounter. Starting on round nine every
-- further round adds another 50% of that attack's base damage.
Arena.ENRAGE = 9
local dungeon = {
    { maxHP =  140, hits = {  33,  45,  34,  41 } },
    { maxHP =  280, hits = {  55,  64,  51,  70 } },
    { maxHP =  440, hits = {  70,  95,  64,  97 } },
    { maxHP =  670, hits = {  97, 130, 107, 154 } },
    { maxHP =  740, hits = { 131, 107, 143, 127 } },
    { maxHP =  820, hits = { 103, 168, 120, 156 } },
    { maxHP =  910, hits = { 146, 127, 172, 147 } },
    { maxHP = 1000, hits = { 138, 183, 125, 195 } },
    { maxHP = 1090, hits = { 186, 148, 135, 225 } },
    { maxHP = 1190, hits = { 179, 216, 149, 214 } },
    { maxHP = 1280, hits = { 232, 160, 200, 243 } },
    { maxHP = 1390, hits = { 191, 262, 187, 272 } },
}
local raid = {
    { maxHP = 3250, hits = { 284, 388, 295, 451 } },
    { maxHP = 3470, hits = { 350, 424, 322, 443 } },
    { maxHP = 3720, hits = { 435, 362, 453, 314 } },
    { maxHP = 3950, hits = { 356, 458, 377, 547 } },
    { maxHP = 4300, hits = { 488, 353, 535, 476 } },
    { maxHP = 4560, hits = { 404, 561, 414, 620 } },
    { maxHP = 4860, hits = { 544, 474, 595, 533 } },
    { maxHP = 5170, hits = { 461, 617, 437, 736 } },
    { maxHP = 5460, hits = { 678, 502, 569, 653 } },
    { maxHP = 5770, hits = { 451, 741, 549, 806 } },
    { maxHP = 6110, hits = { 706, 602, 610, 845 } },
    { maxHP = 6490, hits = { 622, 798, 618, 920 } },
}
local modes = {
    dungeon = {
        size = 5, team = "team", progress = "cleared", stages = dungeon,
        required = { Tank = 1, Healer = 1, Caster = 1, Melee = 1, Hunter = 1 },
    },
    raid = {
        size = 20, team = "raidTeam", progress = "raidCleared", stages = raid,
        required = { Tank = 2, Healer = 4, Caster = 5, Melee = 5, Hunter = 4 },
    },
}
Arena.STAGES = #dungeon
for _, card in ipairs(ns.Cards) do
    local i = card.era
    if dungeon[i] and card.rarity == 5 then
        dungeon[i].enemy, dungeon[i].reward = card, 10 + 5 * (i - 1)
        raid[i].enemy, raid[i].reward = card, Engine.PRICE.dungeon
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

-- Store an absolute reset time once per claim. Reloading, switching heroes
-- or changing the computer's clock cannot move this deadline forward.
local function seconds(api)
    if type(api) ~= "function" then return end
    local ok, value = pcall(api)
    if not ok or (issecretvalue and issecretvalue(value)) then return end
    if type(value) == "number" and value > 0 and value < math.huge then return value end
end

local function serverTime()
    -- The offline demo has no WoW clock. Keep it on the same simulated day.
    return seconds(GetServerTime) or 0
end

local function nextReset()
    local now = serverTime()
    local remaining = seconds(C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset)
        or seconds(GetQuestResetTime)
    if remaining then return now + math.ceil(remaining) end
    -- No regional reset API. Use the next UTC midnight.
    return now - now % 86400 + 86400
end

function Arena.RaidReady(db)
    return serverTime() >= (db.raidResetAt or 0)
end

function Arena.Reward(db, number, mode)
    local stage = Arena.Stage(number, mode)
    if not stage then return nil end
    if mode == "raid" and Arena.RaidReady(db) then return stage.reward, "coins" end
    return dungeon[number].reward, "dust"
end

function Arena.Required(mode)
    local rule = modes[mode or "dungeon"]
    return rule and rule.required
end

function Arena.Counts(db, mode)
    local rule = modes[mode or "dungeon"]
    if not rule then return nil, "Unknown battle mode." end
    local counts = emptyCounts()
    for _, id in ipairs(db[rule.team]) do
        local card = heroes[id]
        if card then counts[card.job] = counts[card.job] + 1 end
    end
    return counts
end

-- Rank equipped stats within each role. At equal totals, favor Guard on
-- tanks and Power on damage dealers and healers.
function Arena.Auto(db, mode)
    local rule = modes[mode or "dungeon"]
    if not rule then return nil, "Unknown battle mode." end
    local pools, team = {}, {}
    for _, job in ipairs(Arena.Jobs) do pools[job] = {} end
    for _, card in ipairs(ns.Cards) do
        if db.cards[card.id] then
            local pool = pools[card.job]
            local power, guard = Engine.Attributes(db, card)
            pool[#pool+1] = {
                id = card.id, score = power + guard,
                stat = card.job == "Tank" and guard or power,
            }
        end
    end
    local function stronger(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.stat ~= b.stat then return a.stat > b.stat end
        return a.id < b.id
    end
    for _, job in ipairs(Arena.Jobs) do
        local pool = pools[job]
        table.sort(pool, stronger)
        for i = 1, math.min(rule.required[job], #pool) do
            team[#team+1] = pool[i].id
        end
    end
    db[rule.team] = team
    return team
end

function Arena.Init(db)
    local reset = db.raidResetAt
    if type(reset) ~= "number" or not (reset > 0 and reset < math.huge) then
        db.raidResetAt = nil
    end
    for mode, rule in pairs(modes) do
        local n = db[rule.progress]
        if type(n) ~= "number" or not (n > 0 and n < math.huge) then n = 0 end
        db[rule.progress] = math.min(math.floor(n), Arena.STAGES)
        local saved = db[rule.team]
        local used, team = {}, {}
        local counts = emptyCounts()
        if type(saved) == "table" then
            for i = 1, rule.size do
                local id = saved[i]
                local job = heroes[id] and heroes[id].job
                if job and db.cards[id] and not used[id] and counts[job] < rule.required[job] then
                    team[#team+1], used[id] = id, true
                    counts[job] = counts[job] + 1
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
    local card = heroes[id]
    if not card or not db.cards[id] then return nil, "Choose an owned character." end
    local team = db[rule.team]
    for i, member in ipairs(team) do
        if member == id then
            table.remove(team, i)
            return true
        end
    end
    if Arena.Counts(db, mode)[card.job] >= rule.required[card.job] then
        return nil, "No free " .. card.job .. " slots."
    end
    team[#team+1] = id
    return true
end

-- The lobby and active battles use the same calculation. Only Start
-- requests a complete team and keeps the snapshot for later rounds.
local function summarize(db, mode, validate)
    local rule = modes[mode or "dungeon"]
    if not rule then return nil, "Unknown battle mode." end
    local ids = db[rule.team]
    if validate and #ids ~= rule.size then
        return nil, "Choose " .. rule.size .. " different heroes."
    end
    local stats = {
        maxHP = 0, attack = 0, block = 0, heal = 0, team = {},
        casterBonus = 0, hunterBonus = 0, meleeBlock = 0,
    }
    local used, counts = {}, emptyCounts()
    for i = 1, #ids do
        local id = ids[i]
        local card = heroes[id]
        if not card or not db.cards[id] or used[id] then return nil, "Choose distinct owned heroes." end
        local job = card.job
        used[id], counts[job] = true, counts[job] + 1
        if counts[job] > rule.required[job] then return nil, "Too many heroes in the " .. job .. " role." end
        if validate and Engine.GearCount(db, id) ~= 4 then
            return nil, card.name .. " needs all four gear slots filled."
        end
        local power, guard, level = Engine.Attributes(db, card)
        stats.team[i] = { card = card, job = job, power = power, guard = guard, level = level }
        stats.maxHP = stats.maxHP + 4 + 2 * guard
        if job == "Tank" then
            stats.attack = stats.attack + math.floor(power / 2)
            stats.block = stats.block + 2 * guard + math.floor(power / 2)
        elseif job == "Healer" then
            stats.heal = stats.heal + power + math.floor(guard / 2)
        elseif job == "Caster" then
            local normal = math.floor(power * 3 / 4)
            stats.attack = stats.attack + normal
            stats.casterBonus = stats.casterBonus + math.floor(power * 3 / 2) - normal
        elseif job == "Melee" then
            local block = math.floor(guard / 5)
            stats.attack = stats.attack + power
            stats.block = stats.block + block
            stats.meleeBlock = stats.meleeBlock + block
        elseif job == "Hunter" then
            stats.attack = stats.attack + power
            stats.hunterBonus = stats.hunterBonus + math.floor(power / 5)
        end
    end
    return stats
end

function Arena.Summary(db, mode)
    return summarize(db, mode, false)
end

-- Compute the preview and the actual hit together. Both bonuses check
-- the state at the start of the round, before anyone attacks.
local function prepareRound(fight, stage)
    fight.casterReady = fight.turn % 3 == 0
    fight.hunterReady = fight.enemyHP * 10 < fight.enemyMaxHP * 3
    fight.attack = fight.baseAttack + (fight.casterReady and fight.casterBonus or 0)
        + (fight.hunterReady and fight.hunterBonus or 0)
    local base = stage.hits[(fight.turn - 1) % #stage.hits + 1]
    local enrage = math.max(0, fight.turn - Arena.ENRAGE + 1)
    fight.incoming = base + math.floor(base * enrage / 2)
end

function Arena.Start(db, number, mode)
    mode = mode or "dungeon"
    local rule = modes[mode]
    local stage = Arena.Stage(number, mode)
    if not stage or not stage.enemy then return nil, "Unknown stage." end
    if number > db[rule.progress] + 1 then return nil, "Clear the previous stage first." end
    local fight, err = summarize(db, mode, true)
    if not fight then return nil, err end
    fight.db, fight.mode, fight.stage = db, mode, number
    fight.hp = fight.maxHP
    fight.enemy, fight.enemyHP, fight.enemyMaxHP = stage.enemy, stage.maxHP, stage.maxHP
    fight.baseAttack, fight.turn, fight.status, fight.reward = fight.attack, 1, "active", 0
    prepareRound(fight, stage)
    return fight
end

-- Resolve a whole team round. A lethal hit prevents retaliation or healing.
-- Never persist a live fight in the account's saved data.
function Arena.Step(fight)
    if not fight or fight.status ~= "active" then return nil, "No active battle." end
    local rule, db = modes[fight.mode], fight.db
    local stage = rule.stages[fight.stage]
    local last = { damage = math.min(fight.enemyHP, fight.attack), blocked = 0, taken = 0, healed = 0 }
    fight.last = last
    fight.enemyHP = fight.enemyHP - last.damage
    if fight.enemyHP == 0 then
        fight.status, fight.incoming = "won", 0
        db[rule.progress] = math.max(db[rule.progress], fight.stage)
        -- A fight may span a reset or another win. Only this victory
        -- consumes the available daily reward, shared by every raid stage.
        fight.reward, fight.currency = Arena.Reward(db, fight.stage, fight.mode)
        if fight.currency == "coins" then db.raidResetAt = nextReset() end
        db[fight.currency] = db[fight.currency] + fight.reward
        return true
    end
    last.blocked = math.min(fight.block, fight.incoming)
    last.taken = math.min(fight.hp, fight.incoming - last.blocked)
    fight.hp = fight.hp - last.taken
    if fight.hp == 0 then
        fight.status, fight.incoming = "lost", 0
        return true
    end
    last.healed = math.min(fight.heal, fight.maxHP - fight.hp)
    fight.hp = fight.hp + last.healed
    fight.turn = fight.turn + 1
    prepareRound(fight, stage)
    return true
end
