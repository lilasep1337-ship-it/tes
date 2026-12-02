--[[
    By cuqy puky
    Mobile + Delta Compatible
    FIX: Circle drag vs tap separation
    NEW: Auto Save/Load Config + ESP per kategori + ESP Trap (auto with Player)
]]

-- double-init guard
if _G.HANGMA_LOADED then
    warn("[HANGMA] Already loaded. Unload first.")
    return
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
    worldTimeOfDay          = 14,
    worldNoFog              = false,
    worldNoShadow           = false,
    worldLowGFX             = false,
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
local worldTimeOfDay              = tonumber(cfg.worldTimeOfDay) or 14
local worldNoFog                   = cfg.worldNoFog == true
local worldNoShadow                = cfg.worldNoShadow == true
local worldLowGFXEnabled           = cfg.worldLowGFX == true
local worldAtmosphereOriginals     = {}
local worldLowGFXSaved             = {}
local worldLowGFXSeen              = {}
local restoreWorldLowGFX           = nil

local pistolSilentAim = cfg.pistolSilentAim == true
local pistolPredict = cfg.pistolPredict == true
local pistolBlockKnocked = cfg.pistolBlockKnocked == true
local pistolBlockBullets = cfg.pistolBlockBullets == true
local pistolLockAim = cfg.pistolLockAim == true
local pistolWallcheck = cfg.pistolWallcheck == true
local pistolLaserEnabled = cfg.pistolLaser ~= false
local pistolFlashSilent = cfg.pistolFlashSilent == true
local pistolFlashHeadOffset = tonumber(cfg.pistolFlashHeadOffset) or 1.5
local pistolAimHeld, pistolFlashHeld = false, false
local pistolLaserPart, pistolBlockHookState = nil, nil
local pistolBlockHookFailed = false
local clearPistolLaser = nil
local pistolSilentOption, pistolPredictOption, pistolKnockedOption = nil, nil, nil
local pistolBlockBulletOption, pistolLockOption, pistolWallcheckOption = nil, nil, nil
local pistolLaserOption, pistolFlashOption, pistolOffsetOption = nil, nil, nil

-- Snapshot only the Lighting properties this feature changes. This lets the
-- toggle and unload path restore the values that were present when the script started.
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
pcall(function()
    originalLighting.FogStart = Lighting.FogStart
    originalLighting.FogColor = Lighting.FogColor
end)

local function captureWorldAtmosphere(atmosphere)
    if not atmosphere or worldAtmosphereOriginals[atmosphere] then return end
    local ok, values = pcall(function()
        return {
            Density = atmosphere.Density,
            Offset = atmosphere.Offset,
            Glare = atmosphere.Glare,
            Haze = atmosphere.Haze,
        }
    end)
    if ok then worldAtmosphereOriginals[atmosphere] = values end
end
for _, child in ipairs(Lighting:GetChildren()) do
    if child:IsA("Atmosphere") then captureWorldAtmosphere(child) end
end

local function applyFullBright(enabled)
    fullBrightEnabled = enabled == true
    for property, brightValue in pairs(fullBrightValues) do
        local value = fullBrightEnabled and brightValue or originalLighting[property]
        if property == "ClockTime" then
            value = fullBrightEnabled and worldTimeOfDay or originalLighting[property]
        elseif property == "FogEnd" then
            value = (fullBrightEnabled or worldNoFog) and 100000 or originalLighting[property]
        elseif property == "GlobalShadows" then
            value = (fullBrightEnabled or worldNoShadow) and false or originalLighting[property]
            if fullBrightEnabled or worldNoShadow then value = false end
        end
        if value ~= nil then pcall(function() Lighting[property] = value end) end
    end
    if originalLighting.FogStart ~= nil then
        pcall(function() Lighting.FogStart = worldNoFog and 0 or originalLighting.FogStart end)
    end
    if originalLighting.FogColor ~= nil then
        pcall(function() Lighting.FogColor = worldNoFog and Color3.fromRGB(255, 255, 255) or originalLighting.FogColor end)
    end
    for atmosphere, saved in pairs(worldAtmosphereOriginals) do
        if atmosphere and atmosphere.Parent then
            pcall(function()
                atmosphere.Density = worldNoFog and 0 or saved.Density
                atmosphere.Offset = worldNoFog and 0 or saved.Offset
                atmosphere.Glare = worldNoFog and 0 or saved.Glare
                atmosphere.Haze = worldNoFog and 0 or saved.Haze
            end)
        end
    end
end

if fullBrightEnabled or worldNoFog or worldNoShadow then
    applyFullBright(fullBrightEnabled)
end

local isMouseDown      = false
local isRightMouseDown = false
local hideMenuKey      = Enum.KeyCode.RightControl
local targetFOV        = cfg.targetFOV or 100
local defaultFOV       = Camera.FieldOfView
local aimZoomActive    = false

local function saveAll()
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
        worldTimeOfDay          = worldTimeOfDay,
        worldNoFog              = worldNoFog,
        worldNoShadow           = worldNoShadow,
        worldLowGFX             = worldLowGFXEnabled,
        skillcheckEnabled           = skillcheckEnabled,
        skillcheckNotPerfectEnabled = skillcheckNotPerfectEnabled,
        targetFOV               = targetFOV,
        pistolSilentAim         = pistolSilentAim,
        pistolPredict           = pistolPredict,
        pistolBlockKnocked      = pistolBlockKnocked,
        pistolBlockBullets      = pistolBlockBullets,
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

local SPEAR_PART_NAME_HINTS = { "spear", "trident", "lance", "javelin", "fork", "weapon", "hiddenweapon", "veilweapon" }
local RIG_BODY_PART_NAMES = {
    ["humanoidrootpart"] = true, ["head"] = true, ["torso"] = true,
    ["uppertorso"] = true, ["lowertorso"] = true,
    ["left arm"] = true, ["right arm"] = true, ["left leg"] = true, ["right leg"] = true,
    ["leftupperarm"] = true, ["rightupperarm"] = true,
    ["leftlowerarm"] = true, ["rightlowerarm"] = true,
    ["lefthand"] = true, ["righthand"] = true,
    ["leftupperleg"] = true, ["rightupperleg"] = true,
    ["leftlowerleg"] = true, ["rightlowerleg"] = true,
    ["leftfoot"] = true, ["rightfoot"] = true,
}
local spearPartsCache = setmetatable({}, { __mode = "k" })

local function partHasSpearAncestor(part, character)
    local node = part
    while node and node ~= character do
        local name = string.lower(node.Name)
        for _, hint in ipairs(SPEAR_PART_NAME_HINTS) do
            if string.find(name, hint, 1, true) then return true end
        end
        node = node.Parent
    end
    return false
end

local function partHasToolAncestor(part, character)
    local node = part
    while node and node ~= character do
        if node:IsA("Tool") then return true end
        node = node.Parent
    end
    return false
end

local function isLongThinPartNearHand(part, character)
    local dimensions = { part.Size.X, part.Size.Y, part.Size.Z }
    table.sort(dimensions)
    if dimensions[3] < 3.2 or dimensions[3] / math.max(dimensions[1], 0.1) < 3 then
        return false
    end
    local hand = character:FindFirstChild("RightHand")
        or character:FindFirstChild("Right Arm")
        or character:FindFirstChild("RightLowerArm")
    return hand and (part.Position - hand.Position).Magnitude <= 8 or false
end

local function findSpearParts(character)
    local now = tick()
    local cached = spearPartsCache[character]
    if cached and now < cached.expiresAt then
        return cached.parts
    end

    local parts = {}
    for _, obj in ipairs(character:GetDescendants()) do
        if obj:IsA("BasePart") and not RIG_BODY_PART_NAMES[string.lower(obj.Name)] then
            if partHasSpearAncestor(obj, character)
                or partHasToolAncestor(obj, character)
                or isLongThinPartNearHand(obj, character) then
                table.insert(parts, obj)
            end
        end
    end
    spearPartsCache[character] = { parts = parts, expiresAt = now + 0.5 }
    return parts
end

local function getLongAxis(part)
    local size = part.Size
    local dimensions = { size.X, size.Y, size.Z }
    table.sort(dimensions)
    if dimensions[3] / math.max(dimensions[1], 0.1) < 1.25 then
        return part.CFrame.LookVector
    end
    if size.X >= size.Y and size.X >= size.Z then
        return part.CFrame.RightVector
    elseif size.Y >= size.X and size.Y >= size.Z then
        return part.CFrame.UpVector
    end
    return part.CFrame.LookVector
end

local function orientWeaponVector(direction, character, root)
    if direction.Magnitude < 0.01 then return nil end
    direction = direction.Unit
    local reference = root.CFrame.LookVector
    if math.abs(direction:Dot(reference)) < 0.08 then
        local head = character:FindFirstChild("Head") or character:FindFirstChild("UpperTorso")
        if head then reference = head.CFrame.LookVector end
    end
    if direction:Dot(reference) < 0 then direction = -direction end
    return direction
end

local function getSpearHandleDirection(handle, character, root)
    local size = handle.Size
    local axis, halfLength
    if size.X >= size.Y and size.X >= size.Z then
        axis, halfLength = handle.CFrame.RightVector, size.X * 0.5
    elseif size.Y >= size.X and size.Y >= size.Z then
        axis, halfLength = handle.CFrame.UpVector, size.Y * 0.5
    else
        axis, halfLength = handle.CFrame.LookVector, size.Z * 0.5
    end

    local hand = character:FindFirstChild("RightHand")
        or character:FindFirstChild("Right Arm")
        or character:FindFirstChild("RightLowerArm")
    if hand then
        local positiveEnd = handle.Position + axis * halfLength
        local negativeEnd = handle.Position - axis * halfLength
        local positiveDistance = (positiveEnd - hand.Position).Magnitude
        local negativeDistance = (negativeEnd - hand.Position).Magnitude
        if math.abs(positiveDistance - negativeDistance) > 0.1 then
            -- On this rig, the visible spearhead is on the endpoint nearer the gripping hand.
            local tipEnd = positiveDistance < negativeDistance and positiveEnd or negativeEnd
            local direction = tipEnd - handle.Position
            if direction.Magnitude > 0.01 then return direction.Unit end
        end
    end
    return orientWeaponVector(axis, character, root)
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


local function _trackConn(c)
    if c then table.insert(_AllConnections, c) end
    return c
end

-- ESP state
local IndicatorGui      = nil
local ScreenGui, UI      = nil, nil
local ActiveGenerators  = {}
local LastUpdateTick    = 0
local LastESPRefresh    = 0
local LastFullBrightApply = 0

-- Trap and SCP ESP state
local trapHighlights    = {}
local scpHighlights     = {}

local function _doUnload()
    ScriptRunning = false
    pistolAimHeld, pistolFlashHeld = false, false
    local blockState = pistolBlockHookState or _G.HANGMA_TOF_BLOCK_HOOK
    if type(blockState) == "table" then
        blockState.enabled = false
        blockState.active = false
    end
    if clearPistolLaser then pcall(clearPistolLaser) end
    _G.HANGMA_TOF_CLEAR_LASER = nil
    worldNoFog, worldNoShadow, worldLowGFXEnabled = false, false, false
    if restoreWorldLowGFX then pcall(restoreWorldLowGFX) end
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
    pcall(function() if UI then UI:Unload(); UI = nil end end)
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


local function isOverFrame(frame)
    if not frame.Visible then return false end
    local mouse = UserInputService:GetMouseLocation()
    local pos   = frame.AbsolutePosition
    local size  = frame.AbsoluteSize
    return mouse.X >= pos.X and mouse.X <= pos.X + size.X
       and mouse.Y >= pos.Y and mouse.Y <= pos.Y + size.Y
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
    Trap      = Color3.fromRGB(255, 160, 40),   -- orange, sama dengan vdpc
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
-- TRAP DETECTION (dari vdpc)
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

-- Auto-detect trap and SCP models that appear after initial scan.
workspace.DescendantAdded:Connect(function(obj)
    if espPlayer and isTrapObject(obj) then
        task.wait(0.1)
        applyTrapHighlight(obj)
    end
    if espPlayer and isSCPObject(obj) then
        task.defer(function()
            if ScriptRunning and espPlayer and obj.Parent then applySCPHighlight(obj) end
        end)
    end
end)

workspace.DescendantRemoving:Connect(function(obj)
    if trapHighlights[obj] then removeTrapHighlight(obj) end
    if scpHighlights[obj] then scpHighlights[obj] = nil end
end)

-- ========================
-- UI LIBRARY + FEATURE CONTROLS
-- ========================
local UI_SOURCE_URL = "https://raw.githubusercontent.com/xDTaraZz/Roblox-Scripts/refs/heads/main/ui.lua"
local function getExecutorEnvironment()
    if type(getgenv) == "function" then
        local ok, env = pcall(getgenv)
        if ok and type(env) == "table" then return env end
    end
    return _G
end

local function fetchUISource(executorEnv)
    local httpError = "game:HttpGet is unavailable"
    local httpGetOk, httpGet = pcall(function() return game.HttpGet end)
    if httpGetOk and type(httpGet) == "function" then
        local ok, body = pcall(function() return game:HttpGet(UI_SOURCE_URL) end)
        if ok and type(body) == "string" and #body > 0 then return body end
        httpError = tostring(body)
    end

    local requestFn = executorEnv.request or executorEnv.http_request
    if type(requestFn) ~= "function" and type(executorEnv.syn) == "table" then
        requestFn = executorEnv.syn.request
    end
    if type(requestFn) == "function" then
        local ok, response = pcall(function()
            return requestFn({Url = UI_SOURCE_URL, Method = "GET"})
        end)
        if ok and type(response) == "table" then
            local body = response.Body or response.body
            if type(body) == "string" and #body > 0 then return body end
            httpError = "request returned no response body"
        else
            httpError = tostring(response)
        end
    end
    error("HTTP fetch gagal: " .. httpError, 0)
end

local function loadUILibrary()
    local executorEnv = getExecutorEnvironment()
    local source = fetchUISource(executorEnv)
    local compiler = executorEnv.loadstring or executorEnv.load or loadstring or load
    if type(compiler) ~= "function" then
        error("dynamic code loader tidak tersedia. Jalankan file ini melalui executor yang mendukung loadstring; LocalScript Roblox biasa tidak mendukungnya.", 0)
    end
    local chunk, compileError = compiler(source, "Hangma_UI_Library")
    if type(chunk) ~= "function" then
        error("compile UI library gagal: " .. tostring(compileError), 0)
    end
    local ok, result = pcall(chunk)
    if not ok then error("eksekusi UI library gagal: " .. tostring(result), 0) end
    if type(result) ~= "table" then
        error("UI library tidak mengembalikan tabel API (CreateWindow tidak tersedia)", 0)
    end
    return result
end

local uiOk, uiResult = pcall(loadUILibrary)
if not uiOk then
    _G.HANGMA_LOADED = nil
    error("[HANGMA] Gagal memuat UI library: " .. tostring(uiResult), 0)
end
UI = uiResult

if type(UI.CreateWindow) ~= "function" then
    _G.HANGMA_LOADED = nil
    error("[HANGMA] UI library termuat, tetapi API CreateWindow tidak ditemukan.", 0)
end
local windowOk, windowResult = pcall(function()
    return UI:CreateWindow({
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
if not windowOk then
    _G.HANGMA_LOADED = nil
    error("[HANGMA] UI:CreateWindow gagal di Delta: " .. tostring(windowResult), 0)
end
if type(windowResult) ~= "table" then
    _G.HANGMA_LOADED = nil
    error("[HANGMA] UI:CreateWindow tidak mengembalikan window API yang valid.", 0)
end
local window = windowResult

-- The library's minimize control normally collapses to a thin top bar.
-- Override that action to hide the entire window instead; the float button
-- or Right Control can reopen it.
window.SetMinimized = function(self, minimized)
    self:SetVisible(not minimized)
end

-- A separate, non-interactive overlay is kept for the crosshair and hidden
-- briefly while synthetic touch input is sent to the game's action button.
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

local survivorTab = window:AddTab("SURVIVOR", "star", "Fitur Survivor")
local skillGroup = survivorTab:AddLeftGroupbox("SKILLCHECK", "star")
skillGroup:AddLabel("Fitur otomatis saat skillcheck muncul.")
local skillPerfectOption = skillGroup:AddToggle("HangmaSkillcheckPerfect", {
    Text = "Skillcheck Sempurna",
    Default = cfg.skillcheckEnabled,
    Callback = function(v)
        skillcheckEnabled = v
        saveAll()
    end,
})
local skillAutoGenOption = skillGroup:AddToggle("HangmaSkillcheckAutoGen", {
    Text = "Auto Gen (Not Perfect)",
    Default = cfg.skillcheckNotPerfectEnabled,
    Callback = function(v)
        skillcheckNotPerfectEnabled = v
        saveAll()
    end,
})
local updateSkillcheckUI = function(v) skillPerfectOption:SetValue(v) end
local updateSkillcheckNotPerfectUI = function(v) skillAutoGenOption:SetValue(v) end

local espTab = window:AddTab("ESP", "eye", "Player dan objek")
local playerGroup = espTab:AddLeftGroupbox("ESP PLAYER", "eye")
playerGroup:AddLabel("Trap dan SCP ESP otomatis bersama Player ESP.")
local espPlayerOption = playerGroup:AddToggle("HangmaEspPlayer", {
    Text = "Player + Trap + SCP Highlight",
    Default = cfg.espPlayer,
    Callback = function(v)
        espPlayer = v
        saveAll()
        if v then
            scanTraps()
            scanSCPs()
            setSCPEnabled(true)
            setAllTrapEnabled(true)
        else
            setAllTrapEnabled(false)
            setSCPEnabled(false)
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
local arrowVeilOption = playerGroup:AddToggle("HangmaArrowVeil", {
    Text = "Arah Veil/Hidden",
    Default = arrowVeilEnabled,
    Callback = function(v)
        arrowVeilEnabled = v
        saveAll()
    end,
})
local updateESPPlayerUI = function(v) espPlayerOption:SetValue(v) end
local updateArrowVeilUI = function(v) arrowVeilOption:SetValue(v) end

local objectGroup = espTab:AddLeftGroupbox("ESP OBJEK", "mushroom")
local palletOption = objectGroup:AddToggle("HangmaEspPallet", {
    Text = "Pallet", Default = cfg.espPallet,
    Callback = function(v) espPallet = v; saveAll() end,
})
local windowOption = objectGroup:AddToggle("HangmaEspWindow", {
    Text = "Window", Default = cfg.espWindow,
    Callback = function(v) espWindow = v; saveAll() end,
})
local hookOption = objectGroup:AddToggle("HangmaEspHook", {
    Text = "Hook", Default = cfg.espHook,
    Callback = function(v) espHook = v; saveAll() end,
})
local generatorOption = objectGroup:AddToggle("HangmaEspGenerator", {
    Text = "Generator", Default = cfg.espGenerator,
    Callback = function(v) espGenerator = v; saveAll() end,
})
local gateOption = objectGroup:AddToggle("HangmaEspGate", {
    Text = "Gate", Default = cfg.espGate,
    Callback = function(v) espGate = v; saveAll() end,
})
local updateESPPalletUI = function(v) palletOption:SetValue(v) end
local updateESPWindowUI = function(v) windowOption:SetValue(v) end
local updateESPHookUI = function(v) hookOption:SetValue(v) end
local updateESPGenUI = function(v) generatorOption:SetValue(v) end
local updateESPGateUI = function(v) gateOption:SetValue(v) end

local viewGroup = espTab:AddRightGroupbox("TAMPILAN", "eye")
local fovOption = viewGroup:AddToggle("HangmaFov", {
    Text = "Pengubah FOV",
    Default = cfg.fovEnabled,
    Callback = function(v)
        fovEnabled = v
        if not v and not aimZoomActive then
            pcall(function() Camera.FieldOfView = defaultFOV end)
        end
        saveAll()
    end,
})
local updateFOVUI = function(v) fovOption:SetValue(v) end
local fovInput = viewGroup:AddInput("HangmaTargetFov", {
    Text = "Target FOV",
    Description = "Masukkan nilai FOV numerik.",
    Default = tostring(cfg.targetFOV or 100),
    Numeric = true,
    Finished = true,
    Callback = function(txt)
        targetFOV = tonumber(txt) or 100
        saveAll()
    end,
})
local crosshairOption = viewGroup:AddToggle("HangmaCrosshair", {
    Text = "Custom Crosshair",
    Default = cfg.crosshairEnabled,
    Callback = function(v)
        crosshairEnabled = v
        saveAll()
    end,
})
local updateCrosshairUI = function(v) crosshairOption:SetValue(v) end

-- ========================
-- WORLD EFFECTS — ported from the source World Effects section
-- ========================
local function saveWorldLowGFXValue(object, property, value)
    local properties = worldLowGFXSeen[object]
    if not properties then
        properties = {}
        worldLowGFXSeen[object] = properties
    end
    if properties[property] then return end
    properties[property] = true
    table.insert(worldLowGFXSaved, {object = object, property = property, value = value})
end

local function processWorldLowGFX(object)
    if not worldLowGFXEnabled or not object or not object.Parent then return end
    pcall(function()
        if object:IsA("BasePart") and object.Material ~= Enum.Material.SmoothPlastic then
            saveWorldLowGFXValue(object, "Material", object.Material)
            object.Material = Enum.Material.SmoothPlastic
        end
        if (object:IsA("ParticleEmitter") or object:IsA("Smoke") or object:IsA("Sparkles") or object:IsA("Fire")) and object.Enabled then
            saveWorldLowGFXValue(object, "Enabled", object.Enabled)
            object.Enabled = false
        elseif object:IsA("Explosion") then
            local visible = object.Visible
            if visible then
                saveWorldLowGFXValue(object, "Visible", visible)
                object.Visible = false
            end
        end
        if (object:IsA("BloomEffect") or object:IsA("BlurEffect") or object:IsA("DepthOfFieldEffect") or object:IsA("SunRaysEffect") or object:IsA("ColorCorrectionEffect")) and object.Enabled then
            saveWorldLowGFXValue(object, "Enabled", object.Enabled)
            object.Enabled = false
        end
        if (object:IsA("Decal") or object:IsA("Texture")) and object.Texture ~= "" then
            saveWorldLowGFXValue(object, "Texture", object.Texture)
            object.Texture = ""
        end
    end)
end

local function applyWorldLowGFX()
    if not worldLowGFXEnabled then return end
    task.spawn(function()
        local roots = {workspace, Lighting}
        for _, root in ipairs(roots) do
            local descendants = root:GetDescendants()
            for index, object in ipairs(descendants) do
                if not worldLowGFXEnabled or not ScriptRunning then return end
                processWorldLowGFX(object)
                if index % 250 == 0 then task.wait() end
            end
        end
    end)
end

restoreWorldLowGFX = function()
    for index = #worldLowGFXSaved, 1, -1 do
        local saved = worldLowGFXSaved[index]
        local object = saved.object
        if object and object.Parent then
            pcall(function() object[saved.property] = saved.value end)
        end
    end
    table.clear(worldLowGFXSaved)
    table.clear(worldLowGFXSeen)
end

local function setWorldLowGFX(enabled)
    worldLowGFXEnabled = enabled == true
    if worldLowGFXEnabled then
        applyWorldLowGFX()
    else
        restoreWorldLowGFX()
    end
end

_trackConn(workspace.DescendantAdded:Connect(function(object)
    if worldLowGFXEnabled then task.defer(processWorldLowGFX, object) end
end))
_trackConn(Lighting.DescendantAdded:Connect(function(object)
    if worldLowGFXEnabled then task.defer(processWorldLowGFX, object) end
end))
_trackConn(Lighting.ChildAdded:Connect(function(object)
    if object:IsA("Atmosphere") then
        captureWorldAtmosphere(object)
        if worldNoFog then task.defer(function() applyFullBright(fullBrightEnabled) end) end
    end
end))

local worldTab = window:AddTab("WORLD", "star", "Efek visual dunia")
local worldGroup = worldTab:AddLeftGroupbox("WORLD EFFECTS", "star")
local fullBrightOption = worldGroup:AddToggle("HangmaFullBright", {
    Text = "Full Bright",
    Default = fullBrightEnabled,
    Callback = function(value)
        fullBrightEnabled = value == true
        applyFullBright(fullBrightEnabled)
        saveAll()
    end,
})
local updateFullBrightUI = function(value) fullBrightOption:SetValue(value) end

local worldTimeOption = worldGroup:AddSlider("HangmaWorldTimeOfDay", {
    Text = "Time Of Day", Min = 0, Max = 24, Default = worldTimeOfDay, Rounding = 0,
    Callback = function(value)
        worldTimeOfDay = tonumber(value) or 14
        if fullBrightEnabled then applyFullBright(true) end
        saveAll()
    end,
})

local noFogOption = worldGroup:AddToggle("HangmaWorldNoFog", {
    Text = "No Fog", Default = worldNoFog,
    Callback = function(value)
        worldNoFog = value == true
        applyFullBright(fullBrightEnabled)
        saveAll()
    end,
})
local noShadowOption = worldGroup:AddToggle("HangmaWorldNoShadow", {
    Text = "No Shadow", Default = worldNoShadow,
    Callback = function(value)
        worldNoShadow = value == true
        applyFullBright(fullBrightEnabled)
        saveAll()
    end,
})
local lowGFXOption = worldGroup:AddToggle("HangmaWorldLowGFX", {
    Text = "Remove Texture (Low GFX)", Default = worldLowGFXEnabled,
    Callback = function(value)
        setWorldLowGFX(value)
        saveAll()
    end,
})

if fullBrightEnabled or worldNoFog or worldNoShadow then
    applyFullBright(fullBrightEnabled)
end
if worldLowGFXEnabled then applyWorldLowGFX() end

local othersTab = window:AddTab("LAINNYA", "gear", "Pengaturan dan kontrol skrip")
local controlGroup = othersTab:AddLeftGroupbox("KONTROL MENU", "gear")
controlGroup:AddParagraph({
    Title = "CUKY PUQY",
    Content = isMobile and "Gunakan tombol melayang Cuqy Hub untuk membuka atau menyembunyikan menu." or "Gunakan Right Control untuk menyembunyikan atau menampilkan menu.",
})
local cfgStatusLbl = controlGroup:AddLabel("CONFIG TERSIMPAN OTOMATIS")

-- ========================
-- SILENT AIM (PISTOL) — additive module ported from Aeris Hub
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
_G.HANGMA_TOF_CLEAR_LASER = clearPistolLaser

local function isExactToFRemote(remote)
    if not remote or not ReplicatedStorage then return false end
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local items = remotes and remotes:FindFirstChild("Items")
    local weapon = items and items:FindFirstChild("Twist of Fate")
    return weapon ~= nil and remote == weapon:FindFirstChild("Fire")
end

local function ensurePistolBulletBlockHook()
    local existing = _G.HANGMA_TOF_BLOCK_HOOK
    if type(existing) == "table" and existing.installed and type(existing.original) == "function" then
        pistolBlockHookState = existing
        existing.active = true
        existing.enabled = pistolBlockBullets
        return true
    end
    if type(hookmetamethod) ~= "function" then
        if not pistolBlockHookFailed then
            warn("[HANGMA AIM] Executor tidak menyediakan hookmetamethod; Block Peluru tidak dapat dipasang.")
        end
        pistolBlockHookFailed = true
        return false
    end
    local state = {active = true, enabled = pistolBlockBullets, internalFire = false, installed = false, original = nil}
    local wrap = function(self, ...)
        local method = nil
        if type(getnamecallmethod) == "function" then
            pcall(function() method = getnamecallmethod() end)
        end
        local calledByExecutor = false
        if type(checkcaller) == "function" then
            pcall(function() calledByExecutor = checkcaller() end)
        end
        if state.active and state.enabled and not state.internalFire and not calledByExecutor
            and method and string.lower(method) == "fireserver" and isExactToFRemote(self) then
            return nil
        end
        return state.original(self, ...)
    end
    local closure = type(newcclosure) == "function" and newcclosure(wrap) or wrap
    local ok, original = pcall(function()
        return hookmetamethod(game, "__namecall", closure)
    end)
    if not ok or type(original) ~= "function" then
        state.active = false
        state.enabled = false
        if not pistolBlockHookFailed then warn("[HANGMA AIM] Gagal memasang hook khusus ToF: " .. tostring(original)) end
        pistolBlockHookFailed = true
        return false
    end
    state.original = original
    state.installed = true
    _G.HANGMA_TOF_BLOCK_HOOK = state
    pistolBlockHookState = state
    return true
end

local function doSilentPistolShot()
    if not ScriptRunning or not pistolSilentAim or not pistolAimHeld then return end
    local character = LocalPlayer.Character
    if pistolBlockKnocked and character then
        local knocked = GetGameValue(character, "Knocked") == true or GetGameValue(character, "IsHooked") == true
        if knocked then return end
    end
    local remote = getToFRemote()
    if not remote then return end
    local _, _, _, gun, origin, aimPosition = getPistolTarget()
    if not gun or not origin or not aimPosition then return end
    local direction = aimPosition - origin
    if direction.Magnitude < 0.001 then return end
    if pistolBlockHookState then pistolBlockHookState.internalFire = true end
    pcall(function() remote:FireServer(gun, direction.Unit) end)
    if pistolBlockHookState then pistolBlockHookState.internalFire = false end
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
            doSilentPistolShot()
            setPistolAimHold(false)
        end
    end))
end

local function updatePistolAim()
    if not ScriptRunning then return end
    if pistolBlockBullets and not pistolBlockHookState and not pistolBlockHookFailed then ensurePistolBulletBlockHook() end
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

local function savePistolConfig()
    saveAll()
end

local pistolAimTab, pistolAimGroup
local pistolUIOk, pistolUIError = pcall(function()
    pistolAimTab = window:AddTab("AIM", "crosshair", "Silent Aim dan kontrol ToF")
    pistolAimGroup = pistolAimTab:AddLeftGroupbox("Silent Aim (Pistol)", "crosshair")
    pistolSilentOption = pistolAimGroup:AddToggle("HangmaPistolSilentAim", {
        Text = "Silent Aim Twist of Fate", Default = pistolSilentAim,
        Callback = function(value)
            pistolSilentAim = value == true
            if not pistolSilentAim then setPistolLaserVisible(false) end
            savePistolConfig()
        end,
    })
    pistolPredictOption = pistolAimGroup:AddToggle("HangmaPistolPredict", {
        Text = "Predict Aim ToF", Default = pistolPredict,
        Callback = function(value) pistolPredict = value == true; savePistolConfig() end,
    })
    pistolKnockedOption = pistolAimGroup:AddToggle("HangmaPistolBlockKnocked", {
        Text = "Block aim Knocked", Default = pistolBlockKnocked,
        Callback = function(value) pistolBlockKnocked = value == true; savePistolConfig() end,
    })
    pistolBlockBulletOption = pistolAimGroup:AddToggle("HangmaPistolBlockBullets", {
        Text = "Block Peluru (TOF)", Default = pistolBlockBullets,
        Callback = function(value)
            pistolBlockBullets = value == true
            if pistolBlockBullets then
                local ok = ensurePistolBulletBlockHook()
                if not ok then warn("[HANGMA AIM] Block Peluru tidak aktif karena hook tidak tersedia.") end
            elseif pistolBlockHookState then
                pistolBlockHookState.enabled = false
            end
            savePistolConfig()
        end,
    })
    pistolLockOption = pistolAimGroup:AddToggle("HangmaPistolLockAim", {
        Text = "Lock Aim (Twist of Fate)", Default = pistolLockAim,
        Callback = function(value) pistolLockAim = value == true; savePistolConfig() end,
    })
    pistolWallcheckOption = pistolAimGroup:AddToggle("HangmaPistolWallcheck", {
        Text = "Wallcheck", Default = pistolWallcheck,
        Callback = function(value) pistolWallcheck = value == true; savePistolConfig() end,
    })
    pistolLaserOption = pistolAimGroup:AddToggle("HangmaPistolLaser", {
        Text = "Enable Laser Effect", Default = pistolLaserEnabled,
        Callback = function(value)
            pistolLaserEnabled = value == true
            if not pistolLaserEnabled then setPistolLaserVisible(false) end
            savePistolConfig()
        end,
    })
    pistolFlashOption = pistolAimGroup:AddToggle("HangmaPistolFlashSilent", {
        Text = "Silent Aim Flashlight", Default = pistolFlashSilent,
        Callback = function(value)
            pistolFlashSilent = value == true
            if not pistolFlashSilent then pistolFlashHeld = false end
            savePistolConfig()
        end,
    })
    pistolOffsetOption = pistolAimGroup:AddSlider("HangmaPistolFlashHeadOffset", {
        Text = "FlashHeadOffset", Min = 0, Max = 15, Default = pistolFlashHeadOffset,
        Rounding = 1, Callback = function(value)
            pistolFlashHeadOffset = tonumber(value) or 1.5
            savePistolConfig()
        end,
    })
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
    if pistolBlockBullets then ensurePistolBulletBlockHook() end
end)
if not pistolUIOk then
    warn("[HANGMA AIM] UI aim tidak berhasil dibuat; menu dasar tetap dipertahankan: " .. tostring(pistolUIError))
end

local function doReset()
    espPlayer = false; arrowVeilEnabled = false; espPallet = false; espWindow = false
    clearAllAnimationArrowLines()
    espHook = false; espGenerator = false; espGate = false
    if not aimZoomActive then
        pcall(function() Camera.FieldOfView = defaultFOV end)
    end
    crosshairEnabled = false; fovEnabled = false; fullBrightEnabled = false
    worldNoFog = false; worldNoShadow = false; worldTimeOfDay = 14
    if worldLowGFXEnabled then setWorldLowGFX(false) end
    skillcheckEnabled = false; skillcheckNotPerfectEnabled = false
    targetFOV = 100
    pistolSilentAim = false; pistolPredict = false; pistolBlockKnocked = false
    pistolBlockBullets = false; pistolLockAim = false; pistolWallcheck = false
    pistolLaserEnabled = true; pistolFlashSilent = false; pistolFlashHeadOffset = 1.5
    pistolAimHeld, pistolFlashHeld = false, false
    local blockState = pistolBlockHookState or _G.HANGMA_TOF_BLOCK_HOOK
    if type(blockState) == "table" then blockState.enabled = false end
    if clearPistolLaser then pcall(clearPistolLaser) end
    applyFullBright(false)
    saveAll()
    for obj in pairs(trapHighlights) do removeTrapHighlight(obj) end
    setSCPEnabled(false)
    for obj, h in pairs(scpHighlights) do
        pcall(function() h:Destroy() end)
        scpHighlights[obj] = nil
    end
    updateESPPlayerUI(false); updateArrowVeilUI(false); updateESPPalletUI(false); updateESPWindowUI(false)
    updateESPHookUI(false); updateESPGenUI(false); updateESPGateUI(false)
    updateFOVUI(false); updateCrosshairUI(false); updateFullBrightUI(false)
    if worldTimeOption then worldTimeOption:SetValue(14) end
    if noFogOption then noFogOption:SetValue(false) end
    if noShadowOption then noShadowOption:SetValue(false) end
    if lowGFXOption then lowGFXOption:SetValue(false) end
    updateSkillcheckUI(false); updateSkillcheckNotPerfectUI(false)
    if pistolSilentOption then pistolSilentOption:SetValue(false) end
    if pistolPredictOption then pistolPredictOption:SetValue(false) end
    if pistolKnockedOption then pistolKnockedOption:SetValue(false) end
    if pistolBlockBulletOption then pistolBlockBulletOption:SetValue(false) end
    if pistolLockOption then pistolLockOption:SetValue(false) end
    if pistolWallcheckOption then pistolWallcheckOption:SetValue(false) end
    if pistolLaserOption then pistolLaserOption:SetValue(true) end
    if pistolFlashOption then pistolFlashOption:SetValue(false) end
    if pistolOffsetOption then pistolOffsetOption:SetValue(1.5) end
    fovInput:SetValue("100")
    cfgStatusLbl:SetText("CONFIG DIRESET")
    task.delay(2, function()
        if cfgStatusLbl and UI and not UI.Unloaded then
            cfgStatusLbl:SetText("CONFIG TERSIMPAN OTOMATIS")
        end
    end)
end

local actionsGroup = othersTab:AddRightGroupbox("ACTIONS", "gear")
actionsGroup:AddButton({ Text = "RESET CONFIG", Style = "Warning", Func = doReset })
actionsGroup:AddButton({ Text = "UNLOAD SCRIPT", Style = "Danger", Func = _doUnload })

-- ========================
-- CROSSHAIR GUI
-- ========================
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
    UserInputService.TouchStarted:Connect(function(touch)
        local vp = workspace.CurrentCamera.ViewportSize
        if touch.Position.X > vp.X * 0.5 and touch.Position.Y > vp.Y * 0.6 then
            isMouseDown = true
        end
    end)
    UserInputService.TouchEnded:Connect(function() isMouseDown = false end)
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
-- ESP — full object refresh (termasuk trap)
-- ========================
local function RefreshObjectESP()
    ActiveGenerators = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "Window" then ApplyObjH(obj, ESPColors.Window, espWindow) end
        -- scan trap sekalian di sini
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
    -- sync enabled state trap dengan espPlayer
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
workspace.ChildAdded:Connect(function(c)
    if c.Name == "Map" then task.wait(1); RefreshObjectESP() end
end)

LocalPlayer.CharacterAdded:Connect(function()
    SetupIndicatorGui()
    task.wait(1); RefreshObjectESP()
    if HeartbeatConnection then HeartbeatConnection:Disconnect() end
    if VisibilityConnection then VisibilityConnection:Disconnect() end
    task.wait(0); InitializeAutobuy()
end)

Players.PlayerRemoving:Connect(function(p)
    clearAnimationArrowLine(p)
    animationArrowStates[p] = nil
    if not IndicatorGui then return end
    for _, n in ipairs({p.Name.."_Chased", p.Name.."_Killer"}) do
        local obj = IndicatorGui:FindFirstChild(n) if obj then obj:Destroy() end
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
        -- The overlay can sit above the game's mobile button. Temporarily disable
        -- only this script's ScreenGui while sending the synthetic tap.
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

    -- Respect temporary camera zooms started by the game (for example, aim).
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
            -- Track the game's normal FOV while the custom changer is off.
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
    -- Re-apply after map scripts or teleports replace the lighting values.
    if (fullBrightEnabled or worldNoFog or worldNoShadow) and now - LastFullBrightApply >= 0.5 then
        LastFullBrightApply = now
        applyFullBright(fullBrightEnabled)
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
        local warn = myRoot:FindFirstChild("KillerWarn")
        if espPlayer and killerNearby then
            if not warn then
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
        elseif warn then
            warn:Destroy()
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
UserInputService.InputBegan:Connect(function(input, processed)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isMouseDown = true
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        isRightMouseDown = true
    end
    if processed then return end
    -- Cuqy Hub UI handles the Right Control menu key itself.
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isMouseDown = false
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
        isRightMouseDown = false
    end
end)

-- ========================
-- INIT
-- ========================
SetupIndicatorGui()
RefreshObjectESP()
-- scan trap and SCP at startup when Player ESP was enabled in saved config
if espPlayer then scanTraps(); scanSCPs(); setSCPEnabled(true) end
InitializeAutobuy()
-- The UI library selects the first tab automatically.
