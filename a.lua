local X, kQ, x
local Q
local V
local i
local C
local w
local f
local h
local O
X = true
local E = X
local n = E
E = n
O = E
E = O
local QS, RS, _c32, _c34, _c67, _c68, _c84, _c90, _l1, _l2, _l24, _l3, _l4, _l5, _l6, _l7, cS, mS, pS, sS, uS
local j
i = game
Q = i:GetService("Players")
i = game
local _c18 = (i:GetService("TweenService"))
V = game
X = V:GetService("UserInputService")
V = game
local L = V:GetService("RunService")
local _c19 = {["Link"] = "https://xashub.com", ["Title"] = "KEY SYSTEM", ["Subtitle"] = "Free key - no ads required", ["OpenOnStart"] = true, ["FontFamily"] = "rbxasset://fonts/families/Montserrat.json"}
n = "Accent"
f = Color3.fromRGB(255, 40, 64)
w = "AccentDark"
h = Color3.fromRGB(176, 14, 46)
C = "Success"
local U = Color3.fromRGB(52, 211, 120)
j = "Warning"
local F = Color3.fromRGB(255, 202, 58)
local W = "Background"
local J = Color3.fromRGB(15, 15, 21)
x = "Surface"
kQ = Color3.fromRGB(26, 26, 35)
local o = "Surface2"
local tQ = Color3.fromRGB(36, 36, 48)
local EQ = "Line"
local YQ = Color3.fromRGB(58, 58, 74)
local eQ = "Text"
local _c20 = {[n] = f, [w] = h, [C] = U, [j] = F, [W] = J, [x] = kQ, [o] = tQ, [EQ] = YQ, [eQ] = Color3.fromRGB(244, 244, 250), ["Muted"] = Color3.fromRGB(150, 150, 170), ["KeyFace"] = Color3.fromRGB(52, 52, 66), ["KeyShadow"] = Color3.fromRGB(20, 20, 27), ["White"] = Color3.new(1, 1, 1), ["Black"] = Color3.new(0, 0, 0)}
V = Q.LocalPlayer
w = V:WaitForChild("PlayerGui")
C = E
h = X.TouchEnabled
f = h
if h then
  f = not X.KeyboardEnabled
end
local _c21 = f
h = C
j = X.MouseEnabled
f = j
if j then
  f = not _c21
end
local _c22 = f
local _c23 = (Font.new(_c19.FontFamily, Enum.FontWeight.Medium))
local _c24 = (Font.new(_c19.FontFamily, Enum.FontWeight.Bold))
W = Font.new(_c19.FontFamily, Enum.FontWeight.ExtraBold)
F = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Regular)
x = "Pad"
o = "StackGap"
EQ = "SideGap"
eQ = "HeaderH"
local cQ = "ButtonH"
local sQ = _c21 and 62 or 58
local RQ = "KeyH"
local _c25 = {[x] = 20, [o] = 16, [EQ] = 24, [eQ] = 52, [cQ] = sQ, [RQ] = 42, ["ActivateH"] = 38, ["ResultH"] = 18, ["LeftGap"] = 12, ["StepsTitleH"] = 18, ["StepH"] = 60, ["StepGap"] = 8, ["PortraitW"] = 340, ["LandLeftW"] = 300, ["LandRightW"] = 330, ["ScreenMargin"] = 12, ["CloseSize"] = _c21 and 44 or 34}
local _c26 = _c25.HeaderH + _c25.ButtonH + _c25.KeyH + _c25.ActivateH + _c25.ResultH + 4 * _c25.LeftGap
local _c27 = _c25.StepsTitleH + 3 * (_c25.StepH + _c25.StepGap)
local _c28 = (Vector2.new(_c25.PortraitW + 2 * _c25.Pad, 2 * _c25.Pad + _c26 + _c25.StackGap + _c27))
local _c29 = (math.max(_c25.StepsTitleH, 14 + _c25.CloseSize + 6 - _c25.Pad - _c25.StepGap))
local _c30 = _c29 + 3 * (_c25.StepH + _c25.StepGap)
cQ = h
local _c31 = (Vector2.new(2 * _c25.Pad + _c25.LandLeftW + _c25.SideGap + _c25.LandRightW, 2 * _c25.Pad + math.max(_c26, _c30)))
local zQ = _c21
sQ = zQ
if zQ then
  sQ = {{["title"] = "Press GET FREE KEY", ["sub"] = "The key link is ready to copy"}, {["title"] = "Open your browser", ["sub"] = "Switch apps, keep the game running"}, {["title"] = "Paste the link", ["sub"] = "Finish the steps to get your key"}}
end
YQ = sQ
if not sQ then
  YQ = {{["title"] = "Press GET FREE KEY", ["sub"] = "The key link is ready to copy"}, {["title"] = "Open your browser", ["sub"] = "Alt+Tab -> address bar"}, {["title"] = "Paste the link", ["keys"] = {"Ctrl", "V"}, ["sub"] = "Finish the steps to get your key"}}
end
E = cQ
local uQ = function(_pa1, _pa2)
  local z = _pa1
  local m = _pa2
  local i = "UIPadding"
  local Q = "PaddingLeft"
  local X = UDim.new(0, _pa1)
  local V = "PaddingRight"
  local K = UDim.new(0, _pa1)
  local B = "PaddingTop"
  local r = UDim.new
  local n = _pa2
  local w = _c32
  local Z = 0
  if not m then
    n = z
  end
  local L = r(Z, n)
  r = "PaddingBottom"
  Z = UDim.new
  local f = m
  local C = w
  w = 0
  if not m then
    f = z
  end
  return C(i, {[Q] = X, [V] = K, [B] = L, [r] = Z(w, f)})
end
_c32 = function(_pa1, _pa2, T)
  local r
  local m = _pa2
  local i = T
  local p = (Instance.new(_pa1))
  local s = _pa2
  if _pa2 then
    s = m.Parent
  end
  local Q = s
  local B = m
  local K = pairs
  if not m then
    B = {}
  end
  K = {K(B)}
  local X = K[3]
  s = K[1]
  local V = K[2]
  B = s
  while true do
    X, r = B(V, X)
    if not X then
      break
    end
    K = X
    if X ~= "Parent" then
      p[K] = r
    end
  end
  K = i
  r = ipairs
  if not i then
    K = {}
  end
  r = {r(K)}
  X = r[2]
  B = r[3]
  V = r[1]
  while true do
    B, r = V(X, B)
    if not B then
      break
    end
    r.Parent = p
  end
  p.Parent = Q
  return unpack({p}, 1, ({p})["n"])
end
local vQ = function(_pa1, _pa2, T)
  local f, n
  local i = T
  local m = _pa2
  local V = {ipairs(_pa1)}
  local p = V[2]
  local Q = V[3]
  V = V[1]
  while true do
    local B
    Q, B = V(p, Q)
    if not Q then
      break
    end
    local K = {}
    local w = {pairs(B.base)}
    local L = w[2]
    local Z = w[3]
    local r = w[1]
    while true do
      Z, w = r(L, Z)
      if not Z then
        break
      end
      n = Z
      f = m and 1
      if not (m and 1) then
        f = w
      end
      K[n] = f
    end
    if i > 0 then
      _c34(B.inst, i, K)
    else
      n = {pairs(K)}
      L = n[2]
      Z = n[3]
      r = n[1]
      while true do
        Z, w = r(L, Z)
        if not Z then
          break
        end
        B.inst[Z] = w
      end
    end
  end
end
local _c33 = function(_pa1)
  return _c32("UICorner", {["CornerRadius"] = UDim.new(0, _pa1)})
end
RQ = function(_pa1, _pa2, T)
  return _c32("UIStroke", {["Color"] = _pa1, ["Thickness"] = _pa2, ["Transparency"] = T or 0, ["ApplyStrokeMode"] = Enum.ApplyStrokeMode.Border})
end
local _c36 = uQ
uQ = function(_pa1)
  local z = _pa1
  _pa1.BackgroundTransparency = 1
  local m = "FontFace"
  local i = _pa1.FontFace
  local s = i
  if not i then
    s = _c23
  end
  z[m] = s
  m = "TextColor3"
  i = z.TextColor3
  s = i
  if not i then
    s = _c20.Text
  end
  z[m] = s
  return _c32("TextLabel", z)
end
_c34 = function(_pa1, _pa2, T, c, _pa5)
  local i = T
  local m = _pa2
  local z = _pa1
  local Q = _pa5
  local K = _c18
  local V = TweenInfo.new
  local B = c
  if not c then
    B = Enum.EasingStyle.Quint
  end
  local r = K
  K = Q
  if not Q then
    K = Enum.EasingDirection.Out
  end
  V = (r:Create(z, V(m, B, K), i))
  V:Play()
  return unpack({V}, 1, ({V})["n"])
end
local iQ = function(_pa1, _pa2)
  local B = _pa1.GetDescendants
  local _c103 = _pa2
  local _c102 = {}
  local p = function(_pa1)
  local V
  local z = _pa1
  local Q = ipairs
  local p = _c103
  if not _c103 then
    p = {}
  end
  Q = {Q(p)}
  local i = Q[3]
  local s = Q[1]
  local m = Q[2]
  p = s
  while true do
    i, V = p(m, i)
    if not i then
      break
    end
    local X = z == V
    if z ~= V then
      X = (z:IsDescendantOf(V))
    end
    if X then
      return
    end
  end
  m = {}
  i = false
  Q = z:IsA("GuiObject")
  p = Q
  if Q then
    p = z.BackgroundTransparency < 1
  end
  if p then
    m.BackgroundTransparency = z.BackgroundTransparency
    i = true
  end
  V = z:IsA("TextLabel")
  p = V
  if not V then
    local B = z:IsA("TextButton")
    V = B
    if not B then
      V = (z:IsA("TextBox"))
    end
    p = V
  end
  if p then
    m.TextTransparency = z.TextTransparency
    i = true
  end
  if z:IsA("UIStroke") then
    m.Transparency = z.Transparency
    i = true
  end
  if i then
    table.insert(_c102, {["inst"] = z, ["base"] = m})
  end
end
  p(_pa1)
  B = {ipairs(B(_pa1))}
  local s = B[1]
  local Q = B[2]
  local X = s
  local V = B[3]
  while true do
    local K
    V, K = X(Q, V)
    if not V then
      break
    end
    p(K)
  end
  return _c102
end
local _c35 = vQ
local AQ = {ipairs({"KeySystemGui", "KeySystemGuiBackdrop"})}
local NQ = AQ[3]
local gQ = AQ[2]
local QQ = AQ[1]
while true do
  local SQ
  NQ, SQ = QQ(gQ, NQ)
  if not NQ then
    break
  end
  AQ = w:FindFirstChild(SQ)
  if AQ then
    AQ:Destroy()
  end
end
QQ = _c32("ScreenGui", {["Name"] = "KeySystemGuiBackdrop", ["ResetOnSpawn"] = false, ["ScreenInsets"] = Enum.ScreenInsets.None, ["DisplayOrder"] = 50, ["Parent"] = w})
vQ = _c32
NQ = "TextButton"
local _c37 = (vQ(NQ, {["Name"] = "Backdrop", ["Size"] = UDim2.fromScale(1, 1), ["BackgroundColor3"] = _c20.Black, ["BackgroundTransparency"] = 1, ["Text"] = "", ["AutoButtonColor"] = false, ["Visible"] = false, ["Parent"] = QQ}))
local _c38 = (_c32("ScreenGui", {["Name"] = "KeySystemGui", ["ResetOnSpawn"] = false, ["ScreenInsets"] = Enum.ScreenInsets.CoreUISafeInsets, ["ZIndexBehavior"] = Enum.ZIndexBehavior.Sibling, ["DisplayOrder"] = 51, ["Parent"] = w}))
NQ = _c32
AQ = "Frame"
local GQ = "Name"
local HQ = "Window"
local _c39 = (NQ(AQ, {[GQ] = HQ, ["AnchorPoint"] = Vector2.new(0.5, 0.5), ["Position"] = UDim2.fromScale(0.5, 0.5), ["Size"] = UDim2.fromOffset(_c28.X, _c28.Y), ["BackgroundColor3"] = _c20.Background, ["Active"] = true, ["Visible"] = false, ["Parent"] = _c38}, {_c33(20), _c32("UIGradient", {["Rotation"] = 90, ["Color"] = ColorSequence.new(_c20.White, Color3.fromRGB(205, 205, 215))})}))
local _c40 = (_c32("UIScale", {["Parent"] = _c39}))
AQ = RQ(_c20.White, 1.5, 0)
AQ.Parent = _c39
local _c41 = (_c32("UIGradient", {["Color"] = ColorSequence.new({ColorSequenceKeypoint.new(0, _c20.Accent), ColorSequenceKeypoint.new(0.35, _c20.Line), ColorSequenceKeypoint.new(0.65, _c20.Line), ColorSequenceKeypoint.new(1, _c20.Accent)}), ["Parent"] = AQ}))
_c32("Frame", {["Name"] = "Glow", ["Size"] = UDim2.new(1, 0, 0, 130), ["BackgroundColor3"] = _c20.Accent, ["BackgroundTransparency"] = 0.84, ["BorderSizePixel"] = 0, ["Parent"] = _c39}, {_c33(20), _c32("UIGradient", {["Rotation"] = 90, ["Transparency"] = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})})})
local _c42 = (_c32("Frame", {["Name"] = "Content", ["Size"] = UDim2.fromScale(1, 1), ["BackgroundTransparency"] = 1, ["Parent"] = _c39}, {_c36(_c25.Pad)}))
local _c43 = (_c32("UIListLayout", {["SortOrder"] = Enum.SortOrder.LayoutOrder, ["VerticalAlignment"] = Enum.VerticalAlignment.Center, ["Parent"] = _c42}))
local yQ = function(_pa1, _pa2, T)
  return _c32("Frame", {["Name"] = _pa1, ["LayoutOrder"] = _pa2, ["BackgroundTransparency"] = 1, ["Parent"] = _c42}, {_c32("UIListLayout", {["SortOrder"] = Enum.SortOrder.LayoutOrder, ["Padding"] = UDim.new(0, T)})})
end
local _c44 = (yQ("Main", 1, _c25.LeftGap))
local _c45 = (yQ("Steps", 2, _c25.StepGap))
local BQ = _c32("Frame", {["Name"] = "Header", ["LayoutOrder"] = 1, ["Size"] = UDim2.new(1, 0, 0, _c25.HeaderH), ["BackgroundTransparency"] = 1, ["Active"] = true, ["Parent"] = _c44})
local PQ = _c32
local rQ = "Frame"
local LQ = {["Name"] = "Logo", ["Size"] = UDim2.fromOffset(_c25.HeaderH, _c25.HeaderH), ["BackgroundColor3"] = _c20.White, ["Parent"] = BQ}
PQ(rQ, LQ, {_c33(14), _c32("UIGradient", {["Rotation"] = 45, ["Color"] = ColorSequence.new(_c20.Accent, _c20.AccentDark)}), uQ({["Size"] = UDim2.fromScale(1, 1), ["Position"] = UDim2.fromOffset(2, 0), ["Text"] = "\240\159\148\145", ["TextSize"] = 24, ["FontFace"] = _c24, ["TextColor3"] = _c20.White})})
rQ = _c25.HeaderH + 14 + _c25.CloseSize
LQ = "Name"
local ZQ = "Title"
local nQ = "Position"
uQ({[LQ] = ZQ, [nQ] = UDim2.fromOffset(_c25.HeaderH + 14, 5), ["Size"] = UDim2.new(1, -(rQ + 8), 0, 24), ["Text"] = _c19.Title, ["TextSize"] = 20, ["FontFace"] = W, ["TextXAlignment"] = Enum.TextXAlignment.Left, ["TextTruncate"] = Enum.TextTruncate.AtEnd, ["Parent"] = BQ})
LQ = "Name"
ZQ = "Subtitle"
nQ = "Position"
local hQ = UDim2.fromOffset(_c25.HeaderH + 14, 30)
uQ({[LQ] = ZQ, [nQ] = hQ, ["Size"] = UDim2.new(1, -(rQ + 8), 0, 18), ["Text"] = _c19.Subtitle, ["TextSize"] = 14, ["TextColor3"] = _c20.Muted, ["TextXAlignment"] = Enum.TextXAlignment.Left, ["TextTruncate"] = Enum.TextTruncate.AtEnd, ["Parent"] = BQ})
local KQ = _c32
LQ = "TextButton"
nQ = "Name"
local fQ = "Close"
hQ = "AnchorPoint"
local wQ = Vector2.new(1, 0)
local CQ = "Position"
local IQ = UDim2.new(1, -14, 0, 14)
local jQ = "Size"
local qQ = UDim2.fromOffset(_c25.CloseSize, _c25.CloseSize)
local _c46 = (KQ(LQ, {[nQ] = fQ, [hQ] = wQ, [CQ] = IQ, [jQ] = qQ, ["BackgroundColor3"] = _c20.Surface2, ["Text"] = "\226\156\149", ["TextSize"] = 14, ["FontFace"] = _c24, ["TextColor3"] = _c20.Muted, ["AutoButtonColor"] = false, ["ZIndex"] = 5, ["Parent"] = _c39}, {_c33(10)}))
LQ = _c32("Frame", {["Name"] = "GetKeyButtonWrap", ["LayoutOrder"] = 2, ["Size"] = UDim2.new(1, 0, 0, _c25.ButtonH), ["BackgroundTransparency"] = 1, ["Parent"] = _c44})
_c32("Frame", {["Name"] = "Shadow", ["Position"] = UDim2.fromOffset(0, 5), ["Size"] = UDim2.fromScale(1, 1), ["BackgroundColor3"] = _c20.Accent, ["BackgroundTransparency"] = 0.78, ["Parent"] = LQ}, {_c33(14)})
ZQ = _c32("TextButton", {["Name"] = "GetFreeKeyButton", ["Size"] = UDim2.fromScale(1, 1), ["BackgroundColor3"] = _c20.White, ["Text"] = "", ["AutoButtonColor"] = false, ["Parent"] = LQ}, {_c33(14), _c32("UIGradient", {["Color"] = ColorSequence.new(_c20.Accent, _c20.AccentDark)})})
;(RQ(_c20.White, 1, 0.8)).Parent = ZQ
fQ = _c32("UIScale", {["Parent"] = ZQ})
nQ = _c32
local _c47 = (nQ("UIGradient", {["Rotation"] = 20, ["Offset"] = Vector2.new(1, 0), ["Transparency"] = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1)})}))
_c32("Frame", {["Name"] = "Shine", ["Size"] = UDim2.fromScale(1, 1), ["BackgroundColor3"] = _c20.White, ["ZIndex"] = 2, ["Parent"] = ZQ}, {_c33(14), _c47})
local _c48 = "GET FREE KEY"
local _c49 = (uQ({["Size"] = UDim2.new(1, 0, 1, -14), ["Text"] = _c48, ["TextSize"] = 18, ["FontFace"] = W, ["TextColor3"] = _c20.White, ["TextTruncate"] = Enum.TextTruncate.AtEnd, ["ZIndex"] = 3, ["Parent"] = ZQ}))
hQ = "NO ADS"
local OQ = "Name"
uQ({[OQ] = "NoAds", ["Position"] = UDim2.new(0, 0, 1, -16), ["Size"] = UDim2.new(1, 0, 0, 14), ["Text"] = hQ, ["TextSize"] = 11, ["FontFace"] = _c24, ["TextColor3"] = Color3.fromRGB(255, 214, 222), ["ZIndex"] = 3, ["Parent"] = ZQ})
local _c50 = (_c32("Frame", {["Name"] = "KeyFrame", ["LayoutOrder"] = 3, ["Size"] = UDim2.new(1, 0, 0, _c25.KeyH), ["BackgroundColor3"] = _c20.Surface, ["ClipsDescendants"] = true, ["Parent"] = _c44}, {_c33(12), uQ({["Size"] = UDim2.fromOffset(42, _c25.KeyH), ["Text"] = "\240\159\151\157", ["TextSize"] = 16})}))
local _c51 = (RQ(_c20.Line, 1, 0))
_c51.Parent = _c50
IQ = _c32
local DQ = "TextBox"
local MQ = "Name"
local UQ = "KeyBox"
local WQ = "Position"
local JQ = UDim2.fromOffset(42, 0)
local xQ = "Size"
local lQ = UDim2.new(1, -54, 1, 0)
local oQ = "BackgroundTransparency"
local kS = "Text"
local eS = ""
local bS = "PlaceholderText"
local ES = "Enter your key here"
local YS = "PlaceholderColor3"
local _c52 = (IQ(DQ, {[MQ] = UQ, [WQ] = JQ, [xQ] = lQ, [oQ] = 1, [kS] = eS, [bS] = ES, [YS] = _c20.Muted, ["TextSize"] = 14, ["FontFace"] = F, ["TextColor3"] = _c20.Text, ["TextXAlignment"] = Enum.TextXAlignment.Left, ["TextTruncate"] = Enum.TextTruncate.AtEnd, ["ClearTextOnFocus"] = false, ["Parent"] = _c50}))
DQ = _c32("Frame", {["Name"] = "ActivateWrap", ["LayoutOrder"] = 4, ["Size"] = UDim2.new(1, 0, 0, _c25.ActivateH), ["BackgroundTransparency"] = 1, ["Parent"] = _c44})
qQ = _c32
local _c53 = (qQ("TextButton", {["Name"] = "ActivateButton", ["Size"] = UDim2.fromScale(1, 1), ["BackgroundColor3"] = _c20.Surface2, ["Text"] = "", ["AutoButtonColor"] = false, ["Parent"] = DQ}, {_c33(10)}))
;(RQ(_c20.Line, 1, 0)).Parent = _c53
UQ = _c32("UIScale", {["Parent"] = _c53})
local _c54 = "ACTIVATE KEY"
local _c55 = (uQ({["Size"] = UDim2.fromScale(1, 1), ["Text"] = _c54, ["TextSize"] = 15, ["FontFace"] = _c24, ["TextTruncate"] = Enum.TextTruncate.AtEnd, ["ZIndex"] = 3, ["Parent"] = _c53}))
oQ = "Name"
lQ = "Result"
local dQ = "LayoutOrder"
eS = "Size"
local _c56 = (uQ({[oQ] = lQ, [dQ] = 5, [eS] = UDim2.new(1, 0, 0, _c25.ResultH), ["Text"] = "", ["TextSize"] = 12, ["TextColor3"] = _c20.Muted, ["TextXAlignment"] = Enum.TextXAlignment.Left, ["TextTruncate"] = Enum.TextTruncate.AtEnd, ["Parent"] = _c44}))
local _c57 = (_c32("Frame", {["Name"] = "StepsHeader", ["LayoutOrder"] = 1, ["Size"] = UDim2.new(1, 0, 0, _c25.StepsTitleH), ["BackgroundTransparency"] = 1, ["Parent"] = _c45}))
dQ = "Size"
eS = UDim2.new(1, -90, 1, 0)
local _c58 = (uQ({[dQ] = eS, ["Text"] = "HOW TO GET YOUR KEY", ["TextSize"] = 12, ["FontFace"] = _c24, ["TextColor3"] = _c20.Muted, ["TextXAlignment"] = Enum.TextXAlignment.Left, ["TextYAlignment"] = Enum.TextYAlignment.Bottom, ["Parent"] = _c57}))
kS = "AnchorPoint"
bS = Vector2.new(1, 0)
eS = "Position"
YS = UDim2.fromScale(1, 0)
dQ = {[kS] = bS, [eS] = YS, ["Size"] = UDim2.new(0, 90, 1, 0), ["TextSize"] = 12, ["FontFace"] = _c24, ["TextColor3"] = _c20.Accent, ["TextXAlignment"] = Enum.TextXAlignment.Right, ["TextYAlignment"] = Enum.TextYAlignment.Bottom, ["Parent"] = _c57}
kS = 92
local _c59 = (uQ(dQ))
oQ = function(_pa1, _pa2)
  local i = (_c32("Frame", {["LayoutOrder"] = _pa2, ["Size"] = UDim2.fromOffset(0, 26), ["AutomaticSize"] = Enum.AutomaticSize.X, ["BackgroundColor3"] = _c20.KeyShadow}, {_c33(6)}))
  local p = "TextLabel"
  _c32(p, {["Size"] = UDim2.fromOffset(0, 23), ["AutomaticSize"] = Enum.AutomaticSize.X, ["BackgroundColor3"] = _c20.KeyFace, ["Text"] = _pa1, ["TextSize"] = 12, ["FontFace"] = _c24, ["TextColor3"] = _c20.Text, ["Parent"] = i}, {_c33(6), _c36(8, 0)})
  return i
end
local _c60 = {}
local TS = {ipairs(YQ)}
ES = TS[1]
YS = TS[2]
local tS = TS[3]
while true do
  tS, TS = ES(YS, tS)
  if not tS then
    break
  end
  sS = _c32("Frame", {["Name"] = "Step" .. tS, ["LayoutOrder"] = tS + 1, ["Size"] = UDim2.new(1, 0, 0, _c25.StepH), ["BackgroundTransparency"] = 1, ["Parent"] = _c45})
  RS = _c32("Frame", {["Name"] = "Card", ["Size"] = UDim2.fromScale(1, 1), ["BackgroundColor3"] = _c20.Surface, ["Parent"] = sS}, {_c33(14)})
  cS = RQ(_c20.Line, 1.5, 0)
  cS.Parent = RS
  mS = _c32
  uS = "Frame"
  local zS = mS(uS, {["Name"] = "Ring", ["AnchorPoint"] = Vector2.new(0.5, 0.5), ["Position"] = UDim2.new(0, 28, 0.5, 0), ["Size"] = UDim2.fromOffset(30, 30), ["BackgroundTransparency"] = 1, ["Visible"] = false, ["ZIndex"] = 1, ["Parent"] = RS}, {_c33(100)})
  mS = RQ(_c20.Accent, 2, 0)
  mS.Parent = zS
  uS = _c32
  pS = "Frame"
  local iS = uS(pS, {["Name"] = "Badge", ["AnchorPoint"] = Vector2.new(0.5, 0.5), ["Position"] = UDim2.new(0, 28, 0.5, 0), ["Size"] = UDim2.fromOffset(30, 30), ["BackgroundColor3"] = _c20.Surface2, ["ZIndex"] = 2, ["Parent"] = RS}, {_c33(100)})
  _l2 = E
  uS = uQ({["Size"] = UDim2.fromScale(1, 1), ["Text"] = tostring(tS), ["TextSize"] = 14, ["FontFace"] = W, ["ZIndex"] = 2, ["Parent"] = iS})
  _l3 = TS.keys
  _l1 = _l3
  if _l3 then
    _l1 = kS
  end
  E = _l2
  _l2 = "Name"
  _l3 = "Title"
  _l4 = "Position"
  QS = uQ({[_l2] = _l3, [_l4] = UDim2.fromOffset(54, 10), ["Size"] = UDim2.new(1, -(66 + (_l1 or 0)), 0, 20), ["Text"] = TS.title, ["TextSize"] = 15, ["FontFace"] = _c24, ["TextXAlignment"] = Enum.TextXAlignment.Left, ["TextTruncate"] = Enum.TextTruncate.AtEnd, ["Parent"] = RS})
  _l3 = "Name"
  _l4 = "Sub"
  _l5 = "Position"
  _l7 = UDim2.fromOffset(54, 32)
  uQ({[_l3] = _l4, [_l5] = _l7, ["Size"] = UDim2.new(1, -66, 0, 18), ["Text"] = TS.sub, ["TextSize"] = 12, ["TextColor3"] = _c20.Muted, ["TextXAlignment"] = Enum.TextXAlignment.Left, ["TextTruncate"] = Enum.TextTruncate.AtEnd, ["Parent"] = RS})
  if TS.keys then
    _l1 = _c32
    _l3 = "Frame"
    _l2 = _l1(_l3, {["Name"] = "Keys", ["AnchorPoint"] = Vector2.new(1, 0), ["Position"] = UDim2.new(1, -12, 0, 8), ["Size"] = UDim2.fromOffset(0, 26), ["AutomaticSize"] = Enum.AutomaticSize.X, ["BackgroundTransparency"] = 1, ["Parent"] = RS}, {_c32("UIListLayout", {["FillDirection"] = Enum.FillDirection.Horizontal, ["VerticalAlignment"] = Enum.VerticalAlignment.Center, ["SortOrder"] = Enum.SortOrder.LayoutOrder, ["Padding"] = UDim.new(0, 4)})})
    _l7 = {ipairs(TS.keys)}
    _l3 = _l7[1]
    _l5 = _l7[3]
    _l4 = _l7[2]
    while true do
      _l5, _l6 = _l3(_l4, _l5)
      if not _l5 then
        break
      end
      _l1 = _l5
      if _l5 > 1 then
        uQ({["LayoutOrder"] = _l1 * 2 - 1, ["Size"] = UDim2.fromOffset(10, 26), ["Text"] = "+", ["TextSize"] = 13, ["FontFace"] = _c24, ["TextColor3"] = _c20.Muted, ["Parent"] = _l2})
      end
      ;(oQ(_l6, _l1 * 2)).Parent = _l2
    end
  end
  table.insert(_c60, {["card"] = RS, ["cardStroke"] = cS, ["ring"] = zS, ["ringStroke"] = mS, ["badge"] = iS, ["badgeLabel"] = uS, ["title"] = QS, ["fade"] = iQ(sS, {zS}), ["state"] = nil})
end
eS = {}
sS = {ipairs(_c60)}
YS = sS[1]
tS = sS[2]
TS = sS[3]
while true do
  TS, cS = YS(tS, TS)
  if not TS then
    break
  end
  table.insert(eS, cS.card.Parent)
end
local _c61 = (iQ(_c39, eS))
ES = _c32
TS = "Frame"
sS = "Name"
RS = "Toast"
mS = "AnchorPoint"
uS = Vector2.new(0.5, 0)
cS = {[sS] = RS, [mS] = uS, ["Position"] = UDim2.new(0.5, 0, 0, -60), ["Size"] = UDim2.fromOffset(0, 44), ["AutomaticSize"] = Enum.AutomaticSize.X, ["BackgroundColor3"] = _c20.Surface2, ["Visible"] = false, ["ZIndex"] = 10, ["Parent"] = _c38}
mS = _c33(22)
local _c62 = (ES(TS, cS, {mS, _c36(18, 0), _c32("UIListLayout", {["FillDirection"] = Enum.FillDirection.Horizontal, ["VerticalAlignment"] = Enum.VerticalAlignment.Center, ["SortOrder"] = Enum.SortOrder.LayoutOrder, ["Padding"] = UDim.new(0, 10)})}))
local _c63 = (_c32("UIScale", {["Parent"] = _c62}))
local _c64 = (RQ(_c20.Success, 1.5, 0))
_c64.Parent = _c62
local _c65 = (_c32("Frame", {["LayoutOrder"] = 1, ["Size"] = UDim2.fromOffset(10, 10), ["BackgroundColor3"] = _c20.Success, ["ZIndex"] = 10, ["Parent"] = _c62}, {_c33(5)}))
local _c66 = (uQ({["LayoutOrder"] = 2, ["Size"] = UDim2.fromScale(0, 1), ["AutomaticSize"] = Enum.AutomaticSize.X, ["TextSize"] = 14, ["FontFace"] = _c24, ["ZIndex"] = 10, ["Parent"] = _c62}))
uS = function(_pa1, _pa2)
  _c67 = _c67 + 1
  local _c104 = _c67
  _c66.Text = _pa1
  _c64.Color = _pa2
  _c65.BackgroundColor3 = _pa2
  _c62.Visible = true
  _c62.Position = (UDim2.new(0.5, 0, 0, -20))
  _c35(_c68, true, 0)
  _c35(_c68, false, 0.25)
  _c34(_c62, 0.4, {["Position"] = UDim2.new(0.5, 0, 0, 12)}, Enum.EasingStyle.Back)
  task.delay(3.2, function()
  if _c104 ~= _c67 then
    return
  else
    _c35(_c68, true, 0.25)
    _c34(_c62, 0.25, {["Position"] = UDim2.new(0.5, 0, 0, -20)})
    task.delay(0.25, function()
  if _c104 == _c67 then
    _c62.Visible = false
  end
end)
    return
  end
end)
end
_c68 = (iQ(_c62))
_c67 = 0
local _c69 = uS
uS = _c32
pS = "TextButton"
_l1 = "Name"
_l2 = "OpenButton"
_l3 = "AnchorPoint"
_l5 = Vector2.new(0, 0.5)
_l4 = "Position"
_l7 = UDim2.new(0, 12, 0.42, 0)
_l6 = "Size"
local _l9 = UDim2.fromOffset(0, 46)
local _l8 = "AutomaticSize"
local _l10 = Enum.AutomaticSize.X
local _c70 = (uS(pS, {[_l1] = _l2, [_l3] = _l5, [_l4] = _l7, [_l6] = _l9, [_l8] = _l10, ["BackgroundColor3"] = _c20.White, ["Text"] = "\240\159\148\145  KEY SYSTEM", ["TextSize"] = 15, ["FontFace"] = _c24, ["TextColor3"] = _c20.White, ["AutoButtonColor"] = false, ["Visible"] = false, ["Parent"] = _c38}, {_c33(23), _c36(18, 0), _c32("UIGradient", {["Rotation"] = 45, ["Color"] = ColorSequence.new(_c20.Accent, _c20.AccentDark)})}))
;(RQ(_c20.White, 1.5, 0.75)).Parent = _c70
local _c71 = (_c32("UIScale", {["Parent"] = _c70}))
QS = "pending"
_l1 = {["badge"] = _c20.Surface2, ["badgeText"] = _c20.Muted, ["card"] = _c20.Surface, ["line"] = _c20.Line, ["title"] = _c20.Muted}
_l2 = "active"
local _c72 = {[QS] = _l1, [_l2] = {["badge"] = _c20.Accent, ["badgeText"] = _c20.White, ["card"] = _c20.Surface2, ["line"] = _c20.Accent, ["title"] = _c20.Text}, ["done"] = {["badge"] = _c20.Success, ["badgeText"] = _c20.White, ["card"] = _c20.Surface, ["line"] = _c20.Success, ["title"] = _c20.Text}}
local _c73 = 1
local _c76 = function(_pa1)
  local K, L, Z, r, w
  local z = _pa1
  local E = _pa1
  _c73 = _pa1
  local V = {ipairs(_c60)}
  local p = V[3]
  local m = V[1]
  local i = V[2]
  while true do
    p, V = m(i, p)
    if not p then
      break
    end
    local Q = p
    local X = E
    local B = p < z
    if p < z then
      B = "done"
    end
    local s = B
    if not B then
      r = Q == z
      if Q == z then
        r = "active"
      end
      B = r
      if not r then
        B = "pending"
      end
      s = B
    end
    E = X
    X = s
    s = V.state ~= s
    if s then
      V.state = X
      B = _c72[X]
      s = V.badgeLabel
      L = E
      K = "Text"
      w = X == "done"
      Z = w
      if w then
        Z = "\226\156\147"
      end
      r = Z
      if not Z then
        r = (tostring(Q))
      end
      E = L
      s[K] = r
      _c34(V.badge, 0.3, {["BackgroundColor3"] = B.badge})
      _c34(V.badgeLabel, 0.3, {["TextColor3"] = B.badgeText})
      _c34(V.card, 0.3, {["BackgroundColor3"] = B.card})
      _c34(V.cardStroke, 0.3, {["Color"] = B.line})
      _c34(V.title, 0.3, {["TextColor3"] = B.title})
    end
  end
  _c59.Text = (string.format("STEP %d OF %d", math.min(z, #_c60), #_c60))
end
local _c77 = 1
local _c74 = false
local _c78 = false
local _c79 = 0
local _c80 = function(_pa1, _pa2)
  return math.min(1, (_pa1.X - 2 * _c25.ScreenMargin) / _pa2.X, (_pa1.Y - 2 * _c25.ScreenMargin) / _pa2.Y)
end
local _c81 = function()
  local z = _c38.AbsoluteSize
  local m = z.X < 50
  local s = m
  if not m then
    s = z.Y < 50
  end
  if s then
    return
  else
    m = (_c80(z, _c28))
    local i = (_c80(z, _c31))
    local p = i > m + 0.05
    if p then
      _c39.Size = (UDim2.fromOffset(_c31.X, _c31.Y))
      _c43.FillDirection = Enum.FillDirection.Horizontal
      _c43.Padding = (UDim.new(0, _c25.SideGap))
      _c44.Size = (UDim2.fromOffset(_c25.LandLeftW, _c26))
      _c45.Size = (UDim2.fromOffset(_c25.LandRightW, _c30))
      _c57.Size = (UDim2.new(1, 0, 0, _c29))
      _c77 = (math.max(0.5, i))
    else
      _c39.Size = (UDim2.fromOffset(_c28.X, _c28.Y))
      _c43.FillDirection = Enum.FillDirection.Vertical
      _c43.Padding = (UDim.new(0, _c25.StackGap))
      _c44.Size = (UDim2.new(1, 0, 0, _c26))
      _c45.Size = (UDim2.new(1, 0, 0, _c27))
      _c57.Size = (UDim2.new(1, 0, 0, _c25.StepsTitleH))
      _c77 = (math.max(0.5, m))
    end
    local X = p
    if p then
      X = _c25.CloseSize + 2
    end
    _c59.Position = (UDim2.new(1, -(X or 0), 0, 0))
    _c58.Size = (UDim2.new(1, -(90 + (X or 0)), 1, 0))
    _c63.Scale = (math.min(1, (z.X - 2 * _c25.ScreenMargin) / 360))
    _c39.Position = (UDim2.fromScale(0.5, 0.5))
    X = _c74
    if _c74 then
      X = not _c78
    end
    if X then
      _c40.Scale = _c77
    end
    return
  end
end
_l8 = _c38
_l9 = _l8:GetPropertyChangedSignal("AbsoluteSize")
local _l11 = function(_pa1)
  local z = _pa1
  local p = typeof(setclipboard) == "function"
  local m = p
  if p then
    m = setclipboard
  end
  local s = m
  if not m then
    p = typeof(toclipboard) == "function"
    m = p
    if p then
      m = toclipboard
    end
    s = m
  end
  m = s
  if not s then
    return false
  else
    p = {pcall(m, z)}
    s = p[1]
    local i = p[2]
    p = s
    if not s then
      warn("[KeySystemGui] clipboard failed:", i)
    end
    return p
  end
end
_l9:Connect(_c81)
_l8 = function()
  if _c74 then
    return
  else
    _c74 = true
    _c78 = true
    _c79 = _c79 + 1
    local _c105 = _c79
    _c81()
    local Q
    local X
    _c70.Visible = false
    _c37.Visible = true
    local p = "Visible"
    X = 0
    _c39[p] = true
    _c35(_c61, true, X)
    X = _c60
    local B = {ipairs(X)}
    local V = B[3]
    Q = B[2]
    p = B[1]
    while true do
      V, X = p(Q, V)
      if not V then
        break
      end
      _c35(X.fade, true, 0)
      B = X.card
      X = nil
      B.Position = (UDim2.fromOffset(18, 0))
    end
    local m = _c40
    p = "Scale"
    X = 0.85
    m[p] = _c77 * X
    m = _c34
    X = {["BackgroundTransparency"] = 0.45}
    m(_c37, 0.3, X)
    m = _c34
    Q = _c40
    X = {["Scale"] = _c77}
    m(Q, 0.45, X, Enum.EasingStyle.Back)
    X = 0.25
    _c35(_c61, false, X)
    X = _c60
    B = {ipairs(X)}
    V = B[3]
    Q = B[2]
    p = B[1]
    while true do
      V, X = p(Q, V)
      if not V then
        break
      end
      X = B
      B = task.delay
      B(0.12 + V * 0.07, function()
  if _c105 ~= _c79 then
    return
  else
    _c35(("\1918\255\236")["fade"], false, 0.3)
    _c34(("\161\0155\197")["card"], 0.4, {["Position"] = UDim2.new()})
    return
  end
end)
    end
    task.delay(0.5, function()
  if _c105 == _c79 then
    _c78 = false
    _c40.Scale = _c77
  end
end)
    return
  end
end
local _c83 = function()
  if not _c74 then
    return
  else
    _c74 = false
    _c78 = true
    _c79 = _c79 + 1
    local _c107 = _c79
    _c52:ReleaseFocus()
    _c34(_c37, 0.2, {["BackgroundTransparency"] = 1})
    _c35(_c61, true, 0.2)
    local B = {ipairs(_c60)}
    local Q = B[2]
    local p = B[1]
    local V = B[3]
    while true do
      local X
      V, X = p(Q, V)
      if not V then
        break
      end
      _c35(X.fade, true, 0.2)
    end
    _c34(_c40, 0.22, {["Scale"] = _c77 * 0.85}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    task.delay(0.22, function()
  if _c107 ~= _c79 then
    return
  else
    _c39.Visible = false
    _c37.Visible = false
    _c78 = false
    _c70.Visible = true
    _c71.Scale = 0
    _c34(_c71, 0.4, {["Scale"] = 1}, Enum.EasingStyle.Back)
    return
  end
end)
    return
  end
end
local _l13 = function(_pa1)
  _c84 = _c84 + 1
  local _c108 = _c84
  _c49.Text = _pa1
  task.delay(3.5, function()
  if _c108 == _c84 then
    _c49.Text = _c48
  end
end)
end
local _c85 = _l11
_c84 = 0
local _c86 = _l13
local _c88 = function()
  _c76(2)
  _c86("\226\156\147  Copied! Paste it in your browser")
  _c69("\226\156\147 Link copied! Paste it into your browser to open the site", _c20.Success)
end
local _c89 = -10
local _c82 = 0
local _l14 = function()
  _c89 = _c82
  if _c85(_c19.Link) then
    _c88()
  else
    _c69("Clipboard unavailable on this device", _c20.Warning)
  end
end
local _c87 = -10
local _c75 = 0
local _l17 = function()
  local s = _c21
  if _c21 then
    local p = _c52:IsFocused()
    local z = p
    if not p then
      z = _c82 - _c87 < 0.5
    end
    s = z
  end
  if s then
    return
  else
    _c83()
    return
  end
end
local _l22 = function()
  if _c52.Text == "" then
    _c56.Text = "Enter a key first"
    _c56.TextColor3 = _c20.Warning
    _c90(_c20.Warning)
    return
  else
    _c75 = _c75 + 1
    local _c109 = _c75
    _c55.Text = "CHECKING..."
    _c56.Text = "Verifying your key, please wait..."
    _c56.TextColor3 = _c20.Muted
    task.delay(1.2, function()
  if _c109 ~= _c75 then
    return
  else
    _c55.Text = _c54
    _c56.Text = "Invalid key. Get a free one via GET FREE KEY."
    _c56.TextColor3 = _c20.Accent
    _c90(_c20.Accent)
    return
  end
end)
    return
  end
end
_c90 = function(_pa1)
  _c51.Color = _pa1
  _c50.BackgroundColor3 = _c20.Surface2
  _c34(_c51, 1.2, {["Color"] = _c20.Line})
  _c34(_c50, 1.2, {["BackgroundColor3"] = _c20.Surface})
end
local _c91 = _l22
_l22 = _c52
local _l23 = _l22:GetPropertyChangedSignal("Text")
_l23:Connect(function()
  _c75 = _c75 + 1
  _c55.Text = _c54
  _c56.Text = ""
end)
_l22 = _c52.FocusLost
_l22:Connect(function(_pa1)
  local s = _pa1
  _c87 = _c82
  if _pa1 then
    s = _c74
  end
  if s then
    _c91()
  end
end)
local _c92 = function(_pa1)
  local z = _pa1
  local m = _pa1.UserInputType == Enum.UserInputType.MouseButton1
  local s = m
  if not m then
    s = z.UserInputType == Enum.UserInputType.Touch
  end
  return s
end
_l23 = function(_pa1, _pa2, T)
  local z = _pa1
  local _c110 = _pa2
  local _c111 = T
  local _c112 = false
  local E = _pa1.InputBegan
  E:Connect(function(_pa1)
  if _c92(_pa1) then
    _c34(_c110, 0.08, {["Scale"] = 0.95})
  end
end)
  E = _pa1.InputEnded
  E:Connect(function(_pa1)
  if _c92(_pa1) then
    local m = _c110
    local i = 0.3
    local K = _c34
    local Q = "Scale"
    local B = _c112
    if _c112 then
      B = _c111
    end
    K(m, i, {[Q] = B or 1}, Enum.EasingStyle.Back)
  end
end)
  if _c22 then
    local Q = function()
  _c112 = true
  _c34(_c110, 0.2, {["Scale"] = _c111})
end
    E = z.MouseEnter
    E:Connect(Q)
    E = z.MouseLeave
    E:Connect(function()
  _c112 = false
  _c34(_c110, 0.2, {["Scale"] = 1})
end)
  end
end
_l23(ZQ, fQ, 1.03)
_l23(_c53, UQ, 1.04)
if _c22 then
  _l24 = _c46.MouseEnter
  _l24:Connect(function()
  _c34(_c46, 0.2, {["BackgroundColor3"] = _c20.Accent, ["TextColor3"] = _c20.White})
end)
  _l24 = _c46.MouseLeave
  _l24:Connect(function()
  _c34(_c46, 0.2, {["BackgroundColor3"] = _c20.Surface2, ["TextColor3"] = _c20.Muted})
end)
  _l24 = _c53.MouseEnter
  _l24:Connect(function()
  _c34(_c53, 0.2, {["BackgroundColor3"] = _c20.Surface})
end)
  _l24 = _c53.MouseLeave
  _l24:Connect(function()
  _c34(_c53, 0.2, {["BackgroundColor3"] = _c20.Surface2})
end)
end
_l24 = ZQ.Activated
_l24:Connect(_l14)
_l24 = _c53.Activated
_l24:Connect(_c91)
_l24 = _c46.Activated
_l24:Connect(_c83)
_l24 = _c37.Activated
_l24:Connect(_l17)
_l24 = _c70.Activated
_l24:Connect(_l8)
local _c93 = nil
local _c94 = nil
local _c95 = nil
local _l29 = function(_pa1)
  local _c113 = _pa1
  local m = not _c92(_c113)
  local s = m
  if not m then
    s = _c93
  end
  if s then
    return
  else
    _c93 = _c113
    _c94 = _c113.Position
    _c95 = _c39.Position
    local i = _c113.Changed
    i:Connect(function()
  local z = _c113.UserInputState == Enum.UserInputState.End
  local s = z
  if z then
    s = _c93 == _c113
  end
  if s then
    _c93 = nil
  end
end)
    return
  end
end
local _l26 = BQ.InputBegan
_l26:Connect(_l29)
_l29 = function(_pa1)
  local z = _pa1
  if not _c93 then
    return
  else
    local m = _c93.UserInputType == Enum.UserInputType.MouseButton1
    local s = m
    if m then
      s = z.UserInputType == Enum.UserInputType.MouseMovement
    end
    m = s
    s = s
    if not m then
      s = z == _c93
    end
    if not s then
      return
    else
      local i = z.Position - _c94
      local p = _c38.AbsoluteSize / 2
      _c39.Position = (UDim2.new(0.5, math.clamp(_c95.X.Offset + i.X, -p.X + 40, p.X - 40), 0.5, math.clamp(_c95.Y.Offset + i.Y, -p.Y + 40, p.Y - 40)))
      return
    end
  end
end
_l26 = X.InputChanged
_l26:Connect(_l29)
_l29 = function(_pa1)
  local E = _c82 + _pa1
  _c82 = _c82 + _pa1
  if not _c39.Visible then
    return
  else
    local L
    _c41.Rotation = _c82 * 50 % 360
    local m = E
    local s = _c73 == 1
    if _c73 == 1 then
      s = _c82 - _c89 > 2.8
    end
    E = m
    if s then
      _c89 = _c82
    end
    m = (_c82 - _c89) / 0.7
    local i = _c47
    local p = "Offset"
    local Q = Vector2.new
    local r = E
    local K = (_c82 - _c89) / 0.7 < 1
    if (_c82 - _c89) / 0.7 < 1 then
      K = -1 + 2 * m
    end
    E = r
    i[p] = (Q(K or 1, 0))
    i = _c82 * 0.9 % 1
    K = {ipairs(_c60)}
    local X = K[3]
    local V = K[2]
    Q = K[1]
    while true do
      local B
      X, B = Q(V, X)
      if not X then
        break
      end
      r = E
      K = _c74
      if _c74 then
        L = not _c78
        if not _c78 then
          L = B.state == "active"
        end
        K = L
      end
      E = r
      B.ring.Visible = K
      if K then
        B.ring.Size = (UDim2.fromOffset(30 + 18 * i, 30 + 18 * i))
        B.ringStroke.Transparency = 0.15 + 0.85 * i
      end
    end
    return
  end
end
_l26 = L.RenderStepped
_l26:Connect(_l29)
_c76(1)
_c81()
if _c19.OpenOnStart then
  task.wait(0.5)
  _l8()
else
  _c70.Visible = true
end
