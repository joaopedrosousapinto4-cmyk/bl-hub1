local RS = game:GetService("ReplicatedStorage")
local LP = game:GetService("Players").LocalPlayer
local CC = RS.Packages.Knit.Services.CCPanelService

print("CanUseCCPanel antes:", LP:GetAttribute("CanUseCCPanel"))

-- Escuta o que o servidor manda para o painel privado
CC.RE.OpenPrivatePanel.OnClientEvent:Connect(function(...)
    print("[OpenPrivatePanel]", ...)
end)

-- Leitura: só consulta estado, não altera nada
local ok, res = pcall(function()
    return CC.RF.FullFlow:InvokeServer()
end)
print("[FullFlow]", ok, typeof(res) == "table" and "tabela" or tostring(res))

-- Teste local: muda só o atributo do cliente
LP:SetAttribute("CanUseCCPanel", true)
print("CanUseCCPanel depois:", LP:GetAttribute("CanUseCCPanel"))
