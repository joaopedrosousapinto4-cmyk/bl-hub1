-- capturador de remotes de saída (FireServer / InvokeServer) + botão de alternar painel
-- cola no executor antes de abrir o painel e clicar nos botões

local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

-- ===== capturador =====
local logs = {}
getgenv().CC_REMOTE_LOG = logs

local old
old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()

    if not checkcaller()
        and (method == "FireServer" or method == "InvokeServer")
        and typeof(self) == "Instance"
    then
        local packed = table.pack(...)
        local parts = {}

        for i = 1, packed.n do
            local v = packed[i]
            parts[i] = typeof(v) .. ":" .. tostring(v)
        end

        local ok, path = pcall(function()
            return self:GetFullName()
        end)

        local line = string.format(
            "[%s] %s | %s | n=%d | %s",
            os.date("%H:%M:%S"),
            ok and path or tostring(self),
            method,
            packed.n,
            table.concat(parts, ", ")
        )

        table.insert(logs, line)
        print(line)
    end

    return old(self, ...)
end))

-- ===== alternador de painel =====
local function findFrame(name)
    for _, d in ipairs(pg:GetDescendants()) do
        if d.Name == name and d:IsA("GuiObject") then
            return d
        end
    end
    return nil
end

-- garante que todos os ancestrais do frame estão visíveis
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

local function showPanel(which)
    local pub = findFrame("CCPanel")
    local full = findFrame("BG")

    if pub then
        forceAncestors(pub)
        pub.Visible = (which == "CCPanel")
    end
    if full then
        forceAncestors(full)
        full.Visible = (which == "BG")
    end
end

local current = "CCPanel"

-- ===== botão =====
local gui = Instance.new("ScreenGui")
gui.Name = "CC_PanelSwitch"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = pg

local btn = Instance.new("TextButton")
btn.Size = UDim2.fromOffset(180, 40)
btn.Position = UDim2.new(0, 10, 0, 10)
btn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
btn.TextColor3 = Color3.fromRGB(255, 255, 255)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 14
btn.Text = "Painel: CCPanel"
btn.Parent = gui

btn.MouseButton1Click:Connect(function()
    current = (current == "CCPanel") and "BG" or "CCPanel"
    showPanel(current)
    btn.Text = "Painel: " .. current
end)

showPanel(current)
print("capturador ativo + botão de alternar. clica em Freecam e Troll e depois manda o conteúdo de CC_REMOTE_LOG")
