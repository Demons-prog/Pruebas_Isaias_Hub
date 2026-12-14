--==================================================
-- ISAÍAS HUB PRIV v2 (WINDUI) - Optimizado y corregido
-- UI: WindUI | Créditos: Isaías
-- PARTE 1/5  (pega las 5 partes en orden, una debajo de otra)
--==================================================

local env = (getgenv and getgenv()) or _G
if env.IsaiasHubDestroy then pcall(env.IsaiasHubDestroy) end -- evita cargas duplicadas

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local VU = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local StarterGui = game:GetService("StarterGui")
local player = Players.LocalPlayer

-- === JUEGO ===
local MUSCLE_LEGENDS_PLACE_ID = 3623096087

if game.PlaceId ~= MUSCLE_LEGENDS_PLACE_ID then
    return warn("[Hub] Solo funciona en Muscle Legends.")
end

-- === ESTADO ===
local State = {
    Alive = true,
    AutoRepFarm = false, RepMode = "normal",
    AutoSell = { Enabled = false, SelectedPets = {}, KeepOnePerType = false },
    AutoEvo = { Enabled = false, SelectedPets = {}, KeepOneBase = false },
    AutoFarmBoss = false,
    BossSelection = {
        Boss1 = true, Boss2 = true, Boss3 = true, Boss4 = true, Boss5 = true, RainbowBoss = true,
        ["Cookie Crusher"] = true, ["Frostfang Yeti"] = true, ["Peppermint Commander"] = true,
        ["Krampus Warlord"] = true, ["North Star Titan"] = true,
    },
    AutoFarmingNormal = false, AutoFarmingRebirth = false, FastRebirth = false,
    AutoKill = false, AutoWhitelistFriends = true,
    AutoKillWhitelist = {}, -- por UserId
    FastPunch = false, SpamPack = false, SpamPackType = "dano", ShowHealth = false,
    RebirthBoost = true, BoostTerms = {}, AntiLag = false,
    ShowOwnHP = true, ShowBossHP = false,
    KillTarget = nil, KillTargetEnabled = false,
    AutoSpinWheel = false, AntiAFK = true,
    Noclip = false, InfJump = false,
    AutoChristmasBoss = false, AutoChristmasSpots = false,
    AutoEquipWeight = false, ReequipWeightAfterRebirth = true,
    WalkSpeed = nil, JumpPower = nil, LowGraphics = false,
    -- extras
    BossBehind = false, BossHitbox = 12,
    PunchTurbo = false, PunchFreeze = false, TwistGuard = false, KillTurbo = false, XmasBossOnly = false,
    RepBatch = 60, RepDelay = 0.03,
    RebirthTargetEnabled = false, RebirthTargetValue = 0,
    FpsBoost = false, OledSaver = false, FogRemoved = false, PopupShield = false,
    Fly = false, FlySpeed = 80, WaterWalk = false, AntiRagdoll = false, AntiFling = false,
    BodySize = nil, Headless = false, HideLeg = false, HideName = false,
}

local Connections = {}
local function Track(c) table.insert(Connections, c); return c end

-- === CARGAR WINDUI ===
local WindUI
do
    local ok, lib = pcall(function()
        return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
    end)
    if ok and lib then WindUI = lib end
end
if not WindUI then
    return warn("[Hub] No se pudo cargar WindUI.")
end

local function Notify(titulo, texto)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = titulo, Text = texto, Duration = 4 })
    end)
end

-- === UTILIDADES (con caché) ===
local cache = { hrp = nil, hum = nil }

local function GetCharacter() return player.Character end

local function GetHRP()
    local c = player.Character
    if not c then return nil end
    local h = cache.hrp
    if h and h.Parent == c then return h end
    h = c:FindFirstChild("HumanoidRootPart")
    cache.hrp = h
    return h
end

local function GetHum()
    local c = player.Character
    if not c then return nil end
    local h = cache.hum
    if h and h.Parent == c then return h end
    h = c:FindFirstChildOfClass("Humanoid")
    cache.hum = h
    return h
end

-- Aplica velocidad/salto guardados (se reaplica al reaparecer)
local function ApplyMovement()
    local h = GetHum()
    if not h then return end
    if State.WalkSpeed then h.WalkSpeed = State.WalkSpeed end
    if State.JumpPower then h.UseJumpPower = true; h.JumpPower = State.JumpPower end
end

Track(player.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid", 5)
    task.wait(0.2)
    ApplyMovement()
end))

-- Sufijos de K hasta Dc (decillón)
local SUFFIX = {
    K = 1e3, M = 1e6, B = 1e9, T = 1e12,
    QA = 1e15, QI = 1e18, SX = 1e21, SP = 1e24,
    OC = 1e27, NO = 1e30, DC = 1e33,
}
local NUM_STEPS = {
    { 1e33, "Dc" }, { 1e30, "No" }, { 1e27, "Oc" }, { 1e24, "Sp" },
    { 1e21, "Sx" }, { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" },
    { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" },
}

local function ToNum(v)
    if type(v) == "number" then return v end
    if type(v) ~= "string" then return tonumber(v) or 0 end
    local clean = v:gsub(",", "")
    local n = tonumber(clean)
    if n then return n end
    local num, suf = clean:match("^([%d%.]+)%s*(%a+)$")
    local mult = suf and SUFFIX[suf:upper()]
    if num and mult then return (tonumber(num) or 0) * mult end
    return 0
end

-- 1500 -> "1.5K" | 2.3e12 -> "2.3T" | 4e33 -> "4Dc"
local function FormatNum(n)
    if type(n) ~= "number" or n ~= n then return "0" end
    if n == math.huge then return "inf" end
    local neg = n < 0
    if neg then n = -n end
    local sign = neg and "-" or ""
    if n < 1000 then return sign .. tostring(math.floor(n + 0.5)) end
    for i, base in ipairs(NUM_STEPS) do
        if n >= base[1] then
            local st = base
            local v = n / st[1]
            if v >= 999.5 and i > 1 then -- 999 999 -> "1M" y no "1000K"
                st = NUM_STEPS[i - 1]
                v = n / st[1]
            end
            local s = string.format(v >= 100 and "%.0f" or (v >= 10 and "%.1f" or "%.2f"), v)
            if s:find("%.") then
                s = s:gsub("0+$", "")
                s = s:gsub("%.$", "")
            end
            return sign .. s .. st[2]
        end
    end
    return sign .. tostring(math.floor(n))
end

local function GetStats() -- devuelve fuerza, rebirths
    local ls = player:FindFirstChild("leaderstats")
    if not ls then return 0, 0 end
    local s, r = ls:FindFirstChild("Strength"), ls:FindFirstChild("Rebirths")
    return s and ToNum(s.Value) or 0, r and ToNum(r.Value) or 0
end
local function GetRequiredStrength(reb) return math.floor(5000 + 2500 * reb) end

-- Remotes en caché
local RemoteCache = {}
local function FindRemote(key, folders, names)
    local r = RemoteCache[key]
    if r and r.Parent then return r end
    for _, fname in ipairs(folders) do
        local f = RS:FindFirstChild(fname)
        if f then
            for _, n in ipairs(names) do
                local o = f:FindFirstChild(n)
                if o and (o:IsA("RemoteEvent") or o:IsA("RemoteFunction")) then
                    RemoteCache[key] = o
                    return o
                end
            end
        end
    end
    return nil
end

local function GetMuscleEvent()
    local e = RemoteCache.muscle
    if e and e.Parent then return e end
    e = player:FindFirstChild("muscleEvent")
    RemoteCache.muscle = e
    return e
end

local function FirePunch()
    local ev = GetMuscleEvent()
    if ev then pcall(function() ev:FireServer("punch", "leftHand"); ev:FireServer("punch", "rightHand") end) end
end

local function FireRep(n)
    local ev = GetMuscleEvent()
    if not ev then return end
    pcall(function() for _ = 1, n or 1 do ev:FireServer("rep") end end)
end

local function CallRemote(remote, action, arg)
    return pcall(function()
        if remote:IsA("RemoteFunction") then remote:InvokeServer(action, arg)
        else remote:FireServer(action, arg) end
    end)
end

local function EquipWeightOnce()
    local bp = player:FindFirstChild("Backpack")
    local char = player.Character
    if not bp or not char then return end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and string.find(string.lower(t.Name), "weight", 1, true) then
            t.Parent = char
        end
    end
end

-- Convierte "a, b, c" en un set { ["a"]=true, ... } (minúsculas)
local function ParseNames(text)
    local set = {}
    for name in string.gmatch(text or "", "[^,]+") do
        local clean = string.lower((name:gsub("^%s+", ""):gsub("%s+$", "")))
        if clean ~= "" then set[clean] = true end
    end
    return set
end

-- === RENDIMIENTO (ping / FPS) ===
local Perf = { Ping = nil, Fps = 0, Lag = false }
local pingItem
local function ReadPing()
    if not pingItem then
        pcall(function() pingItem = Stats.Network.ServerStatsItem["Data Ping"] end)
    end
    if pingItem then
        local ok, v = pcall(pingItem.GetValue, pingItem)
        if ok and type(v) == "number" then return v end
    end
    return nil
end

local frames = 0
Track(RunService.Heartbeat:Connect(function() frames = frames + 1 end))


-- === AUTO REP ===
local REP_MODES = {
    normal = { batch = 55,  delay = 0.05 },
    fast   = { batch = 100, delay = 0.05 },
    ultra  = { batch = 100, delay = 0.01 },
}

local repThread = nil
local function StopAutoRep()
    State.AutoRepFarm = false
    Perf.Lag = false
    if repThread then
        pcall(task.cancel, repThread)
        repThread = nil
    end
end

local function StartAutoRep()
    if repThread then pcall(task.cancel, repThread); repThread = nil end
    State.AutoRepFarm = true
    repThread = task.spawn(function()
        local nextPing, lag = 0, false
        while State.Alive and State.AutoRepFarm do
            local now = os.clock()
            if now >= nextPing then
                nextPing = now + 0.5
                local p = ReadPing() or 0
                if p > 500 then lag = true elseif p <= 250 then lag = false end
                Perf.Lag = lag
            end
            if lag then
                task.wait(0.2)
            else
                local m = (State.RepMode == "custom") and { batch = State.RepBatch, delay = State.RepDelay }
                    or REP_MODES[State.RepMode] or REP_MODES.normal
                FireRep(m.batch)
                task.wait(m.delay)
            end
        end
    end)
end

-- === PETS ===
local function GetAllPets()
    local out = {}
    local f = player:FindFirstChild("petsFolder")
    if not f then return out end
    for _, s in ipairs(f:GetChildren()) do
        if not string.find(string.lower(s.Name), "aura", 1, true) then
            if s:IsA("Folder") then
                for _, p in ipairs(s:GetChildren()) do out[#out + 1] = p end
            else
                out[#out + 1] = s
            end
        end
    end
    return out
end

local function GetEquippedSet()
    local set = {}
    local eq = player:FindFirstChild("equippedPets")
    if not eq then return set end
    for _, h in ipairs(eq:GetChildren()) do
        set[h] = true
        for _, d in ipairs(h:GetDescendants()) do
            if d:IsA("ObjectValue") and d.Value then set[d.Value] = true end
        end
    end
    return set
end

local SELL_NAMES = { "sellPetEvent", "sellPetRemote", "sellPet", "sellPetsEvent", "sellPetFunction" }
local EVO_NAMES = { "evolvePetEvent", "evolvePetRemote", "evoPetEvent", "evoPetRemote", "petEvolutionEvent" }
local EQUIP_NAMES = { "equipPetEvent", "equipPetRemote", "equipPet", "EquipPet", "equipPetsEvent", "EquipPetEvent" }

local function GetSellRemote() return FindRemote("sell", { "rEvents" }, SELL_NAMES) end
local function GetEvoRemote() return FindRemote("evo", { "rEvents" }, EVO_NAMES) end
local function GetEquipRemote() return FindRemote("equip", { "rEvents", "Remotes" }, EQUIP_NAMES) end

local function StartAutoSell()
    if State.AutoSell.Enabled then return end
    State.AutoSell.Enabled = true
    task.spawn(function()
        local remote = GetSellRemote()
        if not remote then
            State.AutoSell.Enabled = false
            return Notify("Auto Sell", "Remote de venta no encontrado.")
        end
        while State.Alive and State.AutoSell.Enabled do
            local selected = State.AutoSell.SelectedPets
            if next(selected) then
                local equipped = GetEquippedSet()
                local groups = {}
                for _, p in ipairs(GetAllPets()) do
                    if selected[string.lower(p.Name)] and not equipped[p] then
                        local g = groups[p.Name]
                        if not g then g = {}; groups[p.Name] = g end
                        g[#g + 1] = p
                    end
                end
                for _, list in pairs(groups) do
                    local limit = State.AutoSell.KeepOnePerType and (#list - 1) or #list
                    for i = 1, math.max(0, limit) do
                        if not State.AutoSell.Enabled then break end
                        if list[i] and list[i].Parent then CallRemote(remote, "sellPet", list[i]) end
                        task.wait(0.03)
                    end
                end
            end
            task.wait(0.5)
        end
    end)
end

local function StartAutoEvo()
    if State.AutoEvo.Enabled then return end
    State.AutoEvo.Enabled = true
    task.spawn(function()
        local remote = GetEvoRemote()
        if not remote then
            State.AutoEvo.Enabled = false
            return Notify("Auto Evo", "Remote de evolución no encontrado.")
        end
        while State.Alive and State.AutoEvo.Enabled do
            local selected = State.AutoEvo.SelectedPets
            if next(selected) then
                local groups = {}
                for _, p in ipairs(GetAllPets()) do
                    if selected[string.lower(p.Name)] then
                        local g = groups[p.Name]
                        if not g then g = {}; groups[p.Name] = g end
                        g[#g + 1] = p
                    end
                end
                for _, list in pairs(groups) do
                    local keep = State.AutoEvo.KeepOneBase and 1 or 0
                    for i = 1, #list - keep do
                        if not State.AutoEvo.Enabled then break end
                        if list[i] and list[i].Parent then CallRemote(remote, "evolvePet", list[i]) end
                        task.wait(0.08)
                    end
                end
            end
            task.wait(0.6)
        end
    end)
end

-- Equipa hasta "count" mascotas por nombre
local function EquipPetsByName(names, count)
    local folder = player:FindFirstChild("petsFolder")
    local eq = GetEquipRemote()
    if not folder or not eq then return end
    local equipped = GetEquippedSet()
    local n = 0
    local function try(pet)
        if not equipped[pet] then CallRemote(eq, "equipPet", pet) end
        n = n + 1
        return n >= count
    end
    for _, want in ipairs(names) do
        for _, sub in ipairs(folder:GetChildren()) do
            if sub:IsA("Folder") then
                for _, pet in ipairs(sub:GetChildren()) do
                    if pet.Name == want and try(pet) then return end
                end
            elseif sub.Name == want and try(sub) then
                return
            end
        end
    end
end


-- === CHAOS PACK ===
local CHAOS_HEALTH = { "Mighty Monster" }
local CHAOS_DAMAGE = { "Wild Wizard" }

local function EquipChaosPack(tipo)
    if tipo == "vida" then EquipPetsByName(CHAOS_HEALTH, 12)
    elseif tipo == "dano" then EquipPetsByName(CHAOS_DAMAGE, 12) end
end

-- >>> FIN PARTE 1 (sigue la Parte 2) <<<
-- >>> PARTE 2/5 <<<

-- === PET/AURA 2x RENACIMIENTOS ===
local boostWarned = false

local function EquipOwned(matchFn, count)
    local folder = player:FindFirstChild("petsFolder")
    local eq = GetEquipRemote()
    if not folder or not eq then return 0 end
    local equipped = GetEquippedSet()
    local n, targets = 0, {}
    local function visit(item)
        if n < count and matchFn(string.lower(item.Name), item) then
            if not equipped[item] then CallRemote(eq, "equipPet", item) end
            n = n + 1
            targets[#targets + 1] = item
        end
    end
    for _, sub in ipairs(folder:GetChildren()) do
        visit(sub)
        if sub:IsA("Folder") then
            for _, it in ipairs(sub:GetChildren()) do visit(it) end
        end
    end
    return n, targets
end

local function AnyEquipped(list)
    local set = GetEquippedSet()
    for _, p in ipairs(list) do
        if set[p] then return true end
    end
    return false
end

local function IsRebirthItem(name, item)
    if string.find(name, "rebirth", 1, true) or string.find(name, "renac", 1, true) then return true end
    local pf = item and item:FindFirstChild("perksFolder")
    if pf then
        for _, c in ipairs(pf:GetChildren()) do
            if string.find(string.lower(c.Name), "rebirth", 1, true) then return true end
        end
    end
    return false
end

local auraWarned = false
local function EquipRebirthAura()
    local folder = player:FindFirstChild("powerUpsFolder")
    local ev = player:FindFirstChild("equipPowerUpEvent")
    if not folder or not ev then return false end
    local current = player:FindFirstChild("equippedPowerUp")
    local function try(aura)
        if not IsRebirthItem(string.lower(aura.Name), aura) then return false end
        if current and current.Value == aura then return true end
        pcall(function() ev:FireServer("equipPowerUp", aura) end)
        task.wait(0.3)
        if current and current.Value ~= aura and not auraWarned then
            auraWarned = true
            Notify("Rebirth", "Encontré un aura de renacimientos pero el juego no la equipó (formato del remote sin confirmar).")
        end
        return true
    end
    for _, child in ipairs(folder:GetChildren()) do
        if child:IsA("Folder") then
            for _, aura in ipairs(child:GetChildren()) do
                if try(aura) then return true end
            end
        elseif try(child) then
            return true
        end
    end
    return false
end

local function EquipRebirthBoost()
    local found = 0
    for _ = 1, 3 do
        local n, targets = EquipOwned(IsRebirthItem, 12)
        found = n
        if n == 0 or AnyEquipped(targets) then break end
        task.wait(0.25)
        if AnyEquipped(targets) then break end
    end
    local auraOk = false
    pcall(function() auraOk = EquipRebirthAura() end)
    if found == 0 and not auraOk and not boostWarned then
        boostWarned = true
        Notify("Rebirth", "No se encontró ningún pet/aura de renacimientos en tu inventario.")
    end
    return found
end


-- === FAST PUNCH / SPAM PACK ===
local fastPunchRunning = false
local function StartFastPunch()
    if fastPunchRunning then return end
    fastPunchRunning = true
    task.spawn(function()
        while State.Alive and State.FastPunch do
            if (Perf.Ping or 0) <= 500 then
                local ev = GetMuscleEvent()
                if ev then
                    pcall(function()
                        for _ = 1, (State.PunchTurbo and 14 or 6) do
                            ev:FireServer("punch", "leftHand")
                            ev:FireServer("punch", "rightHand")
                        end
                    end)
                end
                local char, hum = player.Character, GetHum()
                if char and hum and hum.Health > 0 then
                    local punch = char:FindFirstChild("Punch")
                    if not punch then
                        local bp = player:FindFirstChild("Backpack")
                        punch = bp and bp:FindFirstChild("Punch")
                        if punch then pcall(function() hum:EquipTool(punch) end) end
                    end
                    if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
                end
            end
            task.wait(State.PunchTurbo and 0.01 or 0.03)
        end
        fastPunchRunning = false
    end)
end

local spamPackRunning = false
local function StartSpamPack()
    if spamPackRunning then return end
    spamPackRunning = true
    task.spawn(function()
        while State.Alive and State.SpamPack do
            pcall(EquipChaosPack, State.SpamPackType or "dano")
            task.wait(2)
        end
        spamPackRunning = false
    end)
end

-- === POSICIONES / TAGS ===
local function PosOf(inst)
    if not inst then return nil end
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Attachment") then return inst.WorldPosition end
    if inst:IsA("Model") then
        local ok, cf = pcall(function() return inst:GetPivot() end)
        if ok and cf then return cf.Position end
        local pp = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
        return pp and pp.Position or nil
    end
    return nil
end

local XMAS_BOSSES = {
    ["Cookie Crusher"] = true, ["Frostfang Yeti"] = true, ["Peppermint Commander"] = true,
    ["Krampus Warlord"] = true, ["North Star Titan"] = true,
}

local function GetBossList()
    local list, seen = {}, {}
    local function add(c)
        if not seen[c] and State.BossSelection[c.Name] and (not State.XmasBossOnly or XMAS_BOSSES[c.Name]) then
            seen[c] = true
            table.insert(list, c)
        end
    end
    local ev = Workspace:FindFirstChild("Events")
    local arena = ev and ev:FindFirstChild("BossArena")
    if arena then
        for _, c in ipairs(arena:GetChildren()) do
            if c:IsA("Model") then add(c) end
        end
    end
    for _, c in ipairs(CollectionService:GetTagged("BossEventBoss")) do add(c) end
    return list
end

local function GetBossHealth(boss)
    local s = boss:FindFirstChild("stats")
    local hp = s and s:FindFirstChild("Health")
    if hp and hp:IsA("ValueBase") and type(hp.Value) == "number" then return hp.Value end
    local hum = boss:FindFirstChildOfClass("Humanoid")
    if hum then return hum.Health end
end

local function MakeHitbox(boss)
    if not boss then return nil end
    local size = State.BossHitbox or 12
    local e = boss:FindFirstChild("Hitbox")
    if e and e:IsA("BasePart") then
        e.Size = Vector3.new(size, size, size)
        return e
    end
    local base = boss:FindFirstChild("BossDamageHitbox", true) or boss:FindFirstChild("HumanoidRootPart", true) or boss.PrimaryPart or boss:FindFirstChildWhichIsA("BasePart")
    if not base then return nil end
    local hb = Instance.new("Part")
    hb.Name = "Hitbox"; hb.Size = Vector3.new(size, size, size); hb.Transparency = 1; hb.CanCollide = false; hb.CanTouch = true
    hb.Massless = true; hb.Anchored = false; hb.CFrame = base.CFrame
    local w = Instance.new("WeldConstraint"); w.Part0 = base; w.Part1 = hb; w.Parent = hb
    hb.Parent = boss
    return hb
end

-- === ATAQUE / BOSSES ===
local function AttackTarget(target, hitbox)
    local char = GetCharacter()
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return end
    local bp = player:FindFirstChild("Backpack")
    local punch = char:FindFirstChild("Punch") or (bp and bp:FindFirstChild("Punch"))
    if punch and punch.Parent == bp then hum:EquipTool(punch) end
    local head = target:FindFirstChild("Head", true)
    local pos = head and head.Position or (hitbox.Position + Vector3.new(0, hitbox.Size.Y * 0.35, 0))
    local dest = pos + Vector3.new(0, 8, 0)
    if State.BossBehind then -- aparece detrás de la espalda del boss
        local root = target:FindFirstChild("HumanoidRootPart", true) or hitbox
        dest = pos - root.CFrame.LookVector * 6 + Vector3.new(0, 2, 0)
    end
    hrp.CFrame = CFrame.lookAt(dest, pos)
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    local lh, rh = char:FindFirstChild("LeftHand"), char:FindFirstChild("RightHand")
    if lh and rh then
        pcall(function()
            firetouchinterest(hitbox, rh, 0); firetouchinterest(hitbox, rh, 1)
            firetouchinterest(hitbox, lh, 0); firetouchinterest(hitbox, lh, 1)
        end)
    end
    if State.PunchTurbo then
        for _ = 1, 8 do FirePunch() end -- boss burst
    else
        FirePunch()
    end
    if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
end

local ChestSeen = setmetatable({}, { __mode = "k" })

local function FindChest()
    for _, c in ipairs(CollectionService:GetTagged("BossEventChest")) do
        if c:IsDescendantOf(Workspace) and not ChestSeen[c] then
            local p = c:FindFirstChild("bossChestPrompt", true)
            local part = p and p.Parent or c:FindFirstChildWhichIsA("BasePart", true)
            if part and part:IsA("BasePart") then return c, p, part end
        end
    end
end

local function ClaimChest(boss, prompt, part)
    ChestSeen[boss] = true
    task.wait(0.3)
    local hrp = GetHRP()
    if hrp and part.Parent then
        pcall(function()
            hrp.CFrame = CFrame.lookAt(part.Position + Vector3.new(0,3,4), part.Position)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end)
    end
    task.wait(0.2)
    for _ = 1, 6 do
        if not State.AutoFarmBoss or not boss.Parent then break end
        local ok = false
        if prompt and prompt.Parent and type(fireproximityprompt) == "function" then ok = pcall(fireproximityprompt, prompt) end
        if not ok then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.1)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        end
        task.wait(0.5)
    end
end

local function StartBossFarm()
    if State.AutoFarmBoss then return end
    State.AutoFarmBoss = true
    task.spawn(function()
        while State.Alive and State.AutoFarmBoss do
            pcall(function()
                local chest, prompt, part = FindChest()
                if chest and part then ClaimChest(chest, prompt, part); return end
                local hrp = GetHRP()
                local best, bestD = nil, math.huge
                for _, b in ipairs(GetBossList()) do
                    local hp = GetBossHealth(b)
                    if hp == nil or hp > 0 then
                        local base = b:FindFirstChild("BossDamageHitbox", true) or b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart", true)
                        local d = (hrp and base) and (hrp.Position - base.Position).Magnitude or 0
                        if d < bestD then best = b; bestD = d end
                    end
                end
                if not best then return end
                local hb = best:FindFirstChild("BossDamageHitbox", true)
                if not (hb and hb:IsA("BasePart")) then hb = MakeHitbox(best) end
                if hb then AttackTarget(best, hb) end
            end)
            task.wait(0.02)
        end
    end)
end

-- === REBIRTH ===
local REBIRTH_PACK_PETS = {"Swift Samurai","Omega Overlord","Mythic Boss Pet","Legendary Boss Pet","Rainbow Boss Pet","Zeus Spark","Epic Boss Pet"}

local function DoRebirthLoop(flagKey, usePacks, fast)
    task.spawn(function()
        while State.Alive and State[flagKey] do
            local _, curReb = GetStats()
            if State.RebirthTargetEnabled and State.RebirthTargetValue > 0 and curReb >= State.RebirthTargetValue then
                State[flagKey] = false
                Notify("Rebirth", "Meta alcanzada: " .. FormatNum(curReb))
                break
            end
            if usePacks then pcall(function() EquipPetsByName(REBIRTH_PACK_PETS, 12) end) end
            if State.RebirthBoost then pcall(EquipRebirthBoost) end
            task.wait(fast and 0.1 or 0.5)
            local need = GetRequiredStrength(select(2, GetStats()))
            while GetStats() < need and State[flagKey] do
                FireRep(fast and 100 or 31)
                task.wait(fast and 0.01 or 0.05)
            end
            if not State[flagKey] then break end
            local _, before = GetStats()
            local rEvents = RS:FindFirstChild("rEvents")
            local rr = rEvents and rEvents:FindFirstChild("rebirthRemote")
            if not rr then break end
            local attempts = 0
            repeat
                pcall(function() rr:InvokeServer("rebirthRequest") end)
                task.wait(fast and 0.1 or 0.3)
                attempts = attempts + 1
            until select(2, GetStats()) > before or not State[flagKey] or attempts > 20
            if State.ReequipWeightAfterRebirth then
                task.wait(0.5)
                pcall(EquipWeightOnce)
            end
            task.wait(fast and 0.3 or 1)
        end
    end)
end

-- === CONTADOR DE RENAS ===
local RebirthCounter = { Start = nil, Last = nil, Reb = nil, First = nil }
local function UpdateRebirthCounter()
    local _, reb = GetStats()
    if RebirthCounter.Reb == nil then
        RebirthCounter.Reb = reb
        RebirthCounter.First = reb
        RebirthCounter.Start = tick()
        RebirthCounter.Last = tick()
    elseif reb > RebirthCounter.Reb then
        RebirthCounter.Reb = reb
        RebirthCounter.Last = tick()
    end
end


-- === JUGADORES / KILL ===
local function IsWhitelisted(plr)
    if State.AutoWhitelistFriends and player:IsFriendsWith(plr.UserId) then return true end
    return State.AutoKillWhitelist[plr.UserId] == true
end

-- Golpe de kill: 1 golpe normal o ráfaga de 16 con "Fast Punch Kill (turbo)"
local function KillPunch()
    if not State.KillTurbo then return FirePunch() end
    local ev = GetMuscleEvent()
    if not ev then return FirePunch() end
    pcall(function()
        for _ = 1, 16 do
            ev:FireServer("punch", "leftHand")
            ev:FireServer("punch", "rightHand")
        end
    end)
end

local killThread = nil
local function StartAutoKill()
    if killThread then return end
    killThread = task.spawn(function()
        while State.Alive and (State.AutoKill or State.KillTargetEnabled) do
            pcall(function()
                local char = GetCharacter()
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hrp then return end

                if State.KillTargetEnabled and State.KillTarget then
                    local targetPlr = Players:FindFirstChild(State.KillTarget)
                    if targetPlr and targetPlr.Character and targetPlr ~= player then
                        local thrp = targetPlr.Character:FindFirstChild("HumanoidRootPart")
                        local hum = targetPlr.Character:FindFirstChildOfClass("Humanoid")
                        if thrp and hum and hum.Health > 0 then
                            hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 2)
                            task.wait(State.KillTurbo and 0.02 or 0.05)
                            if hum.Health > 0 then
                                KillPunch()
                                local punch = char:FindFirstChild("Punch") or (player:FindFirstChild("Backpack") and player.Backpack:FindFirstChild("Punch"))
                                if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
                            end
                            return
                        end
                    end
                end

                if State.AutoKill then
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= player and not IsWhitelisted(plr) and plr.Character then
                            local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                            if thrp and hum and hum.Health > 0 then
                                hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 2)
                                task.wait(State.KillTurbo and 0.02 or 0.05)
                                if hum.Health > 0 then
                                    KillPunch()
                                    local punch = char:FindFirstChild("Punch") or (player:FindFirstChild("Backpack") and player.Backpack:FindFirstChild("Punch"))
                                    if punch and punch.Parent == char then pcall(function() punch:Activate() end) end
                                end
                                break
                            end
                        end
                    end
                end
            end)
            task.wait(State.KillTurbo and 0.03 or 0.1)
        end
        killThread = nil
    end)
end

-- >>> FIN PARTE 2 (sigue la Parte 3) <<<
-- >>> PARTE 3/5 <<<

-- === EVENTO DE NAVIDAD ===
-- Auto Christmas Boss: usa el farm de bosses solo con los 5 bosses del evento (y reclama el cofre).
-- Auto Christmas Spots: recorre los objetos navideños del mapa y los recoge
-- (ProximityPrompt / ClickDetector / toque). El escáner lista lo que hay para ajustar nombres.
local XM = {
    cache = {}, last = -100, paragraph = nil,
    visited = setmetatable({}, { __mode = "k" }),
    keywords = { "christmas", "xmas", "navidad", "santa", "gift", "present", "regalo", "ornament", "candy cane" },
}

function XM.IsMine(obj)
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character and obj:IsDescendantOf(p.Character) then return true end
    end
    return false
end

function XM.Find(force)
    local now = os.clock()
    if force or now - XM.last >= 10 then
        XM.last = now
        XM.cache = {}
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Model") or obj:IsA("BasePart") then
                local n = string.lower(obj.Name)
                for _, k in ipairs(XM.keywords) do
                    if string.find(n, k, 1, true) then
                        if not XM.IsMine(obj) then XM.cache[#XM.cache + 1] = obj end
                        break
                    end
                end
            end
        end
    end
    return XM.cache
end

-- Interactúa con el objeto: prompts, click detectors y toques. Devuelve true si hizo algo.
function XM.Interact(obj)
    local used = false
    local list = obj:GetDescendants()
    list[#list + 1] = obj
    local hrp = GetHRP()
    for _, d in ipairs(list) do
        if d:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then
            if pcall(fireproximityprompt, d) then used = true end
        elseif d:IsA("ClickDetector") and type(fireclickdetector) == "function" then
            if pcall(fireclickdetector, d) then used = true end
        elseif d:IsA("TouchTransmitter") and hrp and d.Parent and type(firetouchinterest) == "function" then
            pcall(function()
                firetouchinterest(hrp, d.Parent, 0)
                firetouchinterest(hrp, d.Parent, 1)
            end)
            used = true
        end
    end
    return used
end

-- Objeto navideño más cercano que no se haya visitado hace poco
function XM.Nearest(skipVisited)
    local hrp = GetHRP()
    if not hrp then return nil end
    local now = os.clock()
    local best, bestD, bestPos = nil, math.huge, nil
    for _, obj in ipairs(XM.Find(false)) do
        if obj.Parent and (not skipVisited or (XM.visited[obj] or 0) <= now) then
            local pos = PosOf(obj)
            if pos then
                local d = (hrp.Position - pos).Magnitude
                if d < bestD then best, bestD, bestPos = obj, d, pos end
            end
        end
    end
    return best, bestPos
end

function XM.SpotsStep()
    local hrp = GetHRP()
    if not hrp then return end
    local obj, pos = XM.Nearest(true)
    if not obj then return end
    XM.visited[obj] = os.clock() + 15 -- no repetir el mismo objeto durante 15 s
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
    hrp.AssemblyLinearVelocity = Vector3.zero
    task.wait(0.15)
    XM.Interact(obj)
end

function XM.TeleportNearest()
    local hrp = GetHRP()
    if not hrp then return end
    local obj, pos = XM.Nearest(false)
    if obj then
        hrp.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0))
        hrp.AssemblyLinearVelocity = Vector3.zero
        Notify("Navidad", "Teletransportado a: " .. obj.Name)
    else
        Notify("Navidad", "No encontré objetos navideños.")
    end
end

-- Lista lo que hay en el mapa: nombres, cantidades y cómo se interactúa con cada uno
function XM.Scan()
    local objs = XM.Find(true)
    local groups, order = {}, {}
    for _, o in ipairs(objs) do
        local g = groups[o.Name]
        if not g then
            g = { n = 0, act = {} }
            groups[o.Name] = g
            order[#order + 1] = o.Name
        end
        g.n = g.n + 1
        for _, d in ipairs(o:GetDescendants()) do
            if d:IsA("ProximityPrompt") then g.act.Prompt = true
            elseif d:IsA("ClickDetector") then g.act.Click = true
            elseif d:IsA("TouchTransmitter") then g.act.Touch = true end
        end
    end
    table.sort(order, function(a, b) return groups[a].n > groups[b].n end)
    local lines = { string.format("Objetos navideños: %d (%d nombres distintos)", #objs, #order) }
    for i = 1, math.min(#order, 12) do
        local g = groups[order[i]]
        local acts = {}
        for k in pairs(g.act) do acts[#acts + 1] = k end
        table.sort(acts)
        lines[#lines + 1] = string.format("%s x%d%s", order[i], g.n, #acts > 0 and (" [" .. table.concat(acts, ",") .. "]") or "")
    end
    local names = {}
    for _, b in ipairs(CollectionService:GetTagged("BossEventBoss")) do names[#names + 1] = b.Name end
    lines[#lines + 1] = "Bosses del evento activos: " .. (#names > 0 and table.concat(names, ", ") or "ninguno")
    lines[#lines + 1] = "Cofres del evento: " .. #CollectionService:GetTagged("BossEventChest")
    local text = table.concat(lines, "\n")
    if XM.paragraph then pcall(function() XM.paragraph:SetDesc(text) end) end
    Notify("Navidad", string.format("%d objetos, %d bosses activos.", #objs, #names))
    return text
end

local christmasThread = nil
local function StartChristmas()
    if christmasThread then return end
    christmasThread = task.spawn(function()
        while State.Alive and State.AutoChristmasSpots do
            pcall(XM.SpotsStep)
            task.wait(0.4)
        end
        christmasThread = nil
    end)
end

-- === BARRAS DE VIDA (CORREGIDAS: K ... Dc) ===
-- Error original: string.format("%d") revienta con vidas enormes.
-- Ahora usa FormatNum, se actualiza 10 veces/seg y se recrea al reaparecer.
local healthGui = Instance.new("ScreenGui")
healthGui.Name = "IsaiasHealthBars"
healthGui.ResetOnSpawn = false
healthGui.Parent = player:WaitForChild("PlayerGui")

local HP = { bars = {}, boss = {}, acc = 0 }

local function HPDestroy(tbl, key)
    local d = tbl[key]
    if d and d.gui then pcall(function() d.gui:Destroy() end) end
    tbl[key] = nil
end

local function HPClear(tbl)
    for k in pairs(tbl) do HPDestroy(tbl, k) end
end

local function HPMake(adornee, width, offsetY)
    local gui = Instance.new("BillboardGui")
    gui.Name = "HPBar"
    gui.Adornee = adornee
    gui.AlwaysOnTop = true
    gui.Size = UDim2.fromOffset(width or 150, 18)
    gui.StudsOffset = Vector3.new(0, offsetY or 2.6, 0)
    gui.MaxDistance = 500
    gui.Parent = healthGui

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    bg.BorderSizePixel = 0
    bg.Parent = gui

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
    fill.BorderSizePixel = 0
    fill.Parent = bg

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0.4
    label.TextSize = 11
    label.Font = Enum.Font.GothamBold
    label.Text = ""
    label.Parent = bg

    return { gui = gui, fill = fill, label = label, max = 0 }
end

-- Lee vida actual y máxima: primero stats.Health (como los bosses), si no, Humanoid
local function ReadHP(model)
    local stats = model:FindFirstChild("stats")
    local hv = stats and stats:FindFirstChild("Health")
    if hv and hv:IsA("ValueBase") and type(hv.Value) == "number" then
        local mv = stats:FindFirstChild("MaxHealth")
        return hv.Value, (mv and type(mv.Value) == "number") and mv.Value or nil
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then return hum.Health, hum.MaxHealth end
end

local function HPSet(d, name, cur, max)
    cur = cur or 0
    if max and (max ~= max or max == math.huge) then max = nil end
    d.max = max or math.max(d.max or 0, cur)
    local ratio = d.max > 0 and math.clamp(cur / d.max, 0, 1) or 0
    d.fill.Size = UDim2.fromScale(ratio, 1)
    d.fill.BackgroundColor3 = Color3.fromRGB(255 * (1 - ratio), 200 * ratio, 0)
    d.label.Text = string.format("%s  %s / %s", name, FormatNum(cur), FormatNum(d.max))
    d.gui.Enabled = cur > 0
end

local function HPSync()
    -- Jugadores
    local live = {}
    if State.ShowHealth then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player or State.ShowOwnHP then
                local char = plr.Character
                local head = char and char:FindFirstChild("Head")
                if head then
                    live[plr] = true
                    local d = HP.bars[plr]
                    if not d or not d.gui.Parent or d.gui.Adornee ~= head then
                        HPDestroy(HP.bars, plr)
                        d = HPMake(head, 150, 2.6)
                        HP.bars[plr] = d
                    end
                    local cur, max = ReadHP(char)
                    HPSet(d, plr.Name, cur, max)
                end
            end
        end
    end
    for plr in pairs(HP.bars) do
        if not live[plr] then HPDestroy(HP.bars, plr) end
    end

    -- Bosses
    local liveB = {}
    if State.ShowBossHP then
        for _, b in ipairs(GetBossList()) do
            local base = b:FindFirstChild("BossDamageHitbox", true) or b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart", true)
            if base then
                liveB[b] = true
                local d = HP.boss[b]
                if not d or not d.gui.Parent or d.gui.Adornee ~= base then
                    HPDestroy(HP.boss, b)
                    d = HPMake(base, 210, 8)
                    HP.boss[b] = d
                end
                local cur, max = ReadHP(b)
                HPSet(d, b.Name, cur, max)
            end
        end
    end
    for b in pairs(HP.boss) do
        if not liveB[b] then HPDestroy(HP.boss, b) end
    end
end

Track(RunService.Heartbeat:Connect(function(dt)
    HP.acc = HP.acc + dt
    if HP.acc < 0.1 then return end
    HP.acc = 0
    if State.ShowHealth or State.ShowBossHP or next(HP.bars) or next(HP.boss) then
        pcall(HPSync)
    end
end))

-- === FUNCIONES EXTRA (antes faltaban) ===
local function FindPlayerByName(text)
    text = string.lower(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if string.lower(p.Name) == text or string.lower(p.DisplayName) == text then return p end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if string.find(string.lower(p.Name), text, 1, true) or string.find(string.lower(p.DisplayName), text, 1, true) then
            return p
        end
    end
end

local function WhitelistPlayer(text, add)
    local plr = FindPlayerByName(text)
    if not plr or plr == player then return Notify("Whitelist", "Jugador no encontrado.") end
    State.AutoKillWhitelist[plr.UserId] = add and true or nil
    Notify("Whitelist", plr.Name .. (add and " agregado." or " quitado."))
end

local function StopBossFarm() State.AutoFarmBoss = false end

local function RebirthReport()
    local _, reb = GetStats()
    local C = RebirthCounter
    if not C.Start then return Notify("Renas", "Aún sin datos.") end
    local gained = reb - (C.First or reb)
    local hours = math.max((tick() - C.Start) / 3600, 1 / 3600)
    Notify("Renas", string.format("Total: %s | Ganadas: %s | %s/hora | Ping: %s ms | FPS: %d",
        FormatNum(reb), FormatNum(gained), FormatNum(gained / hours), tostring(math.floor(Perf.Ping or 0)), Perf.Fps))
end

-- === CALCULADORA (fuerza / durabilidad / renacimientos) ===
-- Mide lo ganado desde que cargó el script (o desde "Reiniciar medición") y lo
-- proyecta por hora, día, semana y mes (mes = 30 días). Solo cuenta aumentos:
-- al renacer, fuerza y durabilidad bajan y esa caída no se resta.
local CALC = { t0 = nil, last = {}, gain = { str = 0, dur = 0, reb = 0 }, paragraph = nil, lastUi = 0 }
local CALC_PERIODS = { { "Hora", 3600 }, { "Día", 86400 }, { "Semana", 604800 }, { "Mes", 2592000 } }

-- Busca un valor numérico por nombre en leaderstats y en el jugador
local function FindStatValue(name)
    local holders = { player:FindFirstChild("leaderstats"), player }
    for _, holder in ipairs(holders) do
        local v = holder and holder:FindFirstChild(name)
        if v and v:IsA("ValueBase") then return ToNum(v.Value) end
    end
    local low = string.lower(name)
    for _, holder in ipairs(holders) do
        if holder then
            for _, c in ipairs(holder:GetChildren()) do
                if c:IsA("ValueBase") and string.find(string.lower(c.Name), low, 1, true) then
                    return ToNum(c.Value)
                end
            end
        end
    end
    return nil
end

local function CalcFmt(v)
    if v >= 1000 then return FormatNum(v) end
    local s = string.format("%.1f", v)
    if s:sub(-2) == ".0" then s = s:sub(1, -3) end
    return s
end

local function CalcTime(sec)
    sec = math.floor(sec)
    return string.format("%dh %02dm %02ds", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

local function CalcUpdate()
    local s, d, r = FindStatValue("Strength"), FindStatValue("Durability"), FindStatValue("Rebirths")
    local L = CALC.last
    if not CALC.t0 then
        CALC.t0 = tick()
    else
        if s and L.str and s > L.str then CALC.gain.str = CALC.gain.str + (s - L.str) end
        if d and L.dur and d > L.dur then CALC.gain.dur = CALC.gain.dur + (d - L.dur) end
        if r and L.reb and r > L.reb then CALC.gain.reb = CALC.gain.reb + (r - L.reb) end
    end
    L.str, L.dur, L.reb = s, d, r
end

local function CalcReset()
    CALC.t0 = nil
    CALC.last = {}
    CALC.gain = { str = 0, dur = 0, reb = 0 }
    CalcUpdate()
    Notify("Calculadora", "Medición reiniciada.")
end

-- Devuelve filas { nombre, ganado, "Hora: x | Día: x | Semana: x | Mes: x" } o nil si aún mide
local function CalcRows()
    local elapsed = CALC.t0 and (tick() - CALC.t0) or 0
    if elapsed < 10 then return nil, elapsed end
    local rows = {}
    local function add(name, gain, found)
        if not found then
            rows[#rows + 1] = { name, nil, "no encontrada en este juego" }
            return
        end
        local rate = gain / elapsed
        local parts = {}
        for _, p in ipairs(CALC_PERIODS) do
            parts[#parts + 1] = p[1] .. ": " .. CalcFmt(rate * p[2])
        end
        rows[#rows + 1] = { name, gain, table.concat(parts, " | ") }
    end
    add("Fuerza", CALC.gain.str, CALC.last.str ~= nil)
    add("Durabilidad", CALC.gain.dur, CALC.last.dur ~= nil)
    add("Renacimientos", CALC.gain.reb, CALC.last.reb ~= nil)
    return rows, elapsed
end

local function CalcText()
    local rows, elapsed = CalcRows()
    if not rows then return "Midiendo... espera unos segundos." end
    local lines = { "Tiempo medido: " .. CalcTime(elapsed) }
    for _, r in ipairs(rows) do
        lines[#lines + 1] = r[2] and string.format("%s (ganado: %s)", r[1], CalcFmt(r[2])) or r[1]
        lines[#lines + 1] = "  " .. r[3]
    end
    return table.concat(lines, "\n")
end

local function CalcNotify()
    local rows = CalcRows()
    if not rows then return Notify("Calculadora", "Midiendo... espera unos segundos.") end
    for _, r in ipairs(rows) do
        Notify(r[1], (r[2] and ("Ganado: " .. CalcFmt(r[2]) .. "\n") or "") .. (r[3]:gsub(" | ", "\n")))
    end
end

-- Se llama cada segundo; refresca el panel de la interfaz cada 2 s
local function CalcTick()
    CalcUpdate()
    local now = tick()
    if CALC.paragraph and now - CALC.lastUi >= 2 then
        CALC.lastUi = now
        local text = CalcText()
        pcall(function() CALC.paragraph:SetDesc(text) end)
    end
end

-- >>> FIN PARTE 3 (sigue la Parte 4) <<<
-- >>> PARTE 4/5 <<<

-- === EXTRAS: opciones inspiradas en otros hubs, reimplementadas con código propio ===
-- Bosses (detrás del boss, hitbox), Turbo Punch, FPS/OLED, panel de rendimiento,
-- escáner de servidor y extras de personaje (vuelo, tamaño, anti-ragdoll...).
local EX = {
    perf = { dts = {}, n = 0, peak = 0, pings = {}, lastUi = 0 },
    orig = {}, fog = nil, c0 = {}, paragraph = nil, scanParagraph = nil,
    shieldWords = { "strength", "durab", "agil" },
}
setmetatable(EX.orig, { __mode = "k" })

---------------- Panel de rendimiento ----------------
function EX.PerfSample(dt)
    local P = EX.perf
    if dt <= 0 or dt > 1 then return end
    P.n = (P.n % 600) + 1
    P.dts[P.n] = dt
    local fps = 1 / dt
    if fps < 1000 and fps > P.peak then P.peak = fps end
end

-- devuelve fps promedio, fps "1% low" y pico
function EX.PerfStats()
    local P = EX.perf
    local count = #P.dts
    if count < 10 then return nil end
    local list, sum = {}, 0
    for i = 1, count do list[i] = P.dts[i]; sum = sum + P.dts[i] end
    table.sort(list, function(a, b) return a > b end)
    local k = math.max(1, math.floor(count * 0.01))
    local worst = 0
    for i = 1, k do worst = worst + list[i] end
    return count / sum, k / worst, P.peak
end

function EX.PingSample()
    local p = ReadPing()
    if not p then return end
    local t = EX.perf.pings
    t[#t + 1] = p
    if #t > 30 then table.remove(t, 1) end
end

function EX.PingStats()
    local t = EX.perf.pings
    if #t == 0 then return nil end
    local jitter = 0
    for i = 2, #t do jitter = jitter + math.abs(t[i] - t[i - 1]) end
    return t[#t], (#t > 1) and (jitter / (#t - 1)) or 0
end

function EX.PerfText()
    local lines = {}
    local avg, low, peak = EX.PerfStats()
    if avg then
        lines[#lines + 1] = string.format("FPS: %d | 1%% low: %d | Pico: %d",
            math.floor(avg + 0.5), math.floor(low + 0.5), math.floor(peak + 0.5))
    else
        lines[#lines + 1] = "FPS: midiendo..."
    end
    local ping, jit = EX.PingStats()
    lines[#lines + 1] = ping and string.format("Ping: %d ms | Jitter: %.1f ms", math.floor(ping + 0.5), jit) or "Ping: n/d"
    local rx, tx = 0, 0
    pcall(function() rx = Stats.DataReceiveKbps; tx = Stats.DataSendKbps end)
    lines[#lines + 1] = string.format("Red: bajada %.1f KB/s | subida %.1f KB/s", tonumber(rx) or 0, tonumber(tx) or 0)
    local mem, heap = 0, 0
    pcall(function() mem = Stats:GetTotalMemoryUsageMb() end)
    pcall(function() heap = collectgarbage("count") / 1024 end)
    lines[#lines + 1] = string.format("Memoria: %d MB | Heap Lua: %.1f MB", math.floor((tonumber(mem) or 0) + 0.5), tonumber(heap) or 0)
    return table.concat(lines, "\n")
end

function EX.PerfTick() -- cada segundo
    EX.PingSample()
    local now = tick()
    if EX.paragraph and now - EX.perf.lastUi >= 2 then
        EX.perf.lastUi = now
        local text = EX.PerfText()
        pcall(function() EX.paragraph:SetDesc(text) end)
    end
end

function EX.Purge()
    pcall(function() collectgarbage("collect") end)
    Notify("Memoria", "Recolector de basura ejecutado.")
end

function EX.SetFpsCap(n)
    if type(setfpscap) == "function" then
        pcall(setfpscap, n)
        Notify("FPS", n == 0 and "Sin límite de FPS." or ("Límite: " .. n .. " FPS."))
    else
        Notify("FPS", "Tu executor no soporta setfpscap.")
    end
end

---------------- FPS Boost por bloques / OLED / niebla / popups ----------------
function EX.OptimizeObject(o)
    if o:IsA("BasePart") then
        if not EX.orig[o] then EX.orig[o] = { o.Material, o.CastShadow } end
        o.Material = Enum.Material.SmoothPlastic
        o.CastShadow = false
    elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
        if not EX.orig[o] then EX.orig[o] = { o.Enabled } end
        o.Enabled = false
    end
end

function EX.FpsBoostStart()
    if EX.boostThread then return end
    EX.boostThread = task.spawn(function()
        local list = Workspace:GetDescendants()
        local i, total = 0, #list
        while State.Alive and State.FpsBoost and i < total do
            for _ = 1, 250 do -- 250 objetos por fotograma para no congelar el juego
                i = i + 1
                local o = list[i]
                if not o then break end
                pcall(EX.OptimizeObject, o)
            end
            task.wait()
        end
        EX.boostThread = nil
    end)
end

function EX.RestoreWorld()
    for o, d in pairs(EX.orig) do
        if o.Parent then
            pcall(function()
                if #d == 2 then o.Material = d[1]; o.CastShadow = d[2] else o.Enabled = d[1] end
            end)
        end
        EX.orig[o] = nil
    end
end

function EX.FpsBoostStop()
    State.FpsBoost = false
    EX.RestoreWorld()
end

function EX.SetOled(on)
    pcall(function() RunService:Set3dRenderingEnabled(not on) end)
end

function EX.SetFog(on)
    if on then
        if not EX.fog then
            EX.fog = { start = Lighting.FogStart, ["end"] = Lighting.FogEnd, atm = {} }
            for _, c in ipairs(Lighting:GetChildren()) do
                if c:IsA("Atmosphere") then EX.fog.atm[c] = c.Density end
            end
        end
        Lighting.FogStart = 9e8
        Lighting.FogEnd = 9e9
        for a in pairs(EX.fog.atm) do a.Density = 0 end
    elseif EX.fog then
        Lighting.FogStart = EX.fog.start
        Lighting.FogEnd = EX.fog["end"]
        for a, d in pairs(EX.fog.atm) do
            if a.Parent then a.Density = d end
        end
        EX.fog = nil
    end
end

-- Oculta los textos flotantes "+X Strength / Durability / Agility"
function EX.ShieldCheck(o)
    if not State.PopupShield then return end
    local t = o.Text
    if type(t) ~= "string" or not t:match("^%s*%+") then return end
    local low = t:lower()
    for _, w in ipairs(EX.shieldWords) do
        if low:find(w, 1, true) then
            o.Visible = false
            return
        end
    end
end

function EX.ShieldStart()
    if EX.shieldConn then return end
    local pg = player:WaitForChild("PlayerGui")
    EX.shieldConn = Track(pg.DescendantAdded:Connect(function(o)
        if State.PopupShield and o:IsA("TextLabel") then
            pcall(EX.ShieldCheck, o)
            pcall(function()
                o:GetPropertyChangedSignal("Text"):Connect(function() pcall(EX.ShieldCheck, o) end)
            end)
        end
    end))
end

---------------- Personaje: congelar, anti-giro, anti-ragdoll, vuelo... ----------------
function EX.SetFreeze(on)
    local hrp = GetHRP()
    if hrp then hrp.Anchored = on and true or false end
end

function EX.GuardStart()
    EX.c0 = {}
    local char = player.Character
    if not char then return end
    for _, m in ipairs(char:GetDescendants()) do
        if m:IsA("Motor6D") then EX.c0[m] = m.C0 end
    end
end

function EX.GuardStep()
    for m, c0 in pairs(EX.c0) do
        if m.Parent and m.C0 ~= c0 then m.C0 = c0 end
    end
end

function EX.ApplyAntiRagdoll(on)
    local hum = GetHum()
    if not hum then return end
    for _, st in ipairs({ Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.FallingDown }) do
        pcall(function() hum:SetStateEnabled(st, not on) end)
    end
end

function EX.AntiFlingStep()
    if State.Fly then return end
    local hrp = GetHRP()
    if not hrp then return end
    if hrp.AssemblyLinearVelocity.Magnitude > 350 or hrp.AssemblyAngularVelocity.Magnitude > 80 then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
end

function EX.FlyStart()
    local hrp, hum = GetHRP(), GetHum()
    if not hrp or not hum then return end
    if not EX.controls then
        pcall(function()
            EX.controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
        end)
    end
    local bv = hrp:FindFirstChild("IsaiasFly")
    if not bv then
        bv = Instance.new("BodyVelocity")
        bv.Name = "IsaiasFly"
        bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        bv.Velocity = Vector3.zero
        bv.Parent = hrp
    end
    EX.bv = bv
    hum.PlatformStand = true
end

function EX.FlyStop()
    if EX.bv then pcall(function() EX.bv:Destroy() end); EX.bv = nil end
    local hrp = GetHRP()
    local old = hrp and hrp:FindFirstChild("IsaiasFly")
    if old then old:Destroy() end
    local hum = GetHum()
    if hum then hum.PlatformStand = false end
end

function EX.FlyStep()
    local bv = EX.bv
    if not bv or not bv.Parent then return EX.FlyStart() end
    local cam = Workspace.CurrentCamera
    local mv = Vector3.zero
    if EX.controls then
        local ok, v = pcall(function() return EX.controls:GetMoveVector() end)
        if ok and v then mv = v end
    end
    bv.Velocity = cam.CFrame:VectorToWorldSpace(mv) * State.FlySpeed
end

function EX.WaterStep()
    local hrp = GetHRP()
    if not hrp then return end
    local params = RaycastParams.new()
    params.IgnoreWater = false
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { player.Character, EX.pad }
    local r = Workspace:Raycast(hrp.Position, Vector3.new(0, -14, 0), params)
    if r and r.Material == Enum.Material.Water then
        if not EX.pad or not EX.pad.Parent then
            local p = Instance.new("Part")
            p.Name = "IsaiasWaterPad"
            p.Anchored = true
            p.CanCollide = true
            p.Transparency = 1
            p.Size = Vector3.new(12, 1, 12)
            p.Parent = Workspace
            EX.pad = p
        end
        EX.pad.Position = Vector3.new(hrp.Position.X, r.Position.Y - 0.5, hrp.Position.Z)
    elseif EX.pad then
        EX.pad.Position = Vector3.new(0, -5000, 0)
    end
end

function EX.SetHeadless(on)
    local head = player.Character and player.Character:FindFirstChild("Head")
    if not head then return end
    head.Transparency = on and 1 or 0
    local face = head:FindFirstChildOfClass("Decal")
    if face then face.Transparency = on and 1 or 0 end
end

function EX.SetLeg(on)
    local char = player.Character
    if not char then return end
    for _, n in ipairs({ "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" }) do
        local p = char:FindFirstChild(n)
        if p and p:IsA("BasePart") then p.Transparency = on and 1 or 0 end
    end
end

function EX.SetHideName(on)
    local hum = GetHum()
    if hum then
        hum.DisplayDistanceType = on and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
    end
end

function EX.SetSize(v)
    local hum = GetHum()
    if not hum then return end
    for _, n in ipairs({ "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" }) do
        local nv = hum:FindFirstChild(n)
        if nv and nv:IsA("NumberValue") then nv.Value = v end
    end
end

-- Reaplica las opciones activas al reaparecer
function EX.OnCharacter(char)
    local hum = char:WaitForChild("Humanoid", 5)
    char:WaitForChild("HumanoidRootPart", 5)
    if not hum then return end
    if State.AntiRagdoll then EX.ApplyAntiRagdoll(true) end
    if State.Headless then EX.SetHeadless(true) end
    if State.HideLeg then EX.SetLeg(true) end
    if State.HideName then EX.SetHideName(true) end
    if State.BodySize and State.BodySize ~= 1 then EX.SetSize(State.BodySize) end
    if State.PunchFreeze then EX.SetFreeze(true) end
    if State.TwistGuard then EX.GuardStart() end
    if State.Fly then EX.FlyStart() end
end

Track(player.CharacterAdded:Connect(function(char)
    task.wait(0.6)
    pcall(EX.OnCharacter, char)
end))

Track(RunService.Heartbeat:Connect(function(dt)
    EX.PerfSample(dt)
    if State.Fly then pcall(EX.FlyStep) end
    if State.WaterWalk then pcall(EX.WaterStep) end
    if State.AntiFling then pcall(EX.AntiFlingStep) end
    if State.TwistGuard then pcall(EX.GuardStep) end
end))

---------------- Escáner de servidor (riesgo por cercanía / amistad / antigüedad) ----------------
function EX.ScanServer()
    local hrp = GetHRP()
    local rows = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player then
            local risk, dist = 0, nil
            local pr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp and pr then dist = (hrp.Position - pr.Position).Magnitude end
            if dist then
                if dist < 60 then risk = risk + 40 elseif dist < 200 then risk = risk + 20 end
            end
            local friend = false
            pcall(function() friend = player:IsFriendsWith(plr.UserId) end)
            risk = risk + (friend and -30 or 10)
            if (tonumber(plr.AccountAge) or 999) < 30 then risk = risk + 10 end
            risk = math.clamp(risk, 0, 100)
            rows[#rows + 1] = { name = plr.Name, risk = risk, dist = dist, friend = friend }
        end
    end
    table.sort(rows, function(a, b) return a.risk > b.risk end)
    local lines = { string.format("Jugadores en el servidor: %d | Ping: %s ms", #Players:GetPlayers(), tostring(math.floor(Perf.Ping or 0))) }
    for i = 1, math.min(#rows, 10) do
        local r = rows[i]
        lines[#lines + 1] = string.format("%s — riesgo %d%s%s", r.name, r.risk,
            r.dist and (" (" .. math.floor(r.dist) .. " studs)") or "", r.friend and " · amigo" or "")
    end
    if #rows == 0 then lines[#lines + 1] = "No hay otros jugadores." end
    local text = table.concat(lines, "\n")
    if EX.scanParagraph then pcall(function() EX.scanParagraph:SetDesc(text) end) end
    Notify("Escáner", #rows .. " jugadores analizados.")
    return rows
end

function EX.Cleanup()
    pcall(function() RunService:Set3dRenderingEnabled(true) end)
    State.Fly = false
    pcall(EX.FlyStop)
    pcall(EX.SetFreeze, false)
    pcall(EX.SetFog, false)
    pcall(EX.RestoreWorld)
    if EX.pad then pcall(function() EX.pad:Destroy() end); EX.pad = nil end
    pcall(EX.SetHeadless, false)
    pcall(EX.SetLeg, false)
    pcall(EX.SetHideName, false)
    pcall(EX.ApplyAntiRagdoll, false)
end

-- === ANTI LAG ===
local antiLagThread = nil
local function StartAntiLag()
    if antiLagThread then return end
    antiLagThread = task.spawn(function()
        while State.Alive and State.AntiLag do
            pcall(function()
                for _, obj in ipairs(Workspace:GetDescendants()) do
                    if obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                        obj.Enabled = false
                    elseif obj:IsA("BasePart") and obj.Material == Enum.Material.Neon and obj.Transparency < 1 then
                        obj.Material = Enum.Material.SmoothPlastic
                    end
                end
                for _, light in ipairs(Lighting:GetChildren()) do
                    if light:IsA("BlurEffect") or light:IsA("BloomEffect") or light:IsA("SunRaysEffect") then
                        light.Enabled = false
                    end
                end
            end)
            task.wait(5)
        end
        antiLagThread = nil
    end)
end

-- === TELEPORT A PORTALES ===
local PORTAL = { Saved = nil }
local function SavePortalPos()
    local hrp = GetHRP()
    if hrp then
        PORTAL.Saved = hrp.CFrame
        Notify("Portal", "Posición guardada.")
    end
end
local function TeleportToPortal()
    local hrp = GetHRP()
    if hrp and PORTAL.Saved then
        hrp.CFrame = PORTAL.Saved
        hrp.AssemblyLinearVelocity = Vector3.zero
        Notify("Portal", "Teletransportado.")
    else
        Notify("Portal", "Primero guarda una posición.")
    end
end

-- === GIMNASIO CERO ===
local GYM = { Saved = nil }
local function SaveGymPos()
    local hrp = GetHRP()
    if hrp then
        GYM.Saved = hrp.CFrame
        Notify("Gimnasio", "Posición guardada.")
    end
end
local function TeleportToGym()
    local hrp = GetHRP()
    if hrp and GYM.Saved then
        hrp.CFrame = GYM.Saved
        hrp.AssemblyLinearVelocity = Vector3.zero
        Notify("Gimnasio", "Teletransportado al gimnasio cero.")
    else
        Notify("Gimnasio", "Primero guarda una posición.")
    end
end

-- === OPTIMIZAR RENDIMIENTO ===
local PERF = { Original = {} }
local function OptimizeGraphics()
    if State.LowGraphics then return end
    State.LowGraphics = true
    pcall(function()
        for _, v in ipairs(Lighting:GetDescendants()) do
            if v:IsA("PostEffect") then
                PERF.Original[v] = v.Enabled
                v.Enabled = false
            end
        end
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)
    Notify("Rendimiento", "Gráficos bajados al mínimo.")
end
local function RestoreGraphics()
    if not State.LowGraphics then return end
    State.LowGraphics = false
    pcall(function()
        for v, enabled in pairs(PERF.Original) do
            if v and v.Parent then v.Enabled = enabled end
        end
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
    end)
    Notify("Rendimiento", "Gráficos restaurados.")
end

-- >>> FIN PARTE 4 (sigue la Parte 5) <<<
-- >>> PARTE 5/5 <<<

-- === UI (WindUI: temas de color + pestañas laterales) ===
WindUI.TransparencyValue = 0.45

local function tema(nombre, acento, fondo, texto)
    pcall(function()
        WindUI:AddTheme({
            Name = nombre,
            Accent = Color3.fromHex(acento),
            Dialog = Color3.fromHex(fondo),
            Outline = Color3.fromHex(acento),
            Text = Color3.fromHex(texto),
            Placeholder = Color3.fromHex("#9aa0a6"),
            Background = Color3.fromHex(fondo),
            Button = Color3.fromHex(acento),
            Icon = Color3.fromHex(texto),
        })
    end)
end

tema("Azul",     "#1e6bff", "#0a1a3a", "#ffffff")
tema("Rojo",     "#e02424", "#2a0a0a", "#ffffff")
tema("Blanco",   "#e8e8e8", "#f4f4f4", "#111111")
tema("Verde",    "#22c55e", "#0a2a14", "#ffffff")
tema("Amarillo", "#facc15", "#2a2405", "#ffffff")

local Window
local okW, errW = pcall(function()
    Window = WindUI:CreateWindow({
        Title = "Isaías Hub Priv v2",
        Author = "Muscle Legends",
        Folder = "IsaiasHubPriv",
        Transparent = true,
        Theme = "Azul",
    })
    WindUI:SetTheme("Azul")
end)
if not okW or not Window then
    warn("[Hub] CreateWindow falló: " .. tostring(errW))
end

local function SafeCall(fn, ...)
    local ok, res = pcall(fn, ...)
    if not ok then warn("[Hub UI] " .. tostring(res)) end
    return ok and res or nil
end

-- WindUI puede llamar a los callbacks al crear los elementos:
-- se ignoran hasta que la interfaz termina de construirse.
local uiReady = false
local function gate(cb)
    return function(...) if uiReady then cb(...) end end
end

local function Sw(tab, title, default, cb)
    SafeCall(function() tab:Toggle({ Title = title, Value = default and true or false, Callback = gate(cb) }) end)
end
local function Btn(tab, title, cb)
    SafeCall(function() tab:Button({ Title = title, Callback = cb }) end)
end
local function Inp(tab, title, placeholder, cb)
    SafeCall(function() tab:Input({ Title = title, Value = "", Placeholder = placeholder or "", Callback = gate(cb) }) end)
end
local function Sld(tab, title, min, max, default, cb)
    SafeCall(function() tab:Slider({ Title = title, Value = { Min = min, Max = max, Default = default }, Callback = gate(cb) }) end)
end
local function Drop(tab, title, values, default, cb)
    SafeCall(function() tab:Dropdown({ Title = title, Values = values, Value = default, Callback = gate(cb) }) end)
end
local function NewTab(title, icon)
    return SafeCall(function() return Window:Tab({ Title = title, Icon = icon }) end)
end

local XMAS_NAMES = { "Cookie Crusher", "Frostfang Yeti", "Peppermint Commander", "Krampus Warlord", "North Star Titan" }

if Window then
    ------------------------------------------------------------------
    -- FARM & REPS
    ------------------------------------------------------------------
    local tabFarm = NewTab("Farm & Reps", "dumbbell")
    if tabFarm then
        Drop(tabFarm, "Velocidad de Reps", { "Normal", "Fast", "Ultra", "Custom" }, "Normal", function(o)
            State.RepMode = (o == "Fast" and "fast") or (o == "Ultra" and "ultra") or (o == "Custom" and "custom") or "normal"
        end)
        Sld(tabFarm, "Custom: reps por ciclo", 10, 200, 60, function(v) State.RepBatch = v end)
        Sld(tabFarm, "Custom: pausa (ms)", 5, 200, 30, function(v) State.RepDelay = v / 1000 end)
        Sw(tabFarm, "Auto Rep Farm", false, function(e)
            if e then StartAutoRep() else StopAutoRep() end
        end)
        Sw(tabFarm, "Auto Equipar Pesa", false, function(e)
            State.AutoEquipWeight = e
            if e then
                task.spawn(function()
                    while State.Alive and State.AutoEquipWeight do
                        pcall(EquipWeightOnce)
                        task.wait(1)
                    end
                end)
            end
        end)
    end

    ------------------------------------------------------------------
    -- REBIRTHS
    ------------------------------------------------------------------
    local tabReb = NewTab("Rebirths", "refresh-cw")
    if tabReb then
        Sw(tabReb, "Auto Rebirth Normal", false, function(e)
            State.AutoFarmingNormal = e
            if e then DoRebirthLoop("AutoFarmingNormal", false, false) end
        end)
        Sw(tabReb, "Auto Rebirth Packs", false, function(e)
            State.AutoFarmingRebirth = e
            if e then DoRebirthLoop("AutoFarmingRebirth", true, false) end
        end)
        Sw(tabReb, "Fast Rebirth", false, function(e)
            State.FastRebirth = e
            if e then DoRebirthLoop("FastRebirth", true, true) end
        end)
        Sw(tabReb, "Reequipar pesa al renacer", true, function(e) State.ReequipWeightAfterRebirth = e end)
        Sw(tabReb, "Pet/Aura 2x renacimientos", true, function(e) State.RebirthBoost = e end)
        Sw(tabReb, "Detener al llegar a la meta", false, function(e) State.RebirthTargetEnabled = e end)
        Inp(tabReb, "Meta de renacimientos", "ej: 5000 o 2.5K", function(txt) State.RebirthTargetValue = ToNum(txt) end)
    end

    ------------------------------------------------------------------
    -- PETS
    ------------------------------------------------------------------
    local tabPets = NewTab("Pets", "paw-print")
    if tabPets then
        Inp(tabPets, "Mascotas a vender", "nombres separados por coma", function(txt)
            State.AutoSell.SelectedPets = ParseNames(txt)
        end)
        Sw(tabPets, "Mantener 1 por tipo", false, function(e) State.AutoSell.KeepOnePerType = e end)
        Sw(tabPets, "AUTO SELL", false, function(e)
            if e then StartAutoSell() else State.AutoSell.Enabled = false end
        end)
        Inp(tabPets, "Mascotas a evolucionar", "nombres separados por coma", function(txt)
            State.AutoEvo.SelectedPets = ParseNames(txt)
        end)
        Sw(tabPets, "AUTO EVO", false, function(e)
            if e then StartAutoEvo() else State.AutoEvo.Enabled = false end
        end)
    end

    ------------------------------------------------------------------
    -- PACK DEL CAOS
    ------------------------------------------------------------------
    local tabChaos = NewTab("Pack del Caos", "flame")
    if tabChaos then
        Sw(tabChaos, "Equipar Pack Vida (Mighty Monster)", false, function(e)
            if e then
                State.SpamPackType = "vida"; State.SpamPack = true; StartSpamPack()
            elseif State.SpamPackType == "vida" then
                State.SpamPack = false
            end
        end)
        Sw(tabChaos, "Equipar Pack Daño (Wild Wizard)", false, function(e)
            if e then
                State.SpamPackType = "dano"; State.SpamPack = true; StartSpamPack()
            elseif State.SpamPackType == "dano" then
                State.SpamPack = false
            end
        end)
        Btn(tabChaos, "Equipar Vida una vez", function() pcall(function() EquipChaosPack("vida") end) end)
        Btn(tabChaos, "Equipar Daño una vez", function() pcall(function() EquipChaosPack("dano") end) end)
    end

    ------------------------------------------------------------------
    -- KILLS & BRAWL
    ------------------------------------------------------------------
    local tabKills = NewTab("Kills & Brawl", "skull")
    if tabKills then
        Sw(tabKills, "Auto Kill Jugadores", false, function(e)
            State.AutoKill = e
            if e then StartAutoKill() end
        end)
        Sw(tabKills, "Whitelist automática (amigos)", true, function(e) State.AutoWhitelistFriends = e end)
        Inp(tabKills, "Objetivo (Target Kill)", "nombre del jugador", function(txt)
            local plr = FindPlayerByName(txt)
            State.KillTarget = plr and plr.Name or nil
            Notify("Target Kill", plr and ("Objetivo: " .. plr.Name) or "Jugador no encontrado.")
        end)
        Sw(tabKills, "Target Kill", false, function(e)
            State.KillTargetEnabled = e
            if e then StartAutoKill() end
        end)
        Sw(tabKills, "Fast Punch", false, function(e)
            State.FastPunch = e
            if e then StartFastPunch() end
        end)
        Sw(tabKills, "Fast Punch Kill (turbo)", false, function(e) State.KillTurbo = e end)
        Inp(tabKills, "Agregar a whitelist", "nombre del jugador", function(txt) WhitelistPlayer(txt, true) end)
        Inp(tabKills, "Quitar de whitelist", "nombre del jugador", function(txt) WhitelistPlayer(txt, false) end)
    end

    ------------------------------------------------------------------
    -- BOSSES
    ------------------------------------------------------------------
    local tabBoss = NewTab("Bosses", "swords")
    if tabBoss then
        Sw(tabBoss, "Auto Farm Bosses", false, function(e)
            if e then StartBossFarm() else StopBossFarm() end
        end)
        for _, bossName in ipairs({ "Boss1", "Boss2", "Boss3", "Boss4", "Boss5", "RainbowBoss" }) do
            Sw(tabBoss, "Atacar " .. bossName, true, function(e) State.BossSelection[bossName] = e end)
        end
        local BEACH = { "Boss1", "Boss2", "Boss3", "Boss4", "Boss5", "RainbowBoss" }
        Sw(tabBoss, "Todos los bosses de playa", true, function(e)
            for _, n in ipairs(BEACH) do State.BossSelection[n] = e end
        end)
        Sw(tabBoss, "Teletransportar detrás del boss", false, function(e) State.BossBehind = e end)
        Sld(tabBoss, "Tamaño del hitbox", 12, 60, 12, function(v) State.BossHitbox = v end)
    end

    ------------------------------------------------------------------
    -- JUGADOR
    ------------------------------------------------------------------
    local tabPlayer = NewTab("Jugador", "user")
    if tabPlayer then
        Sld(tabPlayer, "Velocidad", 16, 250, 16, function(v) State.WalkSpeed = v; ApplyMovement() end)
        Sld(tabPlayer, "Salto", 50, 300, 50, function(v) State.JumpPower = v; ApplyMovement() end)
        Sw(tabPlayer, "Noclip", false, function(e) State.Noclip = e end)
        Sw(tabPlayer, "Salto Infinito", false, function(e) State.InfJump = e end)
        Sw(tabPlayer, "Anti-AFK", true, function(e) State.AntiAFK = e end)
        Sw(tabPlayer, "Mostrar barras de vida", false, function(e)
            State.ShowHealth = e
            if not e then HPClear(HP.bars) end
        end)
        Sw(tabPlayer, "Mostrar mi propia vida", true, function(e) State.ShowOwnHP = e end)
        Sw(tabPlayer, "Mostrar vida de bosses", false, function(e)
            State.ShowBossHP = e
            if not e then HPClear(HP.boss) end
        end)
        Sw(tabPlayer, "Anti Lag", false, function(e)
            State.AntiLag = e
            if e then StartAntiLag() end
        end)
        Btn(tabPlayer, "Optimizar rendimiento", OptimizeGraphics)
        Btn(tabPlayer, "Restaurar gráficos", RestoreGraphics)
    end

    ------------------------------------------------------------------
    -- UTILIDADES
    ------------------------------------------------------------------
    local tabUtil = NewTab("Utilidades", "wrench")
    if tabUtil then
        Btn(tabUtil, "Guardar posición del portal", SavePortalPos)
        Btn(tabUtil, "Ir al portal", TeleportToPortal)
        Btn(tabUtil, "Guardar posición del gimnasio cero", SaveGymPos)
        Btn(tabUtil, "Ir al gimnasio cero", TeleportToGym)
        Sw(tabUtil, "Auto Girar Ruleta", false, function(e) State.AutoSpinWheel = e end)
        Btn(tabUtil, "Ver renas / ping / FPS", RebirthReport)
    end

    ------------------------------------------------------------------
    -- EVENTO NAVIDAD (update)
    ------------------------------------------------------------------
    local tabXmas = NewTab("Evento Navidad", "gift")
    if tabXmas then
        SafeCall(function()
            XM.paragraph = tabXmas:Paragraph({
                Title = "Evento de Navidad",
                Desc = "Pulsa «Escanear objetos navideños» para ver qué hay en el mapa.",
            })
        end)
        Sw(tabXmas, "Auto Christmas Boss (farm solo de bosses navideños)", false, function(e)
            State.AutoChristmasBoss = e
            State.XmasBossOnly = e
            if e then StartBossFarm() else StopBossFarm() end
        end)
        Sw(tabXmas, "Auto Christmas Spots (recoge regalos y objetos)", false, function(e)
            State.AutoChristmasSpots = e
            if e then StartChristmas() end
        end)
        Btn(tabXmas, "Ir al objeto navideño más cercano", XM.TeleportNearest)
        Btn(tabXmas, "Escanear objetos navideños", XM.Scan)
        Sw(tabXmas, "Todos los bosses navideños", true, function(e)
            for _, n in ipairs(XMAS_NAMES) do State.BossSelection[n] = e end
        end)
        for _, n in ipairs(XMAS_NAMES) do
            Sw(tabXmas, "Atacar " .. n, true, function(e) State.BossSelection[n] = e end)
        end
        Sw(tabXmas, "Mostrar vida de bosses", false, function(e)
            State.ShowBossHP = e
            if not e then HPClear(HP.boss) end
        end)
    end

    ------------------------------------------------------------------
    -- TURBO PUNCH
    ------------------------------------------------------------------
    local tabTurbo = NewTab("Turbo Punch", "zap")
    if tabTurbo then
        Sw(tabTurbo, "Auto Punch", false, function(e)
            State.FastPunch = e
            if e then StartFastPunch() end
        end)
        Sw(tabTurbo, "Modo Turbo (ráfagas más rápidas)", false, function(e) State.PunchTurbo = e end)
        Sw(tabTurbo, "Fast Punch Kill (turbo en Auto Kill / Target Kill)", false, function(e) State.KillTurbo = e end)
        Sw(tabTurbo, "Congelar personaje", false, function(e)
            State.PunchFreeze = e
            EX.SetFreeze(e)
        end)
        Sw(tabTurbo, "Guardia anti-giro (anti-twist)", false, function(e)
            State.TwistGuard = e
            if e then EX.GuardStart() else EX.c0 = {} end
        end)
    end

    ------------------------------------------------------------------
    -- RENDIMIENTO (FPS boost, OLED, panel en vivo)
    ------------------------------------------------------------------
    local tabPerf = NewTab("Rendimiento", "gauge")
    if tabPerf then
        SafeCall(function()
            EX.paragraph = tabPerf:Paragraph({ Title = "Estadísticas en vivo", Desc = "Midiendo..." })
        end)
        Sw(tabPerf, "FPS Boost (por bloques)", false, function(e)
            State.FpsBoost = e
            if e then EX.FpsBoostStart() else EX.FpsBoostStop() end
        end)
        Sw(tabPerf, "Modo OLED (3D apagado)", false, function(e)
            State.OledSaver = e
            EX.SetOled(e)
        end)
        Sw(tabPerf, "Quitar niebla", false, function(e)
            State.FogRemoved = e
            EX.SetFog(e)
        end)
        Sw(tabPerf, "Escudo de popups (+Strength / Durability / Agility)", false, function(e)
            State.PopupShield = e
            if e then EX.ShieldStart() end
        end)
        Drop(tabPerf, "Límite de FPS", { "Sin cambios", "30", "60", "120", "240", "Sin límite" }, "Sin cambios", function(o)
            if o == "Sin cambios" then return end
            EX.SetFpsCap(o == "Sin límite" and 0 or (tonumber(o) or 60))
        end)
        Btn(tabPerf, "Purgar memoria (GC)", EX.Purge)
    end

    ------------------------------------------------------------------
    -- EXTRAS (vuelo, tamaño, anti-ragdoll, cosméticos)
    ------------------------------------------------------------------
    local tabExtra = NewTab("Extras", "sparkles")
    if tabExtra then
        Sw(tabExtra, "Volar", false, function(e)
            State.Fly = e
            if e then EX.FlyStart() else EX.FlyStop() end
        end)
        Sld(tabExtra, "Velocidad de vuelo", 20, 300, 80, function(v) State.FlySpeed = v end)
        Sw(tabExtra, "Caminar sobre el agua", false, function(e) State.WaterWalk = e end)
        Sw(tabExtra, "Anti-ragdoll", false, function(e)
            State.AntiRagdoll = e
            EX.ApplyAntiRagdoll(e)
        end)
        Sw(tabExtra, "Anti-fling", false, function(e) State.AntiFling = e end)
        Sld(tabExtra, "Tamaño del personaje", 1, 5, 1, function(v)
            State.BodySize = v
            EX.SetSize(v)
        end)
        Sw(tabExtra, "Sin cabeza (solo visual)", false, function(e)
            State.Headless = e
            EX.SetHeadless(e)
        end)
        Sw(tabExtra, "Ocultar pierna derecha (solo visual)", false, function(e)
            State.HideLeg = e
            EX.SetLeg(e)
        end)
        Sw(tabExtra, "Ocultar mi nombre", false, function(e)
            State.HideName = e
            EX.SetHideName(e)
        end)
    end

    ------------------------------------------------------------------
    -- ESCÁNER DE SERVIDOR
    ------------------------------------------------------------------
    local tabScan = NewTab("Escáner", "radar")
    if tabScan then
        SafeCall(function()
            EX.scanParagraph = tabScan:Paragraph({ Title = "Escáner de servidor", Desc = "Pulsa «Escanear servidor»." })
        end)
        Btn(tabScan, "Escanear servidor", EX.ScanServer)
    end

    ------------------------------------------------------------------
    -- CALCULADORA (fuerza / durabilidad / renacimientos)
    ------------------------------------------------------------------
    local tabCalc = NewTab("Calculadora", "calculator")
    if tabCalc then
        SafeCall(function()
            CALC.paragraph = tabCalc:Paragraph({
                Title = "Fuerza · Durabilidad · Renacimientos",
                Desc = "Midiendo... espera unos segundos.",
            })
        end)
        Btn(tabCalc, "Ver en notificaciones", CalcNotify)
        Btn(tabCalc, "Reiniciar medición", CalcReset)
    end

    ------------------------------------------------------------------
    -- AJUSTES (color del menú)
    ------------------------------------------------------------------
    local tabSet = NewTab("Ajustes", "settings")
    if tabSet then
        Drop(tabSet, "Color del menú", { "Azul", "Rojo", "Blanco", "Verde", "Amarillo" }, "Azul", function(c)
            pcall(function() WindUI:SetTheme(c) end)
        end)
        Btn(tabSet, "Detener script (apagar todo)", function()
            if env.IsaiasHubDestroy then pcall(env.IsaiasHubDestroy) end
        end)
    end
end
uiReady = true

-- === CONEXIONES y bucles ===
Track(RunService.Stepped:Connect(function()
    if State.Noclip then
        local char = player.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
end))

Track(UIS.JumpRequest:Connect(function()
    if State.InfJump then
        local hum = GetHum()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end))

Track(player.Idled:Connect(function()
    if State.AntiAFK then
        pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end)
    end
end))

local lastFpsTime = tick()
local lastFrames = 0
Track(RunService.Heartbeat:Connect(function()
    local now = tick()
    if now - lastFpsTime >= 1 then
        Perf.Fps = frames - lastFrames
        lastFrames = frames
        lastFpsTime = now
        Perf.Ping = ReadPing()
        UpdateRebirthCounter()
        pcall(CalcTick)
        pcall(EX.PerfTick)
    end
end))

task.spawn(function()
    while State.Alive do
        if State.AutoSpinWheel then
            pcall(function()
                local r = RS:FindFirstChild("rEvents")
                local rf = r and r:FindFirstChild("openFortuneWheelRemote")
                if rf then rf:InvokeServer("openFortuneWheel") end
            end)
        end
        task.wait(0.5)
    end
end)

-- === DESTROY ===
env.IsaiasHubDestroy = function()
    State.Alive = false
    for _, c in ipairs(Connections) do
        pcall(function() c:Disconnect() end)
    end
    HPClear(HP.bars)
    HPClear(HP.boss)
    pcall(EX.Cleanup)
    pcall(function() healthGui:Destroy() end)
    pcall(function() if Window and Window.Destroy then Window:Destroy() end end)
    env.IsaiasHubDestroy = nil
    Notify("Hub", "Script detenido correctamente.")
end

Track(player.AncestryChanged:Connect(function()
    if not player:IsDescendantOf(game) then
        pcall(env.IsaiasHubDestroy)
    end
end))

Notify("ISAÍAS HUB PRIV v2", "Cargado correctamente. Créditos: Isaías.")
