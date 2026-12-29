-- Probe: chama os remotes capturados, lista candidatos a tester/CC e gera relatório copiável
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Services = RS:WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services")

local out = {}
local function log(...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[i] = tostring(select(i, ...))
    end
    local line = table.concat(parts, " ")
    table.insert(out, line)
    print(line)
end

local function dump(v, depth)
    depth = depth or 0
    if type(v) ~= "table" then return tostring(v) end
    if depth > 3 then return "{...}" end
    local parts = {}
    for k, val in pairs(v) do
        table.insert(parts, tostring(k) .. "=" .. dump(val, depth + 1))
    end
    return "{" .. table.concat(parts, ", ") .. "}"
end

local function probe(label, fn)
    local ok, res = pcall(fn)
    if ok then
        local s = dump(res)
        if #s > 2000 then s = s:sub(1, 2000) .. "...[cortado]" end
        log("[OK]", label, s)
    else
        log("[ERR]", label, tostring(res))
    end
end

log("=== Probe CC ===")
log("Jogo:", game.Name, "PlaceId:", game.PlaceId)
log("")

probe("GetEpochTimeRemaining", function()
    return Services.AdRewardsService.RF.GetEpochTimeRemaining:InvokeServer()
end)
probe("GetRewardList", function()
    return RS:WaitForChild("AdRewardEvents"):WaitForChild("GetRewardList"):InvokeServer()
end)
probe("GetPlacementState", function()
    return Services.AdRewardsService.RF.GetPlacementState:InvokeServer(689601838035453, 1)
end)
probe("GetCurrentBoard", function()
    return Services.LeaderboardService.RF.GetCurrentBoard:InvokeServer("Goals", "Lifetime")
end)

log("")
log("--- candidatos tester/CC (ReplicatedStorage) ---")
local found = 0
for _, d in ipairs(RS:GetDescendants()) do
    if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
        local n = string.lower(d.Name)
        if string.find(n, "test") or string.find(n, "cc") then
            found += 1
            log(d.ClassName, d:GetFullName())
        end
    end
end
log("total candidatos:", found)

local report = table.concat(out, "\n")

-- Copia direto se o executor suportar
local copied = false
if setclipboard then
    local ok = pcall(setclipboard, report)
    copied = ok
end
log("")
log(copied and "Relatório copiado para a área de transferência." or "setclipboard indisponível: copie pela caixa na tela.")

-- Caixa copiável na tela (clique, Ctrl+A, Ctrl+C)
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "ProbeReport"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local box = Instance.new("TextBox")
box.Size = UDim2.new(0.8, 0, 0.8, 0)
box.Position = UDim2.new(0.1, 0, 0.1, 0)
box.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
box.TextColor3 = Color3.fromRGB(230, 230, 230)
box.Font = Enum.Font.Code
box.TextSize = 14
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.TextWrapped = false
box.MultiLine = true
box.ClearTextOnFocus = false
box.Text = report
box.Parent = gui

local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 80, 0, 30)
close.Position = UDim2.new(1, -90, 0, 5)
close.Text = "Fechar"
close.Parent = box
close.MouseButton1Click:Connect(function()
    gui:Destroy()
end)
