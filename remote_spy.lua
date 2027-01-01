-- teste direto dos RemoteFunctions do CCPanelService
-- cola no executor com o jogo aberto

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

local rf = RS.Packages.Knit.Services.CCPanelService.RF

-- ===== UI =====
local ui = Instance.new("ScreenGui")
ui.Name = "CC_Invoke"
ui.ResetOnSpawn = false
ui.DisplayOrder = 999999
ui.Parent = pg

local win = Instance.new("Frame")
win.Size = UDim2.fromOffset(300, 300)
win.Position = UDim2.new(0, 10, 0.5, -150)
win.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
win.Active = true
win.Draggable = true
win.Parent = ui

local function mkBtn(text, x, y, w)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, w, 0, 28)
    b.Position = UDim2.new(0, x, 0, y)
    b.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.Text = text
    b.Parent = win
    return b
end

local names = {"PublicInstantAwakening", "PublicSecretAwakening", "FullFlow"}
local box = Instance.new("TextBox")
box.Size = UDim2.new(1, -12, 1, -130)
box.Position = UDim2.new(0, 6, 0, 124)
box.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
box.TextColor3 = Color3.fromRGB(200, 255, 200)
box.Font = Enum.Font.Code
box.TextSize = 11
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.MultiLine = true
box.TextWrapped = true
box.ClearTextOnFocus = false
box.Text = ""
box.Parent = win

local function log(s)
    box.Text = box.Text .. s .. "\n"
end

-- ===== botões dos remotes =====
for i, name in ipairs(names) do
    local b = mkBtn(name, 6, 6 + (i - 1) * 32, 288)
    b.MouseButton1Click:Connect(function()
        local remote = rf:FindFirstChild(name)
        if not remote then
            log(name .. ": não achado")
            return
        end
        task.spawn(function()
            local ok, res = pcall(function()
                return remote:InvokeServer()
            end)
            log("[" .. name .. "] ok=" .. tostring(ok) .. " -> " .. typeof(res) .. ": " .. tostring(res))
        end)
    end)
end

-- ===== copiar (mobile, sem Ctrl+A) =====
local btnCopy = mkBtn("Copiar saída", 6, 102, 288)
btnCopy.MouseButton1Click:Connect(function()
    local ok = pcall(setclipboard, box.Text)
    btnCopy.Text = ok and "Copiado!" or "Falhou"
    task.delay(1.5, function() btnCopy.Text = "Copiar saída" end)
end)

log("pronto. toca nos botões e depois em Copiar saída.")
