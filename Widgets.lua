local addonName, ns = ...
local W = {}
ns.Widgets = W
local art = "Interface\\AddOns\\" .. addonName .. "\\Art\\"

W.gold = { 1, .84, .52 }
W.cream = { 1, .95, .82 }
W.muted = { .69, .77, .85 }
W.mint = { .48, .94, .84 }
W.orchid = { .87, .68, 1 }
W.rose = {1, .41, .5}
local tiers = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
local ink = {
    { .86, .89, .95 }, { .49, .96, .64 }, { .4, .78, 1 },
    { .86, .61, 1 }, { 1, .70, .29 }, W.rose,
}

function W.Place(item, parent, x, y, w, h)
    item:SetSize(w, h)
    item:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    return item
end

function W.Frame(parent, x, y, w, h, kind)
    return W.Place(CreateFrame(kind or "Frame", nil, parent), parent, x, y, w, h)
end

function W.Image(parent, file, x, y, w, h, layer, sublevel)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sublevel or 0)
    W.Place(t, parent, x, y, w, h)
    if file then t:SetTexture(art .. file) end
    return t
end

function W.Fill(parent, x, y, w, h, r, g, b, a, layer, sublevel)
    local t = W.Image(parent, nil, x, y, w, h, layer or "BACKGROUND", sublevel)
    t:SetColorTexture(r, g, b, a or 1)
    return t
end

function W.Text(parent, value, x, y, w, h, size, color, justify, wrap)
    local f = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    W.Place(f, parent, x, y, w, h)
    f:SetFont(STANDARD_TEXT_FONT, size, "")
    f:SetWordWrap(wrap or false)
    f:SetNonSpaceWrap(false)
    f:SetJustifyH(justify or "CENTER")
    f:SetJustifyV("MIDDLE")
    f:SetShadowOffset(1, -1)
    f:SetShadowColor(0, 0, 0, .8)
    f:SetTextColor(unpack(color or W.cream))
    f:SetText(value)
    return f
end

function W.Hover(button)
    local glow = W.Fill(button, 1, 1, button:GetWidth()-2, button:GetHeight()-2,
        .91, .86, .68, .11, "ARTWORK", 6)
    glow:Hide()
    button:SetScript("OnEnter", function(self)
        if self:IsEnabled() then glow:Show() end
    end)
    button:SetScript("OnLeave", function() glow:Hide() end)
    button:SetScript("OnHide", function() glow:Hide() end)
    button:SetScript("OnDisable", function() glow:Hide() end)
end

function W.Button(parent, value, x, y, w, h, callback, size)
    local b = W.Frame(parent, x, y, w, h, "Button")
    W.Image(b, "Action", 0, 0, w, h, "BACKGROUND")
    b.label = W.Text(b, value, 2, 0, w-4, h, size or 15, W.cream)
    b:SetScript("OnClick", callback)
    W.Hover(b)
    function b:Available(enabled)
        self:SetEnabled(enabled)
        self:SetAlpha(enabled and 1 or .46)
    end
    return b
end

function W.Sound(key)
    if SOUNDKIT and SOUNDKIT[key] then PlaySound(SOUNDKIT[key]) end
end

function W.PullSound(rarity)
    if rarity >= 5 and SOUNDKIT and SOUNDKIT.UI_LEGENDARY_LOOT_TOAST then
        W.Sound("UI_LEGENDARY_LOOT_TOAST")
    elseif rarity >= 4 and SOUNDKIT and SOUNDKIT.UI_EPICLOOT_TOAST then
        W.Sound("UI_EPICLOOT_TOAST")
    else
        W.Sound("IG_ABILITY_PAGE_TURN")
    end
end

-- A short burst on the revealed face. Nothing runs between openings.
local function pullEffects(b, face, back, w, h)
    local aura = W.Image(b, nil, -.208*w, -.16*h, w*1.416, h*1.32, "BACKGROUND")
    local gleam = W.Fill(face, 4, 4, w-8, h-8, 1, .88, .57, .48, "ARTWORK", 3)
    local stars = {}
    for i = 1, 10 do
        local size = i%2 == 0 and 22 or 13
        local star = W.Image(face, "Spark", 0, 0, size, size, "OVERLAY", 2)
        star:SetBlendMode("ADD")
        stars[i] = star
    end
    local age, rarity
    local function stop(self)
        self:SetScript("OnUpdate", nil)
        face:SetAlpha(1)
        gleam:Hide()
        for _, star in ipairs(stars) do star:Hide() end
    end
    local function update(self, elapsed)
        age = age + elapsed
        if age < 0 then return end
        back:Hide()
        face:SetAlpha(math.min(1, age * 10))
        local t = age / (rarity == 6 and 1.6 or rarity == 5 and 1.15 or .72)
        if t >= 1 then stop(self) return end
        gleam:SetAlpha(math.max(0, 1 - age * 3.6))
        if rarity < 3 then return end
        for i, star in ipairs(stars) do
            local f = (t - (i%4)*.06) / .81
            if f >= 0 and f <= 1 then
                local x = ((i*37)%97) / 97
                local y = ((i*23)%89) / 89
                star:ClearAllPoints()
                star:SetPoint("TOPLEFT", face, "TOPLEFT", (x+(x-.5)*f*.28)*w-9, (f*.46-y)*h+9)
                star:SetAlpha(4*f*(1-f))
                star:Show()
            else
                star:Hide()
            end
        end
    end
    function b:Flash(delay)
        age = -(delay or 0)
        rarity = self.card.rarity
        local color = ink[rarity]
        gleam:SetColorTexture(color[1], color[2], color[3], .48)
        gleam:Show()
        face:SetAlpha(0)
        back:Show()
        self:SetScript("OnUpdate", update)
    end
    function b:Glow(card, hidden)
        stop(self)
        aura:SetShown(card.rarity >= 3)
        if card.rarity >= 3 then
            aura:SetTexture(art .. "Aura" .. card.rarity)
            aura:SetAlpha(hidden and .36 or 1)
        end
    end
    stop(b)
    b.StopFlash = stop
end

-- All card views reuse the same art, border and labels at different sizes.
-- The client lazily loads the portraits for the current page.
function W.Card(parent, x, y, w, callback, pull)
    local scale = w / 180
    local h = 222 * scale
    local b = W.Frame(parent, x, y, w, h, callback and "Button" or "Frame")
    local face = W.Frame(b, 0, 0, w, h)
    local portrait = W.Image(face, nil, 6*scale, 6*scale, 168*scale, 168*scale, "BACKGROUND")
    -- Small inset to avoid sampling the boundary of the source tiles.
    portrait:SetTexCoord(.012, .988, .012, .988)
    local border = W.Image(face, nil, 0, 0, w, h)
    W.Image(face, "Ribbon", 120*scale, 3*scale, 50*scale, 30*scale, "ARTWORK", 1)
    local count = W.Text(face, "", 121*scale, 4*scale, 48*scale, 22*scale, 12*scale, W.cream)
    local name = W.Text(face, "", 8*scale, 170*scale, 164*scale, 24*scale, 16*scale, W.cream)
    local tier = W.Text(face, "", 16*scale, 193*scale, 148*scale, 18*scale, 13*scale, W.muted)
    local back = W.Image(b, "Back", .06*w, 0, .88*w, h)
    back:Hide()

    if pull then pullEffects(b, face, back, w, h) end
    function b:Display(card, amount, isNew, hidden, wanted, preview, badge)
        self.card = card
        self:Show()
        back:SetShown(hidden or false)
        face:SetShown(not hidden)
        if self.Glow then self:Glow(card, hidden) end
        if hidden then return end
        local missing = (not amount or amount == 0) and not preview and not wanted
        portrait:SetTexture(art .. card.id)
        portrait:SetDesaturated(missing)
        local tint = missing and .42 or 1
        portrait:SetVertexColor(tint, tint, tint)
        border:SetTexture(art .. "Frame" .. card.rarity)
        border:SetDesaturated(missing)
        local f = #card.name >= 15 and 14 or 16
        name:SetFont(STANDARD_TEXT_FONT, f*scale, "")
        name:SetText(card.name)
        name:SetTextColor(unpack(missing and W.muted or W.cream))
        local role = card.job or card.slot
        tier:SetText(tiers[card.rarity] .. (role and not badge and ("  •  " .. role) or ""))
        tier:SetTextColor(unpack(ink[card.rarity]))
        count:SetTextColor(unpack(wanted and W.gold or isNew and W.mint or W.cream))
        count:SetText(badge or wanted and "WISH" or (missing or preview) and "Missing" or isNew and "NEW" or ("x" .. amount))
        count:SetFont(STANDARD_TEXT_FONT, ((missing or preview) and 10 or 12)*scale, "")
    end
    if callback then
        b:SetScript("OnClick", callback)
        -- The card face is a child frame, so highlight that layer separately.
        local light = W.Fill(face, 5, 5, w-10, h-10, 1, .94, .75, .12, "ARTWORK", 4)
        light:Hide()
        b:SetScript("OnEnter", function() light:Show() back:SetVertexColor(1, 1, 1) end)
        b:SetScript("OnLeave", function() light:Hide() back:SetVertexColor(.89, .89, .89) end)
        b:SetScript("OnHide", function(self)
            light:Hide()
            if self.StopFlash then self:StopFlash() end
        end)
    end
    return b
end
