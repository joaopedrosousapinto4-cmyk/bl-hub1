-- Remote spy + localizador de painel | Delta
-- precisa de: hookmetamethod, getnamecallmethod, checkcaller, newcclosure
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer

-- FILL: nome(s) exato(s) do painel CC, obtidos pelo scanner
local PANEL_NAMES = {}
local BLOCK = {}      -- [remote] = true para silenciar spam
local MAX_LOG = 400

-- evita rodar duas vezes
if _G.__RSpyGui and _G.__RSpyGui.Parent then _G.__RSpyGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "RSpy"; gui.ResetOnSpawn = false
pcall(function() gui.Parent = CoreGui end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
_G.__RSpyGui = gui

local frame = Instance.new("Frame", gui)
frame.Size = UDim2.fromOffset(460, 280); frame.Position = UDim2.fromOffset(20, 60)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 24); frame.Active = true; frame.Draggable = true

local list = Instance.new("ScrollingFrame", frame)
list.Size = UDim2.new(1, -8, 1, -34); list.Position = UDim2.fromOffset(4, 30)
list.BackgroundTransparency = 1; list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 4
Instance.new("UIListLayout", list)

local lines = {}
local function addLog(text)
    local l = Instance.new("TextButton", list)
    l.Size = UDim2.new(1, 0, 0, 18); l.TextXAlignment = Enum.TextXAlignment.Left
    l.BackgroundTransparency = 1; l.TextColor3 = Color3.fromRGB(200, 220, 255)
    l.Font = Enum.Font.Code; l.TextSize = 12; l.Text = text
    l.TextTruncate = Enum.TextTruncate.AtEnd
    l.MouseButton1Click:Connect(function() if setclipboard then setclipboard(text) end end)
    table.insert(lines, l)
    if #lines > MAX_LOG then table.remove(lines, 1):Destroy() end
    list.CanvasPosition = Vector2.new(0, 1e6)
end

local function btn(text, x, cb)
    local b = Instance.new("TextButton", frame)
    b.Size = UDim2.fromOffset(100, 24); b.Position = UDim2.fromOffset(x, 3)
    b.Text = text; b.TextColor3 = Color3.new(1, 1, 1)
    b.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    b.MouseButton1Click:Connect(cb)
end

-- serialização segura de argumentos
local function ser(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "string" then return string.format("%q", v)
    elseif t == "Instance" then return v:GetFullName()
    elseif t == "table" then
        if depth > 2 then return "{...}" end
        local out, n = {}, 0
        for k, x in pairs(v) do
            n += 1
            if n > 8 then out[#out + 1] = "..."; break end
            out[#out + 1] = "[" .. tostring(k) .. "]=" .. ser(x, depth + 1)
        end
        return "{" .. table.concat(out, ", ") .. "}"
    else return tostring(v) end
end

-- hook do __namecall
local old
old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if not checkcaller() and typeof(self) == "Instance"
        and (method == "FireServer" or method == "InvokeServer")
        and not BLOCK[self] then
        local args = table.pack(...)
        local parts = {}
        for i = 1, args.n do parts[i] = ser(args[i]) end
        task.defer(addLog, string.format("%s:%s(%s)", self:GetFullName(), method, table.concat(parts, ", ")))
    end
    return old(self, ...)
end))

-- scanner
local function matches(name)
    local n = name:lower()
    return n:find("panel") or n:find("admin") or n:find("command")
        or n:match("^cc") or n:match("_cc") or n:match("cc$")
end

local function scanPanels()
    addLog("[scan] --- ScreenGuis em PlayerGui ---")
    for _, g in ipairs(LP:WaitForChild("PlayerGui"):GetChildren()) do
        if g:IsA("ScreenGui") then
            addLog("[gui] " .. g.Name .. " | Enabled=" .. tostring(g.Enabled))
        end
    end
    addLog("[scan] --- candidatos por nome ---")
    local roots = { LP.PlayerGui, game:GetService("ReplicatedStorage"), game:GetService("StarterGui") }
    for _, r in ipairs(roots) do
        for _, d in ipairs(r:GetDescendants()) do
            if (d:IsA("ScreenGui") or d:IsA("Frame") or d:IsA("ModuleScript")
                or d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) and matches(d.Name) then
                addLog("[scan] " .. d.ClassName .. " " .. d:GetFullName())
            end
        end
    end
    addLog("[scan] fim")
end

-- abre apenas os nomes de PANEL_NAMES (só no seu cliente)
local function openPanels()
    if #PANEL_NAMES == 0 then
        addLog("[painel] PANEL_NAMES vazio: use o scan e preencha")
        return
    end
    local set = {}
    for _, n in ipairs(PANEL_NAMES) do set[n] = true end
    local opened = 0
    for _, d in ipairs(LP.PlayerGui:GetDescendants()) do
        if set[d.Name] then
            if d:IsA("ScreenGui") then d.Enabled = true; opened += 1
            elseif d:IsA("GuiObject") then d.Visible = true; opened += 1 end
        end
    end
    addLog("[painel] abertos: " .. opened)
end

btn("Limpar", 4, function()
    for _, l in ipairs(lines) do l:Destroy() end
    table.clear(lines)
end)
btn("Scan painel", 108, scanPanels)
btn("Abrir painel", 212, openPanels)
btn("Copiar tudo", 316, function()
    local out = {}
    for _, l in ipairs(lines) do out[#out + 1] = l.Text end
    if setclipboard then
        setclipboard(table.concat(out, "\n"))
        addLog("[spy] copiado (" .. #out .. " linhas)")
    else
        addLog("[spy] setclipboard indisponível neste executor")
    end
end)

addLog("[spy] ativo. clique em uma linha para copiar só ela.")
