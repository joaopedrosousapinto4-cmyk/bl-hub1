-- procura onde o cliente chama os remotes do CCPanelService
-- cola no executor com o jogo aberto

local RS = game:GetService("ReplicatedStorage")
local targets = {"FullFlow", "PublicInstantAwakening", "PublicSecretAwakening"}
local out = {}

local function scan(src, script)
    for _, t in ipairs(targets) do
        for line in string.gmatch(src, "[^\n]*") do
            if line:find(t, 1, true) then
                table.insert(out, script:GetFullName() .. " | " .. line)
            end
        end
    end
end

for _, d in ipairs(RS:GetDescendants()) do
    if d:IsA("ModuleScript") or d:IsA("LocalScript") then
        local ok, src = pcall(decompile, d)
        if ok and type(src) == "string" then
            scan(src, d)
        end
    end
end

local text = table.concat(out, "\n")
if text == "" then text = "nada achado (decompile pode não existir no executor)" end
setclipboard(text)
print(text)
