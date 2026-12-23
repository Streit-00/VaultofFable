local _, ns = ...
local W, A, E = ns.Widgets, ns.Arena, ns.Engine
local coral = {1, .57, .48}

local function health(parent, x, width, color)
    local text = W.Text(parent, "", x, 146, width, 25, 16, W.cream, "LEFT")
    W.Fill(parent, x, 177, width, 9, .06, .08, .13, 1, "BORDER")
    local bar = W.Fill(parent, x, 177, width, 9, color[1], color[2], color[3], 1, "ARTWORK")
    return function(name, current, maximum)
        text:SetText(name .. "     " .. current .. " / " .. maximum)
        bar:SetWidth(math.max(1, width * current / maximum))
        bar:SetShown(current > 0)
    end
end

-- Existing assignments take precedence, including equipment on the other team.
local function equipTeam(db, team)
    local free = {}
    for _, item in ipairs(ns.Gear) do
        if db.cards[item.id] and not E.Wearer(db, item.id) then
            local power, guard = E.Attributes(db, item)
            free[#free+1] = {id = item.id, score = power + guard}
        end
    end
    table.sort(free, function(a,b)
        if a.score == b.score then return a.id < b.id end
        return a.score > b.score
    end)
    local used = 0
    for _, id in ipairs(team) do
        local nextItem = free[used+1]
        if not nextItem then break end
        if not db.equipped[id] and E.Equip(db, id, nextItem.id) then used = used+1 end
    end
    return used
end

function ns.BuildArena(p, navigate, armory)
    local mode, stage, squad, fight, selected, editing, batch, note, entered
    function p:Reset()
        mode, stage, squad = "dungeon", nil, 1
        fight, selected, editing, batch, note, entered = nil, nil, false, 1, nil, {}
    end
    p:Reset()
    local function team(db)
        return mode == "raid" and db.raidTeam or db.team
    end
    local function cleared(db)
        return mode == "raid" and db.raidCleared or db.cleared
    end
    local function refresh(message)
        note = message
        ns.Book.Refresh()
    end
    local function switch(to)
        mode, stage, squad = to, nil, 1
        refresh()
    end
    local function auto()
        A.Auto(ns.Current(), mode)
        squad = 1
        refresh("Picked your strongest available heroes.")
    end
    local function start()
        local result, err = A.Start(ns.Current(), stage, mode)
        if not result then refresh(err) return end
        fight, selected = result, 1
        W.Sound("IG_ABILITY_PAGE_TURN")
        refresh()
    end
    local function leave(delta)
        fight, selected, squad = nil, nil, 1
        stage = stage + delta
        refresh()
    end
    local function play(action)
        local ok, err = A.Play(fight, selected, action)
        if not ok then refresh(err) return end
        selected = (A.Squad(fight)-1)*5 + 1
        if selected == fight.rest then selected = selected+1 end
        if fight.status == "won" then W.PullSound(4) end
        refresh()
    end

    local scene = W.Frame(p, 0, 0, 960, 666)
    W.Image(scene, "Arena", 12, 79, 936, 529, "BACKGROUND", -5)
    W.Fill(scene, 12, 79, 936, 57, .018, .035, .075, .83)
    W.Fill(scene, 12, 136, 936, 1, .77, .59, .29, .6)
    W.Fill(scene, 12, 137, 936, 62, .02, .04, .08, .62)
    W.Fill(scene, 12, 445, 936, 163, .012, .033, .071, .94)
    W.Fill(scene, 12, 444, 936, 1, .84, .68, .39, .75)
    local heading = W.Text(scene, "", 268, 86, 424, 42, 21, W.gold)
    local teamHP = health(scene, 39, 351, W.mint)
    local enemyHP = health(scene, 685, 237, coral)
    local incoming = W.Text(scene, "", 416, 146, 247, 41, 18, coral)
    local enemy = W.Card(scene, 751, 217, 168)
    local hand = {}
    for i = 1, 5 do
        local x = 33 + (i-1)*134
        local empty = W.Image(scene, "Back", x+11, 243, 103, 148, "BORDER")
        empty:SetAlpha(.61)
        local glow = W.Fill(scene, x-3, 232, 130, 195, .41, .98, .87, .92, "BORDER")
        local base = W.Fill(scene, x-1, 234, 126, 191, .015, .034, .065, .91, "BORDER", 1)
        local face = W.Card(scene, x, 235, 124, function(self)
            if not fight then
                armory(self.card.id)
            elseif fight.status == "active" and self.slot ~= fight.rest then
                selected = self.slot
                refresh()
            end
        end)
        local caption = W.Text(scene, "", x-1, 390, 126, 32, 13, W.cream)
        hand[i] = {face = face, empty = empty, base = base, glow = glow, caption = caption}
    end
    W.Text(scene, "VS", 695, 285, 53, 47, 21, W.gold)

    -- Setup and team management
    local lobby = W.Frame(scene, 0, 0, 960, 666)
    local dungeon = W.Button(lobby, "Dungeon", 36, 90, 106, 35, function() switch("dungeon") end)
    local raid = W.Button(lobby, "Raid", 149, 90, 91, 35, function() switch("raid") end)
    local prev = W.Button(lobby, "<", 733, 90, 39, 35, function() stage = stage-1 refresh() end, 17)
    local number = W.Text(lobby, "", 775, 90, 104, 35, 16, W.cream)
    local nextStage = W.Button(lobby, ">", 882, 90, 39, 35, function() stage = stage+1 refresh() end, 17)
    local count = W.Text(lobby, "", 38, 456, 282, 34, 18, W.mint, "LEFT")
    local reward = W.Text(lobby, "", 574, 456, 348, 34, 17, W.gold, "RIGHT")
    local squads = W.Frame(lobby, 365, 456, 230, 34)
    W.Button(squads, "<", 0, 0, 34, 33, function() squad = (squad+2)%4+1 refresh() end)
    local squadNumber = W.Text(squads, "", 36, 0, 158, 33, 15, W.cream)
    W.Button(squads, ">", 196, 0, 34, 33, function() squad = squad%4+1 refresh() end)
    local help = W.Text(lobby, "", 36, 494, 888, 36, 15, W.muted, "LEFT")
    local edit = W.Button(lobby, "Edit team", 37, 545, 143, 40, function()
        editing, batch = true, 1
        refresh()
    end)
    local pick = W.Button(lobby, "Auto-pick", 191, 545, 142, 40, auto)
    local equip = W.Button(lobby, "Equip team", 344, 545, 147, 40, function()
        local db = ns.Current()
        local n = equipTeam(db, team(db))
        refresh(n == 0 and "No free equipment or empty slots. Open a gear pack or change equipment in the Armory."
            or ("Equipped " .. n .. (n == 1 and " hero." or " heroes.") .. " Click a hero to change gear."))
    end)
    local gearCount = W.Text(lobby, "", 499, 545, 195, 40, 15, W.cream)
    local launch = W.Button(lobby, "Start battle", 702, 545, 220, 40, start, 17)
    launch.label:SetTextColor(unpack(W.mint))
    local sample = W.Button(lobby, "Try sample team", 702, 545, 220, 40, ns.Spar, 16)

    local editor = W.Frame(p, 0, 0, 960, 666)
    W.Fill(editor, 12, 79, 936, 529, .025,.04,.08,.54)
    local title = W.Text(editor, "", 37, 90, 392, 36, 21, W.gold, "LEFT")
    local left = W.Button(editor, "<", 439, 90, 39, 36, function() batch=batch-1 refresh() end)
    local page = W.Text(editor, "", 481, 90, 102, 36, 15, W.cream)
    local right = W.Button(editor, ">", 586, 90, 39, 36, function() batch=batch+1 refresh() end)
    W.Button(editor, "Auto-pick", 652, 90, 129, 36, auto)
    W.Button(editor, "Done", 792, 90, 130, 36, function() editing=false squad=1 refresh() end)
    local hint = W.Text(editor, "", 39, 130, 880, 28, 15, W.muted, "LEFT")
    local roster = {}
    for i = 1, 10 do
        local x, y = 53+((i-1)%5)*177, 166+math.floor((i-1)/5)*217
        local line = W.Fill(editor,x,y+209,145,2,.48,.94,.84,1)
        local face = W.Card(editor, x, y, 145, function(self)
            local _, err = A.Toggle(ns.Current(), self.card.id, mode)
            refresh(err)
        end)
        local caption = W.Text(editor, "", x-9,y+180,163,27,14,W.mint)
        roster[i] = {face=face, line=line, caption=caption}
    end
    local function showEditor(db)
        local owned, slot = {}, {}
        for _, hero in ipairs(ns.Cards) do
            if db.cards[hero.id] then owned[#owned+1] = hero end
        end
        for i, id in ipairs(team(db)) do slot[id]=i end
        local pages = math.max(1, math.ceil(#owned/#roster))
        batch = math.min(batch, pages)
        title:SetText((mode=="raid" and "Raid" or "Dungeon").." team    "..#team(db).." / "..A.Size(mode))
        page:SetText(batch.." / "..pages)
        left:Available(batch>1)
        right:Available(batch<pages)
        hint:SetText(note or "Click a hero to add or remove them. When your team is full, remove a hero first.")
        for i, r in ipairs(roster) do
            local hero = owned[(batch-1)*#roster+i]
            local index = hero and slot[hero.id]
            r.line:SetShown(index ~= nil)
            r.caption:SetShown(hero ~= nil)
            if hero then
                local power, guard, level = E.Attributes(db,hero)
                r.face:Display(hero, 1, false,false,false,false,"Lv "..level)
                local text = index and ("Slot "..index.."    •    ") or ""
                r.caption:SetText(text..power.." P   "..guard.." G")
                r.caption:SetTextColor(unpack(index and W.mint or W.muted))
            else
                r.face:Hide()
            end
        end
    end

    -- The battle snapshot stays in memory while the player visits other tabs.
    local battle = W.Frame(scene, 0, 0, 960, 666)
    local turn = W.Text(battle, "", 38, 88, 229, 39, 17, W.mint, "LEFT")
    local charge = W.Text(battle, "", 692, 88, 228, 39, 17, W.orchid, "RIGHT")
    local feedback = W.Text(battle, "", 39, 451, 882, 36, 16, W.cream, "LEFT")
    local controls = W.Frame(battle, 0, 0, 960, 666)
    local active = W.Text(controls, "", 39, 486, 880, 35, 16, W.mint, "LEFT")
    local attacks = {}
    for i, action in ipairs({"strike", "guard", "burst"}) do
        local x = 39+(i-1)*238
        local label = ({"Strike", "Guard", "Burst"})[i]
        local button = W.Button(controls, label, x, 528, 221, 39, function() play(action) end, 17)
        button.label:SetTextColor(unpack(({W.gold, W.mint, W.orchid})[i]))
        local value = W.Text(controls, "", x-4, 570, 229, 29, 14, W.cream)
        attacks[action] = {button=button, value=value}
    end
    W.Button(controls, "Retreat", 772, 528, 148, 39, function() leave(0) end)
    W.Text(controls, "No penalty", 772, 570, 148, 29, 14, W.muted)
    local endPanel = W.Frame(battle, 0, 0, 960, 666)
    local outcome = W.Text(endPanel, "", 35, 485, 890, 45, 22, W.gold)
    W.Button(endPanel, "Back to team", 161, 545, 201, 39, function() leave(0) end)
    W.Button(endPanel, "Rematch", 379, 545, 201, 39, start)
    local advance = W.Button(endPanel, "Next stage", 597, 545, 201, 39, function() leave(1) end)
    local function showBattle()
        local ongoing = fight.status == "active"
        controls:SetShown(ongoing)
        endPanel:SetShown(not ongoing)
        local id = mode == "raid" and ("    /    Squad "..A.Squad(fight)) or ""
        turn:SetText("Turn "..fight.turn..id)
        charge:SetText("Burst charge     "..fight.charge.." / 3")
        local last = fight.last
        local rule = mode == "raid" and "Your four squads take turns. Each squad shares the same health pool." or
            "Your chosen hero rests on the next turn. Guard to reduce incoming damage."
        feedback:SetText(last and ("Last turn     •     "..last.damage.." damage dealt     /     "..last.blocked.." blocked     /     "..last.taken.." taken") or rule)
        if ongoing then
            local hero = fight.team[selected].card
            active:SetText(hero.name.." selected.  Choose another hero or play an action.")
            for action, button in pairs(attacks) do
                local hit, block = A.Preview(fight, selected, action)
                button.button:Available(hit ~= nil)
                button.value:SetText(hit and (hit.." damage"..(block > 0 and ("   /   "..block.." block") or "")..
                    (action ~= "burst" and fight.charge<3 and "   /   +1 charge" or "")) or "Requires 3 charge")
            end
        else
            local won = fight.status == "won"
            local prize = fight.reward>0 and ("First clear    +"..fight.reward.." Coins") or "Stage already cleared"
            outcome:SetText(won and ("Victory!     •     "..prize) or "Defeat    •    Try guarding the strongest hits.")
            advance:Available(won and stage<A.STAGES)
        end
    end

    function p:Update(db, unique)
        editor:SetShown(editing)
        scene:SetShown(not editing)
        if editing then showEditor(db) return end
        if not entered[mode] and #team(db)==0 and unique>0 then
            A.Auto(db,mode)
            entered[mode] = true
        end
        local size, list, raidMode = A.Size(mode), team(db), mode=="raid"
        stage = stage or math.min(A.STAGES,cleared(db)+1)
        local boss = A.Stage(stage,mode)
        local group = fight and A.Squad(fight) or squad
        heading:SetText(ns.Chapters[stage])
        enemy:Display(boss.enemy,1,false,false,false,false,"BOSS")
        lobby:SetShown(not fight)
        battle:SetShown(fight ~= nil)
        local hp, worn = 14,0
        if fight then
            showBattle()
        else
            for _,id in ipairs(list) do
                local _, guard = E.Attributes(db,E.Card(id))
                hp = hp + guard
                if db.equipped[id] then worn = worn+1 end
            end
            prev:Available(stage>1)
            nextStage:Available(stage<A.STAGES and stage<=cleared(db))
            number:SetText(stage.." / "..A.STAGES)
            squads:SetShown(raidMode)
            squadNumber:SetText("Squad "..squad.." / 4")
            dungeon.label:SetTextColor(unpack(raidMode and W.muted or W.mint))
            raid.label:SetTextColor(unpack(raidMode and W.mint or W.muted))
            count:SetText((raidMode and "Raid" or "Dungeon").." team     "..#list.." / "..size)
            reward:SetText(stage<=cleared(db) and "Cleared    /    Practice" or ("First clear    +"..boss.reward.." Coins"))
            edit:Available(unique>0)
            pick:Available(unique>0)
            equip:Available(#list>0 and worn<#list)
            gearCount:SetText(worn.." / "..#list.." equipped")
            sample:SetShown(unique<size)
            launch:SetShown(unique>=size)
            launch:Available(#list==size)
            local instruction = raidMode and "Four squads of five take turns. Click a hero to manage gear." or
                "Click a hero to manage gear. Equip team fills empty slots with unused items."
            if unique<size then
                instruction = "Collect "..size.." different heroes or try a temporary sample team."
            elseif #list<size then
                instruction = "Fill the remaining slots with Edit team or Auto-pick."
            end
            help:SetText(note or instruction)
        end
        teamHP("Team health", fight and fight.hp or hp, fight and fight.maxHP or hp)
        enemyHP("Boss health", fight and fight.enemyHP or boss.maxHP,boss.maxHP)
        incoming:SetText(fight and (fight.status=="active" and ("Incoming   "..fight.incoming.." damage") or "Battle over")
            or ("First hit   "..boss.hits[1].." damage"))
        for i, slot in ipairs(hand) do
            local index = (group-1)*5+i
            local member = fight and fight.team[index]
            local hero = member and member.card or E.Card(list[index])
            local resting = fight and fight.rest == index and fight.status == "active"
            local chosen = fight and selected==index and fight.status=="active"
            slot.glow:SetShown(chosen or false)
            slot.empty:SetShown(not hero)
            slot.base:SetShown(hero~=nil)
            slot.caption:SetShown(hero~=nil)
            if hero then
                local power, guard, level
                if member then power, guard, level = member.power,member.guard,member.level
                else power, guard, level = E.Attributes(db,hero) end
                slot.face.slot = index
                slot.face:Display(hero,1,false,false,false,false,"Lv "..level)
                slot.face:SetAlpha(resting and .46 or 1)
                slot.face:SetEnabled(not fight or (fight.status=="active" and not resting))
                slot.caption:SetText(resting and "Resting" or (power.." Pwr    "..guard.." Grd"))
                slot.caption:SetTextColor(unpack(chosen and W.mint or resting and W.muted or W.cream))
            else
                slot.face:Hide()
            end
        end
    end
    return p
end
