-- Blue Lock Rivals | painel client-side (executor)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local THEME = {
	bg = Color3.fromRGB(16, 16, 20),
	section = Color3.fromRGB(26, 26, 32),
	btn = Color3.fromRGB(36, 36, 44),
	btnHover = Color3.fromRGB(46, 46, 56),
	on = Color3.fromRGB(0, 132, 255),
	text = Color3.fromRGB(235, 235, 242),
	sub = Color3.fromRGB(140, 140, 152),
}

local state = {
	speedOn = false, speed = 16,
	infStamina = false, noCooldown = false,
	freeCam = false, size = 1,
}

-- ============ GUI BASE ============
local gui = Instance.new("ScreenGui")
gui.Name = "BLRPanel"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or CoreGui

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(300, 480)
main.Position = UDim2.new(0, 30, 0.5, -240)
main.BackgroundColor3 = THEME.bg
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 44)
title.BackgroundTransparency = 1
title.Text = "BLUE LOCK RIVALS"
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextColor3 = THEME.text
title.Parent = main

-- arrastar pelo título
do
	local dragging, dragStart, startPos
	title.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, dragStart, startPos = true, i.Position, main.Position
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
			local d = i.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end)
end

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(10, 50)
list.Size = UDim2.new(1, -20, 1, -60)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 3
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = main

local layout = Instance.new("UIListLayout", list)
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder

-- ============ COMPONENTES ============
local order = 0
local function nextOrder() order += 1 return order end

local function header(text)
	local h = Instance.new("TextLabel")
	h.Size = UDim2.new(1, -4, 0, 20)
	h.BackgroundTransparency = 1
	h.Text = text:upper()
	h.Font = Enum.Font.GothamBold
	h.TextSize = 11
	h.TextColor3 = THEME.sub
	h.TextXAlignment = Enum.TextXAlignment.Left
	h.LayoutOrder = nextOrder()
	h.Parent = list
end

local function button(text, onClick, isToggle)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -4, 0, 38)
	b.BackgroundColor3 = THEME.btn
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Text = text
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 14
	b.TextColor3 = THEME.text
	b.LayoutOrder = nextOrder()
	b.Parent = list
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)

	local on = false
	b.MouseEnter:Connect(function()
		if not on then b.BackgroundColor3 = THEME.btnHover end
	end)
	b.MouseLeave:Connect(function()
		b.BackgroundColor3 = on and THEME.on or THEME.btn
	end)
	b.MouseButton1Click:Connect(function()
		if isToggle then
			on = not on
			b.BackgroundColor3 = on and THEME.on or THEME.btn
			onClick(on)
		else
			b.BackgroundColor3 = THEME.on
			task.delay(0.15, function() b.BackgroundColor3 = THEME.btn end)
			onClick()
		end
	end)
	return b
end

local function slider(min, max, default, onChange)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -4, 0, 46)
	frame.BackgroundColor3 = THEME.section
	frame.BorderSizePixel = 0
	frame.LayoutOrder = nextOrder()
	frame.Parent = list
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 0, 18)
	label.Position = UDim2.fromOffset(8, 4)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.TextColor3 = THEME.text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromOffset(8, 28)
	bar.Size = UDim2.new(1, -16, 0, 6)
	bar.BackgroundColor3 = THEME.btn
	bar.BorderSizePixel = 0
	bar.Parent = frame
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = THEME.on
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local dragging = false
	local function setFromX(x)
		local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local value = math.floor(min + rel * (max - min))
		fill.Size = UDim2.new(rel, 0, 1, 0)
		label.Text = "Velocidade: " .. value
		onChange(value)
	end

	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			setFromX(i.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
			setFromX(i.Position.X)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end)

	setFromX(bar.AbsolutePosition.X + bar.AbsoluteSize.X * ((default - min) / (max - min)))
end

-- ============ REMOTES ============
-- nomes reais vêm do SimpleSpy enquanto você faz a ação no jogo
local function fire(remoteName, ...)
	local r = RS:FindFirstChild(remoteName, true)
	if r and r:IsA("RemoteEvent") then
		r:FireServer(...)
	else
		warn("[BLR] remote não encontrado: " .. remoteName)
	end
end

-- ============ SEÇÕES ============
header("Jogador")
button("Sem cooldown", function(on) state.noCooldown = on end, true)
button("Estamina infinita", function(on) state.infStamina = on end, true)
slider(16, 200, 16, function(v) state.speed = v end)
button("Ativar velocidade", function(on) state.speedOn = on end, true)

header("Tamanho")
button("Aumentar", function()
	state.size = math.min(state.size + 0.1, 2)
end)
button("Diminuir", function()
	state.size = math.max(state.size - 0.1, 0.5)
end)
button("Resetar tamanho", function() state.size = 1 end)

header("Câmera")
button("Câmera livre", function(on) state.freeCam = on end, true)

header("Ações do servidor")
button("Fluxo máximo", function() fire("FILL_FLOW_REMOTE") end)     -- // FILL: nome do remote
button("Despertar", function() fire("FILL_AWAKEN_REMOTE") end)      -- // FILL: nome do remote
button("Despertar secreto", function() fire("FILL_SECRET_REMOTE") end) -- // FILL: nome do remote
button("Trocar personagem", function() fire("FILL_CHAR_REMOTE", "FILL_CHAR_NAME") end) -- // FILL
button("Entregar painel", function() fire("FILL_GIVE_REMOTE") end)  -- // FILL: precisa de lado servidor

-- ============ LOOP ============
local maxStamina
local function findValueContaining(word)
	local roots = { player.Character, player:FindFirstChild("leaderstats"), player }
	for _, root in ipairs(roots) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				if (d:IsA("NumberValue") or d:IsA("IntValue")) and d.Name:lower():find(word) then
					return d
				end
			end
		end
	end
end

local yaw, pitch = 0, 0
local function setCamType(t) camera.CameraType = t end

RunService.Heartbeat:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if hum then
		if state.speedOn then hum.WalkSpeed = state.speed end
		local h = hum:FindFirstChild("BodyHeightScale")
		if h then
			h.Value = state.size
			hum.BodyWidthScale.Value = state.size
			hum.BodyDepthScale.Value = state.size
			hum.HeadScale.Value = state.size
		end
	end

	if state.infStamina then
		local st = findValueContaining("stamina")
		if st then
			maxStamina = math.max(maxStamina or 0, st.Value)
			st.Value = maxStamina
		end
	end

	if state.noCooldown and char then
		for _, d in ipairs(char:GetDescendants()) do
			if (d:IsA("NumberValue") or d:IsA("IntValue")) and d.Name:lower():find("cooldown") then
				d.Value = 0
			end
		end
	end
end)

local wasFree = false
RunService.RenderStepped:Connect(function(dt)
	if not state.freeCam then
		if wasFree then setCamType(Enum.CameraType.Custom) wasFree = false end
		return
	end
	if not wasFree then
		local lv = camera.CFrame.LookVector
		yaw = math.atan2(-lv.X, -lv.Z)
		pitch = math.asin(lv.Y)
		setCamType(Enum.CameraType.Scriptable)
		wasFree = true
	end

	if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		local d = UIS:GetMouseDelta()
		yaw -= d.X * 0.003
		pitch = math.clamp(pitch - d.Y * 0.003, -1.4, 1.4)
	end

	local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local move = Vector3.zero
	if UIS:IsKeyDown(Enum.KeyCode.W) then move += rot.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.S) then move -= rot.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.D) then move += rot.RightVector end
	if UIS:IsKeyDown(Enum.KeyCode.A) then move -= rot.RightVector end
	if UIS:IsKeyDown(Enum.KeyCode.E) then move += Vector3.yAxis end
	if UIS:IsKeyDown(Enum.KeyCode.Q) then move -= Vector3.yAxis end

	local pos = camera.CFrame.Position
	if move.Magnitude > 0 then pos += move.Unit * 60 * dt end
	camera.CFrame = CFrame.new(pos) * rot
end)

-- RightShift esconde/mostra o painel
UIS.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then
		main.Visible = not main.Visible
	end
end)
