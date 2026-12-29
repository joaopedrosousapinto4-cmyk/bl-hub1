-- Blue Lock Rivals | remote spy v2 (executor)
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local conns = {}
local function track(c) table.insert(conns, c) return c end

local MAX = 300
local SHOW = 40
local REFRESH = 1.0

local T = {
	bg = Color3.fromRGB(14, 14, 18),
	card = Color3.fromRGB(24, 24, 30),
	cardHover = Color3.fromRGB(31, 31, 39),
	stroke = Color3.fromRGB(44, 44, 54),
	accent = Color3.fromRGB(0, 132, 255),
	out = Color3.fromRGB(0, 170, 255),
	inc = Color3.fromRGB(80, 210, 130),
	text = Color3.fromRGB(236, 236, 244),
	sub = Color3.fromRGB(128, 128, 142),
	closeBg = Color3.fromRGB(42, 42, 52),
	danger = Color3.fromRGB(230, 70, 80),
	warn = Color3.fromRGB(230, 180, 70),
}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p) return new("UIStroke", { Color = T.stroke, Thickness = 1 }, p) end

-- ============ DADOS ============
local entries = {}
local paused = false
local dirty = true
local filter = ""
local hookState = "aguardando"

local function ser(v, depth)
	depth = depth or 0
	local t = typeof(v)
	if t == "string" then return string.format("%q", v) end
	if t == "Instance" then return v:GetFullName() end
	if t == "table" then
		if depth >= 2 then return "{...}" end
		local parts, n = {}, 0
		for k, val in pairs(v) do
			n += 1
			if n > 12 then table.insert(parts, "...") break end
			table.insert(parts, "[" .. ser(k, depth + 1) .. "]=" .. ser(val, depth + 1))
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	return tostring(v)
end

local function record(dir, remote, packed)
	if paused then return end
	local ok, err = pcall(function()
		local args = {}
		local n = packed.n or 0
		for i = 1, math.min(n, 10) do args[i] = ser(packed[i]) end
		if n > 10 then args[#args + 1] = "..." end
		local path = remote:GetFullName()
		local text = string.format("[%s] %s(%s)", dir, path, table.concat(args, ", "))
		table.insert(entries, { dir = dir, name = remote.Name, text = text })
		if #entries > MAX then table.remove(entries, 1) end
		dirty = true
	end)
	if not ok then warn("[SPY] erro ao registrar: " .. tostring(err)) end
end

-- ============ JANELA (criada antes de qualquer hook) ============
local gui = new("ScreenGui", {
	Name = "BLRSpy",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 1000,
}, (gethui and gethui()) or CoreGui)

local vp = camera.ViewportSize
local W = math.min(560, vp.X - 32)
local H = math.min(360, vp.Y - 32)
local PAD = 10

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
	Position = UDim2.new(0, 16, 0.5, 60),
	BackgroundColor3 = T.bg,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "SPY",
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

local header = new("Frame", {
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, main)

new("TextLabel", {
	Size = UDim2.new(1, -60, 1, 0),
	Position = UDim2.fromOffset(14, 0),
	BackgroundTransparency = 1,
	Text = "REMOTE SPY",
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = T.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 3,
}, header)

local closeBtn = new("TextButton", {
	Size = UDim2.fromOffset(26, 26),
	Position = UDim2.new(1, -36, 0, 5),
	BackgroundColor3 = T.closeBg,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = T.text,
	ZIndex = 10,
}, header)
corner(closeBtn, 8)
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

-- barra de status: mostra se o hook funcionou
local status = new("TextLabel", {
	Size = UDim2.new(1, -PAD * 2, 0, 14),
	Position = UDim2.fromOffset(PAD, 34),
	BackgroundTransparency = 1,
	Text = "hook: aguardando",
	Font = Enum.Font.Gotham,
	TextSize = 10,
	TextColor3 = T.sub,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 2,
}, main)

-- barra de ferramentas
local toolbar = new("Frame", {
	Position = UDim2.fromOffset(PAD, 50),
	Size = UDim2.new(1, -PAD * 2, 0, 28),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, main)
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, toolbar)

local filterBox = new("TextBox", {
	Size = UDim2.new(1, -(3 * 78 + 3 * 6), 1, 0),
	BackgroundColor3 = T.card,
	BorderSizePixel = 0,
	PlaceholderText = "filtrar por nome...",
	PlaceholderColor3 = T.sub,
	Text = "",
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextColor3 = T.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	ClearTextOnFocus = false,
	ZIndex = 2,
	LayoutOrder = 1,
}, toolbar)
corner(filterBox, 8)
new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, filterBox)

local function toolBtn(text, order, cb)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(78, 28),
		BackgroundColor3 = T.card,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = T.text,
		ZIndex = 2,
		LayoutOrder = order,
	}, toolbar)
	corner(b, 8)
	track(b.MouseEnter:Connect(function() b.BackgroundColor3 = T.cardHover end))
	track(b.MouseLeave:Connect(function() b.BackgroundColor3 = T.card end))
	track(b.MouseButton1Click:Connect(cb))
	return b
end

local pauseBtn
pauseBtn = toolBtn("Pausar", 2, function()
	paused = not paused
	pauseBtn.Text = paused and "Retomar" or "Pausar"
	pauseBtn.TextColor3 = paused and T.accent or T.text
end)

toolBtn("Limpar", 3, function()
	table.clear(entries)
	dirty = true
end)

local function copy(text)
	if setclipboard then
		setclipboard(text)
	else
		warn("[SPY] setclipboard não disponível no executor")
	end
end

local function filtered()
	local out = {}
	local f = filter:lower()
	for _, e in ipairs(entries) do
		if f == "" or e.name:lower():find(f, 1, true) then
			table.insert(out, e)
		end
	end
	return out
end

toolBtn("Copiar", 4, function()
	local lines = {}
	for _, e in ipairs(filtered()) do table.insert(lines, e.text) end
	copy(table.concat(lines, "\n"))
end)

track(filterBox:GetPropertyChangedSignal("Text"):Connect(function()
	filter = filterBox.Text
	dirty = true
end))

-- lista
local list = new("ScrollingFrame", {
	Position = UDim2.fromOffset(PAD, 84),
	Size = UDim2.new(1, -PAD * 2, 1, -92),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = T.accent,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	ZIndex = 2,
}, main)
new("UIListLayout", {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, list)

local counter = 0
local function addRow(e)
	counter += 1
	local r = new("TextButton", {
		Size = UDim2.new(1, -4, 0, 26),
		BackgroundColor3 = T.card,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = counter,
		ZIndex = 2,
	}, list)
	corner(r, 6)

	new("TextLabel", {
		Size = UDim2.fromOffset(40, 26),
		Position = UDim2.fromOffset(8, 0),
		BackgroundTransparency = 1,
		Text = e.dir,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = e.dir == "C>S" and T.out or T.inc,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
	}, r)

	new("TextLabel", {
		Size = UDim2.new(1, -60, 1, 0),
		Position = UDim2.fromOffset(50, 0),
		BackgroundTransparency = 1,
		Text = e.text,
		Font = Enum.Font.Code,
		TextSize = 11,
		TextColor3 = T.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 2,
	}, r)

	track(r.MouseEnter:Connect(function() r.BackgroundColor3 = T.cardHover end))
	track(r.MouseLeave:Connect(function() r.BackgroundColor3 = T.card end))
	track(r.MouseButton1Click:Connect(function()
		copy(e.text)
		TweenService:Create(r, TweenInfo.new(0.1), { BackgroundColor3 = T.accent }):Play()
		task.delay(0.2, function()
			if r.Parent then
				TweenService:Create(r, TweenInfo.new(0.2), { BackgroundColor3 = T.card }):Play()
			end
		end)
	end))
end

local function render()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	counter = 0
	local f = filtered()
	local start = math.max(1, #f - SHOW + 1)
	for i = start, #f do addRow(f[i]) end
	status.Text = string.format("hook: %s | registros: %d", hookState, #entries)
end

-- atualização limitada e só com a janela aberta
task.spawn(function()
	while true do
		task.wait(REFRESH)
		if main.Visible and dirty then
			dirty = false
			render()
		end
	end
end)

-- ============ HOOKS (protegidos) ============
local hookOk, hookErr = pcall(function()
	if not (hookmetamethod and getnamecallmethod) then
		error("hookmetamethod ou getnamecallmethod indisponível")
	end
	local wrap = newcclosure or function(f) return f end
	local old
	old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		local method = getnamecallmethod()
		if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance"
			and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then
			-- task.spawn: o registro não atrasa nem quebra a chamada original
			task.spawn(record, "C>S", self, table.pack(...))
		end
		return old(self, ...)
	end))
end)

if hookOk then
	hookState = "ok (envio)"
else
	hookState = "falhou"
	warn("[SPY] hook falhou: " .. tostring(hookErr))
end

-- recebimento: OnClientEvent
local watched = setmetatable({}, { __mode = "k" })
local function watch(r)
	if watched[r] then return end
	watched[r] = true
	track(r.OnClientEvent:Connect(function(...)
		record("S>C", r, table.pack(...))
	end))
end

for _, d in ipairs(game:GetDescendants()) do
	if d:IsA("RemoteEvent") then watch(d) end
end
track(game.DescendantAdded:Connect(function(d)
	if d:IsA("RemoteEvent") then watch(d) end
end))

track(UIS.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then
		setVisible(not main.Visible)
	end
end))

setVisible(true)
dirty = true
render()
