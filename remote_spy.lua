-- Blue Lock Rivals | remote spy v3 (executor)
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

print("[SPY] iniciando")

local MAX = 200
local SHOW = 60
local entries = {}
local paused = false
local dirty = true
local filter = ""
local hookState = "aguardando"

local C = {
	bg = Color3.fromRGB(14, 14, 18),
	card = Color3.fromRGB(24, 24, 30),
	cardHover = Color3.fromRGB(34, 34, 42),
	stroke = Color3.fromRGB(44, 44, 54),
	accent = Color3.fromRGB(0, 132, 255),
	out = Color3.fromRGB(90, 180, 255),
	inc = Color3.fromRGB(90, 220, 140),
	text = Color3.fromRGB(236, 236, 244),
	sub = Color3.fromRGB(128, 128, 142),
	btn = Color3.fromRGB(42, 42, 52),
}

local function getParent()
	local ok, p = pcall(function() return gethui() end)
	if ok and p then return p end
	ok, p = pcall(function() return CoreGui end)
	if ok and p then return p end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function ser(v)
	local t = typeof(v)
	if t == "string" then return '"' .. v .. '"' end
	if t == "Instance" then return v:GetFullName() end
	if t == "table" then return "{tabela}" end
	return tostring(v)
end

local function copy(text)
	if setclipboard then
		setclipboard(text)
	else
		warn("[SPY] setclipboard indisponível")
	end
end

local function record(dir, remote, args)
	if paused then return end
	local ok, err = pcall(function()
		local parts = {}
		for i = 1, math.min(args.n or 0, 8) do
			parts[i] = ser(args[i])
		end
		local text = string.format("[%s] %s(%s)", dir, remote:GetFullName(), table.concat(parts, ", "))
		table.insert(entries, { dir = dir, name = remote.Name, text = text })
		if #entries > MAX then table.remove(entries, 1) end
		dirty = true
	end)
	if not ok then warn("[SPY] erro: " .. tostring(err)) end
end

-- ============ JANELA ============
local gui = mk("ScreenGui", {
	Name = "BLRSpy",
	ResetOnSpawn = false,
	DisplayOrder = 1000,
}, getParent())

local main = mk("Frame", {
	Size = UDim2.fromOffset(520, 340),
	Position = UDim2.fromOffset(40, 120),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	Active = true,
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 12) }, main)
mk("UIStroke", { Color = C.stroke, Thickness = 1 }, main)

local openBtn = mk("TextButton", {
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.fromOffset(16, 200),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	Text = "SPY",
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextColor3 = C.accent,
	Visible = false,
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 12) }, openBtn)

local function setVisible(v)
	main.Visible = v
	openBtn.Visible = not v
end
openBtn.MouseButton1Click:Connect(function() setVisible(true) end)

-- cabeçalho (arrastar + fechar)
local header = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundTransparency = 1,
}, main)

mk("TextLabel", {
	Size = UDim2.new(1, -60, 1, 0),
	Position = UDim2.fromOffset(14, 0),
	BackgroundTransparency = 1,
	Text = "REMOTE SPY",
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local closeBtn = mk("TextButton", {
	Size = UDim2.fromOffset(26, 26),
	Position = UDim2.new(1, -36, 0, 5),
	BackgroundColor3 = C.btn,
	BorderSizePixel = 0,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextColor3 = C.text,
}, header)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, closeBtn)
closeBtn.MouseButton1Click:Connect(function() setVisible(false) end)

do
	local dragging, dragStart, startPos
	header.InputBegan:Connect(function(i)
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

-- status
local status = mk("TextLabel", {
	Size = UDim2.new(1, -20, 0, 14),
	Position = UDim2.fromOffset(10, 36),
	BackgroundTransparency = 1,
	Text = "hook: aguardando",
	Font = Enum.Font.Gotham,
	TextSize = 10,
	TextColor3 = C.sub,
	TextXAlignment = Enum.TextXAlignment.Left,
}, main)

-- barra de ferramentas
local filterBox = mk("TextBox", {
	Position = UDim2.fromOffset(10, 56),
	Size = UDim2.fromOffset(230, 26),
	BackgroundColor3 = C.card,
	BorderSizePixel = 0,
	PlaceholderText = "filtrar por nome...",
	PlaceholderColor3 = C.sub,
	Text = "",
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	ClearTextOnFocus = false,
}, main)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, filterBox)
mk("UIPadding", { PaddingLeft = UDim.new(0, 8) }, filterBox)

local function toolBtn(text, x, cb)
	local b = mk("TextButton", {
		Position = UDim2.fromOffset(x, 56),
		Size = UDim2.fromOffset(72, 26),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = C.text,
	}, main)
	mk("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	b.MouseButton1Click:Connect(function() cb(b) end)
	return b
end

toolBtn("Pausar", 250, function(b)
	paused = not paused
	b.Text = paused and "Retomar" or "Pausar"
	b.TextColor3 = paused and C.accent or C.text
end)

toolBtn("Limpar", 328, function()
	table.clear(entries)
	dirty = true
end)

toolBtn("Copiar", 406, function()
	local lines = {}
	local lf = filter:lower()
	for _, e in ipairs(entries) do
		if lf == "" or e.name:lower():find(lf, 1, true) then
			table.insert(lines, e.text)
		end
	end
	copy(table.concat(lines, "\n"))
end)

filterBox:GetPropertyChangedSignal("Text"):Connect(function()
	filter = filterBox.Text
	dirty = true
end)

-- lista
local list = mk("ScrollingFrame", {
	Position = UDim2.fromOffset(10, 90),
	Size = UDim2.new(1, -20, 1, -100),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.accent,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(0, 0, 0, 0),
}, main)
mk("UIListLayout", {
	Padding = UDim.new(0, 3),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, list)

local function render()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end

	local f = {}
	local lf = filter:lower()
	for _, e in ipairs(entries) do
		if lf == "" or e.name:lower():find(lf, 1, true) then
			table.insert(f, e)
		end
	end

	local start = math.max(1, #f - SHOW + 1)
	local order = 0
	for i = start, #f do
		local e = f[i]
		order += 1
		local b = mk("TextButton", {
			Size = UDim2.new(1, -4, 0, 22),
			BackgroundColor3 = C.card,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = order,
		}, list)
		mk("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
		mk("TextLabel", {
			Size = UDim2.new(1, -12, 1, 0),
			Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1,
			Text = "[" .. e.dir .. "] " .. e.text,
			Font = Enum.Font.Code,
			TextSize = 11,
			TextColor3 = e.dir == "C>S" and C.out or C.inc,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, b)
		b.MouseButton1Click:Connect(function() copy(e.text) end)
	end

	status.Text = string.format("hook: %s | registros: %d | mostrando: %d", hookState, #entries, #f - start + 1)
	list.CanvasPosition = Vector2.new(0, math.huge)
end

-- atualização a cada 1s, só se houver mudança e a janela estiver aberta
task.spawn(function()
	while gui.Parent do
		task.wait(1)
		if dirty and main.Visible then
			dirty = false
			local ok, err = pcall(render)
			if not ok then warn("[SPY] render: " .. tostring(err)) end
		end
	end
end)

-- ============ ENVIO (hook) ============
local hooked, hookErr = pcall(function()
	if not hookmetamethod or not getnamecallmethod then
		error("hookmetamethod/getnamecallmethod indisponíveis")
	end
	local wrap = newcclosure or function(f) return f end
	local old
	old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		local m = getnamecallmethod()
		if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance"
			and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then
			record("C>S", self, table.pack(...))
		end
		return old(self, ...)
	end))
end)

if hooked then
	hookState = "ok"
	print("[SPY] hook de envio ativo")
else
	hookState = "falhou"
	warn("[SPY] hook falhou: " .. tostring(hookErr))
end

-- ============ RECEBIMENTO (OnClientEvent) ============
local watched = {}
local function watch(r)
	if watched[r] then return end
	watched[r] = true
	pcall(function()
		r.OnClientEvent:Connect(function(...)
			record("S>C", r, table.pack(...))
		end)
	end)
end

for _, d in ipairs(game:GetDescendants()) do
	if d:IsA("RemoteEvent") then watch(d) end
end
game.DescendantAdded:Connect(function(d)
	if d:IsA("RemoteEvent") then watch(d) end
end)

UIS.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then
		setVisible(not main.Visible)
	end
end)

dirty = true
pcall(render)
print("[SPY] pronto. RightShift esconde/mostra.")
