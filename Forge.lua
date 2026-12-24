local _, ns = ...
local W, Engine = ns.Widgets, ns.Engine

function ns.BuildForge(p, navigate)
    local gear, selected, pending, feedback
    local owned, index

    -- Clear a bulk confirmation on any other action, including leaving
    -- this page or switching between test and account collections.
    local function clear()
        pending, feedback = nil, nil
    end
    p:SetScript("OnHide", clear)
    function p:Reset()
        clear()
        gear, selected = nil, nil
    end

    function p:Select(id)
        clear()
        local card = Engine.Card(id)
        selected, gear = id, card and card.gear == true
    end

    local function refresh(message)
        pending, feedback = nil, message
        ns.Book.Refresh()
    end

    W.Fill(p, 14, 80, 326, 527, .025, .04, .08, .58)
    W.Fill(p, 340, 80, 1, 527, .76, .6, .35, .58, "BORDER")
    W.Text(p, "Duplicates", 39, 98, 134, 35, 22, W.gold, "LEFT")
    local balance = W.Text(p, "", 174, 98, 141, 35, 19, W.orchid, "RIGHT")
    W.Fill(p, 39, 144, 276, 1, .77, .59, .29, .45, "BORDER")

    local summary = W.Frame(p, 39, 154, 276, 155)
    W.Text(summary, "Extra copies", 0, 0, 142, 30, 16, W.cream, "LEFT")
    W.Text(summary, "Dust from extras", 0, 31, 160, 30, 16, W.cream, "LEFT")
    local duplicates = W.Text(summary, "", 164, 0, 112, 30, 17, W.mint, "RIGHT")
    local value = W.Text(summary, "", 164, 31, 112, 30, 17, W.orchid, "RIGHT")
    W.Text(summary, "Dust extras across heroes and gear. Keep a spare for your next upgrade.",
        0, 64, 276, 45, 14, W.muted, "LEFT", true)
    local function confirmBulk(keepSpare)
        local db = ns.Current()
        local n, dust = Engine.Extras(db, keepSpare)
        if n == 0 then return end
        pending, feedback = { db = db, n = n, dust = dust, keep = keepSpare }, nil
        ns.Book.Refresh()
    end
    local reserve = W.Button(summary, "Keep one spare", 0, 116, 135, 38, function() confirmBulk(true) end, 14)
    local bulk = W.Button(summary, "Dust all extras", 142, 116, 134, 38, function() confirmBulk(false) end, 14)
    reserve.label:SetTextColor(unpack(W.mint))

    -- Cancel occupies the old button's position. Double-clicking the
    -- first button cannot accidentally convert the whole collection.
    local confirmation = W.Frame(p, 39, 154, 276, 155)
    local question = W.Text(confirmation, "", 0, 0, 276, 25, 16, W.gold)
    local warning = W.Text(confirmation, "", 0, 26, 276, 39, 14, W.cream, "CENTER", true)
    W.Button(confirmation, "Confirm", 0, 69, 276, 38, function()
        local db = ns.Current()
        local n, dust = Engine.Extras(db, pending and pending.keep)
        if not pending or pending.db ~= db or pending.n ~= n or pending.dust ~= dust then
            refresh("Your stacks changed. Review the new total.")
            return
        end
        local gained, err = Engine.SalvageAll(db, pending.keep)
        refresh(gained and ("Converted " .. n .. (n == 1 and " extra" or " extras") .. " into " .. gained .. " Dust.") or err)
    end)
    W.Button(confirmation, "Cancel", 0, 116, 276, 38, function() refresh() end)

    local function targetID(db)
        if gear then return db.gearTarget end
        return db.target
    end
    local target = W.Button(p, "", 39, 328, 276, 38, function()
        local db = ns.Current()
        local card = Engine.Card(selected)
        if not card then return end
        if targetID(db) == selected then
            local ok, err = Engine.Target(db, nil, card.gear == true)
            refresh(ok and "Duplicate target cleared." or err)
        else
            local ok, err = Engine.Target(db, selected)
            refresh(ok and ("Targeted " .. card.name .. " for your next bonus.") or err)
        end
    end)
    local targetNote = W.Text(p, "", 39, 371, 276, 47, 14, W.muted, "LEFT", true)
    W.Image(p, "Rule", 39, 424, 276, 14)
    W.Text(p, "Gear in use", 39, 449, 143, 28, 19, W.gold, "LEFT")
    local protected = W.Text(p, "", 180, 449, 135, 28, 16, W.mint, "RIGHT")
    W.Text(p, "Equipped gear stays safe. Upgrading a design improves every copy.",
        39, 480, 276, 57, 14, W.muted, "LEFT", true)
    W.Button(p, "View packs", 39, 549, 276, 36, function() navigate("packs") end)

    local function switch(toGear)
        if gear == toGear then return end
        gear, selected = toGear, nil
        refresh()
    end
    local function step(delta)
        if not index or #owned < 2 then return end
        selected = owned[(index - 1 + delta) % #owned + 1].id
        W.Sound("IG_ABILITY_PAGE_TURN")
        refresh()
    end
    local heroes = W.Button(p, "Heroes", 370, 102, 127, 36, function() switch(false) end, 16)
    local items = W.Button(p, "Gear", 508, 102, 127, 36, function() switch(true) end, 16)
    local heroLine = W.Fill(p, 374, 141, 119, 3, unpack(W.mint))
    local gearLine = W.Fill(p, 512, 141, 119, 3, unpack(W.mint))
    local prev = W.Button(p, "<", 732, 102, 40, 36, function() step(-1) end, 17)
    local page = W.Text(p, "", 773, 102, 104, 36, 16, W.cream)
    local nextCard = W.Button(p, ">", 878, 102, 40, 36, function() step(1) end, 17)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, delta)
        if delta ~= 0 then step(delta > 0 and -1 or 1) end
    end)

    local focus = W.Frame(p, 370, 166, 548, 389)
    local face = W.Card(focus, 6, 0, 253)
    local affinity = W.Text(focus, "", 0, 316, 265, 26, 14, W.mint)
    local role = W.Text(focus, "", 294, 0, 254, 26, 17, W.mint, "LEFT")
    local title = W.Text(focus, "", 294, 29, 254, 36, 23, W.cream, "LEFT")
    local segments = {}
    local stride = 258 / Engine.MAX_LEVEL
    for i = 1, Engine.MAX_LEVEL do
        local x = 294 + (i-1)*stride
        W.Fill(focus, x, 75, stride-4, 6, .18, .24, .33, 1, "BORDER")
        segments[i] = W.Fill(focus, x, 75, stride-4, 6, 1, .84, .52, 1, "ARTWORK")
    end
    W.Text(focus, "Now", 391, 104, 74, 26, 15, W.muted)
    local nextLabel = W.Text(focus, "", 465, 104, 83, 26, 15, W.muted)
    W.Fill(focus, 286, 133, 262, 39, .03, .05, .1, .67)
    local function stat(name, y)
        W.Text(focus, name, 294, y, 97, 39, 17, W.cream, "LEFT")
        local current = W.Text(focus, "", 391, y, 74, 39, 18, W.cream)
        local after = W.Text(focus, "", 465, y, 83, 39, 18, W.mint)
        return function(n, gain, cost)
            current:SetText(tostring(n))
            after:SetText(cost and tostring(n + gain) or "")
            after:SetTextColor(unpack(gain > 0 and W.mint or W.muted))
        end
    end
    local power, guard = stat("Power", 133), stat("Guard", 173)
    W.Image(focus, "Rule", 290, 223, 258, 15)
    local equipment = W.Text(focus, "", 294, 246, 254, 23, 14, W.muted, "LEFT")
    local partner = W.Text(focus, "", 294, 269, 254, 62, 15, W.gold, "LEFT", true)

    local single = W.Button(focus, "", 0, 350, 265, 39, function()
        local amount, err = Engine.Salvage(ns.Current(), selected, 1)
        refresh(amount and ("Converted one extra into " .. amount .. " Dust.") or err)
    end)
    local upgrade = W.Button(focus, "", 294, 350, 254, 39, function()
        local level, err = Engine.Upgrade(ns.Current(), selected)
        if level then W.Sound("IG_ABILITY_PAGE_TURN") end
        refresh(level and (face.card.name .. " reached level " .. level .. ".") or err)
    end, 14)
    local empty = W.Frame(p, 370, 166, 548, 389)
    W.Image(empty, "Back", 213, 11, 122, 190)
    W.Image(empty, "Rule", 147, 213, 254, 15)
    local emptyTitle = W.Text(empty, "", 0, 240, 548, 35, 22, W.gold)
    local emptyHint = W.Text(empty, "", 24, 279, 500, 35, 15, W.muted)
    W.Button(empty, "Open shop", 184, 333, 180, 39, function() navigate("packs") end)
    local status = W.Text(p, "", 362, 566, 564, 29, 15, W.mint)

    function p:Update(db)
        local count, dust = Engine.Extras(db)
        local surplus, surplusDust = Engine.Extras(db, true)
        if pending then
            local n, gain = count, dust
            if pending.keep then n, gain = surplus, surplusDust end
            if pending.db ~= db or pending.n ~= n or pending.dust ~= gain then clear() end
        end
        balance:SetText(db.dust .. " Dust")
        duplicates:SetText(tostring(count))
        value:SetText("+" .. dust)
        bulk:Available(count > 0)
        reserve:Available(surplus > 0)
        summary:SetShown(not pending)
        confirmation:SetShown(pending ~= nil)
        if pending then
            question:SetText("Dust " .. pending.n .. (pending.n == 1 and " extra" or " extras") .. " for " .. pending.dust .. " Dust?")
            warning:SetText(pending.keep and "Keep one spare per design if available. Dusting is permanent." or
                "This spends all upgrade spares. Worn copies stay equipped.")
        end
        local worn = 0
        for id in pairs(db.equipped) do worn = worn + Engine.GearCount(db, id) end
        protected:SetText(worn .. " equipped")

        if gear == nil then gear = Engine.Stats(db) == 0 and Engine.Stats(db, true) > 0 end
        owned, index = {}, nil
        for _, card in ipairs(gear and ns.Gear or ns.Cards) do
            if db.cards[card.id] then
                owned[#owned+1] = card
                if card.id == selected then index = #owned end
            end
        end
        index = index or (#owned > 0 and 1 or nil)
        local card = owned[index]
        selected = card and card.id
        heroes.label:SetTextColor(unpack(gear and W.muted or W.mint))
        items.label:SetTextColor(unpack(gear and W.mint or W.muted))
        heroLine:SetShown(not gear)
        gearLine:SetShown(gear)
        prev:Available(#owned > 1)
        nextCard:Available(#owned > 1)
        page:SetText((index or 0) .. " / " .. #owned)
        focus:SetShown(card ~= nil)
        empty:SetShown(not card)
        local current = Engine.Card(targetID(db))
        local targeted = current ~= nil and current == card
        target.label:SetText(targeted and "Clear target" or "Target duplicate")
        target.label:SetTextColor(unpack(targeted and W.mint or W.cream))
        target:Available(targeted or (card ~= nil and not card.raidOnly and Engine.UpgradeCost(db, selected) ~= nil))
        local opened = gear and db.gearOpened or db.opened
        local remaining = Engine.BONUS_EVERY - opened % Engine.BONUS_EVERY
        local bonus = gear and "gear" or "hero"
        local when = remaining == 1 and "next pack" or ("in " .. remaining .. " packs")
        if not card then
            targetNote:SetText("Collect a card first to target a matching extra.")
        elseif card.raidOnly then
            targetNote:SetText(gear and "Mythic weapons drop only from Raid weapon packs." or
                "Mythic heroes drop only from Raid packs.")
        elseif not target:IsEnabled() then
            targetNote:SetText("This card is fully upgraded.")
        elseif current then
            targetNote:SetText("Current " .. bonus .. " target  •  " .. current.name .. ". Bonus " .. when .. ".")
        elseif not gear and db.wish then
            targetNote:SetText("Targeting this hero replaces your current wish.")
        else
            targetNote:SetText("Get a matching extra with your " .. bonus .. " bonus " .. when .. ".")
        end
        local hint = ""
        if card then
            local amount = db.cards[selected]
            local atk, def, level = Engine.Attributes(db, card)
            local cost = Engine.UpgradeCost(db, selected)
            face:Display(card, amount)
            role:SetText(card.role)
            title:SetText("Level " .. level .. " of " .. Engine.MAX_LEVEL)
            for i, segment in ipairs(segments) do segment:SetShown(i <= level) end
            nextLabel:SetText(cost and "Next" or "")
            -- Gear alternates Power and Guard. Heroes improve both, on
            -- top of the currently equipped bonuses returned above.
            power(atk, gear and level % 2 or 1, cost)
            guard(def, gear and (level + 1) % 2 or 1, cost)
            local spares = Engine.Spares(db, selected)
            if gear then
                local used = Engine.Used(db, selected)
                local owner = Engine.Card(Engine.Wearer(db, selected))
                local signature = ns.Sets[card.owner]
                local stat = card.job == "Tank" and "Guard" or "Power"
                affinity:SetText(signature and (signature.name .. "   •   " .. Engine.Card(card.owner).name)
                    or (card.job .. " bonus    +1 " .. stat))
                equipment:SetText(card.slot .. "   •   " .. used .. " worn   /   " .. spares .. " spare")
                local extra = used > 1 and (" and " .. (used - 1) .. " more") or ""
                partner:SetText(owner and ("On " .. owner.name .. extra) or "Not equipped")
            else
                local names, set = {}, db.equipped[selected] or {}
                local extraPower, extraGuard, matched, count = Engine.Bonuses(db, selected)
                local signature = ns.Sets[selected]
                local progress = signature and (signature.name .. " " .. count .. "/4") or (card.job .. " " .. matched .. "/4")
                affinity:SetText(progress .. "   •   +" .. extraPower .. " Power   +" .. extraGuard .. " Guard")
                for _, slot in ipairs(ns.Slots) do
                    local item = Engine.Card(set[slot])
                    if item then names[#names + 1] = item.name end
                end
                equipment:SetText("Equipped gear    " .. #names .. " / " .. #ns.Slots)
                partner:SetText(#names > 0 and table.concat(names, ", ") or "None")
            end
            single.label:SetText("Dust one extra (+" .. Engine.DUST[card.rarity] .. " Dust)")
            single:Available(spares > 0)
            upgrade.label:SetText(cost and ("Upgrade (1 extra + " .. cost .. " Dust)") or "Max level")
            upgrade:Available(cost ~= nil and spares > 0 and db.dust >= cost)
            if gear and amount > 1 and spares == 0 then
                hint = "All copies are worn. Unequip one in the Armory to free a spare."
            elseif cost and spares == 0 then
                hint = "You need another copy of " .. card.name ..
                    (cost > db.dust and (" and " .. (cost - db.dust) .. " more Dust.") or ".")
            elseif cost and cost > db.dust then
                hint = "You need " .. (cost - db.dust) .. " more Dust to upgrade."
            elseif amount == 1 then
                hint = "Your last copy is protected."
            end
        else
            emptyTitle:SetText(gear and "No gear yet" or "No heroes yet")
            emptyHint:SetText(gear and "Open a Gear pack to collect equipment." or
                "Open a dungeon or raid pack to collect heroes.")
        end
        status:SetText(feedback or hint)
        status:SetTextColor(unpack(feedback and W.mint or W.muted))
    end
    return p
end
