--[[
    By cuqy puky
    Mobile + Delta Compatible
    CHANGES:
      * ToF Silent Aim no longer fires by itself. It only rewrites the direction
        of the shot the GAME fires (namecall hook on the ToF Fire remote).
      * ToF logic is installed independently of the menu (UI failure cannot affect it).
      * UI = lilasep1337-ship-it/tes ui.lua, built per-control with pcall + logs,
        with a native fallback menu if the library shows nothing.
      * Re-executing unloads the previous run first (no silent "Already loaded").
]]

-- re-exec: unload previous instance instead of silently returning
if type(_G.HANGMA_UNLOAD) == "function" then
    pcall(_G.HANGMA_UNLOAD)
    task.wait(0.2)
end
_G.HANGMA_LOADED = true

-- ========================
-- SERVICES
-- ========================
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

-- ========================
-- PLATFORM DETECT
-- ========================
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ========================
-- UI URL (swap here)
-- ========================
local UI_SOURCE_URL = "https://raw.githubusercontent.com/lilasep1337-ship-it/tes/refs/heads/main/ui.lua"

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
    pistolLockAim           = false,
    pistolWallcheck         = false,
    pistolLaser             = true,
    pistolFlashSilent       = false,
    pistolFlashHeadOffset   = 1.5,
}

local function saveConfig(cfgTable)
    pcall(function()
        writefile(CONFIG_KEY .. ".json", HttpService:JSONEncode(cfgTable))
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
    local copy = {}
    for k, v in pairs(defaultConfig) do copy[k] = v end
    return copy
end

local cfg = loadConfig()

-- ========================
-- STATE
-- ========================
local espPlayer               = cfg.espPlayer == true
local arrowVeilEnabled        = cfg.arrowVeilEnabled == true
local espPallet               = cfg.espPallet == true
local espWindow               = cfg.espWindow == true
local espHook                 = cfg.espHook == true
local espGenerator            = cfg.espGenerator == true
local espGate                 = cfg.espGate == true
local crosshairEnabled        = cfg.crosshairEnabled == true
local fovEnabled              = cfg.fovEnabled == true
local skillcheckEnabled           = cfg.skillcheckEnabled == true
local skillcheckNotPerfectEnabled = cfg.skillcheckNotPerfectEnabled == true
local fullBrightEnabled           = cfg.fullBrightEnabled == true

local pistolSilentAim = cfg.pistolSilentAim == true
local pistolPredict = cfg.pistolPredict == true
local pistolBlockKnocked = cfg.pistolBlockKnocked == true
local pistolLockAim = cfg.pistolLockAim == true
local pistolWallcheck = cfg.pistolWallcheck == true
local pistolLaserEnabled = cfg.pistolLaser ~= false
local pistolFlashSilent = cfg.pistolFlashSilent == true
local pistolFlashHeadOffset = tonumber(cfg.pistolFlashHeadOffset) or 1.5
local pistolAimHeld, pistolFlashHeld = false, false
local pistolLaserPart = nil
local clearPistolLaser = nil

-- Snapshot only the Lighting properties this feature changes.
local fullBrightValues = {
    Brightness = 3,
    ClockTime = 14,
    FogEnd = 100000,
    GlobalShadows = false,
    Ambient = Color3.fromRGB(185, 185, 185),
    OutdoorAmbient = Color3.fromRGB(185, 185, 185),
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
        if value ~= nil then
            pcall(function() Lighting[property] = value end)
        end
    end
end

if fullBrightEnabled then
    applyFullBright(true)
end

local isMouseDown      = false
local isRightMouseDown = false
local targetFOV        = tonumber(cfg.targetFOV) or 100
local defaultFOV       = Camera.FieldOfView
local aimZoomActive    = false

local suspendSave = false
local function saveAll()
    if suspendSave then return end
    saveConfig({
        espPlayer               = espPlayer,
        arrowVeilEnabled        = arrowVeilEnabled,
        espPallet               = espPallet,
        espWindow               = espWindow,
        espHook                 = espHook,
        espGenerator            = espGenerator,
        espGate                 = espGate,
        crosshairEnabled        = crosshairEnabled,
        fovEnabled              = fovEnabled,
        fullBrightEnabled       = fullBrightEnabled,
        skillcheckEnabled           = skillcheckEnabled,
        skillcheckNotPerfectEnabled = skillcheckNotPerfectEnabled,
        targetFOV               = targetFOV,
        pistolSilentAim         = pistolSilentAim,
        pistolPredict           = pistolPredict,
        pistolBlockKnocked      = pistolBlockKnocked,
        pistolLockAim           = pistolLockAim,
        pistolWallcheck         = pistolWallcheck,
        pistolLaser             = pistolLaserEnabled,
        pistolFlashSilent       = pistolFlashSilent,
        pistolFlashHeadOffset   = pistolFlashHeadOffset,
    })
end

local TouchID              = 8822
local ActionPath           = "Survivor-mob.Controls.action.check"
local HeartbeatConnection  = nil
local VisibilityConnection = nil
local PlayerGui            = LocalPlayer:WaitForChild("PlayerGui")

-- ========================
-- UNLOAD GUARD
-- ========================
local ScriptRunning        = true
local _RenderConnection    = nil
local _MainHBConnection    = nil
local _AllConnections      = {}

local function _trackConn(c)
    if c then table.insert(_AllConnections, c) end
    return c
end

-- gui parent helper (gethui -> CoreGui -> PlayerGui)
local function guiParent()
    if type(gethui) == "function" then
        local ok, hidden = pcall(gethui)
        if ok and typeof(hidden) == "Instance" then return hidden end
    end
    local ok = pcall(function()
        local probe = Instance.new("Folder")
        probe.Parent = CoreGui
        probe:Destroy()
    end)
    if ok then return CoreGui end
    return PlayerGui
end

local ARROW_ANIMATION_IDS = {
    ["77307334522729"] = true,
    ["87436543050891"] = true,
    ["79809716042968"] = true,
    ["122765810542358"] = true,
    ["101443662521580"] = true,
    ["84404617997921"] = true,
    ["88848807662765"] = true,
    ["123809268724645"] = true,
}

local ARROW_LINE_LINGER = 2.5
local ARROW_LINE_LENGTH = 60
local ANIMATION_ARROW_FOLDER_NAME = "VD_AnimationArrowESP_Local"
local animationArrowFolder = workspace:FindFirstChild(ANIMATION_ARROW_FOLDER_NAME)
if animationArrowFolder then
    pcall(function() animationArrowFolder:Destroy() end)
end
animationArrowFolder = Instance.new("Folder")
animationArrowFolder.Name = ANIMATION_ARROW_FOLDER_NAME
animationArrowFolder.Parent = workspace

local animationArrowLines = {}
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
    for player in pairs(animationArrowLines) do
        clearAnimationArrowLine(player)
    end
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
        endpointPart.Anchored = true
        endpointPart.CanCollide = false
        endpointPart.CanTouch = false
        endpointPart.CanQuery = false
        endpointPart.Transparency = 1
        endpointPart.Size = Vector3.new(0.1, 0.1, 0.1)
        endpointPart.CFrame = CFrame.new(root.Position)
        endpointPart.Parent = animationArrowFolder

        local endpoint = Instance.new("Attachment")
        endpoint.Name = "VD_AnimationArrowEnd"
        endpoint.Parent = endpointPart

        local beam = Instance.new("Beam")
        beam.Name = "VD_AnimationArrowLine"
        beam.Attachment0 = origin
        beam.Attachment1 = endpoint
        beam.FaceCamera = true
        beam.Width0 = 0.12
        beam.Width1 = 0.08
        beam.LightEmission = 0.7
        beam.LightInfluence = 0
        beam.Color = ColorSequence.new(color or Color3.fromRGB(255, 255, 255))
        beam.Transparency = NumberSequence.new(0.08)
        beam.Enabled = false
        beam.Parent = animationArrowFolder
        line = { source = root, origin = origin, endpointPart = endpointPart, beam = beam }
        animationArrowLines[player] = line
    end

    local startPosition = getArrowSourcePosition(root.Parent, root)
    line.origin.Position = root.CFrame:PointToObjectSpace(startPosition)
    line.endpointPart.CFrame = CFrame.new(startPosition + direction * ARROW_LINE_LENGTH)
    line.beam.Color = ColorSequence.new(color or Color3.fromRGB(255, 255, 255))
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
            if animationId and ARROW_ANIMATION_IDS[animationId] then
                return true
            end
        end
    end
    return false
end

local function getSpearDirection(character, root)
    -- The beam starts at SpearHandle; its aim follows the killer's head in 3D.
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

-- ESP state
local IndicatorGui      = nil
local ScreenGui, UI      = nil, nil
local FallbackGui       = nil
local ActiveGenerators  = {}
local LastUpdateTick    = 0
local LastESPRefresh    = 0
local LastFullBrightApply = 0
local InitializeAutobuy = nil

-- Trap and SCP ESP state
local trapHighlights    = {}
local scpHighlights     = {}

local tofHook = nil  -- forward declaration, defined in the ToF module

local function _doUnload()
    ScriptRunning = false
    pistolAimHeld, pistolFlashHeld = false, false
    if tofHook then tofHook.active = false end
    local stored = _G.HANGMA_TOF_HOOK
    if type(stored) == "table" then stored.active = false end
    if clearPistolLaser then pcall(clearPistolLaser) end
    applyFullBright(false)
    pcall(function()
        if Camera and not aimZoomActive then Camera.FieldOfView = defaultFOV end
    end)
    if HeartbeatConnection  then HeartbeatConnection:Disconnect();  HeartbeatConnection  = nil end
    if VisibilityConnection then VisibilityConnection:Disconnect(); VisibilityConnection = nil end
    destroyAnimationArrowFolder()
    if _RenderConnection    then _RenderConnection:Disconnect();    _RenderConnection    = nil end
    if _MainHBConnection    then _MainHBConnection:Disconnect();    _MainHBConnection    = nil end
    for _, c in ipairs(_AllConnections) do
        pcall(function() if c.Connected then c:Disconnect() end end)
    end
    _AllConnections = {}
    for obj, h in pairs(trapHighlights) do
        pcall(function() h:Destroy() end)
        trapHighlights[obj] = nil
    end
    for obj, h in pairs(scpHighlights) do
        pcall(function() h:Destroy() end)
        scpHighlights[obj] = nil
    end
    if IndicatorGui and IndicatorGui.Parent then IndicatorGui:Destroy() end
    pcall(function() if UI and UI.Unload then UI:Unload() end UI = nil end)
    if FallbackGui and FallbackGui.Parent then FallbackGui:Destroy() end
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
    _G.HANGMA_LOADED = nil
    _G.HANGMA_UNLOAD = nil
    print("[HANGMA] Unloaded.")
end
_G.HANGMA_UNLOAD = _doUnload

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
        clearAllAnimationArrowLines()
        return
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
                    if direction and direction.Magnitude > 0.01 then
                        state.direction = direction.Unit
                    end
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
    ["Richard"] = "Rooster", ["Tony"]   = "Tiger",
    ["Brandon"] = "Panther", ["Cobra"]  = "Cobra",
    ["Richter"] = "Rat",     ["Rabbit"] = "Rabbit",
    ["Alex"]    = "Chainsaw",
}
local MaskColors = {
    ["Richard"] = Color3.fromRGB(255, 0,   0),
    ["Tony"]    = Color3.fromRGB(255, 255, 0),
    ["Brandon"] = Color3.fromRGB(160, 32,  240),
    ["Cobra"]   = Color3.fromRGB(0,   255, 0),
    ["Richter"] = Color3.fromRGB(0,   0,   0),
    ["Rabbit"]  = Color3.fromRGB(255, 105, 180),
    ["Alex"]    = Color3.fromRGB(255, 255, 255),
}

-- ========================
-- TRAP / SCP DETECTION
-- ========================
local TRAP_NAMES = {
    "Bear_Trap", "BearTrap", "Beartrap",
    "Trap", "trap",
    "Leghold", "LegholdTrap",
    "MacMillanTrap",
    "BloodwebTrap", "FloorTrap",
    "Punji", "PunjiStake",
    "CrowTrap", "SpringboardTrap",
}

local function isTrapObject(obj)
    if not (obj:IsA("Model") or obj:IsA("BasePart")) then return false end
    for _, name in ipairs(TRAP_NAMES) do
        if obj.Name == name then return true end
    end
    if obj.Name:lower():find("trap") then return true end
    return false
end

local function applyTrapHighlight(obj)
    if not obj or not obj.Parent then return end
    if trapHighlights[obj] and trapHighlights[obj].Parent then return end
    local highlight = Instance.new("Highlight")
    highlight.Name                = "HANGMA_TrapESP"
    highlight.Adornee             = obj
    highlight.FillColor           = ESPColors.Trap
    highlight.OutlineColor        = ESPColors.Trap
    highlight.FillTransparency    = 0.4
    highlight.OutlineTransparency = 0
    highlight.Enabled             = espPlayer
    highlight.Parent              = obj
    trapHighlights[obj]           = highlight
end

local function removeTrapHighlight(obj)
    local h = trapHighlights[obj]
    if h then pcall(function() h:Destroy() end) end
    trapHighlights[obj] = nil
end

local function scanTraps()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isTrapObject(obj) then
            applyTrapHighlight(obj)
        end
    end
end

local function setAllTrapEnabled(state)
    for _, h in pairs(trapHighlights) do
        if h and h.Parent then h.Enabled = state end
    end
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
        highlight.Name = "HANGMA_SCPESP"
        highlight.Adornee = obj
        highlight.FillColor = Color3.fromRGB(150, 0, 255)
        highlight.OutlineColor = highlight.FillColor
        highlight.FillTransparency = 0.45
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = obj
        scpHighlights[obj] = highlight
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
        if highlight and highlight.Parent then
            highlight.Enabled = state
        else
            scpHighlights[obj] = nil
        end
    end
end

_trackConn(workspace.DescendantAdded:Connect(function(obj)
    if espPlayer and isTrapObject(obj) then
        task.wait(0.1)
        applyTrapHighlight(obj)
    end
    if espPlayer and isSCPObject(obj) then
        task.defer(function()
            if ScriptRunning and espPlayer and obj.Parent then applySCPHighlight(obj) end
        end)
    end
end))

_trackConn(workspace.DescendantRemoving:Connect(function(obj)
    if trapHighlights[obj] then removeTrapHighlight(obj) end
    if scpHighlights[obj] then scpHighlights[obj] = nil end
end))

-- ========================
-- TWIST OF FATE SILENT AIM
-- Independent of the menu. Does NOT fire anything itself: it only rewrites the
-- direction argument of the shot the game fires on the ToF "Fire" remote.
-- ========================
local pistolVelocityCache = {}
local tofRemote = nil
local tofRemoteCheckedAt = 0
local tofHookFailed = false

local function getToFRemote()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local items = remotes and remotes:FindFirstChild("Items")
    local weapon = items and items:FindFirstChild("Twist of Fate")
    local fireRemote = weapon and weapon:FindFirstChild("Fire")
    if fireRemote and fireRemote:IsA("RemoteEvent") then return fireRemote end
    return nil
end

local function getToFGun()
    local character = LocalPlayer.Character
    if not character then return nil end
    local weapon = character:FindFirstChild("Twist of Fate", true)
    if not weapon then return nil end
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
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    local ignore = {}
    if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
    if targetCharacter then table.insert(ignore, targetCharacter) end
    if pistolLaserPart then table.insert(ignore, pistolLaserPart) end
    params.FilterDescendantsInstances = ignore
    return workspace:Raycast(origin, direction, params) == nil
end

local function pistolVelocity(player, root)
    local now = tick()
    local position = root.Position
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
    pistolVelocityCache[player] = {position = position, velocity = rawVelocity, time = now}
    return rawVelocity
end

local function predictPistolPosition(origin, targetPart, targetPlayer)
    local position = targetPart.Position
    if not pistolPredict or (position - origin).Magnitude < 8 then return position end
    local root = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not root then return position end
    local velocity = pistolVelocity(targetPlayer, root)
    local relative = position - origin
    local speed = 500
    local a = velocity:Dot(velocity) - speed * speed
    local b = 2 * relative:Dot(velocity)
    local c = relative:Dot(relative)
    local travelTime = nil
    if math.abs(a) < 0.01 then
        if math.abs(b) > 0.01 then travelTime = -c / b end
    else
        local discriminant = b * b - 4 * a * c
        if discriminant >= 0 then
            local rootDisc = math.sqrt(discriminant)
            local t1 = (-b - rootDisc) / (2 * a)
            local t2 = (-b + rootDisc) / (2 * a)
            if t1 > 0.001 then travelTime = t1 elseif t2 > 0.001 then travelTime = t2 end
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
    local gun = getToFGun()
    local gunPosition = getObjectPosition(gun)
    if not localCharacter or not localRoot or not gun then return nil end
    local origin = gunPosition or (localRoot.Position + Vector3.new(0, 1.5, 0))
    local targetTeam = isKillerTeam(LocalPlayer) and "Survivors" or "Killer"
    local camera = workspace.CurrentCamera
    local bestPlayer, bestCharacter, bestPart = nil, nil, nil
    local bestDistance = math.huge
    local bestDot = 0.5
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
                            bestDot = dot
                            bestPlayer, bestCharacter, bestPart = player, character, targetPart
                        end
                    end
                elseif distance < bestDistance then
                    bestDistance = distance
                    bestPlayer, bestCharacter, bestPart = player, character, targetPart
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
            local knocked = GetGameValue(character, "Knocked") == true or GetGameValue(character, "IsHooked") == true
            if humanoid and humanoid.Health > 0 and root and not knocked then
                local distance = (root.Position - localRoot.Position).Magnitude
                if distance < bestDistance then
                    bestDistance = distance
                    bestRoot = root
                end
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
        laser.Name = "HangmaToFLaser"
        laser.Anchored = true
        laser.CanCollide = false
        laser.CanTouch = false
        laser.CanQuery = false
        laser.CastShadow = false
        laser.Material = Enum.Material.Neon
        laser.Color = Color3.fromRGB(255, 50, 50)
        laser.Transparency = 1
        laser.Parent = workspace
        pistolLaserPart = laser
    end
    local distance = (destination - origin).Magnitude
    if distance < 0.01 then return end
    pistolLaserPart.Size = Vector3.new(0.05, 0.05, distance)
    pistolLaserPart.CFrame = CFrame.new((origin + destination) / 2, destination)
    pistolLaserPart.Transparency = 0
end

clearPistolLaser = function()
    if pistolLaserPart then
        pcall(function() pistolLaserPart:Destroy() end)
        pistolLaserPart = nil
    end
end

-- Called from the namecall hook with the packed args of the game's own FireServer call.
-- Returns new packed args, or nil to leave the shot untouched.
-- ASSUMPTION (from your old script's synthetic call FireServer(gun, direction.Unit)):
-- the game's own call carries a unit-length Vector3 direction. Only a Vector3 with
-- magnitude ~1 is replaced; if none is found the shot passes through unchanged.
local function tofRedirect(args)
    if not ScriptRunning or not pistolSilentAim then return nil end
    local character = LocalPlayer.Character
    if pistolBlockKnocked and character then
        local knocked = GetGameValue(character, "Knocked") == true or GetGameValue(character, "IsHooked") == true
        if knocked then return nil end
    end
    local _, _, _, _, origin, aimPosition = getPistolTarget()
    if not origin or not aimPosition then return nil end
    local direction = aimPosition - origin
    if direction.Magnitude < 0.001 then return nil end

    if _G.HANGMA_TOF_DEBUG == true then
        local kinds = {}
        for i = 1, args.n do kinds[i] = typeof(args[i]) end
        print("[HANGMA ToF] game shot args: " .. table.concat(kinds, ", "))
    end

    local out = table.pack(table.unpack(args, 1, args.n))
    for i = 1, out.n do
        local value = out[i]
        if typeof(value) == "Vector3" and math.abs(value.Magnitude - 1) < 0.1 then
            out[i] = direction.Unit
            return out
        end
    end
    return nil
end

local function installTofHook()
    if tofHook then tofHook.active = true; return true end
    local existing = _G.HANGMA_TOF_HOOK
    if type(existing) == "table" and existing.installed and type(existing.original) == "function" then
        existing.active = true
        existing.redirect = tofRedirect
        existing.remote = tofRemote
        tofHook = existing
        return true
    end
    if tofHookFailed then return false end
    if type(hookmetamethod) ~= "function" then
        tofHookFailed = true
        warn("[HANGMA ToF] hookmetamethod is not available in this executor: Silent Aim cannot redirect the game's shot. Nothing will be fired automatically.")
        return false
    end
    local state = { active = true, installed = false, original = nil, redirect = tofRedirect, remote = tofRemote }
    local function handler(self, ...)
        local original = state.original
        if not state.active or not state.redirect or state.remote == nil or self ~= state.remote then
            return original(self, ...)
        end
        local method = nil
        if type(getnamecallmethod) == "function" then method = getnamecallmethod() end
        if type(method) ~= "string" or string.lower(method) ~= "fireserver" then
            return original(self, ...)
        end
        if type(checkcaller) == "function" and checkcaller() then
            return original(self, ...)
        end
        local args = table.pack(...)
        local ok, newArgs = pcall(state.redirect, args)
        if type(setnamecallmethod) == "function" then pcall(setnamecallmethod, method) end
        if ok and type(newArgs) == "table" then
            return original(self, table.unpack(newArgs, 1, newArgs.n))
        end
        return original(self, table.unpack(args, 1, args.n))
    end
    local closure = type(newcclosure) == "function" and newcclosure(handler) or handler
    local ok, original = pcall(hookmetamethod, game, "__namecall", closure)
    if not ok or type(original) ~= "function" then
        tofHookFailed = true
        warn("[HANGMA ToF] failed to install the namecall hook: " .. tostring(original))
        return false
    end
    state.original = original
    state.installed = true
    _G.HANGMA_TOF_HOOK = state
    tofHook = state
    return true
end

local function setPistolAimHold(held)
    pistolAimHeld = held
    pistolFlashHeld = held and pistolFlashSilent
    if not held then setPistolLaserVisible(false) end
end

local function bindPistolMobileGui(mobileGui)
    if not ScriptRunning or not mobileGui or mobileGui:GetAttribute("HangmaToFBound") then return end
    mobileGui:SetAttribute("HangmaToFBound", true)
    local controls = mobileGui:FindFirstChild("Controls") or mobileGui:WaitForChild("Controls", 5)
    local fireGui = controls and (controls:FindFirstChild("Gui-mob") or controls:WaitForChild("Gui-mob", 5))
    if not fireGui or not ScriptRunning then return end
    _trackConn(fireGui.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            setPistolAimHold(true)
        end
    end))
    _trackConn(fireGui.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            setPistolAimHold(false)
        end
    end))
end

local function updatePistolAim()
    if not ScriptRunning then return end
    local now = tick()
    if now - tofRemoteCheckedAt > 1 then
        tofRemoteCheckedAt = now
        tofRemote = getToFRemote()
        if tofHook then tofHook.remote = tofRemote end
    end
    if pistolSilentAim and not tofHook and not tofHookFailed then installTofHook() end

    if pistolSilentAim and pistolAimHeld then
        local _, _, _, _, origin, aimPosition = getPistolTarget()
        if origin and aimPosition then
            if pistolLockAim then
                local camera = workspace.CurrentCamera
                if camera then
                    local look = CFrame.lookAt(camera.CFrame.Position, aimPosition)
                    camera.CFrame = camera.CFrame:Lerp(look, 0.15)
                end
            end
            if pistolLaserEnabled then updatePistolLaser(origin, aimPosition) else setPistolLaserVisible(false) end
        else
            setPistolLaserVisible(false)
        end
    elseif pistolFlashSilent and pistolFlashHeld then
        local target = getFlashlightTarget()
        local camera = workspace.CurrentCamera
        if target and camera then
            local aimPosition = target.Position + Vector3.new(0, pistolFlashHeadOffset, 0)
            camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, aimPosition), 0.5)
        end
        setPistolLaserVisible(false)
    else
        setPistolLaserVisible(false)
    end
end

local function startPistolModule()
    tofRemote = getToFRemote()
    if pistolSilentAim then installTofHook() end
    _trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            setPistolAimHold(true)
        end
    end))
    _trackConn(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then setPistolAimHold(false) end
    end))
    _trackConn(RunService.Heartbeat:Connect(updatePistolAim))
    _trackConn(LocalPlayer.CharacterAdded:Connect(function()
        pistolVelocityCache = {}
        setPistolAimHold(false)
        clearPistolLaser()
    end))
    for _, child in ipairs(PlayerGui:GetChildren()) do
        if child.Name == "Survivor-mob" or child.Name == "Killer-mob" then
            task.spawn(bindPistolMobileGui, child)
        end
    end
    _trackConn(PlayerGui.ChildAdded:Connect(function(child)
        if child.Name == "Survivor-mob" or child.Name == "Killer-mob" then
            task.spawn(bindPistolMobileGui, child)
        end
    end))
end

-- ========================
-- OVERLAY GUI (crosshair + temporary hide during synthetic taps)
-- ========================
if FallbackGui == nil then
    for _, root in ipairs({ guiParent(), CoreGui, PlayerGui }) do
        pcall(function()
            local old = root:FindFirstChild("CUKY_PUQY_GUI")
            if old then old:Destroy() end
        end)
    end
end
ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CUKY_PUQY_GUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.DisplayOrder = 999
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = guiParent()

local FONT_HEAD = Enum.Font.GothamMedium

local CrosshairGUI = Instance.new("Frame")
CrosshairGUI.Name = "CustomCrosshair"; CrosshairGUI.Parent = ScreenGui
CrosshairGUI.BackgroundColor3 = Color3.fromRGB(205, 112, 120); CrosshairGUI.BorderSizePixel = 0
CrosshairGUI.Size = UDim2.new(0, 6, 0, 6); CrosshairGUI.Position = UDim2.new(0.5, -3, 0.5, -3)
CrosshairGUI.Visible = false
local crosshairCorner = Instance.new("UICorner")
crosshairCorner.CornerRadius = UDim.new(0, 3)
crosshairCorner.Parent = CrosshairGUI

-- ========================
-- MOBILE TOUCH
-- ========================
if isMobile then
    _trackConn(UserInputService.TouchStarted:Connect(function(touch)
        local vp = workspace.CurrentCamera.ViewportSize
        if touch.Position.X > vp.X * 0.5 and touch.Position.Y > vp.Y * 0.6 then
            isMouseDown = true
        end
    end))
    _trackConn(UserInputService.TouchEnded:Connect(function() isMouseDown = false end))
end

-- ========================
-- ESP — IndicatorGui setup
-- ========================
local function SetupIndicatorGui()
    if PlayerGui:FindFirstChild("ChasedInds") then
        PlayerGui:FindFirstChild("ChasedInds"):Destroy()
    end
    IndicatorGui = Instance.new("ScreenGui")
    IndicatorGui.Name = "ChasedInds"; IndicatorGui.IgnoreGuiInset = true
    IndicatorGui.DisplayOrder = 998; IndicatorGui.Parent = PlayerGui
end

-- ========================
-- ESP — object highlight helper
-- ========================
local function ApplyObjH(object, color, enabled)
    if not enabled then
        local h = object:FindFirstChild("H")
        if h then h.Enabled = false end
        return
    end
    local h = object:FindFirstChild("H") or Instance.new("Highlight")
    h.Name = "H"; h.Adornee = object
    h.FillColor = color; h.OutlineColor = color
    h.FillTransparency = 0.8; h.OutlineTransparency = 0.3
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Enabled = true; h.Parent = object
end

-- ========================
-- ESP — generator progress billboard
-- ========================
local function CreateBillboardTag(text, color, size, textSize)
    local bb = Instance.new("BillboardGui")
    bb.Name = "BitchHook"; bb.AlwaysOnTop = true
    bb.Size = size or UDim2.new(0, 120, 0, 30)
    local lbl = Instance.new("TextLabel")
    lbl.Name = "BitchHook"; lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = text; lbl.TextColor3 = color
    lbl.TextStrokeTransparency = 0; lbl.TextStrokeColor3 = Color3.new(0,0,0)
    lbl.Font = FONT_HEAD; lbl.TextSize = textSize or 10
    lbl.TextWrapped = true; lbl.RichText = true; lbl.Parent = bb
    return bb
end

local function updateGeneratorProgress(generator)
    if not generator or not generator.Parent then return true end
    local percent = GetGameValue(generator, "RepairProgress") or GetGameValue(generator, "Progress") or 0
    local billboard = generator:FindFirstChild("GenBitchHook")
    if percent >= 100 then
        if billboard then billboard:Destroy() end
        local h = generator:FindFirstChild("H") if h then h:Destroy() end
        return true
    end
    if not espGenerator then
        if billboard then billboard.Enabled = false end
        local h = generator:FindFirstChild("H") if h then h.Enabled = false end
        return false
    end
    local cp = math.clamp(percent, 0, 100)
    local finalColor = cp < 50
        and ESPColors.Generator:Lerp(Color3.fromRGB(180, 180, 0), cp / 50)
        or  Color3.fromRGB(180, 180, 0):Lerp(Color3.fromRGB(0, 150, 0), (cp - 50) / 50)
    local percentStr = string.format("[%.2f%%]", percent)
    if not billboard then
        billboard = CreateBillboardTag(percentStr, finalColor)
        billboard.Name = "GenBitchHook"; billboard.StudsOffset = Vector3.new(0, 2, 0)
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

-- ========================
-- ESP — full object refresh (incl. traps)
-- ========================
local function RefreshObjectESP()
    ActiveGenerators = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "Window" then ApplyObjH(obj, ESPColors.Window, espWindow) end
        if isTrapObject(obj) then applyTrapHighlight(obj) end
    end
    scanSCPs()
    setSCPEnabled(espPlayer)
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

-- ========================
-- ESP — player highlight + indicators
-- ========================
local function updatePlayerESP(player)
    if not player.Character then
        if IndicatorGui then
            for _, n in ipairs({player.Name.."_Chased", player.Name.."_Killer"}) do
                local obj = IndicatorGui:FindFirstChild(n)
                if obj then obj:Destroy() end
            end
        end
        return
    end

    local rootPart = player.Character:FindFirstChild("HumanoidRootPart")
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if not rootPart then return end

    local isKillerPlayer     = isKillerTeam(player)
    local selectedKillerAttr = GetGameValue(player, "SelectedKiller")
    local rawMask            = GetGameValue(player, "Mask") or GetGameValue(player.Character, "Mask")
    local isKnocked          = GetGameValue(player.Character, "Knocked")
    local isHooked           = GetGameValue(player.Character, "IsHooked")
    local isChased           = GetGameValue(player.Character, "IsChased")

    local color
    if isKillerPlayer then
        color = ESPColors.Killer
    elseif isHooked then
        color = ESPColors.Hooked
    elseif humanoid and humanoid.Health < humanoid.MaxHealth then
        color = isKnocked and ESPColors.Knocked or ESPColors.Injured
    else
        color = ESPColors.Survivor
    end

    local h = player.Character:FindFirstChild("H")
    if espPlayer then
        if not h then
            h = Instance.new("Highlight")
            h.Name = "H"; h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.FillTransparency = 0.8; h.OutlineTransparency = 0.3
            h.Parent = player.Character
        end
        h.Adornee = player.Character
        h.FillColor = color; h.OutlineColor = color; h.Enabled = true
    else
        if h then h.Enabled = false end
    end

    -- mask display (killer)
    if espPlayer and isKillerPlayer and string.match(tostring(selectedKillerAttr or ""):lower(), "masked") and rawMask then
        local searchMask = tostring(rawMask):lower()
        local hasMask = false
        for key, name in pairs(MaskNames) do
            if key:lower() == searchMask then
                hasMask = true
                local maskBB = rootPart:FindFirstChild("MaskHook")
                if not maskBB then
                    maskBB = CreateBillboardTag(name, MaskColors[key] or Color3.new(1,1,1), UDim2.new(0, 100, 0, 20), 12)
                    maskBB.Name = "MaskHook"; maskBB.StudsOffset = Vector3.new(0, 3, 0)
                    maskBB.Adornee = rootPart; maskBB.Parent = rootPart
                else
                    local lbl = maskBB:FindFirstChild("BitchHook") or maskBB:FindFirstChildOfClass("TextLabel")
                    if lbl then lbl.Text = name; lbl.TextColor3 = MaskColors[key] or Color3.new(1,1,1) end
                end
                break
            end
        end
        if not hasMask then
            local mb = rootPart:FindFirstChild("MaskHook") if mb then mb:Destroy() end
        end
    else
        local mb = rootPart:FindFirstChild("MaskHook") if mb then mb:Destroy() end
    end

    if not espPlayer or not IndicatorGui or not IndicatorGui.Parent then
        if IndicatorGui then
            for _, n in ipairs({player.Name.."_Chased", player.Name.."_Killer"}) do
                local obj = IndicatorGui:FindFirstChild(n) if obj then obj:Destroy() end
            end
        end
        return
    end

    local chasedLabel2D = IndicatorGui:FindFirstChild(player.Name .. "_Chased")
    if isChased then
        if not chasedLabel2D then
            chasedLabel2D = Instance.new("TextLabel", IndicatorGui)
            chasedLabel2D.Name = player.Name .. "_Chased"
            chasedLabel2D.BackgroundTransparency = 1
            chasedLabel2D.Font = FONT_HEAD; chasedLabel2D.TextSize = 24
            chasedLabel2D.TextStrokeTransparency = 0; chasedLabel2D.AnchorPoint = Vector2.new(0.5, 0.5)
        end
        chasedLabel2D.Text = "!!"; chasedLabel2D.TextColor3 = color
        local screenPos, onScreen = workspace.CurrentCamera:WorldToScreenPoint(rootPart.Position)
        if onScreen then
            chasedLabel2D.Visible = false
        else
            chasedLabel2D.Visible = true
            local vc = workspace.CurrentCamera.ViewportSize / 2
            local dir = Vector2.new(screenPos.X, screenPos.Y) - vc
            if screenPos.Z < 0 then dir = -dir end
            local ms = math.max(math.abs(dir.X) / (vc.X - 30), math.abs(dir.Y) / (vc.Y - 30))
            chasedLabel2D.Position = UDim2.new(0, vc.X + dir.X / (ms == 0 and 1 or ms), 0, vc.Y + dir.Y / (ms == 0 and 1 or ms))
        end
    else
        if chasedLabel2D then chasedLabel2D:Destroy() end
    end

    local killerLabel2D = IndicatorGui:FindFirstChild(player.Name .. "_Killer")
    if isKillerPlayer then
        if not killerLabel2D then
            killerLabel2D = Instance.new("TextLabel", IndicatorGui)
            killerLabel2D.Name = player.Name .. "_Killer"
            killerLabel2D.BackgroundTransparency = 1
            killerLabel2D.Font = FONT_HEAD; killerLabel2D.TextSize = 20
            killerLabel2D.TextStrokeTransparency = 0; killerLabel2D.Size = UDim2.new(0, 40, 0, 40)
            killerLabel2D.AnchorPoint = Vector2.new(0.5, 0.5)
        end
        killerLabel2D.Text = "▲"; killerLabel2D.TextColor3 = color
        local screenPos, onScreen = workspace.CurrentCamera:WorldToScreenPoint(rootPart.Position)
        if not onScreen then
            killerLabel2D.Visible = true
            local vc = workspace.CurrentCamera.ViewportSize / 2
            local dir = Vector2.new(screenPos.X, screenPos.Y) - vc
            if screenPos.Z < 0 then dir = -dir end
            local ms = math.max(math.abs(dir.X) / (vc.X - 30), math.abs(dir.Y) / (vc.Y - 30))
            killerLabel2D.Position = UDim2.new(0, vc.X + dir.X / (ms == 0 and 1 or ms), 0, vc.Y + dir.Y / (ms == 0 and 1 or ms))
        else
            killerLabel2D.Visible = false
        end
    elseif killerLabel2D then
        killerLabel2D:Destroy()
    end
end

-- map auto-refresh
_trackConn(workspace.ChildAdded:Connect(function(c)
    if c.Name == "Map" then task.wait(1); RefreshObjectESP() end
end))

_trackConn(LocalPlayer.CharacterAdded:Connect(function()
    SetupIndicatorGui()
    task.wait(1); RefreshObjectESP()
    if HeartbeatConnection then HeartbeatConnection:Disconnect() end
    if VisibilityConnection then VisibilityConnection:Disconnect() end
    task.wait(0)
    if InitializeAutobuy then InitializeAutobuy() end
end))

_trackConn(Players.PlayerRemoving:Connect(function(p)
    clearAnimationArrowLine(p)
    animationArrowStates[p] = nil
    pistolVelocityCache[p] = nil
    if not IndicatorGui then return end
    for _, n in ipairs({p.Name.."_Chased", p.Name.."_Killer"}) do
        local obj = IndicatorGui:FindFirstChild(n) if obj then obj:Destroy() end
    end
end))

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

InitializeAutobuy = function()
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
                wasInGoal = false
                return
            end
            if not line.Parent or not goal.Parent then return end
            local lr = line.Rotation % 360
            local gr = goal.Rotation % 360
            local gs = (gr + 104) % 360
            local ge = (gr + 114) % 360
            local inGoal = (gs > ge and (lr >= gs or lr <= ge))
                or (lr >= gs and lr <= ge)
            if inGoal and not wasInGoal then
                wasInGoal = true
                TriggerMobileButton()
            elseif not inGoal then
                wasInGoal = false
            end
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
            if currentFOV >= normalFOV - 1 then
                aimZoomActive = false
            else
                CrosshairGUI.Visible = crosshairEnabled and not isMobile
                return
            end
        end

        if currentFOV < normalFOV - 2 then
            aimZoomActive = true
        elseif fovEnabled then
            if math.abs(currentFOV - targetFOV) > 0.05 then
                Camera.FieldOfView = targetFOV
            end
        else
            defaultFOV = currentFOV
        end
    end
    CrosshairGUI.Visible = crosshairEnabled and not isMobile
end)

_MainHBConnection = RunService.Heartbeat:Connect(function()
    if not ScriptRunning then return end
    local now = tick()
    if now - LastUpdateTick < 0.05 then return end
    LastUpdateTick = now

    if now - LastESPRefresh > 5 then
        LastESPRefresh = now
        RefreshObjectESP()
    end
    if fullBrightEnabled and now - LastFullBrightApply >= 0.5 then
        LastFullBrightApply = now
        applyFullBright(true)
    end

    local myChar  = LocalPlayer.Character
    local myRoot  = myChar and myChar:FindFirstChild("HumanoidRootPart")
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
        local warnGui = myRoot:FindFirstChild("KillerWarn")
        if espPlayer and killerNearby then
            if not warnGui then
                local bb = Instance.new("BillboardGui")
                bb.Name = "KillerWarn"; bb.AlwaysOnTop = true
                bb.Size = UDim2.new(0, 50, 0, 50); bb.StudsOffset = Vector3.new(0, 4, 0)
                bb.Adornee = myRoot; bb.Parent = myRoot
                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 1
                lbl.Text = "!"; lbl.TextColor3 = Color3.fromRGB(255, 0, 0)
                lbl.TextStrokeTransparency = 0; lbl.Font = FONT_HEAD
                lbl.TextSize = 40; lbl.Parent = bb
            end
        elseif warnGui then
            warnGui:Destroy()
        end
    end

    for i = #ActiveGenerators, 1, -1 do
        local g = ActiveGenerators[i]
        if g and g.Parent then
            if updateGeneratorProgress(g) then table.remove(ActiveGenerators, i) end
        else
            table.remove(ActiveGenerators, i)
        end
    end
end)

-- ========================
-- INPUT (desktop)
-- ========================
_trackConn(UserInputService.InputBegan:Connect(function(input, processed)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isMouseDown = true
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        isRightMouseDown = true
    end
end))

_trackConn(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isMouseDown = false
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        isRightMouseDown = false
    end
end))

-- ========================
-- VARIABLE BINDINGS (menu-independent get/set for every saved option)
-- ========================
local Bind = {}

local function bindVar(key, get, set)
    Bind[key] = { get = get, set = set }
end

local function hideAllPlayerHighlights()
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

bindVar("espPlayer", function() return espPlayer end, function(v)
    espPlayer = v == true
    saveAll()
    if espPlayer then
        scanTraps(); scanSCPs(); setSCPEnabled(true); setAllTrapEnabled(true)
    else
        setAllTrapEnabled(false); setSCPEnabled(false); hideAllPlayerHighlights()
    end
end)
bindVar("arrowVeilEnabled", function() return arrowVeilEnabled end, function(v)
    arrowVeilEnabled = v == true
    if not arrowVeilEnabled then clearAllAnimationArrowLines() end
    saveAll()
end)
bindVar("espPallet", function() return espPallet end, function(v) espPallet = v == true; saveAll() end)
bindVar("espWindow", function() return espWindow end, function(v) espWindow = v == true; saveAll() end)
bindVar("espHook", function() return espHook end, function(v) espHook = v == true; saveAll() end)
bindVar("espGenerator", function() return espGenerator end, function(v) espGenerator = v == true; saveAll() end)
bindVar("espGate", function() return espGate end, function(v) espGate = v == true; saveAll() end)
bindVar("fovEnabled", function() return fovEnabled end, function(v)
    fovEnabled = v == true
    if not fovEnabled and not aimZoomActive then
        pcall(function() Camera.FieldOfView = defaultFOV end)
    end
    saveAll()
end)
bindVar("targetFOV", function() return targetFOV end, function(v)
    targetFOV = tonumber(v) or 100
    saveAll()
end)
bindVar("crosshairEnabled", function() return crosshairEnabled end, function(v) crosshairEnabled = v == true; saveAll() end)
bindVar("fullBrightEnabled", function() return fullBrightEnabled end, function(v)
    fullBrightEnabled = v == true
    applyFullBright(fullBrightEnabled)
    saveAll()
end)
bindVar("skillcheckEnabled", function() return skillcheckEnabled end, function(v) skillcheckEnabled = v == true; saveAll() end)
bindVar("skillcheckNotPerfectEnabled", function() return skillcheckNotPerfectEnabled end, function(v) skillcheckNotPerfectEnabled = v == true; saveAll() end)

bindVar("pistolSilentAim", function() return pistolSilentAim end, function(v)
    pistolSilentAim = v == true
    if pistolSilentAim then installTofHook() else setPistolLaserVisible(false) end
    saveAll()
end)
bindVar("pistolPredict", function() return pistolPredict end, function(v) pistolPredict = v == true; saveAll() end)
bindVar("pistolBlockKnocked", function() return pistolBlockKnocked end, function(v) pistolBlockKnocked = v == true; saveAll() end)
bindVar("pistolLockAim", function() return pistolLockAim end, function(v) pistolLockAim = v == true; saveAll() end)
bindVar("pistolWallcheck", function() return pistolWallcheck end, function(v) pistolWallcheck = v == true; saveAll() end)
bindVar("pistolLaser", function() return pistolLaserEnabled end, function(v)
    pistolLaserEnabled = v == true
    if not pistolLaserEnabled then setPistolLaserVisible(false) end
    saveAll()
end)
bindVar("pistolFlashSilent", function() return pistolFlashSilent end, function(v)
    pistolFlashSilent = v == true
    if not pistolFlashSilent then pistolFlashHeld = false end
    saveAll()
end)
bindVar("pistolFlashHeadOffset", function() return pistolFlashHeadOffset end, function(v)
    pistolFlashHeadOffset = tonumber(v) or 1.5
    saveAll()
end)

-- ========================
-- MENU SPEC (one definition, built by the library or by the native fallback)
-- ========================
local uiHandles = {}     -- key -> function(value) that refreshes the control
local statusLabel = nil  -- library label handle, if any

local function doReset()
    suspendSave = true
    for key, default in pairs(defaultConfig) do
        local b = Bind[key]
        if b then pcall(b.set, default) end
    end
    suspendSave = false
    pcall(clearAllAnimationArrowLines)
    if clearPistolLaser then pcall(clearPistolLaser) end
    pistolAimHeld, pistolFlashHeld = false, false
    for obj in pairs(trapHighlights) do removeTrapHighlight(obj) end
    setSCPEnabled(false)
    for obj, h in pairs(scpHighlights) do
        pcall(function() h:Destroy() end)
        scpHighlights[obj] = nil
    end
    saveAll()
    for key, refresh in pairs(uiHandles) do
        local b = Bind[key]
        if b then pcall(refresh, b.get()) end
    end
    if statusLabel then
        pcall(function() statusLabel:SetText("CONFIG DIRESET") end)
        task.delay(2, function()
            if statusLabel and ScriptRunning then
                pcall(function() statusLabel:SetText("CONFIG TERSIMPAN OTOMATIS") end)
            end
        end)
    end
end

local MENU_HINT = isMobile
    and "Gunakan tombol melayang untuk membuka atau menyembunyikan menu."
    or "Gunakan Right Control untuk menyembunyikan atau menampilkan menu."

local MENU = {
    { tab = "SURVIVOR", icon = "star", desc = "Fitur Survivor", groups = {
        { name = "SKILLCHECK", icon = "star", side = "Left", items = {
            { kind = "label", text = "Fitur otomatis saat skillcheck muncul." },
            { kind = "toggle", id = "HangmaSkillcheckPerfect", key = "skillcheckEnabled", text = "Skillcheck Sempurna" },
            { kind = "toggle", id = "HangmaSkillcheckAutoGen", key = "skillcheckNotPerfectEnabled", text = "Auto Gen (Not Perfect)" },
        } },
    } },
    { tab = "ESP", icon = "eye", desc = "Player dan objek", groups = {
        { name = "ESP PLAYER", icon = "eye", side = "Left", items = {
            { kind = "label", text = "Trap dan SCP ESP otomatis bersama Player ESP." },
            { kind = "toggle", id = "HangmaEspPlayer", key = "espPlayer", text = "Player + Trap + SCP Highlight" },
            { kind = "toggle", id = "HangmaArrowVeil", key = "arrowVeilEnabled", text = "Arah Veil/Hidden" },
        } },
        { name = "ESP OBJEK", icon = "mushroom", side = "Left", items = {
            { kind = "toggle", id = "HangmaEspPallet", key = "espPallet", text = "Pallet" },
            { kind = "toggle", id = "HangmaEspWindow", key = "espWindow", text = "Window" },
            { kind = "toggle", id = "HangmaEspHook", key = "espHook", text = "Hook" },
            { kind = "toggle", id = "HangmaEspGenerator", key = "espGenerator", text = "Generator" },
            { kind = "toggle", id = "HangmaEspGate", key = "espGate", text = "Gate" },
        } },
        { name = "TAMPILAN", icon = "eye", side = "Right", items = {
            { kind = "toggle", id = "HangmaFov", key = "fovEnabled", text = "Pengubah FOV" },
            { kind = "input", id = "HangmaTargetFov", key = "targetFOV", text = "Target FOV", desc = "Masukkan nilai FOV numerik." },
            { kind = "toggle", id = "HangmaCrosshair", key = "crosshairEnabled", text = "Custom Crosshair" },
        } },
        { name = "PENCAHAYAAN", icon = "star", side = "Right", items = {
            { kind = "toggle", id = "HangmaFullBright", key = "fullBrightEnabled", text = "Full Bright" },
        } },
    } },
    { tab = "AIM", icon = "crosshair", desc = "Silent Aim dan kontrol ToF", groups = {
        { name = "Silent Aim (Pistol)", icon = "crosshair", side = "Left", items = {
            { kind = "label", text = "Silent Aim hanya membelokkan tembakan game, tidak menembak sendiri." },
            { kind = "toggle", id = "HangmaPistolSilentAim", key = "pistolSilentAim", text = "Silent Aim Twist of Fate" },
            { kind = "toggle", id = "HangmaPistolPredict", key = "pistolPredict", text = "Predict Aim ToF" },
            { kind = "toggle", id = "HangmaPistolBlockKnocked", key = "pistolBlockKnocked", text = "Block aim Knocked" },
            { kind = "toggle", id = "HangmaPistolLockAim", key = "pistolLockAim", text = "Lock Aim (Twist of Fate)" },
            { kind = "toggle", id = "HangmaPistolWallcheck", key = "pistolWallcheck", text = "Wallcheck" },
            { kind = "toggle", id = "HangmaPistolLaser", key = "pistolLaser", text = "Enable Laser Effect" },
            { kind = "toggle", id = "HangmaPistolFlashSilent", key = "pistolFlashSilent", text = "Silent Aim Flashlight" },
            { kind = "slider", id = "HangmaPistolFlashHeadOffset", key = "pistolFlashHeadOffset", text = "FlashHeadOffset", min = 0, max = 15, rounding = 1 },
        } },
    } },
    { tab = "LAINNYA", icon = "gear", desc = "Pengaturan dan kontrol skrip", groups = {
        { name = "KONTROL MENU", icon = "gear", side = "Left", items = {
            { kind = "paragraph", title = "CUKY PUQY", text = MENU_HINT },
            { kind = "label", text = "CONFIG TERSIMPAN OTOMATIS", ref = "status" },
        } },
        { name = "ACTIONS", icon = "gear", side = "Right", items = {
            { kind = "button", text = "RESET CONFIG", style = "Warning", func = doReset },
            { kind = "button", text = "UNLOAD SCRIPT", style = "Danger", func = _doUnload },
        } },
    } },
}

-- ========================
-- MENU BUILDER 1: Mario Hub UI library
-- ========================
local function guiRoots()
    local roots = {}
    if type(gethui) == "function" then
        local ok, hidden = pcall(gethui)
        if ok and typeof(hidden) == "Instance" then table.insert(roots, hidden) end
    end
    table.insert(roots, CoreGui)
    table.insert(roots, PlayerGui)
    return roots
end

local OWN_GUI_NAMES = { CUKY_PUQY_GUI = true, ChasedInds = true, HANGMA_FALLBACK_MENU = true }

local function snapshotGuis()
    local set = {}
    for _, root in ipairs(guiRoots()) do
        pcall(function()
            for _, child in ipairs(root:GetChildren()) do
                if child:IsA("ScreenGui") then set[child] = true end
            end
        end)
    end
    return set
end

local function newForeignGuiAppeared(before)
    for _, root in ipairs(guiRoots()) do
        local found = false
        pcall(function()
            for _, child in ipairs(root:GetChildren()) do
                if child:IsA("ScreenGui") and not before[child] and not OWN_GUI_NAMES[child.Name] then
                    found = true
                end
            end
        end)
        if found then return true end
    end
    return false
end

local function loadLibrary()
    local ok, result = pcall(function()
        local source = game:HttpGet(UI_SOURCE_URL)
        local chunk, compileError = loadstring(source)
        if not chunk then error("loadstring failed: " .. tostring(compileError), 0) end
        return chunk()
    end)
    if not ok then
        warn("[HANGMA] UI library failed to load: " .. tostring(result))
        return nil
    end
    if type(result) ~= "table" then
        warn("[HANGMA] UI library returned " .. typeof(result) .. " instead of a table.")
        return nil
    end
    if type(result.CreateWindow) ~= "function" then
        local keys = {}
        for k in pairs(result) do table.insert(keys, tostring(k)) end
        warn("[HANGMA] UI library table has no CreateWindow. Keys: " .. table.concat(keys, ", "))
        return nil
    end
    return result
end

local function buildLibraryMenu(lib)
    local okWindow, window = pcall(function()
        return lib:CreateWindow({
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
    end)
    if not okWindow or window == nil then
        warn("[HANGMA] CreateWindow failed: " .. tostring(window))
        return false
    end
    print("[HANGMA] UI window created")

    pcall(function()
        window.SetMinimized = function(self, minimized)
            self:SetVisible(not minimized)
        end
    end)

    local failures, built = 0, 0
    for _, tabSpec in ipairs(MENU) do
        local okTab, tab = pcall(function()
            return window:AddTab(tabSpec.tab, tabSpec.icon, tabSpec.desc)
        end)
        if not okTab or tab == nil then
            warn("[HANGMA] AddTab(" .. tabSpec.tab .. ") failed: " .. tostring(tab))
            failures += 1
        else
            for _, groupSpec in ipairs(tabSpec.groups) do
                local okGroup, group = pcall(function()
                    return tab["Add" .. groupSpec.side .. "Groupbox"](tab, groupSpec.name, groupSpec.icon)
                end)
                if not okGroup or group == nil then
                    warn("[HANGMA] Groupbox " .. groupSpec.name .. " failed: " .. tostring(group))
                    failures += 1
                else
                    for _, item in ipairs(groupSpec.items) do
                        local okItem, errItem = pcall(function()
                            if item.kind == "label" then
                                local lbl = group:AddLabel(item.text)
                                if item.ref == "status" then statusLabel = lbl end
                            elseif item.kind == "paragraph" then
                                group:AddParagraph({ Title = item.title, Content = item.text })
                            elseif item.kind == "toggle" then
                                local handle = group:AddToggle(item.id, {
                                    Text = item.text,
                                    Default = Bind[item.key].get(),
                                    Callback = function(v) Bind[item.key].set(v) end,
                                })
                                uiHandles[item.key] = function(v) handle:SetValue(v) end
                            elseif item.kind == "input" then
                                local handle = group:AddInput(item.id, {
                                    Text = item.text,
                                    Description = item.desc,
                                    Default = tostring(Bind[item.key].get()),
                                    Numeric = true,
                                    Finished = true,
                                    Callback = function(txt) Bind[item.key].set(txt) end,
                                })
                                uiHandles[item.key] = function(v) handle:SetValue(tostring(v)) end
                            elseif item.kind == "slider" then
                                local handle = group:AddSlider(item.id, {
                                    Text = item.text,
                                    Min = item.min,
                                    Max = item.max,
                                    Default = Bind[item.key].get(),
                                    Rounding = item.rounding or 0,
                                    Callback = function(v) Bind[item.key].set(v) end,
                                })
                                uiHandles[item.key] = function(v) handle:SetValue(v) end
                            elseif item.kind == "button" then
                                group:AddButton({ Text = item.text, Style = item.style, Func = item.func })
                            end
                        end)
                        if okItem then
                            built += 1
                        else
                            failures += 1
                            warn("[HANGMA] UI item '" .. tostring(item.id or item.text or item.kind) .. "' failed: " .. tostring(errItem))
                        end
                    end
                end
            end
        end
    end
    print(("[HANGMA] UI built: %d controls ok, %d failed"):format(built, failures))
    UI = lib
    return built > 0
end

-- ========================
-- MENU BUILDER 2: native fallback (used only if the library gives nothing)
-- ========================
local function buildFallbackMenu()
    if FallbackGui and FallbackGui.Parent then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "HANGMA_FALLBACK_MENU"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 1000
    gui.IgnoreGuiInset = true
    gui.Parent = guiParent()
    FallbackGui = gui

    local main = Instance.new("Frame")
    main.Size = UDim2.fromOffset(300, 400)
    main.Position = UDim2.new(0.5, -150, 0.5, -200)
    main.BackgroundColor3 = Color3.fromRGB(28, 29, 36)
    main.BorderSizePixel = 0
    main.Parent = gui
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 28)
    title.BackgroundColor3 = Color3.fromRGB(17, 18, 24)
    title.BorderSizePixel = 0
    title.Text = "CUKY PUQY (fallback menu)"
    title.TextColor3 = Color3.fromRGB(236, 234, 244)
    title.Font = Enum.Font.GothamMedium
    title.TextSize = 14
    title.Parent = main
    Instance.new("UICorner", title).CornerRadius = UDim.new(0, 8)

    local dragging, dragStart, startPos = false, nil, nil
    _trackConn(title.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, main.Position
        end
    end))
    _trackConn(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    _trackConn(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))

    local scroll = Instance.new("ScrollingFrame")
    scroll.Position = UDim2.fromOffset(0, 32)
    scroll.Size = UDim2.new(1, 0, 1, -32)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 5
    scroll.CanvasSize = UDim2.new()
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = main
    local list = Instance.new("UIListLayout")
    list.Padding = UDim.new(0, 4)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = scroll
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 4), UDim.new(0, 8)
    pad.Parent = scroll

    local order = 0
    local function nextOrder() order += 1; return order end

    local function makeText(text, height, color)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 0, height)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.TextColor3 = color or Color3.fromRGB(170, 168, 184)
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 12
        lbl.TextWrapped = true
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.LayoutOrder = nextOrder()
        lbl.Parent = scroll
        return lbl
    end

    local function makeButton(text, color)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 28)
        btn.BackgroundColor3 = color or Color3.fromRGB(53, 55, 67)
        btn.BorderSizePixel = 0
        btn.Text = text
        btn.TextColor3 = Color3.fromRGB(236, 234, 244)
        btn.Font = Enum.Font.GothamMedium
        btn.TextSize = 13
        btn.AutoButtonColor = true
        btn.LayoutOrder = nextOrder()
        btn.Parent = scroll
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        return btn
    end

    local function makeBox(item)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundTransparency = 1
        row.LayoutOrder = nextOrder()
        row.Parent = scroll
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(0.6, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = item.text
        lbl.TextColor3 = Color3.fromRGB(236, 234, 244)
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = row
        local box = Instance.new("TextBox")
        box.Position = UDim2.new(0.62, 0, 0, 0)
        box.Size = UDim2.new(0.38, 0, 1, 0)
        box.BackgroundColor3 = Color3.fromRGB(53, 55, 67)
        box.BorderSizePixel = 0
        box.TextColor3 = Color3.fromRGB(236, 234, 244)
        box.Font = Enum.Font.Gotham
        box.TextSize = 13
        box.ClearTextOnFocus = false
        box.Parent = row
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
        local function refresh() box.Text = tostring(Bind[item.key].get()) end
        _trackConn(box.FocusLost:Connect(function()
            local n = tonumber(box.Text)
            if n then
                if item.min then n = math.max(item.min, n) end
                if item.max then n = math.min(item.max, n) end
                Bind[item.key].set(n)
            end
            refresh()
        end))
        refresh()
        uiHandles[item.key] = refresh
    end

    for _, tabSpec in ipairs(MENU) do
        for _, groupSpec in ipairs(tabSpec.groups) do
            makeText("— " .. tabSpec.tab .. " / " .. groupSpec.name .. " —", 18, Color3.fromRGB(224, 88, 76))
            for _, item in ipairs(groupSpec.items) do
                if item.kind == "label" then
                    local lbl = makeText(item.text, 30)
                    if item.ref == "status" then
                        statusLabel = { SetText = function(_, t) lbl.Text = t end }
                    end
                elseif item.kind == "paragraph" then
                    makeText(item.text, 30)
                elseif item.kind == "toggle" then
                    local btn = makeButton(item.text)
                    local function refresh()
                        local v = Bind[item.key].get()
                        btn.Text = (v and "[ON]  " or "[OFF] ") .. item.text
                        btn.BackgroundColor3 = v and Color3.fromRGB(66, 120, 74) or Color3.fromRGB(53, 55, 67)
                    end
                    _trackConn(btn.Activated:Connect(function()
                        Bind[item.key].set(not Bind[item.key].get())
                        refresh()
                    end))
                    refresh()
                    uiHandles[item.key] = refresh
                elseif item.kind == "input" or item.kind == "slider" then
                    makeBox(item)
                elseif item.kind == "button" then
                    local color = item.style == "Danger" and Color3.fromRGB(160, 52, 44)
                        or item.style == "Warning" and Color3.fromRGB(186, 140, 40) or nil
                    local btn = makeButton(item.text, color)
                    _trackConn(btn.Activated:Connect(function() item.func() end))
                end
            end
        end
    end

    local function toggleMenu() main.Visible = not main.Visible end
    _trackConn(UserInputService.InputBegan:Connect(function(input, processed)
        if not processed and input.KeyCode == Enum.KeyCode.RightControl then toggleMenu() end
    end))
    local float = Instance.new("TextButton")
    float.Size = UDim2.fromOffset(44, 44)
    float.Position = UDim2.fromOffset(10, 70)
    float.BackgroundColor3 = Color3.fromRGB(224, 88, 76)
    float.BorderSizePixel = 0
    float.Text = "CP"
    float.TextColor3 = Color3.new(1, 1, 1)
    float.Font = Enum.Font.GothamBold
    float.TextSize = 14
    float.Parent = gui
    Instance.new("UICorner", float).CornerRadius = UDim.new(1, 0)
    _trackConn(float.Activated:Connect(toggleMenu))
    print("[HANGMA] Fallback menu active (RightControl or the CP button toggles it).")
end

-- ========================
-- INIT
-- ========================
SetupIndicatorGui()
RefreshObjectESP()
if espPlayer then scanTraps(); scanSCPs(); setSCPEnabled(true) end
InitializeAutobuy()
startPistolModule()   -- ToF logic is live here, before and independent of any menu

task.spawn(function()
    local before = snapshotGuis()
    local lib = loadLibrary()
    local built = lib and buildLibraryMenu(lib) or false
    if not ScriptRunning then return end
    if built then
        task.wait(1.5)
        if ScriptRunning and not newForeignGuiAppeared(before) then
            warn("[HANGMA] The UI library reported success but no new ScreenGui appeared; opening the fallback menu.")
            built = false
        end
    end
    if not built and ScriptRunning then
        buildFallbackMenu()
    end
end)
print("[HANGMA] Loaded. ToF silent aim is menu-independent; set _G.HANGMA_TOF_DEBUG = true to log the game's shot args.")
