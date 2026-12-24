local _, ns = ...
local W, Engine = ns.Widgets, ns.Engine
local Book = {}
ns.Book = Book

local root, pages, state
local PAGE_SIZE = 6
local WISHES, MYTHIC = -1, 13
local packNames = { dungeon = "Dungeon", raid = "Raid", gear = "Gear", weapon = "Raid weapon" }
local function packCount(db)
    return db.packs.dungeon + db.packs.raid + db.packs.gear + db.packs.weapon
end
local function gearPack(kind)
    return kind=="gear" or kind=="weapon"
end
local function page()
    return W.Frame(root, 0, 0, 960, 666)
end

function Book.Reset()
    state = { view = "book", chapter = 0, number = 1 }
    if pages then
        for _, p in pairs(pages) do
            if p.Reset then p:Reset() end
        end
    end
end
Book.Reset()

local function navigate(view)
    state.view = view
    Book.Refresh()
end

local function forge(id)
    pages.forge:Select(id)
    navigate("forge")
end

local function armory(hero, item, fromPack)
    pages.armory:Select(hero, item, fromPack)
    navigate("armory")
end

local function inspect(card)
    if card.gear then return armory(nil, card.id, state.view == "reveal") end
    state.inspected = card
    state.previous = state.view
    W.Sound("IG_ABILITY_PAGE_TURN")
    navigate("detail")
end

local function selectChapter(index)
    state.chapter = index
    state.number = 1
    W.Sound("IG_ABILITY_PAGE_TURN")
    navigate("book")
end

local function step(delta)
    if state.chapter <= 0 then
        state.number = math.max(1, math.min(state.pageCount, state.number + delta))
        W.Sound("IG_ABILITY_PAGE_TURN")
        Book.Refresh()
    else
        selectChapter((state.chapter + delta - 1) % #ns.Chapters + 1)
    end
end

-- Show every signature set, even in a brand new book. These four previews
-- link to the Armory and are never counted as heroes in the chapter totals.
local function mythicGallery(parent)
    local panel = W.Frame(parent, 286, 130, 642, 472)
    local heroes, pieces = {}, {}
    local function choose(self)
        state.signature = self.card.id
        W.Sound("IG_ABILITY_PAGE_TURN")
        Book.Refresh()
    end
    for _, hero in ipairs(ns.Cards) do
        if ns.Sets[hero.id] then
            local x = 5 + #heroes * 128
            local button = W.Card(panel, x, 0, 120, choose)
            button.marker = W.Fill(panel, x + 5, 151, 110, 3, .48, .94, .84, 1)
            heroes[#heroes+1] = button
        end
    end
    W.Fill(panel, 5, 164, 632, 46, .10, .19, .27, .7)
    local title = W.Text(panel, "", 17, 164, 174, 46, 19, W.gold, "LEFT")
    local progress = W.Text(panel, "", 190, 164, 200, 46, 14, W.mint, "LEFT")
    W.Button(panel, "View hero", 397, 171, 106, 32, function()
        inspect(Engine.Card(state.signature))
    end, 14)
    local manage = W.Button(panel, "", 509, 171, 120, 32, function()
        if ns.Current().cards[state.signature] then armory(state.signature) else navigate("packs") end
    end, 14)
    for i, slot in ipairs(ns.Slots) do
        local x = 12 + (i-1)*158
        local label = W.Text(panel, slot, x, 211, 144, 26, 14, W.muted)
        local button = W.Card(panel, x, 238, 144, function(self)
            local owner = self.card.owner
            armory(ns.Current().cards[owner] and owner or nil, self.card.id)
        end)
        button.caption = label
        pieces[i] = button
    end
    local bonus = W.Text(panel, "", 1, 421, 640, 24, 15, W.gold)
    W.Text(panel, "Heroes drop in Raid packs, weapons in Raid weapon packs and other pieces in Gear packs.",
        1, 446, 640, 23, 13, W.muted)
    function panel:Update(db, list)
        state.signature = state.signature or list[1].id
        for i, button in ipairs(heroes) do
            local hero = list[i]
            button:Display(hero, db.cards[hero.id], false, false, false, not db.cards[hero.id])
            button.marker:SetShown(hero.id == state.signature)
        end
        local id = state.signature
        local hero, set = Engine.Card(id), ns.Sets[id]
        local worn, owned, equipped = db.equipped[id] or {}, 0, 0
        for i, button in ipairs(pieces) do
            local slot = ns.Slots[i]
            local item = Engine.Card(set[slot])
            local count, active = db.cards[item.id], worn[slot] == item.id
            if count then owned = owned + 1 end
            if active then equipped = equipped + 1 end
            button:Display(item, count, false, false, false, not count)
            button.caption:SetText(slot .. (active and "  •  Worn" or ""))
            button.caption:SetTextColor(unpack(active and W.mint or W.muted))
        end
        title:SetText(set.name)
        progress:SetText(owned .. "/4 owned    •    " .. equipped .. "/4 equipped")
        manage.label:SetText(db.cards[id] and "Manage gear" or "View packs")
        local stat = hero.job == "Tank" and "Guard" or "Power"
        bonus:SetText(hero.name .. " gains +2 " .. stat .. " per piece.    " ..
            (equipped == 4 and "Set active" or "Full set") .. "   +4 Power and +4 Guard")
        bonus:SetTextColor(unpack(equipped == 4 and W.mint or W.gold))
    end
    return panel
end

local function collection()
    local p = page()
    W.Fill(p, 12, 79, 253, 529, .025, .04, .08, .55)
    W.Fill(p, 265, 79, 1, 529, .76, .6, .35, .58, "BORDER")
    W.Text(p, "Collection", 33, 88, 146, 30, 20, W.gold, "LEFT")
    local progress = W.Text(p, "", 168, 89, 76, 30, 16, W.cream, "RIGHT")
    W.Fill(p, 34, 123, 210, 4, .18, .24, .31, 1, "BORDER")
    local bar = W.Fill(p, 34, 123, 210, 4, unpack(W.mint))
    bar:SetDrawLayer("ARTWORK")
    local tabs = {}
    for i = 0, #ns.Chapters do
        local title = i == 0 and "My cards" or ns.Chapters[i]
        local tab = W.Frame(p, 21, 133 + i*33.5, 235, 32, "Button")
        tab.shade = W.Fill(tab, 0, 0, 235, 32, .13, .27, .33, .85)
        tab.edge = W.Fill(tab, 0, 0, 3, 32, .4, .9, .8, 1, "BORDER")
        tab.label = W.Text(tab, title, 12, 0, 181, 34, #title > 21 and 12 or 14, W.muted, "LEFT")
        tab.count = W.Text(tab, "", 190, 0, 35, 34, 13, W.muted, "RIGHT")
        tab:SetScript("OnClick", function() selectChapter(i) end)
        W.Hover(tab)
        tabs[i] = tab
    end

    local title = W.Text(p, "", 306, 90, 350, 36, 22, W.cream, "LEFT")
    local subtitle = W.Text(p, "", 650, 90, 173, 36, 14, W.muted, "RIGHT")
    local prev = W.Button(p, "<", 838, 93, 34, 30, function() step(-1) end, 17)
    local nextPage = W.Button(p, ">", 878, 93, 34, 30, function() step(1) end, 17)
    local cards = {}
    for i = 1, PAGE_SIZE do
        local x = 306 + ((i-1)%3) * 213
        local y = 138 + math.floor((i-1)/3) * 233
        cards[i] = W.Card(p, x, y, 180, function(self) inspect(self.card) end)
    end

    local showcase = mythicGallery(p)

    local empty = W.Frame(p, 277, 141, 660, 448)
    W.Image(empty, "Back", 277, 20, 106, 164)
    W.Image(empty, "Rule", 207, 199, 246, 17)
    W.Text(empty, "Your first card awaits", 15, 225, 630, 34, 24, W.gold)
    local hint = W.Text(empty, "", 70, 264, 520, 48, 16, W.muted, "CENTER", true)
    local action = W.Button(empty, "", 230, 331, 200, 39, function()
        local db = ns.Current()
        if packCount(db) > 0 or db.coins >= Engine.PRICE.dungeon then
            navigate("packs")
        else
            ns.Test()
        end
    end)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, delta)
        if delta ~= 0 then step(delta > 0 and -1 or 1) end
    end)

    function p:Update(db, unique)
        progress:SetText(unique .. " / " .. #ns.Cards)
        bar:SetShown(unique > 0)
        bar:SetWidth(math.max(1, 210 * unique / #ns.Cards))

        local owned, totals, list = {}, {}, {}
        for _, card in ipairs(ns.Cards) do
            local chapter = card.era
            totals[chapter] = (totals[chapter] or 0) + 1
            if db.cards[card.id] then owned[chapter] = (owned[chapter] or 0) + 1 end
            if state.chapter == chapter or (state.chapter == 0 and db.cards[card.id])
                or (state.chapter == WISHES and not card.raidOnly and not db.cards[card.id]) then
                list[#list+1] = card
            end
        end
        local choosing = state.chapter == WISHES
        showcase:SetShown(state.chapter == MYTHIC)
        if state.chapter == MYTHIC then showcase:Update(db, list) end
        title:SetTextColor(unpack(state.chapter == MYTHIC and W.rose or W.cream))
        if choosing then
            table.sort(list, function(a, b)
                if a.rarity == b.rarity then return a.id < b.id end
                return a.rarity > b.rarity
            end)
        end
        for index, tab in pairs(tabs) do
            local selected = index == state.chapter
            tab.shade:SetShown(selected)
            tab.edge:SetShown(selected)
            tab.label:SetTextColor(unpack(index==MYTHIC and W.rose or selected and W.cream or W.muted))
            local n = owned[index] or 0
            tab.count:SetText(index == 0 and tostring(unique) or (n .. "/" .. totals[index]))
            tab.count:SetTextColor(unpack((selected or n == totals[index]) and W.mint or W.muted))
        end
        state.pageCount = math.max(1, math.ceil(#list / PAGE_SIZE))
        state.number = math.min(state.number, state.pageCount)
        local all = state.chapter <= 0
        title:SetText(state.chapter == MYTHIC and "Select a Mythic hero" or choosing and "Choose a missing card" or all and "My cards" or ns.Chapters[state.chapter])
        if all then
            subtitle:SetText("Page " .. state.number .. " of " .. state.pageCount)
        else
            subtitle:SetText((owned[state.chapter] or 0) .. " of " .. #list .. " collected")
        end
        prev:Available(not all or state.number > 1)
        nextPage:Available(not all or state.number < state.pageCount)
        for i, button in ipairs(cards) do
            local card = state.chapter ~= MYTHIC and list[(state.number-1)*PAGE_SIZE + i]
            if card then
                button:Display(card, db.cards[card.id], false, false, db.wish == card.id, choosing or (card.raidOnly and not db.cards[card.id]))
            else
                button:Hide()
            end
        end
        empty:SetShown(#list == 0)
        if #list == 0 then
            local ready = packCount(db) > 0 or db.coins >= Engine.PRICE.dungeon
            hint:SetText(ready and "Open a dungeon or raid pack to collect heroes." or
                "Defeat a dungeon or raid boss to earn Coins, or try temporary packs now.")
            action.label:SetText(ready and "View packs" or "Try test packs")
        end
    end
    return p
end

local function detail()
    local p = page()
    local card = W.Card(p, 85, 145, 312)
    local chapter = W.Text(p, "", 447, 122, 450, 28, 16, W.gold, "LEFT")
    local title = W.Text(p, "", 447, 157, 450, 46, 32, W.cream, "LEFT")
    local role = W.Text(p, "", 447, 208, 460, 28, 18, W.mint, "LEFT")
    local ability = W.Text(p, "", 447, 237, 444, 33, 15, W.muted, "LEFT", true)
    W.Image(p, "Rule", 445, 275, 392, 20)
    local story = W.Text(p, "", 447, 299, 405, 96, 18, W.cream, "LEFT", true)
    local stats = W.Text(p, "", 447, 401, 424, 30, 17, W.gold, "LEFT")
    local stack = W.Text(p, "", 447, 438, 424, 28, 15, W.muted, "LEFT")
    local back = W.Button(p, "", 447, 548, 190, 36, function() navigate(state.previous) end)
    local upgrade = W.Button(p, "Upgrade in Forge", 447, 501, 190, 36, function() forge(state.inspected.id) end)
    local equip = W.Button(p, "Equip gear", 652, 501, 190, 36, function() armory(state.inspected.id) end)
    local action = W.Button(p, "View chapter", 652, 548, 190, 36, function()
        local db, id = ns.Current(), state.inspected.id
        if db.cards[id] then
            if ns.Sets[id] then state.signature = id end
            selectChapter(state.inspected.era)
            return
        end
        if state.inspected.raidOnly then navigate("packs") return end
        if db.wish == id then id = nil end
        local ok, err = Engine.Wish(db, id)
        if not ok then ns.Message(err) return end
        if state.chapter == WISHES then state.chapter, state.number = 0, 1 end
        W.Sound("IG_ABILITY_PAGE_TURN")
        navigate("packs")
    end)

    function p:Update(db)
        local c = state.inspected
        local amount = db.cards[c.id] or 0
        local wanted = db.wish == c.id
        card:Display(c, amount, false, false, wanted, amount == 0)
        chapter:SetText("#" .. c.id:sub(2) .. "    /    " .. ns.Chapters[c.era])
        title:SetText(c.name)
        role:SetText(c.job .. "     •     " .. c.role)
        ability:SetText(ns.Arena.RoleHints[c.job])
        story:SetText(c.lore)
        local power, guard, level = Engine.Attributes(db, c)
        stats:SetText("Level  " .. level .. "       Power  " .. power .. "       Guard  " .. guard)
        upgrade:SetShown(amount > 0)
        equip:SetShown(amount > 0)
        equip.label:SetText("Manage gear    " .. Engine.GearCount(db,c.id) .. " / 4")
        stack:SetText(amount == 0 and (c.raidOnly and "Mythic hero   •   Raid packs only" or wanted and "Your wish is set for the next bonus." or
            "Wish for this card to get it by the next bonus.") or "Copies collected   " .. amount)
        action.label:SetText(amount > 0 and (ns.Sets[c.id] and "View set" or "View chapter") or c.raidOnly and "View raid packs" or wanted and "Clear wish" or "Make wish")
        back.label:SetText(state.previous == "reveal" and "Back to pack" or "Back to cards")
    end
    return p
end

-- Opening commits the entire draw, even if the player leaves during reveal.
local function open(kind)
    local db = ns.Current()
    local gear = gearPack(kind)
    local wish = not gear and db.wish
    local unique = Engine.BaseStats(db, gear)
    local before = { unique = unique, dry = gear and db.gearDry or db.dry,
        opened = gear and db.gearOpened or db.opened, target = Engine.GetWish(db),
        extra = gear and db.gearTarget or not gear and db.target }
    local preview = ns.trial and db.mythicPreview
    local results, err = Engine.Open(db, kind, nil, preview and preview[kind])
    if not results then ns.Message(err) return end
    if preview then preview[kind] = nil end
    if state.chapter == WISHES then state.chapter, state.number = 0, 1 end
    for _, result in ipairs(results) do
        if result.targeted or result.card.id == wish then
            result.wished = true
            break
        end
    end
    state.results, state.kind, state.before = results, kind, before
    W.Sound("IG_BACKPACK_OPEN")
    navigate("reveal")
end

-- Dungeon and raid packs advance the same meters. Gear rolls separately.
local function meters(p, gear, x)
    local function meter(left, name, maximum, color)
        W.Text(p, name, left, 492, 115, 27, 16, color, "LEFT")
        local count = W.Text(p, "", left+106, 492, 88, 27, 14, W.cream, "RIGHT")
        local segments, stride = {}, 196 / maximum
        for i = 1, maximum do
            local at = left+(i-1)*stride
            W.Fill(p, at, 525, stride-2, 6, .18, .24, .33, 1, "BORDER")
            segments[i] = W.Fill(p, at, 525, stride-2, 6, color[1], color[2], color[3], 1, "ARTWORK")
        end
        return function(n)
            local ready = n == maximum-1
            count:SetText(ready and "Next pack!" or (n .. " / " .. maximum))
            count:SetTextColor(unpack(ready and color or W.cream))
            for i, t in ipairs(segments) do t:SetShown(i <= n) end
        end
    end
    local bonus = meter(x, gear and "Gear bonus" or "Hero bonus", Engine.BONUS_EVERY, W.mint)
    local pity = meter(x+219, "Legendary", Engine.PITY, W.gold)
    local target = W.Text(p, "", x, 545, 265, 40, 15, W.cream, "LEFT", true)
    local choose = W.Button(p, "", x+268, 550, 145, 33, function()
        if not gear then return selectChapter(WISHES) end
        local db = ns.Current()
        if db.gearTarget then return forge(db.gearTarget) end
        for _, item in ipairs(ns.Gear) do
            if db.cards[item.id] then return forge(item.id) end
        end
    end, 14)
    return function(db, before)
        local unique, count = Engine.BaseStats(db, gear)
        local opened = gear and db.gearOpened or db.opened
        local dry = gear and db.gearDry or db.dry
        local extra = gear and db.gearTarget or not gear and db.target
        local wish = not gear and Engine.GetWish(db)
        if before then
            unique, opened, dry, extra = before.unique, before.opened, before.dry, before.extra
            wish = not gear and before.target
        end
        bonus(opened % Engine.BONUS_EVERY)
        pity(dry)
        local card = Engine.Card(extra)
        target:SetText(card and ("Extra  •  " .. card.name) or wish and wish.name or
            unique == count and "Bonus Legendary" or (gear and "Random missing gear" or "Random missing hero"))
        choose:SetShown(not before and ((gear and unique > 0) or (not gear and unique < count)))
        choose.label:SetText(gear and "Gear in Forge" or wish and "Change wish" or card and "Wish instead" or "Choose wish")
    end
end

local function progress(p)
    W.Fill(p, 12, 482, 936, 126, .025, .04, .08, .73)
    W.Fill(p, 12, 481, 936, 1, .77, .59, .29, .55)
    W.Fill(p, 479, 497, 1, 94, .64, .5, .28, .52)
    local heroes, gear = meters(p, false, 40), meters(p, true, 507)
    return function(db, before)
        heroes(db, not gearPack(state.kind) and before)
        gear(db, gearPack(state.kind) and before)
    end
end

local function guide()
    local p = page()
    W.Text(p, "Pack odds", 55, 87, 850, 34, 24, W.gold)
    W.Text(p, "Base chance per card", 57, 134, 255, 24, 15, W.gold, "LEFT")
    for i, label in ipairs({"Common","Uncommon","Rare","Epic","Legendary"}) do
        W.Text(p, label, 327+(i-1)*116, 134, 116, 24, 15, W.gold)
    end
    for i, row in ipairs({
        {"Dungeon  /  All three", "dungeon", W.mint},
        {"Gear  /  All four", "gear", W.gold},
        {"Raid 1–4   •   Raid weapon 1–2", "raid", W.orchid},
        {"Raid 5   •   Raid weapon 3", "raid", W.orchid},
    }) do
        local y = 164 + (i-1)*30
        if i%2==1 then W.Fill(p,45,y,870,30,.03,.05,.1,.65) end
        W.Text(p,row[1],57,y,268,30,15,row[3],"LEFT")
        for n,value in ipairs({Engine.Odds(row[2],i==4)}) do
            W.Text(p,value.."%",327+(n-1)*116,y,116,30,15,W.cream)
        end
    end
    W.Fill(p,45,296,870,80,.23,.055,.095,.64)
    W.Text(p,"Mythic    •    "..Engine.MYTHIC_CHANCE.."% per eligible pack",57,300,840,25,17,W.rose,"LEFT")
    W.Text(p,"A Raid pack can replace its first card with a Mythic hero. A Raid weapon pack can do the same for a Mythic weapon. Wishes, targets and bonus cards cannot give Mythics.",
        57,325,840,45,15,W.cream,"LEFT",true)
    W.Text(p,"Bonuses and guarantees",57,387,840,26,17,W.mint,"LEFT")
    W.Text(p,"Dungeon and Raid packs share counters. Gear has its own counters. Raid weapon packs use fixed odds and skip both counters. A Gear pack always has one piece per slot and at least one Uncommon or better.",
        57,412,840,51,15,W.cream,"LEFT",true)
    W.Text(p,"Every tenth pack adds a wish, a targeted extra or a random missing card. A complete standard set earns a bonus Legendary without a target. After 19 packs without a Legendary, the next guarantees one.",
        57,466,840,67,15,W.cream,"LEFT",true)
    W.Button(p, "Back to packs", 385, 550, 190, 38, function() navigate("packs") end)
    function p:Update() end
    return p
end

local function packs()
    local p, options = page(), {}
    W.Text(p,"Pack shop",30,86,900,34,24,W.gold)
    W.Button(p,"Odds & rules",785,97,134,31,function() navigate("guide") end,14)
    W.Text(p,"Dungeon boss   +"..Engine.REWARD.dungeon.." Coins        •        Raid boss   +"..Engine.REWARD.raid.." Coins",
        146,118,668,26,16,W.cream)
    local specs = {
        {"dungeon", "Dungeon", W.mint, "3 heroes  •  Mostly Common"},
        {"raid", "Raid", W.orchid, "5 heroes  •  1 Rare or better"},
        {"gear", "Gear", W.gold, "4 items  •  One per slot"},
        {"weapon", "Weapon", W.rose, "3 weapons  •  1 Rare or better"},
    }
    for i, spec in ipairs(specs) do
        local kind, file, accent = spec[1],spec[2],spec[3]
        local x,price = 129+(i-1)*234,Engine.PRICE[kind]
        if i>1 then W.Fill(p,x-117,155,1,307,.64,.5,.28,.52) end
        local image = W.Frame(p,x-47,149,94,152,"Button")
        W.Image(image,file,0,0,94,152)
        image:SetScript("OnClick",function() open(kind) end)
        W.Hover(image)
        local title = W.Text(p,"",x-115,306,230,25,kind=="weapon" and 17 or 19,accent)
        W.Text(p,spec[4],x-112,332,224,22,14,W.cream)
        local special = W.Text(p,"",x-112,355,224,20,13,W.rose)
        local buy = W.Button(p,"Buy "..kind.."  ("..price.." Coins)",x-103,384,206,36,function()
            local amount,err = Engine.Buy(ns.Current(),kind)
            if not amount then ns.Message(err) return end
            W.Sound("IG_BACKPACK_OPEN")
            Book.Refresh()
        end,14)
        buy.label:SetTextColor(unpack(W.gold))
        local button = W.Button(p,"",x-103,428,206,36,function() open(kind) end,15)
        options[kind] = { title=title, open=button, image=image, buy=buy, special=special }
    end
    local refreshProgress = progress(p)
    function p:Update(db)
        refreshProgress(db)
        for kind,option in pairs(options) do
            local amount = db.packs[kind]
            option.title:SetText(packNames[kind].." pack   x"..amount)
            option.buy:Available(db.coins>=Engine.PRICE[kind])
            option.open.label:SetText(amount>0 and ("Open "..kind.." pack") or "No packs yet")
            option.open:Available(amount>0)
            option.image:SetEnabled(amount>0)
            local primed = ns.trial and db.mythicPreview and db.mythicPreview[kind]
            local note = kind=="raid" and "Mythic hero" or kind=="weapon" and "Mythic weapon"
            option.special:SetText(note and (primed and "Mythic test ready" or (Engine.MYTHIC_CHANCE.."% "..note)) or "")
        end
    end
    return p
end

local function reveal()
    local p = page()
    local title = W.Text(p, "", 30, 88, 900, 37, 26, W.gold)
    local hint = W.Text(p, "", 30, 124, 900, 25, 15, W.muted)
    local refreshProgress = progress(p)

    local function turn(index)
        local highest, pending = 0, {}
        for i, result in ipairs(state.results) do
            if (not index or index == i) and not result.seen then
                pending[#pending+1] = i
                result.seen = true
                highest = math.max(highest, result.card.rarity)
            end
        end
        if #pending == 0 then return end
        local complete = true
        for _, result in ipairs(state.results) do
            if not result.seen then complete = false break end
        end
        -- The cards were credited on opening. Wait to show updated counters
        -- until the last face is visible so the meters don't spoil the draw.
        if complete then state.before = nil end
        Book.Refresh()
        W.PullSound(highest)
        for order, i in ipairs(pending) do
            p.slots[i].button:Flash((order-1)*.085)
        end
    end

    -- Six cards only occur on a raid pack with its extra wish card.
    -- Reuse fixed-size frames to avoid accumulating UI objects.
    local function makeRow(capacity, width)
        local slots = {}
        for i = 1, capacity do
            local button = W.Card(p, 0, 0, width, function()
                local result = state.results[i]
                if result.seen then inspect(result.card) else turn(i) end
            end, true)
            local tag = W.Text(p, "", 0, 0, width+6, 22, 13, W.gold)
            local chapter = W.Text(p, "", 0, 0, width+7, 37, 13, W.muted, "CENTER", true)
            slots[i] = { button = button, tag = tag, chapter = chapter, width = width }
        end
        return slots
    end
    local standard = makeRow(5, 164)
    local compact = makeRow(6, 142)
    local flip = W.Button(p, "Reveal all", 384, 434, 192, 36, function() turn() end)
    local done = W.Button(p, "Back to packs", 282, 434, 188, 36, function() navigate("packs") end)
    local another = W.Button(p, "", 490, 434, 188, 36, function()
        if ns.Current().packs[state.kind] > 0 then open(state.kind)
        elseif gearPack(state.kind) then armory() else selectChapter(0) end
    end)

    local function position(obj, x, y)
        obj:ClearAllPoints()
        obj:SetPoint("TOPLEFT", p, "TOPLEFT", x, -y)
    end

    function p:Update(db, unique)
        local size = #state.results
        local seen, fresh, best, granted = 0, 0, 0, nil
        local spacing = size == 6 and 151 or 181
        self.slots = size == 6 and compact or standard
        for _, row in ipairs({standard, compact}) do
            for i, slot in ipairs(row) do
                local result = row == self.slots and state.results[i]
                if result then
                    local x = 480 + (i-(size+1)/2)*spacing - slot.width/2
                    local y = size == 6 and 198 or 185
                    position(slot.button, x, y)
                    position(slot.chapter, x-3, y+slot.button:GetHeight()+3)
                    position(slot.tag, x-3, y-28)
                    slot.button:Display(result.card, result.count, result.isNew, not result.seen)
                    slot.chapter:SetText(result.card.gear and (result.card.slot .. "  •  " .. result.card.role) or ns.Chapters[result.card.era])
                    slot.chapter:SetShown(result.seen or false)
                    local tag = result.bonus and (result.targeted and "EXTRA COPY" or result.card.gear and "GEAR BONUS" or "WISH BONUS") or ""
                    if result.seen then
                        seen = seen+1
                        if result.card.raidOnly then
                            tag = "RAID EXCLUSIVE"
                        elseif result.wished then
                            tag = result.targeted and "EXTRA COPY" or "WISH GRANTED"
                            granted = result.card.name
                        elseif result.pity then
                            tag = "GUARANTEED"
                        end
                        best = math.max(best, result.card.rarity)
                    end
                    slot.tag:SetText(tag)
                    slot.tag:SetTextColor(unpack(result.seen and result.card.raidOnly and W.rose or W.gold))
                    slot.tag:SetShown(tag ~= "")
                    if result.isNew then fresh = fresh+1 end
                else
                    slot.button:Hide()
                    slot.chapter:Hide()
                    slot.tag:Hide()
                end
            end
        end
        local finished = seen == size
        flip:SetShown(not finished)
        done:SetShown(finished)
        another:SetShown(finished)
        local n = db.packs[state.kind]
        another.label:SetText(n > 0 and ("Open next  (" .. n .. ")") or gearPack(state.kind) and "View gear" or "My cards")
        local heading = packNames[state.kind] .. " pack"
        if best == 6 then
            heading = "Mythic!    •    "..state.results[1].card.name
        elseif granted then
            heading = (state.results[size].targeted and "Extra copy   /   " or "Wish granted   /   ") .. granted
        elseif best == 5 then
            heading = "Legendary!"
        elseif best == 4 then
            heading = "Epic!"
        end
        title:SetText(heading)
        title:SetTextColor(unpack(best == 6 and W.rose or granted and W.mint or best == 4 and W.orchid or W.gold))
        if finished then
            hint:SetText(fresh .. " new  /  " .. (seen-fresh) .. " added to stacks     •     Click a card to inspect it.")
        else
            hint:SetText("Click a card to turn it over, or reveal the whole pack.")
        end
        refreshProgress(db, state.before)
    end
    return p
end

local function build()
    root = CreateFrame("Frame", "VaultOfFablesWindow", UIParent)
    root:Hide()
    root:SetSize(960, 666)
    root:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    root:SetFrameStrata("DIALOG")
    root:SetClampedToScreen(true)
    root:SetMovable(true)
    root:EnableMouse(true)
    root:RegisterForDrag("LeftButton")
    root:SetScript("OnDragStart", function(self) self:StartMoving() end)
    root:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    root:SetScript("OnHide", function(self) self:StopMovingOrSizing() end)
    table.insert(UISpecialFrames, "VaultOfFablesWindow")

    W.Image(root, "Cover", 0, 0, 960, 666, "BACKGROUND")
    W.Image(root, "Seal", 26, 21, 46, 46)
    W.Text(root, "Vault of Fables", 78, 20, 180, 45, 22, W.gold, "LEFT")
    root.lines = {}
    local x = 259
    for _, spec in ipairs({ {"book", "Collection", 110}, {"packs", "Packs", 108}, {"armory", "Armory", 96},
        {"forge", "Forge", 82}, {"arena", "Arena", 83} }) do
        local name, width = spec[1], spec[3]
        root[name] = W.Button(root, spec[2], x, 25, width, 37, function() navigate(name) end, 15)
        root.lines[name] = W.Fill(root, x+3, 74, width-6, 3, .46, .95, .82, 1, "ARTWORK")
        x = x + width + 6
    end
    root.test = W.Button(root, "", 774, 25, 115, 37, function()
        if ns.trial then ns.Live() else ns.Test() end
    end, 14)
    W.Button(root, "X", 896, 25, 36, 37, function() root:Hide() end, 17)
    W.Image(root, "Coin", 32, 617, 30, 30)
    root.coins = W.Text(root, "", 68, 616, 119, 33, 15, W.gold, "LEFT")
    W.Image(root, "Dust", 191, 617, 30, 30)
    root.dust = W.Text(root, "", 227, 616, 125, 33, 15, W.orchid, "LEFT")
    root.footer = W.Text(root, "", 345, 616, 575, 33, 14, W.muted, "RIGHT")
    root.badge = W.Text(root, "TEST MODE", 311, 616, 106, 33, 14, W.mint)
    root.spar = W.Button(root, "Test team", 422, 617, 86, 31, ns.Spar, 13)
    root.bonus = W.Button(root, "Test bonus", 515, 617, 92, 31, ns.TestBonus, 13)
    root.mythic = W.Button(root, "Test Mythic", 614, 617, 98, 31, ns.TestMythic, 13)
    root.mythic.label:SetTextColor(unpack(W.rose))
    root.sets = W.Button(root, "Test sets", 719, 617, 86, 31, ns.TestSets, 13)
    root.refill = W.Button(root, "Add test packs", 812, 617, 116, 31, ns.Test, 13)

    pages = { book = collection(), packs = packs(), reveal = reveal(), detail = detail(), guide = guide(),
        forge = ns.BuildForge(page(), navigate), armory = ns.BuildArmory(page(), navigate, forge),
        arena = ns.BuildArena(page(), navigate, armory) }
end

function Book.Refresh()
    if not root or not root:IsShown() then return end
    local db = ns.Current()
    local unique = Engine.Stats(db)
    local items = Engine.Stats(db, true)
    local active = state.view == "detail" and state.previous or state.view
    local revealing = active == "reveal" and state.before
    if active == "reveal" or active == "guide" then active = "packs" end
    for name, line in pairs(root.lines) do
        line:SetShown(active == name)
        root[name].label:SetTextColor(unpack(active == name and W.mint or W.cream))
    end
    root.packs.label:SetText("Packs  (" .. packCount(db) .. ")")
    root.test.label:SetText(ns.trial and "Exit test mode" or "Test packs")
    root.test.label:SetTextColor(unpack(ns.trial and W.mint or W.cream))
    root.coins:SetText(db.coins .. " Coins")
    root.dust:SetText(string.format("%g Dust", db.dust))
    local stats = unique .. " / " .. #ns.Cards .. " heroes     •     " .. items .. " / " .. #ns.Gear ..
        " gear     •     " .. Engine.Extras(db) .. " free extras"
    root.footer:SetText(revealing and "Cards added to your collection" or stats)
    root.footer:SetShown(not ns.trial)
    for _, item in ipairs({root.refill, root.bonus, root.spar, root.mythic, root.sets, root.badge}) do
        item:SetShown(ns.trial ~= nil)
    end
    for name, view in pairs(pages) do
        view:SetShown(state.view == name)
    end
    pages[state.view]:Update(db, unique)
end

function Book.Show(view)
    if not root then build() end
    if view then state.view = view end
    root:SetScale(math.min(1, UIParent:GetWidth()/984, UIParent:GetHeight()/690))
    root:Show()
    Book.Refresh()
end

function Book.ShowSets()
    state.chapter, state.number = MYTHIC, 1
    Book.Show("book")
end

function Book.Toggle()
    if root and root:IsShown() then root:Hide() else Book.Show() end
end
