-- Lunyx remote spy: loga FireServer / InvokeServer com argumentos
local function ser(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "string" then
        return string.format("%q", v)
    elseif t == "Instance" then
        return "<" .. v.ClassName .. " " .. v:GetFullName() .. ">"
    elseif t == "table" then
        if depth > 4 then return "{...}" end
        local parts = {}
        for k, val in pairs(v) do
            table.insert(parts, "[" .. ser(k, depth + 1) .. "]=" .. ser(val, depth + 1))
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    else
        return tostring(v)
    end
end

local seen = {}
local lines = {}

local function log(self, method, args)
    local key = self:GetFullName() .. method
    local argStr = {}
    for i = 1, args.n do
        table.insert(argStr, ser(args[i]))
    end
    local line = string.format("[SPY] %s:%s(%s)", self:GetFullName(), method, table.concat(argStr, ", "))
    if not seen[line] then
        seen[line] = true
        table.insert(lines, line)
        print(line)
    end
end

local old
old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if not checkcaller() and typeof(self) == "Instance"
        and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction"))
        and (method == "FireServer" or method == "InvokeServer") then
        log(self, method, table.pack(...))
    end
    return old(self, ...)
end))

-- Copia tudo de uma vez quando você quiser (se o executor tiver setclipboard)
_G.LunyxDump = function()
    local out = table.concat(lines, "\n")
    if setclipboard then setclipboard(out) end
    print("[SPY] " .. #lines .. " chamadas copiadas")
    return out
end

print("[SPY] ativo. Faça os giros e abra o painel, depois rode LunyxDump()")
