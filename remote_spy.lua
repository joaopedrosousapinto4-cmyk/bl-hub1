-- teste leve do FullFlow + copiar + trocar painel
-- cola no executor com o jogo aberto

local RS = game:GetService("ReplicatedStorage")
local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local rf = RS.Packages.Knit.Services.CCPanelService.RF.FullFlow

local gui = Instance.new("ScreenGui")
gui.Name = "CC_FullFlowTest"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = pg

local function mkBtn(text, y)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(220, 36)
    b.Position = UDim2.new(0, 10, 0.5, y)
    b.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 14
    b.Text = text
    b.Parent = gui
    return b
end

local btn = mkBtn("FullFlow", 0)
local btnCopy = mkBtn("Copiar resultado", 42)
local btnSwitch = mkBtn("Trocar painel: CCPanel", 84)

local last = ""

btn.MouseButton1Click:Connect(function()
    btn.Text = "..."
    local ok, res = pcall(function()
        return rf:InvokeServer()
    end)
    last = "ok=" .. tostring(ok) .. " -> " .. tostring(res)
    btn.Text = last
end)

btnCopy.MouseButton1Click:Connect(function()
    local ok = pcall(setclipboard, last)
    btnCopy.Text = ok and "Copiado!" or "Falhou"
    task.delay(1.5, function() btnCopy.Text = "Copiar resultado" end)
end)

-- ===== trocar painel =====
local function findAll(name)
    local out = {}
    for _, d in ipairs(pg:GetDescendants()) do
        if d.Name == name and d:IsA("GuiObject") then
            table.insert(out, d)
        end
    end
    return out
end

local function hasAction(frame)
    for _, d in ipairs(frame:GetDescendants()) do
        if d:IsA("TextButton") or d:IsA("TextLabel") then
            local t = string.lower(d.Text or "")
            if t:find("freecam") or t:find("troll") then
                return true
            end
        end
    end
    return false
end

local function forceAncestors(obj)
    local p = obj.Parent
    while p and p ~= pg do
        if p:IsA("GuiObject") then
            p.Visible = true
        elseif p:IsA("ScreenGui") then
            p.Enabled = true
        end
        p = p.Parent
    end
end

local current = "CCPanel"

local function showPanel(which)
    local pub = findAll("CCPanel")[1]
    local full
    for _, f in ipairs(findAll("BG")) do
        if hasAction(f) then full = f break end
    end

    if pub then
        forceAncestors(pub)
        pub.Visible = (which == "CCPanel")
    end
    if full then
        forceAncestors(full)
        full.Visible = (which == "BG")
    end
    btnSwitch.Text = "Trocar painel: " .. which
    if not full then
        btnSwitch.Text = btnSwitch.Text .. " (BG não achado)"
    end
end

btnSwitch.MouseButton1Click:Connect(function()
    current = (current == "CCPanel") and "BG" or "CCPanel"
    showPanel(current)
end)
