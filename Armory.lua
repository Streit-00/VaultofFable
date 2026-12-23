local _, ns = ...
local W, Engine = ns.Widgets, ns.Engine
local PAGE_SIZE = 6

function ns.BuildArmory(p, navigate, forge)
    local heroes, gear = {}, {}
    local heroID, itemID, heroIndex, itemIndex
    local fromPack
    local page, pageCount = 1, 1

    function p:Reset()
        heroID, itemID, heroIndex, itemIndex, page = nil, nil, nil, nil, 1
        fromPack = nil
    end

    -- A hero link opens the inventory. A gear link from a pack keeps the
    -- hero the player was dressing and opens that exact item's details.
    function p:Select(hero, item, backToPack)
        if hero then heroID = hero end
        fromPack = backToPack
        itemID, page = item, 1
    end
    p:SetScript("OnHide", function() fromPack = nil end)

    local function turn()
        W.Sound("IG_ABILITY_PAGE_TURN")
        ns.Book.Refresh()
    end
    local function changeHero(delta)
        if #heroes < 2 then return end
        heroID = heroes[(heroIndex - 1 + delta) % #heroes + 1].id
        turn()
    end
    local function step(delta)
        if itemIndex then
            local item = gear[itemIndex + delta]
            if not item then return end
            itemID = item.id
        else
            page = math.max(1, math.min(page + delta, pageCount))
        end
        turn()
    end
    local function equip(hero, item)
        local ok, err = Engine.Equip(ns.Current(), hero, item)
        if not ok then ns.Message(err) return end
        W.Sound("IG_BACKPACK_OPEN")
        ns.Book.Refresh()
    end
    local function shop() navigate("packs") end

    W.Fill(p, 14, 80, 296, 527, .025, .04, .08, .58)
    W.Fill(p, 310, 80, 1, 527, .76, .6, .35, .58, "BORDER")
    local previousHero = W.Button(p, "Prev hero", 31, 96, 93, 34, function() changeHero(-1) end, 14)
    local nextHero = W.Button(p, "Next hero", 200, 96, 93, 34, function() changeHero(1) end, 14)
    local heroCount = W.Text(p, "", 124, 96, 76, 34, 14, W.muted)
    local equipped = W.Frame(p, 24, 145, 276, 443)
    local portrait = W.Card(equipped, 30, 0, 216)
    local heroStats = W.Text(equipped, "", 0, 275, 276, 28, 16, W.gold)
    W.Image(equipped, "Rule", 14, 307, 248, 14)
    W.Text(equipped, "Equipped gear", 0, 328, 276, 24, 14, W.muted)
    local slot = W.Text(equipped, "", 0, 353, 276, 30, 19, W.mint)
    local remove = W.Button(equipped, "Remove gear", 36, 402, 204, 37, function() equip(heroID, nil) end)

    local empty = W.Frame(p, 24, 145, 276, 443)
    W.Image(empty, "Back", 78, 20, 120, 186)
    W.Image(empty, "Rule", 14, 220, 248, 14)
    W.Text(empty, "No heroes yet", 0, 245, 276, 30, 21, W.gold)
    W.Text(empty, "Open a dungeon or raid pack to collect your first hero.",
        18, 286, 240, 56, 15, W.muted, "CENTER", true)
    W.Button(empty, "Open shop", 36, 364, 204, 37, shop)

    local heading = W.Text(p, "", 342, 91, 220, 36, 21, W.gold, "LEFT")
    local progress = W.Text(p, "", 549, 91, 142, 36, 14, W.mint, "RIGHT")
    local buy = W.Button(p, "Get gear packs", 549, 93, 142, 32, shop, 14)
    local back = W.Button(p, "Back to pack", 549, 93, 142, 32, function() navigate("reveal") end, 14)
    local counter = W.Text(p, "", 700, 91, 124, 36, 14, W.muted)
    local prev = W.Button(p, "<", 838, 93, 36, 32, function() step(-1) end, 17)
    local nextPage = W.Button(p, ">", 882, 93, 36, 32, function() step(1) end, 17)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, delta)
        if delta ~= 0 then step(delta > 0 and -1 or 1) end
    end)

    local inventory, slots = W.Frame(p, 326, 138, 604, 461), {}
    for i = 1, PAGE_SIZE do
        local x = 20 + (i-1)%3 * 205
        local y = math.floor((i-1)/3) * 229
        local button = W.Card(inventory, x, y, 154, function(self)
            itemID = self.card.id
            turn()
        end)
        local note = W.Text(inventory, "", x-20, y+192, 194, 25, 14, W.muted)
        slots[i] = { button = button, note = note }
    end

    local details = W.Frame(p, 342, 140, 576, 452)
    local face = W.Card(details, 0, 18, 254)
    local level = W.Text(details, "", 0, 341, 254, 28, 16, W.muted)
    local role = W.Text(details, "", 282, 20, 294, 32, 21, W.cream, "LEFT")
    local story = W.Text(details, "", 282, 59, 294, 93, 17, W.cream, "LEFT", true)
    W.Image(details, "Rule", 282, 159, 294, 16)
    local bonus = W.Text(details, "", 282, 192, 294, 32, 18, W.gold, "LEFT")
    local wearer = W.Text(details, "", 282, 244, 294, 28, 16, W.mint, "LEFT")
    local guidance = W.Text(details, "", 282, 279, 294, 87, 15, W.muted, "LEFT", true)
    W.Button(details, "All gear", 0, 397, 150, 39, function()
        itemID = nil
        turn()
    end)
    local upgrade = W.Button(details, "Upgrade", 164, 397, 157, 39, function() forge(itemID) end)
    local action = W.Button(details, "", 335, 397, 241, 39, function()
        -- Removing another hero's item and equipping it here are two
        -- distinct actions. A second copy does not create another slot.
        local owner = Engine.Wearer(ns.Current(), itemID)
        if owner then equip(owner, nil) else equip(heroID, itemID) end
    end)

    local function showHero(db)
        heroes, heroIndex = {}, nil
        for _, hero in ipairs(ns.Cards) do
            if db.cards[hero.id] then
                heroes[#heroes+1] = hero
                if hero.id == heroID then heroIndex = #heroes end
            end
        end
        heroIndex = heroIndex or (#heroes > 0 and 1 or 0)
        local hero = heroes[heroIndex]
        heroID = hero and hero.id
        heroCount:SetText(heroIndex .. " / " .. #heroes)
        previousHero:Available(#heroes > 1)
        nextHero:Available(#heroes > 1)
        empty:SetShown(not hero)
        equipped:SetShown(hero ~= nil)
        if not hero then return end
        local power, guard = Engine.Attributes(db, hero)
        local item = Engine.Card(db.equipped[heroID])
        portrait:Display(hero, db.cards[heroID])
        heroStats:SetText("Power  " .. power .. "      Guard  " .. guard)
        slot:SetText(item and item.name or "Empty slot")
        slot:SetTextColor(unpack(item and W.mint or W.cream))
        remove:Available(item ~= nil)
    end

    local function showInventory(db)
        for i, entry in ipairs(slots) do
            local item = gear[(page-1)*PAGE_SIZE + i]
            entry.button:SetShown(item ~= nil)
            entry.note:SetShown(item ~= nil)
            if item then
                -- Missing gear can be previewed, never equipped or upgraded.
                local amount = db.cards[item.id]
                local owner = Engine.Card(Engine.Wearer(db, item.id))
                local power, guard = Engine.Attributes(db, item)
                entry.button:Display(item, amount)
                entry.note:SetText(owner and ("On " .. owner.name) or
                    ("+" .. power .. " Power    +" .. guard .. " Guard"))
                entry.note:SetTextColor(unpack(owner and W.mint or amount and W.cream or W.muted))
            end
        end
    end

    local function showDetails(db, item)
        local amount = db.cards[item.id]
        local hero = Engine.Card(heroID)
        local owner = Engine.Card(Engine.Wearer(db, item.id))
        local current = Engine.Card(db.equipped[heroID])
        local power, guard, rank = Engine.Attributes(db, item)
        face:Display(item, amount)
        level:SetText(amount and ("Level " .. rank .. " of " .. Engine.MAX_LEVEL) or "Not collected")
        role:SetText(item.role)
        story:SetText(item.lore)
        bonus:SetText("+" .. power .. " Power      +" .. guard .. " Guard")
        wearer:SetText(owner and ("Worn by " .. owner.name) or "Not equipped")
        upgrade:Available(amount ~= nil)
        action:Available(hero ~= nil and amount ~= nil)
        action.label:SetText(owner and (owner == hero and "Unequip" or "Remove from wearer") or "Equip")
        if not amount then
            guidance:SetText("Open Gear packs to collect this item.")
        elseif not hero then
            guidance:SetText("Collect a hero before equipping this item.")
        elseif owner == hero then
            guidance:SetText("The hero's attributes include this item's bonuses.")
        elseif owner then
            guidance:SetText("Remove this item from " .. owner.name .. " before equipping it on " .. hero.name .. ".")
        elseif current then
            guidance:SetText("Equipping this item on " .. hero.name .. " will replace " .. current.name .. ".")
        else
            guidance:SetText("Equip this item on " .. hero.name .. ". Each hero can wear one item.")
        end
    end

    function p:Update(db)
        showHero(db)
        -- Keep catalog order within each group. Return to the inspected
        -- item's page even when arriving directly from a pack reveal.
        local missing = {}
        gear, itemIndex = {}, nil
        for _, item in ipairs(ns.Gear) do
            local list = db.cards[item.id] and gear or missing
            list[#list+1] = item
        end
        local collected = #gear
        for _, item in ipairs(missing) do gear[#gear+1] = item end
        for i, item in ipairs(gear) do
            if item.id == itemID then itemIndex = i break end
        end
        pageCount = math.max(1, math.ceil(#gear / PAGE_SIZE))
        page = itemIndex and math.ceil(itemIndex / PAGE_SIZE) or math.min(page, pageCount)
        local position, total = itemIndex or page, itemIndex and #gear or pageCount
        prev:Available(position > 1)
        nextPage:Available(position < total)
        counter:SetText((itemIndex and "Item " or "Page ") .. position .. " of " .. total)
        progress:SetText(collected .. " of " .. #gear .. " collected")
        progress:SetShown(collected > 0 and not fromPack)
        buy:SetShown(collected == 0 and not fromPack)
        back:SetShown(fromPack == true)
        heading:SetText(itemIndex and "Gear details" or "Gear inventory")
        inventory:SetShown(not itemIndex)
        details:SetShown(itemIndex ~= nil)
        if itemIndex then showDetails(db, gear[itemIndex]) else showInventory(db) end
    end
    return p
end
