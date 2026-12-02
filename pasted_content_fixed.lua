--[[
    By cuqy puky
    Mobile + Delta Compatible
    FIX: Circle drag vs tap separation
    NEW: Auto Save/Load Config + ESP per kategori + ESP Trap (auto with Player)
    PATCH: Silent Aim ToF tidak lagi auto-fire — hanya tembak saat user tap/klik fire
    FIX: UI library diganti Linoria (repo lama mati)
]]

if _G.HANGMA_LOADED then
    warn("[HANGMA] Already loaded. Unload first.")
    return
end
_G.HANGMA_LOADED = true

local UserInputService    = game:GetService("UserInputService")
local RunService          = game:GetService("RunService")
local Players             = game:GetService("Players")
local CoreGui             = game:GetService("CoreGui")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TweenService        = game:GetService("TweenService")
local HttpService         = game:GetService("HttpService")
local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local GuiService          = game:GetService("GuiService")
local Lighting            = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ========================
-- SAVE/LOAD CONFIG
-- ========================
local CONFIG_KEY = "HANGMA_V10_CONFIG"

local defaultConfig = {
    espPlayer               = false,
    arrowVeilEnabled        = false,
    espPallet               = false,
    espWindow               = false,
    espHook                 = false,
    espGenerator            = false,
    espGate                 = false,
    crosshairEnabled        = false,
    fovEnabled              = false,
    fullBrightEnabled       = false,
    skillcheckEnabled           = false,
    skillcheckNotPerfectEnabled = false,
    targetFOV               = 100,
    pistolSilentAim         = false,
    pistolPredict           = false,
    pistolBlockKnocked      = false,
    pistolBlockBullets      = false,
    pistolLockAim           = false,
    pistolWallcheck         = false,
    pistolLaser             = true,
    pistolFlashSilent       = false,
    pistolFlashHeadOffset   = 1.5,
}

local function saveConfig(cfg)
    pcall(function()
        writefile(CONFIG_KEY .. ".json", HttpService:JSONEncode(cfg))
    end)
end

local function loadConfig()
    local ok, result = pcall(function()
        if isfile(CONFIG_KEY .. ".json") then
            return HttpService:JSONDecode(readfile(CONFIG_KEY .. ".json"))
        end
    end)
    if ok and type(result) == "table" then
        for k, v in pairs(defaultConfig) do
            if result[k] == nil then result[k] = v end
        end
        return result
    end
    return defaultConfig
end

local cfg = loadConfig()

-- ========================
-- STATE
-- ========================
local espPlayer               = cfg.espPlayer
local arrowVeilEnabled        = cfg.arrowVeilEnabled == true
local espPallet               = cfg.espPallet
local espWindow               = cfg.espWindow
local espHook                 = cfg.espHook
local espGenerator            = cfg.espGenerator
local espGate                 = cfg.espGate
local crosshairEnabled        = cfg.crosshairEnabled
local fovEnabled              = cfg.fovEnabled
local skillcheckEnabled           = cfg.skillcheckEnabled
local skillcheckNotPerfectEnabled = cfg.skillcheckNotPerfectEnabled
local fullBrightEnabled           = cfg.fullBrightEnabled == true

local pistolSilentAim       = cfg.pistolSilentAim == true
local pistolPredict         = cfg.pistolPredict == true
local pistolBlockKnocked    = cfg.pistolBlockKnocked == true
local pistolBlockBullets    = cfg.pistolBlockBullets == true
local pistolLockAim         = cfg.pistolLockAim == true
local pistolWallcheck       = cfg.pistolWallcheck == true
local pistolLaserEnabled    = cfg.pistolLaser ~= false
local pistolFlashSilent     = cfg.pistolFlashSilent == true
local pistolFlashHeadOffset = tonumber(cfg.pistolFlashHeadOffset) or 1.5
local pistolAimHeld, pistolFlashHeld = false, false
local pistolLaserPart, pistolBlockHookState = nil, nil
local pistolBlockHookFailed = false
local clearPistolLaser = nil
local pistolSilentOption, pistolPredictOption, pistolKnockedOption = nil, nil, nil
local pistolBlockBulletOption, pistolLockOption, pistolWallcheckOption = nil, nil, nil
local pistolLaserOption, pistolFlashOption, pistolOffsetOption = nil, nil, nil

local fullBrightValues = {
    Brightness = 3, ClockTime = 14, FogEnd = 100000, GlobalShadows = false,
    Ambient = Color3.fromRGB(185,185,185), OutdoorAmbient = Color3.fromRGB(185,185,185),
    ExposureCompensation = 0.25, EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1,
}
local originalLighting = {}
for property in pairs(fullBrightValues) do
    local ok, value = pcall(function() return Lighting[property] end)
    if ok then originalLighting[property] = value end
end

local function applyFullBright(enabled)
    for property, brightValue in pairs(fullBrightValues) do
        local value = enabled and brightValue or originalLighting[property]
        if enabled and property == "GlobalShadows" then value = false end
        if value ~= nil then pcall(function() Lighting[property] = value end) end
    end
end

if fullBrightEnabled then applyFullBright(true) end

local isMouseDown      = false
local isRightMouseDown = false
local targetFOV        = cfg.targetFOV or 100
local defaultFOV       = Camera.FieldOfView
local aimZoomActive    = false

local function saveAll()
    saveConfig({
        espPlayer=espPlayer, arrowVeilEnabled=arrowVeilEnabled,
        espPallet=espPallet, espWindow=espWindow, espHook=espHook,
        espGenerator=espGenerator, espGate=espGate,
        crosshairEnabled=crosshairEnabled, fovEnabled=fovEnabled,
        fullBrightEnabled=fullBrightEnabled,
        skillcheckEnabled=skillcheckEnabled,
        skillcheckNotPerfectEnabled=skillcheckNotPerfectEnabled,
        targetFOV=targetFOV,
        pistolSilentAim=pistolSilentAim, pistolPredict=pistolPredict,
        pistolBlockKnocked=pistolBlockKnocked, pistolBlockBullets=pistolBlockBullets,
        pistolLockAim=pistolLockAim, pistolWallcheck=pistolWallcheck,
        pistolLaser=pistolLaserEnabled, pistolFlashSilent=pistolFlashSilent,
        pistolFlashHeadOffset=pistolFlashHeadOffset,
    })
end

local TouchID             = 8822
local ActionPath          = "Survivor-mob.Controls.action.check"
local HeartbeatConnection = nil
local PlayerGui           = LocalPlayer:WaitForChild("PlayerGui")

local ScriptRunning     = true
local _RenderConnection = nil
local _MainHBConnection = nil
local _AllConnections   = {}

-- ========================
-- LINORIA UI LOADER
-- Linoria adalah UI lib paling stabil untuk executor Roblox,
-- API-nya (Window/Tab/Groupbox/Toggle/Slider/Input/Button) identik
-- dengan yang dipakai script ini.
-- ========================
local LINORIA_REPO = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"

local function fetchLinoria(path)
    local ok, result = pcall(function()
        return loadstring(game:HttpGet(LINORIA_REPO .. path))()
    end)
    if not ok then
        error("[HANGMA] Gagal load Linoria (" .. path .. "): " .. tostring(result), 0)
    end
    return result
end

local Library   = fetchLinoria("Library.lua")
local ThemeManager = fetchLinoria("addons/ThemeManager.lua")
local SaveManager  = fetchLinoria("addons/SaveManager.lua")

-- ========================
-- ARROW ANIMATION IDS
-- ========================
local ARROW_ANIMATION_IDS = {
    ["77307334522729"]=true, ["87436543050891"]=true,
    ["79809716042968"]=true, ["122765810542358"]=true,
    ["101443662521580"]=true,["84404617997921"]=true,
    ["88848807662765"]=true, ["123809268724645"]=true,
}

local ARROW_LINE_LINGER = 2.5
local ARROW_LINE_LENGTH = 60
local ANIMATION_ARROW_FOLDER_NAME = "VD_AnimationArrowESP_Local"
local animationArrowFolder = workspace:FindFirstChild(ANIMATION_ARROW_FOLDER_NAME)
if animationArrowFolder then pcall(function() animationArrowFolder:Destroy() end) end
animationArrowFolder = Instance.new("Folder")
animationArrowFolder.Name = ANIMATION_ARROW_FOLDER_NAME
animationArrowFolder.Parent = workspace

local animationArrowLines  = {}
local animationArrowStates = {}

local function clearAnimationArrowLine(player)
    local line = animationArrowLines[player]
    if not line then return end
    animationArrowLines[player] = nil
    pcall(function() line.beam:Destroy() end)
    pcall(function() line.origin:Destroy() end)
    pcall(function() line.endpointPart:Destroy() end)
end

local function clearAllAnimationArrowLines()
    for player in pairs(animationArrowLines) do clearAnimationArrowLine(player) end
    animationArrowStates = {}
end

local function destroyAnimationArrowFolder()
    clearAllAnimationArrowLines()
    if animationArrowFolder then
        pcall(function() animationArrowFolder:Destroy() end)
        animationArrowFolder = nil
    end
end

local function getArrowSourcePosition(character, root)
    local spearModel = character and character:FindFirstChild("Spear", true)
    local handle = spearModel and spearModel:FindFirstChild("SpearHandle", true)
    if handle and handle:IsA("BasePart") then return handle.Position end
    if character then
        for _, object in ipairs(character:GetDescendants()) do
            if object:IsA("BasePart") and string.lower(object.Name) == "spearhandle" then
                return object.Position
            end
        end
    end
    return root.Position + Vector3.new(0, 1.2, 0)
end

local function setAnimationArrowLine(player, root, direction, color)
    local line = animationArrowLines[player]
    if line and (not line.source.Parent or line.source ~= root) then
        clearAnimationArrowLine(player)
        line = nil
    end
    if not line then
        local origin = Instance.new("Attachment")
        origin.Name = "VD_AnimationArrowOrigin"
        origin.Position = root.CFrame:PointToObjectSpace(getArrowSourcePosition(root.Parent, root))
        origin.Parent = root

        local endpointPart = Instance.new("Part")
        endpointPart.Name = "VD_AnimationArrowEndpoint"
        endpointPart.Anchored = true; endpointPart.CanCollide = false
        endpointPart.CanTouch = false; endpointPart.CanQuery = false
        endpointPart.Transparency = 1; endpointPart.Size = Vector3.new(0.1,0.1,0.1)
        endpointPart.CFrame = CFrame.new(root.Position)
        endpointPart.Parent = animationArrowFolder

        local endpoint = Instance.new("Attachment")
        endpoint.Name = "VD_AnimationArrowEnd"
        endpoint.Parent = endpointPart

        local beam = Instance.new("Beam")
        beam.Name = "VD_AnimationArrowLine"
        beam.Attachment0 = origin; beam.Attachment1 = endpoint
        beam.FaceCamera = true; beam.Width0 = 0.12; beam.Width1 = 0.08
        beam.LightEmission = 0.7; beam.LightInfluence = 0
        beam.Color = ColorSequence.new(color or Color3.fromRGB(255,255,255))
        beam.Transparency = NumberSequence.new(0.08)
        beam.Enabled = false; beam.Parent = animationArrowFolder
        line = { source=root, origin=origin, endpointPart=endpointPart, beam=beam }
        animationArrowLines[player] = line
    end
    local startPosition = getArrowSourcePosition(root.Parent, root)
    line.origin.Position = root.CFrame:PointToObjectSpace(startPosition)
    line.endpointPart.CFrame = CFrame.new(startPosition + direction * ARROW_LINE_LENGTH)
    line.beam.Color = ColorSequence.new(color or Color3.fromRGB(255,255,255))
    line.beam.Enabled = true
end

local function isArrowAnimationPlaying(character)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    if not animator then return false end
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        if track.IsPlaying and track.WeightCurrent > 0.05 then
            local animation = track.Animation
            local animationId = animation and string.match(tostring(animation.AnimationId), "%d+")
            if animationId and ARROW_ANIMATION_IDS[animationId] then return true end
        end
    end
    return false
end

local RIG_BODY_PART_NAMES = {
    ["humanoidrootpart"]=true,["head"]=true,["torso"]=true,
    ["uppertorso"]=true,["lowertorso"]=true,
    ["left arm"]=true,["right arm"]=true,["left leg"]=true,["right leg"]=true,
    ["leftupperarm"]=true,["rightupperarm"]=true,
    ["leftlowerarm"]=true,["rightlowerarm"]=true,
    ["lefthand"]=true,["righthand"]=true,
    ["leftupperleg"]=true,["rightupperleg"]=true,
    ["leftlowerleg"]=true,["rightlowerleg"]=true,
    ["leftfoot"]=true,["rightfoot"]=true,
}

local function getSpearDirection(character, root)
    local head = character:FindFirstChild("Head")
    if head and head:IsA("BasePart") then
        local direction = head.CFrame.LookVector
        if direction.Magnitude > 0.01 then return direction.Unit end
    end
    local upperTorso = character:FindFirstChild("UpperTorso")
    if upperTorso and upperTorso:IsA("BasePart") then
        return upperTorso.CFrame.LookVector.Unit
    end
    return root.CFrame.LookVector.Unit
end

local function _trackConn(c)
    if c then table.insert(_AllConnections, c) end
    return c
end

local IndicatorGui = nil
local ScreenGui    = nil
local ActiveGenerators    = {}
local LastUpdateTick      = 0
local LastESPRefresh      = 0
local LastFullBrightApply = 0
local trapHighlights = {}
local scpHighlights  = {}

local function _doUnload()
    ScriptRunning = false
    pistolAimHeld, pistolFlashHeld = false, false
    local blockState = pistolBlockHookState or _G.HANGMA_TOF_BLOCK_HOOK
    if type(blockState) == "table" then
        blockState.enabled = false; blockState.active = false
    end
    if clearPistolLaser then pcall(clearPistolLaser) end
    _G.HANGMA_TOF_CLEAR_LASER = nil
    applyFullBright(false)
    pcall(function() if Camera and not aimZoomActive then Camera.FieldOfView = defaultFOV end end)
    if HeartbeatConnection then HeartbeatConnection:Disconnect(); HeartbeatConnection = nil end
    destroyAnimationArrowFolder()
    if _RenderConnection then _RenderConnection:Disconnect(); _RenderConnection = nil end
    if _MainHBConnection then _MainHBConnection:Disconnect(); _MainHBConnection = nil end
    for _, c in ipairs(_AllConnections) do
        pcall(function() if c.Connected then c:Disconnect() end end)
    end
    _AllConnections = {}
    for obj, h in pairs(trapHighlights) do pcall(function() h:Destroy() end); trapHighlights[obj]=nil end
    for obj, h in pairs(scpHighlights)  do pcall(function() h:Destroy() end); scpHighlights[obj]=nil end
    if IndicatorGui and IndicatorGui.Parent then IndicatorGui:Destroy() end
    pcall(function() Library:Unload() end)
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
    _G.HANGMA_LOADED = nil
    print("[HANGMA] Unloaded.")
end

-- ========================
-- UTILS
-- ========================
local function isKillerTeam(player)
    local t = player.Team and player.Team.Name:lower() or ""
    return t:find("killer") ~= nil
end

local function getAnimationArrowLineColor(shooter, root, direction)
    local origin = getArrowSourcePosition(shooter.Character, root)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { shooter.Character, animationArrowFolder }
    params.IgnoreWater = true
    local result = workspace:Raycast(origin, direction * ARROW_LINE_LENGTH, params)
    if result then
        for _, targetPlayer in ipairs(Players:GetPlayers()) do
            local targetCharacter = targetPlayer.Character
            if targetPlayer ~= shooter and targetCharacter
                and result.Instance:IsDescendantOf(targetCharacter) then
                return Color3.fromRGB(255, 60, 80)
            end
        end
    end
    return Color3.fromRGB(255, 255, 255)
end

local function updateAnimationArrowESP()
    if not ScriptRunning or not arrowVeilEnabled then
        clearAllAnimationArrowLines(); return
    end
    local now = tick()
    local seen = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and isKillerTeam(player) then
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if root and root:IsA("BasePart") then
                seen[player] = true
                local state = animationArrowStates[player] or {}
                if isArrowAnimationPlaying(character) then
                    local direction = getSpearDirection(character, root)
                    if direction and direction.Magnitude > 0.01 then state.direction = direction.Unit end
                    state.lastActive = now
                    animationArrowStates[player] = state
                end
                if state.lastActive and now - state.lastActive <= ARROW_LINE_LINGER and state.direction then
                    local lineColor = getAnimationArrowLineColor(player, root, state.direction)
                    setAnimationArrowLine(player, root, state.direction, lineColor)
                else
                    clearAnimationArrowLine(player)
                    animationArrowStates[player] = nil
                end
            end
        end
    end
    for player in pairs(animationArrowLines) do
        if not seen[player] then clearAnimationArrowLine(player) end
    end
    for player in pairs(animationArrowStates) do
        if not seen[player] then animationArrowStates[player] = nil end
    end
end

local function GetGameValue(obj, name)
    if not obj then return nil end
    local attr = obj:GetAttribute(name)
    if attr ~= nil then return attr end
    local child = obj:FindFirstChild(name)
    if child then
        local ok, val = pcall(function() return child.Value end)
        if ok then return val end
    end
    return nil
end

local ESPColors = {
    Killer    = Color3.fromRGB(255, 93,  108),
    Survivor  = Color3.fromRGB(64,  224, 255),
    Hooked    = Color3.fromRGB(255, 182, 193),
    Knocked   = Color3.fromRGB(200, 100, 0),
    Injured   = Color3.fromRGB(200, 200, 0),
    Generator = Color3.fromRGB(150, 0,   200),
    Gate      = Color3.fromRGB(255, 255, 255),
    Pallet    = Color3.fromRGB(74,  255, 181),
    Window    = Color3.fromRGB(74,  255, 181),
    Hook      = Color3.fromRGB(132, 255, 169),
    Trap      = Color3.fromRGB(255, 160, 40),
}

local MaskNames = {
    ["Richard"]="Rooster",["Tony"]="Tiger",["Brandon"]="Panther",
    ["Cobra"]="Cobra",["Richter"]="Rat",["Rabbit"]="Rabbit",["Alex"]="Chainsaw",
}
local MaskColors = {
    ["Richard"]=Color3.fromRGB(255,0,0),["Tony"]=Color3.fromRGB(255,255,0),
    ["Brandon"]=Color3.fromRGB(160,32,240),["Cobra"]=Color3.fromRGB(0,255,0),
    ["Richter"]=Color3.fromRGB(0,0,0),["Rabbit"]=Color3.fromRGB(255,105,180),
    ["Alex"]=Color3.fromRGB(255,255,255),
}

-- ========================
-- TRAP
-- ========================
local TRAP_NAMES = {
    "Bear_Trap","BearTrap","Beartrap","Trap","trap","Leghold","LegholdTrap",
    "MacMillanTrap","BloodwebTrap","FloorTrap","Punji","PunjiStake","CrowTrap","SpringboardTrap",
}
local function isTrapObject(obj)
    if not (obj:IsA("Model") or obj:IsA("BasePart")) then return false end
    for _, name in ipairs(TRAP_NAMES) do if obj.Name == name then return true end end
    if obj.Name:lower():find("trap") then return true end
    return false
end
local function applyTrapHighlight(obj)
    if not obj or not obj.Parent then return end
    if trapHighlights[obj] and trapHighlights[obj].Parent then return end
    local h = Instance.new("Highlight")
    h.Name="HANGMA_TrapESP"; h.Adornee=obj
    h.FillColor=ESPColors.Trap; h.OutlineColor=ESPColors.Trap
    h.FillTransparency=0.4; h.OutlineTransparency=0
    h.Enabled=espPlayer; h.Parent=obj
    trapHighlights[obj]=h
end
local function removeTrapHighlight(obj)
    local h = trapHighlights[obj]
    if h then pcall(function() h:Destroy() end) end
    trapHighlights[obj]=nil
end
local function scanTraps()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isTrapObject(obj) then applyTrapHighlight(obj) end
    end
end
local function setAllTrapEnabled(state)
    for _, h in pairs(trapHighlights) do
        if h and h.Parent then h.Enabled = state end
    end
end

-- ========================
-- SCP
-- ========================
local function isSCPObject(obj)
    if not (obj:IsA("Model") or obj:IsA("BasePart")) then return false end
    local name = string.lower(obj.Name)
    return name:match("^scp%d*$") ~= nil or obj:GetAttribute("Cured") == 3
end
local function applySCPHighlight(obj)
    if not obj or not obj.Parent then return end
    local h = scpHighlights[obj]
    if not h or not h.Parent then
        h = Instance.new("Highlight")
        h.Name="HANGMA_SCPESP"; h.Adornee=obj
        h.FillColor=Color3.fromRGB(150,0,255); h.OutlineColor=h.FillColor
        h.FillTransparency=0.45; h.OutlineTransparency=0
        h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent=obj; scpHighlights[obj]=h
    end
    h.Enabled=espPlayer
end
local function scanSCPs()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isSCPObject(obj) then applySCPHighlight(obj) end
    end
end
local function setSCPEnabled(state)
    for obj, h in pairs(scpHighlights) do
        if h and h.Parent then h.Enabled=state else scpHighlights[obj]=nil end
    end
end

workspace.DescendantAdded:Connect(function(obj)
    if espPlayer and isTrapObject(obj) then task.wait(0.1); applyTrapHighlight(obj) end
    if espPlayer and isSCPObject(obj) then
        task.defer(function()
            if ScriptRunning and espPlayer and obj.Parent then applySCPHighlight(obj) end
        end)
    end
end)
workspace.DescendantRemoving:Connect(function(obj)
    if trapHighlights[obj] then removeTrapHighlight(obj) end
    if scpHighlights[obj] then scpHighlights[obj]=nil end
end)

-- ========================
-- LINORIA WINDOW
-- ========================
local Window = Library:CreateWindow({
    Title = "CUKY PUQY",
    Center = true,
    AutoShow = true,
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

-- hide/show dengan RightControl (Linoria pakai Library:SetVisible / toggle)
_trackConn(UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.RightControl then
        Library:ToggleUI()
    end
end))

local Tabs = {
    Survivor = Window:AddTab("Survivor"),
    ESP      = Window:AddTab("ESP"),
    Aim      = Window:AddTab("Aim"),
    Lainnya  = Window:AddTab("Lainnya"),
}

-- ========================
-- TAB: SURVIVOR — SKILLCHECK
-- ========================
local SkillGroup = Tabs.Survivor:AddLeftGroupbox("Skillcheck")

SkillGroup:AddToggle("skillcheckEnabled", {
    Text = "Skillcheck Sempurna",
    Default = skillcheckEnabled,
    Callback = function(v) skillcheckEnabled = v; saveAll() end,
})
SkillGroup:AddToggle("skillcheckNotPerfectEnabled", {
    Text = "Auto Gen (Not Perfect)",
    Default = skillcheckNotPerfectEnabled,
    Callback = function(v) skillcheckNotPerfectEnabled = v; saveAll() end,
})

local updateSkillcheckUI = function(v)
    if Toggles.skillcheckEnabled then Toggles.skillcheckEnabled:SetValue(v) end
end
local updateSkillcheckNotPerfectUI = function(v)
    if Toggles.skillcheckNotPerfectEnabled then Toggles.skillcheckNotPerfectEnabled:SetValue(v) end
end

-- ========================
-- TAB: ESP — PLAYER
-- ========================
local PlayerGroup  = Tabs.ESP:AddLeftGroupbox("ESP Player")
local ObjectGroup  = Tabs.ESP:AddLeftGroupbox("ESP Objek")
local ViewGroup    = Tabs.ESP:AddRightGroupbox("Tampilan")
local LightGroup   = Tabs.ESP:AddRightGroupbox("Pencahayaan")

PlayerGroup:AddToggle("espPlayer", {
    Text = "Player + Trap + SCP Highlight",
    Default = espPlayer,
    Callback = function(v)
        espPlayer = v; saveAll()
        if v then
            scanTraps(); scanSCPs(); setSCPEnabled(true); setAllTrapEnabled(true)
        else
            setAllTrapEnabled(false); setSCPEnabled(false)
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local h = p.Character:FindFirstChild("H")
                    if h then h.Enabled = false end
                end
            end
            if IndicatorGui then
                for _, c in ipairs(IndicatorGui:GetChildren()) do c:Destroy() end
            end
        end
    end,
})
PlayerGroup:AddToggle("arrowVeilEnabled", {
    Text = "Arah Veil/Hidden",
    Default = arrowVeilEnabled,
    Callback = function(v) arrowVeilEnabled = v; saveAll() end,
})

ObjectGroup:AddToggle("espPallet",    { Text="Pallet",    Default=espPallet,    Callback=function(v) espPallet=v;    saveAll() end })
ObjectGroup:AddToggle("espWindow",    { Text="Window",    Default=espWindow,    Callback=function(v) espWindow=v;    saveAll() end })
ObjectGroup:AddToggle("espHook",      { Text="Hook",      Default=espHook,      Callback=function(v) espHook=v;      saveAll() end })
ObjectGroup:AddToggle("espGenerator", { Text="Generator", Default=espGenerator, Callback=function(v) espGenerator=v; saveAll() end })
ObjectGroup:AddToggle("espGate",      { Text="Gate",      Default=espGate,      Callback=function(v) espGate=v;      saveAll() end })

ViewGroup:AddToggle("fovEnabled", {
    Text = "Pengubah FOV",
    Default = fovEnabled,
    Callback = function(v)
        fovEnabled = v
        if not v and not aimZoomActive then pcall(function() Camera.FieldOfView = defaultFOV end) end
        saveAll()
    end,
})
ViewGroup:AddSlider("targetFOV", {
    Text = "Target FOV",
    Default = targetFOV,
    Min = 50, Max = 120, Rounding = 0,
    Callback = function(v) targetFOV = v; saveAll() end,
})
ViewGroup:AddToggle("crosshairEnabled", {
    Text = "Custom Crosshair",
    Default = crosshairEnabled,
    Callback = function(v) crosshairEnabled = v; saveAll() end,
})

LightGroup:AddToggle("fullBrightEnabled", {
    Text = "Full Bright",
    Default = fullBrightEnabled,
    Callback = function(v) fullBrightEnabled = v; applyFullBright(v); saveAll() end,
})

-- ========================
-- TAB: AIM — SILENT AIM PISTOL
-- ========================
local AimGroup = Tabs.Aim:AddLeftGroupbox("Silent Aim (Twist of Fate)")

AimGroup:AddToggle("pistolSilentAim", {
    Text = "Silent Aim ToF",
    Default = pistolSilentAim,
    Callback = function(v)
        pistolSilentAim = v == true
        if not pistolSilentAim then setPistolLaserVisible and setPistolLaserVisible(false) end
        saveAll()
    end,
})
AimGroup:AddToggle("pistolPredict",      { Text="Predict Aim ToF",         Default=pistolPredict,      Callback=function(v) pistolPredict=v==true;      saveAll() end })
AimGroup:AddToggle("pistolBlockKnocked", { Text="Block Aim Knocked",        Default=pistolBlockKnocked, Callback=function(v) pistolBlockKnocked=v==true;  saveAll() end })
AimGroup:AddToggle("pistolBlockBullets", {
    Text = "Block Peluru (ToF)",
    Default = pistolBlockBullets,
    Callback = function(v)
        pistolBlockBullets = v == true
        if pistolBlockBullets then
            local ok = ensurePistolBulletBlockHook and ensurePistolBulletBlockHook()
            if not ok then warn("[HANGMA AIM] Block Peluru tidak aktif.") end
        elseif pistolBlockHookState then
            pistolBlockHookState.enabled = false
        end
        saveAll()
    end,
})
AimGroup:AddToggle("pistolLockAim",    { Text="Lock Aim (ToF)",         Default=pistolLockAim,    Callback=function(v) pistolLockAim=v==true;    saveAll() end })
AimGroup:AddToggle("pistolWallcheck",  { Text="Wallcheck",              Default=pistolWallcheck,  Callback=function(v) pistolWallcheck=v==true;  saveAll() end })
AimGroup:AddToggle("pistolLaserEnabled", {
    Text = "Laser Effect",
    Default = pistolLaserEnabled,
    Callback = function(v)
        pistolLaserEnabled = v == true
        if not pistolLaserEnabled then setPistolLaserVisible and setPistolLaserVisible(false) end
        saveAll()
    end,
})
AimGroup:AddToggle("pistolFlashSilent", {
    Text = "Silent Aim Flashlight",
    Default = pistolFlashSilent,
    Callback = function(v)
        pistolFlashSilent = v == true
        if not pistolFlashSilent then pistolFlashHeld = false end
        saveAll()
    end,
})
AimGroup:AddSlider("pistolFlashHeadOffset", {
    Text = "Flash Head Offset",
    Default = pistolFlashHeadOffset,
    Min = 0, Max = 15, Rounding = 1,
    Callback = function(v) pistolFlashHeadOffset = tonumber(v) or 1.5; saveAll() end,
})

-- ========================
-- TAB: LAINNYA
-- ========================
local ControlGroup = Tabs.Lainnya:AddLeftGroupbox("Kontrol")
local ActionsGroup = Tabs.Lainnya:AddRightGroupbox("Actions")

ControlGroup:AddLabel(isMobile
    and "Gunakan tombol melayang untuk buka/tutup menu."
    or  "RightControl untuk show/hide menu."
)

local cfgStatusLbl = ControlGroup:AddLabel("Config tersimpan otomatis")

ActionsGroup:AddButton("Reset Config", function()
    espPlayer=false; arrowVeilEnabled=false; espPallet=false; espWindow=false
    clearAllAnimationArrowLines()
    espHook=false; espGenerator=false; espGate=false
    if not aimZoomActive then pcall(function() Camera.FieldOfView = defaultFOV end) end
    crosshairEnabled=false; fovEnabled=false; fullBrightEnabled=false
    skillcheckEnabled=false; skillcheckNotPerfectEnabled=false; targetFOV=100
    pistolSilentAim=false; pistolPredict=false; pistolBlockKnocked=false
    pistolBlockBullets=false; pistolLockAim=false; pistolWallcheck=false
    pistolLaserEnabled=true; pistolFlashSilent=false; pistolFlashHeadOffset=1.5
    pistolAimHeld=false; pistolFlashHeld=false
    local blockState = pistolBlockHookState or _G.HANGMA_TOF_BLOCK_HOOK
    if type(blockState)=="table" then blockState.enabled=false end
    if clearPistolLaser then pcall(clearPistolLaser) end
    applyFullBright(false); saveAll()
    for obj in pairs(trapHighlights) do removeTrapHighlight(obj) end
    setSCPEnabled(false)
    for obj, h in pairs(scpHighlights) do pcall(function() h:Destroy() end); scpHighlights[obj]=nil end
    -- sync toggles
    if Toggles.espPlayer then Toggles.espPlayer:SetValue(false) end
    if Toggles.arrowVeilEnabled then Toggles.arrowVeilEnabled:SetValue(false) end
    if Toggles.espPallet then Toggles.espPallet:SetValue(false) end
    if Toggles.espWindow then Toggles.espWindow:SetValue(false) end
    if Toggles.espHook then Toggles.espHook:SetValue(false) end
    if Toggles.espGenerator then Toggles.espGenerator:SetValue(false) end
    if Toggles.espGate then Toggles.espGate:SetValue(false) end
    if Toggles.fovEnabled then Toggles.fovEnabled:SetValue(false) end
    if Toggles.crosshairEnabled then Toggles.crosshairEnabled:SetValue(false) end
    if Toggles.fullBrightEnabled then Toggles.fullBrightEnabled:SetValue(false) end
    if Toggles.skillcheckEnabled then Toggles.skillcheckEnabled:SetValue(false) end
    if Toggles.skillcheckNotPerfectEnabled then Toggles.skillcheckNotPerfectEnabled:SetValue(false) end
    if Toggles.pistolSilentAim then Toggles.pistolSilentAim:SetValue(false) end
    if Toggles.pistolPredict then Toggles.pistolPredict:SetValue(false) end
    if Toggles.pistolBlockKnocked then Toggles.pistolBlockKnocked:SetValue(false) end
    if Toggles.pistolBlockBullets then Toggles.pistolBlockBullets:SetValue(false) end
    if Toggles.pistolLockAim then Toggles.pistolLockAim:SetValue(false) end
    if Toggles.pistolWallcheck then Toggles.pistolWallcheck:SetValue(false) end
    if Toggles.pistolLaserEnabled then Toggles.pistolLaserEnabled:SetValue(true) end
    if Toggles.pistolFlashSilent then Toggles.pistolFlashSilent:SetValue(false) end
    if Options.pistolFlashHeadOffset then Options.pistolFlashHeadOffset:SetValue(1.5) end
    if Options.targetFOV then Options.targetFOV:SetValue(100) end
    cfgStatusLbl:SetText("Config direset")
    task.delay(2, function() cfgStatusLbl:SetText("Config tersimpan otomatis") end)
end)

ActionsGroup:AddButton("Unload Script", function() _doUnload() end)

-- ========================
-- CROSSHAIR GUI
-- ========================
if CoreGui:FindFirstChild("CUKY_PUQY_GUI") then
    CoreGui:FindFirstChild("CUKY_PUQY_GUI"):Destroy()
end
ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CUKY_PUQY_GUI"; ScreenGui.Parent = CoreGui
ScreenGui.ResetOnSpawn = false; ScreenGui.DisplayOrder = 999
ScreenGui.IgnoreGuiInset = true

local CrosshairGUI = Instance.new("Frame")
CrosshairGUI.Name = "CustomCrosshair"; CrosshairGUI.Parent = ScreenGui
CrosshairGUI.BackgroundColor3 = Color3.fromRGB(205,112,120); CrosshairGUI.BorderSizePixel = 0
CrosshairGUI.Size = UDim2.new(0,6,0,6); CrosshairGUI.Position = UDim2.new(0.5,-3,0.5,-3)
CrosshairGUI.Visible = false
local crosshairCorner = Instance.new("UICorner")
crosshairCorner.CornerRadius = UDim.new(0,3); crosshairCorner.Parent = CrosshairGUI

-- ========================
-- MOBILE TOUCH
-- ========================
if isMobile then
    UserInputService.TouchStarted:Connect(function(touch)
        local vp = workspace.CurrentCamera.ViewportSize
        if touch.Position.X > vp.X * 0.5 and touch.Position.Y > vp.Y * 0.6 then
            isMouseDown = true
        end
    end)
    UserInputService.TouchEnded:Connect(function() isMouseDown = false end)
end

-- ========================
-- ESP UTILS
-- ========================
local FONT_HEAD = Enum.Font.GothamMedium

local function SetupIndicatorGui()
    if PlayerGui:FindFirstChild("ChasedInds") then
        PlayerGui:FindFirstChild("ChasedInds"):Destroy()
    end
    IndicatorGui = Instance.new("ScreenGui")
    IndicatorGui.Name = "ChasedInds"; IndicatorGui.IgnoreGuiInset = true
    IndicatorGui.DisplayOrder = 998; IndicatorGui.Parent = PlayerGui
end

local function ApplyObjH(object, color, enabled)
    if not enabled then
        local h = object:FindFirstChild("H"); if h then h.Enabled = false end; return
    end
    local h = object:FindFirstChild("H") or Instance.new("Highlight")
    h.Name="H"; h.Adornee=object; h.FillColor=color; h.OutlineColor=color
    h.FillTransparency=0.8; h.OutlineTransparency=0.3
    h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
    h.Enabled=true; h.Parent=object
end

local function CreateBillboardTag(text, color, size, textSize)
    local bb = Instance.new("BillboardGui")
    bb.Name="BitchHook"; bb.AlwaysOnTop=true
    bb.Size=size or UDim2.new(0,120,0,30)
    local lbl = Instance.new("TextLabel")
    lbl.Name="BitchHook"; lbl.Size=UDim2.new(1,0,1,0)
    lbl.BackgroundTransparency=1; lbl.Text=text; lbl.TextColor3=color
    lbl.TextStrokeTransparency=0; lbl.TextStrokeColor3=Color3.new(0,0,0)
    lbl.Font=FONT_HEAD; lbl.TextSize=textSize or 10
    lbl.TextWrapped=true; lbl.RichText=true; lbl.Parent=bb
    return bb
end

local function updateGeneratorProgress(generator)
    if not generator or not generator.Parent then return true end
    local percent = GetGameValue(generator,"RepairProgress") or GetGameValue(generator,"Progress") or 0
    local billboard = generator:FindFirstChild("GenBitchHook")
    if percent >= 100 then
        if billboard then billboard:Destroy() end
        local h = generator:FindFirstChild("H"); if h then h:Destroy() end
        return true
    end
    if not espGenerator then
        if billboard then billboard.Enabled=false end
        local h = generator:FindFirstChild("H"); if h then h.Enabled=false end
        return false
    end
    local cp = math.clamp(percent, 0, 100)
    local finalColor = cp < 50
        and ESPColors.Generator:Lerp(Color3.fromRGB(180,180,0), cp/50)
        or  Color3.fromRGB(180,180,0):Lerp(Color3.fromRGB(0,150,0), (cp-50)/50)
    local percentStr = string.format("[%.2f%%]", percent)
    if not billboard then
        billboard = CreateBillboardTag(percentStr, finalColor)
        billboard.Name="GenBitchHook"; billboard.StudsOffset=Vector3.new(0,2,0)
        billboard.Adornee=generator:FindFirstChild("defaultMaterial",true) or generator
        billboard.Parent=generator
    else
        billboard.Enabled=true
        local lbl = billboard:FindFirstChild("BitchHook") or billboard:FindFirstChildOfClass("TextLabel")
        if lbl then lbl.Text=percentStr; lbl.TextColor3=finalColor end
    end
    ApplyObjH(generator, ESPColors.Generator, true)
    return false
end

local function RefreshObjectESP()
    ActiveGenerators = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "Window" then ApplyObjH(obj, ESPColors.Window, espWindow) end
        if isTrapObject(obj) then applyTrapHighlight(obj) end
    end
    scanSCPs(); setSCPEnabled(espPlayer)
    local Map = workspace:FindFirstChild("Map")
    if not Map then return end
    for _, obj in ipairs(Map:GetDescendants()) do
        if obj.Name == "Generator" then
            ApplyObjH(obj, ESPColors.Generator, espGenerator)
            table.insert(ActiveGenerators, obj)
        elseif obj.Name == "Hook" then
            local m = obj:FindFirstChild("Model")
            if m then
                for _, p in ipairs(m:GetDescendants()) do
                    if p:IsA("MeshPart") then ApplyObjH(p, ESPColors.Hook, espHook) end
                end
            end
        elseif obj.Name == "Palletwrong" or obj.Name == "Pallet" then
            ApplyObjH(obj, ESPColors.Pallet, espPallet)
        elseif obj.Name == "Gate" then
            ApplyObjH(obj, ESPColors.Gate, espGate)
        end
    end
    setAllTrapEnabled(espPlayer)
end

local function updatePlayerESP(player)
    if not player.Character then
        if IndicatorGui then
            for _, n in ipairs({player.Name.."_Chased", player.Name.."_Killer"}) do
                local obj = IndicatorGui:FindFirstChild(n); if obj then obj:Destroy() end
            end
        end
        return
    end
    local rootPart = player.Character:FindFirstChild("HumanoidRootPart")
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if not rootPart then return end

    local isKillerPlayer     = isKillerTeam(player)
    local selectedKillerAttr = GetGameValue(player, "SelectedKiller")
    local rawMask            = GetGameValue(player,"Mask") or GetGameValue(player.Character,"Mask")
    local isKnocked          = GetGameValue(player.Character,"Knocked")
    local isHooked           = GetGameValue(player.Character,"IsHooked")
    local isChased           = GetGameValue(player.Character,"IsChased")

    local color
    if isKillerPlayer then color = ESPColors.Killer
    elseif isHooked   then color = ESPColors.Hooked
    elseif humanoid and humanoid.Health < humanoid.MaxHealth then
        color = isKnocked and ESPColors.Knocked or ESPColors.Injured
    else color = ESPColors.Survivor end

    local h = player.Character:FindFirstChild("H")
    if espPlayer then
        if not h then
            h = Instance.new("Highlight")
            h.Name="H"; h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
            h.FillTransparency=0.8; h.OutlineTransparency=0.3
            h.Parent=player.Character
        end
        h.Adornee=player.Character; h.FillColor=color; h.OutlineColor=color; h.Enabled=true
    else
        if h then h.Enabled=false end
    end

    if espPlayer and isKillerPlayer and string.match(tostring(selectedKillerAttr or ""):lower(),"masked") and rawMask then
        local searchMask = tostring(rawMask):lower()
        local hasMask = false
        for key, name in pairs(MaskNames) do
            if key:lower() == searchMask then
                hasMask = true
                local maskBB = rootPart:FindFirstChild("MaskHook")
                if not maskBB then
                    maskBB = CreateBillboardTag(name, MaskColors[key] or Color3.new(1,1,1), UDim2.new(0,100,0,20), 12)
                    maskBB.Name="MaskHook"; maskBB.StudsOffset=Vector3.new(0,3,0)
                    maskBB.Adornee=rootPart; maskBB.Parent=rootPart
                else
                    local lbl = maskBB:FindFirstChild("BitchHook") or maskBB:FindFirstChildOfClass("TextLabel")
                    if lbl then lbl.Text=name; lbl.TextColor3=MaskColors[key] or Color3.new(1,1,1) end
                end
                break
            end
        end
        if not hasMask then local mb=rootPart:FindFirstChild("MaskHook"); if mb then mb:Destroy() end end
    else
        local mb=rootPart:FindFirstChild("MaskHook"); if mb then mb:Destroy() end
    end

    if not espPlayer or not IndicatorGui or not IndicatorGui.Parent then
        if IndicatorGui then
            for _, n in ipairs({player.Name.."_Chased", player.Name.."_Killer"}) do
                local obj=IndicatorGui:FindFirstChild(n); if obj then obj:Destroy() end
            end
        end
        return
    end

    local chasedLabel2D = IndicatorGui:FindFirstChild(player.Name.."_Chased")
    if isChased then
        if not chasedLabel2D then
            chasedLabel2D = Instance.new("TextLabel", IndicatorGui)
            chasedLabel2D.Name=player.Name.."_Chased"
            chasedLabel2D.BackgroundTransparency=1
            chasedLabel2D.Font=FONT_HEAD; chasedLabel2D.TextSize=24
            chasedLabel2D.TextStrokeTransparency=0; chasedLabel2D.AnchorPoint=Vector2.new(0.5,0.5)
        end
        chasedLabel2D.Text="!!"; chasedLabel2D.TextColor3=color
        local screenPos, onScreen = workspace.CurrentCamera:WorldToScreenPoint(rootPart.Position)
        if onScreen then chasedLabel2D.Visible=false
        else
            chasedLabel2D.Visible=true
            local vc=workspace.CurrentCamera.ViewportSize/2
            local dir=Vector2.new(screenPos.X,screenPos.Y)-vc
            if screenPos.Z<0 then dir=-dir end
            local ms=math.max(math.abs(dir.X)/(vc.X-30),math.abs(dir.Y)/(vc.Y-30))
            chasedLabel2D.Position=UDim2.new(0,vc.X+dir.X/(ms==0 and 1 or ms),0,vc.Y+dir.Y/(ms==0 and 1 or ms))
        end
    else
        if chasedLabel2D then chasedLabel2D:Destroy() end
    end

    local killerLabel2D = IndicatorGui:FindFirstChild(player.Name.."_Killer")
    if isKillerPlayer then
        if not killerLabel2D then
            killerLabel2D = Instance.new("TextLabel", IndicatorGui)
            killerLabel2D.Name=player.Name.."_Killer"
            killerLabel2D.BackgroundTransparency=1; killerLabel2D.Font=FONT_HEAD
            killerLabel2D.TextSize=20; killerLabel2D.TextStrokeTransparency=0
            killerLabel2D.Size=UDim2.new(0,40,0,40); killerLabel2D.AnchorPoint=Vector2.new(0.5,0.5)
        end
        killerLabel2D.Text="▲"; killerLabel2D.TextColor3=color
        local screenPos, onScreen = workspace.CurrentCamera:WorldToScreenPoint(rootPart.Position)
        if not onScreen then
            killerLabel2D.Visible=true
            local vc=workspace.CurrentCamera.ViewportSize/2
            local dir=Vector2.new(screenPos.X,screenPos.Y)-vc
            if screenPos.Z<0 then dir=-dir end
            local ms=math.max(math.abs(dir.X)/(vc.X-30),math.abs(dir.Y)/(vc.Y-30))
            killerLabel2D.Position=UDim2.new(0,vc.X+dir.X/(ms==0 and 1 or ms),0,vc.Y+dir.Y/(ms==0 and 1 or ms))
        else killerLabel2D.Visible=false end
    elseif killerLabel2D then killerLabel2D:Destroy() end
end

workspace.ChildAdded:Connect(function(c)
    if c.Name=="Map" then task.wait(1); RefreshObjectESP() end
end)

LocalPlayer.CharacterAdded:Connect(function()
    SetupIndicatorGui(); task.wait(1); RefreshObjectESP()
    if HeartbeatConnection then HeartbeatConnection:Disconnect() end
    task.wait(0); InitializeAutobuy()
end)

Players.PlayerRemoving:Connect(function(p)
    clearAnimationArrowLine(p); animationArrowStates[p]=nil
    if not IndicatorGui then return end
    for _, n in ipairs({p.Name.."_Chased", p.Name.."_Killer"}) do
        local obj=IndicatorGui:FindFirstChild(n); if obj then obj:Destroy() end
    end
end)

-- ========================
-- SILENT AIM FUNCTIONS (semua logika aim di sini, tidak berubah dari versi sebelumnya)
-- ========================
local pistolVelocityCache = {}

local function getToFRemote()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local items = remotes and remotes:FindFirstChild("Items")
    local weapon = items and items:FindFirstChild("Twist of Fate")
    local fireRemote = weapon and weapon:FindFirstChild("Fire")
    if fireRemote and fireRemote:IsA("RemoteEvent") then return fireRemote end
    return nil
end

local function getToFGun()
    local character = LocalPlayer.Character; if not character then return nil end
    local weapon = character:FindFirstChild("Twist of Fate", true); if not weapon then return nil end
    local rightArm = weapon:FindFirstChild("Right Arm")
    if rightArm then
        local gun = rightArm:FindFirstChild("gun") or rightArm:FindFirstChild("EmperorGun")
        if gun then return gun end
    end
    return weapon
end

local function getObjectPosition(object)
    if not object then return nil end
    if object:IsA("BasePart") then return object.Position end
    local ok, pivot = pcall(function() return object:GetPivot() end)
    if ok and pivot then return pivot.Position end
    local part = object:FindFirstChildWhichIsA("BasePart", true)
    return part and part.Position or nil
end

local function pistolIsVisible(origin, targetPosition, targetCharacter)
    local direction = targetPosition - origin
    if direction.Magnitude < 0.1 then return true end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude; params.IgnoreWater = true
    local ignore = {}
    if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
    if targetCharacter then table.insert(ignore, targetCharacter) end
    if pistolLaserPart then table.insert(ignore, pistolLaserPart) end
    params.FilterDescendantsInstances = ignore
    return workspace:Raycast(origin, direction, params) == nil
end

local function pistolVelocity(player, root)
    local now = tick(); local position = root.Position
    local sample = pistolVelocityCache[player]
    local rawVelocity = root.AssemblyLinearVelocity
    if rawVelocity.Magnitude < 0.001 then rawVelocity = root.Velocity end
    if sample then
        local dt = now - sample.time
        if dt > 0.001 and dt < 0.1 then
            local measured = (position - sample.position) / dt
            rawVelocity = sample.velocity:Lerp(measured, 0.4)
        end
    end
    pistolVelocityCache[player] = {position=position, velocity=rawVelocity, time=now}
    return rawVelocity
end

local function predictPistolPosition(origin, targetPart, targetPlayer)
    local position = targetPart.Position
    if not pistolPredict or (position-origin).Magnitude < 8 then return position end
    local root = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not root then return position end
    local velocity = pistolVelocity(targetPlayer, root)
    local relative = position - origin; local speed = 500
    local a = velocity:Dot(velocity) - speed*speed
    local b = 2*relative:Dot(velocity); local c = relative:Dot(relative)
    local travelTime = nil
    if math.abs(a) < 0.01 then
        if math.abs(b) > 0.01 then travelTime = -c/b end
    else
        local discriminant = b*b - 4*a*c
        if discriminant >= 0 then
            local rootDisc = math.sqrt(discriminant)
            local t1 = (-b-rootDisc)/(2*a); local t2 = (-b+rootDisc)/(2*a)
            if t1 > 0.001 then travelTime=t1 elseif t2 > 0.001 then travelTime=t2 end
        end
    end
    if travelTime and travelTime > 0 and travelTime < 3 then
        return position + velocity * 0.85 * travelTime
    end
    return position
end

local function getPistolTarget()
    local localCharacter = LocalPlayer.Character
    local localRoot = localCharacter and localCharacter:FindFirstChild("HumanoidRootPart")
    local gun = getToFGun(); local gunPosition = getObjectPosition(gun)
    if not localCharacter or not localRoot or not gun then return nil end
    local origin = gunPosition or (localRoot.Position + Vector3.new(0,1.5,0))
    local targetTeam = isKillerTeam(LocalPlayer) and "Survivors" or "Killer"
    local camera = workspace.CurrentCamera
    local bestPlayer, bestCharacter, bestPart = nil, nil, nil
    local bestDistance = math.huge; local bestDot = 0.5
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Team and player.Team.Name == targetTeam and player.Character then
            local character = player.Character
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local targetPart = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso") or character:FindFirstChild("HumanoidRootPart")
            if targetPart and (not humanoid or humanoid.Health > 0) then
                local distance = (targetPart.Position - localRoot.Position).Magnitude
                if targetTeam == "Survivors" and camera then
                    local delta = targetPart.Position - camera.CFrame.Position
                    if delta.Magnitude > 0.001 then
                        local dot = camera.CFrame.LookVector:Dot(delta.Unit)
                        if dot > bestDot then
                            bestDot=dot; bestPlayer=player; bestCharacter=character; bestPart=targetPart
                        end
                    end
                elseif distance < bestDistance then
                    bestDistance=distance; bestPlayer=player; bestCharacter=character; bestPart=targetPart
                end
            end
        end
    end
    if not bestPart then return nil end
    if pistolWallcheck and not pistolIsVisible(origin, bestPart.Position, bestCharacter) then return nil end
    local aimPosition = predictPistolPosition(origin, bestPart, bestPlayer)
    return bestPlayer, bestCharacter, bestPart, gun, origin, aimPosition
end

local function getFlashlightTarget()
    local localCharacter = LocalPlayer.Character
    local localRoot = localCharacter and localCharacter:FindFirstChild("HumanoidRootPart")
    if not localRoot then return nil end
    local bestRoot, bestDistance = nil, math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Team and player.Team.Name == "Killer" and player.Character then
            local character = player.Character
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local root = character:FindFirstChild("HumanoidRootPart")
            local knocked = GetGameValue(character,"Knocked")==true or GetGameValue(character,"IsHooked")==true
            if humanoid and humanoid.Health > 0 and root and not knocked then
                local distance = (root.Position - localRoot.Position).Magnitude
                if distance < bestDistance then bestDistance=distance; bestRoot=root end
            end
        end
    end
    return bestRoot
end

local function setPistolLaserVisible(visible)
    if not pistolLaserPart then return end
    pistolLaserPart.Transparency = visible and 0 or 1
end

local function updatePistolLaser(origin, destination)
    if not pistolLaserPart then
        local laser = Instance.new("Part")
        laser.Name="HangmaToFLaser"; laser.Anchored=true
        laser.CanCollide=false; laser.CanTouch=false; laser.CanQuery=false
        laser.CastShadow=false; laser.Material=Enum.Material.Neon
        laser.Color=Color3.fromRGB(255,50,50); laser.Transparency=1
        laser.Parent=workspace; pistolLaserPart=laser
    end
    local distance = (destination-origin).Magnitude
    if distance < 0.01 then return end
    pistolLaserPart.Size=Vector3.new(0.05,0.05,distance)
    pistolLaserPart.CFrame=CFrame.new((origin+destination)/2, destination)
    pistolLaserPart.Transparency=0
end

clearPistolLaser = function()
    if pistolLaserPart then
        pcall(function() pistolLaserPart:Destroy() end)
        pistolLaserPart=nil
    end
end
_G.HANGMA_TOF_CLEAR_LASER = clearPistolLaser

local function isExactToFRemote(remote)
    if not remote or not ReplicatedStorage then return false end
    local remotes=ReplicatedStorage:FindFirstChild("Remotes")
    local items=remotes and remotes:FindFirstChild("Items")
    local weapon=items and items:FindFirstChild("Twist of Fate")
    return weapon~=nil and remote==weapon:FindFirstChild("Fire")
end

function ensurePistolBulletBlockHook()
    local existing = _G.HANGMA_TOF_BLOCK_HOOK
    if type(existing)=="table" and existing.installed and type(existing.original)=="function" then
        pistolBlockHookState=existing; existing.active=true; existing.enabled=pistolBlockBullets
        return true
    end
    if type(hookmetamethod)~="function" then
        if not pistolBlockHookFailed then warn("[HANGMA AIM] hookmetamethod tidak tersedia.") end
        pistolBlockHookFailed=true; return false
    end
    local state={active=true,enabled=pistolBlockBullets,internalFire=false,installed=false,original=nil}
    local wrap=function(self,...)
        local method=nil
        if type(getnamecallmethod)=="function" then pcall(function() method=getnamecallmethod() end) end
        local calledByExecutor=false
        if type(checkcaller)=="function" then pcall(function() calledByExecutor=checkcaller() end) end
        if state.active and state.enabled and not state.internalFire and not calledByExecutor
            and method and string.lower(method)=="fireserver" and isExactToFRemote(self) then
            return nil
        end
        return state.original(self,...)
    end
    local closure=type(newcclosure)=="function" and newcclosure(wrap) or wrap
    local ok,original=pcall(function() return hookmetamethod(game,"__namecall",closure) end)
    if not ok or type(original)~="function" then
        state.active=false; state.enabled=false
        if not pistolBlockHookFailed then warn("[HANGMA AIM] Hook gagal: "..tostring(original)) end
        pistolBlockHookFailed=true; return false
    end
    state.original=original; state.installed=true
    _G.HANGMA_TOF_BLOCK_HOOK=state; pistolBlockHookState=state
    return true
end

-- PATCH: manual fire only
local function doSilentPistolShot()
    if not ScriptRunning or not pistolSilentAim then return end
    local character = LocalPlayer.Character
    if pistolBlockKnocked and character then
        local knocked = GetGameValue(character,"Knocked")==true or GetGameValue(character,"IsHooked")==true
        if knocked then return end
    end
    local remote = getToFRemote(); if not remote then return end
    local _,_,_,gun,origin,aimPosition = getPistolTarget()
    if not gun or not origin or not aimPosition then return end
    local direction = aimPosition-origin
    if direction.Magnitude < 0.001 then return end
    if pistolBlockHookState then pistolBlockHookState.internalFire=true end
    pcall(function() remote:FireServer(gun, direction.Unit) end)
    if pistolBlockHookState then pistolBlockHookState.internalFire=false end
end

local function setPistolAimHold(held)
    pistolAimHeld=held
    pistolFlashHeld=held and pistolFlashSilent
    if not held then setPistolLaserVisible(false) end
end

local function updatePistolAim()
    if not ScriptRunning then return end
    if pistolBlockBullets and not pistolBlockHookState and not pistolBlockHookFailed then
        ensurePistolBulletBlockHook()
    end
    if pistolSilentAim and pistolAimHeld then
        local _,_,_,_,origin,aimPosition = getPistolTarget()
        if origin and aimPosition then
            if pistolLockAim then
                local camera = workspace.CurrentCamera
                if camera then
                    local look = CFrame.lookAt(camera.CFrame.Position, aimPosition)
                    camera.CFrame = camera.CFrame:Lerp(look, 0.15)
                end
            end
            if pistolLaserEnabled then updatePistolLaser(origin,aimPosition) else setPistolLaserVisible(false) end
        else setPistolLaserVisible(false) end
    elseif pistolFlashSilent and pistolFlashHeld then
        local target = getFlashlightTarget()
        local camera = workspace.CurrentCamera
        if target and camera then
            local aimPosition = target.Position + Vector3.new(0,pistolFlashHeadOffset,0)
            camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, aimPosition), 0.5)
        end
        setPistolLaserVisible(false)
    else setPistolLaserVisible(false) end
end

-- ========================
-- MOBILE: fire button bind
-- ========================
local function bindPistolMobileGui(mobileGui)
    if not ScriptRunning or not mobileGui or mobileGui:GetAttribute("HangmaToFBound") then return end
    mobileGui:SetAttribute("HangmaToFBound", true)
    local controls = mobileGui:FindFirstChild("Controls") or mobileGui:WaitForChild("Controls",5)
    local fireGui = controls and (controls:FindFirstChild("Gui-mob") or controls:WaitForChild("Gui-mob",5))
    if not fireGui or not ScriptRunning then return end
    _trackConn(fireGui.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
            setPistolAimHold(true)
        end
    end))
    _trackConn(fireGui.InputEnded:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
            doSilentPistolShot()
            setPistolAimHold(false)
        end
    end))
end

-- Desktop input
_trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        setPistolAimHold(true)
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        doSilentPistolShot()
    end
end))
_trackConn(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then setPistolAimHold(false) end
end))
_trackConn(RunService.Heartbeat:Connect(updatePistolAim))
_trackConn(LocalPlayer.CharacterAdded:Connect(function()
    pistolVelocityCache={}; setPistolAimHold(false); clearPistolLaser()
end))
for _, child in ipairs(PlayerGui:GetChildren()) do
    if child.Name=="Survivor-mob" or child.Name=="Killer-mob" then
        task.spawn(bindPistolMobileGui, child)
    end
end
_trackConn(PlayerGui.ChildAdded:Connect(function(child)
    if child.Name=="Survivor-mob" or child.Name=="Killer-mob" then
        task.spawn(bindPistolMobileGui, child)
    end
end))
if pistolBlockBullets then ensurePistolBulletBlockHook() end

-- ========================
-- SKILLCHECK
-- ========================
local function GetActionTarget()
    local current = PlayerGui
    for segment in string.gmatch(ActionPath, "[^%.]+") do
        current = current and current:FindFirstChild(segment)
    end
    return current
end

local function TriggerMobileButton()
    local b = GetActionTarget()
    if b and b:IsA("GuiObject") then
        local p,s,i = b.AbsolutePosition, b.AbsoluteSize, GuiService:GetGuiInset()
        local cx = p.X+(s.X/2)+i.X; local cy = p.Y+(s.Y/2)+i.Y
        local wasEnabled = ScreenGui and ScreenGui.Enabled
        if wasEnabled then ScreenGui.Enabled=false end
        pcall(function()
            VirtualInputManager:SendTouchEvent(TouchID,0,cx,cy)
            task.wait(0.01)
            VirtualInputManager:SendTouchEvent(TouchID,2,cx,cy)
        end)
        if wasEnabled and ScreenGui then ScreenGui.Enabled=true end
    end
end

function InitializeAutobuy()
    task.spawn(function()
        local prompt = PlayerGui:WaitForChild("SkillCheckPromptGui",10)
        local check  = prompt and prompt:WaitForChild("Check",10)
        if not check then return end
        local line = check:WaitForChild("Line")
        local goal = check:WaitForChild("Goal")
        if HeartbeatConnection then HeartbeatConnection:Disconnect() end
        local wasInGoal = false
        HeartbeatConnection = RunService.Heartbeat:Connect(function()
            if not ScriptRunning then return end
            if not (LocalPlayer.Team and LocalPlayer.Team.Name=="Survivors")
                or not skillcheckEnabled or not check.Visible then
                wasInGoal=false; return
            end
            if not line.Parent or not goal.Parent then return end
            local lr=line.Rotation%360; local gr=goal.Rotation%360
            local gs=(gr+104)%360; local ge=(gr+114)%360
            local inGoal=(gs>ge and (lr>=gs or lr<=ge)) or (lr>=gs and lr<=ge)
            if inGoal and not wasInGoal then wasInGoal=true; TriggerMobileButton()
            elseif not inGoal then wasInGoal=false end
        end)
    end)
end

-- ========================
-- MAIN LOOP
-- ========================
_RenderConnection = RunService.RenderStepped:Connect(function()
    if not ScriptRunning then return end
    local currentFOV = Camera and Camera.FieldOfView
    if currentFOV then
        local normalFOV = fovEnabled and math.min(defaultFOV, targetFOV) or defaultFOV
        if aimZoomActive then
            if currentFOV >= normalFOV-1 then aimZoomActive=false
            else CrosshairGUI.Visible=crosshairEnabled and not isMobile; return end
        end
        if currentFOV < normalFOV-2 then aimZoomActive=true
        elseif fovEnabled then
            if math.abs(currentFOV-targetFOV) > 0.05 then Camera.FieldOfView=targetFOV end
        else defaultFOV=currentFOV end
    end
    CrosshairGUI.Visible = crosshairEnabled and not isMobile
end)

_MainHBConnection = RunService.Heartbeat:Connect(function()
    if not ScriptRunning then return end
    local now = tick()
    if now-LastUpdateTick < 0.05 then return end
    LastUpdateTick=now
    if now-LastESPRefresh > 5 then LastESPRefresh=now; RefreshObjectESP() end
    if fullBrightEnabled and now-LastFullBrightApply >= 0.5 then
        LastFullBrightApply=now; applyFullBright(true)
    end
    local myChar  = LocalPlayer.Character
    local myRoot  = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local killerNearby = false
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            pcall(updatePlayerESP, p)
            if espPlayer and isKillerTeam(p) and myRoot
            and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                if (p.Character.HumanoidRootPart.Position-myRoot.Position).Magnitude < 99 then
                    killerNearby=true
                end
            end
        end
    end
    pcall(updateAnimationArrowESP)
    if myRoot then
        local killerWarn = myRoot:FindFirstChild("KillerWarn")
        if espPlayer and killerNearby then
            if not killerWarn then
                local bb=Instance.new("BillboardGui")
                bb.Name="KillerWarn"; bb.AlwaysOnTop=true
                bb.Size=UDim2.new(0,50,0,50); bb.StudsOffset=Vector3.new(0,4,0)
                bb.Adornee=myRoot; bb.Parent=myRoot
                local lbl=Instance.new("TextLabel")
                lbl.Size=UDim2.new(1,0,1,0); lbl.BackgroundTransparency=1
                lbl.Text="!"; lbl.TextColor3=Color3.fromRGB(255,0,0)
                lbl.TextStrokeTransparency=0; lbl.Font=FONT_HEAD
                lbl.TextSize=40; lbl.Parent=bb
            end
        elseif killerWarn then killerWarn:Destroy() end
    end
    for i=#ActiveGenerators,1,-1 do
        local g=ActiveGenerators[i]
        if g and g.Parent then
            if updateGeneratorProgress(g) then table.remove(ActiveGenerators,i) end
        else table.remove(ActiveGenerators,i) end
    end
end)

-- ========================
-- INPUT (desktop global)
-- ========================
UserInputService.InputBegan:Connect(function(input, processed)
    if input.UserInputType==Enum.UserInputType.MouseButton1 then isMouseDown=true
    elseif input.UserInputType==Enum.UserInputType.MouseButton2 then isRightMouseDown=true end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 then isMouseDown=false
    elseif input.UserInputType==Enum.UserInputType.MouseButton2 then isRightMouseDown=false end
end)

-- ========================
-- INIT
-- ========================
SetupIndicatorGui()
RefreshObjectESP()
if espPlayer then scanTraps(); scanSCPs(); setSCPEnabled(true) end
InitializeAutobuy()

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:SetFolder("HANGMA_UI")
ThemeManager:ApplyToTab(Tabs.Lainnya)
SaveManager:LoadAutoloadConfig()
