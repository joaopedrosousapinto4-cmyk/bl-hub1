-- Blue Lock Rivals | painel v15 (executor)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")

local function log(...) print("[BLR]", ...) end
local function warnLog(...) warn("[BLR]", ...) end
log("iniciando")

local player = Players.LocalPlayer
repeat task.wait() until player and workspace.CurrentCamera
log("jogador e câmera ok")

local conns = {}
local function track(c) table.insert(conns, c) return c end

-- ============ REMOTES DO SERVIDOR ============
-- caminhos a partir de ReplicatedStorage, sem o prefixo "ReplicatedStorage."
-- "FILL_" = ainda não encontrado
local REMOTES = {
	flow = "Packages.Knit.Services.FlowService.RE.Activate",
	awaken = "Packages.Knit.Services.AwakeningService.RE.StartAwakening",
	secretAwaken = "FILL_SECRET_PATH",
	changeChar = "FILL_CHAR_PATH",
	giveUI = "FILL_GIVE_PATH",
}

local function resolve(path)
	local node = RS
	for part in string.gmatch(path, "[^%.]+") do
		node = node:FindFirstChild(part)
		if not node then return nil end
	end
	return node
end

local function fire(key)
	local path = REMOTES[key]
	if not path or string.find(path, "^FILL") then
		warnLog("remote '" .. key .. "' ainda não configurado")
		return
	end
	local r = resolve(path)
	if not r then
		warnLog("remote não encontrado: " .. path)
		return
	end
	local ok, err = pcall(function()
		if r:IsA("RemoteEvent") then
			r:FireServer()
		elseif r:IsA("RemoteFunction") then
			task.spawn(function() r:InvokeServer() end)
		end
	end)
	if ok then log("enviado: " .. key) else warnLog("erro ao enviar " .. key .. ": " .. tostring(err)) end
end

-- ============ ESTADO ============
local state = {
	speedOn = false, speed = 16,
	infStamina = false, noCooldown = false,
	freeCam = false, size = 1,
}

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

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p) return new("UIStroke", { Color = T.stroke, Thickness = 1 }, p) end

local function guiParent()
	if gethui then
		local ok, p = pcall(gethui)
		if ok and p then return p end
	end
	local ok, cg = pcall(function() return CoreGui end)
	if ok and cg then return cg end
	return player:WaitForChild("PlayerGui")
end

local toggleUI = function() end

-- ============ INTERFACE ============
local function build()
	local vp = workspace.CurrentCamera.ViewportSize
	local H = 236
	local W = math.min(720, vp.X - 32)
	local PAD, GAP = 12, 8
	local colW = math.floor((W - PAD * 2 - GAP * 2) / 3)

	local gui = new("ScreenGui", {
		Name = "BLRPanel",
		ResetOnSpawn = false,
		DisplayOrder = 999,
	}, guiParent())

	local main = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(W, H),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		BackgroundColor3 = T.bg,
		BorderSizePixel = 0,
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
	}, gui)
	corner(openBtn, 12)
	stroke(openBtn)

	local function setVisible(v)
		main.Visible = v
		openBtn.Visible = not v
	end
	openBtn.MouseButton1Click:Connect(function() setVisible(true) end)
	toggleUI = function() setVisible(not main.Visible) end

	-- cabeçalho
	local header = new("Frame", {
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundTransparency = 1,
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
		ZIndex = 5,
	}, header)
	corner(closeBtn, 8)
	stroke(closeBtn)
	track(closeBtn.MouseEnter:Connect(function() closeBtn.TextColor3 = T.danger end))
	track(closeBtn.MouseLeave:Connect(function() closeBtn.TextColor3 = T.text end))
	track(closeBtn.MouseButton1Click:Connect(function() setVisible(false) end))

	-- arrastar pelo cabeçalho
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

	-- colunas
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
		}, main)
		new("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, col)
		new("TextLabel", {
			Size = UDim2.new(1, -4, 0, 16),
			BackgroundTransparency = 1,
			Text = string.upper(name),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = T.sub,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = nxt(),
		}, col)
		return col
	end

	local ROW_H = 32

	local function row(parent, text, height)
		local r = new("Frame", {
			Size = UDim2.new(1, -4, 0, height or ROW_H),
			BackgroundColor3 = T.card,
			BorderSizePixel = 0,
			LayoutOrder = nxt(),
		}, parent)
		corner(r, 10)
		stroke(r)
		new("TextLabel", {
			Size = UDim2.new(1, -56, 0, ROW_H),
			Position = UDim2.fromOffset(12, 0),
			BackgroundTransparency = 1,
			Text = text,
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = T.text,
			TextXAlignment = Enum.TextXAlignment.Left,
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
		}, r)
		corner(sw, 9)

		local knob = new("Frame", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(2, 2),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
		}, sw)
		corner(knob, 7)

		local hit = new("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
		}, r)

		local ti = TweenInfo.new(0.18, Enum.EasingStyle.Quad)
		hit.MouseButton1Click:Connect(function()
			on = not on
			TweenService:Create(sw, ti, { BackgroundColor3 = on and T.accent or T.off }):Play()
			TweenService:Create(knob, ti, { Position = on and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2) }):Play()
			local ok, err = pcall(onChange, on)
			if not ok then warnLog("toggle '" .. text .. "': " .. tostring(err)) end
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
		}, r)

		local hit = new("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
		}, r)

		hit.MouseEnter:Connect(function() r.BackgroundColor3 = T.cardHover end)
		hit.MouseLeave:Connect(function() r.BackgroundColor3 = T.card end)
		hit.MouseButton1Click:Connect(function()
			TweenService:Create(r, TweenInfo.new(0.12), { BackgroundColor3 = T.accent }):Play()
			task.delay(0.15, function()
				if r.Parent then
					TweenService:Create(r, TweenInfo.new(0.2), { BackgroundColor3 = T.card }):Play()
				end
			end)
			local ok, err = pcall(cb)
			if not ok then warnLog("ação '" .. text .. "': " .. tostring(err)) end
		end)
	end

	-- slider com barra arrastável, botões - e + e passo fixo
	local function slider(parent, text, min, max, step, default, onChange)
		local r = new("Frame", {
			Size = UDim2.new(1, -4, 0, 50),
			BackgroundColor3 = T.card,
			BorderSizePixel = 0,
			LayoutOrder = nxt(),
		}, parent)
		corner(r, 10)
		stroke(r)

		local label = new("TextLabel", {
			Size = UDim2.new(1, -80, 0, 18),
			Position = UDim2.fromOffset(12, 6),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = T.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, r)

		local function smallBtn(text2, x)
			local b = new("TextButton", {
				Size = UDim2.fromOffset(22, 18),
				Position = UDim2.new(1, x, 0, 6),
				BackgroundColor3 = T.off,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = text2,
				Font = Enum.Font.GothamBold,
				TextSize = 13,
				TextColor3 = T.text,
			}, r)
			corner(b, 5)
			return b
		end

		local bar = new("Frame", {
			Position = UDim2.fromOffset(12, 34),
			Size = UDim2.new(1, -24, 0, 6),
			BackgroundColor3 = T.off,
			BorderSizePixel = 0,
		}, r)
		corner(bar, 3)

		local fill = new("Frame", {
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundColor3 = T.accent,
			BorderSizePixel = 0,
		}, bar)
		corner(fill, 3)

		local value = default

		local function setValue(v)
			v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
			value = v
			fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
			label.Text = text .. ": " .. v
			onChange(v)
		end

		smallBtn("-", -58).MouseButton1Click:Connect(function() setValue(value - step) end)
		smallBtn("+", -30).MouseButton1Click:Connect(function() setValue(value + step) end)

		local hit = new("TextButton", {
			Position = UDim2.fromOffset(12, 26),
			Size = UDim2.new(1, -24, 0, 22),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 2,
		}, r)

		local dragging = false
		local function fromX(x)
			if bar.AbsoluteSize.X <= 0 then return end
			local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			setValue(min + rel * (max - min))
		end
		hit.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				fromX(i.Position.X)
			end
		end)
		track(UIS.InputChanged:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				fromX(i.Position.X)
			end
		end))
		track(UIS.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))

		setValue(default)
	end

	-- COLUNA 1: JOGADOR
	local colJogador = column(1, "Jogador")
	toggle(colJogador, "Sem cooldown", function(on) state.noCooldown = on end)
	toggle(colJogador, "Estamina infinita", function(on) state.infStamina = on end)
	toggle(colJogador, "Ativar velocidade", function(on) state.speedOn = on end)
	slider(colJogador, "Velocidade", 16, 200, 5, 16, function(v) state.speed = v end)

	-- COLUNA 2: TAMANHO E CÂMERA
	local function setSize(v)
		state.size = math.clamp(math.floor(v * 10 + 0.5) / 10, 0.5, 2)
	end
	local colTamanho = column(2, "Tamanho e câmera")
	action(colTamanho, "Aumentar", function() setSize(state.size + 0.1) end)
	action(colTamanho, "Diminuir", function() setSize(state.size - 0.1) end)
	action(colTamanho, "Resetar tamanho", function() setSize(1) end)
	toggle(colTamanho, "Câmera livre", function(on) state.freeCam = on end)

	-- COLUNA 3: AÇÕES DO SERVIDOR
	local colServidor = column(3, "Ações do servidor")
	action(colServidor, "Fluxo máximo", function() fire("flow") end)
	action(colServidor, "Despertar", function() fire("awaken") end)
	action(colServidor, "Despertar secreto", function() fire("secretAwaken") end)
	action(colServidor, "Trocar personagem", function() fire("changeChar") end)
	action(colServidor, "Entregar painel", function() fire("giveUI") end)

	log("interface criada")
end

local ok, err = xpcall(build, debug.traceback)
if not ok then
	warnLog("erro na interface:\n" .. tostring(err))
	return
end

-- ============ UTIL ============
-- zera cooldown: booleanos viram false, números viram 0 (atributos e NumberValue/IntValue)
local function clearCooldowns(root)
	if not root then return end
	for name, val in pairs(root:GetAttributes()) do
		if string.find(string.lower(name), "cool", 1, true) then
			if type(val) == "boolean" and val then
				pcall(root.SetAttribute, root, name, false)
			elseif type(val) == "number" and val ~= 0 then
				pcall(root.SetAttribute, root, name, 0)
			end
		end
	end
	for _, d in ipairs(root:GetDescendants()) do
		if (d:IsA("NumberValue") or d:IsA("IntValue")) and string.find(string.lower(d.Name), "cool", 1, true) then
			d.Value = 0
		end
	end
end

-- escreve um número em atributos e valores cujo nome contém a palavra
local function setNumsContaining(root, word, value)
	if not root then return end
	for name, val in pairs(root:GetAttributes()) do
		if type(val) == "number" and string.find(string.lower(name), word, 1, true) then
			pcall(root.SetAttribute, root, name, value)
		end
	end
	for _, d in ipairs(root:GetDescendants()) do
		if (d:IsA("NumberValue") or d:IsA("IntValue")) and string.find(string.lower(d.Name), word, 1, true) then
			d.Value = value
		end
	end
end

local function findNum(word)
	local roots = {}
	if player.Character then table.insert(roots, player.Character) end
	local ls = player:FindFirstChild("leaderstats")
	if ls then table.insert(roots, ls) end
	table.insert(roots, player)
	for _, root in ipairs(roots) do
		for _, d in ipairs(root:GetDescendants()) do
			if (d:IsA("NumberValue") or d:IsA("IntValue")) and string.find(string.lower(d.Name), word, 1, true) then
				return d
			end
		end
	end
	return nil
end

-- ============ LOOP DE PERSONAGEM ============
local staminaMax
local loopT, cdT = 0, 0
local scaleWarned = false
local loopWarned = false

track(RunService.Heartbeat:Connect(function(dt)
	local okLoop, errLoop = pcall(function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		-- velocidade: WalkSpeed todo frame enquanto ligada
		if hum and state.speedOn and hum.WalkSpeed ~= state.speed then
			hum.WalkSpeed = state.speed
		end

		-- estamina infinita: mantém o maior valor visto
		if state.infStamina then
			local st = findNum("stamina")
			if st then
				if not staminaMax or st.Value > staminaMax then staminaMax = st.Value end
				if st.Value < staminaMax then st.Value = staminaMax end
			end
		else
			staminaMax = nil
		end

		-- cooldown: a cada 0.2s
		cdT += dt
		if state.noCooldown and cdT >= 0.2 then
			cdT = 0
			clearCooldowns(char)
			clearCooldowns(player)
			clearCooldowns(player:FindFirstChild("leaderstats"))
		end

		-- a cada 0.5s: velocidade (valores), tamanho
		loopT += dt
		if loopT < 0.5 then return end
		loopT = 0

		if state.speedOn then
			setNumsContaining(char, "speed", state.speed)
			setNumsContaining(player, "speed", state.speed)
			setNumsContaining(player:FindFirstChild("leaderstats"), "speed", state.speed)
		end

		if hum then
			local sc = hum:FindFirstChild("BodyHeightScale")
			if sc then
				for _, name in ipairs({ "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" }) do
					local v = hum:FindFirstChild(name)
					if v and v:IsA("NumberValue") and math.abs(v.Value - state.size) > 0.001 then
						v.Value = state.size
					end
				end
			elseif char and state.size ~= 1 then
				-- R6: não tem escala no Humanoid; tenta ScaleTo (só visual local)
				local ok2, err2 = pcall(function() char:ScaleTo(state.size) end)
				if not ok2 and not scaleWarned then
					scaleWarned = true
					warnLog("tamanho não aplicado neste rig: " .. tostring(err2))
				end
			end
		end
	end)
	if not okLoop and not loopWarned then
		loopWarned = true
		warnLog("loop: " .. tostring(errLoop))
	end
end))

-- ============ CÂMERA LIVRE ============
local yaw, pitch = 0, 0
local wasFree = false

track(RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end

	if not state.freeCam then
		if wasFree then
			cam.CameraType = Enum.CameraType.Custom
			wasFree = false
		end
		return
	end

	if not wasFree then
		local lv = cam.CFrame.LookVector
		yaw = math.atan2(-lv.X, -lv.Z)
		pitch = math.asin(lv.Y)
		cam.CameraType = Enum.CameraType.Scriptable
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

	local pos = cam.CFrame.Position
	if move.Magnitude > 0 then pos += move.Unit * 60 * dt end
	cam.CFrame = CFrame.new(pos) * rot
end))

-- ============ TECLA ============
track(UIS.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then
		toggleUI()
	end
end))

log("painel pronto (RightShift esconde/mostra)")
