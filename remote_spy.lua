-- v9: tudo num pcall raiz, notifica qualquer erro

local StarterGui = game:GetService("StarterGui")
local function notify(msg)
	pcall(function()
		StarterGui:SetCore("SendNotification", {Title="Spy", Text=msg, Duration=8})
	end)
end

local ok, err = pcall(function()
	local Players = game:GetService("Players")
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	-- Libera CCPanel
	local function unlockCC()
		local sg = playerGui:FindFirstChild("CCPanel")
		if not sg or not sg:IsA("ScreenGui") then return end
		sg.Enabled = true
		for _, c in ipairs(sg:GetDescendants()) do
			if c:IsA("GuiObject") and c.Name == "CCPanel" then
				c.Visible = true
				c.Active = true
			end
		end
	end
	unlockCC()
	task.spawn(function() while task.wait(1) do unlockCC() end end)

	-- Serializador
	local function serialize(v, depth)
		depth = depth or 0
		if depth > 4 then return "..." end
		local t = typeof(v)
		if t == "string" then return string.format("%q", v)
		elseif t == "number" or t == "boolean" then return tostring(v)
		elseif t == "nil" then return "nil"
		elseif t == "Instance" then
			local okp, full = pcall(function() return v:GetFullName() end)
			return "<Inst:" .. (okp and full or tostring(v)) .. ">"
		elseif t == "table" then
			local parts = {}
			for k, val in pairs(v) do
				local key = (typeof(k)=="number") and ("["..k.."]") or ("["..serialize(k,depth+1).."]")
				table.insert(parts, key.."="..serialize(val,depth+1))
			end
			return "{"..table.concat(parts,",").."}"
		else
			return "<"..t..":"..tostring(v)..">"
		end
	end
	local function argsToStr(args, n)
		local p = {}
		for i=1,n do p[i]=serialize(args[i]) end
		return table.concat(p," | ")
	end
	local function remotePath(r)
		local okp, path = pcall(function() return r:GetFullName() end)
		return okp and path or tostring(r)
	end

	local logLines = {}
	local total = 0
	local function pushLine(line)
		total += 1
		table.insert(logLines, line)
		if #logLines > 300 then table.remove(logLines, 1) end
	end

	-- UI
	local gui = Instance.new("ScreenGui")
	gui.Name = "RemoteSpyUI_v9"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999999
	gui.IgnoreGuiInset = true
	gui.Parent = game:GetService("CoreGui")

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0.5,0,0.5,0)
	frame.Position = UDim2.new(0.02,0,0.45,0)
	frame.BackgroundColor3 = Color3.fromRGB(10,10,10)
	frame.Active = true
	frame.Draggable = true
	frame.Parent = gui

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1,0,0.1,0)
	title.BackgroundColor3 = Color3.fromRGB(45,45,45)
	title.Text = "Spy v9 — 0 calls"
	title.TextColor3 = Color3.new(1,1,1)
	title.TextScaled = true
	title.Parent = frame

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1,0,0.7,0)
	scroll.Position = UDim2.new(0,0,0.1,0)
	scroll.BackgroundColor3 = Color3.new(0,0,0)
	scroll.ScrollBarThickness = 10
	scroll.CanvasSize = UDim2.new(0,0,0,3000)
	scroll.Parent = frame

	local logBox = Instance.new("TextLabel")
	logBox.Size = UDim2.new(1,-8,0,3000)
	logBox.Position = UDim2.new(0,4,0,0)
	logBox.BackgroundTransparency = 1
	logBox.TextColor3 = Color3.fromRGB(80,255,140)
	logBox.TextSize = 18
	logBox.TextWrapped = true
	logBox.TextXAlignment = Enum.TextXAlignment.Left
	logBox.TextYAlignment = Enum.TextYAlignment.Top
	logBox.Parent = scroll

	local copyBtn = Instance.new("TextButton")
	copyBtn.Size = UDim2.new(1,0,0.1,0)
	copyBtn.Position = UDim2.new(0,0,0.9,0)
	copyBtn.BackgroundColor3 = Color3.fromRGB(0,120,215)
	copyBtn.Text = "Copiar log"
	copyBtn.TextColor3 = Color3.new(1,1,1)
	copyBtn.TextScaled = true
	copyBtn.Parent = frame

	local function refresh()
		title.Text = "Spy v9 — " .. total .. " calls"
		local shown = {}
		local s = math.max(1, #logLines - 60)
		for i=s,#logLines do table.insert(shown, logLines[i]) end
		logBox.Text = table.concat(shown, "\n")
		scroll.CanvasSize = UDim2.new(0,0,0, math.max(400, #shown*28))
		scroll.CanvasPosition = Vector2.new(0, math.huge)
	end
	refresh()

	copyBtn.MouseButton1Click:Connect(function()
		local full = table.concat(logLines, "\n")
		local copied = false
		if setclipboard then copied = pcall(setclipboard, full) end
		if not copied and toclipboard then copied = pcall(toclipboard, full) end
		copyBtn.Text = copied and "Copiado!" or "falhou"
		task.delay(1.5, function() copyBtn.Text = "Copiar log" end)
	end)

	notify("GUI do spy criada")

	-- Hooks
	local function wrap(fn) if newcclosure then return newcclosure(fn) end return fn end

	local probeEvent = Instance.new("RemoteEvent")
	local fireFn = probeEvent.FireServer
	probeEvent:Destroy()
	local probeFunc = Instance.new("RemoteFunction")
	local invokeFn = probeFunc.InvokeServer
	probeFunc:Destroy()

	if hookfunction then
		pcall(function()
			local old = hookfunction(fireFn, wrap(function(self, ...)
				local n = select("#", ...)
				local a = {...}
				local okp = pcall(function() return self:IsA("RemoteEvent") end)
				if okp then
					pushLine("[C>S][fn] "..remotePath(self)..".FireServer("..argsToStr(a,n)..")")
					task.defer(refresh)
				end
				return old(self, ...)
			end))
		end)
		pcall(function()
			local old = hookfunction(invokeFn, wrap(function(self, ...)
				local n = select("#", ...)
				local a = {...}
				local okp = pcall(function() return self:IsA("RemoteFunction") end)
				if okp then
					pushLine("[C>S][fn] "..remotePath(self)..".InvokeServer("..argsToStr(a,n)..")")
					task.defer(refresh)
				end
				return old(self, ...)
			end))
		end)
		notify("hookfunction aplicado")
	end

	if hookmetamethod then
		local okHook, errHook = pcall(function()
			local old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local okm, method = pcall(getnamecallmethod)
				if okm and (method=="FireServer" or method=="InvokeServer") then
					local okp = pcall(function() return self:IsA("RemoteEvent") or self:IsA("RemoteFunction") end)
					if okp then
						local n = select("#", ...)
						local a = {...}
						pushLine("[C>S][nc] "..remotePath(self).."."..method.."("..argsToStr(a,n)..")")
						task.defer(refresh)
					end
				end
				return old(self, ...)
			end))
		end)
		notify(okHook and "__namecall aplicado" or ("__namecall falhou: "..tostring(errHook)))
	end

	-- Entrada
	local hooked = {}
	local function hookRemote(r)
		if hooked[r] then return end
		hooked[r] = true
		if r:IsA("RemoteEvent") then
			r.OnClientEvent:Connect(function(...)
				local n = select("#", ...)
				local a = {...}
				pushLine("[S>C] "..remotePath(r)..".OnClientEvent("..argsToStr(a,n)..")")
				task.defer(refresh)
			end)
		elseif r:IsA("RemoteFunction") then
			pcall(function()
				r.OnClientInvoke = function(...)
					local n = select("#", ...)
					local a = {...}
					pushLine("[S>C] "..remotePath(r)..".OnClientInvoke("..argsToStr(a,n)..")")
					task.defer(refresh)
					return nil
				end
			end)
		end
	end

	local rs = game:GetService("ReplicatedStorage")
	local cnt = 0
	for _, d in ipairs(rs:GetDescendants()) do
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
			hookRemote(d)
			cnt += 1
		end
	end
	rs.DescendantAdded:Connect(function(d)
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then hookRemote(d) end
	end)
	notify(cnt .. " remotes hookados")
end)

if not ok then
	notify("ERRO FATAL: " .. tostring(err))
end
