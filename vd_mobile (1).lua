local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer
local HttpService = game:GetService("HttpService")
local ConfigValues = {}
local ConfigPending = {}
-- Single top-level table (Lua allows at most 200 locals per chunk): live UI controls + config helpers.
local ConfigCore = { Controls = {}, ToggleKeys = {} } -- Live controls and keys that must never persist as enabled
ConfigCore.MenuLogoURL = "https://i.ibb.co.com/B2BVy7VN/IMG-7255.jpg"
ConfigCore.MenuLogoFile = "CUQYPUQY_MenuLogo.jpg"
function ConfigCore.getMenuLogoAsset()
    local asset = ConfigCore.MenuLogoURL
    pcall(function()
        if type(writefile) == "function" and type(getcustomasset) == "function" then
            if type(isfile) ~= "function" or not isfile(ConfigCore.MenuLogoFile) then
                writefile(ConfigCore.MenuLogoFile, game:HttpGet(ConfigCore.MenuLogoURL))
            end
            asset = getcustomasset(ConfigCore.MenuLogoFile)
        elseif type(writefile) == "function" and type(getsynasset) == "function" then
            if type(isfile) ~= "function" or not isfile(ConfigCore.MenuLogoFile) then
                writefile(ConfigCore.MenuLogoFile, game:HttpGet(ConfigCore.MenuLogoURL))
            end
            asset = getsynasset(ConfigCore.MenuLogoFile)
        end
    end)
    return asset
end

-- ============================================================
-- PREMIUM LOCK (level 1: key check di dalam script)
-- Ganti isi Keys dengan key premium kamu (boleh lebih dari satu).
-- Fitur terkunci: Silent Aim TOF, Silent Veil V1, Silent Veil V2.
-- ============================================================
ConfigCore.Premium = {
    Keys = { ["cuqy"] = true },
    Unlocked = true,
    Refreshers = {},
    Paths = { "CuqyPuqy/PremiumKey.txt", "CuqyPuqy.txt" },
    Locked = {
        ["Survivor / Enable Silent Aim TOF"] = true,
        ["Killer / Veil Enabled"] = true,
        ["Killer / Veil V2 Enabled"] = true,
    },
}
function ConfigCore.Premium.IsLocked(key)
    return key ~= nil and ConfigCore.Premium.Locked[tostring(key)] == true and not ConfigCore.Premium.Unlocked
end
function ConfigCore.Premium.Notice()
    local manager = ConfigCore.Manager
    if manager and type(manager.Notify) == "function" then
        manager.Notify("[PREMIUM] Fitur terkunci. Masukkan key di tab Settings > Premium")
    end
end
function ConfigCore.Premium.Save(k)
    -- Key cuma disimpan di memori executor: aktif selama executor belum ditutup,
    -- dan harus dimasukin ulang setelah executor ditutup.
    pcall(function() getgenv().CUQYPUQY_PremiumKey = k end)
end
function ConfigCore.Premium.TryUnlock(text, noSave)
    local k = tostring(text or "")
    k = k:gsub("^%s+", "")
    k = k:gsub("%s+$", "")
    if k ~= "" and ConfigCore.Premium.Keys[k] == true then
        ConfigCore.Premium.Unlocked = true
        if not noSave then ConfigCore.Premium.Save(k) end
        for _, refresh in ipairs(ConfigCore.Premium.Refreshers) do pcall(refresh) end
        return true
    end
    return false
end
-- Bersihin file key dari versi lama supaya gak auto-unlock dari file.
pcall(function()
    if type(isfile) == "function" and type(delfile) == "function" then
        for _, path in ipairs(ConfigCore.Premium.Paths) do
            pcall(function() if isfile(path) then delfile(path) end end)
        end
    end
end)
-- Auto-unlock kalau key sudah dimasukin di sesi executor yang sama.
pcall(function()
    local saved = nil
    pcall(function() saved = getgenv().CUQYPUQY_PremiumKey end)
    if saved then ConfigCore.Premium.TryUnlock(saved, true) end
end)

local HubName = "CUQYPUQY"
local HubSubtitle = "Violence Disctric"

local Lucide
pcall(function()
    Lucide = loadstring(game:HttpGet(
        "https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau"
    ))()
end)

local Callbacks = {}

local Theme = {
    Background = Color3.fromRGB(0, 0, 0),
    Sidebar = Color3.fromRGB(0, 0, 0),
    Panel = Color3.fromRGB(0, 0, 0),
    Section = Color3.fromRGB(0, 0, 0),
    Control = Color3.fromRGB(9, 9, 11),
    Hover = Color3.fromRGB(20, 20, 24),
    Stroke = Color3.fromRGB(58, 58, 66),
    White = Color3.fromRGB(235, 235, 240),
    Text = Color3.fromRGB(245, 245, 248),
    Muted = Color3.fromRGB(140, 140, 150),
    Accent = Color3.fromRGB(238, 238, 242),
    Red = Color3.fromRGB(238, 90, 90),
    On = Color3.fromRGB(200, 200, 206),
    Off = Color3.fromRGB(34, 34, 39),
}

local function make(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return make("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

local function stroke(parent, color, thickness, transparency)
    return make("UIStroke", {
        Color = color or Theme.Stroke,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function pad(parent, left, right, top, bottom)
    return make("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
    }, parent)
end

local function listLayout(parent, direction, gap)
    return make("UIListLayout", {
        FillDirection = direction or Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, gap or 0),
    }, parent)
end

local UIAnimationsEnabled = true
local CompactModeEnabled = true

local function tween(object, properties, duration)
    local speed = UIAnimationsEnabled and (duration or 0.16) or 0
    TweenService:Create(object, TweenInfo.new(speed, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), properties):Play()
end

-- Animasi buka/tutup halus untuk frame ber-tinggi tetap (dropdown, color picker).
function ConfigCore.smoothReveal(frame, show, fullHeight)
    local token = (frame:GetAttribute("SmoothToken") or 0) + 1
    frame:SetAttribute("SmoothToken", token)
    if not UIAnimationsEnabled then
        frame.Visible = show
        frame.Size = UDim2.new(frame.Size.X.Scale, frame.Size.X.Offset, 0, fullHeight)
        return
    end
    frame.ClipsDescendants = true
    local startH = frame.Visible and frame.AbsoluteSize.Y or 0
    if show then
        frame.Size = UDim2.new(frame.Size.X.Scale, frame.Size.X.Offset, 0, startH)
        frame.Visible = true
    end
    local t = TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        { Size = UDim2.new(frame.Size.X.Scale, frame.Size.X.Offset, 0, show and fullHeight or 0) })
    t.Completed:Connect(function(state)
        if token ~= frame:GetAttribute("SmoothToken") or state ~= Enum.PlaybackState.Completed then return end
        if not show then
            frame.Visible = false
            frame.Size = UDim2.new(frame.Size.X.Scale, frame.Size.X.Offset, 0, fullHeight)
        end
    end)
    t:Play()
end

-- Animasi buka/tutup halus untuk isi section (tinggi otomatis).
function ConfigCore.smoothSection(content, show)
    local token = (content:GetAttribute("SmoothToken") or 0) + 1
    content:SetAttribute("SmoothToken", token)
    local function finish()
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.Size = UDim2.new(1, 0, 0, 0)
        content.Visible = show
    end
    if not UIAnimationsEnabled then finish() return end
    local layout = content:FindFirstChildOfClass("UIListLayout")
    local padObj = content:FindFirstChildOfClass("UIPadding")
    local fullH = layout and (layout.AbsoluteContentSize.Y + (padObj and (padObj.PaddingTop.Offset + padObj.PaddingBottom.Offset) or 0)) or 0
    if fullH <= 0 then finish() return end
    local startH = content.Visible and content.AbsoluteSize.Y or 0
    content.AutomaticSize = Enum.AutomaticSize.None
    content.ClipsDescendants = true
    content.Size = UDim2.new(1, 0, 0, startH)
    content.Visible = true
    local t = TweenService:Create(content, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        { Size = UDim2.new(1, 0, 0, show and fullH or 0) })
    t.Completed:Connect(function(state)
        if token ~= content:GetAttribute("SmoothToken") or state ~= Enum.PlaybackState.Completed then return end
        finish()
    end)
    t:Play()
end

local function addIcon(parent, iconName, size, color, position, anchor)
    if Lucide and type(Lucide.ImageLabel) == "function" then
        local ok, icon = pcall(function()
            return Lucide.ImageLabel(iconName, size or 22, {
                BackgroundTransparency = 1,
                ImageColor3 = color or Theme.Muted,
                Size = UDim2.fromOffset(size or 22, size or 22),
                Position = position or UDim2.new(),
                AnchorPoint = anchor or Vector2.zero,
                Parent = parent,
            })
        end)
        if ok and icon then
            icon.ImageColor3 = color or Theme.Muted
            return icon
        end
    end
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(size or 22, size or 22),
        Position = position or UDim2.new(),
        AnchorPoint = anchor or Vector2.zero,
        Text = "",
        TextColor3 = color or Theme.Muted,
        TextSize = 24,
        Font = Enum.Font.GothamBold,
    }, parent)
end

-- Remember the latest value of a control. If the key came from a loaded config (ConfigPending),
-- keep that entry in sync so rebuilding the page shows the current value instead of the hard-coded default.
function ConfigCore.remember(key, value)
    if key == nil then return end
    key = tostring(key)
    ConfigValues[key] = value
    if ConfigPending[key] ~= nil then ConfigPending[key] = value end
    -- Simpan perubahan terakhir secara otomatis setelah kontrol selesai berubah.
    if ConfigCore.ScheduleAutoSave then ConfigCore.ScheduleAutoSave() end
end

-- Value restored from a loaded config for a page that was not built at load time.
function ConfigCore.takePending(key, fallback)
    if key == nil then return fallback end
    key = tostring(key)
    local value = ConfigPending[key]
    -- Halaman di-build ulang saat pindah tab / UI refresh: pakai nilai terakhir yang diingat
    -- supaya toggle yang sudah ON tetap ON (permanen) sampai user sendiri yang mematikan.
    if value == nil then value = ConfigValues[key] end
    if value == nil then return fallback end
    return value
end

function ConfigCore.toColor3(value)
    if typeof(value) == "Color3" then return value end
    if type(value) == "table" and value.__color3 then
        return Color3.new(tonumber(value.r) or 1, tonumber(value.g) or 1, tonumber(value.b) or 1)
    end
    return nil
end

-- Register a control so the config manager can read it (Get) and apply it to the UI (Set).
function ConfigCore.registerControl(key, handle, row)
    if key == nil then return end
    key = tostring(key)
    ConfigCore.Controls[key] = handle
    row.Destroying:Connect(function()
        if ConfigCore.Controls[key] == handle then ConfigCore.Controls[key] = nil end
    end)
end

-- transient = one-shot actions (buttons): run the callback but never store/save the value in a config.
local function invokeCallback(key, value, transient)
    if value == true and ConfigCore.Premium.IsLocked(key) then return end
    if not transient then ConfigCore.remember(key, value) end
    local callback = Callbacks[key]
    if typeof(callback) == "function" then
        task.spawn(function()
            local ok, err = pcall(callback, value)
            if not ok then warn("Callback error:", err) end
        end)
    end
end

local GUIParent
pcall(function()
    if typeof(gethui) == "function" then GUIParent = gethui() end
end)
if not GUIParent then pcall(function() GUIParent = CoreGui end) end
if not GUIParent then GUIParent = LocalPlayer:WaitForChild("PlayerGui") end

local old = GUIParent:FindFirstChild("CUQYPUQY_UI")
if old then old:Destroy() end

local ScreenGui = make("ScreenGui", {
    Name = "CUQYPUQY_UI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, GUIParent)

local camera = workspace.CurrentCamera
local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
local baseWidth, baseHeight = 700, 425
local fitX = math.max(1, viewport.X - 32) / baseWidth
-- Area aman: sisakan ruang di bawah bar/tombol Roblox (kiri atas) supaya hub tidak ketutup.
-- (disimpan di ConfigCore, bukan local baru, supaya tidak menambah jumlah local di chunk utama)
do
    local topSafe = 58
    pcall(function() topSafe = math.max(58, game:GetService("GuiService"):GetGuiInset().Y) end)
    local edgeMargin = 12
    ConfigCore.TopSafe = topSafe
    ConfigCore.FitY = math.max(1, viewport.Y - topSafe - edgeMargin * 2) / baseHeight
    -- posisi tengah area aman (geser turun setengah tinggi bar atas)
    ConfigCore.MainStartPos = UDim2.new(0.5, 0, 0.5, topSafe / 2)
end
local fitY = ConfigCore.FitY
local scaleFactor = math.clamp(math.min(fitX, fitY, 1), 0.4, 1)
local UIScale = make("UIScale", { Scale = scaleFactor }, nil)

local Main = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = ConfigCore.MainStartPos,
    Size = UDim2.fromOffset(baseWidth, baseHeight),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, ScreenGui)
UIScale.Parent = Main
corner(Main, 19)
stroke(Main, Color3.fromRGB(225, 225, 232), 1.4, 0.05)

------------------------------------------------------------------
-- SIDEBAR
------------------------------------------------------------------
local Sidebar = make("Frame", {
    Name = "Sidebar",
    BackgroundColor3 = Theme.Sidebar,
    BorderSizePixel = 0,
    Size = UDim2.new(0, 172, 1, 0),
}, Main)
corner(Sidebar, 19)
-- tutup sisi kanan sidebar supaya tepi dalam tetap lurus
make("Frame", {
    BackgroundColor3 = Theme.Sidebar,
    BorderSizePixel = 0,
    Position = UDim2.new(1, -30, 0, 0),
    Size = UDim2.new(0, 30, 1, 0),
}, Sidebar)
make("Frame", {
    BackgroundColor3 = Color3.fromRGB(225, 225, 232),
    BorderSizePixel = 0,
    Position = UDim2.new(1, -1.5, 0, 0),
    Size = UDim2.new(0, 1.5, 1, 0),
}, Sidebar)

local Brand = make("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(1, 0, 0, 58),
}, Sidebar)
local SidebarLogo = make("ImageLabel", {
    Name = "CUQYPUQYLogo",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(7, 5),
    Size = UDim2.fromOffset(48, 48),
    Image = ConfigCore.getMenuLogoAsset(),
    ScaleType = Enum.ScaleType.Crop,
    ClipsDescendants = true,
    BorderSizePixel = 0,
}, Brand)
corner(SidebarLogo, 99)
make("TextLabel", {
    Name = "BrandName",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(61, 0),
    Size = UDim2.new(1, -67, 1, 0),
    Text = "CUQYPUQY",
    TextColor3 = Theme.Text,
    TextSize = 18,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, Brand)

local SearchBox = make("Frame", {
    Position = UDim2.fromOffset(12, 62),
    Size = UDim2.new(1, -24, 0, 36),
    BackgroundColor3 = Theme.Control,
    BorderSizePixel = 0,
}, Sidebar)
corner(SearchBox, 9)
stroke(SearchBox, Color3.new(1, 1, 1), 1.2, 0)
addIcon(SearchBox, "search", 15, Theme.Muted, UDim2.fromOffset(11, 10))
local SearchInput = make("TextBox", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(34, 0),
    Size = UDim2.new(1, -40, 1, 0),
    ClearTextOnFocus = false,
    PlaceholderText = "Search",
    PlaceholderColor3 = Theme.Muted,
    Text = "",
    TextColor3 = Theme.Text,
    TextSize = 12,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
}, SearchBox)

local NavScroll = make("ScrollingFrame", {
    Name = "Navigation",
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(10, 110),
    Size = UDim2.new(1, -20, 1, -186),
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, Sidebar)
listLayout(NavScroll, Enum.FillDirection.Vertical, 4)

make("Frame", {
    BackgroundColor3 = Color3.fromRGB(225, 225, 232),
    BorderSizePixel = 0,
    Position = UDim2.new(0, 12, 1, -66),
    Size = UDim2.new(1, -24, 0, 1.5),
}, Sidebar)
local Profile = make("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 12, 1, -58),
    Size = UDim2.new(1, -24, 0, 48),
}, Sidebar)
local Avatar = make("ImageLabel", {
    BackgroundColor3 = Theme.Control,
    Size = UDim2.fromOffset(38, 38),
    Position = UDim2.fromOffset(0, 5),
    Image = "",
    ScaleType = Enum.ScaleType.Crop,
}, Profile)
corner(Avatar, 8)
stroke(Avatar, Color3.fromRGB(225, 225, 232), 1.4)
pcall(function()
    Avatar.Image = Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
end)
make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(46, 7),
    Size = UDim2.new(1, -46, 0, 17),
    Text = LocalPlayer.DisplayName or LocalPlayer.Name,
    TextColor3 = Theme.Text,
    TextSize = 12,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, Profile)
make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(46, 24),
    Size = UDim2.new(1, -46, 0, 15),
    Text = HubSubtitle,
    TextColor3 = Theme.Muted,
    TextSize = 10,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, Profile)

------------------------------------------------------------------
-- RIGHT SIDE
------------------------------------------------------------------
local Right = make("Frame", {
    Name = "RightContent",
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 173, 0, 0),
    Size = UDim2.new(1, -173, 1, 0),
}, Main)

local PageHeader = make("Frame", {
    BackgroundTransparency = 1,
    Size = UDim2.new(1, 0, 0, 50),
}, Right)
make("Frame", {
    BackgroundColor3 = Color3.fromRGB(225, 225, 232),
    BorderSizePixel = 0,
    Position = UDim2.new(0, 0, 1, -1),
    Size = UDim2.new(1, 0, 0, 1.5),
}, PageHeader)
local PageTitleIcon = make("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(16, 14),
    Size = UDim2.fromOffset(22, 22),
}, PageHeader)
local PageTitle = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(46, 0),
    Size = UDim2.new(1, -170, 1, 0),
    Text = "Survivor",
    TextColor3 = Theme.Text,
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, PageHeader)

local function headerButton(iconName, xOffset)
    local b = make("TextButton", {
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, xOffset, 0, 13),
        Size = UDim2.fromOffset(24, 24),
        Text = "",
    }, PageHeader)
    addIcon(b, iconName, 16, Theme.Muted, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
    return b
end
local LockBtn = headerButton("lock-open", -92)
local Minimize = headerButton("minus", -64)
local Close = headerButton("x", -36)

local Columns = make("Frame", {
    Name = "Columns",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(12, 60),
    Size = UDim2.new(1, -24, 1, -70),
}, Right)
make("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 10),
}, Columns)

local function createColumn(parent, order)
    local column = make("ScrollingFrame", {
        Name = "Column" .. order,
        LayoutOrder = order,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Size = UDim2.new(0.5, -5, 1, 0),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Muted,
    }, parent)
    pad(column, 0, 6, 0, 0)
    listLayout(column, Enum.FillDirection.Vertical, 10)
    return column
end
local LeftColumn = createColumn(Columns, 1)
local RightColumn = createColumn(Columns, 2)

------------------------------------------------------------------
-- COMPONENTS
------------------------------------------------------------------
local function section(parent, titleText, openByDefault)
    -- Border groupbox digambar pakai frame bertumpuk (bukan UIStroke) supaya tetap kelihatan
    -- walau groupbox terpotong di tepi area scroll (UIStroke suka hilang kalau terpotong).
    local outer = make("Frame", {
        Name = "Section_" .. titleText:gsub("%W", ""),
        BackgroundColor3 = Color3.fromRGB(222, 222, 229),
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, parent)
    corner(outer, 9)
    pad(outer, 1, 1, 1, 1)
    local fill = make("Frame", {
        Name = "Fill",
        BackgroundColor3 = Theme.Section,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, outer)
    corner(fill, 8)
    listLayout(fill, Enum.FillDirection.Vertical, 0)

    local header = make("TextButton", {
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 38),
        Text = "",
        LayoutOrder = 1,
    }, fill)
    make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -44, 1, 0),
        Text = titleText,
        TextColor3 = Theme.Text,
        TextSize = 9,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, header)
    local arrow = addIcon(header, "chevron-down", 16, Theme.Muted, UDim2.new(1, -20, 0.5, 0), Vector2.new(0.5, 0.5))
    make("Frame", {
        BackgroundColor3 = Color3.fromRGB(225, 225, 232),
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 10, 1, 0),
        Size = UDim2.new(1, -20, 0, 1.5),
    }, header)

    local content = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = true, -- selalu kebuka
        LayoutOrder = 2,
    }, fill)
    pad(content, 12, 12, 6, 10)
    listLayout(content, Enum.FillDirection.Vertical, 4)

    local expanded = true
    arrow.Rotation = expanded and 0 or -90
    header.MouseButton1Click:Connect(function()
        expanded = not expanded
        ConfigCore.smoothSection(content, expanded)
        tween(arrow, { Rotation = expanded and 0 or -90 }, 0.16)
    end)
    return content
end

-- Toast ON/OFF saat toggle diubah user (gaya sama dengan notif Config Manager).
function ConfigCore.toggleToast(label, state)
    local manager = ConfigCore.Manager
    if manager and type(manager.Notify) == "function" then
        manager.Notify(tostring(label), state and "[ON] " or "[OFF] ")
    end
end

local function addToggle(parent, label, defaultValue, key, subLabel)
    local state = ConfigCore.takePending(key, defaultValue) == true
    if ConfigCore.Premium.IsLocked(key) then state = false end
    if key then
        ConfigValues[tostring(key)] = state
        ConfigCore.ToggleKeys[tostring(key)] = true
    end
    local row = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, subLabel and 42 or 34),
    }, parent)
    local rowLabel = make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, subLabel and 4 or 0),
        Size = UDim2.new(1, -56, 0, subLabel and 18 or 34),
        Text = ConfigCore.Premium.IsLocked(key) and (label .. "  [PREMIUM]") or label,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    if ConfigCore.Premium.IsLocked(key) then
        table.insert(ConfigCore.Premium.Refreshers, function() rowLabel.Text = label end)
    end
    if subLabel then
        make("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 22),
            Size = UDim2.new(1, -56, 0, 14),
            Text = subLabel,
            TextColor3 = Theme.Muted,
            TextSize = 9,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
    end
    local button = make("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = state and Theme.On or Theme.Off,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(40, 22),
        Text = "",
    }, row)
    corner(button, 99)
    local knob = make("Frame", {
        BackgroundColor3 = Color3.fromRGB(250, 250, 252),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
    }, button)
    corner(knob, 99)

    local function setValue(value, silent)
        if value == true and ConfigCore.Premium.IsLocked(key) then value = false end
        state = value == true
        ConfigCore.remember(key, state)
        tween(button, { BackgroundColor3 = state and Theme.On or Theme.Off }, 0.16)
        tween(knob, { Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, 0.16)
        if not silent then invokeCallback(key or label, state) end
    end
    button.MouseButton1Click:Connect(function()
        if not state and ConfigCore.Premium.IsLocked(key) then
            ConfigCore.Premium.Notice()
            return
        end
        setValue(not state)
        ConfigCore.toggleToast(label, state)
    end)
    local handle = { Set = setValue, Get = function() return state end, Instance = row, IsToggle = true }
    ConfigCore.registerControl(key, handle, row)
    return handle
end

local function addKeybind(parent, label, default, key)
    local current = tostring(ConfigCore.takePending(key, default or "None"))
    if key then ConfigValues[tostring(key)] = current end
    local listening = false
    local row = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
    }, parent)
    make("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -66, 1, 0),
        Text = label,
        TextColor3 = Theme.Muted,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local button = make("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Theme.Control,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(52, 28),
        Text = current,
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
    }, row)
    corner(button, 8)
    stroke(button, Color3.new(1, 1, 1), 1.4, 0)
    button.MouseButton1Click:Connect(function()
        listening = true
        ConfigCore.CapturingKeybind = true
        button.Text = "..."
    end)
    local conn = UserInputService.InputBegan:Connect(function(input)
        if not listening then return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            listening = false
            ConfigCore.CapturingKeybind = false
            current = input.KeyCode == Enum.KeyCode.Escape and "None" or input.KeyCode.Name
            button.Text = current
            invokeCallback(key or label, current)
        end
    end)
    row.Destroying:Connect(function()
        conn:Disconnect()
        if listening then ConfigCore.CapturingKeybind = false end
    end)
    local function setKey(value, silent)
        current = tostring(value == nil and "None" or value)
        button.Text = current
        ConfigCore.remember(key, current)
        if not silent then invokeCallback(key or label, current) end
    end
    ConfigCore.registerControl(key, { Set = setKey, Get = function() return current end, Instance = row }, row)
    return row
end

local function addSlider(parent, label, minimum, maximum, defaultValue, suffix, key, precision)
    local minValue, maxValue = minimum or 0, maximum or 100
    local value = math.clamp(tonumber(ConfigCore.takePending(key, defaultValue)) or defaultValue or minValue, minValue, maxValue)
    if key then ConfigValues[tostring(key)] = value end
    local scale = 10 ^ (precision == nil and 1 or math.clamp(tonumber(precision) or 1, 0, 3))
    local row = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 54),
    }, parent)
    make("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -60, 0, 26),
        Text = label,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local valueLabel = make("TextLabel", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(58, 26),
        Text = tostring(value) .. (suffix or ""),
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    local bar = make("TextButton", {
        AutoButtonColor = false,
        Text = "",
        BackgroundColor3 = Theme.Off,
        Position = UDim2.fromOffset(0, 36),
        Size = UDim2.new(1, -8, 0, 5),
    }, row)
    corner(bar, 99)
    local fill = make("Frame", {
        BackgroundColor3 = Theme.White,
        BorderSizePixel = 0,
        Size = UDim2.new((value - minValue) / math.max(1, maxValue - minValue), 0, 1, 0),
    }, bar)
    corner(fill, 99)
    local dot = make("Frame", {
        BackgroundColor3 = Color3.fromRGB(250, 250, 252),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new((value - minValue) / math.max(1, maxValue - minValue), 0, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
    }, bar)
    corner(dot, 99)

    local dragging = false
    local function applyValue(newValue, silent)
        newValue = tonumber(newValue)
        if not newValue then return false end
        value = math.floor(math.clamp(newValue, minValue, maxValue) * scale + 0.5) / scale
        local progress = (value - minValue) / math.max(1, maxValue - minValue)
        fill.Size = UDim2.new(progress, 0, 1, 0)
        dot.Position = UDim2.new(progress, 0, 0.5, 0)
        valueLabel.Text = tostring(value) .. (suffix or "")
        ConfigCore.remember(key, value)
        if not silent then invokeCallback(key or label, value) end
        return true
    end
    local function setFromX(x)
        local alpha = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
        applyValue(minValue + (maxValue - minValue) * alpha)
    end
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
        end
    end)
    local c1 = UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
    local c2 = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    row.Destroying:Connect(function() c1:Disconnect() c2:Disconnect() end)
    ConfigCore.registerControl(key, { Set = applyValue, Get = function() return value end, Instance = row }, row)
    return row
end

-- Dropdown dibuat seperti kartu: label kecil di atas, nilai terpilih di bawah
local function addDropdown(parent, label, options, defaultOption, key)
    local selected = defaultOption or options[1] or "Select"
    do
        local pending = ConfigCore.takePending(key, nil)
        if pending ~= nil and table.find(options, pending) then selected = pending end
    end
    if key then ConfigValues[tostring(key)] = selected end
    local row = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, parent)
    listLayout(row, Enum.FillDirection.Vertical, 4)

    local head = make("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Theme.Section,
        Size = UDim2.new(1, 0, 0, 52),
        Text = "",
        LayoutOrder = 1,
    }, row)
    corner(head, 8)
    stroke(head, Color3.new(1, 1, 1), 1.4, 0.05)
    make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(10, 6),
        Size = UDim2.new(1, -36, 0, 16),
        Text = label,
        TextColor3 = Theme.Muted,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, head)
    local selectedText = make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(10, 26),
        Size = UDim2.new(1, -36, 0, 18),
        Text = selected,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, head)
    local chev = addIcon(head, "chevron-down", 14, Theme.Muted, UDim2.new(1, -16, 0.5, 6), Vector2.new(0.5, 0.5))

    local optionsFrame = make("Frame", {
        BackgroundColor3 = Theme.Control,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, #options * 30 + 8),
        Visible = false,
        LayoutOrder = 2,
    }, row)
    corner(optionsFrame, 8)
    stroke(optionsFrame, Theme.Stroke, 1, 0.1)
    pad(optionsFrame, 5, 5, 4, 4)
    listLayout(optionsFrame, Enum.FillDirection.Vertical, 2)
    local dropOpen = false
    local function setOption(option, silent)
        if not table.find(options, option) then return false end
        selected = option
        selectedText.Text = option
        ConfigCore.smoothReveal(optionsFrame, false, #options * 30 + 8)
        dropOpen = false
        tween(chev, { Rotation = 0 }, 0.12)
        ConfigCore.remember(key, selected)
        if not silent then invokeCallback(key or label, selected) end
        return true
    end
    for _, option in ipairs(options) do
        local ob = make("TextButton", {
            AutoButtonColor = false,
            BackgroundColor3 = Theme.Control,
            Size = UDim2.new(1, 0, 0, 28),
            Text = option,
            TextColor3 = Theme.Text,
            TextSize = 11,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, optionsFrame)
        pad(ob, 9, 5, 0, 0)
        corner(ob, 5)
        ob.MouseButton1Click:Connect(function() setOption(option) end)
        ob.MouseEnter:Connect(function() ob.BackgroundColor3 = Theme.Hover end)
        ob.MouseLeave:Connect(function() ob.BackgroundColor3 = Theme.Control end)
    end
    head.MouseButton1Click:Connect(function()
        dropOpen = not dropOpen
        ConfigCore.smoothReveal(optionsFrame, dropOpen, #options * 30 + 8)
        tween(chev, { Rotation = dropOpen and 180 or 0 }, 0.12)
    end)
    ConfigCore.registerControl(key, { Set = setOption, Get = function() return selected end, Instance = row }, row)
    return row
end

local function addColorPicker(parent, label, defaultColor, key)
    local color = ConfigCore.toColor3(ConfigCore.takePending(key, defaultColor)) or defaultColor or Color3.fromRGB(160, 54, 255)
    if key then ConfigValues[tostring(key)] = { __color3 = true, r = color.R, g = color.G, b = color.B } end
    local hue, saturation, brightness = color:ToHSV()
    local row = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, parent)
    listLayout(row, Enum.FillDirection.Vertical, 6)
    local top = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 1 }, row)
    make("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -52, 1, 0),
        Text = label,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, top)
    local swatch = make("TextButton", {
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(36, 20),
        BackgroundColor3 = color,
        Text = "",
    }, top)
    corner(swatch, 5)
    stroke(swatch, Color3.new(1, 1, 1), 1.2, 0.05)

    local picker = make("Frame", {
        BackgroundColor3 = Theme.Control,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 139),
        Visible = false,
        LayoutOrder = 2,
    }, row)
    corner(picker, 8)
    stroke(picker, Theme.Stroke, 1, 0.15)
    pad(picker, 9, 9, 9, 9)

    local sv = make("TextButton", {
        AutoButtonColor = false,
        Text = "",
        BackgroundColor3 = Color3.fromHSV(hue, 1, 1),
        Size = UDim2.new(1, -65, 0, 88),
    }, picker)
    corner(sv, 5)
    local whiteLayer = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, sv)
    make("UIGradient", {
        Rotation = 0,
        Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
    }, whiteLayer)
    local blackLayer = make("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, sv)
    make("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }),
    }, blackLayer)
    local selector = make("Frame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(saturation, 0, 1 - brightness, 0),
        Size = UDim2.fromOffset(10, 10),
    }, sv)
    corner(selector, 99)
    stroke(selector, Color3.new(1, 1, 1), 2)

    local hueBar = make("TextButton", {
        AutoButtonColor = false,
        Text = "",
        BackgroundColor3 = Color3.new(1, 1, 1),
        Position = UDim2.new(1, -53, 0, 0),
        Size = UDim2.fromOffset(16, 88),
    }, picker)
    corner(hueBar, 5)
    make("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
        }),
    }, hueBar)
    local hueMark = make("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, hue, 0),
        Size = UDim2.new(1, 6, 0, 3),
    }, hueBar)
    stroke(hueMark, Color3.fromRGB(20, 20, 20), 1)

    local hexText = make("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 94),
        Size = UDim2.new(1, 0, 0, 28),
        Text = "#" .. color:ToHex():upper(),
        TextColor3 = Theme.Muted,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, picker)

    local function refresh(silent)
        color = Color3.fromHSV(hue, saturation, brightness)
        sv.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
        selector.Position = UDim2.new(saturation, 0, 1 - brightness, 0)
        hueMark.Position = UDim2.new(0.5, 0, hue, 0)
        swatch.BackgroundColor3 = color
        hexText.Text = "#" .. color:ToHex():upper()
        if not silent then invokeCallback(key or label, color) end
        if key then
            ConfigValues[tostring(key)] = { __color3 = true, r = color.R, g = color.G, b = color.B }
            if ConfigPending[tostring(key)] ~= nil then ConfigPending[tostring(key)] = color end
        end
    end
    local function setColor(value, silent)
        local c = ConfigCore.toColor3(value)
        if not c then return false end
        hue, saturation, brightness = c:ToHSV()
        refresh(silent)
        return true
    end
    local draggingSV, draggingHue = false, false
    local function setSV(p)
        saturation = math.clamp((p.X - sv.AbsolutePosition.X) / math.max(1, sv.AbsoluteSize.X), 0, 1)
        brightness = 1 - math.clamp((p.Y - sv.AbsolutePosition.Y) / math.max(1, sv.AbsoluteSize.Y), 0, 1)
        refresh()
    end
    local function setHue(p)
        hue = math.clamp((p.Y - hueBar.AbsolutePosition.Y) / math.max(1, hueBar.AbsoluteSize.Y), 0, 1)
        refresh()
    end
    sv.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSV = true
            setSV(input.Position)
        end
    end)
    hueBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingHue = true
            setHue(input.Position)
        end
    end)
    local c1 = UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            if draggingSV then setSV(input.Position) end
            if draggingHue then setHue(input.Position) end
        end
    end)
    local c2 = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSV, draggingHue = false, false
        end
    end)
    row.Destroying:Connect(function() c1:Disconnect() c2:Disconnect() end)
    local pickerOpen = false
    swatch.MouseButton1Click:Connect(function()
        pickerOpen = not pickerOpen
        ConfigCore.smoothReveal(picker, pickerOpen, 139)
    end)
    ConfigCore.registerControl(key, { Set = setColor, Get = function() return color end, Instance = row }, row)
    return row
end

local function clearColumns()
    for _, col in ipairs({ LeftColumn, RightColumn }) do
        for _, child in ipairs(col:GetChildren()) do
            if child:IsA("GuiObject") then child:Destroy() end
        end
    end
end

------------------------------------------------------------------
-- CUQYPUQY CONFIG MANAGER (core logic, ported from cuqyrorrrrr3 and adapted to this UI)
-- Save  : live controls (Controls[key].Get) + remembered values (ConfigValues / ConfigPending)
-- Load  : Controls[key].Set(value) for controls on screen (updates the UI and runs the callback),
--         otherwise runs Callbacks[key] and keeps the value so the page shows it once opened.
------------------------------------------------------------------
ConfigCore.Manager = {
    Dir = "CUQYPUQY/Configs",
    AutoLoadPath = "CUQYPUQY/Configs/_autoload.json",
    AutoSavePath = "CUQYPUQY/Configs/last_settings.json",
    Name = "",
    Selected = nil,
    AutoLoad = false,
    PrefName = nil,
    AutoLoadDone = false,
    AutoSaveReady = false,
    AutoSaveBusy = false,
    AutoSaveToken = 0,
}
ConfigCore.UIState = ConfigCore.UIState or {}
do
local ConfigManager = ConfigCore.Manager

function ConfigCore.isManagerKey(key)
    return string.find(key, "^ConfigManager /") ~= nil
end

ConfigCore.Toast = { Frame = nil, Label = nil, Token = 0, Tweens = {} }
function ConfigManager.Notify(message, prefix)
    pcall(function()
        local toast = ConfigCore.Toast
        if not toast.Frame or not toast.Frame.Parent then
            toast.Frame = make("Frame", {
                Name = "ConfigToast",
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, 14),
                Size = UDim2.fromOffset(0, 30),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = Theme.Control,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 90,
            }, ScreenGui)
            corner(toast.Frame, 9)
            stroke(toast.Frame, Theme.Stroke, 1, 0.1)
            pad(toast.Frame, 12, 12, 0, 0)
            toast.Label = make("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(0, 30),
                AutomaticSize = Enum.AutomaticSize.X,
                Text = "",
                TextColor3 = Theme.Text,
                TextSize = 11,
                Font = Enum.Font.GothamBold,
                ZIndex = 91,
            }, toast.Frame)
        end
        toast.Label.Text = (prefix or "[CONFIG] ") .. tostring(message)
        toast.Token = toast.Token + 1
        local token = toast.Token
        local frame, label = toast.Frame, toast.Label
        local strokeObj = frame:FindFirstChildOfClass("UIStroke")
        local function play(duration, style, direction, goal, object)
            local tw = TweenService:Create(object, TweenInfo.new(UIAnimationsEnabled and duration or 0, style, direction), goal)
            toast.Tweens[#toast.Tweens + 1] = tw
            tw:Play()
        end
        for _, tw in ipairs(toast.Tweens) do pcall(function() tw:Cancel() end) end
        toast.Tweens = {}
        -- masuk: turun dari atas sambil fade-in (slow-mo, smooth)
        frame.Position = UDim2.new(0.5, 0, 0, -26)
        frame.BackgroundTransparency = 1
        label.TextTransparency = 1
        if strokeObj then strokeObj.Transparency = 1 end
        frame.Visible = true
        play(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Position = UDim2.new(0.5, 0, 0, 14) }, frame)
        play(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = 0 }, frame)
        play(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { TextTransparency = 0 }, label)
        if strokeObj then play(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 0.1 }, strokeObj) end
        task.delay(2.5, function()
            if token ~= toast.Token or not toast.Frame then return end
            -- keluar: naik lagi sambil fade-out pelan
            play(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.new(0.5, 0, 0, -26) }, frame)
            play(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { BackgroundTransparency = 1 }, frame)
            play(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { TextTransparency = 1 }, label)
            if strokeObj then play(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Transparency = 1 }, strokeObj) end
            task.delay(UIAnimationsEnabled and 0.65 or 0, function()
                if token == toast.Token and toast.Frame then toast.Frame.Visible = false end
            end)
        end)
    end)
end

function ConfigManager.EnsureDir()
    if type(isfolder) == "function" and type(makefolder) == "function" then
        pcall(function() if not isfolder("CUQYPUQY") then makefolder("CUQYPUQY") end end)
        pcall(function() if not isfolder(ConfigManager.Dir) then makefolder(ConfigManager.Dir) end end)
    end
end

function ConfigManager.List()
    local names = {}
    ConfigManager.EnsureDir()
    if type(listfiles) == "function" then
        local ok, files = pcall(listfiles, ConfigManager.Dir)
        if ok and type(files) == "table" then
            for _, filePath in ipairs(files) do
                local name = tostring(filePath):match("([^/\\]+)%.json$")
                if name and name ~= "_autoload" then table.insert(names, name) end
            end
        end
    end
    table.sort(names)
    return names
end

function ConfigCore.encodeConfigValue(value)
    if typeof(value) == "Color3" then return { __color3 = true, r = value.R, g = value.G, b = value.B } end
    return value
end

function ConfigManager.Snapshot(name, preserveToggles)
    local snapshot = { _version = 2, _timestamp = os.time(), _name = name, _controls = {}, _ui = ConfigCore.UIState or {} }
    local merged = {}
    for key, value in pairs(ConfigPending) do
        if type(key) == "string" then merged[key] = value end
    end
    for key, value in pairs(ConfigValues) do merged[key] = value end
    for key, control in pairs(ConfigCore.Controls) do
        local ok, value = pcall(control.Get)
        if ok and value ~= nil then merged[key] = value end
    end
    for key, value in pairs(merged) do
        if type(key) == "string" and not ConfigCore.isManagerKey(key) then
            -- Config files may keep toggle settings, but every toggle is saved OFF,
            -- including controls on pages that are not currently built.
            -- Sliders, dropdowns, keybinds, and color values retain their current values.
            if ConfigCore.ToggleKeys[key] and not preserveToggles then
                value = false
            end
            value = ConfigCore.encodeConfigValue(value)
            local t = type(value)
            if t == "boolean" or t == "number" or t == "string" or t == "table" then
                if pcall(function() HttpService:JSONEncode(value) end) then
                    snapshot._controls[key] = value
                end
            end
        end
    end
    return snapshot
end

function ConfigManager.WriteAutoLoad()
    if type(writefile) ~= "function" then return end
    ConfigManager.EnsureDir()
    local name = ConfigManager.Selected
    if not name or name == "" then name = ConfigManager.Name end
    if not name or name == "" then name = ConfigManager.PrefName or "" end
    ConfigManager.PrefName = name ~= "" and name or ConfigManager.PrefName
    local ok, encoded = pcall(function()
        return HttpService:JSONEncode({ Enabled = ConfigManager.AutoLoad, Name = name })
    end)
    if ok then pcall(writefile, ConfigManager.AutoLoadPath, encoded) end
end

function ConfigManager.Save(name)
    name = tostring(name or ""):gsub("[\\/:*?\"<>|]", "_"):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return false, "Isi nama config terlebih dahulu" end
    if type(writefile) ~= "function" then return false, "Executor tidak mendukung writefile" end
    ConfigManager.EnsureDir()
    local okEncode, encoded = pcall(function() return HttpService:JSONEncode(ConfigManager.Snapshot(name)) end)
    if not okEncode then return false, "Gagal membuat data config" end
    local okWrite = pcall(writefile, ConfigManager.Dir .. "/" .. name .. ".json", encoded)
    if not okWrite then return false, "Gagal menyimpan config" end
    ConfigManager.Name, ConfigManager.Selected = name, name
    if ConfigManager.AutoLoad then ConfigManager.WriteAutoLoad() end
    return true, "Config tersimpan: " .. name
end

function ConfigManager.Load(name, quiet)
    name = tostring(name or "")
    if name == "" or name == "No saved configs" then return false, "Pilih config terlebih dahulu" end
    if type(readfile) ~= "function" or type(isfile) ~= "function" then
        return false, "Executor tidak mendukung readfile/isfile"
    end
    local path = ConfigManager.Dir .. "/" .. name .. ".json"
    if not isfile(path) then return false, "Config tidak ditemukan: " .. name end
    local okRead, raw = pcall(readfile, path)
    if not okRead or type(raw) ~= "string" then return false, "Gagal membaca config" end
    local okDecode, snapshot = pcall(function() return HttpService:JSONDecode(raw) end)
    if not okDecode or type(snapshot) ~= "table" or type(snapshot._controls) ~= "table" then
        return false, "Format config tidak valid"
    end

    local keys = {}
    for key in pairs(snapshot._controls) do
        if type(key) == "string" and not ConfigCore.isManagerKey(key) then table.insert(keys, key) end
    end
    table.sort(keys)

    local applied, failed = 0, 0
    for _, key in ipairs(keys) do
        local value = snapshot._controls[key]
        local color = ConfigCore.toColor3(value)
        if color then value = color end
        local control = ConfigCore.Controls[key]
        if control and type(control.Set) == "function" then
            -- Control is on screen: update the visual state and run the feature callback.
            local ok, result = pcall(control.Set, value, false)
            if ok and result ~= false then applied = applied + 1 else failed = failed + 1 end
        else
            -- Page not on screen: apply through the feature callback and remember the value for when it is built.
            ConfigPending[key] = value
            ConfigValues[key] = color and { __color3 = true, r = color.R, g = color.G, b = color.B } or value
            local callback = Callbacks[key]
            if typeof(callback) == "function" then
                local ok = pcall(callback, value)
                if ok then applied = applied + 1 else failed = failed + 1 end
            else
                applied = applied + 1
            end
        end
    end

    ConfigManager.Name, ConfigManager.Selected = name, name
    if not quiet then
        ConfigManager.Notify("Loaded " .. name .. " • " .. applied .. " setting" .. (failed > 0 and (" • " .. failed .. " gagal") or ""))
        if ConfigManager.AutoLoad then ConfigManager.WriteAutoLoad() end
    end
    return true, "Config dimuat: " .. name
end

function ConfigManager.Delete(name)
    if not name or name == "" or name == "No saved configs" then return false, "Pilih config terlebih dahulu" end
    local path = ConfigManager.Dir .. "/" .. name .. ".json"
    if type(isfile) == "function" and type(delfile) == "function" and isfile(path) then
        if pcall(delfile, path) then
            if ConfigManager.Selected == name then ConfigManager.Selected = nil end
            return true, "Config dihapus: " .. name
        end
        return false, "Gagal menghapus config"
    end
    return false, "File config tidak ditemukan atau executor tidak mendukung delfile"
end

function ConfigManager.ReadPref()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return end
    local okExists, exists = pcall(isfile, ConfigManager.AutoLoadPath)
    if not okExists or not exists then return end
    local ok, raw = pcall(readfile, ConfigManager.AutoLoadPath)
    if not ok or type(raw) ~= "string" then return end
    local decoded, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if decoded and type(data) == "table" then
        ConfigManager.AutoLoad = data.Enabled == true
        local remembered = tostring(data.Name or "")
        if remembered ~= "" then ConfigManager.PrefName = remembered end
    end
end
-- Auto-save setting terakhir. Jika executor tidak menyediakan file API,
-- script tetap berjalan normal dan hanya melewati penyimpanan ini.
function ConfigManager.SaveLastSettings()
    if type(writefile) ~= "function" then return false end
    ConfigManager.EnsureDir()
    local ok, encoded = pcall(function()
        return HttpService:JSONEncode(ConfigManager.Snapshot("last_settings", true))
    end)
    if not ok then return false end
    return pcall(writefile, ConfigManager.AutoSavePath, encoded)
end

function ConfigCore.ScheduleAutoSave()
    if not ConfigManager.AutoSaveReady then return end
    ConfigManager.AutoSaveToken = ConfigManager.AutoSaveToken + 1
    local token = ConfigManager.AutoSaveToken
    task.delay(0.75, function()
        if token ~= ConfigManager.AutoSaveToken or ConfigManager.AutoSaveBusy then return end
        ConfigManager.AutoSaveBusy = true
        pcall(ConfigManager.SaveLastSettings)
        ConfigManager.AutoSaveBusy = false
    end)
end

local function applyLastSnapshot(snapshot)
    if type(snapshot) ~= "table" or type(snapshot._controls) ~= "table" then return 0 end
    ConfigCore.UIState = type(snapshot._ui) == "table" and snapshot._ui or (ConfigCore.UIState or {})
    local applied = 0
    for key, value in pairs(snapshot._controls) do
        if type(key) == "string" and not ConfigCore.isManagerKey(key) then
            local color = ConfigCore.toColor3(value)
            if color then value = color end
            local control = ConfigCore.Controls[key]
            if control and type(control.Set) == "function" then
                pcall(control.Set, value, false)
            else
                ConfigPending[key] = value
                ConfigValues[key] = color and { __color3 = true, r = color.R, g = color.G, b = color.B } or value
                local callback = Callbacks[key]
                if typeof(callback) == "function" then pcall(callback, value) end
            end
            applied = applied + 1
        end
    end
    return applied
end

-- Runs once after every feature callback has been registered.
function ConfigManager.RunAutoLoad()
    if ConfigManager.AutoLoadDone then return end
    ConfigManager.AutoLoadDone = true
    local loaded = false
    if type(readfile) == "function" and type(isfile) == "function" then
        local exists = pcall(isfile, ConfigManager.AutoSavePath)
        if exists then
            local okRead, raw = pcall(readfile, ConfigManager.AutoSavePath)
            if okRead and type(raw) == "string" then
                local okDecode, snapshot = pcall(function() return HttpService:JSONDecode(raw) end)
                if okDecode and type(snapshot) == "table" then
                    local count = applyLastSnapshot(snapshot)
                    loaded = count > 0
                    if loaded then ConfigManager.Notify("Setting terakhir dipulihkan", "[AUTO] ") end
                end
            end
        end
    end
    ConfigManager.AutoSaveReady = true
    if loaded then ConfigManager.AutoSaveToken = ConfigManager.AutoSaveToken + 1 end
end
end -- ConfigManager scope



------------------------------------------------------------------
-- cuqy ROR FEATURE BACKENDS (cuqy UI remains the only UI)
------------------------------------------------------------------
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CUQYPUQYState = getgenv().CUQYPUQYState or {}
getgenv().CUQYPUQYState = CUQYPUQYState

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

-- cuqy Ror Auto Skill Check implementation (source block, UI removed).
local UIS2 = UserInputService
local VIM2 = game:GetService("VirtualInputManager")
local GS2 = game:GetService("GuiService")
local PGui2 = LocalPlayer:WaitForChild("PlayerGui")
local isMob2 = UIS2.TouchEnabled and not UIS2.KeyboardEnabled
local Rns = RunService
local LP2 = LocalPlayer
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
            if AS_Crossed(AutoSkill.PerfLastLR,pr,(gr+104)%360,(gr+108)%360) then
                AutoSkill.PerfHasClicked=true
                AS_PressSkill()
            end
        end
    end
    AutoSkill.PerfLastLR,AutoSkill.PerfLastTick=lr,nw
end


local function AS_ApplySpeed(enabled)
    local char = LocalPlayer.Character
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

local AutoSkillConnection = RunService.RenderStepped:Connect(function()
    AS_ApplySpeed(AutoSkill.Active)
    if AutoSkill.Active then
        local mode = AutoSkill.Mode
        if AutoSkill.KingScourge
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
end)

-- cuqy Ror Trap Skill Check implementation (source block, UI removed).
-- Trap skill checks are handled separately from generator skill checks.
local TrapSkill = { Enabled = false, Mode = "Legit", Busy = false, LastLine = nil, LastPress = 0 }
local TrapSkillConnection = RunService.RenderStepped:Connect(function()
    if not TrapSkill.Enabled or TrapSkill.Busy then return end
    for _, guiName in ipairs({"SkillCheckPromptGui", "SkillCheckPromptGui-con"}) do
        local prompt = PGui2:FindFirstChild(guiName, true)
        if prompt and prompt.Enabled ~= false then
            local check = prompt:FindFirstChild("Check", true)
            if check and check.Visible then
                local line = check:FindFirstChild("Line", true)
                local target = check:FindFirstChild("TrapPerfect", true)
                if not (target and target.Visible) then target = check:FindFirstChild("TrapGoal", true) end
                if line and target and target.Visible then
                    local lr, tr = line.Rotation % 360, target.Rotation % 360
                    local shouldPress = false
                    if TrapSkill.Mode == "Instant" then
                        pcall(function() line.Rotation = target.Rotation + 109 end)
                        shouldPress = true
                    else
                        local startAngle, endAngle = (tr + 102) % 360, (tr + 116) % 360
                        shouldPress = AS_Crossed(TrapSkill.LastLine, lr, startAngle, endAngle)
                    end
                    TrapSkill.LastLine = lr
                    if shouldPress and os.clock() - TrapSkill.LastPress > 0.25 then
                        TrapSkill.Busy = true
                        TrapSkill.LastPress = os.clock()
                        task.spawn(function()
                            pcall(AS_PressSkill)
                            task.wait(TrapSkill.Mode == "Instant" and 0.35 or 0.08)
                            TrapSkill.Busy = false
                            TrapSkill.LastLine = nil
                        end)
                    end
                    return
                end
            end
        end
    end
    TrapSkill.LastLine = nil
end)


_G.cuqyConns = _G.cuqyConns or {}
local function disconnect(name)
    local c = _G.cuqyConns[name]
    if c then pcall(function() c:Disconnect() end); _G.cuqyConns[name] = nil end
end
local function setConn(name, conn)
    disconnect(name)
    _G.cuqyConns[name] = conn
end


-- cuqy Ror Player/Killer ESP implementation (source block, UI removed).
local ESPConnections = {}
local function CUQYPUQY_IsKiller(plr)
    return plr and plr.Team and plr.Team.Name == "Killer"
end
local CUQYPUQY_ESP = { Player = false, KillerEnabled = false, PlayerName = false, ShowName = true, ShowDistance = true, ShowHealth = true, Radius = 500,
    KillerColor = Color3.fromRGB(255, 55, 55), SurvivorColor = Color3.fromRGB(0, 255, 0),
    KillerOutline = nil, SurvivorOutline = nil,
    KillerName = false, SurvivorName = false, PlayerShowDistance = true,
    KillerOutlineOn = true, SurvivorOutlineOn = true,
    OutlineOnly = false, OutlineAll = false, SurvivorDistance = 500, FillTransparency = 0.7,
    Status = false, ItemIcon = false, KillerWarn = false, HookCount = false }

local function CUQYPUQY_ClearPlayerESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char then
            for _, objectName in ipairs({"CUQYPUQY_PlayerESP", "CUQYPUQY_PlayerTag", "CUQYPUQY_ItemESP", "PEH", "KEH", "PE_Text", "KE_Text", "KillerWarn"}) do
                local object = char:FindFirstChild(objectName)
                if object then object:Destroy() end
            end
        end
    end
end

local CUQYPUQY_ImageCache = {}
local function CUQYPUQY_GetItemImage(itemName)
    if CUQYPUQY_ImageCache[itemName] ~= nil then return CUQYPUQY_ImageCache[itemName] or nil end
    local result = nil
    local items = ReplicatedStorage:FindFirstChild("Items")
    local item = items and (items:FindFirstChild(itemName) or items:FindFirstChild(itemName, true))
    if item then
        local rawImage
        pcall(function()
            if item:IsA("Decal") or item:IsA("Texture") then
                rawImage = item.Texture
            else
                rawImage = item.Texture or item.Image
                if not rawImage or rawImage == "" then
                    local texture = item:FindFirstChildWhichIsA("Decal", true) or item:FindFirstChildWhichIsA("Texture", true)
                    if texture then rawImage = texture.Texture end
                end
            end
        end)
        if rawImage and rawImage ~= "" then
            local assetId = tostring(rawImage):match("(%d+)")
            result = assetId and string.format("rbxthumb://type=Asset&id=%s&w=420&h=420", assetId) or tostring(rawImage)
        end
    end
    CUQYPUQY_ImageCache[itemName] = result or false
    return result
end

-- CUQYPUQY ESP implementation: modern player labels, survivor status, item icon, killer warning and hook count.
-- CUQYPUQY's existing menu framework and unrelated features remain unchanged.
local function CUQYPUQY_ESPInfoRich(distance, hookCount, isFovTarget)
    local parts = {}
    if distance ~= nil then
        local distanceColor = isFovTarget and "#FF3030" or "#00FF00"
        parts[#parts + 1] = string.format('<font color="%s">[%ds]</font>', distanceColor, distance)
    end
    if hookCount ~= nil and hookCount ~= "" then
        parts[#parts + 1] = string.format('<font color="#FF4444">[%s]</font>', hookCount)
    end
    return table.concat(parts, ' ')
end

local function CUQYPUQY_ESPStatus(character)
    if not character then return nil end
    if character:GetAttribute("IsHooked") == true then return "HOOKED" end
    if character:GetAttribute("Knocked") == true then return "DOWN" end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then return "INJURED" end
    return nil
end

local function CUQYPUQY_ESPCreateModernESP(character, key, data)
    if not character or not character.Parent then return end
    local gui = character:FindFirstChild(key)
    if not gui then
        gui = Instance.new("BillboardGui")
        gui.Name = key
        gui.AlwaysOnTop = true
        gui.Size = UDim2.fromOffset(110, 24)
        gui.StudsOffset = Vector3.new(0, 0.85, 0)
        gui.MaxDistance = 0
        gui.Adornee = character:FindFirstChild("Head")
            or character:FindFirstChild("HumanoidRootPart")
            or character:FindFirstChildWhichIsA("BasePart")
        gui.Parent = character

        local wrapper = Instance.new("Frame")
        wrapper.Name = "Wrapper"
        wrapper.AutomaticSize = Enum.AutomaticSize.XY
        wrapper.Size = UDim2.fromOffset(0, 0)
        wrapper.Position = UDim2.new(0.5, 0, 0.5, -3)
        wrapper.AnchorPoint = Vector2.new(0.5, 1)
        wrapper.BackgroundTransparency = 1
        wrapper.ZIndex = 2
        wrapper.Parent = gui
        local layout = Instance.new("UIListLayout")
        layout.FillDirection = Enum.FillDirection.Vertical
        layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.Padding = UDim.new(0, 0)
        layout.Parent = wrapper

        local status = Instance.new("TextLabel")
        status.Name = "StatusText"
        status.AutomaticSize = Enum.AutomaticSize.X
        status.Size = UDim2.fromOffset(0, 8)
        status.BackgroundTransparency = 1
        status.Font = Enum.Font.GothamBold
        status.TextSize = 9
        status.TextColor3 = Color3.fromRGB(255, 255, 255)
        status.TextStrokeTransparency = 0.25
        status.TextXAlignment = Enum.TextXAlignment.Center
        status.LayoutOrder = 1
        status.ZIndex = 3
        status.Parent = wrapper

        local box = Instance.new("Frame")
        box.Name = "Box"
        box.AutomaticSize = Enum.AutomaticSize.X
        box.Size = UDim2.fromOffset(0, 14)
        box.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
        box.BackgroundTransparency = 0.12
        box.BorderSizePixel = 0
        box.LayoutOrder = 2
        box.ZIndex = 2
        box.Parent = wrapper
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)
        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, 6)
        padding.PaddingRight = UDim.new(0, 6)
        padding.Parent = box
        local row = Instance.new("UIListLayout")
        row.FillDirection = Enum.FillDirection.Horizontal
        row.VerticalAlignment = Enum.VerticalAlignment.Center
        row.HorizontalAlignment = Enum.HorizontalAlignment.Center
        row.Padding = UDim.new(0, 4)
        row.Parent = box

        local icon = Instance.new("ImageLabel")
        icon.Name = "Icon"
        icon.Size = UDim2.fromOffset(9, 9)
        icon.BackgroundTransparency = 1
        icon.Visible = false
        icon.LayoutOrder = 1
        icon.ZIndex = 3
        icon.Parent = box

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Name = "Name"
        nameLabel.AutomaticSize = Enum.AutomaticSize.X
        nameLabel.Size = UDim2.new(0, 0, 1, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Font = Enum.Font.GothamBold
        nameLabel.TextSize = 9
        nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLabel.TextStrokeTransparency = 0.35
        nameLabel.LayoutOrder = 2
        nameLabel.ZIndex = 3
        nameLabel.Parent = box

        local info = Instance.new("TextLabel")
        info.Name = "Info"
        info.AutomaticSize = Enum.AutomaticSize.X
        info.Size = UDim2.new(0, 0, 1, 0)
        info.BackgroundTransparency = 1
        info.Font = Enum.Font.GothamMedium
        info.TextSize = 9
        info.TextColor3 = Color3.fromRGB(230, 230, 230)
        info.RichText = true
        info.LayoutOrder = 3
        info.ZIndex = 3
        info.Parent = box

    end

    gui.Adornee = character:FindFirstChild("Head")
        or character:FindFirstChild("HumanoidRootPart")
        or character:FindFirstChildWhichIsA("BasePart")
    gui.StudsOffset = Vector3.new(0, 0.85, 0)

    local wrapper = gui:FindFirstChild("Wrapper")
    if wrapper then
        wrapper.Position = UDim2.new(0.5, 0, 0.5, -3)
        wrapper.AnchorPoint = Vector2.new(0.5, 1)
    end
    gui.Size = UDim2.fromOffset(110, 24)
    local box = wrapper and wrapper:FindFirstChild("Box")
    if box then box.Size = UDim2.fromOffset(0, 14) end
    local statusLabel = wrapper and wrapper:FindFirstChild("StatusText")
    local nameLabel = box and box:FindFirstChild("Name")
    local infoLabel = box and box:FindFirstChild("Info")
    local icon = box and box:FindFirstChild("Icon")
    if statusLabel then statusLabel.TextSize = 9; statusLabel.Size = UDim2.fromOffset(0, 8) end
    if nameLabel then nameLabel.TextSize = 9 end
    if infoLabel then infoLabel.TextSize = 9 end
    if icon then icon.Size = UDim2.fromOffset(9, 9) end
    if nameLabel then
        nameLabel.Text = data.name or ""
        nameLabel.Visible = data.name ~= nil and data.name ~= ""
        nameLabel.TextColor3 = data.isFovTarget and Color3.fromRGB(255, 48, 48) or Color3.fromRGB(255, 255, 255)
    end
    if infoLabel then
        infoLabel.Text = data.infoRich or ""
        infoLabel.Visible = data.infoRich ~= nil and data.infoRich ~= ""
    end
    if icon then
        icon.Image = data.icon or ""
        icon.Visible = data.icon ~= nil and data.icon ~= ""
    end
    if statusLabel then
        statusLabel.Text = data.status or ""
        statusLabel.Visible = data.status ~= nil and data.status ~= ""
        if data.status == "HOOKED" then
            statusLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
        elseif data.status == "DOWN" then
            statusLabel.TextColor3 = Color3.fromRGB(255, 150, 50)
        elseif data.status == "INJURED" then
            statusLabel.TextColor3 = Color3.fromRGB(255, 255, 50)
        else
            statusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
    end
end

local function CUQYPUQY_ESPApplyESP(plr, camPos)
    if not plr or plr == LocalPlayer or not plr.Parent then return end
    local char = plr.Character
    local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
    if not char or not root then return end
    local killer = CUQYPUQY_IsKiller(plr)
    local enabled = killer and CUQYPUQY_ESP.KillerEnabled or (not killer and (CUQYPUQY_ESP.Player or CUQYPUQY_ESP.HookCount))
    local tagName = killer and "KE_Text" or "PE_Text"
    local highlightName = killer and "KEH" or "PEH"
    local color = killer and CUQYPUQY_ESP.KillerColor or CUQYPUQY_ESP.SurvivorColor
    local distance = (camPos - root.Position).Magnitude
    local maxDistance = CUQYPUQY_ESP.SurvivorDistance
    if not enabled or distance > (tonumber(maxDistance) or 500) then
        for _, name in ipairs({tagName, highlightName}) do
            local old = char:FindFirstChild(name)
            if old then old:Destroy() end
        end
        return
    end

    local highlight = char:FindFirstChild(highlightName)
    if not highlight then
        highlight = Instance.new("Highlight")
        highlight.Name = highlightName
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = char
    end
    highlight.Adornee = char
    highlight.FillColor = color
    highlight.OutlineColor = color
    highlight.FillTransparency = _G.CUQYPUQYModeOutline and 1 or (_G.CUQYPUQYESPTransparency or CUQYPUQY_ESP.FillTransparency)
    highlight.OutlineTransparency = 0

    distance = math.floor(distance + 0.5)
    local status = (not killer and CUQYPUQY_ESP.Status) and CUQYPUQY_ESPStatus(char) or nil
    local hookCountValue = (not killer and CUQYPUQY_ESP.HookCount) and (tonumber(plr:GetAttribute("HookCount")) or 0) or nil
    local hookCount = hookCountValue and (hookCountValue == 1 and "I" or hookCountValue == 2 and "II" or hookCountValue >= 3 and "III" or nil) or nil
    local name = (killer and CUQYPUQY_ESP.KillerName or (not killer and CUQYPUQY_ESP.PlayerName)) and plr.Name or nil
    if killer and name then
        local selected = plr:GetAttribute("SelectedKiller")
        if not selected then
            local selectedValue = plr:FindFirstChild("SelectedKiller")
            if selectedValue then pcall(function() selected = selectedValue.Value end) end
        end
        if selected and tostring(selected) ~= "" then name = tostring(selected) end
    end
    local itemIcon
    if not killer and CUQYPUQY_ESP.ItemIcon then
        local item = plr:GetAttribute("EquippedItem")
        if item and item ~= "" then itemIcon = CUQYPUQY_GetItemImage(tostring(item)) end
    end
    local fovTarget = rawget(_G, "CUQYPUQY_SilentVeilFOVTarget") == char
    local info = CUQYPUQY_ESPInfoRich(CUQYPUQY_ESP.PlayerShowDistance and distance or nil, hookCount, fovTarget)
    if name or info ~= "" or itemIcon or status then
        CUQYPUQY_ESPCreateModernESP(char, tagName, {name=name, infoRich=info, status=status, color=color, icon=itemIcon, isFovTarget=fovTarget})
    else
        local old = char:FindFirstChild(tagName)
        if old then old:Destroy() end
    end
end

local function CUQYPUQY_ESPKillerWarn()
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not CUQYPUQY_ESP.KillerWarn or CUQYPUQY_IsKiller(LocalPlayer) then
        local old = root and root:FindFirstChild("KillerWarn")
        if old then old:Destroy() end
        return
    end
    local nearest = math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and CUQYPUQY_IsKiller(plr) and plr.Character then
            local killerRoot = plr.Character:FindFirstChild("HumanoidRootPart")
            if killerRoot then nearest = math.min(nearest, (killerRoot.Position - root.Position).Magnitude) end
        end
    end
    local warn = root:FindFirstChild("KillerWarn")
    if nearest <= 80 then
        if not warn then
            warn = Instance.new("BillboardGui")
            warn.Name = "KillerWarn"
            warn.Size = UDim2.fromOffset(30, 30)
            warn.AlwaysOnTop = true
            warn.StudsOffset = Vector3.new(0, 4, 0)
            warn.Parent = root
            local label = Instance.new("TextLabel")
            label.Name = "WarnText"
            label.Size = UDim2.fromScale(1, 1)
            label.BackgroundTransparency = 1
            label.TextScaled = true
            label.TextStrokeTransparency = 0
            label.Font = Enum.Font.GothamBlack
            label.Parent = warn
        end
        local label = warn:FindFirstChild("WarnText")
        if label then
            label.Text = nearest <= 40 and "!!" or "!"
            label.TextColor3 = nearest <= 40 and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(255, 255, 0)
        end
    elseif warn then warn:Destroy() end
end

local function CUQYPUQY_RefreshPlayerESPConnection()
    if CUQYPUQY_ESP.Player or CUQYPUQY_ESP.KillerEnabled or CUQYPUQY_ESP.KillerWarn or CUQYPUQY_ESP.HookCount then
        if not _G.CUQYPUQY_PlayerESP_Running then
            _G.CUQYPUQY_PlayerESP_Running = true
            local last = 0
            ESPConnections.Player = RunService.Heartbeat:Connect(function()
                local now = os.clock()
                if now - last < 1.0 then return end
                last = now
                local camera = workspace.CurrentCamera
                if not camera then return end
                local pos = camera.CFrame.Position
                for _, plr in ipairs(Players:GetPlayers()) do pcall(CUQYPUQY_ESPApplyESP, plr, pos) end
                pcall(CUQYPUQY_ESPKillerWarn)
            end)
        end
        -- Color-only FOV pass: update existing labels every rendered frame,
        -- independently of the slower 1-second ESP creation/refresh worker.
        if not _G.CUQYPUQY_PlayerESP_FOVColorRunning then
            _G.CUQYPUQY_PlayerESP_FOVColorRunning = true
            ESPConnections.FOV = RunService.RenderStepped:Connect(function()
                local target = rawget(_G, "CUQYPUQY_SilentVeilFOVTarget")
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer then
                        local char = plr.Character
                        if char then
                            local tagName = CUQYPUQY_IsKiller(plr) and "KE_Text" or "PE_Text"
                            local gui = char:FindFirstChild(tagName)
                            local wrapper = gui and gui:FindFirstChild("Wrapper")
                            local box = wrapper and wrapper:FindFirstChild("Box")
                            local nameLabel = box and box:FindFirstChild("Name")
                            local infoLabel = box and box:FindFirstChild("Info")
                            local inside = target == char
                            if nameLabel then
                                nameLabel.TextColor3 = inside and Color3.fromRGB(255, 48, 48) or Color3.fromRGB(255, 255, 255)
                            end
                            if infoLabel and infoLabel.RichText then
                                local distanceColor = inside and "#FF3030" or "#00FF00"
                                infoLabel.Text = infoLabel.Text:gsub('(<font color=")[^"]+("%>%[%d+s%]</font>)', '%1' .. distanceColor .. '%2')
                            end
                        end
                    end
                end
            end)
        end
    else
        if ESPConnections.Player then ESPConnections.Player:Disconnect(); ESPConnections.Player = nil end
        if ESPConnections.FOV then ESPConnections.FOV:Disconnect(); ESPConnections.FOV = nil end
        _G.CUQYPUQY_PlayerESP_Running = false
        _G.CUQYPUQY_PlayerESP_FOVColorRunning = false
        CUQYPUQY_ClearPlayerESP()
    end
end

local cuqyRorESPAPI = {
    State = CUQYPUQY_ESP,
    Refresh = CUQYPUQY_RefreshPlayerESPConnection,
    Clear = CUQYPUQY_ClearPlayerESP,
}


-- cuqy Ror Object ESP backend dependencies and connection ownership.
local function logQuiet(...) end
_G.CUQYPUQYESPTransparency = _G.CUQYPUQYESPTransparency or 0.7
_G.CUQYPUQYModeOutline = false

-- CUQYPUQY Dynamic Map ESP: Generator and Hook scanner/renderer.
-- Only Generator and Hook are replaced here; Gate and all other CUQYPUQY ESP remain intact.
xpcall(function()
    local GeneratorESP = { Enabled = false }
    local MapObjectESP = {
        Hook = false, Gate = false, ShowProgress = false, Distance = math.huge,
        GeneratorColor = Color3.fromRGB(255, 255, 0),
        HookColor = Color3.fromRGB(255, 105, 180),
        GateColor = Color3.fromRGB(255, 255, 255),
    }

    local generators, hooks, gates = {}, {}, {}
    local objectHighlights = setmetatable({}, { __mode = "k" })
    local generatorLabels = setmetatable({}, { __mode = "k" })
    local scanLast, scanBusy, updateLast = 0, false, 0
    local Bridge
    local SCAN_INTERVAL, UPDATE_INTERVAL = 6, 1.0 -- Lightweight cadence: map scan every 6s; ESP refresh every 1s

    local function valid(obj)
        return obj ~= nil and obj.Parent ~= nil
    end

    local function targetPart(obj)
        if not valid(obj) then return nil end
        if obj:IsA("BasePart") then return obj end
        if obj:IsA("Model") or obj:IsA("Folder") then
            return obj:FindFirstChild("HookPoint", true)
                or (obj:IsA("Model") and obj.PrimaryPart)
                or obj:FindFirstChild("Handle", true)
                or obj:FindFirstChildWhichIsA("BasePart", true)
        end
        return nil
    end

    local function clearHighlight(obj)
        local h = objectHighlights[obj]
        if h then pcall(function() h:Destroy() end) end
        objectHighlights[obj] = nil
        if valid(obj) then
            local old = obj:FindFirstChild("__CUQYPUQYObjectOutline")
            if old then pcall(function() old:Destroy() end) end
        end
    end

    -- CUQYPUQY highlight behavior, adapted to Outline-only and isolated ownership.
    local function applyOutline(obj, color)
        if not valid(obj) then return end
        local adornee = obj:IsA("Model") and obj or targetPart(obj)
        if not adornee then return end
        local h = objectHighlights[obj]
        if not h or not h.Parent then
            h = Instance.new("Highlight")
            h.Name = "__CUQYPUQYObjectOutline"
            h.Adornee = adornee
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Parent = obj
            objectHighlights[obj] = h
        end
        h.Enabled = true
        h.FillColor = color
        h.OutlineColor = color
        h.FillTransparency = _G.CUQYPUQYModeOutline and 1 or (_G.CUQYPUQYESPTransparency or 0.7)
        h.OutlineTransparency = 0
    end

    local function clearGeneratorLabel(obj)
        local gui = generatorLabels[obj]
        if gui then pcall(function() gui:Destroy() end) end
        generatorLabels[obj] = nil
    end

    local function generatorProgress(model)
        -- Prefer authoritative game attributes/values; otherwise count completed
        -- GeneratorPoint parts without inventing a percentage.
        local candidates = {"RepairProgress", "ProgressRepair", "Progress", "Repair"}
        for _, key in ipairs(candidates) do
            local value = model:GetAttribute(key)
            if typeof(value) == "number" then
                return math.clamp(math.floor(value), 0, 100)
            end
        end
        for _, key in ipairs(candidates) do
            local valueObj = model:FindFirstChild(key, true)
            if valueObj and (valueObj:IsA("NumberValue") or valueObj:IsA("IntValue")) then
                return math.clamp(math.floor(valueObj.Value), 0, 100)
            end
        end
        local points, completed = {}, 0
        for _, child in ipairs(model:GetDescendants()) do
            if child:IsA("BasePart") and child.Name:find("GeneratorPoint", 1, true) then
                points[#points + 1] = child
                local done = child:GetAttribute("Completed") == true
                    or child:GetAttribute("Repaired") == true
                local status = child:FindFirstChild("Completed")
                    or child:FindFirstChild("Repaired")
                if status and status:IsA("BoolValue") and status.Value then done = true end
                if done then completed = completed + 1 end
            end
        end
        if #points > 0 then return math.floor((completed / #points) * 100) end
        return 0
    end

    local function updateGeneratorLabel(model, index, color)
        if not valid(model) then return end
        local part = targetPart(model)
        if not part then return end
        local gui = generatorLabels[model]
        if not gui or not gui.Parent then
            gui = Instance.new("BillboardGui")
            gui.Name = "__CUQYPUQYGeneratorProgress"
            gui.Size = UDim2.fromOffset(110, 24)
            gui.StudsOffset = Vector3.new(0, 2.2, 0)
            gui.AlwaysOnTop = true
            gui.Adornee = part
            gui.Parent = model
            local label = Instance.new("TextLabel")
            label.Name = "Progress"
            label.Size = UDim2.fromScale(1, 1)
            label.BackgroundTransparency = 1
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.TextStrokeColor3 = Color3.new(0, 0, 0)
            label.TextStrokeTransparency = 0
            label.Font = Enum.Font.GothamBold
            label.TextSize = 9
            label.TextScaled = false
            label.RichText = true
            label.Parent = gui
            generatorLabels[model] = gui
        end
        gui.Adornee = part
        local label = gui:FindFirstChild("Progress")
        if label then
            local progress = generatorProgress(model)
            local repairing = tonumber(model:GetAttribute("PlayersRepairingCount")) or 0
            local okHex, hex = pcall(function() return (color or MapObjectESP.GeneratorColor):ToHex() end)
            if not okHex then hex = "FFFF00" end
            local tail = repairing > 0 and string.format("[%d%%] (%d plyr)", progress, repairing)
                or string.format("[%d%%]", progress)
            -- "GEN1/GEN3" tetap putih, progress ikut warna ESP generator
            label.Text = string.format('<font color="#FFFFFF">GEN%d</font> <font color="#%s">%s</font>', index, hex, tail)
        end
    end

    local function removeMissing(oldList, newList, clearLabel)
        local seen = {}
        for _, obj in ipairs(newList) do seen[obj] = true end
        for _, obj in ipairs(oldList) do
            if not seen[obj] then
                clearHighlight(obj)
                if clearLabel then clearGeneratorLabel(obj) end
            end
        end
    end

    local function scanMapObjects()
        if scanBusy then return end
        scanBusy = true
        task.spawn(function()
            local ok, err = pcall(function()
                local map = workspace:FindFirstChild("Map")
                local root = map or workspace
                local descendants = root:GetDescendants()
                local genList, hookList, gateList = {}, {}, {}
                local seenGen, seenHook, seenGate, characters = {}, {}, {}, {}
                for _, player in ipairs(Players:GetPlayers()) do
                    if player.Character then characters[player.Character] = true end
                end

                -- CUQYPUQY object-scanner-style batched scan; refreshes on map changes.
                for i, inst in ipairs(descendants) do
                    if i % 1200 == 0 then task.wait() end
                    local name = inst.Name
                    if name == "Generator" or name == "GeneratorPoint" then
                        -- Match Hook ESP detection: resolve GeneratorPoint parts
                        -- to their owning Generator model, with loose-object fallback.
                        local generatorObject = inst
                        if name == "GeneratorPoint" then
                            local parentModel = inst:FindFirstAncestorWhichIsA("Model")
                            if parentModel and parentModel.Name == "Generator" then
                                generatorObject = parentModel
                            end
                        end

                        local generatorPart = nil
                        if generatorObject:IsA("BasePart") then
                            generatorPart = generatorObject
                        elseif generatorObject:IsA("Model") or generatorObject:IsA("Folder") then
                            generatorPart = generatorObject:FindFirstChild("GeneratorPoint", true)
                                or (generatorObject:IsA("Model") and generatorObject.PrimaryPart)
                                or generatorObject:FindFirstChild("Handle", true)
                                or generatorObject:FindFirstChildWhichIsA("BasePart", true)
                        end

                        if generatorPart and not seenGen[generatorObject] then
                            seenGen[generatorObject] = true
                            genList[#genList + 1] = generatorObject
                        end
                    elseif name == "Hook" or name == "HookPoint" then
                        -- CUQYPUQY hook detection, adapted only to
                        -- CUQYPUQY's existing hook list and outline renderer.
                        local isCharacterPart = false
                        local ancestor = inst
                        while ancestor and ancestor ~= workspace and ancestor ~= map do
                            if characters[ancestor] then
                                isCharacterPart = true
                                break
                            end
                            ancestor = ancestor.Parent
                        end

                        if not isCharacterPart then
                            local hookPart = nil
                            if inst:IsA("BasePart") then
                                hookPart = inst
                            elseif inst:IsA("Model") or inst:IsA("Folder") then
                                hookPart = inst:FindFirstChild("HookPoint")
                                    or (inst:IsA("Model") and inst.PrimaryPart)
                                    or inst:FindFirstChild("Handle")
                                    or inst:FindFirstChildWhichIsA("BasePart")
                            end

                            if hookPart then
                                -- Prefer the full Hook model for a clean outline; fall back to
                                -- the detected Hook/HookPoint part when the map uses loose parts.
                                local hookObject = inst
                                if inst.Name == "HookPoint" then
                                    local parentModel = inst:FindFirstAncestorWhichIsA("Model")
                                    if parentModel and parentModel.Name == "Hook" then hookObject = parentModel end
                                elseif inst:IsA("BasePart") then
                                    local parentModel = inst:FindFirstAncestorWhichIsA("Model")
                                    if parentModel and parentModel.Name == "Hook" then hookObject = parentModel end
                                end
                                if not seenHook[hookObject] then
                                    seenHook[hookObject] = true
                                    hookList[#hookList + 1] = hookObject
                                end
                            end
                        end
                    end
                    if map then
                        local lower = name:lower()
                        if not (lower:find("spot", 1, true) or lower:find("spawn", 1, true)
                            or lower:find("marker", 1, true) or lower:find("point", 1, true)) then
                            local lever = name == "ExitLever" and inst or inst:FindFirstChild("ExitLever", true)
                            if lever and not seenGate[lever] then
                                seenGate[lever] = true
                                gateList[#gateList + 1] = lever
                            end
                        end
                    end
                end

                removeMissing(generators, genList, true)
                removeMissing(hooks, hookList, false)
                removeMissing(gates, gateList, false)
                generators, hooks, gates = genList, hookList, gateList
                if Bridge then
                    Bridge.Generators, Bridge.Hooks, Bridge.Gates = generators, hooks, gates
                end
            end)
            if not ok then logQuiet("[CUQYPUQY] ESP scan: " .. tostring(err)) end
            scanBusy = false
        end)
    end

    local function clearList(list, clearLabel)
        for _, obj in ipairs(list) do
            clearHighlight(obj)
            if clearLabel then clearGeneratorLabel(obj) end
        end
    end

    Bridge = {
        Generator = GeneratorESP, Map = MapObjectESP,
        ClearObject = function(obj) clearHighlight(obj); clearGeneratorLabel(obj) end,
        ClearHookObject = clearHighlight,
        ClearLabel = clearGeneratorLabel,
        Generators = generators, Hooks = hooks, Gates = gates,
    }
    _G.CUQYPUQYObjectESPBridge = Bridge

    setConn("CUQYPUQY_GeneratorESP", RunService.Heartbeat:Connect(function()
        local now = os.clock()
        if now - updateLast < UPDATE_INTERVAL then return end
        updateLast = now

        local genOn, hookOn, gateOn = GeneratorESP.Enabled, MapObjectESP.Hook, MapObjectESP.Gate
        local progOn = MapObjectESP.ShowProgress == true
        if not (genOn or progOn or hookOn or gateOn) then
            clearList(generators, true)
            clearList(hooks, false)
            clearList(gates, false)
            return
        end

        if now - scanLast >= SCAN_INTERVAL then
            scanLast = now
            scanMapObjects()
        end

        -- CUQYPUQY global ESP pass: every discovered object is rendered,
        -- independent of the local player's position or camera distance.
        local function inRange(obj)
            return valid(obj) and targetPart(obj) ~= nil
        end

        local genIndex = 0
        for _, obj in ipairs(generators) do
            if (genOn or progOn) and valid(obj) and inRange(obj) then
                genIndex = genIndex + 1
                local progress = generatorProgress(obj)
                local genColor = progress >= 100 and Color3.fromRGB(0, 255, 0) or MapObjectESP.GeneratorColor
                -- outline cuma kalau ESP Generator aktif
                if genOn then applyOutline(obj, genColor) else clearHighlight(obj) end
                -- progress muncul walau ESP Generator mati
                if progOn then
                    updateGeneratorLabel(obj, genIndex, genColor)
                else
                    clearGeneratorLabel(obj)
                end
            else
                clearHighlight(obj)
                clearGeneratorLabel(obj)
            end
        end

        for _, obj in ipairs(hooks) do
            if hookOn and valid(obj) and inRange(obj) then
                applyOutline(obj, MapObjectESP.HookColor)
            else
                clearHighlight(obj)
            end
        end

        for _, obj in ipairs(gates) do
            if gateOn and valid(obj) and inRange(obj) then
                applyOutline(obj, MapObjectESP.GateColor)
            else
                clearHighlight(obj)
            end
        end
    end))

    setConn("CUQYPUQY_ESP_MapAdded", workspace.DescendantAdded:Connect(function(inst)
        local n = inst.Name:lower()
        if n == "generator" or n == "generatorpoint" or n == "hook" or n == "hookpoint" or n == "exitlever" then
            scanLast = 0
        end
    end))
    setConn("CUQYPUQY_ESP_MapRemoved", workspace.DescendantRemoving:Connect(function(inst)
        if objectHighlights[inst] then clearHighlight(inst) end
        if generatorLabels[inst] then clearGeneratorLabel(inst) end
        scanLast = 0
    end))
end, function(e) logQuiet("[CUQYPUQY] object ESP error: " .. tostring(e)) end)


-- CUQYPUQY Map Object ESP: Pallet, Window and SCP. Generator ESP remains separate.
xpcall(function()
    local OESP = { Pallet = false, Vault = false, Window = false, SCP = false, Distance = math.huge }
    local COLORS = {
        Pallet = Color3.fromRGB(60, 255, 255),
        Window = Color3.fromRGB(60, 255, 255),
        SCP = Color3.fromRGB(255, 0, 255),
    }
    local ESPObjects, CachedSCP, CachedPallet = {}, {}, {}
    local WindowObjects = {}
    local Workspace = workspace

    local function CacheObject(obj)
        if not obj then return end
        local ln = string.lower(obj.Name)
        if string.find(ln, "scp", 1, true) then CachedSCP[obj] = true end
        if obj.Name == "Pallet" or obj.Name == "Palletwrong" then CachedPallet[obj] = true end
    end

    local function RemoveESP(obj)
        if not obj then return end
        if ESPObjects[obj] then pcall(function() ESPObjects[obj]:Destroy() end); ESPObjects[obj] = nil end
    end

    local function CreateESP(obj, color)
        if not obj or not obj.Parent then return end
        if ESPObjects[obj] then
            ESPObjects[obj].FillColor = color
            ESPObjects[obj].OutlineColor = color
            ESPObjects[obj].FillTransparency = _G.CUQYPUQYModeOutline and 1 or (_G.CUQYPUQYESPTransparency or 0.7)
            return
        end
        local adornee = obj
        if not (obj:IsA("Model") or obj:IsA("BasePart")) then
            adornee = obj:FindFirstChildWhichIsA("Model") or obj:FindFirstChildWhichIsA("BasePart", true)
            if not adornee then return end
        end
        local h = Instance.new("Highlight")
        h.Name = "__CUQYPUQYObjectESP__"
        h.Adornee = adornee
        h.FillColor = color
        h.OutlineColor = color
        h.FillTransparency = _G.CUQYPUQYModeOutline and 1 or (_G.CUQYPUQYESPTransparency or 0.7)
        h.OutlineTransparency = 0.3
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent = obj
        ESPObjects[obj] = h
        if not obj:GetAttribute("__CUQYPUQYAncHooked") then
            obj:SetAttribute("__CUQYPUQYAncHooked", true)
            obj.AncestryChanged:Connect(function(_, parent) if not parent then RemoveESP(obj) end end)
        end
    end

    local function GetObjectPosition(obj)
        if not obj then return nil end
        if obj:IsA("BasePart") then return obj.Position end
        if not obj:IsA("Model") then
            local part = obj:FindFirstChildWhichIsA("BasePart", true)
            return part and part.Position or nil
        end
        if obj:IsA("Model") then
            local ok, pivot = pcall(function() return obj:GetPivot().Position end)
            if ok then return pivot end
            local part = obj:FindFirstChildWhichIsA("BasePart", true)
            return part and part.Position or nil
        end
        return nil
    end

    local function UpdateSCPEsp(root)
        if not OESP.SCP then return end
        for obj in pairs(CachedSCP) do
            if obj and obj.Parent then
                local pos = GetObjectPosition(obj)
                if pos and (pos - root.Position).Magnitude <= OESP.Distance then
                    CreateESP(obj, COLORS.SCP)
                else
                    RemoveESP(obj)
                end
            end
        end
    end

    local function RemoveWindowESP(model)
        if not model then return end
        local data = WindowObjects[model]
        if data then
            if data.highlight then pcall(function() data.highlight:Destroy() end) end
            if data.box then pcall(function() data.box:Destroy() end) end
            if data.sel then pcall(function() data.sel:Destroy() end) end
            if data.bottomPart and data.bottomPart.Parent then
                pcall(function()
                    local original = data.bottomPart:GetAttribute("ESP_OrigTrans")
                    if original ~= nil then
                        data.bottomPart.Transparency = original
                        data.bottomPart:SetAttribute("ESP_OrigTrans", nil)
                    end
                end)
            end
            WindowObjects[model] = nil
        end
    end

    -- Outline mode: window pakai outline saja (tanpa fill & tanpa box solid).
    local function ApplyWindowStyle(data)
        if not data then return end
        local outline = _G.CUQYPUQYModeOutline == true
        if data.highlight then
            data.highlight.FillTransparency = outline and 1 or (_G.CUQYPUQYESPTransparency or 0.7)
            data.highlight.OutlineTransparency = outline and 0 or 0.1
        end
        if data.box then data.box.Visible = not outline end
        -- Mode Outline: Highlight bisa hilang (limit 31 / part transparan), jadi vault digambar
        -- pakai SelectionBox (garis outline) yang selalu tampil dan tidak kena limit Highlight.
        if data.sel then
            data.sel.Visible = outline
            data.sel.Color3 = COLORS.Window
        end
        if data.bottomPart and data.bottomPart.Parent then
            pcall(function()
                local original = data.bottomPart:GetAttribute("ESP_OrigTrans")
                if outline then
                    -- Highlight tidak menggambar part yang transparansinya 1, jadi tahan di 0.98 (hampir tak terlihat).
                    if data.bottomPart.Transparency > 0.98 then data.bottomPart.Transparency = 0.98 end
                elseif original ~= nil and data.bottomPart.Transparency > 0.5 then
                    data.bottomPart.Transparency = 0.5
                end
            end)
        end
    end

    local function HandleWindowObject(child)
        if not OESP.Vault or not child or child.Name ~= "VaultTrigger" then return end
        local model = child.Parent
        if not model or not model:IsA("Model") or WindowObjects[model] then return end
        local bottomPart = model:FindFirstChild("Bottom")
        if not bottomPart or not bottomPart:IsA("BasePart") then
            local bestSize = 0
            for _, part in ipairs(model:GetChildren()) do
                if part:IsA("BasePart") and part.Name ~= "VaultTrigger" and part.Name ~= "inviswall" and part.Size.Magnitude > bestSize then
                    bestSize = part.Size.Magnitude
                    bottomPart = part
                end
            end
        end
        if not bottomPart then return end
        if bottomPart:GetAttribute("ESP_OrigTrans") == nil then bottomPart:SetAttribute("ESP_OrigTrans", bottomPart.Transparency) end
        if bottomPart.Transparency > 0.5 then bottomPart.Transparency = 0.5 end
        local box = Instance.new("BoxHandleAdornment")
        box.Name = "cuqyWindowBox"
        box.Adornee = bottomPart
        box.Size = bottomPart.Size
        box.Color3 = COLORS.Window
        box.Transparency = 0.3
        box.AlwaysOnTop = true
        box.ZIndex = 5
        box.Parent = bottomPart
        local hl = Instance.new("Highlight")
        hl.Name = "cuqyWindowHighlight"
        hl.Adornee = model
        hl.FillColor = COLORS.Window
        hl.FillTransparency = _G.CUQYPUQYESPTransparency or 0.7
        hl.OutlineColor = COLORS.Window
        hl.OutlineTransparency = 0.1
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = model
        local sel = Instance.new("SelectionBox")
        sel.Name = "cuqyWindowOutline"
        sel.Adornee = bottomPart
        sel.Color3 = COLORS.Window
        sel.LineThickness = 0.04
        sel.SurfaceTransparency = 1
        sel.Transparency = 0
        sel.Visible = false
        sel.Parent = bottomPart
        WindowObjects[model] = { highlight = hl, box = box, sel = sel, bottomPart = bottomPart }
        ApplyWindowStyle(WindowObjects[model])
    end

    local function ScanAllWindows()
        if not OESP.Vault then return end
        local map = Workspace:FindFirstChild("Map")
        if not map then return end
        for _, obj in ipairs(map:GetDescendants()) do
            if obj.Name == "VaultTrigger" then HandleWindowObject(obj) end
        end
    end

    local objectCacheReady = false
    local function EnsureObjectCache()
        if objectCacheReady then return end
        objectCacheReady = true
        local descendants = Workspace:GetDescendants()
        for i = 1, #descendants do CacheObject(descendants[i]) end
    end
    Workspace.DescendantAdded:Connect(function(obj)
        if objectCacheReady or OESP.Pallet or OESP.SCP then CacheObject(obj) end
        if obj.Name == "VaultTrigger" and OESP.Vault then task.defer(function() HandleWindowObject(obj) end) end
    end)
    Workspace.DescendantRemoving:Connect(function(obj)
        CachedSCP[obj] = nil; CachedPallet[obj] = nil
        RemoveESP(obj)
        if WindowObjects[obj] then RemoveWindowESP(obj) end
    end)

    local elapsed, lastScan = 0, 0
    setConn("CUQYPUQY_ObjectESP", RunService.Heartbeat:Connect(function(dt)
        elapsed = elapsed + dt
        if elapsed < 1.0 then return end -- Lightweight cadence: cached ESP render/update every 1s; object types remain unchanged
        elapsed = 0
        local anyEnabled = OESP.Pallet or OESP.Vault or OESP.SCP
        if not anyEnabled then return end
        EnsureObjectCache()
        if os.clock() - lastScan >= 10 then
            lastScan = os.clock()
            if OESP.Vault then ScanAllWindows() end
        end
        local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        if OESP.Pallet then
            for obj in pairs(CachedPallet) do
                if obj and obj.Parent then
                    local pos = GetObjectPosition(obj)
                    if pos and (pos - root.Position).Magnitude <= OESP.Distance then
                        CreateESP(obj, COLORS.Pallet)
                    else
                        RemoveESP(obj)
                    end
                end
            end
        end
        if OESP.SCP then UpdateSCPEsp(root) end
    end))

    local Bridge = _G.CUQYPUQYObjectESPBridge

    -- Bear Trap ESP: independent lightweight scanner, rendered inside the Visual > Object ESP section.
    local BearTrapESP = {
        Enabled = false,
        Color = Color3.fromRGB(180, 120, 255),
        MaxDistance = 500,
        Highlights = setmetatable({}, { __mode = "k" }),
        Generation = 0,
    }

    local function IsBearTrapObject(obj)
        if not obj or not obj.Parent then return false end
        local name = string.lower(obj.Name or "")
        name = name:gsub("[%s_%-]", "")
        return name == "beartrap" or name == "beartrapmodel"
            or name:find("beartrap", 1, true) ~= nil
    end

    local function GetBearTrapAdornee(obj)
        if obj:IsA("BasePart") then return obj end
        if obj:IsA("Model") then
            return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
        end
        return obj:FindFirstChildWhichIsA("BasePart", true)
    end

    local function ClearBearTrapESP()
        for obj, highlight in pairs(BearTrapESP.Highlights) do
            if highlight then pcall(function() highlight:Destroy() end) end
            if obj then
                local label = obj:FindFirstChild("__CUQYPUQYBearTrapLabel")
                if label then pcall(function() label:Destroy() end) end
            end
            BearTrapESP.Highlights[obj] = nil
        end
    end

    local function ApplyBearTrapESP(obj, root)
        if not IsBearTrapObject(obj) then return end
        local adornee = GetBearTrapAdornee(obj)
        if not adornee or not root then return end
        if (adornee.Position - root.Position).Magnitude > BearTrapESP.MaxDistance then return end
        local h = BearTrapESP.Highlights[obj]
        if not h or not h.Parent then
            h = Instance.new("Highlight")
            h.Name = "CUQYPUQY_BearTrap_ESP"
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.FillTransparency = _G.CUQYPUQYESPTransparency or 0.7
            h.OutlineTransparency = 0
            h.Parent = obj
            BearTrapESP.Highlights[obj] = h
        end
        h.Adornee = obj
        h.FillColor = BearTrapESP.Color
        h.OutlineColor = BearTrapESP.Color
        h.Enabled = true

        -- Name label removed by request; keep the Bear Trap Highlight ESP only.
        local label = obj:FindFirstChild("__CUQYPUQYBearTrapLabel")
        if label then pcall(function() label:Destroy() end) end
    end

    local function StartBearTrapESP()
        BearTrapESP.Generation += 1
        local generation = BearTrapESP.Generation
        task.spawn(function()
            while BearTrapESP.Enabled and generation == BearTrapESP.Generation do
                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root then
                    for _, obj in ipairs(workspace:GetDescendants()) do
                        if not BearTrapESP.Enabled or generation ~= BearTrapESP.Generation then break end
                        if IsBearTrapObject(obj) then
                            pcall(ApplyBearTrapESP, obj, root)
                        end
                    end
                end
                for obj, h in pairs(BearTrapESP.Highlights) do
                    if not obj or not obj.Parent or not h or not h.Parent then
                        if h then pcall(function() h:Destroy() end) end
                        if obj then
                            local label = obj:FindFirstChild("__CUQYPUQYBearTrapLabel")
                            if label then pcall(function() label:Destroy() end) end
                        end
                        BearTrapESP.Highlights[obj] = nil
                    end
                end
                task.wait(2.5)
            end
        end)
    end


    -- All object ESP color controls are placed together after the toggles.
    _G.CUQYPUQYObjectESPAPI = {
        SetGenerator = function(v)
            Bridge.Generator.Enabled = v == true
            if not v then
                for _, obj in ipairs(Bridge.Generators or {}) do
                    Bridge.ClearHookObject(obj)
                    if not Bridge.Map.ShowProgress then Bridge.ClearLabel(obj) end
                end
            end
        end,
        SetProgress = function(v)
            Bridge.Map.ShowProgress = v == true
            if not v then for _, obj in ipairs(Bridge.Generators or {}) do Bridge.ClearLabel(obj) end end
        end,
        SetPallet = function(v)
            OESP.Pallet = v == true
            if OESP.Pallet then EnsureObjectCache() else for obj in pairs(CachedPallet) do RemoveESP(obj) end end
        end,
        SetVault = function(v)
            OESP.Vault = v == true
            if OESP.Vault then EnsureObjectCache(); ScanAllWindows() else for model in pairs(WindowObjects) do RemoveWindowESP(model) end end
        end,
        SetHook = function(v)
            Bridge.Map.Hook = v == true
            if not v then for _, obj in ipairs(Bridge.Hooks or {}) do Bridge.ClearHookObject(obj) end end
        end,
        SetGate = function(v)
            Bridge.Map.Gate = v == true
            if not v then for _, obj in ipairs(Bridge.Gates or {}) do Bridge.ClearObject(obj) end end
        end,
        SetSCP = function(v)
            OESP.SCP = v == true
            if OESP.SCP then EnsureObjectCache() else for obj in pairs(CachedSCP) do RemoveESP(obj) end end
        end,
        SetBearTrap = function(v)
            BearTrapESP.Enabled = v == true
            if BearTrapESP.Enabled then StartBearTrapESP() else BearTrapESP.Generation += 1; ClearBearTrapESP() end
        end,
        SetGeneratorColor = function(c) Bridge.Map.GeneratorColor = c end,
        SetPalletColor = function(c)
            COLORS.Pallet = c
            for obj, h in pairs(ESPObjects) do
                if h and CachedPallet[obj] then h.FillColor = c; h.OutlineColor = c end
            end
        end,
        SetVaultColor = function(c)
            COLORS.Window = c
            for _, data in pairs(WindowObjects) do
                if data.highlight then data.highlight.FillColor = c; data.highlight.OutlineColor = c end
                if data.box then data.box.Color3 = c end
                if data.sel then data.sel.Color3 = c end
            end
        end,
        SetOutlineMode = function(v)
            for _, data in pairs(WindowObjects) do ApplyWindowStyle(data) end
            for _, h in pairs(ESPObjects) do
                if h then h.FillTransparency = _G.CUQYPUQYModeOutline and 1 or (_G.CUQYPUQYESPTransparency or 0.7) end
            end
        end,
        SetHookColor = function(c) Bridge.Map.HookColor = c end,
        SetGateColor = function(c) Bridge.Map.GateColor = c end,
        SetSCPColor = function(c) COLORS.SCP = c end,
        SetBearTrapColor = function(c)
            BearTrapESP.Color = c
            for _, h in pairs(BearTrapESP.Highlights) do if h then h.FillColor = c; h.OutlineColor = c end end
        end,
        SetRadius = function(v) OESP.Distance = tonumber(v) or 500; Bridge.Map.Distance = OESP.Distance end,
        SetTransparency = function(v)
            _G.CUQYPUQYESPTransparency = math.clamp((tonumber(v) or 7) / 10, 0, 1)
            for _, data in pairs(WindowObjects) do ApplyWindowStyle(data) end
            for _, h in pairs(BearTrapESP.Highlights) do if h then h.FillTransparency = _G.CUQYPUQYESPTransparency end end
            for _, h in pairs(ESPObjects) do if h then h.FillTransparency = _G.CUQYPUQYModeOutline and 1 or _G.CUQYPUQYESPTransparency end end
        end,
    }
end, function(e) logQuiet("[CUQYPUQY] object ESP error: " .. tostring(e)) end)


-- cuqy Ror Auto Parry V1 engine (original feature logic).
--  AUTO PARRY V1
-- ============================================================
local CUQYPUQYState = getgenv().CUQYPUQYState or {}
getgenv().CUQYPUQYState = CUQYPUQYState

-- ============================================================
--  AUTO PARRY V1 (engine dari parry.lua) 
--  Global: getgenv().CUQYPUQY_AutoParryV1 | State: CUQYPUQYState.AutoParryV1
-- ============================================================
CUQYPUQYState.AutoParryV1 = false
do
    pcall(function()
        local previous = getgenv().CUQYPUQY_AutoParryV1
        if previous then
            previous.Enabled = false
            previous.CircleVisible = false
            if type(previous.Destroy) == "function" then previous.Destroy() end
        end
    end)
    pcall(function()
        local stale = workspace:FindFirstChild("CUQYPUQY_ParryCircleVisualV1")
        if stale then stale:Destroy() end
    end)
local AP
do
    local W = getgenv()
    local rawSpawn = task.spawn
    local CollectionService = game:GetService("CollectionService")
    local ProximityPromptService = game:GetService("ProximityPromptService")


    AP = {
        Enabled = false,
        Range = 14,
        FaceSensitivity = 10,
        AggressiveMode = false,
        CircleVisible = false,
        RangeColor = Color3.fromRGB(255, 255, 255),
        Distance = 15,
        FaceBias = 10,
    }
    W.CUQYPUQY_AutoParryV1 = AP


    local AttackSkip = {
        ["106871536134254"] = false,
        ["117070354890871"] = false,
        ["73681849513551"]  = false,
        ["100014992013740"] = false,
    }
    AP.AttackSkip = AttackSkip


    local LUNGE_IDS = {}
    for _, id in ipairs({
        "71008020992570","72742711718023","72908958549833","73923929500477","74968262036854",
        "75857500533792","76385865186777","76503974441748","77081789642514","78432063483146",
        "78935059863801","79935565590141","79965656177566","80411309607666","82666958311998",
        "83873880822918","84525330720658","85030641905220","89185525343404","92125118598365",
        "92362656727126","92554564590253","96839438835309","99472251587670","102055678391920",
        "104689417033027","105374834496520","109402730355822","111920872708571","112166042383605",
        "112633191985365","112840768179724","113255068724446","115244153053858","117042998468241",
        "117207742458428","118907603246885","119752564209631","121216847022485","121571390309073",
        "122812055447896","123047897844134","123812278891591","124706657239027","124735239320776",
        "125224839697689","126081405469607","126497551689502","126527634689050","126626340093785",
        "126751859125353","128241974219045","129784271201071","130012819736632","130585295123651",
        "130593238885843","132817836308238","133002120549396","133881825716964","133963973694098",
        "134838390519433","135002183282873","135403091566760","135727476735024","136365031119137",
        "137504605181913","137688077908355","137795837089724","137846825408335","138045669415653",
        "138720291317243","117187218825161","105221485497534","86868198964957","134758728973154",
        "132636403911470","125350153877085","2874840706","110850539331763","72042024",
        "139369275981139","113691709436161","129626174716003","75618342544502","93902163029544",
        "79310600168078","104540716539347","101636125032002","125430111937587","81963230963908",
        "84926129581106","83333467665074","127417297154354",
    }) do LUNGE_IDS[id] = true end


    local SKIP_IDS = {}
    for _, id in ipairs({
        "86266790353635","84093948968516","102746205979822","99210996402874","121108316060822",
        "109928123357793","110466971021611","110355011987939","135181748009911","77210283630654",
        "108211560927158","104192089592095","109257644640676","98163597193511","111223305405046",
        "75258958842388","93136435416899","92098503722633","117886494230451",
    }) do SKIP_IDS[id] = true end


    local SPECIAL_NAMES = {
        ["101443662521580"] = "Veil Spear Throw 1",
        ["127622545856523"] = "Veil Spear Throw 2",
        ["76744850905644"]  = "Myers Grab",
        ["71001061734896"]  = "Take Out Spear",
        ["129669521834246"] = "Put Away Spear",
    }
    local DEFAULT_ATTACKS = {
        ["106871536134254"] = {Name = "Masked Alex Attack", Default = true},
        ["117070354890871"] = {Name = "Masked Alex Lunge",  Default = true},
        ["73681849513551"]  = {Name = "Hidden Dash",        Default = true},
        ["100014992013740"] = {Name = "Abysswalker Slash",  Default = true},
    }


    local state = {
        LastAttempt = 0, LastSuccess = 0,
        SeenAnimators = setmetatable({}, {__mode = "k"}),
        SeenModels = setmetatable({}, {__mode = "k"}),
        ActiveClient = nil, ClientModule = nil, ClientHooked = false,
        WarnedFallback = false, LastGcScan = 0,
    }
    local Connections = {}
    local function addConn(c) table.insert(Connections, c); return c end


    local prompt = { HoldingPrompt = false, HoldSince = 0, UntilTime = 0 }
    addConn(ProximityPromptService.PromptButtonHoldBegan:Connect(function(_, plr)
        if plr == LocalPlayer then prompt.HoldingPrompt = true; prompt.HoldSince = tick() end
    end))
    addConn(ProximityPromptService.PromptButtonHoldEnded:Connect(function(_, plr)
        if plr == LocalPlayer then
            prompt.HoldingPrompt = false
            prompt.UntilTime = math.max(prompt.UntilTime, tick() + 0.35)
        end
    end))
    addConn(ProximityPromptService.PromptTriggered:Connect(function(_, plr)
        if plr == LocalPlayer then
            prompt.HoldingPrompt = false
            prompt.UntilTime = tick() + 1.2
        end
    end))


    local function checkFace(killerHRP, myHRP)
        if AP.AggressiveMode then return true end
        if not killerHRP or not myHRP then return false end
        local delta = myHRP.Position - killerHRP.Position
        if delta.Magnitude <= 0.001 then return true end
        local angle = 15 + math.clamp(tonumber(AP.FaceSensitivity) or 10, 0, 10) / 10 * 75
        return killerHRP.CFrame.LookVector:Dot(delta.Unit) >= math.cos(math.rad(angle))
    end


    local function checkRange(killerHRP, myHRP, tPos, vel)
        if not killerHRP or not myHRP then return false end
        local dist = ((tPos or killerHRP.Position) - myHRP.Position).Magnitude
        local maxRange = math.clamp(tonumber(AP.Range) or 14, 5, 35)
        if dist > maxRange and not tPos then
            local extend = 0
            pcall(function()
                local delta = myHRP.Position - killerHRP.Position
                if delta.Magnitude > 0.01 then
                    local unit = delta.Unit
                    local vel1 = killerHRP.AssemblyLinearVelocity or Vector3.zero
                    if vel and vel.Magnitude > vel1.Magnitude then vel1 = vel end
                    local vel2 = myHRP.AssemblyLinearVelocity or Vector3.zero
                    local closing = math.max(0, vel1:Dot(unit) - vel2:Dot(unit))
                    local ping = 0.05
                    local ok, p = pcall(function() return LocalPlayer:GetNetworkPing() end)
                    if ok and type(p) == "number" then ping = p end
                    extend = math.clamp(closing * (ping * 2 + 0.16), 0, 26)
                end
            end)
            maxRange = maxRange + extend
        end
        if dist > maxRange then return false end
        return checkFace(killerHRP, myHRP)
    end


    local function hasParryTool()
        local char = LocalPlayer.Character
        local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
        local equipped = tostring(LocalPlayer:GetAttribute("EquippedItem") or ""):lower()
        if equipped:find("parry") or equipped:find("dagger") then
            if char then
                local t = char:FindFirstChild("Parrying Dagger") or char:FindFirstChild("Parry Dagger")
                if t then return t end
            end
            if backpack then
                local t = backpack:FindFirstChild("Parrying Dagger") or backpack:FindFirstChild("Parry Dagger")
                if t then return t end
            end
            return true
        end
        local containers = {}
        if char then table.insert(containers, char) end
        if backpack then table.insert(containers, backpack) end
        for _, c in ipairs(containers) do
            for _, child in ipairs(c:GetChildren()) do
                local n = child.Name:lower()
                if n:find("parry") or n:find("dagger") then return child end
            end
        end
        return nil
    end


    local function getClient()
        local function isValid(c)
            return type(c) == "table" and type(c.Parry) == "function" and c.tool and c.tool.Parent
        end
        if isValid(state.ActiveClient) then return state.ActiveClient end
        if isValid(_G.CUQYPUQY_ActiveParryClient) then state.ActiveClient = _G.CUQYPUQY_ActiveParryClient; return state.ActiveClient end
        if not state.ClientModule then
            pcall(function()
                local M = ReplicatedStorage:FindFirstChild("Modules")
                local I = M and M:FindFirstChild("Items")
                local P = I and I:FindFirstChild("ParryingDagger")
                local PC = P and P:FindFirstChild("ParryClient")
                if PC then state.ClientModule = require(PC) end
            end)
        end
        if type(state.ClientModule) == "table" and not state.ClientHooked then
            state.ClientHooked = true
            pcall(function()
                local origNew = state.ClientModule.new
                if type(origNew) == "function" then
                    state.ClientModule.new = function(...)
                        local c = origNew(...)
                        state.ActiveClient = c
                        _G.CUQYPUQY_ActiveParryClient = c
                        return c
                    end
                end
            end)
        end
        if typeof(getgc) == "function" and tick() - state.LastGcScan > 3 then
            state.LastGcScan = tick()
            local ok, gc = pcall(getgc, true)
            if ok and type(gc) == "table" then
                for _, c in ipairs(gc) do
                    if type(c) == "table" and type(c.Parry) == "function" and c.tool and c.tool.Parent then
                        if getmetatable(c) == state.ClientModule or rawget(c, "parryEvent") or rawget(c, "daggerFolder") or rawget(c, "tool") then
                            state.ActiveClient = c
                            _G.CUQYPUQY_ActiveParryClient = c
                                return c
                        end
                    end
                end
            end
        end
        return nil
    end


    local function doFallback()
        local fired = false
        pcall(function()
            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            local mob = pg and (pg:FindFirstChild("Survivor-mob") or pg:FindFirstChild("Survivor"))
            local ctrl = mob and mob:FindFirstChild("Controls")
            local btn = ctrl and (ctrl:FindFirstChild("Gui-mob") or ctrl:FindFirstChild("action"))
            if btn then
                -- Satu metode saja (firesignal ATAU getconnections), Down lalu Up dengan jeda,
                -- dan Up SELALU dikirim supaya tombol aksi tidak nyangkut (bikin gak bisa gerak/vault).
                local conns, connsUp
                if typeof(firesignal) ~= "function" and typeof(getconnections) == "function" then
                    local ok, c = pcall(function() return getconnections(btn.MouseButton1Down) end)
                    if ok and type(c) == "table" then conns = c end
                    local ok1, c1 = pcall(function() return getconnections(btn.MouseButton1Up) end)
                    if ok1 and type(c1) == "table" then connsUp = c1 end
                end
                if typeof(firesignal) == "function" then
                    pcall(function() firesignal(btn.MouseButton1Down) end)
                    fired = true
                elseif conns then
                    for _, c in ipairs(conns) do pcall(function() c:Fire(); fired = true end) end
                end
                if fired then
                    task.delay(0.05, function()
                        if typeof(firesignal) == "function" then
                            pcall(function() firesignal(btn.MouseButton1Up) end)
                        elseif connsUp then
                            for _, c in ipairs(connsUp) do pcall(function() c:Fire() end) end
                        end
                    end)
                end
            end
        end)
        local tool = hasParryTool()
        if typeof(tool) == "Instance" and tool:IsA("Tool") then
            pcall(function() tool:Activate(); fired = true end)
        end
        return fired
    end


    local rotDepth = 0
    local function autoroateGuard()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return nil end
        rotDepth = rotDepth + 1
        pcall(function() hum.AutoRotate = false end)
        local done = false
        return function()
            if done then return end
            done = true
            task.delay(0.04, function()
                rotDepth = math.max(0, rotDepth - 1)
                if rotDepth == 0 and hum and hum.Parent and char == LocalPlayer.Character then
                    pcall(function() hum.AutoRotate = true end)
                end
            end)
        end
    end


    local ACTION_KEYWORDS = {"repair","generator","unhook","hooking","rescu","gate","vault","pallet","dropping","interact","opening"}
    local ANIM_KEYWORDS   = {"repair","generator","unhook","rescue","hook","gate","exit","vault","window","pallet","drop"}


    local function hasBlockingAttr(inst)
        local ok, attrs = pcall(function() return inst:GetAttributes() end)
        if not ok or type(attrs) ~= "table" then return false end
        for k, v in pairs(attrs) do
            if v == true then
                local n = string.lower(tostring(k))
                if not (n:find("^can") or n:find("^has") or n:find("^allow")) then
                    for _, kw in ipairs(ACTION_KEYWORDS) do
                        if n:find(kw, 1, true) then return true end
                    end
                end
            end
        end
        return false
    end


    local function isDoingAction()
        local t = tick()
        if t < prompt.UntilTime then return true end
        if prompt.HoldingPrompt and t - prompt.HoldSince < 15 then return true end
        local char = LocalPlayer.Character
        if not char then return false end
        if hasBlockingAttr(char) or hasBlockingAttr(LocalPlayer) then return true end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local animator = hum and hum:FindFirstChildOfClass("Animator")
        if animator then
            local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
            if ok and tracks then
                for _, track in ipairs(tracks) do
                    local s = ""
                    pcall(function()
                        local p = track.Priority
                        if p == Enum.AnimationPriority.Action or p == Enum.AnimationPriority.Action2
                            or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4 then
                            s = string.lower(tostring(track.Name) .. " " .. tostring(track.Animation and track.Animation.Name or ""))
                        end
                    end)
                    if s ~= "" and not s:find("parry", 1, true) and not s:find("dagger", 1, true) then
                        for _, kw in ipairs(ANIM_KEYWORDS) do
                            if s:find(kw, 1, true) then return true end
                        end
                    end
                end
            end
        end
        return false
    end


    local function tryParry(reason)
        if AP.Enabled ~= true then return false end
        if tick() - state.LastAttempt < 0.012 then return false end
        if not hasParryTool() then return false end
        if isDoingAction() then return false end
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hum or hum.Health <= 0 then return false end
        if char:GetAttribute("Knocked") or LocalPlayer:GetAttribute("Knocked")
            or char:GetAttribute("IsHooked") or LocalPlayer:GetAttribute("IsHooked")
            or char:GetAttribute("IsCarried") or LocalPlayer:GetAttribute("IsCarried")
            or char:GetAttribute("IsDead") or LocalPlayer:GetAttribute("IsDead") then return false end
        local client = getClient()
        if client and (client.isParryOnCooldown or client.isParryResolving) then return false end
        if tick() - state.LastSuccess < 0.1 then return false end
        if tick() < (state.BusyUntil or 0) then return false end
        state.LastAttempt = tick()
        state.BusyUntil = tick() + 0.085
        local restore = autoroateGuard()
        if client then
            local ok, result = pcall(function()
                if client.character ~= char and type(client._bindCharacter) == "function" then
                    pcall(function() client:_bindCharacter(char) end)
                end
                return client:Parry()
            end)
            if ok and result ~= false then
                state.LastSuccess = tick()
                if restore then restore() end
                return true
            end
            if restore then restore() end
            return false
        end
        local ok2, result2 = pcall(doFallback)
        if ok2 and result2 then
            state.LastSuccess = tick()
            if restore then restore() end
            if not state.WarnedFallback then
                state.WarnedFallback = true
                warn("[cuqy HUB AUTO PARRY V1] GUI/tool fallback activated")
            end
            return true
        end
        if restore then restore() end
        if not state.WarnedFallback then
            state.WarnedFallback = true
            warn("[cuqy HUB AUTO PARRY V1] Attack detected, no ParryClient available")
        end
        return false
    end


    local function handleAnim(track, char)
        if not AP.Enabled or not track or not char or not char.Parent then return end
        local id = ""
        pcall(function() id = tostring(track.Animation.AnimationId):match("%d+") or "" end)
        if id == "" then return end
        if SKIP_IDS[id] then return end
        if SPECIAL_NAMES[id] then return end
        if string.lower(tostring(char.Name or "")):find("veil", 1, true) then
            local n1, n2 = "", ""
            pcall(function() n1 = string.lower(tostring(track.Name or "")) end)
            pcall(function() n2 = string.lower(tostring(track.Animation and track.Animation.Name or "")) end)
            local s = n1 .. " " .. n2
            if s:find("spear", 1, true) or s:find("throw", 1, true) or s:find("charge", 1, true) then return end
        end
        local def = DEFAULT_ATTACKS[id]
        if def and AttackSkip[id] == true then return end
        if LUNGE_IDS[id] ~= true and (def == nil or def.Default ~= true) then return end
        local ok, timePos = pcall(function() return track.TimePosition or 0 end)
        if ok and timePos > 0.55 then return end
        -- raw spawn: per-anim thread, tidak ikut tracker utama (short-lived)
        rawSpawn(function()
            local startT = tick()
            local lastPos, lastT, velEst
            while AP.Enabled and track.IsPlaying do
                local tp = 0
                pcall(function() tp = track.TimePosition or 0 end)
                if tp > 0.55 then break end
                local myChar = LocalPlayer.Character
                local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
                local kHRP = char:FindFirstChild("HumanoidRootPart")
                if kHRP then
                    local now = tick()
                    local pos = kHRP.Position
                    if lastPos and now > lastT then
                        local v = (pos - lastPos) / (now - lastT)
                        velEst = velEst and velEst * 0.5 + v * 0.5 or v
                    end
                    lastPos, lastT = pos, now
                end
                if myHRP and kHRP and checkRange(kHRP, myHRP, nil, velEst) then
                    if tryParry("anim:" .. id) then return end
                end
                RunService.Heartbeat:Wait()
                if tick() - startT >= 0.60 then break end
            end
        end)
    end


    local function hookAnimator(animator, char)
        if not animator or state.SeenAnimators[animator] then return end
        state.SeenAnimators[animator] = true
        local ok, conn = pcall(function()
            return animator.AnimationPlayed:Connect(function(track)
                pcall(handleAnim, track, char)
            end)
        end)
        if ok and conn then addConn(conn) end
        pcall(function()
            for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
                rawSpawn(handleAnim, t, char)
            end
        end)
    end


    local function hookCharacter(char)
        if not char or state.SeenModels[char] then return end
        state.SeenModels[char] = true
        local function bind(inst)
            if inst:IsA("Humanoid") then
                local animator = inst:FindFirstChildOfClass("Animator")
                if animator then hookAnimator(animator, char) end
                addConn(inst.ChildAdded:Connect(function(c)
                    if c:IsA("Animator") then hookAnimator(c, char) end
                end))
            end
        end
        for _, c in ipairs(char:GetChildren()) do pcall(bind, c) end
        addConn(char.ChildAdded:Connect(function(c) pcall(bind, c) end))
    end


    local function isKillerChar(char)
        if not char or not char:IsA("Model") or char == LocalPlayer.Character then return false end
        if not char:FindFirstChildOfClass("Humanoid") or not char:FindFirstChild("HumanoidRootPart") then return false end
        local plr = Players:GetPlayerFromCharacter(char)
        if plr == LocalPlayer then return false end
        local function chk(inst)
            return inst and (inst:GetAttribute("Role") == "Killer" or inst:GetAttribute("IsKiller") == true)
        end
        if chk(char) or chk(plr) then return true end
        if plr and plr.Team then
            local t = plr.Team.Name:lower()
            if t:find("killer") or t:find("slasher") or t:find("hunter") or t:find("monster") then return true end
            if not t:find("survivor") and not t:find("lobby") and not t:find("spectat") then return true end
        end
        local K = workspace:FindFirstChild("Killers")
        if K and char:IsDescendantOf(K) then return true end
        local n = char.Name:lower()
        for _, kw in ipairs({"zombie","slasher","monster","killer","veil","stalker","masked","abysswalker","hunter"}) do
            if n:find(kw, 1, true) then return true end
        end
        return false
    end


    local function getAllKillers()
        local list, seen = {}, {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local c = p.Character
                if c and not seen[c] and isKillerChar(c) then
                    seen[c] = true
                    table.insert(list, c)
                end
            end
        end
        local K = workspace:FindFirstChild("Killers")
        if K then
            for _, d in ipairs(K:GetDescendants()) do
                if d:IsA("Model") and not seen[d] and isKillerChar(d) then
                    seen[d] = true
                    table.insert(list, d)
                end
            end
        end
        for _, c in ipairs(workspace:GetChildren()) do
            if c:IsA("Model") and not seen[c] and isKillerChar(c) then
                seen[c] = true
                table.insert(list, c)
            end
        end
        return list
    end


    addConn(task.spawn(function()
        while true do
            if AP.Enabled then
                for _, k in ipairs(getAllKillers()) do pcall(hookCharacter, k) end
                task.wait(0.1)
            else
                task.wait(0.35)
            end
        end
    end))


    addConn(Players.PlayerAdded:Connect(function(player)
        if player == LocalPlayer then return end
        addConn(player.CharacterAdded:Connect(function(char)
            task.defer(function()
                if char and isKillerChar(char) then hookCharacter(char) end
            end)
        end))
    end))


    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            addConn(p.CharacterAdded:Connect(function(char)
                task.defer(function()
                    if char and isKillerChar(char) then hookCharacter(char) end
                end)
            end))
        end
    end


    -- Range circle: segmented neon ring (visual-only; Auto Parry logic unchanged)
    local ringFolder
    local ringSegments = {}
    local RING_SEGMENTS = 96
    local RING_ALPHA = 0.2
    local RING_THICK = 0.08
    local RING_HEIGHT = 0.1

    local function cleanupRing()
        for _, segment in ipairs(ringSegments) do
            pcall(function() segment:Destroy() end)
        end
        ringSegments = {}
        if ringFolder then
            pcall(function() ringFolder:Destroy() end)
            ringFolder = nil
        end
    end

    local function ensureRing()
        if #ringSegments == RING_SEGMENTS and ringFolder and ringFolder.Parent then return end
        cleanupRing()
        ringFolder = Instance.new("Folder")
        ringFolder.Name = "CUQYPUQY_ParryCircleVisualV1"
        ringFolder.Parent = workspace

        for i = 1, RING_SEGMENTS do
            local segment = Instance.new("Part")
            segment.Name = "ParryRingSegment" .. i
            segment.Anchored = true
            segment.CanCollide = false
            segment.CanTouch = false
            segment.CanQuery = false
            segment.CastShadow = false
            segment.Material = Enum.Material.Neon
            segment.Color = Color3.fromRGB(168, 85, 247)
            segment.Transparency = RING_ALPHA
            segment.Size = Vector3.new(RING_THICK, RING_HEIGHT, 1)
            segment.Parent = ringFolder
            ringSegments[i] = segment
        end
    end

    local function isKillerInsideRange(myHRP, range)
        if not myHRP then return false end
        for _, killerChar in ipairs(getAllKillers()) do
            local killerHRP = killerChar and killerChar:FindFirstChild("HumanoidRootPart")
            if killerHRP and (killerHRP.Position - myHRP.Position).Magnitude <= range then
                return true
            end
        end
        return false
    end

    local function updateRing(center, range, ringColor)
        local segmentLength = (2 * math.pi * range / RING_SEGMENTS) * 1.05
        for i, segment in ipairs(ringSegments) do
            local theta = (i - 1) / RING_SEGMENTS * math.pi * 2
            segment.Size = Vector3.new(RING_THICK, RING_HEIGHT, segmentLength)
            segment.Color = ringColor
            segment.CFrame = CFrame.new(center)
                * CFrame.Angles(0, theta, 0)
                * CFrame.new(range, 0, 0)
        end
    end

    addConn(RunService.Heartbeat:Connect(function()
        local myChar = LocalPlayer.Character
        local hrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not AP.Enabled or not AP.CircleVisible or not hrp then
            cleanupRing()
            return
        end

        ensureRing()
        local range = math.clamp(tonumber(AP.Range) or 14, 5, 35)
        local center = hrp.Position + Vector3.new(0, -2.8, 0)
        local ringColor = isKillerInsideRange(hrp, range)
            and Color3.fromRGB(0, 255, 90)
            or Color3.fromRGB(255, 55, 55)
        updateRing(center, range, ringColor)
    end))

    -- cuqy HUB UI adapter: expose only controls belonging to the new engine.
    function AP.SetEnabled(value)
        AP.Enabled = value == true
        CUQYPUQYState.AutoParryV1 = AP.Enabled
        if not AP.Enabled then cleanupRing() end
    end
    function AP.SetRange(value)
        AP.Range = math.clamp(tonumber(value) or 14, 5, 35)
    end
    function AP.SetRangeESP(value)
        AP.CircleVisible = value == true
        if not AP.CircleVisible then cleanupRing() end
    end
    function AP.SetFaceSensitivity(value)
        AP.FaceSensitivity = math.clamp(tonumber(value) or 10, 0, 10)
    end
    function AP.SetAggressiveMode(value)
        AP.AggressiveMode = value == true
    end

    -- Lifecycle-only recovery: invalidate a cached ParryClient when the local
    -- character/tool changes (for example, lobby -> match). The parry detector,
    -- timing, range checks and Parry() call above remain unchanged.
    function AP.ResetClientCache()
        state.ActiveClient = nil
        _G.CUQYPUQY_ActiveParryClient = nil
        state.LastGcScan = 0
    end
    function AP.Destroy()
        AP.Enabled = false
        AP.CircleVisible = false
        cleanupRing()
        for _, connection in ipairs(Connections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(Connections)
    end
end

-- Rebind cached ParryClient references around local character/tool lifecycle.
-- This is deliberately outside the Auto Parry engine and does not change its logic.
do
    local function isParryRelatedTool(inst)
        if not inst or not inst:IsA("Tool") then return false end
        local n = string.lower(inst.Name or "")
        return n:find("parry", 1, true) ~= nil or n:find("dagger", 1, true) ~= nil
    end

    local function watchCharacter(character)
        if not character then return end
        AP.ResetClientCache()
        character.ChildAdded:Connect(function(child)
            if isParryRelatedTool(child) then AP.ResetClientCache() end
        end)
        character.ChildRemoved:Connect(function(child)
            if isParryRelatedTool(child) then AP.ResetClientCache() end
        end)
    end

    if LocalPlayer.Character then
        watchCharacter(LocalPlayer.Character)
    end
    LocalPlayer.CharacterAdded:Connect(function(character)
        watchCharacter(character)
    end)
    LocalPlayer.CharacterRemoving:Connect(function()
        AP.ResetClientCache()
    end)

    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        backpack.ChildAdded:Connect(function(child)
            if isParryRelatedTool(child) then AP.ResetClientCache() end
        end)
        backpack.ChildRemoved:Connect(function(child)
            if isParryRelatedTool(child) then AP.ResetClientCache() end
        end)
    end
    LocalPlayer.ChildAdded:Connect(function(child)
        if child:IsA("Backpack") then
            child.ChildAdded:Connect(function(tool)
                if isParryRelatedTool(tool) then AP.ResetClientCache() end
            end)
            child.ChildRemoved:Connect(function(tool)
                if isParryRelatedTool(tool) then AP.ResetClientCache() end
            end)
        end
    end)
end
end



-- ============================================================
--  AUTO PARRY V2 (cuqyParry - kode asli)
-- ============================================================
do
local ReplicatedStorage = game:GetService("ReplicatedStorage")
pcall(function()
    local previous = getgenv().CUQYPUQY_cuqyParry
    if previous then
        previous.Enabled = false
        previous.CircleVisible = false
        if type(previous.Destroy) == "function" then previous.Destroy() end
    end
end)
pcall(function()
    for _, stale in ipairs(workspace:GetChildren()) do
        if stale.Name == "cuqy_ParryCircleAnchor" then stale:Destroy() end
    end
end)
getgenv().CUQYPUQY_cuqyParry = (function()
    local AP = { Enabled = false, Range = 14, FaceSensitivity = 10, AggressiveMode = false, CircleVisible = false, RangeColor = Color3.fromRGB(255, 255, 255), Distance = 15, FaceBias = 10, CircleAnimation = "Pop" }
    local AttackSkip = { ["106871536134254"] = false, ["117070354890871"] = false, ["73681849513551"] = false, ["100014992013740"] = false }
    AP.AttackSkip = AttackSkip

    local LUNGE_IDS = {}
    for _, id in ipairs({
        "71008020992570","72742711718023","72908958549833","73923929500477","74968262036854",
        "75857500533792","76385865186777","76503974441748","77081789642514","78432063483146",
        "78935059863801","79935565590141","79965656177566","80411309607666","82666958311998",
        "83873880822918","84525330720658","85030641905220","89185525343404","92125118598365",
        "92362656727126","92554564590253","96839438835309","99472251587670","102055678391920",
        "104689417033027","105374834496520","109402730355822","111920872708571","112166042383605",
        "112633191985365","112840768179724","113255068724446","115244153053858","117042998468241",
        "117207742458428","118907603246885","119752564209631","121216847022485","121571390309073",
        "122812055447896","123047897844134","123812278891591","124706657239027","124735239320776",
        "125224839697689","126081405469607","126497551689502","126527634689050","126626340093785",
        "126751859125353","128241974219045","129784271201071","130012819736632","130585295123651",
        "130593238885843","132817836308238","133002120549396","133881825716964","133963973694098",
        "134838390519433","135002183282873","135403091566760","135727476735024","136365031119137",
        "137504605181913","137688077908355","137795837089724","137846825408335","138045669415653",
        "138720291317243","117187218825161","105221485497534","86868198964957","134758728973154",
        "132636403911470","125350153877085","2874840706","110850539331763","72042024",
        "139369275981139","113691709436161","129626174716003","75618342544502","93902163029544",
        "79310600168078","104540716539347","101636125032002","125430111937587","81963230963908",
        "84926129581106","83333467665074","127417297154354",
    }) do LUNGE_IDS[id] = true end

    local SKIP_IDS = {}
    for _, id in ipairs({
        "86266790353635","84093948968516","102746205979822","99210996402874","121108316060822",
        "109928123357793","110466971021611","110355011987939","135181748009911","77210283630654",
        "108211560927158","104192089592095","109257644640676","98163597193511","111223305405046",
        "75258958842388","93136435416899","92098503722633","117886494230451",
    }) do SKIP_IDS[id] = true end

    local SPECIAL_NAMES = { ["101443662521580"] = "Veil Spear Throw 1", ["127622545856523"] = "Veil Spear Throw 2", ["76744850905644"] = "Myers Grab", ["71001061734896"] = "Take Out Spear", ["129669521834246"] = "Put Away Spear" }
    local DEFAULT_ATTACKS = {
        ["106871536134254"] = {Name = "Masked Alex Attack", Default = true}, ["117070354890871"] = {Name = "Masked Alex Lunge", Default = true},
        ["73681849513551"] = {Name = "Hidden Dash", Default = true}, ["100014992013740"] = {Name = "Abyswalker Slash", Default = true},
    }

    local state = { LastAttempt = 0, LastSuccess = 0, SeenAnimators = setmetatable({}, {__mode = "k"}), SeenModels = setmetatable({}, {__mode = "k"}), ActiveClient = nil, ClientModule = nil, ClientHooked = false, WarnedFallback = false, LastGcScan = 0 }
    local Connections = {}
    local function addConn(c) table.insert(Connections, c); return c end
    local prompt = { HoldingPrompt = false, HoldSince = 0, UntilTime = 0 }
    local ProximityPromptService = game:GetService("ProximityPromptService")

    addConn(ProximityPromptService.PromptButtonHoldBegan:Connect(function(_, plr) if plr == LocalPlayer then prompt.HoldingPrompt = true; prompt.HoldSince = tick() end end))
    addConn(ProximityPromptService.PromptButtonHoldEnded:Connect(function(_, plr) if plr == LocalPlayer then prompt.HoldingPrompt = false; prompt.UntilTime = math.max(prompt.UntilTime, tick() + 0.35) end end))
    addConn(ProximityPromptService.PromptTriggered:Connect(function(_, plr) if plr == LocalPlayer then prompt.HoldingPrompt = false; prompt.UntilTime = tick() + 1.2 end end))

    local function checkFace(killerHRP, myHRP)
        if AP.AggressiveMode then return true end
        if not killerHRP or not myHRP then return false end
        local delta = myHRP.Position - killerHRP.Position
        if delta.Magnitude <= 0.001 then return true end
        local angle = 15 + math.clamp(tonumber(AP.FaceSensitivity) or 10, 0, 10) / 10 * 75
        return killerHRP.CFrame.LookVector:Dot(delta.Unit) >= math.cos(math.rad(angle))
    end

    local function checkRange(killerHRP, myHRP, tPos, vel)
        if not killerHRP or not myHRP then return false end
        local dist = ((tPos or killerHRP.Position) - myHRP.Position).Magnitude
        local maxRange = math.clamp(tonumber(AP.Range) or 14, 5, 35)
        if dist > maxRange and not tPos then
            local extend = 0
            pcall(function()
                local delta = myHRP.Position - killerHRP.Position
                if delta.Magnitude > 0.01 then
                    local unit = delta.Unit; local vel1 = killerHRP.AssemblyLinearVelocity or Vector3.zero
                    if vel and vel.Magnitude > vel1.Magnitude then vel1 = vel end
                    local vel2 = myHRP.AssemblyLinearVelocity or Vector3.zero
                    local closing = math.max(0, vel1:Dot(unit) - vel2:Dot(unit)); local ping = 0.05
                    local ok, p = pcall(function() return LocalPlayer:GetNetworkPing() end); if ok and type(p) == "number" then ping = p end
                    extend = math.clamp(closing * (ping * 2 + 0.16), 0, 26)
                end
            end)
            maxRange = maxRange + extend
        end
        if dist > maxRange then return false end
        return checkFace(killerHRP, myHRP)
    end

    local function hasParryTool()
        local char = LocalPlayer.Character; local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
        local equipped = tostring(LocalPlayer:GetAttribute("EquippedItem") or ""):lower()
        if equipped:find("parry") or equipped:find("dagger") then
            if char then local t = char:FindFirstChild("Parrying Dagger") or char:FindFirstChild("Parry Dagger"); if t then return t end end
            if backpack then local t = backpack:FindFirstChild("Parrying Dagger") or backpack:FindFirstChild("Parry Dagger"); if t then return t end end
            return true
        end
        local containers = {}; if char then table.insert(containers, char) end; if backpack then table.insert(containers, backpack) end
        for _, c in ipairs(containers) do
            for _, child in ipairs(c:GetChildren()) do
                local n = child.Name:lower(); if n:find("parry") or n:find("dagger") then return child end
            end
        end
        return nil
    end

    local function getClient()
        local function isValid(c) return type(c) == "table" and type(c.Parry) == "function" and c.tool and c.tool.Parent end
        if isValid(state.ActiveClient) then return state.ActiveClient end
        if isValid(_G.cuqy_ActiveParryClient) then state.ActiveClient = _G.cuqy_ActiveParryClient; return state.ActiveClient end
        if not state.ClientModule then
            pcall(function()
                local M = ReplicatedStorage:FindFirstChild("Modules"); local I = M and M:FindFirstChild("Items")
                local P = I and I:FindFirstChild("ParryingDagger"); local PC = P and P:FindFirstChild("ParryClient")
                if PC then state.ClientModule = require(PC) end
            end)
        end
        if type(state.ClientModule) == "table" and not state.ClientHooked then
            state.ClientHooked = true
            pcall(function()
                local origNew = state.ClientModule.new
                if type(origNew) == "function" then
                    state.ClientModule.new = function(...)
                        local c = origNew(...); state.ActiveClient = c; _G.cuqy_ActiveParryClient = c; return c
                    end
                end
            end)
        end
        if typeof(getgc) == "function" and tick() - state.LastGcScan > 3 then
            state.LastGcScan = tick(); local ok, gc = pcall(getgc, true)
            if ok and type(gc) == "table" then
                for _, c in ipairs(gc) do
                    if type(c) == "table" and type(c.Parry) == "function" and c.tool and c.tool.Parent then
                        if getmetatable(c) == state.ClientModule or rawget(c, "parryEvent") or rawget(c, "daggerFolder") or rawget(c, "tool") then
                            state.ActiveClient = c; _G.cuqy_ActiveParryClient = c; return c
                        end
                    end
                end
            end
        end
        return nil
    end

    local function doFallback()
        local fired = false
        pcall(function()
            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui"); local mob = pg and (pg:FindFirstChild("Survivor-mob") or pg:FindFirstChild("Survivor"))
            local ctrl = mob and mob:FindFirstChild("Controls"); local btn = ctrl and (ctrl:FindFirstChild("Gui-mob") or ctrl:FindFirstChild("action"))
            if btn then
                -- Satu metode saja (firesignal ATAU getconnections), Down lalu Up dengan jeda,
                -- dan Up SELALU dikirim supaya tombol aksi tidak nyangkut (bikin gak bisa gerak/vault).
                local conns, connsUp
                if typeof(firesignal) ~= "function" and typeof(getconnections) == "function" then
                    local ok, c = pcall(function() return getconnections(btn.MouseButton1Down) end)
                    if ok and type(c) == "table" then conns = c end
                    local ok1, c1 = pcall(function() return getconnections(btn.MouseButton1Up) end)
                    if ok1 and type(c1) == "table" then connsUp = c1 end
                end
                if typeof(firesignal) == "function" then
                    pcall(function() firesignal(btn.MouseButton1Down) end)
                    fired = true
                elseif conns then
                    for _, c in ipairs(conns) do pcall(function() c:Fire(); fired = true end) end
                end
                if fired then
                    task.delay(0.05, function()
                        if typeof(firesignal) == "function" then
                            pcall(function() firesignal(btn.MouseButton1Up) end)
                        elseif connsUp then
                            for _, c in ipairs(connsUp) do pcall(function() c:Fire() end) end
                        end
                    end)
                end
            end
        end)
        local tool = hasParryTool()
        if typeof(tool) == "Instance" and tool:IsA("Tool") then pcall(function() tool:Activate(); fired = true end) end
        pcall(function()
            local char = LocalPlayer.Character; local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                local animator = hum:FindFirstChildOfClass("Animator") or hum; local t = typeof(tool) == "Instance" and tool or nil
                local id = tostring(t and t:GetAttribute("useanim") or "109133187196613"):match("%d+")
                if id and id ~= "" then
                    local anim = Instance.new("Animation"); anim.AnimationId = "rbxassetid://" .. id
                    local track = animator:LoadAnimation(anim); track.Priority = Enum.AnimationPriority.Action; track.Looped = false; track:Play(); fired = true
                    task.delay(0.8, function() pcall(function() if track.IsPlaying then track:Stop(0.1) end end) end)
                end
            end
        end)
        return fired
    end

    local function autoroateGuard()
        local char = LocalPlayer.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart"); local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return nil end
        local orig = hum.AutoRotate; pcall(function() hum.AutoRotate = false end); local done = false
        return function()
            if done then return end; done = true
            task.delay(0.04, function() if hum and hum.Parent and char == LocalPlayer.Character then pcall(function() hum.AutoRotate = orig end) end end)
        end
    end

    local ACTION_KEYWORDS = {"repair","generator","unhook","hooking","rescu","gate","vault","pallet","dropping","interact","opening"}
    local ANIM_KEYWORDS = {"repair","generator","unhook","rescue","hook","gate","exit","vault","window","pallet","drop"}

    local function hasBlockingAttr(inst)
        local ok, attrs = pcall(function() return inst:GetAttributes() end); if not ok or type(attrs) ~= "table" then return false end
        for k, v in pairs(attrs) do
            if v == true then
                local n = string.lower(tostring(k))
                if not (n:find("^can") or n:find("^has") or n:find("^allow")) then
                    for _, kw in ipairs(ACTION_KEYWORDS) do if n:find(kw, 1, true) then return true end end
                end
            end
        end
        return false
    end

    local function isDoingAction()
        local t = tick(); if t < prompt.UntilTime then return true end
        if prompt.HoldingPrompt and t - prompt.HoldSince < 15 then return true end
        local char = LocalPlayer.Character; if not char then return false end
        if hasBlockingAttr(char) or hasBlockingAttr(LocalPlayer) then return true end
        local hum = char:FindFirstChildOfClass("Humanoid"); local animator = hum and hum:FindFirstChildOfClass("Animator")
        if animator then
            local ok, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
            if ok and tracks then
                for _, track in ipairs(tracks) do
                    local s = ""
                    pcall(function()
                        local p = track.Priority
                        if p == Enum.AnimationPriority.Action or p == Enum.AnimationPriority.Action2 or p == Enum.AnimationPriority.Action3 or p == Enum.AnimationPriority.Action4 then
                            s = string.lower(tostring(track.Name) .. " " .. tostring(track.Animation and track.Animation.Name or ""))
                        end
                    end)
                    if s ~= "" and not s:find("parry", 1, true) and not s:find("dagger", 1, true) then
                        for _, kw in ipairs(ANIM_KEYWORDS) do if s:find(kw, 1, true) then return true end end
                    end
                end
            end
        end
        return false
    end

    local function tryParry(reason)
        if AP.Enabled ~= true then return false end
        if tick() - state.LastAttempt < 0.012 then return false end
        if not hasParryTool() then return false end
        if isDoingAction() then return false end
        local char = LocalPlayer.Character; local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hum or hum.Health <= 0 then return false end
        if char:GetAttribute("Knocked") or LocalPlayer:GetAttribute("Knocked") or char:GetAttribute("IsHooked") or LocalPlayer:GetAttribute("IsHooked") or char:GetAttribute("IsCarried") or LocalPlayer:GetAttribute("IsCarried") or char:GetAttribute("IsDead") or LocalPlayer:GetAttribute("IsDead") then return false end
        local client = getClient(); if client and (client.isParryOnCooldown or client.isParryResolving) then return false end
        if tick() - state.LastSuccess < 0.1 then return false end
        state.LastAttempt = tick(); local restore = autoroateGuard()
        if client then
            local ok, result = pcall(function()
                if client.character ~= char and type(client._bindCharacter) == "function" then pcall(function() client:_bindCharacter(char) end) end
                return client:Parry()
            end)
            if ok and result ~= false then state.LastSuccess = tick(); if restore then restore() end; return true end
            if restore then restore() end; return false
        end
        local ok2, result2 = pcall(doFallback)
        if ok2 and result2 then
            state.LastSuccess = tick(); if restore then restore() end
            if not state.WarnedFallback then state.WarnedFallback = true; warn("[cuqy AP V2] GUI/tool fallback activated") end
            return true
        end
        if restore then restore() end
        if not state.WarnedFallback then state.WarnedFallback = true; warn("[cuqy AP V2] Attack detected, no ParryClient available") end
        return false
    end

    local function handleAnim(track, char)
        if not AP.Enabled or not track or not char or not char.Parent then return end
        local id = ""; pcall(function() id = tostring(track.Animation.AnimationId):match("%d+") or "" end)
        if id == "" then return end
        if SKIP_IDS[id] then return end; if SPECIAL_NAMES[id] then return end
        if string.lower(tostring(char.Name or "")):find("veil", 1, true) then
            local n1, n2 = "", ""
            pcall(function() n1 = string.lower(tostring(track.Name or "")) end)
            pcall(function() n2 = string.lower(tostring(track.Animation and track.Animation.Name or "")) end)
            local s = n1 .. " " .. n2
            if s:find("spear", 1, true) or s:find("throw", 1, true) or s:find("charge", 1, true) then return end
        end
        local def = DEFAULT_ATTACKS[id]
        if def and AttackSkip[id] == true then return end
        if LUNGE_IDS[id] ~= true and (def == nil or def.Default ~= true) then return end
        local ok, timePos = pcall(function() return track.TimePosition or 0 end)
        if ok and timePos > 0.45 then return end
        task.spawn(function()
            local startT = tick(); local lastPos, lastT, velEst
            while AP.Enabled and track.IsPlaying do
                local tp = 0; pcall(function() tp = track.TimePosition or 0 end)
                if tp > 0.45 then break end
                local myChar = LocalPlayer.Character; local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
                local kHRP = char:FindFirstChild("HumanoidRootPart")
                if kHRP then
                    local now = tick(); local pos = kHRP.Position
                    if lastPos and now > lastT then local v = (pos - lastPos) / (now - lastT); velEst = velEst and velEst * 0.5 + v * 0.5 or v end
                    lastPos, lastT = pos, now
                end
                if myHRP and kHRP and checkRange(kHRP, myHRP, nil, velEst) then if tryParry("anim:" .. id) then return end end
                RunService.Heartbeat:Wait()
                if tick() - startT >= 0.45 then break end
            end
        end)
    end

    local function hookAnimator(animator, char)
        if not animator or state.SeenAnimators[animator] then return end
        state.SeenAnimators[animator] = true
        local ok, conn = pcall(function() return animator.AnimationPlayed:Connect(function(track) pcall(handleAnim, track, char) end) end)
        if ok and conn then addConn(conn) end
        pcall(function() for _, t in ipairs(animator:GetPlayingAnimationTracks()) do task.spawn(handleAnim, t, char) end end)
    end

    local function hookCharacter(char)
        if not char or state.SeenModels[char] then return end
        state.SeenModels[char] = true
        local function bind(inst)
            if inst:IsA("Humanoid") then
                local animator = inst:FindFirstChildOfClass("Animator"); if animator then hookAnimator(animator, char) end
                addConn(inst.ChildAdded:Connect(function(c) if c:IsA("Animator") then hookAnimator(c, char) end end))
            end
        end
        for _, c in ipairs(char:GetChildren()) do pcall(bind, c) end
        addConn(char.ChildAdded:Connect(function(c) pcall(bind, c) end))
    end

    local function isKiller(char)
        if not char or not char:IsA("Model") or char == LocalPlayer.Character then return false end
        if not char:FindFirstChildOfClass("Humanoid") or not char:FindFirstChild("HumanoidRootPart") then return false end
        local plr = Players:GetPlayerFromCharacter(char); if plr == LocalPlayer then return false end
        local function chk(inst) return inst and (inst:GetAttribute("Role") == "Killer" or inst:GetAttribute("IsKiller") == true) end
        if chk(char) or chk(plr) then return true end
        if plr and plr.Team then
            local t = plr.Team.Name:lower()
            if t:find("killer") or t:find("slasher") or t:find("hunter") or t:find("monster") then return true end
            if not t:find("survivor") and not t:find("lobby") and not t:find("spectat") then return true end
        end
        local K = workspace:FindFirstChild("Killers"); if K and char:IsDescendantOf(K) then return true end
        local n = char.Name:lower()
        for _, kw in ipairs({"zombie","slasher","monster","killer","veil","stalker","masked","abysswalker","hunter"}) do if n:find(kw, 1, true) then return true end end
        return false
    end

    local function getAllKillers()
        local list, seen = {}, {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local c = p.Character; if c and not seen[c] and isKiller(c) then seen[c] = true; table.insert(list, c) end
            end
        end
        local K = workspace:FindFirstChild("Killers")
        if K then for _, d in ipairs(K:GetDescendants()) do if d:IsA("Model") and not seen[d] and isKiller(d) then seen[d] = true; table.insert(list, d) end end end
        for _, c in ipairs(workspace:GetChildren()) do if c:IsA("Model") and not seen[c] and isKiller(c) then seen[c] = true; table.insert(list, c) end end
        return list
    end

    addConn(task.spawn(function()
        while not flag do
            if AP.Enabled then for _, k in ipairs(getAllKillers()) do pcall(hookCharacter, k) end; task.wait(0.1) else task.wait(0.35) end
        end
    end))

    addConn(Players.PlayerAdded:Connect(function(player)
        if player == LocalPlayer then return end
        addConn(player.CharacterAdded:Connect(function(char) task.defer(function() if char and isKiller(char) then hookCharacter(char) end end) end))
    end))

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            addConn(p.CharacterAdded:Connect(function(char) task.defer(function() if char and isKiller(char) then hookCharacter(char) end end) end))
        end
    end

    local ringPart, ringAdornment
    local ringAnim = {
        phase = "hidden",
        phaseStart = 0,
        displayRadius = 0,
    }
    local APPEAR_DUR = 0.45
    local FADE_DUR = 0.3

    local function cleanupRing()
        if ringAdornment then pcall(function() ringAdornment:Destroy() end); ringAdornment = nil end
        if ringPart then pcall(function() ringPart:Destroy() end); ringPart = nil end
        ringAnim.phase = "hidden"
        ringAnim.phaseStart = 0
        ringAnim.displayRadius = 0
    end

    local function ensureRing()
        if ringPart and ringPart.Parent and ringAdornment then return end
        ringPart = Instance.new("Part")
        ringPart.Name = "cuqy_ParryCircleAnchor"
        ringPart.Anchored = true
        ringPart.CanCollide = false
        ringPart.CanTouch = false
        ringPart.CanQuery = false
        ringPart.Transparency = 1
        ringPart.Size = Vector3.new(0.1, 0.1, 0.1)
        ringPart.Parent = workspace
        ringAdornment = Instance.new("CylinderHandleAdornment")
        ringAdornment.Name = "cuqy_ParryCircle"
        ringAdornment.Adornee = ringPart
        ringAdornment.Height = 0.05
        ringAdornment.AlwaysOnTop = false
        ringAdornment.ZIndex = 0
        ringAdornment.Parent = ringPart
    end

    local function easeOutBack(t)
        local c1 = 1.70158
        local c3 = c1 + 1
        return 1 + c3 * (t - 1)^3 + c1 * (t - 1)^2
    end

    addConn(RunService.Heartbeat:Connect(function(dt)
        local myChar = LocalPlayer.Character
        local hrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local shouldShow = AP.Enabled and AP.CircleVisible and hrp ~= nil
        local now = os.clock()
        local targetRadius = math.clamp(tonumber(AP.Range) or 14, 5, 35)
        local baseTrans = 0.15
        local animMode = AP.CircleAnimation or "Pop"

        if shouldShow then
            if ringAnim.phase == "hidden" then
                ensureRing()
                ringAnim.phase = "appearing"
                ringAnim.phaseStart = now
                ringAnim.displayRadius = 0
            elseif ringAnim.phase == "fading" then
                ringAnim.phase = "appearing"
                ringAnim.phaseStart = now
                ringAnim.displayRadius = 0
            end
        else
            if ringAnim.phase == "appearing" or ringAnim.phase == "active" then
                ringAnim.phase = "fading"
                ringAnim.phaseStart = now
            elseif ringAnim.phase == "hidden" then
                if ringPart then cleanupRing() end
                return
            end
        end

        if not ringPart or not ringPart.Parent or not ringAdornment then
            cleanupRing()
            return
        end

        if hrp then
            ringPart.CFrame = CFrame.new(hrp.Position + Vector3.new(0, -2.8, 0))
            ringAdornment.CFrame = CFrame.Angles(math.rad(90), 0, 0)
        end

        local displayedRadius = ringAnim.displayRadius
        local displayedTrans = baseTrans
        local displayedColor = AP.RangeColor

        if ringAnim.phase == "appearing" then
            local t = math.clamp((now - ringAnim.phaseStart) / APPEAR_DUR, 0, 1)

            local eased
            if animMode == "Grow" then
                eased = t
            elseif animMode == "Fade" then
                eased = 1
            elseif animMode == "None" then
                eased = 1
            else
                eased = easeOutBack(t)
            end

            displayedRadius = targetRadius * eased
            displayedTrans = 1 - (1 - baseTrans) * (t^(animMode == "Pop" and 0.5 or 1))
            displayedColor = Color3.new(1, 1, 1):Lerp(AP.RangeColor, t)

            if t >= 1 then
                ringAnim.phase = "active"
                ringAnim.phaseStart = now
                displayedRadius = targetRadius
                displayedTrans = baseTrans
                displayedColor = AP.RangeColor
            end
        elseif ringAnim.phase == "active" then
            displayedRadius = displayedRadius + (targetRadius - displayedRadius) * math.clamp(dt * 8, 0, 1)
            local pulse = math.sin((now - ringAnim.phaseStart) * 4) * 0.04
            displayedTrans = baseTrans + pulse
            displayedColor = AP.RangeColor
        elseif ringAnim.phase == "fading" then
            local t = math.clamp((now - ringAnim.phaseStart) / FADE_DUR, 0, 1)
            displayedRadius = ringAnim.displayRadius * (1 - t)
            displayedTrans = baseTrans + (1 - baseTrans) * t
            displayedColor = AP.RangeColor
            if t >= 1 then
                cleanupRing()
                return
            end
        end

        ringAnim.displayRadius = displayedRadius
        ringAdornment.Radius = displayedRadius
        ringAdornment.InnerRadius = math.max(0.1, displayedRadius - 0.12)
        ringAdornment.Color3 = displayedColor
        ringAdornment.Transparency = math.clamp(displayedTrans, 0, 1)
    end))

    function AP.SetEnabled(v)
        AP.Enabled = v == true
        if not AP.Enabled then cleanupRing() end
    end
    function AP.SetRangeVisible(v)
        AP.CircleVisible = v == true
        if not AP.CircleVisible then cleanupRing() end
    end
    function AP.Destroy()
        AP.Enabled = false
        AP.CircleVisible = false
        cleanupRing()
        for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
        table.clear(Connections)
    end
    return AP
end)()
end

local function CUQYPUQY_ReAttachAll() end

local FloatingParryButton




-- Flowstate No CD (ported from cuqyrorrrrr3). Grouped under Fake Perks.
do
    local function setFlowstateAnim(v)
        local c = LocalPlayer.Character
        if c then c:SetAttribute("Flowstate", v and true or false) end
        if v then
            setConn("cuqy_FlowstateAnim", RunService.Heartbeat:Connect(function()
                local ch = LocalPlayer.Character
                if ch and not CUQYPUQY_IsKiller(LocalPlayer) and ch:GetAttribute("Flowstate") ~= true then ch:SetAttribute("Flowstate", true) end
            end))
        else
            disconnect("cuqy_FlowstateAnim")
        end
    end
    Callbacks["Survivor / Flowstate No CD"] = function(v) setFlowstateAnim(v == true) end
end

-- Killer CD HUD (ported from cuqyrorrrrr3), toggled from ESP > Information.
do
-- language: Luau, file: esp_cd_killer_merged.lua
-- Unified Killer CD HUD + control panel.
-- Original cooldown detection logic retained; both panels now share one ScreenGui/Frame.

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local CollectionService  = game:GetService("CollectionService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local LP                 = Players.LocalPlayer

local State = _G.CUQYPUQY_KillerCDState or {}
_G.CUQYPUQY_KillerCDState = State

State.KillerCD = (function()
	local K = { Enabled = false }

	local MOVES = {
		Slasher = { name = "Slasher", move1 = "rbxassetid://134862031194933", move2 = "rbxassetid://136973921948245", move1Name = "Lake of Mist", move2Name = "Pursuit", move1CD = 30, move2CD = 60, missCD = 1.4 },
		Stalker = { name = "Stalker", move1 = "rbxassetid://85894094209457", move2 = "rbxassetid://110045688062234", move1Name = "Hunt Mode", move2Name = "Evil Surge", move1CD = 30, move2CD = 40, missCD = 1.5 },
		Masked = { name = "Masked", move1 = "rbxassetid://110441838520158", move2 = "rbxassetid://95375588266919", move1Name = "Frenzy Sprint", move2Name = "Mask Swap", move1CD = 30, move2CD = 30, missCD = 1.5 },
		Killer = { name = "Nina", move1 = "rbxassetid://108114231850675", move2 = "rbxassetid://95375588266919", move1Name = "Shadow Step", move2Name = "Agony Lunge", move1CD = 30, move2CD = 30, missCD = 1.5 },
		Hidden = { name = "Hidden", move1 = "rbxassetid://129570234771869", move2 = "rbxassetid://130915693370693", move1Name = "Phantom Dash", move2Name = "Leap Vault", move1CD = 20, move2CD = 20, missCD = 1.5 },
		Abysswalker = { name = "Abysswalker", move1 = "rbxassetid://86213737463907", move2 = "rbxassetid://100395868673407", move1Name = "Abyssal Wave", move2Name = "Shadow Leap", move1CD = 30, move2CD = 6, missCD = 1.5 },
		Veil = { name = "Veil", move1 = "rbxassetid://110881025348309", move2 = "rbxassetid://95375588266919", move1Name = "Spear Throw", move2Name = "Spear Reload", move1CD = 30, move2CD = 3.5, missCD = 1.5 },
		Cure = { name = "The Cure", move1 = "rbxassetid://119792658841268", move2 = "rbxassetid://81019828986691", move1Name = "Elucidation", move2Name = "Gas Cloud", move1CD = 15, move2CD = 15, missCD = 1.5 },
		Butcher = { name = "Butcher", move1 = "rbxassetid://121475438777829", move2 = "rbxassetid://95375588266919", move1Name = "Chain Throw", move2Name = "Bear Trap", move1CD = 15, move2CD = 45, missCD = 1.5 },
	}
	local THEME = {
		Veil = Color3.fromRGB(0,150,255), Abysswalker = Color3.fromRGB(168,85,247), Butcher = Color3.fromRGB(239,68,68),
		Cure = Color3.fromRGB(34,197,94), Masked = Color3.fromRGB(244,63,94), Slasher = Color3.fromRGB(249,115,22),
		Stalker = Color3.fromRGB(148,163,184), Hidden = Color3.fromRGB(99,102,241), Killer = Color3.fromRGB(217,119,6),
	}
	local M1_ICON = "rbxassetid://123571635310131"
	local RED, GREEN, AMBER = Color3.fromRGB(244,63,94), Color3.fromRGB(52,230,150), Color3.fromRGB(251,191,36)

	local H = {
		Gui = nil, Frame = nil, Rows = {}, Conns = {}, UIConns = {}, RemoteConns = {},
		Active = nil, Type = "Unknown", Moves = MOVES.Veil,
		Att = {Until=0,Total=1.5}, S1 = {Until=0,Total=30}, S2 = {Until=0,Total=12},
		Action = {Text="",Until=0,Total=0}, ToastUntil=0, Min=false,
	}

	local function new(cls, props, parent)
		local obj = Instance.new(cls)
		for k,v in pairs(props) do obj[k] = v end
		if parent then obj.Parent = parent end
		return obj
	end
	local function corner(obj, radius)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0,radius)
		c.Parent = obj
	end
	local function track(conn) table.insert(H.Conns,conn); return conn end
	local function clear(list)
		for _,conn in ipairs(list) do pcall(function() conn:Disconnect() end) end
		table.clear(list)
	end
	local function trig(slot,duration)
		slot.Until = os.clock() + duration
		slot.Total = duration
	end
	local function triggerAttack(d) trig(H.Att,d or 1.5) end
	local function toast(skill,duration)
		if not H.Toast then return end
		local theme = THEME[H.Type] or Color3.fromRGB(168,85,247)
		H.ToastText.Text = ("%s  •  %s  •  CD %.1fs"):format(string.upper(H.Moves.name or H.Type),skill,duration)
		H.ToastStroke.Color = theme
		H.ToastIcon.ImageColor3 = theme
		H.Toast.Visible = true
		H.ToastUntil = os.clock()+2.5
	end
	local function triggerSkill1(d)
		local fresh = H.S1.Until < os.clock()
		trig(H.S1,d or H.Moves.move1CD)
		if fresh then toast(H.Moves.move1Name,H.S1.Total) end
	end
	local function triggerSkill2(d)
		local fresh = H.S2.Until < os.clock()
		trig(H.S2,d or H.Moves.move2CD)
		if fresh then toast(H.Moves.move2Name,H.S2.Total) end
	end
	local function triggerSafe(txt,d,col)
		H.Action.Text, H.Action.Until, H.Action.Total, H.Action.Color = txt,os.clock()+d,d,col or GREEN
	end
	local function guiParent()
		local ok,hui = pcall(function() return gethui and gethui() end)
		if ok and typeof(hui)=="Instance" then return hui end
		local core = game:GetService("CoreGui")
		local okCore = pcall(function() local f=Instance.new("Folder"); f.Parent=core; f:Destroy() end)
		if okCore then return core end
		return LP:WaitForChild("PlayerGui")
	end
	local function makeRow(parent,order,iconImage)
		local row = new("Frame",{Size=UDim2.new(1,0,0,27),BackgroundTransparency=1,LayoutOrder=order},parent)
		local icon = new("ImageLabel",{Position=UDim2.new(0,9,0.5,-9),Size=UDim2.fromOffset(18,18),BackgroundTransparency=1,Image=iconImage or "",ScaleType=Enum.ScaleType.Fit},row)
		corner(icon,4)
		local name = new("TextLabel",{Position=UDim2.new(0,34,0,0),Size=UDim2.new(1,-92,1,0),BackgroundTransparency=1,Text="-",TextColor3=Color3.fromRGB(235,235,245),Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},row)
		local tm = new("TextLabel",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,0),Size=UDim2.fromOffset(55,26),BackgroundTransparency=1,Text="READY",TextColor3=GREEN,Font=Enum.Font.GothamBold,TextSize=10,TextXAlignment=Enum.TextXAlignment.Right},row)
		local bg = new("Frame",{Position=UDim2.new(0,34,1,-2),Size=UDim2.new(1,-46,0,2),BackgroundColor3=Color3.fromRGB(40,40,52),BorderSizePixel=0,Visible=false},row)
		local bar = new("Frame",{Size=UDim2.fromScale(0,1),BackgroundColor3=RED,BorderSizePixel=0},bg)
		return {Row=row,Icon=icon,Name=name,Time=tm,BarBg=bg,Bar=bar}
	end
	local function separator(parent,order)
		new("Frame",{Size=UDim2.new(1,-18,0,1),Position=UDim2.new(0,9,0,0),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=0.88,BorderSizePixel=0,LayoutOrder=order or 1},parent)
	end
	local function paintRow(r,remaining,total)
		if remaining>0 then
			r.Time.Text=("%.1fs"):format(remaining); r.Time.TextColor3=RED; r.BarBg.Visible=true
			r.Bar.Size=UDim2.fromScale(math.clamp(remaining/math.max(.01,total),0,1),1); r.Icon.ImageTransparency=.5
		else
			r.Time.Text="READY"; r.Time.TextColor3=GREEN; r.BarBg.Visible=false; r.Icon.ImageTransparency=0
		end
	end

	local function buildUI()
		if H.Gui then return end
		local gui = new("ScreenGui",{Name="CUQYPUQYKillerCD",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=997,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},guiParent())
		H.Gui=gui
		local frame = new("Frame",{Name="UnifiedPanel",Size=UDim2.fromOffset(155,0),AutomaticSize=Enum.AutomaticSize.Y,Position=UDim2.new(.015,0,.12,0),BackgroundColor3=Color3.fromRGB(22,23,31),BackgroundTransparency=.24,BorderSizePixel=0,Active=true},gui)
		corner(frame,11)
		new("UIStroke",{Color=Color3.fromRGB(120,135,165),Transparency=.55,Thickness=1},frame)
		new("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,2)},frame)
		new("UIPadding",{PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,7)},frame)
		H.Frame=frame

		local head=new("Frame",{Size=UDim2.new(1,0,0,28),BackgroundTransparency=1,LayoutOrder=1},frame)
		new("TextLabel",{Position=UDim2.new(0,11,0,0),Size=UDim2.new(1,-80,1,0),BackgroundTransparency=1,Text="Killer CD",TextColor3=Color3.fromRGB(240,242,250),Font=Enum.Font.GothamBold,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left},head)
		H.Portrait=new("ImageLabel",{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-9,.5,0),Size=UDim2.fromOffset(21,21),BackgroundColor3=Color3.fromRGB(40,40,52),BorderSizePixel=0,Image="rbxassetid://10709798433",ScaleType=Enum.ScaleType.Crop},head)
		corner(H.Portrait,6)
		H.PortraitStroke=new("UIStroke",{Color=Color3.fromRGB(0,170,255),Transparency=.35,Thickness=1.3},H.Portrait)
		H.MinBtn=new("TextButton",{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-39,.5,0),Size=UDim2.fromOffset(20,20),BackgroundColor3=Color3.fromRGB(43,46,59),BorderSizePixel=0,Text="−",TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=14,AutoButtonColor=false},head)
		corner(H.MinBtn,6)

		local info=new("Frame",{Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,LayoutOrder=2},frame)
		H.KillerLbl=new("TextLabel",{Position=UDim2.new(0,11,0,0),Size=UDim2.new(1,-75,1,0),BackgroundTransparency=1,Text="Killer: -",TextColor3=Color3.fromRGB(170,174,190),Font=Enum.Font.GothamMedium,TextSize=10,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},info)
		H.DistLbl=new("TextLabel",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,0),Size=UDim2.fromOffset(62,25),BackgroundTransparency=1,Text="--m",TextColor3=GREEN,Font=Enum.Font.GothamBold,TextSize=10,TextXAlignment=Enum.TextXAlignment.Right},info)
		separator(frame,3)
		H.Rows.Attack=makeRow(frame,4,M1_ICON); H.Rows.Attack.Name.Text="Attack"
		H.Rows.S1=makeRow(frame,5); H.Rows.S2=makeRow(frame,6)
		separator(frame,7)
		-- Compact Auto ON switch sits directly below the two skill cooldown rows.
		local autoRow=new("Frame",{Size=UDim2.new(1,0,0,27),BackgroundTransparency=1,LayoutOrder=8},frame)
		H.Rows.Safe=makeRow(frame,9,"rbxassetid://10709798433"); H.Rows.Safe.Row.Visible=false
		new("TextLabel",{Position=UDim2.new(0,10,0,0),Size=UDim2.new(1,-62,1,0),BackgroundTransparency=1,Text="Auto ON",TextColor3=Color3.fromRGB(235,235,245),Font=Enum.Font.GothamBold,TextSize=10,TextXAlignment=Enum.TextXAlignment.Left},autoRow)
		H.AutoBtn=new("TextButton",{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-10,.5,0),Size=UDim2.fromOffset(35,18),BackgroundColor3=GREEN,BorderSizePixel=0,Text="",AutoButtonColor=false},autoRow)
		corner(H.AutoBtn,9)
		H.AutoKnob=new("Frame",{Position=UDim2.fromOffset(19,2),Size=UDim2.fromOffset(14,14),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0},H.AutoBtn)
		corner(H.AutoKnob,7)

		local function paintControls()
			local on=K.Enabled==true
			H.AutoBtn.BackgroundColor3=on and GREEN or Color3.fromRGB(75,78,91)
			H.AutoKnob.Position=on and UDim2.fromOffset(19,2) or UDim2.fromOffset(2,2)
		end
		H.PaintControls=paintControls
		H.AutoBtn.MouseButton1Click:Connect(function() K.SetEnabled(not K.Enabled); paintControls() end)
		H.Min=false
		H.MinBtn.MouseButton1Click:Connect(function()
			H.Min=not H.Min
			H.MinBtn.Text=H.Min and "+" or "−"
			for _,child in ipairs(frame:GetChildren()) do
				if child:IsA("GuiObject") then
					local order=child.LayoutOrder
					if order>=2 and order<=9 then child.Visible=not H.Min end
				end
			end
		end)

		local dragging,dragStart,startPos
		table.insert(H.UIConns,frame.InputBegan:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
				dragging,dragStart,startPos=true,input.Position,frame.Position
				input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging=false end end)
			end
		end))
		table.insert(H.UIConns,UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
				local delta=input.Position-dragStart
				frame.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
			end
		end))
		table.insert(H.UIConns,UserInputService.InputBegan:Connect(function(input,gp)
			if not gp and input.KeyCode==Enum.KeyCode.RightControl then
				K.SetEnabled(not K.Enabled)
				if H.PaintControls then H.PaintControls() end
			end
		end))

		H.Toast=new("Frame",{Name="SkillToast",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,.09,0),Size=UDim2.fromOffset(0,26),AutomaticSize=Enum.AutomaticSize.X,BackgroundColor3=Color3.fromRGB(22,23,31),BackgroundTransparency=.04,BorderSizePixel=0,Visible=false},gui)
		corner(H.Toast,8)
		H.ToastStroke=new("UIStroke",{Color=Color3.fromRGB(0,170,255),Transparency=.2,Thickness=1.2},H.Toast)
		new("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,6)},H.Toast)
		new("UIPadding",{PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,10)},H.Toast)
		H.ToastIcon=new("ImageLabel",{Size=UDim2.fromOffset(14,14),BackgroundTransparency=1,Image="rbxassetid://10709798433",LayoutOrder=1},H.Toast)
		H.ToastText=new("TextLabel",{Size=UDim2.fromOffset(0,26),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,Text="",TextColor3=Color3.fromRGB(235,235,245),Font=Enum.Font.GothamBold,TextSize=10,LayoutOrder=2},H.Toast)
		paintControls()
	end

	local function isKillerChar(char)
		if not char or not char:IsA("Model") or char==LP.Character or not char:FindFirstChildOfClass("Humanoid") then return false end
		local plr=Players:GetPlayerFromCharacter(char)
		if plr==LP then return false end
		if char:GetAttribute("Role")=="Killer" or char:GetAttribute("IsKiller")==true then return true end
		if plr and plr.Team then
			local team=string.lower(plr.Team.Name)
			if team:find("killer") or team:find("slasher") then return true end
		end
		return false
	end
	local function findKiller()
		for _,tag in ipairs(CollectionService:GetTagged("Killer")) do
			local model=tag:IsA("Model") and tag or tag:FindFirstAncestorOfClass("Model")
			if model and model~=LP.Character and model:FindFirstChild("HumanoidRootPart") then return model end
		end
		for _,plr in ipairs(Players:GetPlayers()) do if plr~=LP and plr.Character and isKillerChar(plr.Character) then return plr.Character end end
		return nil
	end
	local function resolveType(char)
		local name=char:GetAttribute("MorphedKiller") or char:GetAttribute("SelectedKiller")
		local plr=Players:GetPlayerFromCharacter(char)
		if not name and plr then name=plr:GetAttribute("SelectedKiller") or plr:GetAttribute("Killer") end
		if not name and MOVES[char.Name] then name=char.Name end
		if not name then for key in pairs(MOVES) do if string.find(string.lower(char.Name),string.lower(key),1,true) then name=key; break end end end
		if name and not MOVES[name] then name=nil end
		return name or "Veil"
	end
	local function bind(char)
		if not char or char==H.Active then return end
		clear(H.Conns)
		H.Active=char
		local kType=resolveType(char); H.Type=kType; H.Moves=MOVES[kType] or MOVES.Veil
		local moves=H.Moves; local theme=THEME[kType] or Color3.fromRGB(168,85,247)
		local plr=Players:GetPlayerFromCharacter(char)
		H.S1.Total,H.S2.Total,H.Att.Total=moves.move1CD,moves.move2CD,moves.missCD
		H.S1.Until,H.S2.Until,H.Att.Until=0,0,0
		if H.Gui then
			H.KillerLbl.Text="Killer: "..(plr and (plr.DisplayName~="" and plr.DisplayName or plr.Name) or moves.name)
			H.PortraitStroke.Color=theme; H.PortraitStroke.Transparency=0
			if plr and plr.UserId>0 then H.Portrait.Image=("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(plr.UserId) end
			H.Rows.S1.Icon.Image=moves.move1; H.Rows.S2.Icon.Image=moves.move2
			H.Rows.S1.Name.Text=moves.move1Name; H.Rows.S2.Name.Text=moves.move2Name
		end
		local hum=char:FindFirstChildOfClass("Humanoid")
		local animator=hum and hum:FindFirstChildOfClass("Animator")
		local function hookAnim(anim)
			track(anim.AnimationPlayed:Connect(function(trk)
				local id=(trk.Animation and trk.Animation.AnimationId) or ""
				local name=string.lower(trk.Name or "")
				local m1=moves.move1:match("%d+"); local m2=moves.move2:match("%d+")
				if (m1 and id:find(m1,1,true)) or name:find("flask") or name:find("spear") or name:find("chain") or name:find("wave") or name:find("mist") then
					triggerSkill1(moves.move1CD)
				elseif (m2 and id:find(m2,1,true)) or name:find("gas") or name:find("inject") or name:find("trap") or name:find("leap") or name:find("frenzy") or name:find("stalk") or name:find("reload") or name:find("pursuit") or name:find("mask") then
					triggerSkill2(moves.move2CD)
				elseif name:find("attack") or name:find("swing") or name:find("lunge") or name:find("slash") or id:find("113691709436161",1,true) then
					triggerAttack(moves.missCD)
				elseif trk.Priority==Enum.AnimationPriority.Action or trk.Priority==Enum.AnimationPriority.Action2 or trk.Priority==Enum.AnimationPriority.Action3 or trk.Priority==Enum.AnimationPriority.Action4 then
					triggerAttack(moves.missCD)
				end
			end))
		end
		if animator then hookAnim(animator) else track(char.DescendantAdded:Connect(function(d) if d:IsA("Animator") then hookAnim(d) end end)) end
		track(char.AttributeChanged:Connect(function(attr)
			local value=char:GetAttribute(attr)
			if (attr=="isBreakingPallet" or attr=="isBreaking") and value==true then triggerSafe("Breaking Pallet",2.16,GREEN)
			elseif attr=="isBreakingGen" and value==true then triggerSafe("Kicking Generator",1.90,AMBER)
			elseif attr=="isVaulting" and value==true then triggerSafe("Vaulting Window",1.525,Color3.fromRGB(6,182,212))
			elseif (attr=="IsStunned" or attr=="isTrueStunned") and value==true then triggerSafe("Pallet Stunned",3,RED)
			elseif attr=="isAttacking" or attr=="isLunging" then if value==true then triggerAttack(moves.missCD) end
			elseif attr=="ChainMove1CD" then if type(value)=="number" and value>0 then triggerSkill1(math.max(value,15)) end
			elseif attr=="PlacingTrap" and value==true then triggerSkill2(45) end
		end))
		local function hookWeapon(weapon)
			if not weapon then return end
			for _,desc in ipairs(weapon:GetDescendants()) do
				if desc:IsA("Trail") and desc:GetAttribute("SwingTrail") then
					track(desc:GetPropertyChangedSignal("Enabled"):Connect(function() if desc.Enabled then triggerAttack(moves.missCD) end end))
				end
			end
		end
		hookWeapon(char:FindFirstChild("Weapon"))
		track(char.ChildAdded:Connect(function(child) if child.Name=="Weapon" then hookWeapon(child) end end))
		track(workspace.ChildAdded:Connect(function(child)
			local name=string.lower(child.Name)
			if name:find("flask") then triggerSkill1(15) elseif name:find("spear") then triggerSkill1(30) elseif name:find("wave") then triggerSkill1(30) end
		end))
	end
	local function hookRemotes()
		clear(H.RemoteConns)
		local remotes=ReplicatedStorage:FindFirstChild("Remotes"); if not remotes then return end
		local function attach(remote,handler)
			if remote and remote:IsA("RemoteEvent") then table.insert(H.RemoteConns,remote.OnClientEvent:Connect(handler)) end
		end
		local killers=remotes:FindFirstChild("Killers")
		if killers then
			local cure=killers:FindFirstChild("Cure"); attach(cure and cure:FindFirstChild("VisualizeFlask"),function() triggerSkill1(15) end)
			local veil=killers:FindFirstChild("Veil"); attach(veil and veil:FindFirstChild("SpearState"),function(state) if state=="launch" or not state then triggerSkill1(30) end end)
			local butcher=killers:FindFirstChild("Butcher"); attach(butcher and butcher:FindFirstChild("ChainThrow"),function() triggerSkill1(15) end)
			local abyss=killers:FindFirstChild("Abysswalker"); attach(abyss and abyss:FindFirstChild("visualize"),function() triggerSkill1(30) end)
		end
		local attacks=remotes:FindFirstChild("Attacks")
		if attacks then for _,name in ipairs({"BasicAttack","Lunge","LungeDetect","AfterAttack","AttackLock"}) do attach(attacks:FindFirstChild(name),function() triggerAttack(1.5) end) end end
	end
	local accumulator=0
	local function render(dt)
		if not K.Enabled or not H.Gui then return end
		accumulator=accumulator+dt; if accumulator<.05 then return end; accumulator=0
		if not H.Active or not H.Active.Parent then
			H.Active=nil
			local killer=findKiller()
			if killer then bind(killer) else H.KillerLbl.Text="Killer: -"; H.DistLbl.Text="--m" end
		end
		local now=os.clock()
		if H.Toast and H.Toast.Visible and now>H.ToastUntil then H.Toast.Visible=false end
		local root=H.Active and H.Active:FindFirstChild("HumanoidRootPart")
		local mine=LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if root and mine then
			local distance=(root.Position-mine.Position).Magnitude
			H.DistLbl.Text=("%dm"):format(math.floor(distance))
			H.DistLbl.TextColor3=distance<25 and RED or (distance<50 and AMBER or GREEN)
		end
		paintRow(H.Rows.Attack,H.Att.Until-now,H.Att.Total)
		paintRow(H.Rows.S1,H.S1.Until-now,H.S1.Total)
		paintRow(H.Rows.S2,H.S2.Until-now,H.S2.Total)
		local remaining=H.Action.Until-now; local safe=H.Rows.Safe
		if H.Min then safe.Row.Visible=false
		elseif remaining>0 then
			safe.Row.Visible=true; safe.Name.Text=H.Action.Text; safe.Time.Text=("%.1fs"):format(remaining)
			safe.Time.TextColor3=H.Action.Color or GREEN; safe.BarBg.Visible=true
			safe.Bar.BackgroundColor3=H.Action.Color or GREEN
			safe.Bar.Size=UDim2.fromScale(math.clamp(remaining/math.max(.01,H.Action.Total),0,1),1)
		else safe.Row.Visible=false; safe.BarBg.Visible=false end
	end

	local stepConn
	function K.SetEnabled(value,legacyValue)
		local on=(type(value)=="table" and value==K) and legacyValue or value
		K.Enabled=(on==true)
		if K.Enabled then
			buildUI()
			hookRemotes()
			local killer=findKiller(); if killer then bind(killer) end
			if stepConn then stepConn:Disconnect() end
			stepConn=RunService.RenderStepped:Connect(render)
		else
			K.Destroy()
		end
		if H.PaintControls then H.PaintControls() end
	end
	function K.StopMonitoring()
		K.Enabled=false
		if stepConn then stepConn:Disconnect(); stepConn=nil end
		clear(H.Conns)
		clear(H.RemoteConns)
		H.Active=nil
		if H.PaintControls then H.PaintControls() end
		-- Keep the compact HUD alive so the Auto ON switch can turn monitoring back on.
	end
	function K.Destroy()
		K.StopMonitoring()
		clear(H.UIConns)
		if H.Gui then pcall(function() H.Gui:Destroy() end) end
		H.Gui,H.Frame=nil,nil
		table.clear(H.Rows)
	end
	return K
end)()

local K=State.KillerCD
-- HUD is controlled by the CUQYPUQY Survivor toggle.
K.SetEnabled(false)



    Callbacks["Information / Show CD Killer [Beta]"] = function(enabled)
        local stateStore = _G.CUQYPUQY_KillerCDState
        local api = stateStore and stateStore.KillerCD
        if api and api.SetEnabled then api.SetEnabled(enabled == true) end
    end
end

-- Killer Tracking / Threat Detection / Tracking Distance (ported from cuqyrorrrrr3).
xpcall(function()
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
        return plr ~= nil and plr ~= LocalPlayer and CUQYPUQY_IsKiller(plr)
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
        if LocalPlayer.Character and LocalPlayer.Character ~= char then
            table.insert(ignore, LocalPlayer.Character)
        end
        rayParams.FilterDescendantsInstances = ignore

        local data = {
            Beam = beam,
            Endpoint = endpoint,
            StartAttachment = startAttachment,
            EndpointAttachment = endpointAttachment,
            RayParams = rayParams,
            LocalCharacter = LocalPlayer.Character,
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

        local localCharacter = LocalPlayer.Character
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
            if plr ~= LocalPlayer and plr.Character then
                local char = plr.Character
                if CUQYPUQY_IsKiller(plr) then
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
        KillerFOV.Connection = RunService.RenderStepped:Connect(function(dt)
            if not KillerFOV.LineEnabled and not KillerFOV.SensorEnabled then
                return
            end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character then
                    local char = plr.Character
                    if CUQYPUQY_IsKiller(plr) then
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
        if plr ~= LocalPlayer then
            setConn("cuqy_KillerFOV_Char_" .. tostring(plr.UserId), plr.CharacterRemoving:Connect(function(char)
                cleanupCharacter(char)
            end))
        end
    end))
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            setConn("cuqy_KillerFOV_Char_" .. tostring(plr.UserId), plr.CharacterRemoving:Connect(function(char)
                cleanupCharacter(char)
            end))
        end
    end

    -- Kontrol Killer FOV mengisi section yang sudah dibuat tepat di bawah Auto Parry.
    Callbacks["Killer Tracking / Killer Tracking"] = function(v) setLineAlways(v == true) end
    Callbacks["Killer Tracking / Threat Detection"] = function(v) setSensorRange(v == true) end
    Callbacks["Killer Tracking / Tracking Distance"] = function(v) setAlwaysLength(v) end
end, function(e) logQuiet("[CUQYPUQY] Killer FOV error: " .. tostring(e)) end)

-- Next Map Prediction / Spectator Counter / Next Killer / Killer Perks (ported from cuqyrorrrrr3).
xpcall(function()
    local function guiParent()
        local parent = CoreGui
        if gethui then
            local ok, hui = pcall(gethui)
            if ok and hui then parent = hui end
        end
        return parent
    end

    for _, name in ipairs({ "cuqyMapPredict", "cuqyNextKiller", "cuqyKillerPerks", "MapPredictUI", "NextKillerIndicator" }) do
        local old = guiParent():FindFirstChild(name)
        if old then pcall(function() old:Destroy() end) end
    end

    local function makePlainText(guiName, posY, initial)
        local gui = Instance.new("ScreenGui")
        gui.Name = guiName
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 50
        gui.Parent = guiParent()

        -- One independent compact card per prediction; existing toggles remain separate.
        local card = Instance.new("Frame")
        card.Name = "PredictionCard"
        card.AnchorPoint = Vector2.new(0.5, 0)
        card.Position = UDim2.new(0.5, 0, 0, posY)
        card.Size = UDim2.new(0, 170, 0, 30)
        card.BackgroundColor3 = Color3.fromRGB(12, 9, 18)
        card.BackgroundTransparency = 0.18
        card.BorderSizePixel = 0
        card.Active = false
        card.Parent = gui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 7)
        corner.Parent = card

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(151, 75, 220)
        stroke.Thickness = 1
        stroke.Transparency = 0.18
        stroke.Parent = card

        local label = Instance.new("TextLabel")
        label.Name = "PredictionText"
        label.BackgroundTransparency = 1
        label.Position = UDim2.new(0, 6, 0, 0)
        label.Size = UDim2.new(1, -12, 1, 0)
        label.Active = false
        label.Text = initial
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextStrokeTransparency = 1
        label.Font = Enum.Font.GothamBold
        label.TextSize = 12
        label.TextScaled = false
        label.TextWrapped = false
        label.TextTruncate = Enum.TextTruncate.AtEnd
        label.TextXAlignment = Enum.TextXAlignment.Center
        label.Parent = card
        return gui, label
    end

    -- cuqy Next Map Prediction: detect map from Workspace.Map and show draggable status GUI.
    local Workspace = game:GetService("Workspace")
    local MapState = {
        Gui = nil,
        Thread = nil,
        Enabled = false,
        InputConnections = {},
    }

    local function detectcuqyMapName(map)
        if not map then return nil end
        if map:FindFirstChild("random shakes") or map:FindFirstChild("SCP-173 Room") or map:FindFirstChild("SCP-205 Room") then
            return "Site 68"
        elseif map:FindFirstChild("HooksMeat") then
            return "BLOODBATH! Club"
        elseif map:FindFirstChild("Gate") and map.Gate:FindFirstChild("vfx") then
            return "Firelink Shrine"
        elseif map:FindFirstChild("Bldg_Addon_RooftopUnit_A") or map:FindFirstChild("Rooftop") then
            return "Mercy Hospital Rooftop"
        elseif map:FindFirstChild("White Armored Car") then
            return "Mount Massive Asylum"
        elseif map:FindFirstChild("Dumbster") then
            return "The Bay Harbor"
        elseif map:FindFirstChild("water pump") then
            return "Valdelobos Village"
        elseif map:FindFirstChild("LargeBoulder01") then
            return "Woodview Cabin"
        end
        return nil
    end

    local function clearMapPredict()
        if MapState.Thread then
            pcall(function() task.cancel(MapState.Thread) end)
            MapState.Thread = nil
        end
        for _, connection in ipairs(MapState.InputConnections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(MapState.InputConnections)
        if MapState.Gui then
            pcall(function() MapState.Gui:Destroy() end)
            MapState.Gui = nil
        end
    end

    local function stopMapPredict()
        MapState.Enabled = false
        clearMapPredict()
    end

    local function buildcuqyMapGui()
        if MapState.Gui then pcall(function() MapState.Gui:Destroy() end) end

        local parent = guiParent()
        if not parent then return nil end

        local gui = Instance.new("ScreenGui")
        gui.Name = "cuqyMapPredict"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 50
        gui.Parent = parent

        local frame = Instance.new("Frame")
        frame.Name = "MainFrame"
        frame.AnchorPoint = Vector2.new(0.5, 0)
        frame.Size = UDim2.new(0, 170, 0, 42)
        frame.Position = UDim2.new(0.5, -89, 0, 110)
        frame.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
        frame.BackgroundTransparency = 0.2
        frame.BorderSizePixel = 0
        frame.Active = true
        frame.Parent = gui
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

        local stroke = Instance.new("UIStroke", frame)
        stroke.Color = Color3.fromRGB(115, 155, 220)
        stroke.Thickness = 1
        stroke.Transparency = 0.35

        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, -10, 0, 11)
        title.Position = UDim2.new(0, 5, 0, 3)
        title.BackgroundTransparency = 1
        title.Text = "NEXT MAP"
        title.TextColor3 = Color3.fromRGB(175, 195, 225)
        title.Font = Enum.Font.GothamMedium
        title.TextSize = 9
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Parent = frame

        local mapName = Instance.new("TextLabel")
        mapName.Name = "MapName"
        mapName.Size = UDim2.new(1, -10, 0, 14)
        mapName.Position = UDim2.new(0, 5, 0, 14)
        mapName.BackgroundTransparency = 1
        mapName.Text = "Scanning..."
        mapName.TextColor3 = Color3.fromRGB(255, 255, 255)
        mapName.Font = Enum.Font.GothamBold
        mapName.TextSize = 11
        mapName.TextXAlignment = Enum.TextXAlignment.Left
        mapName.TextTruncate = Enum.TextTruncate.AtEnd
        mapName.Parent = frame

        local status = Instance.new("TextLabel")
        status.Name = "StatusLabel"
        status.Size = UDim2.new(1, -10, 0, 10)
        status.Position = UDim2.new(0, 5, 0, 29)
        status.BackgroundTransparency = 1
        status.Text = "Waiting"
        status.TextColor3 = Color3.fromRGB(155, 155, 165)
        status.Font = Enum.Font.Gotham
        status.TextSize = 8
        status.TextXAlignment = Enum.TextXAlignment.Left
        status.Parent = frame

        local dragging, dragStart, startPos = false, nil, nil
        table.insert(MapState.InputConnections, frame.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = frame.Position
            end
        end))
        table.insert(MapState.InputConnections, UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                local delta = input.Position - dragStart
                frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end))
        table.insert(MapState.InputConnections, UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))

        MapState.Gui = gui
        return gui
    end

    local function startMapPredict()
        if MapState.Enabled then return end
        MapState.Enabled = true
        local gui = buildcuqyMapGui()
        if not gui then
            MapState.Enabled = false
            logQuiet("[CUQYPUQY] Gagal membuat GUI Next Map Prediction")
            return
        end

        MapState.Thread = task.spawn(function()
            local lastDetected, lastExisted = nil, false
            while MapState.Enabled and MapState.Gui == gui do
                local map = Workspace:FindFirstChild("Map")
                local mapExists = map ~= nil
                local detected = mapExists and detectcuqyMapName(map) or nil
                local frame = gui:FindFirstChild("MainFrame")
                local nameLabel = frame and frame:FindFirstChild("MapName")
                local statusLabel = frame and frame:FindFirstChild("StatusLabel")

                if nameLabel and statusLabel then
                    if lastExisted and not mapExists then
                        nameLabel.Text = lastDetected or "Unknown"
                        statusLabel.Text = "Status: Loading next map..."
                        statusLabel.TextColor3 = Color3.fromRGB(255, 200, 50)
                    elseif mapExists then
                        lastDetected = detected or "Unknown"
                        nameLabel.Text = detected or "Unknown"
                        statusLabel.Text = "Status: In-Game"
                        statusLabel.TextColor3 = Color3.fromRGB(120, 255, 120)
                    else
                        nameLabel.Text = "Waiting..."
                        statusLabel.Text = "Status: Lobby"
                        statusLabel.TextColor3 = Color3.fromRGB(150, 150, 160)
                    end
                end

                lastExisted = mapExists
                task.wait(0.5)
            end
        end)
    end

    local function setMapPredictEnabled(value)
        if value then
            startMapPredict()
        else
            stopMapPredict()
        end
    end

    -- VDT Next Killer Display: prefer eligible players, then highest KillerChance.
    local KillerNextState = { Gui = nil, Thread = nil, Enabled = false, InputConnections = {} }

    local function stopNextKiller()
        KillerNextState.Enabled = false
        if KillerNextState.Thread then
            pcall(function() task.cancel(KillerNextState.Thread) end)
            KillerNextState.Thread = nil
        end
        for _, connection in ipairs(KillerNextState.InputConnections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(KillerNextState.InputConnections)
        if KillerNextState.Gui then
            pcall(function() KillerNextState.Gui:Destroy() end)
            KillerNextState.Gui = nil
        end
    end

    local function startNextKiller()
        if KillerNextState.Enabled then return end
        KillerNextState.Enabled = true

        local screen = Instance.new("ScreenGui")
        screen.Name = "cuqyNextKiller"
        screen.ResetOnSpawn = false
        screen.IgnoreGuiInset = true
        screen.DisplayOrder = 50
        screen.Enabled = false
        screen.Parent = guiParent()
        KillerNextState.Gui = screen

        local card = Instance.new("Frame")
        card.Name = "NextKillerBox"
        card.AnchorPoint = Vector2.new(0.5, 0)
        card.Position = UDim2.new(0.5, 89, 0, 110)
        card.Size = UDim2.new(0, 170, 0, 42)
        card.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
        card.BackgroundTransparency = 0.2
        card.BorderSizePixel = 0
        card.Active = true
        card.Parent = screen
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(115, 155, 220)
        stroke.Thickness = 1
        stroke.Transparency = 0.35
        stroke.Parent = card

        local title = Instance.new("TextLabel")
        title.Name = "Title"
        title.BackgroundTransparency = 1
        title.Position = UDim2.new(0, 5, 0, 3)
        title.Size = UDim2.new(1, -10, 0, 11)
        title.Font = Enum.Font.GothamMedium
        title.TextSize = 9
        title.TextColor3 = Color3.fromRGB(175, 195, 225)
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Text = "NEXT KILLER"
        title.Parent = card

        local label = Instance.new("TextLabel")
        label.Name = "NextKillerDisplay"
        label.BackgroundTransparency = 1
        label.Position = UDim2.new(0, 5, 0, 15)
        label.Size = UDim2.new(1, -10, 0, 23)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 10
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.TextYAlignment = Enum.TextYAlignment.Center
        label.TextTruncate = Enum.TextTruncate.AtEnd
        label.RichText = false
        label.Text = "Waiting..."
        label.Parent = card

        local dragging, dragStart, startPos = false, nil, nil
        table.insert(KillerNextState.InputConnections, card.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = card.Position
            end
        end))
        table.insert(KillerNextState.InputConnections, UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                local delta = input.Position - dragStart
                card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end))
        table.insert(KillerNextState.InputConnections, UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))

        KillerNextState.Thread = task.spawn(function()
            while KillerNextState.Enabled and KillerNextState.Gui == screen do
                local isSpectator = LocalPlayer.Team and LocalPlayer.Team.Name == "Spectator"
                screen.Enabled = isSpectator and true or false

                if isSpectator then
                    local bestChance = -1
                    local nextPlayer = nil

                    for _, player in ipairs(Players:GetPlayers()) do
                        local allowKiller = player:GetAttribute("AllowKiller")
                        local killerChance = player:GetAttribute("KillerChance")

                        if allowKiller == true and type(killerChance) == "number"
                            and killerChance > bestChance then
                            bestChance = killerChance
                            nextPlayer = player
                        end
                    end

                    if not nextPlayer then
                        bestChance = -1
                        for _, player in ipairs(Players:GetPlayers()) do
                            local killerChance = player:GetAttribute("KillerChance")
                            if type(killerChance) == "number" and killerChance > bestChance then
                                bestChance = killerChance
                                nextPlayer = player
                            end
                        end
                    end

                    if nextPlayer then
                        local selectedKiller = nextPlayer:FindFirstChild("SelectedKiller")
                        local killerName = selectedKiller and selectedKiller.Value
                            or nextPlayer:GetAttribute("SelectedKiller")
                            or "Unknown"
                        label.Text = string.format(
                            "Killer: %s (%s)",
                            nextPlayer.Name,
                            tostring(killerName)
                        )
                    else
                        label.Text = "Killer: Tidak ada data"
                    end
                end

                task.wait(1)
            end
        end)
    end

    local SpectatorState = { Enabled = false, Gui = nil, Label = nil, Thread = nil }

    local function createSpectatorCounter()
        if SpectatorState.Gui then
            SpectatorState.Gui:Destroy()
            SpectatorState.Gui = nil
        end

        local screen = Instance.new("ScreenGui")
        screen.Name = "SpectatorCounter"
        screen.ResetOnSpawn = false
        screen.Parent = LocalPlayer:WaitForChild("PlayerGui")
        SpectatorState.Gui = screen

        local frame = Instance.new("Frame")
        frame.Name = "MainBox"
        frame.AnchorPoint = Vector2.new(0.5, 0)
        frame.Position = UDim2.new(0.5, 0, 0, 24)
        frame.Size = UDim2.new(0, 68, 0, 22)
        frame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
        frame.BackgroundTransparency = 0.25
        frame.BorderSizePixel = 0
        frame.Parent = screen
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

        local gradient = Instance.new("UIGradient")
        gradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.3, 0.4),
            NumberSequenceKeypoint.new(1, 1),
        })
        gradient.Parent = frame

        local layout = Instance.new("UIListLayout")
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
        layout.Padding = UDim.new(0, 6)
        layout.Parent = frame

        local icon = Instance.new("ImageLabel")
        icon.Size = UDim2.new(0, 15, 0, 15)
        icon.BackgroundTransparency = 1
        icon.Image = "rbxassetid://13321848320"
        icon.ImageColor3 = Color3.fromRGB(180, 180, 255)
        icon.Parent = frame

        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Font = Enum.Font.GothamMedium
        label.Text = "0"
        label.TextColor3 = Color3.fromRGB(240, 240, 240)
        label.TextSize = 13
        label.AutomaticSize = Enum.AutomaticSize.X
        label.Parent = frame
        SpectatorState.Label = label
    end

    local function updateSpectatorCount()
        if not SpectatorState.Enabled or not SpectatorState.Label then return end
        local count = 0
        for _, player in ipairs(Players:GetPlayers()) do
            if player.Team and player.Team.Name == "Spectator" then
                count = count + 1
            end
        end
        SpectatorState.Label.Text = tostring(count)
        local frame = SpectatorState.Gui and SpectatorState.Gui:FindFirstChild("MainBox")
        if frame then
            frame.Size = UDim2.new(0, 55 + (count >= 10 and 8 or 0) + (count >= 100 and 8 or 0), 0, 22)
        end
    end

    local function stopSpectatorCounter()
        SpectatorState.Enabled = false
        if SpectatorState.Thread then
            pcall(function() task.cancel(SpectatorState.Thread) end)
            SpectatorState.Thread = nil
        end
        if SpectatorState.Gui then
            SpectatorState.Gui:Destroy()
            SpectatorState.Gui = nil
        end
        SpectatorState.Label = nil
    end

    local function startSpectatorCounter()
        if SpectatorState.Enabled then return end
        SpectatorState.Enabled = true
        createSpectatorCounter()
        updateSpectatorCount()
        SpectatorState.Thread = task.spawn(function()
            while SpectatorState.Enabled do
                updateSpectatorCount()
                task.wait(1.5)
            end
        end)
    end

    local PerkState = { Gui = nil, Thread = nil, Enabled = false, Minimized = false, Conns = {} }

    local PerkNames = {
        KystInLine = "Kyst in Line", ["Kyst in Line"] = "Kyst in Line",
        EchoLocation = "Echo Location", ["Echo Location"] = "Echo Location",
        KingsScourge = "King's Scourge", KingScourge = "King's Scourge", ["King's Scourge"] = "King's Scourge",
    }

    local function formatPerkName(name)
        name = tostring(name or "")
        if PerkNames[name] then return PerkNames[name] end
        local clean = name:gsub("_", " "):gsub("-", " ")
        clean = clean:gsub("(%l)(%u)", "%1 %2")
        clean = clean:gsub("(%a)(%d)", "%1 %2")
        clean = clean:gsub("(%d)(%a)", "%1 %2")
        clean = clean:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
        return clean ~= "" and clean or "Unknown Perk"
    end

    local excludedNames = {
        head = true, torso = true, humanoid = true, humanoidrootpart = true,
        ["left arm"] = true, ["right arm"] = true, ["left leg"] = true, ["right leg"] = true,
    }

    local function parsePerkName(name)
        local perkName, level = tostring(name or ""):match("^(.+)%s+(%d+)$")
        if not perkName then return nil end
        perkName = perkName:gsub("^%s+", ""):gsub("%s+$", "")
        if perkName == "" or excludedNames[perkName:lower()] then return nil end
        return perkName, level
    end

    local function isPerkContainer(inst)
        local n = inst.Name:lower()
        return n == "perks" or n == "killerperks" or n == "equippedperks" or n == "equippedkillerperks"
            or n:find("perkfolder") ~= nil or n:find("perklist") ~= nil
    end

    local function readPerks(plr)
        if not plr then return {} end
        local char = plr.Character or workspace:FindFirstChild(plr.Name) or workspace:FindFirstChild(plr.DisplayName)
        if not char then return {} end
        local result, seen = {}, {}
        local function addPerk(rawName, displayName, level)
            if not rawName then return end
            rawName = tostring(rawName)
            if rawName == "" or rawName == "nil" or rawName:lower():find("template") then return end
            if seen[rawName] then return end
            seen[rawName] = true
            result[#result + 1] = {
                Name = displayName and tostring(displayName) or formatPerkName(rawName),
                Level = level and tostring(level) or nil,
            }
        end
        local function scanAttrs(inst)
            for k, v in pairs(inst:GetAttributes()) do
                local lk = tostring(k):lower()
                if lk:find("perk") then
                    if type(v) == "string" then addPerk(v)
                    elseif v == true then addPerk(k)
                    elseif type(v) == "number" and lk:find("level") then
                        local bn = tostring(k):gsub("[Ll]evel", ""):gsub("[Pp]erk", "")
                        if bn ~= "" then addPerk(bn, nil, v) end
                    end
                end
            end
        end
        local function readValue(inst)
            if inst:IsA("StringValue") then return inst.Value end
            if inst:IsA("IntValue") or inst:IsA("NumberValue") then return inst.Name, inst.Value end
            if inst:IsA("BoolValue") and inst.Value == true then return inst.Name end
            return nil
        end
        scanAttrs(char)
        for _, child in ipairs(char:GetChildren()) do
            local pn, lv = parsePerkName(child.Name)
            if pn then addPerk(child.Name, pn, lv) end
        end
        for _, inst in ipairs(char:GetDescendants()) do
            scanAttrs(inst)
            if isPerkContainer(inst) then
                for _, child in ipairs(inst:GetChildren()) do
                    local value, level = readValue(child)
                    addPerk(value or child.Name, nil, level)
                end
            elseif inst.Name:lower():find("perk") then
                local value, level = readValue(inst)
                addPerk(value or inst.Name, nil, level)
            end
        end
        table.sort(result, function(x, y) return x.Name < y.Name end)
        return result
    end

    local function getKillerPlayer()
        for _, p in ipairs(Players:GetPlayers()) do
            local tn = p.Team and p.Team.Name
            if tn and tn:lower():find("killer") then return p end
        end
        return nil
    end

    local perkCache = { t = 0, v = false, n = "" }
    CUQYPUQYState.KillerHasPerk = function(perkName)
        local now = os.clock()
        if perkCache.n == perkName and now - perkCache.t < 2 then return perkCache.v end
        local has = false
        local killer = getKillerPlayer()
        if killer then
            for _, p in ipairs(readPerks(killer)) do
                if p.Name == perkName then has = true; break end
            end
        end
        perkCache.t, perkCache.v, perkCache.n = now, has, perkName
        return has
    end

    local function stopPerks()
        PerkState.Enabled = false
        if PerkState.Thread then pcall(function() task.cancel(PerkState.Thread) end); PerkState.Thread = nil end
        for _, c in ipairs(PerkState.Conns) do pcall(function() c:Disconnect() end) end
        PerkState.Conns = {}
        if PerkState.Gui then pcall(function() PerkState.Gui:Destroy() end); PerkState.Gui = nil end
    end

    local function startPerks()
        if PerkState.Enabled then return end
        PerkState.Enabled = true

        local PW = 200
        local gui = Instance.new("ScreenGui")
        gui.Name = "cuqyKillerPerks"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 50
        gui.Parent = guiParent()
        PerkState.Gui = gui

        local frame = Instance.new("Frame")
        frame.Name = "MainFrame"
        frame.Size = UDim2.new(0, PW, 0, 0)
        frame.AutomaticSize = Enum.AutomaticSize.Y
        frame.Position = UDim2.new(1, -PW - 16, 0, 130)
        frame.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
        frame.BackgroundTransparency = 0.1
        frame.BorderSizePixel = 0
        frame.Parent = gui
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
        local stroke = Instance.new("UIStroke", frame)
        stroke.Color = Color3.fromRGB(70, 70, 70)
        stroke.Thickness = 1
        local frameList = Instance.new("UIListLayout", frame)
        frameList.SortOrder = Enum.SortOrder.LayoutOrder

        local header = Instance.new("Frame")
        header.Name = "Header"
        header.Size = UDim2.new(1, 0, 0, 28)
        header.BackgroundTransparency = 1
        header.LayoutOrder = 1
        header.Active = true
        header.Parent = frame

        local killerName = Instance.new("TextLabel")
        killerName.BackgroundTransparency = 1
        killerName.Position = UDim2.fromOffset(10, 0)
        killerName.Size = UDim2.new(1, -56, 1, 0)
        killerName.Font = Enum.Font.GothamMedium
        killerName.Text = "Searching..."
        killerName.TextColor3 = Color3.fromRGB(255, 255, 255)
        killerName.TextSize = 12
        killerName.TextXAlignment = Enum.TextXAlignment.Left
        killerName.TextTruncate = Enum.TextTruncate.AtEnd
        killerName.Parent = header

        local function makeHeaderBtn(xOff, text)
            local b = Instance.new("TextButton")
            b.AnchorPoint = Vector2.new(1, 0.5)
            b.Position = UDim2.new(1, xOff, 0.5, 0)
            b.Size = UDim2.fromOffset(20, 20)
            b.BackgroundTransparency = 1
            b.AutoButtonColor = false
            b.Font = Enum.Font.GothamBold
            b.Text = text
            b.TextColor3 = Color3.fromRGB(170, 170, 176)
            b.TextSize = 14
            b.Parent = header
            return b
        end
        local closeBtn = makeHeaderBtn(-6, "x")
        local minBtn = makeHeaderBtn(-28, "-")

        local divider = Instance.new("Frame")
        divider.Size = UDim2.new(1, -16, 0, 1)
        divider.BackgroundColor3 = Color3.fromRGB(60, 60, 64)
        divider.BorderSizePixel = 0
        divider.LayoutOrder = 2
        divider.Parent = frame

        local body = Instance.new("Frame")
        body.Name = "Body"
        body.Size = UDim2.new(1, 0, 0, 0)
        body.AutomaticSize = Enum.AutomaticSize.Y
        body.BackgroundTransparency = 1
        body.LayoutOrder = 3
        body.Parent = frame
        local bodyPad = Instance.new("UIPadding", body)
        bodyPad.PaddingTop, bodyPad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
        bodyPad.PaddingLeft, bodyPad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
        local bodyList = Instance.new("UIListLayout", body)
        bodyList.SortOrder = Enum.SortOrder.LayoutOrder
        bodyList.Padding = UDim.new(0, 2)

        local function applyState()
            body.Visible = not PerkState.Minimized
            divider.Visible = not PerkState.Minimized
            minBtn.Text = PerkState.Minimized and "+" or "-"
        end
        applyState()
        minBtn.MouseButton1Click:Connect(function()
            PerkState.Minimized = not PerkState.Minimized
            applyState()
        end)
        closeBtn.MouseButton1Click:Connect(function()
            local okR, reg = pcall(function() return ToggleRegistry["killer_perks_display"] end)
            if okR and reg and reg.setState then
                reg.setState(false, true)
            else
                stopPerks()
            end
        end)

        local dragging, dragStart, startPos = false, nil, nil
        PerkState.Conns[#PerkState.Conns + 1] = header.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging, dragStart, startPos = true, input.Position, frame.Position
            end
        end)
        PerkState.Conns[#PerkState.Conns + 1] = UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                local d = input.Position - dragStart
                frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
        PerkState.Conns[#PerkState.Conns + 1] = UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)

        local function addRow(text, level, order, dim)
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 22)
            row.BackgroundTransparency = 1
            row.LayoutOrder = order
            row.Parent = body

            if not dim then
                local idx = Instance.new("TextLabel")
                idx.BackgroundTransparency = 1
                idx.Size = UDim2.fromOffset(14, 22)
                idx.Font = Enum.Font.GothamMedium
                idx.Text = tostring(order)
                idx.TextColor3 = Color3.fromRGB(110, 110, 116)
                idx.TextSize = 11
                idx.TextXAlignment = Enum.TextXAlignment.Left
                idx.Parent = row
            end

            local name = Instance.new("TextLabel")
            name.BackgroundTransparency = 1
            name.Position = UDim2.fromOffset(dim and 0 or 18, 0)
            name.Size = UDim2.new(1, (dim and 0 or -18) - (level and 36 or 0), 1, 0)
            name.Font = Enum.Font.GothamMedium
            name.Text = text
            name.TextColor3 = dim and Color3.fromRGB(150, 150, 156) or Color3.fromRGB(255, 255, 255)
            name.TextSize = 12
            name.TextXAlignment = Enum.TextXAlignment.Left
            name.TextTruncate = Enum.TextTruncate.AtEnd
            name.Parent = row

            if level then
                local lv = Instance.new("TextLabel")
                lv.AnchorPoint = Vector2.new(1, 0)
                lv.Position = UDim2.new(1, 0, 0, 0)
                lv.BackgroundTransparency = 1
                lv.Size = UDim2.fromOffset(34, 22)
                lv.Font = Enum.Font.GothamMedium
                lv.Text = "Lv " .. level
                lv.TextColor3 = Color3.fromRGB(150, 150, 156)
                lv.TextSize = 10
                lv.TextXAlignment = Enum.TextXAlignment.Right
                lv.Parent = row
            end
        end

        local lastSig
        local function refresh()
            local killer = getKillerPlayer()
            local perks = readPerks(killer)
            if #perks == 0 then
                for _, p in ipairs(Players:GetPlayers()) do
                    local cand = readPerks(p)
                    if #cand > 0 then killer, perks = p, cand; break end
                end
            end

            killerName.Text = killer and (CUQYPUQYState.PlrName and CUQYPUQYState.PlrName(killer) or (killer.DisplayName ~= "" and killer.DisplayName or killer.Name)) or "No killer found"

            local parts = { killer and (CUQYPUQYState.Streamer and "Killer" or killer.Name) or "-" }
            for _, p in ipairs(perks) do parts[#parts + 1] = p.Name .. (p.Level or "") end
            local sig = table.concat(parts, "|")
            if sig == lastSig then return end
            lastSig = sig

            for _, ch in ipairs(body:GetChildren()) do
                if ch:IsA("Frame") then ch:Destroy() end
            end
            if #perks == 0 then
                addRow(killer and "Waiting for perk data..." or "No killer in match", nil, 1, true)
                return
            end
            for i = 1, math.min(#perks, 6) do
                addRow(perks[i].Name, perks[i].Level, i, false)
            end
        end

        PerkState.Thread = task.spawn(function()
            while PerkState.Enabled do
                pcall(refresh)
                task.wait(1)
            end
        end)
    end

    Callbacks["Information / Next Map Prediction"] = function(v) setMapPredictEnabled(v == true) end
    Callbacks["Information / Enable Spectator Counter"] = function(v)
        if v then startSpectatorCounter() else stopSpectatorCounter() end
    end
    startSpectatorCounter()
    Callbacks["Information / Refresh Count"] = function()
        if SpectatorState.Enabled then updateSpectatorCount() end
    end
    Callbacks["Information / Next Killer Display"] = function(v)
        if v then startNextKiller() else stopNextKiller() end
    end
    Callbacks["Information / Killer Perks Display"] = function(v)
        if v then startPerks() else stopPerks() end
    end
end, function(e) logQuiet("[CUQYPUQY] feature block error: " .. tostring(e)) end)

-- Stun Indicator (ported from cuqyrorrrrr3).
    -- CUQYPUQY STUN INDICATOR (isolated module)
    -- Its controls are merged into the existing ESP > INFORMATION GroupBox.
    do
        local THS = {
            Enabled = false,
            Range = 500,
            SoundEnabled = true,
            SoundVolume = 5,
            SelectedSound = "Default",
            Cache = {},
            Conn = nil,
            Sounds = {
                ["an anime"]="128090092396552",
                ["Default"]="18843924331",
                ["Clash Royale"]="114072050006157",
                ["Blash"]="89068385567682",
                ["antek asing"]="129760109847577",
                ["hidup Jokowi"]="116121992738402",
                ["Kururin Kuru"]="119896940405402",
                ["Spongebob"]="6835794541",
                ["Fahhhh"]="123562480982353",
                ["Aughhh"]="9095205664",
                ["iPhone"]="4203251375",
                ["Siren"]="130677853589923",
            },
        }

        local function THS_IsKiller(player, character)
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

        local function THS_IsStunned(character)
            if not character then return false end
            for _, attribute in ipairs({"IsStunned", "isStunned", "Stunned", "stunned", "IsStun", "Stun"}) do
                if character:GetAttribute(attribute) == true then return true end
            end
            local check = character:FindFirstChild("CheckInterractable")
            if check and (check:GetAttribute("isStunned") == true or check:GetAttribute("Stunned") == true) then
                return true
            end
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local stunValue = humanoid and humanoid:FindFirstChild("StunValue")
            return stunValue ~= nil and tonumber(stunValue.Value) ~= nil and stunValue.Value > 0
        end

        local function THS_Remove(character, instant)
            local data = THS.Cache[character]
            if not data then return end
            THS.Cache[character] = nil
            if data.Stop then data.Stop() end
            if data.Gui then
                if instant then
                    pcall(function() data.Gui:Destroy() end)
                else
                    task.delay(0.22, function()
                        pcall(function() if data.Gui then data.Gui:Destroy() end end)
                    end)
                end
            end
        end

        local function THS_PlaySound(character)
            if not THS.SoundEnabled then return end
            local head = character and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart"))
            if not head then return end
            pcall(function()
                local sound = Instance.new("Sound")
                sound.Name = "CUQYPUQYStunAlert"
                sound.SoundId = "rbxassetid://" .. tostring(THS.Sounds[THS.SelectedSound] or THS.Sounds.Default)
                sound.Volume = THS.SoundVolume
                sound.RollOffMaxDistance = 500
                sound.RollOffMinDistance = 10
                sound.RollOffMode = Enum.RollOffMode.InverseTapered
                sound.Parent = head
                sound:Play()
                sound.Ended:Connect(function() pcall(function() sound:Destroy() end) end)
                task.delay(6, function() pcall(function() if sound.Parent then sound:Destroy() end end) end)
            end)
        end

        local function THS_CreateIndicator(character)
            if THS.Cache[character] then return end
            local head = character and character:FindFirstChild("Head")
            if not head then return end

            local billboard = Instance.new("BillboardGui")
            billboard.Name = "CUQYPUQYStunIndicator"
            billboard.Size = UDim2.fromOffset(136, 40)
            billboard.StudsOffset = Vector3.new(0, 3, 0)
            billboard.AlwaysOnTop = true
            billboard.LightInfluence = 0
            billboard.MaxDistance = 2000
            billboard.Adornee = head
            billboard.Parent = character

            -- Reuse the exact artwork ID used by CUQYPUQY's floating menu button.
            local background = Instance.new("ImageLabel")
            background.Name = "CUQYPUQYMenuBackground"
            background.Size = UDim2.fromScale(1, 1)
            background.Position = UDim2.fromScale(0, 0)
            background.BackgroundColor3 = Color3.fromRGB(17, 10, 32)
            background.BackgroundTransparency = 0
            background.BorderSizePixel = 0
            background.ClipsDescendants = true
            background.Image = "rbxassetid://134541569123256"
            background.ImageColor3 = Color3.fromRGB(190, 190, 190)
            background.ImageTransparency = 0.12
            background.ScaleType = Enum.ScaleType.Crop
            background.Parent = billboard
            Instance.new("UICorner", background).CornerRadius = UDim.new(0, 9)

            local shade = Instance.new("Frame")
            shade.Name = "ReadabilityOverlay"
            shade.Size = UDim2.fromScale(1, 1)
            shade.BackgroundColor3 = Color3.fromRGB(5, 5, 10)
            shade.BackgroundTransparency = 0.38
            shade.BorderSizePixel = 0
            shade.Parent = background
            Instance.new("UICorner", shade).CornerRadius = UDim.new(0, 9)

            local stroke = Instance.new("UIStroke")
            stroke.Color = Color3.fromRGB(255, 255, 255)
            stroke.Thickness = 1
            stroke.Transparency = 0.28
            stroke.Parent = background

            local title = Instance.new("TextLabel")
            title.Name = "StunText"
            title.BackgroundTransparency = 1
            title.Size = UDim2.fromScale(1, 1)
            title.Position = UDim2.fromScale(0, 0)
            title.Font = Enum.Font.GothamBlack
            title.Text = "STUNNED!"
            title.TextColor3 = Color3.new(1, 1, 1)
            title.TextSize = 15
            title.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            title.TextStrokeTransparency = 0.55
            title.TextXAlignment = Enum.TextXAlignment.Center
            title.TextYAlignment = Enum.TextYAlignment.Center
            title.Parent = background

            background.Size = UDim2.fromOffset(0, 0)
            TweenService:Create(background, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(1, 1)
            }):Play()

            THS.Cache[character] = {
                Gui = billboard,
                Stop = function() end,
            }
            return THS.Cache[character]
        end

        local function THS_SetEnabled(value)
            THS.Enabled = value == true
            if THS.Conn then
                THS.Conn:Disconnect()
                THS.Conn = nil
            end
            if not THS.Enabled then
                for character in pairs(THS.Cache) do THS_Remove(character, true) end
                return
            end

            THS.Conn = RunService.Heartbeat:Connect(function()
                local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not myRoot then return end
                local seen = {}
                for _, player in ipairs(Players:GetPlayers()) do
                    local character = player.Character
                    if character and THS_IsKiller(player, character) then
                        local root = character:FindFirstChild("HumanoidRootPart")
                        if root then
                            local distance = (root.Position - myRoot.Position).Magnitude
                            local stunned = distance <= THS.Range and THS_IsStunned(character)
                            seen[character] = true
                            local existing = THS.Cache[character]
                            if stunned and not existing then
                                local created = THS_CreateIndicator(character)
                                if created then THS_PlaySound(character) end
                            elseif not stunned and existing then
                                THS_Remove(character, false)
                            end
                        end
                    end
                end
                for character in pairs(THS.Cache) do
                    if not seen[character] or not character.Parent then
                        THS_Remove(character, true)
                    end
                end
            end)
        end

        Callbacks["Stun Indicator / Enable Stun Indicator"] = function(v) THS_SetEnabled(v == true) end
        Callbacks["Stun Indicator / Stun Sound"] = function(value)
            THS.SelectedSound = type(value) == "table" and value[1] or value
        end
        Callbacks["Stun Indicator / Stun Sound Alert"] = function(value) THS.SoundEnabled = value == true end
        Callbacks["Stun Indicator / Preview Sound"] = function()
            pcall(function()
                local sound = Instance.new("Sound")
                sound.SoundId = "rbxassetid://" .. tostring(THS.Sounds[THS.SelectedSound] or THS.Sounds.Default)
                sound.Volume = THS.SoundVolume
                sound.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui") or workspace
                sound:Play()
                sound.Ended:Connect(function() pcall(function() sound:Destroy() end) end)
                task.delay(6, function() pcall(function() if sound.Parent then sound:Destroy() end end) end)
            end)
        end
    end

------------------------------------------------------------------
-- PAGES
------------------------------------------------------------------
local function buildExclusive()
    -- Main tab: Movement, Camera Settings, Crosshair, Streamer Mode, Lighting, Weather & Sky, Tree & Grass, Fake Avatar.
    local build = CUQYPUQYState.BuildMainPage
    if build then build() end
end

local function addCustomActionButton(parent, label, key)
    local button = make("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Theme.Control,
        Size = UDim2.new(1, 0, 0, 34),
        Text = label,
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
    }, parent)
    corner(button, 7)
    stroke(button, Theme.Stroke, 1, 0.15)
    button.MouseButton1Click:Connect(function() invokeCallback(key or label, true, true) end)
    return button
end

local function buildSurvivor()
    -- LEFT COLUMN: parry, skill check, dodge, bandage.

    local parryV1 = section(LeftColumn, "Auto Parry V1", true)
    addToggle(parryV1, "Enable Auto Parry", false, "Survivor / Auto Parry V1 Enabled")
    addSlider(parryV1, "Parry Distance", 5, 35, 14, " studs", "Survivor / Auto Parry V1 Distance")
    addSlider(parryV1, "Facing Sensitivity", 0, 10, 10, "", "Survivor / Auto Parry V1 Facing")
    addToggle(parryV1, "Aggressive Parry", false, "Survivor / Auto Parry V1 Aggressive")
    addToggle(parryV1, "Show Parry Range", false, "Survivor / Auto Parry V1 Range")
    if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
        addKeybind(parryV1, "Set Keybind", "None", "Keybind / Auto Parry V1")
    end
    addCustomActionButton(parryV1, "Custom", "Custom / Auto Parry V1")

    local parryV2 = section(LeftColumn, "Auto Parry V2", true)
    addToggle(parryV2, "Enable Auto Parry", false, "Survivor / Auto Parry V2 Enabled")
    addSlider(parryV2, "Parry Distance", 5, 35, 14, " studs", "Survivor / Auto Parry V2 Distance")
    addSlider(parryV2, "Facing Sensitivity", 0, 10, 10, "", "Survivor / Auto Parry V2 Facing")
    addToggle(parryV2, "Aggressive Parry", false, "Survivor / Auto Parry V2 Aggressive")
    addToggle(parryV2, "Show Parry Range", false, "Survivor / Auto Parry V2 Range")
    if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
        addKeybind(parryV2, "Set Keybind", "None", "Keybind / Auto Parry V2")
    end
    addCustomActionButton(parryV2, "Custom", "Custom / Auto Parry V2")

    local s1 = section(LeftColumn, "Auto Skill Check", true)
    addToggle(s1, "Auto Skill Check", false, "Survivor / Auto Skill Check")
    addSlider(s1, "Skill Check Speed", 0.1, 3, 1, "x", "Survivor / Skill Check Speed")
    addDropdown(s1, "Skillcheck Method", { "Normal", "Perfect" }, "Normal", "Survivor / Skillcheck Method")
    addToggle(s1, "Auto Normal Skill Check", false, "Survivor / Auto Normal Skill Check")
    addToggle(s1, "Hide Skill UI", false, "Survivor / Hide Skill UI")
    addToggle(s1, "Auto Skill Check Trap", false, "Survivor / Auto Skill Check Trap")
    addDropdown(s1, "Trap Skillcheck Method", { "Legit", "Instant" }, "Legit", "Survivor / Trap Skillcheck Method")

    local dodge = section(LeftColumn, "Auto Dodge Crouch", true)
    addToggle(dodge, "Auto Dodge Crouch", false, "Survivor / Auto Dodge Crouch")
    addToggle(dodge, "God Mode", false, "Survivor / God Mode")
    addToggle(dodge, "Auto Wiggle", false, "Survivor / Auto Wiggle")

    local fast = section(LeftColumn, "Fast Bandage", true)
    addToggle(fast, "Fast Bandage", false, "Survivor / Fast Bandage")
    addSlider(fast, "Bandage Speed", 10, 200, 50, "", "Survivor / Bandage Speed")

    -- RIGHT COLUMN: aim systems, vault, perks.

    local aim = section(RightColumn, "Aimbot Survivor", true)
    addToggle(aim, "Enable Aimbot Survivor", false, "Survivor / Aimbot Survivor")
    addSlider(aim, "FOV Radius", 50, 1000, 100, " px", "Survivor / Aimbot FOV")
    addSlider(aim, "Lock Distance", 25, 1000, 500, " studs", "Survivor / Aimbot Distance")
    addSlider(aim, "Aim Smoothness", 1, 20, 10, "x", "Survivor / Aimbot Smoothness")
    addToggle(aim, "Aim Prediction", true, "Survivor / Aimbot Prediction")

    local s2 = section(RightColumn, "Silent Aim TOF", true)
    addToggle(s2, "Enable Silent Aim TOF", false, "Survivor / Enable Silent Aim TOF")
    if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
        addKeybind(s2, "Set Keybind", "None", "Keybind / Silent Aim TOF")
    end
    addCustomActionButton(s2, "Custom", "Custom / Silent Aim TOF")
    addToggle(s2, "Smart Predict", true, "Survivor / Smart Predict")
    addToggle(s2, "Predict Move", false, "Survivor / Predict Move")
    addToggle(s2, "ZigZag Predict", false, "Survivor / ZigZag Predict")
    addToggle(s2, "Show Aim Laser", true, "Survivor / Show Aim Laser")
    addSlider(s2, "FOV Range", 10, 360, 360, "°", "Survivor / FOV Range")
    addSlider(s2, "Lead Scale", 30, 300, 100, "%", "Survivor / Lead Scale")
    addToggle(s2, "DBD Stun Pistol", false, "Survivor / DBD Stun Pistol")

    local flashlight = section(RightColumn, "Silent Flashlight", true)
    addToggle(flashlight, "Enable Silent Flashlight", false, "Survivor / Silent Flashlight")
    addDropdown(flashlight, "Target Part", { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }, "Head", "Survivor / Flashlight Target Part")
    addSlider(flashlight, "Max Range", 20, 250, 120, " studs", "Survivor / Flashlight Range")
    addSlider(flashlight, "Smoothness", 0.05, 1, 0.35, "", "Survivor / Flashlight Smoothness")
    addToggle(flashlight, "Show Laser", true, "Survivor / Flashlight Laser")
    if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
        addKeybind(flashlight, "Set Keybind", "None", "Keybind / Silent Flashlight")
    end
    addCustomActionButton(flashlight, "Custom", "Custom / Silent Flashlight")

    local vault = section(RightColumn, "Anti Slow Vault", true)
    addToggle(vault, "Unlimited Vault", false, "Survivor / Unlimited Vault")
    addToggle(vault, "Always Fast Vault", false, "Survivor / Always Fast Vault")
    addToggle(vault, "Anti Fall Slow", false, "Survivor / Anti Fall Slow")
    addToggle(vault, "Anti Fall Damage", false, "Survivor / Anti Fall Damage")

    local perks = section(RightColumn, "Fake Perks", false)
    addToggle(perks, "Flowstate No CD", false, "Survivor / Flowstate No CD")
    addToggle(perks, "Quick Recovery", false, "Survivor / Fake Quick Recovery")
    addToggle(perks, "Perfect Landing", false, "Survivor / Fake Perfect Landing")
    addToggle(perks, "Flowstate", false, "Survivor / Fake Flowstate")
    addToggle(perks, "Adrenaline Rush", false, "Survivor / Fake Adrenaline Rush")
    addSlider(perks, "Perk Cooldown", 0, 180, 10, "s", "Survivor / Fake Perk Cooldown")

end

local KillerFeatureAPI = {}

local function addActionButton(parent, label, key)
    local button = make("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Theme.Control,
        Size = UDim2.new(1, 0, 0, 34),
        Text = label,
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
    }, parent)
    corner(button, 7)
    stroke(button, Theme.Stroke, 1, 0.15)
    button.MouseButton1Click:Connect(function()
        invokeCallback(key or label, true, true)
    end)
    button.MouseEnter:Connect(function() button.BackgroundColor3 = Theme.Hover end)
    button.MouseLeave:Connect(function() button.BackgroundColor3 = Theme.Control end)
    return button
end



-- ============================================================
-- cuqy MAIN TAB (ported from cuqyrorrrrr_3_.lua, rendered with cuqy UI)
-- Movement (Moonwalk + Auto Run), Camera Settings (FOV / Stretch / Stiffness),
-- Crosshair, Streamer Mode, Lighting, Weather & Sky, Tree & Grass, Fake Avatar.
-- Not ported on purpose: Contrast, Fake Aksesoris, Emote Wheel, Skip Cutscene, Moonwalk V2.
-- ============================================================
xpcall(function()
    local Lighting = game:GetService("Lighting")
    local Workspace = game:GetService("Workspace")
    local VisualTab = "Main"
    local function ShowToast() end
    local function CUQYPUQY_Notify() end

    local MainSpecs = { groups = {}, seq = 0, keyByName = {}, usedKeys = {}, live = {} }
    CUQYPUQYState.MainSpecs = MainSpecs

    -- Source card title -> {cuqy section, order inside that section}
    local PLACE = {
        ["MOONWALK"] = { "Movement", 1 }, ["MOVEMENT"] = { "Movement", 2 },
        ["JERK OFF"] = { "Jerk Off", 1 },
        ["FIELD OF VIEW"] = { "Camera Settings", 1 }, ["CAMERA STRETCH"] = { "Camera Settings", 2 },
        ["CAMERA STIFFNESS"] = { "Camera Settings", 3 },
        ["CROSSHAIR"] = { "Crosshair", 1 }, ["STREAMER MODE"] = { "Streamer Mode", 1 },
        ["LIGHTING"] = { "Lighting", 1 },
        ["WEATHER & SKY"] = { "Weather & Sky", 1 }, ["DBD SKY"] = { "Weather & Sky", 2 },
        ["TREE & GRASS"] = { "Tree & Grass", 1 },
        ["FAKE AVATAR"] = { "Fake Avatar", 1 }, ["FAKE AVATAR PROFILE"] = { "Fake Avatar", 2 },
    }
    local LAYOUT = {
        { "Movement", "Camera Settings", "Crosshair", "Streamer Mode" },
        { "Lighting", "Weather & Sky", "Tree & Grass", "Fake Avatar", "Jerk Off" },
    }

    local function CreateSection(_, title)
        local p = PLACE[title] or { title, 1 }
        local g = MainSpecs.groups[p[1]]
        if not g then
            g = { title = p[1], items = {} }
            MainSpecs.groups[p[1]] = g
        end
        return { group = g, sub = p[2] }
    end
    local function newKey(name)
        local key = "Main / " .. name
        local n = 1
        while MainSpecs.usedKeys[key] do
            n = n + 1
            key = "Main / " .. name .. " (" .. n .. ")"
        end
        MainSpecs.usedKeys[key] = true
        return key
    end
    local function addSpec(handle, spec)
        MainSpecs.seq = MainSpecs.seq + 1
        spec.seq = MainSpecs.seq
        spec.sub = handle.sub
        spec.key = newKey(spec.name)
        MainSpecs.keyByName[spec.name] = MainSpecs.keyByName[spec.name] or spec.key
        table.insert(handle.group.items, spec)
        return spec
    end
    local function CreateToggle(handle, name, default, callback)
        local s = addSpec(handle, { type = "toggle", name = name, default = default == true })
        if callback then Callbacks[s.key] = callback end
    end
    local function CreateSlider(handle, name, minValue, maxValue, default, suffix, callback, precision)
        local isInt = minValue % 1 == 0 and maxValue % 1 == 0 and (default or 0) % 1 == 0
        local s = addSpec(handle, { type = "slider", name = name, min = minValue, max = maxValue, default = default, suffix = suffix or "", precision = precision or (isInt and 0 or 1) })
        if callback then Callbacks[s.key] = callback end
    end
    local function CreateButton(handle, name, callback)
        local s = addSpec(handle, { type = "button", name = name })
        if callback then Callbacks[s.key] = function() callback() end end
    end
    local function CreateColorPicker(handle, name, default, callback)
        local s = addSpec(handle, { type = "color", name = name, default = default })
        if callback then Callbacks[s.key] = callback end
    end
    local function CreateTextBox(handle, name, placeholder, callback)
        local s = addSpec(handle, { type = "text", name = name, placeholder = placeholder })
        if callback then Callbacks[s.key] = callback end
    end
    CUQYPUQYState.CreateDropdown = function(handle, name, options, default, callback)
        local s = addSpec(handle, { type = "dropdown", name = name, options = options, default = default })
        if callback then Callbacks[s.key] = callback end
    end
    CUQYPUQYState.CreateKeybind = function(handle, name, default, callback)
        local s = addSpec(handle, { type = "keybind", name = name, default = default or "None" })
        if callback then Callbacks[s.key] = callback end
    end

    -- Flip a registered toggle from code (floating button / hotkey): updates the live UI row, config value and callback.
    local function MainSetToggle(name, value)
        local key = MainSpecs.keyByName[name]
        if not key then return end
        value = value == true
        ConfigValues[key] = value
        ConfigCore.toggleToast(name, value)
        local live = MainSpecs.live[key]
        if live and live.Instance and live.Instance.Parent then pcall(live.Set, value, true) end
        local cb = Callbacks[key]
        if cb then
            task.spawn(function()
                local ok, err = pcall(cb, value)
                if not ok then warn("Callback error:", err) end
            end)
        end
    end

    -- Floating quick-toggle button, styled like the hub's own floating button.
    local function MakeFloat(name, label, pos, onTap)
        local oldFloat = ScreenGui:FindFirstChild(name)
        if oldFloat then pcall(function() oldFloat:Destroy() end) end
        local f = make("Frame", {
            Name = name,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = pos,
            Size = UDim2.fromOffset(128, 42),
            BackgroundColor3 = Color3.fromRGB(0, 0, 0),
            BorderSizePixel = 0,
            Active = true,
            ZIndex = 60,
        }, ScreenGui)
        corner(f, 13)
        local st = stroke(f, Color3.fromRGB(255, 255, 255), 1.6, 0)
        local text = make("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(13, 0),
            Size = UDim2.new(1, -60, 1, 0),
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            TextColor3 = Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 61,
        }, f)
        local badge = make("TextLabel", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(40, 20),
            Font = Enum.Font.GothamBold,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 61,
        }, f)
        local function apply(t)
            local base, stt = t:match("^(.-)%s+(ON)$")
            if not base then base, stt = t:match("^(.-)%s+(OFF)$") end
            text.Text = string.upper(base or t)
            badge.Visible = stt ~= nil
            if stt then
                local on = stt == "ON"
                badge.Text = "[" .. stt .. "]"
                badge.TextColor3 = on and Theme.Text or Theme.Muted
                st.Transparency = 0
                text.TextColor3 = on and Theme.Text or Theme.Muted
            end
        end
        apply(label)

        local conns, active, moved, startPos, startMouse = {}, nil, false, nil, nil
        local function isMouse(i) return i.UserInputType == Enum.UserInputType.MouseButton1 end
        conns[#conns + 1] = f.InputBegan:Connect(function(input)
            if active then return end
            if isMouse(input) or input.UserInputType == Enum.UserInputType.Touch then
                active, moved = input, false
                startPos, startMouse = f.Position, input.Position
            end
        end)
        conns[#conns + 1] = UserInputService.InputChanged:Connect(function(input)
            if not active then return end
            local mine = (input == active) or (isMouse(active) and input.UserInputType == Enum.UserInputType.MouseMovement)
            if not mine then return end
            local d = input.Position - startMouse
            if d.Magnitude > 6 then moved = true end
            if moved then
                f.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
        conns[#conns + 1] = UserInputService.InputEnded:Connect(function(input)
            if not active then return end
            if input == active or (isMouse(active) and isMouse(input)) then
                active = nil
                if not moved and onTap then pcall(onTap) end
            end
        end)
        return {
            Destroy = function()
                for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
                pcall(function() f:Destroy() end)
            end,
            SetText = function(t) apply(t) end,
            SetVisible = function(v) f.Visible = v == true end,
        }
    end
    CUQYPUQYState.MakeFloat = MakeFloat

    -- Streamer Mode also masks the hub's own profile card.
    local UI = { gui = ScreenGui, logoAsset = nil }
    do
        local nameLabel, origName, origAvatar
        UI.setStreamer = function(on)
            if not nameLabel then
                for _, c in ipairs(Profile:GetChildren()) do
                    if c:IsA("TextLabel") and c.Position.Y.Offset == 7 then nameLabel = c break end
                end
            end
            if nameLabel then
                if on then
                    origName = origName or nameLabel.Text
                    nameLabel.Text = "CUQYPUQY"
                elseif origName then
                    nameLabel.Text = origName
                    origName = nil
                end
            end
            if on then
                origAvatar = origAvatar or Avatar.Image
                Avatar.Image = ""
            elseif origAvatar then
                Avatar.Image = origAvatar
                origAvatar = nil
            end
        end
    end

    local function addTextBox(parent, label, placeholder, key)
        local current = ConfigValues[key]
        if current == nil then current = "" end
        ConfigValues[key] = current
        local row = make("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
        }, parent)
        listLayout(row, Enum.FillDirection.Vertical, 4)
        make("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 16),
            Text = label,
            TextColor3 = Theme.Muted,
            TextSize = 11,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = 1,
        }, row)
        local box = make("TextBox", {
            BackgroundColor3 = Theme.Control,
            Size = UDim2.new(1, 0, 0, 32),
            Text = tostring(current),
            PlaceholderText = placeholder or "",
            PlaceholderColor3 = Theme.Muted,
            TextColor3 = Theme.Text,
            TextSize = 12,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            LayoutOrder = 2,
        }, row)
        corner(box, 8)
        stroke(box, Color3.new(1, 1, 1), 1.4, 0)
        pad(box, 10, 10, 0, 0)
        box.FocusLost:Connect(function() invokeCallback(key, box.Text) end)
        return row
    end

    local function renderGroup(parent, g)
        table.sort(g.items, function(a, b)
            if a.sub ~= b.sub then return a.sub < b.sub end
            return a.seq < b.seq
        end)
        local sec = section(parent, g.title, true)
        for _, s in ipairs(g.items) do
            local cur = ConfigValues[s.key]
            if s.type == "toggle" then
                if cur == nil then cur = s.default end
                MainSpecs.live[s.key] = addToggle(sec, s.name, cur == true, s.key)
            elseif s.type == "slider" then
                if type(cur) ~= "number" then cur = s.default end
                addSlider(sec, s.name, s.min, s.max, cur, s.suffix, s.key, s.precision)
            elseif s.type == "dropdown" then
                local found = false
                for _, o in ipairs(s.options) do if o == cur then found = true break end end
                if not found then cur = s.default end
                addDropdown(sec, s.name, s.options, cur, s.key)
            elseif s.type == "color" then
                if typeof(cur) ~= "Color3" then
                    if type(cur) == "table" and cur.__color3 then cur = Color3.new(cur.r, cur.g, cur.b) else cur = s.default end
                end
                addColorPicker(sec, s.name, cur, s.key)
            elseif s.type == "text" then
                addTextBox(sec, s.name, s.placeholder, s.key)
            elseif s.type == "keybind" then
                addKeybind(sec, s.name, cur or s.default or "None", s.key)
            elseif s.type == "button" then
                addActionButton(sec, s.name, s.key)
            end
        end
    end
    CUQYPUQYState.BuildMainPage = function()
        local columns = { LeftColumn, RightColumn }
        for index, titles in ipairs(LAYOUT) do
            for _, title in ipairs(titles) do
                local g = MainSpecs.groups[title]
                if g and #g.items > 0 then renderGroup(columns[index], g) end
            end
        end
    end

    local function onBlockError(tag)
        return function(e) warn("[CUQYPUQY] Main tab (" .. tag .. ") error: " .. tostring(e)) end
    end

    xpcall(function()
    -- Moonwalk (V1 logic only; toggle is simply named "Moonwalk").
    local MoonwalkSection = CreateSection("Main", "MOONWALK", false)
    local MW = {
        On = false, Spam = 35, Intensity = 30, Float = nil,
        Keybind = tostring(ConfigCore.takePending("Main / Moonwalk Keybind", "B") or "B"),
    }

    setConn("cuqy_Moonwalk", RunService.RenderStepped:Connect(function()
        if not MW.On then return end
        local c = LocalPlayer.Character
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        local hrp = c and c:FindFirstChild("HumanoidRootPart")
        local cam = workspace.CurrentCamera
        if not hum or not hrp or not cam or hum.Health <= 0 then return end
        local st = c:GetAttribute("State")
        if st == "Downed" or st == "Dead" then return end

        if hum.AutoRotate ~= false then hum.AutoRotate = false end
        local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
        local unit = Vector3.new(look.X, 0, look.Z)
        if unit.Magnitude > 0.001 then unit = unit.Unit end
        local unit2 = Vector3.new(right.X, 0, right.Z)
        if unit2.Magnitude > 0.001 then unit2 = unit2.Unit end
        local sw = math.sin(tick() * MW.Spam)
        local face = CFrame.Angles(0, math.rad(MW.Intensity * sw), 0) * unit
        hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + face)
        hum:Move(-unit * 1.2 + unit2 * (sw * 1.05), false)
    end))

    local function label() return MW.On and "MOONWALK ON" or "MOONWALK OFF" end
    local function setMoonwalk(v)
        MW.On = v == true
        if not MW.On then
            local c = LocalPlayer.Character
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            if hum then hum.AutoRotate = true end
        end
        if MW.Float then MW.Float.SetText(label()) end
    end
    local function toggleMoonwalk()
        MainSetToggle("Moonwalk", not MW.On)
    end
    local function setFloat(on)
        if MW.Float then MW.Float.Destroy(); MW.Float = nil end
        if on then
            MW.Float = MakeFloat("cuqyMoonwalkButton", label(), UDim2.new(0.85, 0, 0.45, 0), toggleMoonwalk)
        end
    end

    setConn("cuqy_MoonwalkKey", UserInputService.InputBegan:Connect(function(input, gp)
        if gp or ConfigCore.CapturingKeybind or not UserInputService.KeyboardEnabled or UserInputService.TouchEnabled then return end
        if MW.Keybind ~= "None" and input.KeyCode.Name == MW.Keybind then toggleMoonwalk() end
    end))

    CreateToggle(MoonwalkSection, "Moonwalk", false, setMoonwalk)
    if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
        CUQYPUQYState.CreateKeybind(MoonwalkSection, "Moonwalk Keybind", "B", function(value)
            MW.Keybind = tostring(value or "None")
        end)
    end
    CreateToggle(MoonwalkSection, "Show Floating Button", false, setFloat)
    CreateSlider(MoonwalkSection, "Spam Speed", 1, 50, 35, "", function(v) MW.Spam = tonumber(v) or 35 end)
    CreateSlider(MoonwalkSection, "Intensity", 1, 60, 30, "", function(v) MW.Intensity = tonumber(v) or 30 end)
    end, onBlockError("moonwalk"))

    xpcall(function()
-- Auto Run: PC keeps LeftShift held; mobile toggles the in-game sprint button while moving.
do
    local MovementSection = CreateSection("Main", "MOVEMENT", false)
    local AutoRunPCEnabled, AutoRunMobileEnabled = false, false
    local AutoRunPCThread, AutoRunMobileThread
    local AutoRunVIM = game:GetService("VirtualInputManager")
    local AutoRunGuiService = game:GetService("GuiService")

    local function AutoRunPCStart()
        if AutoRunPCThread then return end
        AutoRunPCThread = task.spawn(function()
            while AutoRunPCEnabled do
                pcall(function()
                    AutoRunVIM:SendKeyEvent(true, Enum.KeyCode.LeftShift, false, LocalPlayer:GetMouse())
                end)
                task.wait(0.1)
            end
            pcall(function()
                AutoRunVIM:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, LocalPlayer:GetMouse())
            end)
            AutoRunPCThread = nil
        end)
    end
    local function AutoRunPCStop()
        AutoRunPCEnabled = false
        if AutoRunPCThread then task.cancel(AutoRunPCThread); AutoRunPCThread = nil end
        pcall(function() AutoRunVIM:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, LocalPlayer:GetMouse()) end)
    end
    local function AutoRunMobilePress()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local mob = pg and pg:FindFirstChild("Survivor-mob")
        local controls = mob and mob:FindFirstChild("Controls")
        local sprint = controls and controls:FindFirstChild("sprint")
        if not sprint then return false end
        local btn = sprint:IsA("GuiButton") and sprint or sprint:FindFirstChildWhichIsA("GuiButton", true)
        if not btn then return false end
        pcall(function()
            if type(firesignal) == "function" then
                firesignal(btn.MouseButton1Click)
                firesignal(btn.MouseButton1Down)
                task.wait(0.04)
                firesignal(btn.MouseButton1Up)
            else
                local pos, size = btn.AbsolutePosition, btn.AbsoluteSize
                local inset = AutoRunGuiService:GetGuiInset()
                local id = 9901
                AutoRunVIM:SendTouchEvent(id, 0, pos.X + size.X/2 + inset.X, pos.Y + size.Y/2 + inset.Y)
                task.wait(0.04)
                AutoRunVIM:SendTouchEvent(id, 2, pos.X + size.X/2 + inset.X, pos.Y + size.Y/2 + inset.Y)
            end
        end)
        return true
    end
    local function AutoRunMobileStep()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        local moving = hum.MoveDirection.Magnitude > 0.12
        if root then
            local velocity = root.AssemblyLinearVelocity
            moving = moving or Vector3.new(velocity.X, 0, velocity.Z).Magnitude > 1.5
        end
        local crouching = char:GetAttribute("Crouching") == true or char:GetAttribute("Crouchingserver") == true
        local sprinting = char:GetAttribute("Sprinting") == true or char:GetAttribute("IsRunning") == true
        if crouching then
            if sprinting then AutoRunMobilePress() end
        elseif moving and not sprinting then
            AutoRunMobilePress()
        elseif not moving and sprinting then
            AutoRunMobilePress()
        end
    end
    local function AutoRunMobileStart()
        if AutoRunMobileThread then return end
        AutoRunMobileThread = task.spawn(function()
            while AutoRunMobileEnabled do
                pcall(AutoRunMobileStep)
                task.wait(0.12)
            end
            AutoRunMobileThread = nil
        end)
    end

    CreateToggle(MovementSection, "Auto Run [PC]", false, function(v)
        AutoRunPCEnabled = v
        if v then AutoRunPCStart() else AutoRunPCStop() end
    end)
    CreateToggle(MovementSection, "Auto Run [Mobile]", false, function(v)
        AutoRunMobileEnabled = v
        if v then AutoRunMobileStart() end
    end)

    setConn("cuqy_AutoRun_Respawn", LocalPlayer.CharacterAdded:Connect(function()
        task.wait(1)
        if AutoRunPCEnabled then AutoRunPCStart() end
        if AutoRunMobileEnabled then AutoRunMobileThread = nil; AutoRunMobileStart() end
    end))
end
    end, onBlockError("auto run"))

    xpcall(function()
    local JerkSection = CreateSection("Main", "JERK OFF", false)
    CreateToggle(JerkSection, "Jerk Off Tool", false, function(v)
        local api = _G.CUQYPUQY_JerkTool
        if api then api.SetEnabled(v) end
    end)
    end, onBlockError("jerk off"))

    xpcall(function()
        -- All camera controls live in the same section so the cards cannot overlap.
        local VisualCamera = CreateSection(VisualTab, "FIELD OF VIEW", false)
        local ST = { On = false, Amount = 0.67 }
        local CS = { On = false, Level = 3, Focus = nil }
        local cameraFovState = {
            CustomEnabled = false,
            CustomValue = 70,
            OriginalByCamera = setmetatable({}, { __mode = "k" }),
            LastCamera = nil,
            LastAppliedFov = nil,
            ExternalZoomUntil = 0,
        }
        local povState = {
            Enabled = false,
            Distance = math.clamp(tonumber(LocalPlayer.CameraMaxZoomDistance) or 14, 5, 128),
            OriginalMaxZoom = nil,
        }

        local function restorePOV()
            if povState.OriginalMaxZoom == nil then return end
            pcall(function() LocalPlayer.CameraMaxZoomDistance = povState.OriginalMaxZoom end)
            povState.OriginalMaxZoom = nil
        end
        local function setPOV(enabled)
            povState.Enabled = enabled == true
            if not povState.Enabled then
                restorePOV()
                return
            end
            if povState.OriginalMaxZoom == nil then
                povState.OriginalMaxZoom = LocalPlayer.CameraMaxZoomDistance
            end
            -- Change only the allowed zoom range; never force the camera position or mode.
            pcall(function()
                LocalPlayer.CameraMaxZoomDistance = math.max(LocalPlayer.CameraMinZoomDistance, povState.Distance)
            end)
        end
        local function setPOVDistance(value)
            povState.Distance = math.clamp(tonumber(value) or 14, 5, 128)
            if povState.Enabled then
                pcall(function()
                    LocalPlayer.CameraMaxZoomDistance = math.max(LocalPlayer.CameraMinZoomDistance, povState.Distance)
                end)
            end
        end

        local cameraRightMouseHeld = false
        setConn("cuqy_CameraRightMouseDown", UserInputService.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton2 then cameraRightMouseHeld = true end
        end))
        setConn("cuqy_CameraRightMouseUp", UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton2 then cameraRightMouseHeld = false end
        end))
        setConn("cuqy_CameraFocusReleased", UserInputService.WindowFocusReleased:Connect(function()
            cameraRightMouseHeld = false
        end))

        local function skillCheckVisible()
            for _, guiName in ipairs({ "SkillCheckPromptGui", "SkillCheckPromptGui-con" }) do
                local root = PGui2:FindFirstChild(guiName, true)
                local check = root and root:FindFirstChild("Check", true)
                if check and check.Visible then return true end
            end
            return false
        end
        local function cuqyCameraWriteBlocked(cam)
            if not cam or cam.CameraType == Enum.CameraType.Scriptable then return true end
            if UserInputService:GetFocusedTextBox() or skillCheckVisible() or cameraRightMouseHeld then return true end
            local ok, held = pcall(function()
                return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
            end)
            return ok and held == true
        end

        CreateToggle(VisualCamera, "Custom FOV", false, function(enabled)
            cameraFovState.CustomEnabled = enabled == true
        end)
        CreateSlider(VisualCamera, "FOV", 40, 120, 70, " deg", function(value)
            cameraFovState.CustomValue = math.clamp(tonumber(value) or 70, 40, 120)
        end)
        CreateToggle(VisualCamera, "POV Changer", false, setPOV)
        CreateSlider(VisualCamera, "POV Distance", 5, 128,
            math.clamp(tonumber(LocalPlayer.CameraMaxZoomDistance) or 14, 5, 128), " studs", setPOVDistance)
        CreateToggle(VisualCamera, "Camera Stretch", false, function(value) ST.On = value == true end)
        CreateSlider(VisualCamera, "Stretch", 40, 100, 67, " %", function(value)
            ST.Amount = math.clamp((tonumber(value) or 67) / 100, 0.4, 1)
        end)
        CreateToggle(VisualCamera, "Camera Stiffness", false, function(value)
            CS.On = value == true
            CS.Focus = nil
        end)
        CreateSlider(VisualCamera, "Stiffness", 1, 10, 3, "", function(value)
            CS.Level = math.clamp(tonumber(value) or 3, 1, 10)
        end)

        -- POV uses Roblox's normal zoom controls; do not force camera CFrame.
        pcall(function() RunService:UnbindFromRenderStep("cuqy_CameraControls") end)
        RunService:BindToRenderStep("cuqy_CameraControls", Enum.RenderPriority.Last.Value + 2, function()
            local cam = workspace.CurrentCamera
            if not cam then return end
            if cameraFovState.LastCamera ~= cam then
                cameraFovState.LastCamera = cam
                cameraFovState.LastAppliedFov = nil
                cameraFovState.ExternalZoomUntil = 0
            elseif cameraFovState.LastAppliedFov
                and math.abs(cam.FieldOfView - cameraFovState.LastAppliedFov) > 1.5 then
                cameraFovState.ExternalZoomUntil = os.clock() + 0.35
            end

            local active = cameraFovState.CustomEnabled or ST.On
            if not active then
                if not cuqyCameraWriteBlocked(cam) then
                    for savedCamera, originalFov in pairs(cameraFovState.OriginalByCamera) do
                        pcall(function() savedCamera.FieldOfView = originalFov end)
                        cameraFovState.OriginalByCamera[savedCamera] = nil
                    end
                    cameraFovState.LastAppliedFov = nil
                end
                return
            end
            if cuqyCameraWriteBlocked(cam) or os.clock() < cameraFovState.ExternalZoomUntil then return end
            if cameraFovState.OriginalByCamera[cam] == nil then
                cameraFovState.OriginalByCamera[cam] = cam.FieldOfView
            end
            local baseFov = cameraFovState.CustomEnabled and cameraFovState.CustomValue or cameraFovState.OriginalByCamera[cam]
            local targetFov = baseFov
            if ST.On then
                local ratio = math.clamp(ST.Amount, 0.4, 1)
                targetFov = math.deg(2 * math.atan(math.tan(math.rad(targetFov) / 2) / ratio))
            end
            targetFov = math.clamp(targetFov, 40, 120)
            if math.abs(cam.FieldOfView - targetFov) > 0.05 then cam.FieldOfView = targetFov end
            cameraFovState.LastAppliedFov = targetFov
        end)

        -- Stiffness remains active, but yields to the game's skillcheck camera and resets its lag state.
        pcall(function() RunService:UnbindFromRenderStep("cuqy_CameraStiffness") end)
        local function stepStiffness(dt)
            if not CS.On then CS.Focus = nil; return end
            local cam = workspace.CurrentCamera
            if not cam or cuqyCameraWriteBlocked(cam) then CS.Focus = nil; return end
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not hum or not root or hum.Health <= 0 then CS.Focus = nil; return end
            local focus = root.Position
            if not CS.Focus or (CS.Focus - focus).Magnitude > 20 then CS.Focus = focus; return end
            local tau = 0.04 + (CS.Level ^ 1.6) * 0.03
            local alpha = 1 - math.exp(-dt / tau)
            local smooth = CS.Focus:Lerp(focus, alpha)
            local lag = focus - smooth
            if lag.Magnitude > 10 then smooth = focus - lag.Unit * 10 end
            CS.Focus = smooth
            local current = cam.CFrame
            local offset = current.Position - focus
            cam.CFrame = CFrame.new(smooth + offset) * (current - current.Position)
        end
        RunService:BindToRenderStep("cuqy_CameraStiffness", Enum.RenderPriority.Last.Value, stepStiffness)
    end, onBlockError("camera settings"))

    xpcall(function()
-- Crosshair overlay with compact controls, styled to match CUQYPUQY.
xpcall(function()
    local Crosshair = { Enabled = false, Style = "Dot", Size = 8, Thickness = 2, OffsetX = 0, OffsetY = 0, Color = Color3.fromRGB(255, 255, 255), Gui = nil, Parts = {} }
    local function clearCrosshair()
        if Crosshair.Gui then pcall(function() Crosshair.Gui:Destroy() end) end
        Crosshair.Gui = nil
        Crosshair.Parts = {}
    end
    local function makeCrosshair()
        clearCrosshair()
        if not Crosshair.Enabled then return end
        local gui = Instance.new("ScreenGui")
        gui.Name = "cuqyCrosshairUI"
        gui.IgnoreGuiInset = true
        gui.ResetOnSpawn = false
        gui.DisplayOrder = 999
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.Parent = CoreGui
        Crosshair.Gui = gui
        local function frame(size, position)
            local f = Instance.new("Frame")
            f.BorderSizePixel = 0
            f.BackgroundColor3 = Crosshair.Color
            f.AnchorPoint = Vector2.new(0.5, 0.5)
            f.Size = size
            f.Position = position
            f.ZIndex = 999
            f.Parent = gui
            table.insert(Crosshair.Parts, f)
            return f
        end
        local center = UDim2.new(0.5, Crosshair.OffsetX, 0.5, Crosshair.OffsetY)
        if Crosshair.Style == "Plus" then
            frame(UDim2.fromOffset(Crosshair.Size * 2, Crosshair.Thickness), center)
            frame(UDim2.fromOffset(Crosshair.Thickness, Crosshair.Size * 2), center)
        elseif Crosshair.Style == "Circle" then
            local f = frame(UDim2.fromOffset(Crosshair.Size * 2, Crosshair.Size * 2), center)
            f.BackgroundTransparency = 1
            local stroke = Instance.new("UIStroke")
            stroke.Color = Crosshair.Color
            stroke.Thickness = Crosshair.Thickness
            stroke.Parent = f
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(1, 0)
            corner.Parent = f
        else
            local f = frame(UDim2.fromOffset(Crosshair.Size, Crosshair.Size), center)
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(1, 0)
            corner.Parent = f
        end
    end
    local function refreshCrosshair()
        if not Crosshair.Enabled then clearCrosshair(); return end
        makeCrosshair()
    end
    local CrosshairSection = CreateSection(VisualTab, "CROSSHAIR", false)
    CreateToggle(CrosshairSection, "Enable Crosshair", false, function(v)
        Crosshair.Enabled = v
        refreshCrosshair()
    end)
    CUQYPUQYState.CreateDropdown(CrosshairSection, "Crosshair Style", {"Dot", "Plus", "Circle"}, "Dot", function(v)
        Crosshair.Style = v
        refreshCrosshair()
    end)
    CreateSlider(CrosshairSection, "Crosshair Size", 2, 30, 8, " px", function(v)
        Crosshair.Size = tonumber(v) or 8
        refreshCrosshair()
    end)
    CreateSlider(CrosshairSection, "Crosshair Thickness", 1, 8, 2, " px", function(v)
        Crosshair.Thickness = tonumber(v) or 2
        refreshCrosshair()
    end)
    CreateSlider(CrosshairSection, "Crosshair Offset X", -300, 300, 0, " px", function(v)
        Crosshair.OffsetX = tonumber(v) or 0
        refreshCrosshair()
    end)
    CreateSlider(CrosshairSection, "Crosshair Offset Y", -300, 300, 0, " px", function(v)
        Crosshair.OffsetY = tonumber(v) or 0
        refreshCrosshair()
    end)
    CreateColorPicker(CrosshairSection, "Crosshair Color", Crosshair.Color, function(c)
        Crosshair.Color = c
        refreshCrosshair()
    end)
    setConn("cuqy_CrosshairCleanup", LocalPlayer.CharacterAdded:Connect(function()
        task.delay(0.5, function() if Crosshair.Enabled then refreshCrosshair() end end)
    end))
end, function(e) logQuiet("[CUQYPUQY] crosshair error: " .. tostring(e)) end)
    end, onBlockError("crosshair"))

    xpcall(function()
xpcall(function()
    -- Streamer Mode: sembunyikan nama pemain (nama di atas kepala, leaderboard, chat, ESP, dan info akun di hub).
    local StarterGui = game:GetService("StarterGui")
    CUQYPUQYState.Streamer = false
    CUQYPUQYState.PlrName = function(p)
        if CUQYPUQYState.Streamer then return CUQYPUQY_IsKiller(p) and "Killer" or "CUQYPUQY" end
        return (p.DisplayName ~= "" and p.DisplayName) or p.Name
    end

    local SM = { Hum = {}, Conns = {}, Core = {}, HudConns = {}, Gen = 0 }
    local LOGO = UI.logoAsset or "rbxassetid://134541569123256"

    local function escapePat(str) return (string.gsub(str, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

    -- Teks yang memuat nama / display name pemain diganti "CUQYPUQY"; gambar yang memuat UserId pemain
    -- (foto profil) diganti logo cuqy. Berjalan lewat event sehingga langsung ikut saat game memperbaruinya.
    local function hookInst(inst)
        if UI.gui and inst:IsDescendantOf(UI.gui) then return end
        if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
            local function apply()
                if not CUQYPUQYState.Streamer then return end
                local text = inst.Text
                if text == "" then return end
                local new = text
                for _, pl in ipairs(Players:GetPlayers()) do
                    for _, nm in ipairs({ pl.Name, pl.DisplayName }) do
                        if #nm >= 3 and string.find(new, nm, 1, true) then
                            if inst:GetAttribute("cuqyOrigText") == nil then inst:SetAttribute("cuqyOrigText", text) end
                            new = string.gsub(new, escapePat(nm), "CUQYPUQY")
                        end
                    end
                end
                if new ~= text then inst.Text = new end
            end
            apply()
            SM.HudConns[#SM.HudConns + 1] = inst:GetPropertyChangedSignal("Text"):Connect(apply)
        elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
            local function apply()
                if not CUQYPUQYState.Streamer then return end
                local img = inst.Image
                if img == "" or img == LOGO then return end
                local low = string.lower(img)
                local hit = string.find(low, "headshot", 1, true) or string.find(low, "type=avatar", 1, true)
                if not hit then
                    for _, pl in ipairs(Players:GetPlayers()) do
                        if string.find(img, tostring(pl.UserId), 1, true) then hit = true; break end
                    end
                end
                if hit then
                    if inst:GetAttribute("cuqyOrigImage") == nil then
                        inst:SetAttribute("cuqyOrigImage", img)
                    end
                    inst.Image = LOGO
                    inst.ImageRectSize = Vector2.new(0, 0)
                    inst.ImageRectOffset = Vector2.new(0, 0)
                end
            end
            apply()
            SM.HudConns[#SM.HudConns + 1] = inst:GetPropertyChangedSignal("Image"):Connect(apply)
        end
    end

    local function startHud(myGen)
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        SM.HudConns[#SM.HudConns + 1] = pg.DescendantAdded:Connect(function(inst)
            task.defer(function() if CUQYPUQYState.Streamer then pcall(hookInst, inst) end end)
        end)
        local list = pg:GetDescendants()
        for i, inst in ipairs(list) do
            if not CUQYPUQYState.Streamer or SM.Gen ~= myGen then return end
            pcall(hookInst, inst)
            if i % 200 == 0 then task.wait() end
        end
    end

    local function stopHud()
        for _, c in ipairs(SM.HudConns) do pcall(function() c:Disconnect() end) end
        SM.HudConns = {}
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        for _, inst in ipairs(pg:GetDescendants()) do
            pcall(function()
                local ot = inst:GetAttribute("cuqyOrigText")
                if ot ~= nil then inst.Text = ot; inst:SetAttribute("cuqyOrigText", nil) end
                local oi = inst:GetAttribute("cuqyOrigImage")
                if oi ~= nil then inst.Image = oi; inst:SetAttribute("cuqyOrigImage", nil) end
            end)
        end
    end

    local CORE = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat }

    local function hideOverhead(char)
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        if SM.Hum[hum] == nil then SM.Hum[hum] = hum.DisplayDistanceType end
        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    end
    local function hookPlayer(plr)
        if plr.Character then pcall(hideOverhead, plr.Character) end
        SM.Conns[#SM.Conns + 1] = plr.CharacterAdded:Connect(function(c)
            task.wait(0.3)
            if CUQYPUQYState.Streamer then pcall(hideOverhead, c) end
        end)
    end

    local function setOn(v)
        CUQYPUQYState.Streamer = v
        SM.Gen = SM.Gen + 1
        if v then
            task.spawn(startHud, SM.Gen)
            for _, t in ipairs(CORE) do
                local ok, cur = pcall(function() return StarterGui:GetCoreGuiEnabled(t) end)
                if ok and SM.Core[t] == nil then SM.Core[t] = cur end
                pcall(function() StarterGui:SetCoreGuiEnabled(t, false) end)
            end
            for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end
            SM.Conns[#SM.Conns + 1] = Players.PlayerAdded:Connect(hookPlayer)
        else
            for _, c in ipairs(SM.Conns) do pcall(function() c:Disconnect() end) end
            SM.Conns = {}
            for hum, orig in pairs(SM.Hum) do pcall(function() hum.DisplayDistanceType = orig end) end
            SM.Hum = {}
            for t, orig in pairs(SM.Core) do pcall(function() StarterGui:SetCoreGuiEnabled(t, orig) end) end
            SM.Core = {}
            stopHud()
        end
        if UI.setStreamer then pcall(UI.setStreamer, v) end
    end

    local StreamSection = CreateSection(VisualTab, "STREAMER MODE", false)
    CreateToggle(StreamSection, "Streamer Mode", false, function(v) setOn(v) end)
end, function(e) logQuiet("[CUQYPUQY] streamer mode error: " .. tostring(e)) end)
    end, onBlockError("streamer mode"))

    xpcall(function()
local VisualLighting = CreateSection(VisualTab, "LIGHTING", false)
-- Remove stale post-processing instances left by older CUQYPUQY RTX/Graphics builds.
for _, oldEffectName in ipairs({
    "CUQYPUQY_RTX_Color", "CUQYPUQY_RTX_Bloom", "CUQYPUQY_RTX_SunRays", "CUQYPUQY_RTX_Atmosphere",
    "CUQYPUQY_GraphicsColor", "CUQYPUQY_GraphicsBloom", "CUQYPUQY_GraphicsSunRays", "CUQYPUQY_GraphicsSoftFocus",
}) do
    local oldEffect = Lighting:FindFirstChild(oldEffectName)
    if oldEffect then pcall(function() oldEffect:Destroy() end) end
end
local CUQYPUQY_Visual = { Fullbright = false, NoFog = false,
    WhiteAmbient = false, AmbientColor = Color3.fromRGB(255, 255, 255), Brightness = 2, Exposure = 0 }
CreateSlider(VisualLighting, "Fullbright Brightness", 0, 10, 2, "", function(value)
    CUQYPUQY_Visual.Brightness = math.clamp(tonumber(value) or 2, 0, 10)
end, 1)
local originalLighting = {}
local function captureOriginalLighting()
    originalLighting = {
        Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
        FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd,
        GlobalShadows = Lighting.GlobalShadows,
        OutdoorAmbient = Lighting.OutdoorAmbient, Ambient = Lighting.Ambient,
        ExposureCompensation = Lighting.ExposureCompensation,
        ColorShift_Top = Lighting.ColorShift_Top, ColorShift_Bottom = Lighting.ColorShift_Bottom,
        FogColor = Lighting.FogColor,
        EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
        EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
    }
end
captureOriginalLighting()

CreateToggle(VisualLighting, "Fullbright", false, function(state) CUQYPUQY_Visual.Fullbright = state end)

-- POTATO MODE: client-side map optimization with reversible property snapshots.
do
    local potatoEnabled = false
    local potatoOriginals = setmetatable({}, { __mode = "k" })
    local potatoConnections = {}
    local potatoGeneration = 0
    local terrainOriginals = nil

    local function potatoSaveAndSet(instance, property, value)
        local saved = potatoOriginals[instance]
        if not saved then
            saved = {}
            potatoOriginals[instance] = saved
        end
        if saved[property] == nil then
            local ok, original = pcall(function() return instance[property] end)
            if not ok then return end
            saved[property] = original
        end
        pcall(function() instance[property] = value end)
    end

    local function potatoIsCharacterPart(instance)
        local ancestor = instance
        while ancestor and ancestor ~= workspace do
            if ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid") then
                return true
            end
            ancestor = ancestor.Parent
        end
        return false
    end

    local function potatoApply(instance)
        if not potatoEnabled or not instance then return end
        if potatoIsCharacterPart(instance) then return end

        -- Reduce expensive map materials, reflections, shadows and texture rendering.
        if instance:IsA("BasePart") then
            potatoSaveAndSet(instance, "Material", Enum.Material.Plastic)
            potatoSaveAndSet(instance, "Reflectance", 0)
            potatoSaveAndSet(instance, "CastShadow", false)
            if instance:IsA("MeshPart") then
                potatoSaveAndSet(instance, "TextureID", "")
            end
        elseif instance:IsA("Decal") or instance:IsA("Texture") then
            potatoSaveAndSet(instance, "Transparency", 1)
        elseif instance:IsA("SpecialMesh") then
            potatoSaveAndSet(instance, "TextureId", "")
        elseif instance:IsA("SurfaceAppearance") then
            potatoSaveAndSet(instance, "ColorMap", "")
            potatoSaveAndSet(instance, "MetalnessMap", "")
            potatoSaveAndSet(instance, "NormalMap", "")
            potatoSaveAndSet(instance, "RoughnessMap", "")
        elseif instance:IsA("ParticleEmitter") or instance:IsA("Trail") or instance:IsA("Beam")
            or instance:IsA("Fire") or instance:IsA("Smoke") or instance:IsA("Sparkles")
            or instance:IsA("Highlight") then
            potatoSaveAndSet(instance, "Enabled", false)
        elseif instance:IsA("PointLight") or instance:IsA("SpotLight") or instance:IsA("SurfaceLight") then
            potatoSaveAndSet(instance, "Shadows", false)
        elseif instance:IsA("PostEffect") then
            potatoSaveAndSet(instance, "Enabled", false)
        elseif instance:IsA("Atmosphere") then
            potatoSaveAndSet(instance, "Density", 0)
            potatoSaveAndSet(instance, "Haze", 0)
            potatoSaveAndSet(instance, "Glare", 0)
        elseif instance:IsA("Clouds") then
            potatoSaveAndSet(instance, "Cover", 0)
            potatoSaveAndSet(instance, "Density", 0)
        end
    end

    local function potatoDisconnectListeners()
        for _, connection in ipairs(potatoConnections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(potatoConnections)
    end

    local function potatoRestore()
        potatoDisconnectListeners()
        -- Restore even if an instance is temporarily unparented; property writes are protected.
        for instance, properties in pairs(potatoOriginals) do
            for property, original in pairs(properties) do
                pcall(function() instance[property] = original end)
            end
            potatoOriginals[instance] = nil
        end
        if terrainOriginals then
            local terrain = terrainOriginals.Instance
            if terrain then
                pcall(function() terrain.Decoration = terrainOriginals.Decoration end)
                pcall(function() terrain.WaterWaveSize = terrainOriginals.WaterWaveSize end)
                pcall(function() terrain.WaterWaveSpeed = terrainOriginals.WaterWaveSpeed end)
            end
            terrainOriginals = nil
        end
    end

    local function potatoScan(container, generation)
        task.spawn(function()
            local descendants = container:GetDescendants()
            for index, instance in ipairs(descendants) do
                if not potatoEnabled or generation ~= potatoGeneration then return end
                potatoApply(instance)
                -- Spread work over frames to avoid a large one-frame hitch on big maps.
                if index % 220 == 0 then task.wait() end
            end
        end)
    end

    local function setPotatoMode(enabled)
        enabled = enabled == true
        if potatoEnabled == enabled then return end
        potatoEnabled = enabled
        potatoGeneration = potatoGeneration + 1
        local generation = potatoGeneration

        -- Always clear old listeners before starting another pass (including repeated ON).
        potatoDisconnectListeners()
        if not potatoEnabled then
            potatoRestore()
            return
        end

        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            local okDecoration, decoration = pcall(function() return terrain.Decoration end)
            local okWaveSize, waveSize = pcall(function() return terrain.WaterWaveSize end)
            local okWaveSpeed, waveSpeed = pcall(function() return terrain.WaterWaveSpeed end)
            terrainOriginals = {
                Instance = terrain,
                Decoration = okDecoration and decoration or nil,
                WaterWaveSize = okWaveSize and waveSize or nil,
                WaterWaveSpeed = okWaveSpeed and waveSpeed or nil,
            }
            pcall(function() terrain.Decoration = false end)
            pcall(function() terrain.WaterWaveSize = 0 end)
            pcall(function() terrain.WaterWaveSpeed = 0 end)
        end

        -- Watch both world and Lighting so streamed-in/newly-created map content is optimized too.
        table.insert(potatoConnections, workspace.DescendantAdded:Connect(function(instance)
            if potatoEnabled then task.defer(potatoApply, instance) end
        end))
        table.insert(potatoConnections, Lighting.DescendantAdded:Connect(function(instance)
            if potatoEnabled then task.defer(potatoApply, instance) end
        end))

        potatoScan(workspace, generation)
        potatoScan(Lighting, generation)
    end

    CreateToggle(VisualLighting, "Potato Mode", false, setPotatoMode)
end

local cleanSkyPrevious = nil
CreateToggle(VisualLighting, "Clean Sky", false, function(state)
    if state then
        cleanSkyPrevious = {
            Fullbright = CUQYPUQY_Visual.Fullbright,
            NoFog = CUQYPUQY_Visual.NoFog,
        }
        CUQYPUQY_Visual.Fullbright = true
        CUQYPUQY_Visual.NoFog = true
    else
        if cleanSkyPrevious then
            CUQYPUQY_Visual.Fullbright = cleanSkyPrevious.Fullbright
            CUQYPUQY_Visual.NoFog = cleanSkyPrevious.NoFog
            cleanSkyPrevious = nil
        else
            CUQYPUQY_Visual.Fullbright = false
            CUQYPUQY_Visual.NoFog = false
        end
    end
end)
CreateToggle(VisualLighting, "No Fog", false, function(state) CUQYPUQY_Visual.NoFog = state end)
do
local CUQYPUQY_VisOrig = setmetatable({}, { __mode = "k" })
local CUQYPUQY_VisSig = ""
local function CUQYPUQY_VisSaveEffect(v)
    if CUQYPUQY_VisOrig[v] then return end
    local o = {}
    if v:IsA("Atmosphere") then
        o = { Density = v.Density, Offset = v.Offset, Glare = v.Glare, Haze = v.Haze }
    elseif v:IsA("BlurEffect") then
        o = { Size = v.Size, Enabled = v.Enabled }
    elseif v:IsA("ColorCorrectionEffect") or v:IsA("SunRaysEffect") or v:IsA("BloomEffect") then
        o = { Enabled = v.Enabled }
    elseif v:IsA("Clouds") then
        o = { Cover = v.Cover, Density = v.Density, Color = v.Color }
    end
    CUQYPUQY_VisOrig[v] = o
end
local function CUQYPUQY_VisRestore()
    for k, v in pairs(originalLighting) do pcall(function() Lighting[k] = v end) end
    for obj, o in pairs(CUQYPUQY_VisOrig) do
        if obj.Parent then
            pcall(function() for k, v in pairs(o) do obj[k] = v end end)
        end
        CUQYPUQY_VisOrig[obj] = nil
    end
end
local visScan = 0

setConn("CUQYPUQY_VisualLoop", RunService.Heartbeat:Connect(function()
    local active = CUQYPUQY_Visual.Fullbright or CUQYPUQY_Visual.NoFog
    local sig = (CUQYPUQY_Visual.Fullbright and "F" or "-") .. (CUQYPUQY_Visual.NoFog and "G" or "-")
    if sig ~= CUQYPUQY_VisSig then
        local wasActive = CUQYPUQY_VisSig ~= "" and CUQYPUQY_VisSig ~= "--"
        if wasActive then CUQYPUQY_VisRestore() end
        if active then captureOriginalLighting() end
        CUQYPUQY_VisSig = sig
    end
    if not active then return end

    if CUQYPUQY_Visual.Fullbright then
        Lighting.Brightness = math.clamp(math.max(tonumber(CUQYPUQY_Visual.Brightness) or 2, 2), 2, 10)
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
        Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
        Lighting.Ambient = Color3.fromRGB(200, 200, 200)
        Lighting.ExposureCompensation = math.max(originalLighting.ExposureCompensation or 0, 0.5)
    end
    if CUQYPUQY_Visual.NoFog or CUQYPUQY_Visual.Fullbright then
        Lighting.FogStart = 0; Lighting.FogEnd = 100000
    end
    -- Pemindaian efek cukup 4x per detik (hemat FPS).
    local nowV = os.clock()
    if nowV - visScan < 0.25 then return end
    visScan = nowV

    for _, v in ipairs(Lighting:GetChildren()) do
        if v:IsA("Atmosphere") or v:IsA("BlurEffect") or v:IsA("ColorCorrectionEffect")
            or v:IsA("SunRaysEffect") or v:IsA("BloomEffect") then
            CUQYPUQY_VisSaveEffect(v)
            if CUQYPUQY_Visual.Fullbright then
                if v:IsA("Atmosphere") then
                    v.Density = 0; v.Offset = 0; v.Glare = 0; v.Haze = 0
                elseif v:IsA("BlurEffect") then v.Size = 0
                elseif v:IsA("ColorCorrectionEffect") or v:IsA("SunRaysEffect") then v.Enabled = false end
            end
            if CUQYPUQY_Visual.NoFog and v:IsA("Atmosphere") then v.Density = 0 end
        end
    end

    -- Clouds live under Workspace.Terrain, not Lighting.
    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        for _, cloud in ipairs(terrain:GetChildren()) do
            if cloud:IsA("Clouds") then
                CUQYPUQY_VisSaveEffect(cloud)
                if CUQYPUQY_Visual.Fullbright then
                    cloud.Cover = 0
                    cloud.Density = 0
                end
            end
        end
    end
end))
end
    end, onBlockError("lighting"))

    xpcall(function()
xpcall(function()
    local Lighting = game:GetService("Lighting")
    local genv = (getgenv and getgenv()) or _G
    local ORIGINAL = {
        Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
        FogStart = Lighting.FogStart, FogColor = Lighting.FogColor, OutdoorAmbient = Lighting.OutdoorAmbient,
        Ambient = Lighting.Ambient, ExposureCompensation = Lighting.ExposureCompensation,
        ColorShift_Top = Lighting.ColorShift_Top, ColorShift_Bottom = Lighting.ColorShift_Bottom,
        EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale, EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
        GlobalShadows = Lighting.GlobalShadows,
    }
    local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
    local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

    local PRESETS = {
        ["Default"] = {},
        ["Christmas (Snow)"] = {
            Lighting = { FogColor = Color3.fromRGB(150, 180, 220), FogEnd = 200, ClockTime = 8, OutdoorAmbient = Color3.fromRGB(100, 120, 150) },
            Atmosphere = { Density = 0.5, Color = Color3.fromRGB(180, 200, 220), Decay = Color3.fromRGB(150, 180, 220), Haze = 5, Glare = 0 },
            Particle = { Texture = SPARK, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)), Size = NumberSequence.new(1.5), Rate = 150, Speed = NumberRange.new(15, 25), Lifetime = NumberRange.new(4, 6), EmissionDirection = Enum.NormalId.Bottom, RotSpeed = NumberRange.new(-45, 45) },
        },
        ["Heavy Rain (Storm)"] = {
            Lighting = { FogColor = Color3.fromRGB(50, 50, 60), FogEnd = 150, OutdoorAmbient = Color3.fromRGB(40, 40, 50), Brightness = 0.2, ClockTime = 12 },
            CC = { TintColor = Color3.fromRGB(150, 150, 180), Saturation = -0.5 },
            Particle = { Texture = SPARK, AnchorSize = Vector3.new(260, 1, 260), CameraOffset = Vector3.new(0, 38, -18), Squash = NumberSequence.new(16), Color = ColorSequence.new(Color3.fromRGB(235, 245, 255)), Size = NumberSequence.new(1.25), Rate = 2600, Speed = NumberRange.new(110, 145), Lifetime = NumberRange.new(0.85, 1.25), EmissionDirection = Enum.NormalId.Bottom, Transparency = NumberSequence.new(0), Acceleration = Vector3.new(-18, -75, 0), SpreadAngle = Vector2.new(3, 3), LightEmission = 1 },
        },
        ["Autumn (Musim Gugur)"] = {
            Lighting = { FogColor = Color3.fromRGB(200, 150, 80), FogEnd = 500, OutdoorAmbient = Color3.fromRGB(180, 140, 70), ClockTime = 16.5 },
            CC = { TintColor = Color3.fromRGB(255, 220, 180), Saturation = 0.2 },
            Particle = { Texture = SPARK, AnchorSize = Vector3.new(210, 1, 210), CameraOffset = Vector3.new(0, 28, -16), Squash = NumberSequence.new(3.2), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 190, 45)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(235, 95, 20)), ColorSequenceKeypoint.new(1, Color3.fromRGB(135, 45, 10)) }), Size = NumberSequence.new(2.05), Rate = 360, Speed = NumberRange.new(8, 15), Lifetime = NumberRange.new(6, 10), EmissionDirection = Enum.NormalId.Bottom, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-220, 220), Transparency = NumberSequence.new(0), Acceleration = Vector3.new(18, -8, 6), SpreadAngle = Vector2.new(38, 38), LightEmission = 0.6 },
        },
        ["Cherry Blossom (Sakura)"] = {
            Lighting = { FogColor = Color3.fromRGB(255, 200, 220), FogEnd = 600, OutdoorAmbient = Color3.fromRGB(255, 180, 200), ClockTime = 9 },
            CC = { TintColor = Color3.fromRGB(255, 230, 240), Saturation = 0.3 },
            Particle = { Texture = SPARK, AnchorSize = Vector3.new(160, 1, 160), CameraOffset = Vector3.new(0, 25, -18), Squash = NumberSequence.new(1.2), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 235)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 165, 205)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 120, 180)) }), Size = NumberSequence.new(1.25), Rate = 190, Speed = NumberRange.new(5, 10), Lifetime = NumberRange.new(7, 10), EmissionDirection = Enum.NormalId.Bottom, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-170, 170), Transparency = NumberSequence.new(0), Acceleration = Vector3.new(14, -5, 5), SpreadAngle = Vector2.new(32, 32), LightEmission = 0.55 },
        },
        ["Sunset (Golden Hour)"] = {
            Lighting = { FogColor = Color3.fromRGB(255, 120, 50), FogEnd = 1200, OutdoorAmbient = Color3.fromRGB(200, 100, 50), ClockTime = 17.5, Brightness = 1.5 },
            CC = { TintColor = Color3.fromRGB(255, 200, 150), Saturation = 0.4 },
        },
        ["Blood Moon (Spooky)"] = {
            Lighting = { FogColor = Color3.fromRGB(150, 10, 10), FogEnd = 500, OutdoorAmbient = Color3.fromRGB(80, 0, 0), ClockTime = 0, Brightness = 0.3 },
            CC = { TintColor = Color3.fromRGB(255, 50, 50), Saturation = 0.5 },
            Atmosphere = { Density = 0.35, Color = Color3.fromRGB(125, 125, 125), Decay = Color3.fromRGB(100, 0, 0), Haze = 5, Glare = 0 },
        },
        ["Toxic Wasteland"] = {
            Lighting = { FogColor = Color3.fromRGB(80, 150, 50), FogEnd = 250, OutdoorAmbient = Color3.fromRGB(50, 120, 40), ClockTime = 12, Brightness = 1 },
            CC = { TintColor = Color3.fromRGB(150, 255, 150), Saturation = 0.3 },
            Particle = { Texture = SPARK, Color = ColorSequence.new(Color3.fromRGB(100, 255, 50)), Size = NumberSequence.new(0.8), Rate = 200, Speed = NumberRange.new(50, 60), Lifetime = NumberRange.new(2, 3), EmissionDirection = Enum.NormalId.Bottom, Transparency = NumberSequence.new(0.5) },
        },
        ["Vaporwave (Synthwave)"] = {
            Lighting = { FogColor = Color3.fromRGB(200, 50, 255), FogEnd = 500, OutdoorAmbient = Color3.fromRGB(150, 0, 200), ClockTime = 20, Brightness = 1 },
            CC = { TintColor = Color3.fromRGB(255, 100, 255), Saturation = 0.5 },
        },
        ["Midnight (Pitch Black)"] = {
            Lighting = { FogColor = Color3.fromRGB(0, 0, 0), FogEnd = 100, OutdoorAmbient = Color3.fromRGB(0, 0, 0), Brightness = 0, ClockTime = 0 },
            CC = { TintColor = Color3.fromRGB(50, 50, 50), Saturation = -0.8 },
        },

        ["DBD (Misty Night)"] = {
            Lighting = {
                FogColor = Color3.fromRGB(70, 82, 100), FogStart = 5, FogEnd = 190,
                OutdoorAmbient = Color3.fromRGB(80, 92, 112), Ambient = Color3.fromRGB(62, 72, 90),
                Brightness = 0.95, ClockTime = 3.5, ExposureCompensation = 0.05,
                ColorShift_Top = Color3.fromRGB(70, 95, 140), ColorShift_Bottom = Color3.fromRGB(25, 32, 46),
                EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.3, GlobalShadows = true,
            },
            Atmosphere = { Density = 0.66, Offset = 0.2, Color = Color3.fromRGB(100, 114, 135), Decay = Color3.fromRGB(50, 60, 80), Haze = 6.5, Glare = 0 },
            CC = { TintColor = Color3.fromRGB(215, 225, 240), Saturation = -0.2, Brightness = 0.03 },
            Bloom = { Intensity = 0.3, Size = 24, Threshold = 1.1 },
            DOF = { FarIntensity = 0.2, FocusDistance = 55, InFocusRadius = 45, NearIntensity = 0 },
            Particle = { Texture = SMOKE, AnchorSize = Vector3.new(260, 1, 260), CameraOffset = Vector3.new(0, 9, -6), Color = ColorSequence.new(Color3.fromRGB(170, 185, 205)), Size = NumberSequence.new(20), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.74), NumberSequenceKeypoint.new(0.75, 0.78), NumberSequenceKeypoint.new(1, 1) }), Rate = 60, Speed = NumberRange.new(2, 5), Lifetime = NumberRange.new(10, 14), EmissionDirection = Enum.NormalId.Front, Acceleration = Vector3.new(3, 0, 1), SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-8, 8), LightEmission = 0 },
            Extra = {
                { Texture = SPARK, Color = ColorSequence.new(Color3.fromRGB(190, 205, 225)), Size = NumberSequence.new(0.2), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.5), NumberSequenceKeypoint.new(0.8, 0.6), NumberSequenceKeypoint.new(1, 1) }), Rate = 28, Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(6, 10), EmissionDirection = Enum.NormalId.Front, Acceleration = Vector3.new(1.5, 0.6, 1), SpreadAngle = Vector2.new(180, 180), LightEmission = 0.4 },
            },
        },
    }
    local ORDER = {
        "Default", "Christmas (Snow)", "Heavy Rain (Storm)", "Autumn (Musim Gugur)", "Cherry Blossom (Sakura)",
        "Sunset (Golden Hour)", "Blood Moon (Spooky)", "Toxic Wasteland", "Vaporwave (Synthwave)",
        "Midnight (Pitch Black)", "DBD (Misty Night)",
    }

    local function addEmitter(anchor, name, props)
        local pe = Instance.new("ParticleEmitter")
        pe.Name = name
        pe.Enabled = true
        pe.EmissionDirection = Enum.NormalId.Bottom
        pe.LockedToPart = false
        pe.ZOffset = 2
        pe.LightEmission = 0.25
        pe.SpreadAngle = Vector2.new(10, 10)
        pcall(function() pe.Shape = Enum.ParticleEmitterShape.Box end)
        pcall(function() pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume end)
        for k, v in pairs(props) do
            if k ~= "AnchorSize" and k ~= "CameraOffset" then pcall(function() pe[k] = v end) end
        end
        pe.Parent = anchor
        return pe
    end

    local function clearWeather()
        for _, nm in ipairs({ "cuqyWeatherCC", "cuqyWeatherAtmosphere", "cuqyWeatherBloom", "cuqyWeatherDOF" }) do
            local o = Lighting:FindFirstChild(nm)
            if o then o:Destroy() end
        end
        local a = genv.cuqyWeatherAnchor
        if a and a.Parent then a:Destroy() end
        genv.cuqyWeatherAnchor = nil
    end

    local function applyWeather(themeName)
        clearWeather()
        local theme = PRESETS[themeName] or PRESETS["Default"]
        if theme.Atmosphere then
            local atm = Instance.new("Atmosphere")
            atm.Name = "cuqyWeatherAtmosphere"
            for k, v in pairs(theme.Atmosphere) do pcall(function() atm[k] = v end) end
            atm.Parent = Lighting
        end
        if theme.CC then
            local cc = Instance.new("ColorCorrectionEffect")
            cc.Name = "cuqyWeatherCC"
            for k, v in pairs(theme.CC) do pcall(function() cc[k] = v end) end
            cc.Parent = Lighting
        end
        if theme.Bloom then
            local bl = Instance.new("BloomEffect")
            bl.Name = "cuqyWeatherBloom"
            for k, v in pairs(theme.Bloom) do pcall(function() bl[k] = v end) end
            bl.Parent = Lighting
        end
        if theme.DOF then
            local df = Instance.new("DepthOfFieldEffect")
            df.Name = "cuqyWeatherDOF"
            for k, v in pairs(theme.DOF) do pcall(function() df[k] = v end) end
            df.Parent = Lighting
        end
        if theme.Lighting then
            for k, v in pairs(ORIGINAL) do pcall(function() Lighting[k] = v end) end
            for k, v in pairs(theme.Lighting) do pcall(function() Lighting[k] = v end) end
        else
            for k, v in pairs(ORIGINAL) do pcall(function() Lighting[k] = v end) end
        end
        if theme.Particle then
            local P = theme.Particle
            local anchor = Instance.new("Part")
            anchor.Name = "cuqyWeatherAnchor"
            anchor.Transparency = 1
            anchor.CanCollide = false
            anchor.CanQuery = false
            anchor.CanTouch = false
            anchor.Anchored = true
            anchor.Size = P.AnchorSize or Vector3.new(120, 1, 120)
            anchor:SetAttribute("OffX", P.CameraOffset and P.CameraOffset.X or 0)
            anchor:SetAttribute("OffY", P.CameraOffset and P.CameraOffset.Y or 30)
            anchor:SetAttribute("OffZ", P.CameraOffset and P.CameraOffset.Z or 0)
            addEmitter(anchor, "cuqyWeatherEmitter", P)
            if theme.Extra then
                for i, ex in ipairs(theme.Extra) do addEmitter(anchor, "cuqyExtra" .. i, ex) end
            end
            if themeName == "Heavy Rain (Storm)" then
                addEmitter(anchor, "cuqyRainNear", { Texture = SPARK, Color = ColorSequence.new(Color3.fromRGB(230, 240, 255)), Transparency = NumberSequence.new(0), Size = NumberSequence.new(1.65), Squash = NumberSequence.new(20), Rate = 1800, Speed = NumberRange.new(70, 95), Lifetime = NumberRange.new(0.75, 1.05), Acceleration = Vector3.new(-24, -90, 0), SpreadAngle = Vector2.new(2, 2), ZOffset = 6, LightEmission = 1 })
                addEmitter(anchor, "cuqyRainSheet", { Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(170, 195, 225)), Transparency = NumberSequence.new(0.45), Size = NumberSequence.new(3.2), Squash = NumberSequence.new(7), Rate = 650, Speed = NumberRange.new(45, 65), Lifetime = NumberRange.new(1.0, 1.5), Acceleration = Vector3.new(-14, -55, 0), SpreadAngle = Vector2.new(8, 8), ZOffset = 3, LightEmission = 0.35 })
            elseif themeName == "Autumn (Musim Gugur)" then
                addEmitter(anchor, "cuqyBigLeaves", { Texture = SPARK, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 205, 55)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(230, 95, 25)), ColorSequenceKeypoint.new(0.7, Color3.fromRGB(165, 65, 20)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 40, 8)) }), Transparency = NumberSequence.new(0), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.4), NumberSequenceKeypoint.new(0.5, 3.1), NumberSequenceKeypoint.new(1, 1.8) }), Squash = NumberSequence.new(4.5), Rate = 150, Speed = NumberRange.new(5, 10), Lifetime = NumberRange.new(8, 12), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-280, 280), Acceleration = Vector3.new(24, -5, 10), SpreadAngle = Vector2.new(45, 45), ZOffset = 5, LightEmission = 0.65 })
            end
            anchor.Parent = workspace
            genv.cuqyWeatherAnchor = anchor
        end
    end

    setConn("cuqy_WeatherAnchor", RunService.RenderStepped:Connect(function()
        local anchor = genv.cuqyWeatherAnchor
        local cam = workspace.CurrentCamera
        if not anchor or not anchor.Parent or not cam then return end
        local off = Vector3.new(anchor:GetAttribute("OffX") or 0, anchor:GetAttribute("OffY") or 30, anchor:GetAttribute("OffZ") or 0)
        anchor.CFrame = CFrame.new(cam.CFrame.Position + cam.CFrame.RightVector * off.X + Vector3.new(0, off.Y, 0) + cam.CFrame.LookVector * math.abs(off.Z))
    end))

    local function startcuqySkyChanger()
        -- Sky Changer module integrated and styled for CUQYPUQY.
        local Players = game:GetService("Players")
        local HttpService = game:GetService("HttpService")
        local UserInputService = game:GetService("UserInputService")
        local RunService = game:GetService("RunService")
        local Lighting = game:GetService("Lighting")
        local CoreGui = game:GetService("CoreGui")
        
        local player = Players.LocalPlayer
        local playerGui = player:WaitForChild("PlayerGui")
        
        local GlobalConnections = {}
        
        local C_BG = Color3.fromRGB(9, 9, 15)
        local C_BG_LIGHT = Color3.fromRGB(17, 12, 28)
        local C_BG_ITEM = Color3.fromRGB(20, 16, 32)
        local C_NEON_CYAN = Color3.fromRGB(90, 145, 255)
        local C_TEXT = Color3.fromRGB(240, 240, 240)
        local C_STROKE = Color3.fromRGB(105, 65, 155)
        
        local guiName = "SkyChangerUI"
        if getgenv().RemoveSkyChanger then 
            pcall(getgenv().RemoveSkyChanger) 
        end
        
        -- Menggunakan CoreGui jika tersedia (lebih aman dari respawn/reset), jika tidak fallback ke PlayerGui
        local targetGuiParent = pcall(function() return CoreGui.Name end) and CoreGui or playerGui
        
        local studioGui = Instance.new("ScreenGui")
        studioGui.Name = guiName
        studioGui.ResetOnSpawn = false -- Memastikan GUI tidak hilang saat karakter mati/respawn
        studioGui.Parent = targetGuiParent
        
        local preMinSize = UDim2.new(0, 260, 0, 280) 
        local minSize = UDim2.new(0, 150, 0, 32) 
        
        local mainFrame = Instance.new("Frame", studioGui)
        mainFrame.Size = preMinSize
        mainFrame.AnchorPoint = Vector2.new(0.5, 0) 
        mainFrame.Position = UDim2.new(0.5, 0, 0.2, 0)
        mainFrame.BackgroundColor3 = Color3.new(1, 1, 1) 
        mainFrame.BorderSizePixel = 0
        mainFrame.ClipsDescendants = true
        
        local mainGradient = Instance.new("UIGradient", mainFrame)
        mainGradient.Color = ColorSequence.new{
            ColorSequenceKeypoint.new(0, C_BG),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 25, 30))
        }
        mainGradient.Rotation = 90
        
        local mainCorner = Instance.new("UICorner", mainFrame)
        mainCorner.CornerRadius = UDim.new(0, 8)
        
        local mainStroke = Instance.new("UIStroke", mainFrame)
        mainStroke.Color = C_STROKE
        mainStroke.Thickness = 1.2
        mainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        
        local header = Instance.new("Frame", mainFrame)
        header.Size = UDim2.new(1, 0, 0, 32)
        header.BackgroundTransparency = 1 
        header.BorderSizePixel = 0
        
        local title = Instance.new("TextLabel", header)
        title.Size = UDim2.new(1, -30, 1, 0)
        title.Position = UDim2.new(0, 15, 0, 0)
        title.BackgroundTransparency = 1
        title.Text = "CUQYPUQY Sky Changer"
        title.TextColor3 = C_TEXT
        title.Font = Enum.Font.GothamBold
        title.TextSize = 12
        title.TextXAlignment = Enum.TextXAlignment.Center
        
        local minimizeBtn = Instance.new("TextButton", header)
        minimizeBtn.Size = UDim2.new(0, 32, 0, 32)
        minimizeBtn.Position = UDim2.new(1, -32, 0, 0)
        minimizeBtn.BackgroundTransparency = 1
        minimizeBtn.Text = "▬"
        minimizeBtn.TextColor3 = C_TEXT
        minimizeBtn.Font = Enum.Font.GothamBold
        minimizeBtn.TextSize = 14
        
        local searchFrame = Instance.new("Frame", mainFrame)
        local gridArea = Instance.new("ScrollingFrame", mainFrame)
        local loadingLabel = Instance.new("TextLabel", mainFrame)
        local ResizeHandle = Instance.new("TextButton", mainFrame)
        
        local isMinimized = false
        minimizeBtn.MouseButton1Click:Connect(function()
            isMinimized = not isMinimized
            if isMinimized then
                mainFrame.Size = minSize
                mainCorner.CornerRadius = UDim.new(1, 0) 
                searchFrame.Visible = false
                gridArea.Visible = false
                ResizeHandle.Visible = false
            else
                mainFrame.Size = preMinSize
                mainCorner.CornerRadius = UDim.new(0, 8)
                searchFrame.Visible = true
                gridArea.Visible = true
                ResizeHandle.Visible = true
            end
        end)
        
        local dragging, dragInput, dragStart, startPos
        header.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = mainFrame.Position
            end
        end)
        
        table.insert(GlobalConnections, UserInputService.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                dragInput = input
            end
        end))
        
        table.insert(GlobalConnections, RunService.RenderStepped:Connect(function()
            if dragging and dragInput then
                local delta = dragInput.Position - dragStart
                mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end))
        
        table.insert(GlobalConnections, UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))
        
        ResizeHandle.Size = UDim2.new(0, 16, 0, 16)
        ResizeHandle.Position = UDim2.new(1, -16, 1, -16)
        ResizeHandle.BackgroundTransparency = 1
        ResizeHandle.Text = "↘"
        ResizeHandle.TextColor3 = Color3.fromRGB(120, 120, 120)
        ResizeHandle.Font = Enum.Font.GothamBold
        ResizeHandle.TextSize = 12
        ResizeHandle.ZIndex = 20
        
        local resizing = false
        local resizeStartPos, startSize
        ResizeHandle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                resizing = true
                resizeStartPos = input.Position
                startSize = mainFrame.AbsoluteSize
            end
        end)
        
        table.insert(GlobalConnections, UserInputService.InputChanged:Connect(function(input)
            if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                if not isMinimized then
                    local delta = input.Position - resizeStartPos
                    local newWidth = math.clamp(startSize.X + (delta.X * 2), 220, 450)
                    local newHeight = math.clamp(startSize.Y + delta.Y, 250, 550)
                    
                    mainFrame.Size = UDim2.new(0, newWidth, 0, newHeight)
                    preMinSize = mainFrame.Size 
                end
            end
        end))
        
        table.insert(GlobalConnections, UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                resizing = false
            end
        end))
        
        searchFrame.Size = UDim2.new(1, -20, 0, 30)
        searchFrame.Position = UDim2.new(0, 10, 0, 40)
        searchFrame.BackgroundColor3 = C_BG_LIGHT
        Instance.new("UICorner", searchFrame).CornerRadius = UDim.new(0, 6)
        
        local searchStroke = Instance.new("UIStroke", searchFrame)
        searchStroke.Color = Color3.fromRGB(70, 70, 80)
        searchStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        
        local searchBox = Instance.new("TextBox", searchFrame)
        searchBox.Size = UDim2.new(1, -40, 1, 0)
        searchBox.Position = UDim2.new(0, 10, 0, 0)
        searchBox.BackgroundTransparency = 1
        searchBox.TextColor3 = C_TEXT
        searchBox.PlaceholderText = "Search sky..."
        searchBox.PlaceholderColor3 = Color3.fromRGB(150, 150, 160)
        searchBox.Text = "sky"
        searchBox.TextSize = 11
        searchBox.Font = Enum.Font.GothamMedium
        searchBox.TextXAlignment = Enum.TextXAlignment.Left
        searchBox.ClearTextOnFocus = false
        
        local searchBtn = Instance.new("TextButton", searchFrame)
        searchBtn.Size = UDim2.new(0, 30, 1, 0)
        searchBtn.Position = UDim2.new(1, -30, 0, 0)
        searchBtn.BackgroundTransparency = 1
        searchBtn.Text = "🔍"
        searchBtn.TextColor3 = C_NEON_CYAN
        
        loadingLabel.Size = UDim2.new(1, 0, 0, 20)
        loadingLabel.Position = UDim2.new(0, 0, 0, 75)
        loadingLabel.BackgroundTransparency = 1
        loadingLabel.Text = "Searching..."
        loadingLabel.TextColor3 = C_NEON_CYAN
        loadingLabel.Font = Enum.Font.Gotham
        loadingLabel.TextSize = 10
        loadingLabel.Visible = false
        
        task.spawn(function()
            while true do
                if loadingLabel.Visible then
                    loadingLabel.TextTransparency = 0.3; task.wait(0.4)
                    loadingLabel.TextTransparency = 0.8; task.wait(0.4)
                else
                    task.wait(0.2)
                end
            end
        end)
        
        gridArea.Size = UDim2.new(1, -16, 1, -85)
        gridArea.Position = UDim2.new(0, 8, 0, 80)
        gridArea.BackgroundTransparency = 1
        gridArea.ScrollBarThickness = 2
        gridArea.ScrollBarImageColor3 = Color3.fromRGB(120, 120, 130)
        gridArea.CanvasSize = UDim2.new(0, 0, 0, 0)
        
        local gridLayout = Instance.new("UIGridLayout", gridArea)
        gridLayout.CellSize = UDim2.new(0, 56, 0, 70)
        gridLayout.CellPadding = UDim2.new(0, 5, 0, 5)
        
        local function getAssetInfo(assetId)
            local success, response = pcall(function()
                if type(request) == "function" then
                    return request({Url = "https://economy.roblox.com/v2/assets/" .. assetId .. "/details", Method = "GET"}).Body
                else
                    return game:HttpGet("https://economy.roblox.com/v2/assets/" .. assetId .. "/details")
                end
            end)
            if success and response then
                local data = HttpService:JSONDecode(response)
                if data and data.Name then
                    return {id = assetId, name = data.Name, icon = assetId}
                end
            end
            return nil
        end
        
        local function shuffleTable(t)
            for i = #t, 2, -1 do
                local j = math.random(i)
                t[i], t[j] = t[j], t[i]
            end
        end
        
        local function fetchModels(keyword)
            local url = "https://apis.roblox.com/toolbox-service/v1/marketplace/10?limit=30&keyword=" .. HttpService:UrlEncode(keyword)
            local success, response = pcall(function()
                if type(request) == "function" then
                    return request({Url = url, Method = "GET"}).Body
                else
                    return game:HttpGet(url)
                end
            end)
            
            if success and response then
                local decoded = HttpService:JSONDecode(response)
                if decoded and decoded.data then
                    local allItems = {}
                    for _, item in ipairs(decoded.data) do
                        if item.id then table.insert(allItems, item) end
                    end
                    
                    shuffleTable(allItems)
                    
                    local res = {}
                    local validCount = 0
                    for i = 1, #allItems do
                        if validCount >= 10 then break end
                        local info = getAssetInfo(allItems[i].id)
                        if info then 
                            table.insert(res, info)
                            validCount = validCount + 1
                        end
                    end
                    return res
                end
            end
            return nil
        end
        
        local function displayGrid(items)
            for _, v in ipairs(gridArea:GetChildren()) do if v:IsA("TextButton") then v:Destroy() end end
            if not items then return end
            
            for _, item in ipairs(items) do
                local btn = Instance.new("TextButton", gridArea)
                btn.BackgroundColor3 = C_BG_ITEM; btn.Text = ""
                Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
                
                local btnStroke = Instance.new("UIStroke", btn)
                btnStroke.Color = Color3.fromRGB(80, 80, 90)
                btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                
                local thumb = Instance.new("ImageLabel", btn)
                thumb.Size = UDim2.new(1, -6, 0, 45); thumb.Position = UDim2.new(0, 3, 0, 3)
                thumb.Image = "rbxthumb://type=Asset&id=" .. item.id .. "&w=150&h=150"
                thumb.BackgroundTransparency = 1
                Instance.new("UICorner", thumb).CornerRadius = UDim.new(0, 4)
        
                local txt = Instance.new("TextLabel", btn)
                txt.Size = UDim2.new(1, -4, 0, 18); txt.Position = UDim2.new(0, 2, 1, -20)
                txt.Text = item.name; txt.TextColor3 = C_TEXT; txt.TextSize = 8
                txt.Font = Enum.Font.GothamMedium
                txt.BackgroundTransparency = 1; txt.TextWrapped = true
        
                btn.MouseButton1Click:Connect(function()
                    pcall(function()
                        local btnTextCache = txt.Text
                        txt.Text = "..."
                        txt.TextColor3 = C_NEON_CYAN
                        
                        task.spawn(function()
                            local success, result = pcall(function()
                                return game:GetObjects("rbxassetid://" .. item.id)
                            end)
                            
                            if success and result and #result > 0 then
                                local downloadedAsset = result[1]
                                
                                -- FUNGSI BARU: Menghapus Sky dari Lighting & workspace.Map
                                local function clearOldSkies()
                                    -- 1. Hapus Sky bawaan yang ada di Lighting
                                    for _, child in pairs(Lighting:GetChildren()) do
                                        if child:IsA("Sky") then child:Destroy() end
                                    end
                                    
                                    -- 2. Hapus semua Sky yang ada di dalam Map (seperti di gambar 14124.jpg)
                                    local mapFolder = workspace:FindFirstChild("Map")
                                    if mapFolder then
                                        for _, desc in pairs(mapFolder:GetDescendants()) do
                                            if desc:IsA("Sky") then
                                                desc:Destroy()
                                            end
                                        end
                                    end
                                end
                                
                                if downloadedAsset:IsA("Sky") then
                                    clearOldSkies()
                                    downloadedAsset.Parent = Lighting
                                else
                                    local skyObject = downloadedAsset:FindFirstChildOfClass("Sky", true)
                                    if skyObject then
                                        clearOldSkies()
                                        skyObject.Parent = Lighting
                                    end
                                end
                            end
                            
                            txt.Text = btnTextCache
                            txt.TextColor3 = C_TEXT
                        end)
                    end)
                end)
            end
            gridArea.CanvasSize = UDim2.new(0, 0, 0, gridLayout.AbsoluteContentSize.Y + 10)
        end
        
        local function doSearch()
            local query = searchBox.Text
            if query == "" then return end
            
            loadingLabel.Visible = true
            gridArea.Visible = false
            
            task.spawn(function()
                local res = fetchModels(query)
                displayGrid(res)
                
                loadingLabel.Visible = false
                gridArea.Visible = true
            end)
        end
        
        searchBtn.MouseButton1Click:Connect(doSearch)
        searchBox.FocusLost:Connect(function(enterPressed)
            if enterPressed then doSearch() end
        end)
        
        task.spawn(doSearch)
        
        getgenv().RemoveSkyChanger = function()
            for _, connection in pairs(GlobalConnections) do
                if connection.Disconnect then
                    connection:Disconnect()
                end
            end
            GlobalConnections = {}
            
            if studioGui then
                studioGui:Destroy()
            end
            
            getgenv().RemoveSkyChanger = nil
        end
    end

    local selected = "Default"
    local WeatherSection = CreateSection(VisualTab, "WEATHER & SKY", false)
    CUQYPUQYState.CreateDropdown(WeatherSection, "Theme", ORDER, "Default", function(v)
        selected = v
        applyWeather(v)
    end)

    local DbdSection = CreateSection(VisualTab, "DBD SKY", false)
    CreateToggle(DbdSection, "DBD Sky Effect", false, function(v)
        if v then
            applyWeather("DBD (Misty Night)")
        else
            applyWeather(selected == "DBD (Misty Night)" and "Default" or selected)
        end
    end)
    local cuqySkyChangerEnabled = false
    CreateToggle(DbdSection, "Sky Changer", false, function(v)
        cuqySkyChangerEnabled = v == true
        if cuqySkyChangerEnabled then
            local ok, err = pcall(startcuqySkyChanger)
            if not ok then
                cuqySkyChangerEnabled = false
                if getgenv().RemoveSkyChanger then pcall(getgenv().RemoveSkyChanger) end
                logQuiet("[CUQYPUQY] CUQYPUQY Sky Changer error: " .. tostring(err))
            end
        elseif getgenv().RemoveSkyChanger then
            pcall(getgenv().RemoveSkyChanger)
        end
    end)
end, function(e) logQuiet("[CUQYPUQY] weather error: " .. tostring(e)) end)
    end, onBlockError("weather"))

    xpcall(function()
xpcall(function()
    -- Remove Tree & Grass: sembunyikan pohon, rumput, semak, dan dedaunan hanya di sisi lokal (bisa dikembalikan).
    local TG = {
        On = false, Saved = {}, Conn = nil, Gen = 0,
        Terrain = workspace:FindFirstChildOfClass("Terrain"), TerrainOrig = nil,
    }
    local PATTERNS = {
        "%f[%a]trees?%f[%A]", "%f[%a]grass", "%f[%a]bush", "%f[%a]shrub", "%f[%a]foliage",
        "%f[%a]leaf", "%f[%a]leaves", "%f[%a]weeds?%f[%A]", "%f[%a]fern", "%f[%a]plants?%f[%A]",
        "%f[%a]trunk", "%f[%a]branch", "%f[%a]stump", "%f[%a]pine", "%f[%a]oak", "%f[%a]birch",
        "%f[%a]spruce", "%f[%a]palm", "%f[%a]bamboo", "%f[%a]hedge", "%f[%a]vines?%f[%A]",
        "%f[%a]flowers?%f[%A]", "%f[%a]reeds?%f[%A]", "%f[%a]cypress", "%f[%a]willow",
        "%f[%a]vegetation", "%f[%a]forest", "%f[%a]twig", "%f[%a]sapling",
    }
    -- Jangan sentuh objek gameplay.
    local EXCLUDE = { "generator", "pallet", "hook", "gate", "window", "vault", "exit", "chest", "locker", "door",
        "rock", "stone", "boulder", "crate", "barrel", "box", "brick", "wall", "fence" }

    local function matches(name, list)
        local n = string.lower(name)
        for _, pat in ipairs(list) do
            if string.find(n, pat) then return true end
        end
        return false
    end

    -- Model dianggap pohon kalau namanya cocok atau ada anak (daun/batang) yang namanya cocok.
    -- Dengan begitu batang yang namanya tidak mengandung kata "tree" ikut hilang bersama daunnya.
    local modelCache = setmetatable({}, { __mode = "k" })
    local function treeModel(m)
        local c = modelCache[m]
        if c == true then return true end
        if c and os.clock() < c then return false end -- hasil "bukan pohon" disimpan 3 detik saja
        local res = false
        if matches(m.Name, PATTERNS) then
            res = true
        else
            local okSize, ext = pcall(function() return m:GetExtentsSize() end)
            if okSize and ext.Magnitude < 150 then
                local kids = m:GetChildren()
                for i = 1, math.min(#kids, 80) do
                    local kid = kids[i]
                    if matches(kid.Name, PATTERNS) or (kid:IsA("BasePart") and kid.Material == Enum.Material.LeafyGrass) then
                        res = true
                        break
                    end
                end
            end
        end
        modelCache[m] = res and true or (os.clock() + 3)
        return res
    end

    -- Cek nama objek dan induknya (maks 6 tingkat) sampai workspace.
    local function isFoliage(inst)
        local hit = false
        local cur, depth = inst, 0
        while cur and cur ~= workspace and depth < 10 do
            if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") then return false end
            if cur:IsA("Model") and treeModel(cur) then hit = true end
            local n = string.lower(cur.Name)
            for _, ex in ipairs(EXCLUDE) do
                if string.find(n, ex, 1, true) then return false end
            end
            if matches(cur.Name, PATTERNS) then hit = true end
            cur = cur.Parent
            depth = depth + 1
        end
        return hit
    end

    local function hide(inst)
        if TG.Saved[inst] then return end
        if inst:IsA("BasePart") and inst.Material == Enum.Material.Grass and not inst:IsA("Terrain") then
            -- Part berbahan rumput: ganti materialnya (bukan disembunyikan) supaya lantai tetap ada.
            TG.Saved[inst] = { kind = "mat", m = inst.Material }
            inst.Material = Enum.Material.Ground
            return
        end
        if inst:IsA("BasePart") then
            if not (isFoliage(inst) or inst.Material == Enum.Material.LeafyGrass) then return end
            TG.Saved[inst] = { kind = "part", t = inst.Transparency, cs = inst.CastShadow }
            inst.Transparency = 1
            inst.CastShadow = false
        elseif inst:IsA("Decal") or inst:IsA("Texture") then
            if not isFoliage(inst) then return end
            TG.Saved[inst] = { kind = "decal", t = inst.Transparency }
            inst.Transparency = 1
        elseif inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail") then
            if not isFoliage(inst) then return end
            TG.Saved[inst] = { kind = "fx", e = inst.Enabled }
            inst.Enabled = false
        end
    end

    local function restoreAll()
        for inst, o in pairs(TG.Saved) do
            pcall(function()
                if o.kind == "part" then
                    inst.Transparency = o.t
                    inst.CastShadow = o.cs
                elseif o.kind == "mat" then
                    inst.Material = o.m
                elseif o.kind == "decal" then
                    inst.Transparency = o.t
                elseif o.kind == "fx" then
                    inst.Enabled = o.e
                end
            end)
        end
        TG.Saved = {}
        if TG.Terrain and TG.TerrainOrig ~= nil then
            local okSet = pcall(function() TG.Terrain.Decoration = TG.TerrainOrig end)
            if not okSet and sethiddenproperty then pcall(sethiddenproperty, TG.Terrain, "Decoration", TG.TerrainOrig) end
        end
        TG.TerrainOrig = nil
    end

    local function setOn(v)
        TG.On = v
        TG.Gen = TG.Gen + 1
        local myGen = TG.Gen
        if v then
            -- Rumput terrain bawaan Roblox
            if TG.Terrain then
                local okGet, cur = pcall(function() return TG.Terrain.Decoration end)
                if not okGet and gethiddenproperty then
                    okGet, cur = pcall(gethiddenproperty, TG.Terrain, "Decoration")
                end
                if TG.TerrainOrig == nil and okGet then TG.TerrainOrig = cur end
                local okSet = pcall(function() TG.Terrain.Decoration = false end)
                if not okSet and sethiddenproperty then pcall(sethiddenproperty, TG.Terrain, "Decoration", false) end
            end
            -- Objek baru yang muncul saat map dimuat
            if not TG.Conn then
                TG.Conn = workspace.DescendantAdded:Connect(function(inst)
                    if TG.On then pcall(hide, inst) end
                end)
            end
            -- Pindai objek yang sudah ada, bertahap supaya tidak lag.
            task.spawn(function()
                local list = workspace:GetDescendants()
                for i, inst in ipairs(list) do
                    if not TG.On or TG.Gen ~= myGen then return end
                    pcall(hide, inst)
                    if i % 150 == 0 then task.wait() end
                end
            end)
        else
            if TG.Conn then TG.Conn:Disconnect(); TG.Conn = nil end
            restoreAll()
        end
    end

    local TreeSection = CreateSection(VisualTab, "TREE & GRASS", false)
    CreateToggle(TreeSection, "Remove Tree & Grass", false, function(v) setOn(v) end)
    -- Alat bantu: arahkan layar ke pohon yang masih ada lalu tekan, info objeknya disalin ke clipboard.
    CreateButton(TreeSection, "Inspect Aimed Object", function()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { LocalPlayer.Character }
        local res = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 500, params)
        local inst = res and res.Instance
        if not inst then CUQYPUQY_Notify("Inspect", "Tidak ada objek di tengah layar", 3); return end
        local chain, cur = {}, inst
        for _ = 1, 6 do
            if not cur or cur == workspace then break end
            chain[#chain + 1] = cur.Name .. " (" .. cur.ClassName .. ")"
            cur = cur.Parent
        end
        local info = string.format("%s | Material=%s | Size=%.1f,%.1f,%.1f | Collide=%s | Chain: %s",
            inst.Name, tostring(inst.Material), inst.Size.X, inst.Size.Y, inst.Size.Z, tostring(inst.CanCollide),
            table.concat(chain, " < "))
        if setclipboard then pcall(setclipboard, info) end
        CUQYPUQY_Notify("Inspect", info, 8)
    end, true)
end, function(e) logQuiet("[CUQYPUQY] remove tree error: " .. tostring(e)) end)
    end, onBlockError("tree and grass"))

    xpcall(function()
xpcall(function()
    -- CUQYPUQY FAKE AVATAR — includes 15 avatar presets.
    local FakeAvatarSection = CreateSection(VisualTab, "FAKE AVATAR", false)
    local FakeAvatarEnabled = false
    local SelectedFakeAva = LocalPlayer.UserId
    local UsernameInput = ""
    local FakeAvatarPresets = {
        "Self Avatar", "xn1vyu", "nurblomst2013", "kino_yk", "nvratee",
        "Sakaryle", "Grouchy1400", "Kill_xsu", "Jahxure", "IIIlIIllIlIIIlII",
        "LordTherion", "xKami3D", "116vv", "444jamesss", "kiicaine",
        "fluvvvvy", "laikaa116", "d4vourz", "penyihirkoji", "itzSannz",
        "cinhsi", "ausenndipity", "GatoVeZ77", "y0urchocoo", "REZZ_MODEO",
        "Rev_Z6p", "4Dliii", "EDENinabobo", "farrooy", "judann_7",
        "ottawa4321", "kazeewww", "erxzha", "lakotree_Doang", "ybvarrr",
        "ba1mmms", "Anett_oooo",
    }
    local FakeAvatarUserIdCache = { ["Self Avatar"] = LocalPlayer.UserId }
    local function GetFakeAvatarUserId(name)
        if name == "Self Avatar" then return LocalPlayer.UserId end
        local cached = FakeAvatarUserIdCache[name]
        if cached then return cached end
        local userId = Players:GetUserIdFromNameAsync(name)
        FakeAvatarUserIdCache[name] = userId
        return userId
    end

    local function LoadAppearanceIntoChar(appearance, character, head)
        local items = appearance:GetChildren()
        local function applyMesh(obj)
            if obj:IsA("CharacterMesh") or obj:IsA("BodyColors") or obj:IsA("Shirt") or obj:IsA("Pants") then
                local existing = character:FindFirstChild(obj.Name)
                if existing and existing.ClassName == obj.ClassName then existing:Destroy() end
                obj:Clone().Parent = character
            end
        end
        for _, item in pairs(items) do
            if item:IsA("Folder") or item:IsA("Model") then
                for _, subItem in pairs(item:GetChildren()) do applyMesh(subItem) end
            else
                applyMesh(item)
            end
        end
        for _, item in pairs(items) do
            if item:IsA("SpecialMesh") and head then
                local targetMesh = head:FindFirstChildOfClass("SpecialMesh") or Instance.new("SpecialMesh", head)
                targetMesh.MeshType = Enum.MeshType.FileMesh
                targetMesh.MeshId = item.MeshId
                targetMesh.TextureId = item.TextureId
            elseif item:IsA("Decal") and item.Name == "face" and head then
                if head:FindFirstChild("face") then head.face:Destroy() end
                item:Clone().Parent = head
            end
        end
        for _, item in pairs(items) do
            if item:IsA("Accessory") then
                local clone = item:Clone()
                local handle = clone:FindFirstChild("Handle")
                if handle then
                    local att = handle:FindFirstChildOfClass("Attachment")
                    if att then
                        local targetAtt = character:FindFirstChild(att.Name, true)
                        if targetAtt then
                            local weld = Instance.new("Weld")
                            weld.Part0 = handle
                            weld.Part1 = targetAtt.Parent
                            weld.C0 = att.CFrame
                            weld.C1 = targetAtt.CFrame
                            weld.Parent = handle
                        end
                    end
                    handle.CanCollide = false
                    handle.Massless = true
                    clone.Parent = character
                else
                    clone:Destroy()
                end
            end
        end
    end

    local function ApplyFakeAvatar()
        local character = LocalPlayer.Character
        if not character or not SelectedFakeAva then return end
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not humanoid then return end
        local requestedUserId = SelectedFakeAva
        task.spawn(function()
            local success, appearance = pcall(function()
                return Players:GetCharacterAppearanceAsync(requestedUserId)
            end)
            if not success or not appearance then
                ShowToast("Fake Avatar", "Gagal load data avatar!")
                return
            end
            if LocalPlayer.Character ~= character then return end
            for _, obj in pairs(character:GetChildren()) do
                if obj:IsA("Accessory") or obj:IsA("Shirt") or obj:IsA("Pants")
                    or obj:IsA("BodyColors") or obj:IsA("CharacterMesh") or obj:IsA("ShirtGraphic") then
                    obj:Destroy()
                end
            end
            local head = character:FindFirstChild("Head")
            if head then
                for _, hObj in pairs(head:GetChildren()) do
                    if hObj:IsA("SpecialMesh") or hObj:IsA("Decal") then hObj:Destroy() end
                end
                local mesh = Instance.new("SpecialMesh", head)
                mesh.MeshType = Enum.MeshType.Head
                mesh.Scale = Vector3.new(1, 1, 1)
            end
            local scaleDefaults = { BodyDepthScale = 1, BodyHeightScale = 1, BodyWidthScale = 1, HeadScale = 1, BodyTypeScale = 0, BodyProportionScale = 0 }
            for scaleName, value in pairs(scaleDefaults) do
                local scale = humanoid:FindFirstChild(scaleName)
                if scale then scale.Value = value end
            end
            task.wait(0.1)
            LoadAppearanceIntoChar(appearance, character, head)
            pcall(function()
                local info = Players:GetCharacterAppearanceInfoAsync(requestedUserId)
                if head and info and info.assets then
                    for _, asset in pairs(info.assets) do
                        if asset.assetType and asset.assetType.name == "Face" then
                            if head:FindFirstChild("face") then head.face:Destroy() end
                            local face = Instance.new("Decal", head)
                            face.Name = "face"
                            face.Texture = "rbxassetid://" .. tostring(asset.id)
                            break
                        end
                    end
                end
            end)
            ShowToast("Fake Avatar", "Preset berhasil diterapkan")
        end)
    end

    local function resolveFakeAvatarName(name)
        if name == "Self Avatar" then
            SelectedFakeAva = LocalPlayer.UserId
            if FakeAvatarEnabled then ApplyFakeAvatar() end
            return
        end
        task.spawn(function()
            local ok, userId = pcall(function() return GetFakeAvatarUserId(name) end)
            if not ok or not userId then
                ShowToast("Fake Avatar", "Username tidak ditemukan: " .. tostring(name))
                return
            end
            SelectedFakeAva = userId
            if FakeAvatarEnabled then ApplyFakeAvatar() end
        end)
    end

    CUQYPUQYState.CreateDropdown(FakeAvatarSection, "Fake Avatar Preset", FakeAvatarPresets, "Self Avatar", function(option)
        local name = type(option) == "table" and option[1] or option
        if name then resolveFakeAvatarName(name) end
    end, function(name)
        return GetFakeAvatarUserId(name)
    end)
    CreateToggle(FakeAvatarSection, "Enable Fake Avatar", false, function(state)
        FakeAvatarEnabled = state
        if state then ApplyFakeAvatar() end
    end)
    CreateTextBox(FakeAvatarSection, "Fake Avatar Via Username", "username (tanpa @)", function(value)
        UsernameInput = tostring(value or ""):gsub("^@", "")
    end)
    CreateButton(FakeAvatarSection, "Apply From Username", function()
        if UsernameInput == "" then
            ShowToast("Fake Avatar", "Masukkan username dulu!")
            return
        end
        task.spawn(function()
            local ok, userId = pcall(function() return GetFakeAvatarUserId(UsernameInput) end)
            if not ok or not userId then
                ShowToast("Fake Avatar", "Username tidak ditemukan: " .. UsernameInput)
                return
            end
            SelectedFakeAva = userId
            FakeAvatarEnabled = true
            ApplyFakeAvatar()
            ShowToast("Fake Avatar", "Applied: @" .. UsernameInput)
        end)
    end, true)
    LocalPlayer.CharacterAdded:Connect(function()
        if FakeAvatarEnabled then task.wait(1); ApplyFakeAvatar() end
    end)
end, function(e) logQuiet("[CUQYPUQY] avatar copy error: " .. tostring(e)) end)
    end, onBlockError("fake avatar"))

    xpcall(function()
    local FakeAvatarProfileSection = CreateSection("Main", "FAKE AVATAR PROFILE", false)
    -- Profile spoofing: restore original text and attributes when the toggles are disabled.
    local TH_FakeNameEnabled = false
    local TH_FakeProfileEnabled = false
    local TH_FakeDisplayName = "CUQYPUQY"
    local TH_FakeLevel = tonumber(LocalPlayer:GetAttribute("Level")) or 1
    local TH_FakeGears = tonumber(LocalPlayer:GetAttribute("Gears")) or 0
    local TH_FakeScrews = tonumber(LocalPlayer:GetAttribute("Screws")) or 0
    local TH_ProfileOriginal = {
        Level = LocalPlayer:GetAttribute("Level"),
        Gears = LocalPlayer:GetAttribute("Gears"),
        Screws = LocalPlayer:GetAttribute("Screws"),
    }
    local TH_ProfileHasOriginal = {
        Level = TH_ProfileOriginal.Level ~= nil,
        Gears = TH_ProfileOriginal.Gears ~= nil,
        Screws = TH_ProfileOriginal.Screws ~= nil,
    }
    local TH_FakeNameConnections = {}
    local function TH_DisconnectFakeName()
        for _, connection in ipairs(TH_FakeNameConnections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(TH_FakeNameConnections)
    end
    local function TH_RestoreFakeNameText(root)
        if not root then return end
        for _, obj in ipairs(root:GetDescendants()) do
            if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                local original = obj:GetAttribute("CUQYPUQYOriginalText")
                if original ~= nil then
                    pcall(function()
                        obj.Text = tostring(original)
                        obj:SetAttribute("CUQYPUQYOriginalText", nil)
                    end)
                end
            end
        end
    end
    local function TH_ApplyFakeNameToObject(obj)
        if not TH_FakeNameEnabled or not obj then return end
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
            local textNow = obj.Text
            if obj:GetAttribute("CUQYPUQYOriginalText") == nil then
                obj:SetAttribute("CUQYPUQYOriginalText", textNow)
            end
            local changed = textNow
            local matched = false
            for _, player in ipairs(Players:GetPlayers()) do
                if player.Name ~= "" and string.find(changed, player.Name, 1, true) then
                    changed = string.gsub(changed, player.Name, TH_FakeDisplayName)
                    matched = true
                end
                if player.DisplayName ~= "" and string.find(changed, player.DisplayName, 1, true) then
                    changed = string.gsub(changed, player.DisplayName, TH_FakeDisplayName)
                    matched = true
                end
            end
            if matched and changed ~= textNow then
                pcall(function() obj.Text = changed end)
            end
            local conn = obj:GetPropertyChangedSignal("Text"):Connect(function()
                if TH_FakeNameEnabled then
                    task.defer(function()
                        if TH_FakeNameEnabled and obj.Parent then
                            local latest = obj.Text
                            local replaced = latest
                            local didMatch = false
                            for _, player in ipairs(Players:GetPlayers()) do
                                if player.Name ~= "" and string.find(replaced, player.Name, 1, true) then
                                    replaced = string.gsub(replaced, player.Name, TH_FakeDisplayName)
                                    didMatch = true
                                end
                                if player.DisplayName ~= "" and string.find(replaced, player.DisplayName, 1, true) then
                                    replaced = string.gsub(replaced, player.DisplayName, TH_FakeDisplayName)
                                    didMatch = true
                                end
                            end
                            if didMatch and replaced ~= latest then pcall(function() obj.Text = replaced end) end
                        end
                    end)
                end
            end)
            table.insert(TH_FakeNameConnections, conn)
        end
    end
    local function TH_SetFakeName(enabled)
        TH_FakeNameEnabled = enabled == true
        TH_DisconnectFakeName()
        local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not playerGui then return end
        if TH_FakeNameEnabled then
            for _, obj in ipairs(playerGui:GetDescendants()) do
                TH_ApplyFakeNameToObject(obj)
            end
            table.insert(TH_FakeNameConnections, playerGui.DescendantAdded:Connect(function(obj)
                task.defer(function()
                    if TH_FakeNameEnabled then TH_ApplyFakeNameToObject(obj) end
                end)
            end))
        else
            TH_RestoreFakeNameText(playerGui)
        end
    end
    local function TH_SetFakeProfile(enabled)
        TH_FakeProfileEnabled = enabled == true
        if TH_FakeProfileEnabled then
            pcall(function() LocalPlayer:SetAttribute("Level", TH_FakeLevel) end)
            pcall(function() LocalPlayer:SetAttribute("Gears", TH_FakeGears) end)
            pcall(function() LocalPlayer:SetAttribute("Screws", TH_FakeScrews) end)
        else
            for _, key in ipairs({"Level", "Gears", "Screws"}) do
                pcall(function()
                    if TH_ProfileHasOriginal[key] then
                        LocalPlayer:SetAttribute(key, TH_ProfileOriginal[key])
                    else
                        LocalPlayer:SetAttribute(key, nil)
                    end
                end)
            end
        end
    end
    CreateToggle(FakeAvatarProfileSection, "Fake Name", false, TH_SetFakeName)
    CreateToggle(FakeAvatarProfileSection, "Fake Profile", false, TH_SetFakeProfile)
    CreateTextBox(FakeAvatarProfileSection, "Profile Display Name", "CUQYPUQY", function(value)
        local cleaned = tostring(value or ""):sub(1, 32)
        if cleaned ~= "" then
            TH_FakeDisplayName = cleaned
            if TH_FakeNameEnabled then TH_SetFakeName(true) end
        end
    end)
    CreateTextBox(FakeAvatarProfileSection, "Profile Level", tostring(TH_FakeLevel), function(value)
        local n = tonumber(value)
        if n then TH_FakeLevel = math.clamp(math.floor(n), 0, 1000000000); if TH_FakeProfileEnabled then TH_SetFakeProfile(true) end end
    end)
    CreateTextBox(FakeAvatarProfileSection, "Profile Gears", tostring(TH_FakeGears), function(value)
        local n = tonumber(value)
        if n then TH_FakeGears = math.clamp(math.floor(n), 0, 1000000000); if TH_FakeProfileEnabled then TH_SetFakeProfile(true) end end
    end)
    CreateTextBox(FakeAvatarProfileSection, "Profile Screws", tostring(TH_FakeScrews), function(value)
        local n = tonumber(value)
        if n then TH_FakeScrews = math.clamp(math.floor(n), 0, 1000000000); if TH_FakeProfileEnabled then TH_SetFakeProfile(true) end end
    end)

    LocalPlayer.CharacterAdded:Connect(function()
        task.wait(0.5)
        if TH_FakeProfileEnabled then TH_SetFakeProfile(true) end
        if TH_FakeNameEnabled then TH_SetFakeName(true) end
    end)
    end, onBlockError("fake profile"))

end, function(e) warn("[CUQYPUQY] Main tab port failed: " .. tostring(e)) end)


local KillerTypeDetector = { Enabled = false, Label = nil, Popup = nil }

local function buildKiller()
    local veil = KillerFeatureAPI.VeilSettings
    local spear = KillerFeatureAPI.VeilSpearSettings
    local veil2 = KillerFeatureAPI.VeilV2Settings
    local killerState = KillerFeatureAPI.KillerState or getgenv().CUQYPUQYKillerState or {}
    local butcher = KillerFeatureAPI.Butcher
    local combat = KillerFeatureAPI.CombatState or getgenv().CUQYPUQY_KillerCombat or {}
    local aimLock = KillerFeatureAPI.AimLockState or getgenv().CUQYPUQY_AimLockAttack or {}
    local counter = KillerFeatureAPI.CounterState or getgenv().CUQYPUQY_KillerCounter or {}
    local stage3 = KillerFeatureAPI.Stage3State or getgenv().CUQYPUQY_KillerStage3 or {}

    -- LEFT COLUMN: combat, attack, defense and utility mechanics.

    local combatBox = section(LeftColumn, "Killer Combat", true)
    addToggle(combatBox, "Enable Auto Attack", combat.AutoAttack == true, "Killer / Auto Attack")
    addSlider(combatBox, "Attack Range", 5, 30, tonumber(combat.AttackRange) or 12, " studs", "Killer / Attack Range")
    addSlider(combatBox, "Attack Cooldown", 0.05, 1, tonumber(combat.AttackCooldown) or 0.15, " s", "Killer / Attack Cooldown", 2)
    addToggle(combatBox, "3rd Person Camera", KillerFeatureAPI.ThirdPersonEnabled and KillerFeatureAPI.ThirdPersonEnabled() or false, "Killer / Third Person")
    addDropdown(combatBox, "3rd Person Mode", {"Classic", "Follow"}, KillerFeatureAPI.ThirdPersonMode and KillerFeatureAPI.ThirdPersonMode() or "Classic", "Killer / Third Person Mode")

    local attackBox = section(LeftColumn, "Killer Attack", true)
    addToggle(attackBox, "Infinite Lunge (Basic Attack)", combat.InfiniteLunge == true, "Killer / Infinite Lunge")
    addToggle(attackBox, "Enable Aim Lock Attack", aimLock.Enabled == true, "Killer / Aim Lock Enabled")
    addToggle(attackBox, "Show FOV", aimLock.ShowFOV == true, "Killer / Aim Lock Show FOV")
    addSlider(attackBox, "FOV Radius", 50, 1000, tonumber(aimLock.FOV) or 250, " px", "Killer / Aim Lock FOV")
    addSlider(attackBox, "Aim Smoothness", 0.1, 1, tonumber(aimLock.Strength) or 1, "", "Killer / Aim Lock Smoothness")
    addSlider(attackBox, "Prediction Strength", 0, 1, tonumber(aimLock.PredictStrength) or 0.12, "", "Killer / Aim Lock Prediction")
    addSlider(attackBox, "Lock Distance", 10, 500, tonumber(aimLock.LockDistance) or 100, " studs", "Killer / Aim Lock Distance")
    addDropdown(attackBox, "Aim Part", {"Head", "HumanoidRootPart", "UpperTorso", "Torso"}, aimLock.AimPart or "HumanoidRootPart", "Killer / Aim Lock Part")
    addToggle(attackBox, "Visibility Check", aimLock.VisibilityCheck ~= false, "Killer / Aim Lock Visibility")
    addSlider(attackBox, "Break Speed", 1, 10, KillerFeatureAPI.BreakSpeed and KillerFeatureAPI.BreakSpeed() or 1, "x", "Killer / Break Speed")

    local counterBox = section(LeftColumn, "Counter Auto Parry", true)
    addToggle(counterBox, "Counter Auto Parry", counter.Enabled == true, "Killer / Counter Auto Parry")

    local autoKillBox = section(LeftColumn, "Auto Kill All", true)
    addToggle(autoKillBox, "Auto Kill All", killerState.AutoKillAll == true, "Killer / Auto Kill All")
    addActionButton(autoKillBox, "Instant Auto Kill (1x)", "Killer / Instant Auto Kill")

    local utilityBox = section(LeftColumn, "Utility", true)
    addToggle(utilityBox, "Killer Type Detector", false, "Killer / Killer Type Detector")
    addToggle(utilityBox, "Anti Blind (Flashlight)", stage3.AntiBlind == true, "Killer / Anti Blind")
    addToggle(utilityBox, "Auto Destroy Pallet", stage3.DestroyPallets == true, "Killer / Destroy Pallet")
    addToggle(utilityBox, "Auto Hook", stage3.AutoHook == true, "Killer / Auto Hook")
    addToggle(utilityBox, "Unlock Skill While Carrying", stage3.UnlockCarry == true, "Killer / Unlock Carry")

    local dashBox = section(LeftColumn, "Dash Lock", true)
    addToggle(dashBox, "Dash Lock (Hidden)", killerState.DashLockEnabled == true, "Killer / Dash Lock")

    -- RIGHT COLUMN: all silent-aim systems first, then abilities and masked power.

    local veilBox = section(RightColumn, "Silent Veil", true)
    if veil and spear then
        addToggle(veilBox, "Enable Veil", veil.Enabled == true, "Killer / Veil Enabled")
        addToggle(veilBox, "FOV Check", veil.ShowFOV == true, "Killer / Veil FOV Check")
        addToggle(veilBox, "Show FOV", spear.ShowFOVCircle == true, "Killer / Veil Show FOV")
        addSlider(veilBox, "FOV Size", 30, 600, tonumber(veil.FOVRadius) or 240, " px", "Killer / Veil FOV Size")
        addSlider(veilBox, "Max Range", 50, 1000, tonumber(spear.MaxRange) or 500, " studs", "Killer / Veil Max Range")
        addSlider(veilBox, "Shot Speed", 60, 180, tonumber(spear.SpearSpeed) or 180, "", "Killer / Veil Shot Speed")
        addSlider(veilBox, "Shot Drop", 0, 1, tonumber(spear.Drop) or 0.5, "", "Killer / Veil Shot Drop")
        addToggle(veilBox, "Aim Prediction", spear.Predict == true, "Killer / Veil Aim Prediction")
    end

    local veil2Box = section(RightColumn, "Silent Veil V2", true)
    if veil2 then
        addToggle(veil2Box, "Enable Silent Aim", veil2.Enabled == true, "Killer / Veil V2 Enabled")
        addToggle(veil2Box, "Enable FOV Filter", veil2.FovAim == true, "Killer / Veil V2 FOV Filter")
        addSlider(veil2Box, "FOV Radius", 30, 600, tonumber(veil2.FOV) or 240, " px", "Killer / Veil V2 FOV Radius")
        addSlider(veil2Box, "Maximum Target Distance", 50, 1000, tonumber(veil2.MaxRange) or 500, " studs", "Killer / Veil V2 Max Range")
        addSlider(veil2Box, "Spear Velocity", 60, 180, tonumber(veil2.SpearSpeed) or 180, "", "Killer / Veil V2 Spear Velocity")
        addSlider(veil2Box, "Spear Drop Compensation", 0, 1, tonumber(veil2.Drop) or 0.5, "", "Killer / Veil V2 Drop")
        addToggle(veil2Box, "Enable Target Prediction", veil2.Predict == true, "Killer / Veil V2 Prediction")
    end

    local butcherBox = section(RightColumn, "Silent Butcher", true)
    if butcher then
        addToggle(butcherBox, "Enable Silent Aim Butcher", butcher.Enabled == true, "Killer / Butcher Enabled")
        addToggle(butcherBox, "Prediction", butcher.Prediction == true, "Killer / Butcher Prediction")
        addSlider(butcherBox, "Prediction Multiplier", 0, 3, tonumber(butcher.PredMultiplier) or 1, "x", "Killer / Butcher Prediction Multiplier")
        addSlider(butcherBox, "Target Range", 10, 200, tonumber(butcher.Range) or 50, " studs", "Killer / Butcher Target Range")
        addSlider(butcherBox, "Projectile Speed", 50, 300, tonumber(butcher.Speed) or 140, "", "Killer / Butcher Projectile Speed")
        addToggle(butcherBox, "Target Highlight", butcher.Highlight == true, "Killer / Butcher Target Highlight")
        addSlider(butcherBox, "Aim Height Offset", -2, 3, tonumber(butcher.AimHeightOffset) or 0.5, " studs", "Killer / Butcher Aim Height")
    end

    local flaskBox = section(RightColumn, "Silent Flask", true)
    addToggle(flaskBox, "Enable Silent Flask", killerState.FLASK_SilentAim == true, "Killer / Flask Enabled")
    addToggle(flaskBox, "Show Flask Beam", killerState.FLASK_ShowBeam == true, "Killer / Flask Show Beam")
    addToggle(flaskBox, "Show Landing Marker", killerState.FLASK_ShowLanding == true, "Killer / Flask Landing Marker")
    addToggle(flaskBox, "Enable Flask Prediction", killerState.FLASK_Predict == true, "Killer / Flask Prediction")
    addSlider(flaskBox, "Flask Speed", 30, 200, tonumber(killerState.FLASK_Speed) or 90, "", "Killer / Flask Speed")
    addSlider(flaskBox, "Flask Gravity", 50, 400, tonumber(killerState.FLASK_Gravity) or 196, "", "Killer / Flask Gravity")
    addSlider(flaskBox, "Flask Lead Multiplier", 0, 3, tonumber(killerState.FLASK_LeadMult) or 1, "x", "Killer / Flask Lead")
    addSlider(flaskBox, "Flask Max Range", 50, 500, tonumber(killerState.FLASK_Range) or 200, " studs", "Killer / Flask Max Range")
    addColorPicker(flaskBox, "Flask Beam Color", killerState.FLASK_BeamColor or Color3.new(1, 1, 1), "Killer / Flask Beam Color")
    addColorPicker(flaskBox, "Flask Accent Color", killerState.FLASK_AccentColor or Color3.fromRGB(25, 25, 25), "Killer / Flask Accent Color")

    local abilitiesBox = section(RightColumn, "Killer Abilities", true)
    addToggle(abilitiesBox, "Auto Stalk (Myers)", stage3.AutoStalk == true, "Killer / Auto Stalk")
    addSlider(abilitiesBox, "Auto Stalk Range", 20, 500, tonumber(stage3.AutoStalkRange) or 150, " studs", "Killer / Auto Stalk Range")
    addToggle(abilitiesBox, "Drop All Pallet", stage3.DropAllPallet == true, "Killer / Drop All Pallet")
    addActionButton(abilitiesBox, "Instant Drop All Pallet (1x)", "Killer / Instant Drop All Pallet")
    addToggle(abilitiesBox, "Block All Vault", stage3.BlockAllVault == true, "Killer / Block All Vault")
    addActionButton(abilitiesBox, "Instant Block All Vault (1x)", "Killer / Instant Block All Vault")
    addActionButton(abilitiesBox, "Unblock All Vault (1x)", "Killer / Unblock All Vault")

    local maskedBox = section(RightColumn, "Masked Power", true)
    addDropdown(maskedBox, "Masked Power", {"Cobra", "Richter", "Brandon", "Rabbit", "Alex", "Tony"}, stage3.MaskedPower or "Cobra", "Killer / Masked Power")
    addActionButton(maskedBox, "Activate Power", "Killer / Activate Masked Power")
    addActionButton(maskedBox, "Deactivate Power", "Killer / Deactivate Masked Power")

end

local function buildESP()
    local s1 = section(LeftColumn, "Player ESP", true)
    addToggle(s1, "Player ESP", true, "ESP / Player ESP")
    addToggle(s1, "ESP Name", false, "ESP / ESP Name")
    addToggle(s1, "ESP Distance", false, "ESP / ESP Distance")
    addToggle(s1, "ESP Status Survivor", false, "ESP / ESP Status Survivor")
    addToggle(s1, "ESP Item Icon", false, "ESP / ESP Item Icon")
    addToggle(s1, "ESP Hook Count", false, "ESP / ESP Hook Count")
    addToggle(s1, "ESP Killer Warn", false, "ESP / ESP Killer Warn")
    addColorPicker(s1, "Player ESP Color", Color3.fromRGB(64, 224, 208), "ESP / Player ESP Color")
    addSlider(s1, "ESP Max Distance", 25, 600, 500, " studs", "ESP / ESP Max Distance")
    local refreshESP = make("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Theme.Control,
        Size = UDim2.new(1, 0, 0, 32),
        Text = "Refresh All Player ESP",
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
    }, s1)
    corner(refreshESP, 7)
    stroke(refreshESP, Theme.Stroke, 1, 0.1)
    refreshESP.MouseButton1Click:Connect(function()
        CUQYPUQY_ClearPlayerESP()
        local camera = workspace.CurrentCamera
        if camera then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character then
                    pcall(CUQYPUQY_ESPApplyESP, player, camera.CFrame.Position)
                end
            end
        end
    end)

    local s2 = section(RightColumn, "Killer ESP", true)
    addToggle(s2, "Killer ESP", true, "ESP / Killer ESP")
    addToggle(s2, "Killer ESP Name", false, "ESP / Killer ESP Name")
    addColorPicker(s2, "Killer ESP Color", Color3.fromRGB(255, 55, 55), "ESP / Killer ESP Color")
    addToggle(s2, "Mode Outline ESP", false, "ESP / Mode Outline ESP")

    local s3 = section(LeftColumn, "Object ESP", true)
    addToggle(s3, "ESP Generator", false, "ESP Object / ESP Generator")
    addToggle(s3, "Show Progress Gen", false, "ESP Object / Show Progress Gen")
    addToggle(s3, "ESP Pallet", false, "ESP Object / ESP Pallet")
    addToggle(s3, "ESP Vault", false, "ESP Object / ESP Vault")
    addToggle(s3, "ESP Hook", false, "ESP Object / ESP Hook")
    addToggle(s3, "ESP Gate", false, "ESP Object / ESP Gate")
    addToggle(s3, "ESP SCP", false, "ESP Object / ESP SCP")
    addToggle(s3, "ESP Bear Trap", true, "ESP Object / ESP Bear Trap")

    local s4 = section(RightColumn, "Object ESP Settings", true)
    addColorPicker(s4, "Generator ESP Color", Color3.fromRGB(255, 255, 0), "ESP Object / Generator ESP Color")
    addColorPicker(s4, "Pallet ESP Color", Color3.fromRGB(60, 255, 255), "ESP Object / Pallet ESP Color")
    addColorPicker(s4, "Vault ESP Color", Color3.fromRGB(60, 255, 255), "ESP Object / Vault ESP Color")
    addColorPicker(s4, "Hook ESP Color", Color3.fromRGB(255, 105, 180), "ESP Object / Hook ESP Color")
    addColorPicker(s4, "Gate ESP Color", Color3.fromRGB(255, 255, 255), "ESP Object / Gate ESP Color")
    addColorPicker(s4, "SCP ESP Color", Color3.fromRGB(255, 0, 255), "ESP Object / SCP ESP Color")
    addColorPicker(s4, "Bear Trap ESP Color", Color3.fromRGB(180, 120, 255), "ESP Object / Bear Trap ESP Color")
    addSlider(s4, "Object ESP Radius", 10, 1000, 500, " studs", "ESP Object / Object ESP Radius")
    addSlider(s4, "ESP Transparency", 0, 10, 7, " / 10", "ESP Object / ESP Transparency")

    local info = section(LeftColumn, "Information", true)
    addToggle(info, "Show CD Killer [Beta]", false, "Information / Show CD Killer [Beta]")
    addToggle(info, "Next Map Prediction", false, "Information / Next Map Prediction")
    addToggle(info, "Enable Spectator Counter", true, "Information / Enable Spectator Counter")
    addActionButton(info, "Refresh Count", "Information / Refresh Count")
    addToggle(info, "Next Killer Display", false, "Information / Next Killer Display")
    addToggle(info, "Killer Perks Display", false, "Information / Killer Perks Display")

    local tracking = section(LeftColumn, "Killer Tracking", true)
    addToggle(tracking, "Killer Tracking", false, "Killer Tracking / Killer Tracking")
    addToggle(tracking, "Threat Detection", false, "Killer Tracking / Threat Detection")
    addSlider(tracking, "Tracking Distance", 10, 100, 50, " studs", "Killer Tracking / Tracking Distance")

    local stun = section(RightColumn, "Stun Indicator", true)
    addToggle(stun, "Enable Stun Indicator", false, "Stun Indicator / Enable Stun Indicator")
    addDropdown(stun, "Stun Sound", { "an anime", "Default", "Clash Royale", "Blash", "antek asing", "hidup Jokowi",
        "Kururin Kuru", "Spongebob", "Fahhhh", "Aughhh", "iPhone", "Siren" }, "Default", "Stun Indicator / Stun Sound")
    addToggle(stun, "Stun Sound Alert", true, "Stun Indicator / Stun Sound Alert")
    addActionButton(stun, "Preview Sound", "Stun Indicator / Preview Sound")
end

local function buildConfig()
    local CM = ConfigCore.Manager
    local premBox = section(LeftColumn, "Premium", true)
    local premStatus = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1,0,0,20), Text = ConfigCore.Premium.Unlocked and "STATUS: PREMIUM AKTIF" or "STATUS: TERKUNCI", TextColor3 = ConfigCore.Premium.Unlocked and Theme.On or Theme.Muted, TextSize = 10, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left }, premBox)
    local premKeyBox = make("TextBox", { ClearTextOnFocus = false, BackgroundColor3 = Theme.Control, Size = UDim2.new(1,0,0,34), Text = "", PlaceholderText = "Masukkan key premium", TextColor3 = Theme.Text, PlaceholderColor3 = Theme.Muted, TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left }, premBox)
    corner(premKeyBox, 7); pad(premKeyBox, 9, 9, 0, 0)
    local premBtn = make("TextButton", { AutoButtonColor = false, BackgroundColor3 = Theme.Control, Size = UDim2.new(1,0,0,32), Text = "UNLOCK PREMIUM", TextColor3 = Theme.Text, TextSize = 11, Font = Enum.Font.GothamBold }, premBox)
    corner(premBtn, 7); stroke(premBtn, Theme.Stroke, 1, 0.15)
    premBtn.MouseEnter:Connect(function() premBtn.BackgroundColor3 = Theme.Hover end)
    premBtn.MouseLeave:Connect(function() premBtn.BackgroundColor3 = Theme.Control end)
    premBtn.MouseButton1Click:Connect(function()
        if ConfigCore.Premium.Unlocked then
            CM.Notify("Premium sudah aktif")
        elseif ConfigCore.Premium.TryUnlock(premKeyBox.Text) then
            premStatus.Text = "STATUS: PREMIUM AKTIF"
            premStatus.TextColor3 = Theme.On
            premKeyBox.Text = ""
            CM.Notify("Key valid, premium aktif")
        else
            CM.Notify("Key salah")
        end
    end)

    local configBox = section(LeftColumn, "Config Manager", true)
    local nameBox, dropHolder

    make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1,0,0,20), Text = "CONFIG NAME", TextColor3 = Theme.Muted, TextSize = 10, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left }, configBox)
    nameBox = make("TextBox", { ClearTextOnFocus = false, BackgroundColor3 = Theme.Control, Size = UDim2.new(1,0,0,34), Text = CM.Name, PlaceholderText = "Masukkan nama config", TextColor3 = Theme.Text, PlaceholderColor3 = Theme.Muted, TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left }, configBox)
    corner(nameBox, 7); pad(nameBox, 9, 9, 0, 0)
    nameBox:GetPropertyChangedSignal("Text"):Connect(function() CM.Name = nameBox.Text end)

    local function actionButton(label, callback)
        local b = make("TextButton", { AutoButtonColor = false, BackgroundColor3 = Theme.Control, Size = UDim2.new(1,0,0,32), Text = label, TextColor3 = Theme.Text, TextSize = 11, Font = Enum.Font.GothamBold }, configBox)
        corner(b, 7); stroke(b, Theme.Stroke, 1, 0.15)
        b.MouseButton1Click:Connect(callback)
        b.MouseEnter:Connect(function() b.BackgroundColor3 = Theme.Hover end)
        b.MouseLeave:Connect(function() b.BackgroundColor3 = Theme.Control end)
        return b
    end

    -- SAVED CONFIGS dropdown is rebuilt in place whenever the list changes.
    local function refreshDropdown()
        for _, child in ipairs(dropHolder:GetChildren()) do
            if child:IsA("GuiObject") then child:Destroy() end
        end
        local names = CM.List()
        if #names == 0 then
            names = { "No saved configs" }
            CM.Selected = nil
        elseif not CM.Selected or not table.find(names, CM.Selected) then
            CM.Selected = (CM.PrefName and table.find(names, CM.PrefName)) and CM.PrefName or names[1]
        end
        Callbacks["ConfigManager / Saved"] = function(value)
            CM.Selected = value ~= "No saved configs" and value or nil
        end
        addDropdown(dropHolder, "SAVED CONFIGS", names, CM.Selected or names[1], "ConfigManager / Saved")
    end

    actionButton("SAVE CONFIG", function()
        local ok, message = CM.Save(CM.Name)
        CM.Notify(message)
        if ok then
            nameBox.Text = CM.Name
            refreshDropdown()
        end
    end)

    dropHolder = make("Frame", { Name = "SavedConfigsHolder", BackgroundTransparency = 1, Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y }, configBox)
    listLayout(dropHolder, Enum.FillDirection.Vertical, 0)
    refreshDropdown()

    actionButton("LOAD CONFIG", function()
        local ok, message = CM.Load(CM.Selected or CM.Name, false)
        if ok then nameBox.Text = CM.Name else CM.Notify(message) end
    end)
    actionButton("DELETE CONFIG", function()
        local ok, message = CM.Delete(CM.Selected)
        CM.Notify(message)
        if ok then refreshDropdown() end
    end)
    actionButton("REFRESH CONFIG LIST", function()
        refreshDropdown()
        CM.Notify("Daftar config diperbarui")
    end)

    -- INFO CONFIG: short usage note, same text as CUQYPUQY.
    local infoBox = section(LeftColumn, "Info Config", false)
    make("TextLabel", {
        Name = "ConfigUsageInfo",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -8, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = "CARA PAKAI CONFIG\n• Save: tulis nama config, klik Save\n• Load: pilih Saved Configs, klik Load\n• Load akan menerapkan kembali setting fitur yang tersimpan\n• Auto Load: config terakhir dapat dipulihkan saat script start\n• Delete: hapus config yang dipilih",
        TextColor3 = Theme.Muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        TextWrapped = true,
        RichText = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
    }, infoBox)

    -- GENERAL: compact FPS / PING / TIME HUD.
    local generalBox = section(RightColumn, "General", true)
    local statusHud = make("Frame", {
        Name = "PerformanceHUD",
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -12),
        Size = UDim2.fromOffset(178, 24),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 50,
    }, ScreenGui)
    corner(statusHud, 19)
    stroke(statusHud, Color3.fromRGB(255, 255, 255), 1.4, 0)
    local statusLabel = make("TextLabel", {
        Name = "Readout",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(5, 0),
        Size = UDim2.new(1, -10, 1, 0),
        Text = "FPS 0 | PING -- | --:--",
        TextColor3 = Color3.fromRGB(238, 238, 244),
        TextSize = 9,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 51,
    }, statusHud)
    addToggle(generalBox, "Show Status", true, "Config / Show Status")
    statusHud.Visible = ConfigValues["Config / Show Status"] ~= false

    addToggle(generalBox, "UI Animations", true, "Config / UI Animations")
    addSlider(generalBox, "Interface Scale", 50, 120, 95, "%", "Config / Interface Scale")
    CUQYPUQYState.BaseUIScale = CUQYPUQYState.BaseUIScale or UIScale.Scale
    local initialScale = CUQYPUQYState.BaseUIScale
    addSlider(generalBox, "UI Opacity", 70, 100, 96, "%", "Config / UI Opacity")

    Callbacks["Config / UI Animations"] = function(value)
        UIAnimationsEnabled = value == true
    end
    Callbacks["Config / Interface Scale"] = function(value)
        UIScale.Scale = math.clamp(initialScale * (tonumber(value) or 95) / 100, 0.4, 1.2)
    end
    Callbacks["Config / UI Opacity"] = function(value)
        Main.BackgroundTransparency = 1 - math.clamp((tonumber(value) or 96) / 100, 0.7, 1)
    end
    Callbacks["Config / Show Status"] = function(value)
        statusHud.Visible = value == true
    end

    -- Lightweight readout: update a few times per second to keep overhead low.
    task.spawn(function()
        local frames, elapsed, fps = 0, 0, 0
        while ScreenGui and ScreenGui.Parent do
            local dt = RunService.Heartbeat:Wait()
            frames = frames + 1
            elapsed = elapsed + dt
            if elapsed >= 0.5 then
                fps = math.floor(frames / elapsed + 0.5)
                frames, elapsed = 0, 0

                local ping = "--"
                pcall(function()
                    local item = Stats.Network.ServerStatsItem["Data Ping"]
                    local raw = item:GetValueString()
                    local number = tostring(raw):match("[%d%.]+")
                    if number then ping = tostring(math.floor(tonumber(number) + 0.5)) end
                end)

                local clockText = os.date("%H:%M")
                statusLabel.Text = string.format("FPS %d  |  PING %s  |  %s", fps, ping, clockText)
            end
        end
    end)
    Main.BackgroundTransparency = 0.04
    -- Values restored by a loaded config must also reach the UI itself (the callbacks above only exist now).
    for _, uiKey in ipairs({ "Config / UI Animations", "Config / Interface Scale", "Config / UI Opacity" }) do
        if ConfigPending[uiKey] ~= nil and Callbacks[uiKey] then pcall(Callbacks[uiKey], ConfigValues[uiKey]) end
    end

    -- WINDOW: reset the panel to the center, matching CUQYPUQY's Window card.
    local windowBox = section(LeftColumn, "Window", true)
    local resetPosition = make("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Theme.Control,
        Size = UDim2.new(1, 0, 0, 32),
        Text = "RESET POSITION",
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
    }, windowBox)
    corner(resetPosition, 7)
    stroke(resetPosition, Theme.Stroke, 1, 0.15)
    resetPosition.MouseButton1Click:Connect(function()
        tween(Main, {Position = ConfigCore.MainStartPos}, 0.18)
    end)

    -- PREFERENCES: compact spacing, adapted to this UI's section layout.
    local preferencesBox = section(RightColumn, "Preferences", true)
    local function applyCompactMode(enabled)
        CompactModeEnabled = enabled == true
        for _, column in ipairs({LeftColumn, RightColumn}) do
            local layout = column:FindFirstChildOfClass("UIListLayout")
            if layout then layout.Padding = UDim.new(0, CompactModeEnabled and 6 or 10) end
            for _, item in ipairs(column:GetChildren()) do
                if item:IsA("Frame") and string.sub(item.Name, 1, 8) == "Section_" then
                    local fillFrame = item:FindFirstChild("Fill")
                    local header = fillFrame and fillFrame:FindFirstChildWhichIsA("TextButton")
                    if header then
                        header.Size = UDim2.new(1, 0, 0, CompactModeEnabled and 34 or 38)
                    end
                end
            end
        end
    end
    addToggle(preferencesBox, "Compact Mode", true, "Config / Compact Mode")
    Callbacks["Config / Compact Mode"] = applyCompactMode
    applyCompactMode(ConfigValues["Config / Compact Mode"] ~= false)

    -- PC MENU KEYBINDS: page shortcuts, minimize, and panic controls.
    local menuKeysBox = section(LeftColumn, "PC KEYBINDS", true)
    addKeybind(menuKeysBox, "Main Menu", "None", "Keybind / Main")
    addKeybind(menuKeysBox, "Survivor Menu", "None", "Keybind / Survivor")
    addKeybind(menuKeysBox, "Killer Menu", "None", "Keybind / Killer")
    addKeybind(menuKeysBox, "ESP Menu", "None", "Keybind / ESP")
    addKeybind(menuKeysBox, "Config Menu", "None", "Keybind / Config")
    addKeybind(menuKeysBox, "Minimize Menu", "RightControl", "Keybind / Minimize")
    addKeybind(menuKeysBox, "Panic OFF", "PageUp", "Keybind / Panic Off")
    addKeybind(menuKeysBox, "Panic Restore", "PageDown", "Keybind / Panic Restore")

    -- PLAYER: information rows adapted from CUQYPUQY's Player card.
    local playerBox = section(RightColumn, "Player", true)
    local function addPlayerInfo(label, value)
        if CUQYPUQYState.Streamer and (label == "Display Name" or label == "Username" or label == "User ID") then value = "CUQYPUQY" end
        local row = make("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 27),
        }, playerBox)
        make("TextLabel", {
            BackgroundTransparency = 1,
            Size = UDim2.new(0.42, 0, 1, 0),
            Text = label,
            TextColor3 = Theme.Muted,
            TextSize = 10,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
        make("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0.42, 0, 0, 0),
            Size = UDim2.new(0.58, 0, 1, 0),
            Text = tostring(value),
            TextColor3 = Theme.Text,
            TextSize = 10,
            Font = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
    end
    local ageDays = tonumber(LocalPlayer.AccountAge) or 0
    local ageText = string.format("%dy %dm %dd",
        math.floor(ageDays / 365),
        math.floor((ageDays % 365) / 30),
        (ageDays % 365) % 30)
    local membership = tostring(LocalPlayer.MembershipType):gsub("Enum.MembershipType%.", "")
    local executorName = "Unknown"
    pcall(function()
        if type(identifyexecutor) == "function" then
            local name, version = identifyexecutor()
            executorName = tostring(name or "Unknown") .. (version and (" " .. tostring(version)) or "")
        end
    end)
    addPlayerInfo("Display Name", LocalPlayer.DisplayName)
    addPlayerInfo("Username", "@" .. LocalPlayer.Name)
    addPlayerInfo("User ID", LocalPlayer.UserId)
    addPlayerInfo("Account Age", ageText)
    addPlayerInfo("Membership", membership)
    addPlayerInfo("Executor", executorName)
    applyCompactMode(CompactModeEnabled)
end
local PageData = {
    { Name = "Main", Icon = "home", Build = buildExclusive },
    { Name = "Survivor", Icon = "users", Build = buildSurvivor },
    { Name = "Killer", Icon = "swords", Build = buildKiller },
    { Name = "ESP", Icon = "eye", Build = buildESP },
    { Name = "Config", Icon = "settings", Build = buildConfig },
}

local navButtons = {}
-- Cache tab: halaman Survivor/Killer/ESP dibangun sekali, selanjutnya cuma disembunyikan/ditampilkan.
-- (Main & Config tetap dibangun ulang tiap dibuka supaya isinya selalu segar.)
ConfigCore.PageCache = { pages = {}, set = {}, ok = { Survivor = true, Killer = true, ESP = true } }
local function showPage(pageData)
    PageTitle.Text = pageData.Name
    for _, child in ipairs(PageTitleIcon:GetChildren()) do child:Destroy() end
    addIcon(PageTitleIcon, pageData.Icon, 20, Theme.Text, UDim2.fromOffset(0, 1))
    for name, button in pairs(navButtons) do
        local selected = name == pageData.Name
        button.BackgroundTransparency = selected and 0 or 1
        local marker = button:FindFirstChild("ActiveMarker")
        if marker then marker.Visible = selected end
        local label = button:FindFirstChild("NavLabel")
        if label then label.TextColor3 = selected and Theme.Text or Theme.Muted end
        local iconObject = button:FindFirstChildWhichIsA("ImageLabel")
        if iconObject then iconObject.ImageColor3 = selected and Theme.Text or Theme.Muted end
    end
    local pc = ConfigCore.PageCache
    -- sembunyikan semua halaman yang di-cache
    for _, list in pairs(pc.pages) do
        for _, obj in ipairs(list) do
            if obj.Parent then obj.Visible = false end
        end
    end
    -- hapus isi halaman yang tidak di-cache (Main/Config)
    for _, col in ipairs({ LeftColumn, RightColumn }) do
        for _, child in ipairs(col:GetChildren()) do
            if child:IsA("GuiObject") and not pc.set[child] then child:Destroy() end
        end
    end
    local cachedList = pc.pages[pageData.Name]
    if cachedList then
        for _, obj in ipairs(cachedList) do
            if obj.Parent then obj.Visible = true end
        end
    else
        pageData.Build()
        if pc.ok[pageData.Name] then
            local list = {}
            for _, col in ipairs({ LeftColumn, RightColumn }) do
                for _, child in ipairs(col:GetChildren()) do
                    if child:IsA("GuiObject") and not pc.set[child] then
                        list[#list + 1] = child
                        pc.set[child] = true
                    end
                end
            end
            pc.pages[pageData.Name] = list
        end
    end
    LeftColumn.CanvasPosition = Vector2.zero
    RightColumn.CanvasPosition = Vector2.zero
    -- Dorong scroll 1px lalu balik setelah layout selesai: meniru efek "geser sedikit" yang bikin
    -- border/groupbox yang kepotong ter-render normal (tanpa user harus scroll manual).
    task.spawn(function()
        task.wait()
        task.wait()
        for _, col in ipairs({ LeftColumn, RightColumn }) do
            pcall(function()
                if col.AbsoluteCanvasSize.Y > col.AbsoluteSize.Y then
                    col.CanvasPosition = Vector2.new(0, 1)
                end
            end)
        end
        task.wait()
        for _, col in ipairs({ LeftColumn, RightColumn }) do
            pcall(function() col.CanvasPosition = Vector2.zero end)
        end
    end)
end
ConfigCore.ShowPage = showPage

for index, pageData in ipairs(PageData) do
    local button = make("TextButton", {
        Name = "Nav_" .. pageData.Name,
        AutoButtonColor = false,
        BackgroundColor3 = Color3.fromRGB(26, 26, 30),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
        Text = "",
        LayoutOrder = index,
    }, NavScroll)
    corner(button, 7)
    local marker = make("Frame", {
        Name = "ActiveMarker",
        BackgroundColor3 = Theme.Text,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0.2, 0),
        Size = UDim2.new(0, 3, 0.6, 0),
        Visible = false,
    }, button)
    corner(marker, 4)
    addIcon(button, pageData.Icon, 16, Theme.Muted, UDim2.fromOffset(14, 10))
    make("TextLabel", {
        Name = "NavLabel",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(42, 0),
        Size = UDim2.new(1, -48, 1, 0),
        Text = pageData.Name,
        TextColor3 = Theme.Muted,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, button)
    button.MouseButton1Click:Connect(function() showPage(pageData) end)
    navButtons[pageData.Name] = button
end

SearchInput:GetPropertyChangedSignal("Text"):Connect(function()
    local query = string.lower(SearchInput.Text)
    for name, button in pairs(navButtons) do
        button.Visible = query == "" or string.find(string.lower(name), query, 1, true) ~= nil
    end
end)

-- PC shortcut dispatcher. Mobile/touch users can still use the on-screen controls.
ConfigCore.PanicSnapshot = nil
ConfigCore.PanicBusy = false
local function configuredKey(keyName, fallback)
    local control = ConfigCore.Controls[keyName]
    local value = control and control.Get and control.Get() or nil
    return tostring(value or fallback or "None")
end
local function pressedConfigured(input, keyName, fallback)
    if not UserInputService.KeyboardEnabled or UserInputService:GetFocusedTextBox() then return false end
    local wanted = configuredKey(keyName, fallback)
    return wanted ~= "None" and input.KeyCode.Name == wanted
end
local function setAllFeatureToggles(enabled, snapshot)
    for key in pairs(ConfigCore.ToggleKeys) do
        if not ConfigCore.isManagerKey(key) then
            local control = ConfigCore.Controls[key]
            if control and control.Get and control.Set then
                if snapshot then snapshot[key] = control.Get() end
                pcall(function() control.Set(enabled == true) end)
            end
        end
    end
end
local function visitAllPages(action, returnPage)
    local target = returnPage or PageTitle.Text
    for _, pageData in ipairs(PageData) do
        pcall(function()
            ConfigCore.ShowPage(pageData)
            action()
        end)
    end
    for _, pageData in ipairs(PageData) do
        if pageData.Name == target then
            pcall(function() ConfigCore.ShowPage(pageData) end)
            break
        end
    end
end
local function panicOff()
    if ConfigCore.PanicBusy then return end
    ConfigCore.PanicBusy = true
    if not ConfigCore.PanicSnapshot then
        local snapshot = {}
        local currentPage = PageTitle.Text
        visitAllPages(function() setAllFeatureToggles(false, snapshot) end, currentPage)
        ConfigCore.PanicSnapshot = snapshot
    end
    ConfigCore.PanicBusy = false
end
local function panicRestore()
    if ConfigCore.PanicBusy or not ConfigCore.PanicSnapshot then return end
    ConfigCore.PanicBusy = true
    local snapshot = ConfigCore.PanicSnapshot
    ConfigCore.PanicSnapshot = nil
    local currentPage = PageTitle.Text
    visitAllPages(function()
        for key, value in pairs(snapshot) do
            local control = ConfigCore.Controls[key]
            if control and control.Set then pcall(function() control.Set(value == true) end) end
        end
    end, currentPage)
    ConfigCore.PanicBusy = false
end
ConfigCore.PanicOff = panicOff
ConfigCore.PanicRestore = panicRestore
UserInputService.InputBegan:Connect(function(input, processed)
    if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if pressedConfigured(input, "Keybind / Panic Off", "PageUp") then panicOff(); return end
    if pressedConfigured(input, "Keybind / Panic Restore", "PageDown") then panicRestore(); return end
    if pressedConfigured(input, "Keybind / Minimize", "RightControl") then
        if ConfigCore.ToggleMinimizeMenu then ConfigCore.ToggleMinimizeMenu() end
        return
    end
    local featureKeys = {
        ["Keybind / Auto Parry V1"] = "Survivor / Auto Parry V1 Enabled",
        ["Keybind / Auto Parry V2"] = "Survivor / Auto Parry V2 Enabled",
        ["Keybind / Silent Aim TOF"] = "Survivor / Enable Silent Aim TOF",
        ["Keybind / Silent Flashlight"] = "Survivor / Silent Flashlight",
    }
    for bindKey, featureKey in pairs(featureKeys) do
        if pressedConfigured(input, bindKey, "None") then
            local control = ConfigCore.Controls[featureKey]
            if control and control.Get and control.Set then control.Set(not control.Get()) end
            return
        end
    end
    local pageKeys = {
        ["Keybind / Main"] = "Main", ["Keybind / Survivor"] = "Survivor",
        ["Keybind / Killer"] = "Killer", ["Keybind / ESP"] = "ESP", ["Keybind / Config"] = "Config",
    }
    for key, pageName in pairs(pageKeys) do
        if pressedConfigured(input, key, "None") then
            for _, pageData in ipairs(PageData) do
                if pageData.Name == pageName and ConfigCore.ShowPage then ConfigCore.ShowPage(pageData); return end
            end
        end
    end
end)

-- PC cursor lock/unlock: tekan Alt untuk mengunci atau melepaskan cursor.
local cursorLocked = false
local function setCursorLocked(value)
    cursorLocked = value == true
    pcall(function()
        UserInputService.MouseBehavior = cursorLocked and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
        UserInputService.MouseIconEnabled = not cursorLocked
    end)
end
UserInputService.InputBegan:Connect(function(input, processed)
    if processed or not UserInputService.KeyboardEnabled then return end
    if UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt then
        setCursorLocked(not cursorLocked)
    elseif input.KeyCode == Enum.KeyCode.Escape and cursorLocked then
        setCursorLocked(false)
    end
end)
UserInputService.WindowFocusReleased:Connect(function()
    if cursorLocked then setCursorLocked(false) end
end)

------------------------------------------------------------------
-- RESIZE / DRAG / MINIMIZE
------------------------------------------------------------------
local ResizeGrip = make("TextButton", {
    Name = "ResizeGrip",
    AutoButtonColor = false,
    BackgroundColor3 = Theme.Control,
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -8, 1, -8),
    Size = UDim2.fromOffset(24, 24),
    Text = "",
    ZIndex = 20,
}, Main)
corner(ResizeGrip, 7)
stroke(ResizeGrip, Color3.fromRGB(225, 225, 232), 1.4, 0)
addIcon(ResizeGrip, "move", 13, Theme.Muted, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

local locked = false
local resizing = false
local resizeStart, sizeStart
ResizeGrip.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if locked then return end
        resizing = true
        resizeStart = input.Position
        sizeStart = Vector2.new(Main.Size.X.Offset, Main.Size.Y.Offset)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = (input.Position - resizeStart) / math.max(UIScale.Scale, 0.01)
        Main.Size = UDim2.fromOffset(math.clamp(sizeStart.X + d.X, 560, 1100), math.clamp(sizeStart.Y + d.Y, 340, 780))
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = false
    end
end)

local dragging = false
local dragStart, positionStart
local function bindDrag(handle)
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if locked then return end
            dragging = true
            dragStart = input.Position
            positionStart = Main.Position
        end
    end)
end
bindDrag(PageTitle)
bindDrag(Brand)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        Main.Position = UDim2.new(positionStart.X.Scale, positionStart.X.Offset + d.X, positionStart.Y.Scale, positionStart.Y.Offset + d.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local FloatButton = make("TextButton", {
    Name = "FloatingRestoreButton",
    AutoButtonColor = false,
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 16, 0.5, 0),
    Size = UDim2.fromOffset(54, 54),
    BackgroundTransparency = 1,
    Text = "",
    Visible = false,
    ZIndex = 50,
    ClipsDescendants = true,
}, ScreenGui)
-- logo bulat (bukan kotak)
local MenuLogo = make("ImageLabel", {
    Name = "CUQYPUQYMenuLogo",
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = Theme.Background,
    BackgroundTransparency = 0,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(1, -6, 1, -6),
    Image = ConfigCore.getMenuLogoAsset(),
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 51,
}, FloatButton)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, MenuLogo)

-- cincin shimmer melingkari logo: 1 UIStroke + 1 UIGradient diputar lewat TweenService
-- (jalan di sisi engine, tanpa loop Lua per-frame) dan otomatis berhenti saat tombol tersembunyi.
local MenuRing = make("Frame", {
    Name = "CUQYPUQYMenuRing",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Size = UDim2.new(1, -6, 1, -6),
    ZIndex = 52,
}, FloatButton)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, MenuRing)
make("UIStroke", {
    Color = Color3.new(1, 1, 1),
    Thickness = 3,
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, MenuRing)
local RingGradient = make("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 70, 80)),
        ColorSequenceKeypoint.new(0.35, Color3.fromRGB(120, 120, 135)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.65, Color3.fromRGB(120, 120, 135)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 70, 80)),
    }),
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.55),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 0.55),
    }),
    Rotation = 0,
}, MenuRing:FindFirstChildOfClass("UIStroke"))
local RingTween = TweenService:Create(RingGradient,
    TweenInfo.new(1.8, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
    { Rotation = 360 })
local function setRingActive(on)
    if on then RingTween:Play() else RingTween:Pause() end
end
FloatButton:GetPropertyChangedSignal("Visible"):Connect(function()
    setRingActive(FloatButton.Visible)
end)

local fullSize = Main.Size
ConfigCore.MinimizeMenu = function()
    fullSize = Main.Size
    FloatButton.Visible = true
    if CUQYPUQYState.AnimatedHide then CUQYPUQYState.AnimatedHide() else Main.Visible = false end
end
ConfigCore.ToggleMinimizeMenu = function()
    if Main.Visible then
        ConfigCore.MinimizeMenu()
    else
        Main.Size = fullSize
        Main.Visible = true
        FloatButton.Visible = false
    end
end
Minimize.MouseButton1Click:Connect(ConfigCore.MinimizeMenu)

-- floating button: bisa digeser, klik (tanpa geser) = buka UI
local fDragging, fMoved = false, false
local fStart, fPosStart
FloatButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        fDragging, fMoved = true, false
        fStart = input.Position
        fPosStart = FloatButton.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if fDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - fStart
        if d.Magnitude > 6 then fMoved = true end
        if fMoved then
            FloatButton.Position = UDim2.new(fPosStart.X.Scale, fPosStart.X.Offset + d.X, fPosStart.Y.Scale, fPosStart.Y.Offset + d.Y)
        end
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if fDragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        fDragging = false
        if not fMoved then
            -- klik tombol floating = buka menu; klik lagi = tutup menu (tombol floating tetap tampil)
            if Main.Visible then
                fullSize = Main.Size
                if CUQYPUQYState.AnimatedHide then CUQYPUQYState.AnimatedHide() else Main.Visible = false end
            else
                Main.Size = fullSize
                Main.Visible = true
            end
        end
    end
end)
Close.MouseButton1Click:Connect(function()
    pcall(function() ConfigCore.Manager.SaveLastSettings() end)
    ConfigCore.UserClosed = true -- hanya tombol X ini yang boleh menghapus menu
    if CUQYPUQYState.AnimatedHide then
        CUQYPUQYState.AnimatedHide(function() ScreenGui:Destroy() end)
    else
        ScreenGui:Destroy()
    end
end)

-- animasi slow-mo & smooth: efek tekan di semua tombol + menu "pop" halus saat dibuka.
-- Dibungkus fungsi sendiri supaya tidak menambah jumlah local di script utama.
;(function()
    local TS = game:GetService("TweenService")
    local UIS = game:GetService("UserInputService")
    local skip = { [FloatButton] = true, [ResizeGrip] = true }

    local function isPress(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
    end

    local PRESS_FLASH = false -- kilatan putih saat tombol ditekan: dimatikan (ganti true untuk menyalakan lagi)

    local function hook(button)
        if not PRESS_FLASH then return end
        if skip[button] or button:GetAttribute("PressAnim") then return end
        button:SetAttribute("PressAnim", true)
        local flash, current
        local pressed = false

        local function getFlash()
            if flash and flash.Parent then return flash end
            flash = Instance.new("Frame")
            flash.Name = "PressFlash"
            flash.BackgroundColor3 = Color3.new(1, 1, 1)
            flash.BackgroundTransparency = 1
            flash.BorderSizePixel = 0
            flash.Active = false
            flash.Size = UDim2.fromScale(1, 1)
            flash.ZIndex = button.ZIndex + 5
            local corner = button:FindFirstChildOfClass("UICorner")
            if corner then
                local c = Instance.new("UICorner")
                c.CornerRadius = corner.CornerRadius
                c.Parent = flash
            end
            flash.Parent = button
            return flash
        end

        local function eligible()
            local size = button.AbsoluteSize
            if size.X > 260 or size.Y > 60 or size.Y < 16 then return false end -- area klik besar / slider
            if button.BackgroundTransparency >= 0.95 and #button:GetChildren() == 0 then return false end
            return true
        end

        local function fadeTo(transparency, duration, style, direction)
            if current then pcall(function() current:Cancel() end) end
            current = TS:Create(getFlash(), TweenInfo.new(UIAnimationsEnabled and duration or 0, style, direction), { BackgroundTransparency = transparency })
            current:Play()
        end

        local function release()
            if not pressed then return end
            pressed = false
            fadeTo(1, 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) -- lepas: memudar pelan (slow-mo)
        end

        button.InputBegan:Connect(function(input)
            if isPress(input) and eligible() then
                pressed = true
                fadeTo(0.82, 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            end
        end)
        button.InputEnded:Connect(function(input)
            if isPress(input) then release() end
        end)
        button.MouseLeave:Connect(release)
    end

    for _, d in ipairs(ScreenGui:GetDescendants()) do
        if d:IsA("GuiButton") then hook(d) end
    end
    ScreenGui.DescendantAdded:Connect(function(d)
        if d:IsA("GuiButton") then task.defer(hook, d) end
    end)

    -- menu "pop" halus tiap kali dibuka (dari tombol floating)
    local openBase, openTween
    Main:GetPropertyChangedSignal("Visible"):Connect(function()
        if not Main.Visible or not UIAnimationsEnabled then return end
        if openTween and openTween.PlaybackState == Enum.PlaybackState.Playing then
            openTween:Cancel()
        else
            openBase = UIScale.Scale
        end
        local target = openBase
        UIScale.Scale = target * 0.86
        openTween = TS:Create(UIScale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = target })
        openTween:Play()
    end)

    -- menu "shrink" halus tiap kali ditutup (minimize / klik floating / tombol X)
    local closing, pendingDone = false, {}
    CUQYPUQYState.AnimatedHide = function(done)
        if done then table.insert(pendingDone, done) end
        if closing then return end
        local function flush()
            local list = pendingDone
            pendingDone = {}
            for _, fn in ipairs(list) do pcall(fn) end
        end
        if not Main.Visible or not UIAnimationsEnabled then
            Main.Visible = false
            flush()
            return
        end
        closing = true
        local mid = openTween and openTween.PlaybackState == Enum.PlaybackState.Playing
        if mid then openTween:Cancel() end
        local base = (mid and openBase) or UIScale.Scale
        local t = TS:Create(UIScale, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = base * 0.86 })
        t.Completed:Connect(function()
            Main.Visible = false
            UIScale.Scale = base
            closing = false
            flush()
        end)
        t:Play()
    end
end)()

-- anti-hilang: menu & tombol floating tetap ada saat mati / respawn / game membersihkan GUI.
-- Kalau menu dilepas dari parent-nya (Parent = nil) atau dimatikan (Enabled = false), langsung dipulihkan.
-- Hanya tombol X di menu yang boleh menutupnya (ConfigCore.UserClosed).
;(function()
    local function restore()
        if ConfigCore.UserClosed then return true end
        if ScreenGui.Parent ~= GUIParent then
            pcall(function() ScreenGui.Parent = GUIParent end)
        end
        if ScreenGui.Parent == nil then
            pcall(function() ScreenGui.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui") end)
        end
        if ScreenGui.Parent ~= nil and not ScreenGui.Enabled then
            ScreenGui.Enabled = true
        end
        return ScreenGui.Parent ~= nil
    end

    ScreenGui.AncestryChanged:Connect(function() task.defer(restore) end)
    ScreenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
        if not ScreenGui.Enabled and not ConfigCore.UserClosed then ScreenGui.Enabled = true end
    end)
    LocalPlayer.CharacterAdded:Connect(function() task.defer(restore) end)

    task.spawn(function()
        local failed = 0
        while not ConfigCore.UserClosed do
            task.wait(0.5)
            if restore() then failed = 0 else failed = failed + 1 end
            if failed >= 6 then break end -- instance sudah di-Destroy oleh game, tidak bisa dipulihkan
        end
    end)
end)()

-- tombol gembok: kunci posisi + ukuran window (drag & resize dimatikan)
local function refreshLock()
    for _, c in ipairs(LockBtn:GetChildren()) do
        if not c:IsA("UICorner") then c:Destroy() end
    end
    local ic = addIcon(LockBtn, locked and "lock" or "lock-open", 16, locked and Theme.Text or Theme.Muted, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
    if ic:IsA("TextLabel") then
        ic.Text = locked and "L" or "U"
        ic.TextSize = 13
    end
    LockBtn.BackgroundTransparency = locked and 0 or 1
    LockBtn.BackgroundColor3 = Theme.Hover
    ResizeGrip.Visible = not locked
end
corner(LockBtn, 6)
LockBtn.MouseButton1Click:Connect(function()
    locked = not locked
    if locked then
        dragging = false
        resizing = false
    end
    refreshLock()
end)




-- === Added cuqy Ror survivor feature engines ===
local function CUQYPUQY_Notify(...) end


-- ============================================================
-- ORIGINAL cuqy ROR KILLER BACKENDS
-- The feature engines below are copied from cuqyrorrrrr.lua.
-- Only the UI layer is adapted to the existing cuqy UI.
-- ============================================================
local KillerCoreOK, KillerCoreError = xpcall(function()
do
    local W = getgenv()
    local VD = W.CUQYPUQYKillerState or {}
    W.CUQYPUQYKillerState = VD
    local Workspace = workspace
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local LocalPlayer = Players.LocalPlayer

    local function TeamIs(plr, role)
        local name = plr and plr.Team and string.lower(plr.Team.Name or "") or ""
        return string.find(name, string.lower(role), 1, true) ~= nil
    end
    local function GetRole()
        if TeamIs(LocalPlayer, "Killer") then return "Killer" end
        if TeamIs(LocalPlayer, "Survivor") then return "Survivor" end
        return nil
    end
    local function VD_Notify(title, content, duration)
        CUQYPUQY_Notify(title, content, duration or 2)
    end

    -- Integrated Silent Flask backend.
            do
            VD.FLASK_SilentAim    = VD.FLASK_SilentAim    or false
            VD.FLASK_ShowBeam     = VD.FLASK_ShowBeam     ~= false
            VD.FLASK_ShowLanding  = VD.FLASK_ShowLanding  ~= false
            VD.FLASK_Predict      = VD.FLASK_Predict      ~= false
            VD.FLASK_Speed        = VD.FLASK_Speed        or 90
            VD.FLASK_Gravity      = VD.FLASK_Gravity      or 196
            VD.FLASK_LeadMult     = VD.FLASK_LeadMult     or 1.0
            VD.FLASK_Range        = VD.FLASK_Range        or 200
            VD.FLASK_BeamColor    = VD.FLASK_BeamColor    or Color3.fromRGB(255, 255, 255)
            VD.FLASK_AccentColor  = VD.FLASK_AccentColor  or Color3.fromRGB(25, 25, 25)
            local FlaskState = { Target = nil, PredictedPos = nil, BeamPart = nil, AccentPart = nil, LandingRing = nil }
            local function Flask_GetTarget()
                local myChar = LocalPlayer.Character
                local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                if not myRoot then return nil end
                local maxR = tonumber(VD.FLASK_Range) or 200
                local best, bd = nil, math.huge
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and TeamIs(p, "Survivor") and p.Character then
                        local hum = p.Character:FindFirstChildOfClass("Humanoid")
                        local root = p.Character:FindFirstChild("HumanoidRootPart")
                        if hum and hum.Health > 0 and root then
                            local d = (root.Position - myRoot.Position).Magnitude
                            if d <= maxR and d < bd then
                                bd = d; best = { Player = p, Root = root, Char = p.Character }
                            end
                        end
                    end
                end
                return best
            end
            local function Flask_GetHandOrigin()
                local c = LocalPlayer.Character
                if not c then return nil end
                return c:FindFirstChild("LeftHand") or c:FindFirstChild("Left Arm")
                    or c:FindFirstChild("RightHand") or c:FindFirstChild("Right Arm")
                    or c:FindFirstChild("HumanoidRootPart")
            end
            local function Flask_PredictLanding(origin, targetRoot)
                local targetPos = targetRoot.Position
                local speed   = tonumber(VD.FLASK_Speed)   or 90
                local gravity = tonumber(VD.FLASK_Gravity) or 196
                local lead    = tonumber(VD.FLASK_LeadMult) or 1.0
                if not VD.FLASK_Predict then return targetPos end
                local tv = targetRoot.AssemblyLinearVelocity or Vector3.zero
                local horizVel = Vector3.new(tv.X, 0, tv.Z)
                local dist = (targetPos - origin).Magnitude
                local time = dist / speed
                local predicted = targetPos
                for _ = 1, 3 do
                    predicted = targetPos + horizVel * time * lead
                    local nd = (predicted - origin).Magnitude
                    time = nd / speed
                end
                local drop = 0.5 * gravity * (time * time)
                return predicted + Vector3.new(0, drop, 0)
            end
            local function Flask_ClearVisuals()
                if FlaskState.BeamPart then pcall(function() FlaskState.BeamPart:Destroy() end); FlaskState.BeamPart = nil end
                if FlaskState.AccentPart then pcall(function() FlaskState.AccentPart:Destroy() end); FlaskState.AccentPart = nil end
                if FlaskState.LandingRing then pcall(function() FlaskState.LandingRing:Destroy() end); FlaskState.LandingRing = nil end
            end
            local function Flask_HideVisuals()
                if FlaskState.BeamPart then FlaskState.BeamPart.Transparency = 1 end
                if FlaskState.AccentPart then FlaskState.AccentPart.Transparency = 1 end
                if FlaskState.LandingRing then FlaskState.LandingRing.Transparency = 1 end
            end
            local function Flask_EnsureBeamParts()
                if not FlaskState.BeamPart or not FlaskState.BeamPart.Parent then
                    local beam = Instance.new("Part")
                    beam.Name = "cuqyFlaskBeam"
                    beam.Anchored = true
                    beam.CanCollide = false
                    beam.CanTouch = false
                    beam.CanQuery = false
                    beam.CastShadow = false
                    beam.Material = Enum.Material.Neon
                    beam.Color = VD.FLASK_BeamColor or Color3.fromRGB(255, 255, 255)
                    beam.Transparency = 0.2
                    beam.Parent = Workspace
                    FlaskState.BeamPart = beam
                end
                if not FlaskState.AccentPart or not FlaskState.AccentPart.Parent then
                    local accent = Instance.new("Part")
                    accent.Name = "cuqyFlaskBeamAccent"
                    accent.Anchored = true
                    accent.CanCollide = false
                    accent.CanTouch = false
                    accent.CanQuery = false
                    accent.CastShadow = false
                    accent.Material = Enum.Material.SmoothPlastic
                    accent.Color = VD.FLASK_AccentColor or Color3.fromRGB(25, 25, 25)
                    accent.Transparency = 0.35
                    accent.Parent = Workspace
                    FlaskState.AccentPart = accent
                end
                if FlaskState.BeamPart then FlaskState.BeamPart.Color = VD.FLASK_BeamColor or Color3.fromRGB(255, 255, 255) end
                if FlaskState.AccentPart then FlaskState.AccentPart.Color = VD.FLASK_AccentColor or Color3.fromRGB(25, 25, 25) end
            end
            local function Flask_UpdateBeam(origin, landing)
                Flask_EnsureBeamParts()
                local dir = landing - origin
                local dist = dir.Magnitude
                if dist < 0.1 then return end
                local mid = (origin + landing) / 2
                local cf = CFrame.lookAt(mid, landing)
                FlaskState.BeamPart.Size = Vector3.new(0.12, 0.12, dist)
                FlaskState.BeamPart.CFrame = cf
                FlaskState.BeamPart.Transparency = 0.2
                FlaskState.AccentPart.Size = Vector3.new(0.22, 0.22, dist)
                FlaskState.AccentPart.CFrame = cf
                FlaskState.AccentPart.Transparency = 0.35
            end
            local function Flask_UpdateLanding(pos)
                if not VD.FLASK_ShowLanding then
                    if FlaskState.LandingRing then FlaskState.LandingRing.Transparency = 1 end
                    return
                end
                if not FlaskState.LandingRing or not FlaskState.LandingRing.Parent then
                    local ring = Instance.new("Part")
                    ring.Name = "cuqyFlaskLanding"
                    ring.Shape = Enum.PartType.Cylinder
                    ring.Anchored = true
                    ring.CanCollide = false
                    ring.CanTouch = false
                    ring.CanQuery = false
                    ring.CastShadow = false
                    ring.Material = Enum.Material.Neon
                    ring.Color = VD.FLASK_BeamColor or Color3.fromRGB(255, 255, 255)
                    ring.Size = Vector3.new(0.2, 5, 5)
                    ring.Parent = Workspace
                    FlaskState.LandingRing = ring
                end
                FlaskState.LandingRing.Color = VD.FLASK_BeamColor or Color3.fromRGB(255, 255, 255)
                FlaskState.LandingRing.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
                FlaskState.LandingRing.Transparency = 0.35
            end
            RunService.RenderStepped:Connect(function()
                if not VD.FLASK_SilentAim then
                    Flask_HideVisuals()
                    FlaskState.Target = nil
                    FlaskState.PredictedPos = nil
                    return
                end
                if GetRole() ~= "Killer" then Flask_HideVisuals(); return end
                local target = Flask_GetTarget()
                if not target or not target.Root then
                    Flask_HideVisuals(); FlaskState.Target = nil; FlaskState.PredictedPos = nil; return
                end
                local hand = Flask_GetHandOrigin()
                if not hand then return end
                local landing = Flask_PredictLanding(hand.Position, target.Root)
                FlaskState.Target = target
                FlaskState.PredictedPos = landing
                if VD.FLASK_ShowBeam then pcall(Flask_UpdateBeam, hand.Position, landing)
                else
                    if FlaskState.BeamPart then FlaskState.BeamPart.Transparency = 1 end
                    if FlaskState.AccentPart then FlaskState.AccentPart.Transparency = 1 end
                end
                pcall(Flask_UpdateLanding, landing)
            end)
            task.spawn(function()
                pcall(function()
                    local oldNC
                    oldNC = hookmetamethod(game, "__namecall", function(self, ...)
                        if getnamecallmethod() == "FireServer"
                           and self.Name == "ThrowFlask"
                           and VD.FLASK_SilentAim
                           and GetRole() == "Killer"
                           and FlaskState.PredictedPos then
                            local args = {...}
                            if typeof(args[2]) == "Vector3" then
                                local origin = args[2]
                                local aimDir = (FlaskState.PredictedPos - origin)
                                if aimDir.Magnitude > 0.1 then
                                    args[1] = aimDir.Unit
                                    return oldNC(self, unpack(args))
                                end
                            elseif typeof(args[1]) == "Vector3" then
                                local hand = Flask_GetHandOrigin()
                                if hand then
                                    local aimDir = (FlaskState.PredictedPos - hand.Position)
                                    if aimDir.Magnitude > 0.1 then
                                        args[1] = aimDir.Unit
                                        return oldNC(self, unpack(args))
                                    end
                                end
                            end
                        end
                        return oldNC(self, ...)
                    end)
                end)
            end)
            W.Flask_SetEnabled = function(v) VD.FLASK_SilentAim = v and true or false; if not v then Flask_ClearVisuals() end end
            W.Flask_SetBeamColor   = function(c) VD.FLASK_BeamColor = c end
            W.Flask_SetAccentColor = function(c) VD.FLASK_AccentColor = c end
            W.Flask_SetSpeed       = function(v) VD.FLASK_Speed = tonumber(v) or 90 end
            W.Flask_SetGravity     = function(v) VD.FLASK_Gravity = tonumber(v) or 196 end
            W.Flask_SetLead        = function(v) VD.FLASK_LeadMult = tonumber(v) or 1.0 end
            W.Flask_SetRange       = function(v) VD.FLASK_Range = tonumber(v) or 200 end
        end


    -- CUQYPUQY Silent Veil: original CUQYPUQY module with a CUQYPUQY state/UI adapter.
    do
        local Players = game:GetService("Players")
        local RunService = game:GetService("RunService")
        local LP = Players.LocalPlayer
        local unloaded = false

        -- Compatibility surface required by the supplied module.
        -- Marker calls are no-ops because the module already owns its target line/ring visuals.
        local State = {
            Motion = {
                Regress = function(samples, now, window, minSpan)
                    if type(samples) ~= "table" or #samples < 2 then return nil end
                    local first = math.max(1, #samples - 12)
                    local sumT, sumX, sumY, sumZ, count = 0, 0, 0, 0, 0
                    for i = first, #samples do
                        local sample = samples[i]
                        if sample and sample.t and sample.p and now - sample.t <= (window or 0.25) then
                            sumT = sumT + sample.t
                            sumX = sumX + sample.p.X
                            sumY = sumY + sample.p.Y
                            sumZ = sumZ + sample.p.Z
                            count = count + 1
                        end
                    end
                    if count < 2 then return nil end
                    local meanT = sumT / count
                    local meanX, meanY, meanZ = sumX / count, sumY / count, sumZ / count
                    local denom, vx, vy, vz = 0, 0, 0, 0
                    for i = first, #samples do
                        local sample = samples[i]
                        if sample and sample.t and sample.p and now - sample.t <= (window or 0.25) then
                            local dt = sample.t - meanT
                            denom = denom + dt * dt
                            vx = vx + dt * (sample.p.X - meanX)
                            vy = vy + dt * (sample.p.Y - meanY)
                            vz = vz + dt * (sample.p.Z - meanZ)
                        end
                    end
                    if denom <= 1e-6 then return nil end
                    return Vector3.new(vx / denom, vy / denom, vz / denom)
                end,
            },
            ClearMark = function() end,
            SetMark = function() end,
        }

        if type(_G.CUQYPUQYSilentSpearStandaloneUnload) == "function" then
            pcall(_G.CUQYPUQYSilentSpearStandaloneUnload)
        end

        local G = (getgenv and getgenv()) or _G
        if G.CUQYPUQYSilentSpearV4 and G.CUQYPUQYSilentSpearV4.Installed then
            G.CUQYPUQYSilentSpearV4.Installed.namecall = nil
        end

State.SpearObj = (function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local G = (getgenv and getgenv()) or _G

	for _, key in ipairs({ "KinonSpearState", "KinonSpearState2", "KinonSpearState3" }) do
		if G[key] then G[key].Enabled = false end
	end

	local V = G.CUQYPUQYSilentSpearV4
	if V and V.Destroy then pcall(V.Destroy) end
	V = V or { Installed = {} }
	V.Installed = V.Installed or {}
	G.CUQYPUQYSilentSpearV4 = V

	V.Enabled, V.UseDeep = false, false
	V.FOV, V.MaxRange, V.FovAim = 240, 500, true
	V.SpearSpeed, V.Drop, V.Predict = 180, 0.5, true
	V.Dead = false
	V.CurPart, V.CurPoint, V.CurOrigin = nil, nil, nil
	V.TargetChar = nil

	local wrap = newcclosure or function(f) return f end

	local BAL = {
		SpawnOffset    = 3,
		MinChargeTime  = 0.3,
		FullChargeTime = 1,
		YVelClamp      = 14,
		VelMagCap      = 32,
	}

	local function getGravity()
		local g = math.max(0, tonumber(workspace.Gravity) or 196.2)
		return Vector3.new(0, -g * math.clamp(tonumber(V.Drop) or 0.5, 0, 1), 0)
	end

	local function getPingHalf()
		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
		if ok and type(ping) == "number" and ping > 0 then
			return math.clamp(ping * 0.5, 0, 0.25)
		end
		return 0.035
	end

	local function getLatencyLead()
		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
		local oneWay = (ok and type(ping) == "number" and ping > 0) and math.clamp(ping, 0.01, 0.2) or 0.05
		return math.clamp(oneWay * 1.5 + 0.04, 0.06, 0.32)
	end

	local velCache = setmetatable({}, { __mode = "k" })

	local function getSmoothedVelocity(char, hrp)
		local now = tick()
		local c = velCache[char]
		local raw
		if c and c.lastPos and now - c.time > 0.03 and now - c.time < 0.5 then
			raw = (hrp.Position - c.lastPos) / (now - c.time)
			local live = hrp.AssemblyLinearVelocity or Vector3.zero
			if raw.Magnitude > 60 then raw = live end
			local smoothed = c.velocity:Lerp(raw, 0.5)
			if smoothed.Magnitude > BAL.VelMagCap then
				smoothed = smoothed.Unit * BAL.VelMagCap
			end
			velCache[char] = { velocity = smoothed, time = now, lastPos = hrp.Position }
			return smoothed
		end
		raw = hrp.AssemblyLinearVelocity or Vector3.zero
		if raw.Magnitude > BAL.VelMagCap then raw = raw.Unit * BAL.VelMagCap end
		velCache[char] = { velocity = raw, time = now, lastPos = hrp.Position }
		return raw
	end

	local function clampVelY(v)
		return Vector3.new(v.X, math.clamp(v.Y, -BAL.YVelClamp, BAL.YVelClamp), v.Z)
	end

	local function isKillerTeam(char)
		local plr = Players:GetPlayerFromCharacter(char)
		if plr and plr.Team and plr.Team.Name == "Killer" then return true end
		if char:GetAttribute("Role") == "Killer" then return true end
		if char:GetAttribute("IsKiller") == true then return true end
		return false
	end

	local function candidates()
		local list = {}
		local camera = workspace.CurrentCamera
		if not camera then return list end
		local center = camera.ViewportSize / 2
		local myChar = LP.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP then return list end

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and plr.Character and plr.Character ~= myChar then
				local char = plr.Character
				if not isKillerTeam(char) then
					local hum = char:FindFirstChildOfClass("Humanoid")
					local hrp = char:FindFirstChild("HumanoidRootPart")
					if hum and hum.Health > 0 and hrp
					   and not char:GetAttribute("Immobile")
					   and not char:GetAttribute("IsHooked")
					   and not char:GetAttribute("Knocked") then
						local dist = (hrp.Position - myHRP.Position).Magnitude
						if dist <= V.MaxRange then
							local s, onScreen = camera:WorldToViewportPoint(hrp.Position)
							if onScreen and s.Z > 0 then
								local px = (Vector2.new(s.X, s.Y) - center).Magnitude
								if (not V.FovAim) or px <= V.FOV then
									table.insert(list, {
										char = char, hrp = hrp, hum = hum,
										px = px, dist = dist,
										health = hum.Health,
									})
								end
							end
						end
					end
				end
			end
		end
		return list
	end

	local function pick(list)
		if #list == 0 then return nil end
		table.sort(list, function(a, b) return a.px < b.px end)
		local cur = V.TargetChar
		if cur then
			for _, c in ipairs(list) do
				if c.char == cur then
					if c.px <= list[1].px + 18 then return c end
					break
				end
			end
		end
		return list[1]
	end

	local tracker = { char = nil, samples = {} }

	local function trackTarget(char, hrp)
		local now = os.clock()
		if tracker.char ~= char then tracker.char, tracker.samples = char, {} end
		local smp = tracker.samples
		smp[#smp + 1] = { t = now, p = hrp.Position }
		while #smp > 2 and now - smp[1].t > 0.9 do table.remove(smp, 1) end
	end

	local function windowVelocity(smp, window)
		local last = smp[#smp]
		local first = smp[1]
		for i = #smp, 1, -1 do
			if last.t - smp[i].t >= window then first = smp[i]; break end
		end
		local dt = last.t - first.t
		if dt < 0.03 then return nil end
		return (last.p - first.p) / dt
	end

	local INTERACT_ATTR = { "repair", "generator", "heal", "unhook", "rescu", "gate", "interact", "opening", "working", "search", "chest", "sabotage", "cleanse", "totem", "pickup" }
	local INTERACT_ANIM = { "repair", "generator", "heal", "unhook", "rescue", "gate", "search", "chest", "sabotage", "cleanse", "totem", "pickup" }

	local function isInteracting(char)
		local okA, attrs = pcall(function() return char:GetAttributes() end)
		if okA and type(attrs) == "table" then
			for name, value in pairs(attrs) do
				if value == true then
					local n = string.lower(tostring(name))
					if not (n:find("^can") or n:find("^has") or n:find("^allow")) then
						for _, key in ipairs(INTERACT_ATTR) do
							if n:find(key, 1, true) then return true end
						end
					end
				end
			end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local okT, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if okT and tracks then
				for _, tr in ipairs(tracks) do
					local label = ""
					pcall(function()
						label = string.lower(tostring(tr.Name) .. " " .. tostring(tr.Animation and tr.Animation.Name or ""))
					end)
					if label ~= "" then
						for _, key in ipairs(INTERACT_ANIM) do
							if label:find(key, 1, true) then return true end
						end
					end
				end
			end
		end
		return false
	end

	local function stationaryByHistory(char)
		local smp = tracker.samples
		if tracker.char ~= char or #smp < 6 then return false end
		local last = smp[#smp]
		local first
		for i = #smp, 1, -1 do
			if last.t - smp[i].t >= 0.5 then first = smp[i]; break end
		end
		if not first then return false end
		local d = last.p - first.p
		return Vector3.new(d.X, 0, d.Z).Magnitude < 0.9
	end

	-- Movement prediction adapted from the supplied CUQYPUQY Instant script.
	-- Combines short/long position-history windows with live assembly velocity.
	local function estimateVelocity(char, hrp)
		local live = hrp.AssemblyLinearVelocity or Vector3.zero
		local liveFlat = Vector3.new(live.X, 0, live.Z)
		local smp = tracker.samples

		if tracker.char == char and #smp >= 4 then
			local vLong = windowVelocity(smp, 0.30)
			local vShort = windowVelocity(smp, 0.14)
			local vNow = windowVelocity(smp, 0.10) or vShort

			if vLong and vShort and vNow then
				local flatLong = Vector3.new(vLong.X, 0, vLong.Z)
				local flatShort = Vector3.new(vShort.X, 0, vShort.Z)
				local flatNow = Vector3.new(vNow.X, 0, vNow.Z)

				local noInput = false
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then
					pcall(function()
						noInput = hum.MoveDirection.Magnitude < 0.05
					end)
				end

				local vel
				if flatNow.Magnitude < 1.2 and liveFlat.Magnitude < 2 then
					vel = Vector3.zero
				elseif noInput and flatShort.Magnitude < 4 and liveFlat.Magnitude < 4 then
					vel = Vector3.zero
				elseif flatShort.Magnitude < flatLong.Magnitude * 0.45
					and liveFlat.Magnitude < flatLong.Magnitude * 0.6 then
					vel = (vNow + live) * 0.5
				else
					local cosA = 1
					if flatLong.Magnitude > 1 and flatShort.Magnitude > 1 then
						cosA = flatLong.Unit:Dot(flatShort.Unit)
					end

					if cosA < 0.5 and liveFlat.Magnitude > 1
						and flatShort.Unit:Dot(liveFlat.Unit) > 0.5 then
						vel = (vNow + live) * 0.5
					else
						vel = vLong * 0.3 + vShort * 0.7
						if liveFlat.Magnitude > 2 then
							vel = vel * 0.6 + live * 0.4
						end
					end
				end

				if vel.Magnitude > BAL.VelMagCap then
					vel = vel.Unit * BAL.VelMagCap
				end
				return vel
			end
		end

		local fallback = live
		if fallback.Magnitude > BAL.VelMagCap then
			fallback = fallback.Unit * BAL.VelMagCap
		end
		return fallback
	end

	local function isAuraMode(char)
		if not char then return false end
		if char:GetAttribute("special") == true or char:GetAttribute("Aura") == true then return true end
		return char:FindFirstChild("Aura") ~= nil
	end

	local function solveThrow(targetChar, origin, chargeTime)
		local hrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
		if not hrp then return nil end

		local dist = (hrp.Position - origin).Magnitude
		local farFactor = math.clamp((dist - 45) / 35, 0, 1)
		local baseSpeed = math.clamp(tonumber(V.SpearSpeed) or 180, 60, 180)
		local speed = baseSpeed + (math.min(150, baseSpeed) - baseSpeed) * farFactor
		local launchSpeed = math.clamp((chargeTime or BAL.FullChargeTime) * speed, 1, speed)
		local gVec = getGravity()
		local gMag = math.abs(gVec.Y)
		local latency = getPingHalf() + 0.07 + 0.07 * farFactor
		local aimPoint = hrp.Position + Vector3.new(0, 0.2, 0)

		local vel = Vector3.zero
		if V.Predict ~= false and not (isInteracting(targetChar) or stationaryByHistory(targetChar)) then
			vel = clampVelY(estimateVelocity(targetChar, hrp))
			if vel.Magnitude > BAL.VelMagCap then
				vel = vel.Unit * BAL.VelMagCap
			end
		end
		local predVel = vel * (1.1 + 0.3 * farFactor)

		local rel = aimPoint + predVel * latency - origin
		local t = math.max(0.04, rel.Magnitude / launchSpeed)
		local ballisticOK = true

		for _ = 1, 5 do
			local toTarget = aimPoint + predVel * (t + latency) - origin
			local hMag = Vector3.new(toTarget.X, 0, toTarget.Z).Magnitude
			local yOff = toTarget.Y
			local a = 0.25 * gMag * gMag
			local b = yOff * gMag - launchSpeed * launchSpeed
			local c = hMag * hMag + yOff * yOff
			local disc = b * b - 4 * a * c
			if gMag < 0.001 then
				t = math.max(0.04, toTarget.Magnitude / launchSpeed)
			elseif disc >= 0 then
				local r = (-b - math.sqrt(disc)) / (2 * a)
				if r > 0 then t = math.sqrt(r) else t = math.max(0.04, toTarget.Magnitude / launchSpeed) end
			else
				ballisticOK = false
				t = math.max(0.04, toTarget.Magnitude / launchSpeed)
				break
			end
		end

		local finalAim = aimPoint + predVel * (t + latency)
		local finalRel = finalAim - origin

		if not ballisticOK and gMag > 0.001 then
			local flat = Vector3.new(finalRel.X, 0, finalRel.Z)
			local flatDir = flat.Magnitude > 0.001 and flat.Unit or Vector3.new(0, 0, -1)
			local num = launchSpeed * launchSpeed - 2 * gMag * finalRel.Y
			local angle = num > 0 and math.atan(launchSpeed / math.sqrt(num)) or math.rad(45)
			local dir = (flatDir * math.cos(angle) + Vector3.new(0, math.sin(angle), 0)).Unit
			return dir, dir * launchSpeed, launchSpeed, finalAim
		end

		local dirVec = (finalRel - 0.5 * gVec * t * t) / t
		return dirVec.Unit, dirVec, launchSpeed, finalAim
	end

	local function isSpearActive(char)
		if not char then return false end
		local morph = char:GetAttribute("MorphedKiller")
		if morph == "Veil" or char:GetAttribute("Veil") == true then return true end
		if char:GetAttribute("spearmode") == true then return true end
		if char:GetAttribute("VeilSpearEquipped") == true then return true end
		local spear = char:FindFirstChild("Spear")
		if spear then
			local inner = spear:FindFirstChild("Spear")
			if inner and inner:IsA("BasePart") then return inner.Transparency < 0.5 end
			return true
		end
		return false
	end

	local endAttackCache, endAttackAnims, endAttackSearched = nil, nil, false

	local function ensureChargeFn()
		local char = LP.Character
		local anims = char and char:FindFirstChild("Animations")
		if not anims then return end
		if type(getgc) ~= "function" or type(getupvalues) ~= "function" then return end
		if endAttackAnims ~= anims then
			endAttackAnims, endAttackCache, endAttackSearched = anims, nil, false
		end
		if endAttackCache or endAttackSearched then return end
		endAttackSearched = true
		pcall(function()
			for _, fn in ipairs(getgc()) do
				if type(fn) == "function" and (not islclosure or islclosure(fn)) then
					if debug.info(fn, "n") == "endAttack" and getfenv(fn).script == anims then
						endAttackCache = fn
						break
					end
				end
			end
		end)
	end

	local function getChargeTime()
		if not endAttackCache then return BAL.FullChargeTime end
		local ok, ups = pcall(getupvalues, endAttackCache)
		if ok and ups then
			local isThrown = ups[2] == true
			local startTime = tonumber(ups[9]) or 0
			if isThrown and startTime > 0 then
				return math.max(BAL.MinChargeTime, workspace:GetServerTimeNow() - startTime)
			end
		end
		return BAL.FullChargeTime
	end

	local viewDelayFn = nil
	task.spawn(function()
		for _ = 1, 40 do
			if unloaded or V.Dead or viewDelayFn then return end
			pcall(function()
				local mods = ReplicatedStorage:FindFirstChild("Modules")
				local world = mods and mods:FindFirstChild("World")
				local vis = world and world:FindFirstChild("ProjectileVisualsClient")
				if vis and vis:IsA("ModuleScript") then
					local m = require(vis)
					if m and type(m.viewDelay) == "function" then viewDelayFn = m.viewDelay end
				end
			end)
			task.wait(0.25)
		end
	end)
	task.spawn(function()
		while not unloaded and not V.Dead do
			if V.Enabled then pcall(ensureChargeFn) end
			task.wait(0.5)
		end
	end)

	local TRAIL_LIFETIME = 1.8
	local function showTrail(origin, dir, speed)
		if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.01 then return end
		speed = tonumber(speed) or 180
		task.spawn(function()
			local gravity = getGravity()
			local v0 = dir.Unit * speed
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.RespectCanCollide = true
			local ignore = {}
			if LP.Character then table.insert(ignore, LP.Character) end
			params.FilterDescendantsInstances = ignore

			local points = { origin }
			local prev = origin
			local steps, dt = 160, 0.0175
			for i = 1, steps do
				local tt = i * dt
				local nxt = origin + v0 * tt + 0.5 * gravity * tt * tt
				local delta = nxt - prev
				local stop = false
				if delta.Magnitude > 0.01 then
					local hit = workspace:Raycast(prev, delta, params)
					if hit then nxt = hit.Position; stop = true end
				end
				table.insert(points, nxt)
				prev = nxt
				if stop then break end
			end
			if #points < 2 then return end

			-- Build one continuous cubic-Bezier Beam per layer. This removes
			-- the visible joints caused by hundreds of tiny Beam instances.
			local folder = Instance.new("Folder")
			folder.Name = "CUQYPUQY_SpearTrail"
			folder.Parent = workspace

			local terrain = workspace.Terrain
			local p0, p3 = points[1], points[#points]
			local totalTime = (#points - 1) * dt
			local quadraticControl = origin + v0 * (totalTime * 0.5)
			local control0 = p0 + (quadraticControl - p0) * (2 / 3)
			local control1 = p3 + (quadraticControl - p3) * (2 / 3)

			local function makeRightFacingFrame(position, direction)
				local right = direction.Magnitude > 0.001 and direction.Unit or Vector3.xAxis
				local referenceUp = math.abs(right:Dot(Vector3.yAxis)) > 0.98 and Vector3.xAxis or Vector3.yAxis
				local back = right:Cross(referenceUp).Unit
				local up = back:Cross(right).Unit
				return CFrame.fromMatrix(position, right, up, back)
			end

			local startAttachment = Instance.new("Attachment")
			startAttachment.Name = "TrailStart"
			startAttachment.Parent = terrain
			startAttachment.WorldCFrame = makeRightFacingFrame(p0, control0 - p0)

			local endAttachment = Instance.new("Attachment")
			endAttachment.Name = "TrailEnd"
			endAttachment.Parent = terrain
			endAttachment.WorldCFrame = makeRightFacingFrame(p3, control1 - p3)

			local cam = workspace.CurrentCamera
			local camPos = cam and cam.CFrame.Position or origin
			local k0 = math.clamp((p0 - camPos).Magnitude / 40, 1, 5)
			local k1 = math.clamp((p3 - camPos).Magnitude / 40, 1, 5)

			local function makeBeam(name, color, width0, width1, transparency, emission)
				local b = Instance.new("Beam")
				b.Name = name
				b.Attachment0, b.Attachment1 = startAttachment, endAttachment
				b.CurveSize0 = (control0 - p0).Magnitude
				b.CurveSize1 = (control1 - p3).Magnitude
				b.Color = ColorSequence.new(color)
				b.LightEmission = emission
				b.LightInfluence = 0
				b.FaceCamera = true
				b.Segments = 64
				b.Width0, b.Width1 = width0, width1
				b.Transparency = NumberSequence.new(transparency)
				b.Parent = folder
				return b
			end

			-- Two soft purple halo layers create a broad light bloom around
			-- the solid core, while the thin dark layer keeps the trail defined.
			local outerGlow = makeBeam(
				"WidePurpleLightBloom",
				Color3.fromRGB(135, 55, 255),
				3.15 * k0, 2.05 * k1, 0.62, 1
			)
			local innerGlow = makeBeam(
				"SoftPurpleInnerGlow",
				Color3.fromRGB(190, 105, 255),
				2.25 * k0, 1.48 * k1, 0.38, 1
			)
			local outline = makeBeam(
				"DarkSmoothOutline",
				Color3.fromRGB(8, 6, 14),
				1.65 * k0, 1.08 * k1, 0.08, 0.7
			)
			local beam = makeBeam(
				"ContinuousPurpleCore",
				Color3.fromRGB(205, 135, 255),
				1.55 * k0, 1.04 * k1, 0.02, 1
			)

			local start = os.clock()
			while folder.Parent and not unloaded do
				local alpha = (os.clock() - start) / TRAIL_LIFETIME
				if alpha >= 1 then break end
				local function fadeFrom(base)
					return NumberSequence.new(math.clamp(base + alpha * (1 - base), 0, 1))
				end
				outerGlow.Transparency = fadeFrom(0.62)
				innerGlow.Transparency = fadeFrom(0.38)
				outline.Transparency = fadeFrom(0.08)
				beam.Transparency = fadeFrom(0.02)
				RunService.Heartbeat:Wait()
			end
			if folder.Parent then folder:Destroy() end
			startAttachment:Destroy()
			endAttachment:Destroy()
		end)
	end

	local function applyPayload(payload, origin, dir, speed)
		payload.Origin = origin
		payload.Direction = dir
		if payload.Velocity ~= nil then payload.Velocity = dir * speed end
		if viewDelayFn then
			pcall(function() payload.ViewDelay = viewDelayFn(origin, dir) end)
		end
	end

	V.NamecallHandler = function(old, self, ...)
		local method = getnamecallmethod()
		if not V.Enabled or (method ~= "FireServer" and method ~= "fireServer") then
			return old(self, ...)
		end
		local isSpear = false
		pcall(function()
			isSpear = typeof(self) == "Instance" and string.lower(self.Name) == "spearthrow"
		end)
		if not isSpear then
			if setnamecallmethod then pcall(setnamecallmethod, method) end
			return old(self, ...)
		end
		if checkcaller and checkcaller() then
			if setnamecallmethod then pcall(setnamecallmethod, method) end
			return old(self, ...)
		end

		local args = table.pack(...)
		local trailOrigin, trailDir, trailSpeed

		pcall(function()
			local char = LP.Character
			if not char or not isSpearActive(char) then return end
			local camera = workspace.CurrentCamera
			if not camera then return end
			local payload = type(args[1]) == "table" and args[1] or nil

			local origin
			if payload and typeof(payload.Origin) == "Vector3" then
				origin = payload.Origin
			elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
				origin = args[1]
			elseif typeof(args[1]) == "Vector3" and type(args[2]) == "number" and typeof(args[3]) == "Vector3" then
				origin = args[3]
			else
				origin = camera.CFrame.Position + camera.CFrame.LookVector * BAL.SpawnOffset
			end

			local speedForm = payload == nil and typeof(args[1]) == "Vector3" and type(args[2]) == "number"
			local charge = speedForm and BAL.FullChargeTime or getChargeTime()
			local target = V.TargetChar
			local redirected = false

			if target and target.Parent then
				local dir, _, speed = solveThrow(target, origin, charge)
				if dir then
					trailOrigin, trailDir, trailSpeed = origin, dir, speed
					if payload then
						local ok = pcall(applyPayload, payload, origin, dir, speed)
						if ok then redirected = true
						else
							local clone = table.clone and table.clone(payload) or nil
							if clone and pcall(applyPayload, clone, origin, dir, speed) then
								args[1] = clone
								redirected = true
							end
						end
					elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
						args[1], args[2] = origin, dir
						redirected = true
					elseif speedForm then
						args[1], args[2] = dir, speed
						redirected = true
					elseif typeof(args[1]) == "Vector3" then
						args[1] = dir
						redirected = true
					end
				end
			end

			if not redirected then
				trailOrigin, trailDir, trailSpeed = nil, nil, nil
				if payload and typeof(payload.Direction) == "Vector3" then
					trailOrigin = origin
					trailDir = payload.Direction
					trailSpeed = typeof(payload.Velocity) == "Vector3" and payload.Velocity.Magnitude
						or math.clamp(charge * (tonumber(V.SpearSpeed) or 180), 1, 200)
				elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
					trailOrigin, trailDir = args[1], args[2]
					trailSpeed = math.clamp(charge * (tonumber(V.SpearSpeed) or 180), 1, 200)
				end
			end
		end)

		if setnamecallmethod then pcall(setnamecallmethod, method) end
		if setnamecallmethod then pcall(setnamecallmethod, method) end
		local ret = old(self, unpack(args, 1, args.n))
		if trailOrigin then task.defer(showTrail, trailOrigin, trailDir, trailSpeed) end
		return ret
	end

	local function guiParent()
		local parent
		pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
		return parent or LP:WaitForChild("PlayerGui")
	end

	local sg = Instance.new("ScreenGui")
	sg.Name = "CUQYPUQYSilentSpear"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = guiParent()

	local targetHighlight

	local function clearTargetIndicator()
		if targetHighlight then targetHighlight:Destroy(); targetHighlight = nil end
	end

	local function showTargetIndicator(char)
		if not char or not char.Parent then
			clearTargetIndicator()
			return
		end

		if not targetHighlight or targetHighlight.Parent ~= char then
			clearTargetIndicator()
			targetHighlight = Instance.new("Highlight")
			targetHighlight.Name = "CUQYPUQY_Veil_FOV_Target"
			targetHighlight.Adornee = char
			targetHighlight.FillColor = Color3.fromRGB(255, 35, 35)
			targetHighlight.OutlineColor = Color3.fromRGB(255, 35, 35)
			targetHighlight.FillTransparency = 0.78
			targetHighlight.OutlineTransparency = 0
			targetHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			targetHighlight.Parent = char
		end
	end

	local function hideVisuals()
		clearTargetIndicator()
		pcall(State.ClearMark, "spear")
	end

	V.DestroyEsp = function()
		V.TargetChar = nil
		rawset(_G, "CUQYPUQY_SilentVeilFOVTarget", nil)
		V.CurPart, V.CurPoint, V.CurOrigin = nil, nil, nil
		hideVisuals()
		tracker.char, tracker.samples = nil, {}
	end

	V.RenderConn = RunService.RenderStepped:Connect(function()
		if unloaded or not V.Enabled then
			rawset(_G, "CUQYPUQY_SilentVeilFOVTarget", nil)
			if V.TargetChar then V.DestroyEsp() end
			return
		end

		local t = pick(candidates())
		local nowC = os.clock()
		if t then
			V.LastT, V.LastSeen = t, nowC
		elseif V.LastT and nowC - (V.LastSeen or 0) < 0.3 then
			local lt = V.LastT
			local lh = lt.hum
			if lt.hrp and lt.hrp.Parent and lh and lh.Parent and lh.Health > 0 then t = lt end
		end
		V.TargetChar = t and t.char or nil
		V.CurPart = t and t.hrp or nil
		rawset(_G, "CUQYPUQY_SilentVeilFOVTarget", (t and t.px <= (tonumber(V.FOV) or 240)) and t.char or nil)

		if not (LP.Team and LP.Team.Name == "Killer") then
			rawset(_G, "CUQYPUQY_SilentVeilFOVTarget", nil)
			hideVisuals()
			return
		end

		if V.TargetChar then
			trackTarget(V.TargetChar, t.hrp)
			-- The red marker is strictly limited to the configured FOV radius,
			-- even when FOV filtering for aim selection is switched off.
			if t.px <= (tonumber(V.FOV) or 240) then
				showTargetIndicator(V.TargetChar)
			else
				clearTargetIndicator()
			end
		else
			hideVisuals()
			tracker.char, tracker.samples = nil, {}
		end
	end)

	V.Destroy = function()
		V.Enabled = false
		V.Dead = true
		if V.RenderConn then pcall(function() V.RenderConn:Disconnect() end); V.RenderConn = nil end
		paintName(lastNamed, false)
		pcall(State.ClearMark, "spear")
		clearTargetIndicator()
		pcall(function() ring:Destroy() end)
		pcall(function() sg:Destroy() end)
		V.TargetChar = nil
		V.CurPart, V.CurPoint, V.CurOrigin = nil, nil, nil
	end

	if not V.Installed.namecall and hookmetamethod and getnamecallmethod then
		pcall(function()
			local old
			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local method = getnamecallmethod()
				if method == "FireServer" or method == "fireServer" then
					local fr = State.FlashRemote
					if fr and self == fr and State.FlashSetActive then
						local fa = { ... }
						pcall(State.FlashSetActive, fa[2] == true, fa[1])
						if setnamecallmethod then pcall(setnamecallmethod, method) end
					end
					if State.AntiBlindOn and not (checkcaller and checkcaller()) and State.IsKillerNow and State.IsKillerNow() then
						local blockBlind = false
						pcall(function()
							local n = string.lower(tostring(self:GetFullName()))
							if n:find("blind", 1, true) then blockBlind = true end
						end)
						if blockBlind then return nil end
						if setnamecallmethod then pcall(setnamecallmethod, method) end
					end
					local ns = State.NoSlow
					if ns and (ns.K or ns.S) and not (checkcaller and checkcaller()) then
						local block = false
						pcall(function()
							if self.Name == "Fall" and self.Parent and self.Parent.Name == "Mechanics" then
								block = true
							end
						end)
						if block then return nil end
						if setnamecallmethod then pcall(setnamecallmethod, method) end
					end
				end
				local handler = V.NamecallHandler
				if handler then return handler(old, self, ...) end
				return old(self, ...)
			end))
			V.Installed.namecall = true
		end)
	end
	V.HookOk = V.Installed.namecall == true

	return V
end)()

        local V = G.CUQYPUQYSilentSpearV4

        -- Additive Silent Veil FOV overlay; target-selection code remains untouched.
        if V then
            V.ShowFOVCircle = V.ShowFOVCircle == true
            local overlayParent
            pcall(function()
                if type(gethui) == "function" then overlayParent = gethui() end
            end)
            overlayParent = overlayParent or LP:WaitForChild("PlayerGui")

            local oldOverlay = overlayParent:FindFirstChild("CUQYPUQY_SilentVeil_FOV")
            if oldOverlay then oldOverlay:Destroy() end

            local overlayGui = Instance.new("ScreenGui")
            overlayGui.Name = "CUQYPUQY_SilentVeil_FOV"
            overlayGui.ResetOnSpawn = false
            overlayGui.IgnoreGuiInset = true
            overlayGui.DisplayOrder = 20
            overlayGui.Parent = overlayParent

            local fovCircle = Instance.new("Frame")
            fovCircle.Name = "FOVCircle"
            fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
            fovCircle.Position = UDim2.fromScale(0.5, 0.5)
            fovCircle.Size = UDim2.fromOffset((tonumber(V.FOV) or 240) * 2, (tonumber(V.FOV) or 240) * 2)
            fovCircle.BackgroundTransparency = 1
            fovCircle.BorderSizePixel = 0
            fovCircle.Visible = false
            fovCircle.Parent = overlayGui

            local fovCorner = Instance.new("UICorner")
            fovCorner.CornerRadius = UDim.new(1, 0)
            fovCorner.Parent = fovCircle

            local fovStroke = Instance.new("UIStroke")
            fovStroke.Color = Color3.fromRGB(0, 255, 90)
            fovStroke.Thickness = 1.15
            fovStroke.Transparency = 0
            fovStroke.Parent = fovCircle

            local fovInner = Instance.new("Frame")
            fovInner.Name = "PurpleInnerRing"
            fovInner.AnchorPoint = Vector2.new(0.5, 0.5)
            fovInner.Position = UDim2.fromScale(0.5, 0.5)
            fovInner.Size = UDim2.new(1, -4, 1, -4)
            fovInner.BackgroundTransparency = 1
            fovInner.BorderSizePixel = 0
            fovInner.Parent = fovCircle
            Instance.new("UICorner", fovInner).CornerRadius = UDim.new(1, 0)
            local fovInnerStroke = Instance.new("UIStroke")
            fovInnerStroke.Color = Color3.fromRGB(0, 255, 90)
            fovInnerStroke.Thickness = 2.5
            fovInnerStroke.Transparency = 0
            fovInnerStroke.Parent = fovInner

            local fovRender
            fovRender = RunService.RenderStepped:Connect(function()
                if not overlayGui.Parent then
                    if fovRender then fovRender:Disconnect() end
                    return
                end
                local camera = workspace.CurrentCamera
                if camera then
                    local radius = math.clamp(tonumber(V.FOV) or 240, 30, 600)
                    fovCircle.Position = UDim2.fromOffset(
                        camera.ViewportSize.X / 2,
                        camera.ViewportSize.Y / 2
                    )
                    fovCircle.Size = UDim2.fromOffset(radius * 2, radius * 2)
                    fovCircle.Visible = V.ShowFOVCircle == true
                else
                    fovCircle.Visible = false
                end
            end)

            V.SetShowFOVCircle = function(enabled)
                V.ShowFOVCircle = enabled == true
                fovCircle.Visible = V.ShowFOVCircle
            end
            V.DestroyFOVCircle = function()
                if fovRender then fovRender:Disconnect(); fovRender = nil end
                if overlayGui then overlayGui:Destroy() end
            end
        end

        if V then
            local Settings = setmetatable({}, {
                __index = function(_, key)
                    if key == "Enabled" then return V.Enabled end
                    if key == "FOVRadius" then return V.FOV end
                    if key == "ShowFOV" then return V.FovAim end
                    if key == "TargetHighlightEnabled" then return true end
                    if key == "Priority" then return "Nearest" end
                end,
                __newindex = function(_, key, value)
                    if key == "Enabled" then
                        V.Enabled = value == true
                    elseif key == "FOVRadius" then
                        V.FOV = math.clamp(tonumber(value) or 240, 30, 600)
                    elseif key == "ShowFOV" then
                        V.FovAim = value == true
                    end
                end,
            })
            W.CUQYPUQYSilentVeilSettings = Settings
            W.CUQYPUQYSilentSpearSettings = V

            _G.CUQYPUQYSilentSpearStandaloneUnload = function()
                if V then
                    V.Enabled = false
                    if type(V.Destroy) == "function" then pcall(V.Destroy) end
                end
            end
        end
    end

    -- CUQYPUQY Silent Aim Veil V2: supplied spear module (code used as-is) with a CUQYPUQY state/UI adapter.
    -- Isolated from Silent Veil V1: own global key, own hook state, own GUI objects.
    do
        local Players = game:GetService("Players")
        local RunService = game:GetService("RunService")
        local LP = Players.LocalPlayer
        local unloaded = false

        -- Compatibility surface required by the supplied module (marks are no-ops; module owns its visuals).
        local State = {
            Motion = {
                Regress = function(samples, now, window, minSpan)
                    if type(samples) ~= "table" or #samples < 2 then return nil end
                    local first = math.max(1, #samples - 12)
                    local sumT, sumX, sumY, sumZ, count = 0, 0, 0, 0, 0
                    for i = first, #samples do
                        local sample = samples[i]
                        if sample and sample.t and sample.p and now - sample.t <= (window or 0.25) then
                            sumT = sumT + sample.t
                            sumX = sumX + sample.p.X
                            sumY = sumY + sample.p.Y
                            sumZ = sumZ + sample.p.Z
                            count = count + 1
                        end
                    end
                    if count < 2 then return nil end
                    local meanT = sumT / count
                    local meanX, meanY, meanZ = sumX / count, sumY / count, sumZ / count
                    local denom, vx, vy, vz = 0, 0, 0, 0
                    for i = first, #samples do
                        local sample = samples[i]
                        if sample and sample.t and sample.p and now - sample.t <= (window or 0.25) then
                            local dt = sample.t - meanT
                            denom = denom + dt * dt
                            vx = vx + dt * (sample.p.X - meanX)
                            vy = vy + dt * (sample.p.Y - meanY)
                            vz = vz + dt * (sample.p.Z - meanZ)
                        end
                    end
                    if denom <= 1e-6 then return nil end
                    return Vector3.new(vx / denom, vy / denom, vz / denom)
                end,
            },
            ClearMark = function() end,
            SetMark = function() end,
        }

        if type(_G.CUQYPUQYSilentSpearV2Unload) == "function" then
            pcall(_G.CUQYPUQYSilentSpearV2Unload)
        end

State.SpearObj = (function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local G = (getgenv and getgenv()) or _G

	for _, key in ipairs({ "KinonSpearState", "KinonSpearState2", "KinonSpearState3" }) do
		if G[key] then G[key].Enabled = false end
	end

	local V = G.CUQYPUQYSilentSpearV2
	if V and V.Destroy then pcall(V.Destroy) end
	V = V or { Installed = {} }
	V.Installed = V.Installed or {}
	G.CUQYPUQYSilentSpearV2 = V

	V.Enabled, V.UseDeep = false, false
	V.FOV, V.MaxRange, V.FovAim = 590, 300, true
	V.SpearSpeed, V.Drop, V.Predict = 180, 0.5, true
	V.Dead = false
	V.CurPart, V.CurPoint, V.CurOrigin = nil, nil, nil
	V.TargetChar = nil

	local wrap = newcclosure or function(f) return f end

	local BAL = {
		SpawnOffset    = 3,
		MinChargeTime  = 0.3,
		FullChargeTime = 1,
		YVelClamp      = 14,
		VelMagCap      = 32,
	}

	local function getGravity()
		local g = math.max(0, tonumber(workspace.Gravity) or 196.2)
		return Vector3.new(0, -g * math.clamp(tonumber(V.Drop) or 0.5, 0, 1), 0)
	end

	local function getPingHalf()
		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
		if ok and type(ping) == "number" and ping > 0 then
			return math.clamp(ping * 0.5, 0, 0.25)
		end
		return 0.035
	end

	local function getLatencyLead()
		local ok, ping = pcall(function() return LP:GetNetworkPing() end)
		local oneWay = (ok and type(ping) == "number" and ping > 0) and math.clamp(ping, 0.01, 0.2) or 0.05
		return math.clamp(oneWay * 1.5 + 0.04, 0.06, 0.32)
	end

	local velCache = setmetatable({}, { __mode = "k" })

	local function getSmoothedVelocity(char, hrp)
		local now = tick()
		local c = velCache[char]
		local raw
		if c and c.lastPos and now - c.time > 0.03 and now - c.time < 0.5 then
			raw = (hrp.Position - c.lastPos) / (now - c.time)
			local live = hrp.AssemblyLinearVelocity or Vector3.zero
			if raw.Magnitude > 60 then raw = live end
			local smoothed = c.velocity:Lerp(raw, 0.5)
			if smoothed.Magnitude > BAL.VelMagCap then
				smoothed = smoothed.Unit * BAL.VelMagCap
			end
			velCache[char] = { velocity = smoothed, time = now, lastPos = hrp.Position }
			return smoothed
		end
		raw = hrp.AssemblyLinearVelocity or Vector3.zero
		if raw.Magnitude > BAL.VelMagCap then raw = raw.Unit * BAL.VelMagCap end
		velCache[char] = { velocity = raw, time = now, lastPos = hrp.Position }
		return raw
	end

	local function clampVelY(v)
		return Vector3.new(v.X, math.clamp(v.Y, -BAL.YVelClamp, BAL.YVelClamp), v.Z)
	end

	local function isKillerTeam(char)
		local plr = Players:GetPlayerFromCharacter(char)
		if plr and plr.Team and plr.Team.Name == "Killer" then return true end
		if char:GetAttribute("Role") == "Killer" then return true end
		if char:GetAttribute("IsKiller") == true then return true end
		return false
	end

	local function candidates()
		local list = {}
		local camera = workspace.CurrentCamera
		if not camera then return list end
		local center = camera.ViewportSize / 2
		local myChar = LP.Character
		local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP then return list end

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and plr.Character and plr.Character ~= myChar then
				local char = plr.Character
				if not isKillerTeam(char) then
					local hum = char:FindFirstChildOfClass("Humanoid")
					local hrp = char:FindFirstChild("HumanoidRootPart")
					if hum and hum.Health > 0 and hrp
					   and not char:GetAttribute("Immobile")
					   and not char:GetAttribute("IsHooked")
					   and not char:GetAttribute("Knocked") then
						local dist = (hrp.Position - myHRP.Position).Magnitude
						if dist <= V.MaxRange then
							local s, onScreen = camera:WorldToViewportPoint(hrp.Position)
							if onScreen and s.Z > 0 then
								local px = (Vector2.new(s.X, s.Y) - center).Magnitude
								if (not V.FovAim) or px <= V.FOV then
									table.insert(list, {
										char = char, hrp = hrp, hum = hum,
										px = px, dist = dist,
										health = hum.Health,
									})
								end
							end
						end
					end
				end
			end
		end
		return list
	end

	local function pick(list)
		if #list == 0 then return nil end
		table.sort(list, function(a, b) return a.px < b.px end)
		local cur = V.TargetChar
		if cur then
			for _, c in ipairs(list) do
				if c.char == cur then
					if c.px <= list[1].px + 18 then return c end
					break
				end
			end
		end
		return list[1]
	end

	local tracker = { char = nil, samples = {} }

	local function trackTarget(char, hrp)
		local now = os.clock()
		if tracker.char ~= char then tracker.char, tracker.samples = char, {} end
		local smp = tracker.samples
		smp[#smp + 1] = { t = now, p = hrp.Position }
		while #smp > 2 and now - smp[1].t > 0.9 do table.remove(smp, 1) end
	end

	local function windowVelocity(smp, window)
		local last = smp[#smp]
		local first = smp[1]
		for i = #smp, 1, -1 do
			if last.t - smp[i].t >= window then first = smp[i]; break end
		end
		local dt = last.t - first.t
		if dt < 0.03 then return nil end
		return (last.p - first.p) / dt
	end

	local INTERACT_ATTR = { "repair", "generator", "heal", "unhook", "rescu", "gate", "interact", "opening", "working", "search", "chest", "sabotage", "cleanse", "totem", "pickup" }
	local INTERACT_ANIM = { "repair", "generator", "heal", "unhook", "rescue", "gate", "search", "chest", "sabotage", "cleanse", "totem", "pickup" }

	local function isInteracting(char)
		local okA, attrs = pcall(function() return char:GetAttributes() end)
		if okA and type(attrs) == "table" then
			for name, value in pairs(attrs) do
				if value == true then
					local n = string.lower(tostring(name))
					if not (n:find("^can") or n:find("^has") or n:find("^allow")) then
						for _, key in ipairs(INTERACT_ATTR) do
							if n:find(key, 1, true) then return true end
						end
					end
				end
			end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			local okT, tracks = pcall(function() return animator:GetPlayingAnimationTracks() end)
			if okT and tracks then
				for _, tr in ipairs(tracks) do
					local label = ""
					pcall(function()
						label = string.lower(tostring(tr.Name) .. " " .. tostring(tr.Animation and tr.Animation.Name or ""))
					end)
					if label ~= "" then
						for _, key in ipairs(INTERACT_ANIM) do
							if label:find(key, 1, true) then return true end
						end
					end
				end
			end
		end
		return false
	end

	local function stationaryByHistory(char)
		local smp = tracker.samples
		if tracker.char ~= char or #smp < 6 then return false end
		local last = smp[#smp]
		local first
		for i = #smp, 1, -1 do
			if last.t - smp[i].t >= 0.5 then first = smp[i]; break end
		end
		if not first then return false end
		local d = last.p - first.p
		return Vector3.new(d.X, 0, d.Z).Magnitude < 0.9
	end

	local function estimateVelocity(char, hrp)
		if isInteracting(char) or stationaryByHistory(char) then return Vector3.zero end

		local hum = char:FindFirstChildOfClass("Humanoid")
		local live = hrp.AssemblyLinearVelocity or Vector3.zero
		local liveY = math.clamp(live.Y, -BAL.YVelClamp, BAL.YVelClamp)
		local liveFlat = Vector3.new(live.X, 0, live.Z)
		if not hum then
			if liveFlat.Magnitude < 2.5 then return Vector3.new(0, liveY, 0) end
			if liveFlat.Magnitude > BAL.VelMagCap then liveFlat = liveFlat.Unit * BAL.VelMagCap end
			return Vector3.new(liveFlat.X, liveY, liveFlat.Z)
		end

		local move = hum.MoveDirection
		local moveFlat = Vector3.new(move.X, 0, move.Z)
		local desired
		local fitV
		do
			local smpF = tracker.samples
			if tracker.char == char and #smpF >= 5 then
				fitV = State.Motion.Regress(smpF, smpF[#smpF].t, 0.18, 0.08)
			end
		end
		local fitFlat = fitV and Vector3.new(fitV.X, 0, fitV.Z) or nil
		if moveFlat.Magnitude >= 0.05 then
			local walkSpeed = math.max(0, tonumber(hum.WalkSpeed) or 16)
			local speedNow = walkSpeed
			if fitFlat then
				local along = fitFlat:Dot(moveFlat.Unit)
				if along > 1.5 then
					speedNow = math.clamp(along * 1.1, walkSpeed * 0.5, walkSpeed)
				elseif along < -1 then
					speedNow = walkSpeed * 0.8
				elseif fitFlat.Magnitude < 1.5 then
					speedNow = walkSpeed * 0.5
				end
			end
			desired = moveFlat.Unit * speedNow
		else
			if fitFlat and fitFlat.Magnitude < 2.5 then return Vector3.new(0, liveY, 0) end
			if liveFlat.Magnitude < 2.5 then return Vector3.new(0, liveY, 0) end
			local smp = tracker.samples
			local hist = tracker.char == char and #smp >= 4 and windowVelocity(smp, 0.14) or nil
			local histFlat = hist and Vector3.new(hist.X, 0, hist.Z) or nil
			if histFlat and histFlat.Magnitude < 2.5 then return Vector3.new(0, liveY, 0) end
			if histFlat and histFlat.Magnitude > 1
				and histFlat.Unit:Dot(liveFlat.Unit) < 0.45 then
				return Vector3.new(0, liveY, 0)
			end
			desired = histFlat and histFlat.Magnitude > 1 and histFlat or liveFlat
		end

		if desired.Magnitude > BAL.VelMagCap then desired = desired.Unit * BAL.VelMagCap end
		return Vector3.new(desired.X, liveY, desired.Z)
	end

	local function isAuraMode(char)
		if not char then return false end
		if char:GetAttribute("special") == true or char:GetAttribute("Aura") == true then return true end
		return char:FindFirstChild("Aura") ~= nil
	end

	local function solveThrow(targetChar, origin, chargeTime)
		local hrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
		if not hrp then return nil end

		local dist = (hrp.Position - origin).Magnitude
		local farFactor = math.clamp((dist - 45) / 35, 0, 1)
		local baseSpeed = math.clamp(tonumber(V.SpearSpeed) or 180, 60, 180)
		local speed = baseSpeed + (math.min(150, baseSpeed) - baseSpeed) * farFactor
		local launchSpeed = math.clamp((chargeTime or BAL.FullChargeTime) * speed, 1, speed)
		local gVec = getGravity()
		local gMag = math.abs(gVec.Y)
		local latency = getPingHalf() + 0.07 + 0.07 * farFactor
		local aimPoint = hrp.Position + Vector3.new(0, 0.2, 0)

		local vel = Vector3.zero
		if V.Predict ~= false and not (isInteracting(targetChar) or stationaryByHistory(targetChar)) then
			local live = hrp.AssemblyLinearVelocity or Vector3.zero
			local smp = tracker.samples
			local obs
			if tracker.char == targetChar and #smp >= 4 then
				obs = State.Motion.Regress(smp, smp[#smp].t, 0.25, 0.1)
			end
			if obs then
				local of = Vector3.new(obs.X, 0, obs.Z)
				local lf = Vector3.new(live.X, 0, live.Z)
				if of.Magnitude < 2.5 then
					vel = Vector3.zero
				elseif lf.Magnitude > 0.5 and of:Dot(lf) / (of.Magnitude * lf.Magnitude) < 0.3 then
					vel = clampVelY(Vector3.new(obs.X, math.clamp(live.Y, -BAL.YVelClamp, BAL.YVelClamp), obs.Z))
				else
					vel = clampVelY(live)
				end
			else
				vel = clampVelY(live)
			end
			if vel.Magnitude > BAL.VelMagCap then vel = vel.Unit * BAL.VelMagCap end
		end
		local predVel = vel * (1.1 + 0.3 * farFactor)

		local rel = aimPoint + predVel * latency - origin
		local t = math.max(0.04, rel.Magnitude / launchSpeed)
		local ballisticOK = true

		for _ = 1, 5 do
			local toTarget = aimPoint + predVel * (t + latency) - origin
			local hMag = Vector3.new(toTarget.X, 0, toTarget.Z).Magnitude
			local yOff = toTarget.Y
			local a = 0.25 * gMag * gMag
			local b = yOff * gMag - launchSpeed * launchSpeed
			local c = hMag * hMag + yOff * yOff
			local disc = b * b - 4 * a * c
			if gMag < 0.001 then
				t = math.max(0.04, toTarget.Magnitude / launchSpeed)
			elseif disc >= 0 then
				local r = (-b - math.sqrt(disc)) / (2 * a)
				if r > 0 then t = math.sqrt(r) else t = math.max(0.04, toTarget.Magnitude / launchSpeed) end
			else
				ballisticOK = false
				t = math.max(0.04, toTarget.Magnitude / launchSpeed)
				break
			end
		end

		local finalAim = aimPoint + predVel * (t + latency)
		local finalRel = finalAim - origin

		if not ballisticOK and gMag > 0.001 then
			local flat = Vector3.new(finalRel.X, 0, finalRel.Z)
			local flatDir = flat.Magnitude > 0.001 and flat.Unit or Vector3.new(0, 0, -1)
			local num = launchSpeed * launchSpeed - 2 * gMag * finalRel.Y
			local angle = num > 0 and math.atan(launchSpeed / math.sqrt(num)) or math.rad(45)
			local dir = (flatDir * math.cos(angle) + Vector3.new(0, math.sin(angle), 0)).Unit
			return dir, dir * launchSpeed, launchSpeed, finalAim
		end

		local dirVec = (finalRel - 0.5 * gVec * t * t) / t
		return dirVec.Unit, dirVec, launchSpeed, finalAim
	end

	local function isSpearActive(char)
		if not char then return false end
		local morph = char:GetAttribute("MorphedKiller")
		if morph == "Veil" or char:GetAttribute("Veil") == true then return true end
		if char:GetAttribute("spearmode") == true then return true end
		if char:GetAttribute("VeilSpearEquipped") == true then return true end
		local spear = char:FindFirstChild("Spear")
		if spear then
			local inner = spear:FindFirstChild("Spear")
			if inner and inner:IsA("BasePart") then return inner.Transparency < 0.5 end
			return true
		end
		return false
	end

	local endAttackCache, endAttackAnims, endAttackSearched = nil, nil, false

	local function ensureChargeFn()
		local char = LP.Character
		local anims = char and char:FindFirstChild("Animations")
		if not anims then return end
		if type(getgc) ~= "function" or type(getupvalues) ~= "function" then return end
		if endAttackAnims ~= anims then
			endAttackAnims, endAttackCache, endAttackSearched = anims, nil, false
		end
		if endAttackCache or endAttackSearched then return end
		endAttackSearched = true
		pcall(function()
			for _, fn in ipairs(getgc()) do
				if type(fn) == "function" and (not islclosure or islclosure(fn)) then
					if debug.info(fn, "n") == "endAttack" and getfenv(fn).script == anims then
						endAttackCache = fn
						break
					end
				end
			end
		end)
	end

	local function getChargeTime()
		if not endAttackCache then return BAL.FullChargeTime end
		local ok, ups = pcall(getupvalues, endAttackCache)
		if ok and ups then
			local isThrown = ups[2] == true
			local startTime = tonumber(ups[9]) or 0
			if isThrown and startTime > 0 then
				return math.max(BAL.MinChargeTime, workspace:GetServerTimeNow() - startTime)
			end
		end
		return BAL.FullChargeTime
	end

	local viewDelayFn = nil
	task.spawn(function()
		for _ = 1, 40 do
			if unloaded or V.Dead or viewDelayFn then return end
			pcall(function()
				local mods = ReplicatedStorage:FindFirstChild("Modules")
				local world = mods and mods:FindFirstChild("World")
				local vis = world and world:FindFirstChild("ProjectileVisualsClient")
				if vis and vis:IsA("ModuleScript") then
					local m = require(vis)
					if m and type(m.viewDelay) == "function" then viewDelayFn = m.viewDelay end
				end
			end)
			task.wait(0.25)
		end
	end)
	task.spawn(function()
		while not unloaded and not V.Dead do
			if V.Enabled then pcall(ensureChargeFn) end
			task.wait(0.5)
		end
	end)

	local TRAIL_LIFETIME = 1.8
	local function showTrail(origin, dir, speed)
		if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.01 then return end
		speed = tonumber(speed) or 180
		task.spawn(function()
			local gravity = getGravity()
			local v0 = dir.Unit * speed
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.RespectCanCollide = true
			local ignore = {}
			if LP.Character then table.insert(ignore, LP.Character) end
			params.FilterDescendantsInstances = ignore

			local points = { origin }
			local prev = origin
			local steps, dt = 80, 0.035
			for i = 1, steps do
				local tt = i * dt
				local nxt = origin + v0 * tt + 0.5 * gravity * tt * tt
				local delta = nxt - prev
				local stop = false
				if delta.Magnitude > 0.01 then
					local hit = workspace:Raycast(prev, delta, params)
					if hit then nxt = hit.Position; stop = true end
				end
				table.insert(points, nxt)
				prev = nxt
				if stop then break end
			end
			if #points < 2 then return end

			local folder = Instance.new("Folder")
			folder.Name = "KINON_SpearTrail"
			folder.Parent = workspace
			local terrain = workspace.Terrain
			local atts, beams = {}, {}
			for i, pt in ipairs(points) do
				local a = Instance.new("Attachment")
				a.Parent = terrain
				a.WorldPosition = pt
				atts[i] = a
			end
			local cam = workspace.CurrentCamera
			local camPos = cam and cam.CFrame.Position or origin
			local n = #points - 1
			for i = 1, n do
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1 = atts[i], atts[i + 1]
				beam.Color = ColorSequence.new(Color3.fromRGB(65, 155, 255))
				beam.LightEmission = 1
				beam.LightInfluence = 0
				beam.FaceCamera = true
				beam.Segments = 1
				local k0 = math.clamp((points[i] - camPos).Magnitude / 40, 1, 5)
				local k1 = math.clamp((points[i + 1] - camPos).Magnitude / 40, 1, 5)
				beam.Width0 = 0.65 * k0 * (1 - 0.5 * (i - 1) / n)
				beam.Width1 = 0.65 * k1 * (1 - 0.5 * i / n)
				beam.Transparency = NumberSequence.new(0.05)
				beam.Parent = folder
				beams[i] = beam
			end

			local start = os.clock()
			while folder.Parent and not unloaded do
				local alpha = (os.clock() - start) / TRAIL_LIFETIME
				if alpha >= 1 then break end
				local seq = NumberSequence.new(0.05 + alpha * 0.95)
				for _, beam in ipairs(beams) do beam.Transparency = seq end
				RunService.Heartbeat:Wait()
			end
			if folder.Parent then folder:Destroy() end
			for _, a in ipairs(atts) do a:Destroy() end
		end)
	end

	local function applyPayload(payload, origin, dir, speed)
		payload.Origin = origin
		payload.Direction = dir
		if payload.Velocity ~= nil then payload.Velocity = dir * speed end
		if viewDelayFn then
			pcall(function() payload.ViewDelay = viewDelayFn(origin, dir) end)
		end
	end

	V.NamecallHandler = function(old, self, ...)
		local method = getnamecallmethod()
		if not V.Enabled or (method ~= "FireServer" and method ~= "fireServer") then
			return old(self, ...)
		end
		local isSpear = false
		pcall(function()
			isSpear = typeof(self) == "Instance" and string.lower(self.Name) == "spearthrow"
		end)
		if not isSpear then
			if setnamecallmethod then pcall(setnamecallmethod, method) end
			return old(self, ...)
		end
		if checkcaller and checkcaller() then
			if setnamecallmethod then pcall(setnamecallmethod, method) end
			return old(self, ...)
		end

		local args = table.pack(...)
		local trailOrigin, trailDir, trailSpeed

		pcall(function()
			local char = LP.Character
			if not char or not isSpearActive(char) then return end
			local camera = workspace.CurrentCamera
			if not camera then return end
			local payload = type(args[1]) == "table" and args[1] or nil

			local origin
			if payload and typeof(payload.Origin) == "Vector3" then
				origin = payload.Origin
			elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
				origin = args[1]
			elseif typeof(args[1]) == "Vector3" and type(args[2]) == "number" and typeof(args[3]) == "Vector3" then
				origin = args[3]
			else
				origin = camera.CFrame.Position + camera.CFrame.LookVector * BAL.SpawnOffset
			end

			local speedForm = payload == nil and typeof(args[1]) == "Vector3" and type(args[2]) == "number"
			local charge = speedForm and BAL.FullChargeTime or getChargeTime()
			local target = V.TargetChar
			local redirected = false

			if target and target.Parent then
				local dir, _, speed = solveThrow(target, origin, charge)
				if dir then
					trailOrigin, trailDir, trailSpeed = origin, dir, speed
					if payload then
						local ok = pcall(applyPayload, payload, origin, dir, speed)
						if ok then redirected = true
						else
							local clone = table.clone and table.clone(payload) or nil
							if clone and pcall(applyPayload, clone, origin, dir, speed) then
								args[1] = clone
								redirected = true
							end
						end
					elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
						args[1], args[2] = origin, dir
						redirected = true
					elseif speedForm then
						args[1], args[2] = dir, speed
						redirected = true
					elseif typeof(args[1]) == "Vector3" then
						args[1] = dir
						redirected = true
					end
				end
			end

			if not redirected then
				trailOrigin, trailDir, trailSpeed = nil, nil, nil
				if payload and typeof(payload.Direction) == "Vector3" then
					trailOrigin = origin
					trailDir = payload.Direction
					trailSpeed = typeof(payload.Velocity) == "Vector3" and payload.Velocity.Magnitude
						or math.clamp(charge * (tonumber(V.SpearSpeed) or 180), 1, 200)
				elseif typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
					trailOrigin, trailDir = args[1], args[2]
					trailSpeed = math.clamp(charge * (tonumber(V.SpearSpeed) or 180), 1, 200)
				end
			end
		end)

		if setnamecallmethod then pcall(setnamecallmethod, method) end
		if setnamecallmethod then pcall(setnamecallmethod, method) end
		local ret = old(self, unpack(args, 1, args.n))
		if trailOrigin then task.defer(showTrail, trailOrigin, trailDir, trailSpeed) end
		return ret
	end

	local function guiParent()
		local parent
		pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
		return parent or LP:WaitForChild("PlayerGui")
	end

	local sg = Instance.new("ScreenGui")
	sg.Name = "KinonSilentSpear"
	sg.ResetOnSpawn = false
	sg.IgnoreGuiInset = true
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = guiParent()

	local TARGET_COLOR = Color3.fromRGB(255, 60, 80)

	local line = Instance.new("Frame")
	line.Name = "TargetLine"
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BackgroundColor3 = Color3.fromRGB(65, 155, 255)
	line.BackgroundTransparency = 0.12
	line.BorderSizePixel = 0
	line.Visible = false
	line.Parent = sg

	-- Distance-scaled circular target marker.
	local marker = Instance.new("BillboardGui")
	marker.Name = "KINON_SpearCircleMarker"
	marker.AlwaysOnTop = true
	marker.LightInfluence = 0
	marker.ResetOnSpawn = false
	marker.Size = UDim2.fromOffset(48, 48)
	marker.Enabled = false
	local markerColor = Color3.fromRGB(65, 155, 255)
	local markerCircle = Instance.new("Frame")
	markerCircle.Name = "Circle"
	markerCircle.AnchorPoint = Vector2.new(0.5, 0.5)
	markerCircle.Position = UDim2.fromScale(0.5, 0.5)
	markerCircle.Size = UDim2.fromScale(1, 1)
	markerCircle.BackgroundTransparency = 1
	markerCircle.BorderSizePixel = 0
	markerCircle.Parent = marker
	local markerRound = Instance.new("UICorner")
	markerRound.CornerRadius = UDim.new(1, 0)
	markerRound.Parent = markerCircle
	local markerStroke = Instance.new("UIStroke")
	markerStroke.Color = markerColor
	markerStroke.Thickness = 2
	markerStroke.Transparency = 0.05
	markerStroke.Parent = markerCircle

	-- Compact single-panel target tracker.
	-- Mini target tracker styled after the reference: ping in the outer panel,
	-- with a compact framed target card underneath.
	local trackerPanel = Instance.new("Frame")
	trackerPanel.Name = "VeilV2TargetTracker"
	trackerPanel.AnchorPoint = Vector2.new(0.5, 0)
	trackerPanel.Position = UDim2.new(0.5, 0, 0, 8)
	trackerPanel.Size = UDim2.fromOffset(190, 67)
	trackerPanel.BackgroundColor3 = Color3.fromRGB(8, 12, 20)
	trackerPanel.BackgroundTransparency = 0.38
	trackerPanel.BorderSizePixel = 0
	trackerPanel.Visible = false
	trackerPanel.Parent = sg
	local trackerRound = Instance.new("UICorner")
	trackerRound.CornerRadius = UDim.new(0, 13)
	trackerRound.Parent = trackerPanel
	local trackerStroke = Instance.new("UIStroke")
	trackerStroke.Color = markerColor
	trackerStroke.Transparency = 0.18
	trackerStroke.Thickness = 1
	trackerStroke.Parent = trackerPanel

	local trackerPing = Instance.new("TextLabel")
	trackerPing.Name = "PingValue"
	trackerPing.BackgroundTransparency = 1
	trackerPing.Position = UDim2.fromOffset(6, 1)
	trackerPing.Size = UDim2.fromOffset(58, 12)
	trackerPing.Font = Enum.Font.GothamBold
	trackerPing.Text = "-- ms"
	trackerPing.TextColor3 = Color3.fromRGB(229, 198, 108)
	trackerPing.TextSize = 8
	trackerPing.TextXAlignment = Enum.TextXAlignment.Left
	trackerPing.Parent = trackerPanel

	local targetCard = Instance.new("Frame")
	targetCard.Name = "TargetCard"
	targetCard.Position = UDim2.fromOffset(4, 14)
	targetCard.Size = UDim2.new(1, -8, 1, -18)
	targetCard.BackgroundColor3 = Color3.fromRGB(11, 20, 35)
	targetCard.BackgroundTransparency = 0.32
	targetCard.BorderSizePixel = 0
	targetCard.Parent = trackerPanel
	local targetCardRound = Instance.new("UICorner")
	targetCardRound.CornerRadius = UDim.new(0, 9)
	targetCardRound.Parent = targetCard
	local targetCardStroke = Instance.new("UIStroke")
	targetCardStroke.Color = markerColor
	targetCardStroke.Transparency = 0.2
	targetCardStroke.Thickness = 0.8
	targetCardStroke.Parent = targetCard

	local trackerAvatar = Instance.new("ImageLabel")
	trackerAvatar.Name = "TargetAvatar"
	trackerAvatar.BackgroundColor3 = Color3.fromRGB(28, 38, 54)
	trackerAvatar.BorderSizePixel = 0
	trackerAvatar.Position = UDim2.fromOffset(4, 2)
	trackerAvatar.Size = UDim2.fromOffset(23, 23)
	trackerAvatar.Image = ""
	trackerAvatar.ScaleType = Enum.ScaleType.Crop
	trackerAvatar.Parent = targetCard
	local avatarRound = Instance.new("UICorner")
	avatarRound.CornerRadius = UDim.new(0, 23)
	avatarRound.Parent = trackerAvatar

	local trackerTitle = Instance.new("TextLabel")
	trackerTitle.Name = "TargetName"
	trackerTitle.BackgroundTransparency = 1
	trackerTitle.Position = UDim2.fromOffset(32, 3)
	trackerTitle.Size = UDim2.new(1, -38, 0, 19)
	trackerTitle.Font = Enum.Font.GothamBold
	trackerTitle.Text = "TARGET"
	trackerTitle.TextColor3 = Color3.fromRGB(235, 245, 255)
	trackerTitle.TextSize = 9
	trackerTitle.TextXAlignment = Enum.TextXAlignment.Left
	trackerTitle.TextTruncate = Enum.TextTruncate.AtEnd
	trackerTitle.Parent = targetCard

	local function makeTrackerStatus(name, xScale, widthScale, fillColor, textColor, initialText)
		local cell = Instance.new("Frame")
		cell.Name = name .. "Box"
		cell.Position = UDim2.new(xScale, 0, 0, 27)
		cell.Size = UDim2.new(widthScale, -2, 0, 14)
		cell.BackgroundColor3 = fillColor
		cell.BackgroundTransparency = 0.08
		cell.BorderSizePixel = 0
		cell.Parent = targetCard
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = cell
		local label = Instance.new("TextLabel")
		label.Name = name .. "Value"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.Text = initialText
		label.TextColor3 = textColor
		label.TextSize = 7
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Parent = cell
		return label
	end
	local trackerLocked = makeTrackerStatus("Status", 0, 0.34, Color3.fromRGB(20, 43, 37), Color3.fromRGB(105, 224, 173), "LOCKED")
	local trackerDistance = makeTrackerStatus("Distance", 0.34, 0.34, Color3.fromRGB(23, 40, 62), Color3.fromRGB(140, 197, 244), "-- STUDS")
	local trackerHealth = makeTrackerStatus("Health", 0.68, 0.32, Color3.fromRGB(20, 43, 37), Color3.fromRGB(105, 224, 173), "--% HP")

	local lastAvatarUserId = nil
	local function updateTrackerAvatar(targetPlayer)
		local userId = targetPlayer and targetPlayer.UserId or nil
		if userId == lastAvatarUserId then return end
		lastAvatarUserId = userId
		trackerAvatar.Image = ""
		if not userId then return end
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			end)
			if ok and lastAvatarUserId == userId then
				trackerAvatar.Image = image
			end
		end)
	end

	local hiddenTargetTag, hiddenTargetTagWasEnabled = nil, nil

	local lastNamed = nil
	local function paintName(char, on)
		if not char then return end
		pcall(function()
			local bb = char:FindFirstChild("PE_Text")
			local box = bb and bb:FindFirstChild("Box")
			local row = box and box:FindFirstChild("NameRow")
			local lbl = row and row:FindFirstChild("NameText")
			if lbl then
				lbl.TextColor3 = on and TARGET_COLOR or Color3.fromRGB(240, 240, 248)
			end
		end)
	end

	local function restoreTargetTag()
		if hiddenTargetTag and hiddenTargetTag.Parent then
			pcall(function() hiddenTargetTag.Enabled = hiddenTargetTagWasEnabled ~= false end)
		end
		hiddenTargetTag, hiddenTargetTagWasEnabled = nil, nil
	end

	local function hideVisuals()
		pcall(function() line.Visible = false end)
		pcall(function() trackerPanel.Visible = false end)
		lastAvatarUserId = nil
		restoreTargetTag()
		pcall(State.ClearMark, "spear")
		pcall(function() marker.Enabled = false; marker.Adornee = nil; marker.Parent = nil end)
	end

	V.DestroyEsp = function()
		paintName(lastNamed, false)
		lastNamed = nil
		V.TargetChar = nil
		V.CurPart, V.CurPoint, V.CurOrigin = nil, nil, nil
		hideVisuals()
		tracker.char, tracker.samples = nil, {}
	end

	V.RenderConn = RunService.RenderStepped:Connect(function()
		if unloaded or not V.Enabled then
			if V.TargetChar or line.Visible or marker.Enabled then V.DestroyEsp() end
			return
		end

		local t = pick(candidates())
		local nowC = os.clock()
		if t then
			V.LastT, V.LastSeen = t, nowC
		elseif V.LastT and nowC - (V.LastSeen or 0) < 0.3 then
			local lt = V.LastT
			local lh = lt.hum
			if lt.hrp and lt.hrp.Parent and lh and lh.Parent and lh.Health > 0 then t = lt end
		end
		V.TargetChar = t and t.char or nil
		V.CurPart = t and t.hrp or nil
		if not (LP.Team and LP.Team.Name == "Killer") then
			paintName(lastNamed, false)
			lastNamed = nil
			hideVisuals()
			return
		end
		if V.TargetChar ~= lastNamed then
			paintName(lastNamed, false)
			restoreTargetTag()
			paintName(V.TargetChar, true)
			lastNamed = V.TargetChar
		end

		if V.TargetChar then
			local hrp = t.hrp
			trackTarget(V.TargetChar, hrp)
			pcall(State.SetMark, "spear", V.TargetChar, TARGET_COLOR)

			local targetPlayer = Players:GetPlayerFromCharacter(V.TargetChar)
			local targetName = targetPlayer and targetPlayer.DisplayName or V.TargetChar.Name
			local distance = t.dist or ((hrp.Position - (LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") and LP.Character.HumanoidRootPart.Position or hrp.Position)).Magnitude)
			trackerTitle.Text = targetName
			updateTrackerAvatar(targetPlayer)
			local healthPercent = math.floor(math.clamp((t.health / math.max(t.hum.MaxHealth, 1)) * 100, 0, 100))
			local pingMs = 0
			pcall(function()
				local network = game:GetService("Stats"):FindFirstChild("Network")
				local serverStats = network and network:FindFirstChild("ServerStatsItem")
				local dataPing = serverStats and serverStats:FindFirstChild("Data Ping")
				if dataPing then pingMs = tonumber(dataPing:GetValue()) or 0 end
			end)
			if pingMs <= 0 then
				pcall(function() pingMs = (LP:GetNetworkPing() or 0) * 1000 end)
			end
			pingMs = math.clamp(math.floor(pingMs + 0.5), 0, 999)
			trackerPing.Text = tostring(pingMs) .. " ms"
			trackerDistance.Text = string.format("%d STUDS", math.floor(distance + 0.5))
			trackerHealth.Text = string.format("%d%% HP", healthPercent)
			if pingMs <= 60 then
				trackerPing.TextColor3 = Color3.fromRGB(105, 217, 176)
			elseif pingMs <= 200 then
				trackerPing.TextColor3 = Color3.fromRGB(229, 198, 108)
			else
				trackerPing.TextColor3 = Color3.fromRGB(255, 90, 90)
			end
			trackerPanel.Visible = true

			-- Avoid drawing the old overhead ESP tag on top of the new screen tracker.
			local oldTag = V.TargetChar:FindFirstChild("PE_Text")
			if oldTag and oldTag ~= hiddenTargetTag then
				restoreTargetTag()
				hiddenTargetTag, hiddenTargetTagWasEnabled = oldTag, oldTag.Enabled
				oldTag.Enabled = false
			end

			local markerSize = math.clamp(42 + distance * 0.045, 42, 68)
			marker.Size = UDim2.fromOffset(markerSize, markerSize)
			if marker.Adornee ~= hrp or marker.Parent ~= hrp then
				marker.Parent = hrp
				marker.Adornee = hrp
			end
			marker.Enabled = true

			local cam = workspace.CurrentCamera
			local sp, on = cam:WorldToViewportPoint(hrp.Position)
			if on and sp.Z > 0 then
				local vp = cam.ViewportSize
				local from = Vector2.new(vp.X / 2, vp.Y)
				local to = Vector2.new(sp.X, sp.Y)
				local d = to - from
				line.Size = UDim2.fromOffset(d.Magnitude, 1.5)
				line.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
				line.Rotation = math.deg(math.atan2(d.Y, d.X))
				line.Visible = true
			else
				line.Visible = false
			end
		else
			hideVisuals()
			tracker.char, tracker.samples = nil, {}
		end
	end)

	V.Destroy = function()
		V.Enabled = false
		V.Dead = true
		if V.RenderConn then pcall(function() V.RenderConn:Disconnect() end); V.RenderConn = nil end
		paintName(lastNamed, false)
		restoreTargetTag()
		pcall(State.ClearMark, "spear")
		pcall(function() marker:Destroy() end)
		pcall(function() sg:Destroy() end)
		V.TargetChar = nil
		V.CurPart, V.CurPoint, V.CurOrigin = nil, nil, nil
	end

	if not V.Installed.namecall and hookmetamethod and getnamecallmethod then
		pcall(function()
			local old
			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local method = getnamecallmethod()
				if method == "FireServer" or method == "fireServer" then
					local fr = State.FlashRemote
					if fr and self == fr and State.FlashSetActive then
						local fa = { ... }
						pcall(State.FlashSetActive, fa[2] == true, fa[1])
						if setnamecallmethod then pcall(setnamecallmethod, method) end
					end
					if State.AntiBlindOn and not (checkcaller and checkcaller()) and State.IsKillerNow and State.IsKillerNow() then
						local blockBlind = false
						pcall(function()
							local n = string.lower(tostring(self:GetFullName()))
							if n:find("blind", 1, true) then blockBlind = true end
						end)
						if blockBlind then return nil end
						if setnamecallmethod then pcall(setnamecallmethod, method) end
					end
					local ns = State.NoSlow
					if ns and (ns.K or ns.S) and not (checkcaller and checkcaller()) then
						local block = false
						pcall(function()
							if self.Name == "Fall" and self.Parent and self.Parent.Name == "Mechanics" then
								block = true
							end
						end)
						if block then return nil end
						if setnamecallmethod then pcall(setnamecallmethod, method) end
					end
				end
				local handler = V.NamecallHandler
				if handler then return handler(old, self, ...) end
				return old(self, ...)
			end))
			V.Installed.namecall = true
		end)
	end
	V.HookOk = V.Installed.namecall == true

	return V
end)()

        local G = (getgenv and getgenv()) or _G
        local V = State.SpearObj

        if V then
            W.CUQYPUQYSilentVeilV2Settings = V
            _G.CUQYPUQYSilentSpearV2Unload = function()
                V.Enabled = false
                if type(V.Destroy) == "function" then pcall(V.Destroy) end
            end
        end
    end


    -- Expose source-owned settings to the existing Killer tab controls.
    KillerFeatureAPI.KillerState = VD
    KillerFeatureAPI.VeilSettings = W.CUQYPUQYSilentVeilSettings
    KillerFeatureAPI.VeilSpearSettings = W.CUQYPUQYSilentSpearSettings
    KillerFeatureAPI.VeilV2Settings = W.CUQYPUQYSilentVeilV2Settings
end
end, debug.traceback)
if not KillerCoreOK then warn("[Killer Integration] Silent Veil/Spear/Flask backend failed: " .. tostring(KillerCoreError)) end

-- Silent Aim Butcher original targeting, prediction, highlight and hook backend.
local ButcherCoreOK, ButcherCoreError = xpcall(function()
    -- Silent Aim Butcher integration (core logic preserved; CUQYPUQY toggle replaces standalone UI).
    do
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local CollectionService = game:GetService("CollectionService")
    local Teams = game:GetService("Teams")
    local LocalPlayer = Players.LocalPlayer


    local ChainCfg = {
        Enabled = false,
        Debug = true,
        Range = 50,
        Speed = 140,
        PredMultiplier = 1.0,
        Prediction = true,
        Highlight = true,
        AimHeightOffset = 0.5,
        HookOK = false,
    }


    local function chainLog(msg)
        if ChainCfg.Debug then print("[ChainAim] " .. tostring(msg)) end
    end


    -- ========== UTIL ==========
    local velCache = setmetatable({}, {__mode = "k"})
    local function getSmoothVel(hrp)
        if not hrp then return Vector3.zero end
        local raw = hrp.AssemblyLinearVelocity or hrp.Velocity or Vector3.zero
        local flat = Vector3.new(raw.X, 0, raw.Z)
        if flat.Magnitude > 50 then flat = flat.Unit * 50 end
        local cache = velCache[hrp]
        if not cache then
            velCache[hrp] = {v = flat}
            return flat
        end
        local lerped = cache.v:Lerp(flat, 0.5)
        if lerped.Magnitude < 0.5 then lerped = Vector3.zero end
        cache.v = lerped
        return lerped
    end


    local function CanLatch(char)
        if not char or not char.Parent then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return false end
        if char:GetAttribute("Knocked") then return false end
        if char:GetAttribute("IsHooked") or char:GetAttribute("IsCarried") or char:GetAttribute("IsCarrying") then return false end
        if char:GetAttribute("Trapped") then return false end
        return true
    end


    local function IsSurvivor(plr)
        if plr == LocalPlayer then return false end
        local team = plr.Team
        if team then
            local n = team.Name:lower()
            for _, p in ipairs({"killer","murderer","hunter","assassin","slasher","psycho","enemy"}) do
                if n:find(p, 1, true) then return false end
            end
            return true
        end
        return #Teams:GetTeams() > 0
    end


    -- ========== TARGET ==========
    local function GetChainTarget()
        local myChar = LocalPlayer.Character
        if not myChar then return nil end
        local myRoot = myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return nil end


        local bestTarget, bestDist = nil, ChainCfg.Range
        local function check(char)
            if not char or char == myChar then return end
            if not CanLatch(char) then return end
            local root = char:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local d = (root.Position - myRoot.Position).Magnitude
            if d <= ChainCfg.Range and d < bestDist then
                bestDist = d; bestTarget = root
            end
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if IsSurvivor(plr) then check(plr.Character) end
        end
        for _, bot in ipairs(CollectionService:GetTagged("SurvivorBot")) do
            check(bot)
        end
        return bestTarget
    end


    -- ========== HIGHLIGHT (putih) ==========
    local ChainHighlight = Instance.new("Highlight")
    ChainHighlight.Name = "N3K0P01_ChainAimHighlight"
    ChainHighlight.FillColor = Color3.fromRGB(255, 255, 255)
    ChainHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    ChainHighlight.FillTransparency = 0.6
    ChainHighlight.OutlineTransparency = 0
    ChainHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    ChainHighlight.Adornee = nil
    ChainHighlight.Parent = workspace.CurrentCamera


    task.spawn(function()
        while ChainHighlight and ChainHighlight.Parent do
            if ChainCfg.Enabled and ChainCfg.Highlight then
                local t = GetChainTarget()
                ChainHighlight.Adornee = t and t.Parent or nil
            else
                ChainHighlight.Adornee = nil
            end
            RunService.RenderStepped:Wait()
        end
    end)


    -- ========== REDIRECT LOGIC ==========
    local function TryRedirect(args)
        local target = GetChainTarget()
        if not target then return false end
        local char = LocalPlayer.Character
        local head = char and char:FindFirstChild("Head")
        if not head then return false end


        local origin = head.Position
        local aimPoint = target.Position + Vector3.new(0, ChainCfg.AimHeightOffset, 0)


        if ChainCfg.Prediction and ChainCfg.PredMultiplier > 0 then
            local vel = getSmoothVel(target)
            local dist = (aimPoint - origin).Magnitude
            local travelTime = dist / math.max(ChainCfg.Speed, 1)
            travelTime = math.min(travelTime, 0.8)
            local leadVec = vel * travelTime * ChainCfg.PredMultiplier
            aimPoint = aimPoint + leadVec
        end


        local dirVec = aimPoint - origin
        local dist = dirVec.Magnitude
        if dist < 0.001 then return false end
        local dir = dirVec.Unit


        chainLog(string.format("dir set | dist=%.1f | spd=%d", dist, ChainCfg.Speed))


        if typeof(args[1]) == "Vector3" then
            args[1] = dir
            return true
        end
        if type(args[3]) == "table" then
            if typeof(args[3].Origin) == "Vector3" then
                args[3].Origin = origin
            end
            if typeof(args[3].Direction) == "Vector3" then
                args[3].Direction = dir
                return true
            end
        end
        return false
    end


    -- ========== INSTALL HOOK ==========
    local function InstallChainHook()
        if ChainCfg.HookOK then return true end
        if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
            return false
        end
        local wrap = newcclosure or function(f) return f end
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            local method = getnamecallmethod()
            if method == "FireServer"
               and typeof(self) == "Instance"
               and self.ClassName == "RemoteEvent"
               and self.Name == "ChainThrow"
               and ChainCfg.Enabled then
                local args = table.pack(...)
                local ok, changed = pcall(TryRedirect, args)
                if ok and changed then
                    if setnamecallmethod then setnamecallmethod(method) end
                    return oldNamecall(self, table.unpack(args, 1, args.n))
                end
            end
            if setnamecallmethod then setnamecallmethod(method) end
            return oldNamecall(self, ...)
        end))
        ChainCfg.HookOK = true
        return true
    end

        local function setEnabled(state)
            ChainCfg.Enabled = state == true
            if ChainCfg.Enabled and not ChainCfg.HookOK then
                InstallChainHook()
            end
            print("[ChainAim]", ChainCfg.Enabled and "Enabled" or "Disabled")
        end

    KillerFeatureAPI.Butcher = ChainCfg
    KillerFeatureAPI.SetButcherEnabled = setEnabled
    KillerFeatureAPI.SetButcherHighlight = function(value)
        ChainCfg.Highlight = value == true
        if not ChainCfg.Highlight then ChainHighlight.Adornee = nil end
    end
    KillerFeatureAPI.SetButcherPrediction = function(value) ChainCfg.Prediction = value == true end
    KillerFeatureAPI.SetButcherPredictionMultiplier = function(value)
        ChainCfg.PredMultiplier = math.clamp(tonumber(value) or 1.0, 0, 3)
    end
    KillerFeatureAPI.SetButcherRange = function(value)
        ChainCfg.Range = math.clamp(tonumber(value) or 50, 10, 200)
    end
    KillerFeatureAPI.SetButcherSpeed = function(value)
        ChainCfg.Speed = math.clamp(tonumber(value) or 140, 50, 300)
    end
    KillerFeatureAPI.SetButcherAimHeight = function(value)
        ChainCfg.AimHeightOffset = math.clamp(tonumber(value) or 0.5, -2, 3)
    end

    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.H then
            setEnabled(not ChainCfg.Enabled)
        end
    end)

    task.spawn(function() pcall(InstallChainHook) end)

    _G.N3K0P01_ChainAim = ChainCfg
    _G.N3K0P01_ChainAim_SetEnabled = setEnabled
    _G.N3K0P01_ChainAim_Destroy = function()
        ChainCfg.Enabled = false
        ChainHighlight.Adornee = nil
        if ChainHighlight then pcall(function() ChainHighlight:Destroy() end) end
        print("[ChainAim] Destroyed")
    end
end
end, debug.traceback)
if not ButcherCoreOK then warn("[Killer Integration] Silent Aim Butcher backend failed: " .. tostring(ButcherCoreError)) end

-- CUQYPUQY Fake Perks backend; controls remain inside the CUQYPUQY UI.
        -- Integrated Fake Perks backend (no secondary UI window).
        do
            local Players = game:GetService("Players")
            local localPlayer = Players.LocalPlayer
_G.Ox = _G.Ox or {}
_G.Ox.FakePerks = {
    QuickRecoveryEnabled = false,
    PerfectLandingEnabled = false,
    FlowstateEnabled = false,
    FakeAdrenalineRush = false,
    PerkCooldown = 10,
    boostActive = false,
    perfectLandingBoostActive = false,
    fsOnCooldown = false,
    lastQRTime = 0,
    lastPLTime = 0,
    lastFSTime = 0,
    qrConnection = nil,
    plConnection = nil,
    fsConnection = nil,
    fsAnimConnection = nil,
    adrenalineOn = false,
    adrenalineConns = {},
    lastARTime = 0,
}

local FakePerks = _G.Ox.FakePerks

local function isSurvivor()
    local team = localPlayer.Team
    return team ~= nil and team.Name == "Survivors"
end

local function isPlayingVaultAnimation(character)
    if not character then return false end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return false end
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then return false end

    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        if track.Animation and string.find(tostring(track.Animation.AnimationId), "126081405469607", 1, true) then
            return true
        end
    end
    return false
end

local function startQuickRecoveryBoost(character)
    if not FakePerks.QuickRecoveryEnabled or not isSurvivor() then return end
    if FakePerks.boostActive then return end
    if tick() - FakePerks.lastQRTime < FakePerks.PerkCooldown then return end

    FakePerks.boostActive = true
    FakePerks.lastQRTime = tick()
    local startedAt = tick()

    task.spawn(function()
        while FakePerks.QuickRecoveryEnabled and tick() - startedAt < 3 do
            if character and character.Parent then
                character:SetAttribute("speedboost", 1.4)
            end
            task.wait()
        end
        if character and character.Parent then
            character:SetAttribute("speedboost", 1)
        end
        FakePerks.boostActive = false
    end)
end

local function attachQuickRecovery(character)
    if FakePerks.qrConnection then
        FakePerks.qrConnection:Disconnect()
        FakePerks.qrConnection = nil
    end
    if not character then return end

    FakePerks.qrConnection = character:GetAttributeChangedSignal("isvaulting"):Connect(function()
        if character:GetAttribute("isvaulting") == true then
            task.spawn(function()
                task.wait(0.05)
                local playingVault = isPlayingVaultAnimation(character)
                if not playingVault then
                    task.wait(0.05)
                    playingVault = isPlayingVaultAnimation(character)
                end
                if not playingVault and character:GetAttribute("isvaulting") == true then
                    startQuickRecoveryBoost(character)
                end
            end)
        end
    end)
end

local function toggleQuickRecovery(enabled)
    FakePerks.QuickRecoveryEnabled = enabled
    if enabled and localPlayer.Character then
        attachQuickRecovery(localPlayer.Character)
    elseif not enabled and FakePerks.qrConnection then
        FakePerks.qrConnection:Disconnect()
        FakePerks.qrConnection = nil
    end
    CUQYPUQY_Notify("Fake Quick Recovery", enabled and "AKTIF" or "NONAKTIF", 2)
end

local function startPerfectLandingBoost(character)
    if not FakePerks.PerfectLandingEnabled or not isSurvivor() then return end
    if FakePerks.perfectLandingBoostActive then return end
    if tick() - FakePerks.lastPLTime < FakePerks.PerkCooldown then return end

    FakePerks.perfectLandingBoostActive = true
    FakePerks.lastPLTime = tick()
    local startedAt = tick()
    task.spawn(function()
        while FakePerks.perfectLandingBoostActive and tick() - startedAt < 3 do
            if character and character.Parent then
                character:SetAttribute("speedboost", 1.4)
            end
            task.wait()
        end
        if character and character.Parent then
            character:SetAttribute("speedboost", 1)
        end
        FakePerks.perfectLandingBoostActive = false
    end)
end

local function attachPerfectLanding(character)
    if FakePerks.plConnection then
        FakePerks.plConnection:Disconnect()
        FakePerks.plConnection = nil
    end
    if not character then return end

    FakePerks.plConnection = character:GetAttributeChangedSignal("speedboost"):Connect(function()
        if not isSurvivor() then return end
        if character:GetAttribute("speedboost") == 0.625 then
            startPerfectLandingBoost(character)
        end
    end)
end

local function togglePerfectLanding(enabled)
    FakePerks.PerfectLandingEnabled = enabled
    if enabled then
        if localPlayer.Character then attachPerfectLanding(localPlayer.Character) end
    else
        if FakePerks.plConnection then
            FakePerks.plConnection:Disconnect()
            FakePerks.plConnection = nil
        end
        if FakePerks.perfectLandingBoostActive and localPlayer.Character then
            localPlayer.Character:SetAttribute("speedboost", 1)
            FakePerks.perfectLandingBoostActive = false
        end
    end
    CUQYPUQY_Notify("Fake Perfect Landing", enabled and "AKTIF" or "NONAKTIF", 2)
end

local function attachFlowstate(character)
    if FakePerks.fsConnection then
        FakePerks.fsConnection:Disconnect()
        FakePerks.fsConnection = nil
    end
    if FakePerks.fsAnimConnection then
        FakePerks.fsAnimConnection:Disconnect()
        FakePerks.fsAnimConnection = nil
    end
    if not character then return end

    local humanoid = character:WaitForChild("Humanoid", 3)
    if not humanoid then return end
    local animator = humanoid:WaitForChild("Animator", 3)
    if not animator then return end

    FakePerks.fsAnimConnection = animator.AnimationPlayed:Connect(function(track)
        if not track.Animation or track.Animation.AnimationId ~= "rbxassetid://136962284480779" then return end
        local stoppedConnection
        stoppedConnection = track.Stopped:Connect(function()
            if stoppedConnection then stoppedConnection:Disconnect() end
            FakePerks.lastFSTime = tick()
            FakePerks.fsOnCooldown = true
            if character and character.Parent then
                character:SetAttribute("Flowstate", false)
            end
            task.delay(FakePerks.PerkCooldown, function()
                FakePerks.fsOnCooldown = false
                if FakePerks.FlowstateEnabled and character and character.Parent then
                    character:SetAttribute("Flowstate", true)
                end
            end)
        end)
    end)

    FakePerks.fsConnection = character:GetAttributeChangedSignal("Flowstate"):Connect(function()
        if not FakePerks.FlowstateEnabled or not isSurvivor() then return end
        local value = character:GetAttribute("Flowstate")
        if value == true then
            if FakePerks.fsOnCooldown or tick() - FakePerks.lastFSTime < FakePerks.PerkCooldown then
                character:SetAttribute("Flowstate", false)
            end
        elseif value == false and not FakePerks.fsOnCooldown then
            if FakePerks.PerkCooldown <= tick() - FakePerks.lastFSTime then
                character:SetAttribute("Flowstate", true)
            end
        end
    end)

    task.wait(0.5)
    if FakePerks.FlowstateEnabled and character and character.Parent then
        character:SetAttribute("Flowstate", true)
    end
end

local function toggleFlowstate(enabled)
    FakePerks.FlowstateEnabled = enabled
    if enabled then
        if localPlayer.Character then attachFlowstate(localPlayer.Character) end
    else
        if FakePerks.fsConnection then
            FakePerks.fsConnection:Disconnect()
            FakePerks.fsConnection = nil
        end
        if FakePerks.fsAnimConnection then
            FakePerks.fsAnimConnection:Disconnect()
            FakePerks.fsAnimConnection = nil
        end
        if localPlayer.Character then
            localPlayer.Character:SetAttribute("Flowstate", false)
        end
    end
    CUQYPUQY_Notify("Fake Flowstate", enabled and "AKTIF" or "NONAKTIF", 2)
end

local function clearAdrenalineConnections()
    for _, connection in ipairs(FakePerks.adrenalineConns or {}) do
        pcall(function() connection:Disconnect() end)
    end
    FakePerks.adrenalineConns = {}
end

local function startAdrenalineRush(character)
    if not FakePerks.FakeAdrenalineRush or not isSurvivor() then return end
    if not character or not character.Parent or FakePerks.boostActive then return end
    if tick() - (FakePerks.lastARTime or 0) < FakePerks.PerkCooldown then return end

    FakePerks.boostActive = true
    FakePerks.lastARTime = tick()
    local startedAt = tick()
    task.spawn(function()
        while FakePerks.FakeAdrenalineRush and tick() - startedAt < 5 do
            if character and character.Parent then
                character:SetAttribute("speedboost", 1.4)
            end
            task.wait()
        end
        if character and character.Parent then
            character:SetAttribute("speedboost", 1)
        end
        FakePerks.boostActive = false
    end)
end

local function attachAdrenalineRush(character)
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
    if not humanoid then return end
    local previousHealth = humanoid.Health

    table.insert(FakePerks.adrenalineConns, humanoid.HealthChanged:Connect(function(newHealth)
        if not FakePerks.FakeAdrenalineRush then return end
        if newHealth < previousHealth and newHealth <= 50 and newHealth > 0 then
            startAdrenalineRush(character)
        end
        previousHealth = newHealth
    end))
end

local function toggleAdrenalineRush(enabled)
    FakePerks.FakeAdrenalineRush = enabled == true
    FakePerks.adrenalineOn = enabled == true
    clearAdrenalineConnections()

    if not enabled then
        CUQYPUQY_Notify("Fake Perks", "Adrenaline Rush OFF", 2)
        return
    end

    attachAdrenalineRush(localPlayer.Character)
    CUQYPUQY_Notify("Fake Perks", "Adrenaline Rush ON", 3)
end

-- Restore listeners after respawn while each related toggle remains enabled.
local respawnConnection = localPlayer.CharacterAdded:Connect(function(character)
    task.wait(0.5)
    if FakePerks.QuickRecoveryEnabled then attachQuickRecovery(character) end
    if FakePerks.PerfectLandingEnabled then attachPerfectLanding(character) end
    if FakePerks.FlowstateEnabled then attachFlowstate(character) end
    if FakePerks.FakeAdrenalineRush then attachAdrenalineRush(character) end
end)


            _G.CUQYPUQY_FakePerks = {
                SetQuickRecovery = toggleQuickRecovery,
                SetPerfectLanding = togglePerfectLanding,
                SetFlowstate = toggleFlowstate,
                SetAdrenalineRush = toggleAdrenalineRush,
                SetCooldown = function(value) FakePerks.PerkCooldown = math.max(0, tonumber(value) or 10) end,
            }
        end

-- Aim Lock Gun: isolated module with real FOV filtering, capped range and hold-to-aim.
do
    local GunAim = {
        Enabled = false, Holding = false, TargetMode = "Killer",
        Strength = 10, Predict = true, PredictStrength = 0.18,
        FOV = 100, LockDistance = 500, VisibilityCheck = false,
        AimPart = "HumanoidRootPart", Target = nil,
    }

    local GunAimConnection
    local CurrentGunButton
    local FOVGui, FOVCircle, FOVStroke

    local function GA_IsVisible(part)
        local cam = workspace.CurrentCamera
        if not cam or not part or not part.Parent then return true end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { LocalPlayer.Character }
        local origin = cam.CFrame.Position
        local result = workspace:Raycast(origin, part.Position - origin, rp)
        if not result then return true end
        return result.Instance:IsDescendantOf(part.Parent)
    end

    local function GA_GetButton()
        local current = LocalPlayer:FindFirstChild("PlayerGui")
        for segment in string.gmatch("Survivor-mob.Controls.Gui-mob", "[^%.]+") do
            current = current and current:FindFirstChild(segment)
        end
        return current
    end

    local function GA_IsValidPlayer(player)
        if player == LocalPlayer or not player.Character or not player.Team then return false end
        local teamName = string.lower(player.Team.Name or "")
        return string.find(teamName, "killer", 1, true) ~= nil
    end

    -- Returns the nearest valid target on screen and its screen-space distance.
    -- FOV is applied separately so the circle can show red/ green accurately.
    local function GA_GetNearestCandidate()
        local cam = workspace.CurrentCamera
        if not cam then return nil, math.huge end
        local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        local closest, shortest = nil, math.huge
        for _, player in ipairs(Players:GetPlayers()) do
            if GA_IsValidPlayer(player) then
                local character = player.Character
                local part = character:FindFirstChild(GunAim.AimPart)
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if part and humanoid and humanoid.Health > 0 then
                    local worldDistance = (part.Position - cam.CFrame.Position).Magnitude
                    if worldDistance <= GunAim.LockDistance then
                        local screenPosition, onScreen = cam:WorldToViewportPoint(part.Position)
                        if onScreen then
                            local screenDistance = (Vector2.new(screenPosition.X, screenPosition.Y) - center).Magnitude
                            if screenDistance < shortest then
                                if GunAim.VisibilityCheck and not GA_IsVisible(part) then continue end
                                shortest, closest = screenDistance, part
                            end
                        end
                    end
                end
            end
        end
        return closest, shortest
    end

    local function GA_CreateFOV()
        if FOVGui and FOVGui.Parent then return end
        local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not playerGui then return end
        FOVGui = Instance.new("ScreenGui")
        FOVGui.Name = "CUQYPUQY_AimlockGun_FOV"
        FOVGui.ResetOnSpawn = false
        FOVGui.IgnoreGuiInset = true
        FOVGui.DisplayOrder = 999
        FOVGui.Enabled = false
        FOVGui.Parent = playerGui

        FOVCircle = Instance.new("Frame")
        FOVCircle.Name = "FOVCircle"
        FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
        FOVCircle.Position = UDim2.fromScale(0.5, 0.5)
        FOVCircle.Size = UDim2.fromOffset(GunAim.FOV * 2, GunAim.FOV * 2)
        FOVCircle.BackgroundTransparency = 1
        FOVCircle.BorderSizePixel = 0
        FOVCircle.Parent = FOVGui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = FOVCircle
        FOVStroke = Instance.new("UIStroke")
        FOVStroke.Thickness = 2
        FOVStroke.Transparency = 0
        FOVStroke.Color = Color3.fromRGB(70, 255, 100) -- hijau (target di luar radius)
        FOVStroke.Parent = FOVCircle
    end

    local function GA_UpdateFOV(candidateDistance)
        GA_CreateFOV()
        if not FOVGui or not FOVCircle then return end
        local cam = workspace.CurrentCamera
        if not cam then FOVGui.Enabled = false; return end
        FOVCircle.Size = UDim2.fromOffset(GunAim.FOV * 2, GunAim.FOV * 2)
        FOVGui.Enabled = GunAim.Enabled
        if FOVStroke then
            FOVStroke.Color = (candidateDistance <= GunAim.FOV)
                and Color3.fromRGB(255, 65, 65)   -- merah: target di dalam radius
                or Color3.fromRGB(70, 255, 100)   -- hijau: target di luar radius
        end
    end

    local function GA_Start()
        if GunAimConnection then return end
        GunAimConnection = RunService.RenderStepped:Connect(function()
            if not GunAim.Enabled then
                GunAim.Target = nil
                if FOVGui then FOVGui.Enabled = false end
                return
            end
            local candidate, screenDistance = GA_GetNearestCandidate()
            GA_UpdateFOV(screenDistance)
            if not GunAim.Holding then
                GunAim.Target = nil
                return
            end
            if not candidate or screenDistance > GunAim.FOV then
                GunAim.Target = nil
                return
            end
            GunAim.Target = candidate
            local aimPosition = candidate.Position
            if GunAim.Predict then
                aimPosition = aimPosition + candidate.AssemblyLinearVelocity * GunAim.PredictStrength
            end
            local cam = workspace.CurrentCamera
            if cam then
                local strength = math.clamp(tonumber(GunAim.Strength) or 10, 1, 20)
                local alpha

                -- 1-10: gradual tracking; 11-15: strong lock; 16-20: near-instant to instant.
                if strength <= 10 then
                    alpha = strength * 0.055
                elseif strength <= 15 then
                    alpha = 0.55 + (strength - 10) * 0.07
                else
                    alpha = 0.90 + (strength - 15) * 0.02
                end

                cam.CFrame = cam.CFrame:Lerp(
                    CFrame.new(cam.CFrame.Position, aimPosition),
                    math.clamp(alpha, 0, 1)
                )
            end
        end)
    end

    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton2 and GunAim.Enabled then
            GunAim.Holding = true
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            GunAim.Holding = false
            GunAim.Target = nil
        end
    end)

    task.spawn(function()
        while true do
            task.wait(1)
            local button = GA_GetButton()
            if button and button ~= CurrentGunButton then
                CurrentGunButton = button
                button.InputBegan:Connect(function(input)
                    if (input.UserInputType == Enum.UserInputType.Touch
                        or input.UserInputType == Enum.UserInputType.MouseButton2) and GunAim.Enabled then
                        GunAim.Holding = true
                    end
                end)
                button.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.Touch
                        or input.UserInputType == Enum.UserInputType.MouseButton2 then
                        GunAim.Holding = false
                        GunAim.Target = nil
                    end
                end)
            end
        end
    end)

    CUQYPUQYState.GunAimGun = GunAim
    CUQYPUQYState.GunAimGunStart = GA_Start
end



-- Anti Slow Vault + Auto Dodge Crouch backends (ported from cuqy Ror).
do
    local CollectionService = game:GetService("CollectionService")
    local genv = (getgenv and getgenv()) or _G
    local SV = { UnlimitedVault = false }
    genv.cuqySV = SV

    local function remote(...)
        local node = ReplicatedStorage
        for _, name in ipairs({ ... }) do node = node and node:FindFirstChild(name) end
        return node
    end

    local function tagRemover(tagName, connName, enabledFn)
        return function(on)
            if on then
                for _, inst in ipairs(CollectionService:GetTagged(tagName)) do
                    CollectionService:RemoveTag(inst, tagName)
                end
                setConn(connName, CollectionService:GetInstanceAddedSignal(tagName):Connect(function(inst)
                    if enabledFn() then CollectionService:RemoveTag(inst, tagName) end
                end))
            else
                disconnect(connName)
            end
        end
    end
    local setUnlimitedVault = tagRemover("Blocked", "cuqy_UnlimitedVault", function()
        return SV.UnlimitedVault
    end)

    local NS = { On = false, Conn = nil, Base = 17, Until = 0 }
    local genvA = (getgenv and getgenv()) or _G
    local AF = genvA.cuqyAntiFall or { On = false }
    genvA.cuqyAntiFall = AF
    AF.On = false

    local function nsAttach(hum)
        if NS.Conn then NS.Conn:Disconnect(); NS.Conn = nil end
        if not hum then return end
        NS.Conn = RunService.Heartbeat:Connect(function()
            if not NS.On or os.clock() > NS.Until or not hum.Parent then return end
            if CUQYPUQY_IsKiller(LocalPlayer) then return end
            local ch = LocalPlayer.Character
            if ch and (ch:GetAttribute("IsHooked") or ch:GetAttribute("IsCarried") or hum.Health <= 50) then return end
            if hum.WalkSpeed < NS.Base - 0.05 then
                pcall(function() hum.WalkSpeed = NS.Base end)
            end
        end)
    end

    -- Anti Fall Damage (from cuqy): drop the Mechanics.Fall FireServer call at the __namecall level.
    if not genvA.cuqyFallHooked then
        genvA.cuqyFallHooked = true
        task.spawn(function()
            local installed = pcall(function()
                local mt = getrawmetatable and getrawmetatable(game)
                if not mt then error("getrawmetatable unavailable") end
                local oldNamecall = mt.__namecall
                if setreadonly then setreadonly(mt, false) end
                mt.__namecall = (newcclosure or function(f) return f end)(function(self, ...)
                    local cur = genvA.cuqyAntiFall
                    if cur and cur.On and not checkcaller() then
                        local method = getnamecallmethod()
                        if method == "FireServer" then
                            local ok, name = pcall(function() return self.Name end)
                            if ok and name == "Fall" then
                                local par = self.Parent
                                if par and par.Name == "Mechanics" then
                                    return nil
                                end
                            end
                        end
                    end
                    return oldNamecall(self, ...)
                end)
                if setreadonly then setreadonly(mt, true) end
            end)
            if not installed then genvA.cuqyFallHooked = false end
        end)
    end

    local function setAntiFall(on)
        AF.On = on == true
    end

    local AlwaysFastVaultState = genv.cuqyAlwaysFastVaultState or { Enabled = false }
    genv.cuqyAlwaysFastVaultState = AlwaysFastVaultState
    local function InstallAlwaysFastVaultHooks()
        pcall(function()
            local modules = ReplicatedStorage:WaitForChild("Modules", 5)
            local survivors = modules and modules:WaitForChild("Survivors", 5)
            local module = survivors and survivors:WaitForChild("SurvivorVault", 5)
            local mod = module and require(module)
            if mod and type(mod.evaluate) == "function" and not mod._cuqyAlwaysFastVaultHooked then
                mod._cuqyAlwaysFastVaultOriginal = mod.evaluate
                mod.evaluate = function(self, ...)
                    if genv.cuqyAlwaysFastVaultState and genv.cuqyAlwaysFastVaultState.Enabled then
                        return true, "ready", 5
                    end
                    return mod._cuqyAlwaysFastVaultOriginal(self, ...)
                end
                mod._cuqyAlwaysFastVaultHooked = true
            end
        end)
        pcall(function()
            local modules = ReplicatedStorage:WaitForChild("Modules", 5)
            local survivors = modules and modules:WaitForChild("Survivors", 5)
            local module = survivors and survivors:WaitForChild("SurvivorAnimationsController", 5)
            local ctl = module and require(module)
            if ctl and type(ctl._validateFastVault) == "function" and not ctl._cuqyAlwaysFastVaultHooked then
                ctl._cuqyAlwaysFastVaultOriginal = ctl._validateFastVault
                ctl._validateFastVault = function(self, ...)
                    if genv.cuqyAlwaysFastVaultState and genv.cuqyAlwaysFastVaultState.Enabled then
                        return true, "ready", 5
                    end
                    return ctl._cuqyAlwaysFastVaultOriginal(self, ...)
                end
                ctl._cuqyAlwaysFastVaultHooked = true
            end
        end)
    end

    local function setAlwaysFastVault(on)
        AlwaysFastVaultState.Enabled = on == true
        if AlwaysFastVaultState.Enabled then
            task.spawn(function()
                for _ = 1, 20 do
                    InstallAlwaysFastVaultHooks()
                    task.wait(0.25)
                end
            end)
        end
    end

    setConn("cuqy_SlowCharAdded", LocalPlayer.CharacterAdded:Connect(function(ch)
        local hum = ch:WaitForChild("Humanoid", 5)
        if NS.On then nsAttach(hum) end
    end))

    -- Auto Dodge Crouch listens for the killer's attack animation.
    local function triggerCrouch()
        task.spawn(function()
            local c = LocalPlayer.Character
            if not c then return end
            local hum = c:FindFirstChildOfClass("Humanoid")
            local changeAttr = remote("Remotes", "Mechanics", "ChangeAttribute")
            local function pressCrouchBtn()
                pcall(function()
                    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                    local mob = pg and pg:FindFirstChild("Survivor-mob")
                    local ctrl = mob and mob:FindFirstChild("Controls")
                    local btn = ctrl and ctrl:FindFirstChild("crouch")
                    if btn and firesignal then firesignal(btn.MouseButton1Click) end
                end)
            end
            pcall(function() c:SetAttribute("Crouching", true) end)
            if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", true) end) end
            local run = remote("Remotes", "Chase", "Runevent")
            if run then pcall(function() run:FireServer(c, false) end) end
            if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end) end
            pressCrouchBtn()
            local t0 = tick()
            while tick() - t0 < 1.2 do
                if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", true) end) end
                task.wait(0.1)
            end
            pcall(function() c:SetAttribute("Crouching", false) end)
            if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", false) end) end
            if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end) end
            pressCrouchBtn()
        end)
    end

    CUQYPUQYState.AutoCrouch = CUQYPUQYState.AutoCrouch == true
    local CROUCH_DODGE_ANIMATION_ID = "100014992013740"
    local watchedCharacters = setmetatable({}, { __mode = "k" })
    local watchedAnimators = setmetatable({}, { __mode = "k" })

    local function attachCrouchDodgeAnimator(killerCharacter, animator)
        if not animator or watchedAnimators[animator] then return end
        watchedAnimators[animator] = true
        animator.AnimationPlayed:Connect(function(track)
            if not CUQYPUQYState.AutoCrouch then return end
            local animation = track and track.Animation
            local animationId = animation and animation.AnimationId or ""
            if animationId:match("%d+") ~= CROUCH_DODGE_ANIMATION_ID then return end
            local myCharacter = LocalPlayer.Character
            if not myCharacter then return end
            local state = myCharacter:GetAttribute("State")
            if myCharacter:GetAttribute("Knocked") == true or myCharacter:GetAttribute("IsHooked") == true
                or state == "Downed" or state == "Dead" then return end
            local myRoot = myCharacter:FindFirstChild("HumanoidRootPart")
            local killerRoot = killerCharacter and killerCharacter:FindFirstChild("HumanoidRootPart")
            if myRoot and killerRoot and (myRoot.Position - killerRoot.Position).Magnitude <= 40 then
                triggerCrouch()
            end
        end)
    end

    local function attachCrouchDodgeCharacter(killerCharacter)
        if not killerCharacter or watchedCharacters[killerCharacter] then return end
        watchedCharacters[killerCharacter] = true
        local humanoid = killerCharacter:FindFirstChildOfClass("Humanoid") or killerCharacter:WaitForChild("Humanoid", 5)
        if not humanoid then return end
        local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5)
        if animator then attachCrouchDodgeAnimator(killerCharacter, animator) end
        humanoid.ChildAdded:Connect(function(child)
            if child:IsA("Animator") then attachCrouchDodgeAnimator(killerCharacter, child) end
        end)
    end

    local function watchCrouchDodgePlayer(player)
        if player == LocalPlayer then return end
        local function tryAttach()
            if player.Team and player.Team.Name == "Killer" and player.Character then
                attachCrouchDodgeCharacter(player.Character)
            end
        end
        player.CharacterAdded:Connect(function()
            task.wait(0.2)
            tryAttach()
        end)
        player:GetPropertyChangedSignal("Team"):Connect(tryAttach)
        tryAttach()
    end

    for _, player in ipairs(Players:GetPlayers()) do watchCrouchDodgePlayer(player) end
    setConn("Anon_AutoCrouch_PlayerAdded", Players.PlayerAdded:Connect(watchCrouchDodgePlayer))

    _G.CUQYPUQY_AntiSlowVault = {
        SetUnlimitedVault = function(v)
            SV.UnlimitedVault = v == true
            setUnlimitedVault(SV.UnlimitedVault)
        end,
        SetAlwaysFastVault = setAlwaysFastVault,
        SetAntiFallSlow = function(v)
            NS.On = v == true
            NS.Until = math.huge
            local ch = LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if NS.On then nsAttach(hum)
            elseif NS.Conn then NS.Conn:Disconnect(); NS.Conn = nil end
        end,
        SetAntiFallDamage = setAntiFall,
    }
end

-- God Mode backend.
CUQYPUQYState.GodMode = CUQYPUQYState.GodMode == true
setConn("cuqy_GodMode_Heartbeat", RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if CUQYPUQYState.GodMode and hum and hum.Health > 0 and hum.Health < hum.MaxHealth then
        pcall(function() hum.Health = hum.MaxHealth end)
    end
end))


do
    CUQYPUQYState.FLASH_SilentAim = CUQYPUQYState.FLASH_SilentAim or false
    CUQYPUQYState.FLASH_Laser = CUQYPUQYState.FLASH_Laser ~= false
    CUQYPUQYState.FLASH_TargetPart = CUQYPUQYState.FLASH_TargetPart or "Head"
    CUQYPUQYState.FLASH_Range = CUQYPUQYState.FLASH_Range or 120
    CUQYPUQYState.FLASH_Smooth = CUQYPUQYState.FLASH_Smooth or 0.35

    local FlashState = { Active = false, LaserBeam = nil, FlashlightPart = nil, Hooked = false }
    local function Flash_GetActivateRemote()
        local r = ReplicatedStorage:FindFirstChild("Remotes")
        local i = r and r:FindFirstChild("Items")
        local f = i and i:FindFirstChild("Flashlight")
        local a = f and f:FindFirstChild("Activate")
        if a and a:IsA("RemoteEvent") then return a end
    end
    local function Flash_GetTargetPart(char)
        if not char then return nil end
        local part = char:FindFirstChild(CUQYPUQYState.FLASH_TargetPart or "Head")
        if part and part:IsA("BasePart") then return part end
        return char:FindFirstChild("Head") or char:FindFirstChild("UpperTorso")
            or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    end
    local function Flash_GetTarget()
        local myChar = LocalPlayer.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myRoot then return nil end
        local best, bestD = nil, math.huge
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character and CUQYPUQY_IsKiller(plr) then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                local part = hum and hum.Health > 0 and Flash_GetTargetPart(plr.Character)
                if part then
                    local d = (myRoot.Position - part.Position).Magnitude
                    if d <= (tonumber(CUQYPUQYState.FLASH_Range) or 120) and d < bestD then
                        best, bestD = part, d
                    end
                end
            end
        end
        return best
    end
    local function Flash_ClearLaser()
        if FlashState.LaserBeam then
            pcall(function() FlashState.LaserBeam:Destroy() end)
            FlashState.LaserBeam = nil
        end
    end
    local function Flash_UpdateLaser(origin, target)
        if not FlashState.LaserBeam then
            local beam = Instance.new("Part")
            beam.Name = "cuqySilentFlashlightLaser"
            beam.Anchored = true
            beam.CanCollide = false
            beam.CanTouch = false
            beam.CanQuery = false
            beam.CastShadow = false
            beam.Material = Enum.Material.Neon
            beam.Color = Color3.fromRGB(255, 255, 255)
            beam.Transparency = 0.35
            beam.Parent = workspace
            FlashState.LaserBeam = beam
        end
        local dist = (target - origin).Magnitude
        if dist < 0.1 then return end
        local beam = FlashState.LaserBeam
        beam.Size = Vector3.new(0.16, 0.16, dist)
        beam.CFrame = CFrame.new((origin + target) / 2, target)
        beam.Transparency = 0.35
    end
    local function Flash_GetOrigin(cam)
        local src = FlashState.FlashlightPart
        if typeof(src) == "Instance" then
            if src:IsA("BasePart") then return src.Position end
            local part = src:FindFirstChildWhichIsA("BasePart", true)
            if part then return part.Position end
        end
        local char = LocalPlayer.Character
        local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
            or char:FindFirstChild("HumanoidRootPart"))
        if hand and hand:IsA("BasePart") then return hand.Position end
        return cam and cam.CFrame.Position
    end
    local function Flash_Step()
        if not (CUQYPUQYState.FLASH_SilentAim and FlashState.Active) then
            if FlashState.LaserBeam then FlashState.LaserBeam.Transparency = 1 end
            return
        end
        local cam = workspace.CurrentCamera
        local target = Flash_GetTarget()
        if not (cam and target) then
            if FlashState.LaserBeam then FlashState.LaserBeam.Transparency = 1 end
            return
        end
        local smooth = math.clamp(tonumber(CUQYPUQYState.FLASH_Smooth) or 0.35, 0.05, 1)
        local origin = Flash_GetOrigin(cam)
        if CUQYPUQYState.FLASH_Laser and origin then
            pcall(Flash_UpdateLaser, origin, target.Position)
        elseif FlashState.LaserBeam then
            FlashState.LaserBeam.Transparency = 1
        end
        pcall(function()
            cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, target.Position), smooth)
        end)
        pcall(function()
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root then
                root.CFrame = CFrame.new(root.Position, Vector3.new(target.Position.X, root.Position.Y, target.Position.Z))
            end
        end)
    end
    local function Flash_SetActive(active, part)
        FlashState.Active = active and true or false
        FlashState.FlashlightPart = FlashState.Active and part or nil
        if not FlashState.Active and FlashState.LaserBeam then FlashState.LaserBeam.Transparency = 1 end
    end
    local function Flash_InstallHook()
        if FlashState.Hooked or type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return end
        local remote = Flash_GetActivateRemote()
        if not remote then return end
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            if self == remote and getnamecallmethod() == "FireServer" then
                local args = {...}
                pcall(function() Flash_SetActive(args[2] == true, args[1]) end)
            end
            return oldNamecall(self, ...)
        end)
        FlashState.Hooked = true
    end

    local flashConn
    local function Flash_SetEnabled(v)
        CUQYPUQYState.FLASH_SilentAim = v and true or false
        if v then
            if not flashConn then flashConn = RunService.RenderStepped:Connect(function() pcall(Flash_Step) end) end
            task.spawn(function()
                for _ = 1, 20 do
                    pcall(Flash_InstallHook)
                    if FlashState.Hooked then break end
                    task.wait(0.25)
                end
            end)
        else
            if flashConn then flashConn:Disconnect(); flashConn = nil end
            FlashState.Active = false
            FlashState.FlashlightPart = nil
            Flash_ClearLaser()
        end
    end

    _G.CUQYPUQY_SilentFlashlight = {
        SetEnabled = Flash_SetEnabled,
        SetTargetPart = function(v) CUQYPUQYState.FLASH_TargetPart = v or "Head" end,
        SetRange = function(v) CUQYPUQYState.FLASH_Range = tonumber(v) or 120 end,
        SetSmoothness = function(v) CUQYPUQYState.FLASH_Smooth = tonumber(v) or 0.35 end,
        SetLaser = function(v)
            CUQYPUQYState.FLASH_Laser = v == true
            if not CUQYPUQYState.FLASH_Laser then Flash_ClearLaser() end
        end,
    }
end -- Silent Flashlight backend


-- CUQYPUQY Fast Bandage backend.
do
    local BANDAGE_URL = "https://raw.githubusercontent.com/pandu-hub1/Autofarm/refs/heads/main/Boostbandage.lua"
    local bandageAPI = nil
    local bandageLoaded = false
    local bandageMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    local bandageSpeed = tonumber(_G.CUQYPUQYBandageSpeed) or 50

    local function loadCUQYPUQYBandage()
        if bandageLoaded and bandageAPI then
            return true
        end
        local ok, result = pcall(function()
            return loadstring(game:HttpGet(BANDAGE_URL))()
        end)
        if not ok or type(result) ~= "table" then
            logQuiet("[CUQYPUQY] CUQYPUQY Fast Bandage load failed: " .. tostring(result))
            return false
        end
        bandageAPI = result
        bandageLoaded = true
        if bandageAPI.Config then
            bandageAPI.Config.PreClicksCount = bandageSpeed
        end
        return true
    end

    local function setCUQYPUQYBandageSpeed(value)
        bandageSpeed = math.clamp(math.floor(tonumber(value) or 50), 10, 200)
        _G.CUQYPUQYBandageSpeed = bandageSpeed
        if bandageAPI and bandageAPI.Config then
            bandageAPI.Config.PreClicksCount = bandageSpeed
        end
    end

    local function setCUQYPUQYBandageEnabled(enabled)
        if enabled then
            if not bandageLoaded and not loadCUQYPUQYBandage() then
                warn("[Fast Bandage] Gagal memuat CUQYPUQY Bandage.")
                return false
            end
            if not bandageAPI then return false end
            if bandageAPI.Config then
                bandageAPI.Config.PreClicksCount = bandageSpeed
            end
            if bandageMobile then
                if type(bandageAPI.ShowGUI) == "function" then
                    pcall(bandageAPI.ShowGUI)
                end
            elseif type(bandageAPI.Start) == "function" then
                local ok, result = pcall(bandageAPI.Start)
                if not ok or result == false then
                    warn("[Fast Bandage] CUQYPUQY Bandage gagal dimulai.")
                    return false
                end
            end
            return true
        end

        if bandageAPI then
            if bandageMobile and type(bandageAPI.HideGUI) == "function" then
                pcall(bandageAPI.HideGUI)
            end
            if type(bandageAPI.Stop) == "function" then
                pcall(bandageAPI.Stop)
            end
        end
        return true
    end

    _G.CUQYPUQY_FastBandage = {
        FB_SetEnabled = setCUQYPUQYBandageEnabled,
        FB_SetSpeed = setCUQYPUQYBandageSpeed,
        FB_Load = loadCUQYPUQYBandage,
    }

    setCUQYPUQYBandageSpeed(bandageSpeed)
    task.spawn(function()
        task.wait(2)
        loadCUQYPUQYBandage()
    end)
end

-- Custom buttons: mobile quick controls in the same feature categories.
local function flipFeature(key)
    local control = ConfigCore.Controls[key]
    if control and control.Get and control.Set then control.Set(not control.Get()) end
end
-- Tombol Custom pada kategori hanya mengaktifkan/menyembunyikan quick GUI
-- yang namanya sesuai dengan fitur. Fitur diaktifkan dari quick GUI tersebut.
Callbacks["Custom / Auto Parry V1"] = function()
    if CUQYPUQYState.ToggleMobileCustom then CUQYPUQYState.ToggleMobileCustom("CUQY_Custom_AutoParryV1") end
end
Callbacks["Custom / Auto Parry V2"] = function()
    if CUQYPUQYState.ToggleMobileCustom then CUQYPUQYState.ToggleMobileCustom("CUQY_Custom_AutoParryV2") end
end
Callbacks["Custom / Silent Aim TOF"] = function()
    if CUQYPUQYState.ToggleMobileCustom then CUQYPUQYState.ToggleMobileCustom("CUQY_Custom_SilentAimTOF") end
end
Callbacks["Custom / Silent Flashlight"] = function()
    if CUQYPUQYState.ToggleMobileCustom then CUQYPUQYState.ToggleMobileCustom("CUQY_Custom_SilentFlashlight") end
end

-- Auto Parry V1 callbacks connected to the imported original engine.
local function parryApiV1() return getgenv().CUQYPUQY_AutoParryV1 end
Callbacks["Survivor / Auto Parry V1 Enabled"] = function(v) local a=parryApiV1(); if a and a.SetEnabled then a.SetEnabled(v) end end
Callbacks["Survivor / Auto Parry V1 Distance"] = function(v) local a=parryApiV1(); if a and a.SetRange then a.SetRange(v) end end
Callbacks["Survivor / Auto Parry V1 Facing"] = function(v) local a=parryApiV1(); if a and a.SetFaceSensitivity then a.SetFaceSensitivity(v) end end
Callbacks["Survivor / Auto Parry V1 Aggressive"] = function(v) local a=parryApiV1(); if a and a.SetAggressiveMode then a.SetAggressiveMode(v) end end
Callbacks["Survivor / Auto Parry V1 Range"] = function(v) local a=parryApiV1(); if a and a.SetRangeESP then a.SetRangeESP(v) end end
local function parryApiV2() return getgenv().CUQYPUQY_cuqyParry end
Callbacks["Survivor / Auto Parry V2 Enabled"] = function(v) local a=parryApiV2(); if a then a.SetEnabled(v) end end
Callbacks["Survivor / Auto Parry V2 Distance"] = function(v) local a=parryApiV2(); if a then a.Range = tonumber(v) or 14 end end
Callbacks["Survivor / Auto Parry V2 Facing"] = function(v) local a=parryApiV2(); if a then a.FaceSensitivity = tonumber(v) or 10 end end
Callbacks["Survivor / Auto Parry V2 Aggressive"] = function(v) local a=parryApiV2(); if a then a.AggressiveMode = v == true end end
Callbacks["Survivor / Auto Parry V2 Range"] = function(v)
    local a = parryApiV2()
    if a then
        if a.SetRangeVisible then a.SetRangeVisible(v == true) else a.CircleVisible = v == true end
    end
end

-- cuqy controls call the cuqy Ror feature implementations directly.
Callbacks["Survivor / Enable Silent Aim TOF"] = function(v) if getgenv().CUQYPUQY_TOF then getgenv().CUQYPUQY_TOF.setEnabled(v) end end
Callbacks["Survivor / Smart Predict"] = function(v) if getgenv().CUQYPUQY_TOF then getgenv().CUQYPUQY_TOF.setSmartPredict(v) end end
Callbacks["Survivor / Predict Move"] = function(v) if getgenv().CUQYPUQY_TOF then getgenv().CUQYPUQY_TOF.setPredict(v) end end
Callbacks["Survivor / ZigZag Predict"] = function(v) if getgenv().CUQYPUQY_TOF then getgenv().CUQYPUQY_TOF.setZigZag(v) end end
Callbacks["Survivor / Show Aim Laser"] = function(v) if getgenv().CUQYPUQY_TOF then getgenv().CUQYPUQY_TOF.setShowLaser(v) end end
Callbacks["Survivor / FOV Range"] = function(v) if getgenv().CUQYPUQY_TOF then getgenv().CUQYPUQY_TOF.setFOV(v) end end
Callbacks["Survivor / Lead Scale"] = function(v) if getgenv().CUQYPUQY_TOF then getgenv().CUQYPUQY_TOF.setLeadScale(v) end end
Callbacks["Survivor / DBD Stun Pistol"] = function(v) local api = getgenv().CUQYPUQY_DBDStunPistol; if api then api.SetEnabled(v == true) end end

Callbacks["Survivor / Auto Skill Check"] = function(v)
    AutoSkill.Active = v == true
    if not AutoSkill.Active then AS_Reset(); AS_ApplySpeed(false) end
end
Callbacks["Survivor / Skill Check Speed"] = function(v) AutoSkill.Speed = tonumber(v) or 1 end
Callbacks["Survivor / Skillcheck Method"] = function(v) if v == "Normal" or v == "Perfect" then AutoSkill.Mode = v; AS_Reset() end end
Callbacks["Survivor / Auto Normal Skill Check"] = function(v) AutoSkill.KingScourge = v == true end
Callbacks["Survivor / Hide Skill UI"] = function(v) AutoSkill.HideUI = v == true; AS_HideUI() end
Callbacks["Survivor / Auto Skill Check Trap"] = function(v) TrapSkill.Enabled = v == true; TrapSkill.LastLine = nil; TrapSkill.Busy = false end
Callbacks["Survivor / Trap Skillcheck Method"] = function(v) if v == "Legit" or v == "Instant" then TrapSkill.Mode = v; TrapSkill.LastLine = nil end end

Callbacks["ESP / Player ESP"] = function(v) CUQYPUQY_ESP.Player = v == true; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / ESP Name"] = function(v) CUQYPUQY_ESP.PlayerName = v == true; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / ESP Distance"] = function(v) CUQYPUQY_ESP.PlayerShowDistance = v == true; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / ESP Status Survivor"] = function(v) CUQYPUQY_ESP.Status = v == true; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / ESP Item Icon"] = function(v) CUQYPUQY_ESP.ItemIcon = v == true; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / ESP Hook Count"] = function(v) CUQYPUQY_ESP.HookCount = v == true; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / ESP Killer Warn"] = function(v) CUQYPUQY_ESP.KillerWarn = v == true; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / Player ESP Color"] = function(v) CUQYPUQY_ESP.SurvivorColor = v; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / ESP Max Distance"] = function(v) CUQYPUQY_ESP.SurvivorDistance = tonumber(v) or 500; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / Killer ESP"] = function(v) CUQYPUQY_ESP.KillerEnabled = v == true; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / Killer ESP Name"] = function(v) CUQYPUQY_ESP.KillerName = v == true; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / Killer ESP Color"] = function(v) CUQYPUQY_ESP.KillerColor = v; cuqyRorESPAPI.Refresh() end
Callbacks["ESP / Mode Outline ESP"] = function(v)
    local enabled = v == true
    _G.CUQYPUQYModeOutline = enabled
    CUQYPUQY_ESP.OutlineAll = enabled
    cuqyRorESPAPI.Refresh()
    local oapi = _G.CUQYPUQYObjectESPAPI
    if oapi and oapi.SetOutlineMode then oapi.SetOutlineMode(enabled) end
end


-- All cuqy Ror Object ESP controls call the original backend state handlers.
local function objectESPCall(method, value)
    local api = _G.CUQYPUQYObjectESPAPI
    if api and api[method] then api[method](value) end
end
Callbacks["ESP Object / ESP Generator"] = function(v) objectESPCall("SetGenerator", v) end
Callbacks["ESP Object / Show Progress Gen"] = function(v) objectESPCall("SetProgress", v) end
Callbacks["ESP Object / ESP Pallet"] = function(v) objectESPCall("SetPallet", v) end
Callbacks["ESP Object / ESP Vault"] = function(v) objectESPCall("SetVault", v) end
Callbacks["ESP Object / ESP Hook"] = function(v) objectESPCall("SetHook", v) end
Callbacks["ESP Object / ESP Gate"] = function(v) objectESPCall("SetGate", v) end
Callbacks["ESP Object / ESP SCP"] = function(v) objectESPCall("SetSCP", v) end
Callbacks["ESP Object / ESP Bear Trap"] = function(v) objectESPCall("SetBearTrap", v) end
Callbacks["ESP Object / Generator ESP Color"] = function(v) objectESPCall("SetGeneratorColor", v) end
Callbacks["ESP Object / Pallet ESP Color"] = function(v) objectESPCall("SetPalletColor", v) end
Callbacks["ESP Object / Vault ESP Color"] = function(v) objectESPCall("SetVaultColor", v) end
Callbacks["ESP Object / Hook ESP Color"] = function(v) objectESPCall("SetHookColor", v) end
Callbacks["ESP Object / Gate ESP Color"] = function(v) objectESPCall("SetGateColor", v) end
Callbacks["ESP Object / SCP ESP Color"] = function(v) objectESPCall("SetSCPColor", v) end
Callbacks["ESP Object / Bear Trap ESP Color"] = function(v) objectESPCall("SetBearTrapColor", v) end
Callbacks["ESP Object / Object ESP Radius"] = function(v) objectESPCall("SetRadius", v) end
Callbacks["ESP Object / ESP Transparency"] = function(v) objectESPCall("SetTransparency", v) end

-- Match cuqy Ror's original default-on ESP toggles and default object settings.
CUQYPUQY_ESP.Player = true
CUQYPUQY_ESP.KillerEnabled = true
CUQYPUQY_ESP.PlayerShowDistance = false
CUQYPUQY_RefreshPlayerESPConnection()
objectESPCall("SetRadius", 500)
objectESPCall("SetProgress", false)
objectESPCall("SetBearTrap", true)


-- Added Survivor feature callbacks.
Callbacks["Survivor / Fast Bandage"] = function(v)
    local api = _G.CUQYPUQY_FastBandage
    if api and api.FB_SetEnabled then api.FB_SetEnabled(v == true) end
end
Callbacks["Survivor / Bandage Speed"] = function(v)
    local api = _G.CUQYPUQY_FastBandage
    if api and api.FB_SetSpeed then api.FB_SetSpeed(v) end
end

Callbacks["Survivor / Aimbot Survivor"] = function(v)
    local cfg = CUQYPUQYState.GunAimGun
    if not cfg then return end
    cfg.Enabled = v == true
    if cfg.Enabled and CUQYPUQYState.GunAimGunStart then
        CUQYPUQYState.GunAimGunStart()
    elseif not cfg.Enabled then
        cfg.Holding = false
        cfg.Target = nil
    end
end
Callbacks["Survivor / Aimbot FOV"] = function(v)
    if CUQYPUQYState.GunAimGun then CUQYPUQYState.GunAimGun.FOV = tonumber(v) or 100 end
end
Callbacks["Survivor / Aimbot Distance"] = function(v)
    if CUQYPUQYState.GunAimGun then CUQYPUQYState.GunAimGun.LockDistance = math.clamp(tonumber(v) or 500, 25, 1000) end
end
Callbacks["Survivor / Aimbot Smoothness"] = function(v)
    if CUQYPUQYState.GunAimGun then CUQYPUQYState.GunAimGun.Strength = math.clamp(tonumber(v) or 10, 1, 20) end
end
Callbacks["Survivor / Aimbot Prediction"] = function(v)
    if CUQYPUQYState.GunAimGun then CUQYPUQYState.GunAimGun.Predict = v == true end
end

Callbacks["Survivor / Fake Quick Recovery"] = function(v)
    if _G.CUQYPUQY_FakePerks then _G.CUQYPUQY_FakePerks.SetQuickRecovery(v == true) end
end
Callbacks["Survivor / Fake Perfect Landing"] = function(v)
    if _G.CUQYPUQY_FakePerks then _G.CUQYPUQY_FakePerks.SetPerfectLanding(v == true) end
end
Callbacks["Survivor / Fake Flowstate"] = function(v)
    if _G.CUQYPUQY_FakePerks then _G.CUQYPUQY_FakePerks.SetFlowstate(v == true) end
end
Callbacks["Survivor / Fake Adrenaline Rush"] = function(v)
    if _G.CUQYPUQY_FakePerks then _G.CUQYPUQY_FakePerks.SetAdrenalineRush(v == true) end
end
Callbacks["Survivor / Fake Perk Cooldown"] = function(v)
    if _G.CUQYPUQY_FakePerks then _G.CUQYPUQY_FakePerks.SetCooldown(v) end
end

Callbacks["Survivor / Unlimited Vault"] = function(v)
    if _G.CUQYPUQY_AntiSlowVault then _G.CUQYPUQY_AntiSlowVault.SetUnlimitedVault(v) end
end
Callbacks["Survivor / Always Fast Vault"] = function(v)
    if _G.CUQYPUQY_AntiSlowVault then _G.CUQYPUQY_AntiSlowVault.SetAlwaysFastVault(v) end
end
-- Jerk Off Tool (ported from cuqy_V1_AutoParry_FIXED.lua).
xpcall(function()
    local RS = game:GetService("ReplicatedStorage")
    local genvM = (getgenv and getgenv()) or _G

    ----------------------------------------------------------------
    -- JERK OFF TOOL: backpack tool that plays the animation while equipped.
    ----------------------------------------------------------------
    local JT = { Enabled = false, ToolName = "Jerk Off" }
    local jerkTool, jerkRunning = nil, false

    local function destroyJerkTool()
        if jerkTool then pcall(function() jerkTool:Destroy() end); jerkTool = nil end
    end

    local function createJerkTool()
        destroyJerkTool()
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildWhichIsA("Humanoid")
        local backpack = LocalPlayer:FindFirstChildWhichIsA("Backpack")
        if not humanoid or not backpack then return end

        local tool = Instance.new("Tool")
        tool.Name = JT.ToolName
        tool.ToolTip = "Equip to play the animation"
        tool.RequiresHandle = false
        tool.Parent = backpack
        jerkTool = tool

        local active, track = false, nil
        local function stopAnim()
            active = false
            if track then pcall(function() track:Stop() end); track = nil end
        end
        tool.Equipped:Connect(function() active = true end)
        tool.Unequipped:Connect(stopAnim)
        if humanoid.Died then humanoid.Died:Connect(stopAnim) end

        task.spawn(function()
            while jerkRunning and tool.Parent do
                task.wait()
                if not JT.Enabled or not active then
                    if track then pcall(function() track:Stop() end) end
                    continue
                end
                local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
                if not track then
                    local anim = Instance.new("Animation")
                    anim.AnimationId = (not isR15) and "rbxassetid://72042024" or "rbxassetid://698251653"
                    track = humanoid:LoadAnimation(anim)
                end
                track:Play()
                track:AdjustSpeed(isR15 and 0.7 or 0.65)
                track.TimePosition = 0.6
                task.wait(0.1)
                while track and track.TimePosition < ((not isR15) and 0.65 or 0.7) do
                    task.wait(0.1)
                end
                if track then pcall(function() track:Stop() end) end
            end
            if track then pcall(function() track:Stop() end) end
        end)
    end

    genvM.CUQYPUQY_JerkTool = {
        SetEnabled = function(v)
            JT.Enabled = v == true
            jerkRunning = JT.Enabled
            if JT.Enabled then createJerkTool() else destroyJerkTool() end
        end,
        IsEnabled = function() return JT.Enabled end,
    }
    _G.CUQYPUQY_JerkTool = genvM.CUQYPUQY_JerkTool
    setConn("cuqy_JerkTool_CharAdded", LocalPlayer.CharacterAdded:Connect(function()
        task.wait(1)
        if JT.Enabled then jerkRunning = true; createJerkTool() end
    end))
end, function(e) logQuiet("[CUQYPUQY] Jerk Off error: " .. tostring(e)) end)

Callbacks["Survivor / Anti Fall Slow"] = function(v)
    if _G.CUQYPUQY_AntiSlowVault then _G.CUQYPUQY_AntiSlowVault.SetAntiFallSlow(v) end
end
Callbacks["Survivor / Anti Fall Damage"] = function(v)
    if _G.CUQYPUQY_AntiSlowVault then _G.CUQYPUQY_AntiSlowVault.SetAntiFallDamage(v) end
end
Callbacks["Survivor / Auto Dodge Crouch"] = function(v)
    CUQYPUQYState.AutoCrouch = v == true
end

Callbacks["Survivor / Silent Flashlight"] = function(v)
    if _G.CUQYPUQY_SilentFlashlight then _G.CUQYPUQY_SilentFlashlight.SetEnabled(v == true) end
end
Callbacks["Survivor / Flashlight Target Part"] = function(v)
    if _G.CUQYPUQY_SilentFlashlight then _G.CUQYPUQY_SilentFlashlight.SetTargetPart(type(v) == "table" and v[1] or v) end
end
Callbacks["Survivor / Flashlight Range"] = function(v)
    if _G.CUQYPUQY_SilentFlashlight then _G.CUQYPUQY_SilentFlashlight.SetRange(v) end
end
Callbacks["Survivor / Flashlight Smoothness"] = function(v)
    if _G.CUQYPUQY_SilentFlashlight then _G.CUQYPUQY_SilentFlashlight.SetSmoothness(v) end
end
Callbacks["Survivor / Flashlight Laser"] = function(v)
    if _G.CUQYPUQY_SilentFlashlight then _G.CUQYPUQY_SilentFlashlight.SetLaser(v) end
end
-- Original Auto Dodge Crouch engine ported from cuqyrorrrrr.lua.
do
    CUQYPUQYState.AutoCrouch = CUQYPUQYState.AutoCrouch == true
    local function remote(...)
        local node = ReplicatedStorage
        for _, name in ipairs({ ... }) do
            node = node and node:FindFirstChild(name)
        end
        return node
    end

    local function triggerCrouch()
        task.spawn(function()
            local character = LocalPlayer.Character
            if not character then return end
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local changeAttr = remote("Remotes", "Mechanics", "ChangeAttribute")
            local function pressCrouchButton()
                pcall(function()
                    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                    local mobile = playerGui and playerGui:FindFirstChild("Survivor-mob")
                    local controls = mobile and mobile:FindFirstChild("Controls")
                    local button = controls and controls:FindFirstChild("crouch")
                    if button and firesignal then firesignal(button.MouseButton1Click) end
                end)
            end
            pcall(function() character:SetAttribute("Crouching", true) end)
            if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", true) end) end
            local runEvent = remote("Remotes", "Chase", "Runevent")
            if runEvent then pcall(function() runEvent:FireServer(character, false) end) end
            if humanoid then pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Landed) end) end
            pressCrouchButton()
            local started = tick()
            while tick() - started < 1.2 do
                if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", true) end) end
                task.wait(0.1)
            end
            pcall(function() character:SetAttribute("Crouching", false) end)
            if changeAttr then pcall(function() changeAttr:FireServer("Crouchingserver", false) end) end
            if humanoid then pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Landed) end) end
            pressCrouchButton()
        end)
    end

    local animationId = "100014992013740"
    local watchedCharacters = setmetatable({}, { __mode = "k" })
    local watchedAnimators = setmetatable({}, { __mode = "k" })

    local function attachAnimator(killerCharacter, animator)
        if not animator or watchedAnimators[animator] then return end
        watchedAnimators[animator] = true
        animator.AnimationPlayed:Connect(function(track)
            if not CUQYPUQYState.AutoCrouch then return end
            local animation = track and track.Animation
            local id = animation and animation.AnimationId or ""
            if id:match("%d+") ~= animationId then return end
            local character = LocalPlayer.Character
            if not character then return end
            local state = character:GetAttribute("State")
            if character:GetAttribute("Knocked") == true
                or character:GetAttribute("IsHooked") == true
                or state == "Downed" or state == "Dead" then return end
            local root = character:FindFirstChild("HumanoidRootPart")
            local killerRoot = killerCharacter and killerCharacter:FindFirstChild("HumanoidRootPart")
            if root and killerRoot and (root.Position - killerRoot.Position).Magnitude <= 40 then
                triggerCrouch()
            end
        end)
    end

    local function attachKiller(character)
        if not character or watchedCharacters[character] then return end
        watchedCharacters[character] = true
        local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
        if not humanoid then return end
        local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5)
        if animator then attachAnimator(character, animator) end
        humanoid.ChildAdded:Connect(function(child)
            if child:IsA("Animator") then attachAnimator(character, child) end
        end)
    end

    local function watchPlayer(player)
        if player == LocalPlayer then return end
        local function tryAttach()
            if player.Team and player.Team.Name == "Killer" and player.Character then
                attachKiller(player.Character)
            end
        end
        player.CharacterAdded:Connect(function()
            task.wait(0.2)
            tryAttach()
        end)
        player:GetPropertyChangedSignal("Team"):Connect(tryAttach)
        tryAttach()
    end

    for _, player in ipairs(Players:GetPlayers()) do watchPlayer(player) end
    setConn("cuqy_AutoCrouch_PlayerAdded", Players.PlayerAdded:Connect(watchPlayer))
end

-- Original Auto Wiggle engine ported from cuqyrorrrrr.lua.
do
    local wiggle = { On = false, Spam = 5, Last = 0 }
    setConn("cuqy_AutoWiggle", RunService.Heartbeat:Connect(function()
        if not wiggle.On then return end
        local now = os.clock()
        if now - wiggle.Last < 0.1 then return end
        wiggle.Last = now
        local character = LocalPlayer.Character
        if not character then return end
        local carriedFlag = character:FindFirstChild("IsCarried")
        local carryingFlag = character:FindFirstChild("IsCarrying")
        local carried = (carriedFlag and carriedFlag.Value) or (carryingFlag and carryingFlag.Value)
        if not carried then return end
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local carry = remotes and remotes:FindFirstChild("Carry")
        local event = carry and carry:FindFirstChild("SelfUnHookEvent")
        if not event then return end
        for _ = 1, wiggle.Spam do
            pcall(function() event:FireServer() end)
        end
    end))
    CUQYPUQYState.SetAutoWiggle = function(value)
        wiggle.On = value == true
    end
end

Callbacks["Survivor / Auto Dodge Crouch"] = function(v)
    CUQYPUQYState.AutoCrouch = v == true
end
Callbacks["Survivor / Auto Wiggle"] = function(v)
    if CUQYPUQYState.SetAutoWiggle then CUQYPUQYState.SetAutoWiggle(v) end
end
Callbacks["Survivor / God Mode"] = function(v)
    CUQYPUQYState.GodMode = v == true
end

-- Original cuqy Ror Killer Stage 1: Auto Attack, Infinite Lunge, Aim Lock

do
    local KillerCombatState = getgenv().CUQYPUQY_KillerCombat or {}
    getgenv().CUQYPUQY_KillerCombat = KillerCombatState
    KillerCombatState.AutoAttack = KillerCombatState.AutoAttack == true
    KillerCombatState.AttackRange = math.clamp(tonumber(KillerCombatState.AttackRange) or 12, 5, 30)
    KillerCombatState.AttackCooldown = math.clamp(tonumber(KillerCombatState.AttackCooldown) or 0.15, 0.05, 1)
    KillerCombatState.InfiniteLunge = KillerCombatState.InfiniteLunge == true

    local lastAutoAttack = 0
    local lungeOriginal = nil
    local lungeCharacter = nil

    local function isCUQYPUQYKiller()
        return LocalPlayer and LocalPlayer.Team and string.lower(LocalPlayer.Team.Name) == "killer"
    end

    local function restoreLunge()
        if lungeCharacter and lungeCharacter.Parent and lungeOriginal ~= nil then
            pcall(function() lungeCharacter:SetAttribute("lungeboost", lungeOriginal) end)
        end
        lungeOriginal = nil
        lungeCharacter = nil
    end

    local function updateInfiniteLunge()
        local character = LocalPlayer.Character
        if not character then restoreLunge(); return end
        if not isCUQYPUQYKiller() or not KillerCombatState.InfiniteLunge then
            restoreLunge()
            return
        end
        if lungeCharacter ~= character then
            restoreLunge()
            lungeCharacter = character
            lungeOriginal = character:GetAttribute("lungeboost")
            if lungeOriginal == nil then lungeOriginal = 1 end
        end
        if character:GetAttribute("lungeboost") ~= 999999 then
            pcall(function() character:SetAttribute("lungeboost", 999999) end)
        end
    end

    local function runAutoAttack()
        if not KillerCombatState.AutoAttack or not isCUQYPUQYKiller() then return end
        local now = os.clock()
        if now - lastAutoAttack < KillerCombatState.AttackCooldown then return end
        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local closest, shortest = nil, KillerCombatState.AttackRange
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Team and string.find(string.lower(player.Team.Name), "survivor", 1, true) and player.Character then
                local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                local targetRoot = player.Character:FindFirstChild("HumanoidRootPart")
                if humanoid and targetRoot and humanoid.Health > 35 then
                    local distance = (targetRoot.Position - root.Position).Magnitude
                    if distance <= shortest then shortest, closest = distance, player end
                end
            end
        end
        if not closest then return end
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local attacks = remotes and remotes:FindFirstChild("Attacks")
        local basicAttack = attacks and attacks:FindFirstChild("BasicAttack")
        if basicAttack and basicAttack:IsA("RemoteEvent") then
            lastAutoAttack = now
            pcall(function() basicAttack:FireServer(false) end)
        end
    end


    -- Aim Lock Attack: ported from the supplied cuqy(4).lua source.
    -- Hold M2 (or the in-game touch attack button) to activate target tracking.
    local AimLockState = getgenv().CUQYPUQY_AimLockAttack or {}
    getgenv().CUQYPUQY_AimLockAttack = AimLockState
    AimLockState.Enabled = AimLockState.Enabled == true
    AimLockState.Holding = false
    AimLockState.ShowFOV = AimLockState.ShowFOV == true
    AimLockState.FOV = tonumber(AimLockState.FOV) or 250
    AimLockState.Strength = tonumber(AimLockState.Strength) or 1
    AimLockState.PredictStrength = tonumber(AimLockState.PredictStrength) or 0.12
    AimLockState.LockDistance = tonumber(AimLockState.LockDistance) or 100
    AimLockState.AimPart = AimLockState.AimPart or "HumanoidRootPart"
    AimLockState.VisibilityCheck = true -- default ON setiap script dijalankan
    AimLockState.RuntimeToken = (tonumber(AimLockState.RuntimeToken) or 0) + 1
    local aimRuntimeToken = AimLockState.RuntimeToken
    for _, connection in ipairs(AimLockState.RuntimeConnections or {}) do
        pcall(function() connection:Disconnect() end)
    end
    for _, connection in ipairs(AimLockState.MobileConnections or {}) do
        pcall(function() connection:Disconnect() end)
    end
    AimLockState.RuntimeConnections = {}
    AimLockState.MobileConnections = {}
    if AimLockState._renderConnection then
        pcall(function() AimLockState._renderConnection:Disconnect() end)
        AimLockState._renderConnection = nil
    end

    -- Real on-screen FOV ring (red), centered on the current camera viewport.
    local AimFOVGui
    local AimFOVCircle
    local function CreateAimFOVDisplay()
        local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui")
        local oldGui = playerGui:FindFirstChild("CUQYPUQY_AimLock_FOV")
        if oldGui then oldGui:Destroy() end

        AimFOVGui = Instance.new("ScreenGui")
        AimFOVGui.Name = "CUQYPUQY_AimLock_FOV"
        AimFOVGui.ResetOnSpawn = false
        AimFOVGui.IgnoreGuiInset = true
        AimFOVGui.DisplayOrder = 9999
        AimFOVGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        AimFOVGui.Parent = playerGui

        AimFOVCircle = Instance.new("Frame")
        AimFOVCircle.Name = "FOVCircle"
        AimFOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
        AimFOVCircle.Position = UDim2.fromScale(0.5, 0.5)
        AimFOVCircle.Size = UDim2.fromOffset(AimLockState.FOV * 2, AimLockState.FOV * 2)
        AimFOVCircle.BackgroundTransparency = 1
        AimFOVCircle.BorderSizePixel = 0
        AimFOVCircle.Visible = AimLockState.ShowFOV and AimLockState.Enabled
        AimFOVCircle.Parent = AimFOVGui

        local round = Instance.new("UICorner")
        round.CornerRadius = UDim.new(1, 0)
        round.Parent = AimFOVCircle

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(255, 35, 35)
        stroke.Thickness = 2
        stroke.Transparency = 0
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = AimFOVCircle
    end
    CreateAimFOVDisplay()

    local AimLockConnection
    local CurrentAimAttackButton
    local AimAttackPaths = {
        "Slasher-mob.Controls.attack",
        "Masked-mob.Controls.attack",
        "Killer-mob.Controls.attack",
    }
    local AimRayParams = RaycastParams.new()
    AimRayParams.FilterType = Enum.RaycastFilterType.Exclude

    local function AimLockIsVisible(part)
        local camera = workspace.CurrentCamera
        if not camera then return true end
        AimRayParams.FilterDescendantsInstances = { LocalPlayer.Character }
        local origin = camera.CFrame.Position
        local direction = part.Position - origin
        local result = workspace:Raycast(origin, direction, AimRayParams)
        return not result or result.Instance:IsDescendantOf(part.Parent)
    end

    local function GetAimAttackButton()
        for _, path in ipairs(AimAttackPaths) do
            local current = LocalPlayer:FindFirstChild("PlayerGui")
            for segment in string.gmatch(path, "[^%.]+") do
                current = current and current:FindFirstChild(segment)
            end
            if current and current:IsA("GuiObject") then return current end
        end
        return nil
    end

    local function GetClosestAimAttackTarget()
        local camera = workspace.CurrentCamera
        if not camera then return nil end
        local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
        local closest, shortest = nil, AimLockState.FOV
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Team
                and string.find(string.lower(player.Team.Name), "survivor", 1, true)
                and player.Character then
                local part = player.Character:FindFirstChild(AimLockState.AimPart)
                local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
                local inRange = part and (part.Position - camera.CFrame.Position).Magnitude <= (AimLockState.LockDistance or 100)
                -- skip survivor yang sudah knock / kena hook / lagi digendong / mati
                local ch = player.Character
                local st = ch:GetAttribute("State")
                local skip = ch:GetAttribute("Knocked") == true
                    or ch:GetAttribute("IsHooked") == true
                    or ch:GetAttribute("IsCarried") == true
                    or st == "Downed" or st == "Dead"
                if part and humanoid and humanoid.Health > 0 and inRange and not skip then
                    local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
                    if onScreen then
                        local distance = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                        if distance < shortest and (not AimLockState.VisibilityCheck or AimLockIsVisible(part)) then
                            shortest, closest = distance, part
                        end
                    end
                end
            end
        end
        return closest
    end

    local function StartAimLockAttack()
        if AimLockConnection then return end
        AimLockConnection = RunService.RenderStepped:Connect(function()
            local camera = workspace.CurrentCamera
            if AimFOVCircle and camera then
                local diameter = math.max(0, AimLockState.FOV * 2)
                AimFOVCircle.Size = UDim2.fromOffset(diameter, diameter)
                AimFOVCircle.Position = UDim2.fromOffset(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
                AimFOVCircle.Visible = AimLockState.ShowFOV == true and AimLockState.Enabled == true
            end
            if not AimLockState.Enabled or not AimLockState.Holding then return end
            local target = GetClosestAimAttackTarget()
            if not target then return end
            local camera = workspace.CurrentCamera
            if not camera then return end
            local targetPosition = target.Position + target.AssemblyLinearVelocity * AimLockState.PredictStrength
            local desired = CFrame.new(camera.CFrame.Position, targetPosition)
            camera.CFrame = camera.CFrame:Lerp(desired, math.clamp(AimLockState.Strength, 0.1, 1))
        end)
        AimLockState._renderConnection = AimLockConnection
    end

    local inputBeganConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton2 and AimLockState.Enabled then
            AimLockState.Holding = true
        end
    end)
    table.insert(AimLockState.RuntimeConnections, inputBeganConnection)
    local inputEndedConnection = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            AimLockState.Holding = false
        end
    end)
    table.insert(AimLockState.RuntimeConnections, inputEndedConnection)

    task.spawn(function()
        while AimLockState.RuntimeToken == aimRuntimeToken do
            task.wait(1)
            if AimLockState.RuntimeToken ~= aimRuntimeToken then break end
            local button = GetAimAttackButton()
            if button and button ~= CurrentAimAttackButton then
                CurrentAimAttackButton = button
                local mobileBegan = button.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.Touch and AimLockState.Enabled then
                        AimLockState.Holding = true
                    end
                end)
                local mobileEnded = button.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.Touch then
                        AimLockState.Holding = false
                    end
                end)
                table.insert(AimLockState.MobileConnections, mobileBegan)
                table.insert(AimLockState.MobileConnections, mobileEnded)
            end
        end
    end)

    StartAimLockAttack()
    KillerFeatureAPI.CombatState = KillerCombatState
    KillerFeatureAPI.AimLockState = AimLockState
end

-- Original cuqy Ror Killer Stage 2: Counter Auto Parry

do
    local CounterState = getgenv().CUQYPUQY_KillerCounter or {}
    getgenv().CUQYPUQY_KillerCounter = CounterState
    CounterState.Enabled = CounterState.Enabled == true

    -- Exact attack animation IDs used by CUQYPUQY Counter Auto Parry.
    local CounterParryAnimIds = {
        "78432063483146", "121216847022485", "74968262036854",
        "132817836308238", "82666958311998", "111920872708571",
        "106871536134254", "109402730355822", "130593238885843",
        "138720291317243", "139369275981139", "133963973694098",
        "78935059863801", "118907603246885", "135002183282873",
        "113255068724446", "129784271201071", "105374834496520",
        "117070354890871", "115244153053858", "110355011987939",
        "117042998468241", "122812055447896",
    }

    local function isCounterKiller()
        local team = LocalPlayer and LocalPlayer.Team
        return team ~= nil and string.find(string.lower(team.Name), "killer", 1, true) ~= nil
    end

    local function hasNearbySurvivor(root)
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Team
                and string.find(string.lower(player.Team.Name), "survivor", 1, true) then
                local character = player.Character
                local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
                if targetRoot and (root.Position - targetRoot.Position).Magnitude <= 15 then
                    return true
                end
            end
        end
        return false
    end

    local function playCounterAnimation()
        local character = LocalPlayer.Character
        if not character then return end
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
        if not animator then return end

        local id = CounterParryAnimIds[math.random(1, #CounterParryAnimIds)]
        local animation = Instance.new("Animation")
        animation.AnimationId = "rbxassetid://" .. id

        local track
        local ok = pcall(function()
            track = animator:LoadAnimation(animation)
            track:Play(0)
            track:AdjustWeight(0)
            task.wait(0.05)
            track:Stop(0)
        end)
        if track then pcall(function() track:Destroy() end) end
        animation:Destroy()
        if not ok then return end
    end


    -- One persistent worker prevents duplicate loops if the script is re-executed.
    if not CounterState.WorkerStarted then
        CounterState.WorkerStarted = true
        task.spawn(function()
            while true do
                task.wait(0.5)
                if CounterState.Enabled and isCounterKiller() then
                    local character = LocalPlayer.Character
                    local root = character and character:FindFirstChild("HumanoidRootPart")
                    if root and hasNearbySurvivor(root) then
                        playCounterAnimation()
                    end
                end
            end
        end)
    end
    KillerFeatureAPI.CounterState = CounterState
end

-- Original cuqy Ror Killer Stage 3: Anti Blind, Pallet, Masked Power, Carry, Abilities, Auto Hook

do
    local State = getgenv().CUQYPUQY_KillerStage3 or {}
    getgenv().CUQYPUQY_KillerStage3 = State
    State.AntiBlind = State.AntiBlind == true
    State.DestroyPallets = State.DestroyPallets == true
    State.UnlockCarry = State.UnlockCarry == true
    State.AutoStalk = State.AutoStalk == true
    State.AutoHook = State.AutoHook == true
    State.DropAllPallet = State.DropAllPallet == true
    State.BlockAllVault = State.BlockAllVault == true
    State.AutoStalkRange = math.clamp(tonumber(State.AutoStalkRange) or 150, 20, 500)
    State.MaskedPower = State.MaskedPower or "Cobra"

    local function isKiller()
        return CUQYPUQY_IsKiller(LocalPlayer)
    end
    local function notify(title, message)
        pcall(function() CUQYPUQY_Notify(title, message, 2) end)
    end
    local function findRemote(...)
        local node = ReplicatedStorage:FindFirstChild("Remotes")
        for _, name in ipairs({...}) do
            node = node and node:FindFirstChild(name)
        end
        return node
    end

    -- Anti Blind: preserve the existing GotBlinded remote interception behavior.
    local function setupAntiBlind()
        if State.AntiBlindHooked or type(getrawmetatable) ~= "function"
            or type(newcclosure) ~= "function" or type(getnamecallmethod) ~= "function"
            or type(checkcaller) ~= "function" then return end
        local gotBlinded = findRemote("Items", "Flashlight", "GotBlinded")
        if not gotBlinded then return end
        local ok, mt = pcall(getrawmetatable, game)
        if not ok or not mt then return end
        pcall(function()
            if setreadonly then setreadonly(mt, false) end
            local old = mt.__namecall
            mt.__namecall = newcclosure(function(self, ...)
                if State.AntiBlind and not checkcaller() and self == gotBlinded
                    and getnamecallmethod() == "FireServer" and isKiller() then
                    return nil
                end
                return old(self, ...)
            end)
            if setreadonly then setreadonly(mt, true) end
            State.AntiBlindHooked = true
        end)
    end

    -- Destroy Pallet: preserving the existing tagged-point and remote sequence.
    local breakingPallet = false
    local CollectionService = game:GetService("CollectionService")
    local function destroyNearestPallet()
        if not State.DestroyPallets or not isKiller() or breakingPallet then return end
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        if char:GetAttribute("IsStunned") or char:GetAttribute("isStunned")
            or char:GetAttribute("Immobile") or char:GetAttribute("immobile")
            or char:GetAttribute("IsCarrying") or char:GetAttribute("isCarrying") then return end
        local check = char:FindFirstChild("CheckInterractable")
        if check and (check:GetAttribute("action") or check:GetAttribute("Action")) then return end
        local nearest, nearestDistance
        for _, point in ipairs(CollectionService:GetTagged("PalletPointSlide")) do
            if point:IsA("BasePart") and not CollectionService:HasTag(point, "doing action") then
                local distance = (point.Position - root.Position).Magnitude
                if distance <= 6 and (not nearestDistance or distance < nearestDistance) then
                    nearest, nearestDistance = point, distance
                end
            end
        end
        if not nearest then return end
        breakingPallet = true
        task.spawn(function()
            pcall(function()
                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                local jason = remotes and remotes:FindFirstChild("Pallet") and remotes.Pallet:FindFirstChild("Jason")
                local destroy = jason and jason:FindFirstChild("Destroy-Global")
                local commit = jason and jason:FindFirstChild("PalletBreakCommit")
                if destroy and destroy:IsA("RemoteEvent") then destroy:FireServer(nearest) end
                if commit and commit:IsA("RemoteEvent") then commit:FireServer(nearest) end
            end)
            task.wait(0.2)
            local started = os.clock()
            while char.Parent and (char:GetAttribute("Immobile") or char:GetAttribute("immobile")) do
                if os.clock() - started > 3 then break end
                task.wait(0.1)
            end
            breakingPallet = false
        end)
    end

    -- Unlock skill while carrying: original IsCarrying attribute override.
    local function setupCarryHook()
        if State.CarryHooked or type(getrawmetatable) ~= "function"
            or type(newcclosure) ~= "function" or type(getnamecallmethod) ~= "function"
            or type(checkcaller) ~= "function" then return end
        local ok, mt = pcall(getrawmetatable, game)
        if not ok or not mt then return end
        pcall(function()
            if setreadonly then setreadonly(mt, false) end
            local old = mt.__namecall
            mt.__namecall = newcclosure(function(self, ...)
                local method = getnamecallmethod()
                local args = {...}
                if State.UnlockCarry and not checkcaller() and method == "GetAttribute"
                    and args[1] == "IsCarrying" then return false end
                return old(self, ...)
            end)
            if setreadonly then setreadonly(mt, true) end
            State.CarryHooked = true
        end)
    end

    -- Masked Power selector and actions use the existing game remote names.
    local maskedPowers = {"Cobra", "Richter", "Brandon", "Rabbit", "Alex", "Tony"}
    local function maskedAction(action)
        local event = findRemote("Killers", "Masked", action)
        if not event then notify("Select Masked Power", action .. " remote not found"); return end
        pcall(function()
            if action == "Activatepower" then event:FireServer(State.MaskedPower)
            else event:FireServer() end
        end)
        notify("Select Masked Power", action == "Activatepower" and ("Activated: " .. State.MaskedPower) or "Deactivated")
    end

    -- Killer ability: Auto Stalk (Myers), matching the original remote contract.
    local stalkConnection = State.StalkConnection
    if stalkConnection then pcall(function() stalkConnection:Disconnect() end) end
    State.StalkConnection = nil
    stalkConnection = nil
    local function setAutoStalk(enabled)
        State.AutoStalk = enabled == true
        if stalkConnection then stalkConnection:Disconnect(); stalkConnection = nil end
        State.StalkConnection = nil
        if not State.AutoStalk then return end
        stalkConnection = RunService.Heartbeat:Connect(function()
            if not State.AutoStalk or not isKiller() then return end
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not myRoot then return end
            local target, bestDistance
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Team and string.find(string.lower(player.Team.Name), "survivor", 1, true) and player.Character then
                    local hum = player.Character:FindFirstChildOfClass("Humanoid")
                    local root = player.Character:FindFirstChild("HumanoidRootPart")
                    if hum and root and hum.Health > 30 then
                        local distance = (root.Position - myRoot.Position).Magnitude
                        if distance <= State.AutoStalkRange and (not bestDistance or distance < bestDistance) then
                            target, bestDistance = player, distance
                        end
                    end
                end
            end
            if target then
                local event = ReplicatedStorage:FindFirstChild("Remotes", true)
                    and ReplicatedStorage.Remotes:FindFirstChild("Killers", true)
                    and ReplicatedStorage.Remotes.Killers:FindFirstChild("Stalker", true)
                    and ReplicatedStorage.Remotes.Killers.Stalker:FindFirstChild("StartStalking")
                if event then pcall(function() event:FireServer(target) end) end
            end
        end)
        State.StalkConnection = stalkConnection
    end

    local function dropAllPallets()
        if not State.DropAllPallet or not isKiller() then return end
        local event = findRemote("Pallet", "PalletDropEvent")
        local map = workspace:FindFirstChild("Map")
        if not event or not map then return end
        for _, obj in ipairs(map:GetDescendants()) do
            if obj.Name == "Palletwrong" and (obj:IsA("Model") or obj:IsA("Folder")) then
                local point = obj:FindFirstChild("PalletPointSlide") or obj:FindFirstChild("PalletPoint")
                if point then pcall(function() event:FireServer(point) end) end
            end
        end
    end
    local function blockAllVaults()
        if not State.BlockAllVault or not isKiller() then return end
        local event = findRemote("Window", "VaultEvent")
        local map = workspace:FindFirstChild("Map")
        if not event or not map then return end
        for _, trigger in ipairs(map:GetDescendants()) do
            if trigger.Name == "VaultTrigger" then
                pcall(function() event:FireServer(trigger, true) end)
            end
        end
    end

    -- Auto Hook: retain original target/hook discovery and remote sequence.
    local autoHookBusy = false
    local function doAutoHook()
        if not State.AutoHook or not isKiller() or autoHookBusy then return end
        local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not myRoot then return end
        local map = workspace:FindFirstChild("Map")
        if not map then return end
        local hooks = {}
        for _, obj in ipairs(map:GetDescendants()) do
            if obj:IsA("Model") and obj.Name == "Hook" then
                local part = obj:FindFirstChild("HookPoint") or obj:FindFirstChild("HookHitbox") or obj:FindFirstChildWhichIsA("BasePart", true)
                if part then hooks[#hooks + 1] = {model = obj, part = part} end
            end
        end
        if #hooks == 0 then return end
        local targetRoot, targetChar, targetDistance
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Team and string.find(string.lower(player.Team.Name), "survivor", 1, true) and player.Character then
                local char = player.Character
                local root = char:FindFirstChild("HumanoidRootPart")
                local hum = char:FindFirstChildOfClass("Humanoid")
                local pct = hum and hum.MaxHealth > 0 and hum.Health / hum.MaxHealth or 1
                if root and hum and pct > 0 and pct <= 0.25 and char:GetAttribute("IsCarried") ~= true then
                    local onHook = false
                    for _, hook in ipairs(hooks) do
                        if (hook.part.Position - root.Position).Magnitude < 6 then onHook = true; break end
                    end
                    local distance = (root.Position - myRoot.Position).Magnitude
                    if not onHook and (not targetDistance or distance < targetDistance) then
                        targetRoot, targetChar, targetDistance = root, char, distance
                    end
                end
            end
        end
        if not targetRoot then return end
        local nearestHook, hookDistance
        for _, hook in ipairs(hooks) do
            local distance = (hook.part.Position - targetRoot.Position).Magnitude
            if not hookDistance or distance < hookDistance then nearestHook, hookDistance = hook, distance end
        end
        if not nearestHook then return end
        autoHookBusy = true
        task.spawn(function()
            local carry = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Carry")
            local carryEvent = carry and carry:FindFirstChild("CarrySurvivorEvent")
            local hookEvent = carry and carry:FindFirstChild("HookEvent")
            local hookCommit = carry and carry:FindFirstChild("HookCommit")
            pcall(function() myRoot.CFrame = CFrame.new(targetRoot.Position + Vector3.new(0, 3, 0), targetRoot.Position) end)
            task.wait(0.2)
            pcall(function() if carryEvent then carryEvent:FireServer(targetChar) end end)
            task.wait(0.5)
            local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if root then
                pcall(function() root.CFrame = CFrame.new(nearestHook.part.Position + Vector3.new(0, 3, 0)) end)
                task.wait(0.3)
                local point = nearestHook.model:FindFirstChild("HookPoint") or nearestHook.model:FindFirstChild("HookHitbox") or nearestHook.part
                pcall(function() if hookEvent then hookEvent:FireServer(point) end; if hookCommit then hookCommit:FireServer(point) end end)
            end
            task.wait(1)
            autoHookBusy = false
        end)
    end

    -- One shared worker for Stage 3 toggles; no extra per-feature infinite loops.
    setConn("CUQYPUQY_KillerStage3Worker", RunService.Heartbeat:Connect(function()
        if not isKiller() then return end
        if State.DestroyPallets then pcall(destroyNearestPallet) end
        if State.DropAllPallet then
            local now = os.clock()
            if not State.LastDrop or now - State.LastDrop >= 2 then
                State.LastDrop = now
                pcall(dropAllPallets)
            end
        end
        if State.BlockAllVault then
            local now = os.clock()
            if not State.LastVault or now - State.LastVault >= 2 then
                State.LastVault = now
                pcall(blockAllVaults)
            end
        end
        if State.AutoHook then
            local now = os.clock()
            if not State.LastHook or now - State.LastHook >= 1 then
                State.LastHook = now
                pcall(doAutoHook)
            end
        end
    end))
    if State.AntiBlind then setupAntiBlind() end
    if State.UnlockCarry then setupCarryHook() end
    if State.AutoStalk then setAutoStalk(true) end
    KillerFeatureAPI.Stage3State = State
    KillerFeatureAPI.SetAutoStalk = setAutoStalk
    KillerFeatureAPI.MaskedAction = maskedAction
    KillerFeatureAPI.DropAllPallets = dropAllPallets
    KillerFeatureAPI.BlockAllVaults = blockAllVaults
    KillerFeatureAPI.SetupAntiBlind = setupAntiBlind
    KillerFeatureAPI.SetupCarryHook = setupCarryHook

end

-- ============================================================
-- cuqy ROR: DASH LOCK + AUTO KILL ALL
-- Adapted to the existing cuqy UI; no additional window/tab.
-- ============================================================
do
    local W = getgenv()
    local VD = W.CUQYPUQYKillerState or {}
    W.CUQYPUQYKillerState = VD
    local dashLockModule = nil
    local dashLockState = false

    local function GetDashLockModule()
        if dashLockModule then return dashLockModule end
        if type(loadstring) ~= "function" then
            return nil, "loadstring tidak tersedia pada executor ini"
        end
        local ok, result = pcall(function()
            local source = game:HttpGet("https://pastefy.app/Pu94U00g/raw")
            local compile = loadstring(source)
            assert(type(compile) == "function", "gagal compile Dash Lock")
            return compile()
        end)
        if not ok or type(result) ~= "table" then
            return nil, tostring(result or "module Dash Lock tidak valid")
        end
        dashLockModule = result
        return dashLockModule
    end

    local function SetDashLock(enabled)
        enabled = enabled == true
        if enabled == dashLockState then return end
        if enabled then
            local module, err = GetDashLockModule()
            if not module then
                CUQYPUQY_Notify("Dash Lock", "Gagal memuat: " .. tostring(err), 4)
                dashLockState = false
                VD.DashLockEnabled = false
                return
            end
            local ok = pcall(function()
                assert(type(module.Enable) == "function", "module tidak memiliki Enable()")
                module.Enable()
            end)
            if not ok then
                CUQYPUQY_Notify("Dash Lock", "Module gagal diaktifkan.", 3)
                VD.DashLockEnabled = false
                dashLockState = false
                return
            end
            dashLockState = true
            VD.DashLockEnabled = true
            CUQYPUQY_Notify("Dash Lock", "Enabled — klik kanan untuk lock", 3)
        else
            if dashLockModule then
                pcall(function()
                    if type(dashLockModule.HideGUI) == "function" then dashLockModule.HideGUI() end
                end)
                pcall(function()
                    if type(dashLockModule.Disable) == "function" then dashLockModule.Disable() end
                end)
            end
            dashLockState = false
            VD.DashLockEnabled = false
            CUQYPUQY_Notify("Dash Lock", "Disabled", 2)
        end
    end

    local autoKillAll = VD.AutoKillAll == true
    local killAllTarget = nil
    local function getClosestSurvivor(range, minHealth)
        local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not root then return nil end
        local closest, shortest = nil, range or math.huge
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character and plr.Team
                and string.find(string.lower(plr.Team.Name), "survivor", 1, true) then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > (minHealth or 30) then
                    local distance = (hrp.Position - root.Position).Magnitude
                    if distance <= shortest then shortest, closest = distance, plr end
                end
            end
        end
        return closest
    end

    local function updateAutoKillAll()
        local teamName = LocalPlayer.Team and string.lower(LocalPlayer.Team.Name) or ""
        if not autoKillAll or not string.find(teamName, "killer", 1, true) then
            killAllTarget = nil
            return
        end
        local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local targetCharacter = killAllTarget and killAllTarget.Character
        local humanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
        if not killAllTarget or not targetCharacter or not targetCharacter.Parent
            or not humanoid or humanoid.Health <= 35 then
            killAllTarget = getClosestSurvivor(math.huge, 30)
            targetCharacter = killAllTarget and killAllTarget.Character
        end
        if not targetCharacter then return end
        local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
        if targetRoot then
            local targetPosition = targetRoot.Position + targetRoot.AssemblyLinearVelocity * 0.15
            local behind = targetRoot.CFrame.LookVector * -3
            root.CFrame = CFrame.new(targetPosition + behind, targetPosition)
        end
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local attacks = remotes and remotes:FindFirstChild("Attacks")
        local basic = attacks and attacks:FindFirstChild("BasicAttack")
        if basic and basic:IsA("RemoteEvent") then
            pcall(function() basic:FireServer(false) end)
        end
    end

    local function setAutoKillAll(value)
        autoKillAll = value == true
        VD.AutoKillAll = autoKillAll
        if not autoKillAll then killAllTarget = nil end
        CUQYPUQY_Notify("Auto Kill All", autoKillAll and "Enabled" or "Disabled", 2)
    end

    local function instantAutoKill()
        local previous = autoKillAll
        autoKillAll = true
        task.spawn(function()
            pcall(updateAutoKillAll)
            task.wait(0.3)
            autoKillAll = previous
            VD.AutoKillAll = previous
        end)
    end

    if VD.DashLockEnabled == true then
        task.defer(function() SetDashLock(true) end)
    end

    setConn("CUQYPUQY_DashLockHotkey", UserInputService.InputBegan:Connect(function(input, processed)
        if processed or UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == Enum.KeyCode.V then SetDashLock(not dashLockState) end
    end))
    setConn("CUQYPUQY_AutoKillAllWorker", RunService.Heartbeat:Connect(function()
        if autoKillAll then pcall(updateAutoKillAll) end
    end))

    KillerFeatureAPI.SetDashLock = SetDashLock
    KillerFeatureAPI.SetAutoKillAll = setAutoKillAll
    KillerFeatureAPI.InstantAutoKill = instantAutoKill
    KillerFeatureAPI.AutoKillState = VD
end



-- ============================================================
-- cuqy ROR: KILLER BREAK SPEED + THIRD-PERSON CAMERA
-- ============================================================
do
    local VD = getgenv().CUQYPUQYKillerState or {}
    getgenv().CUQYPUQYKillerState = VD
    local breakSpeed = math.clamp(tonumber(VD.BreakSpeed) or 1, 1, 10)
    local thirdPersonEnabled = VD.ThirdPersonEnabled == true
    local thirdPersonMode = VD.ThirdPersonMode or "Classic"
    local thirdPersonConnection = VD.ThirdPersonConnection
    if thirdPersonConnection then
        pcall(function() thirdPersonConnection:Disconnect() end)
        VD.ThirdPersonConnection = nil
    end
    local cameraOriginal = VD.CameraOriginal

    local function isLocalKiller()
        local character = LocalPlayer.Character
        local function roleIsKiller(instance)
            if not instance then return false end
            local role = tostring(instance:GetAttribute("Role") or ""):lower()
            return role == "killer" or instance:GetAttribute("IsKiller") == true
        end
        if roleIsKiller(LocalPlayer) or roleIsKiller(character) then return true end
        local teamName = LocalPlayer.Team and tostring(LocalPlayer.Team.Name):lower() or ""
        return string.find(teamName, "killer", 1, true) ~= nil
    end

    local function applyThirdPerson()
        if not thirdPersonEnabled or not isLocalKiller() then return end
        pcall(function()
            LocalPlayer.CameraMode = Enum.CameraMode.Classic
            LocalPlayer.CameraMinZoomDistance = 7
            LocalPlayer.CameraMaxZoomDistance = 40
            LocalPlayer.DevComputerCameraMode =
                Enum.DevComputerCameraMovementMode[thirdPersonMode]
                or Enum.DevComputerCameraMovementMode.Classic
            LocalPlayer.DevTouchCameraMode =
                Enum.DevTouchCameraMovementMode[thirdPersonMode]
                or Enum.DevTouchCameraMovementMode.Classic
        end)
    end

    local function setThirdPerson(enabled)
        thirdPersonEnabled = enabled == true
        VD.ThirdPersonEnabled = thirdPersonEnabled
        if thirdPersonConnection then
            thirdPersonConnection:Disconnect()
            thirdPersonConnection = nil
            VD.ThirdPersonConnection = nil
        end
        if thirdPersonEnabled then
            if not cameraOriginal then
                cameraOriginal = {
                    CameraMode = LocalPlayer.CameraMode,
                    MinZoom = LocalPlayer.CameraMinZoomDistance,
                    MaxZoom = LocalPlayer.CameraMaxZoomDistance,
                    DevComputer = LocalPlayer.DevComputerCameraMode,
                    DevTouch = LocalPlayer.DevTouchCameraMode,
                }
                VD.CameraOriginal = cameraOriginal
            end
            applyThirdPerson()
            thirdPersonConnection = RunService.RenderStepped:Connect(applyThirdPerson)
            VD.ThirdPersonConnection = thirdPersonConnection
        elseif cameraOriginal then
            local original = cameraOriginal
            cameraOriginal = nil
            VD.CameraOriginal = nil
            pcall(function()
                LocalPlayer.CameraMode = original.CameraMode
                LocalPlayer.CameraMinZoomDistance = original.MinZoom
                LocalPlayer.CameraMaxZoomDistance = original.MaxZoom
                LocalPlayer.DevComputerCameraMode = original.DevComputer
                LocalPlayer.DevTouchCameraMode = original.DevTouch
            end)
        end
    end

    local function setThirdPersonMode(value)
        if type(value) == "table" then value = value[1] end
        if value == "Classic" or value == "Follow" then
            thirdPersonMode = value
            VD.ThirdPersonMode = value
            applyThirdPerson()
        end
    end

    setConn("CUQYPUQY_KillerBreakSpeed", RunService.Heartbeat:Connect(function()
        if isLocalKiller() then
            local character = LocalPlayer.Character
            if character and character:GetAttribute("breakspeed") ~= breakSpeed then
                pcall(function() character:SetAttribute("breakspeed", breakSpeed) end)
            end
        end
    end))
    setConn("CUQYPUQY_KillerCameraCharacter", LocalPlayer.CharacterAdded:Connect(function()
        task.wait(0.5)
        if thirdPersonEnabled then applyThirdPerson() end
    end))

    KillerFeatureAPI.SetBreakSpeed = function(value)
        breakSpeed = math.clamp(math.floor(tonumber(value) or 1), 1, 10)
        VD.BreakSpeed = breakSpeed
    end
    KillerFeatureAPI.SetThirdPerson = setThirdPerson
    KillerFeatureAPI.SetThirdPersonMode = setThirdPersonMode
    KillerFeatureAPI.ThirdPersonEnabled = function() return thirdPersonEnabled end
    KillerFeatureAPI.ThirdPersonMode = function() return thirdPersonMode end
    KillerFeatureAPI.BreakSpeed = function() return breakSpeed end
end


-- Killer feature UI callbacks -> original cuqy Ror backends.
local function killerState()
    return KillerFeatureAPI.KillerState or getgenv().CUQYPUQYKillerState or {}
end


-- Killer Stage 1-4 controls: each key writes to the original source state.
Callbacks["Killer / Auto Attack"] = function(v)
    local s = KillerFeatureAPI.CombatState
    if s then s.AutoAttack = v == true end
end
Callbacks["Killer / Attack Range"] = function(v)
    local s = KillerFeatureAPI.CombatState
    if s then s.AttackRange = math.clamp(tonumber(v) or 12, 5, 30) end
end
Callbacks["Killer / Attack Cooldown"] = function(v)
    local s = KillerFeatureAPI.CombatState
    if s then s.AttackCooldown = math.clamp(tonumber(v) or 0.15, 0.05, 1) end
end
Callbacks["Killer / Infinite Lunge"] = function(v)
    local s = KillerFeatureAPI.CombatState
    if s then s.InfiniteLunge = v == true end
end
Callbacks["Killer / Aim Lock Enabled"] = function(v)
    local s = KillerFeatureAPI.AimLockState
    if s then
        s.Enabled = v == true
        if not s.Enabled then s.Holding = false end
        if s.FOVCircle then s.FOVCircle.Visible = s.ShowFOV and s.Enabled end
    end
end
Callbacks["Killer / Aim Lock Show FOV"] = function(v)
    local s = KillerFeatureAPI.AimLockState
    if s then s.ShowFOV = v == true end
end
Callbacks["Killer / Aim Lock FOV"] = function(v)
    local s = KillerFeatureAPI.AimLockState
    if s then s.FOV = math.clamp(tonumber(v) or 250, 50, 1000) end
end
Callbacks["Killer / Aim Lock Smoothness"] = function(v)
    local s = KillerFeatureAPI.AimLockState
    if s then s.Strength = math.clamp(tonumber(v) or 1, 0.1, 1) end
end
Callbacks["Killer / Aim Lock Prediction"] = function(v)
    local s = KillerFeatureAPI.AimLockState
    if s then s.PredictStrength = math.clamp(tonumber(v) or 0.12, 0, 1) end
end
Callbacks["Killer / Aim Lock Distance"] = function(v)
    local s = KillerFeatureAPI.AimLockState
    if s then s.LockDistance = math.clamp(tonumber(v) or 100, 10, 500) end
end
Callbacks["Killer / Aim Lock Part"] = function(v)
    local s = KillerFeatureAPI.AimLockState
    if s then s.AimPart = type(v) == "table" and v[1] or v or "HumanoidRootPart" end
end
Callbacks["Killer / Aim Lock Visibility"] = function(v)
    local s = KillerFeatureAPI.AimLockState
    if s then s.VisibilityCheck = v == true end
end
Callbacks["Killer / Counter Auto Parry"] = function(v)
    local s = KillerFeatureAPI.CounterState
    if s then s.Enabled = v == true end
end
Callbacks["Killer / Anti Blind"] = function(v)
    local s = KillerFeatureAPI.Stage3State
    if s then
        s.AntiBlind = v == true
        if s.AntiBlind and KillerFeatureAPI.SetupAntiBlind then KillerFeatureAPI.SetupAntiBlind() end
    end
end
Callbacks["Killer / Destroy Pallet"] = function(v)
    local s = KillerFeatureAPI.Stage3State
    if s then s.DestroyPallets = v == true end
end
Callbacks["Killer / Masked Power"] = function(v)
    local s = KillerFeatureAPI.Stage3State
    if s then s.MaskedPower = type(v) == "table" and v[1] or v or "Cobra" end
end
Callbacks["Killer / Activate Masked Power"] = function()
    if KillerFeatureAPI.MaskedAction then KillerFeatureAPI.MaskedAction("Activatepower") end
end
Callbacks["Killer / Deactivate Masked Power"] = function()
    if KillerFeatureAPI.MaskedAction then KillerFeatureAPI.MaskedAction("Deactivatepower") end
end
Callbacks["Killer / Unlock Carry"] = function(v)
    local s = KillerFeatureAPI.Stage3State
    if s then
        s.UnlockCarry = v == true
        if s.UnlockCarry and KillerFeatureAPI.SetupCarryHook then KillerFeatureAPI.SetupCarryHook() end
    end
end
Callbacks["Killer / Auto Stalk"] = function(v)
    if KillerFeatureAPI.SetAutoStalk then KillerFeatureAPI.SetAutoStalk(v == true) end
end
Callbacks["Killer / Auto Stalk Range"] = function(v)
    local s = KillerFeatureAPI.Stage3State
    if s then s.AutoStalkRange = math.clamp(tonumber(v) or 150, 20, 500) end
end
Callbacks["Killer / Drop All Pallet"] = function(v)
    local s = KillerFeatureAPI.Stage3State
    if s then s.DropAllPallet = v == true end
end
Callbacks["Killer / Instant Drop All Pallet"] = function()
    local s = KillerFeatureAPI.Stage3State
    if not s or not KillerFeatureAPI.DropAllPallets then return end
    local previous = s.DropAllPallet
    s.DropAllPallet = true
    KillerFeatureAPI.DropAllPallets()
    s.DropAllPallet = previous
end
Callbacks["Killer / Block All Vault"] = function(v)
    local s = KillerFeatureAPI.Stage3State
    if s then s.BlockAllVault = v == true end
end
Callbacks["Killer / Instant Block All Vault"] = function()
    local s = KillerFeatureAPI.Stage3State
    if not s or not KillerFeatureAPI.BlockAllVaults then return end
    local previous = s.BlockAllVault
    s.BlockAllVault = true
    KillerFeatureAPI.BlockAllVaults()
    s.BlockAllVault = previous
end
Callbacks["Killer / Unblock All Vault"] = function()
    local event = ReplicatedStorage:FindFirstChild("Remotes")
    event = event and event:FindFirstChild("Window")
    event = event and event:FindFirstChild("VaultCompleteEvent")
    local map = workspace:FindFirstChild("Map")
    if not event or not map then return end
    local count = 0
    for _, trigger in ipairs(map:GetDescendants()) do
        if trigger.Name == "VaultPointInUse" and trigger.Parent then
            pcall(function()
                event:FireServer(trigger.Parent, false)
                count = count + 1
            end)
        end
    end
    CUQYPUQY_Notify("Block Vault", "Unblocked " .. tostring(count) .. " vaults", 2)
end
Callbacks["Killer / Auto Hook"] = function(v)
    local s = KillerFeatureAPI.Stage3State
    if s then s.AutoHook = v == true end
end
Callbacks["Killer / Dash Lock"] = function(v)
    if KillerFeatureAPI.SetDashLock then KillerFeatureAPI.SetDashLock(v == true) end
end
Callbacks["Killer / Auto Kill All"] = function(v)
    if KillerFeatureAPI.SetAutoKillAll then KillerFeatureAPI.SetAutoKillAll(v == true) end
end
Callbacks["Killer / Instant Auto Kill"] = function()
    if KillerFeatureAPI.InstantAutoKill then KillerFeatureAPI.InstantAutoKill() end
end
Callbacks["Killer / Third Person"] = function(v)
    if KillerFeatureAPI.SetThirdPerson then KillerFeatureAPI.SetThirdPerson(v == true) end
end
Callbacks["Killer / Third Person Mode"] = function(v)
    if KillerFeatureAPI.SetThirdPersonMode then KillerFeatureAPI.SetThirdPersonMode(v) end
end
Callbacks["Killer / Break Speed"] = function(v)
    if KillerFeatureAPI.SetBreakSpeed then KillerFeatureAPI.SetBreakSpeed(v) end
end

Callbacks["Killer / Veil Enabled"] = function(v)
    local s = KillerFeatureAPI.VeilSettings
    if s then s.Enabled = v == true end
end
Callbacks["Killer / Veil FOV Check"] = function(v)
    local s = KillerFeatureAPI.VeilSettings
    if s then s.ShowFOV = v == true end
end
Callbacks["Killer / Veil Show FOV"] = function(v)
    local s = KillerFeatureAPI.VeilSpearSettings
    if s and type(s.SetShowFOVCircle) == "function" then s.SetShowFOVCircle(v == true) end
end
Callbacks["Killer / Veil FOV Size"] = function(v)
    local s = KillerFeatureAPI.VeilSettings
    if s then s.FOVRadius = math.clamp(tonumber(v) or 240, 30, 600) end
end
Callbacks["Killer / Veil Max Range"] = function(v)
    local s = KillerFeatureAPI.VeilSpearSettings
    if s then s.MaxRange = math.clamp(tonumber(v) or 500, 50, 1000) end
end
Callbacks["Killer / Veil Shot Speed"] = function(v)
    local s = KillerFeatureAPI.VeilSpearSettings
    if s then s.SpearSpeed = math.clamp(tonumber(v) or 180, 60, 180) end
end
Callbacks["Killer / Veil Shot Drop"] = function(v)
    local s = KillerFeatureAPI.VeilSpearSettings
    if s then s.Drop = math.clamp(tonumber(v) or 0.5, 0, 1) end
end
Callbacks["Killer / Veil Aim Prediction"] = function(v)
    local s = KillerFeatureAPI.VeilSpearSettings
    if s then s.Predict = v == true end
end

Callbacks["Killer / Veil V2 Enabled"] = function(v)
    local s = KillerFeatureAPI.VeilV2Settings
    if s then s.Enabled = v == true end
end
Callbacks["Killer / Veil V2 FOV Filter"] = function(v)
    local s = KillerFeatureAPI.VeilV2Settings
    if s then s.FovAim = v == true end
end
Callbacks["Killer / Veil V2 FOV Radius"] = function(v)
    local s = KillerFeatureAPI.VeilV2Settings
    if s then s.FOV = math.clamp(tonumber(v) or 240, 30, 600) end
end
Callbacks["Killer / Veil V2 Max Range"] = function(v)
    local s = KillerFeatureAPI.VeilV2Settings
    if s then s.MaxRange = math.clamp(tonumber(v) or 500, 50, 1000) end
end
Callbacks["Killer / Veil V2 Spear Velocity"] = function(v)
    local s = KillerFeatureAPI.VeilV2Settings
    if s then s.SpearSpeed = math.clamp(tonumber(v) or 180, 60, 180) end
end
Callbacks["Killer / Veil V2 Drop"] = function(v)
    local s = KillerFeatureAPI.VeilV2Settings
    if s then s.Drop = math.clamp(tonumber(v) or 0.5, 0, 1) end
end
Callbacks["Killer / Veil V2 Prediction"] = function(v)
    local s = KillerFeatureAPI.VeilV2Settings
    if s then s.Predict = v == true end
end

Callbacks["Killer / Butcher Enabled"] = function(v)
    if KillerFeatureAPI.SetButcherEnabled then KillerFeatureAPI.SetButcherEnabled(v == true) end
end
Callbacks["Killer / Butcher Prediction"] = function(v)
    if KillerFeatureAPI.SetButcherPrediction then KillerFeatureAPI.SetButcherPrediction(v) end
end
Callbacks["Killer / Butcher Prediction Multiplier"] = function(v)
    if KillerFeatureAPI.SetButcherPredictionMultiplier then KillerFeatureAPI.SetButcherPredictionMultiplier(v) end
end
Callbacks["Killer / Butcher Target Range"] = function(v)
    if KillerFeatureAPI.SetButcherRange then KillerFeatureAPI.SetButcherRange(v) end
end
Callbacks["Killer / Butcher Projectile Speed"] = function(v)
    if KillerFeatureAPI.SetButcherSpeed then KillerFeatureAPI.SetButcherSpeed(v) end
end
Callbacks["Killer / Butcher Target Highlight"] = function(v)
    if KillerFeatureAPI.SetButcherHighlight then KillerFeatureAPI.SetButcherHighlight(v) end
end
Callbacks["Killer / Butcher Aim Height"] = function(v)
    if KillerFeatureAPI.SetButcherAimHeight then KillerFeatureAPI.SetButcherAimHeight(v) end
end

Callbacks["Killer / Flask Enabled"] = function(v)
    local W = getgenv()
    if type(W.Flask_SetEnabled) == "function" then W.Flask_SetEnabled(v == true) end
end
Callbacks["Killer / Flask Show Beam"] = function(v) killerState().FLASK_ShowBeam = v == true end
Callbacks["Killer / Flask Landing Marker"] = function(v) killerState().FLASK_ShowLanding = v == true end
Callbacks["Killer / Flask Prediction"] = function(v) killerState().FLASK_Predict = v == true end
Callbacks["Killer / Flask Speed"] = function(v)
    local W = getgenv()
    if type(W.Flask_SetSpeed) == "function" then W.Flask_SetSpeed(v) end
end
Callbacks["Killer / Flask Gravity"] = function(v)
    local W = getgenv()
    if type(W.Flask_SetGravity) == "function" then W.Flask_SetGravity(v) end
end
Callbacks["Killer / Flask Lead"] = function(v)
    local W = getgenv()
    if type(W.Flask_SetLead) == "function" then W.Flask_SetLead(v) end
end
Callbacks["Killer / Flask Max Range"] = function(v)
    local W = getgenv()
    if type(W.Flask_SetRange) == "function" then W.Flask_SetRange(v) end
end
Callbacks["Killer / Flask Beam Color"] = function(v)
    local W = getgenv()
    if type(W.Flask_SetBeamColor) == "function" then W.Flask_SetBeamColor(v) end
end
Callbacks["Killer / Flask Accent Color"] = function(v)
    local W = getgenv()
    if type(W.Flask_SetAccentColor) == "function" then W.Flask_SetAccentColor(v) end
end


-- Jenis killer dari vd.lua: popup tidak dibuat tampil sampai toggle Killer Type Detector diaktifkan.
local function killerTypeFromContainer(container)
    if not container then return nil end
    local names = { "SelectedKiller", "MorphedKiller", "KillerType", "KillerName", "KillerCharacter", "CharacterName", "Archetype", "Class" }
    for _, name in ipairs(names) do
        local value = container:GetAttribute(name)
        if type(value) == "string" and value ~= "" and value ~= "Killer" and value ~= "Slasher" then return value end
        local child = container:FindFirstChild(name, true)
        if child and child:IsA("StringValue") and child.Value ~= "" and child.Value ~= "Killer" and child.Value ~= "Slasher" then return child.Value end
    end
    local attrs = container:GetAttributes()
    for _, value in pairs(attrs) do
        if type(value) == "string" and value ~= "" then
            local lower = string.lower(value)
            if lower:find("veil", 1, true) or lower:find("butcher", 1, true) or lower:find("stalker", 1, true) or lower:find("masked", 1, true) or lower:find("abyss", 1, true) then return value end
        end
    end
    return nil
end

local function isKillerPlayer(player)
    local team = player.Team
    local teamName = team and string.lower(team.Name or "") or ""
    if teamName:find("killer", 1, true) or teamName:find("slasher", 1, true) or teamName:find("traitor", 1, true) then return true end
    local character = player.Character
    return character and (character:GetAttribute("MorphedKiller") ~= nil or character:GetAttribute("SelectedKiller") ~= nil) or false
end

local function updateKillerTypePopup()
    if not KillerTypeDetector.Label then return end
    local found = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and isKillerPlayer(player) then
            local value = killerTypeFromContainer(player) or killerTypeFromContainer(player.Character)
            if value then table.insert(found, tostring(value)) end
        end
    end
    if #found > 0 then
        KillerTypeDetector.Label.Text = "JENIS KILLER: " .. table.concat(found, ", ")
        KillerTypeDetector.Label.TextColor3 = Theme.Red
    else
        KillerTypeDetector.Label.Text = "JENIS KILLER: BELUM TERUNGKAP"
        KillerTypeDetector.Label.TextColor3 = Theme.Muted
    end
end

KillerTypeDetector.Popup = make("Frame", {
    Name = "KillerTypePopup",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 0, 12),
    Size = UDim2.fromOffset(192, 42),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BorderSizePixel = 0,
    Active = true,
    Visible = false,
    ZIndex = 80,
}, ScreenGui)
corner(KillerTypeDetector.Popup, 8)
stroke(KillerTypeDetector.Popup, Theme.Red, 1.25, 0.1)
KillerTypeDetector.Label = make("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 0),
    Size = UDim2.new(1, -20, 1, 0),
    Font = Enum.Font.GothamBold,
    Text = "JENIS KILLER: MENCARI...",
    TextColor3 = Theme.Muted,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 81,
}, KillerTypeDetector.Popup)

-- Panel Jenis Killer dapat dipindahkan dengan touch/mouse; posisinya masuk config terakhir.
do
    local panel = KillerTypeDetector.Popup
    local dragging, moved = false, false
    local startInput, startPosition
    local function pointerInput(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
    end
    panel.InputBegan:Connect(function(input)
        if not pointerInput(input) then return end
        dragging, moved = true, false
        startInput, startPosition = input, panel.Position
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        local isMove = input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        if not isMove then return end
        local delta = input.Position - startInput.Position
        if delta.Magnitude > 5 then moved = true end
        if moved then
            panel.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
            )
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if not dragging or input ~= startInput then return end
        dragging = false
        if moved then
            ConfigCore.UIState.KillerTypePosition = {
                xs = panel.Position.X.Scale, xo = panel.Position.X.Offset,
                ys = panel.Position.Y.Scale, yo = panel.Position.Y.Offset,
            }
            if ConfigCore.ScheduleAutoSave then ConfigCore.ScheduleAutoSave() end
        end
    end)
end

KillerTypeDetector.SetEnabled = function(value)
    KillerTypeDetector.Enabled = value == true
    KillerTypeDetector.Popup.Visible = KillerTypeDetector.Enabled
    if KillerTypeDetector.Enabled then updateKillerTypePopup() end
end
Callbacks["Killer / Killer Type Detector"] = function(value)
    KillerTypeDetector.SetEnabled(value)
end
task.spawn(function()
    while ScreenGui and ScreenGui.Parent do
        if KillerTypeDetector.Enabled then pcall(updateKillerTypePopup) end
        task.wait(1)
    end
end)

showPage(PageData[3]) -- Survivor, sama seperti screenshot

-- Mobile quick buttons: tombol CUSTOM selalu tersedia di layar touch.
-- Tombol memakai callback toggle yang sama dengan kontrol pada kategori Survivor,
-- sehingga state UI, backend fitur, dan konfigurasi tetap tersinkronisasi.
local MobileCustomButtons = {}
local MobileCustomVisible = {}

local function createMobileCustomButtons()
    if not UserInputService.TouchEnabled then return end
    if not CUQYPUQYState.MakeFloat then return end

    local buttons = {
        { name = "CUQY_Custom_AutoParryV1", label = "AUTO PARRY V1", key = "Survivor / Auto Parry V1 Enabled", pos = UDim2.new(0.82, 0, 0.54, 0) },
        { name = "CUQY_Custom_AutoParryV2", label = "AUTO PARRY V2", key = "Survivor / Auto Parry V2 Enabled", pos = UDim2.new(0.82, 0, 0.63, 0) },
        { name = "CUQY_Custom_SilentAimTOF", label = "SILENT AIM TOF", key = "Survivor / Enable Silent Aim TOF", pos = UDim2.new(0.82, 0, 0.72, 0) },
        { name = "CUQY_Custom_SilentFlashlight", label = "SILENT FLASHLIGHT", key = "Survivor / Silent Flashlight", pos = UDim2.new(0.82, 0, 0.81, 0) },
    }

    for _, item in ipairs(buttons) do
        local button = CUQYPUQYState.MakeFloat(item.name, item.label, item.pos, function()
            local control = ConfigCore.Controls[item.key]
            if control and control.Get and control.Set then
                pcall(function() control.Set(not control.Get()) end)
            end
        end)
        MobileCustomButtons[item.name] = button
        MobileCustomVisible[item.name] = false
        button.SetVisible(false)
    end

    CUQYPUQYState.ToggleMobileCustom = function(name)
        local button = MobileCustomButtons[name]
        if not button then return end
        MobileCustomVisible[name] = not MobileCustomVisible[name]
        button.SetVisible(MobileCustomVisible[name])
    end
end

createMobileCustomButtons()
-- Pulihkan setting terakhir setelah seluruh callback fitur terdaftar.
ConfigCore.Manager.RunAutoLoad()
-- Pulihkan posisi panel Jenis Killer yang terakhir disimpan.
do
    local saved = ConfigCore.UIState and ConfigCore.UIState.KillerTypePosition
    if type(saved) == "table" and KillerTypeDetector.Popup then
        KillerTypeDetector.Popup.Position = UDim2.new(
            tonumber(saved.xs) or 1, tonumber(saved.xo) or -12,
            tonumber(saved.ys) or 0, tonumber(saved.yo) or 12
        )
    end
end
-- Startup tetap tertutup; user membuka menu lewat logo floating.
if ConfigCore.MinimizeMenu then ConfigCore.MinimizeMenu() end

_G.cuqy_UI = {
    ScreenGui = ScreenGui,
    Main = Main,
    FloatingButton = FloatButton,
    Callbacks = Callbacks,
    Theme = Theme,
    LucideLoaded = Lucide ~= nil,
}
