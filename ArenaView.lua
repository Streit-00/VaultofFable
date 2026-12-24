local addonName, ns = ...
local W, A, E = ns.Widgets, ns.Arena, ns.Engine
local coral = {1, .57, .48}
local roles = A.Jobs
local colors = {
    Tank = {.49,.8,1}, Healer = W.mint, Caster = W.orchid,
    Melee = {1,.72,.44}, Hunter = {.76,.94,.46},
}
A.RoleHints = {
    All = "Click a hero to add or remove them.",
    Tank = "Hits for half Power. Blocks that plus twice Guard.",
    Healer = "Restores Power plus half Guard after surviving a hit.",
    Caster = "Deals 75% of Power, or 150% every third round.",
    Melee = "Deals full Power and blocks 20% of Guard.",
    Hunter = "Deals 20% more damage below 30% boss health.",
}

local function health(parent, x, width, color)
    local text = W.Text(parent, "", x, 146, width, 25, 16, W.cream, "LEFT")
    W.Fill(parent, x, 177, width, 9, .06, .08, .13, 1, "BORDER")
    local bar = W.Fill(parent, x, 177, width, 9, color[1], color[2], color[3], 1, "ARTWORK")
    return function(name, current, maximum)
        text:SetText(name .. "     " .. current .. " / " .. maximum)
        bar:SetWidth(math.max(1, width * current / math.max(1,maximum)))
        bar:SetShown(current > 0)
    end
end

-- The deck editor never creates new frames when switching pages.
local function teamEditor(p, toggle, close)
    local panel = W.Frame(p, 0, 0, 960, 666)
    local batch, filter = 1, "All"
    W.Fill(panel, 12, 79, 936, 529, .025,.04,.08,.54)
    local title = W.Text(panel, "", 34, 90, 179, 36, 16, W.gold, "LEFT")
    local filters, roster = {}, {}
    for i = 0, #roles do
        local job = roles[i] or "All"
        filters[job] = W.Button(panel, job, 213+i*70, 90, 66, 36, function()
            batch, filter = 1, job
            toggle()
        end,14)
    end
    local left = W.Button(panel,"<",642,90,35,36,function() batch=batch-1 toggle() end)
    local page = W.Text(panel,"",677,90,72,36,15,W.cream)
    local right = W.Button(panel,">",749,90,35,36,function() batch=batch+1 toggle() end)
    W.Button(panel,"Done",800,90,122,36,close)
    local hint = W.Text(panel,"",38,130,886,28,14,W.muted,"LEFT")
    for i = 1,10 do
        local x,y = 53+((i-1)%5)*177, 166+math.floor((i-1)/5)*217
        local line = W.Fill(panel,x,y+209,145,2,.48,.94,.84,1)
        local face = W.Card(panel, x,y,145,function(self) toggle(self.card.id) end)
        local caption = W.Text(panel,"",x-14,y+180,173,27,13,W.mint)
        roster[i] = {face=face, line=line, caption=caption}
    end
    function panel:Begin()
        batch, filter = 1, "All"
    end
    function panel:Refresh(db, mode, list, note)
        local owned, slot = {}, {}
        for _, hero in ipairs(ns.Cards) do
            if db.cards[hero.id] and (filter=="All" or filter==hero.job) then
                owned[#owned+1] = hero
            end
        end
        for i,id in ipairs(list) do slot[id]=i end
        local pages = math.max(1, math.ceil(#owned/#roster))
        batch = math.min(batch, pages)
        title:SetText((mode=="raid" and "Raid" or "Dungeon").." team   "..#list.." / "..A.Size(mode))
        page:SetText(batch.." / "..pages)
        left:Available(batch>1)
        right:Available(batch<pages)
        for job, b in pairs(filters) do
            b.label:SetTextColor(unpack(job==filter and W.mint or W.cream))
        end
        local need, have = A.Required(mode), A.Counts(db,mode)
        local counts = {}
        for _,job in ipairs(roles) do
            counts[#counts+1] = job.." "..have[job].."/"..need[job]
        end
        hint:SetText(table.concat(counts, "  •  ").."     "..(note or (#owned==0 and
            "No heroes collected for this role." or A.RoleHints[filter])))
        for i, r in ipairs(roster) do
            local hero = owned[(batch-1)*#roster+i]
            local index = hero and slot[hero.id]
            r.line:SetShown(index~=nil)
            r.caption:SetShown(hero~=nil)
            if hero then
                local power, guard, level = E.Attributes(db,hero)
                r.face:Display(hero, 1, false,false,false,false,"Lv "..level)
                r.caption:SetText((index and ("#"..index.."  ") or "")..hero.job.." • "..power.." P  "..guard.." G")
                r.caption:SetTextColor(unpack(index and W.mint or W.muted))
            else
                r.face:Hide()
            end
        end
    end
    return panel
end

-- All twenty heroes fight together. A compact raid formation keeps every
-- portrait, role and equipment count visible at the same time.
local function formation(parent, size, armory)
    local raid = size==20
    local panel = W.Frame(parent,0,0,960,666)
    local slots = {}
    local function inspect(self) armory(self.card.id) end
    for i=1,size do
        local x = 33 + (raid and ((i-1)%10)*66.5 or (i-1)*134)
        local y = raid and 210+math.floor((i-1)/10)*116 or 218
        local w,h = raid and 61 or 124, raid and 109 or 211
        local frame = W.Frame(panel,x,y,w,h)
        local outline = W.Fill(frame,0,0,w,h,.28,.4,.52,1)
        W.Fill(frame,1,1,w-2,h-2,.01,.025,.052,.94,"BORDER")
        local empty = W.Image(frame,"Back",raid and 9 or 15,raid and 6 or 9,raid and 43 or 94,raid and 60 or 137)
        empty:SetAlpha(.57)
        local face, image
        if raid then
            face = W.Frame(frame,1,1,w-2,h-2,"Button")
            image = W.Image(face,nil,1,1,w-4,w-4,"ARTWORK")
            W.Hover(face)
            face:SetScript("OnClick",inspect)
            face:SetScript("OnEnter",function(self)
                if self.card and GameTooltip then
                    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                    GameTooltip:SetText(self.card.name)
                    GameTooltip:AddLine(self.info,1,.95,.82)
                    GameTooltip:Show()
                end
            end)
            face:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
            face:SetScript("OnHide",function(self)
                if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            end)
        else
            face = W.Card(frame,0,0,w,inspect)
        end
        local caption = W.Text(frame,"",0,raid and 61 or 154,w,raid and 21 or 27,raid and 13 or 16,W.cream)
        local detail = W.Text(frame,"",0,raid and 82 or 180,w,24,raid and 12 or 13,W.muted)
        slots[i] = { face=face, empty=empty, outline=outline, image=image, caption=caption, detail=detail }
    end
    function panel:Refresh(db,list,fight)
        for i, slot in ipairs(slots) do
            local member = fight and fight.team[i]
            local hero = member and member.card or E.Card(list[i])
            local color = hero and colors[hero.job] or W.muted
            slot.empty:SetShown(not hero)
            slot.face:SetShown(hero~=nil)
            slot.outline:SetColorTexture(color[1],color[2],color[3],hero and .92 or .28)
            slot.caption:SetTextColor(unpack(color))
            if hero then
                local power, guard, level
                if member then power, guard, level = member.power,member.guard,member.level
                else power, guard, level = E.Attributes(db,hero) end
                local worn = member and 4 or E.GearCount(db,hero.id)
                if raid then
                    slot.face.card = hero
                    slot.face.info = hero.job.."    Lv "..level.."    "..power.." Power    "..guard.." Guard"
                    slot.image:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Art\\" .. hero.id)
                else
                    slot.face:Display(hero,1,false,false,false,false,"Lv "..level)
                end
                slot.face:SetEnabled(not fight)
                slot.caption:SetText(hero.job)
                local text = raid and ("Lv "..level) or (power.." Pwr    "..guard.." Grd")
                if not fight then text = (raid and "" or "Gear   ")..worn.." / 4" end
                slot.detail:SetText(text)
                slot.detail:SetTextColor(unpack(worn<4 and coral or W.cream))
            else
                slot.caption:SetText("Empty")
                slot.detail:SetText("")
            end
        end
    end
    return panel
end

function ns.BuildArena(p, navigate, armory)
    local mode, stage, fight, editing, note, speed, elapsed, entered
    local clock = CreateFrame("Frame")
    ns.ArenaTimer = clock
    local function stop()
        clock:SetScript("OnUpdate",nil)
        elapsed = 0
    end
    function p:Reset()
        stop()
        mode, stage, fight, editing, note, speed, entered = "dungeon",nil,nil,false,nil,1,{}
    end
    p:Reset()
    local function team(db)
        return mode=="raid" and db.raidTeam or db.team
    end
    local function cleared(db)
        return mode=="raid" and db.raidCleared or db.cleared
    end
    local function refresh(message)
        note = message
        ns.Book.Refresh()
    end
    local function switch(to)
        mode, stage = to,nil
        refresh()
    end
    local function reward(value, currency)
        return "+"..value..(currency=="coins" and " Coins" or " Dust")
    end
    local function victoryReward()
        local text = reward(fight.reward, fight.currency)
        if fight.mode=="raid" then
            text = text.."     •     "..(fight.currency=="coins" and
                "Daily raid reward" or "Daily Coins already claimed")
        end
        return text
    end

    -- The timer is active only during one player-started encounter. No
    -- background runs are queued. Changing collections cancels this timer.
    local function tick(_,delta)
        if not fight or fight.db~=ns.Current() then stop() return end
        elapsed = elapsed + delta*speed
        if elapsed < 1 then return end
        elapsed = math.min(.99,elapsed-1)
        local ok,err = A.Step(fight)
        if not ok then
            stop()
            fight = nil
            refresh(err)
            return
        end
        for key,total in pairs(fight.totals) do
            fight.totals[key] = total + fight.last[key]
        end
        if fight.status~="active" then
            stop()
            if fight.status=="won" then W.PullSound(4) end
            if not p:IsVisible() then
                local text = fight.status=="won" and ("Victory! "..victoryReward()) or "Defeat"
                ns.Message((ns.trial and "Test Arena   " or "Arena   ")..text)
            end
        end
        if p:IsVisible() or fight.status~="active" then ns.Book.Refresh() end
    end
    local function start()
        local result,err = A.Start(ns.Current(),stage,mode)
        if not result then refresh(err) return end
        fight,elapsed = result,0
        fight.totals = {damage=0, blocked=0, healed=0, taken=0}
        W.Sound("IG_ABILITY_PAGE_TURN")
        clock:SetScript("OnUpdate",tick)
        refresh()
    end
    local function leave(delta)
        stop()
        fight,stage = nil,stage+delta
        refresh()
    end

    local editor = teamEditor(p, function(id)
        if not id then refresh() return end
        local _,err = A.Toggle(ns.Current(),id,mode)
        refresh(err)
    end, function() editing=false refresh() end)

    local scene = W.Frame(p,0,0,960,666)
    W.Image(scene,"Arena",12,79,936,529,"BACKGROUND",-5)
    W.Fill(scene,12,79,936,57,.018,.035,.075,.85)
    W.Fill(scene,12,136,936,1,.77,.59,.29,.6)
    W.Fill(scene,12,137,936,62,.02,.04,.08,.65)
    W.Fill(scene,12,445,936,163,.012,.033,.071,.95)
    W.Fill(scene,12,444,936,1,.84,.68,.39,.75)
    local heading = W.Text(scene,"",268,86,424,42,21,W.gold)
    local teamHP = health(scene,39,351,W.mint)
    local enemyHP = health(scene,685,237,coral)
    local incoming = W.Text(scene,"",408,146,265,41,17,coral)
    local enemy = W.Card(scene,751,217,168)
    local squads = {dungeon=formation(scene,5,armory),raid=formation(scene,20,armory)}
    W.Text(scene,"VS",695,285,53,47,21,W.gold)

    local lobby = W.Frame(scene,0,0,960,666)
    local dungeon = W.Button(lobby,"Dungeon",36,90,106,35,function() switch("dungeon") end)
    local raid = W.Button(lobby,"Raid",149,90,91,35,function() switch("raid") end)
    local prev = W.Button(lobby,"<",733,90,39,35,function() stage=stage-1 refresh() end,17)
    local number = W.Text(lobby,"",775,90,104,35,16,W.cream)
    local nextStage = W.Button(lobby,">",882,90,39,35,function() stage=stage+1 refresh() end,17)
    local counts = {}
    for i,job in ipairs(roles) do
        counts[job] = W.Text(lobby,"",35+(i-1)*106,457,106,30,15,colors[job],"LEFT")
    end
    local pieces = W.Text(lobby,"",569,457,116,30,15,W.cream,"LEFT")
    local prize = W.Text(lobby,"",689,457,232,30,16,W.gold,"RIGHT")
    local help = W.Text(lobby,"",37,491,884,39,15,W.muted,"LEFT",true)
    local edit = W.Button(lobby,"Edit team",37,545,115,40,function()
        editing=true
        editor:Begin()
        refresh()
    end)
    local pick = W.Button(lobby,"Auto-pick",162,545,114,40,function()
        A.Auto(ns.Current(),mode)
        refresh()
    end)
    local equip = W.Button(lobby,"Equip team",286,545,125,40,function()
        local db = ns.Current()
        local n = E.EquipTeam(db,team(db))
        refresh(n==0 and "No spare pieces fit. Get gear packs or remove equipment from your other heroes." or nil)
    end)
    local remove = W.Button(lobby,"Unequip team",421,545,139,40,function()
        local db = ns.Current()
        E.UnequipTeam(db,team(db))
        refresh("Items returned to your inventory. Equip team fills empty slots using your best free items.")
    end)
    local boost = W.Button(lobby,"Test level 7",570,545,134,40,ns.Veteran,14)
    local shop = W.Button(lobby,"Get packs",570,545,134,40,function() navigate("packs") end)
    local launch = W.Button(lobby,"Start battle",714,545,208,40,start,17)
    launch.label:SetTextColor(unpack(W.mint))
    local sample = W.Button(lobby,"Try sample team",714,545,208,40,ns.Spar,16)

    -- If the lobby stays open over reset, update the displayed payout.
    -- Only run this check while the claimed raid reward is visible.
    local sinceCheck = 0
    local function checkReset(_, delta)
        sinceCheck = sinceCheck + delta
        if sinceCheck < 1 then return end
        sinceCheck = 0
        if A.RaidReady(ns.Current()) then ns.Book.Refresh() end
    end

    local function showLobby(db,unique,boss)
        local list = team(db)
        local raidMode = mode=="raid"
        local size, worn = A.Size(mode),0
        local need, have = A.Required(mode), A.Counts(db,mode)
        local available = {}
        for _, job in ipairs(roles) do available[job] = 0 end
        for _,card in ipairs(ns.Cards) do
            if db.cards[card.id] then available[card.job]=available[card.job]+1 end
        end
        local sufficient,full = true,true
        for _,job in ipairs(roles) do
            if available[job]<need[job] then sufficient=false end
            if have[job]~=need[job] then full=false end
            counts[job]:SetText(job.."   "..have[job].." / "..need[job])
        end
        for _,id in ipairs(list) do worn=worn+E.GearCount(db,id) end
        local ready = full and worn==4*size
        prev:Available(stage>1)
        nextStage:Available(stage<A.STAGES and stage<=cleared(db))
        number:SetText(stage.." / "..A.STAGES)
        dungeon.label:SetTextColor(unpack(raidMode and W.muted or W.mint))
        raid.label:SetTextColor(unpack(raidMode and W.mint or W.muted))
        pieces:SetText("Gear   "..worn.." / "..(4*size))
        pieces:SetTextColor(unpack(worn==4*size and W.mint or W.cream))
        local value, currency = A.Reward(db, stage, mode)
        local claimed = raidMode and currency=="dust"
        local caption = raidMode and (claimed and "Daily claimed" or "Daily win") or "Each win"
        prize:SetText(caption.."   "..reward(value, currency))
        lobby:SetScript("OnUpdate",claimed and checkReset or nil)
        edit:Available(unique>0)
        pick:Available(unique>0)
        equip:Available(#list>0 and worn<4*#list)
        remove:Available(worn>0)
        sample:SetShown(not sufficient)
        launch:SetShown(sufficient)
        launch:Available(ready)
        boost:SetShown(ns.trial~=nil)
        shop:SetShown(not ns.trial)
        local stats = A.Summary(db,mode)
        local message
        if not sufficient then
            message = "Collect the missing roles or try a temporary sample team."
        elseif not full then
            message = "Choose the missing roles in Edit team or fill the team with Auto-pick."
        elseif not ready then
            message = "Every hero needs a weapon, armor, trinket and relic. Equip team fills empty slots. Click a hero to change gear."
        else
            message = "Opening damage  "..stats.attack.."    •    Block  "..stats.block..
                "    •    Healing  "..stats.heal.."    •    Enrage on round "..A.ENRAGE..
                "\nMelee adds block. Casters surge every third round. Hunters deal 20% more damage below 30% boss health."
        end
        help:SetText(note or message)
        teamHP("Team health",stats.maxHP,stats.maxHP)
        enemyHP("Boss health",boss.maxHP,boss.maxHP)
        incoming:SetTextColor(unpack(coral))
        incoming:SetText("Boss opens for "..boss.hits[1])
    end

    local battle = W.Frame(scene,0,0,960,666)
    local round = W.Text(battle,"",36,88,228,39,17,W.mint,"LEFT")
    local enrage = W.Text(battle,"",690,88,232,39,16,W.gold,"RIGHT")
    local values = {}
    local fields = {
        {"Damage","damage",colors.Melee}, {"Blocked","blocked",colors.Tank},
        {"Healed","healed",colors.Healer}, {"Taken","taken",coral},
    }
    for i,field in ipairs(fields) do
        local x = 33+(i-1)*228
        W.Text(battle,field[1],x,453,133,33,16,field[3],"LEFT")
        values[field[2]] = W.Text(battle,"",x+123,453,78,33,19,W.cream,"RIGHT")
        if i<4 then W.Fill(battle,x+214,460,1,20,.75,.6,.35,.55) end
    end
    local progress = W.Text(battle,"",36,491,888,39,17,W.mint)
    local moving = W.Frame(battle,0,0,960,666)
    local speedButton = W.Button(moving,"",269,545,202,39,function()
        speed = speed==1 and 3 or 1
        refresh()
    end)
    W.Button(moving,"Retreat",489,545,202,39,function() leave(0) end)
    local ending = W.Frame(battle,0,0,960,666)
    W.Button(ending,"Back to team",161,545,201,39,function() leave(0) end)
    W.Button(ending,"Rematch",379,545,201,39,start)
    local advance = W.Button(ending,"Next stage",597,545,201,39,function() leave(1) end)
    local function showBattle()
        local ongoing = fight.status=="active"
        local isRaid = mode=="raid"
        local stats = ongoing and fight.last or fight.totals
        teamHP("Team health",fight.hp,fight.maxHP)
        enemyHP("Boss health",fight.enemyHP,fight.enemyMaxHP)
        incoming:SetText(ongoing and ("Incoming   "..fight.incoming.." damage") or "Battle totals")
        incoming:SetTextColor(unpack(ongoing and coral or W.gold))
        round:SetText((isRaid and "Raid" or "Dungeon").."    /    Round "..fight.turn)
        local angry = fight.turn>=A.ENRAGE
        enrage:SetText(angry and "Enraged" or ("Enrage on round "..A.ENRAGE))
        enrage:SetTextColor(unpack(angry and coral or W.gold))
        for key,text in pairs(values) do text:SetText(tostring(stats[key])) end
        moving:SetShown(ongoing)
        ending:SetShown(not ongoing)
        clock.interval = 1/speed
        if ongoing then
            speedButton.label:SetText("Speed   "..speed.."x")
            local cast = fight.casterReady and ("Caster surge +"..fight.casterBonus)
                or ("Caster surge on round "..(fight.turn + 3 - fight.turn % 3))
            local hunt = fight.hunterReady and ("Hunter bonus +"..fight.hunterBonus)
                or "Hunter bonus below 30%"
            progress:SetText("Next hit  "..fight.attack.."   •   "..cast.."   •   "..hunt..
                "   •   Melee block  "..fight.meleeBlock)
            progress:SetTextColor(unpack(W.mint))
        else
            local won = fight.status=="won"
            progress:SetText(won and ("Victory!     •     "..victoryReward()) or
                "Defeat    •    Upgrade your heroes and gear in the Forge, then try again.")
            progress:SetTextColor(unpack(won and W.gold or coral))
            advance:Available(won and stage<A.STAGES)
        end
    end

    function p:Update(db,unique)
        editor:SetShown(editing)
        scene:SetShown(not editing)
        if editing then editor:Refresh(db,mode,team(db),note) return end
        if not entered[mode] and #team(db)==0 and unique>0 then
            A.Auto(db,mode)
            entered[mode]=true
        end
        stage = stage or math.min(A.STAGES,cleared(db)+1)
        local boss = A.Stage(stage,mode)
        heading:SetText(ns.Chapters[stage])
        enemy:Display(boss.enemy,1,false,false,false,false,"BOSS")
        for name,group in pairs(squads) do group:SetShown(mode==name) end
        squads[mode]:Refresh(db,team(db),fight)
        lobby:SetShown(not fight)
        battle:SetShown(fight~=nil)
        if fight then showBattle() else showLobby(db,unique,boss) end
    end
    return p
end
