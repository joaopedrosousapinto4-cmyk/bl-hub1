-- capturador de remotes de saída + painel de log com copiar + trocar painel
-- cola no executor antes de abrir o painel e clicar nos botões

local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

-- ===== UI =====
local ui = Instance.new("ScreenGui")
ui.Name = "CC_Tools"
ui.ResetOnSpawn = false
ui.DisplayOrder = 999999
ui.Parent = pg

local win = Instance.new("Frame")
win.Size = UDim2.fromOffset(300, 260)
win.Position = UDim2.new(0, 10, 0.5, -130)
win.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
win.Active = true
win.Draggable = true
win.Parent = ui

local function mkBtn(text, x, w)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, w, 0, 30)
    b.Position = UDim2.new(0, x, 0, 6)
    b.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.Text = text
    b.Parent = win
    return b
end

local btnSwitch = mkBtn("Trocar painel", 6, 140)
local btnCopy = mkBtn("Copiar log", 154, 140)

local box = Instance.new("TextBox")
box.Size = UDim2.new(1, -12, 1, -48)
box.Position = UDim2.new(0, 6, 0, 42)
box.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
box.TextColor3 = Color3.fromRGB(200, 255, 200)
box.Font = Enum.Font.Code
box.TextSize = 12
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.MultiLine = true
box.ClearTextOnFocus = false
box.TextWrapped = true
box.Text = "capturador iniciando...\n"
box.Parent = win

local function log(line)
    box.Text = box.Text .. line .. "\n"
end

-- ===== capturador =====
local logs = {}
getgenv().CC_REMOTE_LOG = logs

local okHook, errHook = pcall(function()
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

            local ok, path = pcall(function() return self:GetFullName() end)

            local line = string.format(
                "[%s] %s | %s | n=%d | %s",
                os.date("%H:%M:%S"),
                ok and path or tostring(self),
                method,
                packed.n,
                table.concat(parts, ", ")
            )

            table.insert(logs, line)
            task.defer(log, line)
        end

        return old(self, ...)
    end))
end)

log(okHook and "hook ativo. clica em Freecam e Troll." or ("hook falhou: " .. tostring(errHook)))

-- ===== copiar =====
btnCopy.MouseButton1Click:Connect(function()
    local text = table.concat(logs, "\n")
    if text == "" then text = box.Text end
    local ok = pcall(setclipboard, text)
    btnCopy.Text = ok and "Copiado!" or "Falhou"
    task.delay(1.5, function() btnCopy.Text = "Copiar log" end)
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

-- BG certo = o que contém botão com Freecam ou Troll
local function hasAction(frame)
    for _, d in ipairs(frame:GetDescendants()) do
        if (d:IsA("TextButton") or d:IsA("TextLabel")) then
            local t = string.lower(d.Text or "")
            if t:find("freecam") or t:find("troll") then
                return true
            end
        end
    end
    return false
end

local function findPublic()
    local list = findAll("CCPanel")
    return list[1]
end

local function findFull()
    for _, f in ipairs(findAll("BG")) do
        if hasAction(f) then
            return f
        end
    end
    return nil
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
    local pub = findPublic()
    local full = findFull()

    if pub then
        forceAncestors(pub)
        pub.Visible = (which == "CCPanel")
    end
    if full then
        forceAncestors(full)
        full.Visible = (which == "BG")
    end

    log("painel: " .. which
        .. " | CCPanel=" .. tostring(pub ~= nil)
        .. " BG=" .. tostring(full ~= nil)
        .. (full and (" | " .. full:GetFullName()) or ""))
end

btnSwitch.MouseButton1Click:Connect(function()
    current = (current == "CCPanel") and "BG" or "CCPanel"
    showPanel(current)
    btnSwitch.Text = "Painel: " .. current
end)

showPanel(current)
