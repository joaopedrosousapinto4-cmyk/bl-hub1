-- acha CanUseCCPanel (função ou tabela dona dela) e mostra de onde vem
local hits = {}

for _, v in ipairs(getgc(true)) do
    local t = typeof(v)
    if t == "table" and rawget(v, "CanUseCCPanel") ~= nil then
        table.insert(hits, "table: " .. tostring(rawget(v, "CanUseCCPanel")))
        for k, val in pairs(v) do
            table.insert(hits, "  key " .. tostring(k) .. " = " .. typeof(val))
        end
    elseif t == "function" then
        local info = debug.getinfo(v)
        if info and info.name == "CanUseCCPanel" then
            table.insert(hits, "function: " .. info.short_src .. ":" .. tostring(info.linedefined))
            for i, c in ipairs(debug.getconstants(v)) do
                table.insert(hits, "  const[" .. i .. "] = " .. tostring(c))
            end
            for i = 1, 20 do
                local ok, name, val = pcall(debug.getupvalue, v, i)
                if not ok or not name then break end
                table.insert(hits, "  upval " .. name .. " = " .. tostring(val))
            end
        end
    end
end

if #hits == 0 then
    print("[cc] nada achado. abre o painel e roda de novo")
else
    for _, line in ipairs(hits) do print("[cc] " .. line) end
end
