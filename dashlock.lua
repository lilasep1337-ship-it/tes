-- ============================================
-- DASH LOCK
-- ============================================
-- PC: Langsung aktif pas toggle ON
-- HP: Muncul GUI button di layar
-- ============================================

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera

local LocalPlayer = player

-- ===== VARIABEL =====
local DashLockState = false
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local DashLockGui = nil
local GuiVisible = false
local WatermarkPrinted = false

-- Dash Lock internal
local DashLockData = {
    isAimLocking = false,
    currentTarget = nil,
    lockTimerThread = nil,
    RenderConn = nil,
    InputConn = nil,
    MobileLoop = nil,
    lastAimLockTime = 0,
}

-- ===== HELPER FUNCTIONS =====
local function GetRole()
    local t = LocalPlayer.Team
    return (t and t.Name) or "Unknown"
end

local function IsDownedDash(character)
    if not character then return true end
    if character:GetAttribute("Knocked") == true then return true end
    if character:GetAttribute("IsHooked") == true then return true end
    local hum = character:FindFirstChild("Humanoid")
    if hum and hum.Health <= 0 then return true end
    return false
end

local function GetClosestSurvivor()
    local closestPlayer = nil
    local shortestDistance = math.huge
    local myChar = LocalPlayer.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    
    if not myHRP then return nil end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local humanoid = p.Character:FindFirstChild("Humanoid")
            local isSurvivor = p.Team and p.Team.Name == "Survivors"
            
            if isSurvivor and humanoid and humanoid.Health > 0 and not IsDownedDash(p.Character) then
                local targetHRP = p.Character.HumanoidRootPart
                local distance = (myHRP.Position - targetHRP.Position).Magnitude
                
                if distance < shortestDistance then
                    shortestDistance = distance
                    closestPlayer = p.Character
                end
            end
        end
    end
    return closestPlayer
end

-- ===== TRIGGER LOCK =====
local function TriggerDashLock()
    if DashLockData.isAimLocking then return end
    if tick() - DashLockData.lastAimLockTime < 0.2 then return end
    DashLockData.lastAimLockTime = tick()
    
    if GetRole() == "Killer" then
        DashLockData.currentTarget = GetClosestSurvivor()
        
        if DashLockData.currentTarget and DashLockData.currentTarget:FindFirstChild("HumanoidRootPart") then
            DashLockData.isAimLocking = true
            
            if DashLockData.lockTimerThread then task.cancel(DashLockData.lockTimerThread) end
            
            DashLockData.lockTimerThread = task.delay(2, function()
                DashLockData.isAimLocking = false
                DashLockData.currentTarget = nil
                DashLockData.lockTimerThread = nil
            end)
        end
    end
end

-- ===== UPDATE EFFECT =====
local function UpdateDashLockEffect()
    if DashLockState then
        -- START DASH LOCK
        if DashLockData.RenderConn then DashLockData.RenderConn:Disconnect() end
        if DashLockData.InputConn then DashLockData.InputConn:Disconnect() end
        if DashLockData.MobileLoop then task.cancel(DashLockData.MobileLoop) end
        
        -- RenderStepped untuk lock camera
        DashLockData.RenderConn = RunService.RenderStepped:Connect(function()
            if DashLockData.isAimLocking and DashLockData.currentTarget and DashLockData.currentTarget:FindFirstChild("HumanoidRootPart") then
                local targetPosition = DashLockData.currentTarget.HumanoidRootPart.Position
                local newCameraCFrame = CFrame.lookAt(Camera.CFrame.Position, targetPosition)
                Camera.CFrame = Camera.CFrame:Lerp(newCameraCFrame, 0.6)
            else
                DashLockData.isAimLocking = false
            end
        end)

        -- PC: Klik kanan untuk lock
        DashLockData.InputConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
            if gameProcessed then return end
            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                TriggerDashLock()
            end
        end)

        -- Mobile: Pantau tombol move2
        DashLockData.MobileLoop = task.spawn(function()
            local lastButton = nil
            local buttonConnection = nil
            
            while DashLockState do
                task.wait(1)
                pcall(function()
                    local pGui = LocalPlayer:FindFirstChild("PlayerGui")
                    if pGui then
                        local hiddenMob = pGui:FindFirstChild("Hidden-mob")
                        local move2Btn = hiddenMob and hiddenMob:FindFirstChild("Controls") and hiddenMob.Controls:FindFirstChild("move2")
                        
                        if move2Btn and move2Btn ~= lastButton then
                            if buttonConnection then buttonConnection:Disconnect() end
                            lastButton = move2Btn
                            
                            buttonConnection = move2Btn.InputBegan:Connect(function(input)
                                if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                                    TriggerDashLock()
                                end
                            end)
                        end
                    end
                end)
            end
        end)
        
        -- PRINT 1 KALI DI CONSOLE
        if not WatermarkPrinted then
            WatermarkPrinted = true
            print("CUQY PUQY DASH LOCK")
        end
        
    else
        -- STOP DASH LOCK
        if DashLockData.RenderConn then 
            DashLockData.RenderConn:Disconnect() 
            DashLockData.RenderConn = nil
        end
        if DashLockData.InputConn then 
            DashLockData.InputConn:Disconnect() 
            DashLockData.InputConn = nil
        end
        if DashLockData.MobileLoop then 
            task.cancel(DashLockData.MobileLoop) 
            DashLockData.MobileLoop = nil
        end
        DashLockData.isAimLocking = false
        DashLockData.currentTarget = nil
        if DashLockData.lockTimerThread then
            task.cancel(DashLockData.lockTimerThread)
            DashLockData.lockTimerThread = nil
        end
    end
    
    -- Update GUI button
    pcall(function()
        if DashLockGui then
            local frame = DashLockGui:FindFirstChild("Frame")
            if frame then
                local btn = frame:FindFirstChild("ActionButton")
                local stroke = frame:FindFirstChild("UIStroke")
                if btn then
                    if DashLockState then
                        btn.Text = "DASH LOCK [ON]"
                        btn.TextColor3 = Color3.fromRGB(180, 255, 180)
                        btn.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
                    else
                        btn.Text = "DASH LOCK [OFF]"
                        btn.TextColor3 = Color3.fromRGB(200, 200, 200)
                        btn.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
                    end
                end
                if stroke then
                    stroke.Color = DashLockState and Color3.fromRGB(100, 200, 100) or Color3.fromRGB(90, 90, 95)
                end
            end
        end
    end)
end

-- ===== TOGGLE =====
local function ToggleDashLock()
    DashLockState = not DashLockState
    UpdateDashLockEffect()
end

-- ===== GUI =====
local function createGUI()
    if DashLockGui then DashLockGui:Destroy(); DashLockGui = nil end
    
    if not isMobile then return end
    
    local parent = CoreGui
    
    local gui = Instance.new("ScreenGui")
    gui.Name = "DashLockCustomGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = parent
    gui.Enabled = false
    
    local frame = Instance.new("Frame")
    frame.Name = "Frame"
    frame.Parent = gui
    frame.Size = UDim2.fromOffset(110, 36)
    frame.Position = UDim2.fromScale(0.85, 0.49)
    frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    frame.BackgroundTransparency = 0.1
    frame.Active = true
    frame.BorderSizePixel = 0
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    
    local stroke = Instance.new("UIStroke")
    stroke.Name = "UIStroke"
    stroke.Parent = frame
    stroke.Color = Color3.fromRGB(90, 90, 95)
    stroke.Thickness = 1.5
    stroke.Transparency = 0.2
    
    local button = Instance.new("TextButton")
    button.Name = "ActionButton"
    button.Size = UDim2.new(1, 0, 1, 0)
    button.Text = "DASH LOCK [OFF]"
    button.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.TextColor3 = Color3.fromRGB(200, 200, 200)
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Parent = frame
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
    
    -- DRAG
    local dragging, dragMoved, canDrag = false, false, false
    local dragStart, startPos, holdThread = nil, nil, nil
    
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragMoved = false
            canDrag = false
            dragStart = input.Position
            startPos = frame.Position
            if holdThread then task.cancel(holdThread) end
            holdThread = task.delay(0.18, function()
                if dragging then canDrag = true end
            end)
        end
    end)
    
    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if holdThread then task.cancel(holdThread) end
            if dragging and not dragMoved then
                ToggleDashLock()
            end
            dragging = false
            dragMoved = false
            canDrag = false
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and canDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            if not dragMoved and (math.abs(delta.X) > 18 or math.abs(delta.Y) > 18) then
                dragMoved = true
            end
            if dragMoved then
                frame.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end
    end)
    
    DashLockGui = gui
    GuiVisible = false
    if DashLockGui then
        DashLockGui.Enabled = false
    end
    UpdateDashLockEffect()
end

-- ===== SHOW/HIDE GUI =====
local function showGUI()
    if not isMobile then return end
    if DashLockGui then
        DashLockGui.Enabled = true
        GuiVisible = true
        UpdateDashLockEffect()
    else
        createGUI()
        if DashLockGui then
            DashLockGui.Enabled = true
            GuiVisible = true
        end
    end
end

local function hideGUI()
    if DashLockGui then
        DashLockGui.Enabled = false
        GuiVisible = false
    end
end

-- ===== KEYBIND V =====
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.V then
        ToggleDashLock()
    end
end)

-- ===== CHARACTER ADDED =====
player.CharacterAdded:Connect(function()
    task.wait(1)
    if DashLockState then
        DashLockState = false
        UpdateDashLockEffect()
    end
    if isMobile and DashLockGui and DashLockGui.Parent then
        DashLockGui.Enabled = (GuiVisible == true)
        if GuiVisible then
            UpdateDashLockEffect()
        end
    end
end)

-- ===== INIT =====
task.spawn(function()
    task.wait(1)
    if isMobile then
        createGUI()
        GuiVisible = false
        if DashLockGui then
            DashLockGui.Enabled = false
        end
    end
end)

-- ===== PUBLIC API =====
return {
    Toggle = ToggleDashLock,
    Enable = function() 
        if not DashLockState then ToggleDashLock() end
    end,
    Disable = function() 
        if DashLockState then ToggleDashLock() end
    end,
    IsActive = function() return DashLockState end,
    ShowGUI = showGUI,
    HideGUI = hideGUI,
}
