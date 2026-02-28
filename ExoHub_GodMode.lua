-- ╔═══════════════════════════════════╗
--   EXO HUB | GOD MODE
--   Anti Die + Anti Ragdoll +
--   Anti Knockback + Anti Void
--   discord.gg/6QzV9pTWs
-- ╚═══════════════════════════════════╝

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local lp = Players.LocalPlayer

-- ══════════════════════════════════════
--  STATE
-- ══════════════════════════════════════
local state = {
    godMode      = false,
    antiRagdoll  = false,
    antiKnockback = false,
    antiVoid     = false,
}

local connections = {}
local lastSafePos = nil
local lowestY = nil

-- ══════════════════════════════════════
--  HELPERS
-- ══════════════════════════════════════
local function getChar()
    return lp.Character
end

local function getHRP()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function clearConns()
    for _, c in pairs(connections) do
        if c then pcall(function() c:Disconnect() end) end
    end
    connections = {}
end

local function getMapFloor()
    local lowest = math.huge
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") and not v:IsDescendantOf(lp.Character or Instance.new("Frame")) then
            local y = v.Position.Y - v.Size.Y / 2
            if y < lowest then lowest = y end
        end
    end
    return lowest == math.huge and -100 or lowest - 80
end

-- ══════════════════════════════════════
--  GOD MODE CORE
-- ══════════════════════════════════════
local function applyGodMode(char)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    -- disable death entirely
    hum.BreakJointsOnDeath = false
    pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)

    -- forcefield watcher
    local function ensureFF()
        if not char:FindFirstChildOfClass("ForceField") then
            local ff = Instance.new("ForceField")
            ff.Visible = false
            ff.Parent = char
        end
    end
    ensureFF()

    -- tight heartbeat health lock + state lock
    local healthConn = RunService.Heartbeat:Connect(function()
        if not state.godMode then return end
        if hum and hum.Parent then
            if hum.Health < hum.MaxHealth then
                hum.Health = hum.MaxHealth
            end
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
        end
        ensureFF()
    end)
    table.insert(connections, healthConn)

    -- died fallback — rebuild humanoid
    local diedConn = hum.Died:Connect(function()
        if not state.godMode then return end
        task.wait(0.05)
        if not char or not char.Parent then return end
        local ws = hum.WalkSpeed
        local jp = hum.JumpPower
        local newHum = Instance.new("Humanoid")
        newHum.Name = hum.Name
        newHum.BreakJointsOnDeath = false
        newHum.WalkSpeed = ws
        newHum.JumpPower = jp
        newHum.Parent = char
        newHum.Health = newHum.MaxHealth
        pcall(function() newHum:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
        workspace.CurrentCamera.CameraSubject = newHum
        hum:Destroy()
        task.wait(0.05)
        applyGodMode(char)
    end)
    table.insert(connections, diedConn)
end

-- ══════════════════════════════════════
--  ANTI RAGDOLL
-- ══════════════════════════════════════
local function applyAntiRagdoll(char)
    if not char then return end

    -- disable ragdoll states
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false) end)
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false) end)
    end

    -- destroy any BallSocketConstraints/Ragdoll attachments injected by game
    local ragdollConn = RunService.Heartbeat:Connect(function()
        if not state.antiRagdoll then return end
        if not char or not char.Parent then return end
        for _, v in ipairs(char:GetDescendants()) do
            if v:IsA("BallSocketConstraint") or v:IsA("HingeConstraint") then
                if v.Name:find("Ragdoll") or v.Name:find("ragdoll") then
                    pcall(function() v:Destroy() end)
                end
            end
        end
        -- keep states disabled every frame
        if hum and hum.Parent then
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false) end)
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
        end
    end)
    table.insert(connections, ragdollConn)
end

-- ══════════════════════════════════════
--  ANTI KNOCKBACK
-- ══════════════════════════════════════
local function applyAntiKnockback(char)
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    -- every frame: destroy any BodyVelocity/BodyForce injected by game scripts
    -- and cancel velocity above a threshold
    local knockConn = RunService.Heartbeat:Connect(function()
        if not state.antiKnockback then return end
        if not hrp or not hrp.Parent then return end

        -- destroy external force objects
        for _, v in ipairs(hrp:GetChildren()) do
            if v:IsA("BodyVelocity") or v:IsA("BodyForce") or v:IsA("BodyPosition") then
                -- only destroy ones we didn't create (fly script creates its own)
                if not v:GetAttribute("ExoOwned") then
                    pcall(function() v:Destroy() end)
                end
            end
            if v:IsA("LinearVelocity") or v:IsA("VectorForce") then
                if not v:GetAttribute("ExoOwned") then
                    pcall(function() v:Destroy() end)
                end
            end
        end

        -- cancel extreme velocity
        local vel = hrp.AssemblyLinearVelocity
        if vel.Magnitude > 60 then
            hrp.AssemblyLinearVelocity = Vector3.new(vel.X * 0.1, math.min(vel.Y, 40), vel.Z * 0.1)
        end
    end)
    table.insert(connections, knockConn)
end

-- ══════════════════════════════════════
--  ANTI VOID
-- ══════════════════════════════════════
local function applyAntiVoid(char)
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    lowestY = getMapFloor()
    if hrp.Position.Y > lowestY + 20 then
        lastSafePos = hrp.Position
    end

    local voidConn = RunService.Heartbeat:Connect(function()
        if not state.antiVoid then return end
        if not hrp or not hrp.Parent then return end

        if hrp.Position.Y < lowestY then
            -- teleport back to last safe position
            hrp.CFrame = CFrame.new((lastSafePos or Vector3.new(0, 10, 0)) + Vector3.new(0, 6, 0))
            hrp.AssemblyLinearVelocity = Vector3.zero
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Parent then
                hum.Health = hum.MaxHealth
            end
        elseif hrp.Position.Y > lowestY + 20 then
            lastSafePos = hrp.Position
        end
    end)
    table.insert(connections, voidConn)
end

-- ══════════════════════════════════════
--  APPLY / REMOVE ALL
-- ══════════════════════════════════════
local function applyAll()
    clearConns()
    local char = getChar()
    if not char then return end
    if state.godMode      then applyGodMode(char) end
    if state.antiRagdoll  then applyAntiRagdoll(char) end
    if state.antiKnockback then applyAntiKnockback(char) end
    if state.antiVoid     then applyAntiVoid(char) end
end

local function removeAll()
    clearConns()
    local char = getChar()
    if not char then return end
    local ff = char:FindFirstChildOfClass("ForceField")
    if ff then ff:Destroy() end
    local hum = getHum()
    if hum then
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true) end)
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end)
    end
end

-- respawn
lp.CharacterAdded:Connect(function(char)
    task.wait(0.6)
    lowestY = getMapFloor()
    applyAll()
end)

-- ══════════════════════════════════════
--  GUI
-- ══════════════════════════════════════
if lp.PlayerGui:FindFirstChild("ExoGodUI") then
    lp.PlayerGui.ExoGodUI:Destroy()
end

local SG = Instance.new("ScreenGui")
SG.Name = "ExoGodUI"
SG.ResetOnSpawn = false
SG.DisplayOrder = 999
SG.IgnoreGuiInset = true
SG.Parent = lp.PlayerGui

local FULL_H = 312
local MINI_H = 46
local minimised = false

local W = Instance.new("Frame")
W.Size = UDim2.new(0, 220, 0, FULL_H)
W.Position = UDim2.new(0, 20, 0.5, -(FULL_H/2))
W.BackgroundColor3 = Color3.fromRGB(7, 5, 16)
W.BorderSizePixel = 0
W.ClipsDescendants = true
W.Active = true
W.Draggable = true
W.Parent = SG
Instance.new("UICorner", W).CornerRadius = UDim.new(0, 14)

local wStroke = Instance.new("UIStroke")
wStroke.Color = Color3.fromRGB(255, 80, 180)
wStroke.Thickness = 1.5
wStroke.Transparency = 0.3
wStroke.Parent = W

local wGrad = Instance.new("UIGradient")
wGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(22, 5, 18)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(7, 5, 16)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(4, 2, 10)),
})
wGrad.Rotation = 135
wGrad.Parent = W

-- glow behind window
local glow = Instance.new("Frame")
glow.Size = UDim2.new(0, 236, 0, FULL_H + 16)
glow.AnchorPoint = Vector2.new(0.5, 0.5)
glow.Position = UDim2.new(0, 20 + 110, 0.5, 0)
glow.BackgroundColor3 = Color3.fromRGB(220, 60, 160)
glow.BackgroundTransparency = 0.88
glow.BorderSizePixel = 0
glow.ZIndex = 0
glow.Parent = SG
Instance.new("UICorner", glow).CornerRadius = UDim.new(0, 18)

-- TITLE BAR
local TB = Instance.new("Frame")
TB.Size = UDim2.new(1, 0, 0, 46)
TB.BackgroundColor3 = Color3.fromRGB(12, 6, 24)
TB.BorderSizePixel = 0
TB.ZIndex = 2
TB.Parent = W
Instance.new("UICorner", TB).CornerRadius = UDim.new(0, 14)
local TBFix = Instance.new("Frame")
TBFix.Size = UDim2.new(1, 0, 0.5, 0)
TBFix.Position = UDim2.new(0, 0, 0.5, 0)
TBFix.BackgroundColor3 = Color3.fromRGB(12, 6, 24)
TBFix.BorderSizePixel = 0
TBFix.ZIndex = 2
TBFix.Parent = TB

-- animated shimmer
local shim = Instance.new("Frame")
shim.Size = UDim2.new(1, 0, 0, 2)
shim.Position = UDim2.new(0, 0, 1, -2)
shim.BorderSizePixel = 0
shim.ZIndex = 3
shim.Parent = TB
local shimGrad = Instance.new("UIGradient")
shimGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(0,0,0)),
    ColorSequenceKeypoint.new(0.35, Color3.fromRGB(200,60,140)),
    ColorSequenceKeypoint.new(0.65, Color3.fromRGB(255,140,220)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(0,0,0)),
})
shimGrad.Parent = shim
task.spawn(function()
    local t = 0
    while SG.Parent do t += 0.025; shimGrad.Offset = Vector2.new(math.sin(t)*0.8,0); task.wait(0.03) end
end)

-- icon
local iconBg = Instance.new("Frame")
iconBg.Size = UDim2.new(0, 30, 0, 30)
iconBg.Position = UDim2.new(0, 10, 0.5, -15)
iconBg.BackgroundColor3 = Color3.fromRGB(200, 60, 140)
iconBg.BackgroundTransparency = 0.5
iconBg.BorderSizePixel = 0
iconBg.ZIndex = 3
iconBg.Parent = TB
Instance.new("UICorner", iconBg).CornerRadius = UDim.new(0, 8)
local iconLbl = Instance.new("TextLabel")
iconLbl.Size = UDim2.new(1,0,1,0)
iconLbl.BackgroundTransparency = 1
iconLbl.Text = "⚡"
iconLbl.TextSize = 16
iconLbl.Font = Enum.Font.GothamBold
iconLbl.ZIndex = 4
iconLbl.Parent = iconBg

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1, -110, 0, 18)
titleLbl.Position = UDim2.new(0, 48, 0, 6)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "GOD MODE"
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 15
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.ZIndex = 3
titleLbl.Parent = TB
local tGrad = Instance.new("UIGradient")
tGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 100, 200)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1,   Color3.fromRGB(220, 60, 160)),
})
tGrad.Rotation = 90
tGrad.Parent = titleLbl

local subLbl = Instance.new("TextLabel")
subLbl.Size = UDim2.new(1, -110, 0, 13)
subLbl.Position = UDim2.new(0, 48, 0, 26)
subLbl.BackgroundTransparency = 1
subLbl.Text = "EXO HUB  •  Untouchable"
subLbl.Font = Enum.Font.Gotham
subLbl.TextSize = 9
subLbl.TextColor3 = Color3.fromRGB(160, 60, 120)
subLbl.TextXAlignment = Enum.TextXAlignment.Left
subLbl.ZIndex = 3
subLbl.Parent = TB

-- minimise btn
local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 24, 0, 24)
minBtn.Position = UDim2.new(1, -58, 0.5, -12)
minBtn.BackgroundColor3 = Color3.fromRGB(20, 10, 40)
minBtn.Text = "─"
minBtn.TextColor3 = Color3.fromRGB(200, 80, 160)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 12
minBtn.BorderSizePixel = 0
minBtn.ZIndex = 4
minBtn.Parent = TB
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)
Instance.new("UIStroke", minBtn).Color = Color3.fromRGB(140, 40, 100)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 24, 0, 24)
closeBtn.Position = UDim2.new(1, -30, 0.5, -12)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 60)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255,255,255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 11
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 4
closeBtn.Parent = TB
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

closeBtn.MouseButton1Click:Connect(function()
    removeAll()
    SG:Destroy()
end)

minBtn.MouseButton1Click:Connect(function()
    minimised = not minimised
    minBtn.Text = minimised and "+" or "─"
    TweenService:Create(W, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 220, 0, minimised and MINI_H or FULL_H)
    }):Play()
end)

-- ══════════════════════════════════════
--  TOGGLE MAKER
-- ══════════════════════════════════════
local function makeToggle(labelTxt, descTxt, iconTxt, yPos, stateKey)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -20, 0, 54)
    row.Position = UDim2.new(0, 10, 0, yPos)
    row.BackgroundColor3 = Color3.fromRGB(12, 7, 26)
    row.BorderSizePixel = 0
    row.ZIndex = 2
    row.Parent = W
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)
    local rs = Instance.new("UIStroke")
    rs.Color = Color3.fromRGB(100, 30, 80)
    rs.Thickness = 1
    rs.Parent = row

    -- icon
    local ic = Instance.new("TextLabel")
    ic.Size = UDim2.new(0, 32, 0, 32)
    ic.Position = UDim2.new(0, 8, 0.5, -16)
    ic.BackgroundColor3 = Color3.fromRGB(180, 50, 120)
    ic.BackgroundTransparency = 0.6
    ic.Text = iconTxt
    ic.TextSize = 16
    ic.Font = Enum.Font.GothamBold
    ic.BorderSizePixel = 0
    ic.ZIndex = 3
    ic.Parent = row
    Instance.new("UICorner", ic).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -90, 0, 20)
    lbl.Position = UDim2.new(0, 48, 0, 8)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelTxt
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextColor3 = Color3.fromRGB(240, 180, 220)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 3
    lbl.Parent = row

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -90, 0, 14)
    desc.Position = UDim2.new(0, 48, 0, 28)
    desc.BackgroundTransparency = 1
    desc.Text = descTxt
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 9
    desc.TextColor3 = Color3.fromRGB(140, 60, 100)
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.ZIndex = 3
    desc.Parent = row

    -- switch
    local sw = Instance.new("Frame")
    sw.Size = UDim2.new(0, 38, 0, 22)
    sw.AnchorPoint = Vector2.new(1, 0.5)
    sw.Position = UDim2.new(1, -8, 0.5, 0)
    sw.BackgroundColor3 = Color3.fromRGB(30, 12, 24)
    sw.BorderSizePixel = 0
    sw.ZIndex = 3
    sw.Parent = row
    Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)

    local ball = Instance.new("Frame")
    ball.Size = UDim2.new(0, 16, 0, 16)
    ball.AnchorPoint = Vector2.new(0.5, 0.5)
    ball.Position = UDim2.new(0.27, 0, 0.5, 0)
    ball.BackgroundColor3 = Color3.fromRGB(200, 150, 180)
    ball.BorderSizePixel = 0
    ball.ZIndex = 4
    ball.Parent = sw
    Instance.new("UICorner", ball).CornerRadius = UDim.new(1, 0)

    local clickArea = Instance.new("TextButton")
    clickArea.Size = UDim2.new(1, 0, 1, 0)
    clickArea.BackgroundTransparency = 1
    clickArea.Text = ""
    clickArea.ZIndex = 5
    clickArea.Parent = row

    local ti = TweenInfo.new(0.2, Enum.EasingStyle.Quart)
    clickArea.MouseButton1Click:Connect(function()
        state[stateKey] = not state[stateKey]
        local on = state[stateKey]
        TweenService:Create(sw, ti, {BackgroundColor3 = on and Color3.fromRGB(200,60,140) or Color3.fromRGB(30,12,24)}):Play()
        TweenService:Create(ball, ti, {Position = on and UDim2.new(0.75,0,0.5,0) or UDim2.new(0.27,0,0.5,0)}):Play()
        TweenService:Create(rs, ti, {Color = on and Color3.fromRGB(220,80,160) or Color3.fromRGB(100,30,80)}):Play()
        TweenService:Create(ic, ti, {BackgroundTransparency = on and 0.2 or 0.6}):Play()

        -- reapply everything cleanly
        clearConns()
        local char = getChar()
        if char then
            if state.godMode       then applyGodMode(char) end
            if state.antiRagdoll   then applyAntiRagdoll(char) end
            if state.antiKnockback then applyAntiKnockback(char) end
            if state.antiVoid      then applyAntiVoid(char) end
        end

        -- if god mode turned off restore death
        if stateKey == "godMode" and not on then
            local hum = getHum()
            if hum then
                pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
            end
            local ff = getChar() and getChar():FindFirstChildOfClass("ForceField")
            if ff then ff:Destroy() end
        end
    end)
end

-- BUILD TOGGLES
makeToggle("God Mode",       "Max health every frame",        "❤️",  54,  "godMode")
makeToggle("Anti Ragdoll",   "Never flop or get knocked down","🦴",  116, "antiRagdoll")
makeToggle("Anti Knockback", "Cancel all force & velocity",   "🛡️",  178, "antiKnockback")
makeToggle("Anti Void",      "Teleport back from void/fall",  "🌀",  240, "antiVoid")

-- watermark
local wm = Instance.new("TextLabel")
wm.Size = UDim2.new(1, -20, 0, 14)
wm.Position = UDim2.new(0, 10, 1, -18)
wm.BackgroundTransparency = 1
wm.Text = "discord.gg/6QzV9pTWs"
wm.Font = Enum.Font.Gotham
wm.TextSize = 10
wm.TextColor3 = Color3.fromRGB(80, 30, 60)
wm.TextXAlignment = Enum.TextXAlignment.Center
wm.ZIndex = 2
wm.Parent = W

-- ══════════════════════════════════════
--  PULSE ANIMATIONS
-- ══════════════════════════════════════
local t = 0
RunService.Heartbeat:Connect(function(dt)
    if not SG.Parent then return end
    t += dt
    local pulse  = (math.sin(t * 2.5) + 1) / 2
    local slow   = (math.sin(t * 1.0) + 1) / 2

    local anyOn = state.godMode or state.antiRagdoll or state.antiKnockback or state.antiVoid

    if anyOn then
        wStroke.Transparency = 0.05 * pulse
        wStroke.Thickness = 1.5 + pulse * 0.8
        glow.BackgroundTransparency = 0.78 + slow * 0.12
        -- cycle glow color between pink and purple
        glow.BackgroundColor3 = Color3.fromRGB(
            200 + slow * 40,
            40 + slow * 20,
            140 + slow * 60
        )
    else
        wStroke.Transparency = 0.3 + pulse * 0.3
        wStroke.Thickness = 1.5
        glow.BackgroundTransparency = 0.92
    end

    tGrad.Rotation = (t * 25) % 360
    shimGrad.Offset = Vector2.new(math.sin(t * 0.7) * 0.8, 0)
end)

-- ══════════════════════════════════════
--  OPEN ANIMATION
-- ══════════════════════════════════════
W.Position = UDim2.new(-0.5, 0, 0.5, -(FULL_H/2))
W.BackgroundTransparency = 1
glow.BackgroundTransparency = 1

TweenService:Create(W, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
    Position = UDim2.new(0, 20, 0.5, -(FULL_H/2)),
    BackgroundTransparency = 0,
}):Play()
task.delay(0.1, function()
    TweenService:Create(glow, TweenInfo.new(0.4), {BackgroundTransparency = 0.88}):Play()
end)

print("[EXO HUB] God Mode loaded | discord.gg/6QzV9pTWs")
