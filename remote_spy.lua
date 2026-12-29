-- Lunyx Remote Spy
-- Captura FireServer / InvokeServer do cliente e gera código copiável.
-- F6 copia todos os logs para a área de transferência.

local UserInputService = game:GetService("UserInputService")

local MAX_LOGS = 500
local logs = {}
local seen = {}

local function instancePath(inst)
    local parts, cur = {}, inst
    while cur and cur ~= game do
        table.insert(parts, 1, cur.Name)
        cur = cur.Parent
    end
    if #parts == 0 then return "game" end
    local out = 'game:GetService("' .. parts[1] .. '")'
    for i = 2, #parts do
        local name = parts[i]
        if name:match("^[%a_][%w_]*$") then
            out = out .. "." .. name
        else
            out = out .. '["' .. name:gsub('"', '\\"') .. '"]'
        end
    end
    return out
end

local function serialize(v, depth, visited)
    depth = depth or 0
    visited = visited or {}
    local t = typeof(v)
    if t == "string" then
        return string.format("%q", v)
    elseif t == "number" or t == "boolean" then
        return tostring(v)
    elseif t == "nil" then
        return "nil"
    elseif t == "Instance" then
        return instancePath(v)
    elseif t == "EnumItem" then
        return tostring(v)
    elseif t == "table" then
        if visited[v] then return "{--[[cycle]]}" end
        if depth > 8 then return "{--[[depth]]}" end
        visited[v] = true
        local parts = {}
        for k, val in pairs(v) do
            local key = type(k) == "string" and k:match("^[%a_][%w_]*$") and k
                or ("[" .. serialize(k, depth + 1, visited) .. "]")
            table.insert(parts, key .. " = " .. serialize(val, depth + 1, visited))
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    else
        -- Vector3, CFrame, Color3, UDim2, etc.
        return t .. ".new(" .. tostring(v) .. ")"
    end
end

local function buildCode(remote, method, args)
    local lines = {}
    local argList = {}
    for i = 1, args.n do
        argList[i] = serialize(args[i])
    end
    table.insert(lines, "local remote = " .. instancePath(remote))
    table.insert(lines, "remote:" .. method .. "(" .. table.concat(argList, ", ") .. ")")
    return table.concat(lines, "\n")
end

local function record(remote, method, args)
    local code = buildCode(remote, method, args)
    local key = code
    if seen[key] then
        seen[key].count += 1
        return
    end
    local entry = {
        time = os.clock(),
        remote = instancePath(remote),
        method = method,
        code = code,
        count = 1,
    }
    seen[key] = entry
    table.insert(logs, entry)
    if #logs > MAX_LOGS then
        local removed = table.remove(logs, 1)
        seen[removed.code] = nil
    end
    print(("[SPY] %s:%s (x%d)\n%s"):format(method, entry.remote, entry.count, code))
end

local function dumpAll()
    local out = {}
    for i, e in ipairs(logs) do
        table.insert(out, ("-- #%d x%d  %s\n%s"):format(i, e.count, e.remote, e.code))
    end
    return table.concat(out, "\n\n")
end

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if not checkcaller()
        and typeof(self) == "Instance"
        and (method == "FireServer" or method == "InvokeServer")
        and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction")) then
        record(self, method, table.pack(...))
    end
    return oldNamecall(self, ...)
end))

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.F6 then
        if setclipboard then
            setclipboard(dumpAll())
            print("[SPY] " .. #logs .. " entradas copiadas.")
        else
            print("[SPY] setclipboard indisponível neste executor.")
        end
    end
end)

print("[SPY] ativo. F6 copia os logs.")
