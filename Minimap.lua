local _, ns = ...
ns.Minimap = {}

local DEFAULT_ANGLE = 225
local button, glow, dragging, dragged

local function number(v)
    return (not issecretvalue or not issecretvalue(v)) and type(v) == "number"
        and v > -math.huge and v < math.huge
end

local function place()
    local angle = math.rad(VaultOfFablesDB.minimapAngle)
    local x, y = math.cos(angle), math.sin(angle)
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then
        local edge = math.max(math.abs(x), math.abs(y))
        x, y = x / edge, y / edge
    end
    local w, h = Minimap:GetWidth(), Minimap:GetHeight()
    if not number(w) or not number(h) or w <= 0 or h <= 0 then return end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x * (w / 2 + 6), y * (h / 2 + 6))
end

local function move()
    if not (GetCursorPosition and Minimap.GetCenter and Minimap.GetEffectiveScale) then return end
    local x, y = GetCursorPosition()
    local cx, cy = Minimap:GetCenter()
    local scale = Minimap:GetEffectiveScale()
    if not (number(x) and number(y) and number(cx) and number(cy) and number(scale) and scale > 0) then return end
    -- Cursor coordinates are pixels. The center is in the minimap's own UI units.
    x, y = x / scale - cx, y / scale - cy
    if x == 0 and y == 0 then return end
    VaultOfFablesDB.minimapAngle = math.deg(math.atan2(y, x)) % 360
    place()
end

local function leave()
    glow:Hide()
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

local function stop()
    dragging = false
    button:SetScript("OnUpdate", nil)
    leave()
end

function ns.Minimap.Start()
    if button then return button end
    if not (Minimap and Minimap.GetWidth and Minimap.GetHeight and Minimap.GetFrameLevel
        and CreateFrame and VaultOfFablesDB) then return end
    local angle = VaultOfFablesDB.minimapAngle
    VaultOfFablesDB.minimapAngle = number(angle) and angle % 360 or DEFAULT_ANGLE

    button = CreateFrame("Button", "VaultOfFablesMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    local image = ns.Widgets.Image
    local shadow = image(button, "Seal", -2, -1, 36, 36, "BACKGROUND")
    shadow:SetVertexColor(.04, .06, .12, .9)
    image(button, "Seal", 0, 0, 32, 32)
    glow = image(button, "Seal", 0, 0, 32, 32, "OVERLAY")
    glow:SetBlendMode("ADD")
    glow:SetAlpha(.4)
    glow:Hide()

    button:SetScript("OnEnter", function()
        if dragging then return end
        glow:Show()
        if not (GameTooltip and GameTooltip.SetOwner and GameTooltip.SetText
            and GameTooltip.AddLine and GameTooltip.Show) then return end
        GameTooltip:SetOwner(button, "ANCHOR_LEFT")
        GameTooltip:SetText("Vault of Fables", 1, .84, .52)
        GameTooltip:AddLine("Left-click to toggle the book.", 1, .95, .82)
        GameTooltip:AddLine("Right-click to open the pack shop.", 1, .95, .82)
        GameTooltip:AddLine("Drag to move around the minimap.", .48, .94, .84)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", leave)
    -- Depending on the client the release may still send OnClick. Only a
    -- fresh press should be able to open the book after a drag.
    button:SetScript("OnMouseDown", function() dragged = false end)
    button:SetScript("OnClick", function(_, key)
        if dragging or dragged then return end
        if key == "RightButton" then ns.Book.Show("packs")
        elseif key == "LeftButton" then ns.Book.Toggle() end
    end)
    button:SetScript("OnDragStart", function()
        dragging, dragged = true, true
        leave()
        button:SetScript("OnUpdate", move)
        move()
    end)
    button:SetScript("OnDragStop", function()
        if dragging then move() end
        stop()
    end)
    button:SetScript("OnHide", stop)
    button:SetScript("OnShow", place)
    if Minimap.HookScript then Minimap:HookScript("OnSizeChanged", place) end
    place()
    return button
end

function ns.Minimap.Reset()
    if not VaultOfFablesDB then return end
    VaultOfFablesDB.minimapAngle = DEFAULT_ANGLE
    if not ns.Minimap.Start() then return end
    stop()
    place()
    button:Show()
end
