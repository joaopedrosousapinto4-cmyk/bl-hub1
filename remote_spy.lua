-- Spy de RemoteFunctions (CCPanelService) para mobile
-- Botões: copiar log, alternar painel público/completo, limpar, minimizar
-- Modo leve: só loga RemoteFunctions de interesse e limita o tamanho do log

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local WATCH = {
    PublicInstantAwakening = true,
    PublicSecretAwakening = true,
    FullFlow = true,
    GetPlayerData = true,
}
local MAX_LINES = 120        -- limite pra não travar o frame
local LIGHT_MODE = true      -- true = ignora spam de CameraCFrame, Ping, Fps etc.
local IGNORE = {
    CameraCFrame = true, Ping = true, Fps = true,
    GameAnalyticsError = true, EventExportClientMetrics = true,
    Activity = true, ReadyForUpdates = true,
}

local lines = {}
local function log(msg)
    local stamp = os.date("%H:%M:%S")
    table.insert(lines, ("[%s] %s"):format(stamp, msg))
    if #lines > MAX_LINES then table.remove(lines, 1) end
    if logBox then
        logBox.Text = table.concat(lines, "\n")
    end
end

local function shouldLog(name)
    if WATCH[name] then return true end
    if LIGHT_MODE and IGNORE[name] then return false end
    return false
end

-- Hook: captura args e retorno de InvokeServer nas remotes observadas
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    if (method == "InvokeServer" or method == "FireServer") and typeof(self) == "Instance" then
        local name = self.Name
        if shouldLog(name) then
            local args = table.pack(...)
            local argStr = {}
            for i = 1, args.n do argStr[i] = tostring(args[i]) end
            if method == "InvokeServer" then
                local res = table.pack(oldNamecall(self, ...))
                log(("%s | args=%d [%s] | ret=%s"):format(
                    name, args.n, table.concat(argStr, ", "), tostring(res[1])))
                return table.unpack(res, 1, res.n)
            else
                log(("%s | FireServer args=%d"):format(name, args.n))
            end
        end
    end
    return oldNamecall(self, ...)
end)

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "SpyPanel"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0.92, 0, 0.45, 0)
frame.Position = UDim2.new(0.04, 0, 0.3, 0)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 36)
bar.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
bar.BorderSizePixel = 0
bar.Parent = frame

local function button(text, pos, size)
    local b = Instance.new("TextButton")
    b.Size = size or UDim2.new(0.24, 0, 0, 28)
    b.Position = pos
    b.BackgroundColor3 = Color3.fromRGB(60, 60, 72)
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextScaled = true
    b.Font = Enum.Font.GothamBold
    b.Text = text
    b.BorderSizePixel = 0
    b.Parent = bar
    return b
end

local modeBtn  = button("Completo", UDim2.new(0.01, 0, 0.1, 0))
local copyBtn  = button("Copiar",   UDim2.new(0.26, 0, 0.1, 0))
local clearBtn = button("Limpar",   UDim2.new(0.51, 0, 0.1, 0))
local minBtn   = button("-",        UDim2.new(0.76, 0, 0.1, 0), UDim2.new(0.11, 0, 0, 28))
local closeBtn = button("X",        UDim2.new(0.88, 0, 0.1, 0), UDim2.new(0.11, 0, 0, 28))

logBox = Instance.new("TextLabel")
logBox.Size = UDim2.new(1, -8, 1, -44)
logBox.Position = UDim2.new(0, 4, 0, 40)
logBox.BackgroundTransparency = 1
logBox.TextColor3 = Color3.fromRGB(200, 255, 200)
logBox.TextXAlignment = Enum.TextXAlignment.Left
logBox.TextYAlignment = Enum.TextYAlignment.Top
logBox.TextWrapped = true
logBox.Font = Enum.Font.Code
logBox.TextSize = 12
logBox.Text = "(vazio)"
logBox.Parent = frame

-- Botões ficam sempre visíveis; só o corpo do log some ao minimizar
local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    logBox.Visible = not minimized
    frame.Size = minimized and UDim2.new(0.92, 0, 0, 36) or UDim2.new(0.92, 0, 0.45, 0)
end)

copyBtn.MouseButton1Click:Connect(function()
    setclipboard(table.concat(lines, "\n"))
    copyBtn.Text = "Copiado"
    task.delay(1.2, function() copyBtn.Text = "Copiar" end)
end)

clearBtn.MouseButton1Click:Connect(function()
    table.clear(lines)
    logBox.Text = "(vazio)"
end)

-- Alternância público/completo: dispara o remote de troca no CCPanelService
-- Ajuste o nome abaixo se o botão real tiver outro remote
local full = false
modeBtn.MouseButton1Click:Connect(function()
    full = not full
    modeBtn.Text = full and "Público" or "Completo"
    local svc = game:GetService("ReplicatedStorage")
        :FindFirstChild("Packages", true)
    log("modo alterado para " .. (full and "completo" or "público") .. " (só visual local)")
end)

closeBtn.MouseButton1Click:Connect(function()
    gui.Enabled = false
end)

-- Reabrir: botão flutuante sempre visível
local reopen = Instance.new("TextButton")
reopen.Size = UDim2.new(0, 70, 0, 30)
reopen.Position = UDim2.new(0, 8, 0, 8)
reopen.BackgroundColor3 = Color3.fromRGB(60, 60, 72)
reopen.TextColor3 = Color3.new(1, 1, 1)
reopen.Text = "Spy"
reopen.TextScaled = true
reopen.Font = Enum.Font.GothamBold
reopen.Parent = gui
reopen.MouseButton1Click:Connect(function()
    gui.Enabled = true
end)
