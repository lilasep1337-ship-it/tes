--[[
    By cuqy puky — PATCHED
    Fixes applied:
      1. TOF_GetGunObject: FindFirstChild(..., true) recursive — fix nil gun on PC
      2. TOF_EnsureInputs: MB1 shoot on click (PC) + touch (mobile), K/J/L hotkeys
      3. Auto Skillcheck: 3 modes — Normal (angular predict), Perfect (tighter window), Instant (snap rotation)
    All other HANGMA features untouched.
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
    skillcheckEnabled           = false,
    skillcheckNotPerfectEnabled = false,
    skillcheckMode              = "Normal",  -- NEW: "Normal" | "Perfect" | "Instant"
    targetFOV               = 100,
    -- TOF
    tofSilentAim    = false,
    tofLaser        = false,
    tofWallCheck    = true,
    tofBlockKnocked = true,
    tofTargetMode   = "Killer",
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
local skillcheckMode              = cfg.skillcheckMode or "Normal"  -- NEW
local fullBrightEnabled           = cfg.fullBrightEnabled == true

-- TOF state flags (read from config)
local tofSilentAim    = cfg.tofSilentAim    == true
local tofLaser        = cfg.tofLaser        == true
local tofWallCheck    = cfg.tofWallCheck    ~= false   -- default true
local tofBlockKnocked = cfg.tofBlockKnocked ~= false   -- default true
local tofTargetMode   = cfg.tofTargetMode   or "Killer"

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
    EnvironmentSpecularScale = 1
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
        skillcheckEnabled           = skillcheckEnabled,
        skillcheckNotPerfectEnabled = skillcheckNotPerfectEnabled,
        skillcheckMode              = skillcheckMode,  -- NEW
        targetFOV               = targetFOV,
        -- TOF
        tofSilentAim    = tofSilentAim,
        tofLaser        = tofLaser,
        tofWallCheck    = tofWallCheck,
        tofBlockKnocked = tofBlockKnocked,
        tofTargetMode   = tofTargetMode,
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

-- ========================
-- TOF STATE
-- ========================
local TOF = {
    Connection   = nil,
    LaserPart    = nil,
    TargetGui    = nil,
    InputBegan   = nil,
    InputEnded   = nil,
    TouchInput   = nil,
    IsAiming     = false,
    SavedUIPos   = UDim2.new(0.5, -90, 0, 110),
    SCPCache     = {},
    SCPCacheTimer = 0,
    ModeButtons  = {},
}

-- ========================
-- ARROW VEIL DATA
-- ========================
local ARROW_ANIMATION_IDS = {
    ["77307334522729"] = true,
    ["87436543050891"] = true,
    ["79809716042968"] = true,
    ["122765810542358"] = true,
    ["101443662521580"] = true,
    ["84404617997921"] = true,
    ["88848807662765"] = true,
    ["123809268724645"] = true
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
    ["leftfoot"] = true, ["rightfoot"] = true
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
            local tipEnd = positiveDistance < negativeDistance and positiveEnd or negativeEnd
            local direction = tipEnd - handle.Position
            if direction.Magnitude > 0.01 then return direction.Unit end
        end
    end
    return orientWeaponVector(axis, character, root)
end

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

-- ========================
-- TOF HELPER FUNCTIONS
-- ========================

-- Returns the RemoteEvent for Twist of Fate shots.
local function TOF_GetEvent()
    local ok, result = pcall(function()
        return ReplicatedStorage.Remotes.Items["Twist of Fate"].Fire
    end)
    if ok and result then return result end
    return nil
end

-- ================================================================
-- FIX #1: recursive FindFirstChild so gun is found on PC builds
-- ================================================================
local function TOF_GetGunObject()
    local char = LocalPlayer.Character
    if not char then return nil end
    -- recursive=true so nested accessory rigs on PC are found
    local tofModel = char:FindFirstChild("Twist of Fate", true)
    if not tofModel then return nil end
    -- Try the named children first
    local rightArm = tofModel:FindFirstChild("Right Arm")
    if rightArm then
        local gun = rightArm:FindFirstChild("gun") or rightArm:FindFirstChild("EmperorGun")
        if gun then return gun end
    end
    -- Fallback: any BasePart named "gun" anywhere inside the tof model
    local gunFallback = tofModel:FindFirstChild("gun", true)
        or tofModel:FindFirstChild("EmperorGun", true)
    if gunFallback then return gunFallback end
    return tofModel
end

-- Raycast wall-check: returns true if targetPos is visible from originPos,
-- excluding localChar, targetCharacter, and the laser part.
local function TOF_IsTargetVisible(originPos, targetPos, targetCharacter)
    local char = LocalPlayer.Character
    local direction = targetPos - originPos
    local distance = direction.Magnitude
    if distance < 0.1 then return true end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local excluded = {}
    if char then table.insert(excluded, char) end
    if targetCharacter then table.insert(excluded, targetCharacter) end
    if TOF.LaserPart and TOF.LaserPart.Parent then table.insert(excluded, TOF.LaserPart) end
    params.FilterDescendantsInstances = excluded
    params.IgnoreWater = true

    local result = workspace:Raycast(originPos, direction.Unit * distance, params)
    return result == nil
end

-- Returns a 0.5s-cached table of SCP model roots in workspace.Map.
local function TOF_GetSCPs()
    local now = tick()
    if now - TOF.SCPCacheTimer < 0.5 then
        return TOF.SCPCache
    end
    TOF.SCPCacheTimer = now
    local cache = {}
    local map = workspace:FindFirstChild("Map")
    if map then
        for _, obj in ipairs(map:GetDescendants()) do
            local hasAttr = false
            pcall(function()
                local attrs = obj:GetAttributes()
                for _ in pairs(attrs) do hasAttr = true; break end
            end)
            if obj:IsA("Model") and hasAttr then
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local name = string.lower(obj.Name)
                    local isCreated = pcall(function() return obj:GetAttribute("CorpseCreated0492") ~= nil end)
                    if name:match("^scp%d*$") or isCreated then
                        table.insert(cache, hrp)
                    end
                end
            end
        end
    end
    TOF.SCPCache = cache
    return cache
end

-- Checks whether a character is downed/dead.
local function TOF_IsDowned(char)
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return true end
    local ok, state = pcall(function() return char:GetAttribute("State") end)
    if ok and (state == "Downed" or state == "Dead") then return true end
    local ok2, knocked = pcall(function() return char:GetAttribute("Knocked") end)
    if ok2 and knocked then return true end
    local ok3, isKnocked = pcall(function() return char:GetAttribute("IsKnocked") end)
    if ok3 and isKnocked then return true end
    return false
end

-- Returns direction (unit Vector3), gunObject, originPos, targetPos — or all nil on failure.
local function TOF_GetTargetPosition()
    local char = LocalPlayer.Character
    if not char then return nil end
    local myHRP = char:FindFirstChild("HumanoidRootPart")
    if not myHRP then return nil end

    local gunObj = TOF_GetGunObject()
    if not gunObj then return nil end

    local originPos
    local isCarried = pcall(function() return char:GetAttribute("IsCarried") end)
    if isCarried then
        originPos = myHRP.Position + myHRP.CFrame.LookVector * 2
    else
        local ok, pos = pcall(function() return gunObj:IsA("BasePart") and gunObj.Position or myHRP.Position end)
        originPos = ok and pos or myHRP.Position
    end

    local myPos = myHRP.Position
    local cam   = workspace.CurrentCamera
    local mode  = tofTargetMode

    local bestTarget    = nil
    local bestTargetChar = nil
    local bestScore     = -math.huge

    if mode == "Killer" then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local pChar = p.Character
                local pHRP  = pChar and pChar:FindFirstChild("HumanoidRootPart")
                if pHRP then
                    local team = p.Team and p.Team.Name:lower() or ""
                    if team:find("killer") then
                        if tofBlockKnocked and TOF_IsDowned(pChar) then continue end
                        local dist = (pHRP.Position - myPos).Magnitude
                        local score = -dist
                        if score > bestScore then
                            bestScore = score
                            bestTarget = pHRP
                            bestTargetChar = pChar
                        end
                    end
                end
            end
        end

    elseif mode == "Survivors" then
        local lookVec = cam.CFrame.LookVector
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local pChar = p.Character
                local pHRP  = pChar and pChar:FindFirstChild("HumanoidRootPart")
                if pHRP then
                    local team = p.Team and p.Team.Name:lower() or ""
                    if not team:find("killer") then
                        if tofBlockKnocked and TOF_IsDowned(pChar) then continue end
                        local dir = (pHRP.Position - myPos)
                        if dir.Magnitude > 0.1 then
                            local dot = lookVec:Dot(dir.Unit)
                            if dot > 0.5 and dot > bestScore then
                                bestScore = dot
                                bestTarget = pHRP
                                bestTargetChar = pChar
                            end
                        end
                    end
                end
            end
        end

    elseif mode == "Zombie" then
        local lookVec = cam.CFrame.LookVector
        local scps = TOF_GetSCPs()
        for _, hrp in ipairs(scps) do
            if hrp and hrp.Parent then
                local scpChar = hrp.Parent
                if tofBlockKnocked and TOF_IsDowned(scpChar) then continue end
                local dir = hrp.Position - myPos
                if dir.Magnitude > 0.1 then
                    local dot = lookVec:Dot(dir.Unit)
                    if dot > bestScore then
                        bestScore = dot
                        bestTarget = hrp
                        bestTargetChar = scpChar
                    end
                end
            end
        end
    end

    if not bestTarget then return nil end

    if tofWallCheck and not TOF_IsTargetVisible(originPos, bestTarget.Position, bestTargetChar) then
        return nil
    end

    -- Projectile prediction: 400 studs/s, 2-iteration convergence
    local targetPos = bestTarget.Position
    local SPEED = 400
    for _ = 1, 2 do
        local dist = (targetPos - originPos).Magnitude
        local travelTime = dist / SPEED
        local vel = bestTarget.AssemblyLinearVelocity or Vector3.new()
        targetPos = bestTarget.Position + vel * travelTime
    end

    local direction = targetPos - originPos
    if direction.Magnitude < 0.1 then return nil end

    return direction.Unit, gunObj, originPos, targetPos
end

-- Creates or updates the neon laser Part from originPos to targetPos.
local function TOF_UpdateLaser(originPos, targetPos)
    local dist = (targetPos - originPos).Magnitude
    if dist < 0.1 then
        if TOF.LaserPart and TOF.LaserPart.Parent then
            TOF.LaserPart.Transparency = 1
        end
        return
    end

    if not TOF.LaserPart or not TOF.LaserPart.Parent then
        local part = Instance.new("Part")
        part.Name         = "HANGMA_TOF_Laser"
        part.Anchored     = true
        part.CanCollide   = false
        part.CanTouch     = false
        part.CanQuery     = false
        part.CastShadow   = false
        part.Material     = Enum.Material.Neon
        part.Color        = Color3.fromRGB(255, 80, 80)
        part.Parent       = workspace
        TOF.LaserPart = part
    end

    local midpoint = originPos + (targetPos - originPos) * 0.5
    TOF.LaserPart.Size      = Vector3.new(0.05, 0.05, dist)
    TOF.LaserPart.CFrame    = CFrame.new(midpoint, targetPos)
    TOF.LaserPart.Transparency = 0
end

local function TOF_ClearLaser()
    if TOF.LaserPart then
        pcall(function() TOF.LaserPart:Destroy() end)
        TOF.LaserPart = nil
    end
end

-- ================================================================
-- FIX #2: Fires gun toward target. Derives fresh direction at call time.
-- ================================================================
local function TOF_DoShoot()
    if not tofSilentAim then return end

    local char = LocalPlayer.Character
    if char then
        if tofBlockKnocked and TOF_IsDowned(char) then return end
    end

    local targetDirection, gunObject, originPos, targetPos = TOF_GetTargetPosition()
    if not (targetDirection and gunObject and targetPos and originPos) then return end

    local tofEvent = TOF_GetEvent()
    if not tofEvent then return end

    local freshDirection = targetPos - originPos
    if freshDirection.Magnitude < 0.1 then return end

    pcall(function()
        tofEvent:FireServer(gunObject, freshDirection.Unit)
    end)
end

-- Per-Heartbeat tick: rotate HRP toward target, draw laser if enabled.
local function TOF_Tick()
    if not tofSilentAim then
        TOF_ClearLaser()
        return
    end

    local char = LocalPlayer.Character
    local hrp  = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then TOF_ClearLaser(); return end

    local targetDirection, _, originPos, targetPos = TOF_GetTargetPosition()

    if targetDirection and originPos and targetPos then
        pcall(function()
            hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + targetDirection)
        end)
        if tofLaser then
            TOF_UpdateLaser(originPos, targetPos)
        else
            TOF_ClearLaser()
        end
    else
        TOF_ClearLaser()
    end
end

local function TOF_StartConnection()
    if TOF.Connection then TOF.Connection:Disconnect(); TOF.Connection = nil end
    TOF.Connection = RunService.Heartbeat:Connect(function()
        if not ScriptRunning then return end
        pcall(TOF_Tick)
    end)
end

local function TOF_StopConnection()
    if TOF.Connection then TOF.Connection:Disconnect(); TOF.Connection = nil end
    TOF_ClearLaser()
end

-- ========================
-- TOF TARGET SELECTOR UI
-- ========================

local function TOF_RefreshTargetButtons()
    local modes = {
        Killer    = { Color3.fromRGB(180, 45, 45),   Color3.fromRGB(255, 180, 180) },
        Survivors = { Color3.fromRGB(25, 80, 150),   Color3.fromRGB(160, 210, 255) },
        Zombie    = { Color3.fromRGB(120, 80, 10),   Color3.fromRGB(255, 210, 100) },
    }
    for modeName, btn in pairs(TOF.ModeButtons) do
        if btn and btn.Parent then
            local active = (modeName == tofTargetMode)
            local colors = modes[modeName]
            btn.BackgroundColor3 = active and colors[1] or Color3.fromRGB(30, 32, 40)
            btn.TextColor3       = active and colors[2] or Color3.fromRGB(155, 160, 175)
        end
    end
end

local function TOF_SetTargetMode(modeName)
    if modeName ~= "Killer" and modeName ~= "Survivors" and modeName ~= "Zombie" then return end
    tofTargetMode = modeName
    TOF_RefreshTargetButtons()
    saveAll()
end

local function TOF_CreateTargetSelectorUI()
    local parent = pcall(function() return CoreGui end) and CoreGui or LocalPlayer:FindFirstChild("PlayerGui")
    if not parent then return end

    local old = parent:FindFirstChild("HANGMA_ToFTargetSelector")
    if old then pcall(function() old:Destroy() end) end
    if TOF.TargetGui and TOF.TargetGui.Parent then return end

    local gui = Instance.new("ScreenGui")
    gui.Name           = "HANGMA_ToFTargetSelector"
    gui.ResetOnSpawn   = false
    gui.IgnoreGuiInset = true
    gui.Parent         = parent
    TOF.TargetGui = gui

    local frame = Instance.new("Frame")
    frame.Name              = "Main"
    frame.Size              = UDim2.new(0, 180, 0, 126)
    frame.Position          = TOF.SavedUIPos
    frame.BackgroundColor3  = Color3.fromRGB(16, 18, 24)
    frame.BorderSizePixel   = 0
    frame.Active            = true
    frame.Parent            = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local stroke = Instance.new("UIStroke", frame)
    stroke.Color     = Color3.fromRGB(96, 72, 160)
    stroke.Thickness = 1

    local header = Instance.new("Frame")
    header.Size            = UDim2.new(1, 0, 0, 28)
    header.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
    header.BorderSizePixel = 0
    header.Parent          = frame
    Instance.new("UICorner", header).CornerRadius = UDim.new(0, 8)

    local headerFix = Instance.new("Frame")
    headerFix.Size            = UDim2.new(1, 0, 0, 10)
    headerFix.Position        = UDim2.new(0, 0, 1, -10)
    headerFix.BackgroundColor3 = Color3.fromRGB(24, 26, 34)
    headerFix.BorderSizePixel = 0
    headerFix.Parent          = header

    local headerDiv = Instance.new("Frame")
    headerDiv.Size            = UDim2.new(1, 0, 0, 1)
    headerDiv.Position        = UDim2.new(0, 0, 1, -1)
    headerDiv.BackgroundColor3 = Color3.fromRGB(48, 42, 72)
    headerDiv.BorderSizePixel = 0
    headerDiv.Parent          = header

    local dragArea = Instance.new("Frame")
    dragArea.Size               = UDim2.new(1, -34, 1, 0)
    dragArea.BackgroundTransparency = 1
    dragArea.Parent             = header

    local minimizeBtn = Instance.new("TextButton")
    minimizeBtn.Size              = UDim2.new(0, 28, 1, 0)
    minimizeBtn.Position          = UDim2.new(1, -30, 0, 0)
    minimizeBtn.BackgroundTransparency = 1
    minimizeBtn.Text              = "-"
    minimizeBtn.TextColor3        = Color3.fromRGB(185, 190, 205)
    minimizeBtn.Font              = Enum.Font.GothamBold
    minimizeBtn.TextSize          = 14
    minimizeBtn.Parent            = header

    local headerLbl = Instance.new("TextLabel")
    headerLbl.Size               = UDim2.new(1, -44, 1, 0)
    headerLbl.Position           = UDim2.new(0, 10, 0, 0)
    headerLbl.BackgroundTransparency = 1
    headerLbl.Text               = "TOF TARGET MODE"
    headerLbl.TextColor3         = Color3.fromRGB(210, 215, 230)
    headerLbl.Font               = Enum.Font.GothamBold
    headerLbl.TextSize           = 10
    headerLbl.TextXAlignment     = Enum.TextXAlignment.Left
    headerLbl.Parent             = header

    local btnContainer = Instance.new("Frame")
    btnContainer.Size               = UDim2.new(1, -16, 0, 86)
    btnContainer.Position           = UDim2.new(0, 8, 0, 34)
    btnContainer.BackgroundTransparency = 1
    btnContainer.Parent             = frame

    local layout = Instance.new("UIListLayout", btnContainer)
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.SortOrder     = Enum.SortOrder.LayoutOrder
    layout.Padding       = UDim.new(0, 5)

    local isMinimized = false
    minimizeBtn.MouseButton1Click:Connect(function()
        isMinimized = not isMinimized
        minimizeBtn.Text     = isMinimized and "+" or "-"
        btnContainer.Visible = not isMinimized
        frame.Size = isMinimized and UDim2.new(0, 180, 0, 28) or UDim2.new(0, 180, 0, 126)
    end)

    local modes = {
        { Internal = "Killer",    Display = "KILLER      K" },
        { Internal = "Survivors", Display = "SURVIVOR    J" },
        { Internal = "Zombie",    Display = "ZOMBIE      L" },
    }

    TOF.ModeButtons = {}
    for i, mode in ipairs(modes) do
        local btn = Instance.new("TextButton")
        btn.Size            = UDim2.new(1, 0, 0, 25)
        btn.BorderSizePixel = 0
        btn.Font            = Enum.Font.GothamBold
        btn.TextSize        = 11
        btn.Text            = mode.Display
        btn.TextXAlignment  = Enum.TextXAlignment.Center
        btn.LayoutOrder     = i
        btn.Parent          = btnContainer
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)

        TOF.ModeButtons[mode.Internal] = btn
        btn.MouseButton1Click:Connect(function()
            TOF_SetTargetMode(mode.Internal)
        end)
    end
    TOF_RefreshTargetButtons()

    local dragging, dragStart, startPos = false, nil, nil
    dragArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos  = frame.Position
        end
    end)
    local function onDragInput(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            local newPos = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
            frame.Position  = newPos
            TOF.SavedUIPos  = newPos
        end
    end
    dragArea.InputChanged:Connect(onDragInput)
    gui.InputChanged:Connect(onDragInput)
    dragArea.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local function TOF_DestroyTargetSelectorUI()
    if TOF.TargetGui then
        pcall(function() TOF.TargetGui:Destroy() end)
        TOF.TargetGui = nil
    end
    TOF.ModeButtons = {}
end

-- ================================================================
-- FIX #3: Input binding — shoot on MB1 click (PC) + touch (mobile)
-- K/J/L hotkeys for mode switch work on both platforms
-- ================================================================
local function TOF_EnsureInputs()
    if TOF.InputBegan  then pcall(function() TOF.InputBegan:Disconnect() end);  TOF.InputBegan  = nil end
    if TOF.InputEnded  then pcall(function() TOF.InputEnded:Disconnect() end);  TOF.InputEnded  = nil end
    if TOF.TouchInput  then pcall(function() TOF.TouchInput:Disconnect() end);  TOF.TouchInput  = nil end

    TOF.InputBegan = UserInputService.InputBegan:Connect(function(input, processed)
        if not tofSilentAim then return end

        -- PC: left mouse click shoots
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            TOF.IsAiming = true
            TOF_DoShoot()
            return
        end

        -- Hotkeys (K/J/L): not gated by processed so they work in-game
        if input.UserInputType == Enum.UserInputType.Keyboard then
            if input.KeyCode == Enum.KeyCode.K then TOF_SetTargetMode("Killer") end
            if input.KeyCode == Enum.KeyCode.J then TOF_SetTargetMode("Survivors") end
            if input.KeyCode == Enum.KeyCode.L then TOF_SetTargetMode("Zombie") end
        end
    end)

    TOF.InputEnded = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            TOF.IsAiming = false
        end
    end)

    -- Mobile: TouchTap fires the shot (fires once per tap, correct for mobile)
    if isMobile then
        TOF.TouchInput = UserInputService.TouchTap:Connect(function()
            if not tofSilentAim then return end
            TOF.IsAiming = true
            TOF_DoShoot()
            task.delay(0.15, function() TOF.IsAiming = false end)
        end)
    end
end

local function TOF_SetEnabled(enabled)
    tofSilentAim = enabled
    if enabled then
        TOF_StartConnection()
        TOF_CreateTargetSelectorUI()
        TOF_EnsureInputs()
    else
        TOF_StopConnection()
        TOF_DestroyTargetSelectorUI()
    end
    saveAll()
end

-- ========================
-- UNLOAD (includes TOF cleanup)
-- ========================
local function _doUnload()
    ScriptRunning = false
    applyFullBright(false)
    pcall(function()
        if Camera and not aimZoomActive then Camera.FieldOfView = defaultFOV end
    end)
    if HeartbeatConnection  then HeartbeatConnection:Disconnect();  HeartbeatConnection  = nil end
    if VisibilityConnection then VisibilityConnection:Disconnect(); VisibilityConnection = nil end
    destroyAnimationArrowFolder()
    if _RenderConnection    then _RenderConnection:Disconnect();    _RenderConnection    = nil end
    if _MainHBConnection    then _MainHBConnection:Disconnect();    _MainHBConnection    = nil end
    TOF_StopConnection()
    TOF_DestroyTargetSelectorUI()
    if TOF.InputBegan  then pcall(function() TOF.InputBegan:Disconnect() end);  TOF.InputBegan  = nil end
    if TOF.InputEnded  then pcall(function() TOF.InputEnded:Disconnect() end);  TOF.InputEnded  = nil end
    if TOF.TouchInput  then pcall(function() TOF.TouchInput:Disconnect() end);  TOF.TouchInput  = nil end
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
    Trap      = Color3.fromRGB(255, 160, 40),
}

local MaskNames = {
    ["Richard"] = "Rooster", ["Tony"]   = "Tiger",
    ["Brandon"] = "Panther", ["Cobra"]  = "Cobra",
    ["Richter"] = "Rat",     ["Rabbit"] = "Rabbit",
    ["Alex"]    = "Chainsaw"
}
local MaskColors = {
    ["Richard"] = Color3.fromRGB(255, 0,   0),
    ["Tony"]    = Color3.fromRGB(255, 255, 0),
    ["Brandon"] = Color3.fromRGB(160, 32,  240),
    ["Cobra"]   = Color3.fromRGB(0,   255, 0),
    ["Richter"] = Color3.fromRGB(0,   0,   0),
    ["Rabbit"]  = Color3.fromRGB(255, 105, 180),
    ["Alex"]    = Color3.fromRGB(255, 255, 255)
}

-- ========================
-- TRAP DETECTION
-- ========================
local TRAP_NAMES = {
    "Bear_Trap", "BearTrap", "Beartrap",
    "Trap", "trap",
    "Leghold", "LegholdTrap",
    "MacMillanTrap",
    "BloodwebTrap", "FloorTrap",
    "Punji", "PunjiStake",
    "CrowTrap", "SpringboardTrap"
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
    ConfigFolder = "HANGMA_UI"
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
-- TAB: SURVIVOR
-- ========================
local survivorTab = window:AddTab("SURVIVOR", "star", "Fitur Survivor")
local skillGroup = survivorTab:AddLeftGroupbox("SKILLCHECK", "star")
skillGroup:AddLabel("Auto Skillcheck — 3 mode tersedia.")

-- ================================================================
-- NEW: Skillcheck mode dropdown
-- ================================================================
local skillModeOption = skillGroup:AddDropdown("HangmaSkillcheckMode", {
    Text    = "Mode Skillcheck",
    Default = skillcheckMode,
    Values  = { "Normal", "Perfect", "Instant" },
    Callback = function(v)
        skillcheckMode = v
        saveAll()
    end
})

local skillPerfectOption = skillGroup:AddToggle("HangmaSkillcheckPerfect", {
    Text = "Auto Skillcheck",
    Default = cfg.skillcheckEnabled,
    Callback = function(v)
        skillcheckEnabled = v
        saveAll()
    end
})
local skillAutoGenOption = skillGroup:AddToggle("HangmaSkillcheckAutoGen", {
    Text = "Auto Gen (Not Perfect)",
    Default = cfg.skillcheckNotPerfectEnabled,
    Callback = function(v)
        skillcheckNotPerfectEnabled = v
        saveAll()
    end
})
local updateSkillcheckUI = function(v) skillPerfectOption:SetValue(v) end
local updateSkillcheckNotPerfectUI = function(v) skillAutoGenOption:SetValue(v) end

-- ========================
-- TAB: ESP
-- ========================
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
    end
})
local arrowVeilOption = playerGroup:AddToggle("HangmaArrowVeil", {
    Text = "Arah Veil/Hidden",
    Default = arrowVeilEnabled,
    Callback = function(v)
        arrowVeilEnabled = v
        saveAll()
    end
})
local updateESPPlayerUI = function(v) espPlayerOption:SetValue(v) end
local updateArrowVeilUI = function(v) arrowVeilOption:SetValue(v) end

local objectGroup = espTab:AddLeftGroupbox("ESP OBJEK", "mushroom")
local palletOption = objectGroup:AddToggle("HangmaEspPallet", {
    Text = "Pallet", Default = cfg.espPallet,
    Callback = function(v) espPallet = v; saveAll() end
})
local windowOption = objectGroup:AddToggle("HangmaEspWindow", {
    Text = "Window", Default = cfg.espWindow,
    Callback = function(v) espWindow = v; saveAll() end
})
local hookOption = objectGroup:AddToggle("HangmaEspHook", {
    Text = "Hook", Default = cfg.espHook,
    Callback = function(v) espHook = v; saveAll() end
})
local generatorOption = objectGroup:AddToggle("HangmaEspGenerator", {
    Text = "Generator", Default = cfg.espGenerator,
    Callback = function(v) espGenerator = v; saveAll() end
})
local gateOption = objectGroup:AddToggle("HangmaEspGate", {
    Text = "Gate", Default = cfg.espGate,
    Callback = function(v) espGate = v; saveAll() end
})
local updateESPPalletUI = function(v) palletOption:SetValue(v) end
local updateESPWindowUI = function(v) windowOption:SetValue(v) end
local updateESPHookUI   = function(v) hookOption:SetValue(v) end
local updateESPGenUI    = function(v) generatorOption:SetValue(v) end
local updateESPGateUI   = function(v) gateOption:SetValue(v) end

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
    end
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
    end
})
local crosshairOption = viewGroup:AddToggle("HangmaCrosshair", {
    Text = "Custom Crosshair",
    Default = cfg.crosshairEnabled,
    Callback = function(v)
        crosshairEnabled = v
        saveAll()
    end
})
local updateCrosshairUI = function(v) crosshairOption:SetValue(v) end

local lightGroup = espTab:AddRightGroupbox("PENCAHAYAAN", "star")
local fullBrightOption = lightGroup:AddToggle("HangmaFullBright", {
    Text = "Full Bright",
    Default = fullBrightEnabled,
    Callback = function(v)
        fullBrightEnabled = v
        applyFullBright(v)
        saveAll()
    end
})
local updateFullBrightUI = function(v) fullBrightOption:SetValue(v) end

-- ========================
-- TAB: TOF
-- ========================
local tofTab = window:AddTab("TOF", "star", "Twist of Fate Silent Aim")

local tofMainGroup = tofTab:AddLeftGroupbox("SILENT AIM", "star")
tofMainGroup:AddLabel("Tembakan otomatis ke target. PC: klik kiri. Mobile: tap.")

local tofSilentAimOption = tofMainGroup:AddToggle("HangmaTOFSilentAim", {
    Text    = "Silent Aim TOF",
    Default = cfg.tofSilentAim == true,
    Callback = function(v)
        TOF_SetEnabled(v)
    end
})

local tofLaserOption = tofMainGroup:AddToggle("HangmaTOFLaser", {
    Text    = "Laser Visualizer",
    Default = cfg.tofLaser == true,
    Callback = function(v)
        tofLaser = v
        if not v then TOF_ClearLaser() end
        saveAll()
    end
})

local tofWallCheckOption = tofMainGroup:AddToggle("HangmaTOFWallCheck", {
    Text    = "Wall Check",
    Default = cfg.tofWallCheck ~= false,
    Callback = function(v)
        tofWallCheck = v
        saveAll()
    end
})

local tofBlockKnockedOption = tofMainGroup:AddToggle("HangmaTOFBlockKnocked", {
    Text    = "Block Knocked",
    Default = cfg.tofBlockKnocked ~= false,
    Callback = function(v)
        tofBlockKnocked = v
        saveAll()
    end
})

local tofRightGroup = tofTab:AddRightGroupbox("TARGET MODE", "eye")
tofRightGroup:AddLabel("Hotkey: K=Killer  J=Survivor  L=Zombie")
tofRightGroup:AddLabel("Floating window muncul saat Silent Aim aktif.")

local tofModeOptions = { "Killer", "Survivors", "Zombie" }
local tofModeDropdown = tofRightGroup:AddDropdown("HangmaTOFTargetMode", {
    Text    = "Target Mode",
    Default = cfg.tofTargetMode or "Killer",
    Values  = tofModeOptions,
    Callback = function(v)
        tofTargetMode = v
        TOF_RefreshTargetButtons()
        saveAll()
    end
})

local updateTOFModeUI = function(v) tofModeDropdown:SetValue(v) end

-- ========================
-- TAB: LAINNYA
-- ========================
local othersTab = window:AddTab("LAINNYA", "gear", "Pengaturan dan kontrol skrip")
local controlGroup = othersTab:AddLeftGroupbox("KONTROL MENU", "gear")
controlGroup:AddParagraph({
    Title = "CUKY PUQY",
    Content = isMobile and "Gunakan tombol melayang Cuqy Hub untuk membuka atau menyembunyikan menu." or "Gunakan Right Control untuk menyembunyikan atau menampilkan menu."
})
local cfgStatusLbl = controlGroup:AddLabel("CONFIG TERSIMPAN OTOMATIS")


local function doReset()
    espPlayer = false
    arrowVeilEnabled = false
    espPallet = false
    espWindow = false
    clearAllAnimationArrowLines()
    espHook = false
    espGenerator = false
    espGate = false
    if not aimZoomActive then
        pcall(function() Camera.FieldOfView = defaultFOV end)
    end
    crosshairEnabled = false
    fovEnabled = false
    fullBrightEnabled = false
    skillcheckEnabled = false
    skillcheckNotPerfectEnabled = false
    skillcheckMode = "Normal"
    targetFOV = 100
    applyFullBright(false)
    TOF_SetEnabled(false)
    tofLaser        = false
    tofWallCheck    = true
    tofBlockKnocked = true
    tofTargetMode   = "Killer"
    saveAll()
    for obj in pairs(trapHighlights) do removeTrapHighlight(obj) end
    setSCPEnabled(false)
    for obj, h in pairs(scpHighlights) do
        pcall(function() h:Destroy() end)
        scpHighlights[obj] = nil
    end
    updateESPPlayerUI(false)
    updateArrowVeilUI(false)
    updateESPPalletUI(false)
    updateESPWindowUI(false)
    updateESPHookUI(false)
    updateESPGenUI(false)
    updateESPGateUI(false)
    updateFOVUI(false)
    updateCrosshairUI(false)
    updateFullBrightUI(false)
    updateSkillcheckUI(false)
    updateSkillcheckNotPerfectUI(false)
    fovInput:SetValue("100")
    tofSilentAimOption:SetValue(false)
    tofLaserOption:SetValue(false)
    tofWallCheckOption:SetValue(true)
    tofBlockKnockedOption:SetValue(true)
    updateTOFModeUI("Killer")
    skillModeOption:SetValue("Normal")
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

workspace.ChildAdded:Connect(function(c)
    if c.Name == "Map" then task.wait(1); RefreshObjectESP() end
end)

LocalPlayer.CharacterAdded:Connect(function()
    SetupIndicatorGui()
    task.wait(1); RefreshObjectESP()
    if HeartbeatConnection then HeartbeatConnection:Disconnect() end
    if VisibilityConnection then VisibilityConnection:Disconnect() end
    task.wait(0); InitializeAutobuy()
    if tofSilentAim then
        TOF_StopConnection()
        TOF_StartConnection()
    end
end)

Players.PlayerRemoving:Connect(function(p)
    clearAnimationArrowLine(p)
    animationArrowStates[p] = nil
    if not IndicatorGui then return end
    for _, n in ipairs({p.Name.."_Chased", p.Name.."_Killer"}) do
        local obj = IndicatorGui:FindFirstChild(n) if obj then obj:Destroy() end
    end
end)

-- ================================================================
-- SKILLCHECK — 3-mode implementation ported from KysHub
-- ================================================================

-- Angular delta helper: returns signed shortest-path difference between two angles
local function SC_AngularDelta(from, to)
    local d = to - from
    if d > 180 then d = d - 360 end
    if d < -180 then d = d + 360 end
    return d
end

-- Returns true if angle `lr` crossed the arc [startPos, endPos] (handles wrap-around)
local function SC_CrossedZone(prevLr, lr, startPos, endPos)
    local function inZone(r)
        if startPos > endPos then
            return r >= startPos or r <= endPos
        end
        return r >= startPos and r <= endPos
    end
    if inZone(lr) then return true end
    if prevLr == nil then return false end
    local delta = SC_AngularDelta(prevLr, lr)
    local steps = math.abs(math.floor(delta))
    if steps < 2 then return false end
    local stepSize = delta / steps
    for i = 1, steps do
        if inZone((prevLr + stepSize * i) % 360) then return true end
    end
    return false
end

-- Shared state for all skillcheck modes
local AutoSkill = {
    -- Normal
    LastGoalRotation        = nil,
    HasClickedThisGoal      = false,
    LastLineRotation        = nil,
    LastTick                = nil,
    WasActive               = false,
    -- Perfect
    PerfectLastGoalRotation  = nil,
    PerfectHasClickedThisGoal= false,
    PerfectLastLineRotation  = nil,
    PerfectLastTick          = nil,
    PerfectWasActive         = false,
    -- Instant
    InstantHasClicked        = false,
}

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

-- Sends the skillcheck keypress — Space on PC, touch-tap on mobile
local function VD_PressSkill()
    if isMobile then
        TriggerMobileButton()
    else
        pcall(function() VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game) end)
        task.wait(0.01)
        pcall(function() VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game) end)
    end
end

-- Returns line and goal frames if skillcheck is visible
local function VD_GetSkillCheck()
    for _, guiName in ipairs({ "SkillCheckPromptGui", "SkillCheckPromptGui-con" }) do
        local gui = PlayerGui:FindFirstChild(guiName, true)
        if gui then
            local check = gui:FindFirstChild("Check", true)
            if check and check.Visible then
                local line = check:FindFirstChild("Line", true)
                local goal = check:FindFirstChild("Goal", true)
                if line and goal then return line, goal end
            end
        end
    end
end

-- Normal mode: predict slightly ahead, click just before the perfect zone center
local function VD_NormalSkillcheckUpdate()
    local line, goal = VD_GetSkillCheck()
    if not (line and goal) then
        AutoSkill.LastGoalRotation = nil
        AutoSkill.HasClickedThisGoal = false
        AutoSkill.LastLineRotation = nil
        AutoSkill.LastTick = nil
        AutoSkill.WasActive = false
        return
    end

    local lr  = line.Rotation % 360
    local gr  = goal.Rotation % 360
    local now = os.clock()

    if not AutoSkill.WasActive then
        AutoSkill.WasActive = true
        AutoSkill.HasClickedThisGoal = false
        AutoSkill.LastGoalRotation = gr
        AutoSkill.LastLineRotation = lr
        AutoSkill.LastTick = now
        return
    end

    if AutoSkill.LastGoalRotation and math.abs(SC_AngularDelta(AutoSkill.LastGoalRotation, gr)) > 5 then
        AutoSkill.HasClickedThisGoal = false
        AutoSkill.LastLineRotation = nil
        AutoSkill.LastTick = nil
    end
    AutoSkill.LastGoalRotation = gr

    if AutoSkill.HasClickedThisGoal then
        AutoSkill.LastLineRotation = lr
        AutoSkill.LastTick = now
        return
    end

    if AutoSkill.LastLineRotation and AutoSkill.LastTick then
        local dt = now - AutoSkill.LastTick
        if dt > 0 then
            local lineSpeed = SC_AngularDelta(AutoSkill.LastLineRotation, lr) / dt
            -- Normal: aim at [goal+104, goal+109] with a small delay
            if SC_CrossedZone(AutoSkill.LastLineRotation, lr, (gr + 104) % 360, (gr + 109) % 360) then
                AutoSkill.HasClickedThisGoal = true
                task.spawn(function()
                    task.wait(0.03)
                    VD_PressSkill()
                end)
            end
        end
    end
    AutoSkill.LastLineRotation = lr
    AutoSkill.LastTick = now
end

-- Perfect mode: tighter window [goal+104, goal+108], immediate press (no delay)
local function VD_PerfectSkillcheckUpdate()
    local line, goal = VD_GetSkillCheck()
    if not (line and goal) then
        AutoSkill.PerfectLastGoalRotation = nil
        AutoSkill.PerfectHasClickedThisGoal = false
        AutoSkill.PerfectLastLineRotation = nil
        AutoSkill.PerfectLastTick = nil
        AutoSkill.PerfectWasActive = false
        return
    end

    local lr  = line.Rotation % 360
    local gr  = goal.Rotation % 360
    local now = os.clock()

    if not AutoSkill.PerfectWasActive then
        AutoSkill.PerfectWasActive = true
        AutoSkill.PerfectHasClickedThisGoal = false
        AutoSkill.PerfectLastGoalRotation = gr
        AutoSkill.PerfectLastLineRotation = lr
        AutoSkill.PerfectLastTick = now
        return
    end

    if AutoSkill.PerfectLastGoalRotation and math.abs(SC_AngularDelta(AutoSkill.PerfectLastGoalRotation, gr)) > 5 then
        AutoSkill.PerfectHasClickedThisGoal = false
        AutoSkill.PerfectLastLineRotation = nil
        AutoSkill.PerfectLastTick = nil
    end
    AutoSkill.PerfectLastGoalRotation = gr

    if AutoSkill.PerfectHasClickedThisGoal then
        AutoSkill.PerfectLastLineRotation = lr
        AutoSkill.PerfectLastTick = now
        return
    end

    if AutoSkill.PerfectLastLineRotation and AutoSkill.PerfectLastTick then
        local dt = now - AutoSkill.PerfectLastTick
        if dt > 0 then
            -- Perfect: tighter [goal+104, goal+108]
            if SC_CrossedZone(AutoSkill.PerfectLastLineRotation, lr, (gr + 104) % 360, (gr + 108) % 360) then
                AutoSkill.PerfectHasClickedThisGoal = true
                VD_PressSkill()
            end
        end
    end
    AutoSkill.PerfectLastLineRotation = lr
    AutoSkill.PerfectLastTick = now
end

-- Instant mode: snap the needle to the goal and press immediately
local function VD_InstantSkillcheckUpdate()
    if AutoSkill.InstantHasClicked then return end

    local prompt = PlayerGui:FindFirstChild("SkillCheckPromptGui")
        or PlayerGui:FindFirstChild("SkillCheckPromptGui-con")
    if not prompt then return end

    local check = prompt:FindFirstChild("Check")
    if not check or not check.Visible then return end

    local line = check:FindFirstChild("Line")
    local goal = check:FindFirstChild("Goal")
    if not line or not goal then return end

    -- Snap needle to perfect spot (same as KysHub Fallens.lua logic)
    line.Rotation = goal.Rotation + 109

    AutoSkill.InstantHasClicked = true
    task.spawn(function()
        VD_PressSkill()
        task.wait(0.2)
        AutoSkill.InstantHasClicked = false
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

-- ================================================================
-- SKILLCHECK RENDER LOOP — dispatches to the right mode handler
-- ================================================================
RunService.RenderStepped:Connect(function()
    if not ScriptRunning then return end
    if not skillcheckEnabled then return end

    -- Only fire for Survivor team
    if not (LocalPlayer.Team and LocalPlayer.Team.Name == "Survivors") then return end

    if skillcheckMode == "Perfect" then
        VD_PerfectSkillcheckUpdate()
    elseif skillcheckMode == "Instant" then
        VD_InstantSkillcheckUpdate()
    else
        VD_NormalSkillcheckUpdate()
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
if espPlayer then scanTraps(); scanSCPs(); setSCPEnabled(true) end

-- InitializeAutobuy is now replaced by the new 3-mode skillcheck loop above.
-- Keeping the stub so CharacterAdded doesn't error.
function InitializeAutobuy()
    -- no-op: skillcheck handled by RenderStepped loop
end

if tofSilentAim then
    TOF_StartConnection()
    TOF_CreateTargetSelectorUI()
    TOF_EnsureInputs()
end
-- The UI library selects the first tab automatically.
