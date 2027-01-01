-- v20: conta handlers dos hitboxes do BG e loga cliques neles. leve pra mobile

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
gui.Name = "CCDiag_v20"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = getParent()

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 190)
frame.Position = UDim2.new(0, 10, 0.4, 0)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local logLabel = Instance.new("TextLabel")
logLabel.Size = UDim2.new(1, -8, 1, -44)
logLabel.Position = UDim2.new(0, 4, 0, 4)
logLabel.BackgroundTransparency = 1
logLabel.TextColor3 = Color3.fromRGB(80, 255, 140)
logLabel.TextSize = 11
logLabel.TextWrapped = true
logLabel.TextXAlignment = Enum.TextXAlignment.Left
logLabel.TextYAlignment = Enum.TextYAlignment.Top
logLabel.Text = ""
logLabel.Parent = frame

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(1, -8, 0, 30)
copyBtn.Position = UDim2.new(0, 4, 1, -34)
copyBtn.BackgroundColor3 = Color3.fromRGB(0, 120, 215)
copyBtn.BorderSizePixel = 0
copyBtn.TextColor3 = Color3.new(1, 1, 1)
copyBtn.TextSize = 14
copyBtn.Text = "Copiar log"
copyBtn.Parent = frame

local lines = {}
local function addLine(s)
	table.insert(lines, s)
	if #lines > 80 then table.remove(lines, 1) end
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

local function countConns(sig)
	if not getconnections then return "sem getconnections" end
	local ok, conns = pcall(getconnections, sig)
	if not ok then return "erro" end
	return tostring(#conns)
end

local sg = playerGui:FindFirstChild("CCPanel")
local bg = sg and sg:FindFirstChild("BG")
if not bg then
	addLine("BG não encontrado")
	return
end

for _, d in ipairs(bg:GetDescendants()) do
	if d.Name == "Hitbox" and d:IsA("TextButton") then
		local name = d.Parent and d.Parent.Name or "?"
		addLine(name .. " click=" .. countConns(d.MouseButton1Click) .. " act=" .. countConns(d.Activated))

		-- listener só de log, não altera o comportamento do jogo
		d.MouseButton1Click:Connect(function()
			addLine("[clique] " .. name)
		end)
		d.Activated:Connect(function()
			addLine("[ativado] " .. name)
		end)
	end
end

addLine("toque no Freecam e no Troll e veja o que aparece")
notify("listeners ligados nos hitboxes")
