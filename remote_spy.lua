-- v27: troca Público/Completo (v24) + escuta passiva dos remotes (v26). fechar não desliga a caixinha. leve pra mobile

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function notify(msg)
	pcall(function()
		StarterGui:SetCore("SendNotification", {Title = "CC", Text = msg, Duration = 4})
	end)
end

local function getParent()
	local ok, core = pcall(function() return game:GetService("CoreGui") end)
	if ok and core then
		local test = Instance.new("ScreenGui")
		local okParent = pcall(function() test.Parent = core end)
		test:Destroy()
		if okParent then return core end
	end
	return playerGui
end

-- UI de controle
local gui = Instance.new("ScreenGui")
gui.Name = "CCDiag_v27"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = getParent()

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 220)
frame.Position = UDim2.new(0, 10, 0.4, 0)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local logLabel = Instance.new("TextLabel")
logLabel.Size = UDim2.new(1, -8, 0, 90)
logLabel.Position = UDim2.new(0, 4, 0, 4)
logLabel.BackgroundTransparency = 1
logLabel.TextColor3 = Color3.fromRGB(80, 255, 140)
logLabel.TextSize = 11
logLabel.TextWrapped = true
logLabel.TextXAlignment = Enum.TextXAlignment.Left
logLabel.TextYAlignment = Enum.TextYAlignment.Top
logLabel.Text = ""
logLabel.Parent = frame

local function makeBtn(text, x, y, w, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, 30)
	b.Position = UDim2.new(0, x, 0, y)
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextSize = 13
	b.Text = text
	b.Parent = frame
	return b
end

local pubBtn = makeBtn("Público", 4, 100, 120, Color3.fromRGB(0, 120, 215))
local fullBtn = makeBtn("Completo", 132, 100, 120, Color3.fromRGB(0, 120, 215))
local closeBtn = makeBtn("Fechar painel", 4, 136, 248, Color3.fromRGB(170, 40, 40))
local copyBtn = makeBtn("Copiar log", 4, 180, 248, Color3.fromRGB(60, 60, 60))

local lines = {}
local function addLine(s)
	table.insert(lines, s)
	if #lines > 25 then table.remove(lines, 1) end
	logLabel.Text = table.concat(lines, "\n")
end

copyBtn.MouseButton1Click:Connect(function()
	local full = table.concat(lines, "\n")
	local copied = false
	if setclipboard then copied = pcall(setclipboard, full) end
	if not copied and toclipboard then copied = pcall(toclipboard, full) end
	copyBtn.Text = copied and "Copiado!" or "falhou"
	task.delay(1.5, function() copyBtn.Text = "Copiar log" end)
end)

-- painel CC do jogo: frame CCPanel = público, frame BG = completo
local sg = playerGui:FindFirstChild("CCPanel")
if not sg or not sg:IsA("ScreenGui") then
	addLine("ScreenGui CCPanel não encontrado")
	return
end

local pubFrame = sg:FindFirstChild("CCPanel")
local fullFrame = sg:FindFirstChild("BG")
sg.Enabled = true
sg.DisplayOrder = 1000

local current = nil

local function show(which)
	current = which
	if pubFrame then pubFrame.Visible = (which == "pub") end
	if fullFrame then fullFrame.Visible = (which == "full") end
	addLine("ativo: " .. which)
	if pubFrame then addLine(" público Visible=" .. tostring(pubFrame.Visible) .. " Abs=" .. pubFrame.AbsoluteSize.X .. "," .. pubFrame.AbsoluteSize.Y) end
	if fullFrame then addLine(" completo Visible=" .. tostring(fullFrame.Visible) .. " Abs=" .. fullFrame.AbsoluteSize.X .. "," .. fullFrame.AbsoluteSize.Y) end
end

pubBtn.MouseButton1Click:Connect(function() show("pub") end)
fullBtn.MouseButton1Click:Connect(function() show("full") end)
closeBtn.MouseButton1Click:Connect(function()
	if pubFrame then pubFrame.Visible = false end
	if fullFrame then fullFrame.Visible = false end
	current = nil
	addLine("painel fechado. a caixinha continua aqui")
end)

-- escuta passiva: só loga o que o servidor manda, não dispara nada
local RemoteWatch = {
	PublicSecretAwakening = true, PublicInstantAwakening = true, FullFlow = true, SetFlow = true,
	SecretAwakening = true, InstantAwakening = true, SetSpeed = true, SetSize = true,
	SetStyle = true, ToggleCooldowns = true, ControlsInversed = true, ScreenBlind = true,
	Teleport = true, OpenPrivatePanel = true, ExecuteCommand = true,
	CmdrEvent = true, CmdrFunction = true,
}

local function short(v)
	local t = typeof(v)
	if t == "string" or t == "number" or t == "boolean" then return tostring(v) end
	if t == "Instance" then return v.ClassName .. ":" .. v.Name end
	return "<" .. t .. ">"
end

local watched = 0
for _, d in ipairs(RS:GetDescendants()) do
	if RemoteWatch[d.Name] and d:IsA("RemoteEvent") then
		watched += 1
		d.OnClientEvent:Connect(function(...)
			local parts = {}
			for i = 1, select("#", ...) do parts[i] = short((select(i, ...))) end
			addLine("[" .. d.Name .. "] " .. table.concat(parts, ", "))
		end)
	end
end

addLine("escutando " .. watched .. " remotes")
addLine("toque em Público ou Completo")
notify("CC v27: " .. watched .. " remotes escutados")
