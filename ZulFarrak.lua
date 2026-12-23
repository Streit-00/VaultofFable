local _, ns = ...
ns.ZF = {}

-- Solo Forever fallback for missed encounter events. Only these eight
-- creatures correspond to Zul'Farrak encounters. Ignore adds and rares.
local encounters = {
    [7795] = 593, [7273] = 594, [8127] = 595, [7272] = 596,
    [7271] = 597, [7796] = 598, [7275] = 599, [7267] = 600,
}

local function inSoloZF()
    local _, kind, _, _, _, _, _, map = GetInstanceInfo()
    if issecretvalue(map) or issecretvalue(kind) or map ~= 209 or kind ~= "party" then return false end
    local grouped = IsInGroup()
    return not issecretvalue(grouped) and not grouped
end

function ns.ZF.Start(reward)
    if not (ns.forever and GetInstanceInfo and IsInGroup and issecretvalue) then return end
    local frame = CreateFrame("Frame")
    local seen, active = {}, false

    local function update()
        local enabled = inSoloZF()
        if active == enabled then return end
        active = enabled
        for _, name in ipairs({ "UNIT_DIED", "PARTY_KILL" }) do
            -- Both are optional frame events. Unsupported clients retain
            -- the regular ENCOUNTER_END and BOSS_KILL handlers.
            if active then
                pcall(frame.RegisterEvent, frame, name)
            else
                pcall(frame.UnregisterEvent, frame, name)
            end
        end
    end

    frame:SetScript("OnEvent", function(_, event, first, second)
        if event == "PLAYER_ENTERING_WORLD" then
            seen = {}
            update()
            return
        end
        if event == "GROUP_ROSTER_UPDATE" then update() return end
        -- Creature identities can be secret in an instance. Don't inspect
        -- those values, even to check the cache.
        local guid = first
        if event == "PARTY_KILL" then guid = second end
        if issecretvalue(guid) or type(guid) ~= "string" or seen[guid] then return end
        local npc = guid:match("^Creature%-[^-]+%-[^-]+%-[^-]+%-[^-]+%-(%d+)%-[^-]+$")
        local encounter = encounters[tonumber(npc)]
        if encounter and inSoloZF() then
            seen[guid] = true
            reward(encounter) -- shared tracker suppresses duplicate encounter events
        end
    end)
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE")
end
