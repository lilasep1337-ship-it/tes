--[[
    By cuqy puky
    Mobile + Delta Compatible
    UPDATED: Silent Aim ToF, Predict, Laser, Flash Silent Aim
             World Tab (FullBright, TimeOfDay, NoFog, NoShadow, LowGFX)
             UI Scale Slider
]]

if _G.HANGMA_LOADED then
    warn("[HANGMA] Already loaded.")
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
local CONFIG_KEY = "HANGMA_V11_CONFIG"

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
    skillcheckEnabled       = false,
    skillcheckNotPerfectEnabled = false,
    targetFOV               = 100,
    -- World
    noFogEnabled            = false,
    noShadowEnabled         = false,
    lowGFXEnabled           = false,
    timeOfDay               = 14,
    -- Silent Aim
    silentAimToFEnabled     = false,
    predictAimEnabled       = false,
    laserEnabled            = true,
    flashSilentEnabled      = false,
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
local skillcheckEnabled       = cfg.skillcheckEnabled
local skillcheckNotPerfectEnabled = cfg.skillcheckNotPerfectEnabled
local fullBrightEnabled       = cfg.fullBrightEnabled == true
local noFogEnabled            = cfg.noFogEnabled == true
local noShadowEnabled         = cfg.noShadowEnabled == true
local lowGFXEnabled           = cfg.lowGFXEnabled == true
local timeOfDay               = cfg.timeOfDay or 14
local silentAimToFEnabled     = cfg.silentAimToFEnabled == true
local predictAimEnabled       = cfg.predictAimEnabled == true
local laserEnabled            = cfg.laserEnabled ~= false
local flashSilentEnabled      = cfg.flashSilentEnabled == true

-- FullBright
local fullBrightValues = {
    Brightness = 3, ClockTime = 14, FogEnd = 100000,
    GlobalShadows = false,
    Ambient = Color3.fromRGB(185,185,185),
    OutdoorAmbient = Color3.fromRGB(185,185,185),
    ExposureCompensation = 0.25,
    EnvironmentDiffuseScale = 1,
    EnvironmentSpecularScale = 1,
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

local function applyNoFog(enabled)
    if enabled then
        pcall(function()
            Lighting.FogStart = 0
            Lighting.FogEnd = 100000
            local atm = Lighting:FindFirstChildOfClass("Atmosphere")
            if atm then
                atm.Density = 0
                atm.Offset = 0
                atm.Glare = 0
                atm.Haze = 0
            end
        end)
    end
end

local function applyNoShadow(enabled)
    pcall(function() Lighting.GlobalShadows = not enabled end)
end

local lowGFXSaved = {}
local function applyLowGFX(enabled)
    if enabled then
        for _, obj in ipairs(workspace:GetDescendants()) do
            pcall(function()
                if obj:IsA("BasePart") and obj.Material ~= Enum.Material.SmoothPlastic then
                    table.insert(lowGFXSaved, {obj=obj, kind="Part", val=obj.Material})
                    obj.Material = Enum.Material.SmoothPlastic
                elseif obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                    table.insert(lowGFXSaved, {obj=obj, kind="Particle", val=obj.Enabled})
                    obj.Enabled = false
                elseif obj:IsA("BloomEffect") or obj:IsA("BlurEffect") or obj:IsA("SunRaysEffect") or obj:IsA("ColorCorrectionEffect") then
                    table.insert(lowGFXSaved, {obj=obj, kind="VFX", val=obj.Enabled})
                    obj.Enabled = false
                elseif (obj:IsA("Decal") or obj:IsA("Texture")) and obj.Texture ~= "" then
                    table.insert(lowGFXSaved, {obj=obj, kind="Texture", val=obj.Texture})
                    obj.Texture = ""
                end
            end)
        end
    else
        for _, entry in ipairs(lowGFXSaved) do
            pcall(function()
                if entry.obj and entry.obj.Parent then
                    if entry.kind == "Part" then entry.obj.Material = entry.val
                    elseif entry.kind == "Particle" or entry.kind == "VFX" then entry.obj.Enabled = entry.val
                    elseif entry.kind == "Texture" then entry.obj.Texture = entry.val
                    end
                end
            end)
        end
        lowGFXSaved = {}
    end
end

if fullBrightEnabled then applyFullBright(true) end
if noFogEnabled then applyNoFog(true) end
if noShadowEnabled then applyNoShadow(true) end
if lowGFXEnabled then task.spawn(function() applyLowGFX(true) end) end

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
        noFogEnabled=noFogEnabled, noShadowEnabled=noShadowEnabled,
        lowGFXEnabled=lowGFXEnabled, timeOfDay=timeOfDay,
        silentAimToFEnabled=silentAimToFEnabled, predictAimEnabled=predictAimEnabled,
        laserEnabled=laserEnabled, flashSilentEnabled=flashSilentEnabled,
    })
end

local TouchID             = 8822
local ActionPath          = "Survivor-mob.Controls.action.check"
local HeartbeatConnection = nil
local VisibilityConnection= nil
local PlayerGui           = LocalPlayer:WaitForChild("PlayerGui")
local ScriptRunning       = true
local _RenderConnection   = nil
local _MainHBConnection   = nil
local _AllConnections     = {}

local ARROW_ANIMATION_IDS = {
    ["77307334522729"]=true, ["87436543050891"]=true,
    ["79809716042968"]=true, ["122765810542358"]=true,
    ["101443662521580"]=true, ["84404617997921"]=true,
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
    return root.Position + Vector3.new(0,1.2,0)
end

local function setAnimationArrowLine(player, root, direction, color)
    local line = animationArrowLines[player]
    if line and (not line.source.Parent or line.source ~= root) then
        clearAnimationArrowLine(player); line = nil
    end
    if not line then
        local origin = Instance.new("Attachment")
        origin.Name = "VD_AnimationArrowOrigin"
        origin.Position = root.CFrame:PointToObjectSpace(getArrowSourcePosition(root.Parent, root))
        origin.Parent = root
        local endpointPart = Instance.new("Part")
        endpointPart.Anchored = true; endpointPart.CanCollide = false
        endpointPart.CanTouch = false; endpointPart.CanQuery = false
        endpointPart.Transparency = 1; endpointPart.Size = Vector3.new(0.1,0.1,0.1)
        endpointPart.CFrame = CFrame.new(root.Position)
        endpointPart.Parent = animationArrowFolder
        local endpoint = Instance.new("Attachment")
        endpoint.Name = "VD_AnimationArrowEnd"; endpoint.Parent = endpointPart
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

local function getSpearDirection(character, root)
    local head = character:FindFirstChild("Head")
    if head and head:IsA("BasePart") then
        local direction = head.CFrame.LookVector
        if direction.Magnitude > 0.01 then return direction.Unit end
    end
    local upperTorso = character:FindFirstChild("UpperTorso")
    if upperTorso and upperTorso:IsA("BasePart") then return upperTorso.CFrame.LookVector.Unit end
    return root.CFrame.LookVector.Unit
end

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
            if targetPlayer ~= shooter and targetCharacter and result.Instance:IsDescendantOf(targetCharacter) then
                return Color3.fromRGB(255,60,80)
            end
        end
    end
    return Color3.fromRGB(255,255,255)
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

local function _doUnload()
    ScriptRunning = false
    applyFullBright(false)
    applyNoFog(false)
    applyNoShadow(false)
    if lowGFXEnabled then applyLowGFX(false) end
    pcall(function()
        if Camera and not aimZoomActive then Camera.FieldOfView = defaultFOV end
    end)
    if HeartbeatConnection  then HeartbeatConnection:Disconnect() end
    if VisibilityConnection then VisibilityConnection:Disconnect() end
    destroyAnimationArrowFolder()
    if _RenderConnection    then _RenderConnection:Disconnect() end
    if _MainHBConnection    then _MainHBConnection:Disconnect() end
    for _, c in ipairs(_AllConnections) do
        pcall(function() if c.Connected then c:Disconnect() end end)
    end
    _AllConnections = {}
    if IndicatorGui and IndicatorGui.Parent then IndicatorGui:Destroy() end
    pcall(function() if UI then UI:Unload(); UI = nil end end)
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
    _G.HANGMA_LOADED = nil
    print("[HANGMA] Unloaded.")
end

-- ========================
-- UTILS
-- ========================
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
    Killer    = Color3.fromRGB(255,93,108),
    Survivor  = Color3.fromRGB(64,224,255),
    Hooked    = Color3.fromRGB(255,182,193),
    Knocked   = Color3.fromRGB(200,100,0),
    Injured   = Color3.fromRGB(200,200,0),
    Generator = Color3.fromRGB(150,0,200),
    Gate      = Color3.fromRGB(255,255,255),
    Pallet    = Color3.fromRGB(74,255,181),
    Window    = Color3.fromRGB(74,255,181),
    Hook      = Color3.fromRGB(132,255,169),
    Trap      = Color3.fromRGB(255,160,40),
}

local MaskNames  = { ["Richard"]="Rooster", ["Tony"]="Tiger", ["Brandon"]="Panther", ["Cobra"]="Cobra", ["Richter"]="Rat", ["Rabbit"]="Rabbit", ["Alex"]="Chainsaw" }
local MaskColors = { ["Richard"]=Color3.fromRGB(255,0,0), ["Tony"]=Color3.fromRGB(255,255,0), ["Brandon"]=Color3.fromRGB(160,32,240), ["Cobra"]=Color3.fromRGB(0,255,0), ["Richter"]=Color3.fromRGB(0,0,0), ["Rabbit"]=Color3.fromRGB(255,105,180), ["Alex"]=Color3.fromRGB(255,255,255) }

-- TRAP / SCP
local trapHighlights = {}
local scpHighlights  = {}

local TRAP_NAMES = { "Bear_Trap","BearTrap","Beartrap","Trap","trap","Leghold","LegholdTrap","MacMillanTrap","BloodwebTrap","FloorTrap","Punji","PunjiStake","CrowTrap","SpringboardTrap" }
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
    h.Name = "HANGMA_TrapESP"; h.Adornee = obj
    h.FillColor = ESPColors.Trap; h.OutlineColor = ESPColors.Trap
    h.FillTransparency = 0.4; h.OutlineTransparency = 0
    h.Enabled = espPlayer; h.Parent = obj
    trapHighlights[obj] = h
end

local function removeTrapHighlight(obj)
    local h = trapHighlights[obj]
    if h then pcall(function() h:Destroy() end) end
    trapHighlights[obj] = nil
end

local function scanTraps()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isTrapObject(obj) then applyTrapHighlight(obj) end
    end
end

local function setAllTrapEnabled(state)
    for _, h in pairs(trapHighlights) do if h and h.Parent then h.Enabled = state end end
end

local function isSCPObject(obj)
    if not (obj:IsA("Model") or obj:IsA("BasePart")) then return false end
    local name = string.lower(obj.Name)
    return name:match("^scp%d*$") ~= nil or obj:GetAttribute("Cured") == 3
end

local function applySCPHighlight(obj)
    if not obj or not obj.Parent then return end
    local highlight = scpHighlights[obj]
    if not highlight or not highlight.Parent then
        highlight = Instance.new("Highlight")
        highlight.Name = "HANGMA_SCPESP"; highlight.Adornee = obj
        highlight.FillColor = Color3.fromRGB(150,0,255); highlight.OutlineColor = highlight.FillColor
        highlight.FillTransparency = 0.45; highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = obj; scpHighlights[obj] = highlight
    end
    highlight.Enabled = espPlayer
end

local function scanSCPs()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isSCPObject(obj) then applySCPHighlight(obj) end
    end
end

local function setSCPEnabled(state)
    for obj, highlight in pairs(scpHighlights) do
        if highlight and highlight.Parent then highlight.Enabled = state
        else scpHighlights[obj] = nil end
    end
end

workspace.DescendantAdded:Connect(function(obj)
    if espPlayer and isTrapObject(obj) then task.wait(0.1); applyTrapHighlight(obj) end
    if espPlayer and isSCPObject(obj) then
        task.defer(function() if ScriptRunning and espPlayer and obj.Parent then applySCPHighlight(obj) end end)
    end
end)

workspace.DescendantRemoving:Connect(function(obj)
    if trapHighlights[obj] then removeTrapHighlight(obj) end
    if scpHighlights[obj] then scpHighlights[obj] = nil end
end)

-- ========================
-- UI LIBRARY
-- ========================
local UI_SOURCE_URL = "https://raw.githubusercontent.com/xDTaraZz/Roblox-Scripts/refs/heads/main/ui.lua"
local uiOk, uiResult = pcall(function()
    return loadstring(game:HttpGet(UI_SOURCE_URL))()
end)
if not uiOk or type(uiResult) ~= "table" then
    _G.HANGMA_LOADED = nil
    error("[HANGMA] Gagal memuat UI library: " .. tostring(uiResult), 0)
end
UI = uiResult

local window = UI:CreateWindow({
    Title = "CUKY PUQY",
    SubTitle = "Mobile + Delta Compatible",
    Theme = "Dark",
    Language = "EN",
    Layout = isMobile and "Mobile" or "Desktop",
    MenuKey = "RightControl",
    Intro = false,
    Watermark = false,
    ConfigFolder = "HANGMA_UI",
})

window.SetMinimized = function(self, minimized)
    self:SetVisible(not minimized)
end

if CoreGui:FindFirstChild("CUKY_PUQY_GUI") then
    CoreGui:FindFirstChild("CUKY_PUQY_GUI"):Destroy()
end
ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CUKY_PUQY_GUI"
ScreenGui.Parent = CoreGui
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999
ScreenGui.IgnoreGuiInset = true

local FONT_HEAD = Enum.Font.GothamMedium

-- ========================
-- SILENT AIM TOF SETUP
-- ========================
local ToFLaserPart = nil
local ToFFireRemote = nil
local ToFHoldDown = false
local ToFConn = nil

local function getToFFireRemote()
    if ToFFireRemote and ToFFireRemote.Parent then return ToFFireRemote end
    local ok, remote = pcall(function()
        return ReplicatedStorage:WaitForChild("Remotes",3)
            :WaitForChild("Items",3)["Twist of Fate"].Fire
    end)
    if ok and remote then ToFFireRemote = remote end
    return ToFFireRemote
end

local function getToFGunObject()
    local character = LocalPlayer.Character
    if not character then return nil end
    local tof = character:FindFirstChild("Twist of Fate", true)
    if not tof then return nil end
    local rightArm = tof:FindFirstChild("Right Arm")
    if rightArm then
        local gun = rightArm:FindFirstChild("gun") or rightArm:FindFirstChild("EmperorGun")
        if gun then return gun end
    end
    return tof
end

local velCache = {}
local function getTargetVelocity(character, root)
    local pos = root.Position
    local now = tick()
    local cached = velCache[character]
    if cached and now - cached.time < 0.1 then
        return cached.vel
    end
    local vel = root.AssemblyLinearVelocity
    velCache[character] = { pos=pos, vel=vel, time=now }
    return vel
end

local function findKillerTarget()
    local character = LocalPlayer.Character
    local hrp = character and character:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local best, bestDist = nil, math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Team and player.Team.Name == "Killer" and player.Character then
            local enemyHrp = player.Character:FindFirstChild("HumanoidRootPart")
            local enemyHum = player.Character:FindFirstChildOfClass("Humanoid")
            if enemyHrp and enemyHum and enemyHum.Health > 0 then
                local dist = (enemyHrp.Position - hrp.Position).Magnitude
                if dist < bestDist then
                    bestDist = dist
                    best = enemyHrp
                end
            end
        end
    end
    return best
end

local function getToFTargetDirection()
    local gun = getToFGunObject()
    if not gun then return nil, nil end
    local gunPos
    pcall(function()
        gunPos = gun:IsA("BasePart") and gun.Position or gun:FindFirstChildOfClass("BasePart") and gun:FindFirstChildOfClass("BasePart").Position
    end)
    if not gunPos then return nil, nil end

    local targetRoot = findKillerTarget()
    if not targetRoot then return nil, nil end

    local targetPos = targetRoot.Position
    if predictAimEnabled then
        local vel = getTargetVelocity(targetRoot.Parent, targetRoot)
        local dist = (targetPos - gunPos).Magnitude
        local t = dist / 500
        targetPos = targetPos + vel * t * 0.85
    end

    local direction = (targetPos - gunPos).Unit
    return direction, gunPos, targetPos
end

local function updateToFLaser(from, to)
    if not from or not to then
        if ToFLaserPart then ToFLaserPart.Transparency = 1 end; return
    end
    if not ToFLaserPart then
        ToFLaserPart = Instance.new("Part")
        ToFLaserPart.Name = "HANGMA_ToFLaser"
        ToFLaserPart.Anchored = true; ToFLaserPart.CanCollide = false
        ToFLaserPart.CanTouch = false; ToFLaserPart.CastShadow = false
        ToFLaserPart.Material = Enum.Material.Neon
        ToFLaserPart.Color = Color3.fromRGB(255,50,50)
        ToFLaserPart.Parent = workspace
    end
    local mag = (to - from).Magnitude
    ToFLaserPart.Size = Vector3.new(0.05,0.05,mag)
    ToFLaserPart.CFrame = CFrame.new((from+to)/2, to)
    ToFLaserPart.Transparency = 0
end

local function doToFShoot()
    if not silentAimToFEnabled or not ToFHoldDown then return end
    local fire = getToFFireRemote()
    if not fire then return end
    local gun = getToFGunObject()
    if not gun then return end
    local direction, gunPos, targetPos = getToFTargetDirection()
    if not direction or not gunPos then return end
    pcall(function() fire:FireServer(gun, direction) end)
end

local function startToFConn()
    if ToFConn then return end
    ToFConn = RunService.Heartbeat:Connect(function()
        if not silentAimToFEnabled then return end
        if ToFHoldDown then
            local direction, gunPos, targetPos = getToFTargetDirection()
            if laserEnabled and direction and gunPos then
                updateToFLaser(gunPos, targetPos)
            elseif ToFLaserPart then
                ToFLaserPart.Transparency = 1
            end
        else
            if ToFLaserPart then ToFLaserPart.Transparency = 1 end
        end
    end)
end

local function stopToFConn()
    if ToFConn then ToFConn:Disconnect(); ToFConn = nil end
    if ToFLaserPart then ToFLaserPart:Destroy(); ToFLaserPart = nil end
end

-- Flash Silent
local FlashAimConn = nil
local function startFlashSilent()
    if FlashAimConn then return end
    FlashAimConn = RunService.RenderStepped:Connect(function()
        if not flashSilentEnabled or not ToFHoldDown then return end
        local targetRoot = findKillerTarget()
        if not targetRoot then return end
        local targetPos = targetRoot.Position + Vector3.new(0,1.5,0)
        Camera.CFrame = Camera.CFrame:Lerp(CFrame.lookAt(Camera.CFrame.Position, targetPos), 0.4)
        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local lookPos = Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z)
            hrp.CFrame = hrp.CFrame:Lerp(CFrame.lookAt(hrp.Position, lookPos), 0.4)
        end
    end)
end

local function stopFlashSilent()
    if FlashAimConn then FlashAimConn:Disconnect(); FlashAimConn = nil end
end

-- Input untuk ToF
UserInputService.InputBegan:Connect(function(input, gpe)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        ToFHoldDown = true
    end
    if input.UserInputType == Enum.UserInputType.MouseButton1 and not gpe then
        doToFShoot()
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        ToFHoldDown = false
        if ToFLaserPart then ToFLaserPart.Transparency = 1 end
    end
end)

-- Mobile hook untuk ToF
local function hookMobileToF()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return end
    local mob = pg:FindFirstChild("Survivor-mob")
    local controls = mob and mob:FindFirstChild("Controls")
    if not controls then return end
    local guiMob = controls:FindFirstChild("Gui-mob")
    if not guiMob then return end
    guiMob.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            ToFHoldDown = true
        end
    end)
    guiMob.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            doToFShoot()
            ToFHoldDown = false
            if ToFLaserPart then ToFLaserPart.Transparency = 1 end
        end
    end)
end

task.spawn(function() task.wait(2); hookMobileToF() end)
LocalPlayer.CharacterAdded:Connect(function() task.wait(1.5); hookMobileToF() end)

-- ========================
-- UI TABS
-- ========================
local survivorTab = window:AddTab("SURVIVOR", "star", "Fitur Survivor")
local skillGroup = survivorTab:AddLeftGroupbox("SKILLCHECK", "star")
skillGroup:AddLabel("Fitur otomatis saat skillcheck muncul.")
local skillPerfectOption = skillGroup:AddToggle("HangmaSkillcheckPerfect", {
    Text = "Skillcheck Sempurna", Default = cfg.skillcheckEnabled,
    Callback = function(v) skillcheckEnabled = v; saveAll() end,
})
local skillAutoGenOption = skillGroup:AddToggle("HangmaSkillcheckAutoGen", {
    Text = "Auto Gen (Not Perfect)", Default = cfg.skillcheckNotPerfectEnabled,
    Callback = function(v) skillcheckNotPerfectEnabled = v; saveAll() end,
})

-- Silent Aim Tab
local aimTab = window:AddTab("SILENT AIM", "aim", "Silent Aim ToF dan Flash")
local tofGroup = aimTab:AddLeftGroupbox("TWIST OF FATE", "aim")

tofGroup:AddLabel("Hold klik kanan = aim ke Killer")
tofGroup:AddToggle("HangmaSilentToF", {
    Text = "Silent Aim (ToF)", Default = silentAimToFEnabled,
    Callback = function(v)
        silentAimToFEnabled = v
        if v then startToFConn() else stopToFConn() end
        saveAll()
    end,
})
tofGroup:AddToggle("HangmaPredictToF", {
    Text = "Predict Aim (ToF)", Default = predictAimEnabled,
    Callback = function(v) predictAimEnabled = v; saveAll() end,
})
tofGroup:AddToggle("HangmaLaserToF", {
    Text = "Enable Laser Effect", Default = laserEnabled,
    Callback = function(v)
        laserEnabled = v
        if not v and ToFLaserPart then ToFLaserPart.Transparency = 1 end
        saveAll()
    end,
})
tofGroup:AddToggle("HangmaFlashSilent", {
    Text = "Silent Aim Flashlight", Default = flashSilentEnabled,
    Callback = function(v)
        flashSilentEnabled = v
        if v then startFlashSilent() else stopFlashSilent() end
        saveAll()
    end,
})

if silentAimToFEnabled then startToFConn() end
if flashSilentEnabled then startFlashSilent() end

-- ESP Tab
local espTab = window:AddTab("ESP", "eye", "Player dan objek")
local playerGroup = espTab:AddLeftGroupbox("ESP PLAYER", "eye")
playerGroup:AddLabel("Trap dan SCP ESP otomatis bersama Player ESP.")
local espPlayerOption = playerGroup:AddToggle("HangmaEspPlayer", {
    Text = "Player + Trap + SCP Highlight", Default = cfg.espPlayer,
    Callback = function(v)
        espPlayer = v; saveAll()
        if v then scanTraps(); scanSCPs(); setSCPEnabled(true); setAllTrapEnabled(true)
        else
            setAllTrapEnabled(false); setSCPEnabled(false)
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then
                    local h = p.Character:FindFirstChild("H")
                    if h then h.Enabled = false end
                end
            end
            if IndicatorGui then for _, c in ipairs(IndicatorGui:GetChildren()) do c:Destroy() end end
        end
    end,
})
local arrowVeilOption = playerGroup:AddToggle("HangmaArrowVeil", {
    Text = "Arah Veil/Hidden", Default = arrowVeilEnabled,
    Callback = function(v) arrowVeilEnabled = v; saveAll() end,
})

local objectGroup = espTab:AddLeftGroupbox("ESP OBJEK", "mushroom")
local palletOption  = objectGroup:AddToggle("HangmaEspPallet",     { Text="Pallet",    Default=cfg.espPallet,    Callback=function(v) espPallet=v;    saveAll() end })
local windowOption  = objectGroup:AddToggle("HangmaEspWindow",     { Text="Window",    Default=cfg.espWindow,    Callback=function(v) espWindow=v;    saveAll() end })
local hookOption    = objectGroup:AddToggle("HangmaEspHook",       { Text="Hook",      Default=cfg.espHook,      Callback=function(v) espHook=v;      saveAll() end })
local generatorOption=objectGroup:AddToggle("HangmaEspGenerator",  { Text="Generator", Default=cfg.espGenerator,  Callback=function(v) espGenerator=v; saveAll() end })
local gateOption    = objectGroup:AddToggle("HangmaEspGate",       { Text="Gate",      Default=cfg.espGate,      Callback=function(v) espGate=v;      saveAll() end })

local viewGroup = espTab:AddRightGroupbox("TAMPILAN", "eye")
local fovOption = viewGroup:AddToggle("HangmaFov", {
    Text = "Pengubah FOV", Default = cfg.fovEnabled,
    Callback = function(v)
        fovEnabled = v
        if not v and not aimZoomActive then pcall(function() Camera.FieldOfView = defaultFOV end) end
        saveAll()
    end,
})
local fovInput = viewGroup:AddInput("HangmaTargetFov", {
    Text = "Target FOV", Description = "Masukkan nilai FOV numerik.",
    Default = tostring(cfg.targetFOV or 100), Numeric = true, Finished = true,
    Callback = function(txt) targetFOV = tonumber(txt) or 100; saveAll() end,
})
local crosshairOption = viewGroup:AddToggle("HangmaCrosshair", {
    Text = "Custom Crosshair", Default = cfg.crosshairEnabled,
    Callback = function(v) crosshairEnabled = v; saveAll() end,
})

-- ========================
-- WORLD TAB
-- ========================
local worldTab = window:AddTab("WORLD", "star", "Pencahayaan dan performa")

local lightGroup = worldTab:AddLeftGroupbox("PENCAHAYAAN", "star")

lightGroup:AddToggle("HangmaFullBright", {
    Text = "Full Bright", Default = fullBrightEnabled,
    Callback = function(v)
        fullBrightEnabled = v
        applyFullBright(v)
        saveAll()
    end,
})

-- Time of Day slider
lightGroup:AddLabel("Time of Day (0-24)")
lightGroup:AddSlider("HangmaTimeOfDay", {
    Text = "Time of Day", Default = timeOfDay,
    Min = 0, Max = 24, Rounding = 1,
    Callback = function(v)
        timeOfDay = v
        pcall(function() Lighting.ClockTime = v end)
        saveAll()
    end,
})

lightGroup:AddToggle("HangmaNoFog", {
    Text = "No Fog", Default = noFogEnabled,
    Callback = function(v)
        noFogEnabled = v
        if v then applyNoFog(true)
        else
            pcall(function()
                Lighting.FogStart = 0; Lighting.FogEnd = 1000
                local atm = Lighting:FindFirstChildOfClass("Atmosphere")
                if atm then atm.Density = 0.35 end
            end)
        end
        saveAll()
    end,
})

lightGroup:AddToggle("HangmaNoShadow", {
    Text = "No Shadow", Default = noShadowEnabled,
    Callback = function(v)
        noShadowEnabled = v
        applyNoShadow(v)
        saveAll()
    end,
})

local perfGroup = worldTab:AddRightGroupbox("PERFORMA", "gear")
perfGroup:AddToggle("HangmaLowGFX", {
    Text = "Remove Texture (Low GFX)", Default = lowGFXEnabled,
    Callback = function(v)
        lowGFXEnabled = v
        task.spawn(function() applyLowGFX(v) end)
        saveAll()
    end,
})

-- ========================
-- LAINNYA TAB (UI Scale + Reset)
-- ========================
local othersTab = window:AddTab("LAINNYA", "gear", "Pengaturan dan kontrol skrip")
local controlGroup = othersTab:AddLeftGroupbox("KONTROL MENU", "gear")
controlGroup:AddParagraph({
    Title = "CUKY PUQY",
    Content = isMobile and "Gunakan tombol melayang untuk membuka/menyembunyikan menu." or "Gunakan Right Control untuk menyembunyikan/menampilkan menu.",
})

-- UI Scale Slider
local uiScaleGroup = othersTab:AddLeftGroupbox("UI SCALE", "gear")
uiScaleGroup:AddLabel("Geser untuk mengatur ukuran menu")
uiScaleGroup:AddSlider("HangmaUIScale", {
    Text = "Ukuran Menu (%)", Default = 100,
    Min = 50, Max = 150, Rounding = 1,
    Callback = function(v)
        -- Scaling via UIScale yang di-inject ke frame utama
        local mainFrame = ScreenGui and ScreenGui:FindFirstChild("MainFrame")
        -- Coba scaling langsung via UI library
        pcall(function()
            local gui = CoreGui:FindFirstChildOfClass("ScreenGui")
            if gui then
                local scale = gui:FindFirstChildOfClass("UIScale")
                if not scale then
                    scale = Instance.new("UIScale"); scale.Parent = gui
                end
                scale.Scale = v / 100
            end
        end)
        -- Fallback: scale semua frame di ScreenGui (UI library)
        pcall(function()
            for _, gui in ipairs(CoreGui:GetChildren()) do
                if gui:IsA("ScreenGui") and gui.Name:find("UIFramework") then
                    local scale = gui:FindFirstChildOfClass("UIScale")
                    if not scale then scale = Instance.new("UIScale"); scale.Parent = gui end
                    scale.Scale = v / 100
                end
            end
        end)
    end,
})

local cfgStatusLbl = controlGroup:AddLabel("CONFIG TERSIMPAN OTOMATIS")
local actionsGroup = othersTab:AddRightGroupbox("ACTIONS", "gear")
actionsGroup:AddButton({ Text="RESET CONFIG", Style="Warning", Func=function()
    espPlayer=false; arrowVeilEnabled=false; espPallet=false; espWindow=false
    clearAllAnimationArrowLines()
    espHook=false; espGenerator=false; espGate=false
    if not aimZoomActive then pcall(function() Camera.FieldOfView = defaultFOV end) end
    crosshairEnabled=false; fovEnabled=false; fullBrightEnabled=false
    skillcheckEnabled=false; skillcheckNotPerfectEnabled=false; targetFOV=100
    noFogEnabled=false; noShadowEnabled=false; lowGFXEnabled=false; timeOfDay=14
    silentAimToFEnabled=false; predictAimEnabled=false; laserEnabled=true; flashSilentEnabled=false
    applyFullBright(false); applyNoFog(false); applyNoShadow(false)
    if lowGFXEnabled then applyLowGFX(false) end
    stopToFConn(); stopFlashSilent()
    saveAll()
    cfgStatusLbl:SetText("CONFIG DIRESET")
    task.delay(2, function() if cfgStatusLbl and UI then cfgStatusLbl:SetText("CONFIG TERSIMPAN OTOMATIS") end end)
end})
actionsGroup:AddButton({ Text="UNLOAD SCRIPT", Style="Danger", Func=_doUnload })

-- ========================
-- CROSSHAIR GUI
-- ========================
local CrosshairGUI = Instance.new("Frame")
CrosshairGUI.Name = "CustomCrosshair"; CrosshairGUI.Parent = ScreenGui
CrosshairGUI.BackgroundColor3 = Color3.fromRGB(205,112,120); CrosshairGUI.BorderSizePixel = 0
CrosshairGUI.Size = UDim2.new(0,6,0,6); CrosshairGUI.Position = UDim2.new(0.5,-3,0.5,-3)
CrosshairGUI.Visible = false
Instance.new("UICorner", CrosshairGUI).CornerRadius = UDim.new(0,3)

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
-- ESP SETUP
-- ========================
local IndicatorGui = nil
local ActiveGenerators = {}
local LastUpdateTick = 0
local LastESPRefresh = 0
local LastFullBrightApply = 0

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
    h.Name = "H"; h.Adornee = object; h.FillColor = color; h.OutlineColor = color
    h.FillTransparency = 0.8; h.OutlineTransparency = 0.3
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Enabled = true; h.Parent = object
end

local function CreateBillboardTag(text, color, size, textSize)
    local bb = Instance.new("BillboardGui")
    bb.Name = "BitchHook"; bb.AlwaysOnTop = true
    bb.Size = size or UDim2.new(0,120,0,30)
    local lbl = Instance.new("TextLabel")
    lbl.Name = "BitchHook"; lbl.Size = UDim2.new(1,0,1,0)
    lbl.BackgroundTransparency = 1; lbl.Text = text; lbl.TextColor3 = color
    lbl.TextStrokeTransparency = 0; lbl.TextStrokeColor3 = Color3.new(0,0,0)
    lbl.Font = FONT_HEAD; lbl.TextSize = textSize or 10
    lbl.TextWrapped = true; lbl.RichText = true; lbl.Parent = bb
    return bb
end

local function GetGameValue2(obj, name)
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

local function updateGeneratorProgress(generator)
    if not generator or not generator.Parent then return true end
    local percent = GetGameValue2(generator, "RepairProgress") or GetGameValue2(generator, "Progress") or 0
    local billboard = generator:FindFirstChild("GenBitchHook")
    if percent >= 100 then
        if billboard then billboard:Destroy() end
        local h = generator:FindFirstChild("H"); if h then h:Destroy() end
        return true
    end
    if not espGenerator then
        if billboard then billboard.Enabled = false end
        local h = generator:FindFirstChild("H"); if h then h.Enabled = false end
        return false
    end
    local cp = math.clamp(percent, 0, 100)
    local finalColor = cp < 50
        and ESPColors.Generator:Lerp(Color3.fromRGB(180,180,0), cp/50)
        or  Color3.fromRGB(180,180,0):Lerp(Color3.fromRGB(0,150,0), (cp-50)/50)
    local percentStr = string.format("[%.2f%%]", percent)
    if not billboard then
        billboard = CreateBillboardTag(percentStr, finalColor)
        billboard.Name = "GenBitchHook"; billboard.StudsOffset = Vector3.new(0,2,0)
        billboard.Adornee = generator:FindFirstChild("defaultMaterial", true) or generator
        billboard.Parent = generator
    else
        billboard.Enabled = true
        local lbl = billboard:FindFirstChild("BitchHook") or billboard:FindFirstChildOfClass("TextLabel")
        if lbl then lbl.Text = percentStr; lbl.TextColor3 = finalColor end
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
            if m then for _, p in ipairs(m:GetDescendants()) do
                if p:IsA("MeshPart") then ApplyObjH(p, ESPColors.Hook, espHook) end
            end end
        elseif obj.Name == "Palletwrong" or obj.Name == "Pallet" then
            ApplyObjH(obj, ESPColors.Pallet, espPallet)
        elseif obj.Name == "Gate" then
            ApplyObjH(obj, ESPColors.Gate, espGate)
        end
    end
    setAllTrapEnabled(espPlayer)
end

local function updatePlayerESP(player)
    if not player.Character then return end
    local rootPart = player.Character:FindFirstChild("HumanoidRootPart")
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if not rootPart then return end
    local isKillerPlayer = isKillerTeam(player)
    local isKnocked = GetGameValue2(player.Character, "Knocked")
    local isHooked  = GetGameValue2(player.Character, "IsHooked")
    local isChased  = GetGameValue2(player.Character, "IsChased")
    local color
    if isKillerPlayer then color = ESPColors.Killer
    elseif isHooked then color = ESPColors.Hooked
    elseif humanoid and humanoid.Health < humanoid.MaxHealth then
        color = isKnocked and ESPColors.Knocked or ESPColors.Injured
    else color = ESPColors.Survivor end
    local h = player.Character:FindFirstChild("H")
    if espPlayer then
        if not h then
            h = Instance.new("Highlight"); h.Name = "H"
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.FillTransparency = 0.8; h.OutlineTransparency = 0.3
            h.Parent = player.Character
        end
        h.Adornee = player.Character; h.FillColor = color; h.OutlineColor = color; h.Enabled = true
    else
        if h then h.Enabled = false end
    end
    if not espPlayer or not IndicatorGui or not IndicatorGui.Parent then return end
    local chasedLabel2D = IndicatorGui:FindFirstChild(player.Name.."_Chased")
    if isChased then
        if not chasedLabel2D then
            chasedLabel2D = Instance.new("TextLabel", IndicatorGui)
            chasedLabel2D.Name = player.Name.."_Chased"
            chasedLabel2D.BackgroundTransparency = 1
            chasedLabel2D.Font = FONT_HEAD; chasedLabel2D.TextSize = 24
            chasedLabel2D.TextStrokeTransparency = 0; chasedLabel2D.AnchorPoint = Vector2.new(0.5,0.5)
        end
        chasedLabel2D.Text = "!!"; chasedLabel2D.TextColor3 = color
        local screenPos, onScreen = workspace.CurrentCamera:WorldToScreenPoint(rootPart.Position)
        if onScreen then chasedLabel2D.Visible = false
        else
            chasedLabel2D.Visible = true
            local vc = workspace.CurrentCamera.ViewportSize/2
            local dir = Vector2.new(screenPos.X, screenPos.Y) - vc
            if screenPos.Z < 0 then dir = -dir end
            local ms = math.max(math.abs(dir.X)/(vc.X-30), math.abs(dir.Y)/(vc.Y-30))
            chasedLabel2D.Position = UDim2.new(0, vc.X+dir.X/(ms==0 and 1 or ms), 0, vc.Y+dir.Y/(ms==0 and 1 or ms))
        end
    else
        if chasedLabel2D then chasedLabel2D:Destroy() end
    end
end

workspace.ChildAdded:Connect(function(c)
    if c.Name == "Map" then task.wait(1); RefreshObjectESP() end
end)

LocalPlayer.CharacterAdded:Connect(function()
    SetupIndicatorGui(); task.wait(1); RefreshObjectESP()
    if HeartbeatConnection then HeartbeatConnection:Disconnect() end
    if VisibilityConnection then VisibilityConnection:Disconnect() end
    task.wait(0); InitializeAutobuy()
end)

Players.PlayerRemoving:Connect(function(p)
    clearAnimationArrowLine(p); animationArrowStates[p] = nil
    if not IndicatorGui then return end
    for _, n in ipairs({p.Name.."_Chased", p.Name.."_Killer"}) do
        local obj = IndicatorGui:FindFirstChild(n); if obj then obj:Destroy() end
    end
end)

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
        local p, s, i = b.AbsolutePosition, b.AbsoluteSize, GuiService:GetGuiInset()
        local cx = p.X + (s.X/2) + i.X
        local cy = p.Y + (s.Y/2) + i.Y
        local wasEnabled = ScreenGui and ScreenGui.Enabled
        if wasEnabled then ScreenGui.Enabled = false end
        pcall(function()
            VirtualInputManager:SendTouchEvent(TouchID, 0, cx, cy)
            task.wait(0.01)
            VirtualInputManager:SendTouchEvent(TouchID, 2, cx, cy)
        end)
        if wasEnabled and ScreenGui then ScreenGui.Enabled = true end
    end
end

function InitializeAutobuy()
    task.spawn(function()
        local prompt = PlayerGui:WaitForChild("SkillCheckPromptGui", 10)
        local check  = prompt and prompt:WaitForChild("Check", 10)
        if not check then return end
        local line = check:WaitForChild("Line")
        local goal = check:WaitForChild("Goal")
        if HeartbeatConnection then HeartbeatConnection:Disconnect() end
        local wasInGoal = false
        HeartbeatConnection = RunService.Heartbeat:Connect(function()
            if not ScriptRunning then return end
            if not (LocalPlayer.Team and LocalPlayer.Team.Name == "Survivors")
                or not skillcheckEnabled or not check.Visible then
                wasInGoal = false; return
            end
            if not line.Parent or not goal.Parent then return end
            local lr = line.Rotation % 360
            local gr = goal.Rotation % 360
            local gs = (gr + 104) % 360
            local ge = (gr + 114) % 360
            local inGoal = (gs > ge and (lr >= gs or lr <= ge))
                or (lr >= gs and lr <= ge)
            if inGoal and not wasInGoal then
                wasInGoal = true; TriggerMobileButton()
            elseif not inGoal then wasInGoal = false end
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
            if currentFOV >= normalFOV - 1 then aimZoomActive = false
            else CrosshairGUI.Visible = crosshairEnabled and not isMobile; return end
        end
        if currentFOV < normalFOV - 2 then aimZoomActive = true
        elseif fovEnabled then
            if math.abs(currentFOV - targetFOV) > 0.05 then Camera.FieldOfView = targetFOV end
        else defaultFOV = currentFOV end
    end
    CrosshairGUI.Visible = crosshairEnabled and not isMobile
end)

_MainHBConnection = RunService.Heartbeat:Connect(function()
    if not ScriptRunning then return end
    local now = tick()
    if now - LastUpdateTick < 0.05 then return end
    LastUpdateTick = now
    if now - LastESPRefresh > 5 then LastESPRefresh = now; RefreshObjectESP() end

    -- Re-apply world effects
    if fullBrightEnabled and now - LastFullBrightApply >= 0.5 then
        LastFullBrightApply = now; applyFullBright(true)
    end
    if noFogEnabled then applyNoFog(true) end

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local killerNearby = false

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            pcall(updatePlayerESP, p)
            if espPlayer and isKillerTeam(p) and myRoot
            and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                if (p.Character.HumanoidRootPart.Position - myRoot.Position).Magnitude < 99 then
                    killerNearby = true
                end
            end
        end
    end
    pcall(updateAnimationArrowESP)

    if myRoot then
        local warn = myRoot:FindFirstChild("KillerWarn")
        if espPlayer and killerNearby then
            if not warn then
                local bb = Instance.new("BillboardGui")
                bb.Name = "KillerWarn"; bb.AlwaysOnTop = true
                bb.Size = UDim2.new(0,50,0,50); bb.StudsOffset = Vector3.new(0,4,0)
                bb.Adornee = myRoot; bb.Parent = myRoot
                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1,0,1,0); lbl.BackgroundTransparency = 1
                lbl.Text = "!"; lbl.TextColor3 = Color3.fromRGB(255,0,0)
                lbl.TextStrokeTransparency = 0; lbl.Font = FONT_HEAD
                lbl.TextSize = 40; lbl.Parent = bb
            end
        elseif warn then warn:Destroy() end
    end

    for i = #ActiveGenerators, 1, -1 do
        local g = ActiveGenerators[i]
        if g and g.Parent then
            if updateGeneratorProgress(g) then table.remove(ActiveGenerators, i) end
        else table.remove(ActiveGenerators, i) end
    end
end)

-- ========================
-- INPUT (desktop)
-- ========================
UserInputService.InputBegan:Connect(function(input, processed)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then isMouseDown = true
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then isRightMouseDown = true end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then isMouseDown = false
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then isRightMouseDown = false end
end)

-- ========================
-- INIT
-- ========================
SetupIndicatorGui()
RefreshObjectESP()
if espPlayer then scanTraps(); scanSCPs(); setSCPEnabled(true) end
InitializeAutobuy()
