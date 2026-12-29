-- Lunyx: RemoteSpy + input timeline (executor, LocalScript).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer

local MAX_DEPTH = 6
local MAX_LINES = 1500
local MAX_STR = 200

local t0 = os.clock()
local lines = {}
local recording = true
local dirty = false

local function stamp()
    return string.format("t+%08.3f", os.clock() - t0)
end

local function ser(v, depth, seen)
    depth = depth or 0
    seen = seen or {}
    local t = typeof(v)
    if t == "string" then
        if #v > MAX_STR then v = v:sub(1, MAX_STR) .. "..." end
        return string.format("%q", v)
    elseif t == "Instance" then
        return "<" .. v.ClassName .. "> " .. v:GetFullName()
    elseif t == "table" then
        if seen[v] then return "<ciclo>" end
        if depth >= MAX_DEPTH then return "{...}" end
        seen[v] = true
        local parts = {}
        for k, val in pairs(v) do
            parts[#parts + 1] = "[" .. ser(k, depth + 1, seen) .. "]=" .. ser(val, depth + 1, seen)
        end
        seen[v] = nil
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return t .. "(" .. tostring(v) .. ")"
end

local function packStr(p)
    local out = {}
    for i = 1, p.n do
        out[i] = ser(p[i])
    end
    return table.concat(out, ", ")
end

local function push(tag, line)
    if not recording then return end
    lines[#lines + 1] = stamp() .. " [" .. tag .. "] " .. line
    if #lines > MAX_LINES then table.remove(lines, 1) end
    dirty = true
end

-- 1) Saída do cliente: FireServer / InvokeServer
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    local isRemote = (method == "FireServer" or method == "InvokeServer")
        and typeof(self) == "Instance"
        and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction"))

    if not isRemote or checkcaller() then
        return oldNamecall(self, ...)
    end

    local args = table.pack(...)
    local res = table.pack(oldNamecall(self, ...))

    pcall(function()
        local line = self:GetFullName() .. ":" .. method .. "(" .. packStr(args) .. ")"
        if method == "InvokeServer" then
            line = line .. " -> " .. packStr(res)
        end
        push("CLIENT->SERVER", line)
    end)

    return table.unpack(res, 1, res.n)
end))

-- 2) Entrada do servidor: OnClientEvent de RemoteEvents em RS e Workspace
local function hookEvent(obj)
    if obj:IsA("RemoteEvent") then
        obj.OnClientEvent:Connect(function(...)
            local args = table.pack(...)
            pcall(function()
                push("SERVER->CLIENT", obj:GetFullName() .. "(" .. packStr(args) .. ")")
            end)
        end)
    end
end

for _, root in ipairs({RS, WS}) do
    for _, d in ipairs(root:GetDescendants()) do hookEvent(d) end
    root.DescendantAdded:Connect(hookEvent)
end

-- 3) Ação do jogador: teclas, mouse e o GUI sob o ponteiro
local function guiUnder(pos)
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if not pg then return "" end
    local inset = GuiService:GetGuiInset()
    local ok, objs = pcall(function()
        return pg:GetGuiObjectsAtPosition(pos.X, pos.Y - inset.Y)
    end)
    if not ok or not objs then return "" end
    local names = {}
    for _, o in ipairs(objs) do
        if o:IsDescendantOf(gui) then continue end
        local extra = ""
        if o:IsA("TextButton") or o:IsA("TextLabel") then
            extra = " text=" .. string.format("%q", o.Text:sub(1, 60))
        end
        names[#names + 1] = o:GetFullName() .. extra
        if #names >= 3 then break end
    end
    return table.concat(names, " | ")
end

UIS.InputBegan:Connect(function(input, gp)
    local kind = input.UserInputType.Name
    local what
    if input.UserInputType == Enum.UserInputType.Keyboard then
        what = "Key " .. input.KeyCode.Name
    elseif input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.MouseButton2 then
        what = kind .. " @" .. math.floor(input.Position.X) .. "," .. math.floor(input.Position.Y)
            .. " gui=[" .. guiUnder(input.Position) .. "]"
    elseif input.UserInputType == Enum.UserInputType.Touch then
        what = "Touch @" .. math.floor(input.Position.X) .. "," .. math.floor(input.Position.Y)
            .. " gui=[" .. guiUnder(input.Position) .. "]"
    else
        return
    end
    push("INPUT", what .. (gp and " (gp)" or ""))
end)

-- 4) GUI: janela, caixa de texto e botões
local gui = Instance.new("ScreenGui")
gui.Name = "LunyxSpy"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = (gethui and gethui()) or player:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.new(0.38, 0, 0.5, 0)
main.Position = UDim2.new(0.02, 0, 0.25, 0)
main.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 32)
bar.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
bar.BorderSizePixel = 0
bar.Parent = main

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = bar

local function btn(text, order, onClick)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0.2, -2, 1, 0)
    b.LayoutOrder = order
    b.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    b.BorderSizePixel = 0
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.Text = text
    b.Parent = bar
    b.Activated:Connect(function() onClick(b) end)
    return b
end

local box = Instance.new("TextBox")
box.Position = UDim2.new(0, 4, 0, 36)
box.Size = UDim2.new(1, -8, 1, -40)
box.BackgroundColor3 = Color3.fromRGB(12, 12, 15)
box.BorderSizePixel = 0
box.MultiLine = true
box.ClearTextOnFocus = false
box.TextWrapped = false
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.Font = Enum.Font.Code
box.TextSize = 12
box.TextColor3 = Color3.fromRGB(200, 255, 200)
box.Text = ""
box.PlaceholderText = "Gravando. Faça o teste e clique em Copiar."
box.Parent = main

btn("Copiar", 1, function(b)
    setclipboard(table.concat(lines, "\n"))
    b.Text = "Copiado"
    task.delay(1.2, function() b.Text = "Copiar" end)
end)

btn("Marcar", 2, function()
    push("MARCA", "==================== MARCA ====================")
end)

btn("Limpar", 3, function()
    table.clear(lines)
    dirty = true
end)

btn("Gravando", 4, function(b)
    recording = not recording
    b.Text = recording and "Gravando" or "Pausado"
end)

-- Atualiza a caixa no máximo a cada 0,25s
task.spawn(function()
    while gui.Parent do
        if dirty then
            dirty = false
            box.Text = table.concat(lines, "\n")
        end
        task.wait(0.25)
    end
end)

-- RightShift mostra/esconde a janela
UIS.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.RightShift then
        main.Visible = not main.Visible
    end
end)

push("MARCA", "spy iniciado")
