
-- Lunyx dumper: lê remotes, GUIs e valores do jogador (somente leitura)
local out, count, MAX = {}, 0, 800

local function add(s)
    if count < MAX then
        count += 1
        out[count] = s
    end
end

local function safeDescendants(root)
    local ok, list = pcall(function() return root:GetDescendants() end)
    return ok and list or {}
end

local function fmtVal(v)
    local t = typeof(v)
    if t == "Instance" then return v:GetFullName() end
    return tostring(v)
end

-- 1) Remotes e módulos (ReplicatedStorage e serviços principais)
local services = {
    game:GetService("ReplicatedStorage"),
    game:GetService("ServerScriptService"),
    game:GetService("StarterGui"),
    game:GetService("StarterPlayer"),
}
for _, svc in ipairs(services) do
    for _, d in ipairs(safeDescendants(svc)) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            add("[REMOTE] " .. d.ClassName .. " " .. d:GetFullName())
        elseif d:IsA("ModuleScript") then
            add("[MODULE] " .. d:GetFullName())
        end
    end
end

-- 2) GUIs do jogador (com visibilidade)
local player = game:GetService("Players").LocalPlayer
local pgui = player and player:FindFirstChild("PlayerGui")
if pgui then
    for _, d in ipairs(safeDescendants(pgui)) do
        if d:IsA("ScreenGui") then
            add("[GUI] " .. d:GetFullName() .. " Enabled=" .. tostring(d.Enabled))
        elseif d:IsA("GuiObject") and d.Name ~= "" then
            local nm = d.Name:lower()
            if nm:find("cc") or nm:find("spin") or nm:find("panel") or nm:find("unlock") or nm:find("reward") or nm:find("gacha") then
                add("[GUI] " .. d.ClassName .. " " .. d:GetFullName() .. " Visible=" .. tostring(d.Visible))
            end
        end
    end
end

-- 3) Valores do jogador (leaderstats, atributos, Values)
if player then
    for _, d in ipairs(safeDescendants(player)) do
        if d:IsA("ValueBase") then
            add("[VAL] " .. d:GetFullName() .. " = " .. fmtVal(d.Value))
        end
    end
    for name, value in pairs(player:GetAttributes()) do
        add("[ATTR] Player." .. name .. " = " .. fmtVal(value))
    end
end

_G.LunyxDump = function()
    local text = table.concat(out, "\n")
    if setclipboard then setclipboard(text) end
    print("[DUMP] " .. count .. " linhas")
    return text
end

_G.LunyxDump()
print("[DUMP] pronto. Copie o conteúdo do clipboard ou rode LunyxDump() de novo.")
