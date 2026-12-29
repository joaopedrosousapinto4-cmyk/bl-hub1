-- Blue Lock Rivals | Lunyx Hub v2 (remotes reais)
-- Executar: loadstring(game:HttpGet("SUA_URL_RAW"))()

if getgenv and getgenv().LunyxBL then
    pcall(getgenv().LunyxBL)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local lp = Players.LocalPlayer

local CFG = {
    BallKeyword = "ball",            -- FILL: nome exato da bola se a heuristica falhar
    GoalKeywords = {"goal", "net"},  -- FILL: nomes exatos dos gols se necessario
    Power = 110,                     -- maximo visto no log
    ShotRange = 14,                  -- distancia da bola pra auto-chute
    ShotDelay = 0.35,
    DribbleDelay = 0.4,
    MagnetRange = 60,
    WalkSpeed = 50,
    JumpPower = 70,
}

local State = {
    AutoShoot = false, Magnet = false, Stamina = false, DribbleSpam = false,
    Speed = false, InfJump = false, Noclip = false, ESP = false,
}

local alive = true
local conns, highlights = {}, {}
local lastDribbleArgs = nil

-- ===== remotes =====
local function path(p)
    local cur = game
    for part in string.gmatch(p, "[^%.]+") do
        cur = cur and cur:FindFirstChild(part)
    end
    return cur
end

local BS = "ReplicatedStorage.Packages.Knit.Services.BallService.RE."
local Shoot = path(BS .. "Shoot")
local HasShot = path(BS .. "HasShot")
local SetHold = path(BS .. "SetIsHoldingShoot")
local Dribble = path(BS .. "Dribble")
local Stamina = path("ReplicatedStorage.Packages.Knit.Services.StaminaService.RE.DecreaseStamina")

-- ===== helpers =====
local function root() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end

local ballCache, lastScan = nil, 0
local function findBall()
    if ballCache and ballCache.Parent then return ballCache end
    if tick() - lastScan < 1 then return nil end
    lastScan = tick()
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("BasePart") and string.find(string.lower(d.Name), CFG.BallKeyword, 1, true) then
            local inChar = false
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl.Character and d:IsDescendantOf(pl.Character) then inChar = true break end
            end
            if not inChar then ballCache = d return d end
        end
    end
    return nil
end

local function findEnemyGoal()
    local r = root()
    if not r then return nil end
    local best, bestDist = nil, -1
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("BasePart") then
            local n = string.lower(d.Name)
            for _, k in ipairs(CFG.GoalKeywords) do
                if string.find(n, k, 1, true) then
                    local dist = (d.Position - r.Position).Magnitude
                    if dist > bestDist then best, bestDist = d, dist end
                    break
                end
            end
        end
    end
    return best -- gol mais distante de voce
end

local function shootAt(dir)
    if not (Shoot and SetHold and HasShot) then return end
    SetHold:FireServer(true)
    SetHold:FireServer(false)
    Shoot:FireServer(CFG.Power, nil, nil, dir.X, dir.Y, dir.Z)
    HasShot:FireServer(true)
end

local function goalDir(ball)
    local g = findEnemyGoal()
    if g and ball then return (g.Position - ball.Position).Unit end
    return workspace.CurrentCamera.CFrame.LookVector
end

local function touch(ball)
    local r = root()
    if r and firetouchinterest then
        pcall(function() firetouchinterest(ball, r, 0) firetouchinterest(ball, r, 1) end)
    end
end

-- ===== hook: stamina infinita + captura do Dribble =====
local hooked = false
if hookmetamethod and getnamecallmethod and newcclosure then
    local old
    old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if alive and not checkcaller() and getnamecallmethod() == "FireServer" and typeof(self) == "Instance" then
            if State.Stamina and self == Stamina then return end
            if self == Dribble then lastDribbleArgs = table.pack(...) end
        end
        return old(self, ...)
    end))
    hooked = true
end

-- ===== loops =====
local lastShot, lastDrib = 0, 0
conns[#conns + 1] = RunService.Heartbeat:Connect(function()
    local r, h = root(), hum()
    if not r then return end

    if State.Speed and h then
        h.WalkSpeed = CFG.WalkSpeed
        h.UseJumpPower = true
        h.JumpPower = CFG.JumpPower
    end

    if State.DribbleSpam and Dribble and lastDribbleArgs and tick() - lastDrib > CFG.DribbleDelay then
        lastDrib = tick()
        Dribble:FireServer(table.unpack(lastDribbleArgs, 1, lastDribbleArgs.n))
    end

    if not (State.Magnet or State.AutoShoot) then return end
    local ball = findBall()
    if not ball then return end
    local dist = (ball.Position - r.Position).Magnitude

    if State.Magnet and dist < CFG.MagnetRange then
        pcall(function()
            ball.CFrame = r.CFrame * CFrame.new(0, -2.5, -3.5)
            ball.AssemblyLinearVelocity = Vector3.zero
        end)
        touch(ball)
    end

    if State.AutoShoot and dist < CFG.ShotRange and tick() - lastShot > CFG.ShotDelay then
        lastShot = tick()
        shootAt(goalDir(ball))
    end
end)

conns[#conns + 1] = RunService.Stepped:Connect(function()
    if State.Noclip and lp.Character then
        for _, p in ipairs(lp.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
end)

conns[#conns + 1] = UIS.JumpRequest:Connect(function()
    if State.InfJump and hum() then hum():ChangeState(Enum.HumanoidStateType.Jumping) end
end)

conns[#conns + 1] = lp.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

-- ===== ESP =====
local function clearESP()
    for _, h in pairs(highlights) do pcall(function() h:Destroy() end) end
    highlights = {}
end

local function refreshESP()
    clearESP()
    if not State.ESP then return end
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= lp and pl.Character then
            local hl = Instance.new("Highlight")
            hl.FillTransparency = 0.6
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillColor = (pl.Team and lp.Team and pl.Team == lp.Team)
                and Color3.fromRGB(60, 200, 90) or Color3.fromRGB(230, 50, 50)
            hl.Adornee = pl.Character
            hl.Parent = pl.Character
            highlights[pl] = hl
        end
    end
end

task.spawn(function()
    while alive and task.wait(3) do
        if State.ESP then refreshESP() end
    end
end)

-- ===== GUI =====
local gui = Instance.new("ScreenGui")
gui.Name = "LunyxBL"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")

local frame = Instance.new("Frame", gui)
frame.Size = UDim2.fromOffset(200, 320)
frame.Position = UDim2.fromOffset(20, 70)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel", frame)
title.Size = UDim2.new(1, -36, 0, 28)
title.Position = UDim2.fromOffset(8, 0)
title.BackgroundTransparency = 1
title.Text = "Blue Lock v2 | Lunyx"
title.TextColor3 = Color3.fromRGB(120, 170, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left

local body = Instance.new("ScrollingFrame", frame)
body.Size = UDim2.new(1, 0, 1, -30)
body.Position = UDim2.fromOffset(0, 30)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 3
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.CanvasSize = UDim2.new()
local layout = Instance.new("UIListLayout", body)
layout.Padding = UDim.new(0, 4)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local mini = Instance.new("TextButton", frame)
mini.Size = UDim2.fromOffset(24, 24)
mini.Position = UDim2.new(1, -28, 0, 2)
mini.Text = "-"
mini.BackgroundColor3 = Color3.fromRGB(40, 40, 52)
mini.TextColor3 = Color3.new(1, 1, 1)
mini.Font = Enum.Font.GothamBold
Instance.new("UICorner", mini)
local open = true
mini.MouseButton1Click:Connect(function()
    open = not open
    body.Visible = open
    frame.Size = open and UDim2.fromOffset(200, 320) or UDim2.fromOffset(200, 28)
end)

local function styleBtn(b)
    b.Size = UDim2.new(1, -16, 0, 28)
    b.BackgroundColor3 = Color3.fromRGB(35, 35, 46)
    b.TextColor3 = Color3.fromRGB(220, 220, 230)
    b.Font = Enum.Font.Gotham
    b.TextSize = 13
    b.Parent = body
    Instance.new("UICorner", b)
end

local function toggle(label, key, onChange)
    local b = Instance.new("TextButton")
    styleBtn(b)
    b.Text = label .. ": OFF"
    b.MouseButton1Click:Connect(function()
        State[key] = not State[key]
        b.Text = label .. (State[key] and ": ON" or ": OFF")
        b.BackgroundColor3 = State[key] and Color3.fromRGB(40, 110, 70) or Color3.fromRGB(35, 35, 46)
        if onChange then onChange(State[key]) end
    end)
end

local function action(label, fn)
    local b = Instance.new("TextButton")
    styleBtn(b)
    b.Text = label
    b.BackgroundColor3 = Color3.fromRGB(45, 60, 100)
    b.MouseButton1Click:Connect(fn)
end

action("Chutar no gol (110)", function()
    local ball = findBall()
    shootAt(goalDir(ball))
end)
action("Chutar na mira (110)", function()
    shootAt(workspace.CurrentCamera.CFrame.LookVector)
end)
toggle("Auto Shoot", "AutoShoot")
toggle("Ball Magnet", "Magnet")
toggle("Stamina Inf" .. (hooked and "" or " (sem hook)"), "Stamina")
toggle("Dribble Spam", "DribbleSpam")
toggle("Speed/Jump", "Speed", function(on)
    if not on and hum() then hum().WalkSpeed = 16 hum().JumpPower = 50 end
end)
toggle("Inf Jump", "InfJump")
toggle("Noclip", "Noclip")
toggle("ESP", "ESP", function() refreshESP() end)

if getgenv then
    getgenv().LunyxBL = function()
        alive = false
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        clearESP()
        pcall(function() gui:Destroy() end)
    end
end
