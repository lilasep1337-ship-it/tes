--[[ ==========================================================================
  TOF PATCH for your WORKING script (xDTaraZz UI kept, menu code untouched)
  3 edits. Everything else in your file stays exactly as it is.
========================================================================== ]]


--[[ ---------------------------------------------------------------------
  EDIT 1 of 3 — TOP OF FILE
  REPLACE these lines:

    -- double-init guard
    if _G.HANGMA_LOADED then
        warn("[HANGMA] Already loaded. Unload first.")
        return
    end
    _G.HANGMA_LOADED = true

  WITH:
---------------------------------------------------------------------- ]]

-- re-exec: unload the previous run instead of silently returning
if type(_G.HANGMA_UNLOAD) == "function" then
    pcall(_G.HANGMA_UNLOAD)
    task.wait(0.2)
end
_G.HANGMA_LOADED = true


--[[ ---------------------------------------------------------------------
  EDIT 2 of 3 — directly AFTER the end of  local function _doUnload() ... end
  (the line that is  print("[HANGMA] Unloaded.")  then  end ), ADD:
---------------------------------------------------------------------- ]]

_G.HANGMA_UNLOAD = _doUnload


--[[ ---------------------------------------------------------------------
  EDIT 3 of 3 — THE MAIN FIX
  In section  "SILENT AIM (PISTOL)", KEEP everything from
      local pistolVelocityCache = {}
  down to and including
      _G.HANGMA_TOF_CLEAR_LASER = clearPistolLaser
  DELETE everything after that line, up to and including
      if not pistolUIOk then
          warn("[HANGMA AIM] UI aim tidak berhasil dibuat; ...")
      end
  (that deletes: isExactToFRemote, ensurePistolBulletBlockHook, doSilentPistolShot,
   setPistolAimHold, bindPistolMobileGui, updatePistolAim, savePistolConfig and the
   whole pistolUI pcall) — and PASTE the block below in its place.
  Leave  local function doReset() ...  and everything after it untouched.
---------------------------------------------------------------------- ]]

local tofRemote = nil
local tofRemoteCheckedAt = 0

-- Receives the packed args of the GAME'S OWN FireServer call on the ToF remote.
-- Returns new packed args (direction replaced) or nil to leave the shot untouched.
-- ASSUMPTION: the game's call carries a unit-length Vector3 direction (taken from
-- your old synthetic call FireServer(gun, direction.Unit)). If none is found the
-- shot passes through unchanged.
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

-- Namecall hook: it never fires anything. It only rewrites the direction of a
-- shot the game already fires on the ToF remote. State lives in pistolBlockHookState
-- so your existing _doUnload / doReset keep working unchanged.
local function installTofHook()
    if pistolBlockHookState and pistolBlockHookState.installed then
        pistolBlockHookState.active = true
        pistolBlockHookState.redirect = tofRedirect
        pistolBlockHookState.remote = tofRemote
        return true
    end
    local existing = _G.HANGMA_TOF_HOOK
    if type(existing) == "table" and existing.installed and type(existing.original) == "function" then
        existing.active = true
        existing.redirect = tofRedirect
        existing.remote = tofRemote
        pistolBlockHookState = existing
        return true
    end
    if pistolBlockHookFailed then return false end
    if type(hookmetamethod) ~= "function" then
        pistolBlockHookFailed = true
        warn("[HANGMA ToF] hookmetamethod is not available: Silent Aim cannot redirect the game's shot. Nothing will be fired automatically.")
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
        pistolBlockHookFailed = true
        warn("[HANGMA ToF] failed to install the namecall hook: " .. tostring(original))
        return false
    end
    state.original = original
    state.installed = true
    _G.HANGMA_TOF_HOOK = state
    pistolBlockHookState = state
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
        if pistolBlockHookState then pistolBlockHookState.remote = tofRemote end
    end
    if pistolSilentAim and not pistolBlockHookState and not pistolBlockHookFailed then installTofHook() end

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

-- ToF logic goes live HERE, outside the UI pcall: it works even if the AIM tab fails to build.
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

-- UI only: toggles that write the variables above (Block Peluru removed on purpose)
local pistolAimTab, pistolAimGroup
local pistolUIOk, pistolUIError = pcall(function()
    pistolAimTab = window:AddTab("AIM", "crosshair", "Silent Aim dan kontrol ToF")
    pistolAimGroup = pistolAimTab:AddLeftGroupbox("Silent Aim (Pistol)", "crosshair")
    pistolSilentOption = pistolAimGroup:AddToggle("HangmaPistolSilentAim", {
        Text = "Silent Aim Twist of Fate", Default = pistolSilentAim,
        Callback = function(value)
            pistolSilentAim = value == true
            if pistolSilentAim then installTofHook() else setPistolLaserVisible(false) end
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
end)
if not pistolUIOk then
    warn("[HANGMA AIM] UI aim tidak berhasil dibuat; menu dasar tetap dipertahankan: " .. tostring(pistolUIError))
end
