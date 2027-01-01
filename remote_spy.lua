-- teste mínimo: FullFlow + copiar + trocar painel
local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local rf = game:GetService("ReplicatedStorage").Packages.Knit.Services.CCPanelService.RF.FullFlow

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
    b.Text = text
    b.Parent = gui
    return b
end

local bTest = btn("FullFlow", 0)
local bCopy = btn("Copiar", 44)
local bSwap = btn("Trocar painel", 88)

local last = ""
bTest.MouseButton1Click:Connect(function()
    local ok, res = pcall(rf.InvokeServer, rf)
    last = "ok=" .. tostring(ok) .. " -> " .. tostring(res)
    bTest.Text = last
end)

bCopy.MouseButton1Click:Connect(function()
    pcall(setclipboard, last)
    bCopy.Text = "Copiado"
    task.delay(1, function() bCopy.Text = "Copiar" end)
end)

local showFull = false
bSwap.MouseButton1Click:Connect(function()
    showFull = not showFull
    for _, d in ipairs(pg:GetDescendants()) do
        if d.Name == "CCPanel" and d:IsA("GuiObject") then
            d.Visible = not showFull
        elseif d.Name == "BG" and d:IsA("GuiObject") then
            d.Visible = showFull
        end
    end
    bSwap.Text = showFull and "Painel: completo" or "Painel: público"
end)
