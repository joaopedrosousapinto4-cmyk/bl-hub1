-- lê um nível das tabelas de desbloqueio do StatsService
local RS = game:GetService("ReplicatedStorage")
local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local rf = RS.Packages.Knit.Services.StatsService.RF.GetPlayerData
local wanted = {"Gamepasses", "BlackMarketFlags", "Customization", "Boosts"}

local gui = Instance.new("ScreenGui")
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = pg

local function btn(text, y)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(240, 40)
    b.Position = UDim2.new(0, 10, 0.5, y)
    b.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextSize = 14
    b.TextWrapped = true
    b.Text = text
    b.Parent = gui
    return b
end

local bRead = btn("Ler tabelas", 0)
local bCopy = btn("Copiar", 44)
local last = ""

bRead.MouseButton1Click:Connect(function()
    local ok, res = pcall(rf.InvokeServer, rf)
    if not ok or type(res) ~= "table" then
        last = "falhou: " .. tostring(res)
    else
        local out = {}
        for _, name in ipairs(wanted) do
            local t = res[name]
            if type(t) == "table" then
                for k, v in pairs(t) do
                    table.insert(out, name .. "." .. tostring(k) .. "=" .. tostring(v))
                end
            else
                table.insert(out, name .. "=" .. tostring(t))
            end
        end
        last = table.concat(out, "\n")
    end
    bRead.Text = "Lido (" .. tostring(#last) .. " chars)"
end)

bCopy.MouseButton1Click:Connect(function()
    pcall(setclipboard, last)
    bCopy.Text = "Copiado"
    task.delay(1, function() bCopy.Text = "Copiar" end)
end)
