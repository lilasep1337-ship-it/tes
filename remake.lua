local ICON_ID     = ""
local ICON_URL    = "https://raw.githubusercontent.com/lilasep1337-ship-it/tes/main/assets/CUQY_icon.png"
local ICON_FILE   = "CUQY_icon.jpg"
local SHEET_ID    = ""
local SHEET_FILE  = "CUQY_icons.png"
local SOCIAL_ID   = ""
local SOCIAL_FILE = "CUQY_social.png"
local LINKS = {
    -- folder aset di GitHub (raw), akhiran "/". Contoh: "https://raw.githubusercontent.com/USER/REPO/BRANCH/assets/"
    -- aset yang belum ada di folder executor diunduh dari sini (nama file = ICON_FILE / SHEET_FILE / SOCIAL_FILE di atas)
    AssetBase = "https://raw.githubusercontent.com/lilasep1337-ship-it/tes/main/assets/",
}
-- Executor-safe global environment. Sebagian executor tidak menyediakan getgenv.
local GENV = (type(getgenv) == "function" and getgenv()) or _G
if type(GENV.CUQYHub) == "table" and type(GENV.CUQYHub.Unload) == "function" then pcall(GENV.CUQYHub.Unload) end
if type(GENV.VDHub) == "table" and type(GENV.VDHub.Unload) == "function" then pcall(GENV.VDHub.Unload) end
local Players = game:GetService("Players")
local RS = (function()
    local real = game:GetService("RunService")
    local prof = {on = false, d = {}}
    prof.add = function(nm, t0)
        local dt = (os.clock() - t0) * 1000
        local r = prof.d[nm]
        if not r then r = {n = 0, sum = 0, max = 0} prof.d[nm] = r end
        r.n, r.sum = r.n + 1, r.sum + dt
        if dt > r.max then r.max = dt end
    end
    local function wrapSig(sig)
        return setmetatable({
            Connect = function(_, f)
                local nm = "L?"
                pcall(function()
                    nm = "L" .. tostring((debug.info and debug.info(f, "l")) or (debug.getinfo and debug.getinfo(f).linedefined) or "?")
                end)
                return sig:Connect(function(...)
                    if not prof.on then return f(...) end
                    local t0 = os.clock()
                    f(...)
                    prof.add(nm, t0)
                end)
            end,
        }, {__index = function(_, k)
            local v = sig[k]
            if type(v) == "function" then return function(_, ...) return v(sig, ...) end end
            return v
        end})
    end
    return setmetatable({
        prof = prof,
        Heartbeat = wrapSig(real.Heartbeat),
        RenderStepped = wrapSig(real.RenderStepped),
        Stepped = wrapSig(real.Stepped),
    }, {__index = function(_, k)
        local v = real[k]
        if type(v) == "function" then return function(_, ...) return v(real, ...) end end
        return v
    end})
end)()
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local running, conns = true, {}
local function track(c) conns[#conns + 1] = c return c end
local function attach(o)
    local ok = pcall(function() o.Parent = game:GetService("CoreGui") end)
    if not ok or not o.Parent then
        pcall(function() o.Parent = (gethui and gethui()) or pg end)
        if not o.Parent then o.Parent = pg end
    end
end
local notify = function() end
local FOLDER = "CUQY_hub"
local BASE = ""
pcall(function()
    if makefolder and isfolder then
        if not isfolder(FOLDER) then makefolder(FOLDER) end
        if isfolder(FOLDER) then BASE = FOLDER .. "/" end
    end
end)
local function findFile(name)
    if not isfile then return nil end
    for _, p in ipairs({BASE .. name, name}) do
        local ok, has = pcall(isfile, p)
        if ok and has then return p end
    end
end
local function isImageData(data)
    return type(data) == "string" and (data:sub(1, 8) == "\137PNG\r\n\26\n" or data:sub(1, 3) == "\255\216\255")
end
local function assetOf(id, file)
    if id ~= "" then return id end
    if not getcustomasset then return nil end
    local p = findFile(file)
    if p and readfile then
        local okLocal, localData = pcall(readfile, p)
        if not okLocal or not isImageData(localData) then p = nil end
    end
    if not p and LINKS.AssetBase ~= "" and writefile then
        local okG, data = pcall(function() return game:HttpGet(LINKS.AssetBase .. file) end)
        if okG and type(data) == "string" and #data > 100 and isImageData(data) then
            -- CUQY_icon.png di repo saat ini berisi JPEG; logo lokal disimpan dengan ekstensi .jpg.
            pcall(writefile, BASE .. file, data)
            p = findFile(file)
        end
    end
    if not p then return nil end
    local ok, a = pcall(getcustomasset, p)
    if ok and a and a ~= "" then return a end
end
local function loadLogo()
    if ICON_ID == "" and ICON_URL ~= "" and writefile then
        local p = findFile(ICON_FILE)
        local valid = false
        if p and readfile then
            local okLocal, localData = pcall(readfile, p)
            valid = okLocal and isImageData(localData)
        elseif p then
            valid = true
        end
        if not valid then
            local okRemote, remoteData = pcall(function() return game:HttpGet(ICON_URL) end)
            if okRemote and isImageData(remoteData) then pcall(writefile, BASE .. ICON_FILE, remoteData) end
        end
    end
    return assetOf(ICON_ID, ICON_FILE)
end
local EXEC = "Unknown"
pcall(function()
    local n = identifyexecutor and identifyexecutor()
    if n then EXEC = tostring(n) end
end)
local CATS = {
    {key = "survivor",  label = "Survivor (sehat)", color = {0, 255, 80}, on = true,  player = true},
    {key = "injured",   label = "Kena hit",  color = {255, 235, 0},   on = true,  player = true},
    {key = "knocked",   label = "Jatuh",     color = {255, 40, 40},   on = true,  player = true},
    {key = "hooked",    label = "Digantung", color = {130, 0, 0},     on = true,  player = true},
    {key = "chased",    label = "Chased (!)", color = {255, 140, 0},  on = true,  player = true},
    {key = "killer",    label = "Killer",    color = {0, 150, 255},   on = true,  player = true},
    {key = "generator", label = "Generator", color = {170, 80, 255},  on = true},
    {key = "pallet",    label = "Pallet",    color = {0, 230, 255},   on = false},
    {key = "window",    label = "Vault",     color = {60, 255, 255},   on = false},
    {key = "hook",      label = "Hook",      color = {255, 105, 180}, on = false},
    {key = "gate",      label = "Exit Gate", color = {255, 255, 255}, on = false},
    {key = "trap",      label = "Trap",      color = {255, 50, 50},   on = true},
}
local CAT = {}
for _, c in ipairs(CATS) do CAT[c.key] = c end
local S = {
    cat = {}, names = true, dist = true, objOn = false, objDist = false, textSize = 13, outline = true, espMs = 250, textDist = 0, maxDist = 600, chaseDist = 40, hookNear = 10,
    hideSpec = true, palHideDown = true, genHideDone = true, genProgCol = true, genDoneCol = Color3.fromRGB(0, 255, 80), lobby = false,
    chaseCol = {Color3.fromRGB(0, 255, 80), Color3.fromRGB(255, 235, 0), Color3.fromRGB(255, 40, 40)},
    sc = {enabled = false, mode = "Normal"},
    fov = {on = false, val = 70},
    fb = {on = false, bright = 2},
    al = {particles = false, post = false, shadows = false, quality = false, sky = false, tex = false, white = false, grass = false, trees = false, lights = false, perf = false},
    ar = {on = false, ratio = 0.75},
    keybinds = {AutoParry = "B", SilentAim = "None", Moonwalk = "None"},
    keybindButtons = {}, keybindCapture = nil,
    _toggleRegistry = {}, killerDetector = {on = false},
}
local roleOf, isSpectator, found, classify, getKillers, survivorState, espFolder, pvis, ovis, selfBB, destroyPlayerVis, destroyObj, update, scUnbind, fbSave, fbApply, fbRestore, shadowsSave, shadowsRestore
do
for _, c in ipairs(CATS) do
    S.cat[c.key] = {on = c.on, color = Color3.fromRGB(c.color[1], c.color[2], c.color[3])}
end
local ROLE_KEYS = {role = 1, team = 1, class = 1, type = 1, side = 1, faction = 1, roletype = 1, playertype = 1}
local KILLER_BOOL = {iskiller = 1, isslasher = 1}
local function attrRole(inst)
    if not inst then return nil end
    for k, v in pairs(inst:GetAttributes()) do
        local kl = k:lower()
        if KILLER_BOOL[kl] and type(v) == "boolean" then return v and "killer" or "survivor" end
        if ROLE_KEYS[kl] and type(v) == "string" then
            local s = v:lower()
            if s:find("killer") or s:find("slasher") then return "killer" end
            if s:find("survivor") then return "survivor" end
        end
    end
    return nil
end
local roleC = setmetatable({}, {__mode = "k"})
local function roleRaw(plr)
    if plr.Team then
        local t = plr.Team.Name:lower()
        if t:find("killer") or t:find("slasher") then return "killer" end
        if t:find("survivor") then return "survivor" end
    end
    return attrRole(plr) or attrRole(plr.Character) or "survivor"
end
function roleOf(plr)
    local now, c, ch = os.clock(), roleC[plr], plr.Character
    if c and c.ch == ch and now - c.t < 0.3 then return c.r end
    local r = roleRaw(plr)
    if c then c.r, c.t, c.ch = r, now, ch else roleC[plr] = {r = r, t = now, ch = ch} end
    return r
end
local KILLER_TYPE_FIELDS = {"SelectedKiller", "MorphedKiller", "KillerType", "KillerName", "KillerCharacter", "CharacterName", "Archetype", "Class", "Killer", "KillerId", "Character", "Loadout"}
local KILLER_TYPE_WORDS = {"veil", "butcher", "stalker", "masked", "abyss", "hidden", "cure", "slasher", "jacket", "jason", "jeff", "richter", "ritcher"}
local KNOWN_KILLER_TYPES = {
    veil = "Veil", butcher = "Butcher", stalker = "Stalker", masked = "Masked",
    abysswalker = "Abysswalker", hidden = "Hidden", cure = "The Cure",
    thecure = "The Cure", jason = "Jason", jeff = "Jeff",
    jacket = "Jacket", richter = "Richter", ritcher = "Richter",
}
local KILLER_GENERIC_NAMES = {
    player = true, character = true, killer = true, survivor = true, humanoid = true,
    humanoidrootpart = true, torso = true, uppertorso = true, lowertorso = true,
    head = true, model = true, rig = true, general = false,
}
local function usableKillerType(value)
    if type(value) ~= "string" then return nil end
    value = value:match("^%s*(.-)%s*$")
    if value == "" then return nil end
    local lower = value:lower()
    if lower == "killer" or lower == "survivor" or lower == "slasher" or lower == "general" or lower == "none" or lower == "unknown" then return nil end
    local compact = lower:gsub("[^%a%d]", "")
    return KNOWN_KILLER_TYPES[compact] or value
end
local function killerTypeFromContainer(container)
    if not container then return nil end
    for _, name in ipairs(KILLER_TYPE_FIELDS) do
        local raw
        pcall(function() raw = container:GetAttribute(name) end)
        local value = usableKillerType(raw)
        if value then return value end
        local child
        pcall(function() child = container:FindFirstChild(name, true) end)
        if child then
            if child:IsA("StringValue") then
                value = usableKillerType(child.Value)
                if value then return value end
            elseif child:IsA("ObjectValue") and child.Value then
                value = usableKillerType(child.Value.Name)
                if value then return value end
            end
        end
    end
    local attrs = {}
    pcall(function() attrs = container:GetAttributes() end)
    for key, raw in pairs(attrs) do
        local value = usableKillerType(raw)
        value = usableKillerType(value)
        if value then
            local lower, field = value:lower(), tostring(key):lower()
            if field:find("killer", 1, true) or field:find("slasher", 1, true) or field:find("character", 1, true) or field:find("archetype", 1, true) or field:find("class", 1, true) then return value end
            for _, word in ipairs(KILLER_TYPE_WORDS) do
                if lower:find(word, 1, true) then return value end
            end
        end
    end
    local descendants = {}
    pcall(function() descendants = container:GetDescendants() end)
    for _, child in ipairs(descendants) do
        local named = KNOWN_KILLER_TYPES[child.Name:lower():gsub("[^%a%d]", "")]
        if named then return named end
        if child:IsA("StringValue") or child:IsA("ObjectValue") then
            local raw = child:IsA("StringValue") and child.Value or (child.Value and child.Value.Name)
            local value = usableKillerType(raw)
            if value then
                local lower, field = value:lower(), child.Name:lower()
                if field:find("killer", 1, true) or field:find("character", 1, true) or field:find("archetype", 1, true) or field:find("class", 1, true) or field:find("loadout", 1, true) then return value end
                for _, word in ipairs(KILLER_TYPE_WORDS) do
                    if lower:find(word, 1, true) then return value end
                end
            end
        end
    end
    -- Fallback terakhir: nama model karakter/objek killer. Abaikan nama rig generik.
    if container:IsA("Model") then
        local n = usableKillerType(container.Name)
        if n and not KILLER_GENERIC_NAMES[n:lower()] then return n end
    end
    return nil
end
S.killerTypeFromContainers = function(character, player)
    local typ = killerTypeFromContainer(character) or killerTypeFromContainer(player)
    local function notIdentity(value)
        if not value or not player then return value end
        local v = tostring(value):lower():gsub("%s+", "")
        local names = {
            tostring(player.Name or ""), tostring(player.DisplayName or ""), tostring(player.UserId or ""),
        }
        for _, name in ipairs(names) do
            if name ~= "" and v == name:lower():gsub("%s+", "") then return nil end
        end
        return value
    end
    typ = notIdentity(typ)
    if typ then return typ end
    -- Beberapa game menaruh data di folder Killer/Loadout yang bukan atribut langsung.
    for _, root in ipairs({character, player}) do
        if root then
            for _, name in ipairs({"Killer", "Killers", "KillerData", "Loadout", "General"}) do
                local folder
                pcall(function() folder = root:FindFirstChild(name, true) end)
                typ = notIdentity(killerTypeFromContainer(folder))
                if typ then return typ end
            end
        end
    end
end
local SPEC_WORDS = {"spectat", "lobby", "waiting", "queue", "intermission", "dead", "eliminat"}
local function specWord(str)
    str = str:lower()
    for _, w in ipairs(SPEC_WORDS) do
        if str:find(w, 1, true) then return true end
    end
    return false
end
local specC = setmetatable({}, {__mode = "k"})
local function specRaw(plr)
    if plr.Team and specWord(plr.Team.Name) then return true end
    local ch = plr.Character
    for _, inst in ipairs({plr, ch}) do
        for k, v in pairs(inst:GetAttributes()) do
            local kl = k:lower()
            if type(v) == "boolean" and v and (kl:find("spectat", 1, true) or kl:find("lobby", 1, true)) then return true end
            if type(v) == "string" and ROLE_KEYS[kl] and specWord(v) then return true end
        end
    end
    return false
end
function isSpectator(plr)
    local now, c, ch = os.clock(), specC[plr], plr.Character
    if c and c.ch == ch and now - c.t < 0.4 then return c.r end
    local r = specRaw(plr)
    if c then c.r, c.t, c.ch = r, now, ch else specC[plr] = {r = r, t = now, ch = ch} end
    return r
end
-- ===== Konteks: role, killer, dan item yang lagi dipakai =====
-- Fitur khusus satu killer/item tidur sendiri kalau ga cocok (hemat CPU). Yang ga ketahuan (kosong) dianggap cocok.
local CTX = {on = true, role = "", killer = "", item = ""}
S.ctx = CTX
local function ctxRefresh()
    local ch = lp.Character
    CTX.role = roleOf(lp) or ""
    local k = ""
    if CTX.role == "killer" then
        for _, a in ipairs({"MorphedKiller", "SelectedKiller"}) do
            local v = (ch and ch:GetAttribute(a)) or lp:GetAttribute(a)
            if type(v) == "string" and v ~= "" then k = v:lower() break end
        end
    end
    CTX.killer = k
    local it = lp:GetAttribute("EquippedItem")
    it = type(it) == "string" and it:lower() or ""
    if it == "" then
        local bp = lp:FindFirstChildOfClass("Backpack")
        for _, root in ipairs({ch, bp}) do
            if root then
                for _, t in ipairs(root:GetChildren()) do
                    if t:IsA("Tool") then it = t.Name:lower() break end
                end
            end
            if it ~= "" then break end
        end
    end
    CTX.item = it
end
-- kind: "dagger" | "tof" (survivor, sesuai item) | "veil" | "stalker" | "hidden" (killer, sesuai killer terpilih)
function S.awake(kind)
    if not CTX.on then return true end
    if kind == "dagger" or kind == "tof" then
        if CTX.role == "killer" then return false end
        if CTX.item == "" then return true end
        return CTX.item:find(kind == "dagger" and "dagger" or "twist", 1, true) ~= nil
    end
    if CTX.role == "survivor" then return false end
    return CTX.killer == "" or CTX.killer:find(kind, 1, true) ~= nil
end
pcall(ctxRefresh)
task.spawn(function()
    while running do
        task.wait(0.4)
        pcall(ctxRefresh)
    end
end)
local MATCH = {
    generator = function(i) return i:IsA("Model") and i.Name:lower() == "generator" end,
    -- Vault tidak memakai nama Window; ditangani khusus lewat child bernama VaultTrigger.
    window    = function(i) return false end,
    hook      = function(i) return i:IsA("Model") and i.Name:lower() == "hook" end,
    pallet    = function(i)
        -- Match behavior from vd_mobile (1).lua: only the game's Pallet variants.
        return (i:IsA("Model") and (i.Name == "Pallet" or i.Name == "Palletwrong"))
    end,
    gate      = function(i)
        if not i:IsA("Model") then return false end
        local n = i.Name:lower()
        return n == "exitlever" or n == "gate" or n == "exit" or n:find("exitgate", 1, true) ~= nil or n:find("exit gate", 1, true) ~= nil or n:find("escape", 1, true) ~= nil
    end,
    -- trap Butcher: Model "BearTrap" (nama dari user 2026-11-29)
    trap      = function(i)
        return i:IsA("Model") and i.Name:lower():find("beartrap", 1, true) ~= nil
    end,
}
found = {}
for cat in pairs(MATCH) do found[cat] = {} end
local function topmost(cat, i)
    local p = i.Parent
    return not (p and p ~= workspace and MATCH[cat](p))
end
local function inCharacter(i)
    local p = i.Parent
    while p and p ~= workspace do
        if Players:GetPlayerFromCharacter(p) then return true end
        p = p.Parent
    end
    return false
end
function classify(i)
    local n = i.Name:lower()
    if not (n:find("generator") or n:find("pallet") or n:find("hook") or n:find("beartrap") or n:find("gate") or n:find("exit") or n:find("escape")) then return end
    for cat, f in pairs(MATCH) do
        if f(i) and topmost(cat, i) and not inCharacter(i) then found[cat][i] = true return end
    end
end
local STATE_KEYS = {
    hooked  = {"hook", "sacrific", "caged"},
    knocked = {"knock", "downed", "isdown", "dying", "crawl", "incap", "carried"},
    chased  = {"chase", "pursu"},
}
local ANIM_KEYS = {
    hooked  = {"hook", "hang"},
    knocked = {"crawl", "knock", "downed", "dying", "incap"},
}
local STATE_ORDER = {"hooked", "knocked", "chased"}
local TAG = {hooked = "HOOK", knocked = "DOWN", injured = "HIT"}
local function hasKey(s, list)
    for _, k in ipairs(list) do
        if s:find(k, 1, true) then return true end
    end
    return false
end
local function mark(text, st)
    if text:find("unhook", 1, true) then return end
    for _, s in ipairs(STATE_ORDER) do
        if hasKey(text, STATE_KEYS[s]) then st[s] = true end
    end
end
local function isStateName(n)
    return n:find("state", 1, true) or n:find("status", 1, true) or n:find("condition", 1, true)
end
local function scanObj(inst, st)
    if not inst then return end
    for k, v in pairs(inst:GetAttributes()) do
        local kl = k:lower()
        if type(v) == "boolean" then
            if v then mark(kl, st) end
        elseif type(v) == "string" and isStateName(kl) then
            mark(v:lower(), st)
        end
    end
    for _, c in ipairs(inst:GetChildren()) do
        if c:IsA("BoolValue") then
            if c.Value then mark(c.Name:lower(), st) end
        elseif c:IsA("StringValue") then
            if isStateName(c.Name:lower()) then mark(c.Value:lower(), st) end
        end
    end
end
local function scanAnims(hum, st)
    local an = hum:FindFirstChildOfClass("Animator")
    if not an then return end
    local ok, tracks = pcall(function() return an:GetPlayingAnimationTracks() end)
    if not ok then return end
    for _, t in ipairs(tracks) do
        local n = t.Name:lower()
        if not n:find("unhook", 1, true) then
            for s, keys in pairs(ANIM_KEYS) do
                if hasKey(n, keys) then st[s] = true end
            end
        end
    end
end
local chaseRP = RaycastParams.new()
chaseRP.FilterType = Enum.RaycastFilterType.Exclude
function getKillers()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if roleOf(p) == "killer" then
            local kc = p.Character
            local kh = kc and kc:FindFirstChild("HumanoidRootPart")
            if kh then list[#list + 1] = {char = kc, hrp = kh} end
        end
    end
    return list
end
local function nearHook(pos)
    local have = false
    for h in pairs(found.hook) do
        if h.Parent then
            have = true
            local ok, d = pcall(function() return (h:GetPivot().Position - pos).Magnitude end)
            if ok and d <= S.hookNear then return true, true end
        end
    end
    return false, have
end
function survivorState(plr, char, hum, hrp, killers)
    local st = {}
    scanObj(plr, st)
    scanObj(char, st)
    scanAnims(hum, st)
    if not st.chased and S.chaseDist > 0 then
        for _, k in ipairs(killers) do
            local delta = hrp.Position - k.hrp.Position
            if delta.Magnitude <= S.chaseDist then
                chaseRP.FilterDescendantsInstances = {k.char, char}
                if not workspace:Raycast(k.hrp.Position, delta, chaseRP) then
                    st.chased = true
                    break
                end
            end
        end
    end
    if st.hooked then
        local near, have = nearHook(hrp.Position)
        if have and not near then st.hooked, st.knocked = nil, true end
    end
    local key = "survivor"
    if st.hooked then key = "hooked"
    elseif st.knocked then key = "knocked"
    elseif hum.Health < hum.MaxHealth - 0.5 then key = "injured" end
    return key, st.chased and true or false
end
espFolder = Instance.new("Folder")
espFolder.Name = "CUQYESP"
attach(espFolder)
pvis, ovis, selfBB = {}, {}, {}
-- Independent pallet ESP ported from vd.lua. It does not depend on the generic object budget.
local vdPalletHighlights = setmetatable({}, {__mode = "k"})
local vdPalletEnabled = false
local function vdIsPallet(obj)
    return obj and (obj:IsA("Model") or obj:IsA("BasePart"))
        and (obj.Name == "Palletwrong" or obj.Name == "Pallet")
end
local function vdRemovePallet(obj)
    local h = vdPalletHighlights[obj]
    if h then pcall(function() h:Destroy() end) end
    vdPalletHighlights[obj] = nil
end
local function vdApplyPallet(obj)
    if not vdIsPallet(obj) or not obj.Parent then return end
    local h = vdPalletHighlights[obj]
    if not h or not h.Parent then
        h = Instance.new("Highlight")
        h.Name = "HANGMA_ObjectESP"
        h.Adornee = obj
        h.FillTransparency = 0.55
        h.OutlineTransparency = 0
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent = obj
        vdPalletHighlights[obj] = h
    end
    h.FillColor = Color3.fromRGB(74, 255, 181)
    h.OutlineColor = Color3.fromRGB(74, 255, 181)
    h.Enabled = vdPalletEnabled
end
local function vdScanPallets()
    if not vdPalletEnabled then return end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if vdIsPallet(obj) then vdApplyPallet(obj) end
    end
end
local function vdSetPallet(enabled)
    vdPalletEnabled = enabled == true
    S.cat.pallet.on = vdPalletEnabled
    if vdPalletEnabled then
        vdScanPallets()
    else
        for obj in pairs(vdPalletHighlights) do vdRemovePallet(obj) end
    end
end
S.setPalletESP = vdSetPallet
track(workspace.DescendantAdded:Connect(function(obj)
    if vdPalletEnabled and vdIsPallet(obj) then vdApplyPallet(obj) end
end))
track(workspace.DescendantRemoving:Connect(function(obj)
    if vdPalletHighlights[obj] then vdRemovePallet(obj) end
end))

-- ESP Vault: hanya menandai obstacle yang benar-benar bisa diloncati.
-- Implementasi mengikuti vd_mobile: Map/**/VaultTrigger -> model parent.
local vaultHighlights = setmetatable({}, {__mode = "k"})
local VAULT_COLOR = Color3.fromRGB(60, 255, 255)
local function vdIsVaultTrigger(obj)
    return obj and obj.Name == "VaultTrigger" and obj:IsA("BasePart")
        and obj.Parent and obj.Parent:IsA("Model")
end
local function vdRemoveVault(model)
    local data = vaultHighlights[model]
    if data then
        for _, o in ipairs({data.highlight, data.box, data.sel}) do
            if o then pcall(function() o:Destroy() end) end
        end
        if data.bottomPart and data.bottomPart.Parent then
            pcall(function()
                local original = data.bottomPart:GetAttribute("CUQY_OrigVaultTransparency")
                if original ~= nil then
                    data.bottomPart.Transparency = original
                    data.bottomPart:SetAttribute("CUQY_OrigVaultTransparency", nil)
                end
            end)
        end
    end
    vaultHighlights[model] = nil
    if found.window then found.window[model] = nil end
end
local function vdApplyVault(trigger)
    if not S.cat.window.on or not vdIsVaultTrigger(trigger) then return end
    local model = trigger.Parent
    if vaultHighlights[model] then return end
    local bottomPart = model:FindFirstChild("Bottom")
    if not bottomPart or not bottomPart:IsA("BasePart") then
        local bestSize = 0
        for _, part in ipairs(model:GetChildren()) do
            if part:IsA("BasePart") and part.Name ~= "VaultTrigger" and part.Name ~= "inviswall" and part.Size.Magnitude > bestSize then
                bestSize, bottomPart = part.Size.Magnitude, part
            end
        end
    end
    if not bottomPart then return end
    if bottomPart:GetAttribute("CUQY_OrigVaultTransparency") == nil then
        bottomPart:SetAttribute("CUQY_OrigVaultTransparency", bottomPart.Transparency)
    end
    if bottomPart.Transparency > 0.5 then bottomPart.Transparency = 0.5 end

    local box = Instance.new("BoxHandleAdornment")
    box.Name = "CUQY_VaultBox"
    box.Adornee = bottomPart
    box.Size = bottomPart.Size
    box.Color3 = VAULT_COLOR
    box.Transparency = 0.3
    box.AlwaysOnTop = true
    box.ZIndex = 5
    box.Parent = bottomPart

    local highlight = Instance.new("Highlight")
    highlight.Name = "CUQY_VaultHighlight"
    highlight.Adornee = model
    highlight.FillColor = VAULT_COLOR
    highlight.FillTransparency = 0.7
    highlight.OutlineColor = VAULT_COLOR
    highlight.OutlineTransparency = 0.1
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = espFolder

    local sel = Instance.new("SelectionBox")
    sel.Name = "CUQY_VaultOutline"
    sel.Adornee = bottomPart
    sel.Color3 = VAULT_COLOR
    sel.LineThickness = 0.04
    sel.SurfaceTransparency = 1
    sel.Transparency = 0
    sel.Visible = true
    sel.Parent = bottomPart

    vaultHighlights[model] = {highlight = highlight, box = box, sel = sel, bottomPart = bottomPart}
    found.window[model] = true
end
local function vdScanVaults()
    if not S.cat.window.on then return end
    local root = workspace:FindFirstChild("Map") or workspace
    for _, obj in ipairs(root:GetDescendants()) do
        if vdIsVaultTrigger(obj) then vdApplyVault(obj) end
    end
end
local function vdSetVault(enabled)
    S.cat.window.on = enabled == true
    if S.cat.window.on then
        vdScanVaults()
    else
        for model in pairs(vaultHighlights) do vdRemoveVault(model) end
    end
end
local vaultScanAt = 0
track(RS.Heartbeat:Connect(function()
    if S.cat.window.on and os.clock() - vaultScanAt >= 3 then
        vaultScanAt = os.clock()
        pcall(vdScanVaults)
    end
end))
S.setVaultESP = vdSetVault
S.vaultClear = function()
    S.cat.window.on = false
    for model in pairs(vaultHighlights) do vdRemoveVault(model) end
end
track(workspace.DescendantAdded:Connect(function(obj)
    if S.cat.window.on and vdIsVaultTrigger(obj) then task.defer(vdApplyVault, obj) end
end))
track(workspace.DescendantRemoving:Connect(function(obj)
    local model = obj:IsA("Model") and obj or obj.Parent
    if model and vaultHighlights[model] then vdRemoveVault(model) end
end))

-- SCP Zombie ESP: mengikuti deteksi vd.lua (nama SCP/SCP angka atau atribut Cured == 3).
local SCP_COLOR = Color3.fromRGB(150, 0, 255)
local scpHighlights = setmetatable({}, {__mode = "k"})
local function vdIsSCP(obj)
    if not obj or not (obj:IsA("Model") or obj:IsA("BasePart")) then return false end
    local n = obj.Name:lower()
    return n:match("^scp%d*$") ~= nil or obj:GetAttribute("Cured") == 3
end
local function vdRemoveSCP(obj)
    local h = scpHighlights[obj]
    if h then pcall(function() h:Destroy() end) end
    scpHighlights[obj] = nil
end
local function vdApplySCP(obj)
    if not vdIsSCP(obj) or not obj.Parent then return end
    local h = scpHighlights[obj]
    if not h or not h.Parent then
        h = Instance.new("Highlight")
        h.Name = "CUQY_SCPZombieESP"
        h.Adornee = obj
        h.FillTransparency = 0.45
        h.OutlineTransparency = 0
        h.FillColor = SCP_COLOR
        h.OutlineColor = SCP_COLOR
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent = espFolder
        scpHighlights[obj] = h
    end
    h.Enabled = S.scpOn == true
end
local function vdScanSCP()
    if not S.scpOn then return end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if vdIsSCP(obj) then vdApplySCP(obj) end
    end
end
local function vdSetSCP(enabled)
    S.scpOn = enabled == true
    if S.scpOn then
        vdScanSCP()
    else
        for obj in pairs(scpHighlights) do vdRemoveSCP(obj) end
    end
end
S.setSCPESP = vdSetSCP
S.scpClear = function()
    S.scpOn = false
    for obj in pairs(scpHighlights) do vdRemoveSCP(obj) end
end
track(workspace.DescendantAdded:Connect(function(obj)
    if S.scpOn and vdIsSCP(obj) then task.defer(vdApplySCP, obj) end
end))
track(workspace.DescendantRemoving:Connect(function(obj)
    if scpHighlights[obj] then vdRemoveSCP(obj) end
end))

local svC = setmetatable({}, {__mode = "k"})
local function makeBB(part, offsetY, h)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(200, h or 24)
    bb.StudsOffset = Vector3.new(0, offsetY, 0)
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.Adornee = part
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.RichText = true
    lbl.TextStrokeTransparency = S.outline and 0.35 or 1
    lbl.Parent = bb
    bb.Parent = espFolder
    return bb, lbl
end
local function setLabel(bb, lbl, text, color, size)
    if lbl.Text ~= text then lbl.Text = text end
    if lbl.TextColor3 ~= color then lbl.TextColor3 = color end
    if lbl.TextSize ~= size then lbl.TextSize = size end
    local en = text ~= ""
    if bb.Enabled ~= en then bb.Enabled = en end
end
function destroyPlayerVis(plr)
    local v = pvis[plr]
    if v then
        pvis[plr] = nil
        if v.hl then pcall(v.hl.Destroy, v.hl) end
        if v.nameBB then pcall(v.nameBB.Destroy, v.nameBB) end
    end
end
function destroyObj(inst)
    local o = ovis[inst]
    if o then
        ovis[inst] = nil
        if o.box then pcall(o.box.Destroy, o.box) end
        if o.nameBB then pcall(o.nameBB.Destroy, o.nameBB) end
        if o.distBB then pcall(o.distBB.Destroy, o.distBB) end
    end
end
local function partOf(inst)
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") and inst.PrimaryPart then return inst.PrimaryPart end
    return inst:FindFirstChildWhichIsA("BasePart", true)
end
local function halfHeight(inst)
    local ok, h = pcall(function()
        if inst:IsA("Model") then return inst:GetExtentsSize().Y end
        return inst.Size.Y
    end)
    return ((ok and h or 4) / 2) + 1.2
end
local function createObj(cat, inst)
    local box = Instance.new("Highlight")
    box.Adornee = inst
    box.FillTransparency = 0.6
    box.OutlineTransparency = 0
    box.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    box.Parent = espFolder
    local part = partOf(inst)
    local o = {cat = cat, box = box, part = part}
    if part then
        local hh = halfHeight(inst)
        o.hh = hh
        if cat == "generator" then
            -- persen di TENGAH generator: offset dunia = pusat bounding box - posisi part
            o.nameBB, o.nameLbl = makeBB(part, 0, 30)
            local okB, cf = pcall(function() return (inst:GetBoundingBox()) end)
            if okB and cf then o.nameBB.StudsOffsetWorldSpace = cf.Position - part.Position end
        else
            o.nameBB, o.nameLbl = makeBB(part, hh)
        end
    end
    ovis[inst] = o
    return o
end
local GEN_PROG_KEYS = {"progress", "percent", "repair", "completion"}
local GEN_DONE_KEYS = {"complete", "finish", "repaired", "fixed", "done", "powered"}
local GEN_SKIP_KEYS = {"max", "speed", "rate", "skill", "time", "count", "player"}
local genCache = setmetatable({}, {__mode = "k"})
local function keyHit(name, list)
    name = name:lower()
    for _, k in ipairs(list) do
        if name:find(k, 1, true) then return true end
    end
    return false
end
local function genScan(inst)
    local c = {at = os.clock()}
    local list = {inst}
    for _, d in ipairs(inst:GetDescendants()) do list[#list + 1] = d end
    for _, o in ipairs(list) do
        for k, v in pairs(o:GetAttributes()) do
            if type(v) == "number" and not c.prog and keyHit(k, GEN_PROG_KEYS) and not keyHit(k, GEN_SKIP_KEYS) then
                c.prog = {o, k}
            elseif type(v) == "boolean" and not c.done and keyHit(k, GEN_DONE_KEYS) then
                c.done = {o, k}
            end
        end
        if o:IsA("NumberValue") or o:IsA("IntValue") then
            if not c.prog and keyHit(o.Name, GEN_PROG_KEYS) and not keyHit(o.Name, GEN_SKIP_KEYS) then c.prog = {o} end
        elseif o:IsA("BoolValue") then
            if not c.done and keyHit(o.Name, GEN_DONE_KEYS) then c.done = {o} end
        end
    end
    return c
end
local function genRead(ref)
    local o, k = ref[1], ref[2]
    if not o.Parent then return nil end
    if k then return o:GetAttribute(k) end
    return o.Value
end
local function genProgress(inst)
    local c = genCache[inst]
    if not c or (not c.prog and not c.done and os.clock() - c.at > 3) then
        c = genScan(inst)
        genCache[inst] = c
    end
    local done, prog = false, nil
    if c.done then
        local v = genRead(c.done)
        if v == nil then genCache[inst] = nil elseif v == true then done = true end
    end
    if c.prog then
        local v = genRead(c.prog)
        if v == nil then
            genCache[inst] = nil
        elseif type(v) == "number" then
            local name = c.prog[2] or c.prog[1].Name
            if c.pct or v > 1 or name:lower():find("percent", 1, true) then c.pct = true v = v / 100 end
            prog = math.clamp(v, 0, 1)
            if prog >= 0.995 then done = true end
        end
    end
    return prog, done
end
local PAL_DOWN_KEYS = {"drop", "fall", "down", "broken", "destroy"}
local palCache = setmetatable({}, {__mode = "k"})
local function palletDownRaw(inst)
    local c = palCache[inst]
    if not c or (not c.ref and os.clock() - c.at > 3) then
        c = {at = os.clock()}
        local list = {inst}
        for _, d in ipairs(inst:GetDescendants()) do list[#list + 1] = d end
        for _, o in ipairs(list) do
            if c.ref then break end
            for k, v in pairs(o:GetAttributes()) do
                if type(v) == "boolean" and keyHit(k, PAL_DOWN_KEYS) then c.ref = {o, k} break end
            end
            if not c.ref and o:IsA("BoolValue") and keyHit(o.Name, PAL_DOWN_KEYS) then c.ref = {o} end
        end
        palCache[inst] = c
    end
    if not c.ref then
        local intact = inst:FindFirstChild("Intact")
        if not intact then return inst:FindFirstChild("Broken") ~= nil end
        local n = 0
        for _, d in ipairs(intact:GetDescendants()) do
            if d:IsA("BasePart") then
                n = n + 1
                if d.Transparency < 0.99 then return false end
            end
        end
        return n > 0
    end
    local v = genRead(c.ref)
    if v == nil then palCache[inst] = nil return false end
    return v == true
end
local palRes = setmetatable({}, {__mode = "k"})
local function palletDown(inst)
    local r, now = palRes[inst], os.clock()
    if r and now - r.t < 1.5 then return r.v end
    local v = palletDownRaw(inst)
    if r then r.v, r.t = v, now else palRes[inst] = {v = v, t = now} end
    return v
end
S.partOf, S.genProgress, S.palletDown = partOf, genProgress, palletDownRaw
local objAt, lobbySince = 0, nil
local ESP_WHITE = Color3.new(1, 1, 1)
local function esc(t)
    return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end
local function rich(t, col)
    return '<font color="#' .. col:ToHex() .. '">' .. esc(t) .. "</font>"
end
local DIST_TXT = {}
local function distTxt(d)
    local t = DIST_TXT[d]
    if not t then
        t = '<font color="#FFFFFF">[' .. d .. "M]</font>"
        DIST_TXT[d] = t
    end
    return t
end
function update()
    local now = os.clock()
    local lc = lp.Character
    local lhrp = lc and lc:FindFirstChild("HumanoidRootPart")
    local maxD = S.maxDist > 0 and S.maxDist or math.huge
    local textMax = S.textDist > 0 and S.textDist or math.huge
    local ts = S.textSize
    local killers = getKillers()
    local lobby = false
    if S.hideSpec then
        local live = false
        for g in pairs(found.generator) do
            if g.Parent and g:IsDescendantOf(workspace) then live = true break end
        end
        local raw = (not live) or isSpectator(lp)
        -- debounce: masuk lobby harus stabil ~1 detik, biar deteksi yang flap ga ngancurin/ngebuat ulang ESP (kedut)
        if raw then lobbySince = lobbySince or now else lobbySince = nil end
        lobby = raw and (now - lobbySince) >= 1
    else
        lobbySince = nil
    end
    S.lobby = lobby
    if lobby then
        for plr in pairs(pvis) do destroyPlayerVis(plr) end
        for inst in pairs(ovis) do destroyObj(inst) end
        if selfBB.bb then selfBB.bb.Enabled = false end
        return
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            local char = plr.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local role = roleOf(plr)
            local alive = hrp and hum and hum.Health > 0 and not (S.hideSpec and isSpectator(plr))
            local key = role
            if alive and role == "survivor" then
                -- scan state (atribut/anim/raycast) itu bagian paling berat -> dicache 0.45 dtk per player
                local sc = svC[plr]
                if not sc or sc.ch ~= char or now - sc.t >= 0.45 then
                    local k = survivorState(plr, char, hum, hrp, killers)
                    if sc then sc.k, sc.t, sc.ch = k, now, char else sc = {k = k, t = now, ch = char} svC[plr] = sc end
                end
                key = sc.k
                if not S.cat[key].on then key = "survivor" end
            end
            if alive and S.cat[key].on then
                local v = pvis[plr]
                if not v or v.char ~= char or not v.hl.Parent then
                    destroyPlayerVis(plr)
                    local hl = Instance.new("Highlight")
                    hl.Adornee = char
                    hl.FillTransparency = 0.6
                    hl.OutlineTransparency = 0
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Parent = espFolder
                    local nbb, nlbl = makeBB(hrp, 3.4)
                    v = {hl = hl, nameBB = nbb, nameLbl = nlbl, char = char}
                    pvis[plr] = v
                end
                local c = S.cat[key].color
                v.baseCol = c
                local vl = S.vlock
                local vk = vl and vl.on and vl.set[plr]
                if vk then c = (vk == "lock") and vl.colLock or vl.colFov end
                if v.hl.FillColor ~= c then v.hl.FillColor = c end
                if v.hl.OutlineColor ~= c then v.hl.OutlineColor = c end
                v.hl.OutlineTransparency = 0
                if key == "killer" then
                    v.hl.FillTransparency = 0.45
                else
                    v.hl.FillTransparency = 0.6
                end
                local dist = lhrp and math.floor((hrp.Position - lhrp.Position).Magnitude)
                -- satu baris: Nama [tag] berwarna + [72M] putih; string rich dicache, cuma dibuat ulang kalau berubah
                local tag = TAG[key]
                local nameTxt = plr.DisplayName .. (tag and (" [" .. tag .. "]") or "") .. (vk == "lock" and " [LOCK]" or "")
                local txt = ""
                if S.names then
                    if v.nk ~= nameTxt or v.nc ~= c then v.nk, v.nc, v.nr = nameTxt, c, rich(nameTxt, c) end
                    txt = v.nr
                end
                if S.dist and dist then txt = txt .. (txt ~= "" and " " or "") .. distTxt(dist) end
                if dist and dist > textMax then txt = "" end
                setLabel(v.nameBB, v.nameLbl, txt, ESP_WHITE, ts)
            else
                destroyPlayerVis(plr)
            end
        end
    end
    for plr in pairs(pvis) do if not plr.Parent then destroyPlayerVis(plr) end end
    local lhum = lc and lc:FindFirstChildOfClass("Humanoid")
    local lvl = 0
    if S.cat.chased.on and lhrp and lhum and lhum.Health > 0 and roleOf(lp) == "survivor" then
        local _, chasedNow = survivorState(lp, lc, lhum, lhrp, killers)
        if chasedNow then
            local base = S.chaseDist > 0 and S.chaseDist or 40
            local dk = math.huge
            for _, k in ipairs(killers) do
                dk = math.min(dk, (lhrp.Position - k.hrp.Position).Magnitude)
            end
            lvl = dk <= base * 0.4 and 3 or (dk <= base * 0.75 and 2 or 1)
        end
    end
    if lvl > 0 then
        if not selfBB.bb or not selfBB.bb.Parent or selfBB.bb.Adornee ~= lhrp then
            if selfBB.bb then pcall(function() selfBB.bb:Destroy() end) end
            selfBB.bb, selfBB.lbl = makeBB(lhrp, 6.6, 44)
        end
        setLabel(selfBB.bb, selfBB.lbl, string.rep("!", lvl), S.chaseCol[lvl], ts + 16)
    elseif selfBB.bb then
        selfBB.bb.Enabled = false
    end
    -- objek: pass berat (GetDescendants/pivot) dibatasi ~1.2x per detik
    if now - objAt < 0.8 then return end
    objAt = now
    local plCount = 0
    for _ in pairs(pvis) do plCount = plCount + 1 end
    local hlBudget = math.max(0, math.min(S.hlMax or 8, 30 - plCount))
    local cand = {}
    for cat, set in pairs(found) do
        local isGen = cat == "generator"
        local enabled = S.cat[cat].on and cat ~= "pallet" and (isGen or cat == "trap" or S.objOn)
        for inst in pairs(set) do
            if not inst:IsDescendantOf(workspace) then
                set[inst] = nil
                destroyObj(inst)
            elseif not enabled then
                destroyObj(inst)
            else
                local dist = lhrp and (inst:GetPivot().Position - lhrp.Position).Magnitude
                if dist and dist > maxD then
                    local o = ovis[inst]
                    if o then
                        o.box.Enabled = false
                        if o.nameBB then o.nameBB.Enabled = false end
                        if o.distBB then o.distBB.Enabled = false end
                    end
                else
                    local prog, done
                    if isGen then prog, done = genProgress(inst) end
                    if (isGen and S.genHideDone and done) or (cat == "pallet" and S.palHideDown and palletDown(inst)) then
                        destroyObj(inst)
                    else
                        local o = ovis[inst] or createObj(cat, inst)
                        local c = S.cat[cat].color
                        if isGen and S.genProgCol and prog then c = c:Lerp(S.genDoneCol, prog) end
                        if o.box.FillColor ~= c then o.box.FillColor, o.box.OutlineColor = c, c end
                        cand[#cand + 1] = {o = o, d = dist or 0}
                        if o.nameBB then
                            local ds = (S.objDist and dist) and ("[%dM]"):format(math.floor(dist)) or nil
                            if isGen then
                                local txt = prog and (math.floor(prog * 100 + 0.5) .. "%") or "GEN"
                                setLabel(o.nameBB, o.nameLbl, txt, c, ts + 4)
                                if ds and not o.distBB and o.part then
                                    o.distBB, o.distLbl = makeBB(o.part, -(o.hh or 3))
                                end
                                if o.distBB then setLabel(o.distBB, o.distLbl, ds or "", ESP_WHITE, ts) end
                            else
                                local txt = S.names and rich(CAT[cat].label, c) or ""
                                if ds then txt = txt .. (txt ~= "" and " " or "") .. rich(ds, ESP_WHITE) end
                                setLabel(o.nameBB, o.nameLbl, txt, ESP_WHITE, ts)
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(cand, function(a, b) return a.d < b.d end)
    for idx, e in ipairs(cand) do
        local en = idx <= hlBudget
        if e.o.box.Enabled ~= en then e.o.box.Enabled = en end
    end
end
S.espRestyle = function()
    local st = S.outline and 0.35 or 1
    for _, v in pairs(pvis) do if v.nameLbl then v.nameLbl.TextStrokeTransparency = st end end
    for _, o in pairs(ovis) do
        if o.nameLbl then o.nameLbl.TextStrokeTransparency = st end
        if o.distLbl then o.distLbl.TextStrokeTransparency = st end
    end
    if selfBB.lbl then selfBB.lbl.TextStrokeTransparency = st end
end
-- cuqy Ror Auto Skill Check implementation (source block, UI removed).
local UIS2 = UIS
local VIM2 = game:GetService("VirtualInputManager")
local GS2 = game:GetService("GuiService")
local PGui2 = pg
local isMob2 = UIS2.TouchEnabled and not UIS2.KeyboardEnabled
local RunService2 = game:GetService("RunService")
local LP2 = lp
local firesignal = firesignal

local AutoSkill = {
    Mode = "Normal", Active = false, HideUI = false, Speed = 1,
    SpeedCharacter = nil, SpeedOriginal = nil,
    LastGR = nil, HasClicked = false, LastLR = nil, LastTick = nil, WasActive = false,
    PerfLastGR = nil, PerfHasClicked = false, PerfLastLR = nil, PerfLastTick = nil, PerfWasActive = false,
}

local function AS_PressSkill()
    if isMob2 then
        local btn = PGui2:FindFirstChild("check", true)
        if btn and btn:IsA("GuiObject") and btn.Visible then
            local pos, size = btn.AbsolutePosition, btn.AbsoluteSize
            local ins = GS2:GetGuiInset()
            local x = pos.X + size.X/2 + ins.X
            local y = pos.Y + size.Y/2 + ins.Y
            pcall(function()
                VIM2:SendTouchEvent(8822, Enum.UserInputState.Begin.Value, x, y)
                task.wait(0.01)
                VIM2:SendTouchEvent(8822, Enum.UserInputState.End.Value, x, y)
            end)
            if firesignal and btn:IsA("GuiButton") then
                pcall(function() firesignal(btn.MouseButton1Click) end)
            end
            return true
        end
    end
    return pcall(function()
        VIM2:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
        task.wait(0.01)
        VIM2:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
    end)
end

local function AS_GetSC()
    for _, gn in ipairs({"SkillCheckPromptGui", "SkillCheckPromptGui-con"}) do
        local root = PGui2:FindFirstChild(gn, true)
        if root then
            local c = root:FindFirstChild("Check", true)
            if c and c.Visible then
                local tp = c:FindFirstChild("TrapPerfect", true)
                local tg = c:FindFirstChild("TrapGoal", true)
                if (tp and tp.Visible) or (tg and tg.Visible) then return nil end
                local l, g = c:FindFirstChild("Line", true), c:FindFirstChild("Goal", true)
                if l and g then return l, g end
            end
        end
    end
end

local function AS_Delta(a, b)
    local d = b - a
    if d > 180 then d = d - 360 end
    if d < -180 then d = d + 360 end
    return d
end

local function AS_Crossed(prev, now, sp, ep)
    local function inside(r)
        if sp > ep then return r >= sp or r <= ep end
        return r >= sp and r <= ep
    end
    if inside(now) then return true end
    if prev == nil then return false end
    local d = AS_Delta(prev, now)
    local steps = math.abs(math.floor(d))
    if steps < 2 then return false end
    local step = d / steps
    for i = 1, steps do
        if inside((prev + step*i) % 360) then return true end
    end
    return false
end

local function AS_Reset()
    AutoSkill.LastGR, AutoSkill.LastLR, AutoSkill.LastTick = nil, nil, nil
    AutoSkill.HasClicked, AutoSkill.WasActive = false, false
    AutoSkill.PerfLastGR, AutoSkill.PerfLastLR, AutoSkill.PerfLastTick = nil, nil, nil
    AutoSkill.PerfHasClicked, AutoSkill.PerfWasActive = false, false
end

local function AS_Normal()
    local l,g = AS_GetSC()
    if not (l and g) then AutoSkill.WasActive=false return end
    local lr,gr,nw = l.Rotation%360,g.Rotation%360,os.clock()
    if not AutoSkill.WasActive then
        AutoSkill.WasActive=true; AutoSkill.HasClicked=false
        AutoSkill.LastGR=gr; AutoSkill.LastLR=lr; AutoSkill.LastTick=nw
        return
    end
    if AutoSkill.LastGR and math.abs(AS_Delta(AutoSkill.LastGR,gr)) > 5 then
        AutoSkill.HasClicked=false; AutoSkill.LastLR=nil; AutoSkill.LastTick=nil
    end
    AutoSkill.LastGR=gr
    if AutoSkill.HasClicked then AutoSkill.LastLR=lr; AutoSkill.LastTick=nw; return end
    if AutoSkill.LastLR and AutoSkill.LastTick then
        local dt=nw-AutoSkill.LastTick
        if dt>0 then
            local ls=AS_Delta(AutoSkill.LastLR,lr)/dt
            local pr=(lr+ls*dt*0)%360
            if AS_Crossed(AutoSkill.LastLR,pr,(gr+104)%360,(gr+109)%360) then
                AutoSkill.HasClicked=true
                task.spawn(function() task.wait(0.03); AS_PressSkill() end)
            end
        end
    end
    AutoSkill.LastLR,AutoSkill.LastTick=lr,nw
end

local function AS_Perfect()
    local l,g=AS_GetSC()
    if not (l and g) then AutoSkill.PerfWasActive=false return end
    local lr,gr,nw=l.Rotation%360,g.Rotation%360,os.clock()
    if not AutoSkill.PerfWasActive then
        AutoSkill.PerfWasActive=true; AutoSkill.PerfHasClicked=false
        AutoSkill.PerfLastGR=gr; AutoSkill.PerfLastLR=lr; AutoSkill.PerfLastTick=nw
        return
    end
    if AutoSkill.PerfLastGR and math.abs(AS_Delta(AutoSkill.PerfLastGR,gr))>5 then
        AutoSkill.PerfHasClicked=false; AutoSkill.PerfLastLR=nil; AutoSkill.PerfLastTick=nil
    end
    AutoSkill.PerfLastGR=gr
    if AutoSkill.PerfHasClicked then AutoSkill.PerfLastLR=lr; AutoSkill.PerfLastTick=nw; return end
    if AutoSkill.PerfLastLR and AutoSkill.PerfLastTick then
        local dt=nw-AutoSkill.PerfLastTick
        if dt>0 then
            local ls=AS_Delta(AutoSkill.PerfLastLR,lr)/dt
            local pr=(lr+ls*dt*0)%360
            if AS_Crossed(AutoSkill.PerfLastLR,pr,(gr+108)%360,(gr+112)%360) then
                AutoSkill.PerfHasClicked=true
                AS_PressSkill()
            end
        end
    end
    AutoSkill.PerfLastLR,AutoSkill.PerfLastTick=lr,nw
end


local function AS_ApplySpeed(enabled)
    local char = LP2.Character
    if enabled and char then
        if AutoSkill.SpeedCharacter ~= char then
            -- Restore the previous character before caching a respawned character.
            if AutoSkill.SpeedCharacter and AutoSkill.SpeedOriginal then
                pcall(function()
                    AutoSkill.SpeedCharacter:SetAttribute("skillcheckspeed", AutoSkill.SpeedOriginal.lower)
                    AutoSkill.SpeedCharacter:SetAttribute("SkillCheckSpeed", AutoSkill.SpeedOriginal.upper)
                end)
            end
            AutoSkill.SpeedCharacter = char
            AutoSkill.SpeedOriginal = {
                lower = char:GetAttribute("skillcheckspeed"),
                upper = char:GetAttribute("SkillCheckSpeed"),
            }
        end
        local speed = math.clamp(tonumber(AutoSkill.Speed) or 1, 0.1, 3)
        if char:GetAttribute("skillcheckspeed") ~= speed then
            pcall(function() char:SetAttribute("skillcheckspeed", speed) end)
        end
        if char:GetAttribute("SkillCheckSpeed") ~= speed then
            pcall(function() char:SetAttribute("SkillCheckSpeed", speed) end)
        end
    elseif AutoSkill.SpeedCharacter then
        local oldChar, oldValues = AutoSkill.SpeedCharacter, AutoSkill.SpeedOriginal
        pcall(function()
            oldChar:SetAttribute("skillcheckspeed", oldValues and oldValues.lower)
            oldChar:SetAttribute("SkillCheckSpeed", oldValues and oldValues.upper)
        end)
        AutoSkill.SpeedCharacter, AutoSkill.SpeedOriginal = nil, nil
    end
end

local function AS_HideUI()
    local hidden = AutoSkill.HideUI
    for _, gn in ipairs({"SkillCheckPromptGui","SkillCheckPromptGui-con"}) do
        local root=PGui2:FindFirstChild(gn,true)
        if root then
            if root:IsA("ScreenGui") then
                root.Enabled = not hidden
            else
                for _, o in ipairs(root:GetDescendants()) do
                    if o:IsA("GuiObject") then o.Visible = not hidden end
                end
            end
        end
    end
end
AutoSkill.Reset = AS_Reset
AutoSkill.ApplySpeed = AS_ApplySpeed
AutoSkill.HideUIApply = AS_HideUI
S.autoSkill = AutoSkill

local AutoSkillConnection = track(RunService2.RenderStepped:Connect(function()
    AS_ApplySpeed(AutoSkill.Active)
    if AutoSkill.Active then
        local mode = AutoSkill.Mode
        local CUQYPUQYState
        pcall(function() CUQYPUQYState = GENV.CUQYPUQYState end)
        if AutoSkill.KingScourge
            and type(CUQYPUQYState) == "table"
            and type(CUQYPUQYState.KillerHasPerk) == "function"
            and CUQYPUQYState.KillerHasPerk("King's Scourge")
            and type(CUQYPUQYState.NearestGenProgress) == "function"
            and CUQYPUQYState.NearestGenProgress() >= 90 then
            mode = "Normal"
        end
        if mode=="Perfect" then AS_Perfect()
        else AS_Normal() end
    else
        AS_Reset()
    end
    AS_HideUI()
end))
function scUnbind()
    pcall(function() if AutoSkillConnection then AutoSkillConnection:Disconnect() end end)
    AS_ApplySpeed(false)
    AutoSkill.HideUI = false
    AS_HideUI()
end

local fbOrig
function fbSave()
    if fbOrig then return end
    local atm = Lighting:FindFirstChildOfClass("Atmosphere")
    fbOrig = {
        Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
        FogStart = Lighting.FogStart, GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient, atm = atm, Density = atm and atm.Density, Haze = atm and atm.Haze,
    }
end
local fbAtm
local FB_AMB = Color3.fromRGB(190, 190, 190)
function fbApply()
    local L = Lighting
    if L.Brightness ~= S.fb.bright then L.Brightness = S.fb.bright end
    if L.ClockTime ~= 14 then L.ClockTime = 14 end
    if L.FogStart ~= 0 then L.FogStart = 0 end
    if L.FogEnd ~= 1e6 then L.FogEnd = 1e6 end
    if L.GlobalShadows then L.GlobalShadows = false end
    if L.Ambient ~= FB_AMB then L.Ambient = FB_AMB end
    if L.OutdoorAmbient ~= FB_AMB then L.OutdoorAmbient = FB_AMB end
    if not (fbAtm and fbAtm.Parent) then fbAtm = L:FindFirstChildOfClass("Atmosphere") end
    if fbAtm then
        if fbAtm.Density ~= 0 then fbAtm.Density = 0 end
        if fbAtm.Haze ~= 0 then fbAtm.Haze = 0 end
    end
end
function fbRestore()
    local o = fbOrig
    if not o then return end
    fbOrig = nil
    pcall(function()
        Lighting.Brightness, Lighting.ClockTime = o.Brightness, o.ClockTime
        Lighting.FogEnd, Lighting.FogStart = o.FogEnd, o.FogStart
        Lighting.GlobalShadows = (not S.al.shadows) and o.GlobalShadows
        Lighting.Ambient, Lighting.OutdoorAmbient = o.Ambient, o.OutdoorAmbient
        if o.atm and o.atm.Parent then o.atm.Density, o.atm.Haze = o.Density, o.Haze end
    end)
end
local shadowOrig
function shadowsSave()
    if shadowOrig ~= nil then return end
    if fbOrig then shadowOrig = fbOrig.GlobalShadows else shadowOrig = Lighting.GlobalShadows end
end
function shadowsRestore()
    if shadowOrig ~= nil then
        if not S.fb.on then Lighting.GlobalShadows = shadowOrig end
        shadowOrig = nil
    end
end
end
local FX = {ParticleEmitter = 1, Trail = 1, Beam = 1, Smoke = 1, Fire = 1, Sparkles = 1}
local fxOff = {}
local function fxKill(i)
    if FX[i.ClassName] and i.Enabled then fxOff[i] = true; i.Enabled = false end
end
local function particlesScan()
    task.spawn(function()
        local d = workspace:GetDescendants()
        for idx, i in ipairs(d) do
            if not running or not S.al.particles then return end
            pcall(fxKill, i)
            if idx % 500 == 0 then task.wait() end
        end
    end)
end
local function particlesRestore()
    for i in pairs(fxOff) do if i.Parent then pcall(function() i.Enabled = true end) end end
    fxOff = {}
end
local postSweep, postRestore, setQuality, Reg, CFG_FILE, loading, dirty, loadConfig, touch, gui, HEAD, PADL, PADR, curSize, curRatio, isOpen, setOpen, applyLayout, tabHolder, content, selectTab, tHome, tKill, tMisc, tSet, curFps, refreshDash, tabList, setSidebar, applyTheme, sideOpen, sideLabels
do
local POST = {BloomEffect = 1, BlurEffect = 1, ColorCorrectionEffect = 1, DepthOfFieldEffect = 1, SunRaysEffect = 1}
local postOff = {}
function postSweep()
    for _, root in ipairs({Lighting, workspace.CurrentCamera}) do
        if root then
            for _, e in ipairs(root:GetChildren()) do
                if POST[e.ClassName] and e.Enabled then postOff[e] = true; e.Enabled = false end
            end
        end
    end
end
function postRestore()
    for e in pairs(postOff) do if e.Parent then pcall(function() e.Enabled = true end) end end
    postOff = {}
end
local origQuality
function setQuality(low)
    pcall(function()
        local r = settings().Rendering
        if low then
            origQuality = origQuality or r.QualityLevel
            r.QualityLevel = Enum.QualityLevel.Level01
        elseif origQuality then
            r.QualityLevel = origQuality
            origQuality = nil
        end
    end)
end
local F_MED, F_BOLD = Enum.Font.GothamMedium, Enum.Font.GothamBold
local T = {
    text = Color3.fromRGB(244, 244, 245), dim = Color3.fromRGB(128, 128, 134),
    stroke = Color3.fromRGB(52, 52, 58), off = Color3.fromRGB(44, 44, 47), btn = Color3.fromRGB(26, 26, 28),
    hov = Color3.fromRGB(40, 40, 44),
    acc0 = Color3.fromRGB(255, 255, 255), acc1 = Color3.fromRGB(168, 168, 174),
    bg0 = Color3.fromRGB(24, 24, 28), bg1 = Color3.fromRGB(10, 10, 13),
    side0 = Color3.fromRGB(18, 18, 21), side1 = Color3.fromRGB(10, 10, 12),
    card0 = Color3.fromRGB(34, 34, 38), card1 = Color3.fromRGB(22, 22, 25),
    sel = Color3.fromRGB(38, 38, 41),
}
T.card = T.card1
local WHITE, INK = Color3.new(1, 1, 1), Color3.fromRGB(12, 12, 12)
T.knobOn, T.knobOff, T.knob = INK, Color3.fromRGB(170, 170, 170), WHITE
T.pill, T.pillText = Color3.fromRGB(240, 240, 242), INK
T.hair0, T.hair1 = Color3.fromRGB(210, 210, 220), Color3.fromRGB(70, 70, 78)
local PALETTE = {
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 255, 120), Color3.fromRGB(255, 50, 50), Color3.fromRGB(0, 170, 255),
    Color3.fromRGB(255, 235, 0), Color3.fromRGB(170, 80, 255), Color3.fromRGB(255, 140, 0), Color3.fromRGB(255, 105, 180),
}
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
-- ===== Tema (gelap/terang) + aksen custom =====
-- CANDKEYS sengaja ga termasuk acc0/acc1 (itu warna literal putih buat track toggle, dipake di mana2 termasuk
-- bukan konteks tema, kalo ikut disapu bakal salah kena).
local CANDKEYS = {"text", "dim", "stroke", "off", "btn", "hov", "bg0", "bg1", "side0", "side1", "card0", "card1", "sel"}
local EXTRAKEYS = {"acc0", "acc1", "knobOn", "knobOff", "knob", "pill", "pillText", "hair0", "hair1"}
local DARK_T = {}
for _, k in ipairs(CANDKEYS) do DARK_T[k] = T[k] end
for _, k in ipairs(EXTRAKEYS) do DARK_T[k] = T[k] end
local LIGHT_T = {
    text = Color3.fromRGB(22, 24, 30), dim = Color3.fromRGB(110, 116, 130), stroke = Color3.fromRGB(196, 201, 212),
    off = Color3.fromRGB(208, 212, 222), btn = Color3.fromRGB(232, 235, 242), hov = Color3.fromRGB(218, 222, 232),
    bg0 = Color3.fromRGB(250, 251, 254), bg1 = Color3.fromRGB(236, 240, 247),
    side0 = Color3.fromRGB(255, 255, 255), side1 = Color3.fromRGB(241, 244, 250),
    card0 = Color3.fromRGB(255, 255, 255), card1 = Color3.fromRGB(246, 248, 252),
    sel = Color3.fromRGB(220, 225, 236),
    acc0 = Color3.fromRGB(20, 20, 24), acc1 = Color3.fromRGB(72, 74, 84),
    knobOn = WHITE, knobOff = Color3.fromRGB(252, 252, 254), knob = Color3.fromRGB(20, 20, 24),
    pill = Color3.fromRGB(20, 22, 28), pillText = WHITE,
    hair0 = WHITE, hair1 = Color3.fromRGB(165, 172, 188),
}
-- level transparansi "kaca": sama buat dua tema (fadeIn nyimpen nilai awal)
local GL = {main = 0.16, side = 0.3, card = 0.4}
local themeReg, gradReg, themeHooks = {}, {}, {}
local curThemeMode = "dark"
local gradDrv
local featIndex, sideHeads = {}, {}
local function indexFeature(card, label, row) featIndex[#featIndex + 1] = {label = label, card = card, row = row} end
local navOrder = 0
local function nextNav() navOrder = navOrder + 1 return navOrder end
local function styleHead(e, open)
    e.l.Visible = open
    e.h.Visible = open or not e.first
    e.h.Size = UDim2.new(1, -12, 0, open and (e.first and 14 or 17) or 7)
end
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do
        o[k] = v
        if typeof(v) == "Color3" and v ~= WHITE then
            for _, tk in ipairs(CANDKEYS) do
                if v == T[tk] then themeReg[#themeReg + 1] = {o, k, tk} break end
            end
        end
    end
    if parent then o.Parent = parent end
    return o
end
local function round(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
local function outline(o, c, th) return new("UIStroke", {Color = c or T.stroke, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o) end
local function keyFor(c, hint)
    if hint then return hint end
    local found
    for _, tk in ipairs(CANDKEYS) do
        if c == T[tk] then found = tk end
    end
    return found
end
local function unreg(o, k)
    for i = #themeReg, 1, -1 do
        local e = themeReg[i]
        if e[1] == o and e[2] == k then table.remove(themeReg, i) end
    end
end
-- ka/kb = nama kunci tema (biar ga ambigu pas warna dua tema kebetulan sama); ta/tb = transparansi gradient (kaca)
local function grad(o, c0, c1, rot, ka, kb, ta, tb)
    local g = new("UIGradient", {Color = ColorSequence.new(c0, c1), Rotation = rot or 0}, o)
    if ta then g.Transparency = NumberSequence.new(ta, tb or ta) end
    local k0, k1 = keyFor(c0, ka), keyFor(c1, kb)
    if k0 or k1 then gradReg[#gradReg + 1] = {g = g, k0 = k0, k1 = k1, c0 = c0, c1 = c1, cur0 = c0, cur1 = c1} end
    return g
end
local function panel(o)
    unreg(o, "BackgroundColor3") -- warna dasar panel = WHITE (dikali gradient), jangan ikut disapu tema
    o.BackgroundColor3 = WHITE
    o.BackgroundTransparency = GL.card
    grad(o, T.card0, T.card1, 90, "card0", "card1")
    return o
end
local function pad(o, l, t, r, b)
    return new("UIPadding", {PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b)}, o)
end
local function vlist(o, gap, dir)
    return new("UIListLayout", {Padding = UDim.new(0, gap or 6), SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = dir or Enum.FillDirection.Vertical}, o)
end
local function mkLabel(parent, txt, size, color, font, align)
    return new("TextLabel", {BackgroundTransparency = 1, Text = txt, TextSize = size or 12, TextColor3 = color or T.text,
        Font = font or F_MED, TextXAlignment = align or LEFT}, parent)
end
local function tw(o, t, p, style, dir)
    TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), p):Play()
end
local fadeIn
do
local origT = setmetatable({}, {__mode = "k"})
fadeIn = function(root, dur)
    local list = {root}
    for _, d in ipairs(root:GetDescendants()) do list[#list + 1] = d end
    for _, o in ipairs(list) do
        local props
        if o:IsA("GuiObject") then
            props = {"BackgroundTransparency"}
            if o:IsA("TextLabel") or o:IsA("TextButton") then props[#props + 1] = "TextTransparency" end
            if o:IsA("ImageLabel") or o:IsA("ImageButton") then props[#props + 1] = "ImageTransparency" end
        elseif o:IsA("UIStroke") then
            props = {"Transparency"}
        end
        if props then
            local rec = origT[o]
            if not rec then
                rec = {}
                for _, k in ipairs(props) do rec[k] = o[k] end
                origT[o] = rec
            end
            local goal = {}
            for _, k in ipairs(props) do
                if rec[k] < 1 then o[k] = 1 goal[k] = rec[k] end
            end
            if next(goal) then tw(o, dur or 0.16, goal) end
        end
    end
end
end
local function hover(btn, normal, over)
    local kn, ko = keyFor(normal), keyFor(over)
    track(btn.MouseEnter:Connect(function() tw(btn, 0.12, {BackgroundColor3 = ko and T[ko] or over}) end))
    track(btn.MouseLeave:Connect(function() tw(btn, 0.15, {BackgroundColor3 = kn and T[kn] or normal}) end))
end
local function esc(s) return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
local function headshot(uid) return "rbxthumb://type=AvatarHeadShot&id=" .. uid .. "&w=150&h=150" end
local avCache = {}
local function setAvatar(img, uid)
    img.Image = avCache[uid] or headshot(uid)
    if avCache[uid] then return end
    task.spawn(function()
        local ok, url = pcall(function()
            return Players:GetUserThumbnailAsync(uid, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if ok and type(url) == "string" and url ~= "" then
            avCache[uid] = url
            if img.Parent then pcall(function() img.Image = url end) end
        end
    end)
end
local function mkAvatar(parent, size, uid, name)
    local f = new("Frame", {Size = UDim2.fromOffset(size, size), BackgroundColor3 = T.btn, BorderSizePixel = 0}, parent)
    round(f, size / 2)
    local ch = mkLabel(f, string.upper(string.sub(name or "?", 1, 1)), math.floor(size * 0.5), T.dim, F_BOLD, CENTER)
    ch.Size = UDim2.new(1, 0, 1, 0)
    local img = new("ImageLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = "", ZIndex = 2}, f)
    round(img, size / 2)
    setAvatar(img, uid)
    return f, img
end
local function draggable(handle, target, onTap)
    local dragging, moved, start, startPos = false, false, nil, nil
    track(handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            start, startPos = i.Position, target.Position
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - start
            if d.Magnitude > 6 then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            if not moved and onTap then onTap() end
        end
    end))
end
local function dragBar(hit, scroll, onX)
    local dragging = false
    track(hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            scroll.ScrollingEnabled = false
            onX(i.Position.X)
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            onX(i.Position.X)
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            scroll.ScrollingEnabled = true
        end
    end))
end
local SHEET = assetOf(SHEET_ID, SHEET_FILE)
local CELL = 64
local SHEET_MAP = {home = {0, 0}, eye = {1, 0}, target = {2, 0}, sliders = {3, 0},
    gear = {0, 1}, xmark = {1, 1}, down = {2, 1}, user = {3, 1}, blade = {0, 2}}
local function mkIcon(parent, name, color, px)
    local box = new("Frame", {Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1}, parent)
    if px and px ~= 16 then new("UIScale", {Scale = px / 16}, box) end
    local cell = SHEET and SHEET_MAP[name]
    if cell then
        local im = new("ImageLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = SHEET,
            ImageRectSize = Vector2.new(CELL, CELL), ImageRectOffset = Vector2.new(cell[1] * CELL, cell[2] * CELL),
            ImageColor3 = color, ScaleType = Enum.ScaleType.Stretch}, box)
        local icon = {box = box}
        function icon:Set(c) im.ImageColor3 = c end
        function icon:Tween(c, t) tw(im, t or 0.18, {ImageColor3 = c}) end
        return icon
    end
    local parts = {}
    local function shape(cx, cy, w, h, rot, circle, ring)
        local f = new("Frame", {Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(cx, cy),
            AnchorPoint = Vector2.new(0.5, 0.5), Rotation = rot or 0, BackgroundColor3 = color, BorderSizePixel = 0}, box)
        if circle then new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, f) end
        if ring then
            f.BackgroundTransparency = 1
            local s = new("UIStroke", {Color = color, Thickness = ring, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, f)
            parts[#parts + 1] = {s = s}
        else
            parts[#parts + 1] = {f = f}
        end
    end
    if name == "home" then
        shape(8, 6, 9, 9, 45)
        shape(8, 12.5, 10, 7)
    elseif name == "eye" then
        shape(8, 8, 13, 7, 0, true, 1.5)
        shape(8, 8, 4, 4, 0, true)
    elseif name == "target" then
        shape(8, 8, 11, 11, 0, true, 1.5)
        shape(8, 8, 4, 4, 0, true)
    elseif name == "sliders" then
        shape(8, 3.5, 14, 1.6)
        shape(8, 8, 14, 1.6)
        shape(8, 12.5, 14, 1.6)
        shape(10.5, 3.5, 4.5, 4.5, 0, true)
        shape(5, 8, 4.5, 4.5, 0, true)
        shape(11, 12.5, 4.5, 4.5, 0, true)
    elseif name == "gear" then
        for k = 0, 7 do
            local a = math.rad(k * 45)
            shape(8 + math.cos(a) * 6, 8 + math.sin(a) * 6, 3, 3.2, k * 45)
        end
        shape(8, 8, 8, 8, 0, true, 2)
    elseif name == "xmark" then
        shape(8, 8, 14, 2, 45)
        shape(8, 8, 14, 2, -45)
    elseif name == "down" then
        shape(5.2, 7, 7.5, 2, 45)
        shape(10.8, 7, 7.5, 2, -45)
    elseif name == "user" then
        shape(8, 4.8, 5.5, 5.5, 0, true)
        shape(8, 12.2, 11, 5.5, 0, true)
    elseif name == "blade" then
        shape(10, 6, 2.2, 9, 45)
        shape(6.8, 9.2, 7, 2, 45)
        shape(4.6, 11.4, 2.2, 4, 45)
    end
    local icon = {box = box}
    function icon:Set(c)
        for _, p in ipairs(parts) do
            if p.s then p.s.Color = c else p.f.BackgroundColor3 = c end
        end
    end
    function icon:Tween(c, t)
        for _, p in ipairs(parts) do
            if p.s then tw(p.s, t or 0.18, {Color = c}) else tw(p.f, t or 0.18, {BackgroundColor3 = c}) end
        end
    end
    return icon
end
S.ui = {theme = "dark", accentOn = false, accent = Color3.fromRGB(255, 60, 60)}
local ACCENT_DEFAULT = S.ui.accent
function applyTheme(mode, skipTween)
    local nt = (mode == "light") and LIGHT_T or DARK_T
    curThemeMode = mode
    S.ui.theme = mode
    for _, k in ipairs(CANDKEYS) do T[k] = nt[k] end
    for _, k in ipairs(EXTRAKEYS) do T[k] = nt[k] end
    T.card = T.card1
    -- buang objek yang udah di-destroy (chip dashboard dibangun ulang terus)
    local live = {}
    for _, e in ipairs(themeReg) do if e[1].Parent then live[#live + 1] = e end end
    themeReg = live
    for _, e in ipairs(themeReg) do
        local o, k, tk = e[1], e[2], e[3]
        if skipTween then pcall(function() o[k] = nt[tk] end) else pcall(function() tw(o, 0.22, {[k] = nt[tk]}) end) end
    end
    -- gradient: TweenService ga bisa nge-tween ColorSequence (dulu gagal diam-diam di pcall), jadi di-lerp manual
    local gl = {}
    for _, e in ipairs(gradReg) do if e.g.Parent then gl[#gl + 1] = e end end
    gradReg = gl
    for _, e in ipairs(gradReg) do
        e.f0, e.f1 = e.cur0, e.cur1
        e.t0 = e.k0 and nt[e.k0] or e.c0
        e.t1 = e.k1 and nt[e.k1] or e.c1
    end
    local function colorOr(value, fallback)
        if typeof(value) == "Color3" then return value end
        if typeof(fallback) == "Color3" then return fallback end
        return Color3.new(1, 1, 1)
    end
    local function setG(a)
        local alpha = tonumber(a) or 1
        alpha = math.clamp(alpha, 0, 1)
        for _, e in ipairs(gradReg) do
            if type(e) == "table" and e.g and e.g.Parent then
                local f0 = colorOr(e.f0, colorOr(e.cur0, colorOr(e.c0, WHITE)))
                local f1 = colorOr(e.f1, colorOr(e.cur1, colorOr(e.c1, WHITE)))
                local t0 = colorOr(e.t0, colorOr(e.c0, f0))
                local t1 = colorOr(e.t1, colorOr(e.c1, f1))
                local c0, c1 = f0:Lerp(t0, alpha), f1:Lerp(t1, alpha)
                e.cur0, e.cur1 = c0, c1
                pcall(function() e.g.Color = ColorSequence.new(c0, c1) end)
            end
        end
    end
    if gradDrv then
        pcall(function() gradDrv.conn:Disconnect() end)
        pcall(function() gradDrv.tween:Cancel() end)
        pcall(function() gradDrv.nv:Destroy() end)
        gradDrv = nil
    end
    if skipTween then
        setG(1)
    else
        local nv = Instance.new("NumberValue")
        local drv = {nv = nv}
        drv.conn = nv.Changed:Connect(setG)
        drv.tween = TS:Create(nv, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = 1})
        gradDrv = drv
        drv.tween.Completed:Connect(function(st)
            if st == Enum.PlaybackState.Completed then setG(1) end
            pcall(function() drv.conn:Disconnect() end)
            pcall(function() nv:Destroy() end)
            if gradDrv == drv then gradDrv = nil end
        end)
        drv.tween:Play()
    end
    for _, fn in ipairs(themeHooks) do pcall(fn) end
    for _, t in ipairs(tabList) do
        if t.subs then
            for _, sb in ipairs(t.subs) do
                tw(sb.btn, 0.18, {BackgroundColor3 = T.pill, TextColor3 = sb.sel and T.pillText or T.dim})
            end
        end
    end
    if selectTab and S.selTab then selectTab(S.selTab) end
end
Reg = {}
S._toggleRegistry = {}
CFG_FILE = "CUQY_config.json"
loading, dirty = true, false
local function saveConfig()
    if not writefile then return end
    local data = {}
    for id, r in pairs(Reg) do
        local ok, value = pcall(r.get)
        if ok and value ~= nil then data[id] = value end
    end
    for id, r in pairs(S._toggleRegistry or {}) do
        local ok, value = pcall(r.get)
        if ok and value ~= nil then data[id] = value end
    end
    data._keybinds = S.keybinds
    pcall(function() writefile(BASE .. CFG_FILE, HttpService:JSONEncode(data)) end)
end
touch = function()
    if loading or dirty then return end
    dirty = true
    task.delay(1.5, function()
        dirty = false
        if running then saveConfig() end
    end)
end
function loadConfig()
    local p = findFile(CFG_FILE)
    if not (p and readfile) then return end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(p)) end)
    if ok and type(data) == "table" then
        for id, v in pairs(data) do
            local r = Reg[id]
            if r then
                pcall(r.set, v)
            elseif S._toggleRegistry and S._toggleRegistry[id] then
                pcall(S._toggleRegistry[id].set, v)
            end
        end
        if type(data._keybinds) == "table" then
            for _, name in ipairs({"AutoParry", "SilentAim", "Moonwalk"}) do
                local key = data._keybinds[name]
                local valid = key == "None"
                if type(key) == "string" and not valid then
                    local okKey, keyCode = pcall(function() return Enum.KeyCode[key] end)
                    valid = okKey and keyCode ~= nil
                end
                if type(key) == "string" and valid then S.keybinds[name] = key end
            end
        end
        if S.refreshKeybindButtons then S.refreshKeybindButtons() end
    end
end
do
gui = Instance.new("ScreenGui")
gui.Name = "CUQYScript"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000
attach(gui)
local ICON = loadLogo()
local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(844, 390)
local SB_MIN, SB_MAX = 52, 176
local SB = SB_MIN
sideOpen = false
HEAD = 40
PADL, PADR = 14, 14
local SIZES = {Kecil = 0.7, Sedang = 0.85, Besar = 1.0, Jumbo = 1.15}
local RATIOS = {["4:3"] = {500, 375}, ["16:10"] = {560, 350}, ["16:9"] = {600, 338}, ["21:9"] = {680, 291}}
curSize, curRatio = "Sedang", "16:9"
local function layoutScale()
    local r = RATIOS[curRatio]
    local c = workspace.CurrentCamera
    local v = c and c.ViewportSize or Vector2.new(844, 390)
    return math.min(SIZES[curSize], (v.X * 0.96) / r[1], (v.Y * 0.94) / r[2])
end
local main = new("Frame", {
    Size = UDim2.fromOffset(RATIOS[curRatio][1], RATIOS[curRatio][2]), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    BackgroundColor3 = WHITE, BackgroundTransparency = GL.main, BorderSizePixel = 0, Visible = false, ClipsDescendants = true, Active = true}, gui)
round(main, 14)
grad(main, T.bg0, T.bg1, 35, "bg0", "bg1", 0, 0.1)
grad(outline(main, WHITE, 1), T.hair0, T.hair1, 45, "hair0", "hair1", 0.3, 0.8)
local uiScale = new("UIScale", {Scale = layoutScale()}, main)
isOpen = false
pcall(function() S.originalMouseBehavior, S.originalMouseIcon = UIS.MouseBehavior, UIS.MouseIconEnabled end)
local function syncCursorToMenu()
    if not UIS.KeyboardEnabled then return end
    pcall(function()
        UIS.MouseBehavior = main.Visible and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
        UIS.MouseIconEnabled = main.Visible
    end)
end
function setOpen(v)
    isOpen = v
    if S.floatButton then S.floatButton.Visible = not v end
    if v then
        main.Visible = true
        syncCursorToMenu()
        uiScale.Scale = layoutScale() * 0.9
        tw(uiScale, 0.28, {Scale = layoutScale()}, Enum.EasingStyle.Back)
    else
        tw(uiScale, 0.12, {Scale = layoutScale() * 0.94})
        task.delay(0.12, function()
            if not isOpen and main then
                main.Visible = false
                syncCursorToMenu()
            end
        end)
    end
end
function applyLayout()
    local r = RATIOS[curRatio]
    local info = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    TS:Create(main, info, {Size = UDim2.fromOffset(r[1], r[2])}):Play()
    TS:Create(uiScale, info, {Scale = isOpen and layoutScale() or layoutScale() * 0.94}):Play()
end
pcall(function()
    track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout))
end)
-- kilau kaca di atas panel (di bawah semua isi)
local sheen = new("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0}, main)
round(sheen, 14)
new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9),
    NumberSequenceKeypoint.new(0.4, 0.97), NumberSequenceKeypoint.new(1, 1)})}, sheen)
sideLabels = {}
-- `side` = pembungkus (clip, lebar = SB). `sideBg` = kaca bulat yang 20px lebih lebar, jadi sudut kanannya ke-clip
-- (ga perlu tambalan sideCover lagi, yang bikin lapisan dobel kalau transparan).
local side = new("Frame", {Size = UDim2.new(0, SB, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true}, main)
local sideBg = new("Frame", {Size = UDim2.new(1, 20, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = GL.side, BorderSizePixel = 0}, side)
round(sideBg, 14)
grad(sideBg, T.side0, T.side1, 90, "side0", "side1", 0, 0.08)
-- garis pemisah nempel di tepi kanan sidebar -> ikut melebar/nyempit otomatis (dulu posisinya ketinggalan di x=52)
local vdiv = new("Frame", {Size = UDim2.new(0, 1, 1, -28), Position = UDim2.new(1, -1, 0, 14), BackgroundColor3 = T.text,
    BackgroundTransparency = 0.86, BorderSizePixel = 0}, side)
new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1)})}, vdiv)
local dragZone = new("Frame", {Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, Active = true}, side)
draggable(dragZone, main)
-- logo tetap di kiri atas (x tetap, ga geser ke tengah pas sidebar dibuka)
if ICON then
    local sideLogo = new("ImageLabel", {Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(SB_MIN / 2, HEAD / 2),
        BackgroundTransparency = 1, Image = ICON, ScaleType = Enum.ScaleType.Fit, ClipsDescendants = true}, side)
    new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, sideLogo)
else
    local j = mkLabel(side, "J", 18, T.text, F_BOLD, CENTER)
    j.Size = UDim2.fromOffset(SB_MIN, HEAD)
end
content = new("Frame", {Size = UDim2.new(1, -SB - 1, 1, 0), Position = UDim2.new(0, SB + 1, 0, 0), BackgroundTransparency = 1}, main)
local sideScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, -(HEAD + 2)), Position = UDim2.fromOffset(0, HEAD + 2),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageTransparency = 0.5,
    AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
    ElasticBehavior = Enum.ElasticBehavior.Always, ScrollingEnabled = true}, side)
new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Center}, sideScroll)
pad(sideScroll, 0, 2, 0, 8)
-- profil Roblox (foto + username)
local prof = new("Frame", {Size = UDim2.new(1, -12, 0, 34), BackgroundColor3 = T.btn, BackgroundTransparency = 0.4,
    BorderSizePixel = 0, LayoutOrder = 1}, sideScroll)
round(prof, 11)
outline(prof, T.stroke, 1)
local pAv = mkAvatar(prof, 26, lp.UserId, lp.DisplayName)
pAv.AnchorPoint = Vector2.new(0, 0.5)
pAv.Position = UDim2.new(0, 7, 0.5, 0)
local pName = mkLabel(prof, lp.DisplayName, 12, T.text, F_BOLD)
pName.Position = UDim2.fromOffset(40, 3); pName.Size = UDim2.new(1, -46, 0, 15)
pName.TextTruncate = Enum.TextTruncate.AtEnd; pName.TextTransparency = 1
local pUser = mkLabel(prof, "@" .. lp.Name, 10, T.dim, F_MED)
pUser.Position = UDim2.fromOffset(40, 17); pUser.Size = UDim2.new(1, -46, 0, 13)
pUser.TextTruncate = Enum.TextTruncate.AtEnd; pUser.TextTransparency = 1
sideLabels[#sideLabels + 1] = pName
sideLabels[#sideLabels + 1] = pUser
tabHolder = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2}, sideScroll)
new("UIListLayout", {Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Center}, tabHolder)
-- tombol panah collapse: nempel di garis pemisah, sejajar logo (kayak referensi)
local collapseBtn = new("TextButton", {Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0, SB, 0, HEAD / 2), BackgroundColor3 = T.btn, BorderSizePixel = 0, Text = "",
    AutoButtonColor = false}, main)
round(collapseBtn, 10)
outline(collapseBtn, T.stroke)
local collapseIc = mkIcon(collapseBtn, "down", T.dim, 10)
collapseIc.box.Position = UDim2.new(0.5, 0, 0.5, 0)
collapseIc.box.Rotation = -90
function setSidebar(open)
    sideOpen = open
    SB = open and SB_MAX or SB_MIN
    local info = Enum.EasingStyle.Quint
    tw(side, 0.3, {Size = UDim2.new(0, SB, 1, 0)}, info)
    tw(content, 0.3, {Size = UDim2.new(1, -SB - 1, 1, 0), Position = UDim2.new(0, SB + 1, 0, 0)}, info)
    tw(collapseBtn, 0.3, {Position = UDim2.new(0, SB, 0, HEAD / 2)}, info)
    collapseIc.box.Rotation = open and 90 or -90
    for _, e in ipairs(sideHeads) do styleHead(e, open) end
    for _, lb in ipairs(sideLabels) do tw(lb, open and 0.26 or 0.14, {TextTransparency = open and 0 or 1}) end
    for _, o in ipairs(tabList) do
        tw(o.ic.box, 0.3, {Position = open and UDim2.new(0, 14, 0.5, 0) or UDim2.new(0, 11, 0.5, 0)}, Enum.EasingStyle.Quint)
    end
end
track(collapseBtn.MouseButton1Click:Connect(function() setSidebar(not sideOpen) end))

local header = new("Frame", {Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, Active = true}, content)
new("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = T.stroke, BackgroundTransparency = 0.5, BorderSizePixel = 0}, header)
local hl = new("Frame", {Size = UDim2.new(1, -150, 1, -1), Position = UDim2.fromOffset(PADL, 0), BackgroundTransparency = 1}, header)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
    VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, hl)
local ttl = mkLabel(hl, "CUQY PUQY REMAKE", 13, T.text, F_BOLD)
ttl.Size = UDim2.fromOffset(0, 20); ttl.AutomaticSize = Enum.AutomaticSize.X; ttl.LayoutOrder = 1
local chip = new("Frame", {Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X,
    BackgroundColor3 = T.sel, BorderSizePixel = 0, LayoutOrder = 2}, hl)
round(chip, 8)
pad(chip, 7, 0, 7, 0)
local ver = mkLabel(chip, "FINAL", 9, T.dim, F_BOLD, CENTER)
ver.Size = UDim2.fromOffset(0, 16); ver.AutomaticSize = Enum.AutomaticSize.X
local closeBtn = new("TextButton", {Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -8, 0.5, -1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, header)
local closeIc = mkIcon(closeBtn, "xmark", T.dim, 12)
closeIc.box.Position = UDim2.new(0.5, 0, 0.5, 0)
track(closeBtn.MouseEnter:Connect(function() closeIc:Tween(T.text, 0.12) end))
track(closeBtn.MouseLeave:Connect(function() closeIc:Tween(T.dim, 0.15) end))
track(closeBtn.MouseButton1Click:Connect(function() setOpen(false) end))
draggable(header, main)
local SOCIAL = assetOf(SOCIAL_ID, SOCIAL_FILE)
local SOC_ORDER = {"hama acog"}
local SOC_RECT = {
    HAMA = {6, 0, 138, 108}, HAMA = {160, 0, 102, 108},
    HAMA = {272, 0, 102, 108}, HAMA = {374, 0, 138, 108},
}
local SOC_TXT = {}
local SOC_W, SOC_H, SOC_STEP = 26, 20, 31
local socRow = new("Frame", {Size = UDim2.fromOffset(#SOC_ORDER * SOC_STEP, 26), AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -38, 0.5, -1), BackgroundTransparency = 1}, header)
for idx, nameKey in ipairs(SOC_ORDER) do
    local hasLink = LINKS[nameKey] ~= nil and LINKS[nameKey] ~= ""
    local b
    if SOCIAL then
        local r = SOC_RECT[nameKey]
        b = new("ImageButton", {Size = UDim2.fromOffset(SOC_W, SOC_H), Position = UDim2.fromOffset((idx - 1) * SOC_STEP, 3),
            BackgroundTransparency = 1, Image = SOCIAL, ImageRectOffset = Vector2.new(r[1], r[2]),
            ImageRectSize = Vector2.new(r[3], r[4]), ScaleType = Enum.ScaleType.Fit,
            ImageColor3 = T.text, ImageTransparency = hasLink and 0.15 or 0.6, AutoButtonColor = false}, socRow)
        if hasLink then
            track(b.MouseEnter:Connect(function() tw(b, 0.1, {ImageTransparency = 0}) end))
            track(b.MouseLeave:Connect(function() tw(b, 0.12, {ImageTransparency = 0.15}) end))
        end
    else
        b = new("TextButton", {Size = UDim2.fromOffset(SOC_W, SOC_H), Position = UDim2.fromOffset((idx - 1) * SOC_STEP, 3),
            BackgroundTransparency = 1, Text = SOC_TXT[nameKey], TextSize = 13, Font = F_BOLD,
            TextColor3 = hasLink and T.text or T.dim, AutoButtonColor = false}, socRow)
    end
    track(b.MouseButton1Click:Connect(function()
        if not hasLink then notify(nameKey, "lol") return end
        local fn = setclipboard or toclipboard
        if fn then pcall(fn, LINKS[nameKey]) notify(nameKey, "Link disalin ke clipboard")
        else notify(nameKey, LINKS[nameKey]) end
    end))
end
local fab
if ICON then
    fab = new("ImageButton", {Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 10, 0.5, -23),
        BackgroundTransparency = 1, Image = ICON, ScaleType = Enum.ScaleType.Fit, AutoButtonColor = false, ClipsDescendants = true}, gui)
    new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, fab)
else
    fab = new("TextButton", {Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 10, 0.5, -23),
        BackgroundTransparency = 1, Text = "J", TextSize = 28, Font = F_BOLD, TextColor3 = WHITE,
        TextStrokeTransparency = 0.4, AutoButtonColor = false}, gui)
end
S.floatButton = fab
fab.Visible = not isOpen
draggable(fab, fab, function() setOpen(not isOpen) end)
end
do
local notifs = {}
local function layoutNotifs()
    for i, n in ipairs(notifs) do
        tw(n, 0.3, {Position = UDim2.new(0.5, 0, 0, 16 + (i - 1) * 48)}, Enum.EasingStyle.Quint)
    end
end
notify = function(t, c)
    local f = new("Frame", {Size = UDim2.fromOffset(240, 42), AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, -56), BackgroundColor3 = T.card, BorderSizePixel = 0}, gui)
    round(f, 12)
    panel(f)
    outline(f, T.stroke, 1)
    local a = mkLabel(f, t, 12, T.text, F_BOLD)
    a.Position = UDim2.fromOffset(14, 5); a.Size = UDim2.new(1, -28, 0, 16)
    local b = mkLabel(f, c or "", 11, T.dim)
    b.Position = UDim2.fromOffset(14, 22); b.Size = UDim2.new(1, -28, 0, 14)
    b.TextTruncate = Enum.TextTruncate.AtEnd
    notifs[#notifs + 1] = f
    layoutNotifs()
    task.delay(2.3, function()
        local idx = table.find(notifs, f)
        if idx then table.remove(notifs, idx) end
        if f.Parent then tw(f, 0.25, {Position = UDim2.new(0.5, 0, 0, -56)}, Enum.EasingStyle.Quint, Enum.EasingDirection.In) end
        layoutNotifs()
        task.wait(0.3)
        pcall(function() f:Destroy() end)
    end)
end
end
local Tab, Card = {}, {}
Tab.__index = Tab
Card.__index = Card
tabList = {}
S.tabList = tabList
function selectTab(t)
    S.selTab = t
    local accentC = S.ui.accentOn and S.ui.accent or T.text
    for _, o in ipairs(tabList) do
        local sel = (o == t)
        o.sel = sel
        if sel and not o.page.Visible then
            o.page.Position = UDim2.fromOffset(0, HEAD + 10)
            o.page.Visible = true
            tw(o.page, 0.3, {Position = UDim2.fromOffset(0, HEAD)}, Enum.EasingStyle.Quint)
        elseif not sel then
            o.page.Visible = false
        end
        tw(o.btn, 0.18, {BackgroundTransparency = sel and 0.1 or 1})
        o.ic:Tween(sel and accentC or T.dim, 0.18)
        tw(o.bar, 0.24, {
            BackgroundColor3 = accentC,
            BackgroundTransparency = sel and 0 or 1,
            Size = sel and UDim2.fromOffset(3, 18) or UDim2.fromOffset(3, 6),
            Position = sel and UDim2.new(0, -6, 0.5, -9) or UDim2.new(0, -6, 0.5, -3),
        }, Enum.EasingStyle.Quint)
    end
end
local function addTab(name, iconKey, single)
    local btn = new("TextButton", {Size = UDim2.new(1, -12, 0, 27), BackgroundColor3 = T.sel, BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, LayoutOrder = nextNav(), ClipsDescendants = true}, tabHolder)
    round(btn, 11)
    local ic = mkIcon(btn, iconKey, T.dim, 18)
    ic.box.AnchorPoint = Vector2.new(0, 0.5)
    ic.box.Position = sideOpen and UDim2.new(0, 14, 0.5, 0) or UDim2.new(0, 11, 0.5, 0)
    local lb2 = mkLabel(btn, name, 12, T.dim, F_MED)
    lb2.Position = UDim2.new(0, 42, 0.5, -7)
    lb2.Size = UDim2.new(1, -50, 0, 14)
    lb2.TextTransparency = 1
    lb2.TextTruncate = Enum.TextTruncate.AtEnd
    sideLabels[#sideLabels + 1] = lb2
    local bar = new("Frame", {Size = UDim2.fromOffset(3, 6), Position = UDim2.new(0, -6, 0.5, -3),
        BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0}, btn)
    round(bar, 2)
    local page = new("Frame", {Size = UDim2.new(1, 0, 1, -HEAD), Position = UDim2.fromOffset(0, HEAD),
        BackgroundTransparency = 1, Visible = false}, content)
    local pIc = mkIcon(page, iconKey, T.text, 16)
    pIc.box.Position = UDim2.fromOffset(PADL + 8, 17)
    local pLb = mkLabel(page, name, 14, T.text, F_BOLD)
    pLb.Position = UDim2.fromOffset(PADL + 24, 2); pLb.Size = UDim2.new(1, -PADL - 24, 0, 30)
    local scroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 34),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = Color3.fromRGB(70, 70, 74),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new()}, page)
    pad(scroll, 0, 2, 0, 14)
    -- lebar & posisi eksplisit: kiri/kanan sama-sama PADL/PADR (dulu UIPadding kiri bikin kolom kanan kepotong)
    local cols = new("Frame", {Size = UDim2.new(1, -(PADL + PADR), 0, 0), Position = UDim2.fromOffset(PADL, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, scroll)
    local colList = {}
    if single then
        vlist(cols, 0)
        local c1 = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, cols)
        vlist(c1, 8)
        colList = {c1}
    else
        vlist(cols, 8, Enum.FillDirection.Horizontal)
        local c1 = new("Frame", {Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1}, cols)
        vlist(c1, 10)
        local c2 = new("Frame", {Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2}, cols)
        vlist(c2, 10)
        colList = {c1, c2}
    end
    local t = setmetatable({name = name, btn = btn, ic = ic, lb2 = lb2, bar = bar, page = page, scroll = scroll,
        cols = colList, nextCol = 1, load = {0, 0}}, Tab)
    tabList[#tabList + 1] = t
    track(btn.MouseButton1Click:Connect(function() selectTab(t) end))
    track(btn.MouseEnter:Connect(function() if not t.sel then tw(btn, 0.12, {BackgroundTransparency = 0.6}) end end))
    track(btn.MouseLeave:Connect(function() if not t.sel then tw(btn, 0.15, {BackgroundTransparency = 1}) end end))
    return t
end
local function sectionLabel(parent, text, order)
    local l = mkLabel(parent, string.upper(text), 10, T.dim, F_BOLD)
    l.Size = UDim2.new(1, 0, 0, 14)
    l.LayoutOrder = order or 1
    l.TextTruncate = Enum.TextTruncate.AtEnd
    new("UIPadding", {PaddingLeft = UDim.new(0, 4)}, l)
    return l
end
function Tab:Group(titleText, col)
    -- grup diarahin ke sub-tab lewat self.route[judul]; kolom dipilih otomatis (yang paling sepi), argumen `col` diabaikan
    local rt = self.route and (self.route[titleText] or self.route.default)
    if rt then return rt:Group(titleText, col) end
    self.load = self.load or {0, 0}
    if #self.cols == 1 then col = 1 else col = (self.load[1] <= self.load[2]) and 1 or 2 end
    self.load[col] = self.load[col] + 1.5
    local holder = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1}, self.cols[col])
    vlist(holder, 7)
    sectionLabel(holder, titleText, 1)
    local card = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = T.card, BorderSizePixel = 0, LayoutOrder = 2}, holder)
    round(card, 12)
    panel(card)
    outline(card)
    pad(card, 12, 12, 12, 12)
    vlist(card, 9)
    return setmetatable({body = card, tab = self, order = 0, col = col, title = titleText}, Card)
end
function Tab:SelectSub(sub)
    for _, o in ipairs(self.subs) do
        local sel = (o == sub)
        o.sel = sel
        if sel and not o.frame.Visible then
            o.frame.Position = UDim2.fromOffset(PADL, 10)
            o.frame.Visible = true
            tw(o.frame, 0.28, {Position = UDim2.fromOffset(PADL, 0)}, Enum.EasingStyle.Quint)
        elseif not sel then
            o.frame.Visible = false
        end
        tw(o.btn, 0.18, {BackgroundTransparency = sel and 0 or 1, BackgroundColor3 = T.pill, TextColor3 = sel and T.pillText or T.dim})
    end
    self.scroll.CanvasPosition = Vector2.new(0, 0)
end
function Tab:Sub(name)
    if not self.subs then
        self.subs = {}
        self.cols[1].Parent.Visible = false
        self.strip = new("Frame", {Size = UDim2.new(1, -PADL, 0, 26), Position = UDim2.fromOffset(PADL, 34), BackgroundTransparency = 1}, self.page)
        vlist(self.strip, 6, Enum.FillDirection.Horizontal)
        self.scroll.Position = UDim2.fromOffset(0, 66)
        self.scroll.Size = UDim2.new(1, 0, 1, -66)
    end
    local frame = new("Frame", {Size = UDim2.new(1, -(PADL + PADR), 0, 0), Position = UDim2.fromOffset(PADL, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false}, self.scroll)
    vlist(frame, 8, Enum.FillDirection.Horizontal)
    local c1 = new("Frame", {Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1}, frame)
    vlist(c1, 10)
    local c2 = new("Frame", {Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2}, frame)
    vlist(c2, 10)
    local btn = new("TextButton", {Size = UDim2.fromOffset(#name * 7 + 24, 24), BackgroundColor3 = T.pill, BackgroundTransparency = 1,
        Text = name, TextSize = 12, Font = F_BOLD, TextColor3 = T.dim, AutoButtonColor = false, LayoutOrder = #self.subs + 1}, self.strip)
    round(btn, 12)
    local sub = setmetatable({name = name, parentTab = self, cols = {c1, c2}, nextCol = 1, load = {0, 0}, frame = frame, btn = btn, scroll = self.scroll}, Tab)
    self.subs[#self.subs + 1] = sub
    local owner = self
    track(btn.MouseButton1Click:Connect(function() owner:SelectSub(sub) end))
    track(btn.MouseEnter:Connect(function() if not sub.sel then tw(btn, 0.12, {BackgroundTransparency = 0.9}) end end))
    track(btn.MouseLeave:Connect(function() if not sub.sel then tw(btn, 0.15, {BackgroundTransparency = 1}) end end))
    if #self.subs == 1 then self:SelectSub(sub) end
    return sub
end
function Card:nextOrder()
    local t = self.tab
    if t and t.load and self.col then t.load[self.col] = t.load[self.col] + 1 end
    self.order = self.order + 2
    return self.order
end
function Card:Toggle(id, txt, default, cb, color)
    local o = self:nextOrder()
    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = o}, self.body)
    indexFeature(self, txt, row)
    local lb = mkLabel(row, txt, 12, T.text)
    lb.Size = UDim2.new(1, color and -78 or -50, 1, 0)
    lb.TextTruncate = Enum.TextTruncate.AtEnd
    local state = default
    local sw = new("Frame", {Size = UDim2.fromOffset(38, 22), Position = UDim2.new(1, -38, 0.5, -11),
        BackgroundColor3 = WHITE, BorderSizePixel = 0}, row)
    round(sw, 11)
    local swg = grad(sw, T.acc0, T.acc1, 0, "acc0", "acc1")
    local knob = new("Frame", {Size = UDim2.fromOffset(16, 16),
        Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
        BackgroundColor3 = WHITE, BorderSizePixel = 0}, sw)
    round(knob, 8)
    local function paint()
        sw.BackgroundColor3 = state and WHITE or T.off
        swg.Enabled = state
        knob.BackgroundColor3 = state and T.knobOn or T.knobOff
    end
    paint()
    themeHooks[#themeHooks + 1] = paint
    local hit = new("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 2}, row)
    local function set(v, silent)
        state = v and true or false
        swg.Enabled = state
        tw(sw, 0.22, {BackgroundColor3 = state and WHITE or T.off}, Enum.EasingStyle.Quint)
        tw(knob, 0.22, {
            Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
            BackgroundColor3 = state and T.knobOn or T.knobOff,
        }, Enum.EasingStyle.Quint)
        if not silent then cb(state) touch() end
    end
    track(hit.MouseButton1Click:Connect(function() set(not state) end))
    Reg[id] = {get = function() return state end, set = function(v) set(v) end}
    S._toggleRegistry[id] = {get = function() return state end, set = function(v) set(v) end}
    if color then
        local col = color.default
        local dot = new("TextButton", {Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -64, 0.5, -8),
            BackgroundColor3 = col, Text = "", ZIndex = 3, AutoButtonColor = false}, row)
        round(dot, 8)
        outline(dot, Color3.fromRGB(110, 110, 120))
        local pop = new("Frame", {Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = T.btn, Visible = false,
            BorderSizePixel = 0, LayoutOrder = o + 1}, self.body)
        round(pop, 8)
        local function setColor(c, silent)
            col = c
            dot.BackgroundColor3 = c
            if not silent then color.cb(c) touch() end
        end
        for i, pc in ipairs(PALETTE) do
            local s = new("TextButton", {Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(6 + (i - 1) * 22, 6),
                BackgroundColor3 = pc, Text = "", AutoButtonColor = false}, pop)
            round(s, 9)
            track(s.MouseButton1Click:Connect(function() setColor(pc) end))
        end
        local hue = new("Frame", {Size = UDim2.new(1, -12, 0, 14), Position = UDim2.fromOffset(6, 32),
            BackgroundColor3 = WHITE, BorderSizePixel = 0}, pop)
        round(hue, 7)
        new("UIGradient", {Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)), ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
            ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)), ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
            ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)), ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1))})}, hue)
        local hueHit = new("TextButton", {Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 0.5, -13),
            BackgroundTransparency = 1, Text = "", ZIndex = 2}, hue)
        dragBar(hueHit, self.tab.scroll, function(x)
            local p = math.clamp((x - hue.AbsolutePosition.X) / hue.AbsoluteSize.X, 0, 1)
            setColor(Color3.fromHSV(p, 1, 1))
        end)
        track(dot.MouseButton1Click:Connect(function()
            pop.Visible = not pop.Visible
            if pop.Visible then fadeIn(pop, 0.18) end
        end))
        Reg[color.id] = {
            get = function() return {math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5)} end,
            set = function(v) if type(v) == "table" and #v == 3 then setColor(Color3.fromRGB(v[1], v[2], v[3])) end end,
        }
    end
end
function Card:Slider(id, txt, min, max, default, step, cb, suffix)
    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = self:nextOrder()}, self.body)
    indexFeature(self, txt, row)
    local lb = mkLabel(row, txt, 12, T.text)
    lb.Size = UDim2.new(1, -64, 0, 16)
    lb.TextTruncate = Enum.TextTruncate.AtEnd
    local val = mkLabel(row, "", 12, T.dim, F_MED, RIGHT)
    val.Size = UDim2.fromOffset(60, 16); val.Position = UDim2.new(1, -60, 0, 0)
    local bar = new("Frame", {Size = UDim2.new(1, 0, 0, 4), Position = UDim2.fromOffset(0, 29), BackgroundColor3 = T.off, BorderSizePixel = 0}, row)
    round(bar, 2)
    local fill = new("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0}, bar)
    round(fill, 2)
    grad(fill, T.acc0, T.acc1, 0, "acc0", "acc1")
    local knob = new("Frame", {Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = WHITE, BorderSizePixel = 0}, bar)
    new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, knob)
    themeHooks[#themeHooks + 1] = function() knob.BackgroundColor3 = T.knob end
    local hit = new("TextButton", {Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 16), BackgroundTransparency = 1, Text = "", ZIndex = 2}, row)
    local value = default
    local function render(instant)
        local p = (value - min) / (max - min)
        if instant then
            fill.Size = UDim2.new(p, 0, 1, 0)
            knob.Position = UDim2.new(p, 0, 0.5, 0)
        else
            tw(fill, 0.09, {Size = UDim2.new(p, 0, 1, 0)})
            tw(knob, 0.09, {Position = UDim2.new(p, 0, 0.5, 0)})
        end
        val.Text = tostring(value) .. (suffix or "")
    end
    local function set(v, silent)
        v = math.clamp(min + math.floor((v - min) / step + 0.5) * step, min, max)
        if v == value and not silent then return end
        value = v
        render()
        if not silent then cb(v) touch() end
    end
    render(true)
    dragBar(hit, self.tab.scroll, function(x)
        local p = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        set(min + p * (max - min))
    end)
    track(hit.MouseEnter:Connect(function() tw(knob, 0.12, {Size = UDim2.fromOffset(18, 18)}, Enum.EasingStyle.Quint) end))
    track(hit.MouseLeave:Connect(function() tw(knob, 0.16, {Size = UDim2.fromOffset(14, 14)}, Enum.EasingStyle.Quint) end))
    Reg[id] = {get = function() return value end, set = function(v) if type(v) == "number" then set(v) end end}
end
function Card:Dropdown(id, txt, values, default, cb)
    local o = self:nextOrder()
    local row = new("TextButton", {Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.btn, Text = "",
        AutoButtonColor = false, LayoutOrder = o}, self.body)
    round(row, 9)
    indexFeature(self, txt, row)
    hover(row, T.btn, T.off)
    local lb = mkLabel(row, txt, 12, T.dim)
    lb.Position = UDim2.fromOffset(10, 0); lb.Size = UDim2.new(0.4, -10, 1, 0)
    local cur = mkLabel(row, default, 12, T.text, F_BOLD, RIGHT)
    cur.Size = UDim2.new(0.6, -28, 1, 0); cur.Position = UDim2.new(0.4, 0, 0, 0)
    cur.TextTruncate = Enum.TextTruncate.AtEnd
    lb.TextTruncate = Enum.TextTruncate.AtEnd
    local arrow = mkIcon(row, "down", T.dim, 9)
    arrow.box.Position = UDim2.new(1, -14, 0.5, 0)
    local lst = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.btn,
        Visible = false, BorderSizePixel = 0, LayoutOrder = o + 1}, self.body)
    round(lst, 9)
    pad(lst, 4, 4, 4, 4)
    vlist(lst, 2)
    local value = default
    local function set(v, silent)
        value = v
        cur.Text = v
        lst.Visible = false
        tw(arrow.box, 0.15, {Rotation = 0})
        if not silent then cb(v) touch() end
    end
    for _, v in ipairs(values) do
        local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = v, TextColor3 = T.text,
            Font = F_MED, TextSize = 12, AutoButtonColor = false}, lst)
        round(b, 7)
        track(b.MouseEnter:Connect(function() tw(b, 0.1, {BackgroundTransparency = 0.88, BackgroundColor3 = T.text}) end))
        track(b.MouseLeave:Connect(function() tw(b, 0.12, {BackgroundTransparency = 1}) end))
        track(b.MouseButton1Click:Connect(function() set(v) end))
    end
    track(row.MouseButton1Click:Connect(function()
        lst.Visible = not lst.Visible
        tw(arrow.box, 0.2, {Rotation = lst.Visible and 180 or 0}, Enum.EasingStyle.Quint)
        if lst.Visible then fadeIn(lst, 0.2) end
    end))
    Reg[id] = {get = function() return value end, set = function(v) if table.find(values, v) then set(v) end end}
end
function Card:Button(txt, cb)
    local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.btn, Text = txt, TextColor3 = T.text,
        Font = F_MED, TextSize = 12, AutoButtonColor = false, LayoutOrder = self:nextOrder()}, self.body)
    round(b, 9)
    outline(b, T.stroke, 1)
    indexFeature(self, txt, b)
    b.TextScaled = true -- teks ngecilin sendiri biar muat di layar sempit (4:3)
    new("UITextSizeConstraint", {MaxTextSize = 12, MinTextSize = 8}, b)
    pad(b, 8, 0, 8, 0)
    hover(b, T.btn, T.hov)
    track(b.MouseButton1Down:Connect(function() tw(b, 0.08, {BackgroundColor3 = T.off}) end))
    track(b.MouseButton1Up:Connect(function() tw(b, 0.14, {BackgroundColor3 = T.hov}) end))
    track(b.MouseButton1Click:Connect(function() cb() end))
    return b
end
function Card:Label(txt)
    local l = mkLabel(self.body, txt, 11, T.dim)
    l.Size = UDim2.new(1, 0, 0, 0)
    l.AutomaticSize = Enum.AutomaticSize.Y
    l.TextWrapped = true
    l.TextYAlignment = Enum.TextYAlignment.Top
    l.LayoutOrder = self:nextOrder()
    return l
end
local KEYBIND_LABELS = {AutoParry = "Auto Parry", SilentAim = "Silent Aim TOF", Moonwalk = "Moonwalk"}
local function keybindDisplay(name)
    return tostring((S.keybinds and S.keybinds[name]) or "None")
end
S.refreshKeybindButtons = function()
    for name, button in pairs(S.keybindButtons or {}) do
        if button and button.Parent then button.Text = "PC keybind — " .. KEYBIND_LABELS[name] .. ": " .. keybindDisplay(name) end
    end
end
local function addPCKeybind(card, name)
    local button
    button = card:Button("PC keybind — " .. KEYBIND_LABELS[name] .. ": " .. keybindDisplay(name), function()
        S.keybindCapture = name
        if button and button.Parent then button.Text = "Tekan tombol untuk " .. KEYBIND_LABELS[name] .. " (Esc = kosong)" end
    end)
    S.keybindButtons[name] = button
    return button
end
local function sideHeader(text, first)
    local h = new("Frame", {Size = UDim2.new(1, -12, 0, first and 14 or 17), BackgroundTransparency = 1, LayoutOrder = nextNav()}, tabHolder)
    if not first then
        new("Frame", {Size = UDim2.new(1, -4, 0, 1), Position = UDim2.fromOffset(2, 1), BackgroundColor3 = T.stroke,
            BackgroundTransparency = 0.4, BorderSizePixel = 0}, h)
    end
    local l = mkLabel(h, string.upper(text), 9, T.dim, F_BOLD, LEFT)
    l.Size = UDim2.new(1, -8, 0, 12)
    l.Position = UDim2.fromOffset(8, first and 1 or 4)
    local e = {h = h, l = l, first = first}
    sideHeads[#sideHeads + 1] = e
    styleHead(e, sideOpen)
    return h
end
sideHeader("Menu", true)
tHome = addTab("Dashboard", "home", true)
local tSurv = addTab("Survivor", "user")
tKill = addTab("Killer", "blade")
sideHeader("Tools")
local tESP = addTab("ESP", "eye")
tMisc = addTab("Misc", "sliders")
sideHeader("General")
tSet = addTab("Settings", "gear")
local kB
do
    local sA, sC, sM = tSurv:Sub("Auto"), tSurv:Sub("Combat"), tSurv:Sub("Gerak")
    tSurv.route = {
        ["Auto skill check"] = sA, ["Auto Play (survivor)"] = sA,
        ["Auto parry (Dagger)"] = sC, ["Silent Aim TOF"] = sC, ["Pistol kalibrasi (lanjutan)"] = sC,
        ["Movement"] = sM, default = sA,
    }
    local kV, kC, kI = tKill:Sub("Veil"), tKill:Sub("Combat"), tKill:Sub("Info")
    kB = tKill:Sub("Butcher")
    tKill.route = {
        ["Silent Veil (tombak)"] = kV, ["Veil lock"] = kV, ["Veil kalibrasi (lanjutan)"] = kV,
        ["Silent Butcher"] = kB, ["Silent Aim Butcher"] = kB,
        ["Killer extras"] = kC,
        ["Prediksi killer berikutnya"] = kI, default = kC,
    }
    local mV, mP, mF = tMisc:Sub("View"), tMisc:Sub("Performa"), tMisc:Sub("Fun")
    tMisc.route = {
        ["View"] = mV, ["Fullbright"] = mV, ["Crosshair custom"] = mV,
        ["Anti lag: efek"] = mP, ["Anti lag: map"] = mP,
        ["Fun menu"] = mF, ["Speed boost"] = mF,
        default = mV,
    }
end
do
local homeCol = tHome.cols[1]
local selectedUid = lp.UserId
curFps = 0
local chipSig = ""
local avatarTag = {}
local wel = new("Frame", {Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = T.card, BorderSizePixel = 0, LayoutOrder = 1}, homeCol)
round(wel, 12)
panel(wel)
outline(wel)
local wTitle = mkLabel(wel, ("Welcome back, %s!"):format(lp.DisplayName), 15, T.text, F_BOLD)
wTitle.Position = UDim2.fromOffset(12, 12); wTitle.Size = UDim2.new(1, -78, 0, 18)
wTitle.TextTruncate = Enum.TextTruncate.AtEnd
local wSub = mkLabel(wel, "", 11, T.dim)
wSub.Position = UDim2.fromOffset(12, 34); wSub.Size = UDim2.new(1, -78, 0, 16)
wSub.TextTruncate = Enum.TextTruncate.AtEnd
local ring = new("Frame", {Size = UDim2.fromOffset(44, 44), AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -12, 0.5, 0), BackgroundTransparency = 1}, wel)
round(ring, 22)
outline(ring, T.text, 1.5)
local wAvF = mkAvatar(ring, 36, lp.UserId, lp.DisplayName)
wAvF.Position = UDim2.fromOffset(4, 4)
sectionLabel(homeCol, "Player statistics", 2)
local chipScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
    ScrollingDirection = Enum.ScrollingDirection.X, LayoutOrder = 3}, homeCol)
vlist(chipScroll, 6, Enum.FillDirection.Horizontal)
local det = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.card,
    BorderSizePixel = 0, LayoutOrder = 4}, homeCol)
round(det, 12)
panel(det)
outline(det)
pad(det, 12, 10, 12, 12)
vlist(det, 8)
local dh = new("Frame", {Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = 1}, det)
local dAvF, dAva = mkAvatar(dh, 22, lp.UserId, lp.DisplayName)
dAvF.Position = UDim2.fromOffset(0, 1)
local dName = mkLabel(dh, "", 12, T.text, F_BOLD)
dName.Position = UDim2.fromOffset(30, 0); dName.Size = UDim2.new(1, -30, 1, 0)
dName.TextTruncate = Enum.TextTruncate.AtEnd
new("Frame", {Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.stroke, BorderSizePixel = 0, LayoutOrder = 2}, det)
local function statGrid(parent, order, rows)
    local g = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        LayoutOrder = order}, parent)
    new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder}, g)
    local out = {}
    for ci = 1, 2 do
        local c = new("Frame", {Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = ci}, g)
        vlist(c, 5)
        out[ci] = {}
        for r = 1, rows do
            local l = new("TextLabel", {Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "", TextSize = 12,
                Font = F_MED, TextColor3 = T.text, TextXAlignment = LEFT, RichText = true, LayoutOrder = r}, c)
            l.TextTruncate = Enum.TextTruncate.AtEnd
            out[ci][r] = l
        end
    end
    return out
end
local function setStat(l, name, value, color)
    l.Text = ('<font color="#%s">%s:</font> <font color="#%s"><b>%s</b></font>'):format(
        T.dim:ToHex(), esc(name), (color or T.text):ToHex(), esc(value))
end
local dGrid = statGrid(det, 3, 6)
local STAT_ORDER = {"Level", "EXP", "Screws", "Gears", "KillerChance", "Ornaments", "PassExp", "PassClaimed"}
local function fmt(v)
    if type(v) ~= "number" then return tostring(v) end
    local s = ("%.0f"):format(math.floor(math.abs(v))):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return v < 0 and ("-" .. s) or s
end
local function collectStats(plr)
    local list, seen = {}, {}
    local function add(n, v)
        if #list >= 6 or seen[n] then return end
        seen[n] = true
        list[#list + 1] = {n, fmt(v)}
    end
    for _, k in ipairs(STAT_ORDER) do
        local v = plr:GetAttribute(k)
        if v ~= nil then add(k, v) end
    end
    local ls = plr:FindFirstChild("leaderstats")
    if ls then
        for _, v in ipairs(ls:GetChildren()) do
            if v:IsA("ValueBase") then add(v.Name, v.Value) end
        end
    end
    return list
end
sectionLabel(homeCol, "Round info", 5)
local rc = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.card,
    BorderSizePixel = 0, LayoutOrder = 6}, homeCol)
round(rc, 12)
panel(rc)
outline(rc)
pad(rc, 12, 10, 12, 10)
local rGrid = statGrid(rc, 1, 3)
local function cnt(k) local n = 0 for _ in pairs(found[k]) do n = n + 1 end return n end
local function rebuildChips(list)
    for _, c in ipairs(chipScroll:GetChildren()) do
        if c:IsA("GuiButton") then c:Destroy() end
    end
    for i, plr in ipairs(list) do
        local b = new("TextButton", {Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = T.sel, BackgroundTransparency = (plr.UserId == selectedUid) and 0 or 1,
            Text = "", AutoButtonColor = false, LayoutOrder = i}, chipScroll)
        round(b, 14)
        pad(b, 5, 0, 10, 0)
        new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
            VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, b)
        local av = mkAvatar(b, 20, plr.UserId, plr.DisplayName)
        av.LayoutOrder = 1
        local nl = new("TextLabel", {Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
            Text = plr.DisplayName, TextSize = 11, Font = F_MED, TextColor3 = T.text, LayoutOrder = 2}, b)
        track(b.MouseButton1Click:Connect(function()
            selectedUid = plr.UserId
            chipSig = ""
            pcall(function() GENV.CUQYHub.Refresh() end)
        end))
    end
end
function refreshDash()
    local players = Players:GetPlayers()
    table.sort(players, function(a, b)
        if a == b then return false end
        if a == lp then return true end
        if b == lp then return false end
        return a.Name:lower() < b.Name:lower()
    end)
    local ping = 0
    pcall(function() ping = math.floor(lp:GetNetworkPing() * 1000 + 0.5) end)
    wSub.Text = ("Executor: %s | Players: %d | FPS: %d | Ping: %dms"):format(EXEC, #players, curFps, ping)
    local ids = {}
    for _, p in ipairs(players) do ids[#ids + 1] = p.UserId end
    local sig = table.concat(ids, ",") .. "|" .. selectedUid
    if sig ~= chipSig then
        chipSig = sig
        rebuildChips(players)
    end
    local plr = Players:GetPlayerByUserId(selectedUid)
    if not plr then selectedUid = lp.UserId; plr = lp end
    if avatarTag.uid ~= plr.UserId then
        avatarTag.uid = plr.UserId
        setAvatar(dAva, plr.UserId)
        local ch = dAvF:FindFirstChildOfClass("TextLabel")
        if ch then ch.Text = string.upper(string.sub(plr.DisplayName, 1, 1)) end
    end
    dName.Text = ("%s (@%s)"):format(plr.DisplayName, plr.Name)
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local lhrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    local role = roleOf(plr)
    local sKey = role
    if role == "survivor" and hum and hrp and hum.Health > 0 then
        sKey = survivorState(plr, char, hum, hrp, getKillers())
    end
    local lines = {
        {"Role", CAT[role].label, S.cat[role].color},
        {"Status", CAT[sKey].label, S.cat[sKey].color},
        {"Health", hum and ("%d/%d"):format(math.floor(hum.Health), math.floor(hum.MaxHealth)) or "-"},
        {"Distance", (plr ~= lp and hrp and lhrp) and ("%dm"):format(math.floor((hrp.Position - lhrp.Position).Magnitude)) or "-"},
        {"Team", plr.Team and plr.Team.Name or "-"},
        {"Account age", ("%d days"):format(plr.AccountAge)},
    }
    for _, e in ipairs(collectStats(plr)) do lines[#lines + 1] = e end
    for i = 1, 12 do
        local l = dGrid[(i % 2 == 1) and 1 or 2][math.floor((i + 1) / 2)]
        local e = lines[i]
        if e then
            setStat(l, e[1], e[2], e[3])
            l.Visible = true
        else
            l.Text = ""
            l.Visible = false
        end
    end
    local surv, killer = 0, "-"
    for _, p in ipairs(players) do
        if roleOf(p) == "killer" then killer = p.DisplayName elseif not isSpectator(p) then surv = surv + 1 end
    end
    setStat(rGrid[1][1], "Survivors", tostring(surv))
    setStat(rGrid[1][2], "Generators", tostring(cnt("generator")))
    setStat(rGrid[1][3], "Pallets", tostring(cnt("pallet")))
    setStat(rGrid[2][1], "Killer", killer)
    setStat(rGrid[2][2], "Hooks", tostring(cnt("hook")))
    setStat(rGrid[2][3], "Windows", tostring(cnt("window")))
end
end
do
    local sP, sW = tESP:Sub("Player"), tESP:Sub("World")
    local sD = tESP:Sub("Tampilan")
    local cPlayers, cObj = sP:Group("Players", 1), sW:Group("Objek", 1)
    cObj:Toggle("ESP_ObjOn", "ESP objek lain", false, function(v) S.objOn = v end)
    for _, c in ipairs(CATS) do
        local key = c.key
        local target = c.player and cPlayers or cObj
        target:Toggle("T_" .. key, c.label, c.on,
            function(v)
                if key == "pallet" and S.setPalletESP then S.setPalletESP(v)
                elseif key == "window" and S.setVaultESP then S.setVaultESP(v)
                else S.cat[key].on = v end
            end,
            key ~= "chased" and {id = "C_" .. key, default = S.cat[key].color, cb = function(col) S.cat[key].color = col end} or nil)
    end
    cObj:Toggle("ESP_SCP_Zombie", "ESP SCP Zombie", false, function(v)
        if S.setSCPESP then S.setSCPESP(v) end
    end)
    local cChase = sP:Group("Chase (dikejar killer)", 1)
    cChase:Slider("ESP_ChaseDist", "Jarak chase (0 = off)", 0, 120, 40, 5, function(v) S.chaseDist = v end, "m")
    local cRange = sW:Group("Jarak", 2)
    cRange:Slider("ESP_MaxDist", "Jarak max objek (0 = bebas)", 0, 3000, 600, 50, function(v) S.maxDist = v end, "m")
    local cLbl = sD:Group("Label", 1)
    cLbl:Toggle("ESP_Names", "Nama", true, function(v) S.names = v end)
    cLbl:Toggle("ESP_Dist", "Jarak player [27M]", true, function(v) S.dist = v end)
    cLbl:Toggle("ESP_ObjDist", "Jarak objek [27M]", false, function(v) S.objDist = v end)
    cLbl:Slider("ESP_TextSize", "Ukuran teks", 10, 24, 13, 1, function(v) S.textSize = v end)
    cLbl:Slider("ESP_TextDist", "Jarak teks player", 0, 1000, 0, 50, function(v) S.textDist = v end, "m")
    cLbl:Toggle("ESP_Outline", "Outline teks", true, function(v) S.outline = v if S.espRestyle then S.espRestyle() end end)
    local cPerf = sD:Group("Performa ESP", 2)
    cPerf:Slider("ESP_Rate", "Refresh ESP", 100, 1000, 250, 50, function(v) S.espMs = v end, "ms")
    cPerf:Slider("ESP_HLMax", "Maks highlight objek", 0, 27, 8, 1, function(v) S.hlMax = v end)
-- Killer Tracking / Threat Detection: exact vd_mobile reference implementation.
xpcall(function()
    local function setConn(_, connection) return track(connection) end
    local function disconnect(_) end
    local function logQuiet(...) end
    -- CUQYPUQY Killer FOV: Line Always, Sensor Range, Always Length.
    -- Kept isolated from the other CUQYPUQY systems.
    local KillerFOV = {
        LineEnabled = false,
        SensorEnabled = false,
        AlwaysLength = 50,
        LineObjects = setmetatable({}, { __mode = "k" }),
        SensorObjects = setmetatable({}, { __mode = "k" }),
        Connection = nil,
    }

    local LINE_COLOR = Color3.fromRGB(248, 248, 255)
    local ATTACK_COLOR = Color3.fromRGB(199, 21, 133)
    local ATTACK_ANIMATIONS = {
        [75258958842388] = true,
        [96744338559260] = true,
        [137846825408335] = true,
        [139928639611415] = true,
        [92098503722633] = true,
        [84093948968516] = true,
        [138045669415653] = true,
        [137688077908355] = true,
        [117886494230451] = true,
    }

    local function isKillerCharacter(char)
        local plr = char and Players:GetPlayerFromCharacter(char)
        return plr ~= nil and plr ~= lp and roleOf(plr) == "killer"
    end

    local function getLineColor(char)
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
        if not animator then return LINE_COLOR end

        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            if track and track.IsPlaying then
                local animationId
                pcall(function()
                    local raw = track.Animation and track.Animation.AnimationId
                    animationId = tonumber(tostring(raw or ""):match("%d+"))
                end)
                if animationId and ATTACK_ANIMATIONS[animationId] then
                    return ATTACK_COLOR
                end
            end
        end
        return LINE_COLOR
    end

    local function destroyLine(char)
        local data = KillerFOV.LineObjects[char]
        if not data then return end
        for _, object in ipairs({
            data.Beam, data.Endpoint, data.EndpointAttachment, data.StartAttachment
        }) do
            if object then pcall(function() object:Destroy() end) end
        end
        KillerFOV.LineObjects[char] = nil
    end

    local function destroySensor(char)
        local parts = KillerFOV.SensorObjects[char]
        if parts then
            for _, part in ipairs(parts) do
                if part then pcall(function() part:Destroy() end) end
            end
        end
        KillerFOV.SensorObjects[char] = nil
    end

    local function cleanupCharacter(char)
        destroyLine(char)
        destroySensor(char)
    end

    local function createLine(char)
        if not char or not char.Parent then return nil end
        local head = char:FindFirstChild("Head")
        if not head then return nil end

        destroyLine(char)

        local endpoint = Instance.new("Part")
        endpoint.Name = "CUQYPUQY_KillerFOV_Endpoint"
        endpoint.Anchored = true
        endpoint.CanCollide = false
        endpoint.CanTouch = false
        endpoint.CanQuery = false
        endpoint.CastShadow = false
        endpoint.Shape = Enum.PartType.Ball
        endpoint.Material = Enum.Material.Neon
        endpoint.Color = LINE_COLOR
        endpoint.Transparency = 0.04
        endpoint.Size = Vector3.new(0.26, 0.26, 0.26)
        endpoint.CFrame = CFrame.new(head.Position)
        endpoint.Parent = workspace

        local startAttachment = Instance.new("Attachment")
        startAttachment.Name = "CUQYPUQY_KillerFOV_Start"
        startAttachment.Position = Vector3.zero
        startAttachment.Parent = head

        local endpointAttachment = Instance.new("Attachment")
        endpointAttachment.Name = "CUQYPUQY_KillerFOV_End"
        endpointAttachment.Position = Vector3.zero
        endpointAttachment.Parent = endpoint

        local beam = Instance.new("Beam")
        beam.Name = "CUQYPUQY_KillerFOV_LineAlways"
        beam.Attachment0 = startAttachment
        beam.Attachment1 = endpointAttachment
        beam.FaceCamera = true
        beam.LightEmission = 1
        beam.LightInfluence = 0
        beam.Segments = 1
        beam.Width0 = 0.12
        beam.Width1 = 0.12
        beam.Transparency = NumberSequence.new(0.45)
        beam.Color = ColorSequence.new(LINE_COLOR)
        beam.Parent = endpoint

        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        rayParams.IgnoreWater = true
        local ignore = { char }
        if lp.Character and lp.Character ~= char then
            table.insert(ignore, lp.Character)
        end
        rayParams.FilterDescendantsInstances = ignore

        local data = {
            Beam = beam,
            Endpoint = endpoint,
            StartAttachment = startAttachment,
            EndpointAttachment = endpointAttachment,
            RayParams = rayParams,
            LocalCharacter = lp.Character,
            LastRaycast = 0,
            LastLength = nil,
            CurrentLength = KillerFOV.AlwaysLength,
            TargetLength = KillerFOV.AlwaysLength,
        }
        KillerFOV.LineObjects[char] = data
        return data
    end

    local function updateLine(char, dt)
        if not char or not char.Parent then
            destroyLine(char)
            return
        end

        local head = char:FindFirstChild("Head")
        local root = char:FindFirstChild("HumanoidRootPart")
        if not head or not root then
            destroyLine(char)
            return
        end

        local data = KillerFOV.LineObjects[char]
        if not data or not data.Endpoint or not data.Endpoint.Parent
            or not data.Beam or not data.Beam.Parent
            or not data.StartAttachment or not data.StartAttachment.Parent
            or not data.EndpointAttachment or not data.EndpointAttachment.Parent then
            data = createLine(char)
            if not data then return end
        end

        local look = root.CFrame.LookVector
        if look.Magnitude <= 0.001 then return end
        look = look.Unit

        local localCharacter = lp.Character
        if data.LocalCharacter ~= localCharacter then
            data.LocalCharacter = localCharacter
            local ignore = { char }
            if localCharacter and localCharacter ~= char then
                table.insert(ignore, localCharacter)
            end
            data.RayParams.FilterDescendantsInstances = ignore
            data.LastRaycast = 0
        end

        local length = math.clamp(tonumber(KillerFOV.AlwaysLength) or 50, 10, 100)
        local targetLength = length
        local now = tick()
        if data.LastRaycast == 0 or now - data.LastRaycast >= 0.055
            or not data.LastLength or math.abs(data.LastLength - length) >= 0.05 then
            local hit = workspace:Raycast(head.Position, look * length, data.RayParams)
            if hit then
                targetLength = math.clamp(hit.Distance - data.Endpoint.Size.X * 0.5, 0.12, length)
            end
            data.LastRaycast = now
            data.LastLength = length
            data.TargetLength = targetLength
        else
            targetLength = data.TargetLength or length
        end

        local currentLength = tonumber(data.CurrentLength) or length
        if typeof(dt) == "number" and dt > 0 then
            local alpha = 1 - math.exp(-18 * math.clamp(dt, 0, 0.1))
            currentLength = currentLength + (targetLength - currentLength) * alpha
            if math.abs(targetLength - currentLength) < 0.015 then
                currentLength = targetLength
            end
        else
            currentLength = targetLength
        end
        data.CurrentLength = currentLength
        data.TargetLength = targetLength

        local color = getLineColor(char)
        data.Beam.Color = ColorSequence.new(color)
        data.Endpoint.Color = color
        data.Endpoint.CFrame = CFrame.new(head.Position + look * currentLength)
        data.StartAttachment.Position = Vector3.zero
        data.EndpointAttachment.Position = Vector3.zero
        data.Beam.Enabled = true
    end

    local function createSensorPart()
        local part = Instance.new("Part")
        part.Name = "CUQYPUQY_KillerFOV_SensorRange"
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = false
        part.Material = Enum.Material.Neon
        part.Color = LINE_COLOR
        part.Transparency = 0.02
        part.Size = Vector3.new(0.0825, 0.0825, 0.1)
        part.Parent = workspace
        return part
    end

    local function drawSensorSegment(part, fromPosition, toPosition)
        local delta = toPosition - fromPosition
        local length = delta.Magnitude
        if length <= 0.001 then
            part.Transparency = 1
            return
        end
        part.Transparency = 0.05
        part.Size = Vector3.new(0.0825, 0.0825, length)
        part.CFrame = CFrame.lookAt((fromPosition + toPosition) * 0.5, toPosition)
    end

    local function updateSensor(char)
        if not KillerFOV.SensorEnabled or not char or not char.Parent then
            destroySensor(char)
            return
        end

        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return end

        local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
        if look.Magnitude <= 0.01 then return end
        look = look.Unit
        local right = Vector3.new(-look.Z, 0, look.X)

        local y = root.Position.Y - 3
        local halfWidth, forwardLength, curveDepth = 7.85, 11.5, 3
        local startPoint = Vector3.new(
            root.Position.X + look.X * 0.8, y,
            root.Position.Z + look.Z * 0.8
        )
        local leftEnd = Vector3.new(
            root.Position.X + look.X * forwardLength - right.X * halfWidth, y,
            root.Position.Z + look.Z * forwardLength - right.Z * halfWidth
        )
        local rightEnd = Vector3.new(
            root.Position.X + look.X * forwardLength + right.X * halfWidth, y,
            root.Position.Z + look.Z * forwardLength + right.Z * halfWidth
        )

        local parts = KillerFOV.SensorObjects[char]
        if not parts or #parts ~= 9 then
            destroySensor(char)
            parts = {}
            for i = 1, 9 do parts[i] = createSensorPart() end
            KillerFOV.SensorObjects[char] = parts
        end

        drawSensorSegment(parts[1], startPoint, leftEnd)
        drawSensorSegment(parts[2], startPoint, rightEnd)

        local curvePoints = {}
        for i = 0, 7 do
            local t = i / 7
            local sideOffset = -halfWidth + 2 * halfWidth * t
            local forwardOffset = math.sin(math.pi * t) * curveDepth
            local point = root.Position + look * (forwardLength + forwardOffset) + right * sideOffset
            curvePoints[i + 1] = Vector3.new(point.X, y, point.Z)
        end
        for i = 1, 7 do
            drawSensorSegment(parts[i + 2], curvePoints[i], curvePoints[i + 1])
        end

        for _, part in ipairs(parts) do
            part.Color = LINE_COLOR
            part.Material = Enum.Material.Neon
            part.Transparency = 0.02
        end
    end

    local function refreshKillerObjects()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp and plr.Character then
                local char = plr.Character
                if roleOf(plr) == "killer" then
                    if KillerFOV.LineEnabled then updateLine(char) end
                    if KillerFOV.SensorEnabled then updateSensor(char) end
                else
                    cleanupCharacter(char)
                end
            end
        end
        for char in pairs(KillerFOV.LineObjects) do
            if not char or not char.Parent or not isKillerCharacter(char) or not KillerFOV.LineEnabled then
                destroyLine(char)
            end
        end
        for char in pairs(KillerFOV.SensorObjects) do
            if not char or not char.Parent or not isKillerCharacter(char) or not KillerFOV.SensorEnabled then
                destroySensor(char)
            end
        end
    end

    local function ensureLoop()
        if KillerFOV.Connection then return end
        KillerFOV.Connection = RS.RenderStepped:Connect(function(dt)
            if not KillerFOV.LineEnabled and not KillerFOV.SensorEnabled then
                return
            end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= lp and plr.Character then
                    local char = plr.Character
                    if roleOf(plr) == "killer" then
                        if KillerFOV.LineEnabled then
                            pcall(updateLine, char, dt)
                        else
                            destroyLine(char)
                        end
                        if KillerFOV.SensorEnabled then
                            pcall(updateSensor, char)
                        else
                            destroySensor(char)
                        end
                    else
                        cleanupCharacter(char)
                    end
                end
            end
            for char in pairs(KillerFOV.LineObjects) do
                if not char or not char.Parent or not isKillerCharacter(char) or not KillerFOV.LineEnabled then
                    destroyLine(char)
                end
            end
            for char in pairs(KillerFOV.SensorObjects) do
                if not char or not char.Parent or not isKillerCharacter(char) or not KillerFOV.SensorEnabled then
                    destroySensor(char)
                end
            end
        end)
    end

    local function stopLoopIfIdle()
        if not KillerFOV.LineEnabled and not KillerFOV.SensorEnabled then
            if KillerFOV.Connection then
                KillerFOV.Connection:Disconnect()
                KillerFOV.Connection = nil
            end
            for char in pairs(KillerFOV.LineObjects) do destroyLine(char) end
            for char in pairs(KillerFOV.SensorObjects) do destroySensor(char) end
        end
    end

    local function setLineAlways(enabled)
        KillerFOV.LineEnabled = enabled == true
        if KillerFOV.LineEnabled then
            ensureLoop()
            refreshKillerObjects()
        else
            for char in pairs(KillerFOV.LineObjects) do destroyLine(char) end
            stopLoopIfIdle()
        end
    end

    local function setSensorRange(enabled)
        KillerFOV.SensorEnabled = enabled == true
        if KillerFOV.SensorEnabled then
            ensureLoop()
            refreshKillerObjects()
        else
            for char in pairs(KillerFOV.SensorObjects) do destroySensor(char) end
            stopLoopIfIdle()
        end
    end

    local function setAlwaysLength(value)
        KillerFOV.AlwaysLength = math.clamp(tonumber(value) or 50, 10, 100)
        for char, data in pairs(KillerFOV.LineObjects) do
            if data then
                data.LastRaycast = 0
                data.LastLength = nil
                data.TargetLength = KillerFOV.AlwaysLength
            end
            if char and char.Parent and KillerFOV.LineEnabled then
                pcall(updateLine, char)
            end
        end
    end

    setConn("cuqy_KillerFOV_PlayerRemoving", Players.PlayerRemoving:Connect(function(plr)
        if plr.Character then cleanupCharacter(plr.Character) end
        disconnect("cuqy_KillerFOV_Char_" .. tostring(plr.UserId))
    end))
    setConn("cuqy_KillerFOV_PlayerAdded", Players.PlayerAdded:Connect(function(plr)
        if plr ~= lp then
            setConn("cuqy_KillerFOV_Char_" .. tostring(plr.UserId), plr.CharacterRemoving:Connect(function(char)
                cleanupCharacter(char)
            end))
        end
    end))
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            setConn("cuqy_KillerFOV_Char_" .. tostring(plr.UserId), plr.CharacterRemoving:Connect(function(char)
                cleanupCharacter(char)
            end))
        end
    end

    S.ktClear = function()
        pcall(function() setLineAlways(false) end)
        pcall(function() setSensorRange(false) end)
    end
    local cTrack = sP:Group("Killer Tracking", 2)
    cTrack:Toggle("KT_Line", "Killer Tracking", false, function(v) setLineAlways(v == true) end)
    cTrack:Toggle("KT_Threat", "Threat Detection", false, function(v) setSensorRange(v == true) end)
    cTrack:Slider("KT_Distance", "Killer Distance", 10, 100, 50, 5, function(v) setAlwaysLength(v) end, "m")
end, function(e) logQuiet("[CUQYPUQY] Killer FOV error: " .. tostring(e)) end)

    local cKDet = sD:Group("Detektor jenis killer", 1)
    local killerPopup, killerPopupLabel
    cKDet:Toggle("PAR_KillerDetector", "Detektor jenis killer", false, function(v)
        S.killerDetector.on = v
        if killerPopup then killerPopup.Visible = v end
    end)
    killerPopup = new("Frame", {Name = "CUQYKillerTypePopup", Size = UDim2.fromOffset(230, 40),
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), BackgroundColor3 = T.card,
        BorderSizePixel = 0, Visible = false, ZIndex = 90}, gui)
    round(killerPopup, 8)
    panel(killerPopup)
    outline(killerPopup, Color3.fromRGB(255, 70, 70), 1.25)
    killerPopupLabel = mkLabel(killerPopup, "JENIS KILLER: MENCARI...", 11, T.dim, F_BOLD)
    killerPopupLabel.Position = UDim2.fromOffset(10, 0)
    killerPopupLabel.Size = UDim2.new(1, -20, 1, 0)
    killerPopupLabel.TextTruncate = Enum.TextTruncate.AtEnd
    killerPopupLabel.ZIndex = 91
    S.killerDetector.popup = killerPopup
    -- Resolver ini mengikuti vd.lua: role killer ditentukan hanya dari Team
    -- (killer/slasher/traitor) atau atribut Character.MorphedKiller.
    local function vdIsKillerPlayer(player)
        local teamName = player.Team and string.lower(player.Team.Name) or ""
        if teamName:find("killer", 1, true) or teamName:find("slasher", 1, true) or teamName:find("traitor", 1, true) then
            return true
        end
        local character = player.Character
        local morphed = character and character:GetAttribute("MorphedKiller")
        return type(morphed) == "string" and morphed ~= ""
    end
    local vdKnownKillerTypes = {
        veil = "Veil", butcher = "Butcher", stalker = "Stalker", masked = "Masked",
        abysswalker = "Abysswalker", hidden = "Hidden", cure = "Cure", jeff = "Jeff",
        jason = "Jason",
    }
    local function vdKnownKillerType(value)
        if type(value) ~= "string" then return nil end
        return vdKnownKillerTypes[string.lower(value):gsub("[^%a%d]", "")] or nil
    end
    local function vdReadStringAttribute(instance, names)
        if not instance then return nil end
        for _, name in ipairs(names) do
            local value = instance:GetAttribute(name)
            if type(value) == "string" and value ~= "" then return value end
        end
    end
    local function vdGetKillerType(player)
        local typeNames = {"SelectedKiller", "MorphedKiller", "KillerType", "KillerName", "KillerCharacter", "CharacterName", "Archetype", "Class"}
        local character = player.Character
        local value = vdReadStringAttribute(player, typeNames) or vdReadStringAttribute(character, typeNames)
        if value and value ~= "Killer" and value ~= "Slasher" then
            return vdKnownKillerType(value) or value
        end
        for _, container in ipairs({player, character}) do
            if container then
                for _, attributeValue in pairs(container:GetAttributes()) do
                    local known = vdKnownKillerType(attributeValue)
                    if known then return known end
                end
            end
        end
        if character then
            local characterName = character.Name
            if characterName ~= player.Name and characterName ~= "Character" then
                return characterName
            end
            for _, object in ipairs(character:GetChildren()) do
                if object:IsA("Tool") and object.Name ~= "" then return object.Name end
            end
            for _, object in ipairs(character:GetDescendants()) do
                local known = vdKnownKillerType(object.Name)
                if known then return known end
            end
        end
        for _, container in ipairs({player, character}) do
            if container then
                for _, object in ipairs(container:GetDescendants()) do
                    if object:IsA("StringValue") then
                        local lowerName = string.lower(object.Name)
                        if lowerName:find("killer", 1, true) or lowerName:find("character", 1, true) or lowerName:find("class", 1, true) then
                            if object.Value ~= "" and object.Value ~= "Killer" then return object.Value end
                        end
                    end
                end
            end
        end
    end
    task.spawn(function()
        while running do
            if S.killerDetector.on and killerPopup and killerPopup.Parent then
                local foundTypes, unknown = {}, false
                for _, player in ipairs(Players:GetPlayers()) do
                    if player ~= lp then
                        if vdIsKillerPlayer(player) then
                            local typ = vdGetKillerType(player)
                            if typ then
                                local label = tostring(typ)
                                if not table.find(foundTypes, label) then foundTypes[#foundTypes + 1] = label end
                            else
                                unknown = true
                            end
                        end
                    end
                end
                if #foundTypes > 0 then
                    killerPopupLabel.Text = "JENIS KILLER: " .. table.concat(foundTypes, ", ")
                    killerPopupLabel.TextColor3 = Color3.fromRGB(255, 90, 90)
                elseif unknown then
                    killerPopupLabel.Text = "JENIS KILLER: BELUM TERUNGKAP"
                    killerPopupLabel.TextColor3 = T.dim
                else
                    killerPopupLabel.Text = "JENIS KILLER: BELUM TERUNGKAP"
                    killerPopupLabel.TextColor3 = T.dim
                end
            end
            task.wait(0.8)
        end
    end)
    -- Radar Rat (Jacket mask Rat): cakram tipis di tanah sekitar killer. Merah 40 stud = aura survivor kebuka 4 dtk; kuning 80 stud = killer dapat speed boost 8.6% kalau ga ada survivor di dalamnya.
    -- Mask Jacket (kata user): Richard, Tony, Brandon, Jake, Ritcher, Graham, Alex. Rat = Richter/Ritcher (belum terverifikasi di atribut Mask, cuma Richard & Tony yang pernah ke-scan), dicocokin ke "rat"/"richter"/"ritcher"; label di bawah nampilin nama mask killer sekarang buat ngecek.
    local R = {on = false, warn = true, any = false, t = 0, inside = false, mask = "-"}
    local cRat = sP:Group("Radar Rat (Jacket)", 2)
    cRat:Toggle("RAT_On", "Radar Rat (40/80 stud)", false, function(v) R.on = v end)
    cRat:Toggle("RAT_Warn", "Notif masuk 40 stud", true, function(v) R.warn = v end)
    cRat:Toggle("RAT_Any", "Semua mask Jacket (tes)", false, function(v) R.any = v end)
    local ratLbl = cRat:Label("Mask killer: -")
    local ratFolder = Instance.new("Folder")
    ratFolder.Name = tostring(math.random(1000000, 9999999))
    S.ratFolder = ratFolder
    local function ratDisc(r, col, tr)
        local d = Instance.new("Part")
        d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
        d.Shape = Enum.PartType.Cylinder
        d.Material = Enum.Material.Neon
        d.Color, d.Transparency = col, tr
        d.Size = Vector3.new(0.12, r * 2, r * 2)
        d.Parent = ratFolder
        return d
    end
    local ratA = ratDisc(40, Color3.fromRGB(255, 50, 50), 0.86)
    local ratB = ratDisc(80, Color3.fromRGB(255, 220, 0), 0.93)
    track(RS.Heartbeat:Connect(function()
        local now = os.clock()
        if now - R.t < 0.1 then return end
        R.t = now
        local best
        if R.on and not S.lobby then
            for _, k in ipairs(getKillers()) do
                local c = k.char
                local mk = c and c:GetAttribute("MorphedKiller")
                if type(mk) == "string" and mk:lower():find("mask", 1, true) and k.hrp and k.hrp.Parent then
                    local m = c:GetAttribute("Mask")
                    local ml = type(m) == "string" and m:lower() or ""
                    if ml ~= "" and R.mask ~= m then
                        R.mask = m
                        pcall(function() ratLbl.Text = "Mask killer: " .. m end)
                    end
                    if R.any or ml:find("rat", 1, true) or ml:find("richter", 1, true) or ml:find("ritcher", 1, true) then best = k break end
                end
            end
        end
        if not best then
            R.inside = false
            if ratFolder.Parent then ratFolder.Parent = nil end
            return
        end
        local pos = best.hrp.Position - Vector3.new(0, 3, 0)
        local cf = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
        ratA.CFrame, ratB.CFrame = cf, cf
        if ratFolder.Parent ~= workspace then ratFolder.Parent = workspace end
        local ch = lp.Character
        local me = ch and ch:FindFirstChild("HumanoidRootPart")
        if R.warn and me and best.char ~= ch then
            local inside = (me.Position - best.hrp.Position).Magnitude <= 40
            if inside and not R.inside then notify("Rat", "kamu kena aura (dalam 40 stud)") end
            R.inside = inside
        end
    end))
end
local cSC = tSurv:Group("Auto skill check", 1)
cSC:Toggle("SC_Enabled", "Auto skill check (F6)", S.sc.enabled, function(v)
    S.sc.enabled, S.autoSkill.Active = v == true, v == true
    if not S.autoSkill.Active then S.autoSkill.Reset(); S.autoSkill.ApplySpeed(false) end
end)
cSC:Slider("SC_Speed", "Skill check speed", 0.1, 3, 1, 0.1, function(v) S.autoSkill.Speed = tonumber(v) or 1 end, "x")
cSC:Dropdown("SC_Mode", "Method", {"Normal", "Perfect"}, S.sc.mode, function(v)
    if v == "Normal" or v == "Perfect" then S.autoSkill.Mode, S.sc.mode = v, v; S.autoSkill.Reset() end
end)
cSC:Toggle("SC_KingScourge", "Auto Normal Skill Check (King's Scourge)", false, function(v) S.autoSkill.KingScourge = v == true end)
cSC:Toggle("SC_HideUI", "Hide skill check UI", false, function(v) S.autoSkill.HideUI = v == true; S.autoSkill.HideUIApply() end)
S.autoJongkok = {AutoDodge = false, AutoWiggle = false}
local cAJ = tSurv:Group("Auto Jongkok", 1)
cAJ:Toggle("AJ_AutoDodge", "Auto Dodge Crouch", false, function(v) S.autoJongkok.AutoDodge = v == true end)
cAJ:Toggle("AJ_AutoWiggle", "Auto Wiggle", false, function(v) S.autoJongkok.AutoWiggle = v == true end)
-- ===== Putar generator (tombol GEN di layar) =====
-- Dasar: recon generator 2026-12-03. Server ngitung progres ~0.9%/dtk per sesi repair (PlayersRepairingCount); client cuma ngirim
-- RepairEvent(titik, true/false, nil, guid, karakter). Tap GEN pas lagi repair: karakter pindah (CFrame) ke sisi generator di samping,
-- kirim RepairEvent baru di situ, sisi lama TIDAK dihentikan (stop dari game buat sesi itu diblok), jadi sesinya tetap jalan.
-- Pas lo berhenti repair semua sesi dihentikan. EKSPERIMEN: belum dites, server bisa nolak atau deteksi.
-- Log diagnosa: workspace/CUQY_hub/instant_gen_log.txt
do
    local RepSg = game:GetService("ReplicatedStorage")
    local HttpS = game:GetService("HttpService")
    local REPAIR_ANIM = "101968088258360"
    local IG = {animIds = {[REPAIR_ANIM] = true}, dwell = 0.25, sess = nil, gens = {}, genT = 0, fake = {}, real = nil, busy = false, gui = nil, btn = nil, pos = nil, drag = {}}
    S.ig = IG
    local LOGF = "CUQY_hub/instant_gen_log.txt"
    local function igLog(...)
        local p = table.pack(...)
        for i = 1, p.n do p[i] = tostring(p[i]) end
        pcall(function()
            if appendfile then appendfile(LOGF, os.date("%H:%M:%S") .. " | " .. table.concat(p, " | ", 1, p.n) .. "\n") end
        end)
    end
    local function genRemote(name)
        local r = RepSg:FindFirstChild("Remotes")
        r = r and r:FindFirstChild("Generator")
        return r and r:FindFirstChild(name)
    end
    local function scanGens()
        local now = os.clock()
        if now - IG.genT < 2 then return IG.gens end
        IG.genT = now
        local list = {}
        local map = workspace:FindFirstChild("Map")
        local folder = map and map:FindFirstChild("Generators")
        if folder then
            for _, g in ipairs(folder:GetChildren()) do
                if g:IsA("Model") then list[#list + 1] = g end
            end
        end
        IG.gens = list
        return list
    end
    local function genPoints(g)
        local pts = {}
        for _, c in ipairs(g:GetChildren()) do
            if c:IsA("BasePart") and c.Name:find("^GeneratorPoint%d") then pts[#pts + 1] = c end
        end
        return pts
    end
    -- id animasi repair beda per sisi (diumumin server lewat RepairAnim), jadi dikumpulin dinamis; atribut char "repairing" = progres gen (0 kalau ga repair)
    local function repairingNow(ch)
        local a = ch:GetAttribute("repairing")
        if (type(a) == "number" and a > 0) or a == true then return true end
        if IG.real and IG.real.on then return true end
        local hum = ch:FindFirstChildOfClass("Humanoid")
        local an = hum and hum:FindFirstChildOfClass("Animator")
        if not an then return false end
        for _, tr in ipairs(an:GetPlayingAnimationTracks()) do
            local an2 = tr.Animation
            local id = an2 and tostring(an2.AnimationId):match("%d+")
            if id and IG.animIds[id] then return true end
        end
        return false
    end

    -- hook RepairEvent: catat titik+guid repair asli dari game, dan blok stop dari game buat sesi yang lagi kita pertahanin
    pcall(function()
        if not (hookmetamethod and getnamecallmethod) then return end
        local old
        local wrap = newcclosure or function(f) return f end
        old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            if getnamecallmethod() == "FireServer" and typeof(self) == "Instance" and self.Name == "RepairEvent"
                and not (checkcaller and checkcaller()) then
                local a1, a2, a3, a4 = ...
                if a2 == true then
                    IG.real = {pt = a1, guid = a4, t = os.clock(), on = true}
                elseif a2 == false then
                    if IG.real and IG.real.guid == a4 then IG.real.on = false end
                    if IG.sess and IG.sess.guids[a4] then
                        igLog("BLOK-STOP", "guid=" .. tostring(a4):sub(1, 8), tostring(a1))
                        return nil
                    end
                end
            end
            return old(self, ...)
        end))
    end)

    local function igStop(why)
        local sess = IG.sess
        if not sess then return end
        IG.sess = nil
        local ev, ch = genRemote("RepairEvent"), lp.Character
        if ev and ch then
            for _, g in ipairs(sess.ghosts) do
                pcall(function() ev:FireServer(g.pt, false, nil, g.guid, ch) end)
            end
            if sess.realGuid then pcall(function() ev:FireServer(sess.ownPt, false, nil, sess.realGuid, ch) end) end
        end
        igLog("STOP", why, "progress=" .. tostring(sess.gen:GetAttribute("RepairProgress")), "count=" .. tostring(sess.gen:GetAttribute("PlayersRepairingCount")))
        task.delay(3, function() for guid in pairs(sess.guids) do IG.fake[guid] = nil end end)
    end

    -- tap GEN: pindah ke sisi samping (titik terdekat yang belum dikunjungi) dan mulai sesi repair baru di situ
    local function igStep()
        if IG.busy or not running then return end
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local ev = genRemote("RepairEvent")
        if not (hrp and ev) or roleOf(lp) == "killer" or S.lobby then return end
        local sess = IG.sess
        if not sess then
            local best, bpt, bd = nil, nil, 15
            for _, g in ipairs(scanGens()) do
                for _, pt in ipairs(genPoints(g)) do
                    local d = (pt.Position - hrp.Position).Magnitude
                    if d < bd then best, bpt, bd = g, pt, d end
                end
            end
            if not best then notify("Generator", "ga ada generator dekat") return end
            local cnt = tonumber(best:GetAttribute("PlayersRepairingCount")) or 0
            if not repairingNow(ch) and cnt < 1 then
                igLog("NO-REPAIR", "attr=" .. tostring(ch:GetAttribute("repairing")), "real=" .. tostring(IG.real and IG.real.on), "count=" .. cnt)
                notify("Generator", "mulai repair dulu")
                return
            end
            local own = bpt
            local real = IG.real
            if real and typeof(real.pt) == "Instance" and real.pt.Parent == best and os.clock() - real.t < 120 then own = real.pt end
            sess = {gen = best, ownPt = own, cur = own, visited = {[own] = true}, guids = {}, ghosts = {}, t = os.clock(), tick = 0, ticks = 0}
            if real and real.guid and real.pt == own then
                sess.realGuid = real.guid
                sess.guids[real.guid] = true
            end
            IG.sess = sess
            igLog("START", best:GetFullName(), "own=" .. own.Name, "realGuid=" .. tostring(sess.realGuid and sess.realGuid:sub(1, 8)), "progress=" .. tostring(best:GetAttribute("RepairProgress")), "count=" .. tostring(best:GetAttribute("PlayersRepairingCount")))
        end
        local nextPt, nd
        for _, pt in ipairs(genPoints(sess.gen)) do
            if not sess.visited[pt] then
                local d = (pt.Position - sess.cur.Position).Magnitude
                if not nd or d < nd then nextPt, nd = pt, d end
            end
        end
        if not nextPt then notify("Generator", "semua sisi udah kepasang") return end
        IG.busy = true
        task.spawn(function()
            local guid = HttpS:GenerateGUID(false):lower()
            sess.guids[guid] = true
            IG.fake[guid] = true
            local center = sess.gen:GetPivot().Position
            local pos = nextPt.Position + Vector3.new(0, 1.5, 0)
            hrp.CFrame = CFrame.new(pos, Vector3.new(center.X, pos.Y, center.Z))
            task.wait(IG.dwell) -- biar posisi baru sempat kereplikasi ke server
            pcall(function() ev:FireServer(nextPt, true, nil, guid, ch) end)
            sess.visited[nextPt] = true
            sess.cur = nextPt
            sess.ghosts[#sess.ghosts + 1] = {pt = nextPt, guid = guid}
            sess.t = os.clock()
            igLog("PINDAH", nextPt.Name, "guid=" .. guid:sub(1, 8), "sisi ke-" .. (#sess.ghosts + 1), "count=" .. tostring(sess.gen:GetAttribute("PlayersRepairingCount")), "progress=" .. tostring(sess.gen:GetAttribute("RepairProgress")))
            IG.busy = false
        end)
    end

    -- jaga sesi: berhenti repair / generator hilang / jadi killer -> hentikan semua sesi tambahan
    task.spawn(function()
        while running do
            task.wait(0.25)
            pcall(function()
                local sess = IG.sess
                if not sess then return end
                local ch = lp.Character
                if not ch or roleOf(lp) == "killer" or not sess.gen.Parent then igStop("karakter/generator hilang") return end
                if not IG.busy and not repairingNow(ch) and os.clock() - sess.t > 3 then igStop("berhenti repair") return end
                if os.clock() - sess.tick >= 2 and sess.ticks < 150 then
                    sess.tick, sess.ticks = os.clock(), sess.ticks + 1
                    igLog("TICK", "progress=" .. tostring(sess.gen:GetAttribute("RepairProgress")), "count=" .. tostring(sess.gen:GetAttribute("PlayersRepairingCount")), "paused=" .. tostring(sess.gen:GetAttribute("ProgressPaused")))
                end
            end)
        end
    end)

    -- skill check sesi tambahan: kalau Auto skill check lagi ON, UI game yang diurus (Perfect); kalau OFF dibales success
    task.spawn(function()
        local ev
        for _ = 1, 40 do
            ev = genRemote("SkillCheckEvent")
            if ev then break end
            task.wait(1)
        end
        if not ev or not running then return end
        track(ev.OnClientEvent:Connect(function(gen, pt, token, char, repGuid)
            if not (IG.fake[repGuid] and char == lp.Character) then return end
            igLog("GHOST-SC", tostring(token):sub(1, 8), S.sc.enabled and "diurus auto skill check" or "balas success")
            if S.sc.enabled then return end
            local res = genRemote("SkillCheckResultEvent")
            task.delay(0.15 + math.random() * 0.2, function()
                if res then pcall(function() res:FireServer("success", 1, gen, pt, token, char) end) end
            end)
        end))
        local ra = genRemote("RepairAnim")
        if ra then
            track(ra.OnClientEvent:Connect(function(_, _, _, animId, _, _, _, char)
                local id = char == lp.Character and tostring(animId):match("%d+")
                if id and not IG.animIds[id] then
                    IG.animIds[id] = true
                    igLog("ANIM-ID", id)
                end
            end))
        end
        for _, n in ipairs({"SkillCheckFailEvent", "BreakGenEvent"}) do
            local r = genRemote(n)
            if r then
                track(r.OnClientEvent:Connect(function(...)
                    if IG.sess then igLog("S2C", n, tostring((...))) end
                end))
            end
        end
    end)

    -- ===== tombol GEN (floating, bisa digeser) =====
    local function igClear()
        if IG.gui then pcall(function() IG.gui:Destroy() end) end
        IG.gui, IG.btn = nil, nil
        IG.drag.input = nil
    end
    local function igBuild(on)
        igClear()
        if not on or not running then return end
        local g = Instance.new("ScreenGui")
        g.Name = "CUQYGenSpin"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 21
        attach(g)
        IG.gui = g
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local b = Instance.new("TextButton")
        b.Name = "Gen"
        b.Size = UDim2.fromOffset(56, 56)
        b.Position = IG.pos or UDim2.fromOffset(math.max(0, vp.X - 230), math.floor(vp.Y * 0.45))
        b.AutoButtonColor = false
        b.Active = true
        b.Text = "GEN"
        b.TextSize = 12
        b.Font = Enum.Font.SourceSansBold
        b.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        b.TextColor3 = Color3.fromRGB(240, 240, 240)
        b.BorderSizePixel = 0
        local uc = Instance.new("UICorner")
        uc.CornerRadius = UDim.new(0.5, 0)
        uc.Parent = b
        local st = Instance.new("UIStroke")
        st.Color = Color3.fromRGB(90, 90, 90)
        st.Thickness = 1.5
        st.Parent = b
        b.Parent = g
        IG.btn = b
        b.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                IG.drag.input, IG.drag.moved = i, false
                IG.drag.from, IG.drag.startPos = i.Position, b.AbsolutePosition
            end
        end)
    end
    track(UIS.InputChanged:Connect(function(i)
        local d, b = IG.drag.input, IG.btn
        if not d or not b then return end
        local isMouse = d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if not (isMouse or i == d) then return end
        local delta = i.Position - IG.drag.from
        if delta.Magnitude > 8 then IG.drag.moved = true end
        if IG.drag.moved then
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
            local x = math.clamp(IG.drag.startPos.X + delta.X, 0, math.max(0, vp.X - 56))
            local y = math.clamp(IG.drag.startPos.Y + delta.Y, 0, math.max(0, vp.Y - 56))
            b.Position = UDim2.fromOffset(x, y)
            IG.pos = b.Position
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        local d = IG.drag.input
        if d and i == d then
            local moved = IG.drag.moved
            IG.drag.input = nil
            if not moved then igStep() end
        end
    end))
    S.igStop = function()
        igStop("unload")
        igClear()
    end

    cSC:Toggle("SC_GenBtn", "Tombol putar generator", false, function(v) igBuild(v) end)
    Reg["SC_GenBtn"] = nil -- toggle yang ngirim input ga ikut disimpan di config
    cSC:Slider("SC_Dwell", "Jeda antar sisi", 0.1, 0.6, 0.25, 0.05, function(v) IG.dwell = v end, "dtk")
    cSC:Label("Tap GEN pas repair: pindah ke sisi samping, sisi lama tetap kerja. Eksperimen.")
end
do local function parryInit()
    S.parry = {on = false, aggr = false, dist = 14, last = 0, busy = false, method = 2, hitOnly = false, circle = false, color = Color3.fromRGB(170, 0, 255), detect = false, learn = true, pre = false, hitDot = 0.55, block = 0, cdLo = 0, nl = 0, face = false, human = true, earlyK = 0.043}
    local PARRY_DEBUG = false
    local PARRY_LOG = false -- nyala biar kejadian meleset/salah tembak kecatet ke CUQY_parry_log.txt buat didiagnosis
    local ATTACK_ANIMS = {}
    for _, id in ipairs({
        "135002183282873", "121216847022485",
        "81963230963908", "84926129581106",
        "117042998468241", "133963973694098", "105374834496520", "111920872708571", "101636125032002",
        "129626174716003", "113691709436161", "130593238885843",
        "83333467665074",
        "98163597193511",
        "122812055447896",
        "132817836308238", "129784271201071", "82666958311998",
        "78432063483146", "118907603246885", "80411309607666",
        "139369275981139", "110355011987939",
        "138720291317243", "115244153053858",
        "74968262036854", "113255068724446",
        "106871536134254",
    }) do ATTACK_ANIMS[id] = true end
    -- ID tambahan dari hanxhub (hasil decode _AA). Sudah disaring: ID di NOT_SWING, ID spear, dan ID lama yang pendek (2874840706, 72042024) tidak ikut.
    for _, id in ipairs({
        "71008020992570", "72742711718023", "72908958549833", "73923929500477",
        "76385865186777", "76503974441748", "77081789642514", "78935059863801",
        "79935565590141", "79965656177566", "83873880822918", "84525330720658",
        "85030641905220", "89185525343404", "92125118598365", "92362656727126",
        "92554564590253", "96839438835309", "99472251587670", "102055678391920",
        "104689417033027", "109402730355822", "112166042383605", "112633191985365",
        "112840768179724", "117207742458428", "119752564209631", "121571390309073",
        "123047897844134", "123812278891591", "124706657239027", "124735239320776",
        "125224839697689", "126081405469607", "126497551689502", "126527634689050",
        "126626340093785", "126751859125353", "128241974219045", "130012819736632",
        "130585295123651", "133002120549396", "133881825716964", "134838390519433",
        "135403091566760", "135727476735024", "136365031119137", "137504605181913",
        "137688077908355", "137795837089724", "137846825408335", "138045669415653",
        "117187218825161", "105221485497534", "86868198964957", "134758728973154",
        "132636403911470", "125350153877085", "110850539331763",
        "75618342544502", "93902163029544", "79310600168078", "104540716539347",
        "73681849513551", "100014992013740",
    }) do ATTACK_ANIMS[id] = true end
    local EARLY_ANIMS = {["125430111937587"] = 0.048, ["127417297154354"] = 0.036}
    -- Killer Matchup: delay bawaan (detik) + BonusDist (stud) per killer. Killer ga dikenal -> "killer" (umum).
    local KDELAY = {killer = 0.04, butcher = 0.04, abysswalker = 0.12, hidden = 0, masked = 0.05, stalker = 0, veil = 0.04, slasher = 0.05, cure = 0.03}
    local KBONUS = {killer = 1, butcher = 1, abysswalker = 3.6, veil = 3.5, hidden = 2.2, cure = 2, stalker = 2.0, masked = 1.5, slasher = 1.2} -- Thanksgiving patch: veil lunge 23->25, abyss severance 38.5->40, stalker grab 27->30 (bonus diskala sebanding)
    local KPAT = {{"abysswalker", "abyss"}, {"hidden", "hidden"}, {"masked", "masked"}, {"stalker", "stalker"}, {"veil", "veil"}, {"slasher", "slasher"}, {"cure", "cure"}, {"butcher", "butcher"}}
    local kKeyC = setmetatable({}, {__mode = "k"})
    -- nama killer dibaca dari atribut MorphedKiller / SelectedKiller (char atau player). Terverifikasi scan: Veil (2026-11-25); Abysswalker, Masked (Jacket), Butcher, dan "Killer" (= Jeff, punya atribut Frenzy) via char.MorphedKiller (2026-11-30). Slasher/Stalker/Hidden/Cure belum dicek; kalau beda, status parry nulis "(killer)".
    local function killerKey(k)
        local now, c = os.clock(), kKeyC[k.char]
        if c and now - c.t < 0.5 then return c.key end
        local pl = Players:GetPlayerFromCharacter(k.char)
        local cand = {k.char:GetAttribute("MorphedKiller"), k.char:GetAttribute("SelectedKiller"), pl and pl:GetAttribute("SelectedKiller"), pl and pl:GetAttribute("MorphedKiller")}
        local key = "killer"
        for i = 1, 4 do
            local v = cand[i]
            if type(v) == "string" then
                local lv = v:lower()
                for _, e in ipairs(KPAT) do
                    if lv:find(e[2], 1, true) then key = e[1] break end
                end
                if key ~= "killer" then break end
            end
        end
        kKeyC[k.char] = {key = key, t = now}
        return key
    end
    local function kDelay(k)
        local P = S.parry
        local base = P.match and (KDELAY[killerKey(k)] or KDELAY.killer) or 0
        return math.max(0, base + (P.delayOff or 0))
    end
    -- killer udah dempet = ga ada waktu nunggu: delay matchup/offset dilewat, tembak langsung
    local function kDelayAt(k, d)
        if d <= 6 then return 0 end
        return kDelay(k)
    end
    local function killerStunned(k)
        local c = k.char
        return c and (c:GetAttribute("IsStunned") or c:GetAttribute("Stunned")) and true or false
    end
    local function stunTag(k)
        local c = k.char
        local part = c and (c:FindFirstChild("Head") or k.hrp)
        if not part then return end
        local bb = Instance.new("BillboardGui")
        bb.Size = UDim2.fromOffset(160, 30)
        bb.StudsOffset = Vector3.new(0, 3.2, 0)
        bb.AlwaysOnTop = true
        bb.LightInfluence = 0
        bb.Adornee = part
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamBold
        lbl.Text = "STUN!"
        lbl.TextSize = 20
        lbl.TextColor3 = Color3.new(1, 1, 1)
        lbl.TextStrokeTransparency = 0.35
        lbl.Parent = bb
        attach(bb)
        return bb
    end
    -- Sistem Lunge: jangkauan serangan = panjang lunge (atribut char lungespeed x lungeduration, stud) + jangkauan tangan.
    -- Jalur lunge dipotong raycast badan kalau kehalang objek solid (pallet / window / tembok), jadi killer di balik penghalang
    -- ga dianggap nyampe cuma gara-gara radius flat. Killer tanpa atribut lunge pakai zona lama (dist + bonus) sebagai panjang lunge.
    local LUNGE_BODY, LUNGE_LEAD = 1.2, 0.12
    local function lungeLen(k)
        local sp, du = k.char:GetAttribute("lungespeed"), k.char:GetAttribute("lungeduration")
        if type(sp) == "number" and type(du) == "number" and sp > 0 and du > 0 then return sp * du end
        return nil
    end
    -- raycast yang nembus part dekoratif (CanCollide false / transparan >= 0.4) dan nyari part solid beneran di belakangnya
    local function solidRay(from, vec)
        local ex = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = ex
        for _ = 1, 6 do
            local r = workspace:Raycast(from, vec, rp)
            if not r then return nil end
            local inst = r.Instance
            local okT, tr = pcall(function() return inst.Transparency end)
            if inst.CanCollide and not (okT and tr and tr >= 0.4) then return r end
            ex[#ex + 1] = inst
            rp.FilterDescendantsInstances = ex
        end
        return nil
    end
    -- tabrakan segmen (bidang XZ) vs kotak objek; balik t masuk (0..1) atau nil. Titik awal di dalam kotak = nil (killer lagi di atas objeknya).
    local function segBox(a, b, cf, size)
        local la, lb = cf:PointToObjectSpace(a), cf:PointToObjectSpace(b)
        local t0, t1 = 0, 1
        for _, s in ipairs({{la.X, lb.X - la.X, size.X / 2}, {la.Z, lb.Z - la.Z, size.Z / 2}}) do
            local p, d, h = s[1], s[2], s[3]
            if math.abs(d) < 1e-6 then
                if math.abs(p) > h then return nil end
            else
                local ta, tb = (-h - p) / d, (h - p) / d
                if ta > tb then ta, tb = tb, ta end
                t0, t1 = math.max(t0, ta), math.min(t1, tb)
                if t0 > t1 then return nil end
            end
        end
        if t0 <= 0 then return nil end
        return t0
    end
    -- pallet yang udah jatuh + window yang ada di jalur killer -> kita. Dibaca dari registry ESP (found) + palletDown,
    -- jadi ga bergantung CanCollide / Transparency part-nya. Balik jarak masuk (stud) + nama objek.
    local function mapBlock(a, b)
        local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
        local abl = ab.Magnitude
        if abl < 0.5 or type(found) ~= "table" then return nil end
        local bestD, bestN
        for _, cat in ipairs({"pallet", "window"}) do
            local reg = found[cat]
            if reg then
                for o in pairs(reg) do
                    if o.Parent then
                        local okP, piv = pcall(function() return o:GetPivot().Position end)
                        if okP then
                            local t = math.clamp(((piv.X - a.X) * ab.X + (piv.Z - a.Z) * ab.Z) / (abl * abl), 0, 1)
                            local ox, oz = piv.X - (a.X + ab.X * t), piv.Z - (a.Z + ab.Z * t)
                            if ox * ox + oz * oz <= 225 then
                                local active = true
                                if cat == "pallet" then
                                    local okD, dv = pcall(S.palletDown, o)
                                    active = okD and dv == true
                                end
                                if active then
                                    local okB, cf, size = pcall(function()
                                        if o:IsA("Model") then return o:GetBoundingBox() end
                                        return o.CFrame, o.Size
                                    end)
                                    if okB and cf and size and cf.Position.Y - size.Y / 2 < a.Y + 2 and cf.Position.Y + size.Y / 2 > a.Y - 4 then
                                        local te = segBox(a, b, cf, size)
                                        if te and (not bestD or te * abl < bestD) then bestD, bestN = te * abl, cat end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestD, bestN
    end
    -- nil = lunge killer bisa nyampe ke kita; string = alasan skip. Return ke-2 = info buat log.
    local function lungeVerdict(k, hrp)
        local P = S.parry
        if not P.lunge then return nil end
        local kp, tp = k.hrp.Position, hrp.Position
        local dv = Vector3.new(tp.X - kp.X, 0, tp.Z - kp.Z)
        local dh = dv.Magnitude
        -- kita juga lagi gerak: pakai posisi saat kena (LUNGE_LEAD dtk lagi) kalau itu lebih deket, biar ga salah skip pas kita lari ke arah killer
        local vl = hrp.AssemblyLinearVelocity
        local tpp = tp + Vector3.new(vl.X, 0, vl.Z) * LUNGE_LEAD
        local dvp = Vector3.new(tpp.X - kp.X, 0, tpp.Z - kp.Z)
        if dvp.Magnitude < dh then tp, dv, dh = tpp, dvp, dvp.Magnitude end
        local hand = P.lungeHand or 2.5
        if dh <= (P.nearIgnore or 6) then return nil, ("dempet %.1fm"):format(dh) end -- killer udah dekat: penghalang ga dipakai buat veto
        local Lr = lungeLen(k)
        local L = Lr or math.max(2, P.dist + (KBONUS[killerKey(k)] or KBONUS.killer) - hand)
        local info = ("jarak %.1f | lunge %.1f%s | tangan %.1f"):format(dh, L, Lr and "" or " (zona lama)", hand)
        if dh > L + hand then
            return ("lunge killer %.1fm + tangan %.1fm < jarak %.1fm"):format(L, hand, dh), info
        end
        local dir = dv.Unit
        local len = math.min(L, dh)
        local stop, blk = L, nil
        for _, off in ipairs({-1.5, 0, 1.5}) do
            local r = solidRay(kp + Vector3.new(0, off, 0), dir * len)
            if r then
                local s = math.max(0, r.Distance - LUNGE_BODY)
                if s < stop then stop, blk = s, r.Instance.Name end
            end
        end
        local od, on = mapBlock(kp, tp)
        if od then
            local s = math.max(0, od - LUNGE_BODY)
            info = info .. (" | %s di %.1fm"):format(on, od)
            if s < stop then stop, blk = s, on end
        end
        info = info .. (" | stop %.1f"):format(stop)
        if blk and dh > stop + hand then
            return ("lunge kehalang %s di %.1fm (jangkauan %.1fm < jarak %.1fm)"):format(blk, stop, stop + hand, dh), info
        end
        return nil, info
    end
    -- Jacket (masked): panjang lunge beda per mask (atribut char lungespeed x lungeduration; Richard 27x0.6=16.2, Tiger/Tony 27x0.2=5.4). KBONUS.masked dianggap buat 16.2, diskala sebanding, minimal 0.5.
    local function kZone(k)
        local P = S.parry
        if P.lunge then
            local L = lungeLen(k)
            if L then return L + (P.lungeHand or 2.5) end
        end
        if not P.match then return P.dist end
        local key = killerKey(k)
        local bonus = KBONUS[key] or KBONUS.killer
        if key == "masked" then
            local sp, du = k.char:GetAttribute("lungespeed"), k.char:GetAttribute("lungeduration")
            if type(sp) == "number" and type(du) == "number" and sp > 0 and du > 0 then
                bonus = math.max(0.5, KBONUS.masked * (sp * du) / 16.2)
            end
        end
        return P.dist + bonus
    end
    local NOT_SWING = {["117070354890871"] = true, ["81198376178242"] = true, ["70719237641923"] = true, ["78196404793645"] = true, ["108286715411226"] = true, ["75857500533792"] = true,
        ["77303734522729"] = true, ["101443662521580"] = true, ["127622545856523"] = true, ["129669521834246"] = true, ["79809716042968"] = true, ["87436543050891"] = true, ["84404617799721"] = true}
    local cPar = tSurv:Group("Auto parry (Dagger)", 2)
    cPar:Toggle("PAR_On", "Auto Parry", false, function(v)
        S.parry.on = v
        S.parry.circle = v
        notify("Auto Parry", v and "ON — Auto Parry ON" or "OFF — Auto Parry OFF")
        if v and Reg.TOF_On and Reg.TOF_On.get() then
            Reg.TOF_On.set(false)
            notify("Auto parry", "Silent aim TOF dimatiin (item beda)")
        end
    end)
    addPCKeybind(cPar, "AutoParry")
    S.parry.pre = false
    S.parry.aimGate, S.parry.aimMin, S.parry.closeMin = false, -0.25, 8
    S.parry.rayGate, S.parry.rayTol, S.parry.zoneManual, S.parry.rayMinD = false, 4, false, 5
    S.parry.zoneMax, S.parry.swingDot = 22, 0
    S.parry.baitCheck, S.parry.baitDot = true, 0.3
    S.parry.close, S.parry.closeR, S.parry.lateSkip = false, 4.0, false
    S.parry.losGate, S.parry.losTol = true, 1.5
    S.parry.match, S.parry.delayOff = true, 0
    S.parry.lunge, S.parry.lungeHand, S.parry.nearIgnore = true, 2.5, 6
    S.parry.notifFail = true
    S.parry.circle = true
    S.parry.circShow = 60
    cPar:Slider("PAR_Zone", "Jarak zona parry", 4, 25, 14, 1, function(v) S.parry.dist = v end, "m")
    cPar:Slider("PAR_DelayOff", "Tambah / kurang delay", -0.15, 0.2, 0, 0.01, function(v) S.parry.delayOff = v end, "dtk")
    cPar:Toggle("PAR_Lunge", "Skip kalau ketutup", true, function(v) S.parry.lunge = v S.parry.losGate = v end)
    cPar:Toggle("PAR_Notif", "Notif kalau parry gagal", true, function(v) S.parry.notifFail = v end)
    cPar:Toggle("PAR_Circle", "Garis zona parry", true, function(v) S.parry.circle = (v == true and S.parry.on == true) end,
        {id = "PAR_CircleCol", default = S.parry.color, cb = function(c) S.parry.color = c end})
    local stLbl = cPar:Label("Status: OFF")
-- Silent Aim TOF menu: source feature controls in Survivor > Combat.
do
    local cSA = tSurv:Group("Silent Aim TOF", 1)
    if UIS.KeyboardEnabled and not UIS.TouchEnabled then
        addPCKeybind(cSA, "SilentAim")
    end

    local tofCustomGui, tofCustomButton
    local function toggleTOFCustomButton()
        if not tofCustomGui or not tofCustomGui.Parent then
            tofCustomGui = Instance.new("ScreenGui")
            tofCustomGui.Name = "CUQY_TOF_CustomButton"
            tofCustomGui.ResetOnSpawn = false
            tofCustomGui.IgnoreGuiInset = true
            tofCustomGui.DisplayOrder = 1001
            attach(tofCustomGui)

            tofCustomButton = Instance.new("TextButton")
            tofCustomButton.Name = "SilentAimTOF"
            tofCustomButton.Size = UDim2.fromOffset(132, 40)
            tofCustomButton.AnchorPoint = Vector2.new(0.5, 0.5)
            tofCustomButton.Position = UDim2.new(0.82, 0, 0.72, 0)
            tofCustomButton.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
            tofCustomButton.BackgroundTransparency = 0.1
            tofCustomButton.BorderSizePixel = 0
            tofCustomButton.Text = "SILENT AIM TOF"
            tofCustomButton.TextColor3 = Color3.fromRGB(245, 245, 248)
            tofCustomButton.TextSize = 12
            tofCustomButton.Font = Enum.Font.GothamBold
            tofCustomButton.Parent = tofCustomGui
            Instance.new("UICorner", tofCustomButton).CornerRadius = UDim.new(0, 9)
            track(tofCustomButton.Activated:Connect(function()
                local control = Reg.TOF_On
                if control then control.set(not control.get()) end
            end))
        end
        tofCustomGui.Enabled = not tofCustomGui.Enabled
    end

    cSA:Toggle("TOF_On", "Enable Silent Aim TOF", false, function(v)
        local api = GENV.CUQYPUQY_TOF
        if api then api.setEnabled(v) end
    end)
    cSA:Button("Custom", toggleTOFCustomButton)
    cSA:Toggle("TOF_SmartPredict", "Smart Predict", true, function(v)
        local api = GENV.CUQYPUQY_TOF
        if api then api.setSmartPredict(v) end
    end)
    cSA:Toggle("TOF_Predict", "Predict Move", false, function(v)
        local api = GENV.CUQYPUQY_TOF
        if api then api.setPredict(v) end
    end)
    cSA:Toggle("TOF_ZigZag", "ZigZag Predict", false, function(v)
        local api = GENV.CUQYPUQY_TOF
        if api then api.setZigZag(v) end
    end)
    cSA:Toggle("TOF_Laser", "Show Aim Laser", true, function(v)
        local api = GENV.CUQYPUQY_TOF
        if api then api.setShowLaser(v) end
    end)
    cSA:Slider("TOF_FOV", "FOV Range", 10, 360, 360, 10, function(v)
        local api = GENV.CUQYPUQY_TOF
        if api then api.setFOV(v) end
    end, "°")
    cSA:Slider("TOF_LeadScale", "Lead Scale", 30, 300, 100, 5, function(v)
        local api = GENV.CUQYPUQY_TOF
        if api then api.setLeadScale(v) end
    end, "%")
    cSA:Toggle("TOF_DBDStun", "DBD Stun Pistol", false, function(v)
        local api = GENV.CUQYPUQY_DBDStunPistol
        if api then api.SetEnabled(v == true) end
    end)

    S.tofRestore = function()
        local api = GENV.CUQYPUQY_TOF
        if api then
            pcall(api.setEnabled, false)
            if api.State and api.State.SilentObj then pcall(function() api.State.SilentObj:Destroy() end) end
        end
        local stun = GENV.CUQYPUQY_DBDStunPistol
        if stun and stun.SetEnabled then pcall(stun.SetEnabled, false) end
        if tofCustomGui then pcall(function() tofCustomGui:Destroy() end) end
    end
end

    local cParX = tSurv:Group("Auto parry - lanjutan", 2)
    cParX:Toggle("PAR_Match", "Killer Matchup", true, function(v) S.parry.match = v end)
    cParX:Toggle("PAR_Bait", "Anti rege bait", true, function(v) S.parry.baitCheck = v end)
    cParX:Slider("PAR_LungeHand", "Jangkauan tangan killer", 0, 6, 2.5, 0.5, function(v) S.parry.lungeHand = v end, "m")
    cParX:Slider("PAR_NearIgnore", "Abaikan halangan jika dekat", 0, 12, 6, 1, function(v) S.parry.nearIgnore = v end, "m")
    cParX:Toggle("PAR_Log", "Catat log parry (debug)", false, function(v) PARRY_LOG = v end)
    local learned, recent, nopar, stats, idReach, idLag = {}, {}, {}, {}, {}, {}
    local PFILE = BASE .. "CUQY_parry_btn.json" -- cuma nyimpen tombol/key parry; data animasi ga ditulis ke file
    local pDirty = false
    local function pWrite()
        pDirty = false
        if not writefile then return end
        pcall(function()
            writefile(PFILE, HttpService:JSONEncode({btn = S.parry.btn, key = S.parry.key and S.parry.key.Name}))
        end)
    end
    -- DITUNDA: dulu tiap parry (+0.9 dtk) nulis+encode JSON sinkron di main thread -> drop FPS tiap parry.
    -- Sekarang cuma nandain dirty, ditulis pas lagi tenang (10 dtk tanpa parry/hit) atau pas unload.
    local function saveP() pDirty = true end
    S.parryFlush = function() if pDirty then pWrite() end end
    task.spawn(function()
        while running do
            task.wait(4)
            local P = S.parry
            local nowF = os.clock()
            if pDirty and P and nowF - (P.firedT or 0) > 10 and nowF - (P.lastHitT or 0) > 10 then pcall(pWrite) end
        end
    end)
    local function addLearn(id, why)
        learned[id] = true
        S.parry.nl = S.parry.nl + 1
        saveP()
        notify("Auto parry", "belajar serangan baru")
    end
    -- data animasi bawaan (dulu di CUQY_parry.json), sekarang di dalam script. Hasil belajar baru cuma hidup selama sesi.
    for _, id in ipairs({"125430111937587", "127622545856523"}) do learned[id] = true S.parry.nl = S.parry.nl + 1 end
    for _, id in ipairs({"129626174716003"}) do nopar[id] = true end
    stats = {
        ["101636125032002"] = {bo = 1, pf = 0, po = 0, bf = 0}, ["84926129581106"] = {bo = 1, pf = 0, po = 0, bf = 0},
        ["117042998468241"] = {bo = 0, pf = 0, po = 0, bf = 1}, ["113691709436161"] = {bo = 2, pf = 0, po = 0, bf = 2},
        ["100014992013740"] = {bo = 0, pf = 1, po = 0, bf = 0}, ["83333467665074"] = {bo = 2, pf = 0, po = 0, bf = 0},
        ["127417297154354"] = {bo = 3, pf = 0, po = 0, bf = 0}, ["113255068724446"] = {bo = 1, pf = 0, po = 0, bf = 0},
        ["98163597193511"] = {bo = 1, pf = 0, po = 0, bf = 0}, ["133963973694098"] = {bo = 0, pf = 0, po = 0, bf = 1},
        ["129626174716003"] = {bo = 0, pf = 4, po = 2, bf = 1},
    }
    for id, v in pairs({
        ["101636125032002"] = {3, 0.12}, ["100014992013740"] = {1, 0.32418207701994106},
        ["125430111937587"] = {1, 0.2033179230056703}, ["113255068724446"] = {2, 0.7809002319700085},
        ["117042998468241"] = {2, 0.6697984610218555}, ["129626174716003"] = {18, 3.9918515401659533},
        ["104540716539347"] = {1, 0.49455784604651853}, ["83333467665074"] = {8, 1.0751499999314547},
    }) do idLag[id] = {n = v[1], sum = v[2]} end
    for id, r in pairs({["104540716539347"] = 19.969022750854492, ["117042998468241"] = 13.568427085876465}) do idReach[id] = r end
    pcall(function()
        if isfile and readfile and isfile(PFILE) then
            local d = HttpService:JSONDecode(readfile(PFILE))
            if type(d.btn) == "table" then S.parry.btn = d.btn end
            if type(d.key) == "string" then S.parry.key = Enum.KeyCode[d.key] end
        end
    end)
    idReach["106871536134254"] = math.max(idReach["106871536134254"] or 0, 16)
    for id, r in pairs({
        ["83333467665074"] = 12,
        ["84926129581106"] = 15, ["81963230963908"] = 15,
        ["129626174716003"] = 14, ["113691709436161"] = 14,
        ["75618342544502"] = 17, ["93902163029544"] = 17,
        ["74968262036854"] = 17, ["113255068724446"] = 17,
        ["105374834496520"] = 17, ["111920872708571"] = 17,
        ["130593238885843"] = 22, ["115244153053858"] = 17, ["98163597193511"] = 12,
        ["122812055447896"] = 15, ["129784271201071"] = 15, ["118907603246885"] = 15, ["110355011987939"] = 15,
    }) do idReach[id] = math.max(idReach[id] or 0, r) end
    if not idLag["101636125032002"] then idLag["101636125032002"] = {n = 3, sum = 0.12} end
    local idLagD = {}
    local function lagAdd(id, dist, lag)
        local r = idLagD[id]
        if not r then r = {n = 0, sx = 0, sy = 0, sxx = 0, sxy = 0} idLagD[id] = r end
        if r.n >= 40 then return end
        r.n, r.sx, r.sy, r.sxx, r.sxy = r.n + 1, r.sx + dist, r.sy + lag, r.sxx + dist * dist, r.sxy + dist * lag
    end
    local function lagPredict(id, dist)
        local r = idLagD[id]
        if not (r and r.n >= 3) then return nil end
        local den = r.n * r.sxx - r.sx * r.sx
        if den < 4 then return nil end
        local b = math.max(0, (r.n * r.sxy - r.sx * r.sy) / den)
        local a = (r.sy - b * r.sx) / r.n
        return math.min(1.5, math.max(0.02, a + b * dist))
    end
    for _, pt in ipairs({{2.2, 0.13}, {8.5, 0.24}, {7.0, 0.22}}) do lagAdd("129626174716003", pt[1], pt[2]) end
    local LOGF = BASE .. "CUQY_parry_log.txt"
    local logbuf, logBusy = {}, false
    local function plog(...)
        if not (PARRY_DEBUG or PARRY_LOG) then return end
        local a = table.pack(...)
        for i = 1, a.n do a[i] = tostring(a[i]) end
        logbuf[#logbuf + 1] = ("[%.2f] %s"):format(os.clock(), table.concat(a, " ", 1, a.n))
        if #logbuf > 600 then table.remove(logbuf, 1) end
        if writefile and not logBusy then
            logBusy = true
            task.delay(3, function()
                logBusy = false
                pcall(writefile, LOGF, table.concat(logbuf, "\n"))
            end)
        end
    end
    local function attrDump(inst)
        local o = {}
        if inst then
            for k, v in pairs(inst:GetAttributes()) do o[#o + 1] = k .. "=" .. tostring(v) end
        end
        table.sort(o)
        return table.concat(o, ",")
    end
    local function toolLoc(ch)
        local bp = lp:FindFirstChild("Backpack")
        if ch:FindFirstChild("Parrying Dagger") then return "char" end
        if bp and bp:FindFirstChild("Parrying Dagger") then return "backpack" end
        return "ga ada"
    end
    local function pubWhy(s)
        s = tostring(s):gsub("[Aa]nim%s+%d%d%d%d%d+", "serangan")
        s = s:gsub("%d%d%d%d%d%d+", "")
        return s
    end
    local function render(base)
        local P = S.parry
        local t = base
        local function mask(s) return PARRY_DEBUG and s or (s:gsub("%d%d%d%d%d%d+", "#")) end
        if P.res and os.clock() - P.resT < 6 then t = t .. " | " .. mask(P.res) end
        if PARRY_DEBUG and P.anim then t = t .. " | anim killer: " .. P.anim end
        if PARRY_DEBUG then t = t .. " | learned " .. P.nl end
        if P.why and os.clock() - (P.whyT or 0) < 6 then t = t .. " | skip: " .. mask(P.why) end
        if PARRY_DEBUG and P.cdAttr then t = t .. " | " .. P.cdAttr end
        if P.stat ~= t then P.stat = t stLbl.Text = t end
    end
    local function attr(k)
        local v = lp:GetAttribute(k)
        if v == nil and lp.Character then v = lp.Character:GetAttribute(k) end
        return v
    end
    local function rm(...)
        local o = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        for _, n in ipairs({...}) do o = o and o:FindFirstChild(n) end
        return o
    end
    local pc = {t = 0}
    local function parryBtn()
        local pgui = lp:FindFirstChild("PlayerGui")
        local m = pgui and pgui:FindFirstChild("Survivor-mob")
        local c = m and m:FindFirstChild("Controls")
        return c and c:FindFirstChild("Gui-mob")
    end
    local function findParryObj()
        local b = parryBtn()
        local gu = (debug and debug.getupvalues) or getupvalues
        if not (b and getconnections and gu) then return nil end
        local ok, cs = pcall(getconnections, b.MouseButton1Down)
        if not ok then return nil end
        for _, c in ipairs(cs) do
            local f = c.Function
            local okS, sc = pcall(function() return getfenv(f).script end)
            if f and okS and sc and sc.Name == "ParryClient" then
                local okU, us = pcall(gu, f)
                if okU and type(us) == "table" then
                    for _, u in pairs(us) do
                        if type(u) == "table" and rawget(u, "parryEvent") then
                            pc.self = u
                            plog("PARRYOBJ ketemu | tool", tostring(u.tool and u.tool:GetFullName()), "| lockDuration", tostring(u.lockDuration), "| attr dagger:", attrDump(u.tool))
                            return u
                        end
                    end
                end
            end
        end
        return nil
    end
    local function parryObj()
        local s = pc.self
        if s and s.tool and s.tool.Parent and s.character == lp.Character then return s end
        if os.clock() - pc.t < 1 then return nil end
        pc.t = os.clock()
        pc.self = nil
        return findParryObj()
    end
    task.spawn(function()
        local ok, r = pcall(function()
            return game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 30):WaitForChild("Items", 30):WaitForChild("Parrying Dagger", 30):WaitForChild("parryResult", 30)
        end)
        if ok and r then
            track(r.OnClientEvent:Connect(function(...)
                local a = table.pack(...)
                local cdSrv = tonumber(a[2])
                for i = 1, a.n do a[i] = tostring(a[i]) end
                plog("PARRYRESULT", table.concat(a, " | ", 1, a.n))
                if cdSrv and cdSrv > 0 and cdSrv <= 120 then
                    local P = S.parry
                    P.block = math.max(P.block or 0, os.clock() + cdSrv)
                end
            end))
        end
    end)
    local function ready()
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not (hrp and hum and hum.Health > 0) then return nil, "belum spawn / mati" end
        if roleOf(lp) == "killer" then return nil, "kamu killer" end
        local eq = attr("EquippedItem")
        if eq ~= nil and eq ~= "Parrying Dagger" then return nil, "item = " .. tostring(eq) .. ", bukan dagger" end
        if ch:GetAttribute("ParrySpent") then
            if pc.self and pc.self.isSilenced then return nil, "dagger udah kepake (silenced, parry berhasil sebelumnya; kemungkinan sekali pakai)" end
            return nil, "cooldown dagger (abis parry: meleset 60 dtk, sukses juga kena cooldown, log: > 17 dtk)"
        end
        if ch:GetAttribute("Parry") or ch:GetAttribute("Knocked") then return nil, "parry lagi aktif / knocked" end
        if hum.PlatformStand then return nil, "PlatformStand (kena stun / ragdoll)" end
        for an, av in pairs(ch:GetAttributes()) do
            if av == true then
                local ln = string.lower(tostring(an))
                if ln:find("knock") or ln:find("downed") or ln:find("carried") or ln:find("hooked") or ln:find("incap") or ln:find("grab") then
                    return nil, "kamu lagi downed / digendong / di-hook (" .. tostring(an) .. ")"
                end
            end
        end
        local P = S.parry
        local now = os.clock()
        if now < P.block then return nil, ("dagger cooldown ~%.1f dtk"):format(P.block - now) end
        local po = parryObj()
        if po then
            local okC, can = pcall(po.CanUse, po)
            if okC and can == false then
                local function q(name) local okq, v = pcall(po[name], po) if okq then return v end return nil end
                local why = {}
                if q("_isEquipped") == false then why[#why + 1] = "dagger ga di-equip" end
                if po.isSilenced then why[#why + 1] = "silenced" end
                if po.isParryOnCooldown then why[#why + 1] = "cooldown" end
                if po.isParryResolving then why[#why + 1] = "nunggu hasil server" end
                if q("_isBusy") then why[#why + 1] = "lagi aksi (vault/pallet/gen/dll)" end
                if q("_isLowHealth") then why[#why + 1] = "HP < 50%" end
                return nil, "dagger ga bisa: " .. (#why > 0 and table.concat(why, ", ") or "?")
            end
        end
        local out = {}
        local bp = lp:FindFirstChild("Backpack")
        for _, inst in ipairs({ch, ch:FindFirstChild("Parrying Dagger") or (bp and bp:FindFirstChild("Parrying Dagger"))}) do
            for n, v in pairs(inst:GetAttributes()) do
                if n:lower():find("cool") then out[#out + 1] = n .. "=" .. tostring(v) end
            end
        end
        P.cdAttr = #out > 0 and table.concat(out, ",") or nil
        for _, o in ipairs(out) do if o:find("=true$") then return nil, "attr " .. o end end
        return ch, hum, hrp
    end
    local UIS = game:GetService("UserInputService")
    local lastIn, lastKey, hookedBtn = {t = 0}, {t = 0}, setmetatable({}, {__mode = "k"})
    local function hookBtn(b)
        if hookedBtn[b] or not b:IsA("GuiButton") then return end
        hookedBtn[b] = true
        track(b.Activated:Connect(function() lastIn = {t = os.clock(), btn = b, name = b:GetFullName()} end))
    end
    task.spawn(function()
        local pg = lp:WaitForChild("PlayerGui", 15)
        if not pg then return end
        for _, d in ipairs(pg:GetDescendants()) do hookBtn(d) end
        track(pg.DescendantAdded:Connect(hookBtn))
    end)
    track(UIS.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Keyboard then lastKey = {t = os.clock(), code = i.KeyCode} end
    end))
    local SKIN_NAME = {
        ["109133187196613"] = "Default", ["75939529748815"] = "Shield/BloodShield", ["126894569253341"] = "Robot/Feedbacker",
        ["127096285501517"] = "Katana/Enten", ["123307242865945"] = "Fish/Fih", ["81793464499285"] = "Watcher/StopWatch",
    }
    local skinStats = {}
    local function startupEst()
        local st = skinStats[S.parry.fireSkin or ""]
        if st and (st.nNP or 0) >= 1 then return math.min(math.max(st.sumNP / st.nNP, 0.03), 0.2) end
        return 0.10
    end
    local parryHooked = setmetatable({}, {__mode = "k"})
    local function watchParryAttr()
        local ch = lp.Character
        if not ch or parryHooked[ch] then return end
        parryHooked[ch] = true
        track(ch:GetAttributeChangedSignal("Parry"):Connect(function()
            local P = S.parry
            if ch:GetAttribute("Parry") and P.firedT and os.clock() - P.firedT < 1.2 then
                plog("PARRY ATTR nyala", ("+%.3fs sejak FIRE"):format(os.clock() - P.firedT))
                notify("Auto parry", "Parry aktif — status karakter terkonfirmasi")
                local dly, pg0, sk = os.clock() - P.firedT, P.firePing or 0, P.fireSkin or "?"
                local st = skinStats[sk]
                if not st then st = {n = 0, sum = 0, min = 9, max = 0} skinStats[sk] = st end
                st.n, st.sum, st.min, st.max = st.n + 1, st.sum + dly, math.min(st.min, dly), math.max(st.max, dly)
                if pg0 > 0 and pg0 <= 0.4 then st.sumNP, st.nNP = (st.sumNP or 0) + (dly - pg0), (st.nNP or 0) + 1 end
                plog("PARRYTIME skin", sk, SKIN_NAME[sk] or "?", ("| delay %.3f | ping %.3f | delay-ping %.3f | n %d avg %.3f min %.3f max %.3f"):format(dly, pg0, dly - pg0, st.n, st.sum / st.n, st.min, st.max))
            end
            if not ch:GetAttribute("Parry") or os.clock() - (P.firedT or 0) < 1.2 then return end
            local now, info = os.clock(), {}
            if lastIn.btn and now - lastIn.t < 0.5 then
                P.btn, P.btnInst = {name = lastIn.btn.Name, parent = lastIn.btn.Parent and lastIn.btn.Parent.Name}, lastIn.btn
                info[#info + 1] = "tombol " .. lastIn.name
            end
            if lastKey.code and now - lastKey.t < 0.5 then P.key = lastKey.code info[#info + 1] = "key " .. lastKey.code.Name end
            P.res = "parry MANUAL kerekam: " .. (#info > 0 and table.concat(info, ", ") or "ga ada tombol/key (mungkin sentuhan layar / input lain)") .. " | item " .. tostring(attr("EquippedItem"))
            P.resT = os.clock()
            saveP()
        end))
    end
    local function findBtn()
        local P = S.parry
        if P.btnInst and P.btnInst.Parent then return P.btnInst end
        local pg, b = lp:FindFirstChild("PlayerGui"), P.btn
        if not (pg and b) then return end
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("GuiButton") and d.Name == b.name and d.Parent and d.Parent.Name == b.parent then P.btnInst = d return d end
        end
    end
    local function pressReal(ch, hum)
        local P = S.parry
        local bp = lp:FindFirstChild("Backpack")
        local tool = ch:FindFirstChild("Parrying Dagger") or (bp and bp:FindFirstChild("Parrying Dagger"))
        if tool and tool:IsA("Tool") then
            if tool.Parent ~= ch then hum:EquipTool(tool) task.wait(0.1) end
            tool:Activate()
            return
        end
        local b = findBtn()
        if b and firesignal then
            pcall(firesignal, b.Activated)
            pcall(firesignal, b.MouseButton1Click)
            return
        end
        if P.key then
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendKeyEvent(true, P.key, false, game)
                task.wait(0.03)
                vim:SendKeyEvent(false, P.key, false, game)
            end)
        end
    end
    local function pressHandlerSlow()
        local b = parryBtn()
        if not b then return 0, "tombol Survivor-mob.Controls.Gui-mob ga ada" end
        if not getconnections then return 0, "getconnections ga ada" end
        local pos = b.AbsolutePosition + b.AbsoluteSize / 2
        local n = 0
        local ok, cs = pcall(getconnections, b.MouseButton1Down)
        if not ok then return 0, "getconnections error" end
        for _, c in ipairs(cs) do
            local f = c.Function
            local okS, sc = pcall(function() return getfenv(f).script end)
            if f and okS and sc and sc.Name == "ParryClient" then
                local ok2, err = pcall(f, pos.X, pos.Y)
                n = n + 1
                plog("  HANDLER ParryClient dipanggil | ok", ok2, err or "")
            end
        end
        return n, n == 0 and "ParryClient ga nyambung ke Gui-mob.MouseButton1Down" or nil
    end
    local function attempt(ch, hum)
        local P = S.parry
        local function active()
            return ch:GetAttribute("Parry") == true or ch:GetAttribute("ParrySpent") == true
        end
        local function waitActive(timeout)
            local deadline = os.clock() + timeout
            repeat
                if active() then return true end
                task.wait()
            until os.clock() >= deadline
            return active()
        end
        local function rightClick()
            local vim
            local x, y, button
            local ok, err = pcall(function()
                vim = game:GetService("VirtualInputManager")
                local pos = UIS:GetMouseLocation()
                x, y = math.floor(pos.X), math.floor(pos.Y)
                button = Enum.UserInputType.MouseButton2.Value
                vim:SendMouseButtonEvent(x, y, button, true, game, 0)
                task.wait(0.05)
                vim:SendMouseButtonEvent(x, y, button, false, game, 0)
            end)
            if not ok and vim and x and y and button then
                pcall(function() vim:SendMouseButtonEvent(x, y, button, false, game, 0) end)
            end
            return ok, err
        end
        local okRight, errRight = rightClick()
        plog("  right-click dagger", okRight, errRight or "")
        if okRight and waitActive(0.35) then
            task.delay(0.3, function()
                plog("  +0.3s setelah klik kanan | Parry attr", tostring(ch:GetAttribute("Parry")), "| ParrySpent", tostring(ch:GetAttribute("ParrySpent")), "| WalkSpeed", hum.WalkSpeed)
            end)
            return 1
        end
        local po = parryObj()
        if po and type(po.Parry) == "function" then
            local okP, errP = pcall(po.Parry, po)
            plog("  Parry() selesai | ok", okP, errP or "")
            if okP and waitActive(0.35) then
                task.delay(0.3, function()
                    plog("  +0.3s setelah handler | Parry attr", tostring(ch:GetAttribute("Parry")), "| ParrySpent", tostring(ch:GetAttribute("ParrySpent")), "| WalkSpeed", hum.WalkSpeed)
                end)
                return 0
            end
        else
            plog("  ParryClient.Parry tidak tersedia; lanjut ke handler tombol")
        end
        local hn, hwhy = pressHandlerSlow()
        if hn > 0 then
            if waitActive(0.35) then
                task.delay(0.3, function()
                    plog("  +0.3s setelah handler | Parry attr", tostring(ch:GetAttribute("Parry")), "| ParrySpent", tostring(ch:GetAttribute("ParrySpent")), "| WalkSpeed", hum.WalkSpeed)
                end)
                return 0
            end
            plog("  handler tombol terpicu tetapi status parry belum aktif; lanjut ke aktivasi tool", hwhy or "")
        else
            plog("  handler asli ga bisa:", hwhy)
        end
        local function on()
            local t0 = os.clock()
            repeat
                if active() then return true end
                task.wait()
            until os.clock() - t0 > 0.3
            return active()
        end
        local steps = {
            function() pressReal(ch, hum) end,
            function() local r = rm("Items", "Parrying Dagger", "parry") if r then r:FireServer(ch) end end,
            function()
                local e = rm("EmoteHandler")
                if e then e:FireServer("StopEmote") end
                local r = rm("Items", "Parrying Dagger", "parry")
                if r then r:FireServer(ch) end
            end,
        }
        local bp = lp:FindFirstChild("Backpack")
        local hasTool = ch:FindFirstChild("Parrying Dagger") or (bp and bp:FindFirstChild("Parrying Dagger"))
        local hasPress = P.btn or P.key or P.btnInst or hasTool
        local order, candidates = {}, {}
        if hasPress then
            candidates = {1, P.method, 2, 3}
        else
            candidates = {P.method, 2, 3}
        end
        for _, i in ipairs(candidates) do
            local dup = false
            for _, o in ipairs(order) do if o == i then dup = true end end
            if not dup and (i ~= 1 or hasPress) then order[#order + 1] = i end
        end
        for _, i in ipairs(order) do
            local okc, err = pcall(steps[i])
            local good = on()
            plog("  step", i, "pcall", okc, err or "", "-> Parry nyala:", good, "| EquippedItem", attr("EquippedItem"), "| dagger di", toolLoc(ch), "| ParrySpent", ch:GetAttribute("ParrySpent"))
            if good then P.method = i return i end
        end
        return nil
    end
    local function resolvePending(pd)
        if pd.done then return end
        pd.done = true
        local id = pd.pid or pd.id
        if not id then return end
        local st = stats[id]
        if not st then st = {pf = 0, bf = 0, po = 0, bo = 0} stats[id] = st end
        local key = (pd.pierced and "p" or "b") .. (pd.front and "f" or "o")
        st[key] = (st[key] or 0) + 1
        local arah = pd.front and "depan" or "samping/belakang"
        if pd.pierced then
            S.parry.res = ("GAGAL — serangan tembus walau parry (%s)"):format(arah)
            S.parry.resT = os.clock()
            notify("Auto parry", "GAGAL — serangan tembus parry dari " .. arah)
            if pd.front and st.pf >= 2 and st.pf > st.bf and not nopar[id] then
                nopar[id] = true
                notify("Auto parry", "ada serangan yang tembus parry dari depan -> di-skip (ga bisa di-parry)")
            end
        end
        saveP()
    end
    local function nearInteract(k, toUs)
        local kp, look = k.hrp.Position, k.hrp.CFrame.LookVector
        local ours = look:Dot(toUs)
        for _, cat in ipairs({"generator", "pallet", "window"}) do
            for o in pairs(found[cat]) do
                if o.Parent then
                    local ok, pos = pcall(function() return o:GetPivot().Position end)
                    if ok then
                        local v = pos - kp
                        local dist = v.Magnitude
                        if dist > 0 and dist <= 8 and look:Dot(v.Unit) > ours then return cat end
                    end
                end
            end
        end
    end
    local function cuDetail()
        local P = S.parry
        local po = parryObj()
        if not po then return "ParryClient: ga ketemu" end
        local function f(name)
            local ok, v = pcall(po[name], po)
            return ok and tostring(v) or "err"
        end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        return ("ParryClient: equipped %s | silenced %s | cooldown %s | resolving %s | busy %s | lowHP %s | HP %s/%s | block %.1fs"):format(
            f("_isEquipped"), tostring(po.isSilenced), tostring(po.isParryOnCooldown), tostring(po.isParryResolving), f("_isBusy"), f("_isLowHealth"),
            hum and ("%.0f"):format(hum.Health) or "?", hum and ("%.0f"):format(hum.MaxHealth) or "?", math.max(0, P.block - os.clock()))
    end
    local function tryFire(reason, k, id)
        local P = S.parry
        if P.busy then return end
        if P.lunge and k and k.hrp and k.hrp.Parent then
            local c0 = lp.Character
            local h0 = c0 and c0:FindFirstChild("HumanoidRootPart")
            local lw, li = nil, nil
            if h0 then lw, li = lungeVerdict(k, h0) end
            if li then plog("LUNGE", reason, "id", id, "|", li, "->", lw and ("SKIP: " .. lw) or "ok") end
            if lw then
                P.why, P.whyT = lw, os.clock()
                P.whyK, P.whyKT = lw, P.whyT
                return
            end
        end
        local ch, hum = ready()
        if not ch then
            local now = os.clock()
            if P.nfWhy ~= hum or now - (P.nfT or 0) > 1 then
                P.nfWhy, P.nfT = hum, now
                plog("NOFIRE", reason, "id", id, "|", hum, "|", cuDetail())
            end
            return
        end
        P.busy = true
        local t0 = os.clock()
        P.block = t0 + 0.35
        P.firedT = t0
        do
            local okp, pgv = pcall(function() return lp:GetNetworkPing() end)
            P.firePing = okp and pgv or 0
            local dg = ch:FindFirstChild("Parrying Dagger")
            P.fireSkin = dg and (tostring(dg:GetAttribute("useanim")):gsub("rbxassetid://", "")) or "?"
        end
        task.spawn(function()
            local hrp = ch:FindFirstChild("HumanoidRootPart")
            if P.face and hrp and k and k.hrp.Parent then
                local kp = k.hrp.Position
                hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(kp.X, hrp.Position.Y, kp.Z))
                task.wait(0.05)
            end
            local front = false
            if hrp and k and k.hrp.Parent then
                local dir = k.hrp.Position - hrp.Position
                front = dir.Magnitude > 0 and hrp.CFrame.LookVector:Dot(dir.Unit) >= 0.5
            end
            local okA, m = pcall(attempt, ch, hum)
            if not okA then plog("attempt error", tostring(m)) m = nil end
            P.busy = false
            local since = P.okT and t0 - P.okT
            if since and since > 60 then since = nil end
            if m then
                if since and since < P.cdLo then P.cdLo = since end
                P.okT = t0
                P.block = t0 + (parryObj() and 0.8 or math.max(P.cdLo, 0.8))
                P.res = ("parry DITEKAN via %s (%s, killer di %s) | cd>=%.1fs"):format(m == 0 and "handler asli" or ("remote metode " .. m), reason, front and "depan" or "samping/belakang", P.cdLo)
                local via = m == 0 and "handler game" or ("metode " .. tostring(m))
                notify("Auto parry", "Parry dikirim (" .. via .. "; " .. tostring(reason) .. ")")
                local pd = {id = id, front = front, t = os.clock()}
                P.pending = pd
                task.delay(0.9, function() resolvePending(pd) end)
                if k and k.char then
                    task.spawn(function()
                        local tEnd = os.clock() + 1.5
                        while running and os.clock() < tEnd do
                            task.wait(0.05)
                            if killerStunned(k) then
                                P.res = "PARRY BERHASIL: killer " .. tostring(k.char.Name) .. " ke-stun"
                                P.resT = os.clock()
                                notify("Auto parry", "BERHASIL — killer " .. tostring(k.char.Name) .. " ke-stun")
                                local bb = stunTag(k)
                                local tS = os.clock()
                                while running and killerStunned(k) and os.clock() - tS < 4 do task.wait(0.1) end
                                if bb then pcall(bb.Destroy, bb) end
                                break
                            end
                        end
                    end)
                end
            else
                if since then
                    P.cdLo = math.max(P.cdLo, since + 0.25)
                    P.block = math.max(P.okT + P.cdLo, os.clock() + 0.2)
                else
                    P.block = os.clock() + 1
                end
                P.res = ("parry GAGAL (kemungkinan cooldown) | cd>=%.1fs"):format(P.cdLo)
                notify("Auto parry", P.res)
            end
            P.resT = os.clock()
        end)
        if PARRY_LOG or PARRY_DEBUG then plog("FIRE", reason, "id", id, "| sejak anim mulai", P.animT and ("%.3fs"):format(t0 - P.animT) or "-", "| ping", pcall(function() return lp:GetNetworkPing() end) and ("%.3f"):format(lp:GetNetworkPing()) or "?", "| char:", attrDump(ch)) end
    end
    local function fireDelayed(reason, k, id, dly)
        if dly <= 0.004 then return tryFire(reason, k, id) end
        local tq = os.clock()
        task.delay(dly, function()
            local P = S.parry
            if not (running and P.on and k.hrp.Parent) then return end
            if (P.lastHitT or 0) > tq then return end
            if os.clock() - (P.firedT or 0) < 0.35 then return end
            tryFire(reason, k, id)
        end)
    end
    local SWING_PRIO = {
        [Enum.AnimationPriority.Action] = true, [Enum.AnimationPriority.Action2] = true,
        [Enum.AnimationPriority.Action3] = true, [Enum.AnimationPriority.Action4] = true,
    }
    local function looksLikeSwing(tr)
        if tr.Looped or not SWING_PRIO[tr.Priority] then return false end
        local L = tr.Length
        return L == 0 or (L >= 0.3 and L <= 2.5)
    end
    local function aimOf(k)
        local cl = k.char:GetAttribute("CamLook")
        local v = (typeof(cl) == "Vector3") and cl or k.hrp.CFrame.LookVector
        v = Vector3.new(v.X, 0, v.Z)
        if v.Magnitude < 0.01 then
            local lv = k.hrp.CFrame.LookVector
            v = Vector3.new(lv.X, 0, lv.Z)
        end
        return v.Magnitude > 0.01 and v.Unit or Vector3.new(0, 0, 1)
    end
    local function aimDot(aim, from, to)
        local v = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
        if v.Magnitude < 0.01 then return 1 end
        return aim:Dot(v.Unit)
    end
    local losIgnore = setmetatable({}, {__mode = "k"})
    local function losBlocked(from, to)
        local d = to - from
        if d.Magnitude < 1 then return false end
        local ex = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = ex
        local r = workspace:Raycast(from, d, rp)
        if not r then return false end
        local inst = r.Instance
        -- part transparan / ga collide dianggap ga ngeblok beneran (dekorasi, bukan pallet/window yg masih utuh)
        if inst.CanCollide == false then return false end
        local okT, tr = pcall(function() return inst.Transparency end)
        if okT and tr and tr >= 0.4 then return false end
        return true
    end
    local function rayMiss(k, to)
        local aim = aimOf(k)
        local v = Vector3.new(to.X - k.hrp.Position.X, 0, to.Z - k.hrp.Position.Z)
        local along = v:Dot(aim)
        if along <= 0 then return v.Magnitude, along end
        return math.sqrt(math.max(0, v.Magnitude * v.Magnitude - along * along)), along
    end
    local AIM_MIN, AIM_MARGIN = 0.55, 0.15
    local function targetsUs(k, hrp)
        if k.char:GetAttribute("IsChasing") and k.char:GetAttribute("ChaseTargetUserId") == lp.UserId then return true end
        local aim, kp = aimOf(k), k.hrp.Position
        local mine = aimDot(aim, kp, hrp.Position)
        local dMine0 = (hrp.Position - kp).Magnitude
        do
            local cid = k.char:GetAttribute("ChaseTargetUserId")
            if k.char:GetAttribute("IsChasing") and type(cid) == "number" and cid ~= 0 and cid ~= lp.UserId then
                local pl = Players:GetPlayerByUserId(cid)
                local c = pl and pl.Character
                local h = c and c:FindFirstChild("HumanoidRootPart")
                local hm = c and c:FindFirstChildOfClass("Humanoid")
                if h and hm and hm.Health > 0 and not c:GetAttribute("Knocked") then
                    local dT = (h.Position - kp).Magnitude
                    if not (dMine0 < dT - 3 and mine >= AIM_MIN) then return false, "killer ngejar " .. pl.DisplayName end
                end
            end
        end
        local closeV = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot((hrp.Position - kp).Unit)
        local minDot = closeV > 8 and 0.2 or AIM_MIN
        if mine < minDot then return false, ("killer ga ngebidik kita (dot %.2f, mendekat %.0f)"):format(mine, closeV) end
        local dMine = (hrp.Position - kp).Magnitude
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= lp and roleOf(pl) ~= "killer" then
                local c = pl.Character
                local h = c and c:FindFirstChild("HumanoidRootPart")
                local hm = c and c:FindFirstChildOfClass("Humanoid")
                if h and hm and hm.Health > 0 and not c:GetAttribute("Knocked") then
                    local dv = (h.Position - kp).Magnitude
                    if dv <= dMine + 3 and aimDot(aim, kp, h.Position) >= math.max(AIM_MIN, mine + AIM_MARGIN) then
                        return false, "killer ngincer " .. pl.DisplayName
                    end
                end
            end
        end
        return true
    end
    local HIT_T, EVAL_DELAY = 0.12, 0
    local function willHit(k, hrp, tRem, id)
        local P = S.parry
        local kv, uv = k.hrp.AssemblyLinearVelocity, hrp.AssemblyLinearVelocity
        local kp = k.hrp.Position + Vector3.new(kv.X, 0, kv.Z) * tRem
        local up = hrp.Position + Vector3.new(uv.X, 0, uv.Z) * tRem
        local d = Vector3.new(up.X - kp.X, 0, up.Z - kp.Z).Magnitude
        local dot = aimDot(aimOf(k), kp, up)
        return d <= kZone(k) and (dot >= P.hitDot or d <= 2.5), d, dot
    end
    local hooked = setmetatable({}, {__mode = "k"})
    local hookedChar = setmetatable({}, {__mode = "k"})
    local hookedAttr = setmetatable({}, {__mode = "k"})
    local kanimT = {}
    local KATTR_SKIP = {CamLook = true, VeilRenderedAt = true, AC_MovementGraceUntil = true, AC_StrictAllowedSpeedUntil = true, AC_AllowedSpeed = true, CorruptWaveAt = true, CorruptWaveFrom = true, CorruptWaveDir = true, CorruptWindupAt = true}
    local function hookKillerAttrs(k)
        if not PARRY_DEBUG or hookedAttr[k.char] then return end
        hookedAttr[k.char] = true
        local old, lastT = k.char:GetAttributes(), {}
        plog("KATTR awal", k.char.Name, "|", attrDump(k.char))
        track(k.char.AttributeChanged:Connect(function(name)
            if KATTR_SKIP[name] then return end
            local v = k.char:GetAttribute(name)
            local pv = old[name]
            old[name] = v
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if not (hrp and k.hrp.Parent) then return end
            local d = (hrp.Position - k.hrp.Position).Magnitude
            if d > 30 then return end
            local now = os.clock()
            if typeof(v) == "number" and now - (lastT[name] or 0) < 0.25 then return end
            lastT[name] = now
            plog("KATTR", k.char.Name, name, tostring(pv), "->", tostring(v), ("| %.1fm"):format(d))
        end))
    end
    local function hookKiller(k)
        hookKillerAttrs(k)
        local cached = hookedChar[k.char]
        if cached and cached.Parent then return end
        local an = k.char:FindFirstChildWhichIsA("Animator", true)
        if not an then return end
        hookedChar[k.char] = an
        if hooked[an] then return end
        hooked[an] = true
        track(an.AnimationPlayed:Connect(function(tr)
            local a = tr.Animation
            local id = a and tostring(a.AnimationId):match("%d+")
            if not (id and k.hrp.Parent) then return end
            local P = S.parry
            if not tr.Looped then
                local now = os.clock()
                recent[#recent + 1] = {id = id, t = now, pos = k.hrp.Position, swing = looksLikeSwing(tr)}
                if ATTACK_ANIMS[id] or learned[id] then P.lastAtkT = now end
                while #recent > 0 and (now - recent[1].t > 2 or #recent > 30) do table.remove(recent, 1) end
            end
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local off = hrp.Position - k.hrp.Position
            local d = off.Magnitude
            if PARRY_DEBUG and d <= 30 and d > 0 then
                local nk = os.clock()
                kanimT[id] = kanimT[id] or 0
                if nk - kanimT[id] > 0.5 then
                    kanimT[id] = nk
                    plog("KANIM", id, "| prio", tostring(tr.Priority):gsub("Enum.AnimationPriority.", ""), ("| len %.2f | %s | %.1fm | killer %s"):format(tr.Length, tr.Looped and "loop" or "once", d, k.char.Name))
                end
            end
            if d > 30 or d == 0 then return end
            local nowT = os.clock()
            if P.lastId == id and nowT - (P.lastIdT or 0) < 0.1 then return end
            P.lastId, P.lastIdT = id, nowT
            P.anim = ("%s %.2fs %.0fm %s"):format(id, tr.Length, d, tr.Looped and "loop" or "once")
            P.animT = os.clock()
            if not P.on then return end
            local E = P.early
            if E and E.k == k and (ATTACK_ANIMS[id] or learned[id]) and not E.stk and nowT - E.t > 0.05 and nowT - E.t < 1.2 then
                E.stk = true
                plog("STRIKE", id, ("| ancang->ayunan %.2fs | jarak ancang %.1fm"):format(nowT - E.t, E.d))
            end
            if EARLY_ANIMS[id] and not nopar[id] then
                local nowE = os.clock()
                local chasingUs = k.char:GetAttribute("IsChasing") and k.char:GetAttribute("ChaseTargetUserId") == lp.UserId
                local whyE
                local pingE = 0
                pcall(function() pingE = lp:GetNetworkPing() end)
                local needE = math.min(pingE, 0.25) + startupEst()
                local hitInE = ((P.earlyKs and P.earlyKs[id]) or EARLY_ANIMS[id]) * d
                local missE = P.rayGate and rayMiss(k, hrp.Position) or 0
                local zoneE = kZone(k)
                local lwE = (d <= zoneE) and lungeVerdict(k, hrp) or nil
                if d > zoneE then whyE = ("ancang-ancang tapi killer %.0fm (> zona %.0fm)"):format(d, zoneE)
                elseif lwE then whyE = "ancang-ancang tapi " .. lwE
                elseif P.rayGate and missE > P.rayTol * 1.5 and d > P.rayMinD then whyE = ("ancang-ancang tapi garis bidik meleset %.1fm (toleransi %.1f x1.5)"):format(missE, P.rayTol)
                elseif not (chasingUs or d <= 10) then whyE = ("ancang-ancang tapi killer ga ngejar kita (%.0fm)"):format(d)
                elseif killerStunned(k) then whyE = "ancang-ancang tapi killer lagi stun"
                elseif nowE - (P.lastHitT or 0) < 0.3 then whyE = "ancang-ancang tapi baru abis hit"
                elseif P.lateSkip and hitInE < needE - 0.03 then whyE = ("ancang-ancang tapi pasti telat: ancang->hit ~%.2fs < latensi parry %.2fs (dagger dihemat)"):format(hitInE, needE) end
                plog("EARLY anim", id, ("| %.1fm | ngejar kita %s | ->"):format(d, tostring(chasingUs and true or false)), whyE and ("SKIP: " .. whyE) or "TEMBAK")
                if whyE then P.why, P.whyT = whyE, nowE P.whyK, P.whyKT = whyE, nowE return end
                P.lastEval = nil
                P.early = {id = id, t = nowE, d = d, k = k}
                if not (P.human or P.baitCheck) then
                    fireDelayed("ancang-ancang", k, id, kDelay(k))
                    return
                end
                local ping = 0
                pcall(function() ping = lp:GetNetworkPing() end)
                ping = math.min(ping, 0.25)
                local lead = math.min(startupEst() + ping, 0.5)
                local K = (P.earlyKs and P.earlyKs[id]) or EARLY_ANIMS[id]
                local tFire = nowE + math.max(0, K * d - lead)
                local d0 = d
                task.spawn(function()
                    while running and os.clock() < tFire do task.wait() end
                    local P3 = S.parry
                    local c3 = lp.Character
                    local h3 = c3 and c3:FindFirstChild("HumanoidRootPart")
                    if not (running and P3.on and h3 and k.hrp.Parent) then return end
                    local d3 = (h3.Position - k.hrp.Position).Magnitude
                    local why3
                    local lw3 = P3.lunge and (lungeVerdict(k, h3)) or nil
                    if os.clock() - (P3.firedT or 0) < 1 then why3 = "udah ditembak lewat jalur lain"
                    elseif (P3.lastHitT or 0) > nowE then why3 = "udah ada hit sebelum waktunya"
                    elseif d3 > 18 or d3 > d0 + 4 then why3 = ("killer ngejauh (%.1fm -> %.1fm), kemungkinan pancingan"):format(d0, d3)
                    elseif lw3 then why3 = "ketutup penghalang / di luar jangkauan lunge (dicek ulang pas mau nembak)"
                    elseif P3.baitCheck and (tFire - nowE) >= 0.03 then
                        local dot3 = aimDot(aimOf(k), k.hrp.Position, h3.Position)
                        plog("EARLY cek arah", ("dot %.2f (min %.2f) | tunggu %.2fs"):format(dot3, P3.baitDot, tFire - nowE))
                        if dot3 < P3.baitDot then why3 = ("killer muter kamera ke arah lain (dot %.2f) = rege bait"):format(dot3) end
                    end
                    plog("EARLY tunda", ("%.2fs"):format(tFire - nowE), ("| jarak %.1f -> %.1f | K %.3f | lead %.2f |"):format(d0, d3, K, lead), why3 and ("BATAL: " .. why3) or "TEMBAK")
                    if why3 then P3.why, P3.whyT = why3, os.clock() P3.whyK, P3.whyKT = why3, os.clock() return end
                    tryFire("ancang-ancang (ditunda)", k, id)
                end)
                return
            end
            local toUs = off.Unit
            local known = ATTACK_ANIMS[id] or learned[id]
            local closing = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot(toUs)
            local base = kZone(k)
            local reach = base
            local why
            if NOT_SWING[id] then why = "anim recovery, bukan serangan"
            elseif not (known or (P.detect and looksLikeSwing(tr))) then why = "serangan belum dikenal"
            elseif nopar[id] then why = "serangan ini ga bisa di-parry"
            elseif not known and nowT - (P.lastHitT or 0) < 0.6 then why = "tebakan: baru abis hit (anim recovery)"
            elseif not known and (k.char:GetAttribute("IsCarrying") or k.char:GetAttribute("Immobile") or k.char:GetAttribute("IsStunned")) then why = "tebakan: killer lagi bawa / ga gerak / stun"
            elseif not known and not (k.char:GetAttribute("IsChasing") and k.char:GetAttribute("ChaseTargetUserId") == lp.UserId) then
                why = "tebakan: killer ga lagi ngejar kita"
            elseif killerStunned(k) then why = "killer lagi stun (ga bisa nyerang)"
            elseif d > reach then why = ("killer %.0fm, di luar jarak (reach %.0fm)"):format(d, reach) P.lastSkip = {id = id, t = os.clock(), d = d}
            else
                local lwhy, linfo = lungeVerdict(k, hrp)
                if linfo then plog("LUNGE ayunan", id, "|", linfo, "->", lwhy and ("SKIP: " .. lwhy) or "ok") end
                if PARRY_LOG or PARRY_DEBUG then
                    -- diagnostik: atribut killer (nyari atribut lunge) sekali per killer, + ukur seberapa jauh killer beneran maju
                    P.kAttrSeen = P.kAttrSeen or setmetatable({}, {__mode = "k"})
                    if not P.kAttrSeen[k.char] then
                        P.kAttrSeen[k.char] = true
                        plog("KILLER ATTR", killerKey(k), attrDump(k.char))
                    end
                    if not lwhy then
                        task.spawn(function()
                            local kp0 = k.hrp.Position
                            local d0m = (hrp.Position - kp0).Magnitude
                            local mx, mn = 0, d0m
                            for _ = 1, 16 do
                                task.wait(0.05)
                                if not (k.hrp.Parent and hrp.Parent) then break end
                                local kp1 = k.hrp.Position
                                mx = math.max(mx, Vector3.new(kp1.X - kp0.X, 0, kp1.Z - kp0.Z).Magnitude)
                                mn = math.min(mn, (hrp.Position - kp1).Magnitude)
                            end
                            plog("UKUR", id, ("| jarak awal %.1f | killer maju maks %.1f | jarak terdekat ke kita %.1f (0.8 dtk)"):format(d0m, mx, mn))
                        end)
                    end
                end
                if lwhy then why = lwhy
                else
                    local ok, w = targetsUs(k, hrp)
                    if not ok then why = w
                    else
                        local near = (not known) and nearInteract(k, toUs)
                        if near then why = "killer lagi ngerjain " .. near end
                    end
                end
            end
            if why then
                P.why, P.whyT = why, os.clock()
                if known then P.whyK, P.whyKT = why, os.clock() plog("SKIP anim", id, "|", why) end
                return
            end
            local reason = known and "ayunan" or "ayunan (tebakan)"
            local function evalFire()
                local P2 = S.parry
                if not (running and P2.on and k.hrp.Parent) then return end
                local c2 = lp.Character
                local h2 = c2 and c2:FindFirstChild("HumanoidRootPart")
                if not h2 then return end
                local ok2, d2, dot2 = willHit(k, h2, HIT_T - EVAL_DELAY, id)
                P2.lastEval = {id = id, t = os.clock(), d = d2, dot = dot2}
                plog("EVAL anim", id, ("| d_prediksi %.1f (range %.1f) | dot %.2f (min %.2f) | jarak skrg %.1f | ->"):format(d2, kZone(k), dot2, P2.hitDot, (h2.Position - k.hrp.Position).Magnitude), (ok2 or not P2.hitOnly) and "TEMBAK" or "SKIP (ga bakal kena)")
                if P2.rayGate then
                    local offv = h2.Position - k.hrp.Position
                    local closing2 = 0
                    if offv.Magnitude > 0.01 then
                        closing2 = (k.hrp.AssemblyLinearVelocity - h2.AssemblyLinearVelocity):Dot(offv.Unit)
                    end
                    local miss, along = rayMiss(k, h2.Position)
                    local bad = miss > P2.rayTol and closing2 < P2.closeMin and d2 > P2.rayMinD
                    local cs = P2.inClose and P2.inClose[k.char]
                    local bl = Vector3.new(k.hrp.CFrame.LookVector.X, 0, k.hrp.CFrame.LookVector.Z)
                    local tu = Vector3.new(offv.X, 0, offv.Z)
                    local bodyDot = (bl.Magnitude > 0.1 and tu.Magnitude > 0.1) and bl.Unit:Dot(tu.Unit) or -1
                    plog("RAYGATE", id, (" | garis meleset %.1fm (toleransi %.1f) | sepanjang garis %.1fm | badan dot %.2f | closing %.1f (min %.1f) | di <=4m sejak %s | ->"):format(miss, P2.rayTol, along, bodyDot, closing2, P2.closeMin, cs and ("%.2fs"):format(os.clock() - cs) or "-"), bad and "SKIP" or "ok")
                    if bad then
                        P2.why, P2.whyT = (" garis bidik killer meleset %.1fm dari kita (toleransi %.1f)"):format(miss, P2.rayTol), os.clock()
                        P2.whyK, P2.whyKT = P2.why, P2.whyT
                        return
                    end
                elseif P2.aimGate then
                    local offv = h2.Position - k.hrp.Position
                    local closing2 = 0
                    if offv.Magnitude > 0.01 then
                        closing2 = (k.hrp.AssemblyLinearVelocity - h2.AssemblyLinearVelocity):Dot(offv.Unit)
                    end
                    local bad = dot2 < P2.aimMin and d2 > 2.5 and closing2 < P2.closeMin
                    local cs = P2.inClose and P2.inClose[k.char]
                    plog("AIMGATE", id, (" | dot %.2f (min %.2f) | closing %.1f (min %.1f) | d_prediksi %.1f | di <=4m sejak %s | ->"):format(dot2, P2.aimMin, closing2, P2.closeMin, d2, cs and ("%.2fs"):format(os.clock() - cs) or "-"), bad and "SKIP" or "ok")
                    if bad then
                        P2.why, P2.whyT = (" ayunan ga ngadep kita (dot %.2f, closing %.1f)"):format(dot2, closing2), os.clock()
                        P2.whyK, P2.whyKT = P2.why, P2.whyT
                        return
                    end
                end
                if P2.baitCheck and dot2 < P2.swingDot and d2 > 2 then
                    P2.why, P2.whyT = (" arah kamera killer dot %.2f < min %.2f"):format(dot2, P2.swingDot), os.clock()
                    P2.whyK, P2.whyKT = P2.why, P2.whyT
                    plog("SKIP anim", id, ("| arah kamera dot %.2f < min %.2f (anti rege bait jalur ayun) | %.1fm"):format(dot2, P2.swingDot, d2))
                    return
                end
                if P2.hitOnly and not ok2 then
                    P2.why, P2.whyT = ("ayunan diprediksi meleset (d %.1f > %.1f / dot %.2f)"):format(d2, kZone(k), dot2), os.clock()
                    P2.whyK, P2.whyKT = P2.why, P2.whyT
                    return
                end
                local lg = idLag[id]
                local lagD = lagPredict(id, d2)
                if (lg and lg.n >= 2) or lagD then
                    local png = 0
                    pcall(function() png = lp:GetNetworkPing() end)
                    png = math.min(png, 0.25)
                    local avg, need = lagD or (lg.sum / lg.n), png + startupEst()
                    if P2.lateSkip and avg < need then
                        P2.why, P2.whyT = ("serangan pasti telat (jeda %.2fs < latensi parry %.2fs)"):format(avg, need), os.clock()
                        P2.whyK, P2.whyKT = P2.why, P2.whyT
                        plog("SKIP anim", id, "| pasti telat: jeda anim->hit", (lagD and "(prediksi @ %.1fm)" or "(rata2)"):format(d2), ("%.3fs"):format(avg), "< latensi parry", ("%.3fs"):format(need), "| dagger dihemat biar ga kena cooldown 60 dtk")
                        return
                    end
                end
                fireDelayed(reason, k, id, kDelayAt(k, d2))
            end
            if EVAL_DELAY > 0 then task.delay(EVAL_DELAY, evalFire) else evalFire() end
        end))
    end
    local hits, watched = {}, setmetatable({}, {__mode = "k"})
    local function watchHum(hum, mine)
        if watched[hum] then return end
        watched[hum] = true
        local last = hum.Health
        track(hum.HealthChanged:Connect(function(h)
            local drop = h < last - 0.5
            last = h
            if not drop then return end
            S.parry.lastHitT = os.clock()
            local vh = hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
            if not vh then return end
            local now = os.clock()
            local best
            for i = 1, #recent do
                local e = recent[i]
                local dt = now - e.t
                if dt <= 0.6 and dt >= 0.03 and (vh.Position - e.pos).Magnitude <= 22 then
                    if not best or (e.swing and not best.swing) then best = e end
                end
            end
            if mine then
                local rl, seenR = {}, {}
                for i = 1, #recent do
                    local e = recent[i]
                    if now - e.t <= 1.2 and not seenR[e.id] then seenR[e.id] = true rl[#rl + 1] = ("%s(-%.2fs)"):format(e.id, now - e.t) end
                end
                plog("RECENT anim <= 1.2s sebelum hit:", #rl > 0 and table.concat(rl, ", ") or "-")
                local Ee = S.parry.early
                if Ee and not Ee.cal and now - Ee.t > 0.05 and now - Ee.t < 1.5 then
                    Ee.cal = true
                    local ks = S.parry.earlyKs
                    if not ks then ks = {} S.parry.earlyKs = ks end
                    local oldK = ks[Ee.id] or EARLY_ANIMS[Ee.id] or 0.04
                    local obs = (now - Ee.t) / math.max(Ee.d, 1)
                    ks[Ee.id] = math.min(0.12, math.max(0.015, oldK * 0.6 + obs * 0.4))
                    plog("KALIBRASI ancang->hit", Ee.id, ("| %.2fs @ %.1fm | K %.3f -> %.3f"):format(now - Ee.t, Ee.d, oldK, ks[Ee.id]))
                end
                if best and best.id and not NOT_SWING[best.id] then
                    local lg = idLag[best.id]
                    if not lg then lg = {n = 0, sum = 0} idLag[best.id] = lg end
                    if lg.n < 20 then lg.n = lg.n + 1 lg.sum = lg.sum + (now - best.t) end
                    if (now - best.t) < 1 then lagAdd(best.id, (vh.Position - best.pos).Magnitude, now - best.t) end
                    saveP()
                end
                plog("HIT KITA | HP", ("%.0f/%.0f"):format(hum.Health, hum.MaxHealth), "| anim", best and best.id or "?", "| Parry", tostring(hum.Parent and hum.Parent:GetAttribute("Parry")), "| sejak FIRE", S.parry.firedT and ("%.3fs"):format(now - S.parry.firedT) or "-")
                local ls = S.parry.lastSkip
                if ls and (not best or ls.id == best.id) and now - ls.t <= 0.8 and ls.d > (idReach[ls.id] or S.parry.dist) then
                    local old = idReach[ls.id] or S.parry.dist
                    idReach[ls.id] = math.min(ls.d + 1.5, 22)
                    plog("KALIBRASI per-anim", ls.id, "| reach", ("%.1f -> %.1f"):format(old, idReach[ls.id]))
                    saveP()
                    notify("Auto parry: kalibrasi", "jangkauan serangan itu dilebarin dari hit tadi")
                    S.parry.lastSkip = nil
                end
                local pd = S.parry.pending
                if pd and not pd.done and now - pd.t <= 0.8 then
                    pd.pierced, pd.pid = true, best and best.id
                    resolvePending(pd)
                end
                local Pd = S.parry
                if Pd.on and now - (Pd.hitNotifT or 0) > 1.5 then
                    local nearK = best ~= nil
                    if not nearK then
                        for _, kk in ipairs(getKillers()) do
                            if kk.hrp.Parent and (kk.hrp.Position - vh.Position).Magnitude <= 25 then nearK = true break end
                        end
                    end
                    if nearK then
                        local since = Pd.firedT and (now - Pd.firedT) or nil
                        local why
                        local keepRes = false
                        if since and since <= 1.0 then
                            if since < 0.25 then why = ("TELAT: parry ditembak %.2fs sebelum hit (parry belum nyala / anim killer telat kebaca)"):format(since)
                            else why = ("tembus: parry ditembak %.2fs sebelum hit"):format(since) keepRes = true end
                        elseif (Pd.whyK and now - (Pd.whyKT or 0) < 1.5) or (Pd.nfWhy and now - (Pd.nfT or 0) < 1.5) then
                            local wOK = Pd.whyK and now - (Pd.whyKT or 0) < 1.5
                            local nOK = Pd.nfWhy and now - (Pd.nfT or 0) < 1.5
                            if nOK and (not wOK or (Pd.nfT or 0) >= (Pd.whyKT or 0)) then why = "ga bisa nembak: " .. tostring(Pd.nfWhy)
                            else why = "di-skip: " .. Pd.whyK end
                        else why = "ga ada anim serang ke-detect (anim belum dikenal?)" end
                        Pd.hitNotifT = now
                        if not keepRes then Pd.res, Pd.resT = "KENA HIT, " .. why, now end
                        plog("HIT DIAG |", why)
                        if Pd.notifFail ~= false then notify("Parry gagal", pubWhy(why)) end
                    end
                end
            end
            if best and S.parry.learn and not (learned[best.id] or ATTACK_ANIMS[best.id]) then
                hits[best.id] = (hits[best.id] or 0) + 1
                if best.swing or hits[best.id] >= 2 then addLearn(best.id, mine and "hit kita" or "hit survivor lain") end
            end
        end))
    end
    local function watchAll()
        for _, pl in ipairs(Players:GetPlayers()) do
            local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
            if hum and roleOf(pl) ~= "killer" then watchHum(hum, pl == lp) end
        end
    end
    local function parryTick()
        local P = S.parry
        if not (running and (P.on or P.aggr)) then render("Status: OFF") return end
        if not S.awake("dagger") then render("Status: tidur (bukan dagger / lagi killer)") return end
        local ks = getKillers()
        for _, k in ipairs(ks) do hookKiller(k) end
        watchAll()
        watchParryAttr()
        local ch, hum, hrp = ready()
        if not ch then render("Status: " .. hum) return end
        local ping = 0
        pcall(function() ping = lp:GetNetworkPing() end)
        local nd, nkk = math.huge, nil
        for _, k in ipairs(ks) do
            local off = hrp.Position - k.hrp.Position
            local d = off.Magnitude
            if d > 0 then
                if d < nd then nd, nkk = d, k end
                if P.aggr and d <= P.dist * 1.6 and k.char:GetAttribute("IsChasing") and k.char:GetAttribute("ChaseTargetUserId") == lp.UserId then
                    local u = off.Unit
                    local closing = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot(u)
                    if closing > 4 and d / closing <= 0.4 + ping / 2 and targetsUs(k, hrp) and not nearInteract(k, u) then tryFire("predict", k) end
                end
            end
        end
        if P.on then
            local nowC = os.clock()
            P.inClose = P.inClose or setmetatable({}, {__mode = "k"})
            for _, k in ipairs(ks) do
                local dC = (hrp.Position - k.hrp.Position).Magnitude
                if dC <= 4 then
                    if not P.inClose[k.char] then P.inClose[k.char] = nowC end
                elseif dC > 5 then
                    P.inClose[k.char] = nil
                end
            end
        end
        if P.close and P.on then
            local nowP = os.clock()
            if nowP - (P.closeT or 0) > 1.0 and nowP - (P.lastHitT or 0) > 3.0 and nowP - (P.lastAtkT or 0) > 3.0 then
                for _, k in ipairs(ks) do
                    local ck = k.char
                    if ck:GetAttribute("IsChasing") and ck:GetAttribute("ChaseTargetUserId") == lp.UserId
                        and not (ck:GetAttribute("IsCarrying") or ck:GetAttribute("Immobile") or ck:GetAttribute("IsStunned")) then
                        local off = hrp.Position - k.hrp.Position
                        local d = off.Magnitude
                        if d > 0 and d <= P.closeR then
                            local u = off.Unit
                            local closing = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot(u)
                            local adot = aimDot(aimOf(k), k.hrp.Position, hrp.Position)
                            if closing > -8 and not nearInteract(k, u) then
                                P.closeT = nowP
                                plog("CLOSE-FIRE", k.char.Name, (" | %.1fm | closing %.1f | dot %.2f | ping %.3f"):format(d, closing, adot, ping))
                                tryFire("dekat", k)
                                break
                            end
                        end
                    end
                end
            end
        end
        if P.pre and P.on then
            local nowP = os.clock()
            if nowP - (P.preT or 0) > 1.0 and nowP - (P.lastHitT or 0) > 1.0 then
                for _, k in ipairs(ks) do
                    local ck = k.char
                    if ck:GetAttribute("IsChasing") and ck:GetAttribute("ChaseTargetUserId") == lp.UserId
                        and not (ck:GetAttribute("IsCarrying") or ck:GetAttribute("Immobile") or ck:GetAttribute("IsStunned")) then
                        local off = hrp.Position - k.hrp.Position
                        local d = off.Magnitude
                        if d > 0 and d <= 12 then
                            local u = off.Unit
                            local closing = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot(u)
                            local adot = aimDot(aimOf(k), k.hrp.Position, hrp.Position)
                            if (d <= 5.5 or (closing > 3 and d / closing <= 0.35 + ping)) and adot >= 0.5 and not nearInteract(k, u) then
                                P.preT = nowP
                                plog("PRE-FIRE", k.char.Name, ("| %.1fm | closing %.1f | dot %.2f | ping %.3f"):format(d, closing, adot, ping))
                                tryFire("preemptive", k)
                                break
                            end
                        end
                    end
                end
            end
        end
        local lgS = ""
        if P.lunge and nkk then
            local lgL = lungeLen(nkk)
            lgS = lgL and (" | lunge %.1fm"):format(lgL) or " | lunge ? (pakai zona lama)"
        end
        render(nd < math.huge and ("Status: siap | killer terdekat %.0fm%s%s"):format(nd, (P.match and nkk) and (" (" .. killerKey(nkk) .. ")") or "", lgS) or "Status: siap | ga ada killer")
    end
    task.spawn(function()
        while running do
            local t0 = RS.prof.on and os.clock()
            pcall(parryTick)
            if t0 then RS.prof.add("parryTick", t0) end
            task.wait(0.05)
        end
    end)
    local RING_MAX, DASH_W, DASH_H = 64, 0.3, 0.12
    local ring = {folder = Instance.new("Folder"), pool = {}, act = {}, cfs = {}, n = 0, len = 0, a = 0, hot = 0,
        near = false, inZone = false, spin = 0, tr = -1, col = nil}
    ring.folder.Name = tostring(math.random(1000000, 9999999))
    S.parryCircle = ring.folder
    for i = 1, RING_MAX do
        local p = Instance.new("Part")
        p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
        p.Material = Enum.Material.Neon
        p.Transparency = 1
        p.Size = Vector3.new(1, DASH_H, DASH_W)
        ring.pool[i] = p
    end
    local function ringCount(n)
        ring.n, ring.len, ring.tr, ring.col = n, 0, -1, nil
        ring.act, ring.cfs = {}, {}
        for i = 1, RING_MAX do
            local p = ring.pool[i]
            if i <= n then
                ring.act[i] = p
                p.Parent = ring.folder
            else
                p.Parent = nil
            end
        end
    end
    local ringKs, ringT, ringSelfK = {}, 0, false
    -- circle is visual only: radius = zona nearest killer (dist + BonusDist), auto parry hitung sendiri lewat kZone()
    track(RS.RenderStepped:Connect(function(dt)
        local okR, errR = pcall(function()
            local P = S.parry
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local cam = workspace.CurrentCamera
            if not (hrp and hum and cam) then
                ring.a = 0
                if ring.folder.Parent then ring.folder.Parent = nil end
                return
            end
            local r = P.circR or P.dist
            local want = false
            if P.on and P.circle and not S.lobby and hum.Health > 0 and S.awake("dagger") then
                local now = os.clock()
                if now - ringT > 0.12 then
                    ringT = now
                    ringSelfK = roleOf(lp) == "killer"
                    ringKs = getKillers()
                end
                if not ringSelfK then
                    local nd, p0, nk = math.huge, hrp.Position, nil
                    for _, k in ipairs(ringKs) do
                        if k.char ~= ch and k.hrp.Parent then
                            local d = (k.hrp.Position - p0).Magnitude
                            if d < nd then nd, nk = d, k end
                        end
                    end
                    if nk and not P.circR then r = kZone(nk) end
                    local show = P.circShow or 60
                    ring.near = nd <= r + (ring.near and show + 4 or show)
                    ring.inZone = nd <= r
                    want = ring.near or show >= 60
                end
            else
                ring.near, ring.inZone = false, false
            end
            local target = want and 1 or 0
            if ring.a ~= target then
                ring.a = ring.a + (target - ring.a) * math.min(1, dt * (want and 10 or 7))
                if math.abs(target - ring.a) < 0.01 then ring.a = target end
            end
            if ring.a <= 0 then
                if ring.folder.Parent then ring.folder.Parent = nil end
                return
            end
            if ring.folder.Parent ~= cam then ring.folder.Parent = cam end
            local n = math.clamp(math.floor(r * 2.6 + 0.5), 20, RING_MAX)
            if n ~= ring.n then ringCount(n) end
            local act, cfs = ring.act, ring.cfs
            ring.hot = ring.hot + ((ring.inZone and want) and 1 - ring.hot or -ring.hot) * math.min(1, dt * 8)
            local e = ring.a * ring.a * (3 - 2 * ring.a)
            local tr = 1 - (1 - (0.3 - 0.22 * ring.hot)) * e
            if math.abs(tr - ring.tr) > 0.004 then
                ring.tr = tr
                for i = 1, n do act[i].Transparency = tr end
            end
            if P.color ~= ring.col then
                ring.col = P.color
                for i = 1, n do act[i].Color = P.color end
            end
            local step = 2 * math.pi / n
            local len = 2 * r * math.sin(step * 0.55 / 2)
            if math.abs(len - ring.len) > 0.005 then
                ring.len = len
                local sz = Vector3.new(len, DASH_H, DASH_W)
                for i = 1, n do act[i].Size = sz end
            end
            ring.spin = (ring.spin + dt * 0.3) % (2 * math.pi)
            local c = hrp.Position - Vector3.new(0, hrp.Size.Y / 2 + hum.HipHeight - 0.2, 0)
            for i = 1, n do
                local ang = ring.spin + (i - 1) * step
                local s, co = math.sin(ang), math.cos(ang)
                -- X axis = tangent, Y = up, so each dash lies flat along the ring
                cfs[i] = CFrame.fromMatrix(Vector3.new(c.X + co * r, c.Y, c.Z + s * r), Vector3.new(-s, 0, co), Vector3.yAxis)
            end
            if not pcall(workspace.BulkMoveTo, workspace, act, cfs, Enum.BulkMoveMode.FireCFrameChanged) then
                for i = 1, n do act[i].CFrame = cfs[i] end
            end
        end)
        if not okR and not ring.warned then
            ring.warned = true
            warn("[CUQY] garis zona parry error: " .. tostring(errR))
        end
    end))
end parryInit() end
do
-- Outer locals expected by vd_mobile.lua's auxiliary DBD alert block.
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
-- cuqy Ror Silent Aim TOF implementation (source block, UI removed).
do
-- Pistol X Predict source integrated as CUQYPUQY's complete Silent Aim TOF implementation.
local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")

local LP        = Players.LocalPlayer
local unloaded  = false
local connections = {}
local function track(conn)
    table.insert(connections, conn)
    return conn
end

local function getTOFGunPart(ch)
    local tool = ch and ch:FindFirstChild("Twist of Fate", true)
    if not tool then return nil end
    local rightArm = tool:FindFirstChild("Right Arm", true)
    if rightArm then
        for _, name in ipairs({ "gun", "EmperorGun" }) do
            local gun = rightArm:FindFirstChild(name)
            if gun then
                if gun:IsA("BasePart") then return gun end
                local part = gun:FindFirstChildWhichIsA("BasePart", true)
                if part then return part end
            end
        end
    end
    if tool:IsA("BasePart") then return tool end
    return tool:FindFirstChildWhichIsA("BasePart", true)
end

local function getTOFLaserOrigin(ch)
    local gunPart = getTOFGunPart(ch)
    return gunPart and gunPart.Position or nil
end

local State = {}

-- ============================================================
-- MOTION (legacy predictor, dipakai kalau SmartPredict = false)
-- ============================================================
State.Motion = {}
do
    local M   = State.Motion
    local exp = math.exp
    function M.Regress(list, tn, window, tau)
        if not list then return nil end
        local sw, sdt, sdt2, n = 0, 0, 0, 0
        local sp, sdtp = Vector3.zero, Vector3.zero
        for i = #list, 1, -1 do
            local e = list[i]
            local dt = e.t - tn
            if dt < -window then break end
            local w = exp(dt / tau)
            sw   = sw   + w
            sdt  = sdt  + w * dt
            sdt2 = sdt2 + w * dt * dt
            sp   = sp   + e.p * w
            sdtp = sdtp + e.p * (w * dt)
            n    = n + 1
        end
        if n < 3 then return nil end
        local denom = sw * sdt2 - sdt * sdt
        if denom < 1e-9 then return nil end
        local slope = (sdtp * sw - sp * sdt) / denom
        local c     = (sp - slope * sdt) / sw
        return slope, c, n
    end
    function M.Estimate(list)
        if not list or #list < 4 then return nil end
        local tn = list[#list].t
        local vS = M.Regress(list, tn, 0.14, 0.07)
        local vL = M.Regress(list, tn, 0.40, 0.2)
        if not vS and not vL then return nil end
        if not vS then return vL, Vector3.zero, false end
        if not vL then return vS, Vector3.zero, false end
        local fs, fl = Vector3.new(vS.X, 0, vS.Z), Vector3.new(vL.X, 0, vL.Z)
        local reversal = fl.Magnitude > 2 and fs.Magnitude > 2 and fs:Dot(fl) < 0
        local vel = reversal and vS or (vS * 0.7 + vL * 0.3)
        local acc = (vS - vL) / 0.12
        if acc.Magnitude > 50 then acc = acc.Unit * 50 end
        return vel, acc, reversal
    end
end

-- ============================================================
-- HIGHLIGHT MARK
-- ============================================================
do
    local marks = {}
    local function setNameColor(char, color)
        pcall(function()
            local bb  = char and char:FindFirstChild("PE_Text")
            local box = bb and bb:FindFirstChild("Box")
            local row = box and box:FindFirstChild("NameRow")
            local lbl = row and row:FindFirstChild("NameText")
            if lbl and lbl:IsA("TextLabel") then lbl.TextColor3 = color end
        end)
    end
    local function clear(key)
        local m = marks[key]
        if not m then return end
        marks[key] = nil
        if m.highlight then pcall(function() m.highlight:Destroy() end) end
        if m.char then
            local stillMarked, activeColor = false, nil
            for _, other in pairs(marks) do
                if other.char == m.char then
                    stillMarked = true
                    activeColor = other.color
                    break
                end
            end
            if stillMarked then
                setNameColor(m.char, activeColor or Color3.fromRGB(255, 40, 40))
            else
                setNameColor(m.char, Color3.fromRGB(240, 240, 248))
            end
        end
    end
    State.ClearMark = clear
    State.SetMark = function(key, char, color)
        if not char or not char.Parent then return clear(key) end
        local m = marks[key]
        if m and m.char == char and m.highlight and m.highlight.Parent == char then
            m.highlight.FillColor         = color
            m.highlight.OutlineColor      = Color3.new(1, 1, 1)
            m.highlight.FillTransparency  = 0
            m.highlight.OutlineTransparency = 0
            m.color = color
            setNameColor(char, color)
            return
        end
        clear(key)
        local hl = Instance.new("Highlight")
        hl.Name    = "CUQYPUQY_TargetHighlight_" .. tostring(key)
        hl.Adornee = char
        hl.FillColor    = color
        hl.OutlineColor = Color3.new(1, 1, 1)
        hl.FillTransparency    = 0
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent    = char
        setNameColor(char, color)
        marks[key] = { char = char, highlight = hl, color = color }
    end
end

-- ============================================================
-- AIM HOLD (FireServer sniffer)
-- ============================================================
State.AimHold = { held = false, ok = false, tried = false }
do
    local AH  = State.AimHold
    local old
    AH.Install = function()
        if AH.tried then return end
        AH.tried = true
        if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
        local wrapf = newcclosure or function(f) return f end
        local ok = pcall(function()
            old = hookmetamethod(game, "__namecall", wrapf(function(self, ...)
                local method = getnamecallmethod()
                if setnamecallmethod then setnamecallmethod(method) end
                if not unloaded and method == "FireServer" and typeof(self) == "Instance"
                   and self.Name == "AimHold" and self.ClassName == "RemoteEvent" then
                    local v = select(2, ...)
                    if type(v) == "boolean" then AH.held = v end
                end
                if setnamecallmethod then setnamecallmethod(method) end
                return old(self, ...)
            end))
        end)
        AH.ok = ok and old ~= nil
    end
end

-- ============================================================
-- TOF SETTINGS
-- ============================================================
State.TOFSilent = {
    Enabled    = false,
    FOV        = 360,
    Predict    = false,
    ZigZag     = false,
    LeadScale  = 100,
    ShowCircle = false,
    ShowLaser  = true,
    -- ===== SMART PREDICT =====
    SmartPredict = true,   -- master: pakai sistem baru (fallback ke lama kalau false)
    UseSnap      = true,   -- pakai snapshot server (NetRemote) untuk velocity akurat
    UseTravel    = true,   -- belajar waktu terbang peluru otomatis
    WallCheck    = true,   -- clamp lead kalau ketemu dinding
    Windup       = 0.05,   -- jeda dasar sebelum learning aktif
    LineSmooth   = 70,     -- 0 = mentah, 100 = halus (garis preview saja)
}

-- ============================================================
-- SMART PREDICTION MODULE
-- ============================================================
State.SmartPredict = (function()
    local T  = State.TOFSilent
    local SP = {}

    -- VD = Value Data: nilai yang dipelajari otomatis dari tembakan asli
    local VD = {
        TOF_HitGainN    = 1,     -- gain lead jarak dekat
        TOF_HitGainM    = 1,     -- gain lead jarak sedang
        TOF_HitGainF    = 1,     -- gain lead jarak jauh
        TOF_TravelK     = 0.5,   -- faktor waktu terbang
        TOF_BulletSpeed = 800,   -- kecepatan peluru (auto-update dari server)
        TOF_DelayAuto   = nil,   -- delay tembak terpelajari (nil = belum)
    }
    SP.VD = VD

    local Track   = setmetatable({}, { __mode = "k" })
    local SnapBuf = {}
    local Shot    = nil
    local LastPred, LastReal = nil, nil
    local RawMode = false
    local LastVel, LastMult, LastBase, LastVB = nil, 1, 0, 800

    function SP.Ping()
        local p = 0.08
        pcall(function() p = math.clamp(LP:GetNetworkPing(), 0, 0.35) end)
        return p
    end

    function SP.Delay()
        if tonumber(VD.TOF_DelayAuto) then
            return math.clamp(VD.TOF_DelayAuto, 0.05, 1.5)
        end
        return (tonumber(T.Windup) or 0.05) + SP.Ping() * 0.8
    end

    local function Band(d) return d < 15 and "N" or (d < 35 and "M" or "F") end
    SP.Band = Band

    function SP.ArcDisp(vel, omega, Tm)
        local N, dt = 6, Tm / 6
        local rot = CFrame.Angles(0, omega * dt, 0)
        local pos, dir = Vector3.zero, vel
        for _ = 1, N do
            pos = pos + dir * dt
            dir = rot:VectorToWorldSpace(dir)
        end
        return pos
    end

    function SP.ConfEff(S)
        if math.abs(S.omega or 0) > 0.35 then return math.max(S.conf, 0.6) end
        return S.conf
    end

    -- ---------- VisualizeBullet hook: belajar delay & gain ----------
    local hooked = setmetatable({}, { __mode = "k" })
    local function HookBullet(r)
        if hooked[r] then return end
        hooked[r] = true
        r.OnClientEvent:Connect(function(origin, endp, spd)
            local sh = Shot
            if not sh or sh.used or typeof(origin) ~= "Vector3" or typeof(endp) ~= "Vector3" then return end
            local dt = os.clock() - sh.t
            if dt < 0.05 or dt > 1.6 then return end
            local ch  = LP.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if not hrp or (origin - hrp.Position).Magnitude > 15 then return end
            sh.used = true
            if type(spd) == "number" and spd > 5 then VD.TOF_BulletSpeed = spd end
            local cur = tonumber(VD.TOF_DelayAuto)
            VD.TOF_DelayAuto = cur and (cur + (dt - cur) * 0.3) or dt
            if sh.real and sh.aim and sh.tc and sh.vel then
                task.delay(0.1, function()
                    local root = sh.tc:FindFirstChild("HumanoidRootPart") or sh.tc:FindFirstChild("Torso")
                    if not (root and root.Parent) then return end
                    local real, aim = sh.real, sh.aim
                    local L  = Vector3.new(aim.X - real.X, 0, aim.Z - real.Z)
                    local D  = Vector3.new(root.Position.X - real.X, 0, root.Position.Z - real.Z)
                    local vh = Vector3.new(sh.vel.X, 0, sh.vel.Z)
                    if L.Magnitude <= 2 or vh.Magnitude <= 2 or D.Magnitude < 0.5 then return end
                    if D:Dot(vh) <= 0 or D.Unit:Dot(vh.Unit) < 0.6 then return end
                    local vb = sh.vb or 200
                    local travel = (sh.d or 0) / vb
                    if T.UseTravel and travel >= 0.1 then
                        local tTrue = D:Dot(vh) / vh:Dot(vh)
                        local tUsed = tTrue / math.max(sh.mult or 1, 0.2)
                        local kTrue = (tUsed - (sh.base or 0)) / travel
                        local k = tonumber(VD.TOF_TravelK) or 0.5
                        VD.TOF_TravelK = math.clamp(k + (math.clamp(kTrue, 0, 2.5) - k) * 0.25, 0, 2.5)
                    else
                        local ratio = math.clamp(D:Dot(L) / L:Dot(L), 0, 2.5)
                        local key = "TOF_HitGain" .. (sh.band or "M")
                        local g = tonumber(VD[key]) or 1
                        VD[key] = math.clamp(g + (g * ratio - g) * 0.3, 0.3, 2)
                    end
                end)
            end
        end)
    end

    task.spawn(function()
        local rs = game:GetService("ReplicatedStorage")
        local function try(d)
            if d.Name == "VisualizeBullet"
               and (d:IsA("RemoteEvent") or d.ClassName == "UnreliableRemoteEvent") then
                pcall(HookBullet, d)
            end
        end
        for _, d in ipairs(rs:GetDescendants()) do try(d) end
        rs.DescendantAdded:Connect(try)
    end)

    -- ---------- NetRemote snapshot (posisi server ~30Hz) ----------
    task.spawn(function()
        local rs = game:GetService("ReplicatedStorage")
        local r = rs:WaitForChild("Remotes", 15)
        r = r and r:WaitForChild("Mechanics", 15)
        r = r and r:WaitForChild("NetRemote", 15)
        if not r then return end
        r.OnClientEvent:Connect(function(pkt)
            if not (T.SmartPredict and T.UseSnap) then return end
            if type(pkt) ~= "table" or pkt.kind ~= "Snapshot" then return end
            local dd = pkt.data
            if type(dd) ~= "table" or type(dd.players) ~= "table" or type(dd.t) ~= "number" then return end
            local nowc = os.clock()
            for _, pe in pairs(dd.players) do
                if type(pe) == "table" and typeof(pe.pos) == "Vector3" and type(pe.id) == "number" then
                    local e = SnapBuf[pe.id]
                    if not e then e = { s = {} }; SnapBuf[pe.id] = e end
                    local sb = e.s
                    local last = sb[#sb]
                    if not last or dd.t > last.ts then
                        if last and (pe.pos - last.pos).Magnitude / math.max(dd.t - last.ts, 0.001) > 250 then
                            e.s = {}; sb = e.s
                        end
                        sb[#sb + 1] = { ts = dd.t, pos = pe.pos, tl = nowc }
                        while #sb > 24 do table.remove(sb, 1) end
                    end
                end
            end
        end)
    end)

    function SP.GetSnap(char)
        local pl = char and Players:GetPlayerFromCharacter(char)
        local e  = pl and SnapBuf[pl.UserId]
        if not e then return nil end
        local sb, n = e.s, #(e.s)
        if n < 3 then return nil end
        local last = sb[n]
        if os.clock() - last.tl > 0.4 then return nil end
        local function seg(t0, t1)
            local a, b
            for i = 1, n do
                local x   = sb[i]
                local age = last.ts - x.ts
                if age >= t0 and age <= t1 then
                    if not a then a = x end
                    b = x
                end
            end
            if a and b and b.ts - a.ts >= 0.07 then
                local v = (b.pos - a.pos) / (b.ts - a.ts)
                return Vector3.new(v.X, 0, v.Z), v.Y
            end
        end
        local w0, vy = seg(0, 0.15)
        if not w0 then return nil end
        local vNow = seg(0, 0.1)
        local vs = vNow or w0
        if vs.Magnitude < 1 then vs = Vector3.zero end
        local w1, w2 = seg(0.15, 0.3), seg(0.3, 0.45)
        local conf, omega = 1, 0
        local function turn(a, b)
            if not (a and b) or a.Magnitude < 2 or b.Magnitude < 2 then return nil end
            local phi = math.atan2(a.Z, a.X) - math.atan2(b.Z, b.X)
            if phi > math.pi then phi = phi - 2*math.pi elseif phi < -math.pi then phi = phi + 2*math.pi end
            return phi
        end
        local flips = 0
        if w0 and w1 and w0.Magnitude > 2 and w1.Magnitude > 2 and w0.Unit:Dot(w1.Unit) < 0.2 then flips = flips + 1 end
        if w1 and w2 and w1.Magnitude > 2 and w2.Magnitude > 2 and w1.Unit:Dot(w2.Unit) < 0.2 then flips = flips + 1 end
        if flips >= 2 then
            local net = seg(0, 0.45)
            vs = net or Vector3.zero
            if vs.Magnitude < 1.5 then vs = Vector3.zero end
            return { pos = last.pos, tl = last.tl, vel = vs, vy = vy or 0, conf = 0.6, omega = 0 }
        end
        local p1, p2 = turn(w1, w0), turn(w2, w1)
        if p1 and p2 and math.abs(p1) > 0.08 and math.abs(p2) > 0.08 then
            if p1 * p2 > 0 then
                omega = math.clamp((p1 + p2) / 2 / 0.15, -8, 8)
            else
                conf = 0.5
            end
        end
        return { pos = last.pos, tl = last.tl, vel = vs, vy = vy or 0, conf = conf, omega = omega }
    end

    function SP.SampleVel(char)
        local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
        if not (root and root:IsA("BasePart")) then return end
        local S = Track[char]
        if not S then
            S = { s = {}, pend = {}, mAuto = 1, conf = 1, omega = 0,
                  vShort = Vector3.zero, lead = Vector3.zero, leadT = 0, lastPend = 0 }
            Track[char] = S
        end
        local now, pos = os.clock(), root.Position
        local s = S.s
        local last = s[#s]
        if last then
            if now - last.t < 0.004 then return end
            if (pos - last.pos).Magnitude / (now - last.t) > 200 then
                S.s = {}; S.pend = {}; S.lead = Vector3.zero; s = S.s
            end
        end
        s[#s + 1] = { t = now, pos = pos }
        while #s > 2 and now - s[1].t > 0.45 do table.remove(s, 1) end

        local function seg(t0, t1)
            local a, b
            for i = 1, #s do
                local e = s[i]
                if e.t >= now - t1 and e.t <= now - t0 then
                    if not a then a = e end
                    b = e
                end
            end
            if a and b and b.t - a.t >= 0.04 then
                local v = (b.pos - a.pos) / (b.t - a.t)
                return Vector3.new(v.X, 0, v.Z), v.Y
            end
        end
        local vs, vy = seg(0, 0.15)
        vs = vs or Vector3.zero
        S.vy = vy or 0
        if vs.Magnitude < 1 then vs = Vector3.zero end
        local vl = seg(0.15, 0.4)
        local conf = 1
        if vl and vs.Magnitude > 1 and vl.Magnitude > 1 then
            conf = math.clamp(vs.Unit:Dot(vl.Unit), 0.25, 1)
        end
        S.vShort, S.conf = vs, conf
        if vl and vs.Magnitude > 2 and vl.Magnitude > 2 then
            local phi = math.atan2(vl.Z, vl.X) - math.atan2(vs.Z, vs.X)
            if phi > math.pi then phi = phi - 2*math.pi elseif phi < -math.pi then phi = phi + 2*math.pi end
            S.omega = S.omega * 0.5 + math.clamp(phi / 0.2, -8, 8) * 0.5
        else
            S.omega = S.omega * 0.8
        end

        S.vIn, S.stopping, S.air = nil, false, false
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            local md  = hum.MoveDirection
            local mdh = Vector3.new(md.X, 0, md.Z)
            if mdh.Magnitude > 0.1 then
                if not S.hadInput then S.inT0 = now; S.holdT0 = now end
                local dirNow = mdh.Unit
                if S.inDir and S.inDir:Dot(dirNow) < 0.9 then S.inT0 = now end
                S.inDir = dirNow
                S.hadInput = true
                local wsNow = hum.WalkSpeed
                if wsNow > 0 and (now - (S.holdT0 or now)) > 0.15 and vs.Magnitude < 0.3 * wsNow then
                    if not S.blocked then S.blocked = true; S.blockDir = dirNow end
                elseif wsNow > 0 and vs.Magnitude >= 0.5 * wsNow then
                    S.blocked = false
                end
                if vs.Magnitude > 2 then S.mdWorks = true end
                if vs.Magnitude > 2 then
                    S.vIn = mdh.Unit * vs.Magnitude
                elseif hum.WalkSpeed > 0 then
                    S.vIn = mdh.Unit * hum.WalkSpeed * 0.6
                end
            else
                S.hadInput = false
                S.blocked, S.inDir = false, nil
                if S.mdWorks then S.stopping = true end
            end
            local okf, fm = pcall(function() return hum.FloorMaterial end)
            S.air = okf and fm == Enum.Material.Air
        end

        -- SMART: bandingkan prediksi vs posisi nyata → belajar multiplier
        local pend = S.pend
        if T.SmartPredict then
            if vs.Magnitude > 2 and conf > 0.7 and now - S.lastPend > 0.06 and #pend < 24 then
                local tau = SP.Delay()
                S.lastPend = now
                pend[#pend + 1] = { due = now + tau, base = pos, vl = vs * tau }
            end
            local i = 1
            while i <= #pend do
                local pd = pend[i]
                if now >= pd.due then
                    local disp = pos - pd.base
                    disp = Vector3.new(disp.X, 0, disp.Z)
                    local den = pd.vl:Dot(pd.vl)
                    if den > 1 then
                        local m = math.clamp(disp:Dot(pd.vl) / den, 0, 2.5)
                        S.mAuto = S.mAuto + (m - S.mAuto) * 0.12
                    end
                    table.remove(pend, i)
                else
                    i = i + 1
                end
            end
        elseif #pend > 0 then
            S.pend = {}
        end
    end

    -- Inti prediksi. Return aimPos (Vector3) atau nil (target diam / dekat).
    function SP.Compute(t, tc, op, d)
        LastReal, LastPred = nil, nil
        if not (T.SmartPredict and tc) then return nil end

        SP.SampleVel(tc)
        local S = Track[tc]
        if not S then return nil end

        local SN   = T.UseSnap and SP.GetSnap(tc) or nil
        local hrpR = tc:FindFirstChild("HumanoidRootPart")
        if SN and (not hrpR or (SN.pos - hrpR.Position).Magnitude > 50) then SN = nil end
        if SN then
            S.vShort, S.vy, S.omega, S.conf = SN.vel, SN.vy, SN.omega, SN.conf
        end

        local vel  = S.vShort or Vector3.zero
        local nowc = os.clock()
        if S.vIn then
            local startingUp = S.inT0 and (nowc - S.inT0) < 0.25
            local exiting = S.blocked and S.blockDir and S.vIn.Magnitude > 0.1
                and S.vIn.Unit:Dot(S.blockDir) < 0.85
            if exiting then
                vel = S.vIn.Unit * math.max(vel.Magnitude, S.vIn.Magnitude * 0.8)
            elseif startingUp or vel.Magnitude >= 0.5 * S.vIn.Magnitude then
                vel = vel:Lerp(S.vIn, startingUp and 0.6 or 0.5)
            end
        elseif S.stopping then
            vel = vel * 0.3
        end

        local vy = S.vy or 0
        if not (vel.Magnitude > 1 or (S.air and math.abs(vy) > 1)) then
            S.lead  = Vector3.zero
            S.leadT = nowc
            return nil
        end

        -- dekat: tidak perlu lead
        if d < 5 then
            S.lead  = Vector3.zero
            S.leadT = nowc
            return nil
        end

        local tp = t.Position
        local mult = math.clamp(
            math.clamp(S.mAuto, 0.2, 1.8) * SP.ConfEff(S)
                * (tonumber(VD["TOF_HitGain" .. SP.Band(d)]) or 1),
            0.3, 1.6
        )

        local base = SP.Delay()
        local vb   = math.max(tonumber(VD.TOF_BulletSpeed) or 800, 50)
        local kT   = T.UseTravel and math.clamp(tonumber(VD.TOF_TravelK) or 0.5, 0, 2.5) or 0
        local om   = S.omega or 0
        local ex, snapOff, realBase = 0, Vector3.zero, tp
        if SN then
            ex = math.clamp(os.clock() - SN.tl, 0, 0.15)
            local off = hrpR and (tp - hrpR.Position) or Vector3.zero
            realBase = SN.pos + off
            snapOff  = realBase - tp
        end

        local function leadFor(dl0)
            local dl = dl0 + ex
            local ld = vel * dl * mult
            if vel.Magnitude > 2 and math.abs(om) > 0.35 then
                local lim = math.rad(100) / math.max(dl, 0.05)
                local omE = math.clamp(om * 0.7, -lim, lim)
                ld = SP.ArcDisp(vel, omE, dl) * mult
            end
            local cap = math.clamp(math.max(d * 0.6, vel.Magnitude * dl * mult * 1.2), 3, 120)
            if ld.Magnitude > cap then ld = ld.Unit * cap end
            return ld
        end

        local delay = base + kT * d / vb
        local lead  = leadFor(delay)
        if kT > 0 then
            for _ = 1, 2 do
                delay = base + kT * (tp + lead - op).Magnitude / vb
                lead  = leadFor(delay)
            end
        end

        -- prediksi vertikal (lompat / jatuh)
        local dy = 0
        if S.air then
            dy = vy * delay - 0.5 * workspace.Gravity * delay * delay
            local okr, hit = pcall(function()
                local rp2 = RaycastParams.new()
                rp2.FilterType = Enum.RaycastFilterType.Exclude
                rp2.FilterDescendantsInstances = { tc, LP.Character }
                return workspace:Raycast(tp, Vector3.new(0, -300, 0), rp2)
            end)
            if okr and hit then dy = math.max(dy, -((tp.Y - hit.Position.Y) - 1)) end
            dy = math.clamp(dy, -40, 25)
        end

        -- clamp di dinding (target tidak bisa menembus)
        if T.WallCheck then
            local lh = Vector3.new(lead.X, 0, lead.Z)
            if lh.Magnitude > 1.5 then
                local okw, wh = pcall(function()
                    local rp3 = RaycastParams.new()
                    rp3.FilterType = Enum.RaycastFilterType.Exclude
                    rp3.RespectCanCollide = true
                    local ex2 = { tc, LP.Character }
                    for _, pl2 in ipairs(Players:GetPlayers()) do
                        if pl2.Character then ex2[#ex2 + 1] = pl2.Character end
                    end
                    rp3.FilterDescendantsInstances = ex2
                    return workspace:Raycast(realBase, lh, rp3)
                end)
                if okw and wh then
                    local wd = math.max((wh.Position - realBase).Magnitude - 1.2, 0)
                    lead = lh.Unit * math.min(wd, lh.Magnitude) + Vector3.new(0, lead.Y, 0)
                end
            end
        end

        lead = lead + snapOff
        lead = Vector3.new(lead.X, dy + snapOff.Y, lead.Z)
        LastReal = realBase
        LastVel, LastMult, LastBase, LastVB = vel, mult, base, vb

        -- smoothing untuk garis preview
        local dt = math.clamp(nowc - S.leadT, 0, 0.2)
        S.leadT = nowc
        local sm   = math.clamp((tonumber(T.LineSmooth) or 70) / 100, 0, 1)
        local rate = 80 * (1 - sm) + 8 * sm
        S.lead = S.lead:Lerp(lead, math.clamp(dt * rate, 0.05, 1))
        local aimPos = tp + (RawMode and lead or S.lead)

        LastPred = {
            tc = tc, real = LastReal or tp, aim = aimPos, band = SP.Band(d),
            vel = LastVel, mult = LastMult, base = LastBase, d = d, vb = LastVB,
        }
        return aimPos
    end

    function SP.RecordShot()
        local lp = LastPred
        if not lp then return end
        Shot = {
            t = os.clock(), tc = lp.tc, real = lp.real, aim = lp.aim, band = lp.band,
            vel = lp.vel, mult = lp.mult, base = lp.base, d = lp.d, vb = lp.vb, used = false,
        }
    end

    function SP.SetRawMode(v) RawMode = v == true end
    SP.Track = Track

    -- sampling kontinu (biar history siap walau belum aiming)
    track(RunService.Heartbeat:Connect(function()
        if unloaded or not T.SmartPredict then return end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then SP.SampleVel(p.Character) end
        end
    end))

    return SP
end)()

-- ============================================================
-- SILENT AIM (dengan SmartPredict terintegrasi)
-- ============================================================
State.SilentObj = (function()
    local T   = State.TOFSilent
    local obj = {}
    local effects, original
    local installing = false

    local killerCache, killerCacheAt = nil, 0
    local function killerChar()
        local now = os.clock()
        if killerCache and killerCache.Parent and now - killerCacheAt < 0.5 then return killerCache end
        killerCacheAt = now
        killerCache = nil
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then
                local team = p.Team and string.lower(p.Team.Name) or ""
                if string.find(team, "killer", 1, true) or p.Character:FindFirstChild("Lookscriptkiller", true) then
                    killerCache = p.Character
                    return killerCache
                end
            end
        end
        return nil
    end

    local function targetPart(ch)
        local pick = T.AimPart
        if pick == "Head" then
            local h = ch:FindFirstChild("Head")
            if h then return h end
        elseif pick == "HumanoidRootPart" then
            local r = ch:FindFirstChild("HumanoidRootPart")
            if r then return r end
        end
        return ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
    end

    local function hasTOF(ch)
        if not ch then return false end
        if ch:FindFirstChild("Twist of Fate") then return true end
        local eq = string.lower(tostring(LP:GetAttribute("EquippedItem") or ""))
        return eq:find("twist", 1, true) ~= nil or eq:find("fate", 1, true) ~= nil
    end

    local function muzzle(ch)
        return getTOFLaserOrigin(ch)
    end

    -- konstanta legacy predictor
    local PROJ_SPEED     = 800
    local INTERP_DELAY   = 0.05
    local HISTORY_KEEP   = 1.4
    local VEL_CAP        = 60
    local Y_VEL_CLAMP    = 14
    local TELEPORT_STEP  = 12
    local history = setmetatable({}, { __mode = "k" })

    local function record(part, now)
        local list = history[part]
        if not list then list = {}; history[part] = list end
        local pos  = part.Position
        local last = list[#list]
        if last and (pos - last.p).Magnitude > TELEPORT_STEP then table.clear(list) end
        list[#list + 1] = { t = now, p = pos }
        while #list > 2 and now - list[1].t > HISTORY_KEEP do table.remove(list, 1) end
    end

    local function limitVel(v)
        v = Vector3.new(v.X, math.clamp(v.Y, -Y_VEL_CLAMP, Y_VEL_CLAMP), v.Z)
        if v.Magnitude > VEL_CAP then v = v.Unit * VEL_CAP end
        return v
    end
    local function flat(v) return Vector3.new(v.X, 0, v.Z) end

    local function latencyLead()
        local ok, ping = pcall(function() return LP:GetNetworkPing() end)
        local rtt = (ok and type(ping) == "number" and ping > 0) and math.clamp(ping, 0.02, 0.4) or 0.08
        return (rtt + INTERP_DELAY) * 0.8
    end

    -- legacy recorder (dipakai kalau SmartPredict = false dan Predict/ZigZag on)
    track(RunService.Heartbeat:Connect(function()
        if unloaded or not (T.Enabled and not T.SmartPredict and (T.Predict or T.ZigZag)) then return end
        local kc = killerChar()
        local part = kc and targetPart(kc)
        if part then record(part, os.clock()) end
    end))

    local function observedVel(part)
        local list = history[part]
        if not list or #list < 3 then return nil end
        if os.clock() - list[#list].t > 0.15 then return nil end
        return State.Motion.Regress(list, list[#list].t, 0.14, 0.07)
    end

    local function getVelocity(part, hrp, hum)
        local base = hrp.AssemblyLinearVelocity
        local obs  = observedVel(part)
        if obs and obs.Magnitude > 3 and obs.Magnitude < 120 then
            local bf = flat(base)
            if bf.Magnitude < 1.5 or flat(obs):Dot(bf) < 0 then base = obs end
        end
        if hum then
            local md = hum.MoveDirection
            if md.Magnitude > 0.05 then
                local intent = md * hum.WalkSpeed
                local bf = flat(base)
                if bf.Magnitude > 0.5 and flat(intent):Dot(bf) < 0 then base = intent end
            end
        end
        return limitVel(base)
    end

    local function zzResiduals(list, tn, centerAt)
        local res = {}
        for i = 1, #list do
            local e = list[i]
            if e.t >= tn - 1.2 then res[#res + 1] = { t = e.t, p = e.p, r = flat(e.p - centerAt(e.t)) } end
        end
        return res
    end

    local function zzCross(res, u)
        local sm = {}
        local n = #res
        for i = 1, n do
            local a1, a2, a3 = res[math.max(i - 1, 1)].r:Dot(u), res[i].r:Dot(u), res[math.min(i + 1, n)].r:Dot(u)
            sm[i] = (a1 + a2 + a3) / 3
        end
        local cross, amps, curMax = {}, {}, 0
        for i = 2, n do
            curMax = math.max(curMax, math.abs(sm[i - 1]))
            if sm[i - 1] * sm[i] < 0 then
                local f = math.abs(sm[i - 1]) / (math.abs(sm[i - 1]) + math.abs(sm[i]))
                cross[#cross + 1] = res[i - 1].t + (res[i].t - res[i - 1].t) * f
                amps[#amps + 1] = curMax
                curMax = 0
            end
        end
        return cross, amps, sm
    end

    local function zzMean(res, t1, t2)
        local sx, sz, st, n = 0, 0, 0, 0
        for i = 1, #res do
            local e = res[i]
            if e.t >= t1 and e.t <= t2 then
                sx, sz, st, n = sx + e.p.X, sz + e.p.Z, st + e.t, n + 1
            end
        end
        if n < 2 then return nil end
        return Vector3.new(sx / n, 0, sz / n), st / n
    end

    local function zigzagPoint(part, from)
        local list = history[part]
        if not list or #list < 12 then return nil end
        local tn = list[#list].t
        if tn - list[1].t < 0.6 then return nil end
        local slope3, center = State.Motion.Regress(list, tn, 1.2, 0.6)
        if not slope3 then return nil end
        local res = zzResiduals(list, tn, function(t) return center + slope3 * (t - tn) end)
        local best, bestMag = nil, 0
        for i = 1, #res do
            local m = res[i].r.Magnitude
            if m > bestMag then best, bestMag = res[i].r, m end
        end
        local t0 = (center - from).Magnitude / PROJ_SPEED + latencyLead()
        if not best or bestMag < 0.5 or #res < 9 then return nil end
        local u = best.Unit
        local cross = zzCross(res, u)
        if #cross < 4 then return nil end
        local idx0, k = 1, #cross - 1
        if k % 2 == 1 then idx0, k = 2, k - 1 end
        if k < 2 then return nil end
        local cm, tm = zzMean(res, cross[idx0], cross[idx0 + k])
        if not cm then return nil end
        local drift = Vector3.zero
        if k >= 4 then
            local m1, t1 = zzMean(res, cross[idx0], cross[idx0 + 2])
            local m2, t2 = zzMean(res, cross[idx0 + k - 2], cross[idx0 + k])
            if m1 and m2 and t2 - t1 > 0.2 then drift = (m2 - m1) / (t2 - t1) end
        end
        if drift.Magnitude > 30 then drift = drift.Unit * 30 end
        local cNow = cm + drift * (tn - tm)
        local res2 = zzResiduals(list, tn, function(t) return cNow + drift * (t - tn) end)
        local cross2, amps2, sm2 = zzCross(res2, u)
        if #cross2 < 3 then return nil end
        local halves, hsum = {}, 0
        for i = 2, #cross2 do
            local h = cross2[i] - cross2[i - 1]
            halves[#halves + 1] = h
            hsum = hsum + h
        end
        local H = hsum / #halves
        local base = Vector3.new(cNow.X, list[#list].p.Y, cNow.Z) + drift * t0
        if H < 0.1 or H > 0.8 then return nil end
        local var = 0
        for _, h in ipairs(halves) do var = var + (h - H) * (h - H) end
        local conf = math.clamp(1 - (math.sqrt(var / #halves) / H) / 0.35, 0, 1)
        if conf <= 0.1 then return nil end
        local ampSum, ampN = 0, 0
        for i = 2, #amps2 do ampSum, ampN = ampSum + amps2[i], ampN + 1 end
        local A = ampN > 0 and ampSum / ampN or bestMag
        local sgn = sm2[#sm2] >= 0 and 1 or -1
        local phase = (tn - cross2[#cross2] + t0) / H
        return base + u * (sgn * A * math.sin(math.pi * phase) * conf)
    end

    local lastMoveAt = setmetatable({}, { __mode = "k" })

    local function aimPoint(part, from)
        local pos = part.Position

        -- ===== SMART PREDICT =====
        if T.SmartPredict then
            local ch = part.Parent
            if ch then
                local d = (pos - from).Magnitude
                local aimPos = State.SmartPredict.Compute(part, ch, from, d)
                if aimPos then return aimPos end
            end
            return pos
        end

        -- ===== Fallback: legacy predictor =====
        if not (T.Predict or T.ZigZag) then return pos end
        do
            local ch0  = part.Parent
            local hrp0 = ch0 and ch0:FindFirstChild("HumanoidRootPart")
            local hum0 = ch0 and ch0:FindFirstChildOfClass("Humanoid")
            local now  = os.clock()
            local moving = false
            if hrp0 then
                local v1 = flat(hrp0.AssemblyLinearVelocity).Magnitude
                local v2 = flat(getVelocity(part, hrp0, hum0)).Magnitude
                moving = v1 > 2.5 or v2 > 2.5
            end
            if moving or not lastMoveAt[part] then lastMoveAt[part] = now end
            if now - lastMoveAt[part] > 0.25 then return pos end
        end
        if T.ZigZag then
            local zp = zigzagPoint(part, from)
            if zp then return zp end
        end
        if not T.Predict then return pos end
        local ch  = part.Parent
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not hrp then return pos end
        local hum = ch:FindFirstChildOfClass("Humanoid")
        local vel = getVelocity(part, hrp, hum)
        if vel.Magnitude < 1 then return pos end
        local lat = latencyLead()
        local _, acc = State.Motion.Estimate(history[part])
        acc = acc and flat(acc) * 0.8 or Vector3.zero
        local t = (pos - from).Magnitude / PROJ_SPEED + lat
        local predicted = pos
        for _ = 1, 3 do
            local tc = math.min(t, 0.3)
            local a2 = acc
            if (vel + a2 * tc):Dot(vel) < 0 then a2 = -vel / math.max(tc, 0.05) end
            predicted = pos + vel * t + a2 * (0.5 * tc * tc)
            t = (predicted - from).Magnitude / PROJ_SPEED + lat
        end
        local scale  = math.clamp((tonumber(T.LeadScale) or 100) / 100, 0.3, 3)
        local offset = (predicted - pos) * scale
        if offset.Magnitude > 30 then offset = offset.Unit * 30 end
        return pos + offset
    end

    local function inFov(pos)
        local cam = workspace.CurrentCamera
        if not cam then return false end
        local to = pos - cam.CFrame.Position
        if to.Magnitude < 0.1 then return true end
        local dot = math.clamp(cam.CFrame.LookVector:Dot(to.Unit), -1, 1)
        return math.deg(math.acos(dot)) <= (tonumber(T.FOV) or 120) / 2
    end

    local function compute(character, ignoreFov)
        local kc   = killerChar()
        local part = kc and targetPart(kc)
        if not part then return nil end
        local from = muzzle(character)
        if not from then return nil end
        local pos  = aimPoint(part, from)
        if not ignoreFov and not inFov(pos) then return nil end
        local d = pos - from
        if d.Magnitude < 0.01 then return nil end
        return d.Unit
    end

    local circleGui, circleFrame, laserPart
    local activeTool, toolConns = nil, {}
    local isFiring, releaseUntil  = false, 0
    local lastAimDir, lastAimAt   = nil, 0

    local function clearToolConnections()
        for _, c in ipairs(toolConns) do pcall(function() c:Disconnect() end) end
        table.clear(toolConns)
        activeTool    = nil
        isFiring, releaseUntil = false, 0
    end

    local mouseHeld = false
    track(UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            mouseHeld = true
        end
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            mouseHeld    = false
            releaseUntil = tick() + 0.12
        end
    end))

    local BULLET_LASER_MAX = 500

    local function bindActiveTool(ch)
        local tool = ch and ch:FindFirstChild("Twist of Fate")
        if tool == activeTool then return end
        clearToolConnections()
        mouseHeld = false
        if not (tool and tool:IsA("Tool")) then return end
        activeTool = tool
        toolConns[#toolConns + 1] = tool.Activated:Connect(function()
            isFiring = true; releaseUntil = 0
        end)
        toolConns[#toolConns + 1] = tool.Deactivated:Connect(function()
            State.AimHold.held = false
            isFiring = false
            releaseUntil = tick() + 0.12
        end)
        toolConns[#toolConns + 1] = tool.Unequipped:Connect(function()
            State.AimHold.held = false
            isFiring = false
            releaseUntil = 0
        end)
    end

    local function ensureCircle()
        if circleGui and circleGui.Parent then return true end
        local parent
        pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        parent = parent or LP:FindFirstChildOfClass("PlayerGui")
        if not parent then return false end
        local sg = Instance.new("ScreenGui")
        sg.Name = "CUQYPUQY_TOFSilentFOV"; sg.ResetOnSpawn = false
        sg.IgnoreGuiInset = true; sg.DisplayOrder = 20
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Position = UDim2.fromScale(0.5, 0.5)
        f.BackgroundTransparency = 1; f.BorderSizePixel = 0
        f.Parent = sg
        local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(1, 0); corner.Parent = f
        local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(255, 255, 255)
        stroke.Thickness = 1.5; stroke.Transparency = 0.2; stroke.Parent = f
        local ok = pcall(function() sg.Parent = parent end)
        if not ok then return false end
        circleGui, circleFrame = sg, f
        return true
    end

    local function circleRadius(cam)
        local half  = math.rad(math.clamp((tonumber(T.FOV) or 120) / 2, 1, 85))
        local halfV = math.rad(cam.FieldOfView) / 2
        local r = (cam.ViewportSize.Y / 2) * math.tan(half) / math.tan(halfV)
        local visibleCap = math.min(cam.ViewportSize.X, cam.ViewportSize.Y) * 0.48
        return math.clamp(r, 12, visibleCap)
    end

    local function hideLaser()
        if laserPart then laserPart.Transparency = 1 end
    end

    local function updateLaser(from, to)
        if not (laserPart and laserPart.Parent) then
            local p = Instance.new("Part")
            p.Name = "CUQYPUQY_TOFSilentLaser"
            p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
            p.Material = Enum.Material.Neon
            p.Color    = Color3.fromRGB(255, 40, 40) -- Red aim laser
            p.Transparency = 1
            p.Parent = workspace
            laserPart = p
        end
        local dist = (to - from).Magnitude
        if dist < 0.5 then return hideLaser() end
        local thick = math.clamp(dist * 0.0015, 0.12, 0.3)
        laserPart.Size  = Vector3.new(thick, thick, dist)
        laserPart.CFrame = CFrame.new((from + to) / 2, to)
        laserPart.Transparency = 0
    end

    local aimRay = RaycastParams.new()
    aimRay.FilterType = Enum.RaycastFilterType.Exclude
    aimRay.RespectCanCollide = true

    local function drawAimLaser(ch, from, dir)
        aimRay.FilterDescendantsInstances = { ch }
        local res = workspace:Raycast(from, dir * BULLET_LASER_MAX, aimRay)
        updateLaser(from, res and res.Position or (from + dir * BULLET_LASER_MAX))
    end

    local renderBindName = "CUQYPUQY_TOFSilentLaser_" .. tostring(LP.UserId)
    pcall(function() RunService:UnbindFromRenderStep(renderBindName) end)
    RunService:BindToRenderStep(renderBindName, Enum.RenderPriority.Last.Value, function()
        local active = T.Enabled and not unloaded
        local cam = workspace.CurrentCamera
        if active and T.ShowCircle and cam and ensureCircle() then
            circleGui.Enabled = true
            local r = circleRadius(cam)
            circleFrame.Size = UDim2.fromOffset(r * 2, r * 2)
        elseif circleGui then
            circleGui.Enabled = false
        end

        if not active or not T.ShowLaser then return hideLaser() end
        local ch = LP.Character
        bindActiveTool(ch)
        if not hasTOF(ch) then State.AimHold.held = false; return hideLaser() end
        if State.AimHold.ok and not State.AimHold.held then return hideLaser() end
        local from = muzzle(ch)
        if not from then return hideLaser() end
        local good, dir = pcall(compute, ch, true)
        if not (good and typeof(dir) == "Vector3") then
            dir = nil
            if cam then
                aimRay.FilterDescendantsInstances = { ch }
                local hit = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * BULLET_LASER_MAX, aimRay)
                local target = hit and hit.Position or (cam.CFrame.Position + cam.CFrame.LookVector * BULLET_LASER_MAX)
                local d = target - from
                dir = d.Magnitude > 0.5 and d.Unit or cam.CFrame.LookVector
            end
        end
        if not dir then return hideLaser() end
        pcall(drawAimLaser, ch, from, dir)
    end)

    local function restore()
        if effects and original then
            pcall(function() effects.aimDirection = original end)
        end
    end

    local function install()
        if original or installing then return end
        installing = true
        task.spawn(function()
            local ok = pcall(function()
                local rs = game:GetService("ReplicatedStorage")
                local m  = rs:WaitForChild("Modules", 10):WaitForChild("Items", 10):WaitForChild("TwistOfFate", 10):WaitForChild("TwistoffateEffects", 10)
                local e  = require(m)
                local orig = e.aimDirection
                if type(orig) ~= "function" then error("no aimDirection") end
                e.aimDirection = function(character, camCF)
                    if unloaded or not T.Enabled then return orig(character, camCF) end
                    -- RawMode ON saat menembak (lead mentah = presisi), OFF saat preview (smooth)
                    if T.SmartPredict then State.SmartPredict.SetRawMode(true) end
                    local good, dir = pcall(compute, character)
                    if T.SmartPredict then State.SmartPredict.SetRawMode(false) end
                    if good and dir then
                        lastAimDir, lastAimAt = dir, tick()
                        if T.SmartPredict then State.SmartPredict.RecordShot() end
                        return dir
                    end
                    local res = orig(character, camCF)
                    if typeof(res) == "Vector3" then lastAimDir, lastAimAt = res, tick() end
                    return res
                end
                effects, original = e, orig
            end)
            installing = false
            if ok and unloaded then restore() end
        end)
    end

    function obj:Refresh()
        if T.Enabled then State.AimHold.Install(); install() end
    end

    function obj:Destroy()
        T.Enabled = false
        pcall(function() RunService:UnbindFromRenderStep(renderBindName) end)
        clearToolConnections()
        mouseHeld = false
        restore()
        if circleGui then pcall(function() circleGui:Destroy() end) end
        if laserPart then pcall(function() laserPart:Destroy() end) end
    end

    return obj
end)()

-- ============================================================
-- EXPORT
-- ============================================================
local function SetTOFSilent(enabled)
    State.TOFSilent.Enabled = enabled == true
    State.SilentObj:Refresh()
end

SetTOFSilent(false)

local TOF_API = {
    State = State,
    setEnabled = SetTOFSilent,
    setPredict = function(value) State.TOFSilent.Predict = value == true end,
    setZigZag = function(value) State.TOFSilent.ZigZag = value == true end,
    setSmartPredict = function(value) State.TOFSilent.SmartPredict = value == true end,
    setUseSnap = function(value) State.TOFSilent.UseSnap = value == true end,
    setUseTravel = function(value) State.TOFSilent.UseTravel = value == true end,
    setWallCheck = function(value) State.TOFSilent.WallCheck = value == true end,
    setShowFOV = function(value) State.TOFSilent.ShowCircle = value == true end,
    setShowLaser = function(value) State.TOFSilent.ShowLaser = value == true end,
    setFOV = function(value)
        State.TOFSilent.FOV = math.clamp(tonumber(value) or 120, 10, 360)
    end,
    setLeadScale = function(value)
        State.TOFSilent.LeadScale = math.clamp(tonumber(value) or 100, 30, 300)
    end,
}

getgenv().CUQYPUQY_TOF = TOF_API
getgenv().CUQYPUQY_SetToFSilentAim = SetTOFSilent
getgenv().CUQYPUQY_ToFPeekTarget = function() return nil end
getgenv().KinonTOFSilent = {
    State = State,
    Set = SetTOFSilent,
}
end

-- DBD Stun Pistol (ported from cuqyrorrrrr3): audio-only alert when a killer becomes stunned.
-- Grouped under Silent Aim TOF. No GUI/Highlight/ESP is created.
do
    local DBDStunPistol = { Enabled = false, Seen = {}, Conn = nil, LastScan = 0 }

    local function IsKiller(player, character)
        if not player or player == LocalPlayer or not character then return false end
        local function hasRole(inst)
            if not inst then return false end
            local role = tostring(inst:GetAttribute("Role") or ""):lower()
            return role == "killer" or inst:GetAttribute("IsKiller") == true
        end
        if hasRole(player) or hasRole(character) then return true end
        if player.Team then
            local teamName = player.Team.Name:lower()
            if teamName:find("killer") or teamName:find("slasher")
                or teamName:find("hunter") or teamName:find("monster") then
                return true
            end
        end
        local killersFolder = workspace:FindFirstChild("Killers")
        if killersFolder and character:IsDescendantOf(killersFolder) then return true end
        return false
    end

    local function PlayStun(character)
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        pcall(function()
            local sound = Instance.new("Sound")
            sound.Name = "DBDStunPistolSound"
            sound.Volume = 5
            sound.SoundId = "rbxassetid://140209514807090"
            sound.Parent = root
            sound:Play()
            sound.Ended:Connect(function() pcall(function() sound:Destroy() end) end)
            task.delay(6, function()
                pcall(function() if sound.Parent then sound:Destroy() end end)
            end)
        end)
    end

    local function SetEnabled(value)
        DBDStunPistol.Enabled = value == true
        if DBDStunPistol.Conn then
            DBDStunPistol.Conn:Disconnect()
            DBDStunPistol.Conn = nil
        end
        table.clear(DBDStunPistol.Seen)
        if not DBDStunPistol.Enabled then return end

        DBDStunPistol.Conn = RunService.Heartbeat:Connect(function()
            if os.clock() - DBDStunPistol.LastScan < 0.12 then return end
            DBDStunPistol.LastScan = os.clock()
            local active = {}
            for _, player in ipairs(Players:GetPlayers()) do
                local character = player.Character
                if character and IsKiller(player, character) then
                    if character:GetAttribute("IsStunned") == true then
                        active[character] = true
                        if not DBDStunPistol.Seen[character] then
                            PlayStun(character)
                        end
                    end
                end
            end
            for character in pairs(DBDStunPistol.Seen) do
                if not active[character] then DBDStunPistol.Seen[character] = nil end
            end
            for character in pairs(active) do
                DBDStunPistol.Seen[character] = true
            end
        end)
    end

getgenv().CUQYPUQY_DBDStunPistol = { SetEnabled = SetEnabled, State = DBDStunPistol }
end
end
-- Source Auto Dodge Crouch + Auto Wiggle, isolated from God Mode and other Survivor features.
do
    local state = S.autoJongkok
    local localPlayer = lp
    local replicatedStorage = game:GetService("ReplicatedStorage")
    local runtime = game:GetService("RunService")
    local crouchBusy = false
    local function getRemote(...)
        local node = replicatedStorage
        for _, name in ipairs({...}) do node = node and node:FindFirstChild(name) end
        return node
    end
    local function triggerCrouch()
        if crouchBusy or not running or not state.AutoDodge then return end
        crouchBusy = true
        task.spawn(function()
            local ok, err = pcall(function()
                if not running or not state.AutoDodge then return end
                local character = localPlayer.Character
                if not character then return end
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                local changeAttr = getRemote("Remotes", "Mechanics", "ChangeAttribute")
                local function pressCrouchButton()
                    pcall(function()
                        local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
                        local mobile = playerGui and playerGui:FindFirstChild("Survivor-mob")
                        local controls = mobile and mobile:FindFirstChild("Controls")
                        local button = controls and controls:FindFirstChild("crouch")
                        if button and type(firesignal) == "function" then firesignal(button.MouseButton1Click) end
                    end)
                end
                pcall(function() character:SetAttribute("Crouching", true) end)
                if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", true) end) end
                local runEvent = getRemote("Remotes", "Chase", "Runevent")
                if runEvent then pcall(function() runEvent:FireServer(character, false) end) end
                if humanoid then pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Landed) end) end
                pressCrouchButton()
                local started = tick()
                while running and state.AutoDodge and tick() - started < 1.2 do
                    if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", true) end) end
                    task.wait(0.1)
                end
                pcall(function() character:SetAttribute("Crouching", false) end)
                if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", false) end) end
                if humanoid then pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Landed) end) end
                pressCrouchButton()
            end)
            crouchBusy = false
            if not ok then warn("[Auto Jongkok] Auto Dodge Crouch error: " .. tostring(err)) end
        end)
    end

    local dodgeAnimationId = "100014992013740"
    local watchedCharacters = setmetatable({}, {__mode = "k"})
    local watchedAnimators = setmetatable({}, {__mode = "k"})
    local function attachAnimator(killerCharacter, animator)
        if not animator or watchedAnimators[animator] then return end
        watchedAnimators[animator] = true
        track(animator.AnimationPlayed:Connect(function(animationTrack)
            if not running or not state.AutoDodge then return end
            local animation = animationTrack and animationTrack.Animation
            local animationId = animation and animation.AnimationId or ""
            if animationId:match("%d+") ~= dodgeAnimationId then return end
            local character = localPlayer.Character
            if not character then return end
            local characterState = character:GetAttribute("State")
            if character:GetAttribute("Knocked") == true or character:GetAttribute("IsHooked") == true
                or characterState == "Downed" or characterState == "Dead" then return end
            local root = character:FindFirstChild("HumanoidRootPart")
            local killerRoot = killerCharacter and killerCharacter:FindFirstChild("HumanoidRootPart")
            if root and killerRoot and (root.Position - killerRoot.Position).Magnitude <= 40 then triggerCrouch() end
        end))
    end
    local function attachKiller(character)
        if not character or watchedCharacters[character] then return end
        watchedCharacters[character] = true
        local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
        if not humanoid then return end
        local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5)
        if animator then attachAnimator(character, animator) end
        track(humanoid.ChildAdded:Connect(function(child)
            if child:IsA("Animator") then attachAnimator(character, child) end
        end))
    end
    local function watchPlayer(player)
        if player == localPlayer then return end
        local function tryAttach()
            if not running then return end
            if player.Team and player.Team.Name == "Killer" and player.Character then attachKiller(player.Character) end
        end
        track(player.CharacterAdded:Connect(function()
            task.wait(0.2)
            tryAttach()
        end))
        track(player:GetPropertyChangedSignal("Team"):Connect(tryAttach))
        tryAttach()
    end
    for _, player in ipairs(Players:GetPlayers()) do watchPlayer(player) end
    track(Players.PlayerAdded:Connect(watchPlayer))

    local wiggle = {Spam = 5, Last = 0}
    track(runtime.Heartbeat:Connect(function()
        if not running or not state.AutoWiggle then return end
        local now = os.clock()
        if now - wiggle.Last < 0.1 then return end
        wiggle.Last = now
        local character = localPlayer.Character
        if not character then return end
        local carriedFlag = character:FindFirstChild("IsCarried")
        local carryingFlag = character:FindFirstChild("IsCarrying")
        local carried = (carriedFlag and carriedFlag.Value) or (carryingFlag and carryingFlag.Value)
        if not carried then return end
        local remotes = replicatedStorage:FindFirstChild("Remotes")
        local carry = remotes and remotes:FindFirstChild("Carry")
        local event = carry and carry:FindFirstChild("SelfUnHookEvent")
        if not event then return end
        for _ = 1, wiggle.Spam do pcall(function() event:FireServer() end) end
    end))
end
-- ===== Silent Butcher (adaptasi langsung dari vd_mobile) =====
local function initSilentButcher()
    local CollectionService = game:GetService("CollectionService")
    local Teams = game:GetService("Teams")
    local Butcher = {
        Enabled = false, Debug = false, Range = 50, Speed = 140,
        PredMultiplier = 1, Prediction = true, Highlight = true,
        AimHeightOffset = 0.5, HookOK = false, oldNamecall = nil,
        highlight = nil, velCache = setmetatable({}, {__mode = "k"}),
    }
    S.butcher = Butcher
    local function chainLog(msg)
        if Butcher.Debug then warn("[CUQY Butcher] " .. tostring(msg)) end
    end
    local function getSmoothVel(hrp)
        if not hrp then return Vector3.zero end
        local raw = hrp.AssemblyLinearVelocity or hrp.Velocity or Vector3.zero
        local flat = Vector3.new(raw.X, 0, raw.Z)
        if flat.Magnitude > 50 then flat = flat.Unit * 50 end
        local cache = Butcher.velCache[hrp]
        if not cache then Butcher.velCache[hrp] = {v = flat} return flat end
        local lerped = cache.v:Lerp(flat, 0.5)
        if lerped.Magnitude < 0.5 then lerped = Vector3.zero end
        cache.v = lerped
        return lerped
    end
    local function canLatch(char)
        if not char or not char.Parent then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return false end
        if char:GetAttribute("Knocked") or char:GetAttribute("IsHooked") or char:GetAttribute("IsCarried") or char:GetAttribute("IsCarrying") or char:GetAttribute("Trapped") then return false end
        return true
    end
    local function isSurvivor(plr)
        if plr == lp then return false end
        local team = plr.Team
        if team then
            local n = team.Name:lower()
            for _, word in ipairs({"killer", "murderer", "hunter", "assassin", "slasher", "psycho", "enemy"}) do
                if n:find(word, 1, true) then return false end
            end
            return true
        end
        return #Teams:GetTeams() > 0
    end
    local function getTarget()
        local myChar, myRoot = lp.Character, nil
        myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return nil end
        local best, bestDist = nil, Butcher.Range
        local function check(char)
            if not char or char == myChar or not canLatch(char) then return end
            local root = char:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local d = (root.Position - myRoot.Position).Magnitude
            if d <= Butcher.Range and d < bestDist then best, bestDist = root, d end
        end
        for _, plr in ipairs(Players:GetPlayers()) do if isSurvivor(plr) then check(plr.Character) end end
        for _, bot in ipairs(CollectionService:GetTagged("SurvivorBot")) do check(bot) end
        return best
    end
    local highlight = Instance.new("Highlight")
    highlight.Name = "CUQY_ButcherTarget"
    highlight.FillColor = Color3.fromRGB(255, 255, 255)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.6
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = espFolder
    Butcher.highlight = highlight
    track(RS.RenderStepped:Connect(function()
        if not Butcher.Enabled or not Butcher.Highlight then highlight.Adornee = nil return end
        local target = getTarget()
        highlight.Adornee = target and target.Parent or nil
    end))
    local function tryRedirect(args)
        local target = getTarget()
        local head = lp.Character and lp.Character:FindFirstChild("Head")
        if not target or not head then return false end
        local origin = head.Position
        local aimPoint = target.Position + Vector3.new(0, Butcher.AimHeightOffset, 0)
        if Butcher.Prediction and Butcher.PredMultiplier > 0 then
            local vel = getSmoothVel(target)
            local travelTime = math.min((aimPoint - origin).Magnitude / math.max(Butcher.Speed, 1), 0.8)
            aimPoint = aimPoint + vel * travelTime * Butcher.PredMultiplier
        end
        local dirVec = aimPoint - origin
        if dirVec.Magnitude < 0.001 then return false end
        local dir = dirVec.Unit
        if typeof(args[1]) == "Vector3" then args[1] = dir return true end
        if type(args[3]) == "table" then
            if typeof(args[3].Origin) == "Vector3" then args[3].Origin = origin end
            if typeof(args[3].Direction) == "Vector3" then args[3].Direction = dir return true end
        end
        return false
    end
    local function install()
        if Butcher.HookOK then return true end
        if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return false end
        local wrap = newcclosure or function(f) return f end
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            local method = getnamecallmethod()
            if method == "FireServer" and typeof(self) == "Instance" and self:IsA("RemoteEvent") and self.Name == "ChainThrow" and Butcher.Enabled then
                local args = table.pack(...)
                local ok, changed = pcall(tryRedirect, args)
                if ok and changed then
                    if setnamecallmethod then setnamecallmethod(method) end
                    return oldNamecall(self, table.unpack(args, 1, args.n))
                end
            end
            if setnamecallmethod then setnamecallmethod(method) end
            return oldNamecall(self, ...)
        end))
        Butcher.oldNamecall, Butcher.HookOK = oldNamecall, true
        return true
    end
    local function setEnabled(value)
        Butcher.Enabled = value == true
        if Butcher.Enabled then pcall(install) end
        if not Butcher.Enabled then highlight.Adornee = nil end
        chainLog(Butcher.Enabled and "Enabled" or "Disabled")
    end
    Butcher.setEnabled = setEnabled
    local butcherCard = kB and kB:Group("Silent Butcher", 1)
    if butcherCard then
        butcherCard:Toggle("BUTCHER_On", "Enable Silent Aim Butcher", false, setEnabled)
        butcherCard:Toggle("BUTCHER_Pred", "Prediction", Butcher.Prediction, function(v) Butcher.Prediction = v == true end)
        butcherCard:Slider("BUTCHER_Mult", "Prediction Multiplier", 0, 3, 1, 0.1, function(v) Butcher.PredMultiplier = math.clamp(tonumber(v) or 1, 0, 3) end, "x")
        butcherCard:Slider("BUTCHER_Range", "Target Range", 10, 200, 50, 5, function(v) Butcher.Range = math.clamp(tonumber(v) or 50, 10, 200) end, "m")
        butcherCard:Slider("BUTCHER_Speed", "Projectile Speed", 50, 300, 140, 5, function(v) Butcher.Speed = math.clamp(tonumber(v) or 140, 50, 300) end, "")
        butcherCard:Toggle("BUTCHER_Highlight", "Target Highlight", true, function(v) Butcher.Highlight = v == true if not Butcher.Highlight then highlight.Adornee = nil end end)
        butcherCard:Slider("BUTCHER_Height", "Aim Height Offset", -2, 3, 0.5, 0.1, function(v) Butcher.AimHeightOffset = math.clamp(tonumber(v) or 0.5, -2, 3) end, "m")
    end
    task.spawn(function() pcall(install) end)
    S.butcherRestore = function()
        Butcher.Enabled = false
        highlight.Adornee = nil
        pcall(function() highlight:Destroy() end)
    end
end
initSilentButcher()
xpcall(function()
    -- ===== Fast Vault (diadaptasi dari HANX) =====
    -- Hook SurvivorAnimationsController: _onVaultAnimation (Fast Vault) dan _validateFastVault (Perfect Vault).
    -- Hasil decompile modul (2026-11-26): _onVaultAnimation manggil _validateFastVault(part, sprinting) -> kalau true, tier "fast" dan animasi
    -- RunningVaultAnimation/RunningVaultAnimation2 (lompat parkour) + fastvault:FireServer; kalau false, WalkingVaultAnimation. Keputusan dihitung di client
    -- dari kecepatan/arah/riwayat lari. _isFacingStraightEnough ga pernah dipanggil siapa pun di modul itu, jadi hook-nya dibuang.
    -- Remote Window.fastvault ada (scan 2026-11-25). Server punya jalur VaultReject, jadi server bisa nolak; Perfect Vault versi _validateFastVault belum dites di game.
    local FV = {on = false, perfect = false, hooked = false, mod = nil, remote = nil, wrapV = nil, origV = nil, wrapVal = nil, origVal = nil}
    S.fv = FV
    -- tSurv bisa nil di sebagian executor (limit local/upvalue), jadi cari ulang lewat tabList
    local svTab = tSurv
    if not svTab then
        for _, t in ipairs(tabList) do if t.name == "Survivor" then svTab = t break end end
    end
    if not svTab then error("tab Survivor ga ketemu") end
    local cFV = svTab:Group("Movement", 2)
    local fvLbl = cFV:Label("Status: nunggu modul vault...")
    cFV:Toggle("FV_On", "Fast Vault", false, function(v) FV.on = v end)
    -- Perfect Vault: paksa _validateFastVault = true ("ready") biar game sendiri milih tier fast + animasi lompat parkour, walau lagi diem/jalan
    cFV:Toggle("FV_Perfect", "Perfect Vault (lompat)", false, function(v) FV.perfect = v end)

    task.spawn(function()
        local rs = game:GetService("ReplicatedStorage")
        local ok, mod = pcall(function()
            return require(rs:WaitForChild("Modules", 10):WaitForChild("Survivors", 10):WaitForChild("SurvivorAnimationsController", 10))
        end)
        if not running then return end
        if not ok or type(mod) ~= "table" or type(mod._onVaultAnimation) ~= "function" then
            fvLbl.Text = "Status: modul vault ga ketemu"
            return
        end
        local rem
        pcall(function()
            rem = rs:WaitForChild("Remotes", 10):WaitForChild("Window", 5):WaitForChild("fastvault", 5)
        end)
        FV.mod, FV.remote = mod, rem
        FV.origV = mod._onVaultAnimation
        if type(mod._validateFastVault) == "function" then
            FV.origVal = mod._validateFastVault
            FV.wrapVal = function(self, ...)
                local ok, reason, extra = FV.origVal(self, ...)
                if FV.perfect and not ok then return true, "ready", extra end
                return ok, reason, extra
            end
        end

        FV.wrapV = function(self, part, flag, arg)
            if not (FV.on or FV.perfect) then return FV.origV(self, part, flag, arg) end
            if self.isVaulting then return end
            if self.isSlidingPallet ~= nil then self.isSlidingPallet = false end
            if self.character then
                pcall(function() self.character:SetAttribute("vaultspeed", FV.perfect and 1 or 2.0) end)
            end
            local res = table.pack(pcall(FV.origV, self, part, true, arg))
            if not res[1] then
                if self.character then
                    pcall(function() self.character:SetAttribute("vaultspeed", 1) end)
                end
                return
            end
            task.delay(0.15, function()
                if FV.perfect then return end -- perfect: biarin animasi lompat asli selesai, ga di-cut/teleport
                if not self.isVaulting then return end
                if self.activeVaultTrack then
                    pcall(function() self.activeVaultTrack:Stop() end)
                end
                if self.humanoidRootPart and typeof(part) == "Instance" and part:IsA("BasePart") then
                    pcall(function() self.humanoidRootPart.CFrame = part.CFrame * CFrame.new(0, 2, -1) end)
                end
                if self.VaultCompleteEvent then
                    pcall(function() self.VaultCompleteEvent:FireServer(part, false, arg, self.character) end) -- arg ke-2 asli = false (8/8 di log spy)
                end
                self.isVaulting = false
                if self.humanoid then
                    pcall(function() self.humanoid.AutoRotate = true end)
                end
                if type(self._finishVaultOrSlideSpeed) == "function" then
                    pcall(function() self:_finishVaultOrSlideSpeed(true) end)
                end
                if type(self._checkConditions) == "function" then
                    pcall(function() self:_checkConditions() end)
                end
            end)
            task.delay(1.0, function()
                if self.character then
                    pcall(function() self.character:SetAttribute("vaultspeed", 1) end)
                end
            end)
            return table.unpack(res, 2, res.n)
        end

        mod._onVaultAnimation = FV.wrapV
        if FV.wrapVal then mod._validateFastVault = FV.wrapVal end
        FV.hooked = true
        fvLbl.Text = rem and "Status: siap" or "Status: siap, tapi remote fastvault ga ketemu"
        if not FV.wrapVal then fvLbl.Text = "Status: siap, tapi _validateFastVault ga ketemu (Perfect Vault ga jalan)" end
        -- server punya jalur Commit/Reject buat vault (Remotes.Window.VaultReject). Hitung penolakan pas Fast Vault nyala biar user tau kalau server nolak
        pcall(function()
            local rej = rs.Remotes.Window:FindFirstChild("VaultReject")
            if not rej then return end
            FV.rej, FV.rejT = 0, 0
            track(rej.OnClientEvent:Connect(function()
                if not (FV.on or FV.perfect) then return end
                local now = os.clock()
                if now - FV.rejT > 10 then FV.rej = 0 end
                FV.rejT, FV.rej = now, FV.rej + 1
                if FV.rej == 3 then
                    notify("Fast Vault", "Server nolak vault 3x dalam 10 detik (kemungkinan kena validasi server)")
                    fvLbl.Text = "Status: siap, tapi server nolak vault"
                end
            end))
        end)

        -- dulu: fastvault dikirim tiap 0.5 dtk selama fitur nyala. Log spy: game aslinya cuma ngirim fastvault(player) 1x di tengah vault mode "fast",
        -- ga pernah pakai timer. Spam di luar alur itu dibuang; modul yang di-hook bikin game sendiri yang ngirim pas vault.
    end)

    S.fvRestore = function()
        FV.on, FV.perfect = false, false
        if FV.mod then
            if FV.wrapVal and FV.mod._validateFastVault == FV.wrapVal then FV.mod._validateFastVault = FV.origVal end
            if FV.mod._onVaultAnimation == FV.wrapV then FV.mod._onVaultAnimation = FV.origV end
        end
    end
end, function(e) warn("[CUQY] Fast Vault gagal dipasang: " .. tostring(e)) end)
end
do
local AL2 = {}
do
    local Terrain = workspace:FindFirstChildOfClass("Terrain")
    local flags = S.al
    local orig = setmetatable({}, {__mode = "k"})
    local held = {sky = {}, surf = {}}
    local charSet = setmetatable({}, {__mode = "k"})
    local gsave = {}
    local sweepId = 0
    local WHITE3 = Color3.new(1, 1, 1)
    local SMOOTH = Enum.Material.SmoothPlastic
    local VEG_GRASS = {"grass", "rumput", "weed", "fern", "flower", "bunga"}
    local VEG_TREE = {"tree", "leaf", "leaves", "foliage", "bush", "pohon", "daun", "palm", "branch", "canopy", "shrub", "hedge"}
    local MATS = {}
    if Terrain then
        for _, m in ipairs(Enum.Material:GetEnumItems()) do
            if m ~= Enum.Material.Air and m ~= Enum.Material.Water then
                local ok = pcall(function() return Terrain:GetMaterialColor(m) end)
                if ok then MATS[#MATS + 1] = m end
            end
        end
    end
    local function anyOn()
        return flags.sky or flags.tex or flags.white or flags.grass or flags.trees or flags.lights or flags.perf
    end
    local function skip(i)
        local p = i
        while p and p ~= workspace do
            if charSet[p] or p == espFolder then return true end
            p = p.Parent
        end
        local cam = workspace.CurrentCamera
        return cam ~= nil and i:IsDescendantOf(cam)
    end
    local function save(i, prop)
        local o = orig[i]
        if not o then o = {} orig[i] = o end
        if o[prop] == nil then o[prop] = i[prop] end
    end
    local function nameHas(n, list)
        n = string.lower(n)
        for _, w in ipairs(list) do
            if string.find(n, "%f[%a]" .. w) then return true end
        end
        return false
    end
    local function vegMatch(i, list)
        local p, depth = i, 0
        while p and p ~= workspace and depth < 4 do
            if nameHas(p.Name, list) then return true end
            p = p.Parent
            depth = depth + 1
        end
        return false
    end
    local function applyOne(i)
        if not anyOn() then return end
        local cn = i.ClassName
        if cn == "Sky" or cn == "Atmosphere" or cn == "Clouds" then
            if flags.sky and i.Name ~= "CUQYBlankSky" then
                held.sky[#held.sky + 1] = {inst = i, parent = i.Parent}
                i.Parent = nil
            end
            return
        end
        if i:IsA("BasePart") then
            if i == Terrain then return end
            if not (flags.white or flags.perf or flags.tex or flags.grass or flags.trees) then return end
            if skip(i) then return end
            if flags.white and (i.Color ~= WHITE3 or i.Material ~= SMOOTH or i.Reflectance ~= 0 or i.MaterialVariant ~= "") then
                save(i, "Color") save(i, "Material") save(i, "Reflectance") save(i, "MaterialVariant")
                i.MaterialVariant = ""
                i.Color = WHITE3
                i.Material = SMOOTH
                i.Reflectance = 0
            end
            local hide = (flags.grass and vegMatch(i, VEG_GRASS)) or (flags.trees and vegMatch(i, VEG_TREE))
            if hide then save(i, "Transparency") i.Transparency = 1 end
            if flags.perf or hide then save(i, "CastShadow") i.CastShadow = false end
            if flags.perf and i:IsA("MeshPart") then
                save(i, "RenderFidelity")
                i.RenderFidelity = Enum.RenderFidelity.Performance
            end
            if (flags.tex or flags.white) and i:IsA("MeshPart") and i.TextureID ~= "" then
                save(i, "TextureID")
                i.TextureID = ""
            end
        elseif i:IsA("Decal") then
            if (flags.tex or flags.white) and not skip(i) then save(i, "Transparency") i.Transparency = 1 end
        elseif cn == "SurfaceAppearance" then
            if (flags.tex or flags.white) and not skip(i) then
                held.surf[#held.surf + 1] = {inst = i, parent = i.Parent}
                i.Parent = nil
            end
        elseif cn == "SpecialMesh" then
            if (flags.tex or flags.white) and not skip(i) then
                if i.TextureId ~= "" then save(i, "TextureId") i.TextureId = "" end
                if flags.white and i.VertexColor ~= Vector3.new(1, 1, 1) then save(i, "VertexColor") i.VertexColor = Vector3.new(1, 1, 1) end
            end
        elseif cn == "PointLight" or cn == "SpotLight" or cn == "SurfaceLight" then
            if flags.lights and i.Enabled and not skip(i) then save(i, "Enabled") i.Enabled = false end
        end
    end
    local function restoreProps(props, filter)
        local list = {}
        for inst in pairs(orig) do list[#list + 1] = inst end
        task.spawn(function()
            for idx, inst in ipairs(list) do
                local o = orig[inst]
                if o and inst.Parent and (not filter or filter(inst)) then
                    for _, pr in ipairs(props) do
                        if o[pr] ~= nil then
                            pcall(function() inst[pr] = o[pr] end)
                            o[pr] = nil
                        end
                    end
                end
                if idx % 400 == 0 then task.wait() end
            end
        end)
    end
    local function heldRestore(kind)
        local list = held[kind]
        held[kind] = {}
        for _, h in ipairs(list) do
            if h.parent and h.parent.Parent then pcall(function() h.inst.Parent = h.parent end) end
        end
    end
    local function restoreTex()
        restoreProps({"TextureID", "TextureId", "VertexColor"})
        restoreProps({"Transparency"}, function(i) return i:IsA("Decal") end)
        heldRestore("surf")
    end
    local WATER = {"WaterWaveSize", "WaterWaveSpeed", "WaterReflectance"}
    local function applyGlobal()
        if Terrain then
            if flags.grass then
                if gsave.decor == nil then pcall(function() gsave.decor = Terrain.Decoration end) end
                pcall(function() Terrain.Decoration = false end)
                pcall(function() if sethiddenproperty then sethiddenproperty(Terrain, "Decoration", false) end end)
            elseif gsave.decor ~= nil then
                local d = gsave.decor
                gsave.decor = nil
                pcall(function() Terrain.Decoration = d end)
            end
            if flags.white then
                if not gsave.tcol then
                    gsave.tcol = {}
                    for _, m in ipairs(MATS) do pcall(function() gsave.tcol[m] = Terrain:GetMaterialColor(m) end) end
                end
                for _, m in ipairs(MATS) do pcall(function() Terrain:SetMaterialColor(m, WHITE3) end) end
            elseif gsave.tcol then
                local t = gsave.tcol
                gsave.tcol = nil
                for m, c in pairs(t) do pcall(function() Terrain:SetMaterialColor(m, c) end) end
            end
            if flags.white then
                if gsave.wcol == nil then pcall(function() gsave.wcol = Terrain.WaterColor end) end
                pcall(function() Terrain.WaterColor = WHITE3 end)
            elseif gsave.wcol ~= nil then
                local w = gsave.wcol
                gsave.wcol = nil
                pcall(function() Terrain.WaterColor = w end)
            end
            if flags.perf then
                if not gsave.water then
                    gsave.water = {}
                    for _, pr in ipairs(WATER) do pcall(function() gsave.water[pr] = Terrain[pr] end) end
                end
                for _, pr in ipairs(WATER) do pcall(function() Terrain[pr] = 0 end) end
            elseif gsave.water then
                local w = gsave.water
                gsave.water = nil
                for pr, v in pairs(w) do pcall(function() Terrain[pr] = v end) end
            end
        end
        if flags.white then
            if not gsave.lt then
                gsave.lt = {top = Lighting.ColorShift_Top, bot = Lighting.ColorShift_Bottom}
            end
            pcall(function()
                Lighting.ColorShift_Top = Color3.new(0, 0, 0)
                Lighting.ColorShift_Bottom = Color3.new(0, 0, 0)
            end)
        elseif gsave.lt then
            local l = gsave.lt
            gsave.lt = nil
            pcall(function()
                Lighting.ColorShift_Top, Lighting.ColorShift_Bottom = l.top, l.bot
            end)
        end
        if flags.sky then
            if not (gsave.blank and gsave.blank.Parent) then
                pcall(function()
                    local sk = Instance.new("Sky")
                    sk.Name = "CUQYBlankSky"
                    sk.SkyboxBk, sk.SkyboxDn, sk.SkyboxFt, sk.SkyboxLf, sk.SkyboxRt, sk.SkyboxUp = "", "", "", "", "", ""
                    sk.StarCount = 0
                    sk.CelestialBodiesShown = false
                    sk.Parent = Lighting
                    gsave.blank = sk
                end)
            end
        elseif gsave.blank then
            pcall(function() gsave.blank:Destroy() end)
            gsave.blank = nil
        end
    end
    local function sweepAll()
        sweepId = sweepId + 1
        local my = sweepId
        task.spawn(function()
            for _, i in ipairs(Lighting:GetDescendants()) do pcall(applyOne, i) end
            local list = workspace:GetDescendants()
            for idx, i in ipairs(list) do
                if not running or sweepId ~= my then return end
                pcall(applyOne, i)
                if idx % 400 == 0 then task.wait() end
            end
        end)
    end
    function AL2.set(name, v)
        flags[name] = v and true or false
        if v then
            applyGlobal()
            sweepAll()
            return
        end
        if name == "white" then
            restoreProps({"Color", "Material", "Reflectance", "MaterialVariant"}, function(i) return i:IsA("BasePart") end)
            if not flags.tex then restoreTex() end
        elseif name == "perf" then
            restoreProps({"RenderFidelity"})
            if not (flags.grass or flags.trees) then restoreProps({"CastShadow"}) end
        elseif name == "tex" then
            if not flags.white then restoreTex() end
        elseif name == "grass" or name == "trees" then
            restoreProps({"Transparency"}, function(i) return i:IsA("BasePart") end)
            if not flags.perf then restoreProps({"CastShadow"}) end
        elseif name == "lights" then
            restoreProps({"Enabled"}, function(i) return string.find(i.ClassName, "Light") ~= nil end)
        elseif name == "sky" then
            heldRestore("sky")
        end
        applyGlobal()
        if flags.grass or flags.trees or flags.perf or flags.white or flags.tex or flags.lights then task.delay(1.5, sweepAll) end
    end
    function AL2.restoreAll()
        for _, n in ipairs({"sky", "tex", "white", "grass", "trees", "lights", "perf"}) do
            if flags[n] then AL2.set(n, false) end
        end
        if AL2.fpsChanged and setfpscap then pcall(setfpscap, AL2.fpsOrig or 60) AL2.fpsChanged = false end
    end
    track(workspace.DescendantAdded:Connect(function(i)
        if anyOn() then
            local t0 = RS.prof.on and os.clock()
            pcall(applyOne, i)
            if t0 then RS.prof.add("AntiLag applyOne", t0) end
        end
    end))
    track(Lighting.DescendantAdded:Connect(function(i) if flags.sky then pcall(applyOne, i) end end))
    local function onChar(c)
        charSet[c] = true
        task.defer(function()
            for _, i in ipairs(c:GetDescendants()) do
                local o = orig[i]
                if o then
                    for pr, v in pairs(o) do pcall(function() i[pr] = v end) end
                    orig[i] = nil
                end
            end
        end)
    end
    for _, pl in ipairs(Players:GetPlayers()) do
        track(pl.CharacterAdded:Connect(onChar))
        if pl.Character then charSet[pl.Character] = true end
    end
    track(Players.PlayerAdded:Connect(function(pl) track(pl.CharacterAdded:Connect(onChar)) end))
    task.spawn(function()
        local n = 0
        while running do
            task.wait(2)
            n = n + 1
            if flags.sky then
                for _, c in ipairs(Lighting:GetChildren()) do pcall(applyOne, c) end
                pcall(applyGlobal)
            end
            if n % 4 == 0 and (flags.white or flags.lights) then sweepAll() end
        end
    end)
end
local cView = tMisc:Group("View", 1)
cView:Toggle("FOV_On", "Custom FOV", false, function(v)
    S.fov.on = v
    if not v and S.fov.orig then
        local o = S.fov.orig
        S.fov.orig = nil
        pcall(function() workspace.CurrentCamera.FieldOfView = o end)
    end
end)
cView:Slider("FOV_Val", "FOV", 30, 120, 70, 1, function(v) S.fov.val = v end)
cView:Toggle("AR_On", "Rasio layar custom", false, function(v) S.ar.on = v end)
cView:Slider("AR_Val", "Rasio layar", 0.3, 1.5, 0.75, 0.05, function(v) S.ar.ratio = v end)
cView:Dropdown("AR_Tpl", "Template rasio", {"Pilih template", "Normal (1.00)", "Stretch ringan (0.85)", "4:3 stretch (0.75)", "Stretch sedang (0.65)", "Stretch berat (0.55)", "Gepeng banget (0.45)", "Tinggi / renggang (1.25)"}, "Pilih template", function(v)
    local n = tonumber(string.match(tostring(v), "%(([%d%.]+)%)"))
    local r = Reg["AR_Val"]
    if n and r then r.set(n) end
end)
Reg["AR_Tpl"] = nil
local cLight = tMisc:Group("Fullbright", 1)
cLight:Toggle("FB_On", "Fullbright", false, function(v) S.fb.on = v if v then fbSave() else fbRestore() end end)
cLight:Slider("FB_Bright", "Brightness", 1, 5, 2, 1, function(v) S.fb.bright = v end)
local cAL = tMisc:Group("Anti lag: efek", 2)
local cAM = tMisc:Group("Anti lag: map", 2)
do
    -- Mode hemat lag: satu tap nyalain semua anti lag (efek + map) dan ngurangin beban ESP/cone. Dimatiin = balik ke setelan sebelumnya. Ga disimpan ke config.
    local LITE_IDS = {"AL_Particles", "AL_PostFX", "AL_Shadows", "AL_Quality", "AL_Sky", "AL_Tex", "AL_White", "AL_Grass", "AL_Trees", "AL_Lights", "AL_Perf",
        "ESP_Rate", "ESP_HLMax", "ESP_Outline", "ESP_ObjDist", "ESP_TextDist"}
    local LITE_SET = {ESP_Rate = 600, ESP_HLMax = 3, ESP_Outline = false, ESP_ObjDist = false, ESP_TextDist = 100}
    local saved
    cAL:Toggle("LITE_On", "MODE HEMAT LAG (satu tap)", false, function(v)
        if v then
            if saved then return end
            saved = {}
            for _, id in ipairs(LITE_IDS) do
                local r = Reg[id]
                if r then
                    local old = r.get()
                    saved[id] = old
                    local nv = LITE_SET[id]
                    if nv == nil then nv = true end
                    -- slider yang udah lebih ringan dari target dibiarin
                    if id == "ESP_Rate" and type(old) == "number" and old > nv then nv = old end
                    if id == "ESP_HLMax" and type(old) == "number" and old < nv then nv = old end
                    if id == "ESP_TextDist" and type(old) == "number" and old > 0 and old < nv then nv = old end
                    r.set(nv)
                end
            end
            notify("Mode hemat", "nyala: efek + map diringanin, ESP dikurangin")
        elseif saved then
            for id, val in pairs(saved) do
                local r = Reg[id]
                if r then r.set(val) end
            end
            saved = nil
            notify("Mode hemat", "mati, setelan balik ke sebelumnya")
        end
    end)
    Reg["LITE_On"] = nil
end
cAL:Toggle("AL_Particles", "Matiin partikel / api", false,
    function(v) S.al.particles = v if v then particlesScan() else particlesRestore() end end)
cAL:Toggle("AL_PostFX", "Matiin bloom / blur / DOF", false,
    function(v) S.al.post = v if v then postSweep() else postRestore() end end)
cAL:Toggle("AL_Shadows", "Matiin shadow", false,
    function(v) S.al.shadows = v if v then shadowsSave() else shadowsRestore() end end)
cAL:Toggle("AL_Quality", "Render quality terendah", false, function(v) S.al.quality = v setQuality(v) end)
cAM:Toggle("AL_Sky", "Hapus skybox & awan", false, function(v) AL2.set("sky", v) end)
cAM:Toggle("AL_Tex", "Hapus tekstur", false, function(v) AL2.set("tex", v) end)
cAM:Toggle("AL_White", "Semua putih (non-player)", false, function(v) AL2.set("white", v) end)
cAM:Toggle("AL_Grass", "Hapus rumput", false, function(v) AL2.set("grass", v) end)
cAM:Toggle("AL_Trees", "Hapus pohon & daun", false, function(v) AL2.set("trees", v) end)
cAM:Toggle("AL_Lights", "Matiin lampu", false, function(v) AL2.set("lights", v) end)
cAM:Toggle("AL_Perf", "Ringanin part & air", false, function(v) AL2.set("perf", v) end)
cAL:Slider("AL_FPS", "FPS cap (0 = jangan ubah)", 0, 240, 0, 10, function(v)
    if v > 0 and setfpscap then
        if not AL2.fpsChanged then
            AL2.fpsOrig = nil
            if getfpscap then
                local okc, cur = pcall(getfpscap)
                if okc and type(cur) == "number" and cur > 0 then AL2.fpsOrig = cur end
            end
        end
        AL2.fpsChanged = true
        pcall(setfpscap, v)
    elseif v == 0 and AL2.fpsChanged and setfpscap then
        AL2.fpsChanged = false
        pcall(setfpscap, AL2.fpsOrig or 60)
    end
end)
local AL_IDS = {"AL_Particles", "AL_PostFX", "AL_Shadows", "AL_Quality", "AL_Sky", "AL_Tex", "AL_White", "AL_Grass", "AL_Trees", "AL_Lights", "AL_Perf"}
cAM:Button("SUPER ANTI LAG: semua", function()
    for _, id in ipairs(AL_IDS) do local r = Reg[id] if r then r.set(true) end end
    notify("Anti lag", "Semua nyala")
end)
cAM:Button("Matiin semua anti lag", function()
    for _, id in ipairs(AL_IDS) do local r = Reg[id] if r then r.set(false) end end
    notify("Anti lag", "Semua mati")
end)
do
    -- Silent Veil v5: pakai fisika ASLI tombak Veil (dibaca dari SpearMath hasil dump, bukan hasil ukur/tebakan):
    --   kecepatan = clamp(lama charge * 165, 1, 165) stud/dtk, gravitasi 98.1, tombak muncul di Origin + arah * 3, umur maks 4 dtk.
    -- Server yang menggerakkan tombak, jadi yang bisa diatur cuma arah awal (dan ViewDelay). Pilih survivor TERDEKAT di dalam POV
    -- yang kejangkau, hitung lengkungan (rendah, kalau ketutup tembok coba lob tinggi). Kalau EmpoweredSpear aktif (efek muncul) tembok diabaikan.
    -- TERVERIFIKASI di game 2026-11-26: server NERIMA Direction yang beda dari arah kamera asli (user sengaja melesetin arah,
    -- tetep KENA lewat Silent Veil, termasuk dari jarak ~278 stud). ViewDelay belum kekonfirmasi kepake atau nggak (server ga
    -- pernah nolak lemparan sejauh ini, jadi belum ketahuan apa ViewDelay yang nentuin atau bukan). Kalau ditolak, "Hasil lemparan" nulis DITOLAK.
    S.sv = {on = false, angle = 70, range = 600, cur = nil, shift = false}
    local SV = S.sv
    local SPEED_MAX, GRAV, SPAWN, MAXLIFE = 165, 98.1, 3, 4
    local chargeTs, lastSeq, lastTarget = nil, nil, nil
    local SHIFT_STEPS = {8, 16, 24, 32, 40} -- stud, maks 40
    local shiftBlocked, lastShifted = false, false

    local cSV = tKill:Group("Silent Veil (tombak)", 1)
    local svLbl = cSV:Label("Status: OFF")
    local svRes = cSV:Label("Hasil lemparan: belum ada")
    local pendingTxt, pendingRes
    local function svSay(t) pendingTxt = t end
    local function svResult(t) pendingRes = t end
    -- GUI cuma disentuh dari thread ini (hook jalan di thread game)
    track(RS.Heartbeat:Connect(function()
        if pendingTxt then svLbl.Text = pendingTxt pendingTxt = nil end
        if pendingRes and svRes then svRes.Text = pendingRes pendingRes = nil end
    end))
    cSV:Toggle("SV_On", "Silent Veil", false, function(v)
        SV.on = v
        svSay(v and "ON, nunggu lemparan tombak" or "Status: OFF")
    end)
    cSV:Slider("SV_Angle", "Ukuran lingkaran POV", 20, 170, 70, 5, function(v) SV.angle = v end)
    cSV:Toggle("SV_Shift", "Perpanjang jangkauan (risiko)", false, function(v)
        SV.shift = v
        if v then shiftBlocked = false end
    end)
    cSV:Label("Tahan tombol lempar: survivor terdekat di lingkaran di-lock (merah), tombak melengkung otomatis. Tahan ~2 dtk sampai efek muncul buat tembus tembok.")

    local function alive(ch)
        local h = ch and ch:FindFirstChildOfClass("Humanoid")
        return h and h.Health > 0
    end
    local function veilEquipped(ch)
        if not ch then return false end
        local pl = Players:GetPlayerFromCharacter(ch)
        for _, src in ipairs({ch, pl}) do
            for _, a in ipairs({"MorphedKiller", "SelectedKiller"}) do
                local v = src:GetAttribute(a)
                if type(v) == "string" and v:lower():find("veil", 1, true) then return true end
            end
        end
        if ch:GetAttribute("Veil") == true or ch:GetAttribute("spearmode") == true or ch:GetAttribute("VeilSpearEquipped") == true then return true end
        return ch:FindFirstChild("Spear") ~= nil
    end

    -- POV = lingkaran di layar (ukuran dari SV.angle); radius dihitung dari sudut kamera
    local function povRadius()
        local cam = workspace.CurrentCamera
        if not cam then return 150 end
        local vp = cam.ViewportSize
        local half = math.rad(math.clamp(SV.angle, 10, 170) / 2)
        local fv = math.rad(math.clamp(cam.FieldOfView, 20, 120) / 2)
        local r = (vp.Y / 2) * math.tan(half) / math.tan(fv)
        return math.clamp(r, 40, math.min(vp.X, vp.Y) / 2 * 0.95)
    end
    S.svPovR = povRadius

    -- riwayat posisi survivor (0,6 dtk terakhir). Kecepatan pemain lain dari posisi, bukan dari AssemblyLinearVelocity
    -- (yang sering 0 / telat buat karakter orang lain), jadi prediksi jarak jauh ga ngaco.
    local hist = setmetatable({}, {__mode = "k"})
    track(RS.Heartbeat:Connect(function()
        if not SV.on or not S.awake("veil") then return end
        local now = os.clock()
        for _, p in ipairs(Players:GetPlayers()) do
            local ch = p.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if p ~= lp and hrp then
                local h = hist[hrp]
                if not h then h = {} hist[hrp] = h end
                h[#h + 1] = {now, hrp.Position}
                while #h > 0 and now - h[1][1] > 0.35 do table.remove(h, 1) end
            end
        end
    end))
    -- kecepatan dipecah 2: "now" dari sampel pendek (~0.12 dtk, cepat tanggap kalau survivor belok),
    -- "avg" dari ~0.3 dtk (lebih stabil). Dipakai bareng: belokan ke-detect cepat, noise ga kebawa semua.
    local function velOf(hrp)
        local h = hist[hrp]
        local api = hrp.AssemblyLinearVelocity
        if not h or #h < 4 then return api, api end
        local now = os.clock()
        local last = h[#h]
        local function since(sec)
            for i = #h, 1, -1 do
                if now - h[i][1] >= sec then return h[i] end
            end
            return h[1]
        end
        local function calc(p)
            local dt = last[1] - p[1]
            if dt < 0.05 then return nil end
            local v = (last[2] - p[2]) / dt
            if v.Magnitude > 45 then v = v.Unit * 45 end -- buang lonjakan (teleport / animasi vault)
            return v
        end
        local vNow = calc(since(0.12)) or api
        local vAvg = calc(since(0.3)) or vNow
        return vNow, vAvg
    end

    -- aturan dinding sama kayak SpearWorld.ignore di game: karakter, tanaman, dan part transparan (>= 0.05) ga nyetop tombak
    local function ignoreWorld(p)
        if p == workspace.Terrain then return false end
        local a = p
        while a and a ~= workspace do
            if a:IsA("Model") and a:FindFirstChildOfClass("Humanoid") then return true end
            a = a.Parent
        end
        if p.Name == "Plant" then return true end
        if p.Transparency >= 0.05 then return not p:HasTag("TrueInvis") end
        return false
    end
    local rayP = RaycastParams.new()
    rayP.FilterType = Enum.RaycastFilterType.Exclude
    -- tinggi plafon di atas origin (nil kalau ga ketutup sampe 60 stud / di luar)
    local function ceilingAt(origin)
        local ex = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        rayP.FilterDescendantsInstances = ex
        local r = workspace:Raycast(origin, Vector3.new(0, 60, 0), rayP)
        if r and not ignoreWorld(r.Instance) then return r.Position.Y - origin.Y end
        return nil
    end
    -- true kalau lintasan tombak (parabola) ga nabrak dinding sampai waktu tEnd
    local function pathClear(spawn, v0, tEnd)
        local ex = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        local prev = spawn
        local steps = math.max(math.ceil(tEnd / 0.1), 1)
        for i = 1, steps do
            local t = math.min(i * 0.1, tEnd)
            local pt = spawn + v0 * t + Vector3.new(0, -0.5 * GRAV * t * t, 0)
            local d = pt - prev
            if d.Magnitude > 1e-3 then
                for _ = 1, 8 do
                    rayP.FilterDescendantsInstances = ex
                    local r = workspace:Raycast(prev, d, rayP)
                    if not r then break end
                    if not ignoreWorld(r.Instance) then return false end
                    ex[#ex + 1] = r.Instance
                end
            end
            prev = pt
        end
        return true
    end

    -- dua sudut lempar (rendah dan tinggi) supaya tombak nyampe ke aim dari origin dengan kecepatan v
    local function arcs(origin, aim, v)
        local d = aim - origin
        local dh = Vector3.new(d.X, 0, d.Z)
        local D = dh.Magnitude
        if D < 0.5 then return nil end
        local hdir = dh / D
        local v2 = v * v
        local disc = v2 * v2 - GRAV * (GRAV * D * D + 2 * d.Y * v2)
        if disc < 0 then return nil end
        local s = math.sqrt(disc)
        local out = {}
        for i, sign in ipairs({-1, 1}) do
            local th = math.atan((v2 + sign * s) / (GRAV * D))
            local c = math.cos(th)
            out[i] = {dir = hdir * c + Vector3.new(0, math.sin(th), 0), t = D / (v * c)}
        end
        return out
    end
    -- rencana lempar ke satu survivor: prediksi gerak selama tombak terbang, coba lengkung rendah lalu tinggi
    local function selfLag()
        local okP, ping = pcall(function() return lp:GetNetworkPing() end)
        return okP and math.clamp(ping * 0.5, 0, 0.2) or 0.05
    end
    local function planFor(camO, hrp, speed, pierce)
        local lag = selfLag()
        local vN, vA = velOf(hrp)
        local v = vN
        -- lambat laun makin percaya kecepatan rata-rata buat lemparan yang terbang lama (lebih stabil dari getaran sesaat)
        local blend = math.clamp((hrp.Position - camO).Magnitude / 300, 0, 0.5)
        local vel = Vector3.new(v.X, 0, v.Z):Lerp(Vector3.new(vA.X, 0, vA.Z), blend)
        local hum = hrp.Parent and hrp.Parent:FindFirstChildOfClass("Humanoid")
        local air = hum and hum.FloorMaterial == Enum.Material.Air
        local flatDir = Vector3.new(hrp.Position.X - camO.X, 0, hrp.Position.Z - camO.Z)
        local right = flatDir.Magnitude > 0.01 and flatDir.Unit:Cross(Vector3.yAxis) or Vector3.xAxis
        local ceil = ceilingAt(camO)
        local why, maxR = "jauh", nil
        -- di ruangan sempit/rendah, lob tinggi kena plafon dan lengkung rendah kena tembok/kusen pintu.
        -- coba beberapa titik di badan survivor (turun ke pinggang/kaki, geser dikit ke kiri/kanan):
        -- sudut lemparnya jadi sedikit beda tiap titik, kadang itu yang muat lewat celah. Urut dari paling akurat (tengah badan).
        local spots = {{0, 0}, {-1.5, 0}, {0, 1}, {0, -1}, {-3, 0}, {-1.5, 1}, {-1.5, -1}}
        for _, off in ipairs(spots) do
            local yOff, xOff = off[1], off[2]
            -- plafon rendah (< 15 stud ke atas dari posisi lempar): lob tinggi hampir pasti nabrak, lewatin aja biar ga buang raycast
            local order = (ceil and ceil < 15) and {1} or {1, 2}
            for _, arcIdx in ipairs(order) do
                local dir = (hrp.Position - camO).Unit
                local t, sol = 0, nil
                for _ = 1, 6 do
                    local origin = camO + dir * SPAWN
                    local tt = t + lag -- posisi target yang kita lihat udah telat ~lag dtk dari waktu server
                    local aim = hrp.Position + vel * tt + Vector3.new(0, yOff, 0) + right * xOff
                    if air then
                        aim = aim + Vector3.new(0, math.clamp(v.Y * tt - 0.5 * workspace.Gravity * tt * tt, -12, 12), 0)
                    end
                    local a = arcs(origin, aim, speed)
                    if not a then
                        sol = nil
                        local h = aim.Y - origin.Y
                        maxR = (speed * speed / GRAV) * math.sqrt(math.max(1 - 2 * GRAV * h / (speed * speed), 0))
                        break
                    end
                    sol = a[arcIdx]
                    dir, t = sol.dir, sol.t
                end
                if sol then
                    if t > MAXLIFE - 0.05 then
                        if why ~= "tembok" then why = "lama" end
                    else
                        local origin = camO + sol.dir * SPAWN
                        if pierce or pathClear(origin, sol.dir * speed, t) then
                            return sol.dir, t, arcIdx
                        end
                        why = "tembok"
                    end
                end
            end
        end
        return nil, why, maxR
    end

    -- survivor di dalam POV, urut dari yang terdekat
    local function candidates()
        local cam = workspace.CurrentCamera
        local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if not (cam and myHrp) then return {} end
        local isK = {}
        for _, k in ipairs(S.strictKillers and S.strictKillers() or getKillers()) do isK[k.char] = true end
        local center, rad = cam.ViewportSize / 2, povRadius()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            local ch = p.Character
            if p ~= lp and ch and not isK[ch] and alive(ch)
                and not ch:GetAttribute("Immobile") and not ch:GetAttribute("IsHooked") and not ch:GetAttribute("Knocked") then
                local hrp = ch:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local d = (hrp.Position - myHrp.Position).Magnitude
                    if d <= SV.range then
                        local sp, onScr = cam:WorldToViewportPoint(hrp.Position)
                        if onScr and sp.Z > 0 and (Vector2.new(sp.X, sp.Y) - center).Magnitude <= rad then
                            list[#list + 1] = {hrp = hrp, d = d}
                        end
                    end
                end
            end
        end
        table.sort(list, function(a, b) return a.d < b.d end)
        return list
    end

    -- dipakai Veil lock (tampilan): survivor terdekat di POV; target lama dipertahankan kalau yang baru ga lebih dekat jauh (3 stud)
    S.svTarget = function()
        local list = candidates()
        local best = list[1]
        if best and SV.cur then
            for _, c in ipairs(list) do
                if c.hrp == SV.cur and c.d <= best.d + 3 then best = c break end
            end
        end
        SV.cur = best and best.hrp or nil
        if best then return best.hrp, best.d end
        return nil
    end
    S.svIsVeil = function() return veilEquipped(lp.Character) end

    local function handleThrow(args)
        local ch = lp.Character
        local a1 = args[1]
        if not (ch and type(a1) == "table" and typeof(a1.Direction) == "Vector3" and typeof(a1.Origin) == "Vector3") then
            svSay("Format remote ga dikenali, lemparan lolos asli")
            return
        end
        if not veilEquipped(ch) then svSay("Lolos asli: tombak Veil ga kedeteksi") return end
        local e = ch:GetAttribute("EmpoweredSpear")
        local pierce = e ~= nil and e ~= false and e ~= 0
        local chargeSec
        if chargeTs and type(a1.ReleasedAt) == "number" then chargeSec = a1.ReleasedAt - chargeTs end
        local speed = chargeSec and math.clamp(chargeSec * SPEED_MAX, 1, SPEED_MAX) or SPEED_MAX
        local list = candidates()
        if #list == 0 then svSay("Lolos asli: ga ada survivor di dalam POV / jarak") return end
        local chosen, cdir, ct, carc, usedO
        local failWhy, failC, failR
        for _, c in ipairs(list) do
            local org = a1.Origin
            local dir, t, arc = planFor(org, c.hrp, speed, pierce)
            -- kejauhan: geser titik lempar ke arah target (kecil dulu, maks 40 stud). BERISIKO: server bisa nolak / nandain.
            if not dir and t == "jauh" and SV.shift and not shiftBlocked then
                local flat = Vector3.new(c.hrp.Position.X - org.X, 0, c.hrp.Position.Z - org.Z)
                if flat.Magnitude > 1 then
                    local hd = flat.Unit
                    for _, sh in ipairs(SHIFT_STEPS) do
                        local o2 = a1.Origin + hd * sh
                        local d2, t2, a2 = planFor(o2, c.hrp, speed, pierce)
                        if d2 then dir, t, arc, org = d2, t2, a2, o2 break end
                    end
                end
            end
            if dir then
                chosen, cdir, ct, carc, usedO = c, dir, t, arc, org
                break
            elseif not failC then
                failWhy, failC, failR = t, c, arc
            end
        end
        if not chosen then
            local c = failC
            local pl = c and c.hrp.Parent and Players:GetPlayerFromCharacter(c.hrp.Parent)
            local nm = pl and pl.DisplayName or "?"
            local txt
            if failWhy == "jauh" then
                txt = ("kejauhan, %d stud (maks sekitar %d di ketinggian itu, kurang ~%d)"):format(math.floor(c.d), math.floor(failR or 0), math.max(math.ceil(c.d - (failR or 0)), 1))
            elseif failWhy == "lama" then
                txt = ("kelamaan terbang, %d stud (batas 4 dtk)"):format(math.floor(c.d))
            else
                txt = ("ketutup tembok, %d stud (lengkung rendah dan tinggi sama-sama nabrak)"):format(math.floor(c.d))
            end
            svSay(("Lolos asli: %s %s [kec %d]"):format(nm, txt, math.floor(speed)))
            return
        end
        a1.Direction = cdir
        local shiftTxt = ""
        lastShifted = false
        local sd = (usedO - a1.Origin).Magnitude
        if sd > 0.5 then
            a1.Origin = usedO
            lastShifted = true
            shiftTxt = (", titik lempar digeser %d stud"):format(math.floor(sd + 0.5))
        end
        -- kompensasi lag kayak game (viewDelay): seberapa lama posisi target di layar ketinggalan
        local vdTxt = ""
        local ra = chosen.hrp.Parent and chosen.hrp.Parent:GetAttribute("VeilRenderedAt")
        if type(ra) == "number" and ra == ra then
            local vd = workspace:GetServerTimeNow() - ra
            if vd > 0 and vd < 0.35 then
                a1.ViewDelay = vd
                vdTxt = (", lag %d ms"):format(math.floor(vd * 1000))
            end
        end
        vdTxt = vdTxt .. shiftTxt
        SV.cur = nil
        lastTarget = chosen.hrp
        lastSeq = a1.Sequence
        svSay(("Lock %s (%d stud, terbang %.1f dtk, kec %d%s%s%s)"):format(
            (function()
                local pl = chosen.hrp.Parent and Players:GetPlayerFromCharacter(chosen.hrp.Parent)
                return pl and pl.DisplayName or "?"
            end)(), math.floor(chosen.d), ct, math.floor(speed),
            pierce and ", tembus tembok" or "", carc == 2 and ", lob tinggi" or "", vdTxt))
    end

    local svOld
    local wrap = newcclosure or function(f) return f end
    if hookmetamethod and getnamecallmethod then
        svOld = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            local method = getnamecallmethod()
            if running and (method == "FireServer" or method == "fireServer")
                and typeof(self) == "Instance" and not (checkcaller and checkcaller()) then
                local nm = self.Name:lower()
                if nm == "spearstate" then
                    local a, _, c = ...
                    if a == "charge" and type(c) == "number" then chargeTs = c end
                    setnamecallmethod(method)
                    return svOld(self, ...)
                elseif nm == "aimhold" then
                    local _, on = ...
                    S.aimHold = {on = on == true, t = os.clock()} -- Twist of Fate: AimHold(gun, true/false) pas mulai/selesai aim (dari log spy)
                    setnamecallmethod(method)
                    return svOld(self, ...)
                elseif nm == "spearthrow" and SV.on then
                    local args = table.pack(...)
                    pcall(handleThrow, args)
                    setnamecallmethod(method)
                    return svOld(self, table.unpack(args, 1, args.n))
                end
            end
            return svOld(self, ...)
        end))
    else
        svSay("hookmetamethod ga ada di executor ini")
    end

    -- hasil lemparan dari server (event stop / reject) buat ngecek presisi
    task.spawn(function()
        local ok, re = pcall(function()
            local rs = game:GetService("ReplicatedStorage")
            return rs:WaitForChild("Remotes", 15):WaitForChild("Killers", 15):WaitForChild("Veil", 15):WaitForChild("SpearState", 15)
        end)
        if not (ok and re) then return end
        -- Log spy 2026-11-26 sesi 2 (3 lemparan, KENA bukti nyata lewat Part=Right Arm/Torso): "Impact" SALAH DIBACA di versi
        -- sebelumnya. Di 3 lemparan yang KETERBUKTI kena (ada Part, tubuh survivor), "Impact" tetep false di ketiganya. Jadi
        -- Impact BUKAN penanda kena-survivor (artinya belum jelas -- mungkin "kena tembok/dunia", belum ada contoh wall buat mastiin).
        -- Penanda yang BENERAN jelas: Reason=="hit" muncul di ketiga lemparan itu, dibarengi field Part (BasePart tubuh survivor).
        -- Source juga ADA di payload "stop" sesi ini (beda sama sesi 1 yang ga nampilin Source -- mungkin cuma kepotong serializer lama).
        track(re.OnClientEvent:Connect(function(kind, data)
            if type(data) ~= "table" or not lastSeq or data.Sequence ~= lastSeq then return end
            if kind == "reject" then
                if lastShifted then
                    shiftBlocked = true
                    svResult("Hasil lemparan: DITOLAK server setelah titik lempar digeser. Geser dimatikan otomatis (nyalain lagi lewat toggle).")
                else
                    svResult("Hasil lemparan: DITOLAK server (arah beda dari kamera?)")
                end
            elseif kind == "stop" and (data.Source == nil or data.Source == lp.Character) then
                local hit = data.Reason == "hit"
                local txt
                if hit then
                    local partNm = typeof(data.Part) == "Instance" and data.Part.Name or nil
                    txt = partNm and ("KENA survivor (" .. partNm .. ")") or "KENA survivor"
                elseif data.Reason == "wall" then
                    txt = "kena TEMBOK"
                elseif data.Reason == "expired" then
                    txt = "kadaluarsa"
                elseif type(data.Reason) == "string" then
                    txt = data.Reason
                else
                    txt = "meleset (status ga dikenali)"
                end
                if not hit and typeof(data.Position) == "Vector3" and lastTarget and lastTarget.Parent then
                    txt = txt .. (", %d stud dari target"):format(math.floor((data.Position - lastTarget.Position).Magnitude))
                end
                svResult(("Hasil lemparan #%s: %s"):format(tostring(data.Sequence), txt))
            end
        end))
    end)
    -- sengaja ga re-hook: hook udah pass-through pas running == false (re-hook bisa numpuk layer / rekursi di beberapa executor)
    S.svRestore = function() end
end
do
    local cPred = tKill:Group("Prediksi killer berikutnya", 2)
    local mlbl = cPred:Label("Map: nunggu pengumuman server...")
    local lbl = cPred:Label("Nunggu data...")
    task.spawn(function()
        pcall(function()
            local r = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 15):WaitForChild("Messages", 15):WaitForChild("Mapinfo", 15)
            if not running then return end
            track(r.OnClientEvent:Connect(function(name) S.mapName = tostring(name) end))
        end)
    end)
    local function attr(pl, k)
        local v = pl:GetAttribute(k)
        if v == nil and pl.Character then v = pl.Character:GetAttribute(k) end
        return v
    end
    S.predUpdate = function()
        if S.mapName then
            local inRound = game:GetService("ReplicatedStorage"):GetAttribute("RoundInProgress")
            mlbl.Text = (inRound and "Map sekarang: " or "Map berikutnya: ") .. S.mapName
        end
        local list = {}
        for _, pl in ipairs(Players:GetPlayers()) do
            local v = attr(pl, "KillerChance")
            if type(v) == "number" then list[#list + 1] = {pl = pl, v = v, off = attr(pl, "AllowKiller") == false} end
        end
        if #list == 0 then lbl.Text = "KillerChance ga kebaca di pemain manapun" return end
        table.sort(list, function(a, b)
            if a.off ~= b.off then return not a.off end
            return a.v > b.v
        end)
        local out = {}
        for i = 1, math.min(#list, 6) do
            local e = list[i]
            out[i] = ("%d. %s  %s%s"):format(i, e.pl.DisplayName, tostring(math.floor(e.v * 10 + 0.5) / 10), e.off and "  (AllowKiller off)" or "")
        end
        lbl.Text = table.concat(out, "\n")
    end
end

xpcall(function()
    -- ===== Killer Extras (diadaptasi dari HANX) =====
    local KE = {
        stalk = false, stalkRange = 150, stalkLast = 0, stalkHold = false, stalkWarnT = 0,
        nsd = false,
    }
    S.ke = KE
    local cKE = tKill:Group("Killer extras", 1)

    -- Log spy 2026-11-26 (Stalker asli, 61 entri): client TIDAK PERNAH ngirim StartStalking/UpdateStalking. Yang asli:
    --   tahan M2 -> StalkHold(true) diulang tiap ~0.52 detik, SATU argumen boolean, TANPA target.
    --   lepas sebelum selesai -> StalkHold(false) lalu StopStalking() (no-arg), sekali.
    --   grab/consume -> BasicAttack(true) + ConsumeReady() (no-arg) bareng, dibales server GrabResult(true, char).
    -- Syarat server buat ConsumeReady belum ketahuan (stalk meter / EvolveStage?), jadi auto-consume BELUM diimplementasi -- berisiko nembak di waktu yang salah. Konsumsi tetap manual (tombol serang/ability2 di game).
    local function stalkerFolder()
        local r = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        local k = r and r:FindFirstChild("Killers")
        return k and k:FindFirstChild("Stalker")
    end
    local function stalkRemote(name)
        local st = stalkerFolder()
        return st and st:FindFirstChild(name)
    end
    local function stalkRelease()
        if not KE.stalkHold then return end
        KE.stalkHold = false
        local hold, stop = stalkRemote("StalkHold"), stalkRemote("StopStalking")
        pcall(function() if hold then hold:FireServer(false) end end)
        pcall(function() if stop then stop:FireServer() end end)
    end

    local function nearestSurvivor(origin, range, minHp)
        local best, bestD = nil, math.huge
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= lp and pl.Character and not isSpectator(pl) and roleOf(pl) ~= "killer" then
                local hum = pl.Character:FindFirstChildOfClass("Humanoid")
                local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > minHp then
                    local d = (hrp.Position - origin).Magnitude
                    if d <= range and d < bestD then best, bestD = pl, d end
                end
            end
        end
        return best
    end

    -- Killer yang kepilih dibaca dari MorphedKiller/SelectedKiller (char atau player), sama kayak killerKey() di Parry.
    -- PENTING: remote Stalker.* ADA terus di ReplicatedStorage apapun killer-nya (folder statis per killer), jadi StartStalking
    -- tetep bisa "terkirim" walau yang kepilih killer lain -> server kemungkinan nolak diam-diam. Makanya Auto Stalk WAJIB cek ini dulu.
    local function isStalkerKiller()
        local ch = lp.Character
        if not ch then return false end
        for _, a in ipairs({"MorphedKiller", "SelectedKiller"}) do
            local v = ch:GetAttribute(a) or lp:GetAttribute(a)
            if type(v) == "string" and v:lower():find("stalk", 1, true) then return true end
        end
        return false
    end

    -- Auto Stalk: tahan StalkHold(true) selagi ada survivor (HP > 30) dalam jarak, role Killer, DAN killer yang kepilih = Stalker.
    -- Lepas (StalkHold(false)+StopStalking) begitu target ilang atau toggle dimatiin. Interval ~0.52d niru tempo asli di log.
    track(RS.Heartbeat:Connect(function()
        if not KE.stalk or roleOf(lp) ~= "killer" or not isStalkerKiller() then
            if KE.stalk and os.clock() - KE.stalkLast > 4 and roleOf(lp) == "killer" then
                KE.stalkLast = os.clock()
                notify("Auto Stalk", "killer yang kepilih bukan Stalker, remote ga dikirim")
            end
            stalkRelease()
            return
        end
        local now = os.clock()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        local target = hrp and nearestSurvivor(hrp.Position, KE.stalkRange, 30)
        if not target then
            stalkRelease()
            return
        end
        if now - KE.stalkLast < 0.5 then return end
        local hold = stalkRemote("StalkHold")
        if not hold then
            if now - (KE.stalkWarnT or 0) > 5 then
                KE.stalkWarnT = now
                notify("Auto Stalk", "remote StalkHold ga ketemu di build ini")
            end
            return
        end
        KE.stalkLast, KE.stalkHold = now, true
        pcall(function() hold:FireServer(true) end)
    end))

    -- No Slowdown: naikkan WalkSpeed ke minimal 16 selagi role Killer.
    task.spawn(function()
        while running do
            task.wait(0.2)
            if KE.nsd and roleOf(lp) == "killer" and lp.Character then
                local hum = lp.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.WalkSpeed < 16 then hum.WalkSpeed = 16 end
            end
        end
    end)

    cKE:Toggle("KE_Stalk", "Auto Stalk", false, function(v)
        KE.stalk = v
        if v and not stalkRemote("StalkHold") then notify("Auto Stalk", "remote StalkHold ga ada di build ini") end
        if not v then stalkRelease() end
    end)
    cKE:Slider("KE_StalkRange", "Jarak stalk", 50, 400, 150, 10, function(v) KE.stalkRange = v end, "m")
    cKE:Toggle("KE_NSD", "No Slowdown Killer", false, function(v) KE.nsd = v end)
    cKE:Label("Fitur ini cuma aktif pas role lo Killer.")

    -- ===== Hidden lock (skill 1 / dash) =====
    -- Dasar: log recon Hidden 2026-12-03 (hidden_recon.txt, 3x dash).
    --   skill 1 mulai dari animasi 98163597193511 (Action2, len 2.65); dash beneran jalan ~0.92-1.0 dtk sesudahnya
    --   (client kirim M2StartAC lalu M2, tanpa argumen). Arah dash = arah HORIZONTAL kamera (dirXZ == camXZ di ketiga sampel),
    --   awal ~160-190 stud/dtk, jarak ~35 stud, selesai ~0.35 dtk. Jadi cukup puter yaw kamera ke survivor selama jendela itu,
    --   tanpa hook remote. Pitch tetap ikut lo. Atribut char ChaseTargetUserId dipakai buat target yang lagi dikejar
    --   (BELUM pernah keisi di log, karena sampelnya tanpa survivor) -> fallback survivor terdekat di depan.
    local HL = {on = false, range = 100, cone = 140, hold = 1.5, untilT = 0, startT = 0, target = nil, bound = false, stopConn = nil, warnT = 0}
    KE.hl = HL
    local HL_ANIM = "98163597193511"
    local HL_BIND = "CUQYHiddenLock"
    local RSreal = game:GetService("RunService")

    local function isHiddenKiller()
        local ch = lp.Character
        if not ch then return false end
        for _, a in ipairs({"MorphedKiller", "SelectedKiller"}) do
            local v = ch:GetAttribute(a) or lp:GetAttribute(a)
            if type(v) == "string" and v:lower():find("hidden", 1, true) then return true end
        end
        return false
    end

    local function hlSurvivorHrp(pl, origin, range)
        if not pl or pl == lp then return nil end
        local ch = pl.Character
        if not ch or isSpectator(pl) or roleOf(pl) == "killer" then return nil end
        local hum = ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp) or hum.Health <= 0 or ch:GetAttribute("Knocked") == true then return nil end
        if (hrp.Position - origin).Magnitude > range then return nil end
        return hrp
    end

    local function hlPick(origin, look)
        local ch = lp.Character
        local id = ch and ch:GetAttribute("ChaseTargetUserId")
        if type(id) == "number" and id > 0 then
            local pl = Players:GetPlayerByUserId(id)
            if hlSurvivorHrp(pl, origin, HL.range * 1.5) then return pl end
        end
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude < 0.01 then return nil end
        flat = flat.Unit
        local half = math.rad(HL.cone / 2)
        local best, bestD
        for _, pl in ipairs(Players:GetPlayers()) do
            local hrp = hlSurvivorHrp(pl, origin, HL.range)
            if hrp then
                local d = hrp.Position - origin
                local f = Vector3.new(d.X, 0, d.Z)
                if f.Magnitude > 0.1 then
                    local ang = math.acos(math.clamp(flat:Dot(f.Unit), -1, 1))
                    if ang <= half and (not bestD or d.Magnitude < bestD) then best, bestD = pl, d.Magnitude end
                end
            end
        end
        return best
    end

    local function hlRelease()
        HL.untilT, HL.target = 0, nil
        if HL.bound then
            HL.bound = false
            pcall(function() RSreal:UnbindFromRenderStep(HL_BIND) end)
        end
        if HL.stopConn then
            pcall(function() HL.stopConn:Disconnect() end)
            HL.stopConn = nil
        end
    end

    -- jalan SESUDAH skrip kamera bawaan (Camera priority + 1), jadi yaw kita yang menang tiap frame
    local function hlStep()
        local cam = workspace.CurrentCamera
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not (running and HL.on and cam and hrp) or os.clock() >= HL.untilT then
            hlRelease()
            return
        end
        local tch = HL.target and HL.target.Character
        local thrp = tch and tch:FindFirstChild("HumanoidRootPart")
        if not thrp then
            HL.target = hlPick(hrp.Position, cam.CFrame.LookVector)
            return
        end
        local tpos = thrp.Position
        local vel = thrp.AssemblyLinearVelocity
        local dist = (tpos - hrp.Position).Magnitude
        tpos = tpos + Vector3.new(vel.X, 0, vel.Z) * math.min(0.3, dist / 120)
        local d = tpos - hrp.Position
        local flat = Vector3.new(d.X, 0, d.Z)
        if flat.Magnitude < 0.5 then return end
        flat = flat.Unit
        local look = cam.CFrame.LookVector
        local py = look.Y
        local h = math.sqrt(math.max(0, 1 - py * py))
        local pos = cam.CFrame.Position
        cam.CFrame = CFrame.new(pos, pos + Vector3.new(flat.X * h, py, flat.Z * h))
    end

    local function hlStart(tr)
        if not HL.on or roleOf(lp) ~= "killer" or not isHiddenKiller() then return end
        local cam = workspace.CurrentCamera
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not (cam and hrp) then return end
        hlRelease()
        local pl = hlPick(hrp.Position, cam.CFrame.LookVector)
        local now = os.clock()
        if not pl then
            if now - HL.warnT > 3 then
                HL.warnT = now
                notify("Hidden lock", "ga ada survivor dalam jarak " .. tostring(HL.range) .. "m")
            end
            return
        end
        HL.target, HL.startT, HL.untilT = pl, now, now + HL.hold
        -- kalau skill dibatalin sebelum M2StartAC (~0.72 dtk), lepas kuncian
        if tr then
            HL.stopConn = tr.Stopped:Connect(function()
                if os.clock() - HL.startT < 0.6 then hlRelease() end
            end)
        end
        HL.bound = true
        RSreal:BindToRenderStep(HL_BIND, Enum.RenderPriority.Camera.Value + 1, hlStep)
    end

    local function hlHookChar(ch)
        task.spawn(function()
            local hum = ch:WaitForChild("Humanoid", 10)
            local animator = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5))
            if not animator or not running then return end
            track(animator.AnimationPlayed:Connect(function(tr)
                local a = tr.Animation
                if a and tostring(a.AnimationId):find(HL_ANIM, 1, true) then hlStart(tr) end
            end))
        end)
    end
    track(lp.CharacterAdded:Connect(hlHookChar))
    if lp.Character then hlHookChar(lp.Character) end

    -- ===== Tombol combo Hidden: skill 2 (loncat) -> skill 1 (dash) =====
    -- Dasar: recon Hidden-mob 2026-12-03. PlayerGui["Hidden-mob"].Controls.move1 = skill 2 (loncat), .move2 = skill 1 (dash)
    -- (cocok sama koordinat tap di dua log). Masing-masing punya 1 koneksi MouseButton1Click dari script "Powers" di karakter,
    -- jadi cukup di-fire. BELUM diuji: apa server nerima skill 1 pas masih di udara, dan apa firesignal jalan di executor.
    local CB = {on = false, delay = 0.15, busy = false, gui = nil, btn = nil, pos = nil}
    KE.cb = CB
    local cbDrag = {}

    local function cbButton(name)
        local g = lp:FindFirstChild("PlayerGui")
        g = g and g:FindFirstChild("Hidden-mob")
        local c = g and g:FindFirstChild("Controls")
        return c and c:FindFirstChild(name)
    end
    local function cbClick(b)
        if not b then return false end
        if firesignal then
            if pcall(firesignal, b.MouseButton1Click) then return true end
        end
        if getconnections then
            local ok, cons = pcall(getconnections, b.MouseButton1Click)
            if ok and type(cons) == "table" and cons[1] and pcall(function() cons[1]:Fire() end) then return true end
        end
        return false
    end
    local function cbRun()
        if CB.busy or not running then return end
        if roleOf(lp) ~= "killer" or not isHiddenKiller() then
            notify("Combo Hidden", "cuma jalan pas lo killer Hidden")
            return
        end
        local m1, m2 = cbButton("move1"), cbButton("move2")
        if not (m1 and m2) then
            notify("Combo Hidden", "tombol skill Hidden-mob ga ketemu")
            return
        end
        CB.busy = true
        task.spawn(function()
            if cbClick(m1) then
                task.wait(CB.delay)
                cbClick(m2)
            else
                notify("Combo Hidden", "firesignal/getconnections ga didukung executor ini")
            end
            task.wait(0.3)
            CB.busy = false
        end)
    end
    local function cbClear()
        if CB.gui then pcall(function() CB.gui:Destroy() end) end
        CB.gui, CB.btn = nil, nil
        cbDrag.input = nil
    end
    local function cbBuild()
        cbClear()
        if not CB.on or not running then return end
        local g = Instance.new("ScreenGui")
        g.Name = "CUQYHiddenCombo"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 21
        attach(g)
        CB.gui = g
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local b = Instance.new("TextButton")
        b.Name = "Combo"
        b.Size = UDim2.fromOffset(56, 56)
        b.Position = CB.pos or UDim2.fromOffset(math.max(0, vp.X - 230), math.floor(vp.Y * 0.2))
        b.AutoButtonColor = false
        b.Active = true
        b.Text = "COMBO"
        b.TextSize = 11
        b.Font = Enum.Font.SourceSansBold
        b.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        b.TextColor3 = Color3.fromRGB(240, 240, 240)
        b.BorderSizePixel = 0
        local uc = Instance.new("UICorner")
        uc.CornerRadius = UDim.new(0.5, 0)
        uc.Parent = b
        local st = Instance.new("UIStroke")
        st.Color = Color3.fromRGB(90, 90, 90)
        st.Thickness = 1.5
        st.Parent = b
        b.Parent = g
        CB.btn = b
        b.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                cbDrag.input, cbDrag.moved = i, false
                cbDrag.from, cbDrag.startPos = i.Position, b.AbsolutePosition
            end
        end)
    end
    -- listener global dibuat sekali; pakai input object yang sama biar jempol joystick/kamera ga ikut narik tombol
    track(UIS.InputChanged:Connect(function(i)
        local d, b = cbDrag.input, CB.btn
        if not d or not b then return end
        local isMouse = d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if not (isMouse or i == d) then return end
        local delta = i.Position - cbDrag.from
        if delta.Magnitude > 8 then cbDrag.moved = true end
        if cbDrag.moved then
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
            local x = math.clamp(cbDrag.startPos.X + delta.X, 0, math.max(0, vp.X - 56))
            local y = math.clamp(cbDrag.startPos.Y + delta.Y, 0, math.max(0, vp.Y - 56))
            b.Position = UDim2.fromOffset(x, y)
            CB.pos = b.Position
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        local d = cbDrag.input
        if d and i == d then
            local moved = cbDrag.moved
            cbDrag.input = nil
            if not moved then cbRun() end
        end
    end))

    local cHL = tKill:Group("Hidden lock (skill 1)", 2)
    cHL:Toggle("HL_On", "Auto lock dash ke survivor", false, function(v)
        HL.on = v
        if not v then hlRelease() end
    end)
    cHL:Slider("HL_Range", "Jarak cari target", 30, 200, 100, 5, function(v) HL.range = v end, "m")
    cHL:Slider("HL_Cone", "Sudut cari target", 40, 360, 140, 10, function(v) HL.cone = v end, "der")
    cHL:Slider("HL_Hold", "Durasi lock kamera", 0.8, 2.5, 1.5, 0.1, function(v) HL.hold = v end, "dtk")
    cHL:Label("Pencet skill 1: kamera (yaw) ngunci ke survivor yang dikejar / terdekat di depan.")
    cHL:Toggle("HL_Combo", "Tombol combo (loncat+dash)", false, function(v)
        CB.on = v
        cbBuild()
    end)
    cHL:Slider("HL_ComboDelay", "Jeda loncat > dash", 0, 1.5, 0.15, 0.05, function(v) CB.delay = v end, "dtk")
    cHL:Label("Tombol COMBO bisa digeser: loncat, jeda, dash. Arahin kamera ke atas dulu.")
    -- toggle yang ngirim input ga ikut disimpan di config (selalu mati pas script dimuat)
    Reg["HL_Combo"] = nil

    S.keRestore = function()
        KE.stalk, KE.nsd = false, false
        stalkRelease()
        HL.on = false
        hlRelease()
        CB.on = false
        cbClear()
    end
end, function(e) warn("[CUQY] Killer Extras gagal dipasang: " .. tostring(e)) end)

xpcall(function()
    -- ===== CUQY Extras: Auto Play, Moonwalk, Speed Boost, Crosshair =====
    -- Ditulis ulang dari nol (bukan salinan script lain). Tidak ada nama remote yang dipakai:
    -- interaksi lewat ProximityPrompt yang dicari saat runtime. BELUM diuji di game.
    -- Semua toggle input-producing sengaja TIDAK disimpan di config (selalu mati saat script dimuat).
    local PathfindingService = game:GetService("PathfindingService")
    local X = {
        sb = {on = false, pct = 15},
        mw = {latch = false, held = false, rot = false, btn = true, pos = nil, move = false, yaw = nil, t = 0, swing = 28, freq = 8, smooth = 14},
        ap = {on = false, active = false, sprint = true, sprT = 0, sprN = 0, walkAt = 0, dest = nil, computing = false, wpsGoal = nil, btn = nil, btnWho = nil, mode = "work", btnT = 0, btnProg = 0, faced = nil, gateT = nil, fleeUntil = 0, fleePt = nil, fleeAt = 0, fleeVec = nil, goalInst = nil, goalKind = nil, flee = 45, goal = nil, wps = nil, wi = 2, pathAt = 0, held = nil, thread = nil, lastPos = nil, lastCheck = 0, heal = false},
        ch = {on = false, style = "Plus", size = 12, thick = 2, gap = 4, ox = 0, oy = 0, color = "Putih"},
    }
    S.x = X

    -- helper milik modul ESP/generator ada di dalam blok yang sudah tertutup, jadi diekspor lewat S
    -- (2 baris patch kecil di script: S.tabList dan S.partOf/genProgress/palletDown)
    local partOf, genProgress, palletDown = S.partOf, S.genProgress, S.palletDown
    if not (partOf and genProgress and palletDown and S.tabList) then
        error("helper script belum diekspor (S.partOf / S.genProgress / S.palletDown / S.tabList)")
    end

    -- tab dicari lewat tabList (sama seperti modul Fast Vault) biar aman dari batas local/upvalue
    local function findTab(name)
        for _, t in ipairs(S.tabList) do
            if t.name == name then return t end
        end
        return nil
    end
    local tSv, tKl, tMs = findTab("Survivor"), findTab("Killer"), findTab("Misc")
    if not (tSv and tKl and tMs) then error("tab Survivor/Killer/Misc ga ketemu") end

    local function setLbl(l, t)
        if l and l.Text ~= t then l.Text = t end
    end

    local function myChar()
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hum and hrp and hum.Health > 0 then return ch, hum, hrp end
        return nil
    end

    -- role dicache 0.5 detik supaya Heartbeat ga scan atribut tiap frame
    local roleVal, roleAt = nil, 0
    local function myRole()
        local now = os.clock()
        if now - roleAt > 0.5 then roleVal, roleAt = roleOf(lp), now end
        return roleVal
    end

    local kCache, kAt = {}, 0
    local function killers()
        local now = os.clock()
        if now - kAt > 0.2 then kCache, kAt = getKillers(), now end
        return kCache
    end

    local function nearestKiller(pos)
        local best, bestD = nil, math.huge
        for _, k in ipairs(killers()) do
            if k.hrp and k.hrp.Parent then
                local d = (k.hrp.Position - pos).Magnitude
                if d < bestD then best, bestD = k, d end
            end
        end
        return best, bestD
    end

    local function posOf(inst)
        if not inst then return nil end
        if inst:IsA("Attachment") then return inst.WorldPosition end
        if inst:IsA("BasePart") then return inst.Position end
        local p = partOf(inst)
        if p then return p.Position end
        local ok, v = pcall(function() return inst:GetPivot().Position end)
        if ok then return v end
        return nil
    end

    -- titik berdiri buat repair = part "GeneratorPoint*" di model generator; gate = ExitLever (dari Dump info)
    local wpCache = setmetatable({}, {__mode = "k"})
    local function workPoint(inst, kind, from)
        if kind == "gen" then
            local c = wpCache[inst]
            if not c then
                c = {}
                local seen = {}
                for _, d in ipairs(inst:GetDescendants()) do
                    local part
                    if d:IsA("BasePart") and d.Name:find("GeneratorPoint", 1, true) then part = d
                    elseif d:IsA("StringValue") and d.Name == "GeneratorPoint" and d.Parent and d.Parent:IsA("BasePart") then part = d.Parent end
                    if part and not seen[part] then seen[part] = true c[#c + 1] = part end
                end
                wpCache[inst] = c
            end
            local best, bd
            for _, pt in ipairs(c) do
                if pt.Parent then
                    local d = Vector3.new(pt.Position.X - from.X, 0, pt.Position.Z - from.Z).Magnitude
                    if not bd or d < bd then best, bd = pt, d end
                end
            end
            if best then return best.Position, 4 end
        elseif kind == "gate" then
            local lever = inst:FindFirstChild("ExitLever")
            if lever then
                local ok, pv = pcall(function() return lever:GetPivot().Position end)
                if ok then return pv, 5 end
            end
        end
        return posOf(inst), 6
    end

    local function pickPrompt(inst, words)
        local list = {}
        for _, d in ipairs(inst:GetDescendants()) do
            if d:IsA("ProximityPrompt") and d.Enabled then list[#list + 1] = d end
        end
        for _, p in ipairs(list) do
            local txt = (p.ActionText .. " " .. p.ObjectText):lower()
            for _, w in ipairs(words) do
                if txt:find(w, 1, true) then return p end
            end
        end
        return list[1]
    end

    local function pressPrompt(p)
        if fireproximityprompt then
            if pcall(fireproximityprompt, p) then return true end
        end
        return pcall(function()
            p:InputHoldBegin()
            task.wait(math.max(p.HoldDuration, 0) + 0.05)
            p:InputHoldEnd()
        end)
    end

    -- ===== Tombol HP (PlayerGui.*-mob.Controls.*) =====
    -- Game ini jalan lewat tombol mobile (skill check & parry juga lewat sini), jadi interaksi/serang
    -- dipicu dengan manggil handler tombolnya, sama teknik kayak skill check. Handler Skillcheck_* sengaja di-skip.
    local ONLY_SURV = {SurvivorController = true} -- handler 'action' yang bener2 interaksi (gen/gate/pallet)
    local function findMobBtn(words)
        local gui = lp:FindFirstChild("PlayerGui")
        if not gui then return nil end
        local fallback
        for _, g in ipairs(gui:GetChildren()) do
            if g:IsA("ScreenGui") and g.Name:lower():find("mob", 1, true) then
                local ctl = g:FindFirstChild("Controls") or g
                for _, b in ipairs(ctl:GetDescendants()) do
                    if b:IsA("GuiButton") then
                        local n = b.Name:lower()
                        for _, w in ipairs(words) do
                            if n:find(w, 1, true) then
                                if g.Enabled and b.Visible then return b end
                                fallback = fallback or b
                            end
                        end
                    end
                end
            end
        end
        return fallback
    end
    local function btnFire(b, which, only)
        local pos = b.AbsolutePosition + b.AbsoluteSize / 2
        local sigs = {Down = {"MouseButton1Down"}, Up = {"MouseButton1Up"},
            Tap = {"MouseButton1Down", "MouseButton1Up", "Activated", "MouseButton1Click"}}
        local n, total, names = 0, 0, {}
        for _, sn in ipairs(sigs[which] or sigs.Tap) do
            local sig = b[sn]
            if getconnections then
                local ok, cs = pcall(getconnections, sig)
                if ok then
                    for _, c in ipairs(cs) do
                        total = total + 1
                        local f = c.Function
                        local okS, sc = pcall(function() return getfenv(f).script end)
                        local nm = (okS and sc and sc.Name) or "?"
                        if f and not nm:lower():find("skillcheck", 1, true) and (not only or only[nm]) and pcall(f, pos.X, pos.Y) then
                            n = n + 1
                            names[#names + 1] = nm
                        end
                    end
                end
            end
            -- firesignal cuma kalo tombolnya bener-bener ga punya koneksi (biar ga nyenggol Skillcheck)
            if total == 0 and firesignal and pcall(firesignal, sig, pos.X, pos.Y) then
                n = n + 1
                names[#names + 1] = "firesignal"
            end
        end
        return n, table.concat(names, ",")
    end

    -- ===== Speed Boost + Moonwalk =====
    -- Moonwalk (tahan tombol): badan muter HALUS (bukan snap) ke arah kebalik jalan, ditambah ayun kanan-kiri cepat
    -- di atas heading itu -> animasi jalan maju tapi gerak mundur, kerasa kayak trik moonwalk beneran.
    local fbGui, fbBtn, mwReg, mwBtnClear, mwBtnBuild, mwSync
    local drag = {input = nil, moved = false, from = nil, startPos = nil}
    local function wrapPi(a)
        return (a + math.pi) % (2 * math.pi) - math.pi
    end
    track(RS.Heartbeat:Connect(function(dt)
        local sb, mw = X.sb, X.mw
        -- failsafe: kalo event Ended telat/ilang, state input sendiri yang jadi patokan
        if mw.held and drag and drag.input and drag.input.UserInputState == Enum.UserInputState.End then
            mw.held, drag.input = false, nil
            if mwSync then mwSync() end
        end
        local active = mw.latch or mw.held
        if not (sb.on or active or mw.rot) then return end
        local ch, hum, hrp = myChar()
        if not ch then mw.yaw = nil return end
        local md = hum.MoveDirection
        local moving = md.Magnitude > 0.1 and not hum.Sit
        if active then
            if hum.AutoRotate then hum.AutoRotate = false end
            mw.rot = true
            local lv = hrp.CFrame.LookVector
            if not mw.yaw then mw.yaw = math.atan2(-lv.X, -lv.Z) end
            if moving then
                mw.t = mw.t + dt
                local target = math.atan2(md.X, md.Z) -- yaw arah KEBALIK gerak (look = -md)
                mw.yaw = mw.yaw + wrapPi(target - mw.yaw) * (1 - math.exp(-dt * mw.smooth))
                local wob = math.sin(mw.t * mw.freq * 2 * math.pi) * math.rad(mw.swing)
                hrp.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(0, mw.yaw + wob, 0)
            end
        else
            mw.yaw = nil
            if mw.rot then
                mw.rot = false
                hum.AutoRotate = true
            end
        end
        if sb.on and moving then
            hrp.CFrame = hrp.CFrame + md * (hum.WalkSpeed * sb.pct / 100 * dt)
        end
    end))

    -- ===== Gate Auto Play: cuma jalan kalo lu Survivor yang BENERAN lagi main =====
    -- roleOf() default-nya "survivor" kalo ga nemu team/atribut, jadi spectator & lobby ikut kebaca survivor.
    -- Syarat: ada generator hidup di workspace, bukan spectator, ga lagi nonton orang lain, role survivor.
    local mAt, mVal, mWhy = 0, false, "belum ada match"
    local function inMatch()
        local now = os.clock()
        if now - mAt < 0.4 then return mVal, mWhy end
        mAt = now
        local live = false
        for g in pairs(found.generator) do
            if g.Parent and g:IsDescendantOf(workspace) then live = true break end
        end
        local okS, spec = pcall(isSpectator, lp)
        local cam = workspace.CurrentCamera
        local cs = cam and cam.CameraSubject
        local ch = lp.Character
        local watching = false
        if cs and ch and not cs:IsDescendantOf(ch) then
            local mdl = cs:FindFirstAncestorOfClass("Model")
            local owner = mdl and Players:GetPlayerFromCharacter(mdl)
            watching = owner ~= nil and owner ~= lp
        end
        if not live then mVal, mWhy = false, "belum ada match"
        elseif okS and spec then mVal, mWhy = false, "lagi spectator"
        elseif watching then mVal, mWhy = false, "lagi nonton orang lain"
        elseif lp:GetAttribute("RoundSurvivor") == false then mVal, mWhy = false, "bukan survivor ronde ini"
        elseif myRole() ~= "survivor" then mVal, mWhy = false, "bukan Survivor"
        else mVal, mWhy = true, "" end
        return mVal, mWhy
    end

    -- arah kabur: coba 8 arah, pilih yang paling lowong + paling jauh dari Killer (bukan lurus nabrak tembok)
    local fleeRP = RaycastParams.new()
    fleeRP.FilterType = Enum.RaycastFilterType.Exclude
    fleeRP.RespectCanCollide = true
    local function fleeDir(ch, hrp, away, prev)
        local ex = {ch}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        fleeRP.FilterDescendantsInstances = ex
        local best, bestScore = away, -math.huge
        for i = 0, 7 do
            local dir = CFrame.Angles(0, math.rad(i * 45), 0):VectorToWorldSpace(away)
            local r = workspace:Raycast(hrp.Position, dir * 30, fleeRP)
            local score = (r and r.Distance or 30) + dir:Dot(away) * 20 + (prev and dir:Dot(prev) * 10 or 0)
            if score > bestScore then best, bestScore = dir, score end
        end
        return best
    end

    -- ===== Tombol melayang ↑↓ (toggle moonwalk, bisa digeser) =====
    mwSync = function()
        if not fbBtn then return end
        local on = X.mw.latch or X.mw.held
        if X.mw.move then
            fbBtn.BackgroundColor3 = Color3.fromRGB(60, 90, 160)
            fbBtn.TextColor3 = Color3.fromRGB(240, 240, 240)
        else
            fbBtn.BackgroundColor3 = on and Color3.fromRGB(245, 245, 245) or Color3.fromRGB(28, 28, 28)
            fbBtn.TextColor3 = on and Color3.fromRGB(12, 12, 12) or Color3.fromRGB(240, 240, 240)
        end
    end
    mwBtnClear = function()
        drag.input = nil
        X.mw.held = false
        if fbGui then pcall(function() fbGui:Destroy() end) end
        fbGui, fbBtn = nil, nil
    end
    mwBtnBuild = function()
        mwBtnClear()
        if not X.mw.btn or not running then return end
        local g = Instance.new("ScreenGui")
        g.Name = "CUQYFun"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 21
        attach(g)
        fbGui = g
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local b = Instance.new("TextButton")
        b.Name = "MW"
        b.Size = UDim2.fromOffset(52, 52)
        b.Position = X.mw.pos or UDim2.fromOffset(math.max(0, vp.X - 96), math.floor(vp.Y * 0.5))
        b.AutoButtonColor = false
        b.Active = true
        b.Text = "\u{2191}\u{2193}"
        b.TextSize = 24
        b.Font = Enum.Font.SourceSansBold
        b.BorderSizePixel = 0
        local uc = Instance.new("UICorner")
        uc.CornerRadius = UDim.new(0.5, 0)
        uc.Parent = b
        local st = Instance.new("UIStroke")
        st.Color = Color3.fromRGB(90, 90, 90)
        st.Thickness = 1.5
        st.Parent = b
        b.Parent = g
        fbBtn = b
        mwSync()
        b.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                drag.input, drag.moved = i, false
                drag.from, drag.startPos = i.Position, b.AbsolutePosition
                if not X.mw.move then
                    X.mw.held = true
                    mwSync()
                end
            end
        end)
    end
    -- listener global dibuat sekali; pakai input object yang sama biar jempol joystick ga ikut narik tombol
    track(UIS.InputChanged:Connect(function(i)
        local d = drag.input
        if not d or not fbBtn or not X.mw.move then return end
        local isMouse = d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if not (isMouse or i == d) then return end
        local delta = i.Position - drag.from
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local x = math.clamp(drag.startPos.X + delta.X, 0, math.max(0, vp.X - 52))
        local y = math.clamp(drag.startPos.Y + delta.Y, 0, math.max(0, vp.Y - 52))
        fbBtn.Position = UDim2.fromOffset(x, y)
        X.mw.pos = fbBtn.Position
    end))
    track(UIS.InputEnded:Connect(function(i)
        local d = drag.input
        if not d then return end
        if i == d or (d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1) then
            drag.input = nil
            if X.mw.held then
                X.mw.held = false
                mwSync()
            end
        end
    end))

    -- ===== Auto Play (Survivor): generator terdekat -> repair -> exit gate, menghindar kalau Killer dekat =====
    local ap = X.ap
    local apLbl

    local function apBtnUp()
        local b = ap.btn
        ap.btn = nil
        if b and b.Parent then pcall(btnFire, b, "Up") end
    end
    local function apRelease()
        local p = ap.held
        ap.held = nil
        if p then pcall(function() p:InputHoldEnd() end) end
        apBtnUp()
    end

    -- Jalur dihitung di thread terpisah (ComputeAsync yield -> dulu karakter berhenti tiap re-path = "sendat"),
    -- gerak sebenernya diurus apSteer di Heartbeat: selalu ngarah ke titik look-ahead ~9 stud di depan.
    local function apRepath(hrp, pos)
        if ap.computing then return end
        ap.computing = true
        local from = hrp.Position
        task.spawn(function()
            local path = PathfindingService:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true})
            local ok = pcall(function() path:ComputeAsync(from, pos) end)
            if ok and path.Status == Enum.PathStatus.Success then
                ap.wps, ap.wi = path:GetWaypoints(), 2
            else
                ap.wps = nil
            end
            ap.wpsGoal, ap.pathAt, ap.computing = pos, os.clock(), false
        end)
    end
    local function apGoTo(hum, hrp, pos)
        local now = os.clock()
        if now - ap.walkAt > 1 then ap.sprN = 0 end -- segmen jalan baru
        ap.dest, ap.walkAt = pos, now
        local goalMoved = (not ap.wpsGoal) or (ap.wpsGoal - pos).Magnitude > 6
        local pathEnded = ap.wps and ap.wi > #ap.wps
        if goalMoved or ((not ap.wps or pathEnded) and now - ap.pathAt > 1.5) then
            apRepath(hrp, pos)
        end
        -- deteksi nyangkut: 2 detik hampir ga gerak -> lompat + hitung ulang jalur
        if now - ap.lastCheck > 2 then
            if ap.lastPos and (hrp.Position - ap.lastPos).Magnitude < 1.5 then
                hum.Jump = true
                ap.wps = nil
                ap.pathAt = 0
            end
            ap.lastPos, ap.lastCheck = hrp.Position, now
        end
    end
    local steerAt = 0
    track(RS.Heartbeat:Connect(function()
        if not ap.on or not ap.dest then return end
        local now = os.clock()
        if now - ap.walkAt > 0.4 or now - steerAt < 0.03 then return end
        steerAt = now
        local ch, hum, hrp = myChar()
        if not ch then return end
        local pos = hrp.Position
        local function hd(v) return Vector3.new(v.X - pos.X, 0, v.Z - pos.Z).Magnitude end
        local wps, target = ap.wps, ap.dest
        if wps and #wps > 0 then
            local n = #wps
            local wi = math.clamp(ap.wi, 1, n)
            while wi < n and (hd(wps[wi].Position) < 3 or hd(wps[wi + 1].Position) < hd(wps[wi].Position)) do wi = wi + 1 end
            ap.wi = wi
            local j = wi
            while j < n and hd(wps[j + 1].Position) < 9
                and wps[j + 1].Action ~= Enum.PathWaypointAction.Jump and wps[j].Action ~= Enum.PathWaypointAction.Jump do
                j = j + 1
            end
            target = wps[j].Position
            if wps[wi].Action == Enum.PathWaypointAction.Jump and hd(wps[wi].Position) < 5 then hum.Jump = true end
        end
        hum:MoveTo(target)
    end))
    -- lari: pencet tombol sprint game cuma kalo lagi jalan tapi atribut Sprinting belum true (maks 3x per segmen)
    local function apSprint(ch, hrp)
        if not ap.sprint or ch:GetAttribute("Sprinting") == true or ap.sprN >= 3 then return end
        local now = os.clock()
        if now - ap.sprT < 1.2 then return end
        local v = hrp.AssemblyLinearVelocity
        if Vector3.new(v.X, 0, v.Z).Magnitude < 3 then return end
        ap.sprT, ap.sprN = now, ap.sprN + 1
        local b = findMobBtn({"sprint"})
        if b then pcall(btnFire, b, "Tap") end
    end

    local function apStep()
        local ch, hum, hrp = myChar()
        if not ch then setLbl(apLbl, "Status: karakter belum hidup") return end
        local playing, why = inMatch()
        if not playing then
            apRelease()
            ap.wps, ap.goal, ap.mode, ap.goalInst, ap.fleePt = nil, nil, "work", nil, nil
            if ap.active then
                ap.active = false
                pcall(function() hum:MoveTo(hrp.Position) end)
            end
            setLbl(apLbl, "Status: nunggu match (" .. why .. ")")
            return
        end
        ap.active = true
        local ks = killers()
        local okS, key = pcall(survivorState, lp, ch, hum, hrp, ks)
        if okS and (key == "hooked" or key == "knocked") then
            apRelease()
            setLbl(apLbl, key == "hooked" and "Status: lagi digantung" or "Status: lagi jatuh")
            return
        end
        local now = os.clock()
        local k, kd = nearestKiller(hrp.Position)
        local outR = ap.flee * 1.5
        -- STATE: work <-> flee dengan histeresis. Masuk flee di jarak `flee`, baru balik kerja kalo Killer udah
        -- > flee*1.5 DAN minimal 2.5 detik. Sebelumnya batasnya 1 angka, jadi bolak-balik di garis itu.
        if k and kd <= ap.flee and ap.mode ~= "flee" then
            apRelease()
            ap.mode, ap.fleeUntil, ap.fleePt, ap.goalInst = "flee", now + 2.5, nil, nil
            ap.gateT, ap.faced = nil, nil
        end
        if ap.mode == "flee" and not k then ap.mode, ap.fleePt = "work", nil end
        if ap.mode == "flee" then
            if kd <= outR then ap.fleeUntil = math.max(ap.fleeUntil, now + 1) end
            if now >= ap.fleeUntil then
                ap.mode, ap.fleePt = "work", nil
            else
                apRelease()
                ap.wps = nil
                -- titik kabur di-commit ~1.2 detik, bukan dihitung ulang tiap langkah
                if not ap.fleePt or now - ap.fleeAt > 1.2 or (hrp.Position - ap.fleePt).Magnitude < 4 then
                    local away = hrp.Position - k.hrp.Position
                    away = Vector3.new(away.X, 0, away.Z)
                    if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end
                    local dir = fleeDir(ch, hrp, away.Unit, ap.fleeVec)
                    ap.fleeVec, ap.fleePt, ap.fleeAt = dir, hrp.Position + dir * 40, now
                end
                ap.walkAt = 0
                hum:MoveTo(ap.fleePt)
                if now - ap.fleeAt < 0.5 then ap.sprN = 0 end
                apSprint(ch, hrp)
                setLbl(apLbl, "Status: menghindar dari Killer (" .. math.floor(kd) .. "m)")
                return
            end
        end
        -- pilih target: generator yang AMAN (jauh dari Killer), dan tetep di target yang sama sampai selesai
        local function safe(p)
            return not k or (p - k.hrp.Position).Magnitude > ap.flee * 1.1
        end
        -- survivor lain yang kena hit (bukan jatuh/digantung -> itu butuh pickup, bukan heal), dipilih kalau lebih deket dari generator
        local function nearestInjured(pos)
            local best, bestD
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= lp then
                    local c = pl.Character
                    local h = c and c:FindFirstChildOfClass("Humanoid")
                    local hp = c and c:FindFirstChild("HumanoidRootPart")
                    if c and h and hp and h.Health > 0 then
                        local okS, key = pcall(survivorState, pl, c, h, hp, ks)
                        if okS and key == "injured" and safe(hp.Position) then
                            local d = (hp.Position - pos).Magnitude
                            if not bestD or d < bestD then best, bestD = hp, d end
                        end
                    end
                end
            end
            return best, bestD
        end
        local goalInst, goalKind, goalD
        local sticky = ap.goalInst
        if ap.heal and sticky and sticky.Parent and ap.goalKind == "heal" then
            local okS, key = pcall(survivorState, nil, sticky.Parent, sticky.Parent:FindFirstChildOfClass("Humanoid"), sticky, ks)
            if okS and key == "injured" and safe(sticky.Position) then
                goalInst, goalKind, goalD = sticky, "heal", (sticky.Position - hrp.Position).Magnitude
            end
        end
        if not goalInst and ap.heal then
            local hp, d = nearestInjured(hrp.Position)
            if hp then goalInst, goalKind, goalD = hp, "heal", d end
        end
        if not goalInst and sticky and sticky.Parent and ap.goalKind == "gen" then
            local okG, _, done = pcall(genProgress, sticky)
            local sp = posOf(sticky)
            if okG and not done and sp and safe(sp) then
                goalInst, goalKind, goalD = sticky, "gen", (sp - hrp.Position).Magnitude
            end
        end
        local anyGen = false
        if not goalInst then
            goalD = math.huge
            for inst in pairs(found.generator) do
                if inst.Parent then
                    local okG, _, done = pcall(genProgress, inst)
                    if okG and not done then
                        anyGen = true
                        local pos = posOf(inst)
                        if pos and safe(pos) then
                            local d = (pos - hrp.Position).Magnitude
                            if d < goalD then goalInst, goalKind, goalD = inst, "gen", d end
                        end
                    end
                end
            end
        else
            anyGen = true
        end
        if not goalInst and anyGen then
            apRelease()
            ap.wps = nil
            hum:MoveTo(hrp.Position)
            setLbl(apLbl, "Status: semua generator deket Killer, nunggu")
            return
        end
        if not goalInst then
            for inst in pairs(found.gate) do
                if inst.Parent then
                    local pos = posOf(inst)
                    if pos then
                        local d = (pos - hrp.Position).Magnitude
                        if d < goalD then goalInst, goalKind, goalD = inst, "gate", d end
                    end
                end
            end
        end
        ap.goalInst, ap.goalKind = goalInst, goalKind
        if not goalInst then
            apRelease()
            setLbl(apLbl, "Status: generator/gate belum ketemu")
            return
        end
        local pos, reach = workPoint(goalInst, goalKind, hrp.Position)
        pos = pos or posOf(goalInst)
        local dW = Vector3.new(pos.X - hrp.Position.X, 0, pos.Z - hrp.Position.Z).Magnitude
        if dW > reach then
            apRelease()
            ap.faced = nil
            apGoTo(hum, hrp, pos)
            apSprint(ch, hrp)
            setLbl(apLbl, goalKind == "gen" and "Status: menuju generator"
                or goalKind == "heal" and ("Status: menuju " .. (goalInst.Parent and goalInst.Parent.Name or "teman"))
                or "Status: menuju exit gate")
            return
        end
        ap.lastPos = nil
        ap.walkAt = 0 -- udah nyampe: steering berhenti
        -- hadap generator sekali tiap nyampe
        if goalKind == "gen" and ap.faced ~= goalInst then
            ap.faced = goalInst
            local c = posOf(goalInst)
            if c then pcall(function() hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(c.X, hrp.Position.Y, c.Z)) end) end
        end
        -- gate: tuas ditekan, 6 detik kemudian jalan keluar
        if goalKind == "gate" and not ap.gateT then ap.gateT = now end
        if goalKind == "gate" and now - ap.gateT > 6 then
            apRelease()
            hum:MoveTo(posOf(goalInst) or pos)
            setLbl(apLbl, "Status: jalan lewat exit gate")
            return
        end
        -- ProximityPrompt kalo ada (di build ini ga ada: interaksi lewat tombol action)
        local p = ap.held
        if not (p and p.Parent and p.Enabled) then
            if p then
                ap.held = nil
                pcall(function() p:InputHoldEnd() end)
            end
            local pwords = goalKind == "gen" and {"repair", "fix", "perbaik"}
                or goalKind == "heal" and {"heal", "bandage", "rawat"}
                or {"open", "exit", "buka"}
            p = pickPrompt(goalInst, pwords)
            if p then
                ap.held = p
                if not pcall(function() p:InputHoldBegin() end) then
                    ap.held = nil
                    pressPrompt(p)
                end
            end
        end
        if not ap.held then
            -- tombol action HP -> handler SurvivorController. Ditekan sekali; ditekan lagi HANYA kalo gen ga lagi diperbaiki
            -- (PlayersRepairingCount = 0, atau progress mandek 3 detik), biar ga ke-toggle bolak-balik.
            -- heal: BELUM ADA atribut progress yang terverifikasi di scan, jadi cuma ditekan 1x lalu dibiarkan
            -- sampai target sembuh/ganti/keluar jangkauan. Kalau ternyata harus ditekan ulang, kasih tau buat disesuaikan.
            local b = findMobBtn({"action"})
            if b then
                local need = ap.btn ~= b
                if not need and goalKind == "gen" and now - ap.btnT > 1.5 then
                    local cnt = tonumber(goalInst:GetAttribute("PlayersRepairingCount")) or 0
                    local pr = select(1, genProgress(goalInst)) or 0
                    if cnt == 0 or (now - ap.btnT > 3 and pr <= ap.btnProg + 0.0005) then need = true end
                end
                if need then
                    local n, who = btnFire(b, "Down", ONLY_SURV)
                    if n > 0 then
                        ap.btn, ap.btnWho, ap.btnT = b, who, now
                        ap.btnProg = select(1, genProgress(goalInst)) or 0
                    end
                end
            end
        elseif ap.btn then
            apBtnUp()
        end
        if ap.held or ap.btn then
            local via = ap.btn and (" via tombol " .. ap.btn.Name .. " [" .. tostring(ap.btnWho) .. "]") or ""
            local base = goalKind == "gen" and "Status: memperbaiki generator"
                or goalKind == "heal" and ("Status: menyembuhkan " .. (goalInst.Parent and goalInst.Parent.Name or "teman"))
                or "Status: membuka exit gate"
            setLbl(apLbl, base .. via)
        else
            hum:MoveTo(hrp.Position)
            local nm = goalKind == "heal" and (goalInst.Parent and goalInst.Parent.Name or "teman") or goalInst.Name
            setLbl(apLbl, "Status: tombol action ga kepencet di " .. nm .. "")
        end
    end

    local function apLoop()
        while running and ap.on do
            local ok, err = pcall(apStep)
            if not ok then setLbl(apLbl, "Status: error " .. tostring(err):sub(1, 40)) end
            task.wait(0.1)
        end
        ap.thread = nil
        apRelease()
    end

    local function apSet(v)
        ap.on = v and true or false
        if ap.on then
            if not ap.thread then ap.thread = task.spawn(apLoop) end
        else
            apRelease()
            ap.wps, ap.goal, ap.mode, ap.goalInst, ap.fleePt = nil, nil, "work", nil, nil
            local ch, hum, hrp = myChar()
            if hum then pcall(function() hum:MoveTo(hrp.Position) end) end
            setLbl(apLbl, "Status: mati")
        end
    end

    -- ===== Crosshair custom (dibangun dari Frame, tanpa asset ID) =====
    local CH_COL = {
        Putih = Color3.fromRGB(255, 255, 255), Merah = Color3.fromRGB(255, 60, 60),
        Hijau = Color3.fromRGB(60, 255, 120), Biru = Color3.fromRGB(70, 150, 255),
        Kuning = Color3.fromRGB(255, 235, 0), Cyan = Color3.fromRGB(0, 230, 255),
        Pink = Color3.fromRGB(255, 105, 180),
    }
    local chGui = nil
    local function chClear()
        if chGui then
            pcall(function() chGui:Destroy() end)
            chGui = nil
        end
    end
    local function chBuild()
        chClear()
        local c = X.ch
        if not c.on or not running then return end
        local col = CH_COL[c.color] or CH_COL.Putih
        local g = Instance.new("ScreenGui")
        g.Name = "CUQYCrosshair"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 20
        attach(g)
        chGui = g
        local root = Instance.new("Frame")
        root.Name = "Root"
        root.BackgroundTransparency = 1
        root.AnchorPoint = Vector2.new(0.5, 0.5)
        root.Position = UDim2.new(0.5, c.ox, 0.5, c.oy)
        root.Size = UDim2.fromOffset(0, 0)
        root.Parent = g
        local function piece(w, h, x, y, rot, round, plain)
            local f = Instance.new("Frame")
            f.BackgroundColor3 = col
            f.BorderSizePixel = 0
            f.AnchorPoint = Vector2.new(0.5, 0.5)
            f.Size = UDim2.fromOffset(w, h)
            f.Position = UDim2.fromOffset(x, y)
            f.Rotation = rot or 0
            if not plain then
                local st = Instance.new("UIStroke")
                st.Color = Color3.fromRGB(0, 0, 0)
                st.Thickness = 1
                st.Transparency = 0.4
                st.Parent = f
            end
            if round then
                local uc = Instance.new("UICorner")
                uc.CornerRadius = UDim.new(0.5, 0)
                uc.Parent = f
            end
            f.Parent = root
            return f
        end
        local L, T, G = c.size, c.thick, c.gap
        local style = c.style
        if style == "Plus" or style == "Plus + titik" then
            piece(T, L, 0, -(G + L / 2))
            piece(T, L, 0, G + L / 2)
            piece(L, T, -(G + L / 2), 0)
            piece(L, T, G + L / 2, 0)
            if style == "Plus + titik" then piece(T + 1, T + 1, 0, 0, 0, true) end
        elseif style == "Titik" then
            piece(T * 2, T * 2, 0, 0, 0, true)
        elseif style == "Silang (X)" then
            piece(T, L * 2, 0, 0, 45)
            piece(T, L * 2, 0, 0, -45)
        elseif style == "Lingkaran" then
            local ring = piece(L * 2, L * 2, 0, 0, 0, true, true)
            ring.BackgroundTransparency = 1
            local rs = Instance.new("UIStroke")
            rs.Color = col
            rs.Thickness = T
            rs.Parent = ring
        end
    end

    -- ===== UI =====
    local cAP = tSv:Group("Auto Play (survivor)", 1)
    apLbl = cAP:Label("Status: mati")
    cAP:Toggle("AP_On", "Auto Play", false, function(v) apSet(v) end)
    cAP:Toggle("AP_Sprint", "Lari otomatis (sprint)", true, function(v) ap.sprint = v end)
    cAP:Toggle("AP_Heal", "Heal teman (belum diuji)", false, function(v) ap.heal = v end)
    cAP:Slider("AP_Flee", "Jarak menghindar Killer", 15, 90, 45, 5, function(v) ap.flee = v end, "m")
    cAP:Label("Skill check (F6) biarin ON biar repair jalan. Heal belum dikonfirmasi.")

    local cMW = tMs:Group("Fun menu", 1)
    cMW:Toggle("MW_On", "Moonwalk (nyala terus)", false, function(v) X.mw.latch = v mwSync() end)
    local moonKeybindOk = false
    if type(addPCKeybind) == "function" then
        moonKeybindOk = pcall(addPCKeybind, cMW, "Moonwalk")
    end
    if not moonKeybindOk then
        local fallbackOk = pcall(function()
            local button
            button = cMW:Button("PC keybind — Moonwalk: " .. tostring((S.keybinds and S.keybinds.Moonwalk) or "None"), function()
                S.keybindCapture = "Moonwalk"
                if button and button.Parent then button.Text = "Tekan tombol untuk Moonwalk (Esc = kosong)" end
            end)
            S.keybindButtons = S.keybindButtons or {}
            S.keybindButtons.Moonwalk = button
        end)
        if not fallbackOk then
            pcall(function() cMW:Label("Keybind PC Moonwalk tidak tersedia; tombol layar tetap bisa digunakan.") end)
        end
    end
    cMW:Toggle("MW_Btn", "Tombol ↑↓ di layar", true, function(v) X.mw.btn = v mwBtnBuild() end)
    cMW:Toggle("MW_Move", "Mode geser tombol", false, function(v) X.mw.move = v mwSync() end)
    cMW:Slider("MW_Swing", "Ayun kanan-kiri", 0, 60, 28, 2, function(v) X.mw.swing = v end, "°")
    cMW:Slider("MW_Freq", "Kecepatan ayun", 3, 16, 8, 1, function(v) X.mw.freq = v end, "Hz")
    cMW:Slider("MW_Smooth", "Kehalusan putar", 6, 30, 14, 1, function(v) X.mw.smooth = v end)
    cMW:Label("Tahan tombol ↑↓ buat moonwalk. Mode geser buat mindahin tombol.")
    X.mw.btn = true
    mwBtnBuild()

    local cSB = tMs:Group("Speed boost", 1)
    cSB:Toggle("SB_On", "Speed Boost", false, function(v) X.sb.on = v end)
    cSB:Slider("SB_Pct", "Tambahan kecepatan", 5, 100, 15, 5, function(v) X.sb.pct = v end, "%")
    cSB:Label("Geser lewat CFrame. Pakai kecil, server bisa deteksi.")

    local cCH = tMs:Group("Crosshair custom", 2)
    cCH:Toggle("CH_On", "Crosshair", false, function(v) X.ch.on = v chBuild() end)
    cCH:Dropdown("CH_Style", "Bentuk", {"Plus", "Plus + titik", "Titik", "Silang (X)", "Lingkaran"}, "Plus", function(v) X.ch.style = v chBuild() end)
    cCH:Dropdown("CH_Color", "Warna", {"Putih", "Merah", "Hijau", "Biru", "Kuning", "Cyan", "Pink"}, "Putih", function(v) X.ch.color = v chBuild() end)
    cCH:Slider("CH_Size", "Ukuran", 4, 40, 12, 1, function(v) X.ch.size = v chBuild() end, "px")
    cCH:Slider("CH_Thick", "Ketebalan", 1, 6, 2, 1, function(v) X.ch.thick = v chBuild() end, "px")
    cCH:Slider("CH_Gap", "Celah tengah", 0, 20, 4, 1, function(v) X.ch.gap = v chBuild() end, "px")
    cCH:Slider("CH_X", "Geser horizontal", -150, 150, 0, 1, function(v) X.ch.ox = v chBuild() end, "px")
    cCH:Slider("CH_Y", "Geser vertikal", -150, 150, 0, 1, function(v) X.ch.oy = v chBuild() end, "px")

    mwReg = Reg["MW_On"]
    -- Autosave config sekarang juga menyimpan state toggle fitur yang sebelumnya dikecualikan.

    S.xRestore = function()
        X.sb.on, X.mw.latch, X.mw.held = false, false, false
        apSet(false)
        chClear()
        mwBtnClear()
        local _, mhum = myChar()
        if mhum and X.mw.rot then mhum.AutoRotate = true end
        X.mw.rot = false
    end
end, function(e) warn("[CUQY] Extras gagal dipasang: " .. tostring(e)) end)

-- ===== Veil lock: ESP target ke-LOCK setelah tombol lempar tombak ditahan >= batas =====
-- Target = survivor yang bakal dipilih Silent Veil. Lingkaran = sudut bidik Silent Veil. Visual aja (ESP + lingkaran).
xpcall(function()
    local RSv = RS
    local UISv = game:GetService("UserInputService")

    -- ---------- pelacak tahan tombol lempar ----------
    local H = {t0 = nil, t1 = nil, name = nil, learn = nil, learning = false}
    S.hold = H
    local LFILE = BASE .. "spearbtn.txt"
    if isfile and readfile then
        local okF, has = pcall(isfile, LFILE)
        if okF and has then
            local okR, t = pcall(readfile, LFILE)
            if okR and type(t) == "string" and t ~= "" then H.learn = t end
        end
    end
    -- tombol HP yang jelas bukan lempar tombak
    local EXCL = {"survivor", "attack", "atk", "action", "vault", "drop", "crouch", "sprint", "emote", "chat", "interact", "carry", "hook", "jump", "menu", "pause"}
    local function candidate(id)
        if H.learn then return id == H.learn end
        if id:sub(1, 4) == "key:" then return true end
        -- HP: tombol ability killer = Controls.move1 / move2 (dari scan tombol HP pas jadi Slasher; Veil belum discan)
        local leaf = (id:match("[^%.]+$") or id):lower()
        if leaf:find("^move%d") or leaf:find("abil", 1, true) then return true end
        local n = id:lower()
        for _, w in ipairs(EXCL) do
            if n:find(w, 1, true) then return false end
        end
        return true
    end
    local function pressed(id)
        if S.onBtn then pcall(S.onBtn, id, true) end
        if H.learning then
            H.learning = false
            H.learn = id
            if writefile then pcall(writefile, LFILE, id) end
            notify("Veil lock", "Tombol lempar direkam: " .. id)
            return
        end
        if candidate(id) then H.t0, H.t1, H.name = os.clock(), nil, id end
    end
    local function released(id)
        if S.onBtn then pcall(S.onBtn, id, false) end
        if H.name == id and H.t0 and not H.t1 then H.t1 = os.clock() end
    end
    local hooked = setmetatable({}, {__mode = "k"})
    local function hookBtn(b)
        if hooked[b] or not b:IsA("GuiButton") then return end
        local g = b:FindFirstAncestorOfClass("ScreenGui")
        if not (g and g.Name:lower():find("mob", 1, true)) then return end
        hooked[b] = true
        local id = "btn:" .. (b:GetFullName():gsub("^.*PlayerGui%.", ""))
        b.InputBegan:Connect(function(i)
            local t = i.UserInputType
            if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then pressed(id) end
        end)
        b.InputEnded:Connect(function(i)
            local t = i.UserInputType
            if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then released(id) end
        end)
    end
    local function scanMob()
        for _, g in ipairs(pg:GetChildren()) do
            if g:IsA("ScreenGui") and g.Name:lower():find("mob", 1, true) then
                for _, d in ipairs(g:GetDescendants()) do hookBtn(d) end
            end
        end
    end
    scanMob()
    track(pg.DescendantAdded:Connect(function(d) if d:IsA("GuiButton") then task.defer(hookBtn, d) end end))
    task.spawn(function()
        while running do task.wait(6) pcall(scanMob) end
    end)
    -- keyboard / gamepad: tombol ability dari atribut player (kb_ability1/2, pad_ability1/2)
    local function keyId(i)
        for _, a in ipairs({"kb_ability1", "kb_ability2", "pad_ability1", "pad_ability2"}) do
            local v = lp:GetAttribute(a)
            if type(v) == "string" and v ~= "" and (i.UserInputType.Name == v or i.KeyCode.Name == v) then return "key:" .. v end
        end
        return nil
    end
    track(UISv.InputBegan:Connect(function(i) local k = keyId(i) if k then pressed(k) end end))
    track(UISv.InputEnded:Connect(function(i) local k = keyId(i) if k then released(k) end end))
    -- durasi tahan (detik), nil kalo ga ada tahan yang relevan. held = masih ditahan
    function H.dur()
        if not H.t0 then return nil end
        local now = os.clock()
        if not H.t1 then
            local d = now - H.t0
            if d > 15 then return nil end -- event lepas ilang -> anggap basi
            return d, true
        end
        if now - H.t1 < 0.7 then return H.t1 - H.t0, false end
        return nil
    end
    S.holdDur = function() return (H.dur()) end

    -- ---------- visual ----------
    local VL = {
        on = true, show = true, veilOnly = false,
        colLock = Color3.fromRGB(255, 45, 45), colFov = Color3.fromRGB(255, 255, 255),
        set = {}, tgt = nil,
    }
    S.vlock = VL
    local gui, circ, stroke
    local function circClear()
        if gui then pcall(function() gui:Destroy() end) end
        gui, circ, stroke = nil, nil, nil
    end
    local function circBuild()
        circClear()
        if not VL.show then return end
        local g = Instance.new("ScreenGui")
        g.Name = "CUQYVeil"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 20
        attach(g)
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Position = UDim2.fromScale(0.5, 0.5)
        f.Size = UDim2.fromOffset(200, 200)
        f.BackgroundTransparency = 1
        f.BorderSizePixel = 0
        f.Visible = false
        pcall(function() f.Interactable = false end)
        local uc = Instance.new("UICorner")
        uc.CornerRadius = UDim.new(0.5, 0)
        uc.Parent = f
        local st = Instance.new("UIStroke")
        st.Thickness = 2
        st.Transparency = 0.25
        st.Color = VL.colFov
        st.Parent = f
        f.Parent = g
        gui, circ, stroke = g, f, st
    end
    -- radius px dari sudut bidik Silent Veil (sudut kamera -> piksel)
    local function circR()
        if S.svPovR then return S.svPovR() end
        return 150
    end
    local function paint(plr, st)
        local v = pvis[plr]
        if not (v and v.hl and v.hl.Parent) then return end
        local c = (st == "lock") and VL.colLock or v.baseCol
        if c then v.hl.FillColor, v.hl.OutlineColor = c, c end
    end

    local actAt, actV = 0, false
    local function active()
        local now = os.clock()
        if now - actAt < 0.5 then return actV end
        actAt = now
        actV = VL.on and not S.lobby and roleOf(lp) == "killer" and S.awake("veil")
            and (not VL.veilOnly or (S.svIsVeil and S.svIsVeil()))
        return actV
    end

    local vlLbl, infoLbl
    local lastTxt, lastInfo, lastT, pickT = "", "", 0, 0
    track(RSv.RenderStepped:Connect(function()
        local now = os.clock()
        if now - lastT < 0.033 then return end
        lastT = now
        if not active() then
            if circ then circ.Visible = false end
            if next(VL.set) then
                local old = VL.set
                VL.set = {}
                for plr in pairs(old) do paint(plr, nil) end
            end
            return
        end
        local ch = lp.Character
        local charging = ch and ch:GetAttribute("VeilSpearCharging") and true or false
        local ev = ch and ch:GetAttribute("EmpoweredSpear")
        local empowered = ev ~= nil and ev ~= false and ev ~= 0
        local newSet = {}
        if charging then
            if now - pickT > 0.12 then
                pickT = now
                local hrp = S.svTarget and S.svTarget()
                VL.tgt = hrp and hrp.Parent and Players:GetPlayerFromCharacter(hrp.Parent) or nil
            end
            if VL.tgt and pvis[VL.tgt] then newSet[VL.tgt] = "lock" end
        else
            VL.tgt = nil
            S.sv.cur = nil
        end
        local old = VL.set
        VL.set = newSet
        for plr, st in pairs(newSet) do if old[plr] ~= st then paint(plr, st) end end
        for plr in pairs(old) do if not newSet[plr] then paint(plr, nil) end end
        if circ then
            circ.Visible = true
            local r = circR()
            if math.abs(circ.AbsoluteSize.X / 2 - r) > 2 then circ.Size = UDim2.fromOffset(r * 2, r * 2) end
            local c = VL.colFov
            if charging then c = empowered and VL.colLock or VL.colFov:Lerp(VL.colLock, 0.5) end
            if stroke.Color ~= c then stroke.Color = c end
        end
        if vlLbl then
            local t
            if charging and VL.tgt then
                t = (empowered and "LOCK (tembus tembok): " or "LOCK: ") .. tostring(VL.tgt.DisplayName)
            elseif charging then
                t = empowered and "Siap, tapi ga ada target di POV" or "Nahan... ga ada target di POV"
            else
                t = "Siap: tahan tombol lempar"
            end
            if t ~= lastTxt then lastTxt = t vlLbl.Text = t end
        end
    end))

    -- ---------- UI ----------
    local cVL = tKill:Group("Veil lock", 2)
    vlLbl = cVL:Label("Siap: tahan tombol lempar")
    cVL:Label("Lingkaran = POV Silent Veil. Survivor terdekat di dalamnya di-lock (merah) pas lempar.")
    circBuild()

    local prevRestore = S.xRestore
    S.xRestore = function()
        if prevRestore then pcall(prevRestore) end
        VL.on = false
        VL.set = {}
        circClear()
    end
end, function(e) warn("[CUQY] Veil lock gagal dipasang: " .. tostring(e)) end)

-- ===== Spectator counter =====
-- Penanda (dari sampel 2026-11-29): kamera spectator disetel dari arah kamera target, bocor lewat atribut CamLook di karakter spectator.
-- CamLook spectator = arah kamera kita dengan telat ~0.5-1 dtk. Dihitung nonton kita kalau CamLook-nya cocok (dot >= 0.985)
-- dengan salah satu arah kamera kita dalam 2.5 dtk terakhir, di >= 60% dari 8 pengecekan terakhir (0.25 dtk/cek).
-- Cuma diuji dengan 1 spectator. Kalau kita sendiri lagi spectator, hitungan dimatiin (spectator lain bisa nonton target yang sama).
xpcall(function()
    local SP = {on = true, count = 0, prev = 0, st = {}, hist = {}}
    S.sp = SP
    local tabM
    for _, t in ipairs(S.tabList) do
        if t.name == "Misc" then tabM = t break end
    end
    if not tabM then error("tab Misc ga ketemu") end

    -- ---------- overlay: mata kecil + angka (bisa digeser) ----------
    local gui = Instance.new("ScreenGui")
    gui.Name = "CUQYSpec"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 21
    attach(gui)
    local box = Instance.new("Frame")
    box.Size = UDim2.fromOffset(58, 26)
    box.Position = UDim2.new(0.5, 60, 0, 54)
    box.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
    box.BackgroundTransparency = 0.35
    box.BorderSizePixel = 0
    box.Active = true
    box.Parent = gui
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 13)
    bc.Parent = box
    local eye = Instance.new("Frame")
    eye.Size = UDim2.fromOffset(18, 11)
    eye.Position = UDim2.fromOffset(9, 7)
    eye.BackgroundTransparency = 1
    eye.Parent = box
    local ec = Instance.new("UICorner")
    ec.CornerRadius = UDim.new(0.5, 0)
    ec.Parent = eye
    local es = Instance.new("UIStroke")
    es.Thickness = 1.5
    es.Color = Color3.fromRGB(235, 235, 235)
    es.Parent = eye
    local pupil = Instance.new("Frame")
    pupil.Size = UDim2.fromOffset(5, 5)
    pupil.AnchorPoint = Vector2.new(0.5, 0.5)
    pupil.Position = UDim2.fromScale(0.5, 0.5)
    pupil.BackgroundColor3 = Color3.fromRGB(235, 235, 235)
    pupil.BorderSizePixel = 0
    pupil.Parent = eye
    local pc = Instance.new("UICorner")
    pc.CornerRadius = UDim.new(0.5, 0)
    pc.Parent = pupil
    local num = Instance.new("TextLabel")
    num.Size = UDim2.fromOffset(24, 26)
    num.Position = UDim2.fromOffset(30, 0)
    num.BackgroundTransparency = 1
    num.Font = Enum.Font.GothamBold
    num.TextSize = 15
    num.TextColor3 = Color3.fromRGB(235, 235, 235)
    num.Text = "0"
    num.Parent = box
    local function paint(n)
        local c = n > 0 and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(235, 235, 235)
        es.Color, pupil.BackgroundColor3, num.TextColor3 = c, c, c
        num.Text = tostring(n)
    end

    local drag = {input = nil, from = nil, start = nil}
    track(box.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag.input, drag.from, drag.start = i, i.Position, box.AbsolutePosition
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        local d = drag.input
        if not d then return end
        local isMouse = d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if not (isMouse or i == d) then return end
        local delta = i.Position - drag.from
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        box.Position = UDim2.fromOffset(math.clamp(drag.start.X + delta.X, 0, math.max(0, vp.X - 58)), math.clamp(drag.start.Y + delta.Y, 0, math.max(0, vp.Y - 26)))
    end))
    track(UIS.InputEnded:Connect(function(i)
        local d = drag.input
        if d and (i == d or (d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1)) then
            drag.input = nil
        end
    end))

    -- ---------- riwayat arah kamera kita (tiap 0.1 dtk, simpan 2.5 dtk) ----------
    task.spawn(function()
        while running do
            local now = os.clock()
            local cam = workspace.CurrentCamera
            if cam then SP.hist[#SP.hist + 1] = {t = now, v = cam.CFrame.LookVector} end
            local mine = lp.Character and lp.Character:GetAttribute("CamLook")
            if typeof(mine) == "Vector3" and mine.Magnitude > 0.5 then SP.hist[#SP.hist + 1] = {t = now, v = mine.Unit} end
            while #SP.hist > 0 and now - SP.hist[1].t > 2.5 do table.remove(SP.hist, 1) end
            task.wait(0.1)
        end
    end)

    -- ---------- deteksi ----------
    local function evaluate()
        local okMe, meSpec = pcall(isSpectator, lp)
        if okMe and meSpec then return 0, {} end
        local n, names, alive = 0, {}, {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then
                local okS, spec = pcall(isSpectator, p)
                local cl = okS and spec and p.Character and p.Character:GetAttribute("CamLook")
                if typeof(cl) == "Vector3" and cl.Magnitude > 0.5 then
                    alive[p] = true
                    local u = cl.Unit
                    local best = -1
                    for _, h in ipairs(SP.hist) do
                        local d = u:Dot(h.v)
                        if d > best then best = d end
                    end
                    local st = SP.st[p]
                    if not st then st = {} SP.st[p] = st end
                    st[#st + 1] = best >= 0.985 and 1 or 0
                    if #st > 8 then table.remove(st, 1) end
                    local sum = 0
                    for _, x in ipairs(st) do sum = sum + x end
                    if #st >= 4 and sum >= #st * 0.6 then
                        n = n + 1
                        names[#names + 1] = p.DisplayName
                    end
                end
            end
        end
        for p in pairs(SP.st) do
            if not alive[p] then SP.st[p] = nil end
        end
        return n, names
    end
    task.spawn(function()
        while running do
            task.wait(0.25)
            if SP.on then
                local ok, n, names = pcall(evaluate)
                if ok then
                    SP.count = n
                    paint(n)
                    if n > SP.prev then notify("Spectator", table.concat(names, ", ") .. " nonton lu") end
                    SP.prev = n
                end
            end
        end
    end)

    -- ---------- UI ----------
    local cSP = tabM:Group("Spectator", 1)
    cSP:Toggle("SPC_On", "Hitung spectator", true, function(v)
        SP.on = v
        box.Visible = v
        if not v then SP.count, SP.prev, SP.st = 0, 0, {} end
    end)
    cSP:Label("Ikon mata bisa digeser. Angka merah = spectator yang nonton lu.")

    S.spRestore = function()
        SP.on = false
        pcall(function() gui:Destroy() end)
    end
end, function(e) warn("[CUQY] Spectator counter gagal dipasang: " .. tostring(e)) end)

local cleanup
local cUI = tSet:Group("Tampilan", 1)
cUI:Dropdown("UI_Size", "Ukuran", {"Kecil", "Sedang", "Besar", "Jumbo"}, "Sedang", function(v) curSize = v applyLayout() end)
cUI:Dropdown("UI_Ratio", "Rasio", {"4:3", "16:10", "16:9", "21:9"}, "16:9", function(v) curRatio = v applyLayout() end)
cUI:Dropdown("UI_Theme", "Tema", {"Gelap", "Terang"}, "Gelap", function(v) applyTheme(v == "Terang" and "light" or "dark") end)
cUI:Toggle("UI_AccentOn", "Warna aksen custom", false,
    function(v)
        S.ui.accentOn = v
        if selectTab and S.selTab then selectTab(S.selTab) end
    end,
    {id = "UI_Accent", default = ACCENT_DEFAULT, cb = function(c)
        S.ui.accent = c
        if selectTab and S.selTab then selectTab(S.selTab) end
    end})
local cMenu = tSet:Group("Menu", 2)
cMenu:Toggle("UI_AutoSleep", "Hemat: fitur tidur otomatis", true, function(v) CTX.on = v end)
cMenu:Button("Reset config", function()
    local p = findFile(CFG_FILE)
    if p and delfile then pcall(delfile, p) end
    notify("Config", "Dihapus, berlaku pas execute ulang")
end)
cMenu:Button("Unload CUQY REMAKE", function() cleanup() end)
cMenu:Label("PC: Ctrl kanan buka/minimize menu; PgUp panic off, PgDn restore. Di HP: tap logo. Semua toggle dan keybind tersimpan otomatis.")
do
    -- Profil setelan: 3 slot, nyimpen semua setelan (Reg) ke CUQY_profiles.json. Ukuran/rasio/tema menu ga ikut biar ganti profil ga ngubah tampilan.
    local PF_FILE = "CUQY_profiles.json"
    local SKIP = {UI_AccentOn = true, UI_Accent = true, UI_Ratio = true, UI_Size = true, UI_Theme = true, PF_Slot = true, LITE_On = true, AR_Tpl = true}
    local profiles, slot = {}, "Profil 1"
    local pp = findFile(PF_FILE)
    if pp and readfile then
        local okP, d = pcall(function() return HttpService:JSONDecode(readfile(pp)) end)
        if okP and type(d) == "table" then profiles = d end
    end
    local function persist()
        if writefile then pcall(writefile, BASE .. PF_FILE, HttpService:JSONEncode(profiles)) end
    end
    local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
    local cPf = tSet:Group("Profil setelan", 2)
    local lbl
    local function status()
        local pr = profiles[slot]
        lbl.Text = pr and (slot .. ": terisi (" .. count(pr) .. " setelan)") or (slot .. ": kosong")
    end
    cPf:Dropdown("PF_Slot", "Slot", {"Profil 1", "Profil 2", "Profil 3"}, "Profil 1", function(v) slot = v if lbl then status() end end)
    Reg["PF_Slot"] = nil
    cPf:Button("Simpan setelan ke slot", function()
        local data = {}
        for id, r in pairs(Reg) do
            if not SKIP[id] then
                local okG, v = pcall(r.get)
                if okG and v ~= nil then data[id] = v end
            end
        end
        profiles[slot] = data
        persist()
        status()
        notify("Profil", slot .. " disimpan")
    end)
    cPf:Button("Muat slot", function()
        local data = profiles[slot]
        if not data then notify("Profil", slot .. " masih kosong") return end
        for id, v in pairs(data) do
            local r = Reg[id]
            if r and not SKIP[id] then pcall(r.set, v) end
        end
        notify("Profil", slot .. " dimuat")
    end)
    cPf:Button("Kosongin slot", function()
        profiles[slot] = nil
        persist()
        status()
        notify("Profil", slot .. " dikosongin")
    end)
    lbl = cPf:Label("")
    status()
end
selectTab(tHome)
task.spawn(function()
    local d = workspace:GetDescendants()
    for idx, i in ipairs(d) do
        if not running then return end
        pcall(classify, i)
        if idx % 400 == 0 then task.wait() end
    end
end)
do
    local q, qh, qt = {}, 1, 0
    track(workspace.DescendantAdded:Connect(function(i)
        qt = qt + 1
        q[qt] = i
        if FX[i.ClassName] and S.al.particles then task.defer(pcall, fxKill, i) end
    end))
    track(RS.Heartbeat:Connect(function()
        if qh > qt then return end
        local t0 = os.clock()
        while qh <= qt and os.clock() - t0 < 0.002 do -- jatah 2 ms per frame
            local i = q[qh]
            q[qh] = nil
            qh = qh + 1
            if i.Parent then pcall(classify, i) end
        end
        if qh > qt then q, qh, qt = {}, 1, 0 end
    end))
end
track(Players.PlayerRemoving:Connect(destroyPlayerVis))
do
    -- vignette overlay: hidden by default, no menu entry (matches any GuiObject/ScreenGui named *vignet*)
    local vigSaved = {}
    local function killVig(i)
        local isScreen = i:IsA("ScreenGui")
        if vigSaved[i] or not (isScreen or i:IsA("GuiObject")) then return end
        if not i.Name:lower():find("vignet", 1, true) then return end
        local prop = isScreen and "Enabled" or "Visible"
        vigSaved[i] = {prop = prop, v = i[prop]}
        i[prop] = false
        track(i:GetPropertyChangedSignal(prop):Connect(function()
            if running and i[prop] then i[prop] = false end
        end))
    end
    for _, i in ipairs(pg:GetDescendants()) do pcall(killVig, i) end
    track(pg.DescendantAdded:Connect(function(i) task.defer(pcall, killVig, i) end))
    S.vigRestore = function()
        for i, st in pairs(vigSaved) do pcall(function() i[st.prop] = st.v end) end
    end
end
local fpsAcc, fpsN = 0, 0
task.spawn(function()
    local warned = false
    while running do
        local t0 = RS.prof.on and os.clock()
        local ok, err = pcall(update)
        if t0 then RS.prof.add("ESP update", t0) end
        if not ok and not warned then warned = true warn("[CUQY] esp error: " .. tostring(err)) end
        task.wait((S.espMs or 250) / 1000)
    end
end)
task.spawn(function()
    while running do
        if S.al.post then pcall(postSweep) end
        if S.al.particles then
            for i in pairs(fxOff) do if i.Parent and i.Enabled then pcall(function() i.Enabled = false end) end end
        end
        curFps = math.floor(fpsN / math.max(fpsAcc, 0.001) + 0.5)
        fpsAcc, fpsN = 0, 0
        if isOpen then pcall(refreshDash) end
        if isOpen and S.predUpdate then pcall(S.predUpdate) end
        if RS.prof.on and RS.prof.report then pcall(RS.prof.report) end
        task.wait(1)
    end
end)
local arLast, arBase, arRatio
track(RS.RenderStepped:Connect(function(dt)
    fpsAcc, fpsN = fpsAcc + dt, fpsN + 1
    local c = workspace.CurrentCamera
    if c and S.fov.on then
        if not S.fov.orig then S.fov.orig = c.FieldOfView end
        if c.FieldOfView ~= S.fov.val then c.FieldOfView = S.fov.val end
    end
    if c and S.ar.on then
        local cf = c.CFrame
        if cf ~= arLast then arBase = cf end
        if arBase and (cf ~= arLast or arRatio ~= S.ar.ratio) then
            arRatio = S.ar.ratio
            arLast = arBase * CFrame.new(0, 0, 0, 1, 0, 0, 0, S.ar.ratio, 0, 0, 0, 1)
            c.CFrame = arLast
        end
    end
    if S.fb.on then fbApply() end
    if (S.al.shadows or S.fb.on) and Lighting.GlobalShadows then Lighting.GlobalShadows = false end
end))
local panicSnapshot, panicBusy = nil, false
local function setAllToggles(value)
    local wasLoading = loading
    loading = true
    for _, control in pairs(S._toggleRegistry or {}) do
        pcall(control.set, value == true)
    end
    loading = wasLoading
end
local function panicOff()
    if panicBusy then return end
    panicBusy = true
    if not panicSnapshot then
        panicSnapshot = {}
        for id, control in pairs(S._toggleRegistry or {}) do
            local ok, value = pcall(control.get)
            if ok then panicSnapshot[id] = value == true end
        end
    end
    setAllToggles(false)
    saveConfig()
    notify("Panic", "Semua fitur dimatikan — PgDn untuk pulihkan")
    panicBusy = false
end
local function panicRestore()
    if panicBusy or not panicSnapshot then return end
    panicBusy = true
    local snapshot = panicSnapshot
    panicSnapshot = nil
    local wasLoading = loading
    loading = true
    for id, value in pairs(snapshot) do
        local control = S._toggleRegistry and S._toggleRegistry[id]
        if control then pcall(control.set, value == true) end
    end
    loading = wasLoading
    saveConfig()
    notify("Panic", "State fitur sebelum PgUp dipulihkan")
    panicBusy = false
end
track(UIS.InputBegan:Connect(function(i, gp)
    if i.UserInputType ~= Enum.UserInputType.Keyboard or not UIS.KeyboardEnabled then return end
    if UIS:GetFocusedTextBox() then return end
    if S.keybindCapture then
        local target = S.keybindCapture
        local key = i.KeyCode.Name
        if key == "Escape" then
            S.keybinds[target] = "None"
            S.keybindCapture = nil
            if S.refreshKeybindButtons then S.refreshKeybindButtons() end
            touch()
        elseif key == "RightControl" or key == "PageUp" or key == "PageDown" or key == "F6" then
            notify("Keybind", "Tombol ini dipakai hotkey sistem; pilih tombol lain")
        else
            S.keybinds[target] = key
            S.keybindCapture = nil
            if S.refreshKeybindButtons then S.refreshKeybindButtons() end
            touch()
        end
        return
    end
    if gp then return end
    if i.KeyCode == Enum.KeyCode.RightControl then
        setOpen(not isOpen)
        return
    elseif i.KeyCode == Enum.KeyCode.PageUp then
        panicOff()
        return
    elseif i.KeyCode == Enum.KeyCode.PageDown then
        panicRestore()
        return
    elseif i.KeyCode == Enum.KeyCode.F6 then
        local r = Reg["SC_Enabled"]
        if r then r.set(not S.sc.enabled) end
        notify("Skill check", S.sc.enabled and "ON" or "OFF")
        return
    end
    local keyName = i.KeyCode.Name
    local targets = {
        AutoParry = "PAR_On",
        SilentAim = "TOF_On",
        Moonwalk = "MW_On",
    }
    for bind, toggleId in pairs(targets) do
        if S.keybinds[bind] == keyName and keyName ~= "None" then
            local control = S._toggleRegistry and S._toggleRegistry[toggleId]
            if control then control.set(not control.get()) end
            return
        end
    end
end))
function cleanup()
    if not running then return end
    running = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    scUnbind()
    pcall(function() if S.tofRestore then S.tofRestore() end end)
    pcall(function() if S.butcherRestore then S.butcherRestore() end end)
    pcall(function() if S.svRestore then S.svRestore() end end)
    pcall(function() if S.fvRestore then S.fvRestore() end end)
    pcall(function() if S.keRestore then S.keRestore() end end)
    pcall(function() if S.igStop then S.igStop() end end)
    pcall(function() if S.parryFlush then S.parryFlush() end end)
    pcall(function() if S.xRestore then S.xRestore() end end)
    pcall(function() if S.spRestore then S.spRestore() end end)
    for plr in pairs(pvis) do destroyPlayerVis(plr) end
    for inst in pairs(ovis) do destroyObj(inst) end
    pcall(function() if S.ktClear then S.ktClear() end end)
    pcall(function() if S.scpClear then S.scpClear() end end)
    pcall(function() if S.vaultClear then S.vaultClear() end end)
    pcall(function() for obj in pairs(vdPalletHighlights) do vdRemovePallet(obj) end end)
    pcall(function() espFolder:Destroy() end)
    pcall(function() if S.ratFolder then S.ratFolder:Destroy() end end)
    pcall(function() if S.parryCircle then S.parryCircle:Destroy() end end)
    S.fb.on, S.al.shadows = false, false
    pcall(fbRestore) pcall(shadowsRestore) pcall(particlesRestore) pcall(postRestore)
    pcall(setQuality, false)
    pcall(AL2.restoreAll)
    if S.fov.orig then
        local o = S.fov.orig
        S.fov.orig = nil
        pcall(function() workspace.CurrentCamera.FieldOfView = o end)
    end
    pcall(S.vigRestore)
    pcall(function() gui:Destroy() end)
    pcall(function()
        if UIS.KeyboardEnabled then
            if S.originalMouseBehavior then UIS.MouseBehavior = S.originalMouseBehavior end
            if S.originalMouseIcon ~= nil then UIS.MouseIconEnabled = S.originalMouseIcon end
        end
    end)
    GENV.CUQYHub = nil
end
GENV.CUQYHub = {Unload = cleanup, Refresh = refreshDash}
end
loadConfig()
loading = false
pcall(refreshDash)
setOpen(true)
notify("CUQY PUQY", "Loaded REMAKE")
warn("[CUQY] REMAKE")
