-- Blue Lock Rivals | painel v10 (executor)
print("[BLR] iniciando")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

repeat task.wait() until workspace.CurrentCamera and Players.LocalPlayer
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
print("[BLR] câmera ok")

local conns = {}
local alive = true

local function track(c) table.insert(conns, c) return c end

-- ============ REMOTES DO SERVIDOR ============
-- caminhos a partir de ReplicatedStorage (copiados do remote spy, sem "ReplicatedStorage.")
-- "FILL_" = ainda não encontrado; a ação só avisa no output
local REMOTES = {
	flow = { path = "Packages.Knit.Services.FlowService.RE.Activate" },
	awaken = { path = "Packages.Knit.Services.AwakeningService.RE.StartAwakening" },
	secretAwaken = { path = "FILL_SECRET_PATH" },
	changeChar = { path = "FILL_CHAR_PATH" },
	giveUI = { path = "FILL_GIVE_PATH" },
}

-- painel admin: só funciona onde o servidor libera admin (ex.: servidor privado)
local ADMIN_PATH = "Packages.Knit.Services.CustomServerService.RF"
local USE_ADMIN = false -- true só no servidor privado

local function resolve(path)
	local node = RS
	for part in path:gmatch("[^%.]+") do
		node = node:FindFirstChild(part)
		if not node then return nil end
	end
	return node
end

local function adminExec(cmd, target)
	local rf = resolve(ADMIN_PATH)
	if rf and rf:IsA("RemoteFunction") then
		task.spawn(function() rf:InvokeServer(cmd, target) end)
	else
		warn("[BLR] CustomServerService não encontrado")
	end
end

local function fire(key, ...)
	local cfg = REMOTES[key]
	if not cfg or cfg.path:find("^FILL") then
		warn("[BLR] remote '" .. key .. "' ainda não configurado")
		return
	end
	local r = resolve(cfg.path)
	if not r then
		warn("[BLR] remote não encontrado: " .. cfg.path)
	elseif r:IsA("RemoteEvent") then
		r:FireServer(...)
	elseif r:IsA("RemoteFunction") then
		task.spawn(function() r:InvokeServer(...) end)
	end
end

local T = {
	bg = Color3.fromRGB(14, 14, 18),
	card = Color3.fromRGB(24, 24, 30),
	cardHover = Color3.fromRGB(31, 31, 39),
	stroke = Color3.fromRGB(44, 44, 54),
	accent = Color3.fromRGB(0, 132, 255),
	off = Color3.fromRGB(52, 52, 64),
	text = Color3.fromRGB(236, 236, 244),
	sub = Color3.fromRGB(128, 128, 142),
	danger = Color3.fromRGB(230, 70, 80),
	closeBg = Color3.fromRGB(42, 42, 52),
}

local state = {
	speedOn = false, speed = 16,
	infStamina = false, noCooldown = false,
	freeCam = false, size = 1,
}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p) return new("UIStroke", { Color = T.stroke, Thickness = 1 }, p) end

-- ============ JANELA ============
local gui = new("ScreenGui", {
	Name = "BLRPanel",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
}, (gethui and gethui()) or CoreGui)

local vp = camera.ViewportSize
local H = 236
local W = math.min(720, vp.X - 32)
local PAD, GAP = 12, 8
local colW = math.floor((W - PAD * 2 - GAP * 2) / 3)

local main = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(W, H),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	BackgroundColor3 = T.bg,
	BorderSizePixel = 0,
	ZIndex = 2,
}, gui)
corner(main, 14)
stroke(main)

local openBtn = new("TextButton", {
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.new(0, 16, 0.5, -22),
	BackgroundColor3 = T.bg,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "BLR",
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextColor3 = T.accent,
	Visible = false,
	ZIndex = 2,
}, gui)
corner(openBtn, 12)
stroke(openBtn)

local function setVisible(v)
	main.Visible = v
	openBtn.Visible = not v
end
track(openBtn.MouseButton1Click:Connect(function() setVisible(true) end))

-- ============ CABEÇALHO ============
local header = new("Frame", {
	Size = UDim2.new(1, 0, 0, 42),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, main)

new("TextLabel", {
	Size = UDim2.new(1, -64, 0, 20),
	Position = UDim2.fromOffset(16, 5),
	BackgroundTransparency = 1,
	Text = "BLUE LOCK RIVALS",
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = T.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 3,
}, header)

new("TextLabel", {
	Size = UDim2.new(1, -64, 0, 14),
	Position = UDim2.fromOffset(16, 23),
	BackgroundTransparency = 1,
	Text = "painel",
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextColor3 = T.sub,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 3,
}, header)

local closeBtn = new("TextButton", {
	Size = UDim2.fromOffset(30, 30),
	Position = UDim2.new(1, -42, 0, 6),
	BackgroundColor3 = T.closeBg,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextColor3 = T.text,
	ZIndex = 10,
}, header)
corner(closeBtn, 8)
stroke(closeBtn)
track(closeBtn.MouseEnter:Connect(function() closeBtn.TextColor3 = T.danger end))
track(closeBtn.MouseLeave:Connect(function() closeBtn.TextColor3 = T.text end))
track(closeBtn.MouseButton1Click:Connect(function() setVisible(false) end))

do
	local dragging, dragStart, startPos
	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, dragStart, startPos = true, i.Position, main.Position
		end
	end)
	track(UIS.InputChanged:Connect(function(i)
		if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
			local d = i.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	track(UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end))
end

-- ============ COLUNAS ============
local order = 0
local function nxt() order += 1 return order end

local function column(i, name)
	local col = new("ScrollingFrame", {
		Position = UDim2.fromOffset(PAD + (i - 1) * (colW + GAP), 46),
		Size = UDim2.fromOffset(colW, H - 54),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = T.accent,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ZIndex = 2,
	}, main)
	new("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, col)
	new("TextLabel", {
		Size = UDim2.new(1, -4, 0, 16),
		BackgroundTransparency = 1,
		Text = name:upper(),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = T.sub,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = nxt(),
		ZIndex = 2,
	}, col)
	return col
end

-- ============ COMPONENTES ============
local ROW_H = 32

local function row(parent, text)
	local r = new("Frame", {
		Size = UDim2.new(1, -4, 0, ROW_H),
		BackgroundColor3 = T.card,
		BorderSizePixel = 0,
		LayoutOrder = nxt(),
		ZIndex = 2,
	}, parent)
	corner(r, 10)
	stroke(r)
	new("TextLabel", {
		Size = UDim2.new(1, -56, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = T.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
	}, r)
	return r
end

local function toggle(parent, text, onChange)
	local on = false
	local r = row(parent, text)

	local sw = new("Frame", {
		Size = UDim2.fromOffset(36, 18),
		Position = UDim2.new(1, -46, 0.5, -9),
		BackgroundColor3 = T.off,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, r)
	corner(sw, 9)

	local knob = new("Frame", {
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.fromOffset(2, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 2,
	}, sw)
	corner(knob, 7)

	local btn = new("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
	}, r)

	local ti = TweenInfo.new(0.18, Enum.EasingStyle.Quad)
	btn.MouseButton1Click:Connect(function()
		on = not on
		TweenService:Create(sw, ti, { BackgroundColor3 = on and T.accent or T.off }):Play()
		TweenService:Create(knob, ti, { Position = on and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2) }):Play()
		onChange(on)
	end)
end

local function action(parent, text, cb)
	local r = row(parent, text)
	new("TextLabel", {
		Size = UDim2.fromOffset(18, ROW_H),
		Position = UDim2.new(1, -26, 0, 0),
		BackgroundTransparency = 1,
		Text = "›",
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextColor3 = T.accent,
		ZIndex = 2,
	}, r)

	local btn = new("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 3,
	}, r)

	btn.MouseEnter:Connect(function() r.BackgroundColor3 = T.cardHover end)
	btn.MouseLeave:Connect(function() r.BackgroundColor3 = T.card end)
	btn.MouseButton1Click:Connect(function()
		TweenService:Create(r, TweenInfo.new(0.12), { BackgroundColor3 = T.accent }):Play()
		task.delay(0.15, function()
			if r.Parent then
				TweenService:Create(r, TweenInfo.new(0.2), { BackgroundColor3 = T.card }):Play()
			end
		end)
		cb()
	end)
end

local function slider(parent, text, min, max, default, onChange)
	local r = new("Frame", {
		Size = UDim2.new(1, -4, 0, 46),
		BackgroundColor3 = T.card,
		BorderSizePixel = 0,
		LayoutOrder = nxt(),
		ZIndex = 2,
	}, parent)
	corner(r, 10)
	stroke(r)

	local label = new("TextLabel", {
		Size = UDim2.new(1, -24, 0, 18),
		Position = UDim2.fromOffset(12, 6),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = T.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
	}, r)

	local bar = new("Frame", {
		Position = UDim2.fromOffset(12, 30),
		Size = UDim2.new(1, -24, 0, 6),
		BackgroundColor3 = T.off,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, r)
	corner(bar, 3)

	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = T.accent,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, bar)
	corner(fill, 3)

	local function apply(rel)
		local v = math.floor(min + rel * (max - min))
		fill.Size = UDim2.new(rel, 0, 1, 0)
		label.Text = text .. ": " .. v
		onChange(v)
	end

	local dragging = false
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			apply(math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
		end
	end)
	track(UIS.InputChanged:Connect(function(i)
		if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
			apply(math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
		end
	end))
	track(UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end))

	apply((default - min) / (max - min))
end

-- ============ COLUNA 1: JOGADOR ============
local colJogador = column(1, "Jogador")
toggle(colJogador, "Sem cooldown", function(on) state.noCooldown = on end)
toggle(colJogador, "Estamina infinita", function(on) state.infStamina = on end)
toggle(colJogador, "Ativar velocidade", function(on) state.speedOn = on end)
slider(colJogador, "Velocidade", 16, 200, 16, function(v) state.speed = v end)

-- ============ COLUNA 2: TAMANHO E CÂMERA ============
local colTamanho = column(2, "Tamanho e câmera")
action(colTamanho, "Aumentar", function() state.size = math.min(state.size + 0.1, 2) end)
action(colTamanho, "Diminuir", function() state.size = math.max(state.size - 0.1, 0.5) end)
action(colTamanho, "Resetar tamanho", function() state.size = 1 end)
toggle(colTamanho, "Câmera livre", function(on) state.freeCam = on end)

-- ============ COLUNA 3: AÇÕES DO SERVIDOR ============
local colServidor = column(3, "Ações do servidor")
action(colServidor, "Fluxo máximo", function()
	if USE_ADMIN then adminExec("MaxFlow", player) else fire("flow") end
end)
action(colServidor, "Despertar", function()
	if USE_ADMIN then adminExec("Awaken", player) else fire("awaken") end
end)
action(colServidor, "Despertar secreto", function() fire("secretAwaken") end)
action(colServidor, "Trocar personagem", function() fire("changeChar") end)
action(colServidor, "Entregar painel", function() fire("giveUI") end)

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
local wasFree = false

track(RunService.Heartbeat:Connect(function()
	if not alive then return end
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
end))

track(RunService.RenderStepped:Connect(function(dt)
	if not alive then return end
	if not state.freeCam then
		if wasFree then
			camera.CameraType = Enum.CameraType.Custom
			wasFree = false
		end
		return
	end
	if not wasFree then
		local lv = camera.CFrame.LookVector
		yaw = math.atan2(-lv.X, -lv.Z)
		pitch = math.asin(lv.Y)
		camera.CameraType = Enum.CameraType.Scriptable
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
end))

-- RightShift esconde/mostra
track(UIS.InputBegan:Connect(function(i, gp)
	if not alive then return end
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then
		setVisible(not main.Visible)
	end
end))

print("[BLR] painel pronto")
