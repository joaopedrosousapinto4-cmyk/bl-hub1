-- v22: alterna entre o Painel CC Público e o CCPanel completo. sem loops de reabertura

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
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

local gui = Instance.new("ScreenGui")
gui.Name = "CCDiag_v22"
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
local closeBtn = makeBtn("Fechar tudo", 4, 136, 248, Color3.fromRGB(170, 40, 40))
local copyBtn = makeBtn("Copiar log", 4, 180, 248, Color3.fromRGB(60, 60, 60))

local lines = {}
local function addLine(s)
	table.insert(lines, s)
	if #lines > 20 then table.remove(lines, 1) end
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

-- acha os dois ScreenGuis
local fullSg = playerGui:FindFirstChild("CCPanel")
local pubSg
for _, sg in ipairs(playerGui:GetChildren()) do
	if sg:IsA("ScreenGui") and sg ~= fullSg then
		for _, d in ipairs(sg:GetDescendants()) do
			if d:IsA("TextLabel") and string.find(d.Text, "Público") then
				pubSg = sg
				break
			end
		end
	end
	if pubSg then break end
end

addLine("completo: " .. (fullSg and "ok" or "não achou"))
addLine("público: " .. (pubSg and pubSg.Name or "não achou"))

local function show(which)
	if fullSg then fullSg.Enabled = (which == "full") end
	if pubSg then pubSg.Enabled = (which == "pub") end
	if fullSg then fullSg.DisplayOrder = (which == "full") and 1000 or 1 end
	if pubSg then pubSg.DisplayOrder = (which == "pub") and 1000 or 1 end
	addLine("ativo: " .. which)
end

pubBtn.MouseButton1Click:Connect(function() show("pub") end)
fullBtn.MouseButton1Click:Connect(function() show("full") end)
closeBtn.MouseButton1Click:Connect(function()
	if fullSg then fullSg.Enabled = false end
	if pubSg then pubSg.Enabled = false end
	addLine("tudo fechado")
end)

notify("CC: use os botões pra alternar")
