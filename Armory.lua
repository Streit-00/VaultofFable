local _, ns = ...
local W, Engine = ns.Widgets, ns.Engine
local PAGE_SIZE = 6

function ns.BuildArmory(p, navigate, forge)
    local heroes, gear = {}, {}
    local heroID, itemID, heroIndex, itemIndex
    local fromPack, filter
    local page, pageCount = 1, 1

    function p:Reset()
        heroID, itemID, heroIndex, itemIndex, page = nil, nil, nil, nil, 1
        fromPack, filter = nil, nil
    end

    -- A hero link opens the inventory. A gear link from a pack keeps the
    -- hero the player was dressing and opens that exact item's details.
    function p:Select(hero, item, backToPack)
        if hero then heroID = hero end
        fromPack = backToPack
        itemID, page, filter = item, 1, nil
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
    local function equip(hero, item, slot)
        local ok, err = Engine.Equip(ns.Current(), hero, item, slot)
        if not ok then ns.Message(err) return end
        W.Sound("IG_BACKPACK_OPEN")
        ns.Book.Refresh()
    end
    local function shop() navigate("packs") end
    -- Equip set may replace a piece here. It never takes an item from
    -- another hero. Fill slots remains the non-replacing alternative.
    local function freeSetPieces(db)
        local signature, available = ns.Sets[heroID], {}
        if not signature then return available end
        local worn = db.equipped[heroID] or {}
        for _, slot in ipairs(ns.Slots) do
            local id = signature[slot]
            if worn[slot] ~= id and (db.cards[id] or 0) > Engine.Used(db, id) then
                available[#available + 1] = id
            end
        end
        return available
    end

    W.Fill(p, 14, 80, 296, 527, .025, .04, .08, .58)
    W.Fill(p, 310, 80, 1, 527, .76, .6, .35, .58, "BORDER")
    local previousHero = W.Button(p, "Prev hero", 31, 96, 93, 34, function() changeHero(-1) end, 14)
    local nextHero = W.Button(p, "Next hero", 200, 96, 93, 34, function() changeHero(1) end, 14)
    local heroCount = W.Text(p, "", 124, 96, 76, 34, 14, W.muted)
    local equipped = W.Frame(p, 24, 145, 276, 443)
    local portrait = W.Card(equipped, 7, 0, 150)
    local job = W.Text(equipped, "", 165, 1, 108, 29, 19, W.mint)
    local heroLevel = W.Text(equipped, "", 165, 32, 108, 24, 15, W.muted)
    W.Image(equipped, "Rule", 165, 60, 108, 11)
    local heroPower = W.Text(equipped, "", 165, 77, 108, 26, 16, W.cream)
    local heroGuard = W.Text(equipped, "", 165, 107, 108, 26, 16, W.cream)
    local slotCount = W.Text(equipped, "", 165, 146, 108, 28, 15, W.gold)
    local matches = W.Text(equipped, "", 7, 189, 262, 22, 14, W.mint)
    local active = W.Text(equipped, "", 7, 211, 262, 22, 14, W.gold)
    local rows = {}
    for i, slot in ipairs(ns.Slots) do
        local y = 240 + (i-1)*39
        local row = W.Frame(equipped, 7, y, 211, 33, "Button")
        W.Fill(row, 0, 0, 211, 33, .08, .15, .22, .76)
        W.Text(row, slot, 7, 0, 65, 33, 13, W.muted, "LEFT")
        row.nameText = W.Text(row, "", 72, 0, 133, 33, 14, W.mint, "RIGHT")
        row:SetScript("OnClick", function(self)
            itemID, filter = self.link, nil
            turn()
        end)
        W.Hover(row)
        row.remove = W.Button(equipped, "Off", 224, y, 45, 33, function()
            equip(heroID, nil, slot)
        end, 13)
        rows[slot] = row
    end
    local function fillSlots()
        Engine.EquipTeam(ns.Current(), { heroID })
        W.Sound("IG_BACKPACK_OPEN")
        ns.Book.Refresh()
    end
    local function removeAll() equip(heroID, nil) end
    local standard = W.Frame(equipped, 7, 401, 262, 37)
    local fill = W.Button(standard, "Fill slots", 0, 0, 126, 37, fillSlots, 14)
    local remove = W.Button(standard, "Remove all", 136, 0, 126, 37, removeAll, 14)
    local mythic = W.Frame(equipped, 7, 401, 262, 37)
    local fillMythic = W.Button(mythic, "Fill slots", 0, 0, 76, 37, fillSlots, 13)
    local equipSet = W.Button(mythic, "Equip set", 81, 0, 84, 37, function()
        local db = ns.Current()
        for _, id in ipairs(freeSetPieces(db)) do Engine.Equip(db, heroID, id) end
        W.Sound("IG_BACKPACK_OPEN")
        ns.Book.Refresh()
    end, 13)
    equipSet.label:SetTextColor(unpack(W.gold))
    local removeMythic = W.Button(mythic, "Remove all", 170, 0, 92, 37, removeAll, 13)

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

    local inventory, slots = W.Frame(p, 326, 134, 604, 465), {}
    local filters = {}
    for i, name in ipairs({ "All roles", unpack(ns.Arena.Jobs) }) do
        local job = i > 1 and name or nil
        local control = W.Button(inventory, name, 12 + (i-1)*98, 0, 90, 30, function()
            filter, page = job, 1
            turn()
        end, 14)
        filters[i] = { job = job, control = control }
    end
    for i = 1, PAGE_SIZE do
        local x = 25 + (i-1)%3 * 205
        local y = 40 + math.floor((i-1)/3) * 213
        local button = W.Card(inventory, x, y, 144, function(self)
            itemID = self.card.id
            turn()
        end)
        local note = W.Text(inventory, "", x-25, y+179, 194, 23, 13, W.muted)
        slots[i] = { button = button, note = note }
    end

    local details = W.Frame(p, 342, 140, 576, 452)
    local face = W.Card(details, 0, 18, 254)
    local level = W.Text(details, "", 0, 333, 254, 28, 16, W.muted)
    local setName = W.Text(details, "", 0, 359, 254, 26, 14, W.gold)
    local role = W.Text(details, "", 282, 14, 294, 32, 20, W.cream, "LEFT")
    local story = W.Text(details, "", 282, 48, 294, 78, 16, W.cream, "LEFT", true)
    W.Image(details, "Rule", 282, 127, 294, 16)
    local bonus = W.Text(details, "", 282, 149, 294, 31, 18, W.gold, "LEFT")
    local roleBonus = W.Text(details, "", 282, 181, 294, 24, 15, W.mint, "LEFT")
    local signatureBonus = W.Text(details, "", 282, 205, 294, 24, 15, W.gold, "LEFT")
    local wearer = W.Text(details, "", 282, 241, 294, 28, 16, W.mint, "LEFT")
    local copies = W.Text(details, "", 282, 270, 294, 24, 14, W.cream, "LEFT")
    local guidance = W.Text(details, "", 282, 303, 294, 77, 15, W.muted, "LEFT", true)
    W.Button(details, "All gear", 0, 397, 150, 39, function()
        itemID, filter = nil, nil
        turn()
    end)
    local upgrade = W.Button(details, "Upgrade", 164, 397, 157, 39, function() forge(itemID) end)
    local action = W.Button(details, "", 335, 397, 241, 39, function()
        local db, item = ns.Current(), Engine.Card(itemID)
        if (db.equipped[heroID] or {})[item.slot] == itemID then
            equip(heroID, nil, item.slot)
        elseif Engine.Used(db, itemID) == db.cards[itemID] then
            -- When all copies are worn, the first click only frees the
            -- named wearer's copy. It never removes their other slots.
            equip(Engine.Wearer(db, itemID), nil, item.slot)
        else
            equip(heroID, itemID)
        end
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
        local power, guard, rank = Engine.Attributes(db, hero)
        local set = db.equipped[heroID] or {}
        local n = Engine.GearCount(db, heroID)
        portrait:Display(hero, db.cards[heroID])
        job:SetText(hero.job or "Hero")
        heroLevel:SetText("Level " .. rank)
        heroPower:SetText("Power " .. power)
        heroGuard:SetText("Guard " .. guard)
        slotCount:SetText(n .. " / " .. #ns.Slots .. " slots")
        local signature = ns.Sets[heroID]
        local atk, def, matched, count = Engine.Bonuses(db, heroID)
        matches:SetText(hero.job .. " gear  " .. matched .. "/4" ..
            (signature and ("    •    " .. signature.name .. "  " .. count .. "/4") or ""))
        active:SetText((count == 4 and "Full set" or "Bonus") .. "   +" .. atk .. " Power   +" .. def .. " Guard")
        active:SetTextColor(unpack(matched > 0 and W.gold or W.muted))
        standard:SetShown(not signature)
        mythic:SetShown(signature ~= nil)
        equipSet:Available(#freeSetPieces(db) > 0)
        local available = {}
        for _, item in ipairs(ns.Gear) do
            if not set[item.slot] and not available[item.slot] and db.cards[item.id]
                and db.cards[item.id] > Engine.Used(db, item.id) then
                available[item.slot] = item.id
            end
        end
        for slot, row in pairs(rows) do
            local item = Engine.Card(set[slot])
            row.link = set[slot] or available[slot]
            row:SetEnabled(row.link ~= nil)
            row.nameText:SetText(item and item.name or row.link and "Choose gear" or "Empty")
            local color = item and (item.owner == heroID and W.gold or item.job == hero.job and W.mint or W.cream)
            row.nameText:SetTextColor(unpack(color or W.muted))
            row.remove:Available(item ~= nil)
        end
        fill:Available(next(available) ~= nil)
        remove:Available(n > 0)
        fillMythic:Available(next(available) ~= nil)
        removeMythic:Available(n > 0)
    end

    local function showInventory(db)
        for _, entry in ipairs(filters) do
            entry.control.label:SetTextColor(unpack(filter == entry.job and W.mint or W.cream))
        end
        for i, entry in ipairs(slots) do
            local item = gear[(page-1)*PAGE_SIZE + i]
            entry.button:SetShown(item ~= nil)
            entry.note:SetShown(item ~= nil)
            if item then
                -- Missing gear can be previewed, never equipped or upgraded.
                local amount = db.cards[item.id]
                local wearing = (db.equipped[heroID] or {})[item.slot] == item.id
                local used = Engine.Used(db, item.id)
                local power, guard = Engine.Attributes(db, item)
                entry.button:Display(item, amount)
                local stats = "+" .. power .. " Power   +" .. guard .. " Guard"
                if wearing then stats = "Equipped"
                elseif used > 0 then stats = used .. " of " .. amount .. " worn" end
                entry.note:SetText(item.slot .. "  •  " .. stats)
                entry.note:SetTextColor(unpack(wearing and W.mint or amount and W.cream or W.muted))
            end
        end
    end

    local function showDetails(db, item)
        local amount = db.cards[item.id]
        local hero = Engine.Card(heroID)
        local current = Engine.Card((db.equipped[heroID] or {})[item.slot])
        local wearing = current == item
        local owner = wearing and hero or Engine.Card(Engine.Wearer(db, item.id))
        local used = Engine.Used(db, item.id)
        local free = (amount or 0) - used
        local power, guard, rank = Engine.Attributes(db, item)
        face:Display(item, amount, false, false, false, item.owner and not amount)
        level:SetText(amount and ("Level " .. rank .. " of " .. Engine.MAX_LEVEL) or "Not collected")
        role:SetText(item.slot .. "  •  " .. item.role)
        story:SetText(item.lore)
        bonus:SetText("+" .. power .. " Power      +" .. guard .. " Guard")
        local stat = item.job == "Tank" and "Guard" or "Power"
        local signature, complete = ns.Sets[item.owner]
        roleBonus:SetText(item.job .. " bonus    +1 " .. stat)
        roleBonus:SetTextColor(unpack(hero and item.job == hero.job and W.mint or W.muted))
        if signature then
            local _, _, _, count = Engine.Bonuses(db, item.owner)
            complete = count == #ns.Slots
            setName:SetText(signature.name .. " set    " .. count .. " / 4 equipped")
            signatureBonus:SetText(Engine.Card(item.owner).name .. "    +1 more " .. stat)
            signatureBonus:SetTextColor(unpack(item.owner == heroID and W.gold or W.muted))
        else
            setName:SetText("")
            signatureBonus:SetText("")
        end
        wearer:SetText(owner and ("Worn by " .. owner.name) or "Not equipped")
        copies:SetText(amount and (used .. " worn    /    " .. free .. " available") or "")
        upgrade:Available(amount ~= nil)
        action:Available(hero ~= nil and amount ~= nil)
        action.label:SetText(wearing and "Unequip" or owner and free == 0 and "Remove from wearer" or "Equip")
        if not amount then
            guidance:SetText(item.raidOnly and "Mythic weapon. Found only in Raid weapon packs." or "Open Gear packs to collect this item.")
        elseif not hero then
            guidance:SetText("Collect a hero before equipping this item.")
        elseif wearing and item.owner == heroID then
            guidance:SetText(complete and "Full set active. Your stats include an extra +4 Power and +4 Guard." or
                "Equip all four " .. signature.name .. " pieces for an extra +4 Power and +4 Guard.")
        elseif wearing then
            guidance:SetText("The hero's attributes include this item's bonuses.")
        elseif owner and free == 0 then
            guidance:SetText("Remove this item from " .. owner.name .. " before equipping it on " .. hero.name .. ".")
        elseif current then
            guidance:SetText("Equipping this item on " .. hero.name .. " will replace " .. current.name .. ".")
        else
            guidance:SetText("Equip this item in the " .. item.slot .. " slot on " .. hero.name .. ".")
        end
    end

    function p:Update(db)
        showHero(db)
        -- Keep catalog order within each group. Return to the inspected
        -- item's page even when arriving directly from a pack reveal.
        local missing = {}
        gear, itemIndex = {}, nil
        for _, item in ipairs(ns.Gear) do
            if not filter or item.job == filter then
                local list = db.cards[item.id] and gear or missing
                list[#list+1] = item
            end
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
